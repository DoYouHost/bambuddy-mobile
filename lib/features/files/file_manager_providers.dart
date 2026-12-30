import 'package:collection/collection.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:app_util/app_util.dart';

import '../../core/models/library_file.dart';
import '../../core/models/library_file_detail.dart';
import '../../core/models/library_folder.dart';
import '../../core/models/library_stats.dart';
import '../../core/models/library_tag.dart';
import '../../core/models/trash_file.dart';
import '../../providers.dart';

/// File list sort keys (client-side — endpoint doesn't sort).
enum FileSort { dateDesc, dateAsc, nameAsc, nameDesc, sizeDesc, sizeAsc }

/// One entry of the listing: a plain file, or the versions of a group folded
/// into one (#3628), as the web's `groupLibraryRows` does it.
class LibraryRow {
  const LibraryRow(this.members);

  /// In version order. One for a plain file.
  final List<LibraryFile> members;

  bool get isGroup => members.length > 1;

  /// The first version stands for its group: picture, size and name.
  LibraryFile get lead => members.first;

  String get name {
    final group = isGroup ? lead.variantGroupName : null;
    // A rename can leave the group's name empty.
    return group == null || group.isEmpty ? lead.displayName : group;
  }

  /// A group's newest version, so a new slice brings it up a date sort.
  DateTime? get createdAt => members
      .map((f) => f.createdAt)
      .nonNulls
      .fold(null, (a, b) => a == null || b.isAfter(a) ? b : a);
}

/// File manager state: folder tree (flat), current folder, files in it,
/// plus filters/sorting and selection (bulk) mode.
class FileManagerState {
  const FileManagerState({
    this.allFolders = const [],
    this.currentFolderId,
    this.files = const [],
    this.allFiles,
    this.searching = false,
    this.fetchFailed = false,
    this.query = '',
    this.tagFilter = const {},
    this.tagFiles,
    this.typeFilter,
    this.sort = FileSort.dateDesc,
    this.selected = const {},
    this.selectionMode = false,
  });

  /// All folders flattened (for breadcrumb and subfolder list).
  final List<LibraryFolder> allFolders;

  /// Current folder; `null` = root level.
  final int? currentFolderId;

  /// Files in current folder (raw, before filter/sort).
  final List<LibraryFile> files;

  /// All files from entire library — cache for global search.
  /// `null` = not yet fetched (loaded lazily on first query).
  final List<LibraryFile>? allFiles;

  /// Fetching a library-wide list ([allFiles] for search, [tagFiles] for the
  /// tag filter) is in progress.
  final bool searching;

  /// The last library-wide fetch failed — UI shows a gentle message instead of
  /// silently clearing the spinner into an empty-looking result.
  final bool fetchFailed;

  final String query;

  /// Tags the listing is filtered by (AND — a file must carry all of them).
  /// Non-empty switches the list to [tagFiles], which the server resolves
  /// library-wide: tags are cross-cutting, so the current folder is ignored on
  /// purpose (the same rule the web UI follows).
  final Set<int> tagFilter;

  /// Files matching [tagFilter], as answered by the server. `null` = not
  /// fetched yet for the current selection.
  final List<LibraryFile>? tagFiles;

  /// File type filter (e.g. "3mf"); `null` = all.
  final String? typeFilter;

  final FileSort sort;

  /// Selected files (bulk mode).
  final Set<int> selected;
  final bool selectionMode;

  FileManagerState copyWith({
    List<LibraryFolder>? allFolders,
    int? currentFolderId,
    bool clearCurrentFolder = false,
    List<LibraryFile>? files,
    List<LibraryFile>? allFiles,
    bool clearAllFiles = false,
    bool? searching,
    bool? fetchFailed,
    String? query,
    Set<int>? tagFilter,
    List<LibraryFile>? tagFiles,
    bool clearTagFiles = false,
    String? typeFilter,
    bool clearTypeFilter = false,
    FileSort? sort,
    Set<int>? selected,
    bool? selectionMode,
  }) => FileManagerState(
    allFolders: allFolders ?? this.allFolders,
    currentFolderId: clearCurrentFolder
        ? null
        : (currentFolderId ?? this.currentFolderId),
    files: files ?? this.files,
    allFiles: clearAllFiles ? null : (allFiles ?? this.allFiles),
    searching: searching ?? this.searching,
    fetchFailed: fetchFailed ?? this.fetchFailed,
    query: query ?? this.query,
    tagFilter: tagFilter ?? this.tagFilter,
    tagFiles: clearTagFiles ? null : (tagFiles ?? this.tagFiles),
    typeFilter: clearTypeFilter ? null : (typeFilter ?? this.typeFilter),
    sort: sort ?? this.sort,
    selected: selected ?? this.selected,
    selectionMode: selectionMode ?? this.selectionMode,
  );

