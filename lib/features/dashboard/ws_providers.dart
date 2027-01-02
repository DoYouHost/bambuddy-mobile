import 'dart:async';

import 'package:clock/clock.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/endpoints.dart';
import '../../core/api/gateway_check.dart';
import '../../core/api/ws_client.dart';
import '../../core/api/cached_token_service.dart';
import '../../core/auth/auth_headers.dart';
import '../../core/demo/demo_ws.dart';
import '../../core/models/liveview_camera.dart';
import '../../core/models/printer_status.dart';
import '../../core/notifications/hms_catalog.dart';
import '../../core/notifications/launch_relay.dart';
import '../../core/network/server_address.dart';
import '../../core/settings/server_profile.dart';
import '../../core/widget/widget_cover_cache.dart';
import '../../core/widget/widget_publisher.dart';
import '../../data/printers_repository.dart';
import '../../core/app_context.dart';
import '../../providers.dart';
import '../maintenance/maintenance_providers.dart';
import '../queue/queue_providers.dart';
import '../tour/tour_beacon.dart';

/// Builds WS URL from profile baseUrl: http→ws, https→wss, path `…/api/v1/ws`.
Uri wsUrlFor(String baseUrl) {
  final u = Uri.parse(baseUrl);
  final scheme = u.scheme == 'https' ? 'wss' : 'ws';
  return u.replace(scheme: scheme, path: '${u.path}${Endpoints.apiPrefix}/ws');
}

/// Mints the WS handshake token for the active profile (see [WsTokenService]).
/// Uses the authenticated Dio so the mint itself carries header/JWT auth.
final wsTokenServiceProvider = Provider<WsTokenService>(
  (ref) => WsTokenService(ref.watch(apiClientProvider).dio),
);

/// Single [WsClient] for active profile. Rebuilt on profile change (old client
/// then closed), but not for the server's other address: it moves there with its
/// listeners. Throws without profile — routes without profile go to /setup anyway.
final wsClientProvider = Provider<WsClient>((ref) {
  ref.watch(clientKeyProvider);
  final profile = ref.read(serverProfileProvider);
  if (profile == null) {
    throw StateError('wsClientProvider used without server profile');
  }
  if (profile.isDemo) {
    // Demo: fake connection fed from DemoBackend — no token mint, no network.
    final client = WsClient(
      url: wsUrlFor(profile.baseUrl),
      authHeaders: () async => const {},
      connect: demoWsConnector,
    );
    ref.onDispose(client.dispose);
    return client;
  }
  final creds = ref.watch(credentialsStoreProvider).forServer(profile.id);
  final auth = ref.watch(authServiceProvider);
  final wsToken = ref.watch(wsTokenServiceProvider);
  final selector = ref.watch(addressSelectorProvider)!;
  final client = WsClient(
    url: wsUrlFor(selector.current.url),
    authHeaders: () => authHeaders(profile.authMode, creds),
    // `?token=` for the handshake (new server); null → header-only fallback.
    queryToken: wsToken.token,
    invalidateQueryToken: wsToken.invalidate,
    whoAnswered: (presented) => whoAnswered(selector.current.url, presented),
    onUnreachable: (url) => selector.reportSocketFailure(url, wsUrlFor),
    // Only JWT can refresh via silent re-login; API key is static,
    // server without auth doesn't reject. silentReLogin saves fresh JWT,
    // which authHeaders reads on reconnect.
    refreshAuth: profile.authMode == AuthMode.jwt
        ? () async =>
              await auth.silentReLogin(
                await selector.settledUrl(),
                serverId: profile.id,
              ) !=
              null
        : null,
  );
  // The stream itself: a provider's listener waits while no screen shows it.
  final moves = selector.changes.listen(
    (address) => client.moveTo(wsUrlFor(address.url)),
  );
  ref.onDispose(moves.cancel);
  ref.onDispose(client.dispose);
  return client;
});

/// Latest status per printer (`Map<printerId, PrinterStatus>`) — one
/// shared source of truth for UI and [PrintMonitor]. Fed from TWO lanes:
/// WS stream (real-time freshness) and REST polling (fallback if WS fails,
/// backfill on resume). Polling hooks results via [PrinterStatusesNotifier.ingestPoll];
/// printer roster still managed by `dashboardProvider` — WS doesn't send list.
final printerStatusesProvider =
    NotifierProvider<PrinterStatusesNotifier, Map<int, PrinterStatus>>(
      PrinterStatusesNotifier.new,
    );

