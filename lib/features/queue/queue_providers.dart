import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/action_outcome.dart';
import '../../core/api/api_exceptions.dart';
import '../../core/models/available_filament.dart';
import '../../core/models/current_user.dart';
import '../../core/models/inventory_filament.dart';
import '../../core/models/printer.dart';
import '../../core/models/queue_access.dart';
import '../../core/models/queue_item.dart';
import '../../core/models/queue_todo.dart';
import '../../core/same_server.dart';
import '../../core/settings/server_settings.dart';
import '../../data/queue_repository.dart';
import '../../providers.dart';
import '../common/dash_async.dart';

final queueProvider =
    AsyncNotifierProvider.autoDispose<QueueNotifier, List<QueueItem>>(
      QueueNotifier.new,
    );

/// What is typed into the label filter (#3847), shared by the queue and its
/// history as the web's one field is.
final queueLabelQueryProvider =
    NotifierProvider.autoDispose<QueueLabelQueryNotifier, String>(
      QueueLabelQueryNotifier.new,
    );

class QueueLabelQueryNotifier extends Notifier<String> {
  @override
  String build() => '';

  void set(String query) => state = query;
}

/// The label filter in force: none on a server without labels, where a leftover
/// query would hide every job with no field on screen to clear it. The query is
/// watched either way, so it stays what the field shows.
final queueLabelFilterProvider = Provider.autoDispose<String>((ref) {
  final query = ref.watch(queueLabelQueryProvider).trim();
  return ref.watch(queueLabelProvider).orFalse ? query : '';
});

/// Print queue (M5). Shows only ACTIVE items (pending, scheduled, printing, paused)
/// sorted by `position` — history (completed/cancelled) lives in archive, not queue.
///
/// Reorder and delete are optimistic with rollback (M4's `ControlsNotifier` pattern):
/// UI responds immediately, error reverts change. Start/cancel change server state
/// (start triggers physical print!), so we fetch fresh list on success instead of guessing.
class QueueNotifier extends AsyncNotifier<List<QueueItem>> {
  @override
  Future<List<QueueItem>> build() async {
    // Rebuild on server profile change (different key/permissions). No profile
    // (e.g. right after "change server", before the router swaps to /setup) →
    // apiClientProvider throws, so short-circuit to an empty queue instead.
    final profile = ref.watch(serverProfileProvider);
    if (profile == null) return const [];
    final all = await ref.read(queueRepositoryProvider).fetchActive();
    return activeQueue(all);
  }

  /// Pull-to-refresh / refresh after mutation. Keeps previous list underneath
  /// (AsyncLoading with previous) so UI doesn't flicker with spinner.
  ///
  /// Also reloads [queueSkippedProvider] while something shows it: a resume
  /// banner has to follow the list it sits over. Only then — reading the
  /// notifier of an unwatched provider builds it, which is one request, and the
  /// refresh is a second, both thrown away a moment later.
  Future<void> refresh() async {
    final ref = this.ref;
    // Disposed with nobody watching (the edit screen refreshes a queue no tab
    // shows): the next reader builds a fresh list anyway.
    if (!ref.mounted) return;
    // No profile (mid server-change) → nothing to fetch; mirrors [build].
    if (ref.read(serverProfileProvider) == null) return;
    final mine = ++_refreshes;
    state = const AsyncLoading<List<QueueItem>>();
    final skipped = ref.exists(queueSkippedProvider)
        ? ref.read(queueSkippedProvider.notifier).refresh()
        : Future<void>.value();
    // The to-do list follows the queue the same way: it is what the queue waits on.
    final todo = ref.exists(queueTodoProvider)
        ? ref.read(queueTodoProvider.notifier).refresh()
        : Future<void>.value();
    final next = await AsyncValue.guard(
      () async =>
          activeQueue(await ref.read(queueRepositoryProvider).fetchActive()),
    );
    if (!ref.mounted) return;
    // A newer one is out, and its answer is the later truth.
    if (mine == _refreshes) state = next;
    await Future.wait([skipped, todo]);
  }

  /// Refreshes started, so that only the newest one's answer is kept.
  int _refreshes = 0;

