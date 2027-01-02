import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/api/api_exceptions.dart';
import '../data/printers_repository.dart';
import '../core/notifications/ongoing_text.dart';
import '../core/printers/hms_readback.dart';
import '../core/serial_queue.dart';
import '../core/watch/watch_config_sync.dart';
import '../data/smart_plugs_repository.dart';
import '../data/watch_queue_gateway.dart';
import '../providers.dart';
import 'wear_fleet_cache.dart';
import 'wear_ongoing.dart';
import 'wear_transport.dart';

/// Config the phone has pushed but the watch has not adopted — either it has no
/// profile yet, or the push names a different server than the one running. Kept
/// here so the setup screen can ask before switching and the settings screen can
/// offer the switch later; [WearApp] is what fills it.
///
/// Nothing is persisted: the Data Layer latches the last context itself, so a
/// dropped offer is re-read from there on the next launch.
final pendingWatchConfigProvider =
    NotifierProvider<PendingWatchConfig, WatchConfig?>(PendingWatchConfig.new);

class PendingWatchConfig extends Notifier<WatchConfig?> {
  @override
  WatchConfig? build() => null;

  void offer(WatchConfig config) => state = config;

  void dismiss() => state = null;

  /// Persist [config] as this watch's server, clear the offer and re-read the
  /// profile so the app re-routes. Rethrows what secure storage threw, and a failure
  /// leaves the offer standing (docs/30-wear-fleet-poll.md, "Adopting a pushed config").
  ///
  /// Queued: `WearApp` adopts every push as it arrives, and the phone sends two
  /// within milliseconds when both certificates change. Run side by side, the
  /// later one compared against state the earlier had not written yet and could
  /// skip the change it carried.
  Future<void> adopt(WatchConfig config) => _adopts.run(() async {
    final settings = ref.read(settingsRepositoryProvider);
    final tls = ref.read(tlsSlotsProvider.notifier);
    final id =
        config.profile.assignedId ??
        settings.serverIdFor(config.profile.baseUrl);
    // Before the profile, so a failed write never leaves a stored server whose CA,
    // client certificate or gateway credential is missing. Each part skips
    // what is unchanged. The watch has no way to set the last one up itself, so
    // the phone's is the only truth: none pushed clears it.
    await ref
        .read(addressTlsProvider((serverId: id, local: false)).notifier)
        .setAll(config.ca, config.clientCert, config.edge);
    if (!ref.mounted) return;
    try {
      await ref.read(watchConfigSyncProvider).apply(config);
      if (!ref.mounted) return;
      state = null;
    } finally {
      // Also after a secret that was not written: the profile has moved by then.
      if (ref.mounted) {
        final stored = settings.loadProfile();
        tls.install(stored);
        // Only a changed profile is worth the invalidate: it rebuilds the transport
        // and disposes the relay's reply listener under a request already on the
        // bridge.
        if (ref.read(serverProfileProvider) != stored) {
          ref.invalidate(serverProfileProvider);
        }
      }
    }
    await _keepOneServer();
  });

  /// The watch holds one server at a time, and the phone hands another one over
  /// whole.
  Future<void> _keepOneServer() async {
    final selected = ref.read(serverProfileProvider)?.id;
    for (final server in ref.read(settingsRepositoryProvider).loadServers()) {
      if (server.id == selected || !ref.mounted) continue;
      try {
        await ref.read(serverProfileProvider.notifier).remove(server.id);
      } on Object {
        // Out of use all the same: the next start takes the rest.
      }
    }
  }

  /// Leaves the servers in [ids], which the phone has signed out of: an offer of
  /// one is withdrawn, and the one this watch is on is cleared. Queued with
  /// [adopt], so a config that came first is not written after this.
  Future<void> leave(Set<String> ids) => _adopts.run(() async {
    if (!ref.mounted) return;
    if (ids.contains(state?.profile.assignedId)) state = null;
    final leaving = ids.contains(ref.read(serverProfileProvider)?.id);
    // One left over from before would be selected once this one is gone.
    await _keepOneServer();
    if (!leaving || !ref.mounted) return;
    if (ref.read(settingsRepositoryProvider).loadServers().length > 1) {
      // The phone's list stays on the Data Layer: the next start tries again.
      throw StateError('a server left over was not removed');
    }
    await ref.read(serverProfileProvider.notifier).clear();
  });

