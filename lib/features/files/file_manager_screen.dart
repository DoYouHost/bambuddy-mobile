import 'dart:async';

import 'package:app_util/app_util.dart';
import 'package:material_ui/material_ui.dart';
import 'package:collection/collection.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:app_diagnostics/app_diagnostics.dart';
import '../../core/api/api_exceptions.dart';
import '../../core/api/endpoints.dart';
import '../../core/models/cost_center.dart';
import '../../core/models/current_user.dart';
import '../../core/models/library_file.dart';
import '../../core/models/library_folder.dart';
import '../../core/theme/dash_theme.dart';
import '../../l10n/app_localizations.dart';
import '../../l10n/server_refusal.dart';
import '../../data/library_repository.dart' show AddToQueueOutcome;
import '../../data/queue_repository.dart' show QueueCreateOptions;
import '../../providers.dart';
import '../common/api_failure_snack.dart';
import '../common/dash_async.dart';
import '../gcode/gcode_viewer_route.dart';
import '../common/device_files.dart';
import '../common/search_debouncer.dart';
import '../queue/queue_edit_screen.dart';
import 'upload_clears_plate.dart';
import '../queue/queue_removal.dart';
import '../slicer/slice_providers.dart';
import '../../data/pipelines_repository.dart' show PipelineSource;
import '../pipelines/pipeline_run_screen.dart';
import '../pipelines/pipelines_providers.dart' show canRunPipelinesProvider;
import '../slicer/slice_screen.dart';
import '../queue/queue_drafts.dart';
import 'file_manager_providers.dart';
import 'file_details_screen.dart';
import 'library_thumbnail.dart';
import 'queue_cost_center_sheet.dart';
import 'queue_target_sheet.dart';
import 'tag_sheets.dart';

/// File manager (library): folder navigation, thumbnails, file actions (print, queue,
/// rename, move, delete), folder CRUD, upload, and trash. UI pattern consistent with archive screen.
class FileManagerScreen extends ConsumerStatefulWidget {
  const FileManagerScreen({super.key, this.folderId});

  /// The folder to open on arrival — where an import just landed.
  final int? folderId;

  @override
  ConsumerState<FileManagerScreen> createState() => _FileManagerScreenState();
}

class _FileManagerScreenState extends ConsumerState<FileManagerScreen> {
  final _searchController = TextEditingController();
  final _debounce = SearchDebouncer(const Duration(milliseconds: 250));

  @override
  void initState() {
    super.initState();
    final folderId = widget.folderId;
    if (folderId == null) return;
    // The root listing has to land first: opening a folder keeps its tree.
    unawaited(
      ref.read(fileManagerProvider.future).then((_) {
        if (mounted) {
          ref.read(fileManagerProvider.notifier).openFolder(folderId);
        }
      }, onError: (Object _) {}),
    );
  }

  @override
  void dispose() {
    _debounce.dispose();
    _searchController.dispose();
    super.dispose();
  }

  AppLocalizations get _l10n => AppLocalizations.of(context);
  ScaffoldMessengerState get _messenger => ScaffoldMessenger.of(context);

  void _onSearchChanged(String q) {
    _debounce.run(q, (trimmed) {
      ref.read(fileManagerProvider.notifier).setQuery(trimmed);
    });
  }

  void _snack(String msg) => _messenger.snack(msg);

  /// Both halves of a failed action: the sentence, and the record that somebody
  /// was stopped. Unmounted — the screen was left while the request was in
  /// flight — there is neither a messenger nor an `l10n` to resolve, so only
  /// the record is written, marked as one that reached nobody.
  void _failed(AppApiException e, String action, {String? message}) => mounted
      ? showApiFailure(_messenger, e, _l10n, action: action, message: message)
      : recordActionFailure(e, action: action, shown: false);

