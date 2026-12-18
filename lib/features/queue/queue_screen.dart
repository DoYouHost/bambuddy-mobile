import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/scheduler.dart' show SchedulerBinding, SchedulerPhase;

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:app_diagnostics/app_diagnostics.dart';
import 'package:app_util/app_util.dart';
import '../../core/models/queue_item.dart';
import '../../providers.dart';
import '../../core/theme/dash_theme.dart';
import '../../l10n/app_localizations.dart';
import '../common/dash_async.dart';
import '../orders/orders_providers.dart';
import 'queue_actions.dart';
import 'queue_bulk_edit_screen.dart';
import 'queue_card.dart';
import 'queue_history.dart';
import 'queue_order.dart';
import 'queue_providers.dart';
import 'queue_removal.dart';
import 'queue_resume_banner.dart';
import 'queue_selection.dart';
import 'queue_sort_menu.dart';
import 'queue_todo_view.dart';
import '../tour/tour_beacon.dart';

/// Print queue screen (M5): drag-to-reorder, swipe-to-delete with confirmation,
/// start/cancel actions. Shows only active items.
///
/// Queue has no WS and state changes outside app (e.g. print started from
/// printer/other client), so when screen is in foreground we fetch fresh list
/// periodically. Timer pauses in background (like Dashboard polling) because it's
/// unnecessary server hits — returning fetches fresh anyway.
class QueueScreen extends ConsumerStatefulWidget {
  const QueueScreen({super.key});

  @override
  ConsumerState<QueueScreen> createState() => _QueueScreenState();
}

