import 'dart:async';
import 'dart:convert';
import 'dart:isolate';

import 'package:clock/clock.dart';
import 'package:dio/dio.dart';

import '../../settings/server_profile.dart' show serverIdFromStored;
import '../endpoints.dart';
import 'server_flavor.dart';
import 'server_identity.dart';
import 'server_manifest.dart';

/// Where the cached manifest of one server lives. A seam rather than `SharedPreferences`,
/// so the layer that decides what a manifest is does not import the app's
/// settings.
abstract interface class ManifestStore {
  String? read();
  Future<void> write(String? value);
}

/// Reads a server's OpenAPI document **through the app's own client** (private
/// CA, mutual TLS, the gateway credential — a bare client would be refused by
/// a server the rest of the app reaches), reduces it in an isolate to a
/// `ServerManifest` and keeps the answers.
///
/// The cache holds one manifest, keyed by `(server id, flavor, build id,
/// spec-set hash)`: another server, a replaced one behind the same address, a new
/// build, or a build of the app that asks something new all read the document
/// again. A key that matches is believed for [maxAge] and, when the document
/// cannot be fetched, for as long as it takes to come back — but never across a
/// different build, whose answers are not this server's.
class ServerManifestRepository {
  ServerManifestRepository(
    this._dio,
    this._store, {
    Future<ServerManifest?> Function(String text)? reduce,
  }) : _reduce = reduce ?? _reduceInIsolate;

  final Dio _dio;
  final ManifestStore _store;
  final Future<ServerManifest?> Function(String text) _reduce;

  /// How long a matching cache is believed without asking. A daily keeps its
  /// version string across builds, so the key alone cannot tell it changed.
  static const maxAge = Duration(hours: 24);

  static Future<ServerManifest?> _reduceInIsolate(String text) =>
      Isolate.run(() => reduceManifest(text));

  bool _disposed = false;

  /// One read per key at a time: a regained contact rebuilds the provider while
  /// the first read is still on the wire, and two fetches of 180 KB that race to
  /// write the cache help nobody.
  final _inFlight = <String, Future<ServerManifest?>>{};

  /// After this, a read that is still out answers its caller and writes nothing:
  /// the client it was made for belongs to a server the user has since left, and
  /// its answers must not land in the cache of the next one (or of none).
  void dispose() => _disposed = true;

  /// The manifest of the server [serverId], or `null` when none can be had (the
  /// document is disabled, unreachable or not a document): that is *unknown*, and
  /// each gate resolves it with its own `whenUnknown`.
  ///
  /// [identity] is `null` when the version route could not be read. Without it no
  /// key can be built and no document is fetched: only what an earlier session
  /// stored for this server and flavor is offered, which is what an offline
  /// start has.
  Future<ServerManifest?> load({
    required String serverId,
    required ServerFlavor flavor,
    ServerIdentity? identity,
  }) {
    final key = '$serverId|${flavor.id}|${identity?.buildId}';
    return _inFlight[key] ??=
        _load(
          serverId: serverId,
          flavor: flavor,
          identity: identity,
        ).whenComplete(() {
          // A block: `remove` returns the very future being completed, and a
          // callback that returns a future is awaited.
          _inFlight.remove(key);
        });
  }

  Future<ServerManifest?> _load({
    required String serverId,
    required ServerFlavor flavor,
    ServerIdentity? identity,
  }) async {
    final cached = _Cached.tryDecode(_store.read());
    final spec = specSetHash();
    final sameServer =
        cached != null &&
        cached.serverId == serverId &&
        cached.flavor == flavor.id &&
        cached.spec == spec;

    if (identity == null) return sameServer ? cached.manifest : null;

    final matches = sameServer && cached.build == identity.buildId;
    if (matches && clock.now().difference(cached.fetchedAt) < maxAge) {
      return cached.manifest;
    }

    final text = await _fetch();
    if (text == null) return matches ? cached.manifest : null;
    final manifest = await _reduce(text);
    if (manifest == null) return matches ? cached.manifest : null;

    if (!_disposed) {
      await _store.write(
        jsonEncode(
          _Cached(
            serverId: serverId,
            flavor: flavor.id,
            build: identity.buildId,
            spec: spec,
            fetchedAt: clock.now(),
            manifest: manifest,
          ).toJson(),
        ),
      );
    }
    return manifest;
  }

  Future<String?> _fetch() async {
    try {
      final res = await _dio.get<String>(
        Endpoints.openApi,
        options: Options(
          responseType: ResponseType.plain,
          receiveTimeout: const Duration(seconds: 30),
        ),
      );
      final body = res.data;
      return body == null || body.isEmpty ? null : body;
    } on DioException {
      // Disabled docs (404), a proxy, no network: all one answer here — nothing
      // is known. The statuses mean different things to a person; to a gate they
      // mean the same.
      return null;
    }
  }
}

final class _Cached {
  const _Cached({
    required this.serverId,
    required this.flavor,
    required this.build,
    required this.spec,
    required this.fetchedAt,
    required this.manifest,
  });

  final String serverId;
  final String flavor;
  final String build;
  final String spec;
  final DateTime fetchedAt;
  final ServerManifest manifest;

  Map<String, Object?> toJson() => {
    'v': 1,
    'server': serverId,
    'flavor': flavor,
    'build': build,
    'spec': spec,
    'fetchedAt': fetchedAt.toUtc().toIso8601String(),
    'manifest': manifest.toJson(),
  };

  static _Cached? tryDecode(String? raw) {
    if (raw == null) return null;
    try {
      final json = jsonDecode(raw);
      if (json is! Map || json['v'] != 1) return null;
      // `baseUrl` before servers had ids.
      final server = serverIdFromStored(json['server'] ?? json['baseUrl']);
      final manifest = ServerManifest.fromJson(json['manifest']);
      final at = DateTime.tryParse('${json['fetchedAt']}');
      if (manifest == null ||
          at == null ||
          server == null ||
          json['flavor'] is! String ||
          json['build'] is! String ||
          json['spec'] is! String) {
        return null;
      }
      return _Cached(
        serverId: server,
        flavor: json['flavor'] as String,
        build: json['build'] as String,
        spec: json['spec'] as String,
        fetchedAt: at,
        manifest: manifest,
      );
    } on FormatException {
      return null;
    }
  }
}
