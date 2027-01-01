// Private fields are named constructor params (can't be initializing formals,
// which may not start with `_`), so assignment happens in the initializer list.
// ignore_for_file: prefer_initializing_formals

import 'dart:convert';

import 'package:app_gateway/app_gateway.dart';
import 'package:app_util/app_util.dart' show CustomCa;
import 'package:material_ui/material_ui.dart';
import 'package:watch_connectivity/watch_connectivity.dart';

import '../api/client_cert.dart';
import '../auth/credentials_store.dart';
import '../settings/server_profile.dart';
import '../settings/settings_repository.dart';
import '../theme/app_brand.dart' show AccentPreset, WatchTheme;

/// Decoded phone→watch handoff: the server profile plus whichever secret backs
/// its auth mode. Secrets travel over the Wear Data Layer (encrypted bridge
/// between paired devices) so the watch never needs the credentials typed in.
class WatchConfig {
  const WatchConfig({
    required this.profile,
    this.apiKey,
    this.jwt,
    this.username,
    this.password,
    this.accent,
    this.watchFace = false,
    this.ca,
    this.clientCert,
    this.edge,
  });

  final ServerProfile profile;
  final String? apiKey;
  final String? jwt;
  final String? username;
  final String? password;

  /// The accent the phone chose for the watch — its own, or a preset — and the
  /// fallback under [watchFace]; null for the green brand, and from a phone
  /// too old to send one.
  final AccentPreset? accent;

  /// Whether the phone chose the watch face's colours over [accent].
  final bool watchFace;

  /// The CA the phone trusts for this server, so the watch's direct fallback
  /// reaches it too; null clears the watch's.
  final CustomCa? ca;

  /// The certificate the phone presents to this server, so the direct fallback
  /// passes a proxy that asks for one; null clears the watch's.
  final ClientCert? clientCert;

  /// The gateway credential the phone presents to this server (#72),
  /// so the watch's direct fallback passes the same sign-in. The watch has no
  /// screen to set one up or to sign in with: it only ever holds what the phone
  /// pushed, and null clears its own.
  final GatewayCredential? edge;

  /// Whether [current] already points at this server in this auth mode.
  ///
  /// The phone pushes on every launch, so most of what arrives is the config the
  /// watch is already running — adopting that silently is what keeps a rotated
  /// JWT working. A push naming a *different* server is a server switch, and
  /// that is the user's call, not ours. The label is deliberately not compared:
  /// renaming a server is not switching to another one. Nor is moving it: the
  /// address decides only where one side has no id.
  bool isSameServerAs(ServerProfile? current) =>
      current != null &&
      switch ((current.assignedId, profile.assignedId)) {
        (final String here, final String sent) => here == sent,
        _ => current.baseUrl == profile.baseUrl,
      } &&
      current.authMode == profile.authMode;
}

/// Shape of the application-context map exchanged over the Data Layer. Keeping
/// it in one place so the phone encoder and watch decoder can't drift.
class WatchConfigCodec {
  static const int version = 1;

  static const _kVersion = 'v';
  static const _kBaseUrl = 'baseUrl';
  static const _kServerId = 'serverId';
  static const _kAuthMode = 'authMode';
  static const _kLabel = 'label';
  static const _kApiKey = 'apiKey';
  static const _kJwt = 'jwt';
  static const _kUsername = 'username';
  static const _kPassword = 'password';
  static const _kAccentSeed = 'accentSeed';
  static const _kAccentVariant = 'accentVariant';
  static const _kWatchFace = 'watchFace';
  static const _kCaName = 'caName';
  static const _kCaPem = 'caPem';
  // shortcut: a CA and a certificate both near their 64 KB caps would push the
  // item past the Data Layer's 100 KB; real ones are a few KB, so it is not
  // checked. Upgrade if a report ever shows a push that never arrives.
  static const _kCertName = 'certName';
  static const _kCertData = 'certData';
  static const _kCertPassword = 'certPassword';
  // The credential as the phone stores it: one JSON string, so a new kind of it
  // needs no new key here. Both secrets and the cookie ride in it.
  static const _kEdge = 'edge';
  static const _kSignedOut = 'signedOut';

  /// Build the context map. Only non-null keys are included — the Data Layer
  /// rejects null values in the map.
  static Map<String, dynamic> encode({
    required ServerProfile profile,
    String? apiKey,
    String? jwt,
    ({String username, String password})? login,
    WatchTheme? theme,
    CustomCa? ca,
    ClientCert? clientCert,
    GatewayCredential? edge,
    Set<String> signedOut = const {},
  }) => <String, dynamic>{
    _kVersion: version,
    _kBaseUrl: profile.baseUrl,
    _kServerId: profile.id,
    _kAuthMode: profile.authMode.name,
    if (profile.label != null) _kLabel: profile.label,
    if (apiKey != null && apiKey.isNotEmpty) _kApiKey: apiKey,
    if (jwt != null && jwt.isNotEmpty) _kJwt: jwt,
    if (login != null) ...{
      _kUsername: login.username,
      _kPassword: login.password,
    },
    if (theme?.accent case final accent?) ...{
      _kAccentSeed: accent.seed.toARGB32(),
      _kAccentVariant: accent.variant.name,
    },
    if (theme?.face ?? false) _kWatchFace: true,
    if (ca != null) ...{_kCaName: ca.name, _kCaPem: ca.pem},
    if (clientCert != null) ...{
      _kCertName: clientCert.name,
      _kCertData: clientCert.data,
      _kCertPassword: clientCert.password,
    },
    // Only one that is for this server: a stale one from a server the phone has
    // since left would sit on the watch for a host it never talks to.
    if (edge != null && _forServer(edge, profile.baseUrl))
      _kEdge: jsonEncode(edge.toJson()),
    if (signedOut.isNotEmpty) _kSignedOut: [...signedOut],
  };

