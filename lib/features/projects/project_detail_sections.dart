import 'package:app_util/app_util.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/api_exceptions.dart';
import 'package:app_diagnostics/app_diagnostics.dart';
import '../../core/format/datetime_format.dart';
import '../../core/models/current_user.dart';
import '../../core/models/library_file.dart';
import '../../core/models/library_folder.dart';
import '../../core/models/project.dart';
import '../../core/theme/dash_theme.dart';
import '../../l10n/app_localizations.dart';
import '../../l10n/error_messages.dart';
import '../../providers.dart';
import '../common/api_failure_snack.dart';
import '../common/dash_async.dart';
import '../common/device_files.dart';
import 'project_common.dart';
import '../files/library_thumbnail.dart';
import '../queue/queue_edit_screen.dart';
import 'projects_providers.dart';
import '../common/web_link.dart';
import '../queue/queue_drafts.dart';

/// Card wrapper for a detail section: header (icon + title + optional action)
/// over its body. Matches the web's stacked-card layout.
class SectionCard extends StatelessWidget {
  const SectionCard({
    super.key,
    required this.icon,
    required this.title,
    required this.child,
    this.action,
  });

  final IconData icon;
  final String title;
  final Widget child;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final t = DashTokens.of(context);
    return Container(
      margin: const EdgeInsets.symmetric(
        horizontal: DashSpace.gutter,
        vertical: DashSpace.sm,
      ),
      padding: const EdgeInsets.fromLTRB(
        DashSpace.lg,
        DashSpace.md,
        DashSpace.md,
        DashSpace.md,
      ),
      decoration: t.cardBox,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // The action drops under the title when the two do not fit one line.
          OverflowBar(
            alignment: MainAxisAlignment.spaceBetween,
            overflowAlignment: OverflowBarAlignment.end,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(icon, size: DashIcon.md, color: t.accentGreenInk),
                  const SizedBox(width: DashSpace.sm),
                  Flexible(child: Text(title, style: t.titleSm)),
                ],
              ),
              ?action,
            ],
          ),
          const SizedBox(height: DashSpace.sm),
          child,
        ],
      ),
    );
  }
}

/// Green "ghost" action button used in a [SectionCard] header (link folder,
/// upload attachment, add BOM item, edit the notes).
///
/// [id] comes from the call site: the three header actions of this file share
/// one name in the diagnostic log and the notes action has its own, and both
/// are wire values that recorded logs are already correlated against.
Widget sectionCardAction({
  required String id,
  required IconData icon,
  required String label,
  required VoidCallback onPressed,
}) => TextButton.icon(
  icon: Icon(icon, size: DashIcon.md),
  label: Text(label),
  onPressed: onPressed,
).tagged(id);

Widget _emptyHint(BuildContext context, String text) {
  final t = DashTokens.of(context);
  return Padding(
    padding: const EdgeInsets.symmetric(vertical: DashSpace.md),
    child: Text(text, style: t.bodySoft.copyWith(color: t.textTertiary)),
  );
}

// --- Files section: linked File Manager folders + their printable files ---

class ProjectFilesSection extends ConsumerWidget {
  const ProjectFilesSection({super.key, required this.projectId});

  final int projectId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final foldersAsync = ref.watch(projectFoldersProvider(projectId));
    final filesAsync = ref.watch(projectFilesProvider(projectId));
    // Setting or clearing a folder's project is update-all only
    // (`library.py::update_folder`), as the web's File Manager gates its Link
    // entry; the web has no such control on the project page at all.
    final mayLink = ref.watch(permissionProvider(Permissions.libraryUpdateAll));

