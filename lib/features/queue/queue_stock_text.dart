/// How the queue form words the inventory's stock rows: the label of a colour,
/// what is left of it, and the warning when the job would not get its grams.
library;

import 'package:intl/intl.dart' show NumberFormat;
import 'package:material_ui/material_ui.dart';

import '../../core/ams/color_names.dart';
import '../../core/ams/inventory_override.dart';
import '../../core/models/inventory_filament.dart';
import '../../core/theme/dash_theme.dart';
import '../../l10n/app_localizations.dart';
import '../common/color_catalog.dart';

/// The entry's own colour name; a Bambu colour code is not one.
String? ownColorName(InventoryFilament f) {
  final name = f.colorName;
  return name == null || RegExp(r'^[A-Z]\d+-[A-Z]\d+$').hasMatch(name)
      ? null
      : name;
}

String stockLabel(
  AppLocalizations l10n,
  ColorCatalog names,
  InventoryFilament f,
) {
  final subtype = f.subtype;
  final base =
      subtype != null && !subtype.toUpperCase().contains(f.type.toUpperCase())
      ? '$subtype ${f.type}'
      : subtype ?? f.type;
  final colour =
      ownColorName(f) ??
      colorDisplayName(l10n, names, f.rgba ?? f.color, material: base);
  return '$base ($colour)';
}

String stockMeta(AppLocalizations l10n, InventoryFilament f) {
  if (f.spoolCount <= 0) return l10n.queueStockNone;
  final spools = l10n.queueStockSpools(f.spoolCount);
  if (f.weightUnknown) return spools;
  final number = NumberFormat.decimalPattern(l10n.localeName)
    ..maximumFractionDigits = 1;
  final grams = f.remainingGrams;
  return grams < 1000
      ? '$spools · ${number.format(grams.round())} g'
      : '$spools · ${number.format(grams / 1000)} kg';
}

Widget? stockWarning(
  AppLocalizations l10n,
  InventoryFilament stock,
  double required, {
  required bool waits,
}) {
  final text = switch (stockShortfall(stock, required)) {
    null => null,
    // Only a forced colour makes the job wait for it.
    StockShortfall.noneLeft =>
      waits
          ? '${l10n.queueStockNoneWarning} ${l10n.queueStockNoneWaits}'
          : l10n.queueStockNoneWarning,
    StockShortfall.notEnough => l10n.queueStockShortWarning(
      required.ceil(),
      stock.remainingGrams.floor(),
    ),
  };
  return text == null ? null : InlineNote(text, urgent: true, announce: true);
}
