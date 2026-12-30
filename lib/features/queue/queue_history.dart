import 'package:app_diagnostics/app_diagnostics.dart';
import 'package:app_util/app_util.dart';
import 'package:clock/clock.dart';
import 'package:flutter/foundation.dart' show mergeSort;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/action_outcome.dart';
import '../../core/api/api_exceptions.dart';
import '../../core/app_context.dart';
import '../../core/format/datetime_format.dart';
import '../../core/format/duration_format.dart';
import '../../core/format/relative_time.dart';
import '../../core/models/current_user.dart';
import '../../core/models/json_utils.dart';
import '../../core/models/queue_access.dart';
import '../../core/models/queue_item.dart';
import '../../core/theme/dash_theme.dart';
import '../../l10n/app_localizations.dart';
import '../../providers.dart';
import '../common/queue_preheat_view.dart';
import '../common/color_dot.dart';
import '../common/dash_async.dart';
import '../common/search_debouncer.dart';
import 'color_substitution_chip.dart';
import 'queue_edit_screen.dart';
import 'queue_item_view.dart';
import 'queue_providers.dart';
import 'queue_removal.dart';

/// The share of a row a time may take and still sit beside the name.
const _timeBesideShare = 0.35;

/// The queue's History tab, as the web's `QueuePage.tsx` (`HistorySection`,
/// `CompactHistoryRow`) shows it: every finished, failed, skipped and
/// cancelled item, why it failed, and a way to queue it again.

enum QueueHistorySort { date, name, printer }

typedef QueueHistoryOrder = ({QueueHistorySort by, bool ascending});

/// The history's order, kept across launches as the web keeps it
/// (`queue.historySortBy`, `queue.historySortAsc`). Newest first by default.
final queueHistoryOrderProvider =
    NotifierProvider<QueueHistoryOrderNotifier, QueueHistoryOrder>(
      QueueHistoryOrderNotifier.new,
    );

class QueueHistoryOrderNotifier extends Notifier<QueueHistoryOrder> {
  static const _byKey = 'queue.history_sort_by';
  static const _ascendingKey = 'queue.history_sort_asc';

  @override
  QueueHistoryOrder build() {
    final prefs = ref.watch(sharedPreferencesProvider);
    final by = prefs.getString(_byKey);
    return (
      by: enumByName(QueueHistorySort.values, by) ?? QueueHistorySort.date,
      ascending: prefs.getBool(_ascendingKey) ?? false,
    );
  }

  void set(QueueHistoryOrder order) {
    state = order;
    final prefs = ref.read(sharedPreferencesProvider);
    prefs.setString(_byKey, order.by.name);
    prefs.setBool(_ascendingKey, order.ascending);
  }
}

/// What the History tab draws: [items] in [serverOrdered] order (or to be
/// sorted here, from an older server), the first [limit] of [total] shown.
typedef QueueHistoryState = ({
  List<QueueItem> items,
  int total,
  bool serverOrdered,
  int limit,
  // The label filter these rows were asked under: what clearing them sends.
  String label,
});

final queueHistoryProvider =
    AsyncNotifierProvider.autoDispose<QueueHistoryNotifier, QueueHistoryState>(
      QueueHistoryNotifier.new,
    );

/// The history a page at a time, as the web reads it since #2960: "show more"
/// asks for a longer first page rather than the next one, so a batch on it
/// keeps every run. An older server sends everything and is paged here.
class QueueHistoryNotifier extends AsyncNotifier<QueueHistoryState> {
  int _limit = QueueHistoryView.pageSize;

  /// The label filter the history is asked under: what was typed once the typing
  /// paused, so a refresh or "show more" meanwhile keeps the rows' own.
  String _label = '';

  /// Bumped by every load, so an answer overtaken by a newer one is dropped.
  int _generation = 0;

