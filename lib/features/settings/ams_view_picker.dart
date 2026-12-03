import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/settings/ams_view.dart';
import '../../core/theme/dash_theme.dart';
import '../../l10n/app_localizations.dart';
import '../dashboard/card_collapse_providers.dart';
import 'preview_choice.dart';

/// The choice of how printer cards draw the AMS: three tiles, each a picture of
/// the filament block as that view draws it.
class AmsViewPicker extends ConsumerWidget {
  const AmsViewPicker({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final t = DashTokens.of(context);
    final chosen = ref.watch(amsViewProvider);
    final notifier = ref.read(amsViewProvider.notifier);

    Widget tile(AmsView view) => PreviewChoiceTile(
      id: 'app_settings.ams_view.${view.wire}',
      preview: AmsViewPreview(view: view),
      // At a large text size the tile spans the settings column; the four slots
      // drawn that wide would be taller than the picture.
      maxPicture: DashSize.d160,
      title: switch (view) {
        AmsView.list => l10n.amsViewList,
        AmsView.tiles => l10n.amsViewTiles,
        AmsView.short => l10n.amsViewShort,
      },
      description: switch (view) {
        AmsView.list => l10n.amsViewListDesc,
        AmsView.tiles => l10n.amsViewTilesDesc,
        AmsView.short => l10n.amsViewShortDesc,
      },
      selected: chosen == view,
      onTap: () => notifier.set(view),
    );

    return Padding(
      padding: const EdgeInsets.all(DashSpace.sm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(l10n.amsViewTitle, style: t.titleSm),
          const SizedBox(height: DashSpace.xs),
          Text(
            l10n.amsViewHint,
            style: t.bodyPlain.copyWith(color: t.textSecondary),
          ),
          const SizedBox(height: DashSpace.md),
          PreviewChoiceGroup(tiles: [for (final v in AmsView.values) tile(v)]),
        ],
      ),
    );
  }
}

/// The sizes of the picture, in dp. The tile's proportions are the app's own
/// (the swatch of [_CompactSlotTile] is nearly square, the short one about twice
/// as wide as it is tall); the picture does not scale with the text.
abstract final class _Dp {
  static const height = 88.0;
  static const slots = 4;
  static const gap = 4.0;
  static const swatchRadius = 4.0;
  static const barRadius = 2.0;
  static const line = 4.0;
  static const bar = 3.0;
  static const rowSwatch = 12.0;
  static const rowGap = 6.0;
  static const tileSwatch = 0.95;
  static const shortSwatch = 1.9;
  static const nameShare = 0.7;
  static const amountShare = 0.5;
  static const fillShare = 0.6;
}

/// The filament block of four slots in one of the views, drawn from blocks: the
/// colours say what a slot is, the lines stand for text.
class AmsViewPreview extends StatelessWidget {
  const AmsViewPreview({super.key, required this.view});

  final AmsView view;

  @override
  Widget build(BuildContext context) {
    final t = DashTokens.of(context);
    final colours = [
      t.textSecondary,
      t.accentGreen,
      t.accentOrangeInk,
      t.dangerInk,
    ];
    Widget line(double share, Color colour, {double height = _Dp.line}) =>
        FractionallySizedBox(
          widthFactor: share,
          child: SizedBox(
            height: height,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: colour,
                borderRadius: BorderRadius.circular(_Dp.barRadius),
              ),
            ),
          ),
        );
    Widget swatch(Color colour) => DecoratedBox(
      decoration: BoxDecoration(
        color: colour,
        borderRadius: BorderRadius.circular(_Dp.swatchRadius),
      ),
    );

    final Widget body;
    if (view == AmsView.list) {
      body = Column(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          for (final c in colours)
            Row(
              children: [
                SizedBox.square(dimension: _Dp.rowSwatch, child: swatch(c)),
                const SizedBox(width: _Dp.rowGap),
                Expanded(child: line(1, t.textTertiary)),
                const SizedBox(width: _Dp.rowGap),
                SizedBox(width: _Dp.rowSwatch, child: line(1, t.textSecondary)),
              ],
            ),
        ],
      );
    } else {
      final short = view == AmsView.short;
      body = Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          for (var i = 0; i < _Dp.slots; i++) ...[
            if (i > 0) const SizedBox(width: _Dp.gap),
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  AspectRatio(
                    aspectRatio: short ? _Dp.shortSwatch : _Dp.tileSwatch,
                    child: swatch(colours[i]),
                  ),
                  const SizedBox(height: _Dp.gap),
                  if (!short) ...[
                    line(_Dp.nameShare, t.textTertiary),
                    const SizedBox(height: _Dp.gap),
                  ],
                  line(_Dp.amountShare, t.textSecondary),
                  const SizedBox(height: _Dp.gap),
                  Stack(
                    children: [
                      line(1, t.subCardBorder, height: _Dp.bar),
                      line(_Dp.fillShare, t.textSecondary, height: _Dp.bar),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ],
      );
    }
    return ExcludeSemantics(
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: t.groupCard,
          borderRadius: BorderRadius.circular(DashRadius.sm),
          border: Border.all(color: t.groupCardBorder),
        ),
        child: SizedBox(
          height: _Dp.height,
          child: Padding(
            padding: const EdgeInsets.all(DashSpace.sm),
            child: body,
          ),
        ),
      ),
    );
  }
}