  /// Optimistic reorder (drag&drop). Indices in `onReorderItem` convention from
  /// `ReorderableListView` — `newIndex` is already adjusted for removing from
  /// `oldIndex`, so insert without additional correction. Send SEQUENTIAL positions
  /// 1..N in new order to server — "bulk update positions" endpoint expects target
  /// values, and all items default to `position == 1` (verified live, see reorder in
  /// contract). Error → the dragged row goes back, see [_placedBack].
  ///
  /// One at a time: the payload is the whole list, so a second drag sent while
  /// the first is out would carry the first one's order to the server even if
  /// that one is refused. A drag meanwhile is dropped and the row snaps back.
  ///
  /// [shown] is the label filter's rows (#3847), and the indices then count
  /// among them. The hidden jobs keep their places: the shown ones swap among
  /// the positions they hold, as the web's `positionsFor` does.
  Future<ActionOutcome> reorder(
    int oldIndex,
    int newIndex, {
    bool Function(QueueItem item)? shown,
  }) async {
    final current = state.value;
    final rows = shown == null ? current : current?.where(shown).toList();
    // No rows are rendered while the queue is unloaded, so there was nothing
    // to drag: nothing was sent and there is nothing to report. Indices past
    // the end come from a list a poll shortened after it was drawn.
    if (current == null ||
        rows == null ||
        oldIndex == newIndex ||
        oldIndex < 0 ||
        newIndex < 0 ||
        oldIndex >= rows.length ||
        newIndex >= rows.length) {
      return ActionOutcome.ok;
    }
    final ref = this.ref;
    final repo = ref.read(queueRepositoryProvider);
    if (!_reorderingOn.add(repo)) return ActionOutcome.ok;

    final reordered = [...rows];
    final moved = reordered.removeAt(oldIndex);
    reordered.insert(newIndex, moved);
    var next = 0;
    final list = [
      for (final i in current)
        shown == null || shown(i) ? reordered[next++] : i,
    ];
    state = AsyncValue.data(list); // optimistic

    try {
      await repo.reorder(
        shown == null
            ? [
                for (var i = 0; i < list.length; i++)
                  (id: list[i].id, position: i + 1),
              ]
            : await _filteredPositions(repo, reordered),
      );
      // The rows here still hold their old `position`, which the Queue tab's
      // "position descending" and shortest-first ties sort by, and a poll asked
      // before the server had the drag may have put the old order back over it.
      // Read again either way.
      unawaited(_refreshAfter(repo));
      return ActionOutcome.ok;
    } catch (e) {
      final live = ref.mounted ? state.value : null;
      final row = live?.where((i) => i.id == moved.id).firstOrNull;
      // Gone meanwhile (deleted, finished): there is no row left to move. A
      // filtered drag shifted other rows too, which go back either way.
      if (live != null && shown != null) {
        state = AsyncValue.data(_shownBack(shown, current, live));
      } else if (row != null) {
        state = AsyncValue.data(_placedBack(row, current, live!));
      }
      if (e is! AppApiException) rethrow;
      return ActionOutcome.failed(e, action: 'queue.reorder');
    } finally {
      _reorderingOn.remove(repo);
    }
  }

  /// The server a drag is on its way to: one still out to the last server does
  /// not hold up this one.
  final _reorderingOn = <QueueRepository>{};

  /// The positions to send for a filtered drag, read fresh since a reorder
  /// leaves the rows here with their old `position`. The shown waiting rows swap
  /// among the positions they already hold, as the web does it. Where positions
  /// are shared (a pipeline run's jobs all get 0) a swap would change nothing,
  /// so every waiting row is numbered, the hidden ones keeping their places.
  Future<List<({int id, int position})>> _filteredPositions(
    QueueRepository repo,
    List<QueueItem> reordered,
  ) async {
    final waiting = [
      for (final i in activeQueue(await repo.fetchActive()))
        if (queuePrintingFirst(i) != 0) i,
    ];
    final held = {for (final i in waiting) i.id: i.position};
    final ids = [
      for (final i in reordered)
        if (held.containsKey(i.id)) i.id,
    ];
    if (held.values.toSet().length == held.length) {
      final slots = [for (final id in ids) held[id]!]..sort();
      return [
        for (var i = 0; i < ids.length; i++) (id: ids[i], position: slots[i]),
      ];
    }
    final moved = ids.toSet();
    var next = 0;
    return [
      for (final (i, row) in waiting.indexed)
        (id: moved.contains(row.id) ? ids[next++] : row.id, position: i + 1),
    ];
  }

