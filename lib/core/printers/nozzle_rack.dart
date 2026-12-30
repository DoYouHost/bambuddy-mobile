/// The H2C's nozzle rack: what sits in each position, and which position a
/// sliced filament group may print from.
///
/// Ports the two decisions `backend/app/services/bambu_mqtt.py` makes at
/// dispatch (`_rack_by_position`, `_rack_slot_is_eligible`) so the print form
/// can offer the same choice the scheduler will re-check. Getting either wrong
/// is not cosmetic: the server refuses to dispatch a pick that no longer fits,
/// and a pick that fits the wrong nozzle prints a 0.4 extrusion through a 0.2
/// orifice.
library;

import 'package:collection/collection.dart';

import '../ams/slot_addressing.dart';
import '../format/fixed_format.dart';
import '../models/filament_requirement.dart';
import '../models/printer_status.dart';

/// Positions as the operator, the printer's screen and Bambu Studio all count
/// them. Six is the H2C's rack; the count is the length of the physical-id
/// range the firmware reports (16–21), not a guess.
const rackPositions = [1, 2, 3, 4, 5, 6];

/// Physical nozzle id of rack position 1, minus one — position `n` reports
/// `_rackPositionBase + n`. Measured server-side: a plate dispatched picking
/// R1 and R3 sent 16 and 18.
const _rackPositionBase = 15;

/// The nozzle currently picked up onto the rack carriage reports this id
/// instead of its dock's. Physical id 1 is the fixed hotend, so the carriage's
/// own entry is 0.
const _carriageNozzleId = 0;

/// Live rack contents keyed by 1-based position, the mounted nozzle included.
///
/// While a nozzle is picked up onto the carriage the firmware omits its dock id
/// altogether rather than sending an empty placeholder. Taken at face value
/// that rules the nozzle out of the very print that wants it — and it is the
/// likeliest position to be picked, being the one the last print left mounted.
/// The gap is only recoverable when exactly one id is missing; two or more are
/// genuinely ambiguous (an operator with four nozzles in six docks looks the
/// same), and those stay absent.
Map<int, NozzleRackSlot> rackByPosition(List<NozzleRackSlot>? slots) {
  final byPosition = <int, NozzleRackSlot>{};
  NozzleRackSlot? carriage;
  for (final slot in slots ?? const <NozzleRackSlot>[]) {
    final id = slot.id;
    if (id == null) continue;
    if (id == _carriageNozzleId) {
      carriage = slot;
      continue;
    }
    final position = id - _rackPositionBase;
    if (rackPositions.contains(position)) byPosition[position] = slot;
  }

  final missing = [
    for (final position in rackPositions)
      if (!byPosition.containsKey(position)) position,
  ];
  if (missing.length == 1 && carriage != null && !carriage.isEmpty) {
    byPosition[missing.single] = carriage;
  }
  return byPosition;
}

/// One position of the rack card: its 1-based number, the nozzle there (null
/// for an empty dock) and whether that nozzle is the one on the toolhead.
typedef RackCardPosition = ({int position, NozzleRackSlot? slot, bool mounted});

/// The positions the web's rack card draws (`NozzleRackCard`), or null when
/// the printer reports no rack dock at all — ids 0 and 1 are the hotends.
///
/// Unlike [rackByPosition] this is only a picture, and a rack printer's
/// mounted nozzle is drawn at its home position from `addr_id` alone. The
/// print form keeps to [rackByPosition], because dispatch does.
List<RackCardPosition>? rackCardPositions(
  List<NozzleRackSlot>? slots, {
  required bool rackPrinter,
  int rackSize = maxRackSlotCount,
}) {
  final all = slots ?? const <NozzleRackSlot>[];
  if (!all.any((s) => (s.id ?? -1) >= 2)) return null;
  RackCardPosition at(int index) {
    final docked = all.firstWhereOrNull(
      (s) => s.id == _rackPositionBase + 1 + index,
    );
    if (docked != null) {
      return (position: index + 1, slot: docked, mounted: false);
    }
    final carriage = rackPrinter
        ? all.firstWhereOrNull(
            (s) => s.id == _carriageNozzleId && s.addrId == index,
          )
        : null;
    return (position: index + 1, slot: carriage, mounted: carriage != null);
  }

  final size = rackPrinter ? rackSize : rackPositions.length;
  return [for (var i = 0; i < size; i++) at(i)];
}

