import 'package:app_util/app_util.dart';
import 'package:json_annotation/json_annotation.dart';

import 'json_utils.dart';

part 'maintenance.g.dart';

/// Urgency of maintenance task calculated from server flags.
enum MaintenanceSeverity { ok, warning, due }

/// What a task's interval is counted in; [Enum.name] is the wire value.
/// Prints and grams are counted from the print log (server #3086): every print
/// that ran counts, whatever its outcome.
enum MaintenanceInterval {
  hours(100),
  days(30),
  prints(50),
  grams(1000);

  const MaintenanceInterval(this.suggested);

  /// The interval a new task starts with when this unit is picked
  /// (`DEFAULT_INTERVAL`, `MaintenancePage.tsx`).
  final int suggested;

  bool get isCounted => this == prints || this == grams;

  /// A missing or unknown value reads as print hours, as on the web
  /// (`item.interval_type || 'hours'`).
  static MaintenanceInterval of(String? wire) =>
      values.asNameMap()[wire] ?? hours;
}

/// Maintenance overview for single printer from `GET /maintenance/overview`
/// (and `GET /maintenance/printers/{id}`) — `PrinterMaintenanceOverview`.
/// Defensive parsing: besides IDs, all numeric via tolerant helpers accepting
/// int/num/string, unknown keys ignored.
@JsonSerializable(createToJson: false, fieldRename: FieldRename.snake)
class PrinterMaintenanceOverview {
  const PrinterMaintenanceOverview({
    required this.printerId,
    required this.printerName,
    this.printerModel,
    this.totalPrintHours = 0,
    this.maintenanceItems = const [],
    this.dueCount = 0,
    this.warningCount = 0,
  });

  factory PrinterMaintenanceOverview.fromJson(Map<String, dynamic> json) =>
      _$PrinterMaintenanceOverviewFromJson(json);

  final int printerId;
  final String printerName;
  final String? printerModel;

  @JsonKey(fromJson: toDouble)
  final double totalPrintHours;

  @JsonKey(fromJson: _maintenanceItemsFromJson)
  final List<MaintenanceStatus> maintenanceItems;

  @JsonKey(fromJson: toInt)
  final int dueCount;

  @JsonKey(fromJson: toInt)
  final int warningCount;

  /// Overdue items (disappear after counter reset). Excludes tasks the user
  /// muted server-side — [MaintenanceStatus.enabled] — so a disabled task
  /// never resurfaces here even while its counter stays overdue.
  List<MaintenanceStatus> get dueItems => [
    for (final i in maintenanceItems)
      if (i.enabled && i.isDue) i,
  ];
}

/// State of a single maintenance task (`MaintenanceStatus`).
@JsonSerializable(createToJson: false, fieldRename: FieldRename.snake)
class MaintenanceStatus {
  const MaintenanceStatus({
    required this.id,
    required this.printerId,
    this.printerName,
    this.printerModel,
    required this.maintenanceTypeId,
    required this.maintenanceTypeName,
    this.maintenanceTypeIcon,
    this.maintenanceTypeWikiUrl,
    this.enabled = true,
    this.intervalHours = 0,
    this.intervalType = 'hours',
    this.currentHours = 0,
    this.hoursSinceMaintenance = 0,
    this.hoursUntilDue = 0,
    this.daysSinceMaintenance,
    this.daysUntilDue,
    this.countSinceMaintenance,
    this.countUntilDue,
    this.servesCounts = false,
    this.isDue = false,
    this.isWarning = false,
    this.lastPerformedAtRaw,
  });

  factory MaintenanceStatus.fromJson(Map<String, dynamic> json) =>
      _$MaintenanceStatusFromJson(json);

  final int id;
  final int printerId;
  final String? printerName;
  final String? printerModel;
  final int maintenanceTypeId;
  final String maintenanceTypeName;

  /// Lucide-style icon name (e.g. "Droplet", "Flame") — mapped to Material in
  /// [maintenance_icons.dart]. Server may omit.
  final String? maintenanceTypeIcon;
  final String? maintenanceTypeWikiUrl;

  final bool enabled;

  @JsonKey(fromJson: toDouble)
  final double intervalHours;