/// The roster with the live statuses laid over it — what every screen showing
/// printers draws. A printer without an entry keeps the status the roster
/// came with.
List<PrinterWithStatus> withLiveStatuses(
  List<PrinterWithStatus> roster,
  Map<int, PrinterStatus> statuses,
) => [
  for (final p in roster)
    statuses.containsKey(p.printer.id)
        ? PrinterWithStatus(printer: p.printer, status: statuses[p.printer.id])
        : p,
];

class PrinterStatusesNotifier extends Notifier<Map<int, PrinterStatus>> {
  /// When the app last (re)gained an unbroken line to the server, or `null`
  /// while it has none. It answers the only question a `connected:false` frame
  /// raises: is there anything that could contradict it in a second's time?
  ///
  /// Per-printer freshness cannot answer that. bambuddy skips a WS broadcast
  /// whose `status_key` is unchanged (`main.py`, `_last_status_broadcast`) and
  /// [ingestPoll] skips a poll that carries nothing new, so a connected printer
  /// sitting idle is silent by design on both lanes — silence says nothing
  /// about the printer, only about how little it has to say.
  DateTime? _inTouchSince;

  DateTime? get inTouchSince => _inTouchSince;

  /// Whether a printer's status came since the app was last in the background.
  /// A roster alone keeps the line in touch, yet leaves the statuses as old as
  /// they were, and the background service has drawn newer ones.
  bool _statusesCurrent = false;

  /// When each printer's live view was last seen to switch, here or in a frame,
  /// so a poll asked before it cannot put the old camera back.
  final _cameraSwitchedAt = <int, DateTime>{};

  /// Anything that arrived from the server is contact. The first one after a
  /// gap starts the clock; the rest leave it where it is, because what matters
  /// is how long the line has been up, not when it last carried something.
  ///
  /// The first one is also what re-asks every capability gate an unreachable
  /// server left unanswered ([serverContactEpochProvider]).
  void _sawServer() {
    if (_inTouchSince != null) return;
    _inTouchSince = clock.now();
    ref.read(serverContactEpochProvider.notifier).bump();
  }

  /// The line is down: backgrounded (socket closed, polling stopped) or a poll
  /// that failed. The next frame after this is news, not a flicker.
  void lostContact() => _inTouchSince = null;

  @override
  Map<int, PrinterStatus> build() {
    // The notifier outlives a rebuild, and a rebuild is a new server or a new
    // socket: the old line's start time is not this one's.
    _inTouchSince = null;
    _statusesCurrent = false;
    _cameraSwitchedAt.clear();
    ref.watch(clientKeyProvider);
    final profile = ref.read(serverProfileProvider);
    if (profile == null) return const {};

    final client = ref.watch(wsClientProvider);
    final sub = client.statuses.listen((status) {
      // Merge on previous state so WS frame doesn't erase fields WS doesn't
      // carry (e.g. chamber mode `airduct_mode` from REST) — see mergedWith.
      _sawServer();
      _statusesCurrent = true;
      final prev = state[status.id];
      final merged = status.mergedWith(prev);
      if (merged.activeCamera != prev?.activeCamera) {
        _cameraSwitchedAt[status.id] = clock.now();
      }
      state = {...state, status.id: merged};
      _publishWidget();
      // Fallback trigger: a print just ended (active → not active). Queue
      // advances and maintenance counters tick at that moment, but the server
      // pushes neither over WS — refresh both so the tabs/badges stay live.
      if (prev?.isPrinting == true && !merged.isPrinting) {
        _scheduleQueueMaintenanceRefresh();
      }
    });
    ref.onDispose(sub.cancel);

    // A spool changed somewhere else — another client, a SpoolBuddy scale,
    // the printer loading a tray. The inventory screen re-reads when it is
    // the tab on screen; nothing is fetched for a tab nobody is looking at.
    final inventorySub = client.inventoryChanges.listen(
      (_) => ref.read(inventoryChangedProvider.notifier).bump(),
    );
    ref.onDispose(inventorySub.cancel);

    // The same for the archive, which the server does announce.
    final archiveSub = client.archiveUpdates.listen(
      (_) => ref.read(archiveChangedProvider.notifier).bump(),
    );
    ref.onDispose(archiveSub.cancel);

    final platesSub = client.platesChanges.listen(
      (_) => ref.read(platesChangedProvider.notifier).bump(),
    );
    ref.onDispose(platesSub.cancel);

    final announcementsSub = client.announcementChanges.listen(
      (_) => ref.read(announcementsChangedProvider.notifier).bump(),
    );
    ref.onDispose(announcementsSub.cancel);

    // The shell owns the sheet; this only hands it the question.
    final confirmSub = client.confirmRequests.listen(
      (request) => outcomePrompts.post(request.archiveId),
    );
    ref.onDispose(confirmSub.cancel);

    // Primary trigger: explicit print_start/print_complete frames.
    final printSub = client.printEvents.listen(
      (_) => _scheduleQueueMaintenanceRefresh(),
    );
    ref.onDispose(printSub.cancel);
    ref.onDispose(() => _refreshDebounce?.cancel());

    client.start();
    return const {};
  }

