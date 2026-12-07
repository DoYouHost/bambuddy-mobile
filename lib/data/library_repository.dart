import 'package:app_util/app_util.dart';
import 'package:dio/dio.dart';

import '../core/api/api_exceptions.dart';
import '../core/api/dio_json.dart';
import '../core/api/endpoints.dart';
import '../core/api/observed_capability.dart';
import '../core/api/server_version.dart';
import '../core/api/server_version_service.dart';
import '../core/models/library_file.dart';
import '../core/models/library_file_detail.dart';
import '../core/models/library_folder.dart';
import '../core/models/library_stats.dart';
import '../core/models/library_tag.dart';
import '../core/models/plate_list.dart';
import '../core/models/trash_file.dart';
import '../core/models/variant_group.dart';
import 'streamed_download.dart';

/// REST data source for file manager / library.
///
/// Auth adds [AuthInterceptor] to the shared Dio (thumbnails go separately via
/// `?token=` — see `LibraryThumbnail`). Each method maps [DioException] to
/// [AppApiException].
/// What `POST /library/files/move` did ([LibraryRepository.moveFiles]).
typedef FileMoveOutcome = ({
  int moved,
  int skipped,
  String? skipCode,
  String? skipReason,
});

class LibraryRepository {
  LibraryRepository(this._dio, [this._serverVersion]);

  final Dio _dio;

  /// Fallback for whether variant groups exist here, used until a file listing
  /// has shown it. Optional because the read-only callers never ask, and a
  /// missing service reads the same as an unknown version: no variants, which
  /// every server generation is happy with.
  final ServerVersionService? _serverVersion;

  /// Whether this server groups library files into cross-model variant sets.
  ///
  /// The file listing outranks the version number: `variant_count` is a
  /// non-optional field on 1.2.6's `FileListResponse` and absent before it, so
  /// its presence answers outright what a version string can only suggest.
  /// Unknown → hidden, so the grouping actions stay away rather than 404ing on
  /// an older server.
  late final variantsCapability = ObservedCapability(
    ServerFeature.crossModelVariants,
    _serverVersion,
  );

  /// Whether files here carry photos, a link and notes (#3077). Observed on
  /// the listing like [variantsCapability]: `photo_count` is a defaulted field
  /// of the listing row from that commit on and absent before it.
  late final fileExtrasCapability = ObservedCapability(
    ServerFeature.libraryFileExtras,
    _serverVersion,
  );

  /// Whether a library file can be marked as clearing its own plate (#3576).
  /// Observed on the listing: `clears_plate` is a defaulted field of every file
  /// row from that commit on, and an older server drops it from an upload or an
  /// update without a word.
  late final clearsPlateCapability = ObservedCapability(
    ServerFeature.clearsPlate,
    _serverVersion,
  );

  /// Records whether a listing carried the 1.2.6 variant fields and the #3077
  /// extras. A listing with no rows at all is left unobserved — an empty
  /// library reveals nothing either way.
  void _observeVariantSupport(List<dynamic> rows) {
    final first = rows.whereType<Map<String, dynamic>>().firstOrNull;
    variantsCapability.observeKey(first, 'variant_count');
    fileExtrasCapability.observeKey(first, 'photo_count');
    clearsPlateCapability.observeKey(first, 'clears_plate');
  }

  /// Adds the group's versions from other folders and what the group is called
  /// (#3628). An older server ignores the parameter.
  static const _versions = {'with_variant_members': true};

  /// GET /library/files — files in folder [folderId] (null = root).
  /// Defensive parsing: unparseable entries are skipped.
  Future<List<LibraryFile>> listFiles({int? folderId}) async {
    final query = <String, dynamic>{
      'folder_id': folderId,
      'include_root': folderId == null,
      ..._versions,
    }..removeWhere((_, v) => v == null);
    final body = await guard(() async {
      final res = await _dio.get<List<dynamic>>(
        Endpoints.libraryFiles,
        queryParameters: query,
      );
      return res.data ?? const [];
    });
    _observeVariantSupport(body);
    return parseJsonList(body, LibraryFile.fromJson);
  }