  /// [rows] with the filtered ones in the order [before] had them.
  List<QueueItem> _shownBack(
    bool Function(QueueItem item) shown,
    List<QueueItem> before,
    List<QueueItem> rows,
  ) {
    final was = {for (final (i, item) in before.indexed) item.id: i};
    final back = rows.where(shown).toList()
      ..sort((a, b) {
        final byPrinting = queuePrintingFirst(
          a,
        ).compareTo(queuePrintingFirst(b));
        if (byPrinting != 0) return byPrinting;
        return (was[a.id] ?? before.length).compareTo(
          was[b.id] ?? before.length,
        );
      });
    var next = 0;
    return [for (final item in rows) shown(item) ? back[next++] : item];
  }

  /// [rows] with [item] moved to where [before] had it: just below the lowest
  /// of the rows that stood above it there. Only that one row moves — the rest
  /// keep the order they have *now*, so a delete, a reorder or a refresh that
  /// landed while the request was out survives its rollback.
  ///
  /// Not [activeQueue]: a reorder that succeeded leaves the rows' `position`
  /// fields as they were, so sorting by them would undo it.
  List<QueueItem> _placedBack(
    QueueItem item,
    List<QueueItem> before,
    List<QueueItem> rows,
  ) {
    final out = [...rows]..removeWhere((i) => i.id == item.id);
    // The neighbour walk is shared with the other two optimistic removals; only
    // the pin below is the queue's own.
    var at = restoredPositionOf(out, item, before, idOf: (i) => i.id);
    // Printing rows stay pinned on top whatever the rows around them did.
    final pinned = out.takeWhile((i) => queuePrintingFirst(i) == 0).length;
    at = queuePrintingFirst(item) == 0
        ? math.min(at, pinned)
        : math.max(at, pinned);
    return out..insert(at, item);
  }

  /// Optimistic delete (swipe-to-delete). Error → restore item.
  ///
  /// [logId] is the control the user touched: the swipe is one door, the
  /// overflow menu's removal is the other, and a failure that reports as the
  /// swipe from either would send anyone reading the log to the wrong widget.
  Future<ActionOutcome> delete(
    int itemId, {
    String logId = 'queue.swipe_delete',
  }) async {
    final current = state.value;
    if (current == null) return ActionOutcome.ok; // nothing rendered to swipe
    final ref = this.ref;

    final index = current.indexWhere((i) => i.id == itemId);

    if (index >= 0) state = AsyncValue.data([...current]..removeAt(index));
    try {
      await ref.read(queueRepositoryProvider).delete(itemId);
      return ActionOutcome.ok;
    } catch (e) {
      // Any failure puts the row back; only a refusal is an answer.
      final live = ref.mounted ? state.value : null;
      // A refresh that landed meanwhile already holds the row the server kept.
      if (index >= 0 && live != null && !live.any((i) => i.id == itemId)) {
        state = AsyncValue.data(_placedBack(current[index], current, live));
      }
      if (e is! AppApiException) rethrow;
      return ActionOutcome.failed(e, action: logId);
    }
  }

  /// Manually start item — triggers physical print. On success, fetch fresh list
  /// (status changes server-side).
  Future<ActionOutcome> start(int itemId) =>
      _serverAction((repo) => repo.start(itemId), 'queue.start');

  /// Cancel queue item. On success, refresh list.
  Future<ActionOutcome> cancel(int itemId) =>
      _serverAction((repo) => repo.cancel(itemId), 'queue.cancel');

  /// Stop the print a `printing` item is running, which also drops it from the
  /// queue — the only route that clears such a row. On success, refresh list.
  ///
  /// Not optimistic like [delete]: the server decides whether the row ends up
  /// `cancelled` or refuses outright, and the refreshed list is the answer.
  Future<ActionOutcome> stop(int itemId) =>
      _serverAction((repo) => repo.stop(itemId), 'queue.stop');

