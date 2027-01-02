import 'package:app_util/app_util.dart';
import 'package:json_annotation/json_annotation.dart';

import 'calibration_option.dart';
import 'json_utils.dart';
import 'queue_preheat.dart';
import 'variant_group.dart';

part 'queue_item.g.dart';

/// Queue item status kinds — tolerant of unknown server values.
enum QueueItemStatusKind {
  pending,
  scheduled,
  printing,
  paused,
  completed,
  cancelled,
  failed,

  /// Passed over by the scheduler, e.g. behind a failed print that the next
  /// one required to succeed (`require_previous_success`).
  skipped,
  unknown,
}

/// Print queue item from `PrintQueueItemResponse`.
/// Defensive parsing: all except id/position/status are nullable, unknown keys
/// ignored — API is young and evolving.
@JsonSerializable(createToJson: false, fieldRename: FieldRename.snake)
class QueueItem {
  const QueueItem({
    required this.id,
    required this.position,
    required this.status,
    this.printerId,
    this.archiveId,
    this.libraryFileId,
    this.archiveName,
    this.archiveThumbnail,
    this.archiveDeleted = false,
    this.libraryFileName,
    this.libraryFileThumbnail,
    this.printerName,
    this.printTimeSeconds,
    this.filamentUsedGrams,
    this.filamentType,
    this.filamentColor,
    this.amsMapping,
    this.beenJumped = false,
    this.variants = const [],
    this.colorSubstitutions = const [],
    this.archiveHasSlicerAmsMapping = false,
    this.errorMessage,
    this.waitingReason,
    this.gateFailedModels,
    this.createdAt,
    this.startedAt,
    this.completedAt,
    // Editable fields (Edit Queue Item screen). Defaults mirror the server's
    // `PrintQueueItemResponse` so an item missing them still edits sanely.
    this.targetModel,
    this.extraTargetModels = const [],
    this.targetLocation,
    this.filamentOverrides,
    this.scheduledTime,
    this.requirePreviousSuccess = false,
    this.autoOffAfter = false,
    this.manualStart = false,
    this.cleanupLibraryAfterDispatch = false,
    this.plateId,
    this.bedLevelling = CalibrationOption.auto,
    this.flowCali = CalibrationOption.auto,
    this.vibrationCali = true,
    this.layerInspect = false,
    this.timelapse = false,
    this.useAms = true,
    this.nozzleOffsetCali = CalibrationOption.auto,
    this.preheatOverride = 'inherit',
    this.preheatChamberTargetOverride,
    this.gcodeInjection = false,
    this.confirmOutcome = false,
    this.clearsPlate = false,
    this.label,
    this.preheatNote,
    this.nozzleMapping,
    this.nozzleRackChoice,
    this.slicedForModel,
    this.batchId,
    this.batchName,
    this.createdById,
    this.createdByUsername,
    this.costCenterId,
    this.costCenterName,
  });

  factory QueueItem.fromJson(Map<String, dynamic> json) =>
      _$QueueItemFromJson(json);

  /// A print job the user is configuring BEFORE it exists server-side — what
  /// the create form starts from (see `QueueEditScreen` in create mode).
  ///
  /// [plateId] matters for a reprint: the print starts on `plate_id or 1`
  /// server-side, so a draft that drops the archive's plate reprints plate 1 of
  /// a multi-plate file instead of the plate the archive is a record of.
  ///
  /// [id] and [position] are placeholders that nothing reads: create posts a
  /// body built from the form, and the item gets its real identity from the
  /// server's response. [name] and [thumbnail] land on the archive or library
  /// fields depending on which source id is given, so `displayName` and the
  /// header thumbnail work the same as for a real item.
  factory QueueItem.draft({
    int? archiveId,
    int? libraryFileId,
    String? name,
    String? thumbnail,
    int? printerId,
    String? printerName,
    String? filamentType,
    String? filamentColor,
    String? slicedForModel,
    int? plateId,
    int? printTimeSeconds,
    double? filamentUsedGrams,
    int? createdById,
    bool manualStart = false,
    bool confirmOutcome = false,
    bool clearsPlate = false,
  }) {
    final isArchive = archiveId != null;
    return QueueItem(
      id: 0,
      position: 0,
      status: 'pending',
      archiveId: archiveId,
      libraryFileId: libraryFileId,
      archiveName: isArchive ? name : null,
      archiveThumbnail: isArchive ? thumbnail : null,
      libraryFileName: isArchive ? null : name,
      libraryFileThumbnail: isArchive ? null : thumbnail,
      printerId: printerId,
      printerName: printerName,
      filamentType: filamentType,
      filamentColor: filamentColor,
      slicedForModel: slicedForModel,
      plateId: plateId,
      printTimeSeconds: printTimeSeconds,
      filamentUsedGrams: filamentUsedGrams,
      createdById: createdById,
      manualStart: manualStart,
      confirmOutcome: confirmOutcome,
      clearsPlate: clearsPlate,
    );
  }

