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