  /// The same [changes] on every item of [itemIds]
  /// (`PATCH /queue/bulk`). A success is not "all done": [result] says how many
  /// the server left alone. The list is reloaded on success.
  Future<({ActionOutcome outcome, QueueBulkResult? result})> bulkUpdate(
    List<int> itemIds,
    QueueBulkChanges changes,
  ) async {
    QueueBulkResult? result;
    final outcome = await _serverAction((repo) async {
      result = await repo.bulkUpdate(itemIds, changes);
    }, 'queue_bulk.apply');
    return (outcome: outcome, result: result);
  }

  /// Another copy of each of [items] at the end of the queue
  /// (`POST /queue/duplicate`). Only what the route can copy is sent, as the
  /// web does; [notCopied] adds those left out here to the ones the server
  /// skipped, because a 200 is not "all done". The list is reloaded on success.
  /// [logId] is the control that asked, in the `logTag` vocabulary: a row's
  /// action and the selection's bar are two different controls.
  Future<({ActionOutcome outcome, int added, int notCopied})> duplicate(
    List<QueueItem> items, {
    required String logId,
  }) async {
    final repo = ref.read(queueRepositoryProvider);
    _duplicatingOn.add(repo);
    try {
      return await _duplicate(items, logId: logId);
    } finally {
      _duplicatingOn.remove(repo);
    }
  }

  /// True while a copy request is in flight: a second tap meanwhile would add a
  /// second set of copies, so [duplicateQueueItems] ignores it.
  bool get duplicating =>
      _duplicatingOn.contains(ref.read(queueRepositoryProvider));
  final _duplicatingOn = <QueueRepository>{};

  Future<({ActionOutcome outcome, int added, int notCopied})> _duplicate(
    List<QueueItem> items, {
    required String logId,
  }) async {
    final copiable = [
      for (final item in items)
        if (item.canDuplicate) item.id,
    ];
    var notCopied = items.length - copiable.length;
    var added = 0;
    if (copiable.isEmpty) {
      return (outcome: ActionOutcome.ok, added: 0, notCopied: notCopied);
    }
    final repo = ref.read(queueRepositoryProvider);
    final outcome = await _serverAction((repo) async {
      final result = await repo.duplicate(copiable);
      added = result.created.length;
      notCopied += result.skipped;
    }, logId);
    // A list longer than one request goes in pieces, and an early piece may have
    // been copied before a later one failed: show what is there.
    if (!outcome.isOk &&
        copiable.length > QueueRepository.duplicateBatchLimit) {
      await _refreshAfter(repo);
    }
    return (outcome: outcome, added: added, notCopied: notCopied);
  }

  /// Clear the previous-print gate on [printerId] and restore the jobs it
  /// skipped (`POST /queue/printer/{id}/resume`). [restored] is how many came
  /// back, for the sentence the caller shows; both lists are reloaded on success.
  Future<({ActionOutcome outcome, int restored})> resumeAfterFailure(
    int printerId,
  ) async {
    var restored = 0;
    final outcome = await _serverAction((repo) async {
      restored = (await repo.resumeAfterFailure(printerId)).restored;
    }, 'queue.resume');
    return (outcome: outcome, restored: restored);
  }

  /// Clear the previous-print gate on every printer of [model]
  /// (`POST /queue/model/{model}/resume`); the waiting jobs it held then start
  /// on the next free one.
  Future<ActionOutcome> resumeModelAfterFailure(String model) => _serverAction(
    (repo) => repo.resumeModelAfterFailure(model),
    'queue.resume_model',
  );

  /// Persist a filament→AMS-slot mapping without starting (e.g. for items the
  /// queue may auto-dispatch later). On success, refresh list.
  Future<ActionOutcome> saveMapping(int itemId, List<int> mapping) =>
      _serverAction(
        (repo) => repo.setAmsMapping(itemId, mapping),
        'queue.save_mapping',
      );

