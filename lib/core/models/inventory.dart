/// Filament inventory models (spools) — domain-normalized, backend-agnostic.
/// App uses native `/inventory/*` (default) but must work with Spoolman
/// (`/spoolman/inventory/*`), which returns different JSON shape. So model is
/// hand-written with tolerant helpers and per-backend factories — UI gets one
/// coherent type, unaware of source.
///
/// Defensive parsing: all except `id`/`material` are nullable, unknown keys
/// ignored, numbers accept int/num/string.
library;

import 'package:app_util/app_util.dart';

import '../ams/slot_addressing.dart';
import 'json_utils.dart';
import 'supplier.dart';

/// Strips everything that is not a hex digit and upper-cases the rest — the
/// form the server stores RFID identifiers in, so comparing a printer-reported
/// tag against a stored one has to go through here first
/// (`backend/app/utils/tag_normalization.py::normalize_hex`).
String normalizeTagHex(String? value) {
  if (value == null) return '';
  final buffer = StringBuffer();
  for (final unit in value.trim().codeUnits) {
    final isDigit = unit >= 0x30 && unit <= 0x39;
    final isUpper = unit >= 0x41 && unit <= 0x46;
    final isLower = unit >= 0x61 && unit <= 0x66;
    if (isDigit || isUpper) {
      buffer.writeCharCode(unit);
    } else if (isLower) {
      buffer.writeCharCode(unit - 0x20);
    }
  }
  return buffer.toString();
}

/// A tag UID as the server keys on it: the column holds 16 characters, and a
/// longer value keeps its least-significant bytes.
String normalizeTagUid(String? value) {
  final uid = normalizeTagHex(value);
  return uid.length > 16 ? uid.substring(uid.length - 16) : uid;
}

/// A tray UUID as the server keys on it: 32 characters, truncated from the
/// front — the opposite end from [normalizeTagUid], mirroring the server.
String normalizeTrayUuid(String? value) {
  final uuid = normalizeTagHex(value);
  return uuid.length >= 32 ? uuid.substring(0, 32) : uuid;
}

/// One spool on the shelf. Every weight field is in grams.
class Spool {
  const Spool({
    required this.id,
    required this.material,
    this.subtype,
    this.colorName,
    this.colorNameIsSynthesized = false,
    this.rgba,
    this.extraColors,
    this.effectType,
    this.brand,
    this.labelWeight = 0,
    this.weightUsed = 0,
    this.weightUsedBaseline = 0,
    this.coreWeight = 250,
    this.coreWeightCatalogId,
    this.lastScaleWeight,
    this.costPerKg,
    this.lowStockThresholdPct,
    this.storageLocation,
    this.category,
    this.note,
    this.nozzleTempMin,
    this.nozzleTempMax,
    this.tagUid,
    this.trayUuid,
    this.archivedAt,
    this.lastUsed,
    this.createdAt,
    this.slicerFilament,
    this.slicerFilamentName,
    this.kProfiles = const [],
    this.suppliers,
    this.materialNumber,
    this.materialNumberReported = false,
    this.lastDriedAt,
    this.lastDriedTemp,
    this.lastDriedHours,
    this.lastDriedReported = false,
  });

  /// Native `SpoolResponse` from `GET /inventory/spools`.
  factory Spool.fromNative(Map<String, dynamic> json) => Spool(
    id: toIntOrNull(json['id']) ?? -1,
    material: toStringOrNull(json['material']) ?? 'Unknown',
    subtype: toStringOrNull(json['subtype']),
    colorName: toStringOrNull(json['color_name']),
    rgba: toStringOrNull(json['rgba']),
    extraColors: toStringOrNull(json['extra_colors']),
    effectType: toStringOrNull(json['effect_type']),
    brand: toStringOrNull(json['brand']),
    labelWeight: toIntOrNull(json['label_weight']) ?? 0,
    weightUsed: toDoubleOrNull(json['weight_used']) ?? 0,
    weightUsedBaseline: toDoubleOrNull(json['weight_used_baseline']) ?? 0,
    coreWeight: toIntOrNull(json['core_weight']) ?? 250,
    coreWeightCatalogId: toIntOrNull(json['core_weight_catalog_id']),
    lastScaleWeight: toIntOrNull(json['last_scale_weight']),
    costPerKg: toDoubleOrNull(json['cost_per_kg']),
    lowStockThresholdPct: toIntOrNull(json['low_stock_threshold_pct']),
    storageLocation: toStringOrNull(json['storage_location']),
    category: toStringOrNull(json['category']),
    note: toStringOrNull(json['note']),
    nozzleTempMin: toIntOrNull(json['nozzle_temp_min']),
    nozzleTempMax: toIntOrNull(json['nozzle_temp_max']),
    tagUid: toStringOrNull(json['tag_uid']),
    trayUuid: toStringOrNull(json['tray_uuid']),
    archivedAt: toStringOrNull(json['archived_at']),
    lastUsed: toStringOrNull(json['last_used']),
    createdAt: dateTimeFromJson(json['created_at']),
    slicerFilament: toStringOrNull(json['slicer_filament']),
    slicerFilamentName: toStringOrNull(json['slicer_filament_name']),
    kProfiles: parseJsonList(json['k_profiles'], SpoolKProfile.fromJson),
    suppliers: parseJsonListOrNull(
      json['suppliers'],
      SpoolSupplierLink.fromJson,
    ),
    materialNumber: toStringOrNull(json['material_number']),
    materialNumberReported: json.containsKey('material_number'),
    lastDriedAt: dateTimeFromJson(json['last_dried_at']),
    lastDriedTemp: toIntOrNull(json['last_dried_temp']),
    lastDriedHours: toDoubleOrNull(json['last_dried_hours']),
    lastDriedReported: json.containsKey('last_dried_at'),
  );

