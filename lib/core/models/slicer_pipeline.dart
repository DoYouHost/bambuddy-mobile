/// Slicer pipelines from `/slicer-pipelines` — a named bundle of the
/// printer / process / filament / bed-type picks a slice request needs.
///
/// The bundle and the *target* are two different things, and the server draws
/// that line in the schema: create takes the bundle, while `target_kind` /
/// `target_printer_id` / `target_model_class` / `fanout_strategy` are accepted
/// **on update alone** (`schemas/slicer_pipeline.py`). So a pipeline saved from
/// the slice form starts untargeted — hence [SlicerPipeline.isRunnable].
library;

import 'package:app_util/app_util.dart';

import 'json_utils.dart';
import 'value_equality.dart';

/// A `{source, id}` preset reference — how a pipeline, and the slice request it
/// feeds, names a preset. No display name: it is resolved against the
/// `/slicer/presets` catalog at render time, since a pipeline can outlive the
/// preset it points at.
class PresetRef with ValueEquality {
  const PresetRef({required this.source, required this.id});

  factory PresetRef.fromJson(Map<String, dynamic> json) => PresetRef(
    source: json['source'] as String? ?? 'standard',
    id: json['id']?.toString() ?? '',
  );

  /// One of `local`, `orca_cloud`, `cloud`, `standard` — same tiers as
  /// [SlicerPreset.source].
  final String source;
  final String id;

  Map<String, String> toJson() => {'source': source, 'id': id};

  @override
  List<Object?> get props => [source, id];
}

/// Which printers a pipeline run may dispatch to.
enum PipelineTargetKind {
  /// One pinned printer (`target_printer_id`).
  specificPrinter('specific_printer'),

  /// Every printer of one model (`target_model_class`), with copies spread by
  /// the [FanoutStrategy].
  printerClass('printer_class');

  const PipelineTargetKind(this.wire);

  final String wire;

  /// The server's own default for a pipeline that has never been targeted
  /// (`SlicerPipelineResponse.target_kind`).
  static const fallback = PipelineTargetKind.printerClass;

  static PipelineTargetKind parse(String? raw) =>
      enumByWire(values, raw, (k) => k.wire) ?? fallback;
}

/// How copies are spread over the printers of a targeted class. Ignored for
/// [PipelineTargetKind.specificPrinter], which has one printer by definition.
enum FanoutStrategy {
  maxParallel('max_parallel'),
  fillOneFirst('fill_one_first'),
  roundRobin('round_robin');

  const FanoutStrategy(this.wire);

  final String wire;

  static const fallback = FanoutStrategy.maxParallel;

  static FanoutStrategy parse(String? raw) =>
      enumByWire(values, raw, (s) => s.wire) ?? fallback;
}

/// One saved pipeline (`SlicerPipelineResponse`).
class SlicerPipeline {
  const SlicerPipeline({
    required this.id,
    required this.name,
    required this.printerPreset,
    required this.processPreset,
    required this.filamentPresets,
    this.description,
    this.bedType,
    this.filamentMap,
    this.targetKind = PipelineTargetKind.fallback,
    this.targetPrinterId,
    this.targetModelClass,
    this.fanoutStrategy = FanoutStrategy.fallback,
    this.createdBy,
    this.createdAt,
    this.updatedAt,
  });

  factory SlicerPipeline.fromJson(Map<String, dynamic> json) => SlicerPipeline(
    id: toIntOrNull(json['id']) ?? 0,
    name: json['name'] as String? ?? '',
    description: json['description'] as String?,
    printerPreset: _ref(json['printer_preset']),
    processPreset: _ref(json['process_preset']),
    filamentPresets: parseJsonList(
      json['filament_presets'],
      PresetRef.fromJson,
    ),
    bedType: json['bed_type'] as String?,
    filamentMap: switch (json['filament_map']) {
      final List<dynamic> sides => [for (final s in sides) toInt(s)],
      _ => null,
    },
    targetKind: PipelineTargetKind.parse(json['target_kind'] as String?),
    targetPrinterId: toIntOrNull(json['target_printer_id']),
    targetModelClass: json['target_model_class'] as String?,
    fanoutStrategy: FanoutStrategy.parse(json['fanout_strategy'] as String?),
    createdBy: toIntOrNull(json['created_by']),
    createdAt: dateTimeFromJson(json['created_at']),
    updatedAt: dateTimeFromJson(json['updated_at']),
  );

  /// A required nested ref, read tolerantly: an absent or unreadable one
  /// becomes an empty `standard` ref, which [resolvePresetRef] then shows as
  /// gone from the catalog rather than emptying the whole screen.
  ///
  /// Through [parseJsonObjectOrNull] rather than a `Map<String, dynamic>` test,
  /// which drops a record relayed over a platform channel — those arrive typed
  /// `Map<Object?, Object?>`.
  static PresetRef _ref(dynamic value) =>
      parseJsonObjectOrNull(value, PresetRef.fromJson) ??
      const PresetRef(source: 'standard', id: '');

  final int id;
  final String name;
  final String? description;
  final PresetRef printerPreset;
  final PresetRef processPreset;

  /// One entry per AMS slot, **positional** — order matches the source plate's
  /// filament-slot order, exactly as `filament_presets` on a slice request.
  final List<PresetRef> filamentPresets;

  /// Null inherits the process preset's own plate.
  final String? bedType;

  /// The nozzle side per [filamentPresets] entry, 0 for the server's pick; null
  /// picks every one (#3814, dual-nozzle printers).
  final List<int>? filamentMap;

  final PipelineTargetKind targetKind;
  final int? targetPrinterId;

  /// A Bambu model code (`X1C`, `P1S`, …) when [targetKind] is
  /// [PipelineTargetKind.printerClass].
  final String? targetModelClass;
  final FanoutStrategy fanoutStrategy;

  final int? createdBy;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  /// Whether `POST /run` has somewhere to dispatch to. The run button reads
  /// this rather than reporting the server's `printer_not_set` /
  /// `class_not_set` back as a failure.
  bool get isRunnable => switch (targetKind) {
    PipelineTargetKind.specificPrinter => targetPrinterId != null,
    PipelineTargetKind.printerClass =>
      (targetModelClass ?? '').trim().isNotEmpty,
  };

  /// The create body (`SlicerPipelineCreate`) — without the four target fields,
  /// which that schema does not declare and Pydantic would drop silently.
  Map<String, dynamic> toCreateJson() => {
    'name': name,
    if (description != null) 'description': description,
    'printer_preset': printerPreset.toJson(),
    'process_preset': processPreset.toJson(),
    'filament_presets': [for (final f in filamentPresets) f.toJson()],
    if (bedType != null) 'bed_type': bedType,
    if (filamentMap != null) 'filament_map': filamentMap,
  };
}
