import 'package:collection/collection.dart';
import 'package:app_util/app_util.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart' show StateProvider;

import '../../core/kept_for_server.dart';
import '../../core/api/api_exceptions.dart';
import '../../core/format/filament_colour.dart';
import '../../core/models/archive.dart';
import '../../core/models/archive_merge.dart';
import '../../core/models/current_user.dart';
import '../../core/models/no_3mf_warning.dart';
import '../../core/models/print_log_entry.dart';
import '../../core/models/print_run.dart';
import '../../core/same_server.dart';
import '../../data/archive_repository.dart';
import '../../l10n/app_localizations.dart';
import '../../providers.dart';
import '../common/dash_async.dart';
import '../common/reload_in_place.dart';

/// Upper bound on how many archives we load in one shot. Filtering/sorting runs
/// client-side over the full set (matching bambuddy), so we fetch everything
/// once rather than paginating on the wire. Mirrors bambuddy's `limit=10000`.
const _fullListLimit = 10000;

/// Why this user may not queue an archive again, or null when they may.
enum ArchiveReprintBlock {
  noQueue,
  noReprint;

  /// The line a refused Reprint shows under it.
  String reason(AppLocalizations l10n) => switch (this) {
    noQueue => l10n.archiveReprintNoQueue,
    noReprint => l10n.archiveReprintNotAllowed,
  };
}

/// Mirrors what `POST /queue/` checks for an archive — `queue:create`, then
/// `_assert_can_queue_archive` (`print_queue.py`) — the way the web's
/// `canModify('archives', 'reprint', …)` reads it. Unknown identity (auth off,
/// `/auth/me` unread) blocks nothing: the server stays the enforcer.
final archiveReprintBlockProvider = Provider.family<ArchiveReprintBlock?, int?>(
  (ref, createdById) {
    final me = ref.watch(currentUserProvider).value;
    if (me == null) return null;
    if (!me.can(Permissions.queueCreate)) return ArchiveReprintBlock.noQueue;
    if (me.can(Permissions.archivesReprintAll)) return null;
    final own =
        createdById != null &&
        createdById == me.id &&
        me.can(Permissions.archivesReprintOwn);
    return own ? null : ArchiveReprintBlock.noReprint;
  },
);

/// How archives are ordered in the list. Values match bambuddy's sort options.
enum ArchiveSort { dateDesc, dateAsc, nameAsc, nameDesc, sizeDesc, sizeAsc }

/// File-kind filter: all files, sliced (gcode) only, or source projects only.
enum ArchiveFileType { all, gcode, source }

/// Whether multiple selected colors are combined with OR (any match) or
/// AND (must have all). Mirrors bambuddy's `colorFilterMode`.
enum ColorFilterMode { or, and }

/// Client-side archive filters, all applied over the full loaded list.
/// Empty collections / falsey flags mean "no constraint". [sort] is a view
/// preference, not a filter, so it is excluded from [activeCount].
class ArchiveFilters {
  const ArchiveFilters({
    this.query = '',
    this.printerId,
    this.material,
    this.colors = const {},
    this.colorMode = ColorFilterMode.or,
    this.favoritesOnly = false,
    this.hideFailed = false,
    this.hideDuplicates = false,
    this.awaitingVerdictOnly = false,
    this.fileType = ArchiveFileType.all,
    this.sort = ArchiveSort.dateDesc,
  });

  final String query;
  final int? printerId;
  final String? material;
  final Set<String> colors;
  final ColorFilterMode colorMode;
  final bool favoritesOnly;
  final bool hideFailed;
  final bool hideDuplicates;

  /// Only prints still waiting for their outcome verdict — the web's
  /// "Unconfirmed" filter.
  final bool awaitingVerdictOnly;
  final ArchiveFileType fileType;
  final ArchiveSort sort;

