// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'variant_group.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

PrintVariant _$PrintVariantFromJson(Map<String, dynamic> json) => PrintVariant(
  libraryFileId: (json['library_file_id'] as num).toInt(),
  filename: json['filename'] as String,
  targetModel: json['target_model'] as String,
  position: (json['position'] as num).toInt(),
  clearsPlate: json['clears_plate'] as bool? ?? false,
  plateId: (json['plate_id'] as num?)?.toInt(),
  plateReported: _plateReported(json, 'plate_reported') as bool? ?? false,
  filamentOverrides: _overridesFromJson(json['filament_overrides']),
  printTimeSeconds: (json['print_time_seconds'] as num?)?.toInt(),
  fileAvailable: json['file_available'] as bool? ?? true,
);

VariantGroup _$VariantGroupFromJson(Map<String, dynamic> json) => VariantGroup(
  id: (json['id'] as num).toInt(),
  name: json['name'] as String,
  members: json['members'] == null
      ? const []
      : _membersFromJson(json['members']),
);