  @override
  Widget build(BuildContext context) {
    final l10n = _l10n;
    final t = DashTokens.of(context);
    final async = ref.watch(fileManagerProvider);
    // Warm the slice gate so the per-file sheet can read it synchronously.
    ref.watch(slicerEnabledProvider);
    // The tag catalog, kept while the screen is up: the sheets open on it at
    // once, and its read is what settles the tag latch. Not once the latch has
    // said no — an older server would answer 404 on every visit.
    if (ref.watch(libraryTagsSupportedProvider).orFalse) {
      ref.watch(libraryTagsProvider);
    }
    final state = async.value;
    final selectionMode = state?.selectionMode ?? false;

    return DashBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: selectionMode
            ? _selectionAppBar(state!)
            : dashAppBar(
                context,
                title: l10n.fileManagerTitle,
                actions: [
                  logTag(
                    'files.sort',
                    IconButton(
                      tooltip: l10n.fmSortBy,
                      icon: const Icon(Icons.sort),
                      onPressed: state == null
                          ? null
                          : () => _openSortSheet(state),
                    ),
                  ),
                  logTag(
                    'files.trash',
                    IconButton(
                      tooltip: l10n.fmTrash,
                      icon: const Icon(Icons.recycling),
                      onPressed: () => context.push('/files/trash'),
                    ),
                  ),
                ],
              ),
        // Adding files or a subfolder here would be refused (#3201).
        floatingActionButton:
            selectionMode || state?.currentFolder?.canWrite == false
            ? null
            : logTag(
                'files.create',
                FloatingActionButton(
                  // The sheet offers no upload in an external read-only folder.
                  tooltip: state?.currentFolder?.externalReadonly == true
                      ? l10n.fmNewFolder
                      : l10n.fmAddFiles,
                  backgroundColor: t.accentGreen,
                  foregroundColor: t.onAccent,
                  onPressed: state == null
                      ? null
                      : () => _openCreateSheet(state),
                  child: const Icon(Icons.add),
                ),
              ),
        body: dashAsync(
          context,
          async,
          onRetry: () => ref.invalidate(fileManagerProvider),
          // Stats + breadcrumb stay pinned; the search/filter row rolls away
          // with the scrollable list below it.
          data: (s) => Column(
            children: [
              const _StatsBar(),
              _Breadcrumb(
                state: s,
                onOpen: (id) =>
                    ref.read(fileManagerProvider.notifier).openFolder(id),
              ),
              Expanded(child: _body(s)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _body(FileManagerState s) {
    final l10n = _l10n;
    // Search and the tag filter are both library-wide — folders of the current
    // directory would be noise next to results from everywhere.
    final folders = s.isSearching || s.isTagFiltering ? const [] : s.subfolders;
    final files = s.visibleFiles;
    final notifier = ref.read(fileManagerProvider.notifier);

    final Widget content;
    if (s.searching && files.isEmpty) {
      // Fetching search index, no results yet.
      content = const SliverFillRemaining(
        hasScrollBody: false,
        child: DashLoading(),
      );
    } else if (folders.isEmpty && files.isEmpty) {
      content = SliverEmptyState(
        message: s.fetchFailed
            ? l10n.connectFailed
            : s.isSearching || s.isTagFiltering || s.typeFilter != null
            ? l10n.fmNoMatches
            : l10n.fmEmpty,
        icon: s.fetchFailed ? Icons.cloud_off : Icons.folder_open_outlined,
      );
    } else {
      final me = ref.watch(currentUserProvider).value;
      content = SliverPadding(
        padding: const EdgeInsets.only(
          top: DashSpace.sm,
          bottom: DashSpace.fabClearance,
        ),
        sliver: SliverList.list(
          children: [
            for (final f in folders)
              _FolderTile(
                folder: f,
                me: me,
                onOpen: () => notifier.openFolder(f.id),
                onRename: () => _renameFolder(f),
                onMove: () => _moveFolder(f),
                onDelete: () => _deleteFolder(f),
              ),
            for (final f in files)
              _FileTile(
                file: f,
                selected: s.selected.contains(f.id),
                selectionMode: s.selectionMode,
                // Show folder location in global search results (root when none).
                folderLabel: s.isSearching
                    ? (s.folderName(f.folderId) ?? l10n.fmRoot)
                    : null,
                onTap: () {
                  if (s.selectionMode) {
                    notifier.toggleSelect(f.id);
                  } else {
                    _openFileSheet(f);
                  }
                },
                onLongPress: () => notifier.toggleSelect(f.id),
              ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: notifier.refresh,
      child: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          DashSliverSearchBar(
            child: _FilterRow(
              state: s,
              controller: _searchController,
              onSearch: _onSearchChanged,
            ),
          ),
          content,
        ],
      ),
    );
  }

  // --- Selection-mode app bar ---

  PreferredSizeWidget _selectionAppBar(FileManagerState s) {
    final l10n = _l10n;
    final notifier = ref.read(fileManagerProvider.notifier);
    return dashAppBar(
      context,
      title: l10n.fmSelectedCount(s.selected.length),
      leading: logTag(
        'files.selection_clear',
        IconButton(
          icon: const Icon(Icons.close),
          tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
          onPressed: notifier.clearSelection,
        ),
      ),
      actions: [
        if (ref.watch(libraryTagsSupportedProvider).orFalse)
          logTag(
            'files.tag_selected',
            IconButton(
              tooltip: l10n.fmTags,
              icon: const Icon(Icons.sell_outlined),
              onPressed: s.selected.isEmpty ? null : () => _tagSelected(s),
            ),
          ),
        // Server 1.2.6+ only, and meaningless below two files — a group of one
        // expresses no choice and the server refuses it.
        if (ref.watch(crossModelVariantsProvider).orFalse)
          logTag(
            'files.group_variants',
            IconButton(
              tooltip: l10n.fmGroupAsVariants,
              icon: const Icon(Icons.alt_route),
              onPressed: s.selected.length < 2
                  ? null
                  : () => _groupAsVariants(s),
            ),
          ),
        logTag(
          'files.add_to_queue',
          IconButton(
            tooltip: l10n.fmAddToQueue,
            icon: const Icon(Icons.playlist_add),
            onPressed: s.selected.isEmpty ? null : () => _addSelectedToQueue(s),
          ),
        ),
        logTag(
          'files.delete_selected',
          IconButton(
            tooltip: l10n.fmDelete,
            icon: const Icon(Icons.delete_outline),
            onPressed: s.selected.isEmpty ? null : () => _deleteSelected(s),
          ),
        ),
      ],
    );
  }

  void _openCreateSheet(FileManagerState s) {
    final l10n = _l10n;
    dashSheet<void>(
      context,
      scrollControlled: false,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.create_new_folder_outlined),
              title: Text(l10n.fmNewFolder),
              onTap: () {
                Navigator.pop(ctx);
                _createFolder(s);
              },
            ).tagged('files.new_folder'),
            // A read-only mount refuses uploads (`library.py`, 403) whatever
            // `can_write` says. New folder stays: the server takes it, as a
            // library-only folder with nothing behind it on the mount.
            if (s.currentFolder?.externalReadonly != true)
              ListTile(
                leading: const Icon(Icons.upload_file_outlined),
                title: Text(l10n.fmUpload),
                onTap: () {
                  Navigator.pop(ctx);
                  _uploadFile(s);
                },
              ).tagged('files.upload'),
          ],
        ),
      ),
    );
  }

  void _openSortSheet(FileManagerState s) {
    final l10n = _l10n;
    final notifier = ref.read(fileManagerProvider.notifier);
    dashSheet<void>(
      context,
      scrollControlled: false,
      builder: (ctx) => SafeArea(
        // Six options fit at the default text scale and stop fitting well before
        // the largest one, so this scrolls for the same reason the file sheet
        // above does.
        child: ListView(
          shrinkWrap: true,
          children: [
            for (final entry in <(FileSort, String)>[
              (FileSort.dateDesc, l10n.fmSortDateNewest),
              (FileSort.dateAsc, l10n.fmSortDateOldest),
              (FileSort.nameAsc, l10n.fmSortNameAZ),
              (FileSort.nameDesc, l10n.fmSortNameZA),
              (FileSort.sizeDesc, l10n.fmSortSizeLargest),
              (FileSort.sizeAsc, l10n.fmSortSizeSmallest),
            ])
              ListTile(
                leading: Icon(
                  s.sort == entry.$1
                      ? Icons.radio_button_checked
                      : Icons.radio_button_unchecked,
                ),
                title: Text(entry.$2),
                onTap: () {
                  notifier.setSort(entry.$1);
                  Navigator.pop(ctx);
                },
              ).tagged('files.sort_option'),
          ],
        ),
      ),
    );
  }

  void _openFileSheet(LibraryFile file) {
    final l10n = _l10n;
    // Slicing only applies to un-sliced models (not gcode), and only when the
    // server's slicer sidecar is enabled.
    final canSlice =
        ref.read(slicerEnabledProvider).orFalse && !file.isPrintable;
    final tagsSupported = ref.read(libraryTagsSupportedProvider).orFalse;
    // Settled by the listing this file came from, so one read is the answer.
    final extrasSupported = ref.read(libraryFileExtrasProvider).orFalse;
    // A file on a mount moves too, its bytes with it, as the web offers; one on
    // a read-only mount would only be skipped (`source_readonly`).
    final inReadOnlyMount =
        file.isExternal &&
        (ref
                .read(fileManagerProvider)
                .value
                ?.allFolders
                .firstWhereOrNull((f) => f.id == file.folderId)
                ?.externalReadonly ??
            false);
    dashSheet<void>(
      context,
      scrollControlled: false,
      builder: (ctx) => SafeArea(
        // Scrollable, not a Column: this sheet reaches nine tiles plus the
        // thumbnail header (print + preview *or* slice, two for variants, tags,
        // and three more for a local file), which is taller than the half-screen
        // a bottom sheet gets. As a Column that is a RenderFlex overflow with the
        // last actions simply unreachable.
        child: ListView(
          shrinkWrap: true,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                DashSpace.gutter,
                0,
                DashSpace.gutter,
                DashSpace.md,
              ),
              child: Row(
                children: [
                  LibraryThumbnail(
                    fileId: file.id,
                    hasThumbnail: file.thumbnailPath != null,
                    size: DashSize.d56,
                  ),
                  const SizedBox(width: DashSpace.md),
                  Expanded(
                    child: Text(
                      file.displayName,
                      style: Theme.of(ctx).textTheme.titleMedium,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            if (file.isPrintable) ...[
              ListTile(
                leading: const Icon(Icons.print_outlined),
                title: Text(l10n.fmPrint),
                onTap: () {
                  Navigator.pop(ctx);
                  _printFile(file);
                },
              ).tagged('file_actions.print'),
              ListTile(
                leading: const Icon(Icons.view_in_ar_outlined),
                title: Text(l10n.gcodeViewerOpen),
                onTap: () {
                  Navigator.pop(ctx);
                  _previewGcode(file);
                },
              ).tagged('file_actions.preview_gcode'),
            ],
            // Only for a file that is actually grouped, so the action never
            // appears on a server that has no variant groups at all.
            if (file.hasVariants) ...[
              ListTile(
                leading: const Icon(Icons.alt_route),
                title: Text(l10n.fmQueueAsVariants),
                subtitle: Text(l10n.fmVariantsMemberCount(file.variantCount)),
                onTap: () {
                  Navigator.pop(ctx);
                  _queueAsVariants(file);
                },
              ).tagged('file_actions.queue_variants'),
              ListTile(
                leading: const Icon(Icons.call_split),
                title: Text(l10n.fmUngroupVariants),
                onTap: () {
                  Navigator.pop(ctx);
                  _ungroupVariants(file);
                },
              ).tagged('file_actions.ungroup_variants'),
            ],
            if (canSlice)
              ListTile(
                leading: const Icon(Icons.layers_outlined),
                title: Text(l10n.sliceAction),
                onTap: () {
                  Navigator.pop(ctx);
                  _sliceFile(file);
                },
              ).tagged('file_actions.slice'),
            // Slice and dispatch in one go, using a saved bundle. Sits next to
            // Slice because it needs the same source and the same permission
            // to produce a print — only the picking of profiles differs.
            //
            // Its own [Consumer], where every other row here reads with
            // `ref.read`: this gate is the one that is not settled yet. It is a
            // probe of the server's routes, so it resolves after the first
            // frames — and the screen's `ref` cannot rebuild a sheet that lives
            // in its own route, which left the action missing on a server that
            // does have pipelines.
            if (canSlice)
              Consumer(
                builder: (_, sheetRef, _) =>
                    sheetRef.watch(canRunPipelinesProvider).orFalse
                    ? ListTile(
                        leading: const Icon(Icons.account_tree_outlined),
                        title: Text(l10n.pipelineRun),
                        onTap: () {
                          Navigator.pop(ctx);
                          _runPipeline(file);
                        },
                      ).tagged('file_actions.run_pipeline')
                    : const SizedBox.shrink(),
              ),
            ListTile(
              leading: const Icon(Icons.playlist_add),
              title: Text(l10n.fmAddToQueue),
              onTap: () {
                Navigator.pop(ctx);
                _addToQueue(file);
              },
            ).tagged('file_actions.add_to_queue'),
            // Offered for external files too: a tag is a row in the server's
            // database, not a change to the file on the host's disk.
            if (tagsSupported)
              ListTile(
                leading: const Icon(Icons.sell_outlined),
                title: Text(l10n.fmTags),
                subtitle: Text(
                  file.tags.isEmpty
                      ? l10n.fmTagsNone
                      : file.tagNames.join(', '),
                ),
                onTap: () {
                  Navigator.pop(ctx);
                  _tagFile(file);
                },
              ).tagged('file_actions.tags'),
            // External files too: photos, link and notes live in the server's
            // database, not in the file on the host's disk.
            if (extrasSupported)
              ListTile(
                leading: const Icon(Icons.photo_library_outlined),
                title: Text(l10n.fmFileDetails),
                onTap: () {
                  Navigator.pop(ctx);
                  context.push(
                    fileDetailsRoute(file.id, name: file.displayName),
                  );
                },
              ).tagged('file_actions.details'),
            if (!file.isExternal)
              ListTile(
                leading: const Icon(Icons.drive_file_rename_outline),
                title: Text(l10n.fmRename),
                onTap: () {
                  Navigator.pop(ctx);
                  _renameFile(file);
                },
              ).tagged('file_actions.rename'),
            if (!inReadOnlyMount)
              ListTile(
                leading: const Icon(Icons.drive_file_move_outline),
                title: Text(l10n.fmMoveTo),
                onTap: () {
                  Navigator.pop(ctx);
                  _moveFile(file);
                },
              ).tagged('file_actions.move'),
            if (!file.isExternal)
              ListTile(
                leading: const Icon(Icons.delete_outline),
                title: Text(l10n.fmDelete),
                onTap: () {
                  Navigator.pop(ctx);
                  _deleteFile(file);
                },
              ).tagged('file_actions.delete'),
          ],
        ),
      ),
    );
  }

  Future<void> _createFolder(FileManagerState s) async {
    final name = await _promptName(
      title: _l10n.fmNewFolder,
      label: _l10n.fmFolderName,
    );
    if (name == null || name.isEmpty || !mounted) return;
    try {
      await ref
          .read(libraryRepositoryProvider)
          .createFolder(name, parentId: s.currentFolderId);
      if (!mounted) return;
      await ref.read(fileManagerProvider.notifier).refresh();
      if (!mounted) return;
      _snack(_l10n.fmFolderCreated);
    } on AppApiException catch (e) {
      _failed(e, 'files.new_folder');
    }
  }

  Future<void> _renameFolder(LibraryFolder folder) async {
    final name = await _promptName(
      title: _l10n.fmRenameFolder,
      label: _l10n.fmFolderName,
      initial: folder.name,
    );
    if (name == null || name.isEmpty || name == folder.name || !mounted) {
      return;
    }
    try {
      await ref.read(libraryRepositoryProvider).renameFolder(folder.id, name);
      if (!mounted) return;
      await ref.read(fileManagerProvider.notifier).refresh();
      if (!mounted) return;
      _snack(_l10n.fmRenamed);
    } on AppApiException catch (e) {
      _failed(e, 'files.folder.rename');
    }
  }

  Future<void> _moveFolder(LibraryFolder folder) async {
    final state = ref.read(fileManagerProvider).value;
    if (state == null) return;
    final target = await _pickFolder(
      state,
      block: (target) => folderMoveBlock(state.allFolders, folder, target),
    );
    if (target == null || !mounted) return; // cancelled
    try {
      await ref
          .read(libraryRepositoryProvider)
          .moveFolder(folder.id, parentId: target.moveTargetId);
      if (!mounted) return;
      await ref.read(fileManagerProvider.notifier).refresh();
      if (!mounted) return;
      _snack(_l10n.fmMoved);
    } on AppApiException catch (e) {
      _failed(e, 'files.folder.move');
    }
  }

  Future<void> _deleteFolder(LibraryFolder folder) async {
    final ok = await confirmDialog(
      context,
      id: 'files.folder_delete_confirm',
      title: _l10n.fmDeleteFolder,
      message: _l10n.fmDeleteFolderConfirm(folder.name),
      confirmLabel: _l10n.fmDelete,
      destructive: true,
    );
    if (!ok || !mounted) return;
    try {
      await ref.read(libraryRepositoryProvider).deleteFolder(folder.id);
      if (!mounted) return;
      await ref.read(fileManagerProvider.notifier).refresh();
      if (!mounted) return;
      _snack(_l10n.fmDeleted);
    } on AppApiException catch (e) {
      _failed(e, 'files.folder.delete');
    }
  }

  Future<void> _renameFile(LibraryFile file) async {
    final name = await _promptName(
      title: _l10n.fmRenameFile,
      label: _l10n.fmFileName,
      initial: file.filename,
    );
    if (name == null || name.isEmpty || name == file.filename || !mounted) {
      return;
    }
    try {
      await ref.read(libraryRepositoryProvider).renameFile(file.id, name);
      if (!mounted) return;
      await ref.read(fileManagerProvider.notifier).refresh();
      if (!mounted) return;
      _snack(_l10n.fmRenamed);
    } on AppApiException catch (e) {
      _failed(e, 'file_actions.rename');
    }
  }

  Future<void> _moveFile(LibraryFile file) async {
    final state = ref.read(fileManagerProvider).value;
    if (state == null) return;
    final target = await _pickFolder(
      state,
      // Where the file is, not the folder on screen: search and the tag filter
      // list files from every folder.
      block: (target) => fileMoveBlock(file.folderId, target),
    );
    if (target == null || !mounted) return; // cancelled
    try {
      final outcome = await ref.read(libraryRepositoryProvider).moveFiles([
        file.id,
      ], folderId: target.moveTargetId);
      // Nothing moved: skipped with a reason, or gone before the server got to
      // it. Recorded even if the screen was left, and nothing to refresh.
      if (outcome.moved == 0) {
        final reason = outcome.skipReason;
        // The record keeps the code only: the reason names the file and the
        // mount's path, which stay out of a bug report.
        return _failed(
          ApiException(
            AppErrorCode.badResponse,
            statusCode: 200,
            detail: outcome.skipCode,
            method: 'POST',
            path: Endpoints.libraryFilesMove,
          ),
          'file_actions.move',
          message: mounted
              ? (reason == null
                    ? _l10n.fmNotMoved
                    : _l10n.fmNotMovedReason(reason))
              : null,
        );
      }
      if (!mounted) return;
      await ref.read(fileManagerProvider.notifier).refresh();
      if (!mounted) return;
      _snack(_l10n.fmMoved);
    } on AppApiException catch (e) {
      _failed(e, 'file_actions.move');
    }
  }

  Future<void> _deleteFile(LibraryFile file) async {
    final ok = await confirmDialog(
      context,
      id: 'files.delete_confirm',
      title: _l10n.fmDeleteFile,
      message: _l10n.fmDeleteFileConfirm(file.displayName),
      confirmLabel: _l10n.fmDelete,
    );
    if (!ok || !mounted) return;
    try {
      await ref.read(libraryRepositoryProvider).deleteFile(file.id);
      if (!mounted) return;
      await ref.read(fileManagerProvider.notifier).refresh();
      if (!mounted) return;
      _snack(_l10n.fmDeleted);
    } on AppApiException catch (e) {
      _failed(e, 'file_actions.delete');
    }
  }

  Future<void> _deleteSelected(FileManagerState s) async {
    final ids = s.selected.toList();
    final ok = await confirmDialog(
      context,
      id: 'files.bulk_delete_confirm',
      title: _l10n.fmDelete,
      message: _l10n.fmDeleteSelectedConfirm(ids.length),
      confirmLabel: _l10n.fmDelete,
    );
    if (!ok || !mounted) return;
    try {
      await ref.read(libraryRepositoryProvider).bulkDelete(fileIds: ids);
      if (!mounted) return;
      ref.read(fileManagerProvider.notifier).clearSelection();
      await ref.read(fileManagerProvider.notifier).refresh();
      if (!mounted) return;
      _snack(_l10n.fmDeleted);
    } on AppApiException catch (e) {
      _failed(e, 'files.delete_selected');
    }
  }

  /// Bulk tagging. Selection survives on purpose when nothing was applied
  /// (cancelled sheet), so a mis-tap doesn't cost the user their selection.
  Future<void> _tagSelected(FileManagerState s) async {
    final changed = await showBulkTagsSheet(context, s.selected.toList());
    if (!changed || !mounted) return;
    ref.read(fileManagerProvider.notifier).clearSelection();
    await ref.read(fileManagerProvider.notifier).refresh();
  }

  Future<void> _tagFile(LibraryFile file) async {
    final changed = await showFileTagsSheet(context, file);
    if (!changed || !mounted) return;
    await ref.read(fileManagerProvider.notifier).refresh();
    if (mounted) _snack(_l10n.fmTagsSaved);
  }

  /// Group the selection as cross-model alternatives (server #671).
  ///
  /// Two files minimum, and the selection order is the priority order the
  /// scheduler will use. The server refuses a file that already belongs to
  /// another group (409) — surfaced as-is rather than pre-checked, because the
  /// listing we hold can be stale and the server's answer cannot.
  Future<void> _groupAsVariants(FileManagerState s) async {
    final ids = s.selected.toList();
    try {
      final group = await ref
          .read(libraryRepositoryProvider)
          .createVariantGroup(ids);
      if (!mounted) return;
      ref.read(fileManagerProvider.notifier).clearSelection();
      await ref.read(fileManagerProvider.notifier).refresh();
      if (!mounted) return;
      _snack(_l10n.fmVariantsGrouped(group.members.length));
    } on AppApiException catch (e) {
      _failed(e, 'files.group_variants');
    }
  }

  /// Queue [file]'s whole group as one cross-model job — the point of grouping.
  ///
  /// Fetches the group first rather than trusting the cached row: the listing
  /// carries only a count, and the scheduler needs the members in their
  /// priority order. A group that vanished between listing and tap comes back
  /// as null, which is the same "nothing to queue" as an ungrouped file.
  Future<void> _queueAsVariants(LibraryFile file) async {
    // Taken before the first await: the gates below are read after it.
    final providers = ProviderScope.containerOf(context, listen: false);
    try {
      final group = await ref
          .read(libraryRepositoryProvider)
          .variantGroupForFile(file.id);
      if (group == null || group.members.length < 2) {
        if (!mounted) return;
        _snack(_l10n.fmVariantsGone);
        return;
      }
      // Billing refuses a job without a cost center, and no form here sets one.
      final billing = await settledBillingEnabled(providers);
      final centerId = billing ? await _askCostCenter(1) : null;
      if (billing && centerId == null) return;
      await providers.read(queueRepositoryProvider).addCrossModel(
        [for (final m in group.members) m.libraryFileId],
        options: QueueCreateOptions(
          confirmOutcome: await _confirmOutcomeDefault(providers),
          costCenterId: centerId,
        ),
      );
      if (!mounted) return;
      _snack(_l10n.fmAddedToQueue);
    } on AppApiException catch (e) {
      // A billing server refuses the job for want of a cost center; the
      // queue's own wording says what to do about it.
      _failed(
        e,
        'file_actions.queue_variants',
        message: queueRefusal(_l10n, e),
      );
    }
  }

  /// Dissolve the group [file] belongs to, so each file stands alone again.
  Future<void> _ungroupVariants(LibraryFile file) async {
    final groupId = file.variantGroupId;
    if (groupId == null) return;
    try {
      await ref.read(libraryRepositoryProvider).deleteVariantGroup(groupId);
      if (!mounted) return;
      await ref.read(fileManagerProvider.notifier).refresh();
      if (!mounted) return;
      _snack(_l10n.fmVariantsUngrouped);
    } on AppApiException catch (e) {
      _failed(e, 'file_actions.ungroup_variants');
    }
  }

  Future<void> _addSelectedToQueue(FileManagerState s) async {
    final only = s.selected.length == 1
        ? s.files.where((f) => f.id == s.selected.single).firstOrNull
        : null;
    if (only != null && await _billingOn()) {
      final added = await _printFile(only, schedule: QueueScheduleType.queue);
      if (added && mounted) {
        ref.read(fileManagerProvider.notifier).clearSelection();
      }
      return;
    }
    final added = await _queueFiles(
      s.selected.toList(),
      'files.add_to_queue',
      slicedFor: [
        for (final f in s.files)
          if (s.selected.contains(f.id)) f.slicedForModel,
      ],
    );
    if (added && mounted) {
      ref.read(fileManagerProvider.notifier).clearSelection();
    }
  }

  /// On a billing server the job needs a cost center, which only the print form
  /// can set: one file opens it, lined up rather than started.
  Future<void> _addToQueue(LibraryFile file) async {
    if (await _billingOn()) {
      await _printFile(file, schedule: QueueScheduleType.queue);
      return;
    }
    await _queueFiles(
      [file.id],
      'file_actions.add_to_queue',
      slicedFor: [file.slicedForModel],
    );
  }

  Future<bool> _billingOn() =>
      settledBillingEnabled(ProviderScope.containerOf(context, listen: false));

  /// The cost center a bulk add is charged to, asked of the user. Null — after
  /// saying why — when there is nothing to ask: the session may not list its
  /// centers, may print to none, or the list did not load; or the user backed
  /// out.
  Future<int?> _askCostCenter(int jobCount) async {
    final List<CostCenter>? centers;
    try {
      centers = await ref.read(printableCostCentersProvider.future);
    } on AppApiException catch (e) {
      if (mounted) _failed(e, 'files.cost_centers');
      return null;
    }
    if (!mounted) return null;
    if (centers == null) {
      _snack(_l10n.queueBillingCostCentersRefused);
      return null;
    }
    if (centers.isEmpty) {
      _snack(_l10n.queueBillingNoCostCenter);
      return null;
    }
    return showQueueCostCenterSheet(
      context,
      jobCount: jobCount,
      centers: centers,
    );
  }

  /// No form here to show the "ask how it came out" switch, so a job asks
  /// exactly when the server's own default says to — what the server does
  /// itself on its other paths without a dialog
  /// (`confirm_outcome_for_new_queue_item`). Waited for: `POST /queue/` reads no
  /// default, so an answer still on its way would go out as `false`.
  Future<bool?> _confirmOutcomeDefault(ProviderContainer providers) async {
    final supported = await settledGate(
      providers,
      queueOutcomeProvider,
    ).catchError((Object _) => false);
    return supported
        ? await settledGate(
            providers,
            defaultConfirmOutcomeProvider,
          ).catchError((Object _) => false)
        : null;
  }

  /// What to tell the user about a file the server refused: the reasons a bulk
  /// add meets, then the queue's own (billing among them), else its words.
  String _refusal(AppApiException e) {
    final detail = e.detail;
    return (detail == null
            ? null
            : knownRefusal(_l10n, detail, _queueRefusals)) ??
        queueRefusal(_l10n, e);
  }

  /// One `POST /queue/` per file, each charged to [centerId] — the bulk route
  /// cannot carry one. A file the server refuses is counted and the rest go on;
  /// only a refusal is caught here, so anything unexpected still surfaces.
  /// Throws, like the bulk route, when nothing was queued.
  Future<AddToQueueOutcome> _addEach(
    List<int> ids,
    QueueTarget target,
    int centerId,
  ) async {
    final providers = ProviderScope.containerOf(context, listen: false);
    final repo = ref.read(queueRepositoryProvider);
    final confirmOutcome = await _confirmOutcomeDefault(providers);
    var added = 0;
    final reasons = <String>[];
    AppApiException? first;
    for (final id in ids) {
      try {
        await repo.addFromLibraryFile(
          id,
          printerId: target.printerId,
          options: QueueCreateOptions(
            targetModel: target.model,
            confirmOutcome: confirmOutcome,
            costCenterId: centerId,
          ),
        );
        added++;
      } on AppApiException catch (e) {
        first ??= e;
        reasons.add(_refusal(e));
      }
    }
    if (added == 0 && first != null) throw first;
    return (added: added, rejections: reasons);
  }

  /// Queues [ids], first asking where when the server can be told (#3112).
  /// Returns whether anything was queued.
  Future<bool> _queueFiles(
    List<int> ids,
    String action, {
    required List<String?> slicedFor,
  }) async {
    final repo = ref.read(libraryRepositoryProvider);
    // The bulk route checks no budget and takes no cost center, so on a billing
    // server it would queue jobs that can then never start: each file goes in
    // on its own request instead, charged to the center asked for here.
    final billing = await _billingOn();
    final centerId = billing ? await _askCostCenter(ids.length) : null;
    if (billing && centerId == null) return false;
    if (!mounted) return false;
    try {
      QueueTarget target = (printerId: null, model: null);
      final canTarget = await settledGate(
        ProviderScope.containerOf(context, listen: false),
        libraryQueueTargetProvider,
      ).catchError((Object _) => false);
      if (!mounted) return false;
      if (canTarget) {
        final printers = await ref
            .read(printersRepositoryProvider)
            .fetchPrinters();
        if (!mounted) return false;
        // Nothing active leaves only "from the file", which is what an
        // unasked add does anyway.
        if (printers.any((p) => p.isActive != false)) {
          final picked = await showQueueTargetSheet(
            context,
            fileCount: ids.length,
            printers: printers,
            slicedFor: slicedFor,
          );
          if (picked == null || !mounted) return false;
          target = picked;
        }
      }
      final outcome = centerId == null
          ? await repo.addToQueue(
              ids,
              printerId: target.printerId,
              targetModel: target.model,
            )
          : await _addEach(ids, target, centerId);
      if (!mounted) return true;
      final l10n = _l10n;
      _snack(
        outcome.rejections.isEmpty
            ? l10n.fmAddedToQueue
            : l10n.fmAddedToQueuePartial(
                outcome.added,
                ids.length,
                knownRefusal(l10n, outcome.rejections.first, _queueRefusals) ??
                    outcome.rejections.first,
              ),
      );
      return true;
    } on AppApiException catch (e) {
      if (mounted) {
        showApiFailure(
          _messenger,
          e,
          _l10n,
          action: action,
          message: _refusal(e),
        );
      } else {
        _failed(e, action);
      }
      return false;
    }
  }

  /// Print: the full print form, opened on ASAP. The job is configured before
  /// the queue item exists, so nothing can dispatch it mid-setup.
  Future<bool> _printFile(
    LibraryFile file, {
    QueueScheduleType schedule = QueueScheduleType.asap,
  }) {
    return openQueueCreate(
      context,
      draft: libraryFileQueueDraft(file),
      schedule: schedule,
    );
  }

  /// G-code preview: opens the full-screen 3D viewer for a sliced library file.
  void _previewGcode(LibraryFile file) {
    context.push(
      gcodeViewerRoute(libraryFileId: file.id, title: file.displayName),
    );
  }

  /// Run a saved pipeline against this file — slices it and dispatches the
  /// copies without going through the four pickers.
  Future<void> _runPipeline(LibraryFile file) async {
    await showPipelineRunScreen(
      context,
      source: PipelineSource.libraryFile(file.id),
      sourceName: file.displayName,
    );
  }

  Future<void> _sliceFile(LibraryFile file) async {
    final sliced = await showSliceScreen(
      context,
      SliceTarget.libraryFile(file.id, file.displayName),
    );
    // A completed slice adds a new gcode file to the library — refresh.
    if (sliced && mounted) {
      await ref.read(fileManagerProvider.notifier).refresh();
      ref.invalidate(libraryStatsProvider);
    }
  }

  Future<void> _uploadFile(FileManagerState s) async {
    final l10n = _l10n;
    final picked = await pickFileFromDevice();
    if (!mounted) return;
    final file = picked.file;
    if (file == null) {
      if (picked.outcome == DeviceFileOutcome.failed) {
        _snack(l10n.fmUploadFailed);
      }
      return;
    }

    final clears = await askUploadClearsPlate(context, ref, file.name);
    if (clears == null || !mounted) return;
    _snack(l10n.fmUploading);
    try {
      await ref
          .read(libraryRepositoryProvider)
          .uploadFile(
            filePath: file.path,
            filename: file.name,
            folderId: s.currentFolderId,
            clearsPlate: clears,
          );
      if (!mounted) return;
      await ref.read(fileManagerProvider.notifier).refresh();
      if (!mounted) return;
      ref.invalidate(libraryStatsProvider);
      _snack(l10n.fmUploaded(file.name));
    } on AppApiException catch (e) {
      _failed(e, 'files.upload');
    }
  }

  Future<String?> _promptName({
    required String title,
    required String label,
    String? initial,
  }) => promptName(context, title: title, label: label, initial: initial);

  /// The move target picker, the folder tree as the web's `FolderTargetList`
  /// draws it: the root, then every folder indented by depth. A row [block]
  /// refuses stays in the tree, dimmed, with the reason under its name, so the
  /// tree keeps its shape and nobody wonders where a folder went.
  Future<LibraryFolder?> _pickFolder(
    FileManagerState s, {
    required MoveBlock? Function(LibraryFolder? target) block,
  }) {
    final l10n = _l10n;
    final rows = folderRows(s.allFolders);
    String? why(MoveBlock? b) => switch (b) {
      null => null,
      MoveBlock.current => l10n.fmMoveBlockedCurrent,
      MoveBlock.self => l10n.fmMoveBlockedSelf,
      MoveBlock.inside => l10n.fmMoveBlockedInside,
      MoveBlock.external => l10n.fmMoveBlockedExternal,
      MoveBlock.readOnly => l10n.fmMoveBlockedReadOnly,
      MoveBlock.notWritable => l10n.fmMoveBlockedNotWritable,
    };
    Widget tile(
      BuildContext ctx, {
      required IconData icon,
      required String name,
      required int depth,
      required MoveBlock? blocked,
      required LibraryFolder picked,
    }) {
      final reason = why(blocked);
      return ListTile(
        enabled: reason == null,
        contentPadding: EdgeInsetsDirectional.only(
          start: DashSpace.gutter + DashSpace.lg * depth,
          end: DashSpace.gutter,
        ),
        leading: Icon(icon),
        title: Text(name),
        subtitle: reason == null ? null : Text(reason),
        onTap: () => Navigator.pop(ctx, picked),
      );
    }

    return dashSheet<LibraryFolder>(
      context,
      scrollControlled: false,
      builder: (ctx) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: DashSpace.gutter,
                vertical: DashSpace.lg,
              ),
              child: Text(
                l10n.fmMoveTo,
                style: Theme.of(ctx).textTheme.titleMedium,
              ),
            ),
            tile(
              ctx,
              icon: Icons.home_outlined,
              name: l10n.fmRoot,
              depth: 0,
              blocked: block(null),
              // Sentinel for root.
              picked: const LibraryFolder(id: -1, name: ''),
            ).tagged('files.move_target_root'),
            for (final row in rows)
              tile(
                ctx,
                icon: Icons.folder_outlined,
                name: row.folder.name,
                depth: row.depth,
                blocked: block(row.folder),
                picked: row.folder,
              ).tagged('files.move_target'),
          ],
        ),
      ),
    );
  }
}

