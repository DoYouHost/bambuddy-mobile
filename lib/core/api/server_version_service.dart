import 'package:clock/clock.dart';
import 'package:dio/dio.dart';

import 'capabilities/server_flavor.dart';
import 'capabilities/server_identity.dart';
import 'capabilities/server_manifest.dart';
import 'endpoints.dart';
import 'server_version.dart';

/// Reads and caches who the connected server is (`GET /updates/version`), for the queue write path
/// (which needs to know whether tri-state calibration can be stored) and the
/// bug-report log header — the one line that would have turned the queue-enum
/// diagnosis into a lookup.
///
/// Never throws: an unreachable or unrecognisable server reads as unknown, and
/// every caller treats unknown as the older, more conservative contract.
///
/// [ServerVersion] is only ever produced for a flavor whose version number means
/// something (`ServerFlavor.trustsVersionNumber`): for any other server
/// [current] is `null` however well the string parses, and the capability table
/// answers *unknown* rather than a guess from a foreign numbering.
class ServerVersionService {
  /// [onFlavor] hears every flavor the server *identified* itself as, once per
  /// change; it is how the profile learns it (docs/20-printbuddy-support.md §4.1).
  ServerVersionService(this._dio, {this.onFlavor, this.manifest});

  final Dio _dio;
  final void Function(ServerFlavor flavor)? onFlavor;

  /// The server's manifest for [identity], for a flavor whose capabilities are the
  /// document's (`CapabilityPolicy.manifest`). A read-only handle, not a
  /// subscription: the service asks when a gate asks, and never pushes into a
  /// latch. `null` where the app has none to give (the watch's own service, a
  /// test).
  ///
  /// It does not go through a provider: a provider that is read and not watched is
  /// ended by a rebuild without ever answering, and the capability awaiting it
  /// would wait for good.
  final Future<ServerManifest?> Function(ServerIdentity identity)? manifest;

  Future<ServerManifest?>? _manifestRead;
  DateTime? _manifestUnknownAt;

  /// One read of the manifest per service, shared by every capability that asks —
  /// there are dozens, each asking on every call. An answer is kept for the life
  /// of the service (a new server, or a flavor that flipped, builds a new one);
  /// no answer is asked again after [_retryAfter], like a failed version read.
  Future<ServerManifest?> _manifestFor(ServerIdentity identity) {
    final ask = manifest;
    if (ask == null) return Future.value();
    final running = _manifestRead;
    final unknownAt = _manifestUnknownAt;
    if (running != null &&
        (unknownAt == null ||
            clock.now().difference(unknownAt) < _retryAfter)) {
      return running;
    }
    _manifestUnknownAt = null;
    return _manifestRead = ask(identity).then((read) {
      if (read == null) _manifestUnknownAt = clock.now();
      return read;
    });
  }

  /// A read that failed is retried rather than remembered forever: a probe that
  /// ran while the network was down must not disable `auto` for the session. A
  /// *successful* read is fixed — the server would have to restart to change
  /// it, which drops our connection anyway.
  static const _retryAfter = Duration(minutes: 5);

  /// What the server answered, kept even when its version string made nothing
  /// of itself: displaying a numbering scheme this build has never seen beats
  /// displaying nothing, and the capability table stays out of it — that one
  /// reads [ServerIdentity.version], which such an answer leaves null.
  ServerIdentity? _identity;

  /// The flavor last passed to [onFlavor], so a repeated read stays quiet.
  ServerFlavor? _announced;

  DateTime? _failedAt;
  Future<ServerIdentity?>? _pending;

  /// For callers on a synchronous path, a `build`. `null` means "not read yet",
  /// which is not "old server" — prefer [current] wherever an await is possible.
  /// Also `null` for every flavor whose numbering is not trusted.
  ServerVersion? get cached => _identity?.version;

  /// [reportedVersion] for a synchronous path; `null` also means "not read
  /// yet". See [_identity] for why this is not `cached?.raw`.
  String? get cachedRaw => _identity?.label;

  /// Lets the next [current] ask at once instead of waiting out [_retryAfter] —
  /// for when contact with the server has just been regained.
  void forgetFailure() => _failedAt = null;

  /// The parsed version, which only a flavor that trusts its numbering has. A
  /// `null` is "unknown", and every caller treats it as the conservative case.
  Future<ServerVersion?> current() async => (await identity())?.version;

  /// Who the server is. Concurrent callers share one in-flight request.
  Future<ServerIdentity?> identity() async {
    final known = _identity;
    if (known != null && _settled(known)) return known;

    final failedAt = _failedAt;
    if (failedAt != null && clock.now().difference(failedAt) < _retryAfter) {
      return known;
    }

    final pending = _pending;
    if (pending != null) return pending;
    final future = _read();
    _pending = future;
    try {
      return await future;
    } finally {
      _pending = null;
    }
  }

  /// Reads the version again even when one is known, for the caller that must
  /// not act on a server upgraded in place since the last read. `null` when
  /// this read fails — the earlier answer stays cached for everyone else.
  Future<ServerVersion?> refresh() async => (await refreshIdentity())?.version;

  /// [refresh] for the caller that also needs the flavor.
  Future<ServerIdentity?> refreshIdentity() => _read();

  /// The **declared** rung of the ladder for [feature] — what this server's
  /// flavor says it has before anything has been observed. A Bambuddy answers
  /// from the version table, exactly as before and without ever reading the
  /// manifest; any other flavor answers from the manifest. `null` is *unknown*
  /// (no identity, no manifest, a document that could not answer): the caller
  /// takes its `whenUnknown`.
  Future<bool?> declares(ServerFeature feature) async {
    final id = await identity();
    if (id == null) return null;
    switch (id.flavor.policy) {
      case CapabilityPolicy.table:
        return id.version?.supports(feature);
      case CapabilityPolicy.manifest:
        return (await _manifestFor(id))?.declares(feature);
    }
  }

  /// The server's own version string, named for any server but a Bambuddy, for
  /// the bug-report header and the two screens that show it. `null` until a
  /// read succeeds, and after one that could not reach the server at all.
  Future<String?> reportedVersion() async => (await identity())?.label;

  /// A Bambuddy whose version did not parse is not settled — it is retried; any
  /// other flavor never has a parsed version and must not be asked again for it.
  bool _settled(ServerIdentity identity) =>
      identity.version != null || !identity.flavor.trustsVersionNumber;

  Future<ServerIdentity?> _read() async {
    try {
      final res = await _dio.get<Object?>(Endpoints.updatesVersion);
      final identity = ServerIdentity.tryParse(res.data);
      if (identity == null) {
        // Reached the server but got a proxy's error page, or a shape from the
        // future. Retry later rather than never.
        _failedAt = clock.now();
        return null;
      }
      _identity = identity;
      _failedAt = _settled(identity) ? null : clock.now();
      if (_announced != identity.flavor) {
        _announced = identity.flavor;
        onFlavor?.call(identity.flavor);
      }
      return identity;
    } on Object {
      // Including a 404: no version is a usable answer, an exception on the
      // queue save path is not.
      _failedAt = clock.now();
      return null;
    }
  }
}
