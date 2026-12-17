import 'package:app_diagnostics/app_diagnostics.dart';
import 'package:app_util/app_util.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/ams/color_names.dart';
import '../../core/slicer/mix_color.dart';
import '../../core/slicer/mixed_filaments.dart';
import '../../core/theme/dash_theme.dart';
import '../../l10n/app_localizations.dart';
import '../common/color_catalog.dart';
import '../common/section_label.dart';

/// What the Slice form shows of a project's mixed filaments (#3919): the notes
/// that concern them, and one row per mix that opens the tuning sheet. Each row is
/// the whole target, as the form's other tiles are.
class SliceMixedSection extends StatelessWidget {
  const SliceMixedSection({
    super.key,
    required this.states,
    required this.colorOf,
    required this.catalog,
    required this.colorizer,
    required this.onTune,
    this.sublayerOff = false,
    this.onTurnOnSublayer,
    this.variableLayerHeight = false,
    this.orcaRefuses = false,
  });

  /// One per mix, as the dialog stands.
  final List<MixState> states;

  /// The colour the dialog has for a project slot, null when none is known.
  final String? Function(int slotId) colorOf;
  final ColorCatalog catalog;

  /// Null while the colour model loads, or when it could not be read.
  final MixColorizer? colorizer;

  /// Opens the tuning sheet of [state]; never called where [orcaRefuses].
  final void Function(MixState state) onTune;

  /// A gradient is printed and the mixed-colour sublayer is off.
  final bool sublayerOff;

  /// Null where the form cannot set the process option (the file's own settings
  /// are sliced).
  final VoidCallback? onTurnOnSublayer;

  /// The project varies its layer height while the sublayer is on.
  final bool variableLayerHeight;

  /// OrcaSlicer cannot slice a mix: the whole project is refused, so the rows
  /// are for reading only.
  final bool orcaRefuses;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final t = DashTokens.of(context);
    // A project with a mix on another plate is still refused by OrcaSlicer, and
    // Slice is off for it: the note says why even where this plate lists none.
    if (states.isEmpty) {
      return orcaRefuses
          ? Padding(
              padding: const EdgeInsets.only(top: DashSpace.md),
              child: _Note(l10n.sliceMixedOrca),
            )
          : const SizedBox.shrink();
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: DashSpace.md),
        SectionLabel(l10n.sliceMixedHeading(states.length)),
        const SizedBox(height: DashSpace.xs),
        Text(
          l10n.sliceMixedHint,
          style: t.bodyPlain.copyWith(color: t.textSecondary),
        ),
        const SizedBox(height: DashSpace.sm),
        if (orcaRefuses)
          _Note(l10n.sliceMixedOrca)
        else ...[
          if (sublayerOff)
            _Note(
              l10n.sliceMixedSublayerOff,
              action: onTurnOnSublayer == null
                  ? null
                  : TextButton(
                      onPressed: onTurnOnSublayer,
                      child: Text(l10n.sliceMixedTurnOn),
                    ).tagged('slice.mix_sublayer_on'),
            ),
          if (variableLayerHeight) _Note(l10n.sliceMixedVariableLayer),
        ],
        for (final s in states)
          _MixRow(
            state: s,
            recipe: _recipeOf(context, s),
            swatch: _swatch(s),
            onTap: orcaRefuses ? null : () => onTune(s),
          ),
      ],
    );
  }

  MixRecipe _recipeOf(BuildContext context, MixState s) {
    final l10n = AppLocalizations.of(context);
    return describeMix(
      s.mix,
      colorOf: colorOf,
      nameOf: (c) => colorDisplayName(l10n, catalog, c),
      slotLabel: (n) => l10n.sliceMixedSlot('$n'),
      ratios: s.edit?.ratios,
      gradient: s.edit?.gradientRange,
    );
  }

  /// A plain mix is its colour; a gradient fades from the blend at its start
  /// ratio to the blend at its end ratio (a 90% → 10% Cyan → Magenta fade never
  /// reaches pure Cyan or pure Magenta).
  Decoration _swatch(MixState s) {
    final mix = s.mix;
    final fade = s.edit?.gradientRange ?? mix.gradient;
    if (fade == null) {
      return BoxDecoration(
        shape: BoxShape.circle,
        color: colorFromHex(s.colour) ?? const Color(0xFF808080),
      );
    }
    final first = colorOf(mix.components.first);
    final second = colorOf(mix.components.last);
    final ends = mix.components.length == 2 && first != null && second != null
        ? [
            blendHex(colorizer, first, second, fade.start),
            blendHex(colorizer, first, second, fade.end),
          ]
        : [for (final id in mix.components) colorOf(id)];
    final colours = [
      for (final c in ends) colorFromHex(c) ?? const Color(0xFF808080),
    ];
    return BoxDecoration(
      shape: BoxShape.circle,
      gradient: LinearGradient(
        colors: colours.length == 1 ? [colours.first, colours.first] : colours,
      ),
    );
  }
}