  final int id;
  final int position;

  /// Raw status from server (e.g. "printing", "completed") — not directly
  /// enum-backed to allow new values without breaking. Use [statusKind]
  /// for conditional logic in UI.
  final String status;

  final int? printerId;
  final int? archiveId;
  final int? libraryFileId;
  final String? archiveName;
  final String? archiveThumbnail;

  /// Whether associated print archive was deleted. Defaults to false.
  @JsonKey(defaultValue: false)
  final bool archiveDeleted;

  /// Name/thumbnail for items queued from a library file (no archive). Without
  /// these the tile falls back to `#id` and a placeholder.
  final String? libraryFileName;
  final String? libraryFileThumbnail;

  final String? printerName;

  /// Estimated print time in seconds.
  final int? printTimeSeconds;

  /// Used filament in grams.
  final double? filamentUsedGrams;

  /// Filament type — may be comma-separated, e.g. "PETG, PLA".
  final String? filamentType;

  /// Filament color as combined hex values, e.g. "#FFD00B,#F55A74,#91202B".
  final String? filamentColor;

  /// AMS slot mapping: `ams_mapping[i]` = global AMS tray (`unit*4 + slot`, or
  /// 254/255 for external spools) feeding the file's i-th filament. Null until
  /// the user maps it. Used to prefill the mapping sheet.
  final List<int>? amsMapping;

  /// Whether item jumped in queue. Defaults to false.
  @JsonKey(defaultValue: false)
  final bool beenJumped;

  /// Whether dispatch will reuse the AMS slots the slicer itself resolved for
  /// the source archive, instead of the scheduler re-deriving them from the
  /// file's filament type and colour (`archive_has_slicer_ams_mapping`, server
  /// ≥ 1.2.5.2). The distinction matters with two spools of the same material
  /// and colour, where re-deriving picks either one.
  ///
  /// The server sets this only when the saved mapping was resolved against
  /// *this* row's own printer — a tray number means nothing on another machine
  /// — so it already answers "will it actually be reused", not "does one
  /// exist". Absent on older servers, which is the same as no saved mapping:
  /// they never stored one.
  @JsonKey(defaultValue: false)
  final bool archiveHasSlicerAmsMapping;

  final String? errorMessage;
  final String? waitingReason;

  /// The models the scheduler's last pass found held by a failed print, kept per
  /// job (#3965): a job with several model alternatives names on its row only the
  /// version it checked last. Null from a server that predates it, which is not
  /// the same as `[]`, "held by nothing" — see [gateBlockedModels].
  final List<String>? gateFailedModels;

  @JsonKey(fromJson: dateTimeFromJson)
  final DateTime? createdAt;
  @JsonKey(fromJson: dateTimeFromJson)
  final DateTime? startedAt;
  @JsonKey(fromJson: dateTimeFromJson)
  final DateTime? completedAt;

  // --- Editable fields (Edit Queue Item screen) ---

  /// Target printer model for model-based assignment (`Any <model>`). Mutually
  /// exclusive with [printerId] server-side.
  final String? targetModel;