  /// Current folder as object (null at root level).
  LibraryFolder? get currentFolder =>
      currentFolderId == null ? null : _byId(currentFolderId);

  LibraryFolder? _byId(int? id) {
    for (final f in allFolders) {
      if (f.id == id) return f;
    }
    return null;
  }

  /// Breadcrumb path from root to current folder (without root).
  List<LibraryFolder> get breadcrumb {
    final path = <LibraryFolder>[];
    var node = currentFolder;
    while (node != null) {
      path.insert(0, node);
      node = _byId(node.parentId);
    }
    return path;
  }

  /// Subfolders of current folder (sorted alphabetically).
  List<LibraryFolder> get subfolders {
    final list = allFolders.where((f) => f.parentId == currentFolderId).toList()
      ..sort((a, b) => compareIgnoringCase(a.name, b.name));
    return list;
  }

  /// Whether searching is active (non-empty query → global mode).
  bool get isSearching => query.trim().isNotEmpty;

  /// Whether the tag filter is active (→ library-wide mode, folders hidden).
  bool get isTagFiltering => tagFilter.isNotEmpty;

  /// Folder name by id (for location label in search results).
  String? folderName(int? id) => _byId(id)?.name;

  /// File list source: the tag-filtered set wins (it is already library-wide,
  /// and a query on top of it narrows within the filter), then global search,
  /// otherwise the current folder.
  List<LibraryFile> get _source => isTagFiltering
      ? (tagFiles ?? const [])
      : isSearching
      ? (allFiles ?? files)
      : files;

  /// Available file types (for filter) — from current source.
  List<String> get availableTypes {
    final set = <String>{
      for (final f in _source)
        if (!f.variantElsewhere) f.fileType.toLowerCase(),
    };
    final list = set.toList()..sort();
    return list;
  }

  bool _matches(LibraryFile f, String q) {
    if (f.variantElsewhere) return false;
    if (typeFilter != null && f.fileType.toLowerCase() != typeFilter) {
      return false;
    }
    if (q.isEmpty) return true;
    return f.filename.toLowerCase().contains(q) ||
        (f.printName?.toLowerCase().contains(q) ?? false);
  }

  /// Rows after search, type filter and sorting. A group is listed when one of
  /// its own files here passes, and keeps all its versions whatever the filter
  /// says of the others.
  List<LibraryRow> get visibleRows {
    final q = query.trim().toLowerCase();
    final groups = _versions;
    final listed = <int>{};
    final rows = <LibraryRow>[];
    for (final f in _source) {
      if (!_matches(f, q)) continue;
      final versions = f.variantPosition == null
          ? null
          : groups[f.variantGroupId];
      if (versions == null || versions.length < 2) {
        rows.add(LibraryRow([f]));
      } else if (listed.add(f.variantGroupId!)) {
        rows.add(LibraryRow(versions));
      }
    }
    return _sorted(rows);
  }

  /// The versions of each group in the listing, in version order. Empty from a
  /// server that gives no places.
  Map<int, List<LibraryFile>> get _versions {
    final groups = <int, List<LibraryFile>>{};
    for (final f in _source) {
      if (f.variantGroupId case final id? when f.variantPosition != null) {
        (groups[id] ??= []).add(f);
      }
    }
    for (final versions in groups.values) {
      versions.sort((a, b) {
        final byPosition = a.variantPosition!.compareTo(b.variantPosition!);
        return byPosition != 0 ? byPosition : a.id.compareTo(b.id);
      });
    }
    return groups;
  }

  LibraryFile? fileById(int id) => _source.firstWhereOrNull((f) => f.id == id);

