import 'package:app_util/app_util.dart';
import 'package:copy_with_extension/copy_with_extension.dart';
import 'package:json_annotation/json_annotation.dart';

import '../format/filament_colour.dart';
import 'json_utils.dart';

part 'archive.g.dart';

Object? _sentRunTotals(Map<dynamic, dynamic> json, String key) =>
    json.containsKey('total_cost');

/// Archive entry from `ArchiveResponse`.
/// Defensive parsing: all fields except id/filename/status are nullable, unknown
/// keys ignored — the API is young and evolving.
///
/// [copyWith] is generated from the constructor (`skipFields` keeps it to the
/// one call shape). It used to be a hand-written `withFavorite` that re-listed
/// every field, so each new field had to be added twice or it was silently
/// dropped on the copy — which is exactly what nearly happened to `plate_id`.
@CopyWith(skipFields: true)
@JsonSerializable(createToJson: false, fieldRename: FieldRename.snake)
class Archive {
  const Archive({
    required this.id,
    required this.filename,
    required this.status,
    this.printerId,
    this.createdById,
    this.printName,
    this.plateId,
    this.completedAt,
    this.thumbnailPath,
    this.timelapsePath,
    this.photos = const [],
    this.printTimeSeconds,
    this.filamentUsedGrams,
    this.totalFilamentActualGrams,
    this.runCount = 0,
    this.successfulRunCount = 0,
    this.failedRunCount = 0,
    this.filamentType,
    this.filamentColor,
    this.cost,
    this.isFavorite = false,
    this.createdAt,
    this.designer,
    this.makerworldUrl,
    this.totalLayers,
    this.layerHeight,
    this.nozzleDiameter,
    this.slicedForModel,
    this.quantity,
    this.fileSize,
    this.duplicateCount = 0,
    this.duplicateSequence = 0,
    this.userVerdict,
    this.userVerdictSource,
    this.userVerdictAt,
    this.confirmRequested = false,
    this.clearsPlate = false,
    this.failureReason,
    this.slicerAmsMapping,
    this.actualTimeSeconds,
    this.timeAccuracy,
    this.objectCount,
    this.projectName,
    this.tags,
    this.notes,
    this.externalUrl,
    this.energyKwh,
    this.energyCost,
    this.wearCost,
    this.totalFilamentCost,
    this.totalEnergyKwh,
    this.totalEnergyCost,
    this.totalWearCost,
    this.hasRunTotals = false,
    this.createdByUsername,
    this.filamentSlots = const [],
  });

  factory Archive.fromJson(Map<String, dynamic> json) =>
      _$ArchiveFromJson(json);

  final int id;

  final String filename;

  /// Raw status from server (e.g. "completed", "printing") — not enum-backed
  /// to avoid breaking on new server values.
  final String status;

  final int? printerId;

  /// Who printed it. Null is an ownerless print, which a user holding only
  /// `archives:reprint_own` may not reprint (`print_queue.py::_assert_can_queue_archive`).
  final int? createdById;

  /// Human-readable print name from user or slicer.
  final String? printName;

  /// Which plate of a multi-plate 3MF this run printed (1-indexed), or null for
  /// a single-plate file — and on every server older than #2603, which does not
  /// send the field at all.
  ///
  /// Load-bearing rather than decorative: the print starts on
  /// `item.plate_id or 1` (`print_scheduler.py`), so a reprint that drops this
  /// prints plate 1 instead of the plate the archive is a record of.
  @JsonKey(fromJson: toIntOrNull)
  final int? plateId;

  final String? thumbnailPath;

  /// Server-side path of the recorded timelapse, or null when the print has
  /// none. Read as a presence flag only — the video is fetched through
  /// `Endpoints.archiveTimelapse`, never from this path.
  final String? timelapsePath;

  bool get hasTimelapse => (timelapsePath ?? '').isNotEmpty;

  /// Filenames of the photos attached to the print — the shot the server
  /// captures from the camera when the print ends (named `finish_…`) plus
  /// anything uploaded in the web UI. Fetched through `Endpoints.archivePhoto`;
  /// the server only serves a name that appears in this list.
  @JsonKey(fromJson: toStringList)
  final List<String> photos;

  bool get hasPhotos => photos.isNotEmpty;

  /// Print time in seconds.
  final int? printTimeSeconds;

