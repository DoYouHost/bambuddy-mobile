import 'package:app_util/app_util.dart';

/// One filament of the built-in inventory as the print form's override offers it
/// (`GET /printers/inventory-filaments`, server #3590): every spool of one type,
/// colour and variant together.
class InventoryFilament {
  const InventoryFilament({
    required this.type,
    required this.color,
    this.trayInfoIdx = '',
    this.subtype,
    this.colorName,
    this.rgba,
    this.extraColors,
    this.effectType,
    this.spoolCount = 0,
    this.remainingGrams = 0,
  });

  factory InventoryFilament.fromJson(Map<String, dynamic> json) =>
      InventoryFilament(
        type: toStringOrNull(json['type']) ?? '',
        color: toStringOrNull(json['color']) ?? '',
        trayInfoIdx: toStringOrNull(json['tray_info_idx']) ?? '',
        subtype: toStringOrNull(json['subtype']),
        colorName: toStringOrNull(json['color_name']),
        rgba: toStringOrNull(json['rgba']),
        extraColors: toStringOrNull(json['extra_colors']),
        effectType: toStringOrNull(json['effect_type']),
        spoolCount: toIntOrNull(json['spool_count']) ?? 0,
        remainingGrams: toDoubleOrNull(json['remaining_grams']) ?? 0,
      );

  final String type;
  final String color;

  /// The Bambu variant the spools resolve to; empty when they do not.
  final String trayInfoIdx;
  final String? subtype;
  final String? colorName;
  final String? rgba;
  final String? extraColors;
  final String? effectType;
  final int spoolCount;
  final double remainingGrams;

  /// Spools are there but none says what is left: unknown, not zero.
  bool get weightUnknown => spoolCount >= 1 && remainingGrams <= 0;
}