  /// How the selection queues (#3628), as the web's `planBulkPrint`: a group
  /// whose versions here are all ticked is one job, one ticked in part is asked
  /// about. A group the search now hides counts too, its ticks being kept.
  /// Both in the order ticked.
  ({List<LibraryRow> whole, List<LibraryRow> partial}) get selectedGroups {
    final order = selected.toList();
    int tickedAt(LibraryRow row) =>
        row.members.map((f) => order.indexOf(f.id)).where((i) => i >= 0).min;
    final whole = <LibraryRow>[];
    final partial = <LibraryRow>[];
    for (final versions in _versions.values) {
      if (versions.length < 2) continue;
      final here = versions.where((f) => !f.variantElsewhere);
      final ticked = here.where((f) => selected.contains(f.id)).length;
      if (ticked == 0) continue;
      (ticked == here.length ? whole : partial).add(LibraryRow(versions));
    }
    int byTick(LibraryRow a, LibraryRow b) =>
        tickedAt(a).compareTo(tickedAt(b));
    return (whole: whole..sort(byTick), partial: partial..sort(byTick));
  }

  /// The files here one by one, for a list that folds nothing (the
  /// single-printer controller): each sorts as itself.
  List<LibraryFile> get visibleFiles {
    final q = query.trim().toLowerCase();
    final matching = [
      for (final f in _source)
        if (_matches(f, q)) LibraryRow([f]),
    ];
    return [for (final row in _sorted(matching)) row.lead];
  }

  List<LibraryRow> _sorted(List<LibraryRow> rows) {
    int byName(LibraryRow a, LibraryRow b) =>
        compareIgnoringCase(a.name, b.name);
    int bySize(LibraryRow a, LibraryRow b) =>
        a.lead.fileSize.compareTo(b.lead.fileSize);
    int byDate(LibraryRow a, LibraryRow b) {
      final da = a.createdAt, db = b.createdAt;
      if (da == null && db == null) return 0;
      if (da == null) return 1;
      if (db == null) return -1;
      return da.compareTo(db);
    }

    return rows..sort(
      (a, b) => switch (sort) {
        FileSort.nameAsc => byName(a, b),
        FileSort.nameDesc => byName(b, a),
        FileSort.sizeAsc => bySize(a, b),
        FileSort.sizeDesc => bySize(b, a),
        FileSort.dateAsc => byDate(a, b),
        FileSort.dateDesc => byDate(b, a),
      },
    );
  }
}

final fileManagerProvider =
    AsyncNotifierProvider.autoDispose<FileManagerNotifier, FileManagerState>(
      FileManagerNotifier.new,
    );

/// File manager: folder navigation, file list, filters, and actions.
class FileManagerNotifier extends AsyncNotifier<FileManagerState> {
  @override
  Future<FileManagerState> build() async {
    ref.watch(serverProfileProvider);
    final repo = ref.read(libraryRepositoryProvider);
    final folders = await repo.listFolders();
    final files = await repo.listFiles(folderId: null);
    return FileManagerState(allFolders: flattenFolders(folders), files: files);
  }

  /// Opens folder [folderId] (null = root) and fetches its files.
  /// Clears selection, search and the tag filter — picking a folder is the
  /// opposite request to "show me this tag wherever it lives".
  Future<void> openFolder(int? folderId) async {
    final ref = this.ref;
    final current = state.value;
    if (current == null) return;
    state = const AsyncLoading<FileManagerState>();
    final next = await AsyncValue.guard(() async {
      final repo = ref.read(libraryRepositoryProvider);
      final files = await repo.listFiles(folderId: folderId);
      return current.copyWith(
        currentFolderId: folderId,
        clearCurrentFolder: folderId == null,
        files: files,
        clearAllFiles: true,
        searching: false,
        query: '',
        tagFilter: const {},
        clearTagFiles: true,
        clearTypeFilter: true,
        selected: const {},
        selectionMode: false,
      );
    });
    if (!ref.mounted) return;
    state = next;
  }