  /// GET /library/files?include_root=false — ALL files from entire library (all folders)
  /// for global search. Defensive parsing.
  Future<List<LibraryFile>> listAllFiles() async {
    final body = await guard(() async {
      final res = await _dio.get<List<dynamic>>(
        Endpoints.libraryFiles,
        queryParameters: {'include_root': false, ..._versions},
      );
      return res.data ?? const [];
    });
    _observeVariantSupport(body);
    return parseJsonList(body, LibraryFile.fromJson);
  }

  /// GET /library/files?tag_ids=… — every file carrying ALL of [tagIds].
  ///
  /// A separate method rather than a parameter on [listFiles] because the
  /// server drops the folder scope entirely once `tag_ids` is present: tags are
  /// cross-cutting, so the answer is library-wide by design. Sending
  /// `folder_id` alongside would suggest otherwise. Dio serializes the list as
  /// repeated `tag_ids=` keys, which is what FastAPI's `Query` list expects.
  Future<List<LibraryFile>> listFilesByTags(List<int> tagIds) async {
    final body = await guard(() async {
      final res = await _dio.get<List<dynamic>>(
        Endpoints.libraryFiles,
        queryParameters: {'tag_ids': tagIds, ..._versions},
      );
      return res.data ?? const [];
    });
    _observeVariantSupport(body);
    return parseJsonList(body, LibraryFile.fromJson);
  }

  /// GET /library/folders — full folder tree (nested). We flatten navigation by
  /// [LibraryFolder.parentId], so return tree roots.
  Future<List<LibraryFolder>> listFolders() async {
    final body = await guard(() async {
      final res = await _dio.get<List<dynamic>>(Endpoints.libraryFolders);
      return res.data ?? const [];
    });
    return parseJsonList(body, LibraryFolder.fromJson);
  }

  /// GET /library/stats — library stats (best-effort; missing fields tolerated).
  Future<LibraryStats> stats() => guard(() async {
    final res = await _dio.get<Map<String, dynamic>>(Endpoints.libraryStats);
    return LibraryStats.fromJson(res.data ?? const {});
  });

  // --- Tags ---

  /// Whether the server has a tag catalog (the routes arrived in bambuddy
  /// 1.2.5) this session may read. Unversioned and shown while unknown: the
  /// controls would otherwise pop into the toolbar a moment late, and an older
  /// server takes them away once per session. Settled by [listTags].
  final tagsCapability = ObservedCapability.unversioned();

  /// GET /library/tags — the whole catalog, alphabetical, with file counts.
  ///
  /// Returns `null` when the server has no tag catalog at all (404), and
  /// [tagsCapability] records it. Any other failure is a real error and
  /// propagates, so a network blip shows as an error rather than silently
  /// removing the feature.
  ///
  /// `list_tags` (`routes/library_tags.py`) raises no 404 of its own, so a 404
  /// is the route.
  Future<List<LibraryTag>?> listTags() => tagsCapability.watching(
    () async {
      final res = await _dio.get<List<dynamic>>(Endpoints.libraryTags);
      return parseJsonList(res.data ?? const [], LibraryTag.fromJson);
    },
    absent: () => null,
    absentOn: const {404},
    observing: treat404AsAbsent,
  );

  /// POST /library/tags — create a tag. Names are unique case-insensitively;
  /// a duplicate answers 409, which reaches the caller as [ApiException] with
  /// `statusCode == 409`.
  Future<LibraryTag> createTag(String name) => guard(() async {
    return _dio.postObject(
      Endpoints.libraryTags,
      LibraryTag.fromJson,
      data: <String, dynamic>{'name': name},
    );
  });

