/// Which family of server this is. An open registry, not an enum: a third server
/// is one entry here, not a `switch` the whole app has to learn
/// (docs/20-printbuddy-support.md §4.1).
///
/// The flavor only selects a capability profile. Whether the server speaks the
/// contract at all is decided by the shape of its answers (`ServerIdentity`),
/// never by this name — a wrong flavor costs features, never a connection.
library;

/// Where the *declared* rung of the capability ladder comes from for a flavor
/// (docs/20-printbuddy-support.md §4.2). One per flavor, in one place: a table for the
/// one server that has one, the server's own document for any other.
enum CapabilityPolicy {
  /// `ServerVersion.introducedIn`, unchanged. The manifest is never consulted at
  /// runtime, so nothing a Bambuddy user has today can be taken away by a
  /// partial document, a proxy or a stale cache.
  table,

  /// The server's OpenAPI document, reduced to a `ServerManifest`. A server that
  /// cannot be read answers *unknown*, which each gate resolves with its own
  /// `whenUnknown`.
  manifest,
}

final class ServerFlavor {
  const ServerFlavor._(
    this.id,
    this.name, {
    required this.repoNames,
    required this.trustsVersionNumber,
    required this.policy,
  });

  /// The wire, persisted and reported value.
  final String id;

  /// How the server is called on screen and in a bug report.
  final String name;

  /// What the repo of `/updates/version` may be called after the slash, lower
  /// case. GitHub repo names are case-insensitive, so a fork may spell one
  /// `Bambuddy`.
  final Set<String> repoNames;

  /// Whether the version number says what the server can do. It does inside the
  /// Bambuddy lineage and nowhere else: Printbuddy has its own numbering
  /// (`0.2.5.7b1`) and carries features the same Bambuddy number does not.
  /// Only a trusted number is ever parsed into a `ServerVersion`.
  final bool trustsVersionNumber;

  /// Which rung stands third for this flavor.
  final CapabilityPolicy policy;

  static const bambuddy = ServerFlavor._(
    'bambuddy',
    'Bambuddy',
    // The earliest builds named the repo `maziggy/bambusy`.
    repoNames: {'bambuddy', 'bambusy'},
    trustsVersionNumber: true,
    policy: CapabilityPolicy.table,
  );

  static const printbuddy = ServerFlavor._(
    'printbuddy',
    'Printbuddy',
    repoNames: {'printbuddy'},
    trustsVersionNumber: false,
    policy: CapabilityPolicy.manifest,
  );

  /// A server that passed acceptance but is a fork this build has never
  /// measured: its version number is not trusted either.
  static const other = ServerFlavor._(
    'other',
    'Other',
    repoNames: {},
    trustsVersionNumber: false,
    policy: CapabilityPolicy.manifest,
  );

  /// Every flavor that answers to a repo name; [other] is the fallback and is
  /// not in the list.
  static const _named = [bambuddy, printbuddy];

  /// The flavor for a `repo` as `/updates/version` spells it (`owner/name`).
  static ServerFlavor fromRepo(String repo) {
    final name = repo.split('/').last.trim().toLowerCase();
    for (final flavor in _named) {
      if (flavor.repoNames.contains(name)) return flavor;
    }
    return other;
  }

  /// A persisted [id]. `null` for nothing stored; a value this build does not
  /// know (a downgrade) is [other], not a crash and not a guess.
  static ServerFlavor? fromId(Object? id) {
    if (id is! String) return null;
    for (final flavor in [..._named, other]) {
      if (flavor.id == id) return flavor;
    }
    return other;
  }

  @override
  String toString() => 'ServerFlavor($id)';
}
