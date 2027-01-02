import '../models/value_equality.dart';

/// A server capability the app has to gate, because an older bambuddy either
/// refuses it or — worse — accepts the request and silently ignores it.
///
/// Paired with the release that introduced it in [ServerVersion.introducedIn].
/// Why each row exists, what an older server does without it and what being
/// early costs are in `docs/20-server-gates.md` — read that before adding a gate.
enum ServerFeature {
  /// `bed_levelling` / `flow_cali` / `nozzle_offset_cali` as `off`/`on`/`auto`
  /// instead of booleans; `auto` is a 422 below it.
  triStateCalibration,

  /// The chamber accepts targets up to 65 °C instead of 60.
  chamberTemp65,

  /// `POST /library/variant-groups` and `variants[]` on queue create.
  crossModelVariants,

  /// `auto_orient` / `auto_arrange` on `SliceRequest`, dropped silently below.
  sliceLayoutOptions,

  /// `process_overrides` on `SliceRequest` + `GET /slicer/preset-values`.
  processOverrides,

  /// `GET /printer-sensor-history/{id}` — the temperature tiles' chart.
  printerSensorHistory,

  /// `GET /users/slim`. **`StatsRepository` probes for this and must keep
  /// doing so** — see `docs/20-server-gates.md`.
  usersSlimListing,

  /// `cost` / `energy_kwh` / `energy_cost` on a print-log entry, plus
  /// `sort_by` / `sort_dir`; both halves are silent below it.
  printLogCostEnergy,

  /// `starting_position` on the two label routes, taken and ignored below it.
  labelStartingPosition,

  /// `fields`, `format` and `dpi` on the two label routes, taken and ignored below it.
  labelFields,

  /// The `62x29` die-cut tape and the QL-600 on the server's label printer, the
  /// two DYMO label templates and the 4 x 6 inch sheet page. An older server
  /// refuses each of them.
  labelStock141,

  /// `POST /printers/{id}/files/download-job` and the two routes with it.
  printerFilesDownloadJob,

  /// `GET/POST/DELETE /scheduled-dryings`.
  scheduledDryings,

  /// `GET /printers/{id}/ams/{ams}/drying-plan` and `dry_duration_hours` on the unit.
  dryingPlan,

  /// `GET /printers/{id}/external-slots` and `PUT …/{tray_id}`: a name and a link per external input.
  externalSlots,

  /// `GET /archives/{id}/printer-media` and the media-download token pair.
  archivePrinterMedia,

  /// `GET /location-ha-sensors/` and the per-location readings behind it.
  locationHaSensors,

  /// `/printer-locations/*` — the managed list of printer locations.
  printerLocations,

  /// `GET/PUT /inventory/spools/{id}/filament-presets` and the Spoolman twin.
  spoolModelPresets,

  /// `POST /ams/load` and `/ams/unload` take an AMS-HT's unit id, 128..135;
  /// a 400 below it.
  amsHtLoad,

  /// `printer_id` / `target_model` on `POST /library/files/add-to-queue`,
  /// taken and ignored below it.
  libraryQueueTarget,

  /// `photo_count` / `external_url` / `has_notes` on a library listing, and
  /// `/library/files/{id}/photos`.
  libraryFileExtras,

  /// `GET /queue/batches` — the orders screen at all.
  batchListing,

  /// `POST /queue/batches` (grouping queue items by hand) and `…/ungroup`;
  /// below it a batch only comes from a `quantity > 1` create.
  batchGrouping,

  /// Per-plate targets on `/queue/batches` plus `PATCH` and `/dispatch` on a
  /// batch; `plates` on create is taken and ignored below it.
  batchOrders,

  /// Post-print outcome verdicts on an archive and `confirm_outcome` on a
  /// queue item (#1898); both are taken and ignored below it.
  printOutcome,

  /// `can_send_notifications` on an API key, taken and ignored below it.
  apiKeyNotificationScope,