  /// PATCH /library/tags/{id} — rename a tag (409 on duplicate name).
  Future<void> renameTag(int tagId, String name) => guard(
    () => _dio.patch<dynamic>(
      Endpoints.libraryTag(tagId),
      data: <String, dynamic>{'name': name},
    ),
  );

  /// DELETE /library/tags/{id} — drop the tag; tagged files keep everything
  /// else, they just lose this label.
  Future<void> deleteTag(int tagId) =>
      guard(() => _dio.delete<dynamic>(Endpoints.libraryTag(tagId)));

  /// POST /library/tags/bulk-assign — add / remove / replace [tagIds] across
  /// [fileIds]. See [TagAssignResult.filesUpdated] for partial application.
  Future<TagAssignResult> assignTags({
    required List<int> fileIds,
    required List<int> tagIds,
    required TagAssignAction action,
  }) => guard(() async {
    return _dio.postObject(
      Endpoints.libraryTagsBulkAssign,
      TagAssignResult.fromJson,
      data: <String, dynamic>{
        'file_ids': fileIds,
        'tag_ids': tagIds,
        'action': action.wire,
      },
    );
  });

  // --- Variant groups (server #671, 1.2.6+) ---
  //
  // Gate every entry point on [variantsCapability]: an older server
  // 404s these paths, which would surface as a generic failure.

  /// GET /library/variant-groups/by-file/{id} — the group [fileId] belongs to.
  ///
  /// Null rather than an exception when it belongs to none: the server says so
  /// with a 404, and "this file is not grouped" is the ordinary answer, not a
  /// failure. A 404 from an older server that has no such route reads the same
  /// and is equally harmless.
  Future<VariantGroup?> variantGroupForFile(int fileId) =>
      guardAbsent(() async {
        final res = await _dio.get<Map<String, dynamic>>(
          Endpoints.libraryVariantGroupByFile(fileId),
        );
        return VariantGroup.fromJson(res.data ?? const <String, dynamic>{});
      }, null);

  /// GET /library/files/{id}/plates — the plates of a multi-plate 3MF.
  ///
  /// The archive twin of this lives in `ArchiveRepository.plates`; both routes
  /// answer the same shape, so one model reads both. Best-effort for the same
  /// reasons — see there.
  Future<PlateList> plates(int fileId) async {
    final data = await guardOrNullAllowingForbidden(() async {
      final res = await _dio.get<Map<String, dynamic>>(
        Endpoints.libraryFilePlates(fileId),
      );
      return res.data;
    });
    return data == null ? PlateList.none : PlateList.fromJson(data);
  }

  /// POST /library/variant-groups — group [fileIds] as alternatives, in the
  /// order given (that order is the dispatch priority).
  ///
  /// Two files minimum. The server answers 409 when one already belongs to
  /// another group and 400 when the same file is listed twice, both of which
  /// travel as an [AppApiException] for the caller to show.
  Future<VariantGroup> createVariantGroup(List<int> fileIds, {String? name}) =>
      guard(() async {
        return _dio.postObject(
          Endpoints.libraryVariantGroups,
          VariantGroup.fromJson,
          data: <String, dynamic>{
            'members': [
              for (final id in fileIds)
                <String, dynamic>{'library_file_id': id},
            ],
            'name': ?name,
          },
        );
      });

  /// PATCH /library/variant-groups/{id} — rename and/or re-prioritise.
  ///
  /// [memberFileIds] must list *exactly* the group's current members; the
  /// server rejects a partial list rather than guessing where the omitted ones
  /// belong. Pass null to leave the order alone.
  Future<VariantGroup> updateVariantGroup(
    int groupId, {
    String? name,
    List<int>? memberFileIds,
  }) => guard(() async {
    return _dio.patchObject(
      Endpoints.libraryVariantGroup(groupId),
      VariantGroup.fromJson,
      data: <String, dynamic>{'name': ?name, 'member_file_ids': ?memberFileIds},
    );
  });

