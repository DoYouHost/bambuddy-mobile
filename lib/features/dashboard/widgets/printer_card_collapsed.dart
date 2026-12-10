part of 'printer_card.dart';

/// The card reduced to one row: name, print progress, status, and the button
/// that brings the rest back.
///
/// What the full card would show in a panel of its own — an active fault, a
/// plate waiting to be cleared — takes the place of the printer glyph instead,
/// in that panel's colour. It costs the name no width, which on a 360 dp screen
/// it has little of beside the chip.
///
/// The first line is the full card's own [_HeaderLine], so toggling moves
/// nothing on it; the progress bar hangs under the name instead. A fault wins when both apply; the plate
/// prompt is still there once the card is expanded.
class _CollapsedCard extends ConsumerWidget {
  const _CollapsedCard({
    required this.name,
    required this.status,
    required this.printer,
    required this.offline,
    required this.onExpand,
  });

  final String name;
  final PrinterStatus? status;

  /// Whose card this is: its plate-clear policy (#2860) and its plate changer
  /// (#3575) both change what the first line shows.
  final Printer printer;

  /// The debounced reading the full card collapses on (`PrinterCard._offline`),
  /// so both looks agree on when a printer counts as gone.
  final bool offline;

  final VoidCallback? onExpand;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = DashTokens.of(context);
    final l10n = AppLocalizations.of(context);
    final status = this.status;
    final connected = status?.connected ?? false;
    final printing = !offline && (status?.isPrinting ?? false);
    final preheat = offline ? null : status?.shownPreheat;
    final progress = status?.progress;
    final showPercent =
        printing && progress != null && status!.preparingStage == null;

    return _CardShell(
      tokens: t,
      child: _HeaderLine(
        leading: _leadIcon(context, ref, t, l10n),
        // The slot is the changer's even while a fault or a waiting plate holds
        // the glyph, so the name does not move when one comes and goes.
        leadingWidth: _PlateChangerGlyph.leadingWidth(printer),
        leadingGap: _PlateChangerGlyph.leadingGap(printer),
        name: name,
        afterName: showPercent ? '${status.progressPercent}%' : null,
        belowName: printing
            ? Padding(
                padding: const EdgeInsets.only(top: DashSpace.xs),
                child: _PrintProgressBar(
                  status: status!,
                  height: DashStroke.regular,
                ),
              )
            : preheat != null
            ? Padding(
                padding: const EdgeInsets.only(top: DashSpace.xs),
                child: PreheatClock(
                  preheat: preheat,
                  builder: (context, now) => PreheatBar(
                    preheat: preheat,
                    temperatures: status!.temperatures,
                    height: DashStroke.regular,
                    now: now,
                  ),
                ),
              )
            : null,
        status: _StateChip(
          label: offline ? l10n.statusOffline : _stateChipLabel(l10n, status),
          offline: offline || !connected,
          heating: preheat != null,
        ),
        toggle: onExpand == null
            ? null
            : _CollapseToggleButton(collapsed: true, onPressed: onExpand!),
      ),
    );
  }

  Widget _leadIcon(
    BuildContext context,
    WidgetRef ref,
    DashTokens t,
    AppLocalizations l10n,
  ) {
    final status = this.status;
    // The offline card shows no fault panel either: the last frame's errors
    // are as stale as its temperatures.
    final hmsErrors = offline
        ? const <HmsError>[]
        : displayableHmsErrors(status, describe: HmsCatalog.instance.describe);
    if (hmsErrors.isNotEmpty) {
      return Tooltip(
        message: l10n.hmsErrorsCount(hmsErrors.length),
        child: _IconSquare(
          tokens: t,
          icon: Icons.warning_amber_rounded,
          tint: Theme.of(context).colorScheme.error,
        ),
      );
    }
    if (plateClearOffer(
          ref,
          status,
          printerOverride: printer.requirePlateClear,
        ) !=
        ControlOffer.hidden) {
      return Tooltip(
        message: l10n.plateClearBadge,
        child: _IconSquare(
          tokens: t,
          icon: Icons.layers_clear_outlined,
          tint: t.accentBlue,
        ),
      );
    }
    // A fault and a plate waiting each take the glyph for something that needs
    // doing now; the plate changer's count is on the glyph in every other case
    // and on the expanded card in these.
    return _PlateChangerGlyph(
      printer: printer,
      child: _IconSquare(
        tokens: t,
        offline: offline || !(status?.connected ?? false),
      ),
    );
  }
}

/// The chevron in the card's top-right corner. It sits in the same place in
/// both looks, so the button that expanded a card is under the finger to
/// collapse it again.
class _CollapseToggleButton extends StatelessWidget {
  const _CollapseToggleButton({
    required this.collapsed,
    required this.onPressed,
  });

  final bool collapsed;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return _HeaderIconButton(
      id: collapsed ? 'printer.expand' : 'printer.collapse',
      icon: collapsed ? Icons.expand_more : Icons.expand_less,
      tooltip: collapsed ? l10n.printerCardExpand : l10n.printerCardCollapse,
      onPressed: onPressed,
    );
  }
}
