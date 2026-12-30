import 'package:collection/collection.dart' show ListEquality;
import 'package:app_diagnostics/app_diagnostics.dart';
import 'package:app_util/app_util.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/ams/color_names.dart';
import '../../core/models/mixed_filament.dart';
import '../../core/slicer/mix_color.dart';
import '../../core/slicer/mixed_filaments.dart';
import '../../core/theme/dash_theme.dart';
import '../../l10n/app_localizations.dart';
import '../common/color_catalog.dart';
import 'slice_mixed_section.dart';

/// How the tuning sheet ended: [edit] is the mix's edit now, null for "back to
/// the project's own". A sheet closed any other way answers null, not this.
class MixTuneResult {
  const MixTuneResult(this.edit);

  final MixEdit? edit;
}

/// Tunes one mix for this slice (#3919): whole-percent controls, a slider for two
/// components, one per component with the last taking the rest for more, and the
/// two ends of a gradient. A share never drops below 1%: tuning a filament down is
/// the point, taking it out of the mix is not.
Future<MixTuneResult?> showMixTuneSheet(
  BuildContext context, {
  required MixState state,
  required String? Function(int slotId) colorOf,
  required ColorCatalog catalog,
  required MixColorizer? colorizer,
}) => dashSheet<MixTuneResult>(
  context,
  builder: (_) => _MixTuneSheet(
    state: state,
    colorOf: colorOf,
    catalog: catalog,
    colorizer: colorizer,
  ),
);

class _MixTuneSheet extends StatefulWidget {
  const _MixTuneSheet({
    required this.state,
    required this.colorOf,
    required this.catalog,
    required this.colorizer,
  });

  final MixState state;
  final String? Function(int slotId) colorOf;
  final ColorCatalog catalog;
  final MixColorizer? colorizer;

  @override
  State<_MixTuneSheet> createState() => _MixTuneSheetState();
}

class _MixTuneSheetState extends State<_MixTuneSheet> {
  late List<int> _shares = shareInts(widget.state.mix, widget.state.edit);
  late ({int start, int end}) _ends = gradientInts(
    widget.state.mix,
    widget.state.edit,
  );
  bool _touched = false;

  /// The controls stand where the project's own recipe puts them. Moved away and
  /// put back, the mix is no longer tuned: Save then drops the edit instead of
  /// storing one that says what the file does anyway.
  bool get _atProject => _isGradient
      ? _ends == gradientInts(_mix, null)
      : const ListEquality<int>().equals(_shares, shareInts(_mix, null));

  MixedFilament get _mix => widget.state.mix;
  bool get _isGradient => _mix.gradient != null;