  /// Put [item] on the indicated (free) printer and start it — triggers a
  /// physical print. See [QueueRepository.startOnPrinter], which also undoes the
  /// assignment when the start is refused. [amsMapping] (optional) sets the
  /// filament→AMS-slot mapping before starting; `-1` entries mean "auto". On
  /// success, refresh list.
  Future<ActionOutcome> startOnPrinter(
    QueueItem item,
    int printerId, {
    List<int>? amsMapping,
  }) => _serverAction(
    (repo) => repo.startOnPrinter(item, printerId, amsMapping: amsMapping),
    'queue.start_on_printer',
  );

  /// Run an arbitrary repository mutation, then refresh on success. Used by the
  /// Edit Queue Item screen, which builds its own `PATCH` body via
  /// [QueueRepository.updateItem]. Error → mapped [ActionOutcome].
  /// [logId] is the control the caller offered, so the seven mutations behind
  /// this notifier do not all report as one tag.
  Future<ActionOutcome> runOnRepository(
    Future<void> Function(QueueRepository repo) action,
    String logId,
  ) => _serverAction(action, logId);

  Future<ActionOutcome> _serverAction(
    Future<void> Function(QueueRepository repo) send,
    String logId,
  ) {
    final repo = ref.read(queueRepositoryProvider);
    return runAction(
      () => send(repo),
      logId: logId,
      onSuccess: () => _refreshAfter(repo),
    );
  }

  /// [refresh] for after a write sent through [repo].
  Future<void> _refreshAfter(QueueRepository repo) async {
    if (ref.stillOn(queueRepositoryProvider, repo)) await refresh();
  }
}

/// Refreshes [queueProvider] once this frame is built and then every [every],
/// for a screen that shows the queue outside its own tab. The provider outlives
/// such a screen (the nav badge keeps it), so what it holds may be old, or a
/// failure from before; one with an answer on its way needs no second request
/// beside it. The caller cancels the timer.
///
/// Not at once: the callers start it from `initState`, where a provider write
/// throws ([docs/20-riverpod-traps.md] §2), and `refresh` writes before it awaits.
Timer pollQueue(ProviderContainer providers, Duration every) {
  void refresh() {
    if (providers.read(queueProvider).isLoading) return;
    unawaited(providers.read(queueProvider.notifier).refresh());
  }

  final timer = Timer.periodic(every, (_) => refresh());
  WidgetsBinding.instance.addPostFrameCallback((_) {
    if (timer.isActive) refresh();
  });
  return timer;
}

/// The jobs the scheduler skipped, which is where a failed print's hold on a
/// printer shows (`gateBlockedPrinters`). A request of its own, because the
/// queue itself holds only what is waiting or printing ([QueueRepository.fetchActive]),
/// and one the screen makes only for a user who may resume: the route asks for
/// `queue:update_all`, as the web's banner does. A failed reload leaves the
/// banner as it was: an error has no place over a list that is otherwise fine.
final queueSkippedProvider =
    AsyncNotifierProvider.autoDispose<QueueSkippedNotifier, List<QueueItem>>(
      QueueSkippedNotifier.new,
    );

class QueueSkippedNotifier extends AsyncNotifier<List<QueueItem>> {
  @override
  Future<List<QueueItem>> build() {
    // Watched here, read in [_load]: a profile or a permission that changes
    // rebuilds the list, while a refresh only repeats the request.
    ref
      ..watch(serverProfileProvider)
      ..watch(permissionProvider(Permissions.queueUpdateAll));
    return _load();
  }

  Future<List<QueueItem>> _load() async {
    if (ref.read(serverProfileProvider) == null ||
        !ref.read(permissionProvider(Permissions.queueUpdateAll))) {
      return const [];
    }
    return ref.read(queueRepositoryProvider).fetch(status: 'skipped');
  }

  /// Keeps the banner on screen while the new answer is out.
  Future<void> refresh() async {
    final ref = this.ref;
    state = const AsyncLoading<List<QueueItem>>();
    final next = await AsyncValue.guard(_load);
    if (!ref.mounted) return;
    state = next;
  }
}

/// Candidate for target printer in "start next". Carries printer itself plus
/// whether it's currently online and has smart plug assigned — so UI can mark
/// OFFLINE printers (bambuddy will wake them before start).
typedef PrinterCandidate = ({Printer printer, bool online, bool hasPlug});