  /// Refreshes current folder and folder tree (after mutations).
  ///
  /// The search and the type filter survive too, as the search box keeps its
  /// text. The tag filter survives and its list is re-fetched: re-tagging is
  /// itself a mutation, and dropping the filter here would throw the user back
  /// to the folder they happened to be standing in the moment they saved.
  Future<void> refresh() async {
    final ref = this.ref;
    final current = state.value;
    final folderId = current?.currentFolderId;
    final tagFilter = current?.tagFilter ?? const <int>{};
    state = const AsyncLoading<FileManagerState>();
    final next = await AsyncValue.guard(() async {
      final repo = ref.read(libraryRepositoryProvider);
      final folders = await repo.listFolders();
      final files = await repo.listFiles(folderId: folderId);
      final flat = flattenFolders(folders);
      // Folder may have disappeared (deleted) — back to root.
      final stillExists = folderId == null || flat.any((f) => f.id == folderId);
      return FileManagerState(
        allFolders: flat,
        currentFolderId: stillExists ? folderId : null,
        files: stillExists ? files : await repo.listFiles(folderId: null),
        sort: current?.sort ?? FileSort.dateDesc,
        query: current?.query ?? '',
        typeFilter: current?.typeFilter,
        // A search looks through every folder, so its source is re-read too.
        allFiles: (current?.query.trim().isEmpty ?? true)
            ? null
            : await repo.listAllFiles(),
        tagFilter: tagFilter,
        tagFiles: tagFilter.isEmpty
            ? null
            : await repo.listFilesByTags(tagFilter.toList()),
      );
    });
    if (!ref.mounted) return;
    // What was typed or picked while this was loading wins over the snapshot.
    final latest = state.value;
    state = latest == null
        ? next
        : next.whenData(
            (read) => read.copyWith(
              query: latest.query,
              typeFilter: latest.typeFilter,
              clearTypeFilter: latest.typeFilter == null,
              sort: latest.sort,
              allFiles: read.allFiles ?? latest.allFiles,
              searching: latest.searching && read.allFiles == null,
            ),
          );
  }

  /// The build a [listAllFiles] fetch is in flight for — guards against
  /// two quick queries (typed faster than the first fetch resolves) both
  /// seeing `allFiles == null` and firing a redundant parallel fetch. A fetch
  /// of an earlier build is dropped when it lands, so it holds up nothing.
  Ref? _fetchingAllFiles;

  /// Sets query. First non-empty query lazily fetches all library files
  /// (cache [FileManagerState.allFiles]) — search is global (all folders),
  /// not just current.
  Future<void> setQuery(String q) async {
    final ref = this.ref;
    var current = state.value;
    if (current == null) return;
    final needsFetch =
        q.trim().isNotEmpty &&
        current.allFiles == null &&
        !identical(_fetchingAllFiles, ref);
    state = AsyncValue.data(
      current.copyWith(query: q, searching: needsFetch || current.searching),
    );
    if (!needsFetch) return;
    _fetchingAllFiles = ref;
    try {
      final all = await ref.read(libraryRepositoryProvider).listAllFiles();
      if (!ref.mounted) return;
      current = state.value;
      if (current == null) return;
      // A refresh may have read a newer list while this one was on its way.
      state = AsyncValue.data(
        current.copyWith(
          allFiles: current.allFiles ?? all,
          searching: false,
          fetchFailed: false,
        ),
      );
    } on Object {
      if (!ref.mounted) return;
      current = state.value;
      if (current != null) {
        state = AsyncValue.data(
          current.copyWith(
            searching: false,
            // Not over a list a refresh read while this one was failing.
            fetchFailed: current.allFiles == null,
          ),
        );
      }
    } finally {
      if (identical(_fetchingAllFiles, ref)) _fetchingAllFiles = null;
    }
  }

