import 'package:app_util/app_util.dart';

import 'value_equality.dart';

/// The first component's share at the bottom and at the top of a Z gradient.
typedef MixGradient = ({double start, double end});

/// A mixed filament of a Bambu Studio colour-mixing project (server #3901,
/// #3919): a project slot nothing is ever loaded for, printed by alternating thin
/// layers of two or more physical filaments. From `mixed_filaments` of
/// `.../filament-requirements` and of each plate of `.../plates`
/// (`utils/mixed_filaments.py::extract_mixed_filaments_from_3mf`).
///
/// Kept apart from [FilamentRequirement]: a mix is never a slot to fill, match
/// or charge, and the slice request sends it no preset.
class MixedFilament with ValueEquality {
  const MixedFilament({
    required this.slotId,
    required this.components,
    this.type = '',
    this.color = '',
    this.ratios = const [],
    this.gradient,
    this.usedInPlate = true,
  });

  /// Null for an entry the slice could not use: no slot number, or no
  /// components to mix.
  static MixedFilament? tryParse(Object? value) {
    if (value is! Map) return null;
    final slot = toIntOrNull(value['slot_id']);
    final components = [
      if (value['components'] case final List parts)
        for (final p in parts) ?toIntOrNull(p),
    ];
    if (slot == null || slot < 1 || components.isEmpty) return null;
    final gradient = value['gradient'];
    final start = gradient is Map ? toDoubleOrNull(gradient['start']) : null;
    final end = gradient is Map ? toDoubleOrNull(gradient['end']) : null;
    return MixedFilament(
      slotId: slot,
      components: components,
      type: toStringOrNull(value['type']) ?? '',
      color: toStringOrNull(value['color']) ?? '',
      ratios: [
        if (value['ratios'] case final List shares)
          for (final r in shares) ?toDoubleOrNull(r),
      ],
      gradient: start == null || end == null ? null : (start: start, end: end),
      // Absent on a sliced file, where every mix listed is printed.
      usedInPlate: value['used_in_plate'] != false,
    );
  }

  /// The mixes of a `mixed_filaments` array, unreadable entries left out.
  static List<MixedFilament> parseList(Object? value) => [
    if (value is List)
      for (final row in value) ?tryParse(row),
  ];

  /// The same mix as printed by the plates sliced together, where each is
  /// printed somewhere.
  MixedFilament asUsed() => usedInPlate
      ? this
      : MixedFilament(
          slotId: slotId,
          components: components,
          type: type,
          color: color,
          ratios: ratios,
          gradient: gradient,
        );

  final int slotId;

  /// Project slots the mix is printed from, in file order.
  final List<int> components;

  final String type;

  /// The colour the project gives the mix (`#RRGGBB`).
  final String color;

  /// One share per component, empty when the project gives no usable set.
  final List<double> ratios;

  /// Set for a mix that fades along Z, which has a range and no ratios.
  final MixGradient? gradient;

  /// False when the plate prints nothing with this mix (#3919).
  final bool usedInPlate;

  @override
  List<Object?> get props => [
    slotId,
    components,
    type,
    color,
    ratios,
    gradient,
    usedInPlate,
  ];
}

/// What `.../filament-requirements` says about a plate's mixes: which they are,
/// and whether the project varies its layer height, which the mixed-colour
/// sublayer does not combine well with.
class MixedPlan with ValueEquality {
  const MixedPlan({this.mixes = const [], this.variableLayerHeight = false});

  factory MixedPlan.fromJson(Map<String, dynamic> json) => MixedPlan(
    mixes: MixedFilament.parseList(json['mixed_filaments']),
    variableLayerHeight: json['variable_layer_height'] == true,
  );

  static const none = MixedPlan();

  final List<MixedFilament> mixes;
  final bool variableLayerHeight;

  @override
  List<Object?> get props => [mixes, variableLayerHeight];
}

/// One mix the user tuned in the Slice dialog (`MixedEdit` of the request): new
/// [ratios] for a plain mix, a new [gradientRange] for a gradient, and the colour
/// Studio gives the result. Dialog state only: never stored, and dropped with the
/// plate it was made for.
class MixEdit with ValueEquality {
  const MixEdit({this.ratios, this.gradientRange, required this.color});

  final List<double>? ratios;
  final MixGradient? gradientRange;
  final String color;

  @override
  List<Object?> get props => [ratios, gradientRange, color];
}