  /// Filament used in grams.
  ///
  /// The archive's own figure: the slicer's estimate read out of the 3MF, or
  /// what a user typed to correct it. Not what any run measured — that is
  /// [totalFilamentActualGrams].
  final double? filamentUsedGrams;

  /// What the runs of this file actually used, summed over all of them
  /// (`_load_run_aggregates`). Per run that is the tracked spool delta where
  /// the slots were mapped to inventory, the slicer estimate for a completed
  /// print without tracking, and estimate x progress for one that stopped
  /// partway.
  ///
  /// Null on a server older than the aggregate, **and** whenever the sum comes
  /// to zero: the route answers `float(total) if total else None`, so "the runs
  /// used nothing" and "no figure" arrive as the same value. [runCount] is what
  /// separates them — runs that exist and summed to null recorded no filament,
  /// which is what a print cancelled before its first layer looks like.
  final double? totalFilamentActualGrams;

  /// How many runs of this file the print log holds. Zero both for a file that
  /// was never printed and on a server that does not send the aggregate.
  @JsonKey(defaultValue: 0)
  final int runCount;

  /// [runCount] split by outcome (`_load_run_aggregates`), the archive page's
  /// "N good" / "N failed" chips. Zero on a server without the aggregate.
  @JsonKey(defaultValue: 0)
  final int successfulRunCount;
  @JsonKey(defaultValue: 0)
  final int failedRunCount;

  /// Filament type (e.g. "PETG", "PLA").
  final String? filamentType;

  /// Filament color as hex (e.g. "#FFFF00").
  final String? filamentColor;

  /// Print cost in server-configured currency.
  final double? cost;

  /// Whether marked as favorite. Defaults to false.
  @JsonKey(defaultValue: false)
  final bool isFavorite;

  @JsonKey(fromJson: dateTimeFromJson)
  final DateTime? createdAt;

  /// When the print on this archive last ended. Unlike [createdAt] it is
  /// rewritten on every run — a reprint reuses the archive row and refreshes
  /// this and `started_at`, leaving `created_at` on the original print
  /// (`main.py`, expected-archive branch; `ArchiveService.update_status`). So
  /// this, not the row's age, says which print just finished.
  @JsonKey(fromJson: dateTimeFromJson)
  final DateTime? completedAt;

  /// Model designer/author (e.g. from MakerWorld).
  final String? designer;

  /// Link to model on MakerWorld, if imported from there.
  final String? makerworldUrl;

  final int? totalLayers;

  /// Layer height in mm.
  final double? layerHeight;

  /// Nozzle diameter in mm.
  final double? nozzleDiameter;

  /// Printer model this file was sliced for (e.g. "X2D").
  final String? slicedForModel;

  final int? quantity;

  /// File size in bytes (for size sorting).
  final int? fileSize;

  /// How many other archives duplicate this one (server-computed). 0 = unique.
  @JsonKey(defaultValue: 0)
  final int duplicateCount;

  /// Position of this archive within its duplicate group, oldest first.
  /// 0 marks the original (kept when "hide duplicates" is on); >0 are copies.
  @JsonKey(defaultValue: 0)
  final int duplicateSequence;

  /// The user's judgement of the part (#1898) — deliberately apart from
  /// [status], which is the machine's: `completed` + [PrintVerdict.reject] is
  /// "the printer finished it, the part is scrap". Null when nobody answered,
  /// and on every server older than the feature.
  @JsonKey(fromJson: PrintVerdict.fromWire)
  final PrintVerdict? userVerdict;

  /// How [userVerdict] arrived: `dialog`, `link`, `plate_clear`,
  /// `printer_card`, `api` or `reaction` (`services/print_confirmation.py`
  /// `VERDICT_SOURCES`). Kept raw: the server may add one, and the label for an
  /// unknown source is simply no label.
  final String? userVerdictSource;

  @JsonKey(fromJson: dateTimeFromJson)
  final DateTime? userVerdictAt;

  /// Whether this print asked for an outcome — copied from the queue item's
  /// `confirm_outcome` at dispatch, or set for a print started outside
  /// bambuddy when `confirm_outcome_external_prints` is on. Absent (false) on
  /// an older server; its presence in the payload is what
  /// `ArchiveRepository.outcomeCapability` observes.
  @JsonKey(defaultValue: false)
  final bool confirmRequested;