  /// `/inventory/suppliers*` and a spool's supplier assignments.
  spoolSuppliers,

  /// `material_number` on a spool, in the bulk edit and in
  /// `GET /inventory/stats/material-numbers` (#2870). Taken and ignored below
  /// it by both spool schemas.
  spoolMaterialNumber,

  /// `last_dried_at` / `last_dried_temp` / `last_dried_hours` on a spool, and
  /// `last_dried_at` on its update (#2863). The update key is taken and ignored
  /// below it.
  spoolLastDried,

  /// `/inventory/profile-defaults/*` — the slicer preset, presets per model and
  /// K profiles a new spool of a product starts with (#1326).
  profileDefaults,

  /// `move` on the two slot-assignment routes: the spool leaves its old slot in
  /// the same commit. Taken and ignored below it, which leaves it in two slots.
  assignmentMove,

  /// Each print of an archive keeps its own note, photos, video and verdict: a
  /// `notes` key on `PATCH /print-log/{id}` and `run_id` on `PATCH
  /// /archives/{id}`. Both are taken and ignored below it.
  archiveRuns,

  /// `/archives/merge-count`, `merge-preview` and `merge`: duplicate archives
  /// of one file merged into one. An older server answers 422 (its
  /// `/archives/{archive_id}` takes the path), never a silent drop.
  archiveMerge,

  /// `/archives/prints`: every print that ended in a date range, the archive
  /// calendar's source. An older server answers 422 (path capture as above).
  archiveCalendar,

  /// `/label-templates` and `template: "custom"` with a `layout` on the two
  /// label routes: a sheet of the user's own measures, saved under a name. An
  /// older server answers 404 to the first and 422 to the second.
  labelTemplates,

  /// `wled_config` on a printer and the `/printers/{id}/wled/*` routes: WLED
  /// presets switched by printer state. `PrinterUpdate` takes and ignores the
  /// field below it; the routes 404.
  wled,

  /// `POST /printers/{id}/ams/unload-all`: every loaded AMS 3H slot of an H3C
  /// at once, as its touchscreen's Unload All. An older server answers 404.
  ams3hUnloadAll,

  /// `POST /queue/duplicate`: another copy of queued or printing jobs at the end
  /// of the queue. An older server answers 404 or 405.
  queueDuplicate,

  /// `clears_plate` on a queue job, a library file and an archive: the job skips
  /// the plate-clear confirmation after it. `PrintQueueItemCreate`, the update and
  /// the bulk update take an unknown field and drop it without a word, so the
  /// switch must be hidden on an older server, not just left unsent.
  clearsPlate,

  /// Queued, printing, failed and rejected counts on a project's
  /// `file-progress`. An older server sends the finished count alone.
  projectFileStatus,

  /// `label` on a queue job, such as an order number, and `?label=` on the queue
  /// history and its clear. An older server drops it from a write without a word.
  queueLabel,

  /// `restrict_filaments`, `filament_rule_mode` and `filament_rules` on a
  /// group. An older server drops them from a write without a word.
  groupFilamentRules,

  /// The nozzle a slice is cut for: `nozzle_volume_type` and `filament_map` on a
  /// slice request and on a pipeline. All dropped without a word by an older
  /// server.
  sliceNozzles,

  /// `design_filament_setting_keys` and `filament_setting_overrides` on a slice
  /// request: a temperature, flow, retraction or speed per filament slot. Both are
  /// dropped without a word by an older server.
  sliceFilamentSettings,

  /// `one_file_per_plate` on a slice request: every plate of a 3MF saved as its
  /// own file. An older server drops it and writes one multi-plate file.
  sliceOnePerPlate,

  /// `copies` on a slice request: the plate repeated on one bed. An older server
  /// drops it and slices one.
  sliceCopies,

  /// `extra_target_models` on a queue job: more models of the same G-code
  /// family it may run on. An older server drops it from a write without a word.
  queueExtraModels,

