import 'printer.dart' show PrinterKey;
import 'printer_provider.dart';

/// Request body for `POST /printers/` (PrinterCreate). Write-only shape — the
/// server tests the MQTT connection with these before persisting, so a wrong
/// access code / IP is rejected instead of creating a dead printer row.
///
/// Hand-written [toJson] (no codegen): optional nulls are omitted so the server
/// applies its own defaults.
class PrinterCreate {
  const PrinterCreate({
    required this.name,
    required this.ipAddress,
    this.serialNumber = '',
    this.accessCode = '',
    this.model,
    this.location,
    this.autoArchive = true,
    this.provider = PrinterProvider.bambu,
    this.apiUrl,
    this.authToken,
    this.providerOptions,
    this.powerWatts,
  });

  final String name;

  /// What the server stores as the machine's address. A Prusa Connect printer
  /// has no address of its own and keeps its UUID here; an OctoPrint one may
  /// leave it empty, the server takes it from [apiUrl].
  final String ipAddress;

  /// A Bambu's. Any other provider leaves both blank: the server writes a serial
  /// of its own and a placeholder code, and a duplicate serial means the same
  /// address was added before.
  final String serialNumber;
  final String accessCode;
  final String? model;
  final String? location;

  /// Auto-archive completed prints (server default is true).
  final bool autoArchive;

  /// Sent only when it is not a Bambu: a Bambuddy has no such field.
  final PrinterProvider provider;
  final String? apiUrl;

  /// The provider's API key or password. Write-only: the server returns it to
  /// whoever may update the printer, and this app never reads it back
  /// (`printer_secret_guard_test`).
  final String? authToken;
  final String? providerOptions;
  final double? powerWatts;

  Map<String, dynamic> toJson() => {
    'name': name,
    if (ipAddress.isNotEmpty || provider.isBambu) 'ip_address': ipAddress,
    'auto_archive': autoArchive,
    if (provider.isBambu) ...{
      'serial_number': serialNumber,
      'access_code': accessCode,
    } else ...{
      'provider': provider.id,
    },
    if (_has(apiUrl)) 'api_url': apiUrl!.trim(),
    if (_has(authToken)) 'auth_token': authToken,
    if (_has(providerOptions)) 'provider_options': providerOptions,
    if (powerWatts != null) 'power_watts': powerWatts,
    if (model != null && model!.isNotEmpty) 'model': model,
    if (location != null && location!.isNotEmpty) 'location': location,
  };
}

bool _has(String? value) => value != null && value.trim().isNotEmpty;

/// Request body for `PATCH /printers/{id}` (PrinterUpdate), shaped like the
/// web's edit dialog sends it (`EditPrinterModal.doSave`): every field each
/// time, the access code only when one was typed.
class PrinterUpdate {
  const PrinterUpdate({
    required this.name,
    this.ipAddress,
    required this.autoArchive,
    required this.isActive,
    required this.location,
    this.accessCode,
    this.model,
    this.wearCostPerHour,
    this.abrasiveWearCostPerHour,
    this.dispatchPriority,
    this.requirePlateClear,
    this.plateCapacity,
    this.plateChangerShowCount = true,
    this.served = const {},
    this.apiUrl,
    this.clearApiUrl = false,
    this.authToken,
    this.providerOptions,
    this.powerWatts,
  });

  final String name;

  /// Null leaves it: an OctoPrint's follows its URL.
  final String? ipAddress;
  final bool autoArchive;

  /// False puts the printer in maintenance mode (#1476).
  final bool isActive;
  final String? accessCode;
  final String? model;
  final String? location;

  /// Null or 0 turns wear cost off, as the web sends it.
  final double? wearCostPerHour;

  /// The same for the abrasive share of the filament: null or 0 charges it at
  /// [wearCostPerHour], as the web sends it.
  final double? abrasiveWearCostPerHour;

  /// Null clears it; the server accepts 0 to 100000 and answers 422 outside.
  final int? dispatchPriority;

