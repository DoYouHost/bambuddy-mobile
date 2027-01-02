import 'package:app_diagnostics/app_diagnostics.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/slicer/filament_settings.dart';
import '../../core/theme/dash_theme.dart';
import '../../l10n/app_localizations.dart';
import 'slice_chip.dart';

/// Sets a filament slot's temperature, flow, retraction and speed for one slice
/// (#3878). Answers what the slot now carries, null when the sheet was cancelled
/// or dismissed. An empty field keeps the preset's value; for a file that changed
/// a setting in this slot, a tick takes the file's value instead, and a value
/// typed beside it wins.
Future<SlotFilamentSettings?> showFilamentSettingsSheet(
  BuildContext context, {
  required String slotLabel,
  required String? presetName,
  required SlotFilamentSettings initial,
  required Map<String, String>? fileValues,
}) => dashSheet<SlotFilamentSettings>(
  context,
  builder: (_) => _FilamentSettingsSheet(
    slotLabel: slotLabel,
    presetName: presetName,
    initial: initial,
    fileValues: fileValues,
  ),
);

/// The name of a setting as the sheet and its accessible labels say it.
String filamentSettingName(AppLocalizations l10n, String key) => switch (key) {
  nozzleTemperatureKey => l10n.sliceFilamentSettingNozzleTemperature,
  nozzleTemperatureFirstLayerKey =>
    l10n.sliceFilamentSettingNozzleTemperatureFirstLayer,
  flowRatioKey => l10n.sliceFilamentSettingFlowRatio,
  retractionLengthKey => l10n.sliceFilamentSettingRetractionLength,
  maxVolumetricSpeedKey => l10n.sliceFilamentSettingMaxVolumetricSpeed,
  _ => key,
};

/// Reads a comma as the decimal point: a phone in a locale that has one puts a
/// comma on its number keyboard, and the server takes plain decimals only.
class DecimalPointInput extends TextInputFormatter {
  const DecimalPointInput();

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) => newValue.text.contains(',')
      ? newValue.copyWith(text: newValue.text.replaceAll(',', '.'))
      : newValue;
}

class _FilamentSettingsSheet extends StatefulWidget {
  const _FilamentSettingsSheet({
    required this.slotLabel,
    required this.presetName,
    required this.initial,
    required this.fileValues,
  });

  final String slotLabel;
  final String? presetName;
  final SlotFilamentSettings initial;
  final Map<String, String>? fileValues;

  @override
  State<_FilamentSettingsSheet> createState() => _FilamentSettingsSheetState();
}

class _FilamentSettingsSheetState extends State<_FilamentSettingsSheet> {
  late final Map<String, TextEditingController> _fields = {
    for (final spec in filamentSettingSpecs)
      spec.key: TextEditingController(text: widget.initial.typed[spec.key]),
  };

  /// Only settings the file really offers: a tick left over from another file
  /// must not reach the request.
  late final Set<String> _ticked = {
    for (final spec in _offered)
      if (widget.initial.fromFile.contains(spec.key)) spec.key,
  };

  List<FilamentSettingSpec> get _offered => [
    for (final spec in filamentSettingSpecs)
      if (fileValueOf(widget.fileValues, spec.key) != null) spec,
  ];

  @override
  void dispose() {
    for (final c in _fields.values) {
      c.dispose();
    }
    super.dispose();
  }

  bool get _hasProblem => filamentSettingSpecs.any(
    (spec) => filamentSettingProblem(spec, _fields[spec.key]!.text) != null,
  );

  bool get _anySet =>
      _ticked.isNotEmpty || _fields.values.any((c) => c.text.trim().isNotEmpty);

  SlotFilamentSettings get _result => SlotFilamentSettings(
    typed: {
      for (final spec in filamentSettingSpecs)
        if (_fields[spec.key]!.text.trim().isNotEmpty)
          spec.key: _fields[spec.key]!.text.trim(),
    },
    fromFile: {..._ticked},
  );

