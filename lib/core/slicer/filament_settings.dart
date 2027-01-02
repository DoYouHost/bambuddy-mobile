/// Filament settings set per slot in the Slice dialog (#3878).
///
/// The keys and ranges are the server's (`FILAMENT_SETTING_KEYS` in
/// `backend/app/services/filament_setting_overrides.py`), which drops anything
/// else with a warning and slices without it. They are checked here first so the
/// dialog can say which field is wrong instead of slicing without the value the
/// user typed. Order and ranges are also the web's (`utils/filamentSettingOverrides.ts`).
library;

/// One setting a slot can carry: its wire key, unit and the values the server
/// takes.
class FilamentSettingSpec {
  const FilamentSettingSpec({
    required this.key,
    required this.integer,
    required this.min,
    required this.max,
    this.unit,
    this.minExclusive = false,
  });

  final String key;
  final String? unit;

  /// Temperatures are whole degrees: a fractional one makes the slicer refuse
  /// the profile.
  final bool integer;
  final double min;
  final double max;

  /// The minimum itself is refused: a flow ratio or a speed of 0 extrudes nothing.
  final bool minExclusive;
}

const nozzleTemperatureKey = 'nozzle_temperature';
const nozzleTemperatureFirstLayerKey = 'nozzle_temperature_initial_layer';
const flowRatioKey = 'filament_flow_ratio';
const retractionLengthKey = 'filament_retraction_length';
const maxVolumetricSpeedKey = 'filament_max_volumetric_speed';

/// In the order the dialog shows them.
const filamentSettingSpecs = <FilamentSettingSpec>[
  FilamentSettingSpec(
    key: nozzleTemperatureKey,
    unit: '°C',
    integer: true,
    min: 165,
    max: 360,
  ),
  FilamentSettingSpec(
    key: nozzleTemperatureFirstLayerKey,
    unit: '°C',
    integer: true,
    min: 165,
    max: 360,
  ),
  FilamentSettingSpec(
    key: flowRatioKey,
    integer: false,
    min: 0,
    max: 2,
    minExclusive: true,
  ),
  FilamentSettingSpec(
    key: retractionLengthKey,
    unit: 'mm',
    integer: false,
    min: 0,
    max: 20,
  ),
  FilamentSettingSpec(
    key: maxVolumetricSpeedKey,
    unit: 'mm³/s',
    integer: false,
    min: 0,
    max: 200,
    minExclusive: true,
  ),
];

enum FilamentSettingProblem { notNumber, notWhole, outOfRange }

/// A plain decimal, as the server accepts one: Python's own parsers also take
/// "2_20", "inf" and non-ASCII digits, which neither the server nor the web does.
final _decimal = RegExp(r'^[+-]?(\d+\.?\d*|\.\d+)([eE][+-]?\d+)?$');

/// Why a typed value would be refused, or null when it is fine or empty.
FilamentSettingProblem? filamentSettingProblem(
  FilamentSettingSpec spec,
  String? raw,
) {
  final text = (raw ?? '').trim();
  if (text.isEmpty) return null;
  if (!_decimal.hasMatch(text)) return FilamentSettingProblem.notNumber;
  final value = double.tryParse(text);
  if (value == null || !value.isFinite) return FilamentSettingProblem.notNumber;
  if (spec.integer && value != value.truncateToDouble()) {
    return FilamentSettingProblem.notWhole;
  }
  final tooLow = spec.minExclusive ? value <= spec.min : value < spec.min;
  if (tooLow || value > spec.max) return FilamentSettingProblem.outOfRange;
  return null;
}

/// What the user set for one slot: the values typed, and the file's values taken
/// instead. Dialog state only, never stored.
class SlotFilamentSettings {
  const SlotFilamentSettings({this.typed = const {}, this.fromFile = const {}});

  /// Setting key to what was typed. Only non-blank entries: a blank field is
  /// untouched.
  final Map<String, String> typed;

  /// The settings whose value is carried from the source file.
  final Set<String> fromFile;

  bool get isEmpty => typed.isEmpty && fromFile.isEmpty;

  /// Whether any typed value is one the server would refuse.
  bool get hasProblem => filamentSettingSpecs.any(
    (spec) => filamentSettingProblem(spec, typed[spec.key]) != null,
  );

  @override
  bool operator ==(Object other) =>
      other is SlotFilamentSettings &&
      other.typed.length == typed.length &&
      typed.entries.every((e) => other.typed[e.key] == e.value) &&
      other.fromFile.length == fromFile.length &&
      other.fromFile.containsAll(fromFile);

  @override
  int get hashCode => Object.hash(
    Object.hashAllUnordered(typed.entries.map((e) => (e.key, e.value))),
    Object.hashAllUnordered(fromFile),
  );
}

/// What the file says for [key], or null when it says nothing: a blank is no
/// value, wherever the map came from.
String? fileValueOf(Map<String, String>? fileValues, String key) {
  final value = fileValues?[key];
  return value == null || value.isEmpty ? null : value;
}

/// The settings one slot slices with: the file's value for each setting ticked,
/// then every value typed, which wins. What "N changed" counts.
Map<String, String> slotFilamentSettings(
  Map<String, String>? fileValues,
  SlotFilamentSettings settings,
) {
  final merged = <String, String>{};
  for (final spec in filamentSettingSpecs) {
    final fromFile = fileValueOf(fileValues, spec.key);
    if (settings.fromFile.contains(spec.key) && fromFile != null) {
      merged[spec.key] = fromFile;
    }
    final typed = (settings.typed[spec.key] ?? '').trim();
    if (typed.isNotEmpty) merged[spec.key] = typed;
  }
  return merged;
}

/// A per-slot list for the request, or null when no slot has anything: the field
/// is then left out, so an untouched dialog sends what it sent before. Slots after
/// the last one with something are dropped; the server reads a shorter list as
/// "the rest keep their preset".
List<T>? _perSlot<T>(List<T> slots, bool Function(T) isEmpty) {
  final last = slots.lastIndexWhere((s) => !isEmpty(s));
  return last < 0 ? null : slots.sublist(0, last + 1);
}

/// The request's two filament fields for [slots] (positional, one per project
/// slot): `design_filament_setting_keys`, the settings ticked from the file
/// (only keys, the server reads the values from the file), and
/// `filament_setting_overrides`, the values typed. [used] says which slots the
/// plate prints with: the others send nothing, as the server gives an unused slot
/// a used slot's profile.
({List<List<String>>? keys, List<Map<String, String>>? overrides})
filamentSettingsBody({
  required List<SlotFilamentSettings?> slots,
  required List<Map<String, String>?> fileValues,
  required bool Function(int slot) used,
}) {
  final keys = <List<String>>[];
  final overrides = <Map<String, String>>[];
  for (var i = 0; i < slots.length; i++) {
    final s = slots[i];
    if (s == null || !used(i)) {
      keys.add(const []);
      overrides.add(const {});
      continue;
    }
    final file = i < fileValues.length ? fileValues[i] : null;
    keys.add([
      for (final spec in filamentSettingSpecs)
        if (s.fromFile.contains(spec.key) &&
            fileValueOf(file, spec.key) != null)
          spec.key,
    ]);
    overrides.add(slotFilamentSettings(null, s));
  }
  return (
    keys: _perSlot(keys, (k) => k.isEmpty),
    overrides: _perSlot(overrides, (o) => o.isEmpty),
  );
}