  /// POST /library/variant-groups/{id}/members — add [fileId] at the end.
  Future<VariantGroup> addVariantGroupMember(int groupId, int fileId) =>
      guard(() async {
        return _dio.postObject(
          Endpoints.libraryVariantGroupMembers(groupId),
          VariantGroup.fromJson,
          data: <String, dynamic>{'library_file_id': fileId},
        );
      });

  /// DELETE /library/variant-groups/{id}/members/{fileId}.
  ///
  /// Removing the second-to-last member dissolves the group entirely, so the
  /// caller must reload the listing rather than patching one row.
  Future<void> removeVariantGroupMember(int groupId, int fileId) => guard(
    () => _dio.delete<dynamic>(
      Endpoints.libraryVariantGroupMember(groupId, fileId),
    ),
  );

  /// DELETE /library/variant-groups/{id} — ungroup; the files stay put.
  Future<void> deleteVariantGroup(int groupId) =>
      guard(() => _dio.delete<dynamic>(Endpoints.libraryVariantGroup(groupId)));

  // --- Folders: CRUD ---

  /// POST /library/folders — create folder named [name] in [parentId] (null = root).
  Future<void> createFolder(String name, {int? parentId}) => guard(
    () => _dio.post<dynamic>(
      Endpoints.libraryFolders,
      data: <String, dynamic>{'name': name, 'parent_id': ?parentId},
    ),
  );

  /// PUT /library/folders/{id} — rename folder.
  Future<void> renameFolder(int folderId, String name) => guard(
    () => _dio.put<dynamic>(
      Endpoints.libraryFolder(folderId),
      data: <String, dynamic>{'name': name},
    ),
  );

  /// PUT /library/folders/{id} — move folder into [parentId] (null = root).
  /// The root is `0` on the wire; a null would leave the parent as it is.
  Future<void> moveFolder(int folderId, {int? parentId}) => guard(
    () => _dio.put<dynamic>(
      Endpoints.libraryFolder(folderId),
      data: <String, dynamic>{'parent_id': parentId ?? 0},
    ),
  );

  /// DELETE /library/folders/{id} — delete folder and contents.
  Future<void> deleteFolder(int folderId) =>
      guard(() => _dio.delete<dynamic>(Endpoints.libraryFolder(folderId)));

  // --- Files: edit / move / delete ---

  /// PUT /library/files/{id} — rename file.
  Future<void> renameFile(int fileId, String filename) => guard(
    () => _dio.put<dynamic>(
      Endpoints.libraryFile(fileId),
      data: <String, dynamic>{'filename': filename},
    ),
  );

  // --- Photos, link, notes (#3077) ---

  /// GET /library/files/{id} — the fields the listing leaves out.
  Future<LibraryFileDetail> fileDetail(int fileId) => guard(() async {
    final res = await _dio.get<Map<String, dynamic>>(
      Endpoints.libraryFile(fileId),
    );
    // A file row always carries it from #3576 on, so this answer settles the
    // gate as the listing would, for a screen opened before any listing.
    clearsPlateCapability.observeKey(res.data, 'clears_plate');
    return LibraryFileDetail.fromJson(res.data ?? const {});
  });

  /// PUT /library/files/{id} — [url] `""` clears the link. The 422 for a
  /// scheme other than http(s) keeps its sentence.
  Future<void> setFileLink(int fileId, String url) => guardKeepingDetail(
    () => _dio.put<dynamic>(
      Endpoints.libraryFile(fileId),
      data: <String, dynamic>{'external_url': url},
    ),
  );

  /// PUT /library/files/{id} — mark the file as clearing its own plate, or not
  /// (#3576). Switching it on takes `printers:clear_plate` and is refused with a
  /// 403 whose sentence is the only thing that says so, hence the detail kept.
  Future<void> setFileClearsPlate(int fileId, {required bool clearsPlate}) =>
      guardKeepingDetail(
        () => _dio.put<dynamic>(
          Endpoints.libraryFile(fileId),
          data: <String, dynamic>{'clears_plate': clearsPlate},
        ),
      );

