/// The payload of `POST /printers/{id}/slots/{ams}/{tray}/configure`.
///
/// The route is a pass-through to two MQTT commands and derives nothing, so
/// every field below has to be right before it leaves: the printer accepts a
/// wrong material or a wrong temperature range as readily as a right one, and
/// then prints with it.
library;

import '../models/ams_filament_preset.dart';
import '../models/k_profile.dart';
import 'filament_naming.dart';

/// One slot's filament configuration, ready to send.
class SlotConfiguration {
  const SlotConfiguration({
    required this.trayInfoIdx,
    required this.trayType,
    required this.traySubBrands,
    required this.trayColour,
    required this.nozzleTempMin,
    required this.nozzleTempMax,
    required this.nozzleDiameter,
    this.settingId = '',
    this.caliIdx = -1,
    this.kProfileFilamentId = '',
    this.kProfileSettingId = '',
    this.kValue = 0,
    this.clearKProfile = false,
  });

  /// Derive the configuration for [preset].
  ///
  /// [colourHex] is six hex digits without `#`; the alpha the printer wants is
  /// appended here, since a value that already carries one would be rejected
  /// with 422 further down. [cloudFilamentId] is the `filament_id` read from a
  /// cloud preset's detail — pass it when known, because a custom preset's list
  /// id is not the id the printer resolves.
  ///
  /// [kProfile] is the calibration to select. [keepCaliIdx] is the `cali_idx`
  /// the slot is printing with, and is used **only when no profile was
  /// selected** — pass it whenever the user was never actually offered the
  /// choice, and pass null when they were and declined it. The route always
  /// sends `extrusion_cali_sel`, so there is no "leave the calibration alone"
  /// value: `-1` actively resets the printer to its default K = 0.020. Writing
  /// that because the calibration table happened to be unreadable would throw
  /// away work the user cannot get back without recalibrating.
  factory SlotConfiguration.forPreset({
    required AmsFilamentPreset preset,
    required String colourHex,
    required String nozzleDiameter,
    String? cloudFilamentId,
    KProfile? kProfile,
    int? keepCaliIdx,
    String? slotFilamentId,
    double? keepK,
    bool clearKProfile = false,
  }) {
    final parsed = parsePresetName(preset.name);
    final material = _materialOf(preset, parsed);
    final defaults = nozzleTemperaturesFor(material);
    final trayInfoIdx = switch (preset.source) {
      // A built-in entry *is* the filament id.
      AmsPresetSource.builtin => preset.id,
      // Imported presets have no Bambu id at all, so the closest generic is
      // what lets the printer classify the material.
      AmsPresetSource.local => genericFilamentId(material),
      AmsPresetSource.cloud =>
        cloudFilamentId ??
            preset.filamentId ??
            filamentIdFromSettingId(preset.id),
    };
    // A calibration is filed under one filament id: it is kept only while the
    // slot's own id is what gets written, or the slot reports none. And only
    // with its value known: the server records that with the slot's spool, so
    // an index sent without one stores 0 there.
    final sameFilament =
        slotFilamentId == null ||
        slotFilamentId.isEmpty ||
        trayInfoIdx == filamentIdFromSettingId(slotFilamentId);
    final kept = sameFilament && (keepCaliIdx ?? 0) > 0 && (keepK ?? 0) > 0
        ? keepCaliIdx
        : null;

    return SlotConfiguration(
      trayInfoIdx: trayInfoIdx,
      trayType: material,
      traySubBrands: presetNameWithoutPrinter(preset.name),
      trayColour: '$colourHex$_opaque',
      // An imported preset's own range wins where it has one; either end it
      // leaves out falls back to the material's, not to a fixed PLA range.
      nozzleTempMin: _temperature(preset.nozzleTempMin) ?? defaults.min,
      nozzleTempMax: _temperature(preset.nozzleTempMax) ?? defaults.max,
      nozzleDiameter: nozzleDiameter,
      // Only a cloud preset has a setting id the slicer can look up. Sending a
      // local row id or a bare filament id here would name a preset that does
      // not exist on the printer's side.
      settingId: preset.source == AmsPresetSource.cloud ? preset.id : '',
      // Slot 0 is the printer's default rather than a stored profile, so a row
      // reporting it selects nothing — its `k_value` still travels, and the
      // server applies that directly when no profile is selected.
      caliIdx: switch (kProfile?.slotId) {
        final int slot when slot > 0 => slot,
        null => kept ?? -1,
        _ => -1,
      },
      // The profile's own filament context, not the preset's: the server
      // realigns the slot to it before selecting the calibration, because the
      // printer drops a `cali_idx` that belongs to a different filament id.
      kProfileFilamentId: kProfile?.filamentId ?? '',
      kProfileSettingId: kProfile?.settingId ?? '',
      kValue: kProfile?.k ?? (kept == null ? 0 : keepK!),
      clearKProfile: clearKProfile,
    );
  }

