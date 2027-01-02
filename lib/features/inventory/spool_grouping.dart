import 'package:app_util/app_util.dart';

import '../../core/ams/color_names.dart';
import '../../core/models/inventory.dart';

/// What makes two spools identical on the shelf: the web's `spoolGroupKey`
/// (`InventoryPage.tsx`), compared as stored, case included. A dried spool is
/// not interchangeable with an undried one, so the date is part of it.
typedef SpoolGroupKey = ({
  String material,
  String subtype,
  String brand,
  String colorName,
  String rgba,
  String extraColors,
  String effectType,
  int labelWeight,
  DateTime? lastDriedAt,
});

SpoolGroupKey spoolGroupKey(Spool s) => (
  material: s.material,
  subtype: s.subtype ?? '',
  brand: s.brand ?? '',
  colorName: s.colorName ?? '',
  rgba: s.rgba ?? '',
  extraColors: s.extraColors ?? '',
  effectType: s.effectType ?? '',
  labelWeight: s.labelWeight,
  lastDriedAt: s.lastDriedAt,
);

/// The rows of the grouped list: a group stands where its first spool does in
/// [sorted], and a row of one is a spool of its own. Only new spools out of
/// every slot fold, as on the web: one in use has a weight to be seen.
List<List<Spool>> groupSpools(
  List<Spool> sorted, {
  required bool Function(Spool) isAssigned,
}) {
  final rows = <List<Spool>>[];
  final groups = <SpoolGroupKey, List<Spool>>{};
  for (final spool in sorted) {
    if (spool.weightUsed > 0 || isAssigned(spool)) {
      rows.add([spool]);
      continue;
    }
    final key = spoolGroupKey(spool);
    if (groups[key] case final group?) {
      group.add(spool);
    } else {
      rows.add(groups[key] = [spool]);
    }
  }
  return rows;
}

double remainingOf(Iterable<Spool> spools) =>
    spools.fold(0, (sum, s) => sum + s.remainingWeight);

final _bambuColourCode = RegExp(r'^[A-Z]\d+-[A-Z]\d+$');

/// The colour a spool is called by: the web's `resolveSpoolColorName`
/// (`utils/colors.ts`). A name somebody set wins; an RFID code ("A06-D0") or
/// the subtype Spoolman's spools carry as a stand-in gives way to the
/// catalogue. [clear] is what a transparent spool is called. Null when nothing
/// names it.
String? spoolColorName(
  Spool spool,
  ColorCatalog catalog, {
  required String clear,
}) {
  final name = spool.colorName;
  final readable =
      name == null || name.trim().isEmpty || _bambuColourCode.hasMatch(name)
      ? null
      : name;
  if (readable != null && !spool.colorNameIsSynthesized) return readable;
  if (colorFamily(spool.rgba) == ColorFamily.clear) return clear;
  return catalog.nameOf(spool.rgba) ?? readable;
}

/// What is left of one material, subtype and colour over the active spools.
class ColorStock {
  ColorStock({
    required this.material,
    required this.subtype,
    required this.colorName,
    required this.sample,
  });

  final String material;
  final String subtype;

  /// The colour's name, else its hex; empty when the spool has neither.
  final String colorName;

  /// The fullest spool of the row, for its swatch.
  Spool sample;
  int spoolCount = 0;
  double remaining = 0;
  final List<String> brands = [];
}

/// One material's rows of the stock, heaviest first.
typedef MaterialStock = ({
  String material,
  double remaining,
  List<ColorStock> colours,
});

/// The web's `stockByColor` (`utils/inventoryGrouping.ts`, #3284): used and
/// loaded spools count, archived ones do not, and two makers of one colour add
/// up. Materials and the colours within each come heaviest first.
List<MaterialStock> stockByColour(
  Iterable<Spool> spools,
  ColorCatalog names, {
  required String clear,
}) {
  final materials = <String, Map<(String, String), ColorStock>>{};
  for (final s in spools) {
    if (s.isArchived) continue;
    final subtype = s.subtype?.trim() ?? '';
    final named = spoolColorName(s, names, clear: clear)?.trim() ?? '';
    final colour = named.isEmpty ? colorHexLabel(s.rgba) : named;
    final row = materials
        .putIfAbsent(s.material.toLowerCase(), () => {})
        .putIfAbsent(
          (subtype.toLowerCase(), colour.toLowerCase()),
          () => ColorStock(
            material: s.material,
            subtype: subtype,
            colorName: colour,
            sample: s,
          ),
        );
    row.spoolCount++;
    row.remaining += s.remainingWeight;
    if (s.remainingWeight > row.sample.remainingWeight) row.sample = s;
    if (s.brand case final brand?
        when brand.isNotEmpty &&
            !row.brands.any((b) => compareIgnoringCase(b, brand) == 0)) {
      row.brands.add(brand);
    }
  }
  int heaviestFirst(double a, double b, String nameA, String nameB) {
    final byWeight = b.compareTo(a);
    return byWeight != 0 ? byWeight : nameA.compareTo(nameB);
  }

  return [
    for (final rows in materials.values)
      (
        material: rows.values.first.material,
        remaining: rows.values.fold<double>(0, (sum, r) => sum + r.remaining),
        colours: rows.values.toList()
          ..sort(
            (a, b) => heaviestFirst(
              a.remaining,
              b.remaining,
              '${a.subtype} ${a.colorName}',
              '${b.subtype} ${b.colorName}',
            ),
          ),
      ),
  ]..sort(
    (a, b) => heaviestFirst(a.remaining, b.remaining, a.material, b.material),
  );
}
