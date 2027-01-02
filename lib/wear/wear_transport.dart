// Private fields are named constructor params (can't be initializing formals,
// which may not start with `_`), so assignment happens in the initializer list.
// ignore_for_file: prefer_initializing_formals

import 'package:clock/clock.dart';
import 'dart:async';

import 'package:watch_connectivity/watch_connectivity.dart';

import '../core/models/printer.dart';
import '../core/models/printer_status.dart';
import '../core/models/queue_item.dart';
import '../core/models/smart_plug.dart';
import '../core/api/server_version_service.dart';
import '../core/watch/wear_queue_op.dart';
import '../core/watch/wear_rpc.dart';
import '../data/printer_commands_repository.dart';
import '../data/printers_repository.dart';
import '../data/queue_repository.dart';
import '../data/smart_plugs_repository.dart';
import '../data/watch_queue_gateway.dart';

/// The phone is definitely NOT executing the request (not reachable, send
/// failed, or it replied "unconfigured" or "other-server") — safe to retry over
/// REST.
class WearRelayUnreachable implements Exception {
  @override
  String toString() => 'Phone unreachable';
}

/// No response within the timeout. Ambiguous: the phone may have executed the
/// command and only the reply got lost — commands must NOT auto-retry.
class WearRelayTimeout implements Exception {
  @override
  String toString() => 'Phone did not respond';
}

/// The phone executed the request and the server (or the phone itself)
/// returned an error. Retrying over REST would just repeat it.
class WearRelayRemoteError implements Exception {
  WearRelayRemoteError(this.code, {this.reason});

  final String code;

  /// What the server said, when the phone relayed it. Null against a phone
  /// older than the field, which is why the watch still needs wording of its
  /// own for every [code].
  final String? reason;

  @override
  String toString() => reason == null ? code : '$code: $reason';
}

/// One watch poll: the printers plus the queue signal behind the
/// "start next" button.
class WearFleet {
  const WearFleet({
    required this.printers,
    this.queuePending,
    this.plateGate,
    this.raw,
    this.stale = false,
  });

  final List<PrinterWithStatus> printers;

  /// Queue items still waiting to print (printing/paused/done don't count).
  /// Null = unknown (older phone app relaying, or the queue fetch failed) —
  /// the UI then keeps offering "start next" as before.
  final int? queuePending;

  /// Whether the server holds a start until the plate is cleared. Sent only
  /// where a printer waits for its plate; null otherwise, and from a phone
  /// older than the field or one that could not read the setting.
  final bool? plateGate;

  /// The wire map this was read from, kept so the cold-start cache can store it
  /// verbatim rather than re-encode the models.
  ///
  /// There is no other shape that survives the round trip: [PrinterStatus] is
  /// parsed through several dozen tolerant converters and is declared
  /// `createToJson: false`, so nothing in the app can spell it back out.
  ///
  /// Null on the REST path, which is handed models rather than JSON — a watch
  /// that can never reach its phone therefore caches nothing and starts on a
  /// spinner exactly as before.
  // ponytail: relay-only cache; give `PrintersRepository` a raw fleet read if
  // the standalone watch is worth the same treatment.
  final Map<String, dynamic>? raw;

  /// True only for a fleet [WearFleetCache] restored, i.e. one drawn from the
  /// last run rather than from the server. The screens dim themselves on it and
  /// clear the moment a real poll lands.
  final bool stale;
}

/// One reader for the fleet's wire shape — the relay's reply, and the cache
/// that stored one.
///
/// Tolerant per entry, mirroring `parseJsonList`: one malformed printer drops
/// that entry, not the whole fleet. A cache written by an older version is the
/// second caller that depends on it.
WearFleet wearFleetFromJson(Map<String, dynamic>? data, {bool stale = false}) {
  final pending = data?['queuePending'];
  final queuePending = pending is int ? pending : null;
  final gate = data?['plateGate'];
  final plateGate = gate is bool ? gate : null;
  final list = data?['printers'];
  if (list is! List) {
    return WearFleet(
      printers: const [],
      queuePending: queuePending,
      plateGate: plateGate,
      raw: data,
      stale: stale,
    );
  }
  final out = <PrinterWithStatus>[];
  for (final entry in list) {
    if (entry is! Map<String, dynamic>) continue;
    final rawPrinter = entry['printer'];
    if (rawPrinter is! Map<String, dynamic>) continue;
    final Printer printer;
    try {
      printer = Printer.fromJson(rawPrinter);
    } on Object {
      continue;
    }
    final rawStatus = entry['status'];
    PrinterStatus? status;
    if (rawStatus is Map<String, dynamic>) {
      try {
        status = PrinterStatus.fromJson(rawStatus);
      } on Object {
        status = null;
      }
    }
    out.add(PrinterWithStatus(printer: printer, status: status));
  }
  return WearFleet(
    printers: out,
    queuePending: queuePending,
    plateGate: plateGate,
    raw: data,
    stale: stale,
  );
}

