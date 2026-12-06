part of 'printer_card.dart';

/// The ink and fill of a plate changer's state: green with plenty of plates,
/// amber at the last one, red when empty (#3575). Where the badge and the
/// banner both take their colour, so the two never disagree.
///
/// The ink is whichever of the two grounds reads better on the fill, not a
/// token per colour: amber is light in both themes and the theme's `onDanger`
/// is white in the light one, which measured 2.15:1 on it.
({Color fill, Color ink}) _plateChangerTone(DashTokens t, int left) {
  final fill = switch (left) {
    0 => t.danger,
    1 => t.warning,
    _ => t.accentGreen,
  };
  return (fill: fill, ink: _readableOn(fill));
}

Color _readableOn(Color fill) {
  const dark = Color(0xFF10130E);
  const light = Color(0xFFFFFFFF);
  double ratio(Color a, Color b) {
    final hi = max(a.computeLuminance(), b.computeLuminance());
    final lo = min(a.computeLuminance(), b.computeLuminance());
    return (hi + 0.05) / (lo + 0.05);
  }

  return ratio(fill, dark) >= ratio(fill, light) ? dark : light;
}

/// A printer's glyph as the home of its plate changer: the count on its corner
/// and a tap that refills. It adds no row and no height; where it costs anything
/// is the width of the first line, because a button needs a 48 dp target and the
/// glyph is 36. The slot is 48 wide with the glyph at its start, so the glyph
/// keeps its column on every card, and the name starts [_gapAfter] after it (3 dp
/// further than on a card without a changer; the header is told through
/// [leadingWidth] and [leadingGap]). A printer with no changer to show gets
/// [child] back untouched.
class _PlateChangerGlyph extends ConsumerWidget {
  const _PlateChangerGlyph({required this.printer, required this.child});

  final Printer printer;
  final Widget child;

  /// The slot's width on the header, null when the glyph is not a button.
  static double? leadingWidth(Printer printer) =>
      plateChangerShown(printer) ? kMinInteractiveDimension : null;

  /// What is left of the usual gap once the wider slot has taken its share.
  static double leadingGap(Printer printer) =>
      plateChangerShown(printer) ? _gapAfter : _HeaderLine._leadingGap;

  static const _gapAfter = 0.0;