  /// PUT /library/files/{id} — [notes] `""` clears them.
  Future<void> setFileNotes(int fileId, String notes) => guard(
    () => _dio.put<dynamic>(
      Endpoints.libraryFile(fileId),
      data: <String, dynamic>{'notes': notes},
    ),
  );

  /// POST /library/files/{id}/photos — attach a photo; [filename] carries the
  /// extension the server checks.
  Future<void> addFilePhoto(
    int fileId, {
    required String filePath,
    required String filename,
  }) => guardKeepingDetail(() async {
    await postFile<dynamic>(
      _dio,
      Endpoints.libraryFilePhotos(fileId),
      filePath: filePath,
      filename: filename,
    );
  });

  /// DELETE /library/files/{id}/photos/{filename}.
  Future<void> deleteFilePhoto(int fileId, String filename) => guard(
    () => _dio.delete<dynamic>(Endpoints.libraryFilePhoto(fileId, filename)),
  );

  /// POST /library/files/move — move files to folder [folderId] (null = root).
  ///
  /// A file the server will not move is skipped inside a 200, not refused:
  /// a name already taken in a mount, a source gone from disk, a file the user
  /// does not own. The first skip's `code` and English `reason` come back. A
  /// reply without `moved` (a server older than the counts) moved them all.
  Future<FileMoveOutcome> moveFiles(
    List<int> fileIds, {
    int? folderId,
  }) => guard(() async {
    final res = await _dio.post<dynamic>(
      Endpoints.libraryFilesMove,
      data: <String, dynamic>{'file_ids': fileIds, 'folder_id': folderId},
    );
    final body = res.data is Map<String, dynamic>
        ? res.data as Map<String, dynamic>
        : const <String, dynamic>{};
    final reasons = body['skipped_reasons'];
    final first = reasons is List && reasons.isNotEmpty && reasons.first is Map
        ? reasons.first as Map
        : const {};
    final skipped = toIntOrNull(body['skipped']) ?? 0;
    return (
      moved: toIntOrNull(body['moved']) ?? (skipped > 0 ? 0 : fileIds.length),
      skipped: skipped,
      skipCode: toStringOrNull(first['code']),
      skipReason: toStringOrNull(first['reason']),
    );
  });

  /// DELETE /library/files/{id} — move file to trash.
  Future<void> deleteFile(int fileId) =>
      guard(() => _dio.delete<dynamic>(Endpoints.libraryFile(fileId)));

  /// POST /library/bulk-delete — bulk move files and folders to trash.
  Future<void> bulkDelete({
    List<int> fileIds = const [],
    List<int> folderIds = const [],
  }) => guard(
    () => _dio.post<dynamic>(
      Endpoints.libraryBulkDelete,
      data: <String, dynamic>{'file_ids': fileIds, 'folder_ids': folderIds},
    ),
  );

  // --- Print / queue ---

  /// Whether a bulk add may name the printer or model it is for (server
  /// #3112). Never observed — see [ServerFeature.libraryQueueTarget].
  late final queueTargetCapability = ObservedCapability(
    ServerFeature.libraryQueueTarget,
    _serverVersion,
  );