  /// `object_rotations` on a slice request: each object turned and moved on
  /// the plate. An older server drops it and slices the file as it is.
  sliceObjectRotations,

  /// `provider` on `POST /printers/`: a printer that is not a Bambu (Printbuddy).
  /// No Bambuddy release has it, so the row is a threshold none reaches; a
  /// server that has it says so (`provider` on its printer rows, or its schema).
  printerProviders,

  /// `POST /printers/{id}/files/upload` and `…/files/start`: send a G-code file to
  /// the printer's storage and print it from there (Printbuddy). No Bambuddy
  /// release has either, so the row is a threshold none reaches.
  printerFileUpload,

  /// `GET /queue/todo`: what the queue waits on, by printer. An older server
  /// answers 422: `todo` is read as a job id.
  queueTodo,

  /// `GET /maintenance/printers/{id}/log` and its export, cleanup and delete
  /// routes: a log of every reset, with who, when and a comment. An older server
  /// answers 404 or 405.
  maintenanceLog,

  /// `prints` and `grams` as a maintenance interval type. An older server
  /// answers 422 to either.
  maintenanceCountedIntervals,
}

/// A bambuddy server version, comparable across both numbering schemes the
/// project has used (`0.2.4.9`, `1.2.5.1`) plus daily builds like
/// `1.2.6b1-daily.20260729`.
///
/// Parsing and ordering mirror `updates.py::parse_version` / `is_newer_version`
/// so that "newer" means here what it means there — including the rule that a
/// release outranks any prerelease of the same base.
class ServerVersion with ValueEquality implements Comparable<ServerVersion> {
  const ServerVersion({
    required this.raw,
    required this.major,
    required this.minor,
    required this.patch,
    required this.micro,
    required this.isPrerelease,
    required this.prereleaseNum,
  });

  /// Verbatim, because a build the parser flattens still has to be
  /// reproducible from what the About screen and the log show.
  final String raw;

  final int major;
  final int minor;
  final int patch;

  /// Fourth component (`0.2.4.**9**`), `0` when the version has only three.
  final int micro;

  final bool isPrerelease;

  /// The `N` of `b1` / `rc2`; `0` for a release.
  final int prereleaseNum;

  static final _daily = RegExp(r'-daily\.\d+$');
  static final _leadingV = RegExp(r'^v+');
  static final _pattern = RegExp(
    r'^(\d+)\.(\d+)\.(\d+)(?:\.(\d+))?(?:b|beta|alpha|rc)?(\d+)?',
  );
  static final _letter = RegExp('[a-zA-Z]');

  /// Never throws: this runs on a value a server handed us.
  static ServerVersion? tryParse(String? value) {
    if (value == null) return null;
    final raw = value.trim();
    if (raw.isEmpty) return null;

    // Same order the server strips in: `v` prefix, then the daily suffix.
    final cleaned = raw.replaceFirst(_leadingV, '').replaceFirst(_daily, '');
    final m = _pattern.firstMatch(cleaned);
    if (m == null) return null;

    // `\d+` has no ceiling, and `int.parse` throws past 64 bits: a number that
    // size is not a version this build knows, so it reads as one it does not.
    final major = int.tryParse(m.group(1)!);
    final minor = int.tryParse(m.group(2)!);
    final patch = int.tryParse(m.group(3)!);
    if (major == null || minor == null || patch == null) return null;

    return ServerVersion(
      raw: raw,
      major: major,
      minor: minor,
      patch: patch,
      micro: int.tryParse(m.group(4) ?? '') ?? 0,
      // Matches the server: any letter left after the daily suffix is stripped
      // marks a prerelease, so `1.2.6b1` counts and a bare `1.2.6` does not.
      isPrerelease: _letter.hasMatch(cleaned),
      prereleaseNum: int.tryParse(m.group(5) ?? '') ?? 0,
    );
  }