  /// More models of the same G-code family the job may run on (#2590). Empty
  /// from a server without the field.
  @JsonKey(defaultValue: <String>[])
  final List<String> extraTargetModels;

  /// Location filter, only meaningful together with [targetModel].
  final String? targetLocation;

  /// Sparse per-slot overrides for model-based assignment, e.g.
  /// `[{"slot_id":1,"type":"PLA","color":"#FFFFFF","force_color_match":false}]`.
  /// Null = use the file's original values.
  final List<Map<String, dynamic>>? filamentOverrides;

  /// Scheduled start time. Null = ASAP/queue (eligible immediately).
  @JsonKey(fromJson: dateTimeFromJson)
  final DateTime? scheduledTime;

  /// Only start if the previous print succeeded.
  @JsonKey(defaultValue: false)
  final bool requirePreviousSuccess;

  /// Power off the printer after this print finishes.
  @JsonKey(defaultValue: false)
  final bool autoOffAfter;

  /// Requires a manual trigger to start (staged). Only settable in queue mode.
  @JsonKey(defaultValue: false)
  final bool manualStart;

  /// A printer-card upload: its temporary library file is deleted when the job
  /// dispatches (#2819), so there is nothing left to copy a second job from.
  @JsonKey(defaultValue: false)
  final bool cleanupLibraryAfterDispatch;

  /// 1-indexed plate for multi-plate 3MF; null = auto/plate 1.
  final int? plateId;

  /// Print options — defaults mirror the server model.
  ///
  /// The three calibrations are tri-state from bambuddy 1.2.5 on and plain
  /// booleans before it; [calibrationFromJson] reads either, which is what keeps
  /// the queue screen from emptying itself against a newer server (see
  /// [CalibrationOption]). The other four never migrated and stay booleans.
  @JsonKey(fromJson: calibrationFromJson)
  final CalibrationOption bedLevelling;
  @JsonKey(fromJson: calibrationFromJson)
  final CalibrationOption flowCali;
  @JsonKey(defaultValue: true)
  final bool vibrationCali;
  @JsonKey(defaultValue: false)
  final bool layerInspect;
  @JsonKey(defaultValue: false)
  final bool timelapse;
  @JsonKey(defaultValue: true)
  final bool useAms;
  @JsonKey(fromJson: calibrationFromJson)
  final CalibrationOption nozzleOffsetCali;

  /// Preheat & heat-soak override: `inherit` | `on` | `off`.
  @JsonKey(defaultValue: 'inherit')
  final String preheatOverride;

  /// Chamber target override in °C. Null = derive from filament defaults. The
  /// accepted ceiling is the server's, not a constant — see
  /// [ServerVersion.chamberMaxTargetC].
  final int? preheatChamberTargetOverride;

  /// Auto-print G-code injection.
  @JsonKey(defaultValue: false)
  final bool gcodeInjection;

  /// Ask how the print came out once it completes (#1898). A `true` is copied
  /// onto the archive as `confirm_requested` at dispatch; a `false` is not,
  /// and the archive's flag is never cleared (`print_scheduler.py`) — so a
  /// reprint of an archive that asked once asks again whatever this says.
  /// Absent (false) on an older server; its presence is what
  /// `QueueRepository.outcomeCapability` observes.
  @JsonKey(defaultValue: false)
  final bool confirmOutcome;

  /// The job clears its own plate when it finishes (#3576), so the plate-clear
  /// confirmation is skipped after it. For a pending job with alternatives the
  /// server reports "every alternative clears"; see [PrintVariant.clearsPlate]
  /// for the single ones. Absent (false) on an older server; its presence is what
  /// `QueueRepository.clearsPlateCapability` observes.
  @JsonKey(defaultValue: false)
  final bool clearsPlate;

  /// Some alternatives of a cross-model job clear their plate and some do not.
  bool get clearsPlatePartially =>
      variants.any((v) => v.clearsPlate) &&
      !variants.every((v) => v.clearsPlate);

