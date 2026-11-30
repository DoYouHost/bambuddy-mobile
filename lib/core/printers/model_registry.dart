/// Every printer model the app tells apart, one row each: the codes it goes by
/// and what sets it apart. A new model is a new row, so none of its traits can
/// be left to a table nobody opened.
///
/// Each trait mirrors a table of its own in the server or the web, named at the
/// field. Codes are the server's `PRINTER_MODEL_ID_MAP`
/// (`backend/app/utils/printer_models.py`) and the web's `mapModelCode`
/// (`frontend/src/utils/printerModel.ts`), which also knows `BL-P003`.
library;

import '../ams/slot_addressing.dart';

/// What a model's enclosure fan (big fan 2) is.
enum EnclosureFan {
  /// Built in, and called the chamber fan.
  chamber,

  /// Built in, and called the exhaust fan.
  exhaust,

  /// The External Exhaust Fan kit: an accessory a printer may not have.
  exhaustKit,
}

class PrinterModelSpec {
  const PrinterModelSpec(
    this.name, {
    this.codes = const [],
    this.aliases = const [],
    this.chamberHeater = false,
    this.airduct = false,
    this.fan = EnclosureFan.chamber,
    this.dualNozzle = false,
    this.bedSlinger = false,
    this.rackAms,
  });

  /// The short name the add form stores.
  final String name;

  /// The internal codes SSDP, MQTT and `slice_info.config` carry.
  final List<String> codes;

  /// Other spellings of the name, as a 3MF writes them.
  final List<String> aliases;

  /// An active chamber heater, which responds to M141. The temperature sensor
  /// is more widespread (X1C, P2S), and those ignore M141. The server's
  /// `CHAMBER_HEATER_MODELS` also names the X1E, which the app does not offer
  /// a target on.
  final bool chamberHeater;

  /// A cooling/heating airduct flap (`CHAMBER_AIRDUCT_MODELS`). Not the heater
  /// set: the P2S and P3C have the flap and no heater.
  final bool airduct;

  /// `EXHAUST_FAN_LABEL_MODELS` for the name, `MODELS_WITH_EXHAUST_KIT`
  /// (`PrintersPage.tsx`) for the kit.
  final EnclosureFan fan;

  /// Two nozzles (`DUAL_NOZZLE_MODELS`): the nozzle offset calibration option.
  final bool dualNozzle;

  /// The Z axis carries the toolhead rather than the plate
  /// (`frontend/src/utils/bedSlinger.ts`). Named one by one: a wrong answer
  /// points a jog arrow at the plate.
  final bool bedSlinger;

  /// The [AmsType] of the rack AMS the model comes with, which also makes it a
  /// rack printer (`RACK_PRINTER_MODELS`, `trayIds.ts`).
  final int? rackAms;
}

const printerModels = [
  PrinterModelSpec('X1', codes: ['BL-P002']),
  PrinterModelSpec('X1C', codes: ['BL-P001'], aliases: ['X1 Carbon']),
  PrinterModelSpec('X1E', codes: ['C13', 'BL-P003']),
  PrinterModelSpec('P1P', codes: ['C11']),
  PrinterModelSpec('P1S', codes: ['C12']),
  PrinterModelSpec(
    'P2S',
    codes: ['N7'],
    airduct: true,
    fan: EnclosureFan.exhaustKit,
  ),
  PrinterModelSpec(
    'P3C',
    codes: ['N11'],
    airduct: true,
    fan: EnclosureFan.exhaust,
    rackAms: AmsType.zmultiB,
  ),
  PrinterModelSpec('A1', codes: ['N2S', 'A11'], bedSlinger: true),
  // "A1M" is the cloud's short code (#1649), not one the printer announces.
  PrinterModelSpec(
    'A1 Mini',
    codes: ['N1', 'A12', 'A04'],
    aliases: ['A1M'],
    bedSlinger: true,
  ),
  PrinterModelSpec('A2L', codes: ['N9'], bedSlinger: true),
  PrinterModelSpec(
    'H2D',
    codes: ['O1D'],
    chamberHeater: true,
    airduct: true,
    fan: EnclosureFan.exhaust,
    dualNozzle: true,
  ),
  PrinterModelSpec(
    'H2D Pro',
    codes: ['O1E', 'O2D'],
    chamberHeater: true,
    airduct: true,
    fan: EnclosureFan.exhaust,
    dualNozzle: true,
  ),
  PrinterModelSpec(
    'H2C',
    codes: ['O1C', 'O1C2'],
    chamberHeater: true,
    airduct: true,
    fan: EnclosureFan.exhaust,
    dualNozzle: true,
  ),
  PrinterModelSpec(
    'H2S',
    codes: ['O1S'],
    chamberHeater: true,
    airduct: true,
    fan: EnclosureFan.exhaust,
  ),
  PrinterModelSpec(
    'H3C',
    codes: ['N10'],
    chamberHeater: true,
    airduct: true,
    fan: EnclosureFan.exhaust,
    rackAms: AmsType.zmultiA,
  ),
  PrinterModelSpec(
    'X2D',
    codes: ['N6'],
    chamberHeater: true,
    airduct: true,
    fan: EnclosureFan.exhaustKit,
    dualNozzle: true,
  ),
];

/// A model name reduced to what tells it from another: upper case, without
/// spaces, dashes and underscores. The server strips the spaces
/// (`_normalize_model`, #3335) and the web the dashes too: a printer is stored
/// as "H2D Pro".
String printerModelKey(String model) =>
    model.toUpperCase().replaceAll(RegExp(r'[\s\-_]'), '');

final _byName = {
  for (final spec in printerModels)
    for (final name in [spec.name, ...spec.aliases])
      printerModelKey(name): spec,
};

final _byCode = {
  for (final spec in printerModels)
    for (final code in spec.codes) code: spec,
};

/// The row of [model], by any of its codes or by its name; null for a model the
/// app does not know. A code is matched as written, in either case: `BL-P001`
/// without its hyphen is nothing, as to the server.
PrinterModelSpec? printerModelOf(String? model) => model == null
    ? null
    : _byCode[model.trim().toUpperCase()] ?? _byName[printerModelKey(model)];

/// The model a printer advertises over SSDP is an internal code (`N10`, `O1D`);
/// the add-printer form stores the short name. The web's `mapModelCode`, which
/// it applies when a discovered printer prefills the form and in the discovery
/// list: the code as written, and anything else unchanged.
String mapModelCode(String code) => _byCode[code]?.name ?? code;