  /// Capabilities no release number answers: a flavor that has them says so
  /// itself (rows, or its schema). A test that asks whether a version supports
  /// every feature skips these, and says why.
  static const flavorOnly = {
    ServerFeature.printerProviders,
    ServerFeature.printerFileUpload,
  };

  /// Which release introduced each capability. Values are the **numeric base
  /// only**, because that is all [supports] compares: a feature ships during
  /// its release's beta cycle, so `1.2.6b1` counts as 1.2.6.
  ///
  /// Thresholds, not observations — the server revealing a capability outranks
  /// this table. Each row's server issue, and what being early costs, are in
  /// `docs/20-server-gates.md`.
  static const introducedIn = <ServerFeature, (int, int, int, int)>{
    ServerFeature.triStateCalibration: (1, 2, 5, 0),
    ServerFeature.chamberTemp65: (1, 2, 5, 7),
    ServerFeature.crossModelVariants: (1, 2, 5, 7),
    ServerFeature.sliceLayoutOptions: (1, 2, 5, 7),
    ServerFeature.processOverrides: (1, 2, 5, 7),
    ServerFeature.usersSlimListing: (1, 2, 5, 7),
    ServerFeature.printLogCostEnergy: (1, 2, 5, 7),
    // Not a typo: the route shipped in v0.2.4.8, before the scheme changed to
    // 1.2.5, and every 1.x outranks that. `(1, 2, 4, 8)` would hide the chart
    // on the 0.2.4.x servers that serve it.
    ServerFeature.printerSensorHistory: (0, 2, 4, 8),
    ServerFeature.labelStartingPosition: (1, 2, 5, 7),
    // Measured against the images, not read off the changelog: 1.2.5.6 answers
    // a PDF to `format: png`, 1.2.5.7 answers the PNG.
    ServerFeature.labelFields: (1, 2, 5, 7),
    ServerFeature.labelStock141: (1, 4, 1, 0),
    ServerFeature.printerFilesDownloadJob: (1, 2, 5, 7),
    ServerFeature.scheduledDryings: (1, 2, 5, 7),
    ServerFeature.archivePrinterMedia: (1, 2, 5, 7),
    ServerFeature.locationHaSensors: (1, 2, 5, 7),
    ServerFeature.printerLocations: (1, 2, 6, 0),
    ServerFeature.spoolModelPresets: (1, 2, 5, 7),
    // Measured against the images: 1.2.5.7 answers 400 to tray_id 128, 1.3.0
    // loads it.
    ServerFeature.amsHtLoad: (1, 3, 0, 0),
    ServerFeature.libraryQueueTarget: (1, 2, 5, 6),
    ServerFeature.libraryFileExtras: (1, 2, 5, 7),
    // Old numbering, as for the heater history: every 1.x outranks it.
    ServerFeature.batchListing: (0, 2, 3, 0),
    ServerFeature.batchGrouping: (0, 2, 4, 8),
    ServerFeature.batchOrders: (1, 2, 5, 3),
    ServerFeature.printOutcome: (1, 2, 5, 7),
    ServerFeature.apiKeyNotificationScope: (1, 2, 5, 7),
    ServerFeature.spoolSuppliers: (1, 2, 5, 7),
    ServerFeature.spoolMaterialNumber: (1, 2, 5, 7),
    ServerFeature.spoolLastDried: (1, 2, 6, 0),
    ServerFeature.profileDefaults: (1, 2, 6, 0),
    ServerFeature.assignmentMove: (1, 3, 0, 0),
    ServerFeature.archiveRuns: (1, 3, 0, 0),
    ServerFeature.archiveMerge: (1, 3, 0, 0),
    ServerFeature.archiveCalendar: (1, 3, 0, 0),
    ServerFeature.labelTemplates: (1, 3, 0, 0),
    ServerFeature.wled: (1, 3, 1, 0),
    ServerFeature.ams3hUnloadAll: (1, 3, 3, 0),
    ServerFeature.queueDuplicate: (1, 3, 3, 0),
    ServerFeature.clearsPlate: (1, 3, 3, 0),
    ServerFeature.sliceNozzles: (1, 3, 3, 0),
    ServerFeature.sliceFilamentSettings: (1, 3, 3, 0),
    ServerFeature.queueTodo: (1, 3, 3, 0),
    ServerFeature.dryingPlan: (1, 3, 3, 0),
    ServerFeature.externalSlots: (1, 3, 3, 0),
    // No Bambuddy has `provider`; the declared rung and the rows say yes where it is.
    ServerFeature.printerProviders: (999, 0, 0, 0),
    ServerFeature.printerFileUpload: (999, 0, 0, 0),
    ServerFeature.queueLabel: (1, 3, 3, 0),
    ServerFeature.groupFilamentRules: (1, 3, 3, 0),
    ServerFeature.projectFileStatus: (1, 3, 3, 0),
    ServerFeature.maintenanceLog: (1, 3, 2, 0),
    ServerFeature.maintenanceCountedIntervals: (1, 3, 3, 0),
    ServerFeature.sliceOnePerPlate: (1, 4, 1, 0),
    ServerFeature.sliceCopies: (1, 4, 1, 0),
    ServerFeature.queueExtraModels: (1, 4, 2, 0),
    ServerFeature.sliceObjectRotations: (1, 4, 1, 0),
  };