  /// Number of active filters — drives the badge on the filter button. Search
  /// and sort are surfaced separately, so they don't count here.
  int get activeCount =>
      (printerId != null ? 1 : 0) +
      (material != null ? 1 : 0) +
      (colors.isNotEmpty ? 1 : 0) +
      (favoritesOnly ? 1 : 0) +
      (hideFailed ? 1 : 0) +
      (hideDuplicates ? 1 : 0) +
      (awaitingVerdictOnly ? 1 : 0) +
      (fileType != ArchiveFileType.all ? 1 : 0);

  /// Nullable fields (`printerId`, `material`) can't be cleared through the
  /// usual `?? this` idiom, so each takes an explicit "clear" flag.
  ArchiveFilters copyWith({
    String? query,
    int? printerId,
    bool clearPrinter = false,
    String? material,
    bool clearMaterial = false,
    Set<String>? colors,
    ColorFilterMode? colorMode,
    bool? favoritesOnly,
    bool? hideFailed,
    bool? hideDuplicates,
    bool? awaitingVerdictOnly,
    ArchiveFileType? fileType,
    ArchiveSort? sort,
  }) => ArchiveFilters(
    query: query ?? this.query,
    printerId: clearPrinter ? null : (printerId ?? this.printerId),
    material: clearMaterial ? null : (material ?? this.material),
    colors: colors ?? this.colors,
    colorMode: colorMode ?? this.colorMode,
    favoritesOnly: favoritesOnly ?? this.favoritesOnly,
    hideFailed: hideFailed ?? this.hideFailed,
    hideDuplicates: hideDuplicates ?? this.hideDuplicates,
    awaitingVerdictOnly: awaitingVerdictOnly ?? this.awaitingVerdictOnly,
    fileType: fileType ?? this.fileType,
    sort: sort ?? this.sort,
  );
}

final archiveFiltersProvider = StateProvider.autoDispose<ArchiveFilters>(
  (_) => const ArchiveFilters(),
);

/// Apply [filters] to [archives] client-side: search, printer, material, color,
/// favorites, hide-failed, hide-duplicates and file-type, then sort. Pure so it
/// can be unit-tested in isolation. Matches bambuddy's filtering semantics.
List<Archive> applyArchiveFilters(
  List<Archive> archives,
  ArchiveFilters filters,
) {
  final q = filters.query.trim().toLowerCase();
  final result = archives.where((a) {
    if (q.isNotEmpty && !a.displayName.toLowerCase().contains(q)) return false;
    if (filters.printerId != null && a.printerId != filters.printerId) {
      return false;
    }
    // Material is stored as a comma+space list for multi-material prints.
    if (filters.material != null &&
        !filamentTypeTokens(a.filamentType).contains(filters.material)) {
      return false;
    }
    if (filters.colors.isNotEmpty) {
      final archiveColors = a.filamentColors;
      final matches = filters.colorMode == ColorFilterMode.or
          ? archiveColors.any(filters.colors.contains)
          : filters.colors.every(archiveColors.contains);
      if (!matches) return false;
    }
    if (filters.favoritesOnly && !a.isFavorite) return false;
    if (filters.hideFailed && printRunIsFailure(a.status)) return false;
    // Keep the original of each duplicate group (sequence 0), drop the copies.
    if (filters.hideDuplicates &&
        a.duplicateCount > 0 &&
        a.duplicateSequence > 0) {
      return false;
    }
    if (filters.awaitingVerdictOnly && !a.awaitsVerdict) return false;
    switch (filters.fileType) {
      case ArchiveFileType.gcode:
        if (!a.isSliced) return false;
      case ArchiveFileType.source:
        if (a.isSliced) return false;
      case ArchiveFileType.all:
        break;
    }
    return true;
  }).toList();

  int byDate(Archive a, Archive b) => (a.createdAt?.millisecondsSinceEpoch ?? 0)
      .compareTo(b.createdAt?.millisecondsSinceEpoch ?? 0);
  int byName(Archive a, Archive b) =>
      compareIgnoringCase(a.displayName, b.displayName);
  int bySize(Archive a, Archive b) =>
      (a.fileSize ?? 0).compareTo(b.fileSize ?? 0);

  switch (filters.sort) {
    case ArchiveSort.dateDesc:
      result.sort((a, b) => byDate(b, a));
    case ArchiveSort.dateAsc:
      result.sort(byDate);
    case ArchiveSort.nameAsc:
      result.sort(byName);
    case ArchiveSort.nameDesc:
      result.sort((a, b) => byName(b, a));
    case ArchiveSort.sizeDesc:
      result.sort((a, b) => bySize(b, a));
    case ArchiveSort.sizeAsc:
      result.sort(bySize);
  }
  return result;
}

