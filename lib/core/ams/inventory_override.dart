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
    this.fromInventory = false,
  });

  final String type;
  final String color;

  /// The variant asked for; empty leaves it to a stored one, or to none for a
  /// pick from the inventory.
  final String idx;

  /// The inventory entry's own colour name, or the one a stored override came
  /// with; null is named from the hex on save.
  final String? colorName;

  /// Never sent: an inventory pick without a variant must not get a stored one
  /// back on save.
  final bool fromInventory;

  FilamentKey get key => (type: type, color: color, idx: idx);
}

/// The option values: a loaded row as `TYPE|COLOR`, the others with a variant
/// part too, so one never reads as the other.
String loadedValue(AvailableFilament f) => '${f.type}|${f.color}';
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

/// The web's rows of `FilamentOverride`: loaded filaments of the slot's type,
/// inventory entries of it that none of them already is (type and colour), and
/// where [pick] lands among them. Unlike the web, a slot of unknown type is
/// offered every loaded filament (as this form always did), and no stock.
SlotChoices slotChoices({
  required String slotType,
  String slotColor = '',
  required List<AvailableFilament> available,
  required List<InventoryFilament> inventory,
  OverridePick? pick,
}) {
  final loaded = [
    for (final f in available)
      if (slotType.isEmpty || filamentTypesCompatible(f.type, slotType)) f,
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

  final exact = pick.idx.isNotEmpty
      ? null
      : loaded
            .where((f) => f.type == pick.type && f.color == pick.color)
            .firstOrNull;
  final onPrinter = exact ?? findStoredMatch(loaded, (f) => f.key, pick.key);
  if (onPrinter != null) {
    return SlotChoices(
      loaded: loaded,
      stocked: stocked,
      selected: loadedValue(onPrinter),
    );
  }
  final entry = findStoredMatch(stocked, (f) => f.key, pick.key);
  // A stored entry that only forced the slot's own filament is no override: it
  // reads as the original, not as a saved colour of its own.
  final own = (type: slotType, color: slotColor, idx: '');
  if (entry == null &&
      pick.idx.isEmpty &&
      sameFilament(pick.key, own, exactVariant: true)) {
    return SlotChoices(loaded: loaded, stocked: stocked);
  }
  return SlotChoices(
    loaded: loaded,
    stocked: stocked,
    selected: stockedValue(entry?.key ?? pick.key),
    selectedStock: entry,
    saved: entry == null ? pick : null,
  );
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
    final entry = findStoredMatch(inventory, (f) => f.key, pick.key);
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