  /// Filters the listing by [tagIds] (AND). Empty set clears the filter and
  /// returns to the folder listing already in [FileManagerState.files].
  ///
  /// The result is fetched per selection rather than filtered client-side: the
  /// server owns the AND semantics and the library-wide scope, and the folder
  /// listing we hold locally is only a slice of the library.
  Future<void> setTagFilter(Set<int> tagIds) async {
    final ref = this.ref;
    final current = state.value;
    if (current == null) return;
    if (tagIds.isEmpty) {
      state = AsyncValue.data(
        current.copyWith(
          tagFilter: const {},
          clearTagFiles: true,
          searching: false,
          fetchFailed: false,
        ),
      );
      return;
    }
    state = AsyncValue.data(
      current.copyWith(
        tagFilter: tagIds,
        clearTagFiles: true,
        searching: true,
        fetchFailed: false,
      ),
    );
    try {
      final files = await ref
          .read(libraryRepositoryProvider)
          .listFilesByTags(tagIds.toList());
      if (!ref.mounted) return;
      final now = state.value;
      // A selection changed while this was in flight — the newer call owns the
      // state, so drop this answer instead of showing the previous filter's
      // files under the current chips.
      if (now == null || !_sameTags(now.tagFilter, tagIds)) return;
      state = AsyncValue.data(
        now.copyWith(tagFiles: files, searching: false, fetchFailed: false),
      );
    } on Object {
      if (!ref.mounted) return;
      final now = state.value;
      if (now == null || !_sameTags(now.tagFilter, tagIds)) return;
      state = AsyncValue.data(
        now.copyWith(searching: false, fetchFailed: true),
      );
    }
  }

  static bool _sameTags(Set<int> a, Set<int> b) =>
      a.length == b.length && a.containsAll(b);

  void setType(String? type) => _update(
    (s) => s.copyWith(typeFilter: type, clearTypeFilter: type == null),
  );

  void setSort(FileSort sort) => _update((s) => s.copyWith(sort: sort));

  void toggleSelect(int fileId) => _update((s) {
    final next = {...s.selected};
    next.contains(fileId) ? next.remove(fileId) : next.add(fileId);
    return s.copyWith(selected: next, selectionMode: next.isNotEmpty);
  });

  /// A group's tick: every version in this folder, or none when all are ticked.
  void toggleGroup(LibraryRow row) => _update((s) {
    final here = [
      for (final f in row.members)
        if (!f.variantElsewhere) f.id,
    ];
    final next = {...s.selected};
    here.every(next.contains) ? next.removeAll(here) : next.addAll(here);
    return s.copyWith(selected: next, selectionMode: next.isNotEmpty);
  });

  void deselect(Iterable<int> ids) => _update((s) {
    final next = {...s.selected}..removeAll(ids);
    return s.copyWith(selected: next, selectionMode: next.isNotEmpty);
  });

  void clearSelection() =>
      _update((s) => s.copyWith(selected: const {}, selectionMode: false));

  void _update(FileManagerState Function(FileManagerState) fn) {
    final current = state.value;
    if (current == null) return;
    state = AsyncValue.data(fn(current));
  }
}

/// Library stats (header). Separate provider — refreshed independently.
final libraryStatsProvider = FutureProvider.autoDispose<LibraryStats>(
  (ref) => ref.watch(libraryRepositoryProvider).stats(),
);

/// Tag catalog. `null` (as a loaded value) means the server has no tag routes
/// at all, see `LibraryRepository.listTags`; whether to show the tag UI is
/// [libraryTagsSupportedProvider]'s question.
final libraryTagsProvider = FutureProvider.autoDispose<List<LibraryTag>?>(
  (ref) => ref.watch(libraryRepositoryProvider).listTags(),
);

/// Whether tag controls should be offered at all: shown while unknown, taken
/// away by a 404 or a 403 at most once per session — the latch outlives the
/// catalog, which is disposed with every screen.
final libraryTagsSupportedProvider = capabilityGate(
  (ref) => ref.watch(libraryRepositoryProvider).tagsCapability,
);

/// Whether library files have photos, a link and notes here (#3077). The
/// listing's `photo_count` outranks the version.
final libraryFileExtrasProvider = capabilityGate(
  (ref) => ref.watch(libraryRepositoryProvider).fileExtrasCapability,
);

/// The fields of one library file the listing leaves out (#3077).
final libraryFileDetailProvider = FutureProvider.autoDispose
    .family<LibraryFileDetail, int>(
      (ref, fileId) => ref.watch(libraryRepositoryProvider).fileDetail(fileId),
    );

/// List of files in trash.
final libraryTrashProvider = FutureProvider.autoDispose<List<TrashFile>>(
  (ref) => ref.watch(libraryRepositoryProvider).listTrash(),
);
