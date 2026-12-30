/// Which bed-jog sign the connected server expects — the one answer in the app
/// whose wrong value moves the machine with no guard behind it
/// (docs/20-printbuddy-support.md §4.2, "The bed-jog sign is a safety class").
///
/// Never cached across restarts and never run through a manifest: it is
/// resolved fresh on every regained contact. The model-independent arithmetic
/// that uses the answer stays in `printers/bed_jog.dart`.
library;

import 'dart:convert';

import '../../printers/bed_jog.dart';
import '../server_version.dart';
import 'server_flavor.dart';
import 'server_identity.dart';

/// What a Bambuddy of [version] follows, or [BedJogConvention.unknown] for the
/// one build number that spans both: every 1.2.6 daily reports `1.2.6b1`,
/// before and after the fix alike. Only Bambuddy numbers mean this.
BedJogConvention bedJogConventionForBambuddy(ServerVersion? version) {
  if (version == null) return BedJogConvention.unknown;
  if (version.baseBelow((0, 2, 4, 1))) return BedJogConvention.direct;
  if (version.baseBelow((1, 2, 5, 6))) return BedJogConvention.flippedOnA1;
  final isBeta126 =
      (version.major, version.minor, version.patch, version.micro) ==
          (1, 2, 6, 0) &&
      version.isPrerelease &&
      version.prereleaseNum <= 1;
  return isBeta126 ? BedJogConvention.unknown : BedJogConvention.direct;
}

/// The one sentence only the flipping Bambuddy builds carry in the route's
/// `distance` description (v0.2.4.1 to 1.2.5.5). Released text never changes.
const _flipSentence = 'translates this into the right G-code Z sign';

/// The sentence the fixed builds say instead — Bambuddy 1.2.5.6 and later, and
/// Printbuddy. It is a positive statement that the value goes to the printer
/// unchanged, which is the only thing that can open the jog on a server this
/// build has not measured.
const _directSentence = 'no per-model sign translation exists';

/// Reads the convention off the server's `/openapi.json`. The whole path item
/// is searched rather than a parameter walked, so a reshaped schema cannot turn
/// a known answer into an unknown one.
///
/// [flavor] decides what *absence* means. Inside the Bambuddy lineage a route
/// without the flip sentence is a build that never had it, so `direct`. For any
/// other server it proves nothing — a fork or an older build may have reworded
/// the route — so only the positive sentence opens the jog, and neither
/// sentence, or both, is [BedJogConvention.unknown].
BedJogConvention bedJogConventionFromOpenApi(
  Object? document, {
  required ServerFlavor flavor,
}) {
  if (document is! Map) return BedJogConvention.unknown;
  final paths = document['paths'];
  if (paths is! Map) return BedJogConvention.unknown;
  for (final entry in paths.entries) {
    final path = entry.key;
    if (path is! String || !path.endsWith('/printers/{printer_id}/bed-jog')) {
      continue;
    }
    final text = jsonEncode(entry.value);
    final flips = text.contains(_flipSentence);
    if (flavor == ServerFlavor.bambuddy) {
      return flips ? BedJogConvention.flippedOnA1 : BedJogConvention.direct;
    }
    final direct = text.contains(_directSentence);
    if (direct == flips) return BedJogConvention.unknown;
    return direct ? BedJogConvention.direct : BedJogConvention.flippedOnA1;
  }
  return BedJogConvention.unknown;
}

/// The whole resolution: the version where the flavor trusts it, the server's
/// own document where it does not or where the version cannot settle it.
///
/// [identity] is the fresh read of the version route, `null` when it failed. A
/// failed read says nothing about *who* answers, and neither does the profile's
/// stored flavor (a server may have been replaced behind the address since), so
/// it is read like any server this build has not measured: only a positive
/// sentence opens the jog. That costs nothing a Bambuddy since 0.2.4.1 has —
/// both of its wordings are positive statements — and refuses to read the
/// *absence* of a sentence as `direct` from a server nobody identified.
/// [fetchOpenApi] is only called when needed.
Future<BedJogConvention> resolveBedJogConvention({
  required ServerIdentity? identity,
  required Future<Object?> Function() fetchOpenApi,
}) async {
  final flavor = identity?.flavor ?? ServerFlavor.other;
  if (flavor.trustsVersionNumber) {
    final byVersion = bedJogConventionForBambuddy(identity?.version);
    if (byVersion != BedJogConvention.unknown) return byVersion;
  }
  return bedJogConventionFromOpenApi(await fetchOpenApi(), flavor: flavor);
}