    return SectionCard(
      icon: Icons.folder_open_outlined,
      title: l10n.projectTabFiles,
      action: mayLink
          ? sectionCardAction(
              id: 'project.section_action',
              icon: Icons.create_new_folder_outlined,
              label: l10n.projectLinkFolder,
              onPressed: () => _linkFolder(context, ref),
            )
          : null,
      child: dashAsyncStrip(
        context,
        foldersAsync,
        padding: const EdgeInsets.all(DashSpace.md),
        failureBuilder: (message) => _emptyHint(context, message),
        data: (folders) {
          if (folders.isEmpty) {
            return _emptyHint(context, l10n.projectFilesEmpty);
          }
          final files = filesAsync.value ?? const <LibraryFile>[];
          // Print status (#3745). The rows are read either way: they are what
          // shows whether the server counts more than finished prints.
          final rows = ref.watch(projectFileProgressProvider(projectId)).value;
          final counts =
              ref.watch(projectFileStatusProvider).orFalse && rows != null
              ? {for (final r in rows) r.fileId: r}
              : null;
          final sets = ref
              .watch(projectDetailProvider(projectId))
              .value
              ?.targetSets;
          final target = sets != null && sets > 0 ? sets : null;
          // Only what a tile below can show, so a count never promises more.
          final linked = {for (final folder in folders) folder.id};
          final printable = [
            for (final f in files)
              if (f.isPrintable && linked.contains(f.folderId)) f,
          ];
          // "Remaining" needs a target to be short of.
          final offered = [
            for (final f in ProjectFileFilter.values)
              if (target != null || f != ProjectFileFilter.remaining) f,
          ];
          final picked = ref.watch(projectFileFilterProvider(projectId));
          // Never a filter without its select on screen to take it back.
          final selectable = counts != null && printable.isNotEmpty;
          final filter = selectable && offered.contains(picked)
              ? picked
              : ProjectFileFilter.all;
          final filtering = filter != ProjectFileFilter.all;
          bool matches(ProjectFileFilter by, LibraryFile f) =>
              by.matches(counts?[f.id] ?? ProjectFileProgress.none, target);
          final tiles = <Widget>[];
          for (final folder in folders) {
            final inFolder = [
              for (final f in files)
                if (f.folderId == folder.id &&
                    (!filtering || f.isPrintable && matches(filter, f)))
                  f,
            ];
            if (filtering && inFolder.isEmpty) continue;
            tiles.add(
              _FolderTile(
                // A filtered folder opens: its matches are what was asked for.
                key: ValueKey((folder.id, filter)),
                folder: folder,
                files: inFolder,
                counts: counts,
                target: target,
                open: filtering,
                onPrint: (f) => _print(context, ref, f),
                onUnlink: mayLink ? () => _unlink(context, ref, folder) : null,
              ),
            );
          }
          return Column(
            children: [
              if (selectable)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: DashSpace.sm),
                  child: dashCombo<ProjectFileFilter>(
                    context,
                    id: 'project.file_filter',
                    label: Text(l10n.projectFileFilterLabel),
                    initialSelection: filter,
                    onSelected: (v) =>
                        ref
                                .read(
                                  projectFileFilterProvider(projectId).notifier,
                                )
                                .state =
                            v ?? ProjectFileFilter.all,
                    entries: [
                      for (final by in offered)
                        _filterEntry(
                          by,
                          l10n.projectFileFilterOption(
                            _filterName(l10n, by),
                            printable.where((f) => matches(by, f)).length,
                          ),
                        ),
                    ],
                  ),
                ),
              ...tiles,
              if (filtering && tiles.isEmpty)
                _emptyHint(context, l10n.projectFileFilterNoMatch),
            ],
          );
        },
      ),
    );
  }

  Future<void> _refresh(WidgetRef ref) async {
    ref.invalidate(projectFoldersProvider(projectId));
    ref.invalidate(projectFilesProvider(projectId));
  }

  Future<void> _linkFolder(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);

    final linked =
        (ref.read(projectFoldersProvider(projectId)).value ??
                const <LibraryFolder>[])
            .map((f) => f.id)
            .toSet();
    final List<LibraryFolder> candidates;
    try {
      final tree = await ref.read(libraryRepositoryProvider).listFolders();
      candidates = [
        for (final f in flattenFolders(tree))
          if (!linked.contains(f.id) && f.projectId == null) f,
      ];
    } on AppApiException catch (e) {
      showApiFailure(messenger, e, l10n, action: 'project.link_folder');
      return;
    }
    if (!context.mounted) return;

    final folderId = await dashSheet<int>(
      context,
      scrollControlled: false,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.all(DashSpace.lg),
              child: Text(
                l10n.projectLinkFolder,
                style: Theme.of(ctx).textTheme.titleMedium,
              ),
            ),
            if (candidates.isEmpty)
              Padding(
                padding: const EdgeInsets.all(DashSpace.lg),
                child: Text(l10n.projectNoFoldersToLink),
              )
            else
              Flexible(
                child: ListView(
                  shrinkWrap: true,
                  children: [
                    for (final f in candidates)
                      ListTile(
                        leading: const Icon(Icons.folder_outlined),
                        title: Text(f.name),
                        subtitle: Text(
                          l10n.projectFolderFileCount(f.fileCount),
                        ),
                        onTap: () => Navigator.pop(ctx, f.id),
                      ).tagged('project.link_folder_option'),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
    if (folderId == null) return;

    try {
      await ref
          .read(projectsRepositoryProvider)
          .setFolderProject(folderId, projectId);
      await _refresh(ref);
      ref.invalidate(projectDetailProvider(projectId));
      messenger.snack(l10n.projectFolderLinked);
    } on AppApiException catch (e) {
      showApiFailure(messenger, e, l10n, action: 'project.link_folder');
    }
  }

  Future<void> _unlink(
    BuildContext context,
    WidgetRef ref,
    LibraryFolder folder,
  ) async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    try {
      await ref
          .read(projectsRepositoryProvider)
          .setFolderProject(folder.id, null);
      await _refresh(ref);
      ref.invalidate(projectDetailProvider(projectId));
      messenger.snack(l10n.projectFolderUnlinked);
    } on AppApiException catch (e) {
      showApiFailure(messenger, e, l10n, action: 'project.unlink_folder');
    }
  }

  DropdownMenuEntry<ProjectFileFilter> _filterEntry(
    ProjectFileFilter value,
    String text,
  ) => DropdownMenuEntry(
    value: value,
    label: text,
    labelWidget: logTag('project.file_filter.option', Text(text)),
  );

  static String _filterName(AppLocalizations l10n, ProjectFileFilter filter) =>
      switch (filter) {
        ProjectFileFilter.all => l10n.projectFileFilterAll,
        ProjectFileFilter.notStarted => l10n.projectFileFilterNotStarted,
        ProjectFileFilter.queued => l10n.projectFileFilterQueued,
        ProjectFileFilter.printing => l10n.projectFileFilterPrinting,
        ProjectFileFilter.failed => l10n.projectFileFilterFailed,
        ProjectFileFilter.done => l10n.projectFileFilterDone,
        ProjectFileFilter.remaining => l10n.projectFileFilterRemaining,
      };

  /// Print a project file: the full print form, opened on ASAP. Printer choice
  /// lives in the form, so there is no separate picker or confirm step here.
  Future<void> _print(
    BuildContext context,
    WidgetRef ref,
    LibraryFile file,
  ) async {
    // Taken first: the form can outlive this section.
    final providers = ProviderScope.containerOf(context, listen: false);
    final queued = await openQueueCreate(
      context,
      draft: libraryFileQueueDraft(file),
      schedule: QueueScheduleType.asap,
    );
    // The new job is one more queued print of the file.
    if (queued) providers.invalidate(projectFileProgressProvider(projectId));
  }
}