  /// Interval unit (e.g. "hours"). Raw, not enum-backed.
  final String intervalType;

  @JsonKey(fromJson: toDouble)
  final double currentHours;

  @JsonKey(fromJson: toDouble)
  final double hoursSinceMaintenance;

  @JsonKey(fromJson: toDouble)
  final double hoursUntilDue;

  @JsonKey(fromJson: toDoubleOrNull)
  final double? daysSinceMaintenance;

  @JsonKey(fromJson: toDoubleOrNull)
  final double? daysUntilDue;

  /// Prints or grams since the task was last done, and what is left of the
  /// interval; null on the clock types and from an older server.
  @JsonKey(fromJson: toDoubleOrNull)
  final double? countSinceMaintenance;

  @JsonKey(fromJson: toDoubleOrNull)
  final double? countUntilDue;

  /// The payload named the count fields, so the server takes the counted
  /// interval types: a newer one sends them as null on every other task.
  @JsonKey(readValue: _namesCounts)
  final bool servesCounts;

  final bool isDue;
  final bool isWarning;

  /// ISO8601 (sometimes with "Z", sometimes without) — parsed to [lastPerformedAt].
  @JsonKey(name: 'last_performed_at')
  final String? lastPerformedAtRaw;

  DateTime? get lastPerformedAt => dateTimeFromJson(lastPerformedAtRaw);

  MaintenanceSeverity get severity => isDue
      ? MaintenanceSeverity.due
      : isWarning
      ? MaintenanceSeverity.warning
      : MaintenanceSeverity.ok;

  MaintenanceInterval get interval => MaintenanceInterval.of(intervalType);

  /// What is left of the interval in its own unit, negative once overdue
  /// (`getStatusText`, `MaintenancePage.tsx`). The server sends 0 as
  /// [hoursUntilDue] on every other type, and still counts
  /// [hoursSinceMaintenance] there, so both speak for print hours only.
  double get remaining => switch (interval) {
    MaintenanceInterval.hours => hoursUntilDue,
    MaintenanceInterval.days => daysUntilDue ?? 0,
    MaintenanceInterval.prints ||
    MaintenanceInterval.grams => countUntilDue ?? 0,
  };

  /// Progress to due date in range 0..1 (for progress bar). Beyond due clamped to 1.
  double get progress {
    if (intervalHours <= 0) return 0;
    final done = switch (interval) {
      MaintenanceInterval.hours => hoursSinceMaintenance,
      MaintenanceInterval.days => daysSinceMaintenance ?? 0,
      MaintenanceInterval.prints ||
      MaintenanceInterval.grams => countSinceMaintenance ?? 0,
    };
    return (done / intervalHours).clamp(0, 1).toDouble();
  }

  /// The web's order within a printer: due, then warning, then by task type.
  /// What is left cannot order tasks counted in different units.
  static int byUrgency(MaintenanceStatus a, MaintenanceStatus b) {
    int rank(MaintenanceStatus s) => s.severity.index;
    final urgency = rank(b).compareTo(rank(a));
    return urgency != 0
        ? urgency
        : a.maintenanceTypeId.compareTo(b.maintenanceTypeId);
  }
}

Object? _namesCounts(Map<dynamic, dynamic> json, String _) =>
    json.containsKey('count_since_maintenance');

/// Maintenance type in the catalog (`MaintenanceTypeResponse`) — a task
/// definition (system default or user custom) with its default interval.
@JsonSerializable(createToJson: false, fieldRename: FieldRename.snake)
class MaintenanceType {
  const MaintenanceType({
    required this.id,
    required this.name,
    this.description,
    this.defaultIntervalHours = 100,
    this.intervalType = 'hours',
    this.icon,
    this.wikiUrl,
    this.isSystem = false,
  });

  factory MaintenanceType.fromJson(Map<String, dynamic> json) =>
      _$MaintenanceTypeFromJson(json);

  final int id;
  final String name;
  final String? description;

  @JsonKey(fromJson: toDouble)
  final double defaultIntervalHours;

  /// A [MaintenanceInterval] name.
  final String intervalType;

  /// Lucide-style icon name (mapped to Material in [maintenance_icons.dart]).
  final String? icon;

