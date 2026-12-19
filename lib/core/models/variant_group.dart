import 'package:app_util/app_util.dart';
import 'package:json_annotation/json_annotation.dart';

part 'variant_group.g.dart';

/// One candidate in a cross-model set (server #671): a library file already
/// sliced for a particular printer model, at a priority position.
///
/// The server declares this shape twice under two names —
/// `VariantGroupMemberResponse` (a member of a library variant group) and
/// `QueueVariantSummary` (a candidate on a queue item) — with the same four
/// fields and the same meaning. Parsed here once: a group's members become a
/// queue item's candidates verbatim when the group is queued, so a divergence
/// between the two would be a server bug, not a shape we need to model twice.
/// [plateId] and [filamentOverrides] are the queue candidate's alone.
@JsonSerializable(createToJson: false, fieldRename: FieldRename.snake)
class PrintVariant {
  const PrintVariant({
    required this.libraryFileId,
    required this.filename,
    required this.targetModel,
    required this.position,
    this.clearsPlate = false,
    this.plateId,
    this.plateReported = false,
    this.filamentOverrides,
    this.printTimeSeconds,
    this.fileAvailable = true,
  });

  factory PrintVariant.fromJson(Map<String, dynamic> json) =>
      _$PrintVariantFromJson(json);

  final int libraryFileId;
  final String filename;

  /// Printer model this candidate is sliced for, normalised server-side
  /// (`P1S`, `X1C`, `H2C`…). Read from the file's own `sliced_for_model` unless
  /// the caller supplied one for a legacy 3MF that declares none.
  final String targetModel;

  /// Priority order within the set. Decides which candidate wins when more than
  /// one printer is idle at the same moment.
  final int position;

  /// This candidate's slice clears its own plate (#3576). Per alternative, since
  /// a plate-swap rig may be fitted to one printer model and not another.
  @JsonKey(defaultValue: false)
  final bool clearsPlate;

  /// The plate of a queued candidate's file that prints, null for its first.
  final int? plateId;

  /// Whether the server says which plate that is (#3846). Without it a null
  /// [plateId] means nothing, and a plate or a colour read off the first plate
  /// could be another print's.
  @JsonKey(readValue: _plateReported)
  final bool plateReported;

  /// This candidate's own estimate for its plate (#3823); null from a server
  /// before it, and for a file the server could read no time from.
  final int? printTimeSeconds;

  /// Its file is not deleted or in the trash (#3823). The scheduler never
  /// dispatches one that is not, so its time counts for nothing. True from a
  /// server that does not say.
  @JsonKey(defaultValue: true)
  final bool fileAvailable;

  /// The colours picked for this candidate, as `QueueItem.filamentOverrides`.
  @JsonKey(fromJson: _overridesFromJson)
  final List<Map<String, dynamic>>? filamentOverrides;
}

bool _plateReported(Map<dynamic, dynamic> json, String key) =>
    json.containsKey('plate_id');

List<Map<String, dynamic>>? _overridesFromJson(dynamic value) => value is List
    ? [
        for (final o in value)
          if (o is Map) o.cast<String, dynamic>(),
      ]
    : null;

/// A library variant group: the same job sliced for different printers
/// (`VariantGroupResponse`).
///
/// Two members minimum — the server refuses a group of one, since it expresses
/// no choice.
@JsonSerializable(createToJson: false, fieldRename: FieldRename.snake)
class VariantGroup {
  const VariantGroup({
    required this.id,
    required this.name,
    this.members = const [],
  });

  factory VariantGroup.fromJson(Map<String, dynamic> json) =>
      _$VariantGroupFromJson(json);

  final int id;
  final String name;

  /// In priority order, as the server returned them.
  @JsonKey(fromJson: _membersFromJson)
  final List<PrintVariant> members;

  /// Models this group can reach, in priority order, for the one-line summary
  /// under a file row.
  List<String> get targetModels => [for (final m in members) m.targetModel];
}

List<PrintVariant> _membersFromJson(dynamic value) =>
    parseJsonList(value, PrintVariant.fromJson);
