import 'package:app_util/app_util.dart' as util;

import '../api/capabilities/server_flavor.dart';
import '../app_context.dart';
import '../models/value_equality.dart';

/// Server authentication mode. EVERY code path that touches auth
/// (headers, token minting, re-login) MUST branch on this enum —
/// auth-disabled servers are fully supported configurations.
enum AuthMode { none, jwt, apiKey }

/// Connection profile for a bambuddy server. Does not contain secrets —
/// those live in [CredentialsStore] (secure storage).
class ServerProfile with ValueEquality {
  const ServerProfile({
    required this.baseUrl,
    required this.authMode,
    this.label,
    this.flavor,
  });

  factory ServerProfile.fromJson(Map<String, dynamic> json) => ServerProfile(
    baseUrl: json['baseUrl'] as String,
    authMode: AuthMode.values.asNameMap()[json['authMode']] ?? AuthMode.none,
    label: json['label'] as String?,
    flavor: ServerFlavor.fromId(json['flavor']),
  );

  /// E.g., `http://192.168.1.10:8000` — without trailing `/` or `/api/v1`.
  final String baseUrl;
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
  List<Object?> get props => [baseUrl, authMode, label, effectiveFlavor.id];

  Map<String, dynamic> toJson() => {
    'baseUrl': baseUrl,
    'authMode': authMode.name,
    if (label != null) 'label': label,
    if (flavor != null) 'flavor': flavor!.id,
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