  /// What a phone without a server sends. It names no address, so a watch from
  /// before this reads it as no config. Takes the place of the last config on the
  /// Data Layer, and with it of the secrets latched there.
  static Map<String, dynamic> encodeSignedOut(Set<String> ids) => {
    _kVersion: version,
    _kSignedOut: [...ids],
  };

  /// The ids of the servers the phone has signed out of.
  static Set<String> decodeSignedOut(Map<String, dynamic> map) =>
      switch (map[_kSignedOut]) {
        final List<Object?> ids => {...ids.whereType<String>()},
        _ => const {},
      };

  /// Parse an incoming context. Returns null for empty/foreign/malformed maps
  /// (a bare `{}` is delivered before the phone has ever pushed) so the watch
  /// falls back to its own setup screen instead of crashing.
  static WatchConfig? decode(Map<String, dynamic> map) {
    final baseUrl = map[_kBaseUrl];
    if (baseUrl is! String || baseUrl.isEmpty) return null;
    final mode = AuthMode.values.asNameMap()[map[_kAuthMode]];
    if (mode == null) return null;
    return WatchConfig(
      profile: ServerProfile(
        baseUrl: baseUrl,
        authMode: mode,
        label: map[_kLabel] as String?,
        id: switch (map[_kServerId]) {
          final String id when id.isNotEmpty => id,
          _ => null,
        },
      ),
      apiKey: map[_kApiKey] as String?,
      jwt: map[_kJwt] as String?,
      username: map[_kUsername] as String?,
      password: map[_kPassword] as String?,
      accent: switch (map[_kAccentSeed]) {
        // A variant this build does not know still draws the seed's hue.
        final int seed => (
          seed: Color(seed),
          variant:
              DynamicSchemeVariant.values.asNameMap()[map[_kAccentVariant]] ??
              DynamicSchemeVariant.tonalSpot,
        ),
        _ => null,
      },
      watchFace: map[_kWatchFace] == true,
      ca: switch ((map[_kCaName], map[_kCaPem])) {
        (final String name, final String pem) => CustomCa.parse(
          name,
          utf8.encode(pem),
        ),
        _ => null,
      },
      clientCert: switch ((
        map[_kCertName],
        map[_kCertData],
        map[_kCertPassword],
      )) {
        (final String name, final String data, final String password) =>
          _clientCert(name, data, password),
        _ => null,
      },
      edge: _edge(map[_kEdge], baseUrl),
    );
  }

  static bool _forServer(GatewayCredential edge, String baseUrl) {
    final url = Uri.tryParse(baseUrl);
    return url != null && edge.appliesTo(url);
  }

  /// Read again, not trusted: a browser session's expiry is taken from its
  /// cookie, as when it is signed in, and not from what the wire says. Null for
  /// anything this build cannot read, so a newer phone's credential kind reads
  /// as none rather than breaking the whole config.
  static GatewayCredential? _edge(Object? raw, String baseUrl) {
    if (raw is! String) return null;
    try {
      final json = jsonDecode(raw) as Map<String, dynamic>;
      final edge = json['kind'] == BrowserSession.kind
          ? _cloudflareSession(json)
          : GatewayCredential.fromJson(json);
      // Bound to the host it was issued for, and to https: one that is not for
      // this server is none, whatever the wire says.
      return edge != null && _forServer(edge, baseUrl) ? edge : null;
    } catch (_) {
      return null;
    }
  }

  /// A session with Cloudflare's token; `cookies` is there only when more came
  /// with it. One of another gateway has a kind of its own.
  static BrowserSession? _cloudflareSession(Map<String, dynamic> json) {
    final session = BrowserSession.fromHeader(
      host: json['host'] as String,
      header:
          json['cookies'] as String? ??
          '${BrowserSession.cookieName}=${json['cookie'] as String}',
    );
    return session?.expiresAt == null ? null : session;
  }

  /// Parsed again rather than trusted, as the CA is.
  static ClientCert? _clientCert(String name, String data, String password) {
    try {
      return ClientCert.parse(name, base64.decode(data), password).cert;
    } on FormatException {
      return null;
    }
  }
}

