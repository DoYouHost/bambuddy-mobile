// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'library_file.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

LibraryFile _$LibraryFileFromJson(Map<String, dynamic> json) => LibraryFile(
  id: (json['id'] as num).toInt(),
  filename: json['filename'] as String,
  fileType: json['file_type'] as String,
  fileSize: (json['file_size'] as num).toInt(),
  printCount: (json['print_count'] as num).toInt(),
  folderId: (json['folder_id'] as num?)?.toInt(),
  isExternal: json['is_external'] as bool? ?? false,
  thumbnailPath: json['thumbnail_path'] as String?,
  duplicateCount: (json['duplicate_count'] as num?)?.toInt() ?? 0,
  createdById: (json['created_by_id'] as num?)?.toInt(),
  createdByUsername: json['created_by_username'] as String?,
  createdAt: dateTimeFromJson(json['created_at']),
  printName: json['print_name'] as String?,
  printTimeSeconds: (json['print_time_seconds'] as num?)?.toInt(),
  filamentUsedGrams: (json['filament_used_grams'] as num?)?.toDouble(),
  slicedForModel: json['sliced_for_model'] as String?,
  tags: json['tags'] == null ? const [] : _tagsFromJson(json['tags']),
  variantGroupId: (json['variant_group_id'] as num?)?.toInt(),
  clearsPlate: json['clears_plate'] as bool? ?? false,
  variantCount: (json['variant_count'] as num?)?.toInt() ?? 0,
  variantGroupName: json['variant_group_name'] as String?,
  variantPosition: (json['variant_position'] as num?)?.toInt(),
  variantGroupEditable: json['variant_group_editable'] as bool?,
  variantElsewhere: json['variant_elsewhere'] as bool? ?? false,
  folderName: json['folder_name'] as String?,
  externalUrl: json['external_url'] as String?,
  hasNotes: json['has_notes'] as bool? ?? false,
  photoCount: (json['photo_count'] as num?)?.toInt() ?? 0,
);
