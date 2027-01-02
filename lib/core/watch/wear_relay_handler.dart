// Private fields are named constructor params (can't be initializing formals,
// which may not start with `_`), so assignment happens in the initializer list.
// ignore_for_file: prefer_initializing_formals

import 'dart:async';

import 'package:app_util/app_util.dart';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:watch_connectivity/watch_connectivity.dart';

import '../../data/printer_commands_repository.dart';
import '../../data/queue_repository.dart';
import '../../data/smart_plugs_repository.dart';
import '../../data/watch_queue_gateway.dart';
import '../api/api_exceptions.dart';
import '../api/endpoints.dart';
import '../api/server_version_service.dart';
import '../models/queue_item.dart';
import '../models/smart_plug.dart';
import '../settings/server_profile.dart';
import 'wear_queue_op.dart';
import 'wear_relay_claim.dart';
import 'wear_rpc.dart';

/// PHONE side of the watch relay: answers [WearRpcRequest]s from the paired watch
/// using the phone's authenticated connection. Runs only while a Flutter engine hosts
/// it; which one may answer at any moment is decided by [WearRelayClaim]
/// (docs/10-wear-relay.md, "The phone side").
class WearRelayHandler {
  /// [dio] returns the current authenticated client, or null when no server profile is
  /// configured (the watch is then told `phone-unconfigured`). [liveStatus] (FGS
  /// isolate only) returns the raw last-known WS status frame for a printer, or null
  /// when nothing is trustworthy, and the handler then falls back to REST. [claim] is
  /// null where there is nothing to coordinate with: tests, and the woken engine.
  /// [plateGateAcknowledged] lets the cache be told the plate-clear gate is down
  /// (docs/10-wear-relay.md, "The phone side").
  WearRelayHandler({
    required WatchConnectivity watch,
    required Dio? Function() dio,
    required String? Function() serverId,
    Map<String, dynamic>? Function(int printerId)? liveStatus,
    WearRelayClaim? claim,
    void Function(int printerId)? plateGateAcknowledged,
    AuthMode? Function()? authMode,
  }) : _watch = watch,
       _authMode = authMode ?? (() => null),
       _dio = dio,
       _serverId = serverId,
       _liveStatus = liveStatus,
       _claim = claim,
       _plateGateAcknowledged = plateGateAcknowledged;

  final WatchConnectivity _watch;
  final Dio? Function() _dio;

  /// The server behind [_dio].
  final String? Function() _serverId;
  final Map<String, dynamic>? Function(int printerId)? _liveStatus;
  final WearRelayClaim? _claim;

  /// How the phone signs in, which the queue's permission rules turn on.
  final AuthMode? Function() _authMode;
  final void Function(int printerId)? _plateGateAcknowledged;

  StreamSubscription<Map<String, dynamic>>? _sub;

  /// Cached per Dio, because the service caches a successful read forever and
  /// a new one per request would re-fetch on every watch poll. Keyed on the
  /// client rather than kept once: [_dio] hands back a different one after the
  /// user switches servers, and that answer must not carry over.
  ServerVersionService? _serverVersion;
  Dio? _serverVersionFor;

  ServerVersionService _versionServiceFor(Dio dio) {
    if (!identical(_serverVersionFor, dio)) {
      _serverVersion = ServerVersionService(dio);
      _serverVersionFor = dio;
    }
    return _serverVersion!;
  }

  /// Cached per client like [_versionServiceFor]: it keeps the signed-in user.
  WatchQueueGateway? _queueGateway;
  Dio? _queueGatewayFor;

  WatchQueueGateway _queueFor(Dio dio) {
    if (!identical(_queueGatewayFor, dio)) {
      _queueGateway = WatchQueueGateway(
        dio,
        authMode: _authMode,
        serverVersion: _versionServiceFor(dio),
      );
      _queueGatewayFor = dio;
    }
    return _queueGateway!;
  }

  /// The tail of the start/stop chain — see [_sequenced].
  Future<void> _pending = Future<void>.value();

  /// Idempotent. Claim first, listener second, and the reverse in [stop], so a request
  /// cannot be answered by a woken engine as well as by this listener
  /// (docs/10-wear-relay.md, "start and stop order").
  Future<void> start() => _sequenced(() async {
    if (_sub != null) return;
    final claim = _claim;
    if (claim != null && !await claim.take()) return;
    _sub = _watch.messageStream.listen((map) {
      final req = WearRpcRequest.decode(map);
      if (req == null) return; // foreign message or our own response echo
      unawaited(handle(req));
    });
  });

  Future<void> stop() => _sequenced(() async {
    await _sub?.cancel();
    _sub = null;
    await _claim?.release();
  });

