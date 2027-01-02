import 'dart:async';

import 'package:app_util/app_util.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/api/api_exceptions.dart';
import '../core/models/queue_item.dart';
import '../core/same_server.dart';
import '../core/watch/wear_queue_op.dart';
import '../features/queue/queue_removal.dart';
import '../l10n/app_localizations.dart';
import 'wear_providers.dart';
import 'wear_transport.dart';

/// One answer of [WearQueueOp.list].
class WearQueue {
  const WearQueue({
    this.items = const [],
    this.startable = const {},
    this.claims = const {},
    this.mayDuplicate = false,
    this.awaitingReview = false,
    this.plateGate = false,
    this.blocked = const [],
    this.blockedModels = const [],
  });

  factory WearQueue.fromJson(Map<String, dynamic> json) {
    Set<int> ids(Object? value) => value is List
        ? {for (final v in value) ?toIntOrNull(v)}
        : const <int>{};
    return WearQueue(
      items: activeQueue(parseJsonList(json['items'], QueueItem.fromJson)),
      startable: ids(json['startable']),
      claims: ids(json['claims']),
      mayDuplicate: json['mayDuplicate'] == true,
      awaitingReview: json['awaitingReview'] == true,
      plateGate: json['plateGate'] == true,
      blocked: parseJsonList(
        json['blocked'],
        (j) => (
          printerId: toInt(j['printerId']),
          name: '${j['name']}',
          skipped: toInt(j['skipped']),
        ),
      ),
      blockedModels: parseJsonList(
        json['blockedModels'],
        (j) => (model: '${j['model']}', waiting: toInt(j['waiting'])),
      ),
    );
  }

  /// Active jobs, printing first ([activeQueue]).
  final List<QueueItem> items;

  /// Jobs this session is offered Start on, and those a Start claims.
  final Set<int> startable;
  final Set<int> claims;

  final bool mayDuplicate;
  final bool awaitingReview;

  /// Whether the server holds a start until the plate is cleared.
  final bool plateGate;

  /// Printers and models a failed print is holding jobs on.
  final List<GateBlockedPrinter> blocked;
  final List<GateBlockedModel> blockedModels;

  /// The jobs that can be dragged: everything not printing.
  List<QueueItem> get waiting => [
    for (final i in items)
      if (i.statusKind != QueueItemStatusKind.printing) i,
  ];

  QueueItem? byId(int id) => items.where((i) => i.id == id).firstOrNull;

  WearQueue withItems(List<QueueItem> next) => WearQueue(
    items: next,
    startable: startable,
    claims: claims,
    mayDuplicate: mayDuplicate,
    awaitingReview: awaitingReview,
    plateGate: plateGate,
    blocked: blocked,
    blockedModels: blockedModels,
  );
}

/// The phone's queue screen refreshes at this rate.
const wearQueuePollInterval = Duration(seconds: 10);

/// The queue, read while a queue screen is up.
final wearQueueProvider =
    AsyncNotifierProvider.autoDispose<WearQueueNotifier, WearQueue>(
      WearQueueNotifier.new,
    );

class WearQueueNotifier extends AsyncNotifier<WearQueue> {
  /// Set while a row is being dragged, and while its new order is on the way:
  /// a poll would move the rows under the finger, or bring the old order back.
  bool _held = false;

  /// Bumped by every read and every reorder, so an answer overtaken by either
  /// is dropped.
  int _epoch = 0;

  @override
  Future<WearQueue> build() {
    // Watched: another server is another queue.
    ref.watch(wearTransportProvider);
    _epoch++;
    _held = false;
    final timer = Timer.periodic(wearQueuePollInterval, (_) {
      // Every relayed poll wakes the phone, so none behind a dark screen.
      final shown = WidgetsBinding.instance.lifecycleState;
      if (shown == null || shown == AppLifecycleState.resumed) refresh();
    });
    ref.onDispose(timer.cancel);
    return _read();
  }

  Future<WearQueue> _read() async => WearQueue.fromJson(
    await ref.read(wearTransportProvider).queueCall(WearQueueOp.list),
  );

  /// Keeps the list on screen when a read fails.
  Future<void> refresh() async {
    if (!ref.mounted || _held || state.isLoading) return;
    final epoch = ++_epoch;
    final next = await AsyncValue.guard(_read);
    if (!ref.mounted || _held || epoch != _epoch) return;
    if (next.hasError && state.hasValue) return;
    state = next;
  }

  void hold() {
    _held = true;
    _epoch++;
  }

  void release() => _held = false;

  /// Puts the waiting jobs in [waitingIds]' order: shown at once, sent as the
  /// phone sends it (every active job with its new place), and read back
  /// whatever the answer was.
  Future<void> reorder(List<int> waitingIds) async {
    final ref = this.ref;
    final current = state.value;
    if (current == null) return release();
    final byId = {for (final i in current.waiting) i.id: i};
    final moved = [for (final id in waitingIds) ?byId.remove(id)];
    final next = [
      for (final i in current.items)
        if (i.statusKind == QueueItemStatusKind.printing) i,
      ...moved,
      // A job [waitingIds] does not name keeps a place: the server is sent
      // every active job, or its positions would clash.
      ...byId.values,
    ];
    hold();
    state = AsyncData(current.withItems(next));
    final transport = ref.read(wearTransportProvider);
    try {
      await transport.queueCall(WearQueueOp.reorder, {
        'ids': [for (final i in next) i.id],
      });
    } catch (_) {
      if (ref.mounted) state = AsyncData(current);
      rethrow;
    } finally {
      // Not a drag begun meanwhile on another server.
      if (ref.mounted) release();
      if (this.ref.stillOn(wearTransportProvider, transport)) {
        unawaited(refresh());
      }
    }
  }
}

/// One queue command, then a fresh list. Throws what the transport threw.
final wearQueueActionsProvider = Provider.autoDispose<WearQueueActions>(
  (ref) => WearQueueActions(ref.watch(wearTransportProvider)),
);

class WearQueueActions {
  WearQueueActions(this._transport);

  final WearTransport _transport;

  Future<Map<String, dynamic>> run(
    WearQueueOp op, [
    Map<String, dynamic> args = const {},
  ]) => _transport.queueCall(op, args);
}

/// What went wrong with a queue request, in the phone queue's wording where the
/// server gave a reason.
String wearQueueError(AppLocalizations l10n, Object error) {
  final failure = switch (error) {
    AppApiException e => e,
    // The relay carries the code's name and the server's sentence.
    WearRelayRemoteError e => switch (AppErrorCode.values.asNameMap()[e.code]) {
      final code? => ApiException(code, detail: e.reason),
      null => null,
    },
    _ => null,
  };
  if (failure != null) return queueRefusal(l10n, failure);
  return switch (error) {
    WearRelayUnreachable() => l10n.wearPhoneUnreachable,
    WearRelayTimeout() => l10n.wearPhoneNoResponse,
    _ => l10n.ctrlFailed,
  };
}
