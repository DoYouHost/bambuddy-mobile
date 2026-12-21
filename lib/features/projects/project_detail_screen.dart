import 'dart:math';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:app_diagnostics/app_diagnostics.dart';
import '../../core/api/api_exceptions.dart';
import '../../core/format/datetime_format.dart';
import '../../core/models/current_user.dart' show Permissions;
import '../../core/models/project.dart';
import '../../core/theme/dash_theme.dart';
import '../../l10n/app_localizations.dart';
import '../../l10n/error_messages.dart';
import '../common/api_failure_snack.dart';
import '../../providers.dart';
import '../common/dash_async.dart';
import '../common/device_files.dart';
import 'project_common.dart';
import 'project_cover_image.dart';
import 'project_detail_sections.dart';
import 'project_form_screen.dart';
import 'project_label_sheet.dart';
import 'projects_providers.dart';
import '../common/web_link.dart';

/// Project detail — a single scrolling page (matching the web): header,
/// plates/parts progress, stat cards, notes, linked files, attachments, BOM
/// and the activity timeline.
class ProjectDetailScreen extends ConsumerWidget {
  const ProjectDetailScreen({super.key, required this.projectId});

  final int projectId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final async = ref.watch(projectDetailProvider(projectId));
    // Keeps the files' status filter while the section is scrolled out of view.
    ref.listen(projectFileFilterProvider(projectId), (_, _) {});