  /// Spoolman returns loose object (passthrough) — field names vary, so read
  /// tolerantly from several possible keys.
  factory Spool.fromSpoolman(Map<String, dynamic> json) {
    final filament = json['filament'];
    final fil = filament is Map<String, dynamic> ? filament : const {};
    return Spool(
      id: toIntOrNull(json['id']) ?? -1,
      material:
          toStringOrNull(json['material']) ??
          toStringOrNull(fil['material']) ??
          toStringOrNull(json['filament_type']) ??
          'Unknown',
      subtype: toStringOrNull(json['subtype']),
      colorName:
          toStringOrNull(json['color_name']) ?? toStringOrNull(fil['name']),
      colorNameIsSynthesized: json['color_name_is_synthesized'] == true,
      rgba: toStringOrNull(json['rgba']) ?? toStringOrNull(fil['color_hex']),
      extraColors: toStringOrNull(json['extra_colors']),
      brand:
          toStringOrNull(json['brand']) ??
          toStringOrNull((fil['vendor'] as Map?)?['name']),
      labelWeight:
          toIntOrNull(json['label_weight']) ??
          toIntOrNull(json['initial_weight']) ??
          toIntOrNull(fil['weight']) ??
          0,
      weightUsed:
          toDoubleOrNull(json['weight_used']) ??
          toDoubleOrNull(json['used_weight']) ??
          0,
      // Spoolman has no such column: the backend derives the baseline from its
      // `used_weight` vs `remaining_weight` pair and hands it over under the
      // native name (`routes/_spoolman_helpers.py::_map_spoolman_spool`).
      weightUsedBaseline: toDoubleOrNull(json['weight_used_baseline']) ?? 0,
      costPerKg:
          toDoubleOrNull(json['cost_per_kg']) ?? toDoubleOrNull(fil['price']),
      lowStockThresholdPct: toIntOrNull(json['low_stock_threshold_pct']),
      storageLocation:
          toStringOrNull(json['storage_location']) ??
          toStringOrNull(json['location']),
      category: toStringOrNull(json['category']),
      note: toStringOrNull(json['note']) ?? toStringOrNull(json['comment']),
      tagUid: toStringOrNull(json['tag_uid']),
      trayUuid: toStringOrNull(json['tray_uuid']),
      archivedAt:
          toStringOrNull(json['archived_at']) ??
          toStringOrNull(json['archived']),
      lastUsed: toStringOrNull(json['last_used']),
      // Spoolman's `registered`, renamed by the backend on every route
      // (`_spoolman_helpers.py::_map_spoolman_spool`).
      createdAt: dateTimeFromJson(json['created_at']),
      // Bambuddy-side rows the server merges into the Spoolman spool.
      suppliers: parseJsonListOrNull(
        json['suppliers'],
        SpoolSupplierLink.fromJson,
      ),
      // The backend maps the filament's `article_number` onto this key.
      materialNumber: toStringOrNull(json['material_number']),
      materialNumberReported: json.containsKey('material_number'),
      // The backend unpacks the three `bambu_last_dried_*` extras onto the
      // native keys (`_spoolman_helpers.py::_map_spoolman_spool`).
      lastDriedAt: dateTimeFromJson(json['last_dried_at']),
      lastDriedTemp: toIntOrNull(json['last_dried_temp']),
      lastDriedHours: toDoubleOrNull(json['last_dried_hours']),
      lastDriedReported: json.containsKey('last_dried_at'),
    );
  }

  final int id;
  final String material;
  final String? subtype;
  final String? colorName;

  /// Spoolman mode only: the backend had no colour name and put the subtype in
  /// [colorName] (`_spoolman_helpers.py::_map_spoolman_spool`).
  final bool colorNameIsSynthesized;

  /// Raw color for swatch (e.g. hex8 `RRGGBBAA` or `#RRGGBB`).
  final String? rgba;

  /// Additional color stops (gradient), comma-separated hex — multi-color filament.
  final String? extraColors;

  /// Visual effect (e.g. silk/glow) — `effect_type`.
  final String? effectType;
  final String? brand;

  /// Full spool weight per label [g] (filament net, without core).
  final int labelWeight;

  /// Used filament [g].
  final double weightUsed;

