import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import 'package:shared_preferences/shared_preferences.dart';

import '../diagnostics/auth_probe.dart';
import '../settings/server_keys.dart';
import '../settings/server_profile.dart';

/// The secrets of every server. It reads none itself: whoever needs one says whose,
/// so a client of the server just left cannot pick up the next one's.
abstract interface class CredentialsVault {
  CredentialsStore forServer(String serverId);
}

/// [CredentialsVault] in the Android Keystore.
class SecureCredentialsVault implements CredentialsVault {
  const SecureCredentialsVault(this._prefs, [this._storage]);

  /// Says which server's entries have the bare names ([ServerKeys]).
  final SharedPreferences Function() _prefs;
  final FlutterSecureStorage? _storage;

  @override
  CredentialsStore forServer(String serverId) => SecureCredentialsStore(
    _storage,
    (key) => ServerKeys.of(_prefs(), serverId)(key),
  );
}

/// One server's secrets. Abstraction so pure-Dart core (AuthService, interceptor)
/// is testable with mock without plugin.
abstract class CredentialsStore {
  Future<String?> readJwt();
  Future<void> writeJwt(String token);

  Future<String?> readApiKey();
  Future<void> writeApiKey(String key);

  /// Username+password stored ONLY on opt-in "remember me" —
  /// enable silent re-login after JWT expiry (24 h, no refresh token).
  Future<({String username, String password})?> readRememberedLogin();
  Future<void> writeRememberedLogin(String username, String password);

  /// Forgets the remembered login while keeping the rest of the profile's
  /// secrets — used when the server has definitively rejected them, so silent
  /// re-login stops replaying a password that can no longer work.
  Future<void> clearRememberedLogin();

  /// This server's only.
  Future<void> clearAll();

  /// Drops what a sign-in of [mode] does not use: an earlier one of another mode
  /// may have left it.
  Future<void> keepOnly(AuthMode mode);
}

/// Implementation using Android Keystore via flutter_secure_storage.
///
/// **Reads never delete and never throw.** The plugin's own answer to a failed
/// decrypt is to wipe the entry and carry on (`resetOnError`, true by default
/// since version 10), which turns a Keystore that is briefly unavailable — after
/// a reboot, on an OEM build having a bad day — into a session the user can
/// never get back. Here the data stays where it is and the read answers `null`,
/// the same as a key that was never written: the app asks for a sign-in, and if
/// the Keystore comes back the credential is still there to be read.
///
/// Writes are left to throw. A silently dropped write would leave someone
/// believing they are signed in while nothing was stored.
class SecureCredentialsStore implements CredentialsStore {
  SecureCredentialsStore([FlutterSecureStorage? storage, this._nameOf = _bare])
    : _storage =
          storage ??
          const FlutterSecureStorage(
            aOptions: AndroidOptions(
              resetOnError: false,
              // Every install that predates plugin version 10 re-encrypts its
              // entries on the first read after the update, and a process
              // killed in the middle of that leaves one half-written. With
              // `resetOnError` off nothing clears it afterwards either, so the
              // credential would be unreadable for good; the backup costs one
              // extra write, once.
              migrateWithBackup: true,
            ),
          );

  static const _jwtKey = 'jwt';
  static const _apiKeyKey = 'api_key';
  static const _usernameKey = 'username';
  static const _passwordKey = 'password';

  final FlutterSecureStorage _storage;

  /// The stored name of a key. Never logged: the id in it is a digest of an
  /// address, and a home network's are quickly guessed.
  final String Function(String key) _nameOf;

  static String _bare(String key) => key;

  Future<void> _write(String key, String value) =>
      _storage.write(key: _nameOf(key), value: value);

  /// A read that cannot be decrypted is reported as absent, not as an error:
  /// every caller already handles "no credential", and none handles a throw.
  ///
  /// Retried once, because the failure this exists for is usually a Keystore
  /// that is not ready rather than a key that is gone — it happens seconds
  /// after a reboot, and by the second attempt it is over. Once, not a loop:
  /// a key that is really gone must not cost a retry budget on every read.
  Future<String?> _read(String key) async {
    final name = _nameOf(key);
    try {
      return await _storage.read(key: name);
    } on Object {
      await Future<void>.delayed(const Duration(milliseconds: 300));
    }
    try {
      return await _storage.read(key: name);
    } on Object catch (error) {
      AuthProbe.credentialUnreadable(key, error);
      return null;
    }
  }