class _FolderTile extends StatelessWidget {
  const _FolderTile({
    super.key,
    required this.folder,
    required this.files,
    required this.counts,
    required this.target,
    required this.open,
    required this.onPrint,
    required this.onUnlink,
  });

  final LibraryFolder folder;
  final List<LibraryFile> files;

  /// Print status by file id, null where the server does not count it.
  final Map<int, ProjectFileProgress>? counts;
  final int? target;
  final bool open;
  final ValueChanged<LibraryFile> onPrint;
  final VoidCallback? onUnlink;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final t = DashTokens.of(context);
    return Theme(
      // Remove the default ExpansionTile divider lines for a cleaner card.
      data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
      child: ExpansionTile(
        initiallyExpanded: open,
        tilePadding: EdgeInsets.zero,
        childrenPadding: const EdgeInsets.only(
          left: DashSpace.sm,
          bottom: DashSpace.sm,
        ),
        iconColor: t.textSecondary,
        collapsedIconColor: t.textSecondary,
        leading: Icon(Icons.folder_outlined, color: t.accentGreenInk),
        title: Text(folder.name, style: t.titleSm),
        subtitle: Text(
          l10n.projectFolderFileCount(folder.fileCount),
          style: t.labelSoft,
        ),
        trailing: onUnlink == null
            ? null
            : IconButton(
                icon: Icon(Icons.link_off, color: t.textSecondary),
                tooltip: l10n.projectUnlinkFolder,
                onPressed: onUnlink,
              ).tagged('project.unlink_folder'),
        children: [
          if (files.isEmpty)
            _emptyHint(context, l10n.projectFilesEmpty)
          else
            for (final f in files)
              // Keyed by file: a file that leaves a filtered list must not hand
              // its status line, and the motion in it, to the file below.
              KeyedSubtree(
                key: ValueKey(f.id),
                child: ListTile(
                  dense: true,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: DashSpace.sm,
                  ),
                  leading: LibraryThumbnail(
                    fileId: f.id,
                    hasThumbnail: f.thumbnailPath != null,
                    size: DashSize.d48,
                  ),
                  title: Text(
                    f.displayName,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: t.body,
                  ),
                  subtitle: _status(f),
                  trailing: f.isPrintable
                      ? IconButton(
                          icon: Icon(
                            Icons.print_outlined,
                            color: t.accentGreenInk,
                          ),
                          tooltip: l10n.fmPrint,
                          onPressed: () => onPrint(f),
                        ).tagged('project.print_file')
                      : null,
                ).tagged('project.file'),
              ),
        ],
      ).tagged('project.folder'),
    );
  }

  /// Nothing for a file that cannot print, nor, without a target to fall short
  /// of, for one nothing has happened to (the web's `FileProgressBadge`).
  Widget? _status(LibraryFile file) {
    final all = counts;
    if (all == null || !file.isPrintable) return null;
    final own = all[file.id] ?? ProjectFileProgress.none;
    if (target == null && own.plannedCount == 0 && own.unsuccessfulCount == 0) {
      return null;
    }
    return _FileStatus(counts: own, target: target);
  }
}