  /// Where the resettable consumption counter starts from [g]. Stamped equal to
  /// [weightUsed] by the reset action, which is why resetting the counter does
  /// not give the spool its remaining weight back.
  final double weightUsedBaseline;

  /// Empty spool/core weight [g] (`core_weight`).
  final int coreWeight;

  /// Catalog entry ID if selected from list (`core_weight_catalog_id`).
  final int? coreWeightCatalogId;

  /// Last weight scale reading [g] gross (`last_scale_weight`).
  final int? lastScaleWeight;
  final double? costPerKg;
  final int? lowStockThresholdPct;
  final String? storageLocation;
  final String? category;
  final String? note;
  final int? nozzleTempMin;
  final int? nozzleTempMax;
  final String? tagUid;

  /// The other half of the RFID identity. The server matches a slot to a spool
  /// on `tray_uuid` first and falls back to `tag_uid`, because only the UUID
  /// survives a re-spool (`GET /inventory/spools/by-tag`,
  /// `backend/app/api/routes/inventory.py`).
  final String? trayUuid;

  final String? archivedAt;
  final String? lastUsed;

  /// When the spool was added to the inventory; null when the server sent
  /// none, which a Spoolman spool without a `registered` date does.
  final DateTime? createdAt;

  /// Slicer filament-preset name this spool maps to (e.g. "Bambu PLA Basic
  /// @BBL X2D"). Drives "owned filament" filtering in the slice modal. Native
  /// backend only — Spoolman has no equivalent.
  /// Slicer filament preset id/code (`slicer_filament`) — the print profile the
  /// spool is added with; pairs with [slicerFilamentName] (human-readable).
  final String? slicerFilament;
  final String? slicerFilamentName;
  final List<SpoolKProfile> kProfiles;

  /// Where this spool can be bought (server #2988). Null when the server
  /// predates suppliers and sent no key at all, which an empty list — a spool
  /// nobody assigned one to — must not be mistaken for.
  final List<SpoolSupplierLink>? suppliers;

  /// Internal purchasing number shared by every spool of a product (server
  /// #2870). Free text; null when the spool has none.
  final String? materialNumber;

  /// Whether the row carried the `material_number` key at all. `SpoolResponse`
  /// sends it on every row from the feature on, null or not, so its presence is
  /// what tells a server with the feature from one that predates it.
  final bool materialNumberReported;

  /// When the spool was last dried (server #2863): stamped when an AMS drying
  /// run of at least half its length ends, or set by hand. Null for a spool
  /// never dried and for a server that predates the field.
  final DateTime? lastDriedAt;

  /// Target temperature [°C] of that run. Null when unknown: a date set by
  /// hand, or a run Bambuddy did not start (the printer does not report it).
  final int? lastDriedTemp;

  /// Time the run actually lasted [h]. Null when unknown: a date set by hand,
  /// or a run whose start Bambuddy neither watched nor requested, where the
  /// elapsed share is only a lower bound (`services/spool_drying.py`).
  final double? lastDriedHours;

  /// Whether the row carried the `last_dried_at` key at all. `SpoolResponse`
  /// sends it on every row from the feature on, null or not, so its presence
  /// is what tells a server with the feature from one that predates it.
  final bool lastDriedReported;

  /// Remaining filament [g] (clamps to 0).
  double get remainingWeight {
    final r = labelWeight - weightUsed;
    return r < 0 ? 0 : r;
  }

  /// Filament consumed since the counter was last reset [g].
  ///
  /// The resettable counter, not lifetime use: `weight_used` keeps climbing
  /// while the reset action moves [weightUsedBaseline] up to meet it. It is
  /// therefore independent of [remainingWeight] — resetting this to zero leaves
  /// the spool as empty as it was, which is the whole point of the split
  /// (server issue #1390).
  double get consumedWeight {
    final c = weightUsed - weightUsedBaseline;
    return c < 0 ? 0 : c;
  }

  /// Remaining filament fraction (0..1); null if label weight unknown.
  double? get remainingFraction {
    if (labelWeight <= 0) return null;
    final f = remainingWeight / labelWeight;
    return f.clamp(0.0, 1.0);
  }

  bool get isArchived => archivedAt != null && archivedAt!.isNotEmpty;

  /// Remaining filament as a percentage of the label weight; null without a
  /// label weight. The server's `_remaining_percent`
  /// (`services/print_scheduler.py`).
  double? get remainingPercent {
    final frac = remainingFraction;
    return frac == null ? null : frac * 100;
  }

  /// The percentage this spool alerts below: its own, else the server-wide
  /// [globalThreshold]. A zero or missing own value falls through, as the
  /// server's `low_stock_threshold_pct or global_threshold` does. The web's `??`
  /// would keep a zero, which `schemas/spool.py` (`ge=1`) never lets be stored.
  double lowStockThresholdFor(double globalThreshold) {
    final own = lowStockThresholdPct;
    return own != null && own > 0 ? own.toDouble() : globalThreshold;
  }

