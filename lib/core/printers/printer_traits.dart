/// What a printer has, decided in one place (docs/20-printbuddy-support.md §4.3).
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
    required this.canSetSpeed,
    required this.canSkipObjects,
    required this.canSendGcode,
    required this.canSetNozzleTemp,
    required this.canSetBedTemp,
    required this.canSetFan,
    required this.hasCamera,
    required this.canBrowseFiles,
    required this.canDownloadFiles,
    required this.canDeleteFiles,
    required this.canUploadFiles,
    required this.canStartFromStorage,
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

  // What the server's own route can do for this provider, read off the route
  // (`printbuddy/routes/printers.py`) and the provider's client, and measured on
  // a Klipper and an OctoPrint (docs/10-server-contract-traps.md, "Controls on a
  // Klipper and an OctoPrint"). A control the route answers with a bare 500, for
  // want of a method on the client, is not offered.

  /// `print-speed`: Bambu's four levels. The other clients have no such method
  /// (`AttributeError`, a bare 500).
  final bool canSetSpeed;

  /// `print/objects` and `skip-objects`: the object list is a Bambu's
  /// (`skipped_objects` on its state), a bare 500 on the others.
  final bool canSkipObjects;

  /// The provider takes raw G-code, which is what every jog, home, extrude and
  /// the stepper release are made of. Not an Elegoo.
  final bool canSendGcode;

  /// A nozzle temperature can be set (`temperature/nozzle`).
  final bool canSetNozzleTemp;

  /// A bed temperature can be set (`temperature/bed`).
  final bool canSetBedTemp;

  /// The part-cooling fan can be set (`fan-speed`): the client has a
  /// `set_fan_speed`, which PrusaLink and Prusa Connect lack.
  final bool canSetFan;

  /// The camera button has something behind it. The web's rule
  /// (`printerCamera.ts`, `canOpenPrinterCamera`): a Bambu has its own, an Elegoo
  /// has the stream it serves once connected, any other machine only the camera
  /// somebody set up for it. [hasCameraOf] is the same rule for a caller that has
  /// no whole printer to hand.
  final bool hasCamera;

  // The printer's own storage, as `printers.py` reaches it for each provider
  // (`list_files`, `download_file`, `delete_file` of `printer_providers/*.py`)
  // and as measured on a Klipper and an OctoPrint (docs/10-server-contract-traps.md,
  // "Files on a Klipper and an OctoPrint"). A Prusa Connect's client lists
  // nothing and refuses the rest; an Elegoo's has no download or delete.

  /// The storage can be listed (`files`).
  final bool canBrowseFiles;

  /// A file can be fetched (`files/download`). Where the client has none, the
  /// route is a 404 for a file that is there.
  final bool canDownloadFiles;

  /// A file can be removed (`DELETE files`). A Moonraker is **not** among them:
  /// Printbuddy posts to `server/files/delete_file`, which Moonraker does not
  /// have (its route is `DELETE /server/files/{root}/{path}`), so the server
  /// answers a bare 500, on a real Klipper as on the stand-in.
  final bool canDeleteFiles;

  /// A file can be sent to the printer's storage (`files/upload`, Printbuddy's).
  /// Not a Prusa Connect (its client refuses) and not an Elegoo (its
  /// `upload_file` takes no `storage`, which the route passes: a `TypeError`).
  final bool canUploadFiles;

  /// A file on the printer's storage can be printed (`files/start`). Not a Prusa
  /// Connect, whose `start_print` is a plain `False`.
  final bool canStartFromStorage;

  /// Whether [fan] ('part', 'aux', 'aux2', 'chamber') can be set. A Bambu's four
  /// are; for any other provider only the part-cooling fan has been measured
  /// to take it, and `aux2` is a 400 there.
  bool canSetFanOf(String fan) =>
      canSetFan && (provider.isBambu || fan == 'part');
}

/// See [PrinterTraits.hasCamera]. An unknown provider has only what was set up.
bool hasCameraOf(
  PrinterProvider provider, {
  required bool externalCamera,
  bool? connected,
}) =>
    provider.isBambu ||
    externalCamera ||
    (provider == PrinterProvider.elegooSdcp && connected == true);

/// Providers whose client has the method each route calls, from
/// `printer_providers/*.py` (the Bambu client has them all).
const _gcodeProviders = {
  'bambu',
  'klipper',
  'mainsail',
  'fluidd',
  'octoprint',
  'prusalink',
  'prusaconnect',
};
const _downloadProviders = {
  'bambu',
  'klipper',
  'mainsail',
  'fluidd',
  'octoprint',
  'prusalink',
};
const _uploadProviders = {
  'bambu',
  'klipper',
  'mainsail',
  'fluidd',
  'octoprint',
  'prusalink',
};
const _startProviders = {
  'bambu',
  'klipper',
  'mainsail',
  'fluidd',
  'octoprint',
  'prusalink',
  'elegoo_sdcp',
};
const _deleteProviders = {'bambu', 'octoprint', 'prusalink'};
const _fanProviders = {
  'bambu',
  'klipper',
  'mainsail',
  'fluidd',
  'octoprint',
  'elegoo_sdcp',
};
const _temperatureProviders = {
  'bambu',
  'klipper',
  'mainsail',
  'fluidd',
  'octoprint',
  'prusalink',
  'prusaconnect',
};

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
    canSetSpeed: provider.isBambu,
    canSkipObjects: provider.isBambu,
    canSendGcode: _gcodeProviders.contains(provider.id),
    canSetNozzleTemp: _temperatureProviders.contains(provider.id),
    canSetBedTemp: _temperatureProviders.contains(provider.id),
    canSetFan: _fanProviders.contains(provider.id),
    canBrowseFiles: provider.id != 'prusaconnect',
    canDownloadFiles: _downloadProviders.contains(provider.id),
    canDeleteFiles: _deleteProviders.contains(provider.id),
    canUploadFiles: _uploadProviders.contains(provider.id),
    canStartFromStorage: _startProviders.contains(provider.id),
    hasCamera: hasCameraOf(
      provider,
      externalCamera: printer?.hasExternalCamera ?? false,
      connected: status?.connected,
    ),
  );
}

String? _nonBlank(String? value) {
  final trimmed = value?.trim();
  return trimmed == null || trimmed.isEmpty ? null : value;
}