  Timer? _refreshDebounce;

  /// Coalesce bursts (e.g. print_complete frame + the status transition that
  /// follows it) into a single refresh. Providers are kept alive by the nav
  /// badge, and `refresh()` keeps the previous value so open screens don't
  /// flash a spinner.
  void _scheduleQueueMaintenanceRefresh() {
    _refreshDebounce?.cancel();
    _refreshDebounce = Timer(const Duration(milliseconds: 800), () {
      unawaited(ref.read(queueProvider.notifier).refresh());
      unawaited(ref.read(maintenanceOverviewProvider.notifier).refresh());
    });
  }

  /// Hands the fleet to the home-screen widgets after each [state] change (WS
  /// and poll). A failed publish cannot break the stream.
  void _publishWidget() {
    // The home-screen widget shows the user's printers, never the tour's demo.
    if (ref.read(tourBeaconProvider) != null) return;
    final profile = ref.read(serverProfileProvider);
    if (profile == null) return;
    unawaited(
      WidgetPublisher.publish(
        state,
        systemAppLocalizations(),
        server: profile.id,
        describeHms: HmsCatalog.instance.describe,
        fetchCover: _fetchCover,
      ).catchError((_) {}),
    );
  }

  /// Fetch cover of current print to file (auth via the media credential). Raw
  /// Dio + [mediaAuthServiceProvider]; cache by its address in
  /// [WidgetCoverCache].
  Future<String?> _fetchCover(PrinterStatus picked) {
    final profile = ref.read(serverProfileProvider);
    final cover = picked.coverPath();
    if (profile == null || cover == null) return Future.value(null);
    final media = ref.read(mediaAuthServiceProvider);
    return WidgetCoverCache.fetch(
      serverId: profile.id,
      printerId: picked.id,
      baseUrl: ref.read(serverUrlProvider) ?? profile.baseUrl,
      coverPath: cover,
      dio: ref.read(bareDioProvider),
      auth: media.auth,
    );
  }