  /// Whether this spool is below its low-stock threshold. Strictly below, like
  /// the web's Low Stock count (`InventoryPage.tsx`: `pct < threshold`) and the
  /// server's alert (`_emit_filament_low`: re-armed at `pct >= threshold`).
  ///
  /// A spool with no label weight counts as 0% and so as low, which is what the
  /// web does (`InventoryPage.tsx`: `label_weight > 0 ? ... : 0`). The
  /// background alert does not follow it: the server never alerts on one
  /// (`_remaining_percent` is None), and `lowStockSlots` skips it the same way.
  bool isLowStock(double globalThreshold) =>
      (remainingPercent ?? 0) < lowStockThresholdFor(globalThreshold);

  /// Display name for list: brand + material + (subtype).
  String get displayName {
    final parts = <String>[?brand, material, ?subtype];
    return parts.join(' ');
  }

  /// Whether a free-text search matches this spool. An empty query matches
  /// everything.
  ///
  /// Lives on the model because more than one screen searches spools, and a
  /// second spelling of "what counts as a match" is how the same word starts
  /// finding different things in two places.
  bool matchesSearch(String query) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return true;
    // Web parity (frontend/src/utils/inventorySearch.ts): "#3" is that one
    // spool, a bare "3" also finds #13 and #30.
    final exactId = RegExp(r'^#(\d+)$').firstMatch(q);
    if (exactId != null) return id == int.tryParse(exactId.group(1)!);
    if ('$id'.contains(q)) return true;
    for (final field in [
      material,
      subtype,
      brand,
      colorName,
      storageLocation,
      category,
      materialNumber,
      note,
      slicerFilamentName,
      for (final link in suppliers ?? const <SpoolSupplierLink>[]) ...[
        link.supplierName,
        link.articleNumber,
      ],
    ]) {
      if (field != null && field.toLowerCase().contains(q)) return true;
    }
    return false;
  }
}

/// What a stock-and-spend aggregate says about one group of spools: shared by
/// the per-supplier and per-material-number rows, so one card draws both.
abstract interface class StockStats {
  /// Who the group is: a supplier's name, a material number.
  String get label;

  /// Active spools only, and [remainingGrams] with them - stock is
  /// point-in-time, so a date range never narrows these two.
  int get spoolCount;
  double get remainingGrams;

  /// Recorded usage of every spool in the group, archived ones included,
  /// within the requested date range.
  double get consumedGrams;
  double get cost;
}

/// One row of `GET /inventory/stats/material-numbers` (server #2870): what the
/// shelf holds and what was used of every spool sharing a number.
class MaterialNumberStats implements StockStats {
  const MaterialNumberStats({
    required this.materialNumber,
    this.spoolCount = 0,
    this.remainingGrams = 0,
    this.consumedGrams = 0,
    this.cost = 0,
  });

  factory MaterialNumberStats.fromJson(Map<String, dynamic> json) =>
      MaterialNumberStats(
        materialNumber: toStringOrNull(json['material_number']) ?? '',
        spoolCount: toIntOrNull(json['spool_count']) ?? 0,
        remainingGrams: toDoubleOrNull(json['remaining_g']) ?? 0,
        consumedGrams: toDoubleOrNull(json['consumed_g']) ?? 0,
        cost: toDoubleOrNull(json['cost']) ?? 0,
      );

  final String materialNumber;
  @override
  final int spoolCount;
  @override
  final double remainingGrams;
  @override
  final double consumedGrams;
  @override
  final double cost;

  @override
  String get label => materialNumber;
}

/// Editable spool field set for saving (create/update) — backend-agnostic.
/// UI fills draft, source translates to proper body shape
/// (`SpoolCreate`/`SpoolUpdate` native, `SpoolmanInventory*` for Spoolman).
/// Fields unknown to a backend (low-stock threshold, category, nozzle temps)
/// simply don't go into its JSON.
class SpoolDraft {
  const SpoolDraft({
    required this.material,
    this.subtype,
    this.brand,
    this.colorName,
    this.rgba,
    this.extraColors,
    this.effectType,
    this.labelWeight,
    this.weightUsed,
    this.coreWeight,
    this.coreWeightCatalogId,
    this.lastScaleWeight,
    this.costPerKg,
    this.lowStockThresholdPct,
    this.storageLocation,
    this.category,
    this.nozzleTempMin,
    this.nozzleTempMax,
    this.slicerFilament,
    this.slicerFilamentName,
    this.note,
    this.materialNumber,
    this.lastDriedAt,
    this.clears = const {},
  });

  /// Draft from existing spool — for edit form prefill.
  factory SpoolDraft.fromSpool(Spool s) => SpoolDraft(
    material: s.material,
    subtype: s.subtype,
    brand: s.brand,
    colorName: s.colorName,
    rgba: s.rgba,
    extraColors: s.extraColors,
    effectType: s.effectType,
    labelWeight: s.labelWeight,
    weightUsed: s.weightUsed,
    coreWeight: s.coreWeight,
    coreWeightCatalogId: s.coreWeightCatalogId,
    lastScaleWeight: s.lastScaleWeight,
    costPerKg: s.costPerKg,
    lowStockThresholdPct: s.lowStockThresholdPct,
    storageLocation: s.storageLocation,
    category: s.category,
    nozzleTempMin: s.nozzleTempMin,
    nozzleTempMax: s.nozzleTempMax,
    slicerFilament: s.slicerFilament,
    slicerFilamentName: s.slicerFilamentName,
    note: s.note,
    materialNumber: s.materialNumber,
  );

