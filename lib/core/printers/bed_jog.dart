/// Which signed gap `POST /printers/{id}/bed-jog` has to be sent for an arrow
/// on the movement sheet.
///
/// The route takes a nozzle-bed gap (positive opens it) and, on the servers
/// that shipped between v0.2.4.1 (commit a2c9eef8) and the fix for bambuddy
/// #1334 (commit 2c7c97c1, released in v1.2.5.6), flipped that sign itself for
/// the A1 family. The jog is unguarded — firmware ignores soft endstops on
/// MQTT G-code — so a wrong sign drives the nozzle into the plate. Where the
/// server generation cannot be told, the app offers no Z jog at all.
library;

import '../models/printer_capabilities.dart';

/// How the connected server treats `distance` on an A1 / A1 Mini.
enum BedJogConvention {
  /// Sent to the printer unchanged, as the route documents.
  direct,

  /// Negated for the models in [_legacyFlippedModels] before it is sent.
  flippedOnA1,

  /// Nothing seen settles it.
  unknown,
}

/// The old server's `A1_MODELS`, compared the way it compared them
/// (`model.strip().upper() in A1_MODELS`) — so "A1M", the A2L and the
/// alternate codes were never flipped, on any server.
const _legacyFlippedModels = {
  'A1',
  'A1 MINI',
  'A1-MINI',
  'A1MINI',
  'N1',
  'N2S',
};

/// Whether this printer's jog sign depends on the server generation at all.
bool bedJogDependsOnServer(String? model) =>
    model != null && _legacyFlippedModels.contains(model.trim().toUpperCase());

/// The `distance` to send for an arrow, or `null` when it cannot be known.
///
/// On a bed-slinger "up" lifts the toolhead and opens the gap; everywhere else
/// it raises the plate and closes it. Without a model neither is known, and
/// the two answers are opposite gaps.
///
/// A machine that is not a Bambu ([bambu] false) is jogged in G-code's own terms:
/// `Z+` is more clearance on every printer (the route sends `G1 Z` as it is), so
/// "up" is `+step` and nothing is looked up, flipped or refused. Its arrows say
/// `Z+` and `Z−`, not up and down, because whether the plate or the toolhead
/// moves is its kinematics, which a row does not say.
double? bedJogDistance({
  required bool up,
  required double step,
  required String? model,
  required BedJogConvention convention,
  bool bambu = true,
}) {
  if (!bambu) return up ? step : -step;
  if (model == null || model.trim().isEmpty) return null;
  final opensGap = isBedSlinger(model) ? up : !up;
  final gap = opensGap ? step : -step;
  if (!bedJogDependsOnServer(model)) return gap;
  return switch (convention) {
    BedJogConvention.direct => gap,
    BedJogConvention.flippedOnA1 => -gap,
    BedJogConvention.unknown => null,
  };
}
