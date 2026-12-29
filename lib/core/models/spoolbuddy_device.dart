import 'package:app_util/app_util.dart';

import 'json_utils.dart';

/// A SpoolBuddy kiosk as `GET /spoolbuddy/devices` sends it (`DeviceResponse`,
/// `schemas/spoolbuddy.py`), reduced to what a settings screen needs.
class SpoolBuddyDevice {
  const SpoolBuddyDevice({
    required this.deviceId,
    this.hostname = '',
    this.online = false,
    this.lastSeen,
    this.scanStartWeight,
  });

  factory SpoolBuddyDevice.fromJson(Map<String, dynamic> json) =>
      SpoolBuddyDevice(
        deviceId: toStringOrNull(json['device_id']) ?? '',
        hostname: toStringOrNull(json['hostname']) ?? '',
        online: toBoolOrFalse(json['online']),
        lastSeen: dateTimeFromJson(json['last_seen']),
        scanStartWeight: toIntOrNull(json['scan_start_weight']),
      );

  final String deviceId;
  final String hostname;
  final bool online;
  final DateTime? lastSeen;

  /// The weight in grams from which the kiosk looks for a tag (#4078). `null`
  /// from a server without the setting, which also lacks the write route.
  final int? scanStartWeight;

  SpoolBuddyDevice withScanStartWeight(int grams) => SpoolBuddyDevice(
    deviceId: deviceId,
    hostname: hostname,
    online: online,
    lastSeen: lastSeen,
    scanStartWeight: grams,
  );
}
