import 'package:app_util/app_util.dart';
import 'package:json_annotation/json_annotation.dart';

import 'liveview_camera.dart';
import 'printer_provider.dart';
import 'printer_provider_options.dart';
import 'wled_config.dart';

part 'printer.g.dart';

/// Printer configuration from `GET /printers` (PrinterResponse).
/// Defensive parsing: all except id/name are nullable, unknown keys ignored — API
/// is young and evolving.
@JsonSerializable(createToJson: false, fieldRename: FieldRename.snake)
class Printer {
  const Printer({
    required this.id,
    required this.name,
    this.model,
    this.ipAddress,
    this.location,
    this.isActive,
    this.serialNumber,
    this.nozzleCount,
    this.autoArchive,
    this.wearCostPerHour,
    this.abrasiveWearCostPerHour,
    this.dispatchPriority,
    this.requirePlateClear,
    this.plateCapacity,
    this.platesRemaining,
    this.plateChangerShowCount = true,
    this.servedKeys = const {},
    this.wledConfig,
    this.provider = PrinterProvider.bambu,
    this.apiUrl,
    this.providerOptions,
    this.powerWatts,
    this.hasExternalCamera = false,
    this.customImageFilename,
    this.detectionCamera,
    this.detectionCameraAtPrintStart,
    this.plateDetectionEnabled = false,
  });

  factory Printer.fromJson(Map<String, dynamic> json) =>
      _$PrinterFromJson(json);

  final int id;
  final String name;
  final String? model;
  final String? ipAddress;
  final String? location;
  final bool? isActive;

  /// Hashed into the tag bambuddy links a spool without RFID by
  /// (`fallbackSpoolTag`).
  final String? serialNumber;

  /// 1 or 2, detected by the server from the printer's reports.
  final int? nozzleCount;

  final bool? autoArchive;

  /// What an hour of printing costs this printer in wear (#694); null = off.
  final double? wearCostPerHour;

  /// The rate for the abrasive share of a print's filament (CF/GF, #3911); null =
  /// the normal rate covers it.
  final double? abrasiveWearCostPerHour;

  /// Place in the pick order of "Any model" jobs when that order is
  /// `priority` (#2915): lowest first, null last.
  final int? dispatchPriority;

  /// This printer's own answer to the app-wide **Require plate clear** setting
  /// (#2860): true or false decides for it, null follows the setting.
  final bool? requirePlateClear;

  /// How many plates the printer's plate changer holds (#3575); null = no
  /// changer, so nothing is counted.
  final int? plateCapacity;

  /// Plates left in it. Null with a [plateCapacity] set reads as empty, the
  /// same fail-safe the server's scheduler uses.
  final int? platesRemaining;

  /// Whether the card shows the count; an empty changer is shown regardless.
  @JsonKey(defaultValue: true)
  final bool plateChangerShowCount;

  /// Every key the server sent for this printer, null values included. A field
  /// that landed in a later release is a silent drop on an older server — a
  /// `PATCH` takes it and keeps nothing — so its key being here is the only
  /// proof the server knows it. Read through the getters below.
  @JsonKey(readValue: _keysOf)
  final Set<String> servedKeys;

  /// `wear_cost_per_hour` (#694) is sent, null or not, from 1.2.6.
  bool get servesWearCost => servedKeys.contains(PrinterKey.wearCostPerHour);

  /// `abrasive_wear_cost_per_hour` (#3911) is sent, null or not, once the server
  /// has it.
  bool get servesAbrasiveWearCost =>
      servedKeys.contains(PrinterKey.abrasiveWearCostPerHour);

  /// `dispatch_priority` (#2915) is sent, null or not, from 1.3.2.
  bool get servesDispatchPriority =>
      servedKeys.contains(PrinterKey.dispatchPriority);

  /// `require_plate_clear` (#2860) is sent, null or not, from 1.3.3.
  bool get servesRequirePlateClear =>
      servedKeys.contains(PrinterKey.requirePlateClear);

  /// `plate_capacity` (#3575) is sent, null or not, from 1.3.3. Its sibling
  /// fields landed with it.
  bool get servesPlateChanger => servedKeys.contains(PrinterKey.plateCapacity);

  /// `power_watts` is sent, null or not, by a Printbuddy.
  bool get servesPowerWatts => servedKeys.contains(PrinterKey.powerWatts);

  /// `detection_camera` and `detection_camera_at_print_start` (#3870) are sent
  /// once the server has them; both landed together.
  bool get servesDetectionCamera =>
      servedKeys.contains(PrinterKey.detectionCamera);

  /// `plate_detection_enabled` is sent by every server that checks the plate
  /// before a print.
  bool get servesPlateCheck =>
      servedKeys.contains(PrinterKey.plateDetectionEnabled);