/// Helper: for root selection from [_pickFolder] we return sentinel id=-1;
/// translate to `folderId=null` in move call.
extension on LibraryFolder {
  int? get moveTargetId => id == -1 ? null : id;
}

class _StatsBar extends ConsumerWidget {
  const _StatsBar();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final t = DashTokens.of(context);
    final stats = ref.watch(libraryStatsProvider).value;
    if (stats == null) return const SizedBox.shrink();
    final parts = <String>[
      if (stats.totalFiles != null) l10n.fmStatsFiles(stats.totalFiles!),
      if (stats.totalFolders != null) l10n.fmStatsFolders(stats.totalFolders!),
      if (stats.totalSizeBytes != null) formatBytes(stats.totalSizeBytes!),
      if (stats.freeBytes != null)
        l10n.fmStatsFree(formatBytes(stats.freeBytes!)),
    ];
    if (parts.isEmpty) return const SizedBox.shrink();
    return Container(
      width: double.infinity,
      color: t.subCard,
      padding: const EdgeInsets.symmetric(
        horizontal: DashSpace.gutter,
        vertical: DashSpace.sm,
      ),
      child: Text(
        parts.join('  ·  '),
        textAlign: TextAlign.center,
        style: t.monoLabel,
      ),
    );
  }
}

class _Breadcrumb extends StatelessWidget {
  const _Breadcrumb({required this.state, required this.onOpen});