  @override
  Future<QueueHistoryState> build() {
    ref.watch(queueRepositoryProvider);
    // The server filters the history, so a new filter is a new first page, asked
    // once the typing pauses, as on the web. The queue narrows at once.
    final typing = SearchDebouncer(const Duration(milliseconds: 300));
    ref.onDispose(typing.dispose);
    ref.listen(
      queueLabelFilterProvider,
      (_, filter) => typing.run(filter, (typed) {
        if (typed != _label) ref.invalidateSelf();
      }),
    );
    _label = ref.read(queueLabelFilterProvider);
    _limit = QueueHistoryView.pageSize;
    _generation++;
    // A new order starts again from one page (#2682 on the web). Only the
    // server's own order needs a new answer; an older server's is sorted here.
    // A rebuild, not a refresh: the build still out for the old order would
    // otherwise land after the new answer and replace it.
    ref.listen(queueHistoryOrderProvider, (_, _) {
      final shown = state.value;
      if (shown != null && !shown.serverOrdered) {
        _limit = QueueHistoryView.pageSize;
        state = AsyncData(_withLimit(shown));
      } else {
        ref.invalidateSelf();
      }
    });
    return _load();
  }

  /// Keeps the rows on screen while the new answer is out.
  Future<void> refresh() async {
    final ref = this.ref;
    final generation = ++_generation;
    state = const AsyncLoading<QueueHistoryState>();
    final next = await AsyncValue.guard(_load);
    if (ref.mounted && generation == _generation) state = next;
  }

  /// One more page.
  Future<void> showMore() async {
    _limit += QueueHistoryView.pageSize;
    final shown = state.value;
    if (shown != null && !shown.serverOrdered) {
      state = AsyncData(_withLimit(shown));
      return;
    }
    await refresh();
  }

  /// [s] with the current limit, from an older server's rows already here; an
  /// answer still out was asked with the old limit and no longer counts.
  QueueHistoryState _withLimit(QueueHistoryState s) {
    _generation++;
    return (
      items: s.items,
      total: s.total,
      serverOrdered: s.serverOrdered,
      limit: _limit,
      label: s.label,
    );
  }

  Future<QueueHistoryState> _load() async {
    final order = ref.read(queueHistoryOrderProvider);
    // Taken before the await: the answer is for the page that was asked for.
    final limit = _limit;
    final label = _label;
    final page = await ref
        .read(queueRepositoryProvider)
        .fetchHistoryPage(
          sortBy: order.by.name,
          reverse: order.ascending,
          limit: limit,
          label: label,
        );
    return (
      items: page.items,
      total: page.total,
      serverOrdered: page.serverOrdered,
      limit: limit,
      label: label,
    );
  }
}

/// `historyItems`: newest first by the time each finished (else was queued),
/// or by name or printer. Stable, as the browser's sort is, so ties keep the
/// server's order.
List<QueueItem> sortQueueHistory(
  List<QueueItem> items,
  QueueHistoryOrder order,
) {
  int text(String? a, String? b) => compareIgnoringCase(a ?? '', b ?? '');
  int millis(QueueItem i) =>
      (i.completedAt ?? i.createdAt)?.millisecondsSinceEpoch ?? 0;
  final sorted = [...items];
  mergeSort(
    sorted,
    compare: (a, b) {
      final cmp = switch (order.by) {
        QueueHistorySort.name => text(
          a.archiveName ?? a.libraryFileName,
          b.archiveName ?? b.libraryFileName,
        ),
        QueueHistorySort.printer => text(a.printerName, b.printerName),
        QueueHistorySort.date => millis(b) - millis(a),
      };
      return order.ascending ? -cmp : cmp;
    },
  );
  return sorted;
}

/// One line of the history: an item, or every item of one batch.
typedef QueueHistoryRow = ({
  QueueItem? item,
  int? batchId,
  String? batchName,
  List<QueueItem> batch,
});

/// The rows the first [visible] items make (`HistorySection`): an item of a
/// batch stands for the whole batch, at the place its first item sorts to, and
/// carries every sibling — shown or not yet.
List<QueueHistoryRow> queueHistoryRows(List<QueueItem> sorted, int visible) {
  final rows = <QueueHistoryRow>[];
  final seen = <int>{};
  for (final item in sorted.take(visible)) {
    final batchId = item.batchId;
    if (batchId == null) {
      rows.add((item: item, batchId: null, batchName: null, batch: const []));
      continue;
    }
    if (!seen.add(batchId)) continue;
    rows.add((
      item: null,
      batchId: batchId,
      batchName: item.batchName,
      batch: [
        for (final s in sorted)
          if (s.batchId == batchId) s,
      ],
    ));
  }
  return rows;
}

/// The History tab's body.
class QueueHistoryView extends ConsumerStatefulWidget {
  const QueueHistoryView({super.key});