final archiveProvider =
    AsyncNotifierProvider.autoDispose<ArchiveNotifier, List<Archive>>(
      ArchiveNotifier.new,
    );

/// One archive read fresh from the server — what the photo viewer opens on, so
/// a shot attached after the list was loaded still shows up.
final archiveDetailProvider = FutureProvider.autoDispose.family<Archive, int>(
  (ref, archiveId) => ref.watch(archiveRepositoryProvider).byId(archiveId),
);

/// The archive as one print of it printed (`?run_id=`): what the outcome sheet
/// shows and judges for that print.
final archiveRunDetailProvider = FutureProvider.autoDispose
    .family<Archive, (int, int)>((ref, key) {
      final (archiveId, runId) = key;
      return ref.watch(archiveRepositoryProvider).byId(archiveId, runId: runId);
    });

/// Whether this session may update a row owned by [createdById]:
/// `archives:update_all`, or `archives:update_own` on its own. A print's note
/// is judged by the print's owner (`print_log.py::update_print_log_entry`), a
/// verdict by the archive's (`archives.py::update_archive`). Unknown identity
/// (auth off) blocks nothing.
final archiveUpdateAllowedProvider = Provider.family<bool, int?>((
  ref,
  createdById,
) {
  final me = ref.watch(currentUserProvider).value;
  if (me == null) return true;
  if (me.can(Permissions.archivesUpdateAll)) return true;
  return createdById != null &&
      createdById == me.id &&
      me.can(Permissions.archivesUpdateOwn);
});

/// Which plate the archive sheet's print history is narrowed to, per archive:
/// set by its chips and by a plate card's "Show its prints". Null is every
/// plate.
final archiveRunsPlateProvider = StateProvider.autoDispose.family<int?, int>(
  (ref, archiveId) => null,
);

/// Whether this server merges duplicate archives (see
/// `ArchiveRepository.mergeCapability`).
final archiveMergeSupportedProvider = capabilityGate(
  (ref) => ref.watch(archiveRepositoryProvider).mergeCapability,
);

/// Whether this session may merge: the routes take `archives:update_all` and
/// `archives:delete_all` together (`require_permission_if_auth_enabled` checks
/// every permission it is given).
final archiveMergeAllowedProvider = Provider<bool>(
  (ref) =>
      ref.watch(permissionProvider(Permissions.archivesUpdateAll)) &&
      ref.watch(permissionProvider(Permissions.archivesDeleteAll)),
);

/// How many groups of duplicate archives there are, 0 for a session that may
/// not merge them or a server whose version predates the routes (neither is
/// asked: an older server would log a 422 on every visit).
final archiveMergeCountProvider = FutureProvider.autoDispose<int>((ref) {
  if (!ref.watch(archiveMergeAllowedProvider) ||
      !ref.watch(archiveMergeSupportedProvider).orFalse) {
    return 0;
  }
  return ref.watch(archiveRepositoryProvider).mergeCount();
});

/// The duplicate groups the merge sheet offers, read again each time it opens:
/// groups change as prints start and end.
final archiveMergePreviewProvider =
    FutureProvider.autoDispose<List<ArchiveMergeGroup>>(
      (ref) => ref.watch(archiveRepositoryProvider).mergePreview(),
    );

/// The group count the merge banner was dismissed at, null if never.
final archiveMergeDismissedAtProvider =
    NotifierProvider<ArchiveMergeDismissedAtNotifier, int?>(
      ArchiveMergeDismissedAtNotifier.new,
    );