  /// Whether this server is at or past the release that introduced [feature].
  bool supports(ServerFeature feature) {
    final since = introducedIn[feature];
    // An unmapped feature is a programming error, but answering "no" keeps the
    // app on the contract every server generation accepts.
    if (since == null) return false;
    return !baseBelow(since);
  }

  /// Whether the numeric base is below [release] — prerelease status ignored,
  /// as in [supports].
  bool baseBelow((int, int, int, int) release) {
    final threshold = [release.$1, release.$2, release.$3, release.$4];
    final mine = _base;
    for (var i = 0; i < mine.length; i++) {
      final c = mine[i].compareTo(threshold[i]);
      if (c != 0) return c < 0;
    }
    return false;
  }

  /// Highest chamber target the server will accept, in °C — the one gate no
  /// observation can settle, since the only probe would be a real command
  /// heating somebody's chamber. See `docs/20-server-gates.md`.
  int get chamberMaxTargetC => supports(ServerFeature.chamberTemp65)
      ? chamberMaxTargetRaisedC
      : chamberMaxTargetLegacyC;

  /// The ceiling the app keeps below 1.2.5.7, and what an unknown
  /// version is assumed to take.
  static const chamberMaxTargetLegacyC = 60;

  /// The ceiling offered from 1.2.5.7; the server itself raised it in 1.2.5.3.
  static const chamberMaxTargetRaisedC = 65;

  List<int> get _base => [major, minor, patch, micro];

  /// Prerelease status deliberately ignored — see [introducedIn].
  int _compareBase(ServerVersion other) {
    final mine = _base;
    final theirs = other._base;
    for (var i = 0; i < mine.length; i++) {
      final c = mine[i].compareTo(theirs[i]);
      if (c != 0) return c;
    }
    return 0;
  }

  @override
  int compareTo(ServerVersion other) {
    final base = _compareBase(other);
    if (base != 0) return base;
    // Same base: a release outranks a prerelease, then the higher beta number.
    if (isPrerelease != other.isPrerelease) return isPrerelease ? -1 : 1;
    return prereleaseNum.compareTo(other.prereleaseNum);
  }

  bool operator >=(ServerVersion other) => compareTo(other) >= 0;
  bool operator <(ServerVersion other) => compareTo(other) < 0;

  @override
  List<Object?> get props => [
    major,
    minor,
    patch,
    micro,
    isPrerelease,
    prereleaseNum,
  ];

  @override
  String toString() => raw;
}