/// One file's prints in words, with a bar towards the project's copies per file.
/// Only what is above zero is listed, the finished count always.
///
/// When a count moves (the list is read again while something is queued or
/// printing) the bar and the finished count change colour together over a tint,
/// a figure that changed rolls, and a word that appears or goes slides in or out
/// beside the others ([WordFlow]), so nothing next to it jumps.
class _FileStatus extends StatefulWidget {
  const _FileStatus({required this.counts, required this.target});

  final ProjectFileProgress counts;
  final int? target;

  @override
  State<_FileStatus> createState() => _FileStatusState();
}

/// The words that come and go: printing, queued, failed, rejected.
List<bool> _wordsShown(ProjectFileProgress c) => [
  c.printingCount > 0,
  c.queuedCount > 0,
  c.failedCount > 0,
  c.rejectedCount > 0,
];

class _FileStatusState extends State<_FileStatus>
    with TickerProviderStateMixin {
  late final List<_WordSlot> _slots = [
    for (final shown in _wordsShown(widget.counts))
      _WordSlot(this, shown, () {
        if (mounted) setState(() {});
      }),
  ];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // The system turning animations off under a word that is on its way: let it
    // arrive or go now.
    if (DashMotion.reduced(context)) {
      for (final s in _slots) {
        if (s.controller.isAnimating) s.controller.value = s.shown ? 1 : 0;
      }
    }
  }

  @override
  void didUpdateWidget(_FileStatus old) {
    super.didUpdateWidget(old);
    final now = _wordsShown(widget.counts);
    for (final (i, s) in _slots.indexed) {
      if (s.shown == now[i]) continue;
      s.shown = now[i];
      s.controller.duration = DashMotion.of(context, DashMotion.screen);
      if (s.shown) {
        s.controller.forward();
      } else {
        s.controller.reverse();
      }
    }
  }

  @override
  void dispose() {
    for (final s in _slots) {
      s.controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final t = DashTokens.of(context);
    final counts = widget.counts;
    final (fill, ink) = switch (projectFileStatus(counts, widget.target)) {
      ProjectFileStatus.done => (t.accentGreen, t.accentGreenInk),
      ProjectFileStatus.printing => (t.accentBlue, t.accentBlueInk),
      ProjectFileStatus.queued => (t.accentOrange, t.accentOrangeInk),
      ProjectFileStatus.inProgress => (t.warning, t.warningInk),
      ProjectFileStatus.none => (t.textTertiary, t.textSecondary),
    };
    // Both colours on one tint and curve, so the bar and the word move as one.
    final duration = DashMotion.of(context, DashMotion.tint);
    Widget tinted(
      Color end,
      Widget Function(BuildContext, Color) builder,
    ) => TweenAnimationBuilder<Color?>(
      // A run that is on its way does not take a new duration: the system
      // turning animations off (or on) mid-tint starts it afresh at its end.
      key: ValueKey(duration == Duration.zero),
      tween: ColorTween(end: end),
      duration: duration,
      curve: DashMotion.curve,
      builder: (context, shown, _) => builder(context, shown!),
    );
    Widget word(String text, [Color? colour]) => DashRollingText(
      text,
      style: t.micro.copyWith(color: colour ?? t.textSecondary),
      maxLines: null,
    );
    final aim = widget.target;
    final words = [
      if (counts.printingCount > 0)
        word(l10n.projectFilePrinting(counts.printingCount))
      else
        null,
      if (counts.queuedCount > 0)
        word(l10n.projectFileQueued(counts.queuedCount))
      else
        null,
      if (counts.failedCount > 0)
        word(l10n.projectFileFailed(counts.failedCount), t.dangerInk)
      else
        null,
      if (counts.rejectedCount > 0)
        word(l10n.projectFileRejected(counts.rejectedCount), t.dangerInk)
      else
        null,
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        WordFlow(
          spacing: DashSpace.md,
          runSpacing: DashSpace.xs,
          reveals: [kAlwaysCompleteAnimation, for (final s in _slots) s.eased],
          children: [
            tinted(
              ink,
              (context, shown) => word(
                aim == null
                    ? l10n.projectFileDoneCount(counts.completedCount)
                    : l10n.projectFileDoneOfTarget(counts.completedCount, aim),
                shown,
              ),
            ),
            for (final (i, s) in _slots.indexed) s.build(words[i]),
          ],
        ),
        if (aim != null) ...[
          const SizedBox(height: DashSpace.xs),
          tinted(
            fill,
            (context, shown) => ProjectProgressBar(
              done: counts.completedCount / aim,
              planned: counts.plannedCount / aim,
              height: DashSize.d4,
              color: shown,
            ),
          ),
        ],
      ],
    );
  }
}

