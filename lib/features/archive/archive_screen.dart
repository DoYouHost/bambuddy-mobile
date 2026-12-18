import 'dart:async';
import 'dart:math' as math;

import 'package:app_util/app_util.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:app_diagnostics/app_diagnostics.dart';
import '../../core/api/api_exceptions.dart';
import '../../core/format/filament_colour.dart';
import '../../core/models/archive.dart';
import '../../core/models/archive_purge.dart';
import '../../core/models/no_3mf_warning.dart';
import '../../core/models/project.dart';
import '../../core/theme/dash_theme.dart';
import '../../l10n/app_localizations.dart';
import '../../providers.dart';
import 'archive_media_sheet.dart';
import 'archive_merge_sheet.dart';
import '../common/api_failure_snack.dart';
import '../common/search_debouncer.dart';
import '../gcode/gcode_viewer_route.dart';
import '../common/dash_async.dart';
import '../common/print_thumbnail.dart';
import '../projects/project_common.dart';
import '../queue/queue_edit_screen.dart';
import '../slicer/slice_providers.dart';
import '../../data/pipelines_repository.dart' show PipelineSource;
import '../pipelines/pipeline_run_screen.dart';
import '../pipelines/pipelines_providers.dart' show canRunPipelinesProvider;
import '../slicer/slice_screen.dart';
import 'archive_calendar.dart';
import 'archive_details.dart';
import 'archive_filament_edit.dart';
import 'archive_plates.dart';
import 'archive_providers.dart';
import 'archive_runs.dart';
import 'outcome_sheet.dart';
import 'print_outcome.dart';
import '../common/web_link.dart';
import '../tour/tour_beacon.dart';
import '../queue/queue_drafts.dart';

/// Archive screen for prints (M5): browsing with search and thumbnails,
/// reprint and add to queue (both require printer selection).
class ArchiveScreen extends ConsumerStatefulWidget {
  const ArchiveScreen({super.key});

  @override
  ConsumerState<ArchiveScreen> createState() => _ArchiveScreenState();
}

class _ArchiveScreenState extends ConsumerState<ArchiveScreen> {
  final _debounce = SearchDebouncer(const Duration(milliseconds: 200));

  /// Purge-stats choice from the delete dialog, carried from `confirmDismiss`
  /// to `onDismissed` (only one swipe is in flight at a time).
  bool _pendingPurge = false;

  /// Archive ids picked in multi-select mode. Non-empty → selection mode.
  final Set<int> _selected = {};

  bool get _selectionMode => _selected.isNotEmpty;

  /// The month calendar instead of the list (the web's calendar view). Not
  /// kept across visits: the list is what the tab is for.
  bool _calendar = false;

  /// Whether a card built now is part of the first screenful, which rises in.
  /// It closes a second after the list first has rows (the dashboard's rule), so
  /// a card that scrolls into view or a print that arrives on a refresh appears
  /// as it is.
  bool _entranceOpen = true;
  Timer? _entranceClosing;
  static const _entranceWindow = Duration(seconds: 1);

  /// Cards past this place arrive with the last staggered one, so a long list
  /// does not make the bottom of the screen wait.
  static const _entranceStaggered = 5;

  /// Archives with a swipe under way (a finger on them, or the fling still
  /// running). A selection does not start while one is: taking the swipe's
  /// direction away under a finger leaves the row stuck half-way over an empty
  /// space, and a fling that finishes after it would ask to delete in the middle
  /// of picking.
  final _swiping = <int>{};

  void _toggleSelect(int id) {
    if (_swiping.isNotEmpty && !_selectionMode) return;
    setState(() {
      if (!_selected.remove(id)) _selected.add(id);
    });
  }

  void _clearSelection() => setState(_selected.clear);

  /// Selects every archive currently passing the filters, not the whole list.
  void _selectAllVisible() {
    final all = ref.read(archiveProvider).value ?? const [];
    final filters = ref.read(archiveFiltersProvider);
    final visible = applyArchiveFilters(all, filters);
    setState(() => _selected.addAll(visible.map((a) => a.id)));
  }

  @override
  void dispose() {
    _entranceClosing?.cancel();
    _debounce.dispose();
    super.dispose();
  }

  /// Search is a client-side filter; debounce only to avoid re-filtering the
  /// whole list on every keystroke.
  void _onSearchChanged(String q) {
    _debounce.run(q, (trimmed) {
      final notifier = ref.read(archiveFiltersProvider.notifier);
      notifier.state = notifier.state.copyWith(query: trimmed);
    });
  }