  final _adopts = SerialQueue();
}

/// Transport for everything the watch asks of the server: relay through the phone
/// first, direct REST as fallback. Not `autoDispose` (docs/30-wear-fleet-poll.md, "Transport").
final wearTransportProvider = Provider<HybridWearTransport>((ref) {
  final profile = ref.watch(serverProfileProvider);
  // REST needs a configured profile; only called on a branch that has one.
  RestTransport rest() => RestTransport(
    printers: ref.watch(printersRepositoryProvider),
    commands: ref.watch(printerCommandsRepositoryProvider),
    queue: ref.watch(queueRepositoryProvider),
    serverVersion: ref.watch(serverVersionServiceProvider),
    plugs: ref.watch(smartPlugsRepositoryProvider),
    queueGateway: WatchQueueGateway(
      ref.watch(apiClientProvider).dio,
      authMode: () => profile?.authMode,
      serverVersion: ref.watch(serverVersionServiceProvider),
      demo: profile?.isDemo ?? false,
    ),
  );
  // Demo runs in this process, so there is nothing for the phone to answer.
  if (profile != null && profile.isDemo) {
    return HybridWearTransport.restOnly(rest());
  }
  final relay = RelayTransport(
    ref.watch(watchConnectivityProvider),
    server: profile?.id,
  );
  ref.onDispose(relay.dispose);
  return HybridWearTransport(
    relay: relay,
    rest: profile == null ? null : rest(),
  );
});

/// The watch's Ongoing Activity host. A provider so a test can answer for it.
final wearOngoingProvider = Provider<WearOngoing>((_) => const WearOngoing());

/// The connected server's version, for the settings footer. `autoDispose`: only that
/// screen asks. Never fails: every failure is one answer, `null`, because a footer
/// is not the place to explain which it was.
final wearServerVersionProvider = FutureProvider.autoDispose<String?>((
  ref,
) async {
  try {
    // Watched: an answer through the previous transport is about the previous server.
    return await ref.watch(wearTransportProvider).getServerVersion();
  } on Object {
    return null;
  }
});

/// The watch's cold-start cache. Not `autoDispose`: it carries the floor between
/// writes ([WearFleetCache.minInterval]) across polls.
final wearFleetCacheProvider = Provider<WearFleetCache>(
  (ref) => WearFleetCache(ref.watch(settingsRepositoryProvider)),
);

/// Fleet of printers with status, polled through [wearTransportProvider].
/// No WebSocket on the watch (deliberate — battery); the poll runs only while
/// a screen watching it is mounted (autoDispose), and behind a dark screen only
/// to feed the Ongoing Activity.
final wearFleetProvider =
    AsyncNotifierProvider.autoDispose<WearFleetNotifier, WearFleet>(
      WearFleetNotifier.new,
    );

class WearFleetNotifier extends AsyncNotifier<WearFleet> {
  Timer? _timer;

  /// Which run of this notifier is the current one, bumped by every build and every
  /// poll. Not a one-way "disposed" latch (docs/30-wear-fleet-poll.md, "three flags and an epoch").
  int _epoch = 0;

  /// Whether the notifier is mounted at all; [_epoch] cannot answer that alone.
  bool _alive = false;

  /// Set while the app is in the background: every relay poll wakes the phone.
  /// Checked in [_scheduleNext], so a fetch in flight cannot re-arm the timer.
  bool _paused = false;

  /// Set while the app is in the background with a print running: the Ongoing
  /// Activity needs the fleet, at [backgroundInterval] (docs/30-wear-fleet-poll.md, "Background").
  bool _background = false;

  /// Whether the last build had a server to ask.
  bool _hadServer = false;

  static const backgroundInterval = Duration(minutes: 5);

  /// Whether [epoch] is still the run this notifier is doing.
  bool _current(int epoch) => _alive && epoch == _epoch;

