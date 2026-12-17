/// How the filament mapping names a slot and judges a rack pick — shared by the
/// phone's sheet and the watch's screen.
library;

import 'package:collection/collection.dart';

import '../../core/ams/color_names.dart';
import '../../core/ams/filament_mapping.dart';
import '../../core/ams/filament_scope.dart';
import '../../core/models/external_slot.dart';
import '../../core/models/filament_requirement.dart';
import '../../core/models/printer_status.dart';
import '../../core/printers/nozzle_rack.dart';
import '../../data/printers_repository.dart';
import '../../l10n/app_localizations.dart';
import '../common/color_catalog.dart';

class SlotOptions {
  const SlotOptions({
    required this.l10n,
    required this.catalog,
    required this.spools,
    required this.status,
    required this.inletOf,
    this.externalNames,
  });

  final AppLocalizations l10n;
  final ColorCatalog catalog;

  /// The inventory's spools bound to slots, by global tray id.
  final Map<int, SlotSpool> spools;

  /// Where a slot's printed name comes from (`A1`, `B1-A`).
  final PrinterStatus? status;
  final String? Function(int amsId) inletOf;

  /// The names the user gave the printer's external inputs (#3874); none on the
  /// watch, which does not read them.
  final ExternalSlotSettings? externalNames;

  /// The slot as printed on the machine, and "External" for the one holder of
  /// a single-nozzle printer.
  String slotOf(LoadedFilament f) =>
      mappingSlotLabel(f, status, names: externalNames) ??
      l10n.mappingExternalSpool;

  /// The bound spool's own colour name, else the catalogue's for what the
  /// slot reports.
  String colorOf(LoadedFilament f) {
    final bound = spools[f.globalTrayId]?.colorName;
    if (bound != null && bound.isNotEmpty) return bound;
    return colorDisplayName(
      l10n,
      catalog,
      f.color,
      material: f.traySubBrands.isEmpty ? null : f.traySubBrands,
    );
  }

  /// What the slot holds: the bound spool's name, as the web does
  /// (`overrideSlotMaterials`), else what the slot reports.
  String filamentOf(LoadedFilament f) =>
      spools[f.globalTrayId]?.name ??
      (f.traySubBrands.isNotEmpty ? f.traySubBrands : f.type);

  /// `A1: Bambu PLA Basic (Jade White)`.
  String labelOf(LoadedFilament f) =>
      '${slotOf(f)}: ${filamentOf(f)} (${colorOf(f)})';

  /// `[L]`/`[R]` for the Filament Track Switch inlet a slot's AMS feeds —
  /// In-A reads as L, In-B as R, as the printer card letters them.
  String? inletBadge(LoadedFilament f) {
    if (f.isExternal) return null;
    return switch (inletOf(f.amsId)) {
      'A' => '[L]',
      'B' => '[R]',
      _ => null,
    };
  }
}

/// The loaded slot that only the user's rules keep [c] off (#3522): the one
/// picked for it, or, with none picked, one holding the right type.
LoadedFilament? blockedTrayFor(
  FilamentComparison c,
  List<LoadedFilament> loaded,
  PrinterStatus? status,
) {
  final pick = c.loaded;
  if (pick != null) return pick.blocked ? pick : null;
  // A slot on the other nozzle would not print it under any rules.
  final nozzle = (status?.filaSwitch?.installed ?? false)
      ? null
      : c.requirement.nozzleId;
  return loaded
      .where(
        (f) =>
            f.blocked &&
            (nozzle == null || f.extruderId == nozzle) &&
            filamentTypesCompatible(f.type, c.requirement.type),
      )
      .firstOrNull;
}

String blockedSlotText(AppLocalizations l10n, LoadedFilament f) =>
    l10n.filamentBlockedSlot(filamentName(f.type, f.trayInfoIdx));

/// How bad a mapping's finding is; each screen picks its own ink for it.
enum MappingSeverity { warning, danger }

/// What the mapping says as a whole, worst first. A slot the user's rules keep
/// out outranks "type not found": over a row that says blocked it would be
/// untrue.
enum MappingVerdict {
  blocked(MappingSeverity.danger),
  typeNotFound(MappingSeverity.danger),
  colorMismatch(MappingSeverity.warning),
  ready(null);

  const MappingVerdict(this.severity);

  /// Null when there is nothing to warn about.
  final MappingSeverity? severity;

  String text(AppLocalizations l10n) => switch (this) {
    blocked => l10n.mappingStatusBlocked,
    typeNotFound => l10n.mappingStatusTypeNotFound,
    colorMismatch => l10n.mappingStatusColorMismatch,
    ready => l10n.mappingStatusReady,
  };
}