  /// POST /library/files/add-to-queue — add files to queue, aimed at
  /// [printerId] or [targetModel] (at most one; only when
  /// [queueTargetCapability] says so).
  ///
  /// A batch that queued nothing throws, with the first file's reason as the
  /// detail. The server answers that 200 with the reasons in the body up to
  /// #3112 and a 400 carrying the same list from it, so both shapes are read.
  Future<AddToQueueOutcome> addToQueue(
    List<int> fileIds, {
    int? printerId,
    String? targetModel,
  }) async {
    final Object? body;
    try {
      final res = await _dio.post<dynamic>(
        Endpoints.libraryFilesAddToQueue,
        data: <String, dynamic>{
          'file_ids': fileIds,
          'printer_id': ?printerId,
          'target_model': ?targetModel,
        },
      );
      body = res.data;
    } on DioException catch (e) {
      final data = e.response?.data;
      final detail = data is Map ? data['detail'] : null;
      if (e.response?.statusCode != 400 || detail is! Map) {
        throw mapDioExceptionKeepingDetail(e);
      }
      // A 400 is never a success, whatever list it carries.
      final message = detail['message'];
      throw _nothingQueued(
        parseAddToQueueOutcome(detail).rejections.firstOrNull ??
            (message is String ? message : null),
      );
    }
    final outcome = parseAddToQueueOutcome(body);
    if (outcome.added == 0 && outcome.rejections.isNotEmpty) {
      throw _nothingQueued(outcome.rejections.first);
    }
    return outcome;
  }

  ApiException _nothingQueued(String? reason) => ApiException(
    AppErrorCode.badResponse,
    statusCode: 400,
    detail: reason,
    method: 'POST',
    path: Endpoints.libraryFilesAddToQueue,
  );

  // --- Upload ---

  /// POST /library/files — upload file to folder [folderId] (null = root).
  /// [onProgress] receives a fraction 0..1 (or null if size is unknown).
  Future<void> uploadFile({
    required String filePath,
    required String filename,
    int? folderId,
    bool clearsPlate = false,
    void Function(double? progress)? onProgress,
  }) async {
    final query = <String, dynamic>{
      'folder_id': ?folderId,
      'generate_stl_thumbnails': true,
      // Only when set: the query is read by the server's `Query(default=False)`
      // and an older one ignores it, so the caller offers the switch only where
      // the library says it is served.
      if (clearsPlate) 'clears_plate': true,
    };
    await guardKeepingDetail(() async {
      await postFile<dynamic>(
        _dio,
        Endpoints.libraryFiles,
        filePath: filePath,
        filename: filename,
        query: query,
        onProgress: onProgress,
      );
    });
  }

  // --- Trash ---

  /// GET /library/trash — files in trash.
  Future<List<TrashFile>> listTrash() async {
    final body = await guard(() async {
      final res = await _dio.get<Map<String, dynamic>>(Endpoints.libraryTrash);
      return res.data ?? const {};
    });
    return parseJsonList(body['items'], TrashFile.fromJson);
  }

  /// POST /library/trash/{id}/restore — restore file from trash.
  Future<void> restoreFromTrash(int fileId) =>
      guard(() => _dio.post<dynamic>(Endpoints.libraryTrashRestore(fileId)));

  /// DELETE /library/trash/{id} — permanently delete file from trash.
  Future<void> hardDelete(int fileId) =>
      guard(() => _dio.delete<dynamic>(Endpoints.libraryTrashItem(fileId)));

  /// DELETE /library/trash — empty trash (permanent).
  Future<void> emptyTrash() =>
      guard(() => _dio.delete<dynamic>(Endpoints.libraryTrash));
}

/// What a bulk add did: how many queue rows it created, and the server's reason
/// for each file it left out.
typedef AddToQueueOutcome = ({int added, List<String> rejections});

/// Reads an `AddToQueueResponse` (`added[]`, `errors[{error}]`). Anything
/// unreadable counts as nothing added and nothing refused — the server said
/// yes, so the caller reports success rather than invent a failure.
AddToQueueOutcome parseAddToQueueOutcome(Object? body) {
  final map = body is Map ? body : const {};
  final added = map['added'];
  final errors = map['errors'];
  return (
    added: added is List ? added.length : 0,
    rejections: [
      if (errors is List)
        for (final e in errors)
          if (e is Map && e['error'] is String) e['error'] as String,
    ],
  );
}