  @override
  Future<WearFleet> build() async {
    _alive = true;
    final epoch = ++_epoch;
    ref.onDispose(() {
      _alive = false;
      _timer?.cancel();
    });
    // Watched: switching the server empties the state and re-reads the cache for the
    // new URL.
    final profile = ref.watch(serverProfileProvider);
    // Just signed out of: asked without a server, the phone answers for its own.
    if (profile == null && _hadServer) return const WearFleet(printers: []);
    _hadServer = profile != null;
    final cached = ref.read(wearFleetCacheProvider).load(profile);
    if (cached != null) {
      // Painted at once, refreshed underneath through a zero-length timer, since the
      // poll may only start once `build` has returned. Not while paused: the resume
      // hook starts it. In the background poll it does run, once, since the server may
      // have changed (docs/30-wear-fleet-poll.md, "build").
      if (!_paused) _timer = Timer(Duration.zero, refresh);
      return cached;
    }
    // Fetched even while paused: `build` owes its caller a fleet (docs/30-wear-fleet-poll.md, "build").
    final WearFleet fleet;
    try {
      fleet = await _fetch(epoch);
    } catch (_) {
      // The foreground leaves a failed build to the retry button; behind a dark
      // screen nobody taps it.
      if (_current(epoch) && _background) _scheduleNext(null);
      rethrow;
    }
    // Superseded: arming a timer here would cancel the current run's.
    if (_current(epoch)) _scheduleNext(fleet);
    return fleet;
  }

  Future<WearFleet> _fetch(int epoch) async {
    // Read before the request: a poll answering in the same turn as a server switch
    // must not file the old fleet under the new URL.
    final profile = ref.read(serverProfileProvider);
    final fleet = await ref.read(wearTransportProvider).getFleet();
    // Not awaited, never fatal, and skipped once superseded.
    if (_current(epoch)) {
      unawaited(ref.read(wearFleetCacheProvider).save(fleet, profile));
    }
    return fleet;
  }

  /// Adaptive cadence: every relay poll wakes the phone over the bridge, so
  /// back off to 30 s when nothing is actively printing. Direct REST (or an
  /// active print) keeps the familiar 5 s.
  void _scheduleNext(WearFleet? fleet, {bool afterFailure = false}) {
    if (!_alive || _paused) return;
    if (_background) {
      _timer?.cancel();
      _timer = Timer(_backgroundDelay(fleet), refresh);
      return;
    }
    final relaying =
        ref.read(wearTransportProvider).lastMode == WearTransportMode.relay;
    final active =
        fleet?.printers.any((p) => p.status?.isJobActive ?? false) ??
        // Unknown fleet (fetch failed) → poll fast to recover quickly.
        true;
    // Also slower after a failed poll that left a frame on screen (docs/30-wear-fleet-poll.md, "Cadence").
    final interval = (relaying && !active) || (afterFailure && fleet != null)
        ? const Duration(seconds: 30)
        : const Duration(seconds: 5);
    _timer?.cancel();
    _timer = Timer(interval, refresh);
  }

  /// Marks [printerId]'s plate gate released on the fleet at hand, so that a
  /// start tried again before the next good poll does not release it twice,
  /// which the server refuses.
  void plateGateAcknowledged(int printerId) {
    final fleet = state.value;
    if (fleet == null) return;
    state = AsyncData(
      WearFleet(
        printers: [
          for (final p in fleet.printers)
            if (p.printer.id == printerId && p.status != null)
              PrinterWithStatus(
                printer: p.printer,
                status: p.status!.plateGateCleared(),
              )
            else
              p,
        ],
        queuePending: fleet.queuePending,
        plateGate: fleet.plateGate,
        raw: fleet.raw,
        stale: fleet.stale,
      ),
    );
  }

  /// Stops the poll until something asks for a [refresh] again — which is what
  /// coming back to the foreground does.
  void stopPolling() {
    _paused = true;
    _background = false;
    _timer?.cancel();
  }

  /// Keeps polling behind a dark screen, slowly, for the Ongoing Activity.
  void pollInBackground() {
    _paused = false;
    _background = true;
    _scheduleNext(state.value);
  }

  /// Back to the foreground cadence from the next [refresh] on.
  void leaveBackground() => _background = false;

  /// The interval, or less when the lead print is due sooner: past its ETA the
  /// watch face would show a finished print until the next poll.
  Duration _backgroundDelay(WearFleet? fleet) {
    final statuses = fleet?.printers.map((p) => p.status).nonNulls ?? const [];
    final lead = runningByEta(statuses).firstOrNull;
    final minutes = lead?.minutesLeft;
    // No estimate (zero included) leaves nothing to be due by.
    if (minutes == null) return backgroundInterval;
    final untilDone = Duration(minutes: minutes, seconds: 30);
    return untilDone < backgroundInterval ? untilDone : backgroundInterval;
  }