  /// The edit the controls stand at now.
  MixEdit get _edit {
    if (_isGradient) {
      return MixEdit(
        gradientRange: (start: _ends.start / 100, end: _ends.end / 100),
        color:
            studioMixColor(_mix, widget.colorOf, widget.colorizer) ??
            _mix.color,
      );
    }
    final ratios = [for (final s in _shares) s / 100];
    return MixEdit(
      ratios: ratios,
      color:
          studioMixColor(_mix, widget.colorOf, widget.colorizer, ratios) ??
          _mix.color,
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = DashTokens.of(context);
    final l10n = AppLocalizations.of(context);
    final parts = describeMix(
      _mix,
      colorOf: widget.colorOf,
      nameOf: (c) => colorDisplayName(l10n, widget.catalog, c),
      slotLabel: (n) => l10n.sliceMixedSlot('$n'),
    ).parts;
    final names = [for (final p in parts) p.label];
    final after = _edit;
    final changed = widget.state.edit != null || (_touched && !_atProject);

    final controls = _isGradient
        ? [
            _slider(
              label: l10n.sliceMixedGradientStart(names.first),
              value: _ends.start,
              id: 'slice.mix_start',
              onChanged: (v) => setState(() {
                _ends = withEnd(_ends, 0, v);
                _touched = true;
              }),
            ),
            _slider(
              label: l10n.sliceMixedGradientEnd(names.first),
              value: _ends.end,
              id: 'slice.mix_end',
              onChanged: (v) => setState(() {
                _ends = withEnd(_ends, 1, v);
                _touched = true;
              }),
            ),
          ]
        : parts.length == 2
        ? [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Flexible(
                  child: Text(
                    l10n.sliceMixedShare(names[0], _shares[0]),
                    style: t.bodyStrong,
                  ),
                ),
                const SizedBox(width: DashSpace.md),
                Flexible(
                  child: Text(
                    l10n.sliceMixedShare(names[1], _shares[1]),
                    style: t.bodyStrong,
                    textAlign: TextAlign.end,
                  ),
                ),
              ],
            ),
            _track(
              value: _shares[0],
              label: l10n.sliceMixedShareOf(names[0]),
              id: 'slice.mix_share',
              onChanged: (v) => setState(() {
                _shares = withShare(_shares, 0, v);
                _touched = true;
              }),
            ),
          ]
        : [
            for (var i = 0; i < parts.length - 1; i++)
              _slider(
                label: names[i],
                value: _shares[i],
                semantic: l10n.sliceMixedShareOf(names[i]),
                id: 'slice.mix_share',
                onChanged: (v) => setState(() {
                  _shares = withShare(_shares, i, v);
                  _touched = true;
                }),
              ),
            Padding(
              padding: const EdgeInsets.only(top: DashSpace.sm),
              child: Text(
                l10n.sliceMixedRemainder(names.last, _shares.last),
                style: t.bodyStrong,
              ),
            ),
          ];

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(
        DashSpace.gutter,
        0,
        DashSpace.gutter,
        DashSpace.xl,
      ),
      child: logTag(
        'sheet.slice_mix',
        Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(l10n.sliceMixedTuneTitle('${_mix.slotId}'), style: t.titleLg),
            const SizedBox(height: DashSpace.xs),
            Text(
              mixRecipeText(
                l10n,
                describeMix(
                  _mix,
                  colorOf: widget.colorOf,
                  nameOf: (c) => colorDisplayName(l10n, widget.catalog, c),
                  slotLabel: (n) => l10n.sliceMixedSlot('$n'),
                  ratios: _isGradient ? null : after.ratios,
                  gradient: _isGradient ? after.gradientRange : null,
                ),
              ),
              style: t.bodyPlain.copyWith(color: t.textSecondary),
            ),
            const SizedBox(height: DashSpace.md),
            ...controls,
            const SizedBox(height: DashSpace.xs),
            Text(
              l10n.sliceMixedMinShare,
              style: t.bodyPlain.copyWith(color: t.textSecondary),
            ),
            const SizedBox(height: DashSpace.sm),
            // A Wrap: at a large text size the preview and Reset need two lines.
            Wrap(
              spacing: DashSpace.sm,
              runSpacing: DashSpace.xs,
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      l10n.sliceMixedBefore,
                      style: t.bodyPlain.copyWith(color: t.textSecondary),
                    ),
                    const SizedBox(width: DashSpace.sm),
                    _Dot(_dot(_mix.gradient, _mix.color)),
                    const SizedBox(width: DashSpace.sm),
                    const Icon(Icons.arrow_forward, size: DashIcon.sm),
                    const SizedBox(width: DashSpace.sm),
                    _Dot(
                      _dot(
                        _isGradient
                            ? (start: _ends.start / 100, end: _ends.end / 100)
                            : null,
                        after.color,
                      ),
                    ),
                    const SizedBox(width: DashSpace.sm),
                    Text(
                      l10n.sliceMixedAfter,
                      style: t.bodyPlain.copyWith(color: t.textSecondary),
                    ),
                  ],
                ),
                if (changed)
                  TextButton(
                    onPressed: () =>
                        Navigator.of(context).pop(const MixTuneResult(null)),
                    child: Text(l10n.sliceMixedReset),
                  ).tagged('slice.mix_reset'),
              ],
            ),
            const SizedBox(height: DashSpace.sm),
            ButtonPair(
              primaryLabel: l10n.cancel,
              secondaryLabel: l10n.sliceMixedSave,
              primaryStyle: OutlinedButtonTheme.of(context).style,
              secondaryStyle: dashPrimaryButtonStyle(t),
              primary: OutlinedButton(
                onPressed: () => Navigator.of(context).pop(),
                child: Text(l10n.cancel),
              ).tagged('slice.mix_cancel'),
              secondary: FilledButton(
                style: dashPrimaryButtonStyle(t),
                // Untouched, Save keeps the edit the sheet was opened over; put
                // back where the project has it, it drops the edit.
                onPressed: () => Navigator.of(context).pop(
                  MixTuneResult(
                    !_touched ? widget.state.edit : (_atProject ? null : after),
                  ),
                ),
                child: Text(l10n.sliceMixedSave),
              ).tagged('slice.mix_save'),
            ),
          ],
        ),
      ),
    );
  }

  /// The disc of a colour, or of a gradient's two ends.
  Decoration _dot(MixGradient? gradient, String colour) {
    final flat = colorFromHex(colour) ?? const Color(0xFF808080);
    if (gradient == null) {
      return BoxDecoration(shape: BoxShape.circle, color: flat);
    }
    final first = widget.colorOf(_mix.components.first);
    final second = widget.colorOf(_mix.components.last);
    final a = first == null || second == null
        ? null
        : blendHex(widget.colorizer, first, second, gradient.start);
    final b = first == null || second == null
        ? null
        : blendHex(widget.colorizer, first, second, gradient.end);
    return BoxDecoration(
      shape: BoxShape.circle,
      gradient: LinearGradient(
        colors: [colorFromHex(a) ?? flat, colorFromHex(b) ?? flat],
      ),
    );
  }

  Widget _slider({
    required String label,
    required int value,
    required String id,
    required ValueChanged<int> onChanged,
    String? semantic,
  }) {
    final t = DashTokens.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(child: Text(label, style: t.bodyStrong)),
            Text('$value%', style: t.monoValue),
          ],
        ),
        _track(
          value: value,
          label: semantic ?? label,
          id: id,
          onChanged: onChanged,
        ),
      ],
    );
  }

  Widget _track({
    required int value,
    required String label,
    required String id,
    required ValueChanged<int> onChanged,
  }) => Semantics(
    label: label,
    child: DashSlider(
      value: value.clamp(mixMinPercent, 100 - mixMinPercent).toDouble(),
      min: mixMinPercent.toDouble(),
      max: (100 - mixMinPercent).toDouble(),
      divisions: 100 - 2 * mixMinPercent,
      semanticFormatterCallback: (v) => '${v.round()}%',
      onChanged: (v) => onChanged(v.round()),
    ).tagged(id),
  );
}

class _Dot extends StatelessWidget {
  const _Dot(this.decoration);

  final Decoration decoration;

  @override
  Widget build(BuildContext context) {
    final t = DashTokens.of(context);
    return Container(
      width: DashSize.d24,
      height: DashSize.d24,
      decoration: decoration,
      foregroundDecoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: t.textTertiary, width: DashStroke.hairline),
      ),
    );
  }
}