class _QueueScreenState extends ConsumerState<QueueScreen>
    with TickerProviderStateMixin {
  /// Auto-refresh frequency in foreground. Less frequent than Dashboard's roster
  /// (5s) — queue changes slower and fetch is heavier.
  static const _refreshInterval = Duration(seconds: 10);

  Timer? _timer;
  late final AppLifecycleListener _lifecycle;

  /// Whether a card built now is part of the first screenful, which rises in.
  /// It closes a second after the list first has rows (the dashboard's rule), so
  /// a card that scrolls into view, a job that arrives on a refresh or a row that
  /// comes back after a failed reorder appears as it is.
  bool _entranceOpen = true;
  Timer? _entranceClosing;
  final _list = GlobalKey<_QueueListState>();
  static const _entranceWindow = Duration(seconds: 1);

  /// The label filter's text, held here so the field keeps it while the To do
  /// tab hides the field.
  final _labelText = TextEditingController();

  /// The queue and its history, the web's first and History tabs, and the To do
  /// tab (#3615) on a server that has it: three or two, so the controller is made
  /// again when the server's answer changes ([_syncTabs]).
  late TabController _tabs = _makeTabs(2, 0);
  bool _todoTab = false;
  int _shownTab = 0;
  bool get _onHistory => _tabs.index == 1;
  bool get _onQueue => _tabs.index == 0;

  TabController _makeTabs(int length, int index) => TabController(
    length: length,
    vsync: this,
    initialIndex: index.clamp(0, length - 1),
  )..addListener(_tabSettled);

  /// Controllers the bar has let go of and that wait for the frame to end: the
  /// bar that listened to one is rebuilt with the new one in this very frame.
  /// [dispose] takes what is left, so none outlives the screen.
  final _retired = <TabController>{};

  /// Gives the bar the tabs the server has.
  void _syncTabs({required bool todo}) {
    if (todo == _todoTab) return;
    final old = _tabs;
    final shown = _shownTab;
    _todoTab = todo;
    _tabs = _makeTabs(todo ? 3 : 2, old.index);
    _shownTab = _tabs.index;
    old.removeListener(_tabSettled);
    _retired.add(old);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_retired.remove(old)) old.dispose();
      // The index was clamped (the To do tab went while it was shown): the tab it
      // landed on is news, as when a tab is tapped.
      if (mounted && _visible && _tabs.index != shown) {
        unawaited(_refreshShown());
      }
    });
  }

  /// Whether the labels fit the bar as Material lays three tabs out, a third of
  /// the width each less the label padding. When they do not (a large text size,
  /// a long translation) the bar scrolls: tabs of their own width, which is
  /// never narrower than what they say. Two tabs never need it.
  bool _tabsFit(BuildContext context, AppLocalizations l10n, int todoCount) {
    final theme = Theme.of(context);
    final style =
        theme.tabBarTheme.labelStyle ??
        theme.textTheme.titleSmall ??
        const TextStyle();
    final room =
        MediaQuery.sizeOf(context).width / 3 - kTabLabelPadding.horizontal;
    double width(String s) => textWidth(context, s, style);
    // The count is a dense pill: its own text, the padding and the 1 dp outline.
    final todo =
        width(l10n.queueTodoTab) +
        (todoCount > 0
            ? DashSpace.sm +
                  textWidth(
                    context,
                    '$todoCount',
                    DashTokens.of(context).micro,
                  ) +
                  2 * DashSpace.sm +
                  2 * DashStroke.hairline
            : 0);
    const slack = 10.0;
    return [
      width(l10n.navQueue),
      width(l10n.queueHistory),
      todo,
    ].every((w) => w + slack <= room);
  }

  /// A tab just brought into view shows what is there now rather than waiting
  /// for the next tick: only the tab on screen is polled, so the other one has
  /// been standing still.
  void _tabSettled() {
    if (_tabs.indexIsChanging || _tabs.index == _shownTab) return;
    setState(() => _shownTab = _tabs.index);
    unawaited(_refreshShown());
    if (_visible) _startTimer();
  }

  /// Whether this tab's branch is the one currently shown — see
  /// [didChangeDependencies]. Starts false; the framework-guaranteed
  /// `didChangeDependencies` call right after `initState` sets it correctly
  /// before the first frame.
  bool _visible = false;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(
      onPause: _stopTimer,
      onResume: () {
        // Return to foreground on a different tab shouldn't resume polling
        // for a screen the user isn't looking at.
        if (!_visible) return;
        unawaited(_refreshShown());
        _startTimer();
      },
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // `StatefulShellRoute`'s IndexedStack keeps every branch mounted (see
    // `root_scaffold.dart`) so this timer would otherwise tick on the
    // foreground for the app's entire lifetime once the Queue tab was
    // visited once, even while another tab is shown. go_router wraps each
    // offstage branch in `TickerMode(enabled: false)` for exactly this kind
    // of gating.
    final visible = TickerMode.valuesOf(context).enabled;
    if (visible == _visible) return;
    _visible = visible;
    if (visible) {
      _startTimer();
    } else {
      _stopTimer();
    }
  }

  void _startTimer() {
    _timer?.cancel();
    _timer = Timer.periodic(
      _refreshInterval,
      (_) => unawaited(_refreshShown()),
    );
  }

  /// Only the tab on screen is polled: the history is most of what the server
  /// holds, and nobody is looking at it from the queue tab.
  Future<void> _refreshShown() => _onHistory
      ? ref.read(queueHistoryProvider.notifier).refresh()
      : ref.read(queueProvider.notifier).refresh();

  void _stopTimer() {
    _timer?.cancel();
    _timer = null;
  }

  @override
  void dispose() {
    _entranceClosing?.cancel();
    _stopTimer();
    _lifecycle.dispose();
    _labelText.dispose();
    _tabs.dispose();
    for (final retired in _retired) {
      retired.dispose();
    }
    _retired.clear();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final t = DashTokens.of(context);
    final async = ref.watch(queueProvider);
    // A drag counts rows in the order it began in. When anything that feeds the
    // list moves, adds, removes or pins a row, the card in the air and the row it
    // left would be in two places at once (`ReorderableListView` throws
    // `Duplicate GlobalKey` from its own key when the dragged card lands on
    // another index), and the drop would carry indices of an order the server no
    // longer holds. This runs when the data arrives, before the frame that would
    // build the clash: the drag's overlay is only taken down at once outside a
    // frame. Cancelling from the list's `didUpdateWidget` is too late.
    ref.listen(queueProvider, (_, _) => _cancelDragIfRowsMoved());
    ref.listen(queueLabelFilterProvider, (_, _) => _cancelDragIfRowsMoved());
    ref.listen(queueShortestFirstProvider, (_, _) => _cancelDragIfRowsMoved());
    ref.listen(queuePendingOrderProvider, (_, _) => _cancelDragIfRowsMoved());
    // A pick (a second finger's long press) hides the handles as well.
    ref.listen(queueSelectionProvider, (_, picked) {
      if (picked.isNotEmpty) _list.currentState?.cancelDrag();
    });
    // The server's own answer, settled by the route itself the first time it is
    // asked; a server that has none keeps the two tabs it always had.
    _syncTabs(todo: ref.watch(queueTodoSupportedProvider).orFalse);
    final todoCount = _todoTab
        ? ref.watch(queueTodoProvider).value?.count ?? 0
        : 0;

    // Pending prints (excluding currently printing) — "start next" button
    // visibility depends on their presence.
    final all = async.value ?? const <QueueItem>[];
    final filter = ref.watch(queueLabelFilterProvider);
    final items = _matching(all, filter);
    // From the first time the list is on screen with rows in it: a list that
    // fills while another tab is shown plays its entrance when it is first seen.
    if (_visible && _onQueue && items.isNotEmpty) {
      _entranceClosing ??= Timer(_entranceWindow, () {
        // Rebuilt, so that the list is told: a card built after this (a scroll,
        // a drag) reads the closed window and does not rise in.
        if (mounted) setState(() => _entranceOpen = false);
      });
    }
    final shortestFirst = ref.watch(queueShortestFirstProvider);
    final order = ref.watch(queuePendingOrderProvider);
    final queued = queuedInSchedulerOrder(items, shortestFirst: shortestFirst);
    final firstQueued = queued.isEmpty ? null : queued.first;
    final selection = ref.watch(queueSelectionProvider);
    // The selection belongs to the queue tab: the history has nothing to pick.
    final selecting = selection.isNotEmpty && _onQueue;

    return DashBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: dashAppBar(
          context,
          title: selecting
              ? l10n.queueSelectedCount(selection.length)
              : l10n.navQueue,
          leading: selecting
              ? logTag(
                  'queue.selection_clear',
                  IconButton(
                    icon: const Icon(Icons.close),
                    tooltip: l10n.cancel,
                    onPressed: ref.read(queueSelectionProvider.notifier).clear,
                  ),
                )
              : null,
          bottom: TabBar(
            controller: _tabs,
            isScrollable: _todoTab && !_tabsFit(context, l10n, todoCount),
            tabAlignment: _todoTab && !_tabsFit(context, l10n, todoCount)
                ? TabAlignment.start
                : TabAlignment.fill,
            tabs: [
              Tab(
                text: l10n.navQueue,
              ).tagged('queue.tab_queue', selected: _onQueue),
              Tab(
                text: l10n.queueHistory,
              ).tagged('queue.tab_history', selected: _onHistory),
              if (_todoTab)
                Tab(
                  child: Semantics(
                    label: l10n.queueTodoTabLabel(todoCount),
                    excludeSemantics: true,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(l10n.queueTodoTab),
                        if (todoCount > 0) ...[
                          const SizedBox(width: DashSpace.sm),
                          DashPill(
                            label: '$todoCount',
                            accent: t.warning,
                            accentInk: t.warningInk,
                            dense: true,
                            rolling: true,
                          ),
                        ],
                      ],
                    ),
                  ),
                ).tagged('queue.tab_todo', selected: _tabs.index == 2),
            ],
          ),
          actions: [
            if (selecting) ...[
              logTag(
                'queue.select_all',
                IconButton(
                  icon: const Icon(Icons.select_all),
                  tooltip: l10n.queueSelectAll,
                  onPressed: () =>
                      ref.read(queueSelectionProvider.notifier).selectAll([
                        for (final i in items)
                          if (queueItemSelectable(i)) i.id,
                      ]),
                ),
              ),
              if (ref.watch(mayDuplicateQueueProvider) &&
                  items.any((i) => selection.contains(i.id) && i.canDuplicate))
                logTag(
                  'queue.bulk_duplicate',
                  IconButton(
                    icon: const Icon(Icons.content_copy_outlined),
                    tooltip: l10n.queueDuplicate,
                    onPressed: () => _bulkDuplicate(selection),
                  ),
                ),
              if (ref.watch(mayBulkEditQueueProvider))
                logTag(
                  'queue.bulk_edit',
                  IconButton(
                    icon: const Icon(Icons.edit_note),
                    tooltip: l10n.queueBulkEdit,
                    onPressed: () => _bulkEdit(selection),
                  ),
                ),
            ] else ...[
              if (_onQueue) const QueueSortMenu(),
              if (ref.watch(batchListingProvider).orFalse)
                IconButton(
                  tooltip: l10n.ordersTitle,
                  icon: const Icon(Icons.inventory_2_outlined),
                  onPressed: () => context.push('/orders'),
                ).tagged('queue.orders'),
            ],
            if (queued.isNotEmpty && _onQueue && !selecting)
              Padding(
                padding: const EdgeInsets.only(right: DashSpace.lg),
                child: Center(
                  child: DashPill(
                    label: '${queued.length}',
                    accent: t.accentGreen,
                    accentInk: t.accentGreenInk,
                  ),
                ),
              ),
          ],
        ),
        floatingActionButton:
            firstQueued == null ||
                !_onQueue ||
                selecting ||
                !ref.watch(
                  mayStartQueueItemProvider((
                    createdById: firstQueued.createdById,
                    printerId: firstQueued.printerId,
                  )),
                )
            ? null
            : logTag(
                'queue.start_next',
                FloatingActionButton.extended(
                  onPressed: () => _startNext(context, ref, firstQueued, l10n),
                  backgroundColor: t.accentGreen,
                  foregroundColor: t.onAccent,
                  icon: const Icon(Icons.play_arrow),
                  label: Text(l10n.queueStartNext),
                ),
              ),
        body: RefreshWhenShown(
          onRefresh: _refreshShown,
          child: Column(
            children: [
              // Over the queue and its history, which it narrows; the To do tab
              // is not a list of jobs to narrow.
              if ((_onQueue || _onHistory) &&
                  ref.watch(queueLabelProvider).orFalse)
                DashSearchBarBody(
                  child: DashSearchField(
                    id: 'queue.label_filter',
                    controller: _labelText,
                    hintText: l10n.queueLabelFilterHint,
                    onChanged: ref.read(queueLabelQueryProvider.notifier).set,
                  ),
                ),
              Expanded(
                child: TabBarView(
                  controller: _tabs,
                  children: [
                    dashAsync(
                      context,
                      async,
                      onRetry: () => ref.read(queueProvider.notifier).refresh(),
                      data: (all) => RefreshIndicator(
                        onRefresh: () =>
                            ref.read(queueProvider.notifier).refresh(),
                        child: items.isEmpty
                            // Nothing to scroll, so the banners sit above the message.
                            ? Column(
                                children: [
                                  const QueueResumeBanners(),
                                  Expanded(
                                    child: EmptyStateView(
                                      message: all.isEmpty
                                          ? l10n.queueEmpty
                                          : l10n.noSearchResults(filter),
                                      icon: Icons.playlist_add_check,
                                    ),
                                  ),
                                ],
                              )
                            : _QueueList(
                                key: _list,
                                entering: _entranceOpen,
                                dragEnabled: _held == null,
                                items: _drawn =
                                    _held ??
                                    arrangeQueue(
                                      items,
                                      order,
                                      shortestFirst: shortestFirst,
                                    ),
                                filter: filter,
                                // Dragging a row only means something in the
                                // server's own order.
                                manual: _drawnManual =
                                    _held != null ||
                                    queueOrderIsManual(
                                      order,
                                      shortestFirst: shortestFirst,
                                    ),
                              ),
                      ),
                    ),
                    const QueueHistoryView(),
                    if (_todoTab) const QueueTodoView(),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// The rows the list was last built with, which a drag in progress counts in.
  List<QueueItem> _drawn = const [];
  bool _drawnManual = true;

  /// The rows a frame keeps while a drag is cancelled after it, see
  /// [_cancelDragIfRowsMoved]; only ever held in an order that can be dragged.
  List<QueueItem>? _held;

  /// The rows the list would be built with now, by what the providers hold.
  List<QueueItem> _rowsNow() => arrangeQueue(
    _matching(
      ref.read(queueProvider).value ?? const <QueueItem>[],
      ref.read(queueLabelFilterProvider),
    ),
    ref.read(queuePendingOrderProvider),
    shortestFirst: ref.read(queueShortestFirstProvider),
  );

  /// Cancels the drag when the rows it counts in moved, or when dragging no
  /// longer means anything: another order took the handles away, and the card in
  /// the air would follow the finger until it was dropped and thrown back.
  void _cancelDragIfRowsMoved() {
    // No handles are drawn in another order: there is no drag to cancel, and
    // the drag a change of order cancelled was cancelled when it was made.
    if (!_drawnManual) return;
    final manual = queueOrderIsManual(
      ref.read(queuePendingOrderProvider),
      shortestFirst: ref.read(queueShortestFirstProvider),
    );
    if (manual && _sameQueueRows(_drawn, _rowsNow())) return;
    final list = _list.currentState;
    if (list == null) return;
    // A derived provider tells its listeners from inside a frame, and the drag's
    // overlay is only taken down after that frame (`OverlayEntry.remove` defers
    // the overlay's rebuild while a frame is being built): rows that move now
    // would meet the card in the air under the same key. This frame keeps the
    // rows it knows, and the next one gets the new ones.
    if (SchedulerBinding.instance.schedulerPhase ==
        SchedulerPhase.persistentCallbacks) {
      if (_held == null) {
        _held = _drawn;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          _list.currentState?.cancelDrag();
          if (mounted) setState(() => _held = null);
        });
      }
      return;
    }
    list.cancelDrag();
  }

  static List<QueueItem> _matching(List<QueueItem> items, String filter) =>
      filter.isEmpty
      ? items
      : [
          for (final i in items)
            if (queueLabelMatches(i.label, filter)) i,
        ];

  /// Opens the bulk edit for what is picked, in the queue's order. The picks
  /// are dropped only once something was applied: a refused edit keeps them, so
  /// the user can change one setting and send it again.
  Future<void> _bulkEdit(Set<int> picked) async {
    final items = ref.read(queueProvider).value ?? const <QueueItem>[];
    final ids = [
      for (final i in items)
        if (picked.contains(i.id)) i.id,
    ];
    if (ids.isEmpty) return;
    final applied = await openQueueBulkEdit(context, ids);
    if (applied && mounted) ref.read(queueSelectionProvider.notifier).clear();
  }

  /// Copies what is picked, in the queue's order, and drops the picks once the
  /// copies are made: the web clears its selection the same way.
  Future<void> _bulkDuplicate(Set<int> picked) {
    final items = ref.read(queueProvider).value ?? const <QueueItem>[];
    return duplicateQueueItems(
      context,
      ref,
      [
        for (final i in items)
          if (picked.contains(i.id)) i,
      ],
      AppLocalizations.of(context),
      logId: 'queue.bulk_duplicate',
      // The request outlives the screen when the user leaves meanwhile.
      onDone: () {
        if (mounted) ref.read(queueSelectionProvider.notifier).clear();
      },
    );
  }

  /// FAB "start next" — delegates to the shared start flow (assign a printer if
  /// the item has none, then filament mapping, then start).
  Future<void> _startNext(
    BuildContext context,
    WidgetRef ref,
    QueueItem item,
    AppLocalizations l10n,
  ) => startQueueItem(context, ref, item, l10n);
}

bool _isPrinting(QueueItem i) => i.statusKind == QueueItemStatusKind.printing;

/// Whether a drag over [a] still means the same thing over [b]: the same
/// waiting rows in the same order, below the same number of printing jobs. The
/// printing ones sit in the header, so their own order is not the drag's.
bool _sameQueueRows(List<QueueItem> a, List<QueueItem> b) {
  List<int> waiting(List<QueueItem> rows) => [
    for (final i in rows)
      if (!_isPrinting(i)) i.id,
  ];
  return a.length == b.length &&
      a.where(_isPrinting).length == b.where(_isPrinting).length &&
      listEquals(waiting(a), waiting(b));
}

class _QueueList extends ConsumerStatefulWidget {
  const _QueueList({
    super.key,
    required this.items,
    required this.filter,
    required this.manual,
    required this.entering,
    required this.dragEnabled,
  });

  /// Whether the cards rise in as they are built: the first screenful only.
  final bool entering;

  /// What the label filter lets through, in the order it is drawn.
  final List<QueueItem> items;
  final String filter;

  /// Whether a row can be dragged: [items] are in the server's own order.
  final bool manual;

  /// Whether a finger on a handle may start a drag; off for the one frame that
  /// holds old rows.
  final bool dragEnabled;

  @override
  ConsumerState<_QueueList> createState() => _QueueListState();
}

class _QueueListState extends ConsumerState<_QueueList> {
  /// The cards that changed side on the last update, by id, with the side they
  /// came from (true: the pinned header). A job that starts printing leaves the
  /// list for the header in one frame and is built again there; this is what lets
  /// the new card start its border from the old colour, so it goes from grey to
  /// green instead of appearing green.
  ///
  /// A key that carried the card across was tried and dropped: a refresh that
  /// lands while a card is being dragged can put the same card in the header and
  /// in the drag overlay in one frame, and a global key cannot be in two places.
  final _moved = <int, bool>{};

  /// The reorderable list the items sit in, kept to cancel a drag with.
  SliverReorderableListState? _reorder;

  @override
  void didUpdateWidget(_QueueList old) {
    super.didUpdateWidget(old);
    // A finger that touched a handle after the refresh arrived and before this
    // frame holds an index of the rows it replaced.
    if (!widget.manual || !_sameQueueRows(old.items, widget.items)) {
      cancelHandlePointers();
    }
    _moved.clear();
    final before = {for (final i in old.items) i.id: _isPrinting(i)};
    for (final i in widget.items) {
      final was = before[i.id];
      if (was != null && was != _isPrinting(i)) _moved[i.id] = was;
    }
    // Only for the frame that builds the moved cards: a card built later (one
    // that scrolls back into view) did not move, and would play the change again.
    if (_moved.isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _moved.clear());
    }
  }

  /// Cancels the drag in progress, if there is one, and puts the row back.
  void cancelDrag() {
    final list = _reorder;
    if (list != null && list.mounted) list.cancelReorder();
    cancelHandlePointers();
    // Until the frame that builds what this was cancelled for, the handles on
    // screen still count the old rows: a finger that lands on one and moves
    // would start a drag over them.
    blockHandlesForAFrame();
  }

  @override
  Widget build(BuildContext context) {
    final items = widget.items;
    final filter = widget.filter;
    final manual = widget.manual;
    final l10n = AppLocalizations.of(context);
    // Printing pinned on top (non-reorderable, outside ReorderableListView);
    // rest is reorderable. Shift reorder indices by pinned count because
    // notifier operates on full active list (printing + rest).
    final pinned = [
      for (final i in items)
        if (i.statusKind == QueueItemStatusKind.printing) i,
    ];
    final reorderable = [
      for (final i in items)
        if (i.statusKind != QueueItemStatusKind.printing) i,
    ];
    final offset = pinned.length;

    // The resume banners and the printing cards are the list's header, so they
    // scroll away with it: with several printers running, fixed rows would take
    // the whole screen. The top inset goes above them, not into the list: inside
    // the list it also sat between the printing card and the next one, which
    // made that one gap twice the others.
    return ReorderableListView.builder(
      header: Padding(
        padding: const EdgeInsets.only(top: DashSpace.sm),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const QueueResumeBanners(),
            for (var n = 0; n < pinned.length; n++)
              _rise(
                n,
                pinned[n].id,
                QueueCard(
                  item: pinned[n],
                  pinned: true,
                  wasPinned: _moved[pinned[n].id],
                ),
              ),
          ],
        ),
      ),
      padding: const EdgeInsets.only(bottom: DashSpace.sm),
      physics: const AlwaysScrollableScrollPhysics(),
      // No default long-press drag — reorder only via the explicit handle left
      // of the picture.
      buildDefaultDragHandles: false,
      itemCount: reorderable.length,
      onReorderItem: (oldIndex, newIndex) async {
        // A drag that began while the list was still in the server's order
        // outlives a rebuild that took the handles away, and its indices count
        // rows in an order the server does not hold.
        if (!manual) return;
        ref.read(tourBeaconProvider)?.signal('queue.reorder');
        final messenger = ScaffoldMessenger.of(context);
        final result = await ref
            .read(queueProvider.notifier)
            .reorder(
              oldIndex + offset,
              newIndex + offset,
              shown: filter.isEmpty
                  ? null
                  : (item) => queueLabelMatches(item.label, filter),
            );
        snackQueueOutcome(messenger, result, l10n);
      },
      itemBuilder: (context, i) {
        _reorder = SliverReorderableList.maybeOf(context);
        return _rise(
          offset + i,
          reorderable[i].id,
          QueueCard(
            key: ValueKey(reorderable[i].id),
            wasPinned: _moved[reorderable[i].id],
            item: reorderable[i],
            dragIndex: manual ? i : null,
            dragEnabled: widget.dragEnabled,
          ),
        );
      },
    );
  }

  /// [card] as the list's [place]th, rising in while the entrance is open. The
  /// wrapper holds the key the reorderable list finds a row by. A card that only
  /// changed side was on screen already and does not rise.
  Widget _rise(int place, int id, Widget card) => DashRiseIn(
    key: ValueKey(id),
    play: widget.entering && !_moved.containsKey(id),
    delay: DashMotion.stagger * math.min(place, _entranceStaggered),
    child: card,
  );

  /// Cards past this place arrive with the last staggered one, so a long queue
  /// does not make the bottom of the screen wait.
  static const _entranceStaggered = 5;
}
