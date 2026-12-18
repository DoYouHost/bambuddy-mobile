import 'package:app_util/app_util.dart';
import 'package:dio/dio.dart';

import '../core/api/api_exceptions.dart';
import '../core/api/dio_json.dart';
import '../core/api/endpoints.dart';
import '../core/api/observed_capability.dart';
import '../core/api/server_version.dart';
import '../core/api/server_version_service.dart';
import '../core/models/group_summary.dart';
import '../core/models/group_write.dart';
import '../core/models/permission_catalog.dart';

/// REST data source for groups — a group is a named permission set, and the
/// membership in it is what a household account's rights are made of.
///
/// Reading is gated on `groups:read`; changing who is in a group is admin-only
/// on top of `groups:update`
/// (`backend/app/api/routes/groups.py::delete_group`).
class GroupsRepository {
  GroupsRepository(this._dio, [this._serverVersion]);

  final Dio _dio;
  final ServerVersionService? _serverVersion;

  /// Whether a group can be limited to some filaments (#3522). Every group row
  /// has `restrict_filaments` from the feature on, and an older server drops
  /// the keys from a write without a word, so unknown → hidden.
  late final filamentRulesCapability = ObservedCapability(
    ServerFeature.groupFilamentRules,
    _serverVersion,
  );

  /// GET /groups/ — every group, by name (`groups.py::list_permissions`).
  Future<List<GroupSummary>> list() => guard(() async {
    final res = await _dio.get<List<dynamic>>(Endpoints.groups);
    final rows = res.data ?? const [];
    filamentRulesCapability.observeKey(rows.firstOrNull, 'restrict_filaments');
    return parseJsonList(rows, GroupSummary.fromJson);
  });

  /// GET /groups/{id} — the group with its member list.
  Future<GroupDetail> get(int groupId) => guard(() async {
    return _dio.getObject(Endpoints.groupById(groupId), GroupDetail.fromJson);
  });

  /// GET /groups/permissions — the catalog the permission editor is built
  /// from.
  Future<PermissionCatalog> permissions() => guard(() async {
    return _dio.getObject(
      Endpoints.groupPermissions,
      PermissionCatalog.fromJson,
    );
  });

  /// POST /groups/ — the group as the server stored it.
  Future<GroupSummary> create(GroupCreateInput body) {
    return guardKeepingDetail(() async {
      return _dio.postObject(
        Endpoints.groups,
        GroupSummary.fromJson,
        data: body.toJson(),
      );
    });
  }

  /// PATCH /groups/{id}. Refused for a system group's name or permission set
  /// (`groups.py::update_group`, `:200`) — the form disables both rather than
  /// try.
  Future<GroupSummary> update(int groupId, GroupUpdateInput body) {
    return guardKeepingDetail(() async {
      return _dio.patchObject(
        Endpoints.groupById(groupId),
        GroupSummary.fromJson,
        data: body.toJson(),
      );
    });
  }

  /// DELETE /groups/{id} — system groups are refused
  /// (`groups.py::delete_group`). Members are not deleted with it; they only
  /// lose what it granted.
  Future<void> delete(int groupId) {
    return guardKeepingDetail(() async {
      await _dio.delete<void>(Endpoints.groupById(groupId));
    });
  }

  /// POST /groups/{id}/users/{userId} — 400 "User is already in this group"
  /// when it is a repeat, which the caller shows rather than pre-empts.
  Future<void> addMember(int groupId, int userId) {
    return guardKeepingDetail(() async {
      await _dio.post<void>(Endpoints.groupMember(groupId, userId));
    });
  }

  /// DELETE /groups/{id}/users/{userId}.
  Future<void> removeMember(int groupId, int userId) {
    return guardKeepingDetail(() async {
      await _dio.delete<void>(Endpoints.groupMember(groupId, userId));
    });
  }
}