  void _openFilters() {
    final all = ref.read(archiveProvider).value ?? const [];
    dashSurfaceSheet<void>(
      context,
      builder: (_) => _ArchiveFilterSheet(archives: all),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Read here, not in the menu's builder, which runs outside this build.
    final mergeOffered = archiveMergeOffered(ref);
    final l10n = AppLocalizations.of(context);
    final async = ref.watch(archiveProvider);
    final filters = ref.watch(archiveFiltersProvider);

    return DashBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: _selectionMode
            ? dashAppBar(
                context,
                title: l10n.archiveSelectedCount(_selected.length),
                leading: logTag(
                  'archive.selection_clear',
                  IconButton(
                    icon: const Icon(Icons.close),
                    tooltip: l10n.cancel,
                    onPressed: _clearSelection,
                  ),
                ),
                actions: [
                  logTag(
                    'archive.select_all',
                    IconButton(
                      icon: const Icon(Icons.select_all),
                      tooltip: l10n.archiveSelectAll,
                      onPressed: _selectAllVisible,
                    ),
                  ),
                  logTag(
                    'archive.add_to_project',
                    IconButton(
                      icon: const Icon(Icons.folder_special_outlined),
                      tooltip: l10n.archiveAddToProject,
                      onPressed: _addSelectedToProject,
                    ),
                  ),
                  logTag(
                    'archive.delete_selected',
                    IconButton(
                      icon: const Icon(Icons.delete_outline),
                      tooltip: l10n.archiveDelete,
                      onPressed: _deleteSelected,
                    ),
                  ),
                ],
              )
            : dashAppBar(
                context,
                title: l10n.navArchive,
                actions: [
                  IconButton(
                    icon: Icon(
                      _calendar ? Icons.view_list : Icons.calendar_month,
                    ),
                    tooltip: _calendar
                        ? l10n.archiveListView
                        : l10n.archiveCalendarView,
                    onPressed: () => setState(() => _calendar = !_calendar),
                  ).tagged('archive.view_toggle'),
                  logTag(
                    'archive.menu',
                    PopupMenuButton<String>(
                      onSelected: (v) {
                        if (v == 'purge') _purgeOlder();
                        if (v == 'print_log') context.push('/print-log');
                        if (v == 'merge') showArchiveMergeSheet(context);
                      },
                      // Tag on the child: a wrapped `PopupMenuItem` is no
                      // longer a `PopupMenuEntry`.
                      itemBuilder: (_) => [
                        PopupMenuItem(
                          value: 'print_log',
                          child: logTag(
                            'archive.menu.print_log',
                            Text(l10n.printLogTitle),
                          ),
                        ),
                        PopupMenuItem(
                          value: 'purge',
                          child: logTag(
                            'archive.menu.purge',
                            Text(l10n.archivePurgeOlder),
                          ),
                        ),
                        if (mergeOffered)
                          PopupMenuItem(
                            value: 'merge',
                            child: logTag(
                              'archive.menu.merge',
                              Text(l10n.archiveMergeMenu),
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
        body: RefreshWhenShown(
          announced: ref.watch(archiveChangedProvider),
          onRefresh: () => ref.read(archiveProvider.notifier).refresh(),
          child: dashAsync(
            context,
            async,
            onRetry: () => ref.read(archiveProvider.notifier).refresh(),
            data: (all) {
              final items = applyArchiveFilters(all, filters);
              final indexOfRow = {
                for (var i = 0; i < items.length; i++) _rowKey(items[i].id): i,
              };
              // The window opens when the tab is the one on screen: the shell
              // keeps every tab mounted, and the cards of a list that fills in
              // the background rise when it is first shown.
              if (items.isNotEmpty &&
                  !_calendar &&
                  TickerMode.valuesOf(context).enabled) {
                _entranceClosing ??= Timer(
                  _entranceWindow,
                  () => _entranceOpen = false,
                );
              }
              return RefreshIndicator(
                onRefresh: () => ref.read(archiveProvider.notifier).refresh(),
                child: CustomScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  slivers: [
                    DashSliverSearchBar(
                      child: DashSearchField(
                        id: 'archive.search',
                        hintText: l10n.archiveSearchHint,
                        onChanged: _onSearchChanged,
                        trailing: [
                          FilterButton(
                            count: filters.activeCount,
                            tooltip: l10n.archiveFilters,
                            id: 'archive.filters',
                            onTap: _openFilters,
                          ),
                        ],
                      ),
                    ),
                    // Above the list, below the search bar — and never while
                    // multi-selecting, where the screen is a picker and every row
                    // pushed down is a row the user has to hunt for again.
                    if (!_selectionMode)
                      const SliverToBoxAdapter(child: _No3mfBanner()),
                    if (!_selectionMode)
                      const SliverToBoxAdapter(child: ArchiveMergeBanner()),
                    _FilterFade(
                      viewKey: _viewKey(filters),
                      sliver: all.isEmpty
                          ? SliverEmptyState(
                              message: l10n.archiveEmpty,
                              icon: Icons.inventory_2_outlined,
                            )
                          : items.isEmpty
                          ? SliverEmptyState(
                              message: l10n.archiveNoMatches,
                              icon: Icons.search_off,
                            )
                          : _calendar
                          ? SliverToBoxAdapter(
                              child: ArchiveCalendar(
                                archives: items,
                                printerId: filters.printerId,
                                onOpen: _openSheet,
                              ),
                            )
                          : SliverPadding(
                              padding: const EdgeInsets.symmetric(
                                vertical: DashSpace.sm,
                              ),
                              sliver: SliverList.builder(
                                itemCount: items.length,
                                itemBuilder: (context, i) => _row(items[i], i),
                                // Without it the list matches rows by place, so
                                // a filter inside the entrance window would give
                                // each shifted row a fresh rise.
                                findChildIndexCallback: (key) =>
                                    indexOfRow[key],
                              ),
                            ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  /// The key a row is found by when the list reorders: it carries the card's
  /// rise and the swipe with the print.
  static Key _rowKey(int archiveId) => ValueKey('archive_row_$archiveId');

  /// [archive] as the list's [place]th row. The card rises in while the entrance
  /// is open, inside the swipe: when the rise ends `DashRiseIn` drops its wrapper
  /// and everything below it is built again, which would take a swipe, or the
  /// delete dialog it is waiting on, down with it.
  Widget _row(Archive archive, int place) {
    final card = DashRiseIn(
      play: _entranceOpen,
      delay: DashMotion.stagger * math.min(place, _entranceStaggered),
      child: _ArchiveCard(
        archive: archive,
        selected: _selected.contains(archive.id),
        onTap: () =>
            _selectionMode ? _toggleSelect(archive.id) : _openSheet(archive),
        onLongPress: () {
          ref.read(tourBeaconProvider)?.signal('archive.select');
          _toggleSelect(archive.id);
        },
        // No favorite toggle while multi-selecting: taps there belong to the
        // selection gesture.
        onToggleFavorite: _selectionMode
            ? null
            : () => _toggleFavorite(archive),
      ),
    );
    return KeyedSubtree(
      key: _rowKey(archive.id),
      child: _deletable(archive, card).tourTarget('archive.item.${archive.id}'),
    );
  }

  void _openSheet(Archive archive) {
    dashSheet<void>(
      context,
      builder: (_) => _ArchiveSheet(
        archive: archive,
        onReprint: () => _reprint(archive),
        onAddToQueue: () => _addToQueue(archive),
        onPreviewGcode: () => _previewGcode(archive),
        onMedia: () => _openMedia(archive),
        onSlice: () => _slice(archive),
        onRunPipeline: () => _runPipeline(archive),
        onDelete: () => _deleteFromSheet(archive),
        onReject: () => _rejectReason(archive),
        onRunPhotos: (photos) => _openPhotos(archive, only: photos),
        onRunVideo: (runId) => _openTimelapse(archive, runId: runId),
        onReprintPlate: (plate) => _reprint(archive, plate: plate),
      ),
    );
  }

  /// Swaps the detail sheet for the outcome one, on its reason step, rather
  /// than stacking them.
  Future<void> _rejectReason(Archive archive) async {
    Navigator.pop(context);
    await showOutcomeSheet(context, archive.id, rejecting: true);
  }

  /// Toggle an archive's favorite flag (optimistic; the list live-updates).
  /// Only surfaces a message on failure — success is obvious from the star.
  Future<void> _toggleFavorite(Archive archive) async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final ok = await ref
        .read(archiveProvider.notifier)
        .toggleFavorite(archive.id);
    if (!ok) {
      messenger.snack(l10n.archiveFavoriteFailed);
    }
  }

  /// Swipe-to-delete wrapper. Confirmation (with the purge-stats choice) runs
  /// in `confirmDismiss`; the actual delete runs in `onDismissed` so the
  /// notifier's optimistic removal stays in sync with the dismiss animation.
  Widget _deletable(Archive archive, Widget child) {
    final t = DashTokens.of(context);
    return _SwipeTracker(
      archiveId: archive.id,
      swiping: _swiping,
      child: Dismissible(
        key: ValueKey('archive_dismiss_${archive.id}'),
        // Kept in the tree while multi-selecting, with no direction: taking it
        // out would build every card again (and play its rise again) each time
        // the selection starts or ends.
        direction: _selectionMode
            ? DismissDirection.none
            : DismissDirection.endToStart,
        background: Container(
          alignment: Alignment.centerRight,
          padding: const EdgeInsets.only(right: DashSpace.xl),
          margin: const EdgeInsets.symmetric(
            horizontal: DashSpace.gutter,
            vertical: DashSpace.xs,
          ),
          decoration: BoxDecoration(
            color: t.danger.withValues(alpha: DashAlpha.wash),
            borderRadius: BorderRadius.circular(DashRadius.xl),
            border: Border.all(
              color: t.danger.withValues(alpha: DashAlpha.outline),
            ),
          ),
          child: Icon(Icons.delete_outline, color: t.dangerInk),
        ),
        confirmDismiss: (_) async {
          final purge = await _askDelete(archive);
          if (purge == null) return false;
          _pendingPurge = purge;
          return true;
        },
        onUpdate: (details) => details.progress > 0
            ? _swiping.add(archive.id)
            : _swiping.remove(archive.id),
        onDismissed: (_) {
          _swiping.remove(archive.id);
          _deleteArchive(archive, _pendingPurge);
        },
        child: child,
      ).tagged('archive.swipe_delete'),
    );
  }

  /// Slice from the bottom sheet: close it, open the slice modal.
  Future<void> _slice(Archive archive) async {
    Navigator.pop(context);
    await showSliceScreen(
      context,
      SliceTarget.archive(
        archive.id,
        archive.displayName,
        printerId: archive.printerId,
      ),
    );
  }

  /// Re-slice this archive with a saved pipeline and dispatch the copies.
  Future<void> _runPipeline(Archive archive) async {
    Navigator.pop(context);
    await showPipelineRunScreen(
      context,
      source: PipelineSource.archive(archive.id),
      sourceName: archive.displayName,
    );
  }

  /// Delete from the bottom sheet: close it, confirm, then delete.
  Future<void> _deleteFromSheet(Archive archive) async {
    Navigator.pop(context);
    final purge = await _askDelete(archive);
    if (purge == null || !mounted) return;
    await _deleteArchive(archive, purge);
  }

  /// Confirmation dialog. Returns `null` on cancel, otherwise whether the print
  /// should also be purged from statistics (`purge_stats`).
  Future<bool?> _askDelete(Archive archive) {
    final l10n = AppLocalizations.of(context);
    return showDialog<bool>(
      context: context,
      builder: (_) => _DeleteArchiveDialog(
        title: l10n.archiveDeleteTitle,
        message: l10n.archiveDeleteBody(archive.displayName),
      ),
    );
  }

  Future<void> _deleteArchive(Archive archive, bool purgeStats) async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final ok = await ref
        .read(archiveProvider.notifier)
        .delete(archive.id, purgeStats: purgeStats);
    messenger.snack(ok ? l10n.archiveDeleted : l10n.archiveDeleteFailed);
  }

  /// Delete all selected prints after one confirmation (with purge-stats
  /// choice). Clears selection regardless of per-item outcome.
  Future<void> _deleteSelected() async {
    final l10n = AppLocalizations.of(context);
    final count = _selected.length;
    final purge = await showDialog<bool>(
      context: context,
      builder: (_) => _DeleteArchiveDialog(
        title: l10n.archiveDeleteSelectedTitle(count),
        message: l10n.archiveDeleteSelectedBody,
      ),
    );
    if (purge == null || !mounted) return;

    final messenger = ScaffoldMessenger.of(context);
    final ids = Set<int>.from(_selected);
    final res = await ref
        .read(archiveProvider.notifier)
        .deleteMany(ids, purgeStats: purge);
    if (!mounted) return;
    _clearSelection();
    messenger.snack(
      res.failed == 0
          ? l10n.archiveDeletedCount(res.ok)
          : l10n.archiveDeleteSomeFailed(res.ok, res.failed),
    );
  }

  /// Add the selected prints to a project: pick a project from a sheet, then
  /// `POST /projects/{id}/add-archives`. Clears selection on success.
  Future<void> _addSelectedToProject() async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final List<ProjectListResponse> projects;
    try {
      projects = await ref.read(projectsRepositoryProvider).list();
    } on AppApiException catch (e) {
      showApiFailure(messenger, e, l10n, action: 'archive.add_to_project');
      return;
    }
    if (!mounted) return;
    if (projects.isEmpty) {
      messenger.snack(l10n.projectsEmpty);
      return;
    }

    final projectId = await dashSheet<int>(
      context,
      scrollControlled: false,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: DashSpace.gutter,
                vertical: DashSpace.lg,
              ),
              child: Text(
                l10n.projectPickTitle,
                style: Theme.of(ctx).textTheme.titleMedium,
              ),
            ),
            Flexible(
              child: ListView(
                shrinkWrap: true,
                children: [
                  for (final p in projects)
                    ListTile(
                      leading: ProjectColorDot(color: p.color),
                      title: Text(p.name),
                      subtitle: Text(projectStatusLabel(l10n, p.status)),
                      onTap: () => Navigator.pop(ctx, p.id),
                    ).tagged('archive.project_option'),
                ],
              ),
            ),
          ],
        ),
      ),
    );
    if (projectId == null || !mounted) return;

    final ids = _selected.toList();
    try {
      await ref.read(projectsRepositoryProvider).addArchives(projectId, ids);
      if (!mounted) return;
      _clearSelection();
      messenger.snack(l10n.projectArchivesAdded);
    } on AppApiException catch (e) {
      showApiFailure(messenger, e, l10n, action: 'archive.add_to_project');
    }
  }

  /// Purge prints older than a chosen threshold: pick days + purge-stats,
  /// see a live preview, confirm → `POST /archives/purge`, then refresh.
  Future<void> _purgeOlder() async {
    final result = await showDialog<({int days, bool purgeStats})>(
      context: context,
      builder: (_) => const _PurgeOlderDialog(),
    );
    if (result == null || !mounted) return;

    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    try {
      final deleted = await ref
          .read(archiveRepositoryProvider)
          .purge(olderThanDays: result.days, purgeStats: result.purgeStats);
      await ref.read(archiveProvider.notifier).refresh();
      messenger.snack(l10n.archivePurgeResult(deleted));
    } on AppApiException catch (e) {
      showApiFailure(messenger, e, l10n, action: 'archive.menu.purge');
    }
  }

  /// G-code preview: closes sheet and opens full-screen 3D viewer.
  /// Opens the preview on the plate this print ran, not on whichever plate the
  /// server would pick for a multi-plate file.
  void _previewGcode(Archive archive) {
    Navigator.pop(context);
    context.push(
      gcodeViewerRoute(
        archiveId: archive.id,
        plate: archive.plateId,
        title: archive.displayName,
      ),
    );
  }

  /// Timelapse: closes the sheet and opens the full-screen player — on one
  /// print's own video when [runId] is given.
  void _openTimelapse(Archive archive, {int? runId}) {
    Navigator.pop(context);
    context.push(
      Uri(
        path: '/timelapse',
        queryParameters: {
          'archive': '${archive.id}',
          'run': ?runId?.toString(),
          'name': archive.displayName,
        },
      ).toString(),
    );
  }

  /// Media: swaps this sheet for the one that lists everything the print has,
  /// on the server and on the printer.
  ///
  /// The printer search takes as long as five FTP listings, so it happens in
  /// the sheet it belongs to rather than behind the button that opens it — a
  /// tap that does nothing visible for half a minute reads as one that did
  /// nothing. The two viewers are still opened from here: `_openTimelapse` and
  /// `_openPhotos` pop whatever sheet is on top, which is now the media one.
  void _openMedia(Archive archive) {
    Navigator.pop(context);
    openArchiveMediaSheet(
      context,
      archive,
      onTimelapse: () => _openTimelapse(archive),
      onPhotos: () => _openPhotos(archive),
    );
  }

  /// Photos: closes the sheet and opens the full-screen viewer — on [only]
  /// these when one print's photos are asked for.
  void _openPhotos(Archive archive, {List<String>? only}) {
    Navigator.pop(context);
    context.push(
      Uri(
        path: '/archive/photos',
        queryParameters: {
          'archive': '${archive.id}',
          'name': archive.displayName,
          'photo': ?only,
        },
      ).toString(),
    );
  }

  /// Reprint: printer selection → confirmation → enqueue at top of the
  /// printer's queue (the scheduler starts it next). The direct `/reprint`
  /// endpoint was removed server-side; a reprint is now a top-priority queue
  /// item. Initiates a physical print, so always behind a confirmation dialog.
  /// Reprint: the print form, opened on ASAP so it goes ahead of the queue —
  /// the intent behind "reprint" is "print this one next".
  ///
  /// [plate] starts it on that plate instead of the one the archive last ran.
  Future<void> _reprint(Archive archive, {int? plate}) async {
    Navigator.pop(context);
    await openQueueCreate(
      context,
      draft: archiveQueueDraft(
        plate == null ? archive : archive.copyWith(plateId: plate),
      ),
      schedule: QueueScheduleType.asap,
    );
  }

  /// Add to queue: the same form, opened on Queue with manual start required.
  /// Configuring the job precedes its creation, so the scheduler can't take it
  /// mid-setup, and the start stays the user's decision.
  Future<void> _addToQueue(Archive archive) async {
    Navigator.pop(context);
    await openQueueCreate(
      context,
      draft: archiveQueueDraft(archive, manualStart: true),
      schedule: QueueScheduleType.queue,
    );
  }
}

/// "These prints archived without their 3MF" — and, since #2780, *why*.
///
/// Three causes with three different fixes, and the original single wording was
/// wrong for two of them: it sent H2-series and P2S owners to switch on a slicer
/// setting that was already on, and blamed the slicer when the real answer was
/// an empty card slot. An older server sends no reason at all, which is the
/// original case and keeps the original text.
///
/// Absent unless the server says there is something to say. Dismissal is
/// one-shot and permanent, as on the web: fixing the cause stops new fallbacks,
/// so there is nothing to come back to.
class _No3mfBanner extends ConsumerWidget {
  const _No3mfBanner();

  /// Where the wiki explains this cause, or null when there is nothing to link —
  /// "put a card in" is the whole fix for an empty slot.
  static String? _docsUrl(No3mfReason reason) => switch (reason) {
    No3mfReason.internalStorage =>
      'https://wiki.bambuddy.cool/reference/troubleshooting/#archive-card-has-only-a-name',
    No3mfReason.noExternalStorage => null,
    No3mfReason.slicerSetting =>
      'https://wiki.bambuddy.cool/getting-started/#step-4-enable-store-sent-files-on-external-storage',
  };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Dismissal is read here as well as in the provider: the provider skips the
    // request on later app runs, but within this one it would keep serving the
    // answer it already has while it recomputes, and the banner has to go the
    // moment the X is tapped.
    if (ref.watch(no3mfDismissedProvider)) return const SizedBox.shrink();
    final warning = ref.watch(no3mfWarningProvider).value;
    if (warning == null || !warning.hasFallback) return const SizedBox.shrink();

    final l10n = AppLocalizations.of(context);
    final t = DashTokens.of(context);
    final reason = warning.reason;
    final (title, body) = switch (reason) {
      No3mfReason.internalStorage => (
        l10n.archiveNo3mfTitleInternal,
        l10n.archiveNo3mfBodyInternal,
      ),
      No3mfReason.noExternalStorage => (
        l10n.archiveNo3mfTitleNoStorage,
        l10n.archiveNo3mfBodyNoStorage,
      ),
      No3mfReason.slicerSetting => (
        l10n.archiveNo3mfTitle,
        l10n.archiveNo3mfBody,
      ),
    };
    final docs = _docsUrl(reason);

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        DashSpace.gutter,
        DashSpace.sm,
        DashSpace.gutter,
        DashSpace.xs,
      ),
      child: Container(
        padding: const EdgeInsets.fromLTRB(
          DashSpace.lg,
          DashSpace.md,
          DashSpace.sm,
          DashSpace.md,
        ),
        decoration: t.tintBox(t.accentOrange),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              Icons.warning_amber_rounded,
              size: DashIcon.md,
              color: t.accentOrangeInk,
            ),
            const SizedBox(width: DashSpace.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: t.bodyStrong),
                  const SizedBox(height: DashSpace.xs),
                  Text(body, style: t.labelSoft),
                  if (docs != null) ...[
                    const SizedBox(height: DashSpace.sm),
                    logTag(
                      'archive.no3mf_docs',
                      TextButton.icon(
                        onPressed: () => openWebLink(context, docs),
                        icon: const Icon(Icons.open_in_new, size: DashIcon.sm),
                        label: Text(
                          reason == No3mfReason.internalStorage
                              ? l10n.archiveNo3mfDocsWhy
                              : l10n.archiveNo3mfDocs,
                        ),
                        style: TextButton.styleFrom(
                          padding: const EdgeInsets.symmetric(
                            horizontal: DashSpace.sm,
                          ),
                          minimumSize: const Size(0, kMinInteractiveDimension),
                          foregroundColor: t.accentOrangeInk,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            logTag(
              'archive.no3mf_dismiss',
              IconButton(
                icon: const Icon(Icons.close, size: DashIcon.md),
                tooltip: l10n.archiveNo3mfDismiss,
                color: t.textTertiary,
                onPressed: () =>
                    ref.read(no3mfDismissedProvider.notifier).dismiss(),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// What the list shows besides the search text: the filters and the sort. A
/// change here replaces the rows wholesale, so [_FilterFade] plays. The text is
/// left out on purpose: it re-filters on every pause in typing, and a fade per
/// pause would flash the list for as long as someone types.
String _viewKey(ArchiveFilters f) => [
  f.printerId,
  f.material,
  (f.colors.toList()..sort()).join(','),
  f.colorMode.name,
  f.favoritesOnly,
  f.hideFailed,
  f.hideDuplicates,
  f.awaitingVerdictOnly,
  f.fileType.name,
  f.sort.name,
].join('|');

/// Fades [sliver] back in from a dim when [viewKey] changes, so a filter does
/// not swap the rows in a single frame. The rows do not move and the ones that
/// leave are simply gone: animating their exit would hold the list at the old
/// height at large text sizes. Nothing plays on the first build or where the
/// system turned animations off.
class _FilterFade extends StatefulWidget {
  const _FilterFade({required this.viewKey, required this.sliver});

  final String viewKey;
  final Widget sliver;

  @override
  State<_FilterFade> createState() => _FilterFadeState();
}

class _FilterFadeState extends State<_FilterFade>
    with SingleTickerProviderStateMixin {
  /// Where the fade starts: dim enough to read as a change, not so dim that the
  /// text underneath looks like it is disappearing.
  static const _dimmed = 0.25;

  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: DashMotion.value,
    value: 1,
  );
  late final Animation<double> _opacity = Tween<double>(
    begin: _dimmed,
    end: 1,
  ).animate(CurvedAnimation(parent: _controller, curve: DashMotion.curve));

  @override
  void didUpdateWidget(_FilterFade old) {
    super.didUpdateWidget(old);
    if (old.viewKey != widget.viewKey && !DashMotion.reduced(context)) {
      _controller.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      SliverFadeTransition(opacity: _opacity, sliver: widget.sliver);
}

/// Drops [archiveId] from [swiping] when its row leaves the tree: a `Dismissible`
/// that is disposed under a finger (the calendar replacing the list, a scroll
/// past the cache, the print deleted elsewhere) never reports that its swipe
/// ended, and the id left behind would hold every selection off.
class _SwipeTracker extends StatefulWidget {
  const _SwipeTracker({
    required this.archiveId,
    required this.swiping,
    required this.child,
  });

  final int archiveId;
  final Set<int> swiping;
  final Widget child;

  @override
  State<_SwipeTracker> createState() => _SwipeTrackerState();
}

class _SwipeTrackerState extends State<_SwipeTracker> {
  @override
  void dispose() {
    widget.swiping.remove(widget.archiveId);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

class _ArchiveCard extends StatelessWidget {
  const _ArchiveCard({
    required this.archive,
    required this.onTap,
    this.onLongPress,
    this.onToggleFavorite,
    this.selected = false,
  });

  final Archive archive;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;

  /// Tapping the star toggles favorite. Null hides the toggle (selection mode),
  /// falling back to a static star shown only when already a favorite.
  final VoidCallback? onToggleFavorite;

  final bool selected;

  @override
  Widget build(BuildContext context) {
    final t = DashTokens.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: DashSpace.gutter,
        vertical: DashSpace.xs,
      ),
      child: Material(
        color: Colors.transparent,
        child: logTag(
          'archive.card',
          InkWell(
            borderRadius: BorderRadius.circular(DashRadius.xl),
            onTap: onTap,
            onLongPress: onLongPress,
            child: Container(
              padding: const EdgeInsets.all(DashSpace.lg),
              decoration: BoxDecoration(
                color: selected
                    ? t.accentGreen.withValues(alpha: DashAlpha.wash)
                    : t.subCard,
                borderRadius: BorderRadius.circular(DashRadius.xl),
                border: Border.all(
                  color: selected
                      ? t.accentGreen.withValues(alpha: DashAlpha.scrim)
                      : t.subCardBorder,
                ),
              ),
              child: Row(
                children: [
                  selected
                      ? Container(
                          width: DashSize.d56,
                          height: DashSize.d56,
                          decoration: BoxDecoration(
                            color: t.accentGreen.withValues(
                              alpha: DashAlpha.wash,
                            ),
                            borderRadius: BorderRadius.circular(DashRadius.lg),
                          ),
                          child: Icon(Icons.check, color: t.accentGreenInk),
                        )
                      : Stack(
                          clipBehavior: Clip.none,
                          children: [
                            PrintThumbnail(
                              archiveId: archive.id,
                              size: DashSize.d56,
                            ),
                            Positioned(
                              left: -4,
                              top: -4,
                              child: ArchiveVerdictMark(archive: archive),
                            ),
                            Positioned(
                              left: -4,
                              bottom: -4,
                              child: _PlateBadge(archive: archive),
                            ),
                            Positioned(
                              right: -4,
                              bottom: -4,
                              child: _MediaBadges(archive: archive),
                            ),
                          ],
                        ),
                  const SizedBox(width: DashSpace.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          archive.displayName,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: t.titleSm,
                        ),
                        const SizedBox(height: DashSpace.xs),
                        ArchiveRowMeta(archive: archive),
                      ],
                    ),
                  ),
                  if (onToggleFavorite != null)
                    logTag(
                      'archive.favorite',
                      IconButton(
                        icon: Icon(
                          archive.isFavorite ? Icons.star : Icons.star_border,
                          size: DashIcon.md,
                          color: archive.isFavorite
                              ? t.accentOrangeInk
                              : t.textTertiary,
                        ),
                        tooltip: archive.isFavorite
                            ? AppLocalizations.of(context).archiveUnfavorite
                            : AppLocalizations.of(context).archiveFavorite,
                        onPressed: onToggleFavorite,
                      ),
                    )
                  else if (archive.isFavorite) ...[
                    const SizedBox(width: DashSpace.sm),
                    Icon(
                      Icons.star,
                      size: DashIcon.md,
                      color: t.accentOrangeInk,
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The plate a run printed, on the thumbnail's lower-left corner: a mark, not a
/// line of text, so the row keeps its height. Only a run that printed a chosen
/// plate of a multi-plate file carries one, which is exactly when the name alone
/// cannot tell two rows apart; 0 is what the slicer's own API means by "every
/// plate", not a plate.
class _PlateBadge extends StatelessWidget {
  const _PlateBadge({required this.archive});

  final Archive archive;

  @override
  Widget build(BuildContext context) {
    final plate = archive.plateId ?? 0;
    if (plate <= 0) return const SizedBox.shrink();
    final t = DashTokens.of(context);
    return Semantics(
      label: AppLocalizations.of(context).archivePlate(plate),
      excludeSemantics: true,
      child: Container(
        padding: const EdgeInsets.all(DashSpace.xs),
        decoration: t.subCardBox(DashRadius.sm),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.grid_view_outlined,
              size: DashIcon.xs,
              color: t.textSecondary,
            ),
            const SizedBox(width: DashSpace.xs),
            Text('$plate', style: t.monoMicro.copyWith(color: t.textSecondary)),
          ],
        ),
      ),
    );
  }
}

/// Corner markers on a card's thumbnail for the media a print carries beyond
/// the model itself — a recorded timelapse, photos of the result. The point is
/// that the list answers "is there a video / a photo of this one?" without
/// opening every print, the way bambuddy's web cards do.
class _MediaBadges extends StatelessWidget {
  const _MediaBadges({required this.archive});

  final Archive archive;

  @override
  Widget build(BuildContext context) {
    final t = DashTokens.of(context);
    final l10n = AppLocalizations.of(context);
    final badges = <Widget>[
      if (archive.hasPhotos)
        _badge(
          Icons.photo_camera,
          t.accentBlue,
          l10n.archiveHasPhotos(archive.photos.length),
        ),
      if (archive.hasTimelapse)
        // `accentGreenInk`, not the vivid `accentGreen`: a 12 px mark that says
        // "there is a video of this one" is a meaningful control, and the vivid
        // swatch reads 2.1:1 on the pale card — under the 3:1 such a mark has
        // to clear. The blue beside it already does at 3.7:1.
        _badge(Icons.movie, t.accentGreenInk, l10n.archiveHasTimelapse),
    ];
    if (badges.isEmpty) return const SizedBox.shrink();
    return Container(
      padding: const EdgeInsets.all(DashSpace.xs),
      decoration: t.subCardBox(DashRadius.sm),
      child: Row(mainAxisSize: MainAxisSize.min, children: badges),
    );
  }

  Widget _badge(IconData icon, Color color, String label) => Semantics(
    label: label,
    child: Icon(icon, size: DashIcon.xs, color: color),
  );
}

class _ArchiveSheet extends ConsumerWidget {
  const _ArchiveSheet({
    required this.archive,
    required this.onReprint,
    required this.onAddToQueue,
    required this.onPreviewGcode,
    required this.onMedia,
    required this.onSlice,
    required this.onRunPipeline,
    required this.onDelete,
    required this.onReject,
    required this.onRunPhotos,
    required this.onRunVideo,
    required this.onReprintPlate,
  });

  final Archive archive;
  final VoidCallback onReject;
  final ValueChanged<List<String>> onRunPhotos;
  final ValueChanged<int?> onRunVideo;
  final ValueChanged<int?> onReprintPlate;
  final VoidCallback onReprint;
  final VoidCallback onAddToQueue;
  final VoidCallback onPreviewGcode;
  final VoidCallback onMedia;
  final VoidCallback onSlice;
  final VoidCallback onRunPipeline;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    // The list is the screen's copy of this print and every write here puts
    // the stored row back into it, so the sheet follows a verdict or a weight
    // edit without being reopened.
    final archive =
        ref
            .watch(archiveProvider)
            .value
            ?.where((a) => a.id == this.archive.id)
            .firstOrNull ??
        this.archive;
    return logTag(
      'sheet.archive_detail',
      SafeArea(
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              DashSpace.gutter,
              0,
              DashSpace.gutter,
              DashSpace.lg,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    PrintThumbnail(archiveId: archive.id, size: DashSize.d72),
                    const SizedBox(width: DashSpace.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            archive.displayName,
                            style: theme.textTheme.titleMedium,
                            maxLines: 3,
                            overflow: TextOverflow.ellipsis,
                          ),
                          if (archive.designer != null)
                            Padding(
                              padding: const EdgeInsets.only(top: DashSpace.xs),
                              child: Text(
                                archive.designer!,
                                style: theme.textTheme.bodySmall,
                              ),
                            ),
                          // Which plate ran. Only for a file that had a choice:
                          // on a single-plate print the server sends nothing,
                          // and "plate 1" would be noise on every card.
                          if (archive.plateId != null)
                            Padding(
                              padding: const EdgeInsets.only(top: DashSpace.xs),
                              child: Text(
                                l10n.archivePlateDetail(archive.plateId!),
                                style: theme.textTheme.bodySmall,
                              ),
                            ),
                          const SizedBox(height: DashSpace.sm),
                          ArchiveHeaderChips(archive: archive),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: DashSpace.lg),
                _SheetPrimaryActions(
                  block: ref.watch(
                    archiveReprintBlockProvider(archive.createdById),
                  ),
                  onAddToQueue: onAddToQueue,
                  onReprint: onReprint,
                ),
                const SizedBox(height: DashSpace.sm),
                _SliceArchiveButton(
                  archive: archive,
                  onSlice: onSlice,
                  onRunPipeline: onRunPipeline,
                ),
                ArchiveOutcomeRow(archive: archive, onReject: onReject),
                ArchiveFilamentRow(archive: archive),
                ArchiveStatsPanel(archive: archive),
                ArchiveTagsAndNote(archive: archive),
                ArchivePlatesSection(
                  archive: archive,
                  onPhotos: onRunPhotos,
                  onVideo: onRunVideo,
                  onPrintPlate: onReprintPlate,
                ),
                ArchiveRunsSection(
                  archive: archive,
                  onPhotos: onRunPhotos,
                  onVideo: onRunVideo,
                  onReprint: onReprintPlate,
                ),
                ArchiveFooter(archive: archive),
                ArchiveLinkButton(archive: archive),
                SizedBox(
                  width: double.infinity,
                  child: logTag(
                    'archive.preview_gcode',
                    OutlinedButton.icon(
                      icon: const Icon(Icons.view_in_ar_outlined),
                      label: Text(l10n.gcodeViewerOpen),
                      onPressed: onPreviewGcode,
                    ),
                  ),
                ),
                _ArchiveMediaButton(archive: archive, onMedia: onMedia),
                const SizedBox(height: DashSpace.sm),
                SizedBox(
                  width: double.infinity,
                  child: logTag(
                    'archive.delete',
                    OutlinedButton.icon(
                      icon: const Icon(Icons.delete_outline),
                      label: Text(l10n.archiveDelete),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: theme.colorScheme.error,
                      ),
                      onPressed: onDelete,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The sheet's two primary actions. [ButtonPair] owns the measure-then-stack
/// rule; this only names the buttons and their labels.
class _SheetPrimaryActions extends StatelessWidget {
  const _SheetPrimaryActions({
    required this.block,
    required this.onAddToQueue,
    required this.onReprint,
  });

  /// Both buttons queue the archive, so one refusal turns off both, and the
  /// line under them says why once.
  final ArchiveReprintBlock? block;
  final VoidCallback onAddToQueue;
  final VoidCallback onReprint;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final allowed = block == null;
    final pair = ButtonPair(
      primaryLabel: l10n.archiveReprint,
      secondaryLabel: l10n.archiveAddToQueue,
      primary: logTag(
        'archive.reprint',
        FilledButton.icon(
          icon: const Icon(Icons.print),
          label: Text(l10n.archiveReprint),
          onPressed: allowed ? onReprint : null,
        ),
      ),
      secondary: logTag(
        'archive.add_to_queue',
        OutlinedButton.icon(
          icon: const Icon(Icons.playlist_add),
          label: Text(l10n.archiveAddToQueue),
          onPressed: allowed ? onAddToQueue : null,
        ),
      ),
    );
    if (allowed) return pair;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        pair,
        const SizedBox(height: DashSpace.xs),
        Text(block!.reason(l10n), style: Theme.of(context).textTheme.bodySmall),
      ],
    );
  }
}

/// Slice and run-pipeline buttons, and the two answers behind them.
///
/// The sidecar flag decides whether the section exists at all — a server with
/// no slicer has no such feature, and nothing is drawn. Whether *this* archive
/// can be re-sliced (it keeps a source or a model; plain gcode.3mf prints do
/// not) only **disables** the buttons, and says why on them (see
/// [_ReasonedButton]): showing them and then collapsing the row a moment later
/// is a flicker the user has to interpret, while a disabled button with a
/// reason answers the question they opened the entry with. A read that failed is disabled and explained too —
/// silently dead is the one thing it must never be.
class _SliceArchiveButton extends ConsumerWidget {
  const _SliceArchiveButton({
    required this.archive,
    required this.onSlice,
    required this.onRunPipeline,
  });

  final Archive archive;
  final VoidCallback onSlice;
  final VoidCallback onRunPipeline;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sidecar = ref.watch(slicerEnabledProvider).offer;
    if (sidecar == ControlOffer.hidden) return const SizedBox.shrink();
    // Asked only once the sidecar is not ruled out: this is a request per entry
    // the user opens, and a server with no slicer must never send it.
    final caps = sidecar == ControlOffer.offered
        ? ref.watch(archiveCapabilitiesProvider(archive.id))
        : null;
    final sliceable = caps?.value?.sliceable;
    final l10n = AppLocalizations.of(context);
    // The buttons are disabled in three ways, and two of them owe the user a
    // line. Silence belongs only to the answer that is still on its way.
    final reason = switch (caps) {
      null => null,
      final answer when answer.hasError => l10n.connectFailed,
      _ => sliceable == false ? l10n.archiveNotSliceable : null,
    };
    // Running a pipeline re-slices the same source, so it rides on exactly the
    // gate above; the extra conditions are only about the pipeline routes.
    // `offer`, not `orFalse`: the button stands greyed while the gate is
    // unanswered instead of appearing a moment later and pushing the rest of
    // the sheet down.
    final pipeline = ref.watch(canRunPipelinesProvider).offer;
    return Padding(
      padding: const EdgeInsets.only(bottom: DashSpace.sm),
      child: Column(
        children: [
          _ReasonedButton(
            id: 'archive.slice',
            icon: Icons.layers_outlined,
            label: l10n.sliceAction,
            reason: reason,
            onPressed: sliceable == true ? onSlice : null,
          ),
          if (pipeline != ControlOffer.hidden) ...[
            const SizedBox(height: DashSpace.sm),
            // Re-slices the same source, so it needs exactly what the slice
            // button needs — and owes the same reason.
            _ReasonedButton(
              id: 'archive.run_pipeline',
              icon: Icons.account_tree_outlined,
              label: l10n.pipelineRun,
              reason: reason,
              onPressed: sliceable == true && pipeline == ControlOffer.offered
                  ? onRunPipeline
                  : null,
            ),
          ],
        ],
      ),
    );
  }
}

/// A full-width button that, when [reason] says why it is disabled, carries an
/// ⓘ and shows the reason on a tap.
///
/// Not a line underneath: the reason arrives with this entry's own answer,
/// half a second after the sheet has opened, and a line appearing then grew
/// the bottom-anchored sheet and pushed everything in it up. An icon inside the
/// button changes no height.
class _ReasonedButton extends StatelessWidget {
  const _ReasonedButton({
    required this.id,
    required this.icon,
    required this.label,
    required this.reason,
    required this.onPressed,
  });

  final String id;
  final IconData icon;
  final String label;
  final String? reason;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final why = reason;
    final button = SizedBox(
      width: double.infinity,
      child: OutlinedButton.icon(
        icon: Icon(icon),
        label: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(label),
            if (why != null) ...[
              const SizedBox(width: DashSpace.sm),
              const Icon(Icons.info_outline, size: DashIcon.md),
            ],
          ],
        ),
        onPressed: onPressed,
      ).tagged(id),
    );
    if (why == null) return button;
    // A disabled button takes no taps, so the tooltip's own detector gets
    // them; its message is also what a screen reader announces.
    return Tooltip(
      message: why,
      triggerMode: TooltipTriggerMode.tap,
      showDuration: const Duration(seconds: 5),
      child: button,
    );
  }
}

/// The one entry to everything the print has: the timelapse and photos the
/// server keeps, and whatever is still on the printer.
///
/// Absent for a print with none of the three. The printer half also needs a
/// server that has the search route — on an older one the sheet is still the
/// way to the timelapse and the photos, it simply has nothing to look for.
class _ArchiveMediaButton extends ConsumerWidget {
  const _ArchiveMediaButton({required this.archive, required this.onMedia});

  final Archive archive;
  final VoidCallback onMedia;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final searchable = ref.watch(archiveMediaSupportedProvider).orFalse;
    if (!archiveHasMedia(archive, printerSearchable: searchable)) {
      return const SizedBox.shrink();
    }
    return Padding(
      // The gap goes above, like every other row in the sheet — the slice
      // button is the one exception, and only because the delete button below
      // it brings none of its own.
      padding: const EdgeInsets.only(top: DashSpace.sm),
      child: SizedBox(
        width: double.infinity,
        child: logTag(
          'archive.media',
          OutlinedButton.icon(
            icon: const Icon(Icons.perm_media_outlined),
            label: Text(AppLocalizations.of(context).archiveMediaAction),
            onPressed: onMedia,
          ),
        ),
      ),
    );
  }
}

/// Delete-confirmation dialog with a "remove from statistics" choice. Shared
/// by single- and multi-delete (caller supplies [title]/[message]).
/// Returns `null` (cancel) or the `purge_stats` flag via `Navigator.pop`.
class _DeleteArchiveDialog extends StatefulWidget {
  const _DeleteArchiveDialog({required this.title, required this.message});

  final String title;
  final String message;

  @override
  State<_DeleteArchiveDialog> createState() => _DeleteArchiveDialogState();
}

class _DeleteArchiveDialogState extends State<_DeleteArchiveDialog> {
  bool _purgeStats = false;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return AlertDialog(
      title: Text(widget.title),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(widget.message),
          const SizedBox(height: DashSpace.sm),
          logTag(
            'archive_delete.purge_stats',
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              controlAffinity: ListTileControlAffinity.leading,
              value: _purgeStats,
              onChanged: (v) => setState(() => _purgeStats = v ?? false),
              title: Text(l10n.archiveDeletePurgeStats),
              subtitle: Text(l10n.archiveDeletePurgeStatsHint),
            ),
          ),
        ],
      ),
      actions: [
        logTag(
          'archive_delete.cancel',
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(l10n.cancel),
          ),
        ),
        logTag(
          'archive_delete.confirm',
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: theme.colorScheme.error,
              foregroundColor: theme.colorScheme.onError,
            ),
            onPressed: () => Navigator.pop(context, _purgeStats),
            child: Text(l10n.archiveDelete),
          ),
        ),
      ],
    );
  }
}

/// "Purge older than" dialog: pick a day threshold + purge-stats choice, see a
/// live count/size preview, then confirm. Returns `(days, purgeStats)` or
/// `null` on cancel.
class _PurgeOlderDialog extends ConsumerStatefulWidget {
  const _PurgeOlderDialog();

  @override
  ConsumerState<_PurgeOlderDialog> createState() => _PurgeOlderDialogState();
}

class _PurgeOlderDialogState extends ConsumerState<_PurgeOlderDialog> {
  static const _dayOptions = [7, 30, 90, 180, 365];

  int _days = 90;
  bool _purgeStats = false;
  AsyncValue<ArchivePurgePreview> _preview = const AsyncValue.loading();

  /// Only the newest preview may land. Switching 7 → 365 days quickly can bring
  /// the 7-day answer back last, and the confirm button would then delete a
  /// year's prints under a count of a week's.
  int _previewRequest = 0;

  @override
  void initState() {
    super.initState();
    _fetchPreview();
  }

  Future<void> _fetchPreview() async {
    final request = ++_previewRequest;
    setState(() => _preview = const AsyncValue.loading());
    try {
      final preview = await ref
          .read(archiveRepositoryProvider)
          .purgePreview(olderThanDays: _days, purgeStats: _purgeStats);
      if (mounted && request == _previewRequest) {
        setState(() => _preview = AsyncValue.data(preview));
      }
    } catch (e, st) {
      // Any failure, not only a refusal: anything else left the dialog on its
      // loading bar for good, with the confirm button dead.
      if (mounted && request == _previewRequest) {
        setState(() => _preview = AsyncValue.error(e, st));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final canDelete = _preview.value?.isEmpty == false;

    return AlertDialog(
      // At 200 % text the content is taller than a small phone.
      scrollable: true,
      title: Text(l10n.archivePurgeTitle),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          dashCombo<int>(
            context,
            id: 'archive_purge.days',
            label: Text(l10n.archivePurgeOlderThan),
            initialSelection: _days,
            onSelected: (v) {
              if (v == null || v == _days) return;
              setState(() => _days = v);
              _fetchPreview();
            },
            entries: [
              for (final d in _dayOptions)
                DropdownMenuEntry(
                  value: d,
                  label: l10n.archivePurgeDaysOption(d),
                  // Named per value: "purged 30 days" and "purged everything"
                  // are not the same report.
                  labelWidget: logTag(
                    'archive_purge.days.$d',
                    Text(l10n.archivePurgeDaysOption(d)),
                  ),
                ),
            ],
          ),
          const SizedBox(height: DashSpace.sm),
          _preview.when(
            loading: () => const Padding(
              padding: EdgeInsets.symmetric(vertical: DashSpace.sm),
              child: LinearProgressIndicator(),
            ),
            error: (_, _) => Text(
              l10n.archivePurgePreviewError,
              style: TextStyle(color: theme.colorScheme.error),
            ),
            data: (p) => Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  p.isEmpty
                      ? l10n.archivePurgeNothing
                      : l10n.archivePurgePreview(
                          p.count,
                          formatBytes(p.totalBytes),
                        ),
                  style: theme.textTheme.bodyMedium,
                ),
                // Also under "nothing to purge": the favourites may be why.
                if (p.favoritesKept > 0)
                  InlineNote(
                    l10n.archivePurgeFavoritesKept(p.favoritesKept),
                    padding: const EdgeInsets.only(top: DashSpace.xs),
                    icon: Icons.star,
                    // For the ink only: the favourite star's orange.
                    urgent: true,
                  ),
              ],
            ),
          ),
          logTag(
            'archive_purge.purge_stats',
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              controlAffinity: ListTileControlAffinity.leading,
              value: _purgeStats,
              onChanged: (v) {
                setState(() => _purgeStats = v ?? false);
                _fetchPreview();
              },
              title: Text(l10n.archiveDeletePurgeStats),
              subtitle: Text(l10n.archiveDeletePurgeStatsHint),
            ),
          ),
        ],
      ),
      actions: [
        logTag(
          'archive_purge.cancel',
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(l10n.cancel),
          ),
        ),
        logTag(
          'archive_purge.confirm',
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: theme.colorScheme.error,
              foregroundColor: theme.colorScheme.onError,
            ),
            onPressed: canDelete
                ? () => Navigator.pop(context, (
                    days: _days,
                    purgeStats: _purgeStats,
                  ))
                : null,
            child: Text(l10n.archiveDelete),
          ),
        ),
      ],
    );
  }
}

/// Archive filter/sort sheet. All choices write straight to
/// [archiveFiltersProvider]; the list behind the sheet re-filters live.
/// Option sets (materials, colors) are derived from the loaded [archives] so
/// only values that actually occur are offered.
class _ArchiveFilterSheet extends ConsumerWidget {
  const _ArchiveFilterSheet({required this.archives});

  final List<Archive> archives;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final filters = ref.watch(archiveFiltersProvider);
    final notifier = ref.read(archiveFiltersProvider.notifier);
    final printers = ref.watch(printerListProvider).value ?? const [];

    final materials = <String>{
      for (final a in archives) ...filamentTypeTokens(a.filamentType),
    };
    final sortedMaterials = materials.toList()..sort();

    final colors = <String>{for (final a in archives) ...a.filamentColors};

    // Printer options limited to those with archives present.
    final usedPrinterIds = {
      for (final a in archives)
        if (a.printerId != null) a.printerId!,
    };

    return logTag(
      'sheet.archive_filters',
      DraggableSheetSurface(
        initialSize: 0.6,
        maxSize: 0.9,
        minSize: 0.35,
        builder: (context, controller) => ListView(
          controller: controller,
          padding: const EdgeInsets.fromLTRB(
            DashSpace.gutter,
            0,
            DashSpace.gutter,
            DashSpace.xl,
          ),
          children: [
            // Fixed height so the header never resizes when the Clear button
            // toggles; the button keeps its slot via Visibility.maintainSize so
            // its appearance can't reflow the sheet content.
            SizedBox(
              height: DashSize.d48,
              child: Row(
                children: [
                  Text(l10n.archiveFilters, style: theme.textTheme.titleLarge),
                  const Spacer(),
                  Visibility(
                    visible: filters.activeCount > 0,
                    maintainSize: true,
                    maintainAnimation: true,
                    maintainState: true,
                    child: TextButton(
                      onPressed: () => notifier.state = ArchiveFilters(
                        // Keep the current search + sort; only clear filters.
                        query: filters.query,
                        sort: filters.sort,
                      ),
                      child: Text(l10n.archiveFiltersClear),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: DashSpace.sm),

            FilterGroupLabel(label: l10n.archiveSortLabel),
            _ChipWrap(
              children: [
                for (final s in ArchiveSort.values)
                  ChoiceChip(
                    label: Text(_sortLabel(l10n, s)),
                    selected: filters.sort == s,
                    onSelected: (_) =>
                        notifier.state = filters.copyWith(sort: s),
                  ),
              ],
            ),
            const SizedBox(height: DashSpace.lg),

            FilterGroupLabel(label: l10n.archiveFilterFileType),
            _ChipWrap(
              children: [
                for (final f in ArchiveFileType.values)
                  ChoiceChip(
                    label: Text(_fileTypeLabel(l10n, f)),
                    selected: filters.fileType == f,
                    onSelected: (_) =>
                        notifier.state = filters.copyWith(fileType: f),
                  ),
              ],
            ),
            const SizedBox(height: DashSpace.lg),

            FilterGroupLabel(label: l10n.archiveFilterFlags),
            _ChipWrap(
              children: [
                FilterChip(
                  avatar: Icon(
                    filters.favoritesOnly ? Icons.star : Icons.star_border,
                    size: DashIcon.md,
                  ),
                  label: Text(l10n.archiveFilterFavorites),
                  selected: filters.favoritesOnly,
                  onSelected: (v) =>
                      notifier.state = filters.copyWith(favoritesOnly: v),
                ),
                FilterChip(
                  label: Text(l10n.archiveFilterHideFailed),
                  selected: filters.hideFailed,
                  onSelected: (v) =>
                      notifier.state = filters.copyWith(hideFailed: v),
                ),
                FilterChip(
                  label: Text(l10n.archiveFilterHideDuplicates),
                  selected: filters.hideDuplicates,
                  onSelected: (v) =>
                      notifier.state = filters.copyWith(hideDuplicates: v),
                ),
                // Left on screen once chosen, even if the gate has since said
                // no: a filter nobody can see is one nobody can take off.
                if (filters.awaitingVerdictOnly ||
                    ref.watch(printOutcomeSupportedProvider).orFalse)
                  FilterChip(
                    label: Text(l10n.outcomeAwaiting),
                    selected: filters.awaitingVerdictOnly,
                    onSelected: (v) => notifier.state = filters.copyWith(
                      awaitingVerdictOnly: v,
                    ),
                  ),
              ],
            ),

            if (usedPrinterIds.isNotEmpty) ...[
              const SizedBox(height: DashSpace.lg),
              FilterGroupLabel(label: l10n.archiveFilterPrinter),
              _ChipWrap(
                children: [
                  for (final p in printers)
                    if (usedPrinterIds.contains(p.id))
                      FilterChip(
                        label: Text(p.name),
                        selected: filters.printerId == p.id,
                        onSelected: (v) => notifier.state = v
                            ? filters.copyWith(printerId: p.id)
                            : filters.copyWith(clearPrinter: true),
                      ),
                ],
              ),
            ],

            if (sortedMaterials.isNotEmpty) ...[
              const SizedBox(height: DashSpace.lg),
              FilterGroupLabel(label: l10n.archiveFilterMaterial),
              _ChipWrap(
                children: [
                  for (final m in sortedMaterials)
                    FilterChip(
                      label: Text(m),
                      selected: filters.material == m,
                      onSelected: (v) => notifier.state = v
                          ? filters.copyWith(material: m)
                          : filters.copyWith(clearMaterial: true),
                    ),
                ],
              ),
            ],

            if (colors.isNotEmpty) ...[
              const SizedBox(height: DashSpace.lg),
              if (filters.colors.length > 1)
                BesideOrBelow(
                  label: FilterGroupLabel(label: l10n.archiveFilterColors),
                  // OR/AND only matters once several colors are picked.
                  control: SegmentedButton<ColorFilterMode>(
                    style: const ButtonStyle(
                      minimumSize: WidgetStatePropertyAll(
                        Size(0, kMinInteractiveDimension),
                      ),
                    ),
                    segments: [
                      ButtonSegment(
                        value: ColorFilterMode.or,
                        label: Text(l10n.archiveColorModeAny),
                      ),
                      ButtonSegment(
                        value: ColorFilterMode.and,
                        label: Text(l10n.archiveColorModeAll),
                      ),
                    ],
                    selected: {filters.colorMode},
                    onSelectionChanged: (s) =>
                        notifier.state = filters.copyWith(colorMode: s.first),
                  ),
                )
              else
                FilterGroupLabel(label: l10n.archiveFilterColors),
              const SizedBox(height: DashSpace.xs),
              _ColorSwatchWrap(
                colors: colors.toList(),
                selected: filters.colors,
                onToggle: (c) {
                  final next = {...filters.colors};
                  if (!next.remove(c)) next.add(c);
                  notifier.state = filters.copyWith(colors: next);
                },
              ),
            ],
          ],
        ),
      ),
    );
  }

  String _sortLabel(AppLocalizations l10n, ArchiveSort s) => switch (s) {
    ArchiveSort.dateDesc => l10n.archiveSortDateDesc,
    ArchiveSort.dateAsc => l10n.archiveSortDateAsc,
    ArchiveSort.nameAsc => l10n.archiveSortNameAsc,
    ArchiveSort.nameDesc => l10n.archiveSortNameDesc,
    ArchiveSort.sizeDesc => l10n.archiveSortSizeDesc,
    ArchiveSort.sizeAsc => l10n.archiveSortSizeAsc,
  };

  String _fileTypeLabel(AppLocalizations l10n, ArchiveFileType f) =>
      switch (f) {
        ArchiveFileType.all => l10n.archiveFileTypeAll,
        ArchiveFileType.gcode => l10n.archiveFileTypeGcode,
        ArchiveFileType.source => l10n.archiveFileTypeSource,
      };
}

class _ChipWrap extends StatelessWidget {
  const _ChipWrap({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) =>
      Wrap(spacing: DashSpace.sm, runSpacing: DashSpace.xs, children: children);
}

/// Row of filament-color swatches; tapping one toggles it in the color filter.
class _ColorSwatchWrap extends StatelessWidget {
  const _ColorSwatchWrap({
    required this.colors,
    required this.selected,
    required this.onToggle,
  });

  final List<String> colors;
  final Set<String> selected;
  final ValueChanged<String> onToggle;

  @override
  Widget build(BuildContext context) {
    final t = DashTokens.of(context);
    // Each swatch brings its own 48 dp touch cell, so the wrap adds no gaps.
    return Wrap(
      children: [
        for (final hex in colors)
          _ColorSwatch(
            hex: hex,
            color: colorFromHex(hex),
            selected: selected.contains(hex),
            accent: t.accentGreen,
            border: t.subCardBorder,
            onTap: () => onToggle(hex),
          ),
      ],
    );
  }
}

class _ColorSwatch extends StatelessWidget {
  const _ColorSwatch({
    required this.hex,
    required this.color,
    required this.selected,
    required this.accent,
    required this.border,
    required this.onTap,
  });

  /// The filament colour code, which is the swatch's name for a screen reader.
  final String hex;
  final Color? color;
  final bool selected;
  final Color accent;
  final Color border;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    // Pick a readable check color for the swatch's own luminance.
    final checkColor = (color != null && color!.computeLuminance() > 0.5)
        ? Colors.black
        : Colors.white;
    return logTag(
      'archive.filter_color',
      selected: selected,
      Tooltip(
        message: hex,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: SizedBox.square(
            dimension: kMinInteractiveDimension,
            child: Center(
              child: Container(
                width: DashSize.d32,
                height: DashSize.d32,
                decoration: BoxDecoration(
                  color: color,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: selected ? accent : border,
                    width: selected ? DashStroke.heavy : DashStroke.hairline,
                  ),
                ),
                child: color == null
                    ? Icon(
                        Icons.help_outline,
                        size: DashIcon.sm,
                        applyTextScaling: false,
                        color: checkColor,
                      )
                    : (selected
                          ? Icon(
                              Icons.check,
                              size: DashIcon.sm,
                              applyTextScaling: false,
                              color: checkColor,
                            )
                          : null),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
