import 'dart:convert';

import 'package:app_gateway/app_gateway.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../diagnostics/auth_probe.dart';
import '../settings/server_keys.dart';
import '../settings/settings_repository.dart';

/// Secure storage for the [GatewayCredential] of each address, in a namespace of
/// its own, named as in `ClientCertStore`.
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

  static const key = 'edge_access';

  final FlutterSecureStorage _storage;

  Future<GatewayCredential?> read([String name = key]) async {
    try {
      final raw = await _storage.read(key: name);
      if (raw == null) return null;
      return GatewayCredential.fromJson(
        jsonDecode(raw) as Map<String, dynamic>,
      );
    } on Object catch (error) {
      AuthProbe.credentialUnreadable(key, error);
      return null;
    }
  }

  Future<void> write(GatewayCredential? access, [String name = key]) =>
      access == null
      ? _storage.delete(key: name)
      : _storage.write(key: name, value: jsonEncode(access.toJson()));
}

/// The stored credential, read from secure storage only when preferences say
/// there is one: opening the namespace creates its Keystore key, which every
/// install without a gateway would otherwise pay for before its first
/// frame.
Future<GatewayCredential?> loadEdgeAccess(
  SettingsRepository settings, [
  EdgeAccessStore? store,
  TlsSlot? slot,
]) async => settings.loadHasEdgeAccess(slot)
    ? (store ?? EdgeAccessStore()).read(
        settings.tlsNames(slot ?? settings.defaultTlsSlot)(EdgeAccessStore.key),
      )
    : null;