  /// The master tick: all of the file's values, or none. A partial pick shows as
  /// the dash.
  bool? get _allTicked {
    final offered = _offered;
    if (_ticked.isEmpty) return false;
    return _ticked.length == offered.length ? true : null;
  }

  void _toggleAll() => setState(() {
    final offered = _offered;
    if (_ticked.length == offered.length) {
      _ticked.clear();
    } else {
      _ticked.addAll(offered.map((s) => s.key));
    }
  });

  @override
  Widget build(BuildContext context) {
    final t = DashTokens.of(context);
    final l10n = AppLocalizations.of(context);
    final offered = _offered;
    final screen = MediaQuery.sizeOf(context);
    final keyboard = MediaQuery.viewInsetsOf(context).bottom;
    final buttons = _buttons(context);
    return logTag(
      'sheet.slice_filament_settings',
      // The keyboard is not a sheet's business to avoid by itself: the sheet sits
      // above it and is capped by what is left.
      Padding(
        padding: EdgeInsets.only(bottom: keyboard),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: (screen.height - keyboard) * 0.92,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Flexible(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(
                    horizontal: DashSpace.gutter,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  l10n.sliceFilamentSettingsTitle(
                                    widget.slotLabel,
                                  ),
                                  style: t.titleLg,
                                ),
                                if (widget.presetName case final preset?)
                                  Text(
                                    preset,
                                    style: t.bodyPlain.copyWith(
                                      color: t.textSecondary,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          TextButton(
                            onPressed: _anySet
                                ? () => setState(() {
                                    for (final c in _fields.values) {
                                      c.clear();
                                    }
                                    _ticked.clear();
                                  })
                                : null,
                            child: Text(l10n.sliceFilamentSettingsReset),
                          ).tagged('slice.filament_settings_reset'),
                        ],
                      ),
                      const SizedBox(height: DashSpace.xs),
                      Text(
                        l10n.sliceFilamentSettingsHint,
                        style: t.bodyPlain.copyWith(color: t.textSecondary),
                      ),
                      if (offered.isNotEmpty)
                        CheckboxListTile(
                          contentPadding: EdgeInsets.zero,
                          controlAffinity: ListTileControlAffinity.leading,
                          tristate: true,
                          value: _allTicked,
                          onChanged: (_) => _toggleAll(),
                          title: Text(
                            l10n.sliceFilamentSettingsUseFile(offered.length),
                            style: t.bodyStrong,
                          ),
                          subtitle: Text(
                            l10n.sliceFilamentSettingsUseFileHint,
                            style: t.bodyPlain.copyWith(color: t.textSecondary),
                          ),
                        ).tagged('slice.filament_settings_use_file'),
                      for (final spec in filamentSettingSpecs) ...[
                        const SizedBox(height: DashSpace.md),
                        _field(context, spec),
                      ],
                      if (keyboard > 0)
                        buttons
                      else
                        const SizedBox(height: DashSpace.sm),
                    ],
                  ),
                ),
              ),
              // Pinned while the sheet has the room; with the keyboard up they
              // scroll with the fields, which is all that is left of it.
              if (keyboard == 0) buttons,
            ],
          ),
        ),
      ),
    );
  }

  Widget _buttons(BuildContext context) {
    final t = DashTokens.of(context);
    final l10n = AppLocalizations.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        DashSpace.gutter,
        DashSpace.sm,
        DashSpace.gutter,
        DashSpace.xl,
      ),
      child: ButtonPair(
        primaryLabel: l10n.cancel,
        secondaryLabel: l10n.sliceFilamentSettingsSave,
        primaryStyle: OutlinedButtonTheme.of(context).style,
        secondaryStyle: dashPrimaryButtonStyle(t),
        primary: OutlinedButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.cancel),
        ).tagged('slice.filament_settings_cancel'),
        secondary: FilledButton(
          style: dashPrimaryButtonStyle(t),
          onPressed: _hasProblem
              ? null
              : () => Navigator.of(context).pop(_result),
          child: Text(l10n.sliceFilamentSettingsSave),
        ).tagged('slice.filament_settings_save'),
      ),
    );
  }

  Widget _field(BuildContext context, FilamentSettingSpec spec) {
    final t = DashTokens.of(context);
    final l10n = AppLocalizations.of(context);
    final controller = _fields[spec.key]!;
    final name = filamentSettingName(l10n, spec.key);
    final fileValue = fileValueOf(widget.fileValues, spec.key);
    final ticked = _ticked.contains(spec.key);
    final typed = controller.text.trim().isNotEmpty;
    final problem = filamentSettingProblem(spec, controller.text);
    final unit = spec.unit;
    final showsFile = ticked && fileValue != null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ConstrainedBox(
          constraints: BoxConstraints(
            minHeight: fileValue != null ? kMinInteractiveDimension : 0,
          ),
          child: Row(
            children: [
              Expanded(
                child: ExcludeSemantics(
                  child: Text.rich(
                    TextSpan(
                      text: name,
                      children: [
                        if (typed || showsFile)
                          TextSpan(
                            text: ' •',
                            style: TextStyle(color: t.accentGreenInk),
                          ),
                      ],
                    ),
                    style: t.bodyStrong,
                  ),
                ),
              ),
              if (fileValue != null) ...[
                const SizedBox(width: DashSpace.sm),
                SliceChip(
                  l10n.sliceFilamentSettingsFileValue(
                    unit == null ? fileValue : '$fileValue $unit',
                  ),
                  t.warningInk,
                ),
                Semantics(
                  label: l10n.sliceFilamentSettingsUseFileValue(
                    name,
                    fileValue,
                    widget.slotLabel,
                  ),
                  child: Checkbox(
                    value: ticked,
                    onChanged: (on) => setState(() {
                      if (on ?? false) {
                        _ticked.add(spec.key);
                      } else {
                        _ticked.remove(spec.key);
                      }
                    }),
                  ),
                ).tagged('slice.filament_setting_file'),
              ],
            ],
          ),
        ),
        Semantics(
          label: name,
          child: TextField(
            controller: controller,
            style: t.bodyStrong,
            keyboardType: TextInputType.numberWithOptions(
              decimal: !spec.integer,
            ),
            inputFormatters: const [DecimalPointInput()],
            onChanged: (_) => setState(() {}),
            decoration:
                dashFieldDecoration(
                  t,
                  // What the slice uses while the field is empty: the file's
                  // value when ticked, else the preset's.
                  hintText: showsFile
                      ? fileValue
                      : l10n.sliceFilamentSettingsFromPreset,
                  suffixText: unit,
                  errorText: switch (problem) {
                    FilamentSettingProblem.notNumber =>
                      l10n.sliceFilamentSettingsNotNumber,
                    FilamentSettingProblem.notWhole =>
                      l10n.sliceFilamentSettingsNotWhole,
                    FilamentSettingProblem.outOfRange => _range(l10n, spec),
                    null => null,
                  },
                  suffixIcon: typed
                      ? IconButton(
                          tooltip: l10n.sliceFilamentSettingsResetField(name),
                          icon: const Icon(Icons.restart_alt),
                          onPressed: () => setState(controller.clear),
                        ).tagged('slice.filament_setting_reset')
                      : null,
                ).copyWith(
                  errorMaxLines: 2,
                  hintStyle: showsFile ? t.bodyStrong : null,
                ),
          ).tagged('slice.filament_setting'),
        ),
      ],
    );
  }

  String _range(AppLocalizations l10n, FilamentSettingSpec spec) {
    String show(double v) => v == v.roundToDouble() ? '${v.toInt()}' : '$v';
    return spec.minExclusive
        ? l10n.sliceFilamentSettingsRangeAbove(show(spec.min), show(spec.max))
        : l10n.sliceFilamentSettingsRange(show(spec.min), show(spec.max));
  }
}