/// The relay's `getPlug` reply; null for "no plug", and for one this build
/// cannot parse.
SmartPlugReading? smartPlugReadingFromJson(Map<String, dynamic>? data) {
  final plug = data?['plug'];
  if (plug is! Map<String, dynamic>) return null;
  final status = data?['status'];
  try {
    return (
      plug: SmartPlug.fromJson(plug),
      status: status is Map<String, dynamic>
          ? SmartPlugStatus.fromJson(status)
          : null,
    );
  } on Object {
    return null;
  }
}

/// How long the relay waits for a plug, read or switched. The server asks the
/// plug itself and gives a silent one 5 s (Tasmota) to 10 s (Home Assistant,
/// REST) before it answers, past the normal relay deadline.
const wearPlugTimeout = Duration(seconds: 12);

/// What the watch needs from "the other side", regardless of whether that's
/// the phone (relay) or the server directly (REST). Screens and [WearActions]
/// only ever talk to this.
abstract interface class WearTransport {
  Future<WearFleet> getFleet();

  /// The connected server's version string, `null` when nobody could read one
  /// — a server too old for the route, a phone too old for the action, or a
  /// reply that never came. The settings screen says "unknown" rather than
  /// guessing.
  Future<String?> getServerVersion();

  Future<void> pause(int printerId);
  Future<void> resume(int printerId);
  Future<void> stop(int printerId);
  Future<void> clearPlate(int printerId);
  Future<void> startNext(int printerId);
  Future<void> clearHmsErrors(int printerId);
  Future<void> executeHmsAction(
    int printerId, {
    required String printError,
    required String action,
    String? jobId,
  });

  /// The printer's card plug, null when it has none.
  Future<SmartPlugReading?> getPlug(int printerId);

  /// [printerId] is whose plug it is; [plugId] is the one that gets switched.
  Future<void> setPlug(int printerId, int plugId, {required bool on});

  /// One read or command on the print queue; the map is the one
  /// `WatchQueueGateway` builds for [op], empty for a command with no answer.
  Future<Map<String, dynamic>> queueCall(
    WearQueueOp op, [
    Map<String, dynamic> args = const {},
  ]);
}

/// How long the relay waits for a queue request: the phone asks the server
/// several times for one of them.
const wearQueueTimeout = Duration(seconds: 15);

/// Relay over the Wear Data Layer: every call is one `sendMessage` to the
/// phone plus a correlated reply on the shared message stream. When the phone
/// is nearby the bridge rides Bluetooth/BLE — much cheaper than the watch
/// holding its own WiFi connection.
class RelayTransport implements WearTransport {
  RelayTransport(
    this._watch, {
    this.server,
    this.timeout = const Duration(seconds: 4),
    this.wakeTimeout = wearRpcWakeTimeout,
    this.channelTimeout = const Duration(seconds: 2),
  });

  final WatchConnectivity _watch;

  /// [WearRpcRequest.server] of every request.
  final String? server;
  final Duration timeout;

  /// Deadline for the two platform-channel calls below, which are the only
  /// waits in a poll with no deadline of their own: the reply is bounded by
  /// [timeout]/[wakeTimeout] and the REST fallback by Dio's own timeouts, but a
  /// hung Data Layer channel left `refresh` pending forever — and it cancels
  /// its tick on the way in, so nothing was left to try again.
  ///
  /// Short on purpose: both are local queries to Play services, not the round
  /// trip to the phone.
  final Duration channelTimeout;

  /// Replaces [timeout] for a request the phone acked as waking — its process
  /// was dead and a Flutter engine is booting to answer this one. Injectable so
  /// a test does not have to wait out the real one.
  final Duration wakeTimeout;

  final _pending = <String, _PendingCall>{};
  StreamSubscription<Map<String, dynamic>>? _sub;

  /// Set by [dispose], never cleared: a transport is built per profile and
  /// thrown away with it, so unlike a notifier this one really is finished.
  bool _disposed = false;