class _Note extends StatelessWidget {
  const _Note(this.text, {this.action});

  final String text;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final t = DashTokens.of(context);
    return Container(
      margin: const EdgeInsets.only(bottom: DashSpace.sm),
      padding: const EdgeInsets.all(DashSpace.md),
      decoration: t.tintBox(t.warningInk, radius: DashRadius.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(text, style: t.bodyPlain.copyWith(color: t.warningInk)),
          ?action,
        ],
      ),
    );
  }
}

class _MixRow extends StatelessWidget {
  const _MixRow({
    required this.state,
    required this.recipe,
    required this.swatch,
    required this.onTap,
  });

  final MixState state;
  final MixRecipe recipe;
  final Decoration swatch;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final t = DashTokens.of(context);
    final l10n = AppLocalizations.of(context);
    final mix = state.mix;
    final text = mixRecipeText(l10n, recipe);
    final tuned = state.edit != null;
    return Opacity(
      opacity: mix.usedInPlate ? 1 : 0.7,
      child: Card(
        margin: const EdgeInsets.symmetric(vertical: DashSpace.xs),
        shape: tuned
            ? RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(DashRadius.md),
                side: BorderSide(
                  color: t.accentGreen,
                  width: DashStroke.regular,
                ),
              )
            : null,
        child: InkWell(
          borderRadius: BorderRadius.circular(DashRadius.md),
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minHeight: kMinInteractiveDimension + DashSpace.lg,
            ),
            child: Padding(
              padding: const EdgeInsetsDirectional.only(
                start: DashSpace.md,
                top: DashSpace.sm,
                bottom: DashSpace.sm,
              ),
              child: Row(
                children: [
                  Container(
                    width: DashSize.d40,
                    height: DashSize.d40,
                    decoration: swatch,
                    foregroundDecoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: t.textTertiary,
                        width: DashStroke.hairline,
                      ),
                    ),
                  ),
                  const SizedBox(width: DashSpace.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(text, style: t.bodyStrong),
                        Wrap(
                          spacing: DashSpace.sm,
                          runSpacing: DashSpace.xs,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Text(
                              l10n.sliceMixedSlot('${mix.slotId}'),
                              style: t.bodyPlain.copyWith(
                                color: t.textSecondary,
                              ),
                            ),
                            if (tuned)
                              _Chip(l10n.sliceMixedTuned, t.accentGreenInk),
                            if (!mix.usedInPlate)
                              _Chip(l10n.sliceMixedUnused, t.textSecondary),
                          ],
                        ),
                      ],
                    ),
                  ),
                  if (onTap != null)
                    SizedBox.square(
                      dimension: kMinInteractiveDimension,
                      child: Icon(
                        Icons.tune,
                        size: DashIcon.md,
                        color: t.textSecondary,
                        semanticLabel: l10n.sliceMixedTune,
                      ),
                    )
                  else
                    const SizedBox(width: DashSpace.md),
                ],
              ),
            ),
          ),
        ),
      ).tagged('slice.mix_row'),
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip(this.label, this.ink);

  final String label;
  final Color ink;

  @override
  Widget build(BuildContext context) {
    final t = DashTokens.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: DashSpace.sm),
      decoration: BoxDecoration(
        color: ink.withValues(alpha: DashAlpha.faint),
        borderRadius: BorderRadius.circular(DashRadius.pill),
      ),
      child: Text(label, style: t.bodyPlain.copyWith(color: ink)),
    );
  }
}

/// The recipe as one line: "Cyan 70% + Magenta 30%", or for a gradient
/// "Cyan → Magenta, 90% → 10%".
String mixRecipeText(AppLocalizations l10n, MixRecipe recipe) {
  final fade = recipe.gradient;
  if (fade != null) {
    return l10n.sliceMixedGradientRecipe(
      recipe.parts.first.label,
      recipe.parts.last.label,
      fade.start,
      fade.end,
    );
  }
  return recipe.parts
      .map(
        (p) => p.percent == null
            ? p.label
            : l10n.sliceMixedShare(p.label, p.percent!),
      )
      .join(' + ');
}