  /// Re-fetch in the background; keeps the last good data visible on transient
  /// errors instead of blanking the screen.
  ///
  /// Also the way out of [stopPolling]: every caller — the resume hook, pull to
  /// refresh, the tick after a command — means the screen is being watched
  /// again. The one exception is the background tick ([pollInBackground]),
  /// which keeps its own cadence.
  Future<void> refresh() async {
    if (!_alive) return;
    // Nothing may outrun a build: what this wrote would be replaced by the build's own
    // answer. `isLoading` alone is the guard (docs/30-wear-fleet-poll.md, "refresh").
    if (state.isLoading) return;
    // Before anything else, or a tick armed earlier matures while this request is out.
    _timer?.cancel();
    _paused = false;
    // A fired tick cannot be cancelled; the epoch makes the older poll give way.
    final epoch = ++_epoch;
    // Whether this run has confirmed what is on screen; a cached frame has not.
    final unconfirmed = state.value?.stale ?? false;
    final next = await AsyncValue.guard(() => _fetch(epoch));
    if (!_current(epoch)) return;

    if (next.hasError && state.hasValue && !unconfirmed) {
      // Confirmed data survives a dropped poll: one bad tick should not blank a
      // screen that was right a moment ago.
      _scheduleNext(state.value, afterFailure: true);
      return;
    }

    // Everything else goes through as an error, the never-confirmed frame included.
    state = next;
    // After an error, the retry's rebuild starts the poll again — but nobody
    // taps a retry behind a dark screen.
    if (next.hasError) {
      if (_background) _scheduleNext(null);
      return;
    }
    _scheduleNext(next.value);
  }
}

/// A 403 on switching a plug, sticky for this server like the phone's: one
/// refusal stops offering the switch rather than letting every tap fail.
final wearPlugForbiddenProvider = NotifierProvider<WearPlugForbidden, bool>(
  WearPlugForbidden.new,
);

class WearPlugForbidden extends Notifier<bool> {
  int _server = 0;

  @override
  bool build() {
    ref.watch(serverProfileProvider);
    _server++;
    return false;
  }

  /// Taken before a switch goes out, so that a 403 arriving after the watch
  /// moved to another server does not lock that one.
  void Function() latcher() {
    final server = _server;
    return () {
      if (server == _server) state = true;
    };
  }
}

/// A plug reading, and the state a switch just asked for while the server has
/// not caught up with it.
typedef WearPlug = ({SmartPlugReading reading, bool? wanted});

extension WearPlugView on WearPlug {
  /// The same order as the phone: the switch just made, the live status, the
  /// config's last known state.
  bool get isOn =>
      wanted ?? reading.status?.isOn ?? reading.plug.lastIsOn ?? false;
}

/// One printer's card plug, read again after every fleet poll. A request of its
/// own rather than part of the fleet: an unreachable plug takes seconds to
/// answer ([wearPlugTimeout]) and must not hold the printers back.
final wearPlugProvider = NotifierProvider.autoDispose
    .family<WearPlugNotifier, WearPlug?, int>(WearPlugNotifier.new);

class WearPlugNotifier extends Notifier<WearPlug?> {
  WearPlugNotifier(this.printerId);

  final int printerId;

  /// As long as the phone holds its optimistic state.
  static const _wantedHold = Duration(seconds: 8);

  Timer? _hold;

  /// Which server the state is about.
  int _server = 0;

  /// Bumped by a new server and by a switch: a read asked before either of them
  /// answers about something that is gone.
  int _epoch = 0;

  /// The run with a read in flight: a slow plug outlasts the fleet's tick.
  int? _reading;

  @override
  WearPlug? build() {
    // Another server means other plugs, so nothing carries over.
    ref.watch(wearTransportProvider);
    _server++;
    _epoch++;
    ref.onDispose(() => _hold?.cancel());
    ref.listen(wearFleetProvider, (_, fleet) {
      if (fleet.hasValue) unawaited(refresh());
    });
    unawaited(Future.microtask(refresh));
    return null;
  }

