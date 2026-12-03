import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:app_diagnostics/app_diagnostics.dart';
import '../../core/models/queue_item.dart';
import '../../core/theme/dash_theme.dart';
import '../../l10n/app_localizations.dart';
import '../common/dash_async.dart';
import '../orders/orders_providers.dart';
import 'queue_actions.dart';
import 'queue_bulk_edit_screen.dart';
import 'queue_card.dart';
import 'queue_history.dart';
import 'queue_providers.dart';
import 'queue_removal.dart';
import 'queue_resume_banner.dart';
import 'queue_selection.dart';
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
    with SingleTickerProviderStateMixin {
  /// Auto-refresh frequency in foreground. Less frequent than Dashboard's roster
  /// (5s) — queue changes slower and fetch is heavier.
  static const _refreshInterval = Duration(seconds: 10);

  Timer? _timer;
  late final AppLifecycleListener _lifecycle;

  /// The queue and its history, the web's first and History tabs.
  late final TabController _tabs = TabController(length: 2, vsync: this)
    ..addListener(_tabSettled);
  int _shownTab = 0;
  bool get _onHistory => _tabs.index == 1;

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
    _stopTimer();
    _lifecycle.dispose();
    _tabs.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final t = DashTokens.of(context);
    final async = ref.watch(queueProvider);

    // Pending prints (excluding currently printing) — "start next" button
    // visibility depends on their presence.
    final items = async.value ?? const <QueueItem>[];
    final queued = [
      for (final i in items)
        if (i.statusKind != QueueItemStatusKind.printing) i,
    ];
    final firstQueued = queued.isEmpty ? null : queued.first;
    final selection = ref.watch(queueSelectionProvider);
    // The selection belongs to the queue tab: the history has nothing to pick.
    final selecting = selection.isNotEmpty && !_onHistory;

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
            tabs: [
              Tab(
                text: l10n.navQueue,
              ).tagged('queue.tab_queue', selected: !_onHistory),
              Tab(
                text: l10n.queueHistory,
              ).tagged('queue.tab_history', selected: _onHistory),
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
            ] else if (ref.watch(batchListingProvider).orFalse)
              IconButton(
                tooltip: l10n.ordersTitle,
                icon: const Icon(Icons.inventory_2_outlined),
                onPressed: () => context.push('/orders'),
              ).tagged('queue.orders'),
            if (queued.isNotEmpty && !_onHistory && !selecting)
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
                _onHistory ||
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
          child: TabBarView(
            controller: _tabs,
            children: [
              dashAsync(
                context,
                async,
                onRetry: () => ref.read(queueProvider.notifier).refresh(),
                data: (items) => RefreshIndicator(
                  onRefresh: () => ref.read(queueProvider.notifier).refresh(),
                  child: items.isEmpty
                      // Nothing to scroll, so the banners sit above the message.
                      ? Column(
                          children: [
                            const QueueResumeBanners(),
                            Expanded(
                              child: EmptyStateView(
                                message: l10n.queueEmpty,
                                icon: Icons.playlist_add_check,
                              ),
                            ),
                          ],
                        )
                      : _QueueList(items: items),
                ),
              ),
              const QueueHistoryView(),
            ],
          ),
        ),
      ),
    );
  }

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

class _QueueList extends ConsumerWidget {
  const _QueueList({required this.items});

  final List<QueueItem> items;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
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
            for (final it in pinned) QueueCard(item: it, pinned: true),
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
        ref.read(tourBeaconProvider)?.signal('queue.reorder');
        final messenger = ScaffoldMessenger.of(context);
        final result = await ref
            .read(queueProvider.notifier)
            .reorder(oldIndex + offset, newIndex + offset);
        snackQueueOutcome(messenger, result, l10n);
      },
      itemBuilder: (context, i) => QueueCard(
        key: ValueKey(reorderable[i].id),
        item: reorderable[i],
        dragIndex: i,
      ),
    );
  }
}