  /// The printer's own plate-clear policy (#2860): null follows the app setting.
  final bool? requirePlateClear;

  /// Plates the changer holds (#3575), 1 to 999; null turns counting off. The
  /// count itself is never sent: the server fills a freshly set capacity and
  /// clamps the count to a lowered one. Send it only when it changed, as the web
  /// does: the server reads a capacity in the body as a reset whenever it holds
  /// no count for the printer (a changer the scheduler treats as empty, not one
  /// counted down to 0), so repeating it on every save can refill it.
  final int? plateCapacity;
  final bool plateChangerShowCount;

  /// The keys to send: the row's `Printer.servedKeys`, less any plate changer
  /// field the edit left as it was. A field from [PrinterKey] is sent only when
  /// its key is in here: an older server takes it and drops it unseen.
  /// Every key in here is sent, null included, and null clears the field: give
  /// each one its current value unless the edit means to clear it.
  final Set<String> served;

  /// Each of these is sent only when set, so an edit that leaves it alone sends
  /// nothing and the server keeps the value. `api_url` in particular: sent
  /// beside a new address it stops the server moving the stored URL to it.
  final String? apiUrl;

  /// Sends `api_url: null`, which puts an optional URL back to the default the
  /// server derives from the address when it connects (`http://host:7125` for a
  /// Moonraker, `http://host` for a PrusaLink). An empty [apiUrl] sends nothing,
  /// so this says it outright.
  final bool clearApiUrl;

  /// Write-only, as on create.
  final String? authToken;
  final String? providerOptions;

  /// Null leaves the value; the key is sent only to a server that served it
  /// ([PrinterKey.powerWatts]), and null there clears it.
  final double? powerWatts;

  Map<String, dynamic> toJson() => {
    'name': name,
    if (ipAddress != null) 'ip_address': ipAddress,
    'auto_archive': autoArchive,
    'is_active': isActive,
    // Null clears it. The web leaves the key out instead, so its "not set"
    // keeps the old model; here it does what it says (user's call).
    'model': (model == null || model!.isEmpty) ? null : model,
    // Always sent, as the web does: null or empty clears it.
    'location': (location == null || location!.isEmpty) ? null : location,
    if (accessCode != null && accessCode!.isNotEmpty) 'access_code': accessCode,
    if (clearApiUrl)
      'api_url': null
    else if (_has(apiUrl))
      'api_url': apiUrl!.trim(),
    if (_has(authToken)) 'auth_token': authToken,
    if (_has(providerOptions)) 'provider_options': providerOptions,
    if (served.contains(PrinterKey.powerWatts))
      PrinterKey.powerWatts: powerWatts,
    if (served.contains(PrinterKey.wearCostPerHour))
      PrinterKey.wearCostPerHour: (wearCostPerHour ?? 0) > 0
          ? wearCostPerHour
          : null,
    if (served.contains(PrinterKey.abrasiveWearCostPerHour))
      PrinterKey.abrasiveWearCostPerHour: (abrasiveWearCostPerHour ?? 0) > 0
          ? abrasiveWearCostPerHour
          : null,
    if (served.contains(PrinterKey.dispatchPriority))
      PrinterKey.dispatchPriority: dispatchPriority?.clamp(
        0,
        maxDispatchPriority,
      ),
    if (served.contains(PrinterKey.requirePlateClear))
      PrinterKey.requirePlateClear: requirePlateClear,
    if (served.contains(PrinterKey.plateCapacity))
      PrinterKey.plateCapacity: plateCapacity?.clamp(1, maxPlateCapacity),
    if (served.contains(PrinterKey.plateChangerShowCount))
      PrinterKey.plateChangerShowCount: plateChangerShowCount,
  };

  /// `PrinterUpdate.plate_capacity`'s `le=999`.
  static const maxPlateCapacity = 999;

  /// `PrinterUpdate.dispatch_priority`'s `le=100000`.
  static const maxDispatchPriority = 100000;
}
