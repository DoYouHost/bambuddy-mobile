import '../models/process_option.dart';

/// The options whose integer value names a filament slot: 0 = "no specific
/// filament, use whatever the region already prints with", 1..N = a project
/// slot.
///
/// The server panel's own set, copied rather than widened
/// (`frontend/src/utils/processFilamentSlots.ts::FILAMENT_SLOT_OPTIONS`).
/// `wipe_tower_filament` holds the same kind of integer and is deliberately not
/// among them: its 0 means "whichever is available, preferring non-soluble", so
/// offering it as "Default" would name a behaviour the slicer does not have.
const filamentSlotOptionKeys = <String>{
  'support_filament',
  'support_interface_filament',
  'outer_wall_filament_id',
  'inner_wall_filament_id',
  'top_surface_filament_id',
  'bottom_surface_filament_id',
  'internal_solid_filament_id',
  'sparse_infill_filament_id',
};

/// One project slot as the slice form has it, for labelling the pickers above.
class FilamentSlotChoice {
  const FilamentSlotChoice({
    required this.slot,
    required this.label,
    this.unused = false,
  });

  /// 1-based, matching the integer the slicer stores.
  final int slot;

  /// The picked preset's name, or whatever names the slot until one is picked.
  final String label;

  /// The plate's G-code does not consume this slot. Only ever true when the
  /// server really told used from unused — see `anyUnused`.
  final bool unused;
}

/// Whether [option] should offer the slice form's slots instead of a number
/// field. The type is checked too: should a re-vendor turn one of these into
/// something other than a plain int, the generic control for whatever it became
/// beats a slot dropdown over a value that is no longer a slot.
bool namesFilamentSlot(ProcessOption option) =>
    option.type == OptionType.coInt &&
    filamentSlotOptionKeys.contains(option.key);

const _supportSlotKeys = ['support_filament', 'support_interface_filament'];

const _supportsOff = <Object?>{false, 0, '0', 'false', 'False', '', null};

/// The filament slots a slice's process settings print with beyond the object
/// geometry (#3736): the support slots while supports are on, and every slot a
/// region picker names. [values] are the settings the slice runs with, the
/// preset's under the user's own. A port of the web's `processFilamentSlots`
/// (`utils/processFilamentSlots.ts`), which the server reads the same way.
Set<int> processFilamentSlots(Map<String, Object?> values) {
  Object? single(Object? v) => v is List && v.length == 1 ? v.first : v;
  int? slotOf(Object? v) {
    final one = single(v);
    final n = switch (one) {
      num() => one,
      bool() => one ? 1 : 0,
      null => 0,
      _ => num.tryParse('$one'.trim()),
    };
    // `Number.isInteger` says no to Infinity and NaN; `truncate` would throw.
    return n != null && n.isFinite && n == n.truncate() && n > 0
        ? n.toInt()
        : null;
  }

  final supportsOn = !_supportsOff.contains(single(values['enable_support']));
  return {
    for (final key in filamentSlotOptionKeys)
      if (supportsOn || !_supportSlotKeys.contains(key)) ?slotOf(values[key]),
  };
}