  /// Keeps the last reading when this one fails.
  Future<void> refresh() async {
    if (!ref.mounted) return;
    final epoch = _epoch;
    if (_reading == epoch) return;
    _reading = epoch;
    try {
      final reading = await ref.read(wearTransportProvider).getPlug(printerId);
      if (!ref.mounted || epoch != _epoch) return;
      state = reading == null
          ? null
          : (reading: reading, wanted: state?.wanted);
    } on Object catch (e) {
      if (!_isTransportError(e)) rethrow;
    } finally {
      if (_reading == epoch) _reading = null;
    }
  }

  /// Switches [plugId], the plug the user confirmed. Throws what the transport
  /// threw.
  Future<void> switchPlug(int plugId, {required bool on}) async {
    final refused = ref.read(wearPlugForbiddenProvider.notifier).latcher();
    final server = _server;
    try {
      await ref.read(wearTransportProvider).setPlug(printerId, plugId, on: on);
    } on Object catch (e) {
      if (_isForbidden(e)) refused();
      rethrow;
    }
    if (!ref.mounted || server != _server) return;
    _epoch++;
    final current = state;
    if (current != null) state = (reading: current.reading, wanted: on);
    _hold?.cancel();
    _hold = Timer(_wantedHold, () {
      final held = state;
      if (held != null) state = (reading: held.reading, wanted: null);
    });
    unawaited(refresh());
  }
}

/// A failure of the way to the server, as opposed to a bug in the app.
bool _isTransportError(Object e) =>
    e is WearRelayUnreachable ||
    e is WearRelayTimeout ||
    e is WearRelayRemoteError ||
    e is AppApiException;

bool _isForbidden(Object e) =>
    (e is WearRelayRemoteError && e.code == AppErrorCode.forbidden.name) ||
    (e is AppApiException && e.code == AppErrorCode.forbidden);

/// What a screen should draw out of [wearFleetProvider]: an error is always the
/// answer, never the old frame Riverpod keeps behind it (docs/30-wear-fleet-poll.md, "WearFleetView.drawable").
extension WearFleetView on AsyncValue<WearFleet> {
  WearFleet? get drawable => hasError ? null : value;
}

/// Controller for the watch actions. Stateless facade over the transport;
/// callers manage their own in-flight/error UI.
///
/// Holds the transport itself, not the provider's `Ref`: a screen reads this
/// provider once and awaits, and by then nothing listens, so autoDispose has
/// closed the `Ref` (Riverpod 3 throws on a use after that).
final wearActionsProvider = Provider.autoDispose<WearActions>(
  (ref) => WearActions(ref.watch(wearTransportProvider)),
);

class WearActions {
  WearActions(this._transport);

  final WearTransport _transport;

  Future<void> pause(int printerId) => _transport.pause(printerId);

  Future<void> resume(int printerId) => _transport.resume(printerId);

  Future<void> stop(int printerId) => _transport.stop(printerId);

  Future<void> clearPlate(int printerId) => _transport.clearPlate(printerId);

  /// Start the next pending queue item on [printerId] (assign-then-start —
  /// see [QueueRepository.startNextPending], relayed or direct). Surfaces
  /// [StateError] `empty-queue` when the queue has nothing pending.
  Future<void> startNext(int printerId) => _transport.startNext(printerId);

  /// Clear the printer's active error dialog — one command for the printer, not
  /// per fault, exactly as on the phone — and report how many faults it still
  /// lists once it has had time to answer (`null` when the fleet could not be
  /// read). The server's 200 only says the command went out; a fault that is
  /// still there comes straight back.
  Future<int?> clearHmsErrors(int printerId) async {
    await _transport.clearHmsErrors(printerId);
    return hmsStillReported(() async {
      try {
        final fleet = await _transport.getFleet();
        // A cached fleet is from before the clear: it would say "still there".
        if (fleet.stale) return null;
        return fleet.printers
            .where((p) => p.printer.id == printerId)
            .firstOrNull
            ?.status;
      } on Object catch (e) {
        if (!_isTransportError(e)) rethrow;
        return null;
      }
    });
  }

  /// Run one of the firmware's remediation actions. [printError] is the fault's
  /// `full_code`, passed through untouched all the way to the printer.
  Future<void> executeHmsAction(
    int printerId, {
    required String printError,
    required String action,
    String? jobId,
  }) => _transport.executeHmsAction(
    printerId,
    printError: printError,
    action: action,
    jobId: jobId,
  );
}