/// One word of the status line that comes and goes: its reveal, and the last word
/// it showed, which stays on screen while it leaves (its count is already 0).
class _WordSlot {
  _WordSlot(TickerProvider vsync, this.shown, VoidCallback onGone)
    : controller = AnimationController(
        vsync: vsync,
        duration: DashMotion.screen,
        value: shown ? 1 : 0,
      ) {
    controller.addStatusListener((status) {
      if (status == AnimationStatus.dismissed) onGone();
    });
  }

  final AnimationController controller;
  bool shown;
  Widget? _last;

  late final Animation<double> eased = controller.drive(
    CurveTween(curve: DashMotion.curve),
  );

  /// The word as it fades and is uncovered from the left, or nothing once gone.
  /// A word on its way out is already not true, so a screen reader skips it.
  Widget build(Widget? word) {
    if (word != null) _last = word;
    final leaving = word == null;
    if (leaving && controller.isDismissed) _last = null;
    final shown = _last;
    if (shown == null) return const SizedBox.shrink();
    return ExcludeSemantics(
      excluding: leaving,
      child: FadeTransition(
        opacity: eased,
        child: ClipRect(clipper: _RevealClipper(eased), child: shown),
      ),
    );
  }
}

/// Clips to the left part of the child that has been revealed so far.
class _RevealClipper extends CustomClipper<Rect> {
  _RevealClipper(this.reveal) : super(reclip: reveal);

  final Animation<double> reveal;

  @override
  Rect getClip(Size size) =>
      Rect.fromLTWH(0, 0, size.width * reveal.value, size.height);