/// Whether the nozzle in one rack position can print a group that asks for
/// [diameter] and [volumeType].
///
/// Mirrors the filter Bambu Studio applies in its own picker: the position has
/// to hold a nozzle, and that nozzle has to match the slice's diameter and flow
/// type. Flow is compared only when both sides state it, so a printer that
/// omits the code is not thereby ruled out.
bool rackSlotFits(
  NozzleRackSlot slot, {
  required String diameter,
  required String volumeType,
}) {
  final slotDiameter = slot.nozzleDiameter?.trim() ?? '';
  final slotType = slot.nozzleType?.trim() ?? '';
  if (slotDiameter.isEmpty && slotType.isEmpty) return false;

  // "0.40" and "0.4" are the same nozzle spelled two ways — the 3MF pads, the
  // printer does not — so the strings cannot be compared directly.
  final wantedDiameter = double.tryParse(diameter.trim());
  final haveDiameter = double.tryParse(slotDiameter);
  if (wantedDiameter == null || haveDiameter == null) return false;
  if ((wantedDiameter - haveDiameter).abs() > 0.005) return false;

  final wantedFlow = highFlowFromName(volumeType);
  final haveFlow = highFlowFromCode(slotType);
  if (wantedFlow != null && haveFlow != null && wantedFlow != haveFlow) {
    return false;
  }
  return true;
}

/// A position for every rack-bound group in [groups], the way the server
/// assigns them at dispatch: [pinned] picks first, then each remaining group,
/// lowest id first, takes a free fitting position — one already loaded with
/// its own colour when there is one, else the lowest
/// (`autoAssignRackPositions`, web `utils/nozzleRack.ts`).
///
/// Null when some group cannot be placed, or a pin is taken twice or does not
/// fit — the web then shows the picks as they stand rather than a partial
/// assignment that would read as a decision.
Map<int, int>? autoAssignRackPositions(
  List<NozzleRackSlot>? slots,
  Map<int, RackGroup> groups, [
  Map<int, int> pinned = const {},
]) {
  final byPosition = rackByPosition(slots);
  bool fits(int position, RackGroup group) {
    final slot = byPosition[position];
    return slot != null &&
        rackSlotFits(
          slot,
          diameter: group.nozzleDiameter,
          volumeType: group.volumeType,
        );
  }

  final ids = [
    for (final MapEntry(:key, :value) in groups.entries)
      if (value.onRack) key,
  ]..sort();
  final assigned = <int, int>{};
  for (final id in ids) {
    final position = pinned[id];
    if (position == null) continue;
    if (assigned.containsValue(position) || !fits(position, groups[id]!)) {
      return null;
    }
    assigned[id] = position;
  }
  for (final id in ids) {
    if (assigned.containsKey(id)) continue;
    final group = groups[id]!;
    final eligible = [
      for (final position in rackPositions)
        if (!assigned.containsValue(position) && fits(position, group))
          position,
    ];
    if (eligible.isEmpty) return null;
    final wanted = _colorKey(group.filamentColor);
    assigned[id] =
        (wanted.isEmpty
            ? null
            : eligible
                  .where(
                    (p) => _colorKey(byPosition[p]?.filamentColor) == wanted,
                  )
                  .firstOrNull) ??
        eligible.first;
  }
  return assigned;
}

/// `#RRGGBB` from the 3MF and `RRGGBBAA` from the printer, as one key.
String _colorKey(String? hex) {
  final value = (hex ?? '').trim().replaceFirst(RegExp('^#'), '');
  return (value.length > 6 ? value.substring(0, 6) : value).toUpperCase();
}

/// Whether the printer's own flow-type code names a high-flow nozzle, as the
/// server's dispatch reads it (`slot_type.upper().startswith("HH")`): `HH…` yes,
/// any other code no (`HT01` counts as standard, because here the answer rules a
/// pick in or out). Null when the printer states nothing, which is not the same
/// as "standard": [rackSlotFits] then skips the flow check. What a code says to
/// the user is [nozzleFlowOf]'s.
bool? highFlowFromCode(String? code) {
  final value = code?.trim().toUpperCase() ?? '';
  return value.isEmpty ? null : value.startsWith('HH');
}