  /// Plates left, floored at zero; null where nothing is counted. A capacity
  /// below 1 is no changer: the server refuses to store one, but a row read back
  /// is not checked, and `clamp` throws on an upper bound under the lower.
  int? get platesLeft {
    final capacity = plateCapacity;
    return capacity == null || capacity < 1
        ? null
        : (platesRemaining ?? 0).clamp(0, capacity);
  }

  /// What kind of machine this is (`provider`, Printbuddy only). A Bambuddy sends
  /// none and every printer of it is a Bambu, so absent is [PrinterProvider.bambu];
  /// a value this build has never seen is kept, unknown, rather than guessed.
  /// Read what a printer has through `traitsOf`, not from this.
  @JsonKey(fromJson: PrinterProvider.fromWire)
  final PrinterProvider provider;

  /// Where an HTTP provider's firmware is reached (`api_url`): the machine's own
  /// address, as the user typed it. Null for a Bambu, which is reached by
  /// [ipAddress] over MQTT.
  final String? apiUrl;

  /// `host[:port]` of [apiUrl], for a title or a line of text: the URL may carry
  /// a login (`http://user:pass@host`), which the server stores and returns as it
  /// was typed. The URL itself is shown only in the editor that changes it.
  String? get apiAddress => addressOfUrl(apiUrl);

  /// The provider's own settings (`provider_options`), JSON text as stored: a
  /// PrusaLink keeps its user name and modes here. Not a secret (the server
  /// returns it to every reader and takes it back on `PATCH`), so the editor
  /// changes keys in it and leaves the others as they were
  /// ([withProviderOption]).
  final String? providerOptions;

  /// Average draw while printing, in watts (`power_watts`), for the energy
  /// estimate. Null = not set.
  @JsonKey(fromJson: toDoubleOrNull)
  final double? powerWatts;

  /// A camera was set up for this machine by hand: `external_camera_enabled` with
  /// a URL behind it, which is how the web decides a Klipper or an OctoPrint has
  /// one (`printerCamera.ts`). Only the fact is kept, never the URL: the server
  /// returns it as typed, with any `user:pass@` in it.
  @JsonKey(readValue: _externalCameraOf)
  final bool hasExternalCamera;

  /// The file name of the picture the user chose for this printer
  /// (`custom_image_filename`), or null for the model's own.
  final String? customImageFilename;

  /// The camera failure detection reads on a printer with two; null = chamber.
  @JsonKey(fromJson: LiveviewCamera.fromWire)
  final LiveviewCamera? detectionCamera;

  /// Whether the live view is put on [detectionCamera] when a print starts.
  final bool? detectionCameraAtPrintStart;

  /// Whether the server checks that the plate is empty when a print starts, and
  /// pauses the print when it is not.
  @JsonKey(defaultValue: false)
  final bool plateDetectionEnabled;

  /// Null both for a printer with no WLED mapping and for a server older than
  /// it; `PrintersRepository.wledCapability` tells the two apart.
  @JsonKey(fromJson: _wledFromJson)
  final WledConfig? wledConfig;
}

WledConfig? _wledFromJson(Object? json) =>
    json is Map<String, dynamic> ? WledConfig.fromJson(json) : null;

Object? _externalCameraOf(Map<dynamic, dynamic> json, String _) {
  final url = json['external_camera_url'];
  return json['external_camera_enabled'] == true &&
      url is String &&
      url.trim().isNotEmpty;
}

Object? _keysOf(Map<dynamic, dynamic> json, String _) =>
    json.keys.cast<String>().toList();

/// Wire keys the editor sends only to a server that served them back: a row's
/// [Printer.servedKeys] says which, and [PrinterUpdate.served] carries it over.
abstract final class PrinterKey {
  static const wearCostPerHour = 'wear_cost_per_hour';
  static const abrasiveWearCostPerHour = 'abrasive_wear_cost_per_hour';
  static const dispatchPriority = 'dispatch_priority';
  static const requirePlateClear = 'require_plate_clear';
  static const plateCapacity = 'plate_capacity';
  static const plateChangerShowCount = 'plate_changer_show_count';
  static const powerWatts = 'power_watts';
  static const detectionCamera = 'detection_camera';
  static const detectionCameraAtPrintStart = 'detection_camera_at_print_start';
  static const plateDetectionEnabled = 'plate_detection_enabled';

  /// Sent only: every server up to 1.4.2b1 answers null for it whatever is
  /// saved, so the area is read from the check (`PlateCheck.area`).
  static const plateDetectionRoi = 'plate_detection_roi';
  static const plateDetectionRoiBirdseye = 'plate_detection_roi_birdseye';
}

/// The distinct models of [printers], sorted, spelled exactly as the server
/// stores them: `target_model` and a pipeline's printer class are matched
/// against `Printer.model` with plain equality, so a normalised value would
/// match nothing.
List<String> distinctPrinterModels(Iterable<Printer> printers) => {
  for (final p in printers)
    if (p.model != null && p.model!.isNotEmpty) p.model!,
}.toList()..sort();