/// Phone→watch config handoff over the Wear Data Layer. The same class serves
/// both ends: the phone [push]es its active profile; the watch [apply]s an
/// incoming one into its own stores. Uses `updateApplicationContext` (a latched,
/// last-value-wins channel) so a watch launched later still receives the config.
class WatchConfigSync {
  /// [settings] is only needed on the watch side ([apply]); the phone leaves it null.
  WatchConfigSync({
    required WatchConnectivity watch,
    required CredentialsVault credentials,
    SettingsRepository? settings,
  }) : _watch = watch,
       _credentials = credentials,
       _settings = settings;

  final WatchConnectivity _watch;
  final CredentialsVault _credentials;
  final SettingsRepository? _settings;

  /// Which push is the last. An earlier one still reading its secrets then has
  /// nothing to say: each is the whole state, and would take the newer one's place.
  int _pushes = 0;

  /// PHONE side: push [profile], its backing secret and the [theme] to the
  /// watch. Best-effort — silently no-ops when no watch is paired/reachable, so
  /// it's safe to call unconditionally on every profile or theme change.
  Future<void> push(
    ServerProfile profile, {
    WatchTheme? theme,
    CustomCa? ca,
    ClientCert? clientCert,
    GatewayCredential? edge,
    Set<String> signedOut = const {},
  }) async {
    final push = ++_pushes;
    final credentials = _credentials.forServer(profile.id);
    try {
      final map = WatchConfigCodec.encode(
        profile: profile,
        apiKey: profile.authMode == AuthMode.apiKey
            ? await credentials.readApiKey()
            : null,
        jwt: profile.authMode == AuthMode.jwt
            ? await credentials.readJwt()
            : null,
        login: profile.authMode == AuthMode.jwt
            ? await credentials.readRememberedLogin()
            : null,
        theme: theme,
        ca: ca,
        clientCert: clientCert,
        edge: edge,
        signedOut: signedOut,
      );
      if (push == _pushes) await _watch.updateApplicationContext(map);
    } catch (_) {
      // No paired watch / Data Layer unavailable — nothing to do.
    }
  }

  /// PHONE side: [push] for a phone that has no server left.
  Future<void> pushSignedOut(Set<String> ids) async {
    _pushes++;
    try {
      await _watch.updateApplicationContext(
        WatchConfigCodec.encodeSignedOut(ids),
      );
    } catch (_) {
      // As in [push].
    }
  }

  /// WATCH side: persist [config] into this device's own profile + secure
  /// storage. Caller then refreshes `serverProfileProvider` to re-route the UI.
  /// Requires [_settings] (watch entry point provides it).
  Future<void> apply(WatchConfig config) async {
    final settings = _settings;
    if (settings == null) return;
    final same = config.isSameServerAs(settings.loadProfile());
    // An older phone names no id: the one the watch knows the server by stays.
    final profile = config.profile.withId(
      config.profile.assignedId ?? settings.serverIdFor(config.profile.baseUrl),
    );
    final credentials = _credentials.forServer(profile.id);
    // What the push leaves out would stay from an earlier time on that server,
    // and a silent re-login would replay it. The server the watch is on keeps
    // it: a keystore read that failed on the phone is sent as none.
    if (!same) await credentials.clearAll();
    // Before the new secrets: a process killed in between has the phone's config
    // still waiting for it, and the same server then takes it without asking.
    await settings.saveProfile(profile);
    if (config.apiKey != null) await credentials.writeApiKey(config.apiKey!);
    if (config.jwt != null) await credentials.writeJwt(config.jwt!);
    if (config.username != null && config.password != null) {
      await credentials.writeRememberedLogin(
        config.username!,
        config.password!,
      );
    }
  }

  /// WATCH side: contexts already latched before the listener attached (cold
  /// start after the phone pushed while the watch app was closed).
  Future<List<WatchConfig>> pendingConfigs() async {
    try {
      final raw = await _watch.receivedApplicationContexts;
      return raw.map(WatchConfigCodec.decode).whereType<WatchConfig>().toList();
    } catch (_) {
      return const [];
    }
  }

  /// WATCH side: the newest config the phone has latched, or null when it has
  /// pushed none. Reading is deliberately separate from [apply]: which server
  /// the watch talks to is the user's decision, so the caller shows what
  /// arrived and adopts it only on a tap.
  Future<WatchConfig?> latestPending() async {
    final configs = await pendingConfigs();
    return configs.isEmpty ? null : configs.last;
  }

  /// WATCH side: the servers the phone has signed out of, as latched now.
  Future<Set<String>> latestSignedOut() async {
    try {
      final raw = await _watch.receivedApplicationContexts;
      return raw.isEmpty
          ? const {}
          : WatchConfigCodec.decodeSignedOut(raw.last);
    } catch (_) {
      return const {};
    }
  }

  /// WATCH side: [latestSignedOut] of every push while the watch app is open.
  Stream<Set<String>> signedOutStream() =>
      _watch.contextStream.map(WatchConfigCodec.decodeSignedOut);

  /// WATCH side: live stream of incoming configs (phone pushes while the watch
  /// app is open).
  Stream<WatchConfig> configStream() => _watch.contextStream
      .map(WatchConfigCodec.decode)
      .where((c) => c != null)
      .cast();
}
