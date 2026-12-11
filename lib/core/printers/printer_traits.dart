/// What a printer has, decided in one place (docs/printbuddy-support.md §4.3).
///
/// Hardware gating used to be the model name looked up in a Bambu table, which is
/// right while every printer is a Bambu and wrong for a Klipper box whose `model`
/// is free text. The answer now comes from what the machine *said* first (its
/// payload), then from what its provider is, and only for a Bambu from its model:
/// a Voron called "P1S" is not a P1S.
///
/// Pure and cheap: build it where a screen needs it.
library;

import '../models/printer.dart';
import '../models/printer_capabilities.dart';
import '../models/printer_provider.dart';
import '../models/printer_status.dart';

final class PrinterTraits {
  const PrinterTraits({
    required this.provider,
    required this.bambuModel,
    required this.hasAms,
    required this.hasHms,
    required this.hasAirduct,
    required this.dualNozzle,
    required this.bedSlinger,
    required this.hasChamberHeater,
    required this.hasChamberLight,
    required this.hasDoorSensor,
    required this.usesToolSlots,
    required this.hasZOffset,
  });

  final PrinterProvider provider;

  /// The model name where it is a Bambu's, `null` for any other machine: what a
  /// screen hands to the model-keyed helpers (`supportsAirduct`, `hasDualNozzle`,
  /// the movement sheet) so a free-text model is never looked up in the Bambu
  /// table.
  final String? bambuModel;

  /// Filament units reported in the payload — never inferred from the provider: a
  /// Snapmaker U1 reports its feeders there.
  final bool hasAms;

  /// Whether a fault list is worth a place on the card at all: a Bambu always, any
  /// other machine only once it has reported one.
  final bool hasHms;

  /// The model's airduct flap (a Bambu's table row).
  final bool hasAirduct;

  /// Two nozzles (a Bambu's table row).
  final bool dualNozzle;

  /// The Z axis moves the toolhead (A1 family, A2L), rather than the plate.
  final bool bedSlinger;

  /// An active chamber heater: what the machine reports, Bambu's rule or the
  /// provider's own detection.
  final bool hasChamberHeater;

  /// A chamber light. What the machine says when it says (`chamber_light_supported`,
  /// where `null` is "the provider does not say", not `false`); otherwise a Bambu
  /// has one and nothing else is assumed to.
  final bool hasChamberLight;

  /// Whether `door_open` means anything. Printbuddy sends a constant `false` for
  /// every machine; only a Bambu has a door sensor to report.
  final bool hasDoorSensor;

  /// A multi-tool Klipper's `tool_slots`.
  final bool usesToolSlots;

  /// The machine reports a Z offset (Moonraker).
  final bool hasZOffset;
}

/// [printer] and [status] may each be unknown (a row before its first status, a
/// frame before the list); what is unknown answers conservatively.
PrinterTraits traitsOf(Printer? printer, PrinterStatus? status) {
  final provider = printer?.provider ?? PrinterProvider.bambu;
  // The Bambu table is looked up only for a Bambu: a free-text model of any
  // other machine is never matched against it. The row's model first, as the
  // cards always read it (the row always names it; a frame does only once the
  // socket is up, and may carry an internal code); a blank one is none.
  final bambuModel = provider.isBambu
      ? (_nonBlank(printer?.model) ?? _nonBlank(status?.model))
      : null;
  return PrinterTraits(
    provider: provider,
    bambuModel: bambuModel,
    hasAms: (status?.ams ?? const []).isNotEmpty,
    hasHms: provider.isBambu || (status?.hmsErrors ?? const []).isNotEmpty,
    hasAirduct: supportsAirduct(bambuModel),
    dualNozzle: hasDualNozzle(bambuModel),
    bedSlinger: isBedSlinger(bambuModel),
    hasChamberHeater:
        status?.supportsChamberHeater == true ||
        status?.chamberHeaterSupported == true,
    hasChamberLight: status?.chamberLightSupported ?? provider.isBambu,
    hasDoorSensor: provider.isBambu,
    usesToolSlots: (status?.toolSlots ?? const []).isNotEmpty,
    hasZOffset: status?.zOffset != null,
  );
}

String? _nonBlank(String? value) {
  final trimmed = value?.trim();
  return trimmed == null || trimmed.isEmpty ? null : value;
}