  /// Documentation link for the task (custom types).
  final String? wikiUrl;

  /// System (default) types can't be hard-deleted (only hidden/restored) and
  /// apply to printers automatically; custom types are user-managed.
  final bool isSystem;

  MaintenanceInterval get interval => MaintenanceInterval.of(intervalType);
}

/// Create/update body for a maintenance type (`MaintenanceTypeCreate`/`Update`).
/// Null fields are omitted so a PATCH only touches what changed. A default
/// type's [name] stays null: the server refuses a different name or
/// description there (#4052), and an older one would let it break tracking.
class MaintenanceTypeDraft {
  const MaintenanceTypeDraft({
    this.name,
    this.description,
    this.defaultIntervalHours,
    this.intervalType,
    this.icon,
    this.wikiUrl,
  });

  final String? name;
  final String? description;
  final double? defaultIntervalHours;
  final String? intervalType;
  final String? icon;
  final String? wikiUrl;

  Map<String, dynamic> toJson() => {
    if (name != null) 'name': name,
    if (description != null) 'description': description,
    if (defaultIntervalHours != null)
      'default_interval_hours': defaultIntervalHours,
    if (intervalType != null) 'interval_type': intervalType,
    if (icon != null) 'icon': icon,
    if (wikiUrl != null) 'wiki_url': wikiUrl,
  };
}

/// Maintenance execution history entry (`MaintenanceHistoryResponse`).
@JsonSerializable(createToJson: false, fieldRename: FieldRename.snake)
class MaintenanceHistoryEntry {
  const MaintenanceHistoryEntry({
    required this.id,
    required this.printerMaintenanceId,
    this.performedAt,
    this.hoursAtMaintenance = 0,
    this.notes,
  });

  factory MaintenanceHistoryEntry.fromJson(Map<String, dynamic> json) =>
      _$MaintenanceHistoryEntryFromJson(json);

  final int id;
  final int printerMaintenanceId;

  @JsonKey(name: 'performed_at')
  final String? performedAt;

  @JsonKey(fromJson: toDouble)
  final double hoursAtMaintenance;

  final String? notes;

  DateTime? get performedAtDate => dateTimeFromJson(performedAt);
}

/// One reset in a printer's maintenance log (`MaintenanceLogEntryResponse`,
/// server #3557). The names are copies the server keeps: [printerId] and
/// [maintenanceTypeId] go null when the printer or the custom task is deleted,
/// and the names stay. [performedByUsername] is null when authentication was
/// off, and "API key: …" for a key without an owner.
@JsonSerializable(createToJson: false, fieldRename: FieldRename.snake)
class MaintenanceLogEntry {
  const MaintenanceLogEntry({
    required this.id,
    this.printerId,
    this.printerName = '',
    this.maintenanceTypeId,
    this.maintenanceTypeName = '',
    this.hoursAtMaintenance = 0,
    this.notes,
    this.performedById,
    this.performedByUsername,
    this.performedAt,
  });

  factory MaintenanceLogEntry.fromJson(Map<String, dynamic> json) =>
      _$MaintenanceLogEntryFromJson(json);

  final int id;
  final int? printerId;

  @JsonKey(defaultValue: '')
  final String printerName;
  final int? maintenanceTypeId;

  @JsonKey(defaultValue: '')
  final String maintenanceTypeName;

  /// The printer's running hours when the task was reset.
  @JsonKey(fromJson: toDouble)
  final double hoursAtMaintenance;
  final String? notes;
  final int? performedById;
  final String? performedByUsername;
  final String? performedAt;

  /// UTC, even where the server leaves the `Z` off.
  DateTime? get performedAtDate => dateTimeFromJson(performedAt);
}

/// A page of the log: [total] entries match in all, and [received] rows came
/// back, of which [items] are the ones that parsed. The next page starts after
/// [received], not after [items], or one row that does not parse would be asked
/// for again for ever.
typedef MaintenanceLogPage = ({
  List<MaintenanceLogEntry> items,
  int total,
  int received,
});

List<MaintenanceStatus> _maintenanceItemsFromJson(dynamic value) =>
    parseJsonList(value, MaintenanceStatus.fromJson);