  final String material;
  final String? subtype;
  final String? brand;
  final String? colorName;
  final String? rgba;
  final String? extraColors;
  final String? effectType;
  final int? labelWeight;
  final double? weightUsed;
  final int? coreWeight;
  final int? coreWeightCatalogId;
  final int? lastScaleWeight;
  final double? costPerKg;
  final int? lowStockThresholdPct;
  final String? storageLocation;
  final String? category;
  final int? nozzleTempMin;
  final int? nozzleTempMax;
  final String? slicerFilament;
  final String? slicerFilamentName;
  final String? note;

  /// `null` leaves the number alone and keeps the key off the wire, which is
  /// also what a server that predates the number needs.
  final String? materialNumber;

  /// The drying date typed in by hand (#2863). Null leaves the date alone and
  /// keeps the key off the wire: unlike the other fields it is *not* in
  /// [_clearable], because the server stamps it while a form is open and a blank
  /// draft must not erase that. The form names `last_dried_at` in [clears] only
  /// when the user emptied the field.
  final DateTime? lastDriedAt;

  /// Native wire keys of the fields the user emptied, see [clearing]. A null
  /// field is "leave it as it is" everywhere else in this class, so a field
  /// the user blanked has to be named separately to reach the server at all.
  final Set<String> clears;

  /// The fields the per-spool form edits and the user can blank, by native wire
  /// key: how to read each from a stored [Spool] and from a draft. `rgba` and
  /// the weights are left out (blanking them is not a clear), and so is
  /// `last_scale_weight`, which the server does not clear. `nozzle_temp_*` are
  /// out too: a draft that leaves them empty has usually just not touched them
  /// (#3768), so the form names them in [clears] itself.
  static final _clearable =
      <
        String,
        ({Object? Function(Spool) stored, Object? Function(SpoolDraft) draft})
      >{
        'subtype': (stored: (s) => s.subtype, draft: (d) => d.subtype),
        'brand': (stored: (s) => s.brand, draft: (d) => d.brand),
        'color_name': (stored: (s) => s.colorName, draft: (d) => d.colorName),
        'extra_colors': (
          stored: (s) => s.extraColors,
          draft: (d) => d.extraColors,
        ),
        'effect_type': (
          stored: (s) => s.effectType,
          draft: (d) => d.effectType,
        ),
        'note': (stored: (s) => s.note, draft: (d) => d.note),
        'category': (stored: (s) => s.category, draft: (d) => d.category),
        'storage_location': (
          stored: (s) => s.storageLocation,
          draft: (d) => d.storageLocation,
        ),
        'cost_per_kg': (stored: (s) => s.costPerKg, draft: (d) => d.costPerKg),
        'low_stock_threshold_pct': (
          stored: (s) => s.lowStockThresholdPct,
          draft: (d) => d.lowStockThresholdPct,
        ),
        'core_weight_catalog_id': (
          stored: (s) => s.coreWeightCatalogId,
          draft: (d) => d.coreWeightCatalogId,
        ),
        'slicer_filament': (
          stored: (s) => s.slicerFilament,
          draft: (d) => d.slicerFilament,
        ),
        'slicer_filament_name': (
          stored: (s) => s.slicerFilamentName,
          draft: (d) => d.slicerFilamentName,
        ),
        'material_number': (
          stored: (s) => s.materialNumber,
          draft: (d) => d.materialNumber,
        ),
      };

  /// This draft with [clears] extended by every clearable field that [before]
  /// holds and the draft leaves empty, so saving the form over [before]
  /// removes what the user deleted instead of silently keeping it.
  ///
  /// [except] names fields the user could not see: an empty draft field there
  /// is "never offered", not "deleted", and must not reach the server.
  SpoolDraft clearing(Spool before, {Set<String> except = const {}}) =>
      SpoolDraft(
        material: material,
        subtype: subtype,
        brand: brand,
        colorName: colorName,
        rgba: rgba,
        extraColors: extraColors,
        effectType: effectType,
        labelWeight: labelWeight,
        weightUsed: weightUsed,
        coreWeight: coreWeight,
        coreWeightCatalogId: coreWeightCatalogId,
        lastScaleWeight: lastScaleWeight,
        costPerKg: costPerKg,
        lowStockThresholdPct: lowStockThresholdPct,
        storageLocation: storageLocation,
        category: category,
        nozzleTempMin: nozzleTempMin,
        nozzleTempMax: nozzleTempMax,
        slicerFilament: slicerFilament,
        slicerFilamentName: slicerFilamentName,
        note: note,
        materialNumber: materialNumber,
        lastDriedAt: lastDriedAt,
        clears: {
          ...clears,
          for (final e in _clearable.entries)
            if (!except.contains(e.key) &&
                e.value.stored(before) != null &&
                e.value.draft(this) == null)
              e.key,
        },
      );

