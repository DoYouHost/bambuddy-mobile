// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'printer.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

Printer _$PrinterFromJson(Map<String, dynamic> json) => Printer(
  id: (json['id'] as num).toInt(),
  name: json['name'] as String,
  model: json['model'] as String?,
  ipAddress: json['ip_address'] as String?,
  location: json['location'] as String?,
  isActive: json['is_active'] as bool?,
  serialNumber: json['serial_number'] as String?,
  nozzleCount: (json['nozzle_count'] as num?)?.toInt(),
  autoArchive: json['auto_archive'] as bool?,
  wearCostPerHour: (json['wear_cost_per_hour'] as num?)?.toDouble(),
  abrasiveWearCostPerHour: (json['abrasive_wear_cost_per_hour'] as num?)
      ?.toDouble(),
  dispatchPriority: (json['dispatch_priority'] as num?)?.toInt(),
  requirePlateClear: json['require_plate_clear'] as bool?,
  plateCapacity: (json['plate_capacity'] as num?)?.toInt(),
  platesRemaining: (json['plates_remaining'] as num?)?.toInt(),
  plateChangerShowCount: json['plate_changer_show_count'] as bool? ?? true,
  servedKeys:
      (_keysOf(json, 'served_keys') as List<dynamic>?)
          ?.map((e) => e as String)
          .toSet() ??
      const {},
  wledConfig: _wledFromJson(json['wled_config']),
  provider: json['provider'] == null
      ? PrinterProvider.bambu
      : PrinterProvider.fromWire(json['provider']),
  apiUrl: json['api_url'] as String?,
  providerOptions: json['provider_options'] as String?,
  powerWatts: toDoubleOrNull(json['power_watts']),
  hasExternalCamera:
      _externalCameraOf(json, 'has_external_camera') as bool? ?? false,
  customImageFilename: json['custom_image_filename'] as String?,
  detectionCamera: LiveviewCamera.fromWire(json['detection_camera']),
  detectionCameraAtPrintStart: json['detection_camera_at_print_start'] as bool?,
  plateDetectionEnabled: json['plate_detection_enabled'] as bool? ?? false,
);