  void _ensureListening() {
    if (_disposed) return;
    _sub ??= _watch.messageStream.listen((map) {
      final ack = WearRpcAck.decode(map);
      if (ack != null) {
        // The phone had nothing listening and its process is starting one now.
        // Only this request waits longer for it — a phone that is merely slow
        // never acks, and keeps the deadline it always had.
        _pending[ack.id]?.arm(wakeTimeout);
        return;
      }
      final res = WearRpcResponse.decode(map);
      if (res == null) return;
      // Unknown/duplicate id (late reply after timeout, or a second engine on
      // the phone answering too) — drop it.
      _pending.remove(res.id)?.complete(res);
    });
  }

  void dispose() {
    _disposed = true;
    _sub?.cancel();
    _sub = null;
    // Nothing can answer these any more — the stream their reply would arrive
    // on is the one just cancelled — so waiting out the deadline buys nothing.
    // A timeout rather than [WearRelayUnreachable]: the request did go out, and
    // unreachable is what licenses repeating a command over REST.
    for (final call in _pending.values.toList()) {
      call.fail(WearRelayTimeout());
    }
    _pending.clear();
  }

  Future<Map<String, dynamic>?> _call(
    WearRpcAction action, {
    int? printerId,
    String? printError,
    String? hmsAction,
    String? jobId,
    int? plugId,
    Map<String, dynamic>? args,
    Duration? replyTimeout,
  }) async {
    _ensureListening();
    // Cheap local check (connected nodes) before paying the send + timeout.
    var reachable = false;
    try {
      reachable = await _watch.isReachable.timeout(channelTimeout);
    } catch (_) {}
    if (!reachable) throw WearRelayUnreachable();
    // Disposed while we were asking — a profile change rebuilds this transport,
    // and the reply stream the call below needs is already cancelled. Sending
    // now would buy a full deadline of waiting for an answer nobody can hand
    // over, and [dispose] has been through `_pending` before this one is in it.
    // Unreachable rather than a timeout: nothing has gone out, so nothing ran.
    if (_disposed) throw WearRelayUnreachable();

    final req = WearRpcRequest.create(
      action,
      printerId: printerId,
      printError: printError,
      hmsAction: hmsAction,
      jobId: jobId,
      plugId: plugId,
      args: args,
      server: server,
    );
    final pending = _PendingCall();
    _pending[req.id] = pending;
    try {
      await _watch.sendMessage(req.encode()).timeout(channelTimeout);
    } on TimeoutException {
      _pending.remove(req.id);
      // Not [WearRelayUnreachable]: a send that never came back may still have
      // reached the phone, and unreachable is the answer that licenses a retry
      // over REST. A command that ran twice is the thing that costs a print.
      throw WearRelayTimeout();
    } catch (_) {
      _pending.remove(req.id);
      throw WearRelayUnreachable();
    }
    // Armed after the send, so a slow bridge write is not counted against the
    // phone's time to answer.
    pending.arm(replyTimeout ?? timeout);
    final WearRpcResponse res;
    try {
      res = await pending.reply;
    } on TimeoutException {
      throw WearRelayTimeout();
    } finally {
      pending.dispose();
      _pending.remove(req.id);
    }
    if (!res.ok) {
      final code = res.error ?? 'unknown';
      // Phone has no server profile, or is on another server than the watch →
      // it never touched the watch's server.
      if (code == 'phone-unconfigured' || code == 'other-server') {
        throw WearRelayUnreachable();
      }
      // Same shape the REST path throws, so the UI label stays "Queue empty".
      if (code == 'empty-queue') throw StateError('empty-queue');
      throw WearRelayRemoteError(code, reason: res.reason);
    }
    return res.data;
  }

  @override
  Future<WearFleet> getFleet() async =>
      wearFleetFromJson(await _call(WearRpcAction.getFleet));

  @override
  Future<String?> getServerVersion() async {
    final data = await _call(WearRpcAction.getServerVersion);
    final version = data?['version'];
    return version is String && version.isNotEmpty ? version : null;
  }

  @override
  Future<void> pause(int printerId) =>
      _call(WearRpcAction.pause, printerId: printerId);

  @override
  Future<void> resume(int printerId) =>
      _call(WearRpcAction.resume, printerId: printerId);

  @override
  Future<void> stop(int printerId) =>
      _call(WearRpcAction.stop, printerId: printerId);

  @override
  Future<void> clearPlate(int printerId) =>
      _call(WearRpcAction.clearPlate, printerId: printerId);

