import 'package:app_util/app_util.dart';

import 'json_utils.dart';

/// What a to-do entry waits on (`QueueTodoEntry.kind`, server #3615). A kind
/// this app does not know is [unknown]: the entry is still listed, with the
/// server's own `detail` where it sent one.
enum QueueTodoKind {
  plateClear('plate_clear'),
  plateChangerEmpty('plate_changer_empty'),
  loadFilament('load_filament'),
  startStaged('start_staged'),
  sensorInterlock('sensor_interlock'),
  powerOnFailed('power_on_failed'),
  unknown('');

  const QueueTodoKind(this.wire);

  final String wire;

  static QueueTodoKind of(Object? raw) =>
      enumByWire(values, raw, (k) => k.wire) ?? unknown;
}

/// The tray of a spool that holds too little for the job (#3137). The slot is
/// as the inventory stores it: 255 the external holder, 128 and up an AMS-HT.
class TodoShortTray {
  const TodoShortTray({
    required this.amsId,
    required this.trayId,
    this.remainingGrams,
  });

  factory TodoShortTray.fromJson(Map<String, dynamic> json) => TodoShortTray(
    amsId: toIntOrNull(json['ams_id']) ?? 0,
    trayId: toIntOrNull(json['tray_id']) ?? 0,
    remainingGrams: toDoubleOrNull(json['remaining_grams']),
  );

  final int amsId;
  final int trayId;

  /// Null when the amount is not known.
  final double? remainingGrams;
}

/// One filament a waiting job needs: to load, or a spool that is too short.
class TodoFilament {
  const TodoFilament({
    required this.type,
    this.color = '',
    this.colorName = '',
    this.noStock = false,
    this.nozzle,
    this.hotendDiameter = '',
    this.hotendVolumeType = '',
    this.short = false,
    this.shortTrays = const [],
    this.requiredGrams,
  });

  factory TodoFilament.fromJson(Map<String, dynamic> json) => TodoFilament(
    type: json['type']?.toString() ?? '',
    color: json['color']?.toString() ?? '',
    colorName: json['color_name']?.toString() ?? '',
    noStock: json['no_stock'] == true,
    nozzle: toIntOrNull(json['nozzle']),
    hotendDiameter: json['hotend_diameter']?.toString() ?? '',
    hotendVolumeType: json['hotend_volume_type']?.toString() ?? '',
    short: json['short'] == true,
    shortTrays: parseJsonList(json['short_trays'], TodoShortTray.fromJson),
    requiredGrams: toDoubleOrNull(json['required_grams']),
  );

  final String type;

  /// `#RRGGBB`, or empty.
  final String color;
  final String colorName;

  /// No spool in the inventory has any of it left: it has to be bought.
  final bool noStock;

  /// The nozzle a dual-nozzle file wants it on: 0 right, 1 left, null none.
  final int? nozzle;

  /// The rack hotend an H3C / P3C file was sliced for (server #3883): "0.6"
  /// and the slicer's flow name. Empty when the file names none, and from
  /// older servers.
  final String hotendDiameter;
  final String hotendVolumeType;

  /// Loaded, but its spool holds less than the job needs.
  final bool short;

  /// The spool's tray; empty when it is not known or the entry lists several
  /// printers.
  final List<TodoShortTray> shortTrays;
  final double? requiredGrams;

  /// "PLA Red": what the filament is called without its colour dot.
  String get label => [type, colorName].where((s) => s.isNotEmpty).join(' ');
}

class TodoJob {
  const TodoJob({required this.id, required this.name, this.canStart = false});

  factory TodoJob.fromJson(Map<String, dynamic> json) => TodoJob(
    id: toIntOrNull(json['id']) ?? 0,
    name: json['name']?.toString() ?? '',
    canStart: json['can_start'] == true,
  );

  final int id;
  final String name;

  /// Whether the caller may start it now; only meaningful for a staged job.
  final bool canStart;
}

class TodoPrinter {
  const TodoPrinter({required this.id, required this.name});

  factory TodoPrinter.fromJson(Map<String, dynamic> json) => TodoPrinter(
    id: toIntOrNull(json['id']) ?? 0,
    name: json['name']?.toString() ?? '',
  );

  final int id;
  final String name;
}

class TodoEntry {
  const TodoEntry({
    required this.kind,
    this.jobs = const [],
    this.filaments = const [],
    this.printers = const [],
    this.detail,
    this.plateCapacity,
  });

  factory TodoEntry.fromJson(Map<String, dynamic> json) => TodoEntry(
    kind: QueueTodoKind.of(json['kind']),
    jobs: parseJsonList(json['jobs'], TodoJob.fromJson),
    filaments: parseJsonList(json['filaments'], TodoFilament.fromJson),
    printers: parseJsonList(json['printers'], TodoPrinter.fromJson),
    detail: json['detail']?.toString(),
    plateCapacity: toIntOrNull(json['plate_capacity']),
  );

  final QueueTodoKind kind;
  final List<TodoJob> jobs;

  /// What a `load_filament` entry waits for: filaments to load, or spools that
  /// are too short.
  final List<TodoFilament> filaments;

  /// Printers where loading [filaments] lets a model job start; empty for the
  /// other kinds.
  final List<TodoPrinter> printers;
  final String? detail;

  /// `plate_changer_empty`: the count a refill resets the changer to.
  final int? plateCapacity;

  /// Every filament is loaded but too little: a spool to replace, not one to
  /// load (the web's `shortOnly`).
  bool get shortOnly =>
      kind == QueueTodoKind.loadFilament &&
      filaments.isNotEmpty &&
      filaments.every((f) => f.short);
}

/// A printer, or a model whose "any printer" jobs wait, with what each needs.
class TodoGroup {
  const TodoGroup({
    this.printerId,
    required this.printerName,
    this.targetModel,
    this.printerModel,
    this.entries = const [],
  });

  factory TodoGroup.fromJson(Map<String, dynamic> json) => TodoGroup(
    printerId: toIntOrNull(json['printer_id']),
    printerName: json['printer_name']?.toString() ?? '',
    targetModel: json['target_model']?.toString(),
    printerModel: json['printer_model']?.toString(),
    entries: parseJsonList(json['entries'], TodoEntry.fromJson),
  );

  /// Null for a model group.
  final int? printerId;
  final String printerName;
  final String? targetModel;

  /// The printer's model, for naming its slots.
  final String? printerModel;
  final List<TodoEntry> entries;
}

/// `GET /queue/todo`: what the waiting queue needs a person for, by printer.
class QueueTodo {
  const QueueTodo({this.count = 0, this.groups = const []});

  factory QueueTodo.fromJson(Map<String, dynamic> json) => QueueTodo(
    count: toIntOrNull(json['count']) ?? 0,
    groups: parseJsonList(json['groups'], TodoGroup.fromJson),
  );

  static const empty = QueueTodo();

  final int count;
  final List<TodoGroup> groups;

  /// A group with no entries has nothing to show (the web filters them too).
  List<TodoGroup> get shown => [
    for (final g in groups)
      if (g.entries.isNotEmpty) g,
  ];
}
