import '../models/available_filament.dart';
import '../models/inventory_filament.dart';
import 'filament_mapping.dart';

/// What names a filament in an override: loaded on a printer, in the inventory,
/// or saved with a job.
typedef FilamentKey = ({String type, String color, String idx});

/// The web's `matchesInventoryEntry`: same type (equivalents included), same
/// colour without alpha, and the same variant, or with [exactVariant] off one
/// side without any.
bool sameFilament(FilamentKey a, FilamentKey b, {required bool exactVariant}) =>
    filamentTypesCompatible(a.type, b.type) &&
    normalizeColorForCompare(a.color) == normalizeColorForCompare(b.color) &&
    (a.idx == b.idx || !exactVariant && (a.idx.isEmpty || b.idx.isEmpty));

/// The web's `findStoredMatch`: the row a stored override is. One naming a
/// variant takes only that variant; one without prefers a row without too.
T? findStoredMatch<T>(
  Iterable<T> rows,
  FilamentKey Function(T row) keyOf,
  FilamentKey stored,
) {
  for (final row in rows) {
    if (sameFilament(keyOf(row), stored, exactVariant: true)) return row;
  }
  if (stored.idx.isNotEmpty) return null;
  for (final row in rows) {
    if (sameFilament(keyOf(row), stored, exactVariant: false)) return row;
  }
  return null;
}

extension InventoryFilamentKey on InventoryFilament {
  FilamentKey get key => (type: type, color: color, idx: trayInfoIdx);
}

extension AvailableFilamentKey on AvailableFilament {
  FilamentKey get key => (type: type, color: color, idx: trayInfoIdx ?? '');
}

/// A slot's override as the print form holds it.
class OverridePick {
  const OverridePick({
    required this.type,
    required this.color,
    this.idx = '',
    this.colorName,
    this.row,
  });

  final String type;
  final String color;

  /// The variant asked for; empty takes any.
  final String idx;

  /// The inventory entry's own colour name, or the one a stored override came
  /// with; null is named from the hex on save.
  final String? colorName;

  /// The [loadedValue] of the row tapped in this form. Two rows can ask for the
  /// same thing, so the payload alone cannot say which one was meant.
  final String? row;

  FilamentKey get key => (type: type, color: color, idx: idx);
}

/// The variant picking a loaded row asks for: only one its name says. A nameless
/// row can stand for spools of several (the server lists them once, under the
/// first one's code), so it asks for none. Unlike the web, which never sends one
/// for a loaded row.
String loadedVariant(AvailableFilament f) =>
    (f.traySubBrands ?? '').isEmpty ? '' : f.trayInfoIdx ?? '';

/// The option values. A loaded row is told apart by its name, so Basic and Matte
/// of one colour are two options; the prefix keeps it from reading as stock.
String loadedValue(AvailableFilament f) =>
    'loaded|${f.type.toUpperCase()}|${normalizeColorForCompare(f.color)}'
    '|${(f.traySubBrands ?? '').toUpperCase()}';
String stockedValue(FilamentKey k) => '${k.type}|${k.color}|${k.idx}';

/// What one slot's picker lists, and which row its pick is.
class SlotChoices {
  const SlotChoices({
    required this.loaded,
    required this.stocked,
    this.selected,
    this.selectedStock,
    this.saved,
  });

  /// Loaded on a printer of the model.
  final List<AvailableFilament> loaded;

  /// In the inventory and not loaded.
  final List<InventoryFilament> stocked;

  /// The picked row's value; null is the file's own filament.
  final String? selected;

  /// The picked inventory entry, for its stock warning.
  final InventoryFilament? selectedStock;

  /// A pick that is no longer among either, kept as a row of its own.
  final OverridePick? saved;
}

