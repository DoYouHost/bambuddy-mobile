import 'package:app_util/app_util.dart';
import 'package:json_annotation/json_annotation.dart';

import 'json_utils.dart';
import 'library_tag.dart';

part 'library_file.g.dart';

/// File in library file manager (`FileListResponse`).
///
/// Defensive parsing: all except id/filename/file_type/file_size/created_at
/// are nullable, unknown keys ignored — API contract evolves.
@JsonSerializable(createToJson: false, fieldRename: FieldRename.snake)
class LibraryFile {
  const LibraryFile({
    required this.id,
    required this.filename,
    required this.fileType,
    required this.fileSize,
    required this.printCount,
    this.folderId,
    this.isExternal = false,
    this.thumbnailPath,
    this.duplicateCount = 0,
    this.createdById,
    this.createdByUsername,
    this.createdAt,
    this.printName,
    this.printTimeSeconds,
    this.filamentUsedGrams,
    this.slicedForModel,
    this.tags = const [],
    this.variantGroupId,
    this.clearsPlate = false,
    this.variantCount = 0,
    this.variantGroupName,
    this.variantPosition,
    this.variantGroupEditable,
    this.variantElsewhere = false,
    this.folderName,
    this.externalUrl,
    this.hasNotes = false,
    this.photoCount = 0,
  });

  factory LibraryFile.fromJson(Map<String, dynamic> json) =>
      _$LibraryFileFromJson(json);

  final int id;
  final int? folderId;

  /// File from external folder (host-side read-only) — some actions
  /// (delete/rename) may be unavailable.
  @JsonKey(defaultValue: false)
  final bool isExternal;

  /// Filename on disk (e.g. "Mug Holder.3mf").
  final String filename;

  /// File extension/type (e.g. "3mf", "gcode", "stl").
  final String fileType;

  /// File size in bytes.
  final int fileSize;

  /// Thumbnail path (if generated). Actual render goes via `thumbnail` endpoint
  /// with token — this field only checks "does it exist".
  final String? thumbnailPath;

  final int printCount;

  /// Duplicate count (same hash elsewhere in library).
  @JsonKey(defaultValue: 0)
  final int duplicateCount;

  final int? createdById;

  /// Username who uploaded the file.
  final String? createdByUsername;

  @JsonKey(fromJson: dateTimeFromJson)
  final DateTime? createdAt;

  /// Human-readable print name from slicer metadata (if different from [filename]).
  final String? printName;

  /// Estimated print time in seconds from slicer metadata.
  final int? printTimeSeconds;

  /// Estimated filament usage in grams from slicer metadata.
  final double? filamentUsedGrams;

  /// Printer model this file was sliced for (e.g. "P1S", "X1C").
  final String? slicedForModel;

  /// The file clears its own plate (#3576), which a job made from it inherits.
  /// Absent (false) on an older server.
  @JsonKey(defaultValue: false)
  final bool clearsPlate;

  /// Tags on this file — label-only chips, orthogonal to the folder it lives
  /// in. Empty on servers predating the tag catalog, which is also how the UI
  /// decides there is nothing to render.
  @JsonKey(fromJson: _tagsFromJson)
  final List<LibraryTag> tags;

  /// Variant group this file belongs to (server #671), or null when it stands
  /// alone. Members are the same job sliced for different printer models.
  final int? variantGroupId;

  /// Size of the whole group, not of the current listing — members can live in
  /// different folders, so counting the rows on screen would under-report.
  /// Absent (→ 0) on servers predating variant groups, which is also how
  /// [LibraryRepository] tells the two generations apart.
  @JsonKey(defaultValue: 0)
  final int variantCount;

  // The five below come only to a listing that asked `with_variant_members`
  // (#3628), and only from a server that knows the question.

  /// The group's name; null where the caller may not read it.
  final String? variantGroupName;

  /// Place among the versions. Null for a file in no group, and from an older
  /// server, which is why only a file that has one is folded into its group.
  final int? variantPosition;

  /// False where the server would refuse to ungroup or to take a version out.
  final bool? variantGroupEditable;

  /// Listed only because its group is: the file itself is in another folder or
  /// outside the tag filter, so it is no row, selection or type of its own.
  @JsonKey(defaultValue: false)
  final bool variantElsewhere;

  /// The folder of a [variantElsewhere] file.
  final String? folderName;

  /// The user's link for this file (#3077) — a design page, a shop. Only
  /// `http`/`https` is accepted by the server's `FileUpdate`.
  final String? externalUrl;

  /// Whether the file carries notes; the listing never ships the text itself.
  @JsonKey(defaultValue: false)
  final bool hasNotes;

  /// Photos of the printed result. Absent (→ 0) before #3077, which is how
  /// [LibraryRepository] tells the generations apart, as with [variantCount].
  @JsonKey(defaultValue: 0)
  final int photoCount;

  /// Whether this file is one of several alternatives for the same job.
  ///
  /// Compared against 1 rather than 0 only as belt-and-braces: the server never
  /// leaves a one-member group standing — it dissolves the group when the
  /// second-to-last member is removed — so in practice this matches
  /// [variantGroupId] being set.
  bool get hasVariants => variantCount > 1;

  String get displayName => printName ?? filename;

  /// Tag names in catalog order, for the one-line summary under an action row.
  List<String> get tagNames => [for (final t in tags) t.name];

  /// Whether file is printable (sliced g-code). Print endpoint only accepts these
  /// — see `FilePrint` in API.
  bool get isPrintable =>
      const {'gcode', 'gcode.3mf'}.contains(fileType.toLowerCase()) ||
      isSlicedFilename(filename);
}

/// A sliced output's name (`.gcode`, `.gcode.3mf`) — what a library file is
/// before its type is known, e.g. a file Manyfold is about to import.
bool isSlicedFilename(String filename) {
  final name = filename.toLowerCase();
  return name.endsWith('.gcode') || name.endsWith('.gcode.3mf');
}

List<LibraryTag> _tagsFromJson(dynamic value) =>
    parseJsonList(value, LibraryTag.fromJson);