  /// The user's own label on the job, such as an order number (#3847); the
  /// server stores it trimmed and a blank one as null. Absent on an older
  /// server; its presence is what `QueueRepository.labelCapability` observes.
  final String? label;

  /// Set when the job was sent before its preheat targets were reached (#3839).
  @JsonKey(fromJson: preheatNoteFromJson)
  final PreheatNote? preheatNote;

  /// Dual-nozzle-rack physical pick (H2C/O1C2); opaque, forwarded verbatim.
  final List<int>? nozzleMapping;

  /// Which rack position each filament group prints from, `{groupId: position}`
  /// with 1-based positions (server #1784). Null — the default — leaves the
  /// choice to the scheduler, which assigns from the rack as it stands at
  /// dispatch. Absent on every server before the field existed.
  ///
  /// The wire form keys the object by a stringified group id, as JSON must.
  @JsonKey(fromJson: _toRackChoiceOrNull)
  final Map<int, int>? nozzleRackChoice;

  /// Model the file was sliced for, e.g. "X2D". Drives the `Any <model>` label
  /// and dual-nozzle option visibility.
  final String? slicedForModel;

  /// The batch this item belongs to and its name, from server v0.2.3. A
  /// `quantity > 1` create makes one on its own, so an item can be in a batch
  /// nobody grouped by hand.
  final int? batchId;
  final String? batchName;

  /// Who queued it. Grouping someone else's item needs `queue:update_all`;
  /// without it the server skips the item without a word.
  final int? createdById;

  /// Their username, for the history row's "added by". Null when nobody is
  /// logged in on the server or the account is gone.
  final String? createdByUsername;

  /// The billing cost center the item is charged to. On a server with billing
  /// on, every create, edit and start of an item without one is refused
  /// (`finance_budget.py::validate_print_budget`).
  final int? costCenterId;

  /// That center's name, for an editor who may not list it
  /// (maziggy/bambuddy#4026). Absent on servers before 1.4.1.
  final String? costCenterName;

  /// Cross-model alternatives in priority order (server #671) — several sliced
  /// files, one job, whichever printer frees up first. Empty for every ordinary
  /// item and on every server before 1.2.6.
  ///
  /// Present only until dispatch resolves one onto the row, after which
  /// [libraryFileId] and [targetModel] name the candidate that actually ran. So
  /// a non-empty list also means "not started yet".
  @JsonKey(fromJson: _variantsFromJson)
  final List<PrintVariant> variants;

  /// Slots sent with a spool of another colour than the file asked for
  /// (`color_substitutions`, server #3279), written when the job is dispatched
  /// and kept for the history row. Empty for every job that printed in the
  /// colours it asked for, and on every server before the field existed.
  @JsonKey(fromJson: _colorSubstitutionsFromJson)
  final List<ColorSubstitution> colorSubstitutions;

  /// Whether this item is still choosing between printers rather than waiting
  /// for one. Drives the `Any of N` label instead of `Any <model>`.
  bool get isCrossModel => variants.isNotEmpty;

  /// The times of the versions of a job no printer has taken yet, as the web's
  /// `alternativeTimes` (#3823): each version that can print, with its model and
  /// time in the job's priority order (null when unknown: none, or 0 and less),
  /// and whether they differ. A version whose file cannot print counts for
  /// nothing, and one with no known time makes the job's time a maximum too, as
  /// it may run longer. Null for any other job, and when no version has a time.
  ({List<({String model, int? seconds})> times, bool differs})?
  get alternativeTimes {
    if (variants.isEmpty || printerId != null) return null;
    final times = [
      for (final v in variants)
        if (v.fileAvailable)
          (
            model: v.targetModel,
            seconds: (v.printTimeSeconds ?? 0) > 0 ? v.printTimeSeconds : null,
          ),
    ];
    final known = [
      for (final t in times)
        if (t.seconds != null) t.seconds!,
    ];
    if (known.isEmpty) return null;
    final differs =
        known.length < times.length || known.any((s) => s != known.first);
    return (times: times, differs: differs);
  }