  @override
  bool shouldReclip(_RevealClipper old) => old.reveal != reveal;
}

// --- Attachments section ---

class ProjectAttachmentsSection extends ConsumerWidget {
  const ProjectAttachmentsSection({super.key, required this.project});

  final ProjectResponse project;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final t = DashTokens.of(context);
    final files = project.attachments;
    return SectionCard(
      icon: Icons.attach_file,
      title: l10n.projectTabAttachments,
      action: sectionCardAction(
        id: 'project.section_action',
        icon: Icons.upload_file,
        label: l10n.projectAttachmentUpload,
        onPressed: () => _upload(context, ref),
      ),
      child: files.isEmpty
          ? _emptyHint(context, l10n.projectAttachmentsEmpty)
          : Column(
              children: [
                for (final name in files)
                  ListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(
                      Icons.insert_drive_file_outlined,
                      color: t.textSecondary,
                    ),
                    title: Text(
                      name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: t.body,
                    ),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          icon: Icon(
                            Icons.download_outlined,
                            color: t.accentGreenInk,
                          ),
                          tooltip: l10n.projectAttachmentDownload,
                          onPressed: () => _download(context, ref, name),
                        ).tagged('project.attachment_download'),
                        IconButton(
                          icon: Icon(Icons.delete_outline, color: t.dangerInk),
                          tooltip: l10n.projectAttachmentDelete,
                          onPressed: () => _delete(context, ref, name),
                        ).tagged('project.attachment_delete'),
                      ],
                    ),
                  ).tagged('project.attachment'),
              ],
            ),
    );
  }

  Future<void> _upload(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final chosen = await pickProjectFile(messenger, l10n);
    if (chosen == null) return;
    messenger.snack(l10n.projectUploading);
    try {
      await ref
          .read(projectsRepositoryProvider)
          .uploadAttachment(
            project.id,
            filePath: chosen.path,
            filename: chosen.name,
          );
      await ref.read(projectDetailProvider(project.id).notifier).refresh();
      messenger.snack(l10n.projectAttachmentUploaded);
    } on AppApiException catch (e) {
      showApiFailure(messenger, e, l10n, action: 'project.attachment_upload');
    }
  }

  Future<void> _download(
    BuildContext context,
    WidgetRef ref,
    String name,
  ) async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    try {
      final bytes = await ref
          .read(projectsRepositoryProvider)
          .downloadAttachment(project.id, name);
      final saved = await saveBytesToDevice(fileName: name, bytes: bytes);
      switch (saved.outcome) {
        case DeviceFileOutcome.cancelled:
          return;
        case DeviceFileOutcome.failed:
          messenger.snack(l10n.filePickerFailed);
        case DeviceFileOutcome.done:
          messenger.snack(l10n.projectFileSaved(saved.path!));
      }
    } on AppApiException catch (e) {
      showApiFailure(
        messenger,
        e,
        l10n,
        action: 'project.attachment_download',
        message: l10n.projectDownloadFailed,
      );
    }
  }

  Future<void> _delete(BuildContext context, WidgetRef ref, String name) async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    try {
      await ref
          .read(projectsRepositoryProvider)
          .deleteAttachment(project.id, name);
      await ref.read(projectDetailProvider(project.id).notifier).refresh();
      messenger.snack(l10n.projectAttachmentDeleted);
    } on AppApiException catch (e) {
      showApiFailure(messenger, e, l10n, action: 'project.attachment_delete');
    }
  }
}

// --- BOM section ---

class ProjectBomSection extends ConsumerWidget {
  const ProjectBomSection({super.key, required this.projectId});

