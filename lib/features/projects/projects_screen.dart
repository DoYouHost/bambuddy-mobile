import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:app_diagnostics/app_diagnostics.dart';
import '../../core/api/api_exceptions.dart';
import '../../core/models/project.dart';
import '../../core/theme/dash_theme.dart';
import '../../l10n/app_localizations.dart';
import '../../providers.dart';
import '../common/dash_async.dart';
import '../common/filter_fade.dart';
import 'project_common.dart';
import 'project_cover_image.dart';
import 'project_form_screen.dart';
import 'projects_providers.dart';

/// Projects list (full-screen, pushed from the dashboard drawer). Status filter,
/// pull-to-refresh, cards with cover/progress/counts. FAB → create form.
class ProjectsScreen extends ConsumerStatefulWidget {
  const ProjectsScreen({super.key});

  @override
  ConsumerState<ProjectsScreen> createState() => _ProjectsScreenState();
}

class _ProjectsScreenState extends ConsumerState<ProjectsScreen> {
  /// Whether a card built now is part of the first screenful, which rises in.
  /// It closes a second after the list first has rows (the archive's rule), so a
  /// card that scrolls into view or a project that arrives on a refresh appears
  /// as it is.
  bool _entranceOpen = true;
  Timer? _entranceClosing;
  static const _entranceWindow = Duration(seconds: 1);

  /// Cards past this place arrive with the last staggered one.
  static const _entranceStaggered = 5;

  @override
  void dispose() {
    _entranceClosing?.cancel();
    super.dispose();
  }

  static Key _rowKey(int projectId) => ValueKey('project_row_$projectId');

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final t = DashTokens.of(context);
    final async = ref.watch(projectsListProvider);
    final filter = ref.watch(projectStatusFilterProvider);

    return DashBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: dashAppBar(
          context,
          title: l10n.projectsTitle,
          actions: [
            PopupMenuButton<String?>(
              icon: Icon(Icons.filter_list, color: t.textSecondary),
              tooltip: l10n.projectStatus,
              initialValue: filter,
              onSelected: (v) =>
                  ref.read(projectStatusFilterProvider.notifier).state = v == ''
                  ? null
                  : v,
              itemBuilder: (_) => [
                PopupMenuItem(
                  value: '',
                  child: logTag(
                    'projects.filter_all',
                    Text(l10n.projectsFilterAll),
                  ),
                ),
                // Named per value: the statuses are a fixed server-side list,
                // and which one was filtered on is the point of the record.
                for (final s in projectStatusValues)
                  PopupMenuItem(
                    value: s,
                    child: logTag(
                      'projects.filter_status.$s',
                      Text(projectStatusLabel(l10n, s)),
                    ),
                  ),
              ],
            ).tagged('projects.filter_menu'),
            PopupMenuButton<String>(
              icon: Icon(Icons.more_vert, color: t.textSecondary),
              onSelected: (v) {
                if (v == 'import') _importProject(context, ref);
              },
              itemBuilder: (_) => [
                PopupMenuItem(
                  value: 'import',
                  child: logTag(
                    'projects.import',
                    Text(l10n.projectMenuImport),
                  ),
                ),
              ],
            ).tagged('projects.overflow_menu'),
          ],
        ),
        floatingActionButton: logTag(
          'projects.create',
          FloatingActionButton.extended(
            backgroundColor: t.accentGreen,
            foregroundColor: t.onAccent,
            onPressed: () => _openCreate(context),
            icon: const Icon(Icons.add),
            label: Text(l10n.projectCreate),
          ),
        ),
        body: dashAsync(
          context,
          async,
          onRetry: () => ref.read(projectsListProvider.notifier).refresh(),
          data: (projects) {
            if (projects.isNotEmpty) {
              _entranceClosing ??= Timer(
                _entranceWindow,
                () => _entranceOpen = false,
              );
            }
            final indexOfRow = {
              for (var i = 0; i < projects.length; i++)
                _rowKey(projects[i].id): i,
            };
            return RefreshIndicator(
              onRefresh: () =>
                  ref.read(projectsListProvider.notifier).refresh(),
              child: FilterFade.box(
                viewKey: filter ?? '',
                child: projects.isEmpty
                    ? EmptyStateView(
                        message: l10n.projectsEmpty,
                        icon: Icons.folder_special_outlined,
                      )
                    : ListView.builder(
                        padding: screenListPadding(
                          context,
                          bottom: DashSpace.fabClearance,
                        ),
                        itemCount: projects.length,
                        // By key, or a filter inside the window would give each
                        // shifted card a fresh rise.
                        findChildIndexCallback: (key) => indexOfRow[key],
                        itemBuilder: (_, i) => DashRiseIn(
                          key: _rowKey(projects[i].id),
                          play: _entranceOpen,
                          delay:
                              DashMotion.stagger *
                              math.min(i, _entranceStaggered),
                          child: _ProjectCard(
                            project: projects[i],
                            onTap: () =>
                                context.push('/projects/${projects[i].id}'),
                          ),
                        ),
                      ),
              ),
            );
          },
        ),
      ),
    );
  }

  Future<void> _openCreate(BuildContext context) => Navigator.of(
    context,
  ).push(MaterialPageRoute<void>(builder: (_) => const ProjectFormScreen()));

  Future<void> _importProject(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final file = await pickProjectFile(messenger, l10n);
    if (file == null) return;
    messenger.snack(l10n.projectUploading);
    try {
      await ref
          .read(projectsRepositoryProvider)
          .importFile(filePath: file.path, filename: file.name);
      await ref.read(projectsListProvider.notifier).refresh();
      messenger.snack(l10n.projectImported);
    } on AppApiException {
      messenger.snack(l10n.projectImportFailed);
    }
  }
}

class _ProjectCard extends StatelessWidget {
  const _ProjectCard({required this.project, required this.onTap});

  final ProjectListResponse project;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = DashTokens.of(context);
    final l10n = AppLocalizations.of(context);
    final fraction = progressFraction(project.progressPercent);
    final counts = <String>[
      '${l10n.projectStatCompleted} ${project.completedCount}',
      if (project.failedCount > 0)
        '${l10n.projectStatFailed} ${project.failedCount}',
      if (project.queueCount > 0)
        '${l10n.projectStatQueued} ${project.queueCount}',
    ];

    return TappableCard(
      id: 'projects.card',
      onTap: onTap,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ProjectCoverImage(
            projectId: project.id,
            hasCover: project.hasCover,
            width: DashSize.d64,
            height: DashSize.d64,
            borderRadius: BorderRadius.circular(DashRadius.lg),
            cacheBust: project.createdAt,
          ),
          const SizedBox(width: DashSpace.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    ProjectColorDot(color: project.color),
                    const SizedBox(width: DashSpace.sm),
                    Expanded(
                      child: Text(
                        project.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: t.titleMd,
                      ),
                    ),
                    ProjectStatusChip(status: project.status),
                  ],
                ),
                if (project.description != null &&
                    project.description!.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: DashSpace.xs),
                    child: Text(
                      project.description!,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: t.label.copyWith(color: t.textSecondary),
                    ),
                  ),
                const SizedBox(height: DashSpace.sm),
                if (project.progressPercent != null) ...[
                  DashProgressBar(value: fraction, height: DashSize.d8),
                  const SizedBox(height: DashSpace.sm),
                ],
                DashRollingText(
                  counts.join(' · '),
                  style: t.monoLabel,
                  maxLines: null,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