/// [queueAwaitingReview] for the signed-in user.
final awaitingReviewProvider = Provider.autoDispose<bool>(
  (ref) => queueAwaitingReview(
    reviewGate: ref.watch(queueReviewGateProvider).orFalse,
    me: ref.watch(currentUserProvider).value,
  ),
);

/// The job a Start is asked about: who queued it, and the printer it already
/// has.
typedef StartTarget = ({int? createdById, int? printerId});

/// [queueStartClaims] for this session.
final startClaimsJobProvider = Provider.family<bool, int?>(
  (ref, createdById) => queueStartClaims(
    createdById: createdById,
    authMode: ref.watch(serverProfileProvider)?.authMode,
    me: ref.watch(currentUserProvider).value,
  ),
);

/// [mayStartQueuedJob] for this session.
final mayStartQueueItemProvider = Provider.autoDispose
    .family<bool, StartTarget>(
      (ref, target) => mayStartQueuedJob(
        createdById: target.createdById,
        printerId: target.printerId,
        awaitingReview: ref.watch(awaitingReviewProvider),
        authMode: ref.watch(serverProfileProvider)?.authMode,
        me: ref.watch(currentUserProvider).value,
      ),
    );

/// Whether to offer Duplicate: the route needs `queue:create` and exists since
/// server 1.3.3. Hidden, not greyed, where it cannot work (the web greys it).
final mayDuplicateQueueProvider = Provider.autoDispose<bool>(
  (ref) =>
      ref.watch(queueDuplicateProvider).orFalse &&
      ref.watch(permissionProvider(Permissions.queueCreate)),
);

/// Filaments loaded on active printers of a model, for the Edit Queue Item
/// filament-override dropdowns. Keyed by `(model, location)` — location `''`
/// means no filter.
final availableFilamentsProvider = FutureProvider.autoDispose
    .family<List<AvailableFilament>, (String, String)>(
      (ref, key) => ref
          .watch(printersRepositoryProvider)
          .fetchAvailableFilaments(
            key.$1,
            location: key.$2.isEmpty ? null : key.$2,
          ),
    );

/// Whether the print form offers the inventory's colours (#3590): the server's
/// "Show inventory colours" is on, it runs the built-in inventory, and the
/// account holds both permissions the route takes. A server before it never sets
/// the flag.
final inventoryColoursOnProvider = Provider.autoDispose<bool>((ref) {
  final flags = ref.watch(serverUiFlagsProvider).value;
  return (flags?.settingBool('filament_override_inventory') ?? false) &&
      !(flags?.settingBool('spoolman_enabled') ?? false) &&
      ref.watch(permissionProvider(Permissions.inventoryRead)) &&
      ref.watch(permissionProvider(Permissions.queueCreate));
});

/// The inventory's colours, empty while they are not offered.
final inventoryFilamentsProvider =
    FutureProvider.autoDispose<List<InventoryFilament>>((ref) async {
      if (!ref.watch(inventoryColoursOnProvider)) return const [];
      return ref.watch(printersRepositoryProvider).fetchInventoryFilaments();
    });

/// Printers available to start next print on. Only exclude those ACTUALLY busy
/// (printing/paused) — OFFLINE printers stay in list because bambuddy will wake
/// them before start (with own smart plug or otherwise). Fetches printers + statuses
/// + plug map fresh on each call (autoDispose) because availability changes over time.
final availablePrintersProvider =
    FutureProvider.autoDispose<List<PrinterCandidate>>((ref) async {
      // The start flow reads this once, so nothing listens and the provider is
      // disposed at its first await: a `ref` use after it would throw.
      final plugs = ref.read(smartPlugsRepositoryProvider);
      final all = await ref.watch(printersRepositoryProvider).fetchAll();

      // Plug assignments are optional enrichment — their absence/failure can't block
      // printer selection, so treat error as "no plugs".
      Set<int> printersWithPlug = const {};
      try {
        final assigned = await plugs.fetchPlugs();
        printersWithPlug = {
          for (final plug in assigned)
            if ((plug.enabled ?? true) && plug.printerId != null)
              plug.printerId!,
        };
      } on AppApiException {
        // Leave empty set — no plug markings
      }

      return [
        for (final p in all)
          if (!(p.status?.isPrinting ?? false) &&
              !(p.status?.isPaused ?? false))
            (
              printer: p.printer,
              online: p.status?.connected ?? false,
              hasPlug: printersWithPlug.contains(p.printer.id),
            ),
      ];
    });