  /// `HISTORY_PAGE_SIZE`: rows drawn at first, and added per "show more".
  static const pageSize = 50;

  @override
  ConsumerState<QueueHistoryView> createState() => _QueueHistoryViewState();
}

class _QueueHistoryViewState extends ConsumerState<QueueHistoryView> {
  /// Batches start folded, as on the web.
  final Set<int> _expanded = {};

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final async = ref.watch(queueHistoryProvider);
    final order = ref.watch(queueHistoryOrderProvider);
    final notifier = ref.read(queueHistoryProvider.notifier);
    Future<void> refresh() => notifier.refresh();

    return dashAsync(
      context,
      async,
      onRetry: refresh,
      data: (history) {
        if (history.items.isEmpty) {
          return RefreshIndicator(
            onRefresh: refresh,
            child: EmptyStateView(
              message: history.label.isEmpty
                  ? l10n.queueHistoryEmpty
                  : l10n.noSearchResults(history.label),
              icon: Icons.format_list_numbered,
            ),
          );
        }
        final sorted = history.serverOrdered
            ? history.items
            : sortQueueHistory(history.items, order);
        final rows = queueHistoryRows(sorted, history.limit);
        return RefreshIndicator(
          onRefresh: refresh,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(
              DashSpace.gutter,
              DashSpace.sm,
              DashSpace.gutter,
              DashSpace.xxl,
            ),
            children: [
              _Header(
                items: sorted,
                total: history.total,
                label: history.label,
              ),
              const SizedBox(height: DashSpace.md),
              for (final row in rows)
                Padding(
                  padding: const EdgeInsets.only(bottom: DashSpace.sm),
                  child: row.item != null
                      ? _HistoryRow(item: row.item!)
                      : _BatchRow(
                          row: row,
                          expanded: _expanded.contains(row.batchId),
                          onToggle: () => setState(() {
                            if (!_expanded.remove(row.batchId)) {
                              _expanded.add(row.batchId!);
                            }
                          }),
                        ),
                ),
              if (history.total > history.limit) ...[
                const SizedBox(height: DashSpace.sm),
                Center(
                  child: OutlinedButton(
                    onPressed: notifier.showMore,
                    child: Text(l10n.queueHistoryShowMore),
                  ).tagged('queue_history.show_more'),
                ),
                const SizedBox(height: DashSpace.xs),
                Center(
                  child: Text(
                    // Only drawn while there are more, so every visible row is shown.
                    l10n.queueHistoryShowing(history.limit, history.total),
                    style: DashTokens.of(context).micro,
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}

/// "History (12 items)", the order, and clearing it all.
class _Header extends ConsumerWidget {
  const _Header({
    required this.items,
    required this.total,
    required this.label,
  });

  /// What is loaded: the whole history from an older server, which then
  /// clears it row by row.
  final List<QueueItem> items;
  final int total;
  final String label;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final t = DashTokens.of(context);
    final order = ref.watch(queueHistoryOrderProvider);
    final canClear = ref.watch(permissionProvider(Permissions.queueDeleteAll));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text.rich(
                TextSpan(
                  text: l10n.queueHistory,
                  style: t.titleMd,
                  children: [
                    TextSpan(
                      text: '  ${l10n.queueItemCount(total)}',
                      style: t.micro.copyWith(color: t.textTertiary),
                    ),
                  ],
                ),
              ),
            ),
            _SortMenu(order: order),
          ],
        ),
        Align(
          alignment: Alignment.centerRight,
          child: Tooltip(
            message: canClear ? '' : l10n.queueHistoryNoClear,
            child: TextButton.icon(
              icon: const Icon(Icons.delete_sweep_outlined),
              label: Text(l10n.queueHistoryClear),
              onPressed: canClear ? () => _clear(context) : null,
            ).tagged('queue_history.clear'),
          ),
        ),
      ],
    );
  }

  /// `clearHistoryMutation`: the whole history, counting the rows the server
  /// keeps for a batch order rather than deletes.
  Future<void> _clear(BuildContext context) async {
    final l10n = AppLocalizations.of(context);
    // The flow outlives the header: a poll that empties the history drops it.
    final (:providers, :messenger) = detachFrom(context);
    final ok = await confirmDialog(
      context,
      id: 'queue_history.clear_confirm',
      title: l10n.queueHistoryClearTitle,
      message: label.isEmpty
          ? l10n.queueHistoryClearMessage(total)
          : l10n.queueHistoryClearLabelledMessage(total),
      confirmLabel: l10n.queueHistoryClear,
      destructive: true,
    );
    if (!ok) return;
    try {
      final (:cleared, :kept) = await providers
          .read(queueRepositoryProvider)
          .clearHistory(items, label: label);
      messenger.snack(
        kept > 0
            ? '${l10n.queueHistoryCleared(cleared)} '
                  '${l10n.queueHistoryKeptForOrders(kept)}'
            : l10n.queueHistoryCleared(cleared),
      );
    } on AppApiException catch (e) {
      ActionOutcome.failed(e, action: 'queue_history.clear');
      messenger.snack(l10n.queueHistoryClearFailed);
    } finally {
      await providers.read(queueHistoryProvider.notifier).refresh();
    }
  }
}

class _SortMenu extends ConsumerWidget {
  const _SortMenu({required this.order});