  final int projectId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final async = ref.watch(projectBomProvider(projectId));
    return SectionCard(
      icon: Icons.shopping_cart_outlined,
      title: l10n.projectTabBom,
      action: sectionCardAction(
        id: 'project.section_action',
        icon: Icons.add,
        label: l10n.bomAdd,
        onPressed: () => _editItem(context, ref, null),
      ),
      child: dashAsyncStrip(
        context,
        async,
        padding: const EdgeInsets.all(DashSpace.md),
        failureBuilder: (message) => _emptyHint(context, message),
        data: (items) => items.isEmpty
            ? _emptyHint(context, l10n.projectBomEmpty)
            : Column(
                children: [for (final i in items) _bomTile(context, ref, i)],
              ),
      ),
    );
  }

  Widget _bomTile(BuildContext context, WidgetRef ref, BomItem item) {
    final l10n = AppLocalizations.of(context);
    final t = DashTokens.of(context);
    final subtitle = <String>[
      '×${item.quantityNeeded}',
      if (item.unitPrice != null) item.unitPrice!.toStringAsFixed(2),
    ].join(' · ');
    return ListTile(
      dense: true,
      contentPadding: EdgeInsets.zero,
      // Completion is derived from quantity_acquired >= quantity_needed, so the
      // checkbox sets acquired to needed (done) or 0 (not done).
      leading: Semantics(
        label: item.name,
        child: Checkbox(
          value: item.isComplete,
          activeColor: t.accentGreen,
          checkColor: t.onAccent,
          onChanged: (v) => ref
              .read(projectBomProvider(projectId).notifier)
              .edit(
                item.id,
                BomItemInput(
                  name: item.name,
                  quantityAcquired: (v ?? false) ? item.quantityNeeded : 0,
                ),
              ),
        ),
      ).tagged('project.bom_done'),
      title: Text(
        item.name,
        style: t.body.copyWith(
          color: item.isComplete ? t.textTertiary : t.textPrimary,
          decoration: item.isComplete ? TextDecoration.lineThrough : null,
        ),
      ),
      subtitle: Text(subtitle, style: t.monoMicro),
      trailing: PopupMenuButton<String>(
        icon: Icon(Icons.more_vert, color: t.textSecondary),
        onSelected: (v) {
          if (v == 'edit') _editItem(context, ref, item);
          if (v == 'open' && item.sourcingUrl != null) {
            openWebLink(context, item.sourcingUrl!);
          }
          if (v == 'delete') {
            ref.read(projectBomProvider(projectId).notifier).delete(item.id);
          }
        },
        itemBuilder: (_) => [
          // Tag on the child: a wrapped `PopupMenuItem` is no longer a
          // `PopupMenuEntry`.
          PopupMenuItem(
            value: 'edit',
            child: logTag('bom_menu.edit', Text(l10n.bomEditTitle)),
          ),
          if (item.sourcingUrl != null && item.sourcingUrl!.isNotEmpty)
            PopupMenuItem(
              value: 'open',
              child: logTag('bom_menu.open_url', Text(l10n.bomSourcingUrl)),
            ),
          PopupMenuItem(
            value: 'delete',
            child: logTag('bom_menu.delete', Text(l10n.bomDelete)),
          ),
        ],
      ),
    ).tagged('project.bom_item');
  }

  Future<void> _editItem(
    BuildContext context,
    WidgetRef ref,
    BomItem? item,
  ) async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final input = await showDialog<BomItemInput>(
      context: context,
      builder: (_) => BomItemDialog(item: item),
    );
    if (input == null) return;
    final notifier = ref.read(projectBomProvider(projectId).notifier);
    final result = item == null
        ? await notifier.add(input)
        : await notifier.edit(item.id, input);
    if (!context.mounted) return;
    messenger.snack(result.messageFor(l10n) ?? l10n.projectSaved);
  }
}

// --- Timeline section ---

class ProjectTimelineSection extends ConsumerWidget {
  const ProjectTimelineSection({super.key, required this.projectId});

