import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart' show StateProvider;

import '../../core/api/action_outcome.dart';
import '../../core/api/api_exceptions.dart';
import '../../core/models/library_file.dart';
import '../../core/models/library_folder.dart';
import '../../core/models/project.dart';
import '../../core/models/queue_item.dart';
import '../../core/same_server.dart';
import '../../providers.dart';
import '../common/dash_async.dart';
import '../common/reload_in_place.dart';

/// A mutation that is not an [AppApiException] never reached the server, so
/// there is no reason to report beyond the failure itself.
///
/// [action] is the control that was touched: nine mutations pass through
/// here, and one tag for all of them names none of them.
ActionOutcome _mapError(Object e, String action) => e is AppApiException
    ? ActionOutcome.failed(e, action: action)
    : ActionOutcome.failed(
        const ApiException(AppErrorCode.malformedResponse),
        action: action,
      );

/// Runs a mutation of one project, then reloads its list and drops its detail
/// so the stats the server recomputes show. Only [AppApiException]s are
/// answers; each maps through [_mapError].
Future<ActionOutcome> _mutateProject(
  Future<void> Function() action,
  String logId, {
  required Ref ref,
  required int projectId,
  required Future<void> Function() refresh,
}) async {
  try {
    await action();
    if (!ref.mounted) return ActionOutcome.ok;
    await refresh();
    if (!ref.mounted) return ActionOutcome.ok;
    ref.invalidate(projectDetailProvider(projectId));
    return ActionOutcome.ok;
  } on AppApiException catch (e) {
    return _mapError(e, logId);
  }
}

/// Active status filter for the projects list (`null` = all).
final projectStatusFilterProvider = StateProvider<String?>((_) => null);

final projectsListProvider =
    AsyncNotifierProvider.autoDispose<
      ProjectsListNotifier,
      List<ProjectListResponse>
    >(ProjectsListNotifier.new);

/// Projects list with optional status filter. Rebuilds on profile or filter
/// change. Delete is optimistic; create just refreshes (server computes stats).
class ProjectsListNotifier extends AsyncNotifier<List<ProjectListResponse>>
    with ReloadInPlace<List<ProjectListResponse>> {
  @override
  Future<List<ProjectListResponse>> build() async {
    ref.watch(serverProfileProvider);
    final status = ref.watch(projectStatusFilterProvider);
    return ref.read(projectsRepositoryProvider).list(status: status);
  }

  Future<void> refresh() => reloadInPlace(
    () => ref
        .read(projectsRepositoryProvider)
        .list(status: ref.read(projectStatusFilterProvider)),
  );

  /// Optimistic delete: remove locally, call server, put the row back on
  /// failure.
  ///
  /// Only that row, and into the list as it is when the failure arrives —
  /// restoring the snapshot taken before the request brought back a project
  /// deleted in the meantime, and undid a refresh that had landed. See
  /// [withRowRestored].
  Future<ActionOutcome> delete(int id) async {
    final ref = this.ref;
    final previous = state.value;
    final index = previous?.indexWhere((p) => p.id == id) ?? -1;
    if (previous != null && index >= 0) {
      state = AsyncValue.data([...previous]..removeAt(index));
    }
    try {
      await ref.read(projectsRepositoryProvider).delete(id);
      return ActionOutcome.ok;
    } catch (e) {
      // Any failure puts the row back; only a refusal is an answer. Caught
      // wider than `AppApiException` for the same reason the archive is: a
      // socket dying mid-request never deleted anything, and leaving the row
      // off the list says it did.
      final now = ref.mounted ? state.value : null;
      if (now != null && index >= 0) {
        state = AsyncValue.data(
          withRowRestored(now, previous![index], previous, idOf: (p) => p.id),
        );
      }
      if (e is! AppApiException) rethrow;
      return _mapError(e, 'projects.delete');
    }
  }
}

/// Project templates (for "create from template"). Invalidated on changes.
final projectTemplatesProvider =
    FutureProvider.autoDispose<List<ProjectListResponse>>(
      (ref) => ref.watch(projectsRepositoryProvider).listTemplates(),
    );

final projectDetailProvider = AsyncNotifierProvider.autoDispose
    .family<ProjectDetailNotifier, ProjectResponse, int>(
      ProjectDetailNotifier.new,
    );

/// Full project detail keyed by id. Refresh after edits (stats recompute server-side).
class ProjectDetailNotifier extends AsyncNotifier<ProjectResponse>
    with ReloadInPlace<ProjectResponse> {
  ProjectDetailNotifier(this.arg);

  final int arg;
  @override
  Future<ProjectResponse> build() async {
    ref.watch(serverProfileProvider);
    return ref.read(projectsRepositoryProvider).get(arg);
  }

  Future<void> refresh() =>
      reloadInPlace(() => ref.read(projectsRepositoryProvider).get(arg));

  /// PATCH the project and replace state with the server response.
  Future<ActionOutcome> save(ProjectUpdate body) async {
    try {
      final repo = ref.read(projectsRepositoryProvider);
      final updated = await repo.update(arg, body);
      // The form can close while the save is out; the server has it either way.
      if (ref.stillOn(projectsRepositoryProvider, repo)) {
        state = AsyncValue.data(updated);
      }
      return ActionOutcome.ok;
    } on AppApiException catch (e) {
      return _mapError(e, 'project_form.save');
    }
  }
}