  final QueueHistoryOrder order;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final t = DashTokens.of(context);
    final notifier = ref.read(queueHistoryOrderProvider.notifier);
    PopupMenuEntry<String> caption(String text) => PopupMenuItem<String>(
      enabled: false,
      height: DashSize.d32,
      child: Text(text, style: t.micro.copyWith(color: t.textTertiary)),
    );
    return logTag(
      'queue_history.sort',
      PopupMenuButton<String>(
        icon: Icon(Icons.sort, color: t.textSecondary),
        tooltip: l10n.queueHistorySort,
        onSelected: (value) {
          if (value == 'asc' || value == 'desc') {
            notifier.set((by: order.by, ascending: value == 'asc'));
            return;
          }
          notifier.set((
            by: QueueHistorySort.values.byName(value),
            ascending: order.ascending,
          ));
        },
        itemBuilder: (context) => [
          caption(l10n.queueHistorySort),
          for (final s in QueueHistorySort.values)
            CheckedPopupMenuItem(
              value: s.name,
              checked: order.by == s,
              child: logTag(
                'queue_history.sort.${s.name}',
                Text(switch (s) {
                  QueueHistorySort.date => l10n.queueHistorySortDate,
                  QueueHistorySort.name => l10n.queueHistorySortName,
                  QueueHistorySort.printer => l10n.queueHistorySortPrinter,
                }),
              ),
            ),
          const PopupMenuDivider(),
          caption(l10n.printLogSortDirection),
          CheckedPopupMenuItem(
            value: 'desc',
            checked: !order.ascending,
            child: logTag(
              'queue_history.sort.desc',
              Text(l10n.queueHistoryNewestFirst),
            ),
          ),
          CheckedPopupMenuItem(
            value: 'asc',
            checked: order.ascending,
            child: logTag(
              'queue_history.sort.asc',
              Text(l10n.queueHistoryOldestFirst),
            ),
          ),
        ],
      ),
    );
  }
}

/// How each history status is marked (`STATUS_CONFIG`).
(IconData, Color) _statusLook(DashTokens t, QueueItemStatusKind kind) =>
    switch (kind) {
      QueueItemStatusKind.completed => (
        Icons.check_circle_outline,
        t.accentGreenInk,
      ),
      QueueItemStatusKind.failed => (Icons.highlight_off, t.dangerInk),
      QueueItemStatusKind.skipped => (Icons.skip_next, t.accentOrangeInk),
      _ => (Icons.block, t.textTertiary),
    };

/// `normalizeFilamentColor`: one colour, `RRGGBB` or `RRGGBBAA`; all zeros is
/// Bambu's "no filament", and a list of several gets no swatch at all.
Color? _swatchOf(String? raw) {
  final hex = (raw ?? '').replaceFirst(RegExp('^#'), '');
  if (!RegExp(r'^[0-9a-fA-F]{6,8}$').hasMatch(hex)) return null;
  if (RegExp(r'^0{6,8}$').hasMatch(hex)) return null;
  return colorFromHex(hex.substring(0, 6));
}

/// A re-queue is waiting for its source to be read. One at a time, whichever row it
/// was: a tap on another row meanwhile would stack a second form.
var _requeueLookup = false;

/// `CompactHistoryRow`: status, thumbnail, name, when, re-queue and remove;
/// below, the printer, the filament, how long it took and who queued it; and
/// for a failed or skipped item, why.
class _HistoryRow extends ConsumerWidget {
  const _HistoryRow({required this.item});

