import 'printer.dart' show PrinterKey;

/// Request body for `POST /printers/` (PrinterCreate). Write-only shape — the
/// server tests the MQTT connection with these before persisting, so a wrong
/// access code / IP is rejected instead of creating a dead printer row.
///
/// Hand-written [toJson] (no codegen): optional nulls are omitted so the server
/// applies its own defaults.
class PrinterCreate {
  const PrinterCreate({
    required this.name,
    required this.serialNumber,
    required this.ipAddress,
    required this.accessCode,
    this.model,
    this.location,
    this.autoArchive = true,
  });

  final String name;
  final String serialNumber;
  final String ipAddress;
  final String accessCode;
  final String? model;
  final String? location;

  /// Auto-archive completed prints (server default is true).
  final bool autoArchive;

  Map<String, dynamic> toJson() => {
    'name': name,
    'serial_number': serialNumber,
    'ip_address': ipAddress,
    'access_code': accessCode,
    'auto_archive': autoArchive,
    if (model != null && model!.isNotEmpty) 'model': model,
    if (location != null && location!.isNotEmpty) 'location': location,
  };
}

/// Request body for `PATCH /printers/{id}` (PrinterUpdate), shaped like the
/// web's edit dialog sends it (`EditPrinterModal.doSave`): every field each
/// time, the access code only when one was typed.
class PrinterUpdate {
  const PrinterUpdate({
    required this.name,
    required this.ipAddress,
    required this.autoArchive,
    required this.isActive,
    required this.location,
    this.accessCode,
    this.model,
    this.wearCostPerHour,
    this.dispatchPriority,
    this.requirePlateClear,
    this.plateCapacity,
    this.plateChangerShowCount = true,
    this.served = const {},
  });

  final String name;
  final String ipAddress;
  final bool autoArchive;

  /// False puts the printer in maintenance mode (#1476).
  final bool isActive;
  final String? accessCode;
  final String? model;
  final String? location;

  /// Null or 0 turns wear cost off, as the web sends it.
  final double? wearCostPerHour;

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

  Map<String, dynamic> toJson() => {
    'name': name,
    'ip_address': ipAddress,
    'auto_archive': autoArchive,
    'is_active': isActive,
    // Null clears it. The web leaves the key out instead, so its "not set"
    // keeps the old model; here it does what it says (user's call).
    'model': (model == null || model!.isEmpty) ? null : model,
    // Always sent, as the web does: null or empty clears it.
    'location': (location == null || location!.isEmpty) ? null : location,
    if (accessCode != null && accessCode!.isNotEmpty) 'access_code': accessCode,
    if (served.contains(PrinterKey.wearCostPerHour))
      PrinterKey.wearCostPerHour: (wearCostPerHour ?? 0) > 0
          ? wearCostPerHour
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