  @override
  Future<void> startNext(int printerId) =>
      _call(WearRpcAction.startNext, printerId: printerId);

  @override
  Future<void> clearHmsErrors(int printerId) =>
      _call(WearRpcAction.hmsClear, printerId: printerId);

  @override
  Future<void> executeHmsAction(
    int printerId, {
    required String printError,
    required String action,
    String? jobId,
  }) => _call(
    WearRpcAction.hmsAction,
    printerId: printerId,
    printError: printError,
    hmsAction: action,
    jobId: jobId,
  );

  @override
  Future<SmartPlugReading?> getPlug(int printerId) async =>
      smartPlugReadingFromJson(
        await _call(
          WearRpcAction.getPlug,
          printerId: printerId,
          replyTimeout: wearPlugTimeout,
        ),
      );

  @override
  Future<void> setPlug(int printerId, int plugId, {required bool on}) => _call(
    on ? WearRpcAction.plugOn : WearRpcAction.plugOff,
    printerId: printerId,
    plugId: plugId,
    replyTimeout: wearPlugTimeout,
  );

  @override
  Future<Map<String, dynamic>> queueCall(
    WearQueueOp op, [
    Map<String, dynamic> args = const {},
  ]) async =>
      await _call(
        queueActionFor(op),
        args: {...args, 'op': op.name},
        replyTimeout: wearQueueTimeout,
      ) ??
      const {};
}

/// One relay request waiting for its reply, with a deadline the phone can push
/// out once — see [WearRpcAck].
///
/// A rearmable `Timer` rather than `Future.timeout`, which fixes its deadline
/// at the moment it is awaited and cannot be told that the other side has since
/// announced it is waking up.
class _PendingCall {
  final _completer = Completer<WearRpcResponse>();

  Timer? _timer;
  DateTime? _expiry;

  Future<WearRpcResponse> get reply => _completer.future;

  /// Waits at least [timeout] from now — and **never less**, which is what
  /// makes the order of the two callers irrelevant: the ack may reach the
  /// stream before the send that armed the base deadline has returned, and a
  /// deadline that could be shortened would quietly cancel the wake it was
  /// granted for.
  ///
  /// Needs a clock that advances with [Timer]: under `Clock.fixed` a later wake
  /// would not extend the wait.
  void arm(Duration timeout) {
    final until = clock.now().add(timeout);
    final current = _expiry;
    if (current != null && !until.isAfter(current)) return;
    _expiry = until;
    _timer?.cancel();
    _timer = Timer(timeout, () {
      if (!_completer.isCompleted) {
        _completer.completeError(TimeoutException('wear relay', timeout));
      }
    });
  }

  void complete(WearRpcResponse res) {
    _timer?.cancel();
    if (!_completer.isCompleted) _completer.complete(res);
  }

  /// Ends the wait early, for a transport being disposed under it.
  void fail(Object error) {
    _timer?.cancel();
    if (!_completer.isCompleted) _completer.completeError(error);
  }

  void dispose() => _timer?.cancel();
}

/// Direct REST to the server — the pre-relay behavior, kept as the fallback
/// when the phone is out of reach. Requires a configured profile on the watch.
class RestTransport implements WearTransport {
  RestTransport({
    required PrintersRepository printers,
    required PrinterCommandsRepository commands,
    required QueueRepository queue,
    required ServerVersionService serverVersion,
    required SmartPlugsRepository plugs,
    required WatchQueueGateway queueGateway,
  }) : _plugs = plugs,
       _queueGateway = queueGateway,
       _printers = printers,
       _commands = commands,
       _queue = queue,
       _serverVersion = serverVersion;

  final PrintersRepository _printers;
  final PrinterCommandsRepository _commands;
  final QueueRepository _queue;
  final ServerVersionService _serverVersion;
  final SmartPlugsRepository _plugs;
  final WatchQueueGateway _queueGateway;

  @override
  Future<WearFleet> getFleet() async {
    // Both requests go out together. The printers are awaited first, so a
    // server that is down fails the poll without waiting on the queue, and the
    // count cannot throw, so nothing is left failing with nobody listening.
    final pending = _pendingCount();
    final printers = await _printers.fetchAll();
    final plateGate = _queueGateway.plateGateFor([
      for (final p in printers) p.status?.awaitingPlateClear,
    ])..ignore();
    return WearFleet(
      printers: printers,
      queuePending: await pending,
      plateGate: await plateGate,
    );
  }