  /// [printTimeSeconds] is the longest of the alternatives' times, because no
  /// printer has taken one of them yet, and the alternatives' times differ: so
  /// the row says "up to".
  bool get printTimeIsUpTo => alternativeTimes?.differs ?? false;

  /// Tile title: archive name, else library file name, else `#id`.
  String get displayName => archiveName ?? libraryFileName ?? '#$id';

  /// Tolerant status classifier — unknown server values map to
  /// [QueueItemStatusKind.unknown], never break UI.
  QueueItemStatusKind get statusKind {
    switch (status.toLowerCase()) {
      case 'pending':
      case 'queued':
        return QueueItemStatusKind.pending;
      case 'scheduled':
        return QueueItemStatusKind.scheduled;
      case 'printing':
        return QueueItemStatusKind.printing;
      case 'paused':
        return QueueItemStatusKind.paused;
      case 'completed':
        return QueueItemStatusKind.completed;
      case 'cancelled':
      case 'canceled':
        return QueueItemStatusKind.cancelled;
      case 'failed':
      case 'error':
        return QueueItemStatusKind.failed;
      case 'skipped':
        return QueueItemStatusKind.skipped;
      default:
        return QueueItemStatusKind.unknown;
    }
  }

  /// Whether `POST /queue/duplicate` can copy this job, as the web's
  /// `canDuplicate`: queued or printing, with a file that outlives dispatch.
  /// The wire status, not [statusKind]: the route compares it exactly. Beyond
  /// the web's rule, a job whose archive was deleted is left out: the route
  /// answers that archive as missing and skips the job.
  bool get canDuplicate =>
      (status == 'pending' || status == 'printing') &&
      !archiveDeleted &&
      !(cleanupLibraryAfterDispatch && archiveId == null);

  /// Whether item is active (pending, scheduled, printing, or paused).
  bool get isActive =>
      statusKind == QueueItemStatusKind.printing ||
      statusKind == QueueItemStatusKind.paused ||
      statusKind == QueueItemStatusKind.pending ||
      statusKind == QueueItemStatusKind.scheduled;
}

List<PrintVariant> _variantsFromJson(dynamic value) =>
    parseJsonList(value, PrintVariant.fromJson);

List<ColorSubstitution> _colorSubstitutionsFromJson(dynamic value) =>
    parseJsonList(value, ColorSubstitution.fromJson);

/// One entry of `PrintQueueItemResponse.color_substitutions`: slot [slotId]
/// (1-based, as the file numbers its filaments) printed from [tray] in [got]
/// where the file asked for [wanted]. Both colours are `#RRGGBB`; [type] is the
/// file's material for that slot and can be empty.
@JsonSerializable(createToJson: false, fieldRename: FieldRename.snake)
class ColorSubstitution {
  const ColorSubstitution({
    required this.slotId,
    required this.wanted,
    required this.got,
    this.type = '',
    this.tray,
  });

  factory ColorSubstitution.fromJson(Map<String, dynamic> json) =>
      _$ColorSubstitutionFromJson(json);

  final int slotId;
  final String wanted;
  final String got;

  @JsonKey(defaultValue: '')
  final String type;
  final int? tray;
}

/// `{"2": 1}` → `{2: 1}`: the group ids JSON had to stringify, back to ints.
Map<int, int>? _toRackChoiceOrNull(dynamic value) =>
    parseJsonMapByIdOrNull(value, toIntOrNull);

/// What the scheduler writes into `error_message` of a job it skips behind a
/// failed print (`print_scheduler.py`). The exact string is the only thing that
/// tells this skip from the other reasons a job gets skipped, and the resume
/// route restores by the same comparison (`print_queue.py`).
const kPreviousFailureGate = 'Previous print failed or was aborted';

/// A printer whose queue is held by a failed print: how many jobs the gate
/// skipped on it.
typedef GateBlockedPrinter = ({int printerId, String name, int skipped});