  final FileManagerState state;
  final void Function(int? folderId) onOpen;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final t = DashTokens.of(context);
    final crumbs = state.breadcrumb;
    TextStyle crumbStyle(bool current) =>
        t.bodyBold.copyWith(color: current ? t.textPrimary : t.accentGreenInk);
    return SizedBox(
      height: DashSize.d48,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: DashSpace.gutter),
        children: [
          TextButton.icon(
            icon: Icon(
              Icons.home_outlined,
              size: DashIcon.md,
              color: crumbs.isEmpty ? t.textTertiary : t.accentGreenInk,
            ),
            label: Text(l10n.fmRoot, style: crumbStyle(crumbs.isEmpty)),
            onPressed: crumbs.isEmpty ? null : () => onOpen(null),
          ).tagged('files.crumb_root'),
          for (var i = 0; i < crumbs.length; i++) ...[
            Icon(Icons.chevron_right, size: DashIcon.md, color: t.textTertiary),
            TextButton(
              onPressed: i == crumbs.length - 1
                  ? null
                  : () => onOpen(crumbs[i].id),
              child: Text(
                crumbs[i].name,
                style: crumbStyle(i == crumbs.length - 1),
              ),
            ).tagged('files.crumb'),
          ],
        ],
      ),
    );
  }
}