  /// Body for native `/inventory/spools` (`SpoolCreate`/`SpoolUpdate` same fields;
  /// server ignores missing). Skip null to avoid zeroing untouched fields on PATCH.
  Map<String, dynamic> toNativeJson() => {
    'material': material,
    if (subtype != null) 'subtype': subtype,
    if (brand != null) 'brand': brand,
    if (colorName != null) 'color_name': colorName,
    if (rgba != null) 'rgba': rgba,
    if (extraColors != null) 'extra_colors': extraColors,
    if (effectType != null) 'effect_type': effectType,
    if (labelWeight != null) 'label_weight': labelWeight,
    if (weightUsed != null) 'weight_used': weightUsed,
    if (coreWeight != null) 'core_weight': coreWeight,
    if (coreWeightCatalogId != null)
      'core_weight_catalog_id': coreWeightCatalogId,
    if (lastScaleWeight != null) 'last_scale_weight': lastScaleWeight,
    if (costPerKg != null) 'cost_per_kg': costPerKg,
    if (lowStockThresholdPct != null)
      'low_stock_threshold_pct': lowStockThresholdPct,
    if (storageLocation != null) 'storage_location': storageLocation,
    if (category != null) 'category': category,
    if (nozzleTempMin != null) 'nozzle_temp_min': nozzleTempMin,
    if (nozzleTempMax != null) 'nozzle_temp_max': nozzleTempMax,
    if (slicerFilament != null) 'slicer_filament': slicerFilament,
    if (slicerFilamentName != null) 'slicer_filament_name': slicerFilamentName,
    if (note != null) 'note': note,
    if (materialNumber != null) 'material_number': materialNumber,
    if (lastDriedAt != null) 'last_dried_at': _utcIso(lastDriedAt!),
    // The route stores an explicit null as NULL for every field in [clears]
    // (probed against 1.2.5.7 and the 1.2.6 daily); an empty string would
    // store "" in the text columns and be refused by the numeric ones.
    for (final key in clears) key: null,
  };

  /// Body for Spoolman (`SpoolmanInventoryCreate`/`Update`) — narrower field set;
  /// fields unsupported by Spoolman are skipped.
  Map<String, dynamic> toSpoolmanJson() => {
    if (material.isNotEmpty) 'material': material,
    if (subtype != null) 'subtype': subtype,
    if (brand != null) 'brand': brand,
    if (colorName != null) 'color_name': colorName,
    if (rgba != null) 'rgba': rgba,
    if (labelWeight != null) 'label_weight': labelWeight,
    if (weightUsed != null) 'weight_used': weightUsed,
    if (coreWeight != null) 'core_weight': coreWeight,
    if (costPerKg != null) 'cost_per_kg': costPerKg,
    if (storageLocation != null) 'storage_location': storageLocation,
    if (note != null) 'note': note,
    if (lastDriedAt != null) 'last_dried_at': _utcIso(lastDriedAt!),
    ..._spoolmanClears,
  };

  /// The instant with its `Z`, as the web sends it (`toISOString()`): both
  /// routes turn an offset into naive UTC (`schemas/spool.py::naive_utc`).
  static String _utcIso(DateTime at) => at.toUtc().toIso8601String();

  /// What a Spoolman backend takes as "empty this field", as the route answers
  /// it: `subtype` and `note` clear on an empty string and ignore null,
  /// `storage_location` and `color_name` clear on null, the slicer preset on
  /// an empty string (`spoolman_inventory.py`: "pass an empty string to
  /// clear"), and the rest of [clears] (brand, price, category…) has no way to
  /// be emptied there - an unsupported clear is dropped rather than sent.
  /// [Spool.fromSpoolman] does not read the preset back, so today it only
  /// reaches [clears] from a hand-built [Spool]. `last_dried_at` is the one
  /// more that clears on null.
  Map<String, dynamic> get _spoolmanClears => {
    if (clears.contains('subtype')) 'subtype': '',
    if (clears.contains('note')) 'note': '',
    if (clears.contains('storage_location')) 'storage_location': null,
    if (clears.contains('color_name')) 'color_name': null,
    if (clears.contains('slicer_filament')) 'slicer_filament': '',
    if (clears.contains('slicer_filament_name')) 'slicer_filament_name': '',
    if (clears.contains('last_dried_at')) 'last_dried_at': null,
  };
}

/// One entry of `GET /spoolman/spools/linked`, the map the web reads a slot's
/// fill from first (`getSpoolmanFillLevel`). Raw Spoolman weights: either
/// may be null, and [filament] is null where Spoolman has no net weight.
class LinkedSpool {
  const LinkedSpool({required this.id, this.remaining, this.filament});

