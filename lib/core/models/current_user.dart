import 'package:app_util/app_util.dart';

import '../ams/filament_scope.dart';
import 'json_utils.dart';

/// One group the signed-in user belongs to (`GroupBrief` server-side:
/// `backend/app/schemas/auth.py::GroupBrief` — only `id` and `name` are sent,
/// the group's own permission list is not).
class UserGroup {
  const UserGroup({required this.id, required this.name});

  factory UserGroup.fromJson(Map<String, dynamic> json) => UserGroup(
    id: toInt(json['id']),
    name: toStringOrNull(json['name']) ?? '',
  );

  final int id;
  final String name;
}

/// The signed-in identity, as `UserResponse`
/// (`backend/app/schemas/auth.py::UserResponse`). Comes from two places that
/// send the identical shape: the `user` object inside `POST /auth/login`'s
/// answer, and `GET /auth/me` when a session is restored.
class CurrentUser {
  const CurrentUser({
    required this.id,
    required this.username,
    required this.isAdmin,
    this.email,
    this.role = 'user',
    this.isActive = true,
    this.authSource = 'local',
    this.groups = const [],
    this.permissions = const {},
    this.permissionsKnown = true,
    this.filamentPolicies,
    this.createdAt,
  });

  factory CurrentUser.fromJson(Map<String, dynamic> json) => CurrentUser(
    id: toInt(json['id']),
    username: toStringOrNull(json['username']) ?? '',
    email: toStringOrNull(json['email']),
    role: toStringOrNull(json['role']) ?? 'user',
    isActive: json['is_active'] != false,
    isAdmin: json['is_admin'] == true,
    authSource: toStringOrNull(json['auth_source']) ?? 'local',
    groups: parseJsonList(json['groups'], UserGroup.fromJson),
    permissions: toStringList(json['permissions']).toSet(),
    // Key presence, not "has entries": the server declares `permissions:
    // list[str] = []` and computes it as the union over the user's groups
    // (`backend/app/models/user.py::get_permissions`), so an empty list is
    // a real answer — a member of a group that grants nothing. Treating
    // that as "unknown" would show them every screen and let the server
    // answer 403. Only a response that omits the field entirely (or sends
    // something that isn't a list) leaves us without an answer.
    permissionsKnown: json['permissions'] is List,
    filamentPolicies: FilamentPolicy.listFrom(json['filament_policies']),
    createdAt: dateTimeFromJson(json['created_at']),
  );

  final int id;
  final String username;
  final String? email;

  /// Kept for backward compatibility server-side and here — [isAdmin] is the
  /// computed truth (role *or* group membership), `role` is the legacy label.
  final String role;

  final bool isActive;

  /// Admins bypass every permission check server-side
  /// (`backend/app/models/user.py::has_permission`), which is why [can]
  /// short-circuits on it rather than looking for the permission in
  /// [permissions].
  final bool isAdmin;

  /// `local` or `ldap`.
  final String authSource;

  final List<UserGroup> groups;

  /// The union of the permissions granted by the user's groups. Meaningful
  /// only when [permissionsKnown]; empty and unknown are different answers.
  final Set<String> permissions;

  /// Whether the server actually told us the permission set. False for a
  /// response without the field — an older server, or a shape we don't
  /// recognise — and then [can] answers yes to everything, leaving the server
  /// as the sole enforcer exactly as it is today.
  final bool permissionsKnown;

  /// The rules of the user's filament-limited groups (#3522); null is "every
  /// filament". An API key answers with its owner's.
  final List<FilamentPolicy>? filamentPolicies;

  final DateTime? createdAt;