  /// The print cleared its own plate (#3576); a reprint inherits it. Absent
  /// (false) on an older server.
  @JsonKey(defaultValue: false)
  final bool clearsPlate;

  /// Why the print failed, or why a completed one was rejected — an i18n key
  /// from the failure-reason list, or free text an older web build wrote (see
  /// `failureReasonLabel`).
  final String? failureReason;

  /// The AMS mapping the slicer sent with this print, and the printer it was
  /// resolved against — `extra_data.slicer_ams_mapping`, only on archives a
  /// virtual printer received. The web offers it as one "Mapping" button for
  /// that printer alone (`archiveAmsMapping.ts`).
  @JsonKey(name: 'extra_data', fromJson: _slicerAmsMapping)
  final ({int printerId, List<int> mapping})? slicerAmsMapping;

  /// How long the print really ran, from `started_at` to `completed_at`. Null
  /// unless the print completed, for a file printed more than once (its last
  /// run says nothing about the whole-file estimate, #1608), and on a server
  /// older than the computed field.
  final int? actualTimeSeconds;

  /// Estimated over actual time as a percentage: 100 is spot on, above 100
  /// finished early (`compute_time_accuracy`). Null whenever
  /// [actualTimeSeconds] is, and outside 5–500 %.
  final double? timeAccuracy;

  /// Printable objects on the plate, counted by the server from
  /// `extra_data.printable_objects`.
  @JsonKey(fromJson: toIntOrNull)
  final int? objectCount;

  final String? projectName;

  /// Comma-separated, as the web's tag field writes it; see [tagList].
  final String? tags;

  final String? notes;

  /// A link the user set (Printables, Thingiverse…), preferred over
  /// [makerworldUrl] the way the web's globe button does.
  final String? externalUrl;

  final double? energyKwh;

  /// Energy and printer-wear costs in the server's currency, beside the
  /// filament [cost]. Each is null when the server does not track it —
  /// `wear_cost` arrived with #694 — which is not the same as zero.
  final double? energyCost;
  final double? wearCost;

  /// What all the runs of this file cost, summed as Statistics does (#3609);
  /// the fields above stay the file's own and the first run's. Each is null
  /// where no run has the figure. `total_cost` is the filament part only.
  @JsonKey(name: 'total_cost')
  final double? totalFilamentCost;
  final double? totalEnergyKwh;
  final double? totalEnergyCost;
  final double? totalWearCost;

  /// Whether the server sent the four totals at all. `run_count` is older than
  /// they are, so a server between the two reports several runs and no totals;
  /// null there means "not sent", where on a newer one it means "no figure".
  @JsonKey(readValue: _sentRunTotals, defaultValue: false)
  final bool hasRunTotals;

  final String? createdByUsername;

  /// The slicer's per-filament usage, one entry per AMS slot the print drew
  /// from. Only a sliced file has it; see [_filamentSlots].
  @JsonKey(readValue: _readExtraData, fromJson: _filamentSlots)
  final List<FilamentSlot> filamentSlots;

  /// The question is still open: the web's "unconfirmed" badge. Only a
  /// completed print is asked — a failed one already has its answer.
  bool get awaitsVerdict =>
      status == 'completed' && confirmRequested && userVerdict == null;

  String get displayName => printName ?? filename;

  /// What the timer shows: the real duration once there is one, the slicer's
  /// estimate before that — the web card's `actual || estimate`.
  int? get shownTimeSeconds => actualTimeSeconds ?? printTimeSeconds;

  List<String> get tagList => filamentTypeTokens(tags);

  String? get link => (externalUrl ?? '').isNotEmpty
      ? externalUrl
      : ((makerworldUrl ?? '').isNotEmpty ? makerworldUrl : null);

  /// The web card's rule (`totals` in `ArchivesPage.tsx`): with more than one
  /// run the card shows what all of them cost, and a figure no run has stays
  /// hidden rather than falling back to the first run's.
  bool get showsRunTotals =>
      runCount > 1 &&
      (hasRunTotals ||
          totalFilamentCost != null ||
          totalEnergyKwh != null ||
          totalEnergyCost != null ||
          totalWearCost != null);

