import 'package:app_util/app_util.dart' as util;

import '../api/capabilities/server_flavor.dart';
import '../app_context.dart';
import '../models/value_equality.dart';
import 'server_keys.dart';

/// Server authentication mode. EVERY code path that touches auth
/// (headers, token minting, re-login) MUST branch on this enum —
/// auth-disabled servers are fully supported configurations.
enum AuthMode { none, jwt, apiKey }

/// A digest of an address. It became the id of every server saved before ids
/// existed, so what was tagged with it then still matches: a notification on
/// screen, the config of a placed widget. Not a way to ask which server this is:
/// that is [ServerProfile.id], which outlives a change of the address.
///
/// `serverIdFromStored` in `WidgetData.kt` computes the same.
String serverTag(String baseUrl) =>
    util.stableDigest(baseUrl).toRadixString(16);

/// The server id of a stored value that may be from before ids, when the address
/// itself was stored.
String? serverIdFromStored(Object? stored) => switch (stored) {
  final String url when url.contains('://') => serverTag(url),
  final String id => id,
  _ => null,
};

/// Connection profile for a bambuddy server. Does not contain secrets —
/// those live in [CredentialsStore] (secure storage).
class ServerProfile with ValueEquality {
  const ServerProfile({
    required this.baseUrl,
    required this.authMode,
    this.label,
    this.flavor,
    this.localUrl,
    String? id,
  }) : assignedId = id;

  factory ServerProfile.fromJson(Map<String, dynamic> json) => ServerProfile(
    baseUrl: json['baseUrl'] as String,
    authMode: AuthMode.values.asNameMap()[json['authMode']] ?? AuthMode.none,
    label: json['label'] as String?,
    flavor: ServerFlavor.fromId(json['flavor']),
    localUrl: switch (json['localUrl']) {
      final String url when url.isNotEmpty => url,
      _ => null,
    },
    id: switch (json['id']) {
      final String id when id.isNotEmpty => id,
      _ => null,
    },
  );

  /// Which server this is, whatever its address. Opaque and never changed: every
  /// value kept per server is stored under it ([ServerKeys]).
  String get id => assignedId ?? serverTag(baseUrl);

  /// Null until the profile was saved with one.
  final String? assignedId;

  /// The default address, good on any network.
  /// E.g., `http://192.168.1.10:8000` — without trailing `/` or `/api/v1`. Where
  /// a request goes now is `serverUrlProvider`'s to say.
  final String baseUrl;

  /// The address used on the home Wi-Fi networks (`HomeNetworks`) and nowhere
  /// else, so one without any is never used.
  final String? localUrl;

  /// Whether one of its addresses is on [host].
  bool isOn(String? host) =>
      host != null &&
      [
        baseUrl,
        ?localUrl,
      ].any((url) => Uri.tryParse(url)?.host == host.toLowerCase());

  TlsSlot get defaultSlot => (serverId: id, local: false);
  TlsSlot get localSlot => (serverId: id, local: true);
  final AuthMode authMode;
  final String? label;

  /// The flavor the server last *identified* itself as; `null` until one was
  /// observed, which is every profile written before this field existed.
  /// Persisted so the first frame after a cold start knows its capability
  /// profile before the network answers. Read [effectiveFlavor], not this.
  final ServerFlavor? flavor;

  /// What the app acts on: an unidentified server is a Bambuddy, which is what
  /// every install made before Printbuddy support talks to. The client is
  /// rebuilt on a change of *this*, so storing `bambuddy` over a `null` after the
  /// first answer rebuilds nothing.
  ServerFlavor get effectiveFlavor =>
      flavor ??
      // The demo that plays a Printbuddy has no server to ask, and `observeFlavor`
      // never writes a flavor over a demo profile: the address says it.
      (DemoConfig.isPrintbuddyDemoUrl(baseUrl)
          ? ServerFlavor.printbuddy
          : ServerFlavor.bambuddy);

  ServerProfile withFlavor(ServerFlavor? flavor) => ServerProfile(
    baseUrl: baseUrl,
    authMode: authMode,
    label: label,
    flavor: flavor,
    localUrl: localUrl,
    id: assignedId,
  );

  ServerProfile withId(String id) => ServerProfile(
    baseUrl: baseUrl,
    authMode: authMode,
    label: label,
    flavor: flavor,
    localUrl: localUrl,
    id: id,
  );

  /// The same server under another name; null, or blank, for none of its own.
  ServerProfile withLabel(String? label) => ServerProfile(
    baseUrl: baseUrl,
    authMode: authMode,
    label: label == null || label.trim().isEmpty ? null : label.trim(),
    flavor: flavor,
    localUrl: localUrl,
    id: assignedId,
  );

  /// The same server at other addresses: the id is settled first, as one still
  /// derived from the address would change with it.
  ServerProfile withAddresses({required String baseUrl, String? localUrl}) =>
      ServerProfile(
        baseUrl: baseUrl,
        authMode: authMode,
        label: label,
        flavor: flavor,
        localUrl: localUrl,
        id: id,
      );

  /// Demo profile (store-review mode): all data comes from the in-process
  /// `DemoBackend`, no network traffic. See [DemoConfig].
  bool get isDemo => DemoConfig.isDemoUrl(baseUrl);

  /// Shortest thing that still identifies this server, for UI with no room for
  /// the whole URL (the watch). The label when there is one — it is what the
  /// user chose to call it — the host otherwise, since two servers on a LAN
  /// usually differ only there.
  String get displayName {
    final named = label;
    if (named != null && named.trim().isNotEmpty) return named.trim();
    final host = Uri.tryParse(baseUrl)?.host;
    return host == null || host.isEmpty ? baseUrl : host;
  }

  /// Value equality, for the one caller that has to tell "the same server
  /// again" from "a different server": the watch adopts the config the phone
  /// pushes at every launch, and invalidating the profile for a config that
  /// changed nothing tears the relay's reply listener down under whatever
  /// request is on the bridge. Riverpod notifies when the state is `!=` the
  /// previous one, so this is also what makes a flavor flip tell its listeners and
  /// a stored `null` becoming `bambuddy` (see [effectiveFlavor]) tell nobody.
  @override
  List<Object?> get props => [
    id,
    baseUrl,
    localUrl,
    authMode,
    label,
    effectiveFlavor.id,
  ];

  Map<String, dynamic> toJson() => {
    'id': id,
    'baseUrl': baseUrl,
    'authMode': authMode.name,
    if (label != null) 'label': label,
    if (flavor != null) 'flavor': flavor!.id,
    if (localUrl != null) 'localUrl': localUrl,
  };

  /// Normalizes raw user input: adds `http://` if no scheme, strips trailing `/`
  /// and a trailing `/api/v1`, which is what a URL copied out of the API docs
  /// ends in and what every endpoint path already starts with.
  ///
  /// The `http://` default is intentional: local/self-hosted servers are often
  /// plain http, and a public https server redirects the probe so the caller
  /// adopts the reached URL via `baseUrlFromReached`. See setup flow.
  static String normalizeBaseUrl(String raw) =>
      util.normalizeBaseUrl(raw, defaultScheme: 'http', apiPath: '/api/v1');
}