class _FilterRow extends ConsumerWidget {
  const _FilterRow({
    required this.state,
    required this.controller,
    required this.onSearch,
  });

  final FileManagerState state;
  final TextEditingController controller;
  final ValueChanged<String> onSearch;

  /// Menu value for "All types", which the filter itself stores as `null`.
  /// See the item's own comment for why it cannot be `null`.
  static const _allTypes = '*';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final t = DashTokens.of(context);
    final types = state.availableTypes;
    // Outer padding is supplied by the enclosing [DashSliverSearchBar].
    return DashSearchField(
      id: 'files.search',
      controller: controller,
      hintText: l10n.fmSearchHint,
      onChanged: onSearch,
      trailing: [
        if (ref.watch(libraryTagsSupportedProvider).orFalse)
          logTag(
            'files.tag_filter',
            IconButton(
              tooltip: l10n.fmTagsFilterTitle,
              // A filled icon plus the accent is the only affordance saying the
              // listing is no longer the folder in the breadcrumb above it.
              icon: Icon(
                state.tagFilter.isEmpty ? Icons.sell_outlined : Icons.sell,
                color: state.tagFilter.isEmpty
                    ? t.textSecondary
                    : t.accentGreenInk,
              ),
              onPressed: () => showTagFilterSheet(context),
            ),
          ),
        if (types.isNotEmpty)
          PopupMenuButton<String>(
            tooltip: l10n.fmFilterType,
            icon: Icon(
              state.typeFilter == null
                  ? Icons.filter_list
                  : Icons.filter_list_alt,
              color: t.textSecondary,
            ),
            onSelected: (v) => ref
                .read(fileManagerProvider.notifier)
                .setType(v == _allTypes ? null : v),
            itemBuilder: (ctx) => [
              CheckedPopupMenuItem<String>(
                // Not `null`, which the filter stores for "no type filter":
                // `PopupMenuButton` cannot tell a null-valued item apart from a
                // dismissed menu, so such a row calls `onCanceled` and can
                // never be picked. A file extension is never `*`.
                value: _allTypes,
                checked: state.typeFilter == null,
                child: logTag('files.type_all', Text(l10n.fmAllTypes)),
              ),
              for (final ft in types)
                CheckedPopupMenuItem<String>(
                  value: ft,
                  checked: state.typeFilter == ft,
                  child: logTag('files.type_option', Text(ft.toUpperCase())),
                ),
            ],
          ).tagged('files.filter_type'),
      ],
    );
  }
}