/// The printers [items] show as held by [kPreviousFailureGate], by name — the
/// web's `gateBlockedPrinters` (`QueuePage.tsx`). A skipped job with no printer
/// has no queue to resume, and any other skip reason keeps its own handling.
/// [fallbackName] names a printer the row gives no name for.
List<GateBlockedPrinter> gateBlockedPrinters(
  Iterable<QueueItem> items, {
  required String Function(int printerId) fallbackName,
}) {
  final byPrinter = <int, ({String name, int count})>{};
  for (final item in items) {
    final printerId = item.printerId;
    if (printerId == null ||
        item.statusKind != QueueItemStatusKind.skipped ||
        item.errorMessage != kPreviousFailureGate) {
      continue;
    }
    final seen = byPrinter[printerId];
    byPrinter[printerId] = (
      name: seen?.name ?? item.printerName ?? fallbackName(printerId),
      count: (seen?.count ?? 0) + 1,
    );
  }
  return [
    for (final e in byPrinter.entries)
      (printerId: e.key, name: e.value.name, skipped: e.value.count),
  ]..sort((a, b) => compareIgnoringCase(a.name, b.name));
}

/// What the scheduler writes into `waiting_reason` of an "any model" job held
/// because the last print failed on every free printer of the model
/// (`MODEL_GATE_WAIT_REASON`, `print_scheduler.py`). Such a job waits instead of
/// being skipped, so [gateBlockedPrinters] never sees it.
const kModelGateWaitReason =
    'The last print failed on every free matching printer';

/// A printer model whose "any printer" jobs are held by a failed print, and how
/// many.
typedef GateBlockedModel = ({String model, int waiting});

/// The models [items] show as held by a failed print — the web's
/// `gateBlockedModels` (`QueuePage.tsx`): pending, no printer yet, and each model
/// in the job's own [QueueItem.gateFailedModels] counts it once. A server that
/// sends no such list (before #3965) gets the older reading, the job's target
/// model together with [kModelGateWaitReason].
List<GateBlockedModel> gateBlockedModels(Iterable<QueueItem> items) {
  final counts = <String, int>{};
  for (final item in items) {
    if (item.statusKind != QueueItemStatusKind.pending ||
        item.printerId != null) {
      continue;
    }
    final named = item.gateFailedModels;
    final models = named ?? _legacyGateModels(item);
    for (final model in models) {
      if (model.isNotEmpty) counts[model] = (counts[model] ?? 0) + 1;
    }
  }
  return [for (final e in counts.entries) (model: e.key, waiting: e.value)]
    ..sort((a, b) => compareIgnoringCase(a.model, b.model));
}

List<String> _legacyGateModels(QueueItem item) {
  final model = item.targetModel;
  return model != null && item.waitingReason == kModelGateWaitReason
      ? [model]
      : const [];
}

/// The longest label the server takes (`QueueLabel`, a 422 past it).
const queueLabelMaxLength = 100;

/// Whether [label] holds [filter], as the web narrows the queue by label and the
/// server its history (`icontains`, #3847). A blank filter matches every job.
bool queueLabelMatches(String? label, String filter) {
  final wanted = filter.trim().toLowerCase();
  return wanted.isEmpty || (label ?? '').toLowerCase().contains(wanted);
}

/// Printing rows sort before every waiting one.
int queuePrintingFirst(QueueItem i) =>
    i.statusKind == QueueItemStatusKind.printing ? 0 : 1;

/// The queue as the app lists it: the active rows, printing pinned on top, the
/// rest by `position` with `id` as the tiebreaker — the server gives every job
/// position 1 until the queue is arranged.
List<QueueItem> activeQueue(List<QueueItem> items) =>
    items.where((i) => i.isActive).toList()..sort((a, b) {
      final byPrinting = queuePrintingFirst(a).compareTo(queuePrintingFirst(b));
      if (byPrinting != 0) return byPrinting;
      final byPos = a.position.compareTo(b.position);
      return byPos != 0 ? byPos : a.id.compareTo(b.id);
    });