  double? get shownFilamentCost => showsRunTotals ? totalFilamentCost : cost;
  double? get shownEnergyKwh => showsRunTotals ? totalEnergyKwh : energyKwh;
  double? get shownEnergyCost => showsRunTotals ? totalEnergyCost : energyCost;
  double? get shownWearCost => showsRunTotals ? totalWearCost : wearCost;

  /// The three shown costs added up, or null when there are none.
  double? get totalCost {
    final parts = [?shownFilamentCost, ?shownEnergyCost, ?shownWearCost];
    return parts.isEmpty ? null : parts.reduce((a, b) => a + b);
  }

  /// Copy with a flipped/overridden favorite flag — for optimistic UI updates
  /// (the only field the app mutates locally).
  ///
  /// Kept as its own name rather than letting callers reach for [copyWith]: the
  /// favorite flag is the one field the app is allowed to decide by itself, and
  /// a named method says so where a general-purpose copy would not.
  Archive withFavorite(bool value) => copyWith(isFavorite: value);

  /// Whether this archive is a sliced/printable file rather than a source
  /// project. Mirrors bambuddy's `isSlicedFile`: a `.gcode`/`.gcode.*` name, or
  /// any file carrying sliced metadata (layer count / print-time estimate).
  bool get isSliced {
    final lower = filename.toLowerCase();
    if (lower.endsWith('.gcode') || lower.contains('.gcode.')) return true;
    return (totalLayers ?? 0) > 0 || (printTimeSeconds ?? 0) > 0;
  }

  /// Filament colors as a list of hex tokens (a print can use several).
  /// See [filamentColourTokens] for why they stay verbatim.
  List<String> get filamentColors => filamentColourTokens(filamentColor);
}

/// A user's verdict on a printed part, as `ArchiveUpdate.user_verdict` spells
/// it.
enum PrintVerdict {
  good('good'),
  reject('reject');

  const PrintVerdict(this.wire);

  final String wire;

  /// Null for a missing verdict and for a spelling this build does not know —
  /// an unknown verdict is not a verdict it can show.
  static PrintVerdict? fromWire(Object? value) =>
      enumByWire(values, value, (v) => v.wire);
}

({int printerId, List<int> mapping})? _slicerAmsMapping(Object? extraData) {
  if (extraData is! Map<String, dynamic>) return null;
  final saved = extraData['slicer_ams_mapping'];
  if (saved is! Map<String, dynamic>) return null;
  final printerId = toIntOrNull(saved['printer_id']);
  final mapping = saved['mapping'];
  if (printerId == null || mapping is! List || mapping.isEmpty) return null;
  final ids = <int>[];
  for (final v in mapping) {
    final id = toIntOrNull(v);
    if (id == null) return null;
    ids.add(id);
  }
  return (printerId: printerId, mapping: ids);
}

/// One AMS slot's share of a sliced print, from `slice_info.config`.
typedef FilamentSlot = ({int slot, String type, String color, double grams});

/// `readValue` hands the converter the whole `extra_data` map rather than a key
/// of the archive itself.
Object? _readExtraData(Map<dynamic, dynamic> json, String _) =>
    json['extra_data'];

/// `extra_data.filament_slots`, merged by slot.
///
/// The parser walks every `<filament>` of `slice_info.config`, and a multi-plate
/// export lists them once per plate (`services/archive.py`,
/// `_parse_slice_info`), so one slot can come twice. Summing them matches
/// [Archive.filamentUsedGrams], which the same parser sums over the plates.
List<FilamentSlot> _filamentSlots(Object? extraData) {
  if (extraData is! Map) return const [];
  final raw = extraData['filament_slots'];
  if (raw is! List) return const [];
  final bySlot = <int, FilamentSlot>{};
  for (final entry in raw) {
    if (entry is! Map) continue;
    final slot = toIntOrNull(entry['slot_id']);
    final grams = toDoubleOrNull(entry['used_g']);
    if (slot == null || grams == null || grams <= 0) continue;
    final seen = bySlot[slot];
    bySlot[slot] = (
      slot: slot,
      type: seen?.type ?? '${entry['type'] ?? ''}'.trim(),
      color: seen?.color ?? '${entry['color'] ?? ''}'.trim(),
      grams: (seen?.grams ?? 0) + grams,
    );
  }
  return bySlot.values.toList()..sort((a, b) => a.slot.compareTo(b.slot));
}
