part of 'printer_card.dart';

/// What one filament slot needs, whether it is drawn as a detailed row or a
/// compact tile, and whether it is an AMS slot or an external spool.
class _TileSpec {
  const _TileSpec({
    required this.tray,
    required this.active,
    required this.fill,
    required this.spool,
    required this.preset,
    required this.badge,
    required this.slot,
    this.dryerInk,
    this.filamentName,
  });

  final AmsTray tray;
  final bool active;
  final TrayFill fill;
  final Spool? spool;
  final SlotPreset? preset;
  final String? badge;
  final _SlotRef? slot;
  final Color? dryerInk;

  /// Names the detailed row only: the compact tile keeps the older chain.
  final String? filamentName;

  Widget row({required bool last}) => _FilamentRow(
    tray: tray,
    active: active,
    fill: fill,
    spool: spool,
    preset: preset,
    last: last,
    badge: badge,
    dryerInk: dryerInk,
    slot: slot,
    filamentName: filamentName,
  );

  Widget tile(double width, {required bool last, bool short = false}) =>
      _CompactSlotTile(
        width: width,
        last: last,
        short: short,
        tray: tray,
        active: active,
        fill: fill,
        spool: spool,
        preset: preset,
        badge: badge,
        dryerInk: dryerInk,
        slot: slot,
      );
}

/// The compact tiles of one AMS unit, and the external spools when this is the
/// printer's last unit. [compactBlockLayout] decides the rows; a block whose
/// external group does not fit beside the AMS tiles gets the same heading the
/// detailed list uses.
class _CompactTiles extends StatelessWidget {
  const _CompactTiles({
    required this.ams,
    required this.external,
    this.short = false,
    this.rack = false,
  });

  /// A rack printer's inputs sit under "External inputs", not "External spool".
  final bool rack;

  /// [AmsView.short]: shorter tiles, with no colour name under the swatch.
  final bool short;

  final List<_TileSpec> ams;
  final List<_TileSpec> external;

  @override
  Widget build(BuildContext context) {
    // The text scale as the body font sees it, so a nonlinear scaler counts
    // for the size the tiles actually use.
    final scale =
        MediaQuery.textScalerOf(context).scale(DashFontSize.body) /
        DashFontSize.body;
    return LayoutBuilder(
      builder: (context, constraints) {
        final layout = compactBlockLayout(
          width: constraints.maxWidth,
          textScale: scale,
          amsCount: ams.length,
          externalCount: external.length,
        );
        final tiles = [...ams, ...external];
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (var r = 0; r < layout.rows.length; r++) ...[
              if (r == layout.externalFromRow) ...[
                if (r > 0) const SizedBox(height: DashSpace.md),
                _ExternalTitle(rack: rack),
                const SizedBox(height: DashSpace.sm),
              ] else if (r > 0)
                const SizedBox(height: DashSpace.sm),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (
                    var i = layout.rows[r].start;
                    i < layout.rows[r].end;
                    i++
                  )
                    tiles[i].tile(
                      layout.rows[r].slot,
                      last: i == layout.rows[r].end - 1,
                      short: short,
                    ),
                ],
              ),
            ],
          ],
        );
      },
    );
  }
}

/// The tiles' way to the detailed list: an icon at the end of the first unit's
/// header, with no outline or fill, a 48 dp target.
class _QuickLookButton extends StatelessWidget {
  const _QuickLookButton({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final t = DashTokens.of(context);
    return logTag(
      'printer.ams_quick_look',
      IconButton(
        tooltip: AppLocalizations.of(context).amsQuickLook,
        onPressed: onPressed,
        icon: Icon(Icons.view_list, size: DashIcon.md),
        style: IconButton.styleFrom(
          foregroundColor: t.textSecondary,
          minimumSize: const Size.square(kMinInteractiveDimension),
          padding: EdgeInsets.zero,
        ),
      ),
    );
  }
}

/// The detailed list of one printer's filament in a popup nearly the size of the
/// screen, for a look at what the tiles abbreviate. Closes by its X, by Back and
/// by a tap on the scrim. The rows are the card's own, so a tap on a slot opens
/// its sheet over the popup.
Future<void> showFilamentQuickLook(
  BuildContext context, {
  required PrinterStatus status,
  String? printerName,
  String? serial,
  int? nozzleCount,
}) => showDialog<void>(
  context: context,
  builder: (_) => _FilamentQuickLook(
    status: status,
    printerName: printerName,
    serial: serial,
    nozzleCount: nozzleCount,
  ),
);

class _FilamentQuickLook extends ConsumerWidget {
  const _FilamentQuickLook({
    required this.status,
    this.printerName,
    this.serial,
    this.nozzleCount,
  });

  /// The status the popup was opened with, for the moment the live map has no
  /// entry for this printer.
  final PrinterStatus status;
  final String? printerName;
  final String? serial;
  final int? nozzleCount;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = DashTokens.of(context);
    final l10n = AppLocalizations.of(context);
    // Live: the slots change while a print runs, and a popup that kept the status
    // it was opened with would show the old percent for as long as it was open.
    final live = ref.watch(printerStatusesProvider.select((s) => s[status.id]));
    final current = live ?? status;
    return logTag(
      'sheet.ams_quick_look',
      Dialog(
        insetPadding: const EdgeInsets.all(DashSpace.md),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(DashRadius.xl),
        ),
        clipBehavior: Clip.antiAlias,
        child: SizedBox.expand(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // The title and the X in one row, so the list always starts below
              // the 48 dp button and the row mirrors as it should.
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsetsDirectional.only(
                        start: DashSpace.lg,
                        top: DashSpace.lg,
                        bottom: DashSpace.sm,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (printerName != null)
                            Text(
                              printerName!,
                              style: t.titleLg,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          Text(
                            l10n.amsSlotFilament,
                            style: t.bodyPlain.copyWith(color: t.textSecondary),
                          ),
                        ],
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(DashSpace.xs),
                    child: logTag(
                      'ams_quick_look.close',
                      IconButton(
                        tooltip: MaterialLocalizations.of(
                          context,
                        ).closeButtonTooltip,
                        onPressed: () => Navigator.of(context).pop(),
                        icon: const Icon(Icons.close),
                        style: IconButton.styleFrom(
                          foregroundColor: t.textPrimary,
                          minimumSize: const Size.square(
                            kMinInteractiveDimension,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(
                    DashSpace.lg,
                    0,
                    DashSpace.lg,
                    DashSpace.lg,
                  ),
                  // A printer that went away has no slots to list, as its fans
                  // have no speeds.
                  child: current.connected == false
                      ? Text(
                          l10n.statusOffline,
                          style: t.bodyPlain.copyWith(color: t.textSecondary),
                        )
                      : _DetailsPanel(
                          status: current,
                          serial: serial,
                          nozzleCount: nozzleCount,
                          quickLook: true,
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