final projectBomProvider = AsyncNotifierProvider.autoDispose
    .family<ProjectBomNotifier, List<BomItem>, int>(ProjectBomNotifier.new);

/// BOM items for a project with full CRUD. Mutations refresh the list and the
/// detail (BOM totals feed project stats). Keyed by project id.
class ProjectBomNotifier extends AsyncNotifier<List<BomItem>>
    with ReloadInPlace<List<BomItem>> {
  ProjectBomNotifier(this.arg);

  final int arg;
  @override
  Future<List<BomItem>> build() async {
    ref.watch(serverProfileProvider);
    return ref.read(projectsRepositoryProvider).bom(arg);
  }

  Future<void> refresh() =>
      reloadInPlace(() => ref.read(projectsRepositoryProvider).bom(arg));

  Future<ActionOutcome> add(BomItemInput body) => _mutateProject(
    () => ref.read(projectsRepositoryProvider).addBomItem(arg, body),
    'bom_item.save',
    ref: ref,
    projectId: arg,
    refresh: refresh,
  );

  Future<ActionOutcome> edit(int itemId, BomItemInput body) => _mutateProject(
    () => ref.read(projectsRepositoryProvider).updateBomItem(arg, itemId, body),
    'bom_menu.edit',
    ref: ref,
    projectId: arg,
    refresh: refresh,
  );

  Future<ActionOutcome> delete(int itemId) => _mutateProject(
    () => ref.read(projectsRepositoryProvider).deleteBomItem(arg, itemId),
    'bom_menu.delete',
    ref: ref,
    projectId: arg,
    refresh: refresh,
  );
}

/// Queue items linked to a project (read-only list).
final projectQueueProvider = FutureProvider.autoDispose
    .family<List<QueueItem>, int>(
      (ref, projectId) =>
          ref.watch(projectsRepositoryProvider).queue(projectId),
    );

/// Project timeline events (read-only list).
final projectTimelineProvider = FutureProvider.autoDispose
    .family<List<TimelineEvent>, int>(
      (ref, projectId) =>
          ref.watch(projectsRepositoryProvider).timeline(projectId),
    );

/// Printable library files linked to the project (via linked folders).
final projectFilesProvider = FutureProvider.autoDispose
    .family<List<LibraryFile>, int>(
      (ref, projectId) =>
          ref.watch(projectsRepositoryProvider).files(projectId),
    );

/// How often the counts are read again while a print of the project is queued or
/// running, as on the web: a job added elsewhere sends the page no event.
const projectProgressPoll = Duration(seconds: 30);

/// Print status per library file, or `null` on a server without the route
/// (< 1.2.5.2) — see [ProjectsRepository.fileProgress].
final projectFileProgressProvider = FutureProvider.autoDispose
    .family<List<ProjectFileProgress>?, int>((ref, projectId) async {
      Timer? timer;
      AppLifecycleListener? returns;
      ref.onDispose(() {
        timer?.cancel();
        returns?.dispose();
      });
      void poll() {
        // The screen can be left, or the counts asked again, mid-request.
        if (!ref.mounted) return;
        // Away, nobody sees the counts; the return reads them at once, as the
        // web does on focus.
        returns = AppLifecycleListener(onResume: ref.invalidateSelf);
        timer = Timer(projectProgressPoll, () {
          final state = WidgetsBinding.instance.lifecycleState;
          if (state == null || state == AppLifecycleState.resumed) {
            ref.invalidateSelf();
          }
        });
      }

      try {
        final rows = await ref
            .watch(projectsRepositoryProvider)
            .fileProgress(projectId);
        if (rows?.any((r) => r.queuedCount > 0 || r.printingCount > 0) ??
            false) {
          poll();
        }
        return rows;
      } on ApiException catch (e) {
        // The app retries no provider, and one dropped request would end the
        // polling: a server that answered with a refusal is not asked again.
        if ((e.statusCode ?? 500) >= 500) poll();
        rethrow;
      }
    });

/// The status filter over a project's files (#3745). The detail screen listens
/// to it, so scrolling the files out of view does not reset the choice.
final projectFileFilterProvider = StateProvider.autoDispose
    .family<ProjectFileFilter, int>((ref, projectId) => ProjectFileFilter.all);

/// Folders linked to the project (File Manager folders with `project_id`).
final projectFoldersProvider = FutureProvider.autoDispose
    .family<List<LibraryFolder>, int>(
      (ref, projectId) =>
          ref.watch(projectsRepositoryProvider).linkedFolders(projectId),
    );