  /// Deleting is best-effort for the same reason reading is: the caller is
  /// usually in the middle of telling the user to sign in again, and a throw
  /// from here would take that message with it.
  Future<void> _delete(String key) async {
    try {
      await _storage.delete(key: _nameOf(key));
    } on Object catch (error) {
      AuthProbe.credentialUnreadable(key, error);
    }
  }

  @override
  Future<String?> readJwt() => _read(_jwtKey);

  @override
  Future<void> writeJwt(String token) => _write(_jwtKey, token);

  @override
  Future<String?> readApiKey() => _read(_apiKeyKey);

  @override
  Future<void> writeApiKey(String key) => _write(_apiKeyKey, key);

  @override
  Future<({String username, String password})?> readRememberedLogin() async {
    final username = await _read(_usernameKey);
    // No second read when the first came up empty: on a failing Keystore that
    // is another wait and another warning in the log for an answer already
    // known.
    if (username == null) return null;
    final password = await _read(_passwordKey);
    if (password == null) return null;
    return (username: username, password: password);
  }

  @override
  Future<void> writeRememberedLogin(String username, String password) async {
    await _write(_usernameKey, username);
    await _write(_passwordKey, password);
  }

  @override
  Future<void> clearRememberedLogin() async {
    await _delete(_usernameKey);
    await _delete(_passwordKey);
  }

  /// Best-effort, like [_delete] and for the same reason: the caller is signing
  /// out, and it has already cleared the profile by the time it gets here. A
  /// throw would leave the app holding a profile it has forgotten how to reach
  /// — gone from disk, still on screen — so a Keystore that cannot delete is
  /// reported and the sign-out finishes.
  @override
  Future<void> clearAll() async {
    // Key by key: the other servers' entries are in the same storage, and the one
    // that cannot be decrypted must not keep the other three on disk.
    for (final key in const [_jwtKey, _apiKeyKey, _usernameKey, _passwordKey]) {
      await _delete(key);
    }
  }

  @override
  Future<void> keepOnly(AuthMode mode) async {
    switch (mode) {
      case AuthMode.none:
        await clearAll();
      case AuthMode.jwt:
        await _delete(_apiKeyKey);
      case AuthMode.apiKey:
        await _delete(_jwtKey);
        await clearRememberedLogin();
    }
  }
}

/// Secrets that live as long as the object: tests, and the guided tour's demo,
/// which must never reach the phone's real secure storage. Holds one server's,
/// whichever is asked for.
class InMemoryCredentialsStore implements CredentialsStore, CredentialsVault {
  @override
  CredentialsStore forServer(String serverId) => this;

  String? jwt;
  String? apiKey;
  String? username;
  String? password;

  @override
  Future<String?> readJwt() async => jwt;

  @override
  Future<void> writeJwt(String token) async => jwt = token;

  @override
  Future<String?> readApiKey() async => apiKey;

  @override
  Future<void> writeApiKey(String key) async => apiKey = key;

  @override
  Future<({String username, String password})?> readRememberedLogin() async {
    final u = username;
    final p = password;
    if (u == null || p == null) return null;
    return (username: u, password: p);
  }

  @override
  Future<void> writeRememberedLogin(String username, String password) async {
    this.username = username;
    this.password = password;
  }

  @override
  Future<void> clearRememberedLogin() async {
    username = null;
    password = null;
  }

  @override
  Future<void> keepOnly(AuthMode mode) async {
    switch (mode) {
      case AuthMode.none:
        await clearAll();
      case AuthMode.jwt:
        apiKey = null;
      case AuthMode.apiKey:
        jwt = null;
        await clearRememberedLogin();
    }
  }

  @override
  Future<void> clearAll() async {
    jwt = null;
    apiKey = null;
    username = null;
    password = null;
  }
}
