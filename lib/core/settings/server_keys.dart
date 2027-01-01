import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import 'server_profile.dart';

/// Whose certificates and login-gateway credential: those of one address of a
/// server, [local] its home one. Without a [serverId] it is the draft, what is
/// imported before there is a server; the next one signed in to takes it over.
typedef TlsSlot = ({String? serverId, bool local});

const TlsSlot draftTlsSlot = (serverId: null, local: false);

/// The stored name of a value that belongs to one server, in the preferences and
/// in the secure storage alike. The only place such a name is built.
///
/// The server an install had before servers had ids keeps the bare names, so the
/// update rewrites no secret. Every other server's are `<key>@<id>`.
class ServerKeys {
  const ServerKeys(this.serverId, {required this.owner});

  /// Needs no migration to have run: whichever isolate is first after an update
  /// reads the same names as the one that writes [ownerKey] down.
  factory ServerKeys.of(SharedPreferences prefs, String? serverId) =>
      ServerKeys(
        serverId,
        owner: prefs.getString(ownerKey) ?? ownerBeforeIds(prefs),
      );

  /// Which server owns the bare names; empty for an install that began with ids.
  /// Written once, before the first profile that carries an id, and never again.
  static const ownerKey = 'unscoped_server_id';
  static const profileKey = 'server_profile';

  /// The address signed out of, as written before ids existed.
  static const signedOutUrlKey = 'signed_out_server_url';

  /// Null before the first server was ever saved: the names are bare then.
  final String? serverId;
  final String? owner;

  /// [owner] is empty where nobody has the bare names, and so may be the id a
  /// caller without a server passes.
  bool get bare =>
      serverId == null || (serverId!.isNotEmpty && serverId == owner);

  String call(String key) => bare ? key : '$key@$serverId';

  /// Whether [stored] is a name this server's [call] made.
  bool owns(String stored) =>
      bare ? !stored.contains('@') : stored.endsWith('@$serverId');

  /// A corrupted entry reads as no profile: the user goes through setup again
  /// instead of the app crashing.
  static ServerProfile? savedProfile(
    SharedPreferences prefs, [
    String key = profileKey,
  ]) {
    final raw = prefs.getString(key);
    if (raw == null) return null;
    try {
      return ServerProfile.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } on Object {
      return null;
    }
  }

  /// The id of the server saved, or signed out of, by a version without ids.
  static String? ownerBeforeIds(SharedPreferences prefs) {
    final profile = savedProfile(prefs);
    if (profile != null) {
      return profile.assignedId == null ? profile.id : null;
    }
    final url = prefs.getString(signedOutUrlKey);
    return url == null ? null : serverTag(url);
  }
}
