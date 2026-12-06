part of 'printer_card.dart';

/// The ink and fill of a plate changer's state: green with plates to spare,
/// amber at the last one, red when empty (#3575). Where the badge and the
/// banner both take their colour, so the two never disagree.
({Color fill, Color ink}) _plateChangerTone(DashTokens t, int left) =>
    switch (left) {
      0 => (fill: t.danger, ink: t.onDanger),
      1 => (fill: t.warning, ink: t.onDanger),
      _ => (fill: t.accentGreen, ink: t.onAccent),
    };

/// A printer's glyph as the home of its plate changer: the count on its corner
/// and a tap that refills. It adds no row and no width, which is why the count
/// lives here and not on a line of its own. A printer with no changer to show
/// gets [child] back untouched.
///
/// The tap target is the 48 dp Material pads a 36 dp button to, so the glyph
/// keeps its place on the card's first line.
class _PlateChangerGlyph extends ConsumerWidget {
  const _PlateChangerGlyph({required this.printer, required this.child});

  final Printer printer;
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!plateChangerShown(printer)) return child;
    final left = printer.platesLeft!;
    final capacity = printer.plateCapacity!;
    final t = DashTokens.of(context);
    final l10n = AppLocalizations.of(context);
    final tone = _plateChangerTone(t, left);
    // Refilling needs the same permission as clearing the plate, which this
    // app asks of the control permission; a refused key still sees the count.
    final refused = ref.watch(
      controlRefusedProvider(ControlPermission.control),
    );
    return IconButton(
      tooltip: l10n.plateChangerLabel(left, capacity),
      onPressed: refused
          ? null
          : () => refillPlateChanger(context, ref, printer),
      style: IconButton.styleFrom(
        tapTargetSize: MaterialTapTargetSize.padded,
        fixedSize: const Size.square(_HeaderLine.glyphSquare),
        minimumSize: const Size.square(_HeaderLine.glyphSquare),
        padding: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(DashRadius.md),
        ),
      ),
      icon: Stack(
        clipBehavior: Clip.none,
        children: [
          child,
          PositionedDirectional(
            top: -_badgeOverhang,
            end: -_badgeOverhang,
            child: IgnorePointer(
              child: Container(
                constraints: const BoxConstraints(
                  minWidth: DashSize.d20,
                  minHeight: DashSize.d20,
                ),
                padding: const EdgeInsets.symmetric(horizontal: DashSpace.xs),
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
                  style: t.micro.copyWith(color: tone.ink, height: 1.2),
                ),
              ),
            ),
          ),
        ],
      ),
    ).tagged('printer.plate_changer');
  }

  /// How far the badge stands off the glyph's corner.
  static const _badgeOverhang = 7.0;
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
    final refused = ref.watch(
      controlRefusedProvider(ControlPermission.control),
    );
    final label = l10n.plateRefillAction;
    final copyStyle = t.bodyPlain.copyWith(color: t.textPrimary);

    final button = FilledButton(
      onPressed: refused
          ? null
          : () => refillPlateChanger(context, ref, printer),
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