  /// How far the badge stands off the glyph's corner.
  static const _badgeOverhang = 7.0;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!plateChangerShown(printer)) return child;
    final left = printer.platesLeft!;
    final capacity = printer.plateCapacity!;
    final t = DashTokens.of(context);
    final l10n = AppLocalizations.of(context);
    final tone = _plateChangerTone(t, left);
    final label = l10n.plateChangerLabel(left, capacity);
    // The count is for everyone; refilling takes `printers:clear_plate`, as in
    // the web, so without it the glyph is a picture with a name and no action.
    final may = ref.watch(permissionProvider(Permissions.printersClearPlate));
    void refill() => refillPlateChanger(
      context,
      ref,
      printer,
      action: 'printer.plate_changer',
    );
    // A button with a name and a tap action of its own. What is inside it stays
    // in the semantics tree (the dense card's glyph speaks the printer state there,
    // and has no pill to say it elsewhere); only the digit is left out, since
    // the label already holds the count.
    return Semantics(
      button: may,
      label: label,
      onTap: may ? refill : null,
      child: Tooltip(
        message: label,
        excludeFromSemantics: true,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          excludeFromSemantics: true,
          onTap: may ? refill : null,
          child: SizedBox(
            width: kMinInteractiveDimension,
            height: kMinInteractiveDimension,
            child: Align(
              alignment: AlignmentDirectional.centerStart,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  child,
                  PositionedDirectional(
                    top: -_badgeOverhang,
                    end: -_badgeOverhang,
                    child: ExcludeSemantics(
                      child: Container(
                        constraints: const BoxConstraints(
                          minWidth: DashSize.d20,
                          minHeight: DashSize.d20,
                        ),
                        padding: const EdgeInsets.symmetric(
                          horizontal: DashSpace.xs,
                        ),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: tone.fill,
                          borderRadius: BorderRadius.circular(DashRadius.lg),
                          // Cuts the badge out of the glyph under it.
                          border: Border.all(
                            color: Theme.of(context).scaffoldBackgroundColor,
                            width: DashStroke.regular,
                          ),
                        ),
                        child: Text(
                          '$left',
                          style: t.micro.copyWith(
                            color: tone.ink,
                            height: DashLeading.snug,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    ).tagged('printer.plate_changer');
  }
}

/// One row when a plate changer is on its last plate, and when it is empty: the
/// queue is about to stop or already has, which is the only time a card earns the
/// height. Shaped like the plate-clear banner (icon, one line of copy, a
/// one-word button), and the button drops under the copy when they do not fit
/// side by side, so the copy never wraps to make room.
class _PlateChangerBanner extends ConsumerWidget {
  const _PlateChangerBanner({required this.printer});

  final Printer printer;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final left = printer.platesLeft;
    if (left == null || left > 1 || !plateChangerShown(printer)) {
      return const SizedBox.shrink();
    }
    final capacity = printer.plateCapacity!;
    final t = DashTokens.of(context);
    final l10n = AppLocalizations.of(context);
    final tone = _plateChangerTone(t, left);
    final accent = left == 0 ? t.dangerInk : t.warningInk;
    final copy = left == 0
        ? l10n.plateChangerEmpty(left, capacity)
        : l10n.plateChangerLast(left, capacity);
    final label = l10n.plateRefillAction;
    final copyStyle = t.bodyPlain.copyWith(color: t.textPrimary);

    final button = FilledButton(
      onPressed: ref.watch(permissionProvider(Permissions.printersClearPlate))
          ? () => refillPlateChanger(
              context,
              ref,
              printer,
              action: 'printer.plate_changer_refill',
            )
          : null,
      style: FilledButton.styleFrom(
        backgroundColor: tone.fill,
        foregroundColor: tone.ink,
      ),
      child: Text(label),
    ).tagged('printer.plate_changer_refill');

    return Padding(
      padding: const EdgeInsets.only(top: DashSpace.md),
      child: Container(
        padding: const EdgeInsets.fromLTRB(
          DashSpace.lg,
          DashSpace.md,
          DashSpace.md,
          DashSpace.md,
        ),
        decoration: BoxDecoration(
          color: accent.withValues(alpha: DashAlpha.faint),
          borderRadius: BorderRadius.circular(DashRadius.lg),
          border: Border.all(
            color: accent.withValues(alpha: DashAlpha.outline),
          ),
        ),
        child: LayoutBuilder(
          builder: (context, constraints) {
            // Measured with the style the button renders with (the theme's
            // padding and text), plus slack: collapsing early looks fine, a
            // wrapped label does not (docs/conventions.md, "Layout and widgets").
            final buttonStyle = FilledButtonTheme.of(context).style;
            final padding =
                buttonStyle?.padding?.resolve(const {}) ??
                const EdgeInsets.symmetric(horizontal: DashSpace.lg);
            final labelStyle =
                buttonStyle?.textStyle?.resolve(const {}) ?? t.bodyBold;
            final scaler = MediaQuery.textScalerOf(context);
            final needed =
                scaler.scale(DashIcon.md) +
                DashSpace.sm +
                textWidth(context, copy, copyStyle) +
                DashSpace.sm +
                padding.horizontal +
                textWidth(context, label, labelStyle) +
                DashSpace.sm;
            final oneLine = needed <= constraints.maxWidth;
            final head = Row(
              children: [
                Icon(Icons.layers_outlined, size: DashIcon.md, color: accent),
                const SizedBox(width: DashSpace.sm),
                Expanded(child: Text(copy, style: copyStyle)),
                if (oneLine) ...[const SizedBox(width: DashSpace.sm), button],
              ],
            );
            if (oneLine) return head;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                head,
                const SizedBox(height: DashSpace.sm),
                button,
              ],
            );
          },
        ),
      ),
    );
  }
}
