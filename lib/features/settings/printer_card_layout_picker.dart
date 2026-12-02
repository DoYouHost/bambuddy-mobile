import 'package:app_diagnostics/app_diagnostics.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/settings/printer_card_layout.dart';
import '../../core/theme/dash_theme.dart';
import '../../l10n/app_localizations.dart';
import '../dashboard/card_collapse_providers.dart';

/// The choice of printer card layout: two tiles, each a picture of the Printers
/// screen as that layout draws it, so the choice is made by looking.
class PrinterCardLayoutPicker extends ConsumerWidget {
  const PrinterCardLayoutPicker({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final t = DashTokens.of(context);
    final chosen = ref.watch(printerCardLayoutProvider);
    final notifier = ref.read(printerCardLayoutProvider.notifier);

    Widget tile(PrinterCardLayout layout) => _LayoutTile(
      layout: layout,
      title: switch (layout) {
        PrinterCardLayout.standard => l10n.printerCardLayoutStandard,
        PrinterCardLayout.dense => l10n.printerCardLayoutDense,
      },
      description: switch (layout) {
        PrinterCardLayout.standard => l10n.printerCardLayoutStandardDesc,
        PrinterCardLayout.dense => l10n.printerCardLayoutDenseDesc,
      },
      selected: chosen == layout,
      onTap: () => notifier.set(layout),
    );

    return Padding(
      padding: const EdgeInsets.all(DashSpace.sm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(l10n.printerCardLayoutTitle, style: t.titleSm),
          const SizedBox(height: DashSpace.xs),
          Text(
            l10n.printerCardLayoutPreview,
            style: t.bodyPlain.copyWith(color: t.textSecondary),
          ),
          const SizedBox(height: DashSpace.md),
          // Side by side while the descriptions fit under their pictures; at a
          // large text size they would be a column of a word a line, so the
          // tiles stack.
          if (dashLargeText(context))
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                tile(PrinterCardLayout.standard),
                const SizedBox(height: DashSpace.md),
                tile(PrinterCardLayout.dense),
              ],
            )
          else
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(child: tile(PrinterCardLayout.standard)),
                  const SizedBox(width: DashSpace.md),
                  Expanded(child: tile(PrinterCardLayout.dense)),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _LayoutTile extends StatelessWidget {
  const _LayoutTile({
    required this.layout,
    required this.title,
    required this.description,
    required this.selected,
    required this.onTap,
  });

  final PrinterCardLayout layout;
  final String title;
  final String description;
  final bool selected;
  final VoidCallback onTap;

  /// The tile's picture, as wide as the room and no wider: at a large text size
  /// the tile spans the settings column, and a phone that wide is a poster.
  static const _maxPicture = DashSize.d160;

  @override
  Widget build(BuildContext context) {
    final t = DashTokens.of(context);
    final radius = BorderRadius.circular(DashRadius.lg);
    final id = switch (layout) {
      PrinterCardLayout.standard => 'app_settings.printer_card_layout.standard',
      PrinterCardLayout.dense => 'app_settings.printer_card_layout.dense',
    };
    return logTag(
      id,
      Semantics(
        button: true,
        selected: selected,
        inMutuallyExclusiveGroup: true,
        label: title,
        hint: description,
        excludeSemantics: true,
        onTap: onTap,
        child: Material(
          color: selected
              ? t.accent.withValues(alpha: DashAlpha.faint)
              : t.subCard,
          shape: RoundedRectangleBorder(
            borderRadius: radius,
            side: BorderSide(
              color: selected ? t.accent : t.subCardBorder,
              width: selected ? DashStroke.regular : DashStroke.hairline,
            ),
          ),
          child: InkWell(
            borderRadius: radius,
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.all(DashSpace.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: _maxPicture),
                    child: PrinterCardLayoutPreview(layout: layout),
                  ),
                  const SizedBox(height: DashSpace.md),
                  Row(
                    children: [
                      Expanded(child: Text(title, style: t.titleSm)),
                      if (selected)
                        Icon(
                          Icons.check_circle,
                          size: DashIcon.md,
                          color: t.accentInk,
                        ),
                    ],
                  ),
                  const SizedBox(height: DashSpace.xs),
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: Text(
                      description,
                      style: t.bodyPlain.copyWith(color: t.textSecondary),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The Printers screen with one printer and an AMS, drawn to scale as blocks: a
/// 411 dp phone shrunk to the room, the card's parts at the heights they have in
/// the app. Not the card itself: its figures and names would say nothing at this
/// size, and a real card would need a server to draw. What the picture does say is
/// what fits — the standard card runs under the tab bar with its filament behind
/// "Details", the dense card ends with room to spare.
class PrinterCardLayoutPreview extends StatelessWidget {
  const PrinterCardLayoutPreview({super.key, required this.layout});

  final PrinterCardLayout layout;

  /// The design the blocks are measured in: a 411 x 880 dp phone.
  static const phone = Size(411, 880);

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: AspectRatio(
      aspectRatio: phone.width / phone.height,
      child: LayoutBuilder(
        builder: (context, box) => _Screen(
          layout: layout,
          k: box.maxWidth / phone.width,
          tokens: DashTokens.of(context),
        ),
      ),
    ),
  );
}

/// One block of the picture in dp: the width (null fills the room), the height
/// and the corner radius.
class _Block {
  const _Block(this.width, this.height, this.radius);

  final double? width;
  final double height;
  final double radius;
}

/// The card's parts as measured in the app for an X2D with one AMS and two
/// external spools at 100 % text. The picture is drawn from this table and from
/// nothing else, so a size that changes in the app changes here in one place.
abstract final class _Dp {
  static const statusBar = 28.0;
  static const tabBar = 72.0;
  static const gutter = 16.0;
  static const gap = 12.0;
  static const tileGap = 8.0;
  static const slotGap = 4.0;
  static const glyph = 36.0;
  static const header = 48.0;
  static const slotRadius = 12.0;
  static const glyphRadius = 10.0;
  static const cardRadius = DashRadius.xl * 2;

  static const topBar = _Block(null, 100, 22);
  static const name = _Block(110, 14, 7);
  static const chip = _Block(64, 22, 11);
  static const small = _Block(36, 36, 10);
  static const firmwareRow = 48.0;
  static const firmware = _Block(90, 14, 7);
  static const headerAction = _Block(40, 40, 12);
  static const tempTile = _Block(null, 88, 16);
  static const tempTileDense = _Block(null, 64, 16);
  static const light = _Block(null, 70, 24);
  static const detailsToggle = _Block(null, 60, 16);
  static const movement = _Block(null, 60, 16);
  static const fans = _Block(null, 81, 16);
  static const filamentTitle = _Block(120, 24, 8);
  static const info = _Block(null, 45, 8);
  static const firmwareLine = _Block(130, 16, 8);
  static const tool = _Block(48, 48, 14);
  static const footer = _Block(150, 16, 8);
  static const slot = 113.0;
  static const slotDense = 93.0;
  static const unitHeader = _Block(null, 48, 12);

  /// The colour of a tile is most of it, with the name under; this share.
  static const swatchShare = 0.6;
  static const swatchRadius = 8.0;
  static const swatchInset = 4.0;
  static const groupPadding = 12.0;
}

class _Screen extends StatelessWidget {
  const _Screen({required this.layout, required this.k, required this.tokens});

  final PrinterCardLayout layout;

  /// Preview pixels per dp.
  final double k;
  final DashTokens tokens;

  @override
  Widget build(BuildContext context) {
    final t = tokens;
    final dense = layout == PrinterCardLayout.dense;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: Theme.of(context).scaffoldBackgroundColor,
        borderRadius: BorderRadius.circular(_Dp.cardRadius * k),
        border: Border.all(color: t.subCardBorder),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(_Dp.cardRadius * k),
        child: Stack(
          children: [
            Column(
              children: [
                SizedBox(height: _Dp.statusBar * k),
                _bar(_Dp.topBar, inset: _Dp.gutter),
                Expanded(
                  // The list scrolls in the app; here it only has to be cut at
                  // the tab bar, which is what "scroll for more" looks like.
                  child: SingleChildScrollView(
                    physics: const NeverScrollableScrollPhysics(),
                    child: Padding(
                      padding: EdgeInsets.fromLTRB(
                        _Dp.gutter * k,
                        _Dp.gap * k,
                        _Dp.gutter * k,
                        0,
                      ),
                      child: dense ? _denseCard() : _standardCard(),
                    ),
                  ),
                ),
                SizedBox(height: _Dp.tabBar * k),
              ],
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              height: _Dp.tabBar * k,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: t.navBar,
                  border: Border(top: BorderSide(color: t.subCardBorder)),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _bar(_Block b, {double inset = 0, Color? color}) => Container(
    width: b.width == null ? null : b.width! * k,
    height: b.height * k,
    margin: EdgeInsets.symmetric(horizontal: inset * k),
    decoration: BoxDecoration(
      color: color ?? tokens.subCard,
      borderRadius: BorderRadius.circular(b.radius * k),
      border: Border.all(color: tokens.subCardBorder),
    ),
  );

  Widget _gap([double dp = _Dp.gap]) => SizedBox(height: dp * k);

  Widget _card(List<Widget> children) => Container(
    padding: EdgeInsets.all(_Dp.gutter * k),
    decoration: BoxDecoration(
      gradient: tokens.cardGradient,
      borderRadius: BorderRadius.circular(_Dp.cardRadius * k),
      border: Border.all(color: tokens.cardBorder),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: children,
    ),
  );

  Widget _glyph() => Container(
    width: _Dp.glyph * k,
    height: _Dp.glyph * k,
    decoration: BoxDecoration(
      color: tokens.accentGreen.withValues(alpha: DashAlpha.wash),
      borderRadius: BorderRadius.circular(_Dp.glyphRadius * k),
    ),
  );

  Widget _header({required bool chip}) => SizedBox(
    height: _Dp.header * k,
    child: Row(
      children: [
        _glyph(),
        SizedBox(width: _Dp.tileGap * k),
        _bar(_Dp.name),
        const Spacer(),
        if (chip) ...[_bar(_Dp.chip), SizedBox(width: _Dp.tileGap * k)],
        _bar(_Dp.small),
      ],
    ),
  );

  Widget _tiles(int count, _Block b) => Row(
    children: [
      for (var i = 0; i < count; i++) ...[
        if (i > 0) SizedBox(width: _Dp.tileGap * k),
        Expanded(child: _bar(b)),
      ],
    ],
  );

  Widget _grid2x2() => Column(
    children: [
      _tiles(2, _Dp.tempTile),
      SizedBox(height: _Dp.tileGap * k),
      _tiles(2, _Dp.tempTile),
    ],
  );

  Widget _slots(double dp) => Row(
    children: [
      for (var i = 0; i < _swatches.length; i++) ...[
        if (i > 0) SizedBox(width: _Dp.slotGap * k),
        Expanded(
          child: Container(
            height: dp * k,
            padding: EdgeInsets.all(_Dp.swatchInset * k),
            decoration: BoxDecoration(
              color: tokens.subCard,
              borderRadius: BorderRadius.circular(_Dp.slotRadius * k),
              border: Border.all(color: tokens.subCardBorder),
            ),
            child: Column(
              children: [
                Container(
                  height: dp * _Dp.swatchShare * k,
                  decoration: BoxDecoration(
                    color: _swatches[i],
                    borderRadius: BorderRadius.circular(_Dp.swatchRadius * k),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    ],
  );

  /// The colours of the loaded spools: four AMS slots and two external ones.
  List<Color> get _swatches => [
    tokens.danger,
    tokens.accentBlue,
    tokens.textPrimary,
    tokens.textTertiary,
    tokens.accentOrange,
    tokens.accentGreen,
  ];

  Widget _group(List<Widget> children, {double padding = _Dp.gutter}) =>
      Container(
        padding: EdgeInsets.all(padding * k),
        decoration: BoxDecoration(
          color: tokens.groupCard,
          borderRadius: BorderRadius.circular(_Dp.cardRadius * k),
          border: Border.all(color: tokens.groupCardBorder),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: children,
        ),
      );

  /// The standard card with its Details open, so that what it hides is drawn.
  Widget _standardCard() => _card([
    _header(chip: true),
    SizedBox(
      height: _Dp.firmwareRow * k,
      child: Row(
        children: [
          _bar(_Dp.firmware),
          const Spacer(),
          for (var i = 0; i < 3; i++) ...[
            if (i > 0) SizedBox(width: _Dp.tileGap * k),
            _bar(_Dp.headerAction),
          ],
        ],
      ),
    ),
    _gap(),
    _grid2x2(),
    _gap(),
    _bar(_Dp.light),
    _gap(),
    _bar(_Dp.detailsToggle),
    _gap(),
    _bar(_Dp.movement),
    _gap(),
    _tiles(3, _Dp.fans),
    _gap(),
    _group([_bar(_Dp.filamentTitle), _gap(_Dp.tileGap), _slots(_Dp.slot)]),
    _bar(_Dp.info, color: Colors.transparent),
    _gap(_Dp.gutter * 2),
  ]);

  /// The dense card: the printer glyph carries the state, so the header has no
  /// chip; the tools are one row; the filament is always open.
  Widget _denseCard() => _card([
    _header(chip: false),
    _bar(_Dp.firmwareLine, color: Colors.transparent),
    _gap(),
    _tiles(4, _Dp.tempTileDense),
    _gap(),
    Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [for (var i = 0; i < 6; i++) _bar(_Dp.tool)],
    ),
    _gap(),
    // No heading: the unit header says what the block is.
    _group([
      _bar(_Dp.unitHeader),
      _gap(_Dp.tileGap),
      _slots(_Dp.slotDense),
    ], padding: _Dp.groupPadding),
    _gap(),
    _bar(_Dp.footer),
  ]);
}