/// The web's rows of `FilamentOverride`: loaded filaments of the slot's type on
/// the nozzle the file prints it with ([nozzle]; null takes either), inventory
/// entries of it that none of them already is (type and colour), and
/// where [pick] lands among them. Unlike the web, a slot of unknown type is
/// offered every loaded filament (as this form always did), and no stock.
SlotChoices slotChoices({
  required String slotType,
  required List<AvailableFilament> available,
  required List<InventoryFilament> inventory,
  OverridePick? pick,
  int? nozzle,
}) {
  final listed = [
    for (final f in available)
      if ((nozzle == null || f.extruderId == null || f.extruderId == nozzle) &&
          (slotType.isEmpty || filamentTypesCompatible(f.type, slotType)))
        f,
  ];
  // One row per option: a dual-nozzle model lists a filament once per nozzle,
  // and a slot that names no nozzle sees both.
  final rows = <String, AvailableFilament>{};
  final codes = <String, Set<String>>{};
  for (final f in listed) {
    // The one that carries the variant stands for the row.
    final kept = rows[loadedValue(f)];
    if (kept == null ||
        loadedVariant(kept).isEmpty && loadedVariant(f).isNotEmpty) {
      rows[loadedValue(f)] = f;
    }
    if (loadedVariant(f).isNotEmpty) {
      (codes[loadedValue(f)] ??= {}).add(loadedVariant(f));
    }
  }
  // A row standing for two codes asks for neither, like a nameless one.
  final loaded = [
    for (final MapEntry(key: value, value: f) in rows.entries)
      (codes[value]?.length ?? 0) > 1
          ? AvailableFilament(
              type: f.type,
              color: f.color,
              traySubBrands: f.traySubBrands,
              extruderId: f.extruderId,
            )
          : f,
  ];
  String spot(String type, String color) =>
      '${canonicalFilamentType(type)}|${normalizeColorForCompare(color)}';
  final taken = {for (final f in loaded) spot(f.type, f.color)};
  final stocked = [
    for (final f in inventory)
      if (slotType.isNotEmpty &&
          filamentTypesCompatible(f.type, slotType) &&
          !taken.contains(spot(f.type, f.color)))
        f,
  ];
  if (pick == null) return SlotChoices(loaded: loaded, stocked: stocked);

  // The tapped row, while it still asks for what the tap got: another location
  // or printer can hold that name under another code.
  final onPrinter =
      loaded
          .where(
            (f) => loadedValue(f) == pick.row && loadedVariant(f) == pick.idx,
          )
          .firstOrNull ??
      _loadedRow(loaded, listed, pick);
  if (onPrinter != null) {
    return SlotChoices(
      loaded: loaded,
      stocked: stocked,
      selected: loadedValue(onPrinter),
    );
  }
  final entry = findStoredMatch(stocked, (f) => f.key, pick.key);
  return SlotChoices(
    loaded: loaded,
    stocked: stocked,
    selected: stockedValue(entry?.key ?? pick.key),
    selectedStock: entry,
    saved: entry == null ? pick : null,
  );
}

/// The loaded row a stored [pick] is. One naming no variant is a nameless row,
/// or the only row of its colour; among several named ones it is none.
AvailableFilament? _loadedRow(
  List<AvailableFilament> loaded,
  List<AvailableFilament> listed,
  OverridePick pick,
) {
  if (pick.idx.isNotEmpty) {
    // The row that would send this variant first: a nameless one may carry the
    // same code. Every listing counts, as a code can sit on the one its row
    // does not stand for.
    FilamentKey asked(AvailableFilament f) =>
        (type: f.type, color: f.color, idx: loadedVariant(f));
    return findStoredMatch(loaded, asked, pick.key) ??
        findStoredMatch(listed, asked, pick.key) ??
        findStoredMatch(listed, (f) => f.key, pick.key);
  }
  final same = [
    for (final f in loaded)
      if (sameFilament(f.key, pick.key, exactVariant: false)) f,
  ];
  final nameless = same.where((f) => (f.traySubBrands ?? '').isEmpty);
  return nameless
          .where((f) => f.type.toUpperCase() == pick.type.toUpperCase())
          .firstOrNull ??
      nameless.firstOrNull ??
      (same.length == 1 ? same.single : null);
}

/// Grams the whole job takes from each inventory entry: every slot whose pick is
/// that filament (a loaded row counts too, the loaded spool being part of the
/// stock), times [copies].
Map<String, double> inventoryDemand({
  required List<InventoryFilament> inventory,
  required Iterable<({int slotId, double grams})> slots,
  required Map<int, OverridePick> picks,
  required int copies,
}) {
  final demand = <String, double>{};
  for (final slot in slots) {
    final pick = picks[slot.slotId];
    if (pick == null) continue;
    // A loaded spool names a variant the shelf may not have written down.
    final entry =
        findStoredMatch(inventory, (f) => f.key, pick.key) ??
        inventory
            .where((f) => sameFilament(f.key, pick.key, exactVariant: false))
            .firstOrNull;
    if (entry == null) continue;
    final key = stockedValue(entry.key);
    demand[key] = (demand[key] ?? 0) + slot.grams * copies;
  }
  return demand;
}

/// What the form says under a slot whose pick is short of stock.
enum StockShortfall { noneLeft, notEnough }

/// The web's warning rule: nothing on the shelf, or less than the job needs
/// ([requiredGrams], every plate and copy together). Unknown weight says nothing.
StockShortfall? stockShortfall(InventoryFilament entry, double requiredGrams) {
  if (entry.spoolCount <= 0) return StockShortfall.noneLeft;
  if (!entry.weightUnknown && entry.remainingGrams < requiredGrams) {
    return StockShortfall.notEnough;
  }
  return null;
}
