import 'dart:convert';

import 'package:app_gateway/app_gateway.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../diagnostics/auth_probe.dart';
import '../settings/settings_repository.dart';

/// Secure storage for the one [GatewayCredential], in a namespace of its own: signing
/// out wipes the sign-in secrets with `deleteAll`, and this belongs to the proxy
/// in front of the server, not to the account, as the certificate does.
///
/// Reads answer null rather than throw and writes throw, as in
/// `ClientCertStore`.
class EdgeAccessStore {
  EdgeAccessStore([FlutterSecureStorage? storage])
    : _storage =
          storage ??
          const FlutterSecureStorage(
            aOptions: AndroidOptions(
              resetOnError: false,
              storageNamespace: 'edge_access',
            ),
          );

  static const _key = 'edge_access';

  final FlutterSecureStorage _storage;

  Future<GatewayCredential?> read() async {
    try {
      final raw = await _storage.read(key: _key);
      if (raw == null) return null;
      return GatewayCredential.fromJson(
        jsonDecode(raw) as Map<String, dynamic>,
      );
    } on Object catch (error) {
      AuthProbe.credentialUnreadable(_key, error);
      return null;
    }
  }

  Future<void> write(GatewayCredential? access) => access == null
      ? _storage.delete(key: _key)
      : _storage.write(key: _key, value: jsonEncode(access.toJson()));
}

/// The stored credential, read from secure storage only when preferences say
/// there is one: opening the namespace creates its Keystore key, which every
/// install without Cloudflare Access would otherwise pay for before its first
/// frame.
Future<GatewayCredential?> loadEdgeAccess(
  SettingsRepository settings, [
  EdgeAccessStore? store,
]) async =>
    settings.loadHasEdgeAccess() ? (store ?? EdgeAccessStore()).read() : null;