  factory LinkedSpool.fromJson(Map<String, dynamic> json) => LinkedSpool(
    id: toIntOrNull(json['id']) ?? -1,
    remaining: toDoubleOrNull(json['remaining_weight']),
    filament: toDoubleOrNull(json['filament_weight']),
  );

  final int id;
  final double? remaining;
  final double? filament;
}

/// Spool assignment to AMS slot — normalized from native
/// `SpoolAssignmentResponse` and Spoolman `SpoolmanSlotAssignmentEnriched`.
class SpoolAssignment {
  const SpoolAssignment({
    required this.spoolId,
    required this.printerId,
    required this.amsId,
    required this.trayId,
    this.printerName,
    this.amsLabel,
    this.spool,
    this.printerModel,
    this.assignedAt,
  });

  factory SpoolAssignment.fromNative(Map<String, dynamic> json) =>
      SpoolAssignment(
        spoolId: toIntOrNull(json['spool_id']) ?? -1,
        printerId: toIntOrNull(json['printer_id']) ?? -1,
        amsId: toIntOrNull(json['ams_id']) ?? -1,
        trayId: toIntOrNull(json['tray_id']) ?? -1,
        printerName: toStringOrNull(json['printer_name']),
        amsLabel: toStringOrNull(json['ams_label']),
        printerModel: toStringOrNull(json['printer_model']),
        assignedAt: dateTimeFromJson(json['created_at']),
        spool: switch (json['spool']) {
          final Map<String, dynamic> spool => Spool.fromNative(spool),
          _ => null,
        },
      );

  factory SpoolAssignment.fromSpoolman(Map<String, dynamic> json) =>
      SpoolAssignment(
        spoolId: toIntOrNull(json['spoolman_spool_id']) ?? -1,
        printerId: toIntOrNull(json['printer_id']) ?? -1,
        amsId: toIntOrNull(json['ams_id']) ?? -1,
        trayId: toIntOrNull(json['tray_id']) ?? -1,
        printerName: toStringOrNull(json['printer_name']),
        amsLabel: toStringOrNull(json['ams_label']),
        printerModel: toStringOrNull(json['printer_model']),
        assignedAt: dateTimeFromJson(json['assigned_at']),
      );

  final int spoolId;
  final int printerId;
  final int amsId;
  final int trayId;
  final String? printerName;
  final String? amsLabel;

  /// The printer's model, which names a rack printer's external inputs "Ext-n"
  /// (server #3442); absent on an older server.
  final String? printerModel;

  /// When the spool was put on the slot: `created_at` from the built-in
  /// inventory, `assigned_at` from Spoolman, as the web reads them. The web
  /// shows it nowhere, so neither does the app.
  final DateTime? assignedAt;

  /// A rack printer's external input: by model, or by a tray past the two a
  /// holder has, which only a rack printer reports.
  bool get isRackExternal =>
      isExternalSpool &&
      trayId >= 0 &&
      (trayId >= 2 || isRackPrinterModel(printerModel));

  /// The spool itself, which the built-in inventory sends inside each
  /// assignment (`SpoolAssignmentResponse.spool`); the web reads a slot's
  /// fill from it. Null from Spoolman, whose slot rows carry only the id.
  final Spool? spool;

  /// External spool (external holder), NOT in an AMS unit — the inventory
  /// backend marks it with an `ams_id` of 254 or 255. Then "slot" is the
  /// extruder (dual-head printers), not "AMS·tray".
  bool get isExternalSpool => isExternalHolder(amsId);

  /// Extruder fed by this external spool, null for a regular AMS slot or an
  /// unexpected `tray_id`.
  ///
  /// Verified live on an X2D from raw assignments: TPU `ams=255, tray=0` sits
  /// physically LEFT, PLA `ams=255, tray=1` RIGHT. Note that [trayId] here is
  /// the holder **side**, not the `vt_tray` id the dashboard shows — see
  /// [slot_addressing] for the two.
  int? get extruder => isExternalSpool && !isRackExternal
      ? extruderForExternalSide(trayId)
      : null;

  /// AMS slot label for UI, the unit named by the user's `ams_label` when it
  /// has one. For external spool, label built in UI (needs l10n) — see
  /// `assignmentSlotLabel`.
  String get slotLabel => amsSlotName(amsId, trayId, unit: amsLabel);
}

/// What an accepted assignment did to the printer's slot, read from the answer
/// to the assign request of either backend.
enum SlotConfigOutcome {
  /// Sent to the printer, or the server says nothing about it (Spoolman before
  /// server #3771).
  configured,

  /// The slot read empty, so it is configured when the spool goes in (#1680).
  waitsForSpool,

  /// The printer was not connected, so it is configured once it is back
  /// (#3771). Before that the built-in inventory reports it as
  /// [waitsForSpool], and Spoolman as [configured].
  waitsForPrinter;

  /// `printer_offline` comes first: the server sets `pending_config` with it.
  static SlotConfigOutcome fromAssignResponse(Object? json) {
    if (json is! Map) return configured;
    if (json['printer_offline'] == true) return waitsForPrinter;
    if (json['pending_config'] == true) return waitsForSpool;
    return configured;
  }
}