  /// Filament id the printer stores for the slot (`GFL05`, or a user preset's
  /// own id).
  final String trayInfoIdx;

  /// Material, e.g. `PLA`.
  final String trayType;

  /// The preset's display name without its `@…` printer suffix — what the
  /// printer and the slicer show for the slot.
  final String traySubBrands;

  /// `RRGGBBAA`, no leading `#`.
  final String trayColour;

  final int nozzleTempMin;
  final int nozzleTempMax;

  /// e.g. `0.4`. Also the key the printer's calibration table is indexed by.
  final String nozzleDiameter;

  /// Cloud `setting_id` with its version suffix, empty for the other tiers.
  final String settingId;

  /// Calibration profile to select, `-1` for the printer's default K = 0.020.
  final int caliIdx;

  /// The selected profile's own filament id and setting id — what the server
  /// realigns the slot to so the printer accepts [caliIdx].
  final String kProfileFilamentId;
  final String kProfileSettingId;

  /// Pressure advance. With no stored profile selected ([caliIdx] `-1`) the
  /// printer is given the value directly; otherwise the server only records it
  /// with the slot's spool.
  final double kValue;

  /// Drops that spool's stored profile for this nozzle (server #3857). A plain
  /// `-1` keeps it: it is also what a sheet that read no profiles sends.
  final bool clearKProfile;

  Map<String, dynamic> toQuery() => <String, dynamic>{
    'tray_info_idx': trayInfoIdx,
    'tray_type': trayType,
    'tray_sub_brands': traySubBrands,
    'tray_color': trayColour,
    'nozzle_temp_min': nozzleTempMin,
    'nozzle_temp_max': nozzleTempMax,
    'cali_idx': caliIdx,
    if (clearKProfile && caliIdx < 0) 'clear_k_profile': true,
    'nozzle_diameter': nozzleDiameter,
    'setting_id': settingId,
    'kprofile_filament_id': kProfileFilamentId,
    'kprofile_setting_id': kProfileSettingId,
    'k_value': kValue,
  };
}

/// The printer wants an alpha channel and every slot we configure is opaque —
/// transparency in `tray_color` is how an *empty* slot is reported.
const _opaque = 'FF';

/// A bundle that records 0 °C is recording "not set", not a cold nozzle.
int? _temperature(int? value) => (value == null || value <= 0) ? null : value;

/// The material to send. The name is the better source even for an imported
/// preset that records one: "PLA Support for PETG" is stored as PLA by older
/// importers, and the parse handles that shape correctly.
String _materialOf(AmsFilamentPreset preset, ParsedPresetName parsed) {
  final fromName = parsed.material.toUpperCase();
  if (filamentMaterials.contains(fromName)) return fromName;
  final declared = preset.filamentType?.trim();
  if (declared != null && declared.isNotEmpty) return declared.toUpperCase();
  return fromName.isEmpty ? 'PLA' : fromName;
}