/// What the waiting queue needs a person for (#3615), read only while a screen
/// shows it and only where the server has the route. A failed reload keeps the
/// list as it was: an error has no place over what is otherwise fine. The
/// queue's own refresh reloads it ([QueueNotifier.refresh]), so it is as fresh
/// as the queue and has no timer of its own.
final queueTodoProvider =
    AsyncNotifierProvider.autoDispose<QueueTodoNotifier, QueueTodo>(
      QueueTodoNotifier.new,
    );

class QueueTodoNotifier extends AsyncNotifier<QueueTodo> {
  /// Bumped by every load, so an answer overtaken by a newer one is dropped: the
  /// build the screen opened with can still be out when a refresh comes and
  /// goes, and the older answer must not land on top of the newer.
  int _generation = 0;

  /// The newest generation whose answer reached [state] as a real list. A build
  /// older than it has been overtaken; one that merely sees a value in [state]
  /// has not, since a rebuild keeps the previous list there while it loads.
  int _answered = 0;

  /// The request of the newest generation. A build that fails after a refresh
  /// went out waits for it instead of flashing its own error over the list
  /// that refresh is about to bring.
  Future<QueueTodo>? _newest;

  /// Counts builds. Riverpod reuses this instance for a rebuild and drops the
  /// answer of a build that has been replaced, so a replaced build must not
  /// touch [_answered] or read [state] either.
  int _builds = 0;

  /// The server the list on screen came from: a failed reload keeps that list,
  /// but never over another server's.
  Object? _profile;

  @override
  Future<QueueTodo> build() async {
    // Watched here, read in [_load]: a profile that changes rebuilds the list,
    // a refresh only repeats the request. A plate changer's count moving is
    // news to it too.
    final profile = ref.watch(serverProfileProvider);
    ref.watch(platesChangedProvider);
    final sameServer = _profile == profile;
    _profile = profile;
    final mine = ++_builds;
    var generation = ++_generation;
    var request = _newest = _load();
    while (true) {
      try {
        final loaded = await request;
        if (mine != _builds) return QueueTodo.empty;
        // A refresh that started after this build has answered already: its list is
        // the newer one. When it has not, this answer stands until it does.
        if (generation < _answered) return state.requireValue;
        _answered = generation;
        return loaded;
      } on Object {
        if (mine != _builds) return QueueTodo.empty;
        // The same for a failure: it must not replace a list a newer refresh got.
        if (generation < _answered) return state.requireValue;
        // A refresh went out meanwhile: wait for it rather than flash this
        // failure over the list it is about to bring.
        final newer = _newest;
        if (generation < _generation &&
            newer != null &&
            !identical(newer, request)) {
          generation = _generation;
          request = newer;
          continue;
        }
        // A failed reload keeps the list that was on screen, as the class says.
        if (sameServer && state.hasValue && !state.hasError) {
          return state.requireValue;
        }
        rethrow;
      }
    }
  }

  Future<QueueTodo> _load() async {
    if (ref.read(serverProfileProvider) == null) return QueueTodo.empty;
    final repo = ref.read(queueRepositoryProvider);
    // A server known to lack the route is not asked.
    if (repo.todoCapability.observedAnswer == false) return QueueTodo.empty;
    return repo.fetchTodo();
  }

  /// Keeps the list on screen while the new answer is out.
  Future<void> refresh() async {
    final ref = this.ref;
    if (!ref.mounted) return;
    final generation = ++_generation;
    // With nothing to keep on screen (the first load failed) a retry shows its
    // spinner, or the button would look dead for as long as the request takes.
    if (state.value == null) state = const AsyncLoading<QueueTodo>();
    final request = _newest = _load();
    final next = await AsyncValue.guard(() => request);
    if (!ref.mounted || generation != _generation) return;
    // Read after the wait: the build this overlapped may have put a list there.
    final keep = state.value;
    if (!next.hasError) _answered = generation;
    state = next.hasError && keep != null ? AsyncData(keep) : next;
  }
}