  /// Merge REST poll statuses into same map as WS — so `PrintMonitor`
  /// and UI have single source of truth regardless of WS health. Skip `null`
  /// entries (status endpoint failed) to not erase fresher WS status.
  /// Last-write-wins is safe: poll returns CURRENT server state (not old job),
  /// so doesn't generate false edges in monitor, and alerts have fixed id per
  /// printer, so duplicate from two lanes overwrites, not duplicates.
  void ingestPoll(List<PrinterWithStatus> polled, {DateTime? askedAt}) {
    // Poll carries full roster, so authoritative source of composition — trim
    // statuses of printers gone from list (otherwise would grow unbounded; WS
    // doesn't report deletes). Entries with null-status stay in roster.
    _sawServer();
    final rosterIds = {for (final p in polled) p.printer.id};
    final next = {...state}..removeWhere((id, _) => !rosterIds.contains(id));
    var changed = next.length != state.length;
    final heard = polled.any((p) => p.status != null);
    // With no printers there is no status to wait for.
    if (heard || polled.isEmpty) _statusesCurrent = true;
    for (final p in polled) {
      final s = p.status;
      if (s == null) continue;
      // Merge on current state (might come from WS) so poll doesn't erase
      // fields REST doesn't carry (model/vt_tray/cover_url…) — see mergedWith.
      final prev = next[p.printer.id];
      var merged = s.mergedWith(prev);
      final switchedAt = _cameraSwitchedAt[p.printer.id];
      if (prev != null &&
          askedAt != null &&
          switchedAt != null &&
          askedAt.isBefore(switchedAt)) {
        merged = merged.withActiveCamera(prev.activeCamera);
      }
      // Skip the write when nothing actually changed — every poll tick
      // otherwise replaces the whole map (mergedWith always builds a fresh
      // instance), rebuilding every `printerStatusesProvider` consumer even
      // when the server-side state is identical to what's already shown.
      if (merged == next[p.printer.id]) continue;
      next[p.printer.id] = merged;
      changed = true;
    }
    if (changed) state = next;
    // Also when nothing changed: the widgets count how old their data is.
    // Printers with no status to any of them are no news, unless one of those
    // drawn is gone.
    if (heard || polled.isEmpty || (changed && _statusesCurrent)) {
      _publishWidget();
    }
  }

  /// Drop the plate-clear gate for [printerId] once the server has accepted the
  /// acknowledgement.
  ///
  /// The server only pushes a `printer_status` for that flag while the printer
  /// has a live MQTT client (`printer_manager._broadcast_status_change` returns
  /// early without one), so on a printer Auto Power Off already switched off
  /// nothing arrives until the next REST poll — up to a minute of a banner
  /// offering a button the server now answers with 400.
  ///
  /// [PrinterStatus.plateGateCleared] keeps the inheritance and
  /// offline-clearing rules in one place.
  void plateGateAcknowledged(int printerId) {
    final prev = state[printerId];
    if (prev == null || prev.awaitingPlateClear != true) return;
    state = {...state, printerId: prev.plateGateCleared()};
  }

  /// Writes a confirmed live-view switch without waiting for the server's next
  /// status.
  void liveviewSwitched(int printerId, LiveviewCamera camera) {
    _cameraSwitchedAt[printerId] = clock.now();
    final prev = state[printerId];
    if (prev == null) return;
    state = {...state, printerId: prev.withActiveCamera(camera)};
  }

  /// Draws the widgets over whatever the background service left on them.
  void retakeWidgets() {
    WidgetPublisher.forget();
    // Until then the service's are the newer ones.
    if (_statusesCurrent) _publishWidget();
  }

  /// Called by lifecycle: background → close socket.
  void suspend() {
    lostContact();
    _statusesCurrent = false;
    final profile = ref.read(serverProfileProvider);
    if (profile == null) return;
    ref.read(wsClientProvider).suspend();
  }

  /// Return from background → resume socket (dashboardProvider does REST backfill).
  void resume() {
    final profile = ref.read(serverProfileProvider);
    if (profile == null) return;
    // The service has drawn the widgets since.
    WidgetPublisher.forget();
    ref.read(wsClientProvider).resume();
  }
}

/// WS connection state for banner. `null` (no data) treated in UI like
/// "still unknown" — show banner only for non-connected states.
final wsConnectionStateProvider = StreamProvider<WsConnectionState>((ref) {
  final profile = ref.watch(serverProfileProvider);
  if (profile == null) return const Stream.empty();
  return _seededConnectionStates(ref.watch(wsClientProvider));
});

/// [WsClient.connectionStates] is a broadcast stream and doesn't replay past
/// events — a subscriber that starts watching after the client is already
/// `connected` (e.g. `DashboardNotifier`'s `ref.listen` in its `build()`,
/// which can run after the socket connected) would see nothing until the
/// NEXT transition, and `wsConnectionStateProvider.select(...).value`
/// stays `null` in the meantime — read as "not connected", keeping the
/// dashboard on the fast 5s fallback poll instead of the slow one. Seed with
/// the client's current state before forwarding the live stream.
Stream<WsConnectionState> _seededConnectionStates(WsClient client) async* {
  yield client.state;
  yield* client.connectionStates;
}