  final int projectId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final t = DashTokens.of(context);
    final async = ref.watch(projectTimelineProvider(projectId));
    return SectionCard(
      icon: Icons.history,
      title: l10n.projectTabTimeline,
      child: dashAsyncStrip(
        context,
        async,
        padding: const EdgeInsets.all(DashSpace.md),
        // A timeline nobody could load reads as one nothing happened on: this
        // section is a sidebar of a screen that has already said the project
        // failed to load, and does not need to say it twice.
        failureBuilder: (_) => _emptyHint(context, l10n.projectTimelineEmpty),
        data: (events) => events.isEmpty
            ? _emptyHint(context, l10n.projectTimelineEmpty)
            : Column(
                children: [
                  for (final e in events)
                    ListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      leading: Icon(
                        _eventIcon(e.eventType),
                        color: t.accentGreenInk,
                      ),
                      title: Text(e.title, style: t.body),
                      subtitle: Text(
                        [
                          if (e.description != null) e.description!,
                          if (e.timestampParsed != null)
                            DateTimeFormats.of(
                              context,
                            ).dateTime(e.timestampParsed!),
                        ].join('\n'),
                        style: t.monoMicro,
                      ),
                      isThreeLine: e.description != null,
                    ),
                ],
              ),
      ),
    );
  }

  IconData _eventIcon(String type) {
    final t = type.toLowerCase();
    if (t.contains('complet')) return Icons.check_circle_outline;
    if (t.contains('fail') || t.contains('error')) return Icons.error_outline;
    if (t.contains('print')) return Icons.print_outlined;
    if (t.contains('queue')) return Icons.queue_outlined;
    if (t.contains('creat')) return Icons.add_circle_outline;
    if (t.contains('bom')) return Icons.shopping_cart_outlined;
    return Icons.fiber_manual_record_outlined;
  }
}

/// Add / edit dialog for a BOM line item.
class BomItemDialog extends StatefulWidget {
  const BomItemDialog({super.key, this.item});

  final BomItem? item;

  @override
  State<BomItemDialog> createState() => _BomItemDialogState();
}

class _BomItemDialogState extends State<BomItemDialog> {
  late final TextEditingController _name;
  late final TextEditingController _needed;
  late final TextEditingController _price;
  late final TextEditingController _url;
  late final TextEditingController _remarks;

  @override
  void initState() {
    super.initState();
    final i = widget.item;
    _name = TextEditingController(text: i?.name ?? '');
    _needed = TextEditingController(text: (i?.quantityNeeded ?? 1).toString());
    _price = TextEditingController(text: i?.unitPrice?.toString() ?? '');
    _url = TextEditingController(text: i?.sourcingUrl ?? '');
    _remarks = TextEditingController(text: i?.remarks ?? '');
  }

  @override
  void dispose() {
    for (final c in [_name, _needed, _price, _url, _remarks]) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return AlertDialog(
      title: Text(widget.item == null ? l10n.bomAddTitle : l10n.bomEditTitle),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _name,
              decoration: InputDecoration(labelText: l10n.bomName),
            ).tagged('bom_item.name'),
            TextField(
              controller: _needed,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(labelText: l10n.bomQtyNeeded),
            ).tagged('bom_item.needed'),
            TextField(
              controller: _price,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: InputDecoration(labelText: l10n.bomUnitPrice),
            ).tagged('bom_item.price'),
            TextField(
              controller: _url,
              keyboardType: TextInputType.url,
              decoration: InputDecoration(labelText: l10n.bomSourcingUrl),
            ).tagged('bom_item.url'),
            TextField(
              controller: _remarks,
              decoration: InputDecoration(labelText: l10n.bomRemarks),
            ).tagged('bom_item.remarks'),
          ],
        ),
      ),
      actions: [
        logTag(
          'bom_item.cancel',
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(l10n.cancel),
          ),
        ),
        logTag(
          'bom_item.save',
          FilledButton(
            onPressed: () {
              if (_name.text.trim().isEmpty) return;
              final item = widget.item;
              final price = parseUserDecimal(_price.text);
              final url = _url.text.trim();
              final remarks = _remarks.text.trim();
              Navigator.pop(
                context,
                BomItemInput(
                  name: _name.text.trim(),
                  quantityNeeded: parseUserInt(_needed.text),
                  unitPrice: price,
                  // Editing an existing value down to empty must actively clear
                  // it server-side (see [BomItemInput]) — a fresh item has
                  // nothing to clear, so these never trigger on create.
                  clearUnitPrice: item?.unitPrice != null && price == null,
                  sourcingUrl: url.isEmpty ? null : url,
                  clearSourcingUrl:
                      (item?.sourcingUrl?.isNotEmpty ?? false) && url.isEmpty,
                  remarks: remarks.isEmpty ? null : remarks,
                  clearRemarks:
                      (item?.remarks?.isNotEmpty ?? false) && remarks.isEmpty,
                ),
              );
            },
            child: Text(l10n.projectSave),
          ),
        ),
      ],
    );
  }
}