class ArchiveMergeDismissedAtNotifier extends Notifier<int?> {
  @override
  int? build() {
    // Read again on another server, which has a count of its own.
    ref.watch(serverProfileProvider.select((p) => p?.id));
    return ref.watch(settingsRepositoryProvider).loadMergeDismissedAt();
  }

  Future<void> dismiss(int groups) async {
    final ref = this.ref;
    await ref.read(settingsRepositoryProvider).saveMergeDismissedAt(groups);
    if (!ref.mounted) return;
    state = groups;
  }
}

/// Every print of one archive, newest first (`GET /archives/{id}/runs`).
final archiveRunsProvider = FutureProvider.autoDispose
    .family<List<PrintLogEntry>, int>(
      (ref, archiveId) => ref.watch(archiveRepositoryProvider).runs(archiveId),
    );

/// Whether a print of an archive takes its own note and verdict. Both writes
/// are silent drops on a server before the archive redesign; see
/// `ArchiveRepository.runsCapability`.
final archiveRunsSupportedProvider = capabilityGate(
  (ref) => ref.watch(archiveRepositoryProvider).runsCapability,
);

/// Full archive list, loaded once and filtered client-side (M5, filters M7).
/// All filtering/sorting lives in [applyArchiveFilters] over this list.
class ArchiveNotifier extends AsyncNotifier<List<Archive>>
    with ReloadInPlace<List<Archive>> {
  @override
  Future<List<Archive>> build() async {
    ref.watch(serverProfileProvider);
    return ref
        .read(archiveRepositoryProvider)
        .list(limit: _fullListLimit, offset: 0);
  }

  /// Pull-to-refresh: reload the full list.
  Future<void> refresh() => reloadInPlace(
    () => ref
        .read(archiveRepositoryProvider)
        .list(limit: _fullListLimit, offset: 0),
  );

  /// Whether the list is still that of [repo]'s server: a write may be answered
  /// after the app has moved to another, where the same id is another print.
  bool _serves(ArchiveRepository repo) =>
      ref.stillOn(archiveRepositoryProvider, repo);

  /// Archives whose favorite toggle is still waiting for their server.
  final _favoriteInFlight = <(ArchiveRepository, int)>{};

  /// Toggle an archive's favorite flag. Flips locally at once for instant
  /// feedback, then reconciles with the server's returned value; on error the
  /// flag goes back and `false` is returned.
  ///
  /// A second tap on the same star before the first answers is ignored. The
  /// route toggles rather than sets, and two overlapping requests that both
  /// fail roll back in whichever order they land — the star could end up
  /// showing the opposite of what the server holds.
  Future<bool> toggleFavorite(int archiveId) async {
    final current = state.value;
    if (current == null) return false;
    final repo = ref.read(archiveRepositoryProvider);
    if (!_favoriteInFlight.add((repo, archiveId))) return true;
    final before = current.firstWhereOrNull((a) => a.id == archiveId);

    _patchRow(archiveId, (a) => a.withFavorite(!a.isFavorite));
    try {
      final updated = await repo.toggleFavorite(archiveId);
      if (_serves(repo)) replace(updated);
      return true;
    } catch (e) {
      // Just this row's flag: the list may have changed while the request was
      // out, and a whole-list snapshot would undo that too. Rolled back on any
      // failure, so an unexpected one does not leave a star the server never
      // set; only a refusal is an answer, the rest goes on up.
      if (before != null && _serves(repo)) {
        _patchRow(archiveId, (a) => a.withFavorite(before.isFavorite));
      }
      if (e is! AppApiException) rethrow;
      return false;
    } finally {
      _favoriteInFlight.remove((repo, archiveId));
    }
  }

  /// One row of the loaded list, rebuilt by [update]. Does nothing when the
  /// list has not loaded, or does not hold [archiveId].
  void _patchRow(int archiveId, Archive Function(Archive) update) {
    final current = state.value;
    if (current == null) return;
    state = AsyncValue.data([
      for (final a in current) a.id == archiveId ? update(a) : a,
    ]);
  }

  /// Put a re-read archive back in the list, in place.
  ///
  /// For an edit whose answer *is* the stored row: the loaded list is the
  /// screen's only copy of a print, and the alternative to writing one row into
  /// it is refetching all of them to see one number change.
  void replace(Archive updated) => _patchRow(updated.id, (_) => updated);

  /// Optimistic delete (swipe / sheet). [purgeStats] also removes the print
  /// from aggregate statistics. Error → restore the item, returns false.
  Future<bool> delete(int archiveId, {required bool purgeStats}) async {
    final current = state.value;
    if (current == null) return false;
    final index = current.indexWhere((a) => a.id == archiveId);

    if (index >= 0) state = AsyncValue.data([...current]..removeAt(index));
    final repo = ref.read(archiveRepositoryProvider);
    try {
      await repo.delete(archiveId, purgeStats: purgeStats);
      return true;
    } catch (e) {
      // Any failure puts the row back; only a refusal is an answer.
      if (index >= 0 && _serves(repo)) _putBack(current[index], current);
      if (e is! AppApiException) rethrow;
      return false;
    }
  }

  /// Rollback of one optimistic removal into the list as it is *now*. Restoring
  /// the snapshot taken before the request brought back rows deleted in the
  /// meantime — swipe A, swipe B, A fails, and B is on screen again.
  void _putBack(Archive row, List<Archive> before) {
    final list = state.value;
    if (list == null) return;
    state = AsyncValue.data(
      withRowRestored(list, row, before, idOf: (a) => a.id),
    );
  }

  void _removeRow(int archiveId) {
    final list = state.value;
    if (list == null) return;
    state = AsyncValue.data([
      for (final a in list)
        if (a.id != archiveId) a,
    ]);
  }

  /// Delete several prints (multi-select). No bulk-by-id endpoint exists, so
  /// each is deleted individually; successful ones are dropped from the list,
  /// failed ones are kept. Returns how many succeeded / failed.
  Future<({int ok, int failed})> deleteMany(
    Set<int> ids, {
    required bool purgeStats,
  }) async {
    final current = state.value;
    if (current == null) return (ok: 0, failed: ids.length);

    final repo = ref.read(archiveRepositoryProvider);
    var deleted = 0;
    var failed = 0;
    for (final id in ids) {
      try {
        await repo.delete(id, purgeStats: purgeStats);
        deleted++;
        // Row by row, from the list as it is now: the deletes run one at a
        // time, so the screen follows them instead of jumping at the end, and
        // whatever changed in between survives.
        if (_serves(repo)) _removeRow(id);
      } on AppApiException {
        failed++;
      }
    }
    return (ok: deleted, failed: failed);
  }
}