  /// Runs start/stop one at a time: each is two steps, and interleaved they leave a
  /// listener with no claim or a claim with no listener (docs/10-wear-relay.md, "start and stop order").
  Future<void> _sequenced(Future<void> Function() step) {
    final done = _pending.then((_) => step());
    // A step that failed must not wedge the ones queued behind it.
    _pending = done.catchError((_) {});
    return done;
  }

  /// Executes one request and sends the reply back to the watch.
  ///
  /// Public for the one caller that has no stream to receive from: the request
  /// that woke a dead process was consumed by the native listener service
  /// before this engine existed, so it is handed over directly.
  Future<void> handle(WearRpcRequest req) async {
    WearRpcResponse res;
    try {
      res = await _execute(req);
    } on StateError catch (e, stack) {
      // startNext with nothing pending is a first-class outcome, not a crash.
      if (e.message == 'empty-queue') {
        res = WearRpcResponse.failure(req.id, e.message);
      } else {
        res = _unexpected(req, e, stack);
      }
    } on AppApiException catch (e) {
      // The code drives the watch's own wording; the detail is what the server
      // said, and on a 403 it is the only place the missing permission appears.
      res = WearRpcResponse.failure(req.id, e.code.name, reason: e.detail);
    } catch (e, stack) {
      res = _unexpected(req, e, stack);
    }
    try {
      await _watch.sendMessage(res.encode());
    } catch (_) {
      // Watch went out of reach mid-request; its timeout handles the rest.
    }
  }

  /// A bug on the phone: the watch gets the generic code, and the error with
  /// its stack goes to `ErrorProbe` (`err/uncaught`) — the only place a report
  /// about a dead watch button can find out what actually failed.
  WearRpcResponse _unexpected(
    WearRpcRequest req,
    Object error,
    StackTrace stack,
  ) {
    FlutterError.reportError(
      FlutterErrorDetails(
        exception: error,
        stack: stack,
        library: 'bambuddy wear relay',
        context: ErrorDescription('answering ${req.action.name}'),
      ),
    );
    return WearRpcResponse.failure(req.id, 'phone-error');
  }

  Future<WearRpcResponse> _execute(WearRpcRequest req) async {
    final dio = _dio();
    if (dio == null) {
      return WearRpcResponse.failure(req.id, 'phone-unconfigured');
    }
    // The user may keep the watch on a server the phone has left, and printer 1
    // there is not printer 1 here. An older watch does not say which it means.
    if (req.server != null && req.server != _serverId()) {
      return WearRpcResponse.failure(req.id, 'other-server');
    }
    if (req.action == WearRpcAction.getFleet) {
      return WearRpcResponse.ok(req.id, await _fleet(dio));
    }
    if (req.action == WearRpcAction.getServerVersion) {
      // The service never throws: an old server's 404 and an unreachable one
      // both arrive as null, and the key is then simply absent.
      final version = await _versionServiceFor(dio).reportedVersion();
      return WearRpcResponse.ok(req.id, {'version': ?version});
    }
    if (req.action
        case WearRpcAction.queueRead ||
            WearRpcAction.queueWrite ||
            WearRpcAction.queueDuplicate) {
      return _runQueue(req, dio);
    }
    final printerId = req.printerId;
    if (printerId == null) {
      return WearRpcResponse.failure(req.id, 'bad-request');
    }
    if (req.action == WearRpcAction.getPlug) {
      return WearRpcResponse.ok(req.id, await _plug(dio, printerId));
    }
    final commands = PrinterCommandsRepository(dio);
    switch (req.action) {
      case WearRpcAction.pause:
        await commands.pause(printerId);
      case WearRpcAction.resume:
        await commands.resume(printerId);
      case WearRpcAction.stop:
        await commands.stop(printerId);
      case WearRpcAction.clearPlate:
        await commands.clearPlate(printerId);
        _plateGateAcknowledged?.call(printerId);
      case WearRpcAction.startNext:
        await QueueRepository(dio).startNextPending(printerId);
      case WearRpcAction.hmsClear:
        await commands.clearHmsErrors(printerId);
      case WearRpcAction.hmsAction:
        final printError = req.printError;
        final hmsAction = req.hmsAction;
        // Neither is recoverable here: the firmware matches on the code and the
        // route rejects anything that is not 8 or 16 hex digits, so a request
        // missing either was malformed before it left the watch.
        if (printError == null || hmsAction == null) {
          return WearRpcResponse.failure(req.id, 'bad-request');
        }
        await commands.executeHmsAction(
          printerId,
          printError: printError,
          action: hmsAction,
          jobId: req.jobId,
        );
      case WearRpcAction.plugOn:
      case WearRpcAction.plugOff:
        final plugId = req.plugId;
        if (plugId == null) {
          return WearRpcResponse.failure(req.id, 'bad-request');
        }
        await SmartPlugsRepository(dio).control(
          plugId,
          req.action == WearRpcAction.plugOn
              ? SmartPlugAction.on
              : SmartPlugAction.off,
        );
      case WearRpcAction.getFleet:
      case WearRpcAction.getServerVersion:
      case WearRpcAction.getPlug:
      case WearRpcAction.queueRead:
      case WearRpcAction.queueWrite:
      case WearRpcAction.queueDuplicate:
        throw StateError('unreachable'); // handled above
    }
    return WearRpcResponse.ok(req.id);
  }