/// The summary line over a mapping. [filamentBlocked] is whether a required
/// filament is refused outright by the policies (`blockedFilaments`).
MappingVerdict mappingVerdict(
  List<FilamentComparison> comparison, {
  required bool filamentBlocked,
  required List<LoadedFilament> loaded,
  required PrinterStatus? status,
}) {
  if (filamentBlocked ||
      comparison.any(
        (c) => c.loaded == null && blockedTrayFor(c, loaded, status) != null,
      )) {
    return MappingVerdict.blocked;
  }
  if (comparison.any((c) => c.status == FilamentMatch.mismatch)) {
    return MappingVerdict.typeNotFound;
  }
  if (comparison.any((c) => c.status == FilamentMatch.typeOnly)) {
    return MappingVerdict.colorMismatch;
  }
  return MappingVerdict.ready;
}

/// What one row of the mapping warns about, or null when it is fine. A blocked
/// slot outranks the match: the server picks another for it, and "not loaded"
/// would be untrue. [needs] and [uses] are the colour names the row shows.
({String text, MappingSeverity severity})? mappingRowNote(
  AppLocalizations l10n,
  FilamentComparison c,
  List<LoadedFilament> loaded,
  PrinterStatus? status, {
  required String needs,
  required String uses,
}) {
  final refused = blockedTrayFor(c, loaded, status);
  if (refused != null) {
    return (
      text: blockedSlotText(l10n, refused),
      severity: MappingSeverity.danger,
    );
  }
  return switch (c.status) {
    FilamentMatch.match => null,
    FilamentMatch.typeOnly => (
      text: l10n.mappingSameTypeOtherColor(needs, uses),
      severity: MappingSeverity.warning,
    ),
    FilamentMatch.mismatch => (
      text: l10n.mappingTypeNotLoaded,
      severity: MappingSeverity.danger,
    ),
  };
}

/// `ftsInletForAms`: the inlet an AMS is plumbed into, when a Filament Track
/// Switch is fitted.
String? Function(int amsId) mappingInletOf(PrinterStatus? status) => (amsId) {
  if (!(status?.filaSwitch?.installed ?? false)) return null;
  return status?.amsSwitchInlet?[amsId];
};

/// What the mapping needs to say about rack positions: the live rack by
/// position, the plate's filament groups, and the position each rack-bound
/// group prints from.
typedef MappingRack = ({
  Map<int, NozzleRackSlot> byPosition,
  Map<int, RackGroup> groups,
  Map<int, int> positions,
});

/// `hasRack` and `effectiveRackChoice` (`FilamentMapping.tsx`, #1784): a rack
/// is offered when the printer reports one and the plate binds a group to it,
/// and each group shows the position the server would give it around [picks] —
/// or the picks as they stand, when those cannot all be placed.
MappingRack? mappingRackOf(
  PrinterStatus? status,
  List<FilamentComparison> comparison,
  Map<int, int> picks,
) {
  final slots = status?.nozzleRack;
  final groups = <int, RackGroup>{
    for (final c in comparison)
      if ((c.requirement.groupId, c.requirement.group) case (
        final id?,
        final group?,
      ))
        id: group,
  };
  final hasRack = slots?.any((s) => (s.id ?? 0) >= 16) ?? false;
  if (!hasRack || !groups.values.any((g) => g.onRack)) return null;
  return (
    byPosition: rackByPosition(slots),
    groups: groups,
    positions: autoAssignRackPositions(slots, groups, picks) ?? picks,
  );
}

bool rackPositionFits(MappingRack rack, int position, RackGroup group) {
  final slot = rack.byPosition[position];
  return slot != null &&
      rackSlotFits(
        slot,
        diameter: group.nozzleDiameter,
        volumeType: group.volumeType,
      );
}

/// A nozzle as the rack rows name it: `0.4 High flow`. The flow type is
/// dropped when nothing states it, rather than guessed at standard.
String rackNozzleLabel(
  AppLocalizations l10n, {
  required String? diameter,
  required bool? highFlow,
}) {
  final flow = switch (highFlow) {
    true => l10n.nozzleFlowHigh,
    false => l10n.nozzleFlowStandard,
    null => '',
  };
  return [
    nozzleDiameterLabel(diameter),
    flow,
  ].where((part) => part.isNotEmpty).join(' ');
}

/// What a rack group's position has wrong with it: a stored pick that no longer
/// fits, or no position that would.
({String text, bool blocking})? mappingRackWarning(
  AppLocalizations l10n,
  MappingRack rack,
  int groupId,
  RackGroup group,
  Map<int, int> picks,
) {
  final picked = picks[groupId];
  if (picked != null && !rackPositionFits(rack, picked, group)) {
    return (text: l10n.queueEditRackPickStale, blocking: true);
  }
  if (rackPositions.any((p) => rackPositionFits(rack, p, group))) return null;
  return (
    text: l10n.queueEditRackNoFit(
      rackNozzleLabel(
        l10n,
        diameter: group.nozzleDiameter,
        highFlow: highFlowFromName(group.volumeType),
      ),
    ),
    blocking: false,
  );
}