    return DashBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: dashAppBar(
          context,
          title: async.value?.name ?? l10n.projectsTitle,
          actions: [
            if (async.hasValue) ...[
              IconButton(
                icon: const Icon(Icons.edit_outlined),
                tooltip: l10n.projectEdit,
                onPressed: () => openProjectEdit(context, async.value!),
              ).tagged('project.edit'),
              _OverflowMenu(project: async.value!),
            ],
          ],
        ),
        body: dashAsync(
          context,
          async,
          onRetry: () =>
              ref.read(projectDetailProvider(projectId).notifier).refresh(),
          skipLoadingOnRefresh: false,
          data: (project) => RefreshIndicator(
            onRefresh: () async {
              // The per-file counts move whenever a print finishes, and they
              // live in their own provider — without this the sets bar would
              // keep its number while everything above it updated.
              ref.invalidate(projectFileProgressProvider(projectId));
              await ref
                  .read(projectDetailProvider(projectId).notifier)
                  .refresh();
            },
            child: ListView(
              padding: withSystemNavInset(
                context,
                const EdgeInsets.only(bottom: DashSpace.xxl),
              ),
              children: [
                _Header(project: project),
                if (project.stats != null)
                  _ProgressCard(stats: project.stats!, project: project),
                if (project.stats != null)
                  ProjectStatCards(stats: project.stats!),
                _NotesSection(project: project),
                ProjectFilesSection(projectId: projectId),
                ProjectAttachmentsSection(project: project),
                ProjectBomSection(projectId: projectId),
                ProjectTimelineSection(projectId: projectId),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Header: cover, name, status, priority, due date, tags, link, parent/children,
/// description.
class _Header extends ConsumerWidget {
  const _Header({required this.project});

  final ProjectResponse project;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final t = DashTokens.of(context);

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        DashSpace.gutter,
        DashSpace.md,
        DashSpace.gutter,
        DashSpace.xs,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ProjectCoverImage(
                projectId: project.id,
                hasCover: project.hasCover,
                width: DashSize.d96,
                height: DashSize.d96,
                borderRadius: BorderRadius.circular(DashRadius.xl),
                cacheBust: project.updatedAt,
              ),
              const SizedBox(width: DashSpace.lg),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        ProjectColorDot(color: project.color),
                        const SizedBox(width: DashSpace.sm),
                        Expanded(child: Text(project.name, style: t.display)),
                      ],
                    ),
                    const SizedBox(height: DashSpace.sm),
                    Wrap(
                      spacing: DashSpace.sm,
                      runSpacing: DashSpace.xs,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        ProjectStatusChip(status: project.status),
                        _DashTag(
                          label: projectPriorityLabel(l10n, project.priority),
                        ),
                        if (project.dueDateParsed != null)
                          Text(
                            l10n.projectDueOn(
                              DateTimeFormats.of(
                                context,
                              ).date(project.dueDateParsed!),
                            ),
                            style: t.monoMicro,
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (project.description != null &&
              project.description!.isNotEmpty) ...[
            const SizedBox(height: DashSpace.md),
            Text(project.description!, style: t.bodySoft),
          ],
          if (project.url != null && project.url!.isNotEmpty) ...[
            const SizedBox(height: DashSpace.sm),
            InkWell(
              onTap: () => openWebLink(context, project.url!),
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  minHeight: kMinInteractiveDimension,
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.link,
                      size: DashIcon.md,
                      color: t.accentGreenInk,
                    ),
                    const SizedBox(width: DashSpace.sm),
                    Expanded(
                      child: Text(
                        project.url!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: t.body.copyWith(color: t.accentGreenInk),
                      ),
                    ),
                  ],
                ),
              ),
            ).tagged('project.open_url'),
          ],
          if (project.tagList.isNotEmpty) ...[
            const SizedBox(height: DashSpace.md),
            Wrap(
              spacing: DashSpace.sm,
              runSpacing: DashSpace.xs,
              children: [
                for (final tag in project.tagList) _DashTag(label: tag),
              ],
            ),
          ],
          if (project.parentId != null)
            Material(
              color: Colors.transparent,
              child: ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(
                  Icons.subdirectory_arrow_right,
                  color: t.textSecondary,
                ),
                title: Text(
                  project.parentName ?? '#${project.parentId}',
                  style: t.body,
                ),
                onTap: () => context.push('/projects/${project.parentId}'),
              ).tagged('project.parent'),
            ),
          if (project.children.isNotEmpty) ...[
            const SizedBox(height: DashSpace.sm),
            Text(l10n.projectChildren, style: t.bodyBoldPrimary),
            const SizedBox(height: DashSpace.sm),
            Wrap(
              spacing: DashSpace.sm,
              runSpacing: DashSpace.sm,
              children: [
                for (final child in project.children)
                  ActionChip(
                    backgroundColor: t.subCard,
                    side: BorderSide(color: t.subCardBorder),
                    avatar: ProjectColorDot(color: child.color),
                    label: Text(
                      child.name,
                      style: t.label.copyWith(color: t.textPrimary),
                    ),
                    onPressed: () => context.push('/projects/${child.id}'),
                  ).tagged('project.child'),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

/// Neutral pill tag (priority, free-form tags) — same shape family as
/// [ProjectStatusChip] but without a status accent color.
class _DashTag extends StatelessWidget {
  const _DashTag({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final t = DashTokens.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: DashSpace.sm,
        vertical: DashSpace.xs,
      ),
      decoration: t.subCardBox(DashRadius.xl),
      child: Text(label, style: t.micro.copyWith(color: t.textSecondary)),
    );
  }
}

/// Plates + parts progress bars (the project's two target metrics), plus
/// complete sets where the project tracks them.
class _ProgressCard extends ConsumerWidget {
  const _ProgressCard({required this.stats, required this.project});

  final ProjectStats stats;
  final ProjectResponse project;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    return SectionCard(
      icon: Icons.track_changes_outlined,
      title: l10n.projectStatProgress,
      child: Column(
        children: [
          _ProgressRow(
            label: l10n.projectStatPrints,
            percent: stats.progressPercent ?? 0,
            trailing: stats.remainingPrints == null
                ? null
                : l10n.projectRemainingShort(stats.remainingPrints!),
          ),
          const SizedBox(height: DashSpace.md),
          _ProgressRow(
            label: l10n.projectStatPartsProgress,
            percent: stats.partsProgressPercent ?? 0,
            trailing: stats.remainingParts == null
                ? null
                : l10n.projectRemainingShort(stats.remainingParts!),
          ),
          ..._setsRow(context, ref, l10n),
        ],
      ),
    );
  }

  /// Complete-sets bar. Needs both halves of a feature that only exists from
  /// 1.2.5.2: a target on the project, and the per-file counts to measure it
  /// against. Either one missing (older server, or the user tracking plates and
  /// parts only) and the row is absent rather than showing an empty bar.
  List<Widget> _setsRow(
    BuildContext context,
    WidgetRef ref,
    AppLocalizations l10n,
  ) {
    final target = project.targetSets;
    if (target == null || target <= 0) return const [];

    final progress = ref.watch(projectFileProgressProvider(project.id)).value;
    final files = ref.watch(projectFilesProvider(project.id)).value;
    if (progress == null || files == null || files.isEmpty) return const [];

    final sets = projectSets(files, progress, target);
    if (sets == null) return const [];
    final complete = sets.complete;

    // The sets there will be once what is printing and queued finishes (#3745).
    final planned =
        ref.watch(projectFileStatusProvider).orFalse && sets.planned > complete
        ? sets.planned
        : null;
    final done = l10n.projectSetsOfTarget(complete, target);

    return [
      const SizedBox(height: DashSpace.md),
      _ProgressRow(
        label: l10n.projectStatSets,
        percent: (complete / target * 100).clamp(0, 100).toDouble(),
        trailing: planned == null
            ? done
            : '$done · ${l10n.projectPlannedSets(planned)}',
        planned: planned == null ? null : planned / target,
      ),
    ];
  }
}

class _ProgressRow extends StatelessWidget {
  const _ProgressRow({
    required this.label,
    required this.percent,
    this.trailing,
    this.planned,
  });

  final String label;
  final double percent;
  final String? trailing;

  /// The fraction there will be, [percent] included; the rest of it is drawn
  /// paler.
  final double? planned;

  @override
  Widget build(BuildContext context) {
    final t = DashTokens.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Wraps: the planned sets make the numbers too long to sit beside the
        // label at a large text size.
        SizedBox(
          width: double.infinity,
          child: Wrap(
            alignment: WrapAlignment.spaceBetween,
            spacing: DashSpace.md,
            runSpacing: DashSpace.xs,
            children: [
              Text(label, style: t.body),
              DashRollingText(
                trailing == null
                    ? '${percent.toStringAsFixed(0)}%'
                    : '${percent.toStringAsFixed(0)}% · $trailing',
                style: t.monoLabel,
                maxLines: null,
              ),
            ],
          ),
        ),
        const SizedBox(height: DashSpace.sm),
        if (planned case final planned?)
          ProjectProgressBar(
            done: percent / 100,
            planned: planned,
            height: DashSize.d8,
            color: t.accentGreen,
            plannedColor: t.accentBlue,
          )
        else
          DashProgressBar(
            value: progressFraction(percent),
            height: DashSize.d8,
          ),
      ],
    );
  }
}