/// Spool-to-slot assignment request (`SpoolAssignmentCreate`). Physical key
/// is triple (printer, AMS unit, tray); for external spool `amsId=255`,
/// `trayId` distinguishes extruder (0=left, 1=right — see [SpoolAssignment]).
class SpoolAssignmentDraft {
  const SpoolAssignmentDraft({
    required this.spoolId,
    required this.printerId,
    required this.amsId,
    required this.trayId,
    this.move = false,
  });

  final int spoolId;
  final int printerId;
  final int amsId;
  final int trayId;

  /// Take the spool out of every other slot in the same commit
  /// (`SpoolAssignmentCreate.move`). Only for a server that has the field:
  /// below `ServerFeature.assignmentMove` the server ignores it and the spool
  /// stays in both slots.
  final bool move;

  Map<String, dynamic> toNativeJson() => {
    'spool_id': spoolId,
    'printer_id': printerId,
    'ams_id': amsId,
    'tray_id': trayId,
    if (move) 'move': true,
  };
}

/// Spool usage history entry (`SpoolUsageHistoryResponse`).
class SpoolUsageEntry {
  const SpoolUsageEntry({
    required this.id,
    this.printName,
    this.weightUsed = 0,
    this.percentUsed = 0,
    this.status,
    this.cost,
    this.createdAt,
  });

  factory SpoolUsageEntry.fromNative(Map<String, dynamic> json) =>
      SpoolUsageEntry(
        id: toIntOrNull(json['id']) ?? -1,
        printName: toStringOrNull(json['print_name']),
        weightUsed: toDoubleOrNull(json['weight_used']) ?? 0,
        percentUsed: toIntOrNull(json['percent_used']) ?? 0,
        status: toStringOrNull(json['status']),
        cost: toDoubleOrNull(json['cost']),
        createdAt: dateTimeFromJson(json['created_at']),
      );

  final int id;
  final String? printName;
  final double weightUsed;
  final int percentUsed;
  final String? status;
  final double? cost;
  final DateTime? createdAt;
}

/// K-calibration profile pinned to spool (`SpoolKProfileResponse`) — show
/// only summary in details.
class SpoolKProfile {
  const SpoolKProfile({
    required this.id,
    this.name,
    this.kValue,
    this.nozzleDiameter,
    this.nozzlePos,
  });

  factory SpoolKProfile.fromJson(Map<String, dynamic> json) => SpoolKProfile(
    id: toIntOrNull(json['id']) ?? -1,
    name: toStringOrNull(json['name']),
    kValue: toDoubleOrNull(json['k_value']),
    nozzleDiameter: toStringOrNull(json['nozzle_diameter']),
    nozzlePos: toIntOrNull(json['nozzle_pos']),
  );

  final int id;
  final String? name;
  final double? kValue;
  final String? nozzleDiameter;

  /// 16 + rack position on a hotend rack (server #3828), null elsewhere.
  final int? nozzlePos;
}

/// What the server's `low_stock_threshold` setting amounts to: the schema's 20
/// when it is missing or unreadable, and when it lies outside `0 < v <= 100`
/// (`print_scheduler.py::_get_low_stock_threshold`).
const double defaultLowStockThreshold = 20;

/// The key the setting goes by, in `GET /settings` and in `GET /settings/ui-flags`.
const lowStockThresholdKey = 'low_stock_threshold';

double lowStockThresholdFrom(Map<String, dynamic> settings) {
  final value = toDoubleOrNull(settings[lowStockThresholdKey]);
  return value != null && value > 0 && value <= 100
      ? value
      : defaultLowStockThreshold;
}

/// The bounds `PUT /settings/` accepts for `low_stock_threshold`
/// (`schemas/settings.py`, `ge=0.1, le=99.9`); it answers 422 outside them.
const double lowStockThresholdMin = 0.1;
const double lowStockThresholdMax = 99.9;

final _lowStockInput = RegExp(r'^\d{0,2}([.,]\d*)?$');

/// The number a user typed into the threshold field, or null when it is not one
/// the server takes. A superset of the web's field (`InventoryPage.tsx`:
/// `^\d{0,2}(\.\d?)?$`, then 0.1 to 99.9): the server takes any decimals, and a
/// value it holds with two (set through the API) has to survive being edited. A
/// comma stands in for the point because that is the key a phone keyboard shows
/// in some locales.
double? parseLowStockThresholdInput(String text) {
  final trimmed = text.trim();
  if (!_lowStockInput.hasMatch(trimmed)) return null;
  final value = double.tryParse(trimmed.replaceAll(',', '.'));
  return value != null &&
          value >= lowStockThresholdMin &&
          value <= lowStockThresholdMax
      ? value
      : null;
}

/// A threshold as it reads on screen: "20", not "20.0", and the rest as the
/// server holds it, so "12.04" is not shown as "12.0".
String formatLowStockThreshold(double value) =>
    value == value.truncateToDouble() ? value.toInt().toString() : '$value';
