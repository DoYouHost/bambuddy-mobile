import 'dart:math' as math;

import '../ams/drying_plan_notes.dart';
import '../ams/drying_presets.dart';

/// `MID_PRINT_FLOOR` and `MID_PRINT_MARGIN` (`drying_plan.py`).
const _midPrintFloor = 40;
const _midPrintMargin = 5;

/// The drying plan the demo serves (`GET /printers/{id}/ams/{ams}/drying-plan`,
/// server #3892), worked out as the server does from what the demo's own trays
/// hold: each spool takes what the preset table gives its material in this
/// dryer, the dryer runs the lowest temperature and the longest time, and the
/// spools that set them are named.
///
/// [spoolMaterial] is what the inventory says is assigned to a slot, by slot: a
/// slot the printer reports empty but that holds a spool there is planned as
/// that spool, and marked so (`assigned_not_loaded`). Null where the unit
/// cannot dry. While [printing] every temperature is held a little below the
/// table's (`_mid_print_cap`: 5 °C less, never under 40), as the server does.
Map<String, dynamic>? demoDryingPlan({
  required int printerId,
  required Map<String, dynamic> unit,
  required bool printing,
  required String? Function(int slot) spoolMaterial,
}) {
  final module = unit['module_type'] as String?;
  if (module != 'n3f' && module != 'n3s' && module != 'n10a') return null;
  final ht = module != 'n3f';
  final max = dryingMaxTemp(ht: ht);
  final dryerSlots = unit['dryer_slots'] is List
      ? [for (final s in unit['dryer_slots'] as List) s as int]
      : null;
  final rows = <Map<String, dynamic>>[];
  for (final raw in (unit['tray'] as List? ?? const [])) {
    final tray = raw as Map<String, dynamic>;
    final slot = tray['id'] as int;
    if (dryerSlots != null && !dryerSlots.contains(slot)) continue;
    final own = (tray['tray_type'] as String?)?.trim() ?? '';
    final loaded = own.isNotEmpty;
    final type = loaded ? own : spoolMaterial(slot)?.trim();
    if (type == null || type.isEmpty) {
      rows.add({'slot': slot});
      continue;
    }
    final key = dryingPresetKey(type, defaultDryingPresets);
    final preset = defaultDryingPresets[key]!;
    rows.add({
      'slot': slot,
      'material': type.split(' ').first.toUpperCase(),
      'filament_id': loaded ? tray['tray_info_idx'] : null,
      'name': loaded ? tray['tray_sub_brands'] : null,
      'filament': key,
      'source': 'material',
      'temp': () {
        final table = (ht ? preset.htTemp : preset.temp).clamp(
          dryingMinTemp,
          max,
        );
        return printing
            ? math.max(_midPrintFloor, table - _midPrintMargin)
            : table;
      }(),
      'hours': ht ? preset.htHours : preset.hours,
      'assigned_not_loaded': !loaded,
    });
  }
  final counted = [
    for (final r in rows)
      if (r['source'] != null) r,
  ];
  int? temp;
  int? hours;
  for (final r in counted) {
    final t = r['temp'] as int;
    final h = r['hours'] as int;
    if (temp == null || t < temp) temp = t;
    if (hours == null || h > hours) hours = h;
  }
  final limiting = [
    for (final r in counted)
      if (r['temp'] == temp) r['slot'] as int,
  ];
  final longest = [
    for (final r in counted)
      if (r['hours'] == hours) r['slot'] as int,
  ];
  for (final r in counted) {
    r['limiting'] = limiting.contains(r['slot']);
    r['longest'] = longest.contains(r['slot']);
  }
  return {
    'printer_id': printerId,
    'ams_id': unit['id'],
    'dryer': module,
    'printing': printing,
    'dryer_slots': dryerSlots,
    'temp': temp,
    'hours': hours,
    'filament': counted.isEmpty
        ? null
        : counted.firstWhere((r) => r['limiting'] == true)['filament'],
    // No spool is held to a lower temperature by the inlet, so it is the plan's.
    'inlet_safe_temp': temp,
    'pull_out_slots': const <int>[],
    'limiting_slots': limiting,
    'longest_slots': longest,
    'trays': rows,
  };
}