  /// Null when unknown: a broken queue endpoint — or a record that does not
  /// parse — must not take the whole fleet down.
  Future<int?> _pendingCount() async {
    try {
      // Filtered server-side (see the relay handler): the watch shows a count,
      // and unfiltered this endpoint answers with the whole print history. The
      // client-side filter stays as the guard for a server that ignores it.
      final items = await _queue.fetch(status: 'pending');
      return items
          .where((q) => q.statusKind == QueueItemStatusKind.pending)
          .length;
    } catch (_) {
      return null;
    }
  }

  @override
  Future<String?> getServerVersion() => _serverVersion.reportedVersion();

  @override
  Future<void> pause(int printerId) => _commands.pause(printerId);

  @override
  Future<void> resume(int printerId) => _commands.resume(printerId);

  @override
  Future<void> stop(int printerId) => _commands.stop(printerId);

  @override
  Future<void> clearPlate(int printerId) => _commands.clearPlate(printerId);

  @override
  Future<void> startNext(int printerId) => _queue.startNextPending(printerId);

  @override
  Future<void> clearHmsErrors(int printerId) =>
      _commands.clearHmsErrors(printerId);

  @override
  Future<void> executeHmsAction(
    int printerId, {
    required String printError,
    required String action,
    String? jobId,
  }) => _commands.executeHmsAction(
    printerId,
    printError: printError,
    action: action,
    jobId: jobId,
  );

  @override
  Future<SmartPlugReading?> getPlug(int printerId) =>
      _plugs.fetchForPrinter(printerId);

  @override
  Future<void> setPlug(int printerId, int plugId, {required bool on}) =>
      _plugs.control(plugId, on ? SmartPlugAction.on : SmartPlugAction.off);

  @override
  Future<Map<String, dynamic>> queueCall(
    WearQueueOp op, [
    Map<String, dynamic> args = const {},
  ]) => _queueGateway.run(op, args);
}

/// Which side actually served the last successful call.
enum WearTransportMode { relay, rest }

/// Relay-first with REST fallback (the "hybrid" from plan 05).
///
/// Every call falls back on [WearRelayUnreachable] — the phone was never
/// reached, so nothing ran there. On [WearRelayTimeout] the answer depends on
/// the action, and the table is [WearRpcActionRetry.mayRepeatOverRest]: a
/// timed-out command may have executed on the phone with the reply lost, which
/// re-reading survives and re-commanding does not.
class HybridWearTransport implements WearTransport {
  /// The configured watch: relay through the phone, with [rest] behind it where
  /// the watch has a server profile of its own.
  HybridWearTransport({required WearTransport relay, WearTransport? rest})
    : _relay = relay,
      _rest = rest;

  /// Demo mode, the one case with no relay at all: relaying would be actively
  /// wrong there, because the phone answers from *its* server and a watch
  /// showing the fabricated dataset would quietly start listing the user's real
  /// printers.
  ///
  /// A constructor rather than a null [relay], so "at least one path" is a fact
  /// the compiler checks at every call site. As an assert it held only in debug,
  /// and the release build met it as a null-check crash inside a request.
  HybridWearTransport.restOnly(WearTransport rest)
    : _relay = null,
      _rest = rest;

  /// Null only via [HybridWearTransport.restOnly].
  final WearTransport? _relay;

  /// Null when the watch has no server profile (relay is then the only path).
  final WearTransport? _rest;

  /// Exposed so the fleet poller can slow down when relaying (each poll wakes
  /// the phone over the bridge). Null until the first successful call.
  WearTransportMode? lastMode;

  /// [action] is what [op] asks of a transport, named so the retry policy is
  /// read off the protocol rather than restated per method here.
  Future<T> _run<T>(
    WearRpcAction action,
    Future<T> Function(WearTransport t) op,
  ) async => (await _attempt(action, op)).result;