/// Three headline stat cards: print jobs, print time, filament used (+ extras).
@visibleForTesting
class ProjectStatCards extends StatelessWidget {
  const ProjectStatCards({super.key, required this.stats});

  final ProjectStats stats;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tiles = <(IconData, String, String)>[
      (
        Icons.view_in_ar_outlined,
        l10n.projectStatPrints,
        '${stats.totalArchives}',
      ),
      (
        Icons.schedule_outlined,
        l10n.projectStatPrintTime,
        '${stats.totalPrintTimeHours.toStringAsFixed(1)} h',
      ),
      (
        Icons.line_weight_outlined,
        l10n.projectStatFilament,
        '${stats.totalFilamentGrams.toStringAsFixed(0)} g',
      ),
      (
        Icons.attach_money_outlined,
        l10n.projectStatCost,
        stats.estimatedCost.toStringAsFixed(2),
      ),
      (
        Icons.bolt_outlined,
        l10n.projectStatEnergy,
        '${stats.totalEnergyKwh.toStringAsFixed(2)} kWh',
      ),
      if (stats.totalWearCost > 0)
        (
          Icons.build_outlined,
          l10n.statsWearCost,
          stats.totalWearCost.toStringAsFixed(2),
        ),
      (
        Icons.checklist_outlined,
        l10n.projectStatBom,
        '${stats.bomCompletedItems}/${stats.bomTotalItems}',
      ),
    ];
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: DashSpace.gutter,
        vertical: DashSpace.sm,
      ),
      // Rows take their height from the tiles: a fixed aspect ratio overflowed
      // at 150 % text. A tile needs about 150 dp at 100 %, more as the text grows,
      // and the grid drops to one column when two no longer fit.
      child: ContentGrid(
        minTileWidth: 150 * max(1, MediaQuery.textScalerOf(context).scale(1)),
        children: [
          for (final (icon, label, value) in tiles)
            _StatTile(icon: icon, label: label, value: value),
        ],
      ),
    );
  }
}

