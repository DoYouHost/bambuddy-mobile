import '../server_version.dart';
import 'server_flavor.dart';

/// What `GET /updates/version` says about the server, read once, in one place.
///
/// Two questions are answered separately (docs/20-printbuddy-support.md §4.1):
/// whether the answer is *structurally* the contract's ([tryParse]), and which
/// capability profile it selects ([flavor]).
final class ServerIdentity {
  const ServerIdentity({
    required this.flavor,
    required this.rawVersion,
    this.version,
    this.displayVersion,
    this.sourceRef,
  });

  /// Accepts a 200 JSON **object** with a non-empty string `version` and a
  /// non-empty string `repo`. The key is required, its value is not trusted: a
  /// fork under any name passes, and a generic `{"version": "1.0.0"}` from
  /// another service, a proxy's JSON error or the catch-all
  /// `{"error": "Frontend not built"}` does not.
  static ServerIdentity? tryParse(Object? body) {
    if (body is! Map) return null;
    final version = body['version'];
    final repo = body['repo'];
    if (version is! String || version.trim().isEmpty) return null;
    if (repo is! String || repo.trim().isEmpty) return null;
    final raw = version.trim();
    final flavor = ServerFlavor.fromRepo(repo);
    final display = body['display_version'];
    final ref = body['source_ref'];
    return ServerIdentity(
      flavor: flavor,
      rawVersion: raw,
      // Parsed only where the number means something. For any other flavor it
      // stays null, so no capability reads a Printbuddy `0.2.5.7` as a Bambuddy
      // that never existed.
      version: flavor.trustsVersionNumber ? ServerVersion.tryParse(raw) : null,
      displayVersion: display is String && display.trim().isNotEmpty
          ? display.trim()
          : null,
      sourceRef: ref is String && ref.trim().isNotEmpty ? ref.trim() : null,
    );
  }

  final ServerFlavor flavor;

  /// What the server sent as `version`, verbatim, parsed or not.
  final String rawVersion;

  /// Null unless [ServerFlavor.trustsVersionNumber] and the string parses.
  final ServerVersion? version;

  /// The leading numbers of [rawVersion], whatever the flavor. For counting and
  /// display only — never an input to a capability, which is what [version] is
  /// withheld for. Null when nothing parses.
  ServerVersion? get numbers => version ?? ServerVersion.tryParse(rawVersion);

  /// The commit a build was cut from, where the server says one (`source_ref`):
  /// a daily keeps its version string across builds, and this is what differs.
  final String? sourceRef;

  /// Which build this is, for a cache that must not outlive it: the version and,
  /// where the server sends one, the commit.
  String get buildId =>
      sourceRef == null ? rawVersion : '$rawVersion+$sourceRef';

  /// The server's own display string (`0.2.5.7b1 (6df5941)`), for the screen
  /// and the log only.
  final String? displayVersion;

  /// What the reader and a bug report are told. A Bambuddy keeps the bare
  /// string it always showed; any other server is named, because a bare
  /// `0.2.5.7b1` reads as a Bambuddy that never existed.
  String get label => flavor == ServerFlavor.bambuddy
      ? rawVersion
      : '${flavor.name} ${displayVersion ?? rawVersion}';
}