/// Whether to nudge the user about prints that archived without their 3MF, and
/// why — `GET /archives/no-3mf-warning`, read once per app run.
///
/// Skipped entirely once dismissed: the answer would change nothing, and the
/// route walks 30 days of archives to produce it. Kept for the server, so leaving
/// the archive screen and coming back does not ask again.
final no3mfWarningProvider = FutureProvider.autoDispose<No3mfWarning>((
  ref,
) async {
  ref.keepForServer();
  if (ref.watch(no3mfDismissedProvider)) return No3mfWarning.none;
  return ref.watch(archiveRepositoryProvider).no3mfWarning();
});

/// Whether the no-3MF nudge has been waved off. One-way: there is no un-dismiss,
/// on the web either.
final no3mfDismissedProvider = NotifierProvider<No3mfDismissedNotifier, bool>(
  No3mfDismissedNotifier.new,
);

class No3mfDismissedNotifier extends Notifier<bool> {
  @override
  bool build() {
    // Read again on another server, whose archive it says nothing about.
    ref.watch(serverProfileProvider.select((p) => p?.id));
    return ref.watch(settingsRepositoryProvider).loadNo3mfDismissed();
  }

  Future<void> dismiss() async {
    final ref = this.ref;
    await ref.read(settingsRepositoryProvider).saveNo3mfDismissed();
    if (!ref.mounted) return;
    state = true;
  }
}
