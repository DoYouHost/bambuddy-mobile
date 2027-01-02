import 'package:app_util/app_util.dart';

import 'json_utils.dart';

/// What an AMS dryer should dry at — `GET /printers/{id}/ams/{ams}/drying-plan`
/// (server #3892, `schemas/printer.py::DryingPlanResponse`).
///
/// The same plan the server's auto-drying starts its cycles from, so the sheet
/// never works out a mixed dryer on its own: which temperature and time, which
/// spool sets each of them, and which spools it warns about.
class DryingPlan {
  const DryingPlan({
    required this.amsId,
    required this.printing,
    this.dryer = '',
    this.dryerSlots,
    this.temp,
    this.hours,
    this.filament,
    this.inletSafeTemp,
    this.pullOutSlots = const [],
    this.limitingSlots = const [],
    this.longestSlots = const [],
    this.trays = const [],
  });

  factory DryingPlan.fromJson(Map<String, dynamic> json) => DryingPlan(
    amsId: toInt(json['ams_id']),
    printing: toBoolOrFalse(json['printing']),
    dryer: toStringOrNull(json['dryer']) ?? '',
    // Null means the dryer heats the whole unit; an empty list, an AMS 3H that
    // has not reported its zone yet. The two are not the same.
    dryerSlots: json['dryer_slots'] is List
        ? intListFromJson(json['dryer_slots'])
        : null,
    temp: toIntOrNull(json['temp']),
    hours: toIntOrNull(json['hours']),
    filament: toStringOrNull(json['filament']),
    inletSafeTemp: toIntOrNull(json['inlet_safe_temp']),
    pullOutSlots: intListFromJson(json['pull_out_slots']),
    limitingSlots: intListFromJson(json['limiting_slots']),
    longestSlots: intListFromJson(json['longest_slots']),
    trays: [
      if (json['trays'] case final List<dynamic> rows)
        for (final row in rows)
          if (row is Map<String, dynamic>) DryingPlanTray.fromJson(row),
    ],
  );

  final int amsId;

  /// Whether the values are the ones for drying while printing.
  final bool printing;

  /// `module_type` of the dryer: `n3f`, `n3s`, `n10a`, `n11a`.
  final String dryer;
  final List<int>? dryerSlots;

  /// Null when no tray in the dryer has settings.
  final int? temp;
  final int? hours;

  /// The material the start command would name.
  final String? filament;

  /// What the dryer reaches with every filament end still in the AMS inlet.
  /// Bambu Studio's own recommendation above it needs [pullOutSlots] out first.
  final int? inletSafeTemp;
  final List<int> pullOutSlots;
  final List<int> limitingSlots;
  final List<int> longestSlots;
  final List<DryingPlanTray> trays;

  /// The plan's row for a slot.
  DryingPlanTray? tray(int slot) {
    for (final t in trays) {
      if (t.slot == slot) return t;
    }
    return null;
  }

  /// Whether the plan has anything to start from.
  bool get hasSettings => temp != null && hours != null;
}

/// One tray of the dryer in the plan (`DryingPlanTray`).
class DryingPlanTray {
  const DryingPlanTray({
    required this.slot,
    this.material,
    this.name,
    this.source,
    this.temp,
    this.hours,
    this.fullyDryable,
    this.limiting = false,
    this.longest = false,
    this.assignedNotLoaded = false,
    this.bypass = false,
  });

  factory DryingPlanTray.fromJson(Map<String, dynamic> json) => DryingPlanTray(
    slot: toInt(json['slot']),
    material: toStringOrNull(json['material']),
    name: toStringOrNull(json['name']),
    source: toStringOrNull(json['source']),
    temp: toIntOrNull(json['temp']),
    hours: toIntOrNull(json['hours']),
    fullyDryable: json['fully_dryable'] is bool
        ? json['fully_dryable'] as bool
        : null,
    limiting: toBoolOrFalse(json['limiting']),
    longest: toBoolOrFalse(json['longest']),
    assignedNotLoaded: toBoolOrFalse(json['assigned_not_loaded']),
    bypass: toBoolOrFalse(json['bypass']),
  );

  /// 0-based slot in the unit (an AMS 3H's 0-8).
  final int slot;

  /// The tray's first material word, upper case; null for an empty slot.
  final String? material;

  /// Bambu Studio's preset name for the filament, else the tray's own name.
  final String? name;

  /// `studio`, `tag` or `material`; null when the tray has no settings and so
  /// adds nothing to the plan.
  final String? source;

  /// °C this spool takes in this dryer (capped while printing).
  final int? temp;
  final int? hours;

  /// Studio: this AMS type dries it completely; null when unknown.
  final bool? fullyDryable;
  final bool limiting;
  final bool longest;

  /// The printer reports the slot empty and the inventory spool assigned to it
  /// (put in without feeding the filament) was planned instead.
  final bool assignedNotLoaded;

  /// A rack AMS slot the printer reports empty whose filament is fed through
  /// the hotend's bypass inlet: planned from that external input.
  final bool bypass;

  /// Whether the tray counts toward the plan's temperature.
  bool get counts => source != null && temp != null;
}