  /// Whether this user may do [permission] — mirroring `User.has_permission`
  /// (`backend/app/models/user.py::has_permission`): admin passes everything,
  /// otherwise the permission has to be in the set. The server matches the
  /// string exactly, with no wildcard form, so neither do we.
  ///
  /// Careful with a session authenticated by an API key — what [permissions]
  /// holds there depends on the server generation. A server up to 1.2.5.2
  /// describes a key as an admin holding every permission, so this says yes to
  /// everything; 1.2.5.3+ reports what the key can genuinely exercise
  /// (`backend/app/api/routes/auth.py::_api_key_to_user_response`). Neither is
  /// a substitute for the gate: the routes refuse a key every administrative
  /// permission outright, whatever it was told. Anything gating on
  /// users/groups/api-keys must go through `identifiedPermissionProvider`,
  /// which accounts for that.
  bool can(String permission) =>
      isAdmin || !permissionsKnown || permissions.contains(permission);
}

/// The permission strings this app gates on. The full list lives in
/// `backend/app/core/permissions.py` (`class Permission`); only the ones a
/// screen here needs are mirrored, so the two don't have to be kept in step
/// wholesale.
abstract final class Permissions {
  /// The personal view of the billing screens: own balance and ledger. No API key
  /// can hold it (`core/auth.py::_APIKEY_SCOPE_BY_PERMISSION` lists none).
  static const costCentersReadOwn = 'cost_centers:read_own';

  /// Every center and every user's ledger.
  static const costCentersReadAll = 'cost_centers:read_all';

  /// Every write on a center or a ledger row except creating a center.
  static const costCentersModify = 'cost_centers:modify';
  static const costCentersCreate = 'cost_centers:create';

  /// `backend/app/core/permissions.py::Permission`
  static const usersRead = 'users:read';

  /// `backend/app/core/permissions.py::Permission`
  static const groupsRead = 'groups:read';

  /// `backend/app/core/permissions.py::Permission`
  static const apiKeysRead = 'api_keys:read';

  /// Managing keys needs no admin role on top, unlike users and groups — these
  /// permissions are the whole gate (`routes/api_keys.py::create_api_key`).
  static const apiKeysCreate = 'api_keys:create';
  static const apiKeysUpdate = 'api_keys:update';
  static const apiKeysDelete = 'api_keys:delete';

  /// Slicer pipelines, split three ways server-side because authoring a recipe
  /// and spending filament on it are different kinds of trust
  /// (`permissions.py::Permission`). Read opens the screens, write covers
  /// create/edit/delete, run dispatches prints.
  ///
  /// **An API-key session holds read and run, never write** (server 1.2.5.3+):
  /// `PIPELINES_WRITE` is outside the key scope allowlist in `core/auth.py`,
  /// and that gate is allowlist-only, so it is a 403 on every version. Up to
  /// 1.2.5.2 `/auth/me` claimed otherwise. Gate on
  /// `canRunPipelinesProvider` / `canWritePipelinesProvider`, not on
  /// [CurrentUser.can] alone.
  static const pipelinesRead = 'pipelines:read';
  static const pipelinesWrite = 'pipelines:write';
  static const pipelinesRun = 'pipelines:run';

  /// The server's sidebar links, read-only here. An API key holds it as
  /// `can_read_status`; creating, editing and deleting a link is outside the key
  /// scope allowlist (`core/auth.py`).
  static const externalLinksRead = 'external_links:read';

  /// Editing a printer, which is what every Printer Locations write asks for
  /// (`routes/printer_locations.py`). **An API-key session never holds it**: it
  /// is outside the key scope allowlist, so the screen is read-only for a key
  /// whatever `/auth/me` says.
  static const printersUpdate = 'printers:update';

  /// Saving, renaming and deleting a label template, among the rest of the
  /// inventory writes. `backend/app/core/permissions.py::Permission`
  static const inventoryUpdate = 'inventory:update';
  static const projectsUpdate = 'projects:update';

  /// Reading the spools. An API key holds it with `can_read_status`.
  static const inventoryRead = 'inventory:read';