  /// [_run] plus **which side actually served it**, returned rather than left
  /// for the caller to read off [lastMode].
  ///
  /// [lastMode] is shared instance state that every call writes, and the fleet
  /// poll writes it on every tick for as long as a screen is up. Reading it
  /// back to learn what *this* call did was correct only because no suspension
  /// point sits between the write and the read — an invisible property, held by
  /// nobody, that the next edit to this method would quietly spend. Returning
  /// the answer costs a record and needs no such argument.
  ///
  /// [lastMode] stays what it always was: the fleet poll's cadence signal,
  /// written here and read there.
  Future<({T result, WearTransportMode servedBy})> _attempt<T>(
    WearRpcAction action,
    Future<T> Function(WearTransport t) op,
  ) async {
    final relay = _relay;
    if (relay == null) {
      // No relay is [HybridWearTransport.restOnly], which takes REST as a
      // required argument — the constructors are what make this total.
      final result = await op(_rest!);
      lastMode = WearTransportMode.rest;
      return (result: result, servedBy: WearTransportMode.rest);
    }
    try {
      final result = await op(relay);
      lastMode = WearTransportMode.relay;
      return (result: result, servedBy: WearTransportMode.relay);
    } on Exception catch (e) {
      final canFallback =
          e is WearRelayUnreachable ||
          (action.mayRepeatOverRest && e is WearRelayTimeout);
      final rest = _rest;
      if (!canFallback || rest == null) rethrow;
      final result = await op(rest);
      lastMode = WearTransportMode.rest;
      return (result: result, servedBy: WearTransportMode.rest);
    }
  }

  @override
  Future<WearFleet> getFleet() =>
      _run(WearRpcAction.getFleet, (t) => t.getFleet());

  /// The one call that does not take the relay's answer as final.
  ///
  /// The phone reports "no version" for two different things: a server that
  /// really has no `/updates/version` route, and a server it could not reach
  /// at all — `ServerVersionService` swallows the difference by design, so the
  /// reply is an `ok`, and an `ok` is precisely what takes the relay's own
  /// fallback out of play. A phone in a dead spot would therefore talk a watch
  /// that has its own connection out of using it.
  ///
  /// So an unknown from the phone is worth a second opinion, where there is a
  /// second path to ask down. Nothing else works this way, and nothing else
  /// may: this is a read whose answer is a constant for the life of the
  /// connection and is cached on both sides, so asking twice costs one request
  /// and can only turn "I don't know" into an answer.
  @override
  Future<String?> getServerVersion() async {
    final (:result, :servedBy) = await _attempt(
      WearRpcAction.getServerVersion,
      (t) => t.getServerVersion(),
    );
    final rest = _rest;
    // Nothing to add: the phone answered, there is no second path, or this
    // call was already the one down it.
    if (result != null || rest == null || servedBy == WearTransportMode.rest) {
      return result;
    }
    try {
      return await rest.getServerVersion();
    } on Object {
      // Our own connection is no better than the phone's. Unknown stands, and
      // [lastMode] is left alone — the fleet poll's cadence is not this
      // screen's business.
      return null;
    }
  }

  @override
  Future<void> pause(int printerId) =>
      _run(WearRpcAction.pause, (t) => t.pause(printerId));

  @override
  Future<void> resume(int printerId) =>
      _run(WearRpcAction.resume, (t) => t.resume(printerId));

  @override
  Future<void> stop(int printerId) =>
      _run(WearRpcAction.stop, (t) => t.stop(printerId));

  @override
  Future<void> clearPlate(int printerId) =>
      _run(WearRpcAction.clearPlate, (t) => t.clearPlate(printerId));

  @override
  Future<void> startNext(int printerId) =>
      _run(WearRpcAction.startNext, (t) => t.startNext(printerId));

  @override
  Future<void> clearHmsErrors(int printerId) =>
      _run(WearRpcAction.hmsClear, (t) => t.clearHmsErrors(printerId));

  @override
  Future<void> executeHmsAction(
    int printerId, {
    required String printError,
    required String action,
    String? jobId,
  }) =>
      // The class doc's rule bites hardest here: a resume that ran on the
      // phone and lost its reply must not be sent again over REST, and a phone
      // too old to know these actions stays silent — which is that same
      // timeout. The buttons fail rather than risk running twice.
      _run(
        WearRpcAction.hmsAction,
        (t) => t.executeHmsAction(
          printerId,
          printError: printError,
          action: action,
          jobId: jobId,
        ),
      );

  @override
  Future<SmartPlugReading?> getPlug(int printerId) =>
      _run(WearRpcAction.getPlug, (t) => t.getPlug(printerId));

  @override
  Future<void> setPlug(int printerId, int plugId, {required bool on}) => _run(
    on ? WearRpcAction.plugOn : WearRpcAction.plugOff,
    (t) => t.setPlug(printerId, plugId, on: on),
  );

  @override
  Future<Map<String, dynamic>> queueCall(
    WearQueueOp op, [
    Map<String, dynamic> args = const {},
  ]) => _run(queueActionFor(op), (t) => t.queueCall(op, args));
}