  Future<WearRpcResponse> _runQueue(WearRpcRequest req, Dio dio) async {
    final args = req.args ?? const <String, dynamic>{};
    final op = WearQueueOp.values.asNameMap()[args['op']];
    // The action decides what may be repeated, so an op sent under another
    // action's name would be repeated by that one's rules.
    if (op == null || queueActionFor(op) != req.action) {
      return WearRpcResponse.failure(req.id, 'bad-request');
    }
    try {
      return WearRpcResponse.ok(req.id, await _queueFor(dio).run(op, args));
    } on FormatException {
      return WearRpcResponse.failure(req.id, 'bad-request');
    }
  }

  /// The raw JSON of the printer's card plug and of its status, which is left
  /// out when it cannot be read.
  Future<Map<String, dynamic>> _plug(Dio dio, int printerId) async {
    final res = await guard(() => dio.get<List<dynamic>>(Endpoints.smartPlugs));
    final rawById = <int, Map<String, dynamic>>{};
    final plugs = parseJsonList(res.data, (json) {
      final plug = SmartPlug.fromJson(json);
      rawById[plug.id] = json;
      return plug;
    });
    final plug = SmartPlug.forPrinterCard(plugs, printerId);
    if (plug == null) return const {};
    final status = await guardOrNull(
      () => dio.get<Map<String, dynamic>>(Endpoints.smartPlugStatus(plug.id)),
    );
    return {'plug': rawById[plug.id], 'status': ?status?.data};
  }

  /// Raw printers + statuses, same parallel fan-out as
  /// `PrintersRepository.fetchAll` but without parsing into models. A failed
  /// status fetch drops just that printer's status (offline card on the
  /// watch), never the whole fleet. Statuses come from the live WS cache when
  /// [_liveStatus] provides them — then a getFleet costs one REST call (the
  /// printer list) instead of 1+N.
  Future<Map<String, dynamic>> _fleet(Dio dio) async {
    final res = await guard(() => dio.get<List<dynamic>>(Endpoints.printers));
    final printers = (res.data ?? const [])
        .whereType<Map<String, dynamic>>()
        .toList();
    final statuses = await Future.wait(
      printers.map((p) async {
        final id = toIntOrNull(p['id']);
        if (id == null) return null;
        final live = _liveStatus?.call(id);
        if (live != null) return live;
        try {
          final s = await dio.get<Map<String, dynamic>>(
            Endpoints.printerStatus(id),
          );
          return s.data;
        } catch (_) {
          return null;
        }
      }),
    );
    // The watch cannot be left to ask the server itself: it may have no
    // connection of its own, and the plate-clear button turns on this. Out
    // beside the count below, since the watch gives the whole fleet 4 s.
    final plateGateRead = _queueFor(dio).plateGateFor([
      for (final s in statuses) s?['awaiting_plate_clear'] == true,
    ]);
    // A listener from the start: it is awaited only after the count.
    plateGateRead.ignore();
    // Waiting-to-print count for the watch's "start next" button. A failed
    // queue fetch just omits the key (unknown on the watch), same tolerance
    // as a failed status.
    int? queuePending;
    try {
      // Filtered server-side: a count is all the watch shows, and the
      // unfiltered endpoint answers with the entire print history.
      final items = await QueueRepository(dio).fetch(status: 'pending');
      // The filter is still applied here — a server that ignored the query
      // would otherwise turn the whole history into the watch's "waiting" count.
      queuePending = items
          .where((q) => q.statusKind == QueueItemStatusKind.pending)
          .length;
    } catch (_) {}
    return {
      'printers': [
        for (var i = 0; i < printers.length; i++)
          {
            'printer': printers[i],
            if (statuses[i] != null) 'status': statuses[i],
          },
      ],
      'queuePending': ?queuePending,
      'plateGate': ?await plateGateRead,
    };
  }
}