  /// Driving a printer: pause, stop, smart plugs. The bulk queue edit greys its
  /// "power off when done" row without it, as the web does — the route itself
  /// does not ask (`print_queue.py::bulk_update_queue_items`), so this is a
  /// courtesy to the user, not the server's rule.
  static const printersControl = 'printers:control';

  /// Switching `clears_plate` on for a job, a file or an upload (#3576), the one
  /// permission that also confirms a cleared plate. Switching it off, and an
  /// edit that sends the value a row already has, ask for nothing. An API key's
  /// `can_control_printer` scope covers it.
  static const printersClearPlate = 'printers:clear_plate';

  /// Watching any print's camera. An API key holds it with `can_read_status`.
  static const cameraView = 'camera:view';

  /// Watching the camera only while the printer runs a queue job of one's own
  /// (#3854). No API key can hold it, and no older server knows it.
  static const cameraViewOwn = 'camera:view_own';

  /// Writing the server's shared configuration (`PUT /settings/`). Reading it
  /// needs `settings:read`, which every session already has — it rides on an
  /// API key's `can_read_status` scope — so only the write is ever gated.
  ///
  /// **An API-key session never holds this**, on any server version: it is
  /// outside the key scope allowlist and named on the explicit denylist
  /// (`core/auth.py`), because rewriting settings reaches the stored SMTP,
  /// LDAP and MQTT credentials.
  static const settingsUpdate = 'settings:update';

  /// What the batch routes ask for: create to group items or queue an
  /// order's owed runs, delete-all to cancel one (even the caller's own),
  /// update-own to edit, reopen or ungroup one — and update-all on top for
  /// any of those on a batch someone else created. An API key's `can_queue`
  /// covers them all.
  static const queueCreate = 'queue:create';
  static const queueDeleteAll = 'queue:delete_all';
  static const queueDeleteOwn = 'queue:delete_own';
  static const queueUpdateOwn = 'queue:update_own';
  static const queueUpdateAll = 'queue:update_all';

  /// Without it (or [queueUpdateAll]) every job the user queues waits until a
  /// reviewer starts it, and they may start none themselves (#1620,
  /// `core/auth.py::queue_review_required_for`). An API key's `can_queue`
  /// covers it only when the key's owner holds it.
  static const queueStartUnreviewed = 'queue:start_unreviewed';

  /// What a library folder's rename and delete asked for before the server
  /// answered per folder (#3201) — the fallback for an older one.
  static const libraryUpdateAll = 'library:update_all';
  static const libraryDeleteAll = 'library:delete_all';
  static const libraryDeleteOwn = 'library:delete_own';

  /// Importing a Manyfold file into the library (#1471); an API key's
  /// `can_manage_library` covers it. Browsing (`manyfold:view`) is not mirrored:
  /// the status route's 403 answers it.
  static const manyfoldImport = 'manyfold:import';

  /// Recording an outcome verdict (`PATCH /archives/{id}`): update-own on the
  /// caller's own prints, update-all on anyone's. An API key's
  /// `can_manage_archives` covers both.
  static const archivesUpdateOwn = 'archives:update_own';
  static const archivesUpdateAll = 'archives:update_all';

  /// Deleting anyone's archive. With [archivesUpdateAll] it is what merging
  /// duplicate archives takes (`archives.py::merge_archives`).
  static const archivesDeleteAll = 'archives:delete_all';

  /// Cleaning up the maintenance log and deleting one of its entries; reading
  /// and exporting it need no more than the key's `can_read_status`. An API key's
  /// `can_manage_maintenance` is what maps to it.
  static const maintenanceDelete = 'maintenance:delete';

  /// Queueing an archive again — reprint and add to queue alike — on top of
  /// [queueCreate]: reprint-all for any print, reprint-own for the caller's own
  /// and never an ownerless one. An API key's `can_queue` lets it hold either,
  /// as far as its owner does (`core/auth.py::apikey_effective_permissions`).
  static const archivesReprintOwn = 'archives:reprint_own';
  static const archivesReprintAll = 'archives:reprint_all';
}