class _StatTile extends StatelessWidget {
  const _StatTile({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final t = DashTokens.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: DashSpace.md,
        vertical: DashSpace.sm,
      ),
      decoration: t.subCardBox(DashRadius.lg),
      child: Row(
        children: [
          Icon(icon, size: DashIcon.md, color: t.accentGreenInk),
          const SizedBox(width: DashSpace.md),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                DashRollingText(value, style: t.titleMd, maxLines: null),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: t.micro,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Notes card with inline edit (PATCH notes).
class _NotesSection extends ConsumerWidget {
  const _NotesSection({required this.project});

  final ProjectResponse project;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final t = DashTokens.of(context);
    final notes = project.notes;
    final hasNotes = notes != null && notes.isNotEmpty;
    return SectionCard(
      icon: Icons.notes_outlined,
      title: l10n.projectNotes,
      action: sectionCardAction(
        id: 'project.edit_notes',
        icon: Icons.edit_outlined,
        label: l10n.projectEdit,
        onPressed: () => _editNotes(context, ref),
      ),
      child: Align(
        alignment: AlignmentDirectional.centerStart,
        child: Text(
          hasNotes ? notes : l10n.projectNotesEmpty,
          style: t.bodySoft.copyWith(
            color: hasNotes ? t.textPrimary : t.textTertiary,
          ),
        ),
      ),
    );
  }

  Future<void> _editNotes(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final saved = await showDialog<String>(
      context: context,
      builder: (_) => _NotesEditDialog(initial: project.notes ?? ''),
    );
    if (saved == null) return;
    final result = await ref
        .read(projectDetailProvider(project.id).notifier)
        .save(ProjectUpdate(notes: saved));
    messenger.snack(result.messageFor(l10n) ?? l10n.projectSaved);
  }
}

/// Notes edit dialog. A StatefulWidget so it owns/disposes its controller in
/// the State lifecycle — disposing a controller right after `await showDialog`
/// races the dialog's exit animation and corrupts element deactivation.
class _NotesEditDialog extends StatefulWidget {
  const _NotesEditDialog({required this.initial});

  final String initial;

  @override
  State<_NotesEditDialog> createState() => _NotesEditDialogState();
}

class _NotesEditDialogState extends State<_NotesEditDialog> {
  late final TextEditingController _controller = TextEditingController(
    text: widget.initial,
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return AlertDialog(
      title: Text(l10n.projectNotes),
      content: TextField(
        controller: _controller,
        maxLines: 6,
        autofocus: true,
        decoration: InputDecoration(hintText: l10n.projectNotes),
      ).tagged('project_notes.field'),
      actions: [
        logTag(
          'project_notes.cancel',
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(l10n.cancel),
          ),
        ),
        logTag(
          'project_notes.save',
          FilledButton(
            onPressed: () => Navigator.pop(context, _controller.text),
            child: Text(l10n.projectSave),
          ),
        ),
      ],
    );
  }
}

/// Overflow menu: export, cover image, save-as-template, delete.
class _OverflowMenu extends ConsumerWidget {
  const _OverflowMenu({required this.project});

  final ProjectResponse project;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    // Offered with a label printer set up on the server, to whoever may use up
    // its tape.
    final printsLabels =
        (ref.watch(serverLabelPrinterProvider)?.configured ?? false) &&
        ref.watch(permissionProvider(Permissions.projectsUpdate));
    return PopupMenuButton<String>(
      onSelected: (v) async {
        switch (v) {
          case 'label':
            await dashSurfaceSheet<void>(
              context,
              builder: (_) => ProjectLabelSheet(projectId: project.id),
            );
          case 'export':
            await _export(context, ref);
          case 'cover':
            await _uploadCover(context, ref);
          case 'cover_delete':
            await _deleteCover(context, ref);
          case 'template':
            await _createTemplate(context, ref);
          case 'delete':
            await _delete(context, ref);
        }
      },
      itemBuilder: (_) => [
        if (printsLabels)
          PopupMenuItem(
            value: 'label',
            child: logTag('project.print_label', Text(l10n.projectLabelAction)),
          ),
        PopupMenuItem(
          value: 'export',
          child: logTag('project.export', Text(l10n.projectMenuExport)),
        ),
        PopupMenuItem(
          value: 'cover',
          child: logTag('project.cover_upload', Text(l10n.projectCoverUpload)),
        ),
        if (project.hasCover)
          PopupMenuItem(
            value: 'cover_delete',
            child: logTag(
              'project.cover_delete',
              Text(l10n.projectCoverDelete),
            ),
          ),
        PopupMenuItem(
          value: 'template',
          child: logTag(
            'project.create_template',
            Text(l10n.projectMenuCreateTemplate),
          ),
        ),
        PopupMenuItem(
          value: 'delete',
          child: logTag('project.delete', Text(l10n.projectDelete)),
        ),
      ],
    ).tagged('project.overflow_menu');
  }

  Future<void> _uploadCover(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final file = await pickProjectFile(
      messenger,
      l10n,
      allowedExtensions: const ['png', 'jpg', 'jpeg', 'webp', 'gif'],
    );
    if (file == null) return;
    try {
      await ref
          .read(projectsRepositoryProvider)
          .uploadCoverImage(
            project.id,
            filePath: file.path,
            filename: file.name,
          );
      // `ProjectListResponse` has no `updated_at` to cache-bust the list
      // card's cover URL with, so a same-session reprint of a project whose
      // cover URL is otherwise stable could show the old bitmap from cache —
      // drop the whole image cache instead (cheap; cover changes are rare).
      PaintingBinding.instance.imageCache.clear();
      await ref.read(projectDetailProvider(project.id).notifier).refresh();
      ref.read(projectsListProvider.notifier).refresh();
      messenger.snack(l10n.projectCoverUpdated);
    } on AppApiException catch (e) {
      showApiFailure(messenger, e, l10n, action: 'project.cover_upload');
    }
  }

  Future<void> _deleteCover(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    try {
      await ref.read(projectsRepositoryProvider).deleteCoverImage(project.id);
      PaintingBinding.instance.imageCache.clear();
      await ref.read(projectDetailProvider(project.id).notifier).refresh();
      ref.read(projectsListProvider.notifier).refresh();
      messenger.snack(l10n.projectCoverRemoved);
    } on AppApiException catch (e) {
      showApiFailure(messenger, e, l10n, action: 'project.cover_delete');
    }
  }

  Future<void> _export(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    try {
      final bytes = await ref
          .read(projectsRepositoryProvider)
          .export(project.id);
      final safeName = project.name.replaceAll(RegExp(r'[^\w\-]+'), '_');
      final saved = await saveBytesToDevice(
        fileName: '$safeName.zip',
        bytes: bytes,
        dialogTitle: l10n.projectMenuExport,
      );
      switch (saved.outcome) {
        // Backing out of the dialog is an answer, not a failure — the user just
        // said so themselves, and confirming it back is noise. Same silence as
        // every other screen that saves a file.
        case DeviceFileOutcome.cancelled:
          return;
        case DeviceFileOutcome.failed:
          messenger.snack(l10n.filePickerFailed);
        case DeviceFileOutcome.done:
          messenger.snack(l10n.projectExported(saved.path!));
      }
    } on AppApiException catch (e) {
      showApiFailure(messenger, e, l10n, action: 'project.export');
    }
  }

  Future<void> _createTemplate(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    try {
      await ref.read(projectsRepositoryProvider).createTemplate(project.id);
      ref.invalidate(projectTemplatesProvider);
      messenger.snack(l10n.projectTemplateCreated);
    } on AppApiException catch (e) {
      showApiFailure(messenger, e, l10n, action: 'project.create_template');
    }
  }

  Future<void> _delete(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    final confirmed = await confirmDialog(
      context,
      title: l10n.projectDeleteTitle,
      message: l10n.projectDeleteBody(project.name),
      confirmLabel: l10n.projectDelete,
      destructive: true,
      id: 'project_delete',
    );
    if (!confirmed) return;
    final result = await ref
        .read(projectsListProvider.notifier)
        .delete(project.id);
    messenger.snack(result.messageFor(l10n) ?? l10n.projectDeleted);
    if (result.isOk) navigator.pop();
  }
}