  final QueueItem item;

  static const _statusSize = 18.0;
  static const _thumbSize = 32.0;

  /// The meta and error lines start under the name, past the icon and
  /// thumbnail.
  static const _indent = _statusSize + DashSpace.sm + _thumbSize + DashSpace.sm;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final t = DashTokens.of(context);
    final (icon, ink) = _statusLook(t, item.statusKind);
    final me = ref.watch(currentUserProvider).value;
    final canRequeue = ref.watch(permissionProvider(Permissions.queueCreate));
    final canRemove = canModifyOwned(
      me,
      all: Permissions.queueDeleteAll,
      own: Permissions.queueDeleteOwn,
      createdById: item.createdById,
    );
    final hasSource = item.archiveId != null || item.libraryFileId != null;
    final swatch = _swatchOf(item.filamentColor);
    final grams = item.filamentUsedGrams;
    final mass = grams == null || grams == 0 ? null : '${grams.round()} g';
    final filament = [?mass, ?item.filamentType].join(' ');
    final showError =
        (item.errorMessage ?? '').isNotEmpty &&
        (item.statusKind == QueueItemStatusKind.failed ||
            item.statusKind == QueueItemStatusKind.skipped);
    final meta = t.micro.copyWith(color: t.textTertiary);

    Widget metaItem(Widget lead, String text) => Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        lead,
        const SizedBox(width: DashSpace.xs),
        Flexible(
          child: Text(
            text,
            style: meta,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );

    return logTag(
      'queue_history.row',
      Container(
        padding: const EdgeInsets.symmetric(
          horizontal: DashSpace.md,
          vertical: DashSpace.sm,
        ),
        decoration: BoxDecoration(
          gradient: t.cardGradient,
          borderRadius: BorderRadius.circular(DashRadius.lg),
          border: Border.all(color: t.cardBorder),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            LayoutBuilder(
              builder: (context, box) {
                final time = relativeTime(
                  l10n,
                  DateTimeFormats.of(context),
                  item.completedAt ?? item.createdAt,
                  now: clock.now(),
                );
                // Beside the name while it is short; under it at large text,
                // where beside it would leave the name a letter and an ellipsis.
                final timeBeside =
                    textWidth(
                      context,
                      time,
                      DefaultTextStyle.of(context).style.merge(meta),
                    ) <=
                    box.maxWidth * _timeBesideShare;
                final name = Text(
                  item.displayName,
                  maxLines: timeBeside ? 1 : 2,
                  overflow: TextOverflow.ellipsis,
                  style: t.body.copyWith(fontWeight: DashWeight.semibold),
                );
                return Row(
                  children: [
                    Icon(icon, size: _statusSize, color: ink),
                    const SizedBox(width: DashSpace.sm),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(DashRadius.sm),
                      child: QueueThumbnail(item: item, size: _thumbSize),
                    ),
                    const SizedBox(width: DashSpace.sm),
                    Expanded(
                      child: timeBeside
                          ? name
                          : Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                name,
                                Text(time, style: meta),
                              ],
                            ),
                    ),
                    if (timeBeside) ...[
                      const SizedBox(width: DashSpace.xs),
                      Text(time, style: meta),
                    ],
                    IconButton(
                      tooltip: canRequeue
                          ? l10n.queueHistoryRequeue
                          : l10n.queueHistoryNoRequeue,
                      icon: Icon(Icons.refresh, color: t.accentGreenInk),
                      onPressed: canRequeue && hasSource
                          ? () => _requeue(context, ref)
                          : null,
                    ).tagged('queue_history.requeue'),
                    IconButton(
                      tooltip: canRemove
                          ? l10n.queueHistoryRemove
                          : l10n.queueHistoryNoRemove,
                      icon: const Icon(Icons.delete_outline),
                      onPressed: canRemove ? () => _remove(context, ref) : null,
                    ).tagged('queue_history.remove'),
                  ],
                );
              },
            ),
            Padding(
              padding: const EdgeInsets.only(left: _indent),
              child: Wrap(
                spacing: DashSpace.md,
                runSpacing: DashSpace.xs,
                children: [
                  if (item.printerName case final printer?)
                    metaItem(
                      Icon(
                        Icons.print_outlined,
                        size: DashIcon.xs,
                        color: meta.color,
                      ),
                      printer,
                    ),
                  if (swatch != null || mass != null)
                    metaItem(
                      swatch == null
                          ? Icon(
                              Icons.scale_outlined,
                              size: DashIcon.xs,
                              color: meta.color,
                            )
                          : ColorDot(color: swatch),
                      filament,
                    ),
                  if (item.printTimeSeconds case final seconds?
                      when seconds > 0)
                    metaItem(
                      Icon(
                        Icons.timer_outlined,
                        size: DashIcon.xs,
                        color: meta.color,
                      ),
                      formatSeconds(l10n, seconds),
                    ),
                  if (item.createdByUsername case final user?)
                    Tooltip(
                      message: l10n.queueHistoryAddedBy(user),
                      child: metaItem(
                        Icon(
                          Icons.person_outline,
                          size: DashIcon.xs,
                          color: meta.color,
                        ),
                        user,
                      ),
                    ),
                  ColorSubstitutionChip(item: item),
                ],
              ),
            ),
            if (item.preheatNote case final note?)
              Padding(
                padding: const EdgeInsets.only(
                  left: _indent,
                  top: DashSpace.xs,
                ),
                child: Text(
                  preheatNoteText(l10n, note),
                  style: meta.copyWith(color: t.warningInk),
                ),
              ),
            if (showError)
              Padding(
                padding: const EdgeInsets.only(
                  left: _indent,
                  top: DashSpace.xs,
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.error_outline,
                      size: DashIcon.xs,
                      color: t.dangerInk,
                    ),
                    const SizedBox(width: DashSpace.xs),
                    Expanded(
                      child: Text(
                        item.errorMessage!,
                        style: t.micro.copyWith(color: t.dangerInk),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  /// The web opens its print dialog on the same file, starting afresh.
  Future<void> _requeue(BuildContext context, WidgetRef ref) async {
    // The source is read before the form opens, and until it does nothing on
    // screen has changed: another tap would stack a second form. Once the form is
    // up its route takes the taps, so the mark is only for the wait.
    if (_requeueLookup) return;
    _requeueLookup = true;
    final bool clears;
    try {
      clears = await _sourceClearsPlate(ref);
    } finally {
      _requeueLookup = false;
    }
    // The row stays mounted under a dialog or a screen the user opened while the
    // source was read (Delete, Clear history): the form would land on top of it.
    if (!context.mounted || ModalRoute.of(context)?.isCurrent == false) return;
    await openQueueCreate(
      context,
      draft: QueueItem.draft(
        archiveId: item.archiveId,
        libraryFileId: item.archiveId == null ? item.libraryFileId : null,
        name: item.displayName,
        thumbnail: item.archiveThumbnail ?? item.libraryFileThumbnail,
        clearsPlate: clears,
      ),
    );
  }

  /// The flag the file or archive has **now**, not what this old job ran with:
  /// the server applies the source's own when the form sends none, so the switch's
  /// first look, and the permission lock that follows from it, must be that
  /// value (the web reads the details afresh too). False where the server does
  /// not serve the flag, and where the source cannot be read: the form then shows
  /// it off, and the server still decides.
  Future<bool> _sourceClearsPlate(WidgetRef ref) async {
    if (!ref.read(clearsPlateProvider).orFalse) return false;
    final archiveId = item.archiveId;
    final fileId = item.libraryFileId;
    try {
      if (archiveId != null) {
        return (await ref.read(archiveRepositoryProvider).byId(archiveId))
            .clearsPlate;
      }
      if (fileId != null) {
        return (await ref.read(libraryRepositoryProvider).fileDetail(fileId))
            .clearsPlate;
      }
    } on AppApiException {
      return false;
    }
    return false;
  }

  Future<void> _remove(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final ok = await confirmDialog(
      context,
      id: 'queue_history.remove_confirm',
      title: l10n.queueHistoryRemoveTitle,
      message: l10n.queueHistoryRemoveMessage(item.displayName),
      confirmLabel: l10n.queueHistoryRemove,
      destructive: true,
    );
    if (!ok) return;
    try {
      // `removeMutation`: a row a batch order still needs stays on screen,
      // cancelled, and without a word it would read as a failed delete.
      final deleted = await ref.read(queueRepositoryProvider).delete(item.id);
      messenger.snack(
        deleted ? l10n.queueHistoryRemoved : l10n.queueHistoryKeptForOrder,
      );
    } on AppApiException catch (e) {
      snackQueueOutcome(
        messenger,
        ActionOutcome.failed(e, action: 'queue_history.remove'),
        l10n,
      );
    }
    await ref.read(queueHistoryProvider.notifier).refresh();
  }
}

/// A batch folded into one line with a count per status and its latest time;
/// unfolded, its items below.
class _BatchRow extends StatelessWidget {
  const _BatchRow({
    required this.row,
    required this.expanded,
    required this.onToggle,
  });

  final QueueHistoryRow row;
  final bool expanded;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final t = DashTokens.of(context);
    final items = row.batch;
    final latest = items
        .map((i) => i.completedAt ?? i.createdAt)
        .nonNulls
        .fold<DateTime?>(null, (a, b) => a == null || b.isAfter(a) ? b : a);
    final counts = [
      for (final kind in const [
        QueueItemStatusKind.completed,
        QueueItemStatusKind.failed,
        QueueItemStatusKind.skipped,
        QueueItemStatusKind.cancelled,
      ])
        (kind, items.where((i) => i.statusKind == kind).length),
    ];
    final meta = t.micro.copyWith(color: t.textTertiary);
    return Container(
      decoration: BoxDecoration(
        gradient: t.cardGradient,
        borderRadius: BorderRadius.circular(DashRadius.lg),
        border: Border.all(color: t.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          InkWell(
            borderRadius: BorderRadius.circular(DashRadius.lg),
            onTap: onToggle,
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                minHeight: kMinInteractiveDimension,
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: DashSpace.md,
                  vertical: DashSpace.sm,
                ),
                child: _batchHeader(context, t, l10n, meta, latest, counts),
              ),
            ),
          ).tagged('queue_history.batch', expanded: expanded),
          if (expanded)
            Padding(
              padding: const EdgeInsets.fromLTRB(
                DashSpace.sm,
                0,
                DashSpace.sm,
                DashSpace.sm,
              ),
              child: Column(
                children: [
                  for (final child in items)
                    Padding(
                      padding: const EdgeInsets.only(top: DashSpace.sm),
                      child: _HistoryRow(item: child),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  /// Name, status counts and the latest time. At large text the counts and the
  /// time go to a line of their own, so the name keeps room to be read.
  Widget _batchHeader(
    BuildContext context,
    DashTokens t,
    AppLocalizations l10n,
    TextStyle meta,
    DateTime? latest,
    List<(QueueItemStatusKind, int)> counts,
  ) {
    final large = dashLargeText(context);
    final countWidgets = [
      for (final (kind, n) in counts)
        if (n > 0)
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                _statusLook(t, kind).$1,
                size: DashIcon.xs,
                color: _statusLook(t, kind).$2,
              ),
              Text(' $n', style: meta.copyWith(color: _statusLook(t, kind).$2)),
            ],
          ),
    ];
    final time = Text(
      latest == null
          ? ''
          : relativeTime(
              l10n,
              DateTimeFormats.of(context),
              latest,
              now: clock.now(),
            ),
      style: meta,
    );
    final name = Text(
      row.batchName ?? l10n.queueHistoryBatch,
      maxLines: large ? 2 : 1,
      overflow: TextOverflow.ellipsis,
      style: t.body.copyWith(fontWeight: DashWeight.semibold),
    );
    final lead = [
      Icon(
        expanded ? Icons.expand_more : Icons.chevron_right,
        size: DashIcon.md,
        color: t.textTertiary,
      ),
      const SizedBox(width: DashSpace.xs),
      Icon(
        expanded ? Icons.inventory_2_outlined : Icons.inventory_2,
        size: DashIcon.md,
        color: t.accentBlue,
      ),
      const SizedBox(width: DashSpace.sm),
    ];
    if (!large) {
      return Row(
        children: [
          ...lead,
          Expanded(child: name),
          for (final c in countWidgets) ...[
            const SizedBox(width: DashSpace.sm),
            c,
          ],
          const SizedBox(width: DashSpace.sm),
          time,
        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            ...lead,
            Expanded(child: name),
          ],
        ),
        Wrap(
          spacing: DashSpace.sm,
          runSpacing: DashSpace.xs,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [...countWidgets, time],
        ),
      ],
    );
  }
}