/// The nozzle's material, as the web's rack card names it
/// (`nozzleTypeName` in `PrintersPage.tsx`).
enum NozzleMaterial { stainless, hardened, tungsten }

/// The material a nozzle's `type` states: the long names of a hotend's own info,
/// a four-character code whose last two digits are the material (`HS01`), the
/// bare two-digit code, and, as the web's last resort, any other code that
/// starts with `H` (hardened). Null when the type says none, and a caller then
/// shows the code as it came.
NozzleMaterial? nozzleMaterialOf(String? type) {
  final value = type ?? '';
  if (value.isEmpty) return null;
  if (value.contains('hardened')) return NozzleMaterial.hardened;
  if (value.contains('stainless')) return NozzleMaterial.stainless;
  if (value.contains('tungsten')) return NozzleMaterial.tungsten;
  final code = value.length >= 4 ? value.substring(2, 4) : value;
  switch (code) {
    case '00':
      return NozzleMaterial.stainless;
    case '01':
      return NozzleMaterial.hardened;
    case '05':
      return NozzleMaterial.tungsten;
  }
  return value.startsWith('H') ? NozzleMaterial.hardened : null;
}

/// A nozzle's flow type, by the two letters a calibration entry files it under
/// (`HS00-0.4`).
enum NozzleFlow {
  standard('HS', 'S'),
  highFlow('HH', 'HF'),
  tpuHighFlow('HU', 'TPU HF'),
  tpu285('HT', 'TPU 2.85'),
  e3dHighFlow('HB', 'E3D HF');

  const NozzleFlow(this.code, this.label);

  final String code;

  /// The web's short mark beside a calibration profile, not translated.
  final String label;
}

/// The rack hotend a K profile's `nozzle_pos` names (16 + rack position), as
/// the printer numbers it from 1; null off the rack.
int? rackHotendNumber(int? nozzlePos) =>
    nozzlePos != null && nozzlePos >= 16 ? nozzlePos - 15 : null;

/// `HH` and `HS` on their first two letters, the rest only as a whole code
/// (`HT01`): the web's `normaliseFlow` (`utils/nozzleFlow.ts`).
final _flowCode = RegExp(r'^(?:H[HS]|H[UTB](?=\d\d|$))');

/// The flow in a nozzle id (`HH00-0.4`) or a nozzle type (`HT01`), null when it
/// names none (`hardened_steel`, an X1C's empty id).
NozzleFlow? nozzleFlowOf(String? raw) {
  final code = _flowCode.stringMatch(raw?.trim().toUpperCase() ?? '');
  return code == null
      ? null
      : NozzleFlow.values.firstWhere((f) => f.code == code);
}

/// The flow a slice's `volume_type` names, null for any other name: the web's
/// `volumeTypeFlow` (`utils/nozzleFlow.ts`). What a position may print is still
/// [highFlowFromName]'s, as in the web's rack picker.
NozzleFlow? nozzleFlowOfVolumeType(String? volumeType) =>
    switch (volumeType?.trim().toLowerCase()) {
      'standard' => NozzleFlow.standard,
      'high flow' => NozzleFlow.highFlow,
      'tpu high flow' => NozzleFlow.tpuHighFlow,
      'tpu285' => NozzleFlow.tpu285,
      'e3d high flow' => NozzleFlow.e3dHighFlow,
      _ => null,
    };

/// The same answer from the slicer's spelling of the property (`High Flow` /
/// `Standard`), which is the form a filament group states it in.
bool? highFlowFromName(String? name) {
  final value = name?.trim().toLowerCase() ?? '';
  return value.isEmpty ? null : value.startsWith('high flow');
}

/// A nozzle diameter as one number rather than two spellings: the slicer pads
/// it (`0.40`) and the printer does not (`0.4`), and a row showing both next to
/// each other reads as two different nozzles. Anything unparseable is passed
/// through untouched.
String nozzleDiameterLabel(String? raw) {
  final text = raw?.trim() ?? '';
  final value = double.tryParse(text);
  if (value == null) return text;
  return trimFixedZeros(value.toStringAsFixed(2));
}