class _FolderTile extends StatelessWidget {
  const _FolderTile({
    required this.folder,
    required this.me,
    required this.onOpen,
    required this.onRename,
    required this.onMove,
    required this.onDelete,
  });

  final LibraryFolder folder;
  final CurrentUser? me;
  final VoidCallback onOpen;
  final VoidCallback onRename;
  final VoidCallback onMove;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final t = DashTokens.of(context);
    final mayRename = folder.mayRename(me);
    final mayDelete = folder.mayDelete(me);
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        DashSpace.gutter,
        0,
        DashSpace.gutter,
        DashSpace.sm,
      ),
      child: Material(
        color: Colors.transparent,
        child: logTag(
          'files.folder',
          InkWell(
            borderRadius: BorderRadius.circular(DashRadius.xl),
            onTap: onOpen,
            child: Container(
              padding: const EdgeInsets.symmetric(
                horizontal: DashSpace.lg,
                vertical: DashSpace.md,
              ),
              decoration: t.subCardBox(DashRadius.xl),
              child: Row(
                children: [
                  DashIconTile(
                    icon: folder.isExternal
                        ? Icons.folder_special_outlined
                        : Icons.folder,
                    size: DashSize.d40,
                    radius: DashRadius.md,
                  ),
                  const SizedBox(width: DashSpace.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          folder.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: t.titleSm,
                        ),
                        const SizedBox(height: DashSpace.xs),
                        Text(
                          l10n.fmFolderItems(folder.fileCount),
                          style: t.label,
                        ),
                      ],
                    ),
                  ),
                  if (!folder.isExternal && (mayRename || mayDelete))
                    logTag(
                      'files.folder_actions',
                      PopupMenuButton<String>(
                        icon: Icon(Icons.more_vert, color: t.textSecondary),
                        onSelected: (v) => switch (v) {
                          'rename' => onRename(),
                          'move' => onMove(),
                          _ => onDelete(),
                        },
                        itemBuilder: (ctx) => [
                          if (mayRename)
                            PopupMenuItem(
                              value: 'rename',
                              child: logTag(
                                'files.folder.rename',
                                Text(l10n.fmRename),
                              ),
                            ),
                          // Moving is an update, so it follows the rename right.
                          if (mayRename)
                            PopupMenuItem(
                              value: 'move',
                              child: logTag(
                                'files.folder.move',
                                Text(l10n.fmMoveTo),
                              ),
                            ),
                          if (mayDelete)
                            PopupMenuItem(
                              value: 'delete',
                              child: logTag(
                                'files.folder.delete',
                                Text(l10n.fmDelete),
                              ),
                            ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _FileTile extends StatelessWidget {
  const _FileTile({
    required this.file,
    required this.selected,
    required this.selectionMode,
    required this.onTap,
    required this.onLongPress,
    this.folderLabel,
  });

  final LibraryFile file;
  final bool selected;
  final bool selectionMode;
  final VoidCallback onTap;
  final VoidCallback onLongPress;

  /// Folder label, shown in global search results.
  final String? folderLabel;

  @override
  Widget build(BuildContext context) {
    final t = DashTokens.of(context);
    final meta = <String>[
      ?folderLabel,
      file.fileType.toUpperCase(),
      formatBytes(file.fileSize),
      if (file.slicedForModel != null) file.slicedForModel!,
      if (file.createdByUsername != null) file.createdByUsername!,
    ];
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        DashSpace.gutter,
        0,
        DashSpace.gutter,
        DashSpace.sm,
      ),
      child: Material(
        color: Colors.transparent,
        child: logTag(
          'files.file',
          InkWell(
            borderRadius: BorderRadius.circular(DashRadius.xl),
            onTap: onTap,
            onLongPress: onLongPress,
            child: Container(
              padding: const EdgeInsets.symmetric(
                horizontal: DashSpace.md,
                vertical: DashSpace.sm,
              ),
              decoration: BoxDecoration(
                color: selected
                    ? t.accentGreen.withValues(alpha: DashAlpha.faint)
                    : t.subCard,
                borderRadius: BorderRadius.circular(DashRadius.xl),
                border: Border.all(
                  color: selected
                      ? t.accentGreen.withValues(alpha: DashAlpha.outline)
                      : t.subCardBorder,
                ),
              ),
              child: Row(
                children: [
                  selectionMode
                      ? SizedBox(
                          width: DashSize.d56,
                          height: DashSize.d56,
                          child: Icon(
                            selected
                                ? Icons.check_circle
                                : Icons.circle_outlined,
                            color: selected ? t.accentGreenInk : t.textTertiary,
                          ),
                        )
                      : ClipRRect(
                          borderRadius: BorderRadius.circular(DashRadius.lg),
                          child: LibraryThumbnail(
                            fileId: file.id,
                            hasThumbnail: file.thumbnailPath != null,
                            size: DashSize.d56,
                          ),
                        ),
                  const SizedBox(width: DashSpace.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          file.displayName,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: t.titleSm,
                        ),
                        const SizedBox(height: DashSpace.xs),
                        Text(
                          meta.join(' · '),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: t.monoLabel,
                        ),
                        // Marks a file that is one of several alternatives, so
                        // the grouping is visible without opening the sheet.
                        if (file.hasVariants) ...[
                          const SizedBox(height: DashSpace.xs),
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.alt_route,
                                size: DashIcon.xs,
                                color: t.textTertiary,
                              ),
                              const SizedBox(width: DashSpace.xs),
                              Text(
                                AppLocalizations.of(
                                  context,
                                ).fmVariantsMemberCount(file.variantCount),
                                style: t.micro,
                              ),
                            ],
                          ),
                        ],
                        if (file.photoCount > 0 ||
                            file.externalUrl != null ||
                            file.hasNotes) ...[
                          const SizedBox(height: DashSpace.xs),
                          _ExtrasBadges(file: file),
                        ],
                        if (file.tags.isNotEmpty) ...[
                          const SizedBox(height: DashSpace.xs),
                          // Capped so a file tagged a dozen times keeps the
                          // tile's height; the full set is in its action sheet.
                          Row(
                            children: [
                              for (final tag in file.tags.take(3)) ...[
                                Flexible(child: TagChip(tag.name)),
                                const SizedBox(width: DashSpace.xs),
                              ],
                              if (file.tags.length > 3)
                                TagChip('+${file.tags.length - 3}'),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                  if (!selectionMode)
                    Icon(
                      Icons.more_vert,
                      size: DashIcon.md,
                      color: t.textSecondary,
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The per-file reasons a bulk add is likely to meet, worded for the user;
/// anything else is quoted as the server wrote it.
final _queueRefusals = <RefusalRule>[
  (['sliced for', 'cannot be dispatched'], (l10n) => l10n.fmQueueErrWrongModel),
  (['not a sliced file'], (l10n) => l10n.fmQueueErrNotSliced),
];

/// Marks what a file carries besides itself (#3077): photos with their count,
/// a link, notes. Icons only — the details screen has the words.
class _ExtrasBadges extends StatelessWidget {
  const _ExtrasBadges({required this.file});

  final LibraryFile file;

  @override
  Widget build(BuildContext context) {
    final t = DashTokens.of(context);
    final l10n = AppLocalizations.of(context);
    Widget icon(IconData data, String label) => Semantics(
      label: label,
      child: Icon(data, size: DashIcon.xs, color: t.textTertiary),
    );
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (file.photoCount > 0) ...[
          icon(Icons.photo_camera_outlined, l10n.archivePhotosTitle),
          const SizedBox(width: DashSpace.xs),
          Text('${file.photoCount}', style: t.micro),
          const SizedBox(width: DashSpace.sm),
        ],
        if (file.externalUrl != null) ...[
          icon(Icons.link, l10n.fmLink),
          const SizedBox(width: DashSpace.sm),
        ],
        if (file.hasNotes) icon(Icons.notes, l10n.fmNotes),
      ],
    );
  }
}
