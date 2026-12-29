part of 'printer_card.dart';

/// Connectivity row (design "network & door"): a hairline top border with Wi-Fi
/// signal on the left and door state on the right, in mono type. Auto-hides when
/// the server provides neither reading.
/// The readings of the connectivity row: Wi-Fi strength and the door. Empty when
/// the printer reports neither.
List<Widget> _infoFigures(
  BuildContext context,
  PrinterStatus status, {
  required bool doorSensor,
}) {
  final t = DashTokens.of(context);
  final l10n = AppLocalizations.of(context);
  final dbm = status.wifiSignal;
  final doorOpen = doorSensor ? status.doorOpen : null;

  Widget item(IconData icon, String text, Color color) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Icon(icon, size: DashIcon.sm, color: color),
      const SizedBox(width: DashSpace.sm),
      // At 200 % text on a 360 dp phone one reading alone is wider than the
      // card; it wraps instead of overflowing.
      Flexible(
        child: Text(text, style: t.monoLabel.copyWith(color: color)),
      ),
    ],
  );

  return [
    if (dbm != null)
      item(
        _wifiIcon(dbm),
        '$dbm dBm',
        _wifiColor(t, Theme.of(context).colorScheme, dbm),
      ),
    if (doorOpen != null)
      item(
        doorOpen ? Icons.meeting_room : Icons.meeting_room_outlined,
        (doorOpen ? l10n.doorOpen : l10n.doorClosed).toUpperCase(),
        doorOpen ? t.accentOrangeInk : t.textTertiary,
      ),
  ];
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.status, this.doorSensor = true});

  final PrinterStatus status;
  final bool doorSensor;

  @override
  Widget build(BuildContext context) {
    final t = DashTokens.of(context);
    final dbm = status.wifiSignal;
    final doorOpen = doorSensor ? status.doorOpen : null;
    if (dbm == null && doorOpen == null) return const SizedBox.shrink();
    final figures = _infoFigures(context, status, doorSensor: doorSensor);

    return Container(
      margin: const EdgeInsets.only(top: DashSpace.lg),
      padding: const EdgeInsets.only(top: DashSpace.md),
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: t.hairline)),
      ),
      // A Wrap, not a Row: at 200 % text the two readings no longer fit side by
      // side, and the second goes to its own line instead of overflowing. The door
      // alone stays at the end, where the Row put it.
      child: SizedBox(
        width: double.infinity,
        child: Wrap(
          alignment: dbm == null
              ? WrapAlignment.end
              : WrapAlignment.spaceBetween,
          runSpacing: DashSpace.sm,
          children: figures,
        ),
      ),
    );
  }
}

/// Wi-Fi icon based on signal strength (dBm): closer to 0 is better.
IconData _wifiIcon(int dbm) {
  if (dbm >= -55) return Icons.network_wifi;
  if (dbm >= -65) return Icons.network_wifi_3_bar;
  if (dbm >= -75) return Icons.network_wifi_2_bar;
  return Icons.network_wifi_1_bar;
}

/// Color by quality: good → green accent, fair → orange, weak → error.
Color _wifiColor(DashTokens t, ColorScheme scheme, int dbm) {
  if (dbm >= -60) return t.accentGreenInk;
  if (dbm >= -72) return t.accentOrange;
  return scheme.error;
}

/// Firmware version under printer name (visible without expanding details).
/// When an update is available — accent-colored with target version
/// (`current → latest`); otherwise neutral mono. Auto-hides without data.
class _FirmwareLine extends ConsumerWidget {
  const _FirmwareLine({required this.printerId, this.inline = false});

  final int printerId;

  /// Beside the hours on one line (the dense card): no gap above, which the
  /// standard card's stacked lines keep, or the two texts sit at two heights.
  /// An update is the icon beside the current version there, not the new
  /// version as text: the line is short, and the tooltip and the spoken label
  /// carry the version and the notes.
  final bool inline;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final info = ref.watch(printerFirmwareProvider(printerId));
    if (info == null || !info.hasVersion) return const SizedBox.shrink();

    final t = DashTokens.of(context);
    final l10n = AppLocalizations.of(context);
    final update =
        info.updateAvailable && (info.latestVersion?.isNotEmpty ?? false);
    final color = update ? t.accentGreenInk : t.textTertiary;
    final text = update && !inline
        ? '${info.currentVersion} → ${info.latestVersion}'
        : info.currentVersion!;
    final tooltip = update
        ? l10n.firmwareUpdateAvailable(info.latestVersion!)
        : l10n.firmwareUpToDate;
    final notes = info.releaseNotes?.trim();

    return Padding(
      padding: EdgeInsets.only(top: inline ? 0 : DashSpace.sm),
      child: Tooltip(
        message: update && notes != null && notes.isNotEmpty
            ? '$tooltip\n\n$notes'
            : tooltip,
        child: MergeSemantics(
          child: Semantics(
            // What the icon alone would leave a reader without.
            label: inline && update ? tooltip : null,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (update) ...[
                  Icon(Icons.system_update, size: DashIcon.xs, color: color),
                  const SizedBox(width: DashSpace.xs),
                ],
                Flexible(
                  child: Text(
                    text,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: DashTokens.fontMono,
                      fontSize: DashFontSize.label,
                      // Beside the hours, the version reads like them and the
                      // icon alone is the colour.
                      fontWeight: update && !inline
                          ? DashWeight.bold
                          : DashWeight.semibold,
                      color: inline ? t.textTertiary : color,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Total print time (hours) under printer name — historical, shown even offline.
/// Rendered inline after firmware with a mono middle dot. Auto-hides without data.
class _TotalPrintTimeLine extends ConsumerWidget {
  const _TotalPrintTimeLine({required this.printerId, this.inline = false});

  final int printerId;

  /// Beside the firmware on one line (the dense card): no gap above, and the
  /// firmware's size, so the two read as one line.
  final bool inline;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hours = ref.watch(printerTotalPrintHoursProvider(printerId));
    if (hours == null || hours <= 0) return const SizedBox.shrink();

    final t = DashTokens.of(context);
    final l10n = AppLocalizations.of(context);
    return Padding(
      padding: EdgeInsets.only(top: inline ? 0 : DashSpace.xs),
      child: Text(
        l10n.maintenanceTotalHours(hours.round()),
        overflow: TextOverflow.ellipsis,
        style: inline
            ? TextStyle(
                fontFamily: DashTokens.fontMono,
                fontSize: DashFontSize.label,
                fontWeight: DashWeight.semibold,
                color: t.textTertiary,
              )
            : t.monoLabel,
      ),
    );
  }
}

/// Parses filament color from hex RRGGBBAA to [Color]; null if invalid.
Color? parseTrayColor(String? hex) {
  if (hex == null || hex.length != 8) return null;
  final rgb = int.tryParse(hex.substring(0, 6), radix: 16);
  final a = int.tryParse(hex.substring(6, 8), radix: 16);
  if (rgb == null || a == null) return null;
  return Color((a << 24) | rgb);
}

/// Active print panel: cover, name, progress bar with %, ETA, and layer count.
/// Restyled to a dark sub-card in the modernized card.
/// What the print panel lists under the bar — time, layer, the next pause and
/// the AI verdict — shared by the standard panel and the dense card's strip, which
/// shows the verdict as a badge on the cover instead ([withAi] false).
List<PrintMetaItem> _printMeta(
  BuildContext context,
  WidgetRef ref,
  AppLocalizations l10n,
  PrinterStatus status,
  int printerId, {
  bool withAi = true,
}) => <PrintMetaItem>[
  ...timeMetaItems(context, l10n, status),
  ?layerMetaItem(status),
  ?pauseMetaItem(context, l10n, status),
  if (withAi)
    ?aiDetectionMetaItem(
      context,
      l10n,
      ref.watch(aiDetectionForProvider(printerId)),
    ),
];

class _PrintPanel extends ConsumerWidget {
  const _PrintPanel({required this.printerId, required this.status});

  final int printerId;
  final PrinterStatus status;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = DashTokens.of(context);
    final l10n = AppLocalizations.of(context);
    final progress = status.progress;
    final name = status.currentPrint ?? status.gcodeFile;

    final paused = ref.watch(detectionPauseProvider(printerId)) != null;
    final meta = _printMeta(
      context,
      ref,
      l10n,
      status,
      printerId,
      withAi: !paused,
    );

    final stage = status.preparingStage;
    final showStage = stage != null;

    final nameBlock = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (name != null)
          Text(
            name,
            style: t.body,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        if (showStage) ...[
          const SizedBox(height: DashSpace.xs),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.autorenew, size: DashIcon.sm, color: t.accentGreenInk),
              const SizedBox(width: DashSpace.xs),
              Flexible(
                child: Text(
                  stage,
                  style: t.microSoft.copyWith(color: t.accentGreenInk),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ],
      ],
    );

    return Container(
      padding: const EdgeInsets.all(DashSpace.lg),
      decoration: t.subCardBox(DashRadius.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _CoverThumbnail(
                coverUrl: status.isCalibration ? null : status.coverUrl,
              ),
              const SizedBox(width: DashSpace.md),
              Expanded(child: nameBlock),
            ],
          ),
          const SizedBox(height: DashSpace.md),
          Row(
            children: [
              Expanded(
                child: _PrintProgressBar(
                  status: status,
                  height: DashSize.d8,
                  showPause: true,
                ),
              ),
              if (progress != null && !showStage) ...[
                const SizedBox(width: DashSpace.md),
                DashRollingText(
                  '${status.progressPercent}%',
                  style: t.monoValue,
                ),
              ],
            ],
          ),
          if (meta.isNotEmpty) ...[
            const SizedBox(height: DashSpace.md),
            PrintMetaRow(items: meta),
          ],
          if (paused) ...[
            const SizedBox(height: DashSpace.sm),
            DetectionPausedLink(printerId: printerId),
          ],
        ],
      ),
    );
  }
}

/// The print's progress bar, shared by the print panel and the collapsed card.
class _PrintProgressBar extends StatelessWidget {
  const _PrintProgressBar({
    required this.status,
    required this.height,
    this.showPause = false,
  });

  final PrinterStatus status;
  final double height;

  /// Marks the next pause on the bar. Only the print panel does: the collapsed
  /// card has no row to say what the tick is.
  final bool showPause;

  @override
  Widget build(BuildContext context) {
    final progress = status.progress;
    final bar = DashProgressBar(
      value: status.preparingStage != null || progress == null
          ? null
          : (progress / 100).clamp(0.0, 1.0),
      height: height,
    );
    // Not on the indeterminate bar of a printer still preparing: it has no
    // scale for a tick to sit on.
    return showPause && status.preparingStage == null
        ? PauseTick(
            fraction: pauseTickFraction(status),
            barHeight: height,
            child: bar,
          )
        : bar;
  }
}

/// Cover thumbnail for the current print (fetched with the media credential).
/// Placeholder instead of error — never crashes the card.
class _CoverThumbnail extends StatelessWidget {
  const _CoverThumbnail({required this.coverUrl, this.size = 64});

  final String? coverUrl;
  final double size;

  double get _size => size;
  static const _placeholderAsset = 'assets/icons/cover_placeholder.png';

  @override
  Widget build(BuildContext context) {
    final placeholder = ClipRRect(
      borderRadius: BorderRadius.circular(DashRadius.md),
      child: Image.asset(
        _placeholderAsset,
        key: const ValueKey('cover_placeholder'),
        width: _size,
        height: _size,
        // The asset is 256x256 — 64 dp at xxxhdpi, the densest this ships to —
        // and the tile is drawn once per card. `cacheWidth` still asks the codec
        // for the size actually drawn rather than the size on disk.
        cacheWidth: (_size * MediaQuery.devicePixelRatioOf(context)).round(),
        fit: BoxFit.cover,
      ),
    );

    final url = coverUrl;
    if (url == null || url.isEmpty) return placeholder;

    return MediaImage(
      path: url,
      width: _size,
      height: _size,
      borderRadius: BorderRadius.circular(DashRadius.md),
      imageKey: const ValueKey('cover_network'),
      // The card's cover is a picture of the print, and a missing one is not
      // news worth an icon of its own — the same plate outline stands in for
      // "not loaded yet" and for "will not load".
      placeholder: (_) => placeholder,
    );
  }
}

/// How many tiles go side by side: three in a row where [row] allows it, else
/// two, else one. A layout is taken only when every tile of it can hold the
/// digits, which keep their full size, and its first line: the sensor's name
/// ([leads], the widest) beside the setpoint. The widest reading is measured,
/// not the one on screen, so the layout does not jump between columns when a
/// nozzle passes 100 °C: `000°` for any sensor (the chamber's ceiling is 65 °C,
/// which `000°` also covers). The setpoint is measured in [setpoint], the arrow
/// and its gaps included; without one only the digits decide.
///
/// A row of three is the card's best use of a wide phone and the first thing to
/// give way: its tile has tighter padding ([tileChromeCompact]) and no room to
/// spare, so a larger text size drops it to two columns, and two to one.
int tempGridColumns({
  required double width,
  required TextStyle digits,
  List<double> leads = const [],
  TextStyle? setpoint,
  required TextScaler scaler,
  required TextDirection textDirection,
  bool row = false,
}) {
  const spacing = DashSpace.sm;
  double measure(String text, TextStyle style) =>
      _measuredWidth(text, style, scaler, textDirection);
  final widest = measure('000°', digits);
  final setpointWidth = setpoint == null
      ? 0.0
      // The arrow is an Icon, which does not follow the text scale.
      : DashSpace.xs + DashIcon.xs + DashSpace.xs + measure('000°', setpoint);
  final lead = leads.fold<double>(0, max);
  bool fits(int columns) {
    final inner =
        (width - spacing * (columns - 1)) / columns -
        (columns == 3 ? tileChromeCompact : tileChrome);
    if (widest > inner) return false;
    return setpoint == null || lead + setpointWidth <= inner;
  }

  if (row && fits(3)) return 3;
  return fits(2) ? 2 : 1;
}

double _measuredWidth(
  String text,
  TextStyle style,
  TextScaler scaler,
  TextDirection textDirection,
) => (TextPainter(
  text: TextSpan(text: text, style: style),
  textDirection: textDirection,
  textScaler: scaler,
)..layout()).width;

/// Padding and border a temperature tile spends sideways: 12 dp of padding and
/// 1 dp of border on each side.
const tileChrome = 2 * (DashSpace.md + 1);

/// The same for the tile of a row of three, which pads 8 dp.
const tileChromeCompact = 2 * (DashSpace.sm + 1);

/// The nozzle a hotend tile belongs to, from the printer's `nozzle_rack`: ids 0
/// and 1 are the hotends (right, left), and a placeholder with nothing in it is
/// not one. Null for a sensor that is no nozzle.
NozzleRackSlot? _hotendFigures(List<NozzleRackSlot>? nozzles, int? index) {
  if (index == null) return null;
  for (final slot in nozzles ?? const <NozzleRackSlot>[]) {
    if (slot.id == index && !slot.isEmpty) return slot;
  }
  return null;
}

/// Grid of temperature tiles: a row of three, two columns or one, whichever
/// the digits and each tile's first line fit (see [tempGridColumns]). Tiles are tappable to set targets
/// (see [_GaugeTile]); [printerId]/[model] are threaded down for the command
/// and capability gating.
class _TempGrid extends StatelessWidget {
  const _TempGrid({
    required this.readings,
    required this.printerId,
    required this.model,
    required this.traits,
    required this.activeExtruder,
    required this.printing,
    this.panda,
    this.nozzles,
    this.dense = false,
  });

  final List<TempReading> readings;

  /// The dense card: four tiles (two nozzles, bed, chamber, or with a Panda
  /// Breath) share one row where their digits and names fit it, whatever
  /// [tempGridColumns] says for the standard tile. Three keep the standard
  /// grid's row, with their setpoints.
  final bool dense;

  /// What each nozzle reports about itself (`nozzle_rack`): a hotend's tile
  /// finds its own entry by hardware index (0 right, 1 left).
  final List<NozzleRackSlot>? nozzles;

  /// The printer's Panda Breath, the grid's last tile when there is one.
  final PandaBreathState? panda;
  final int printerId;
  final String? model;

  /// What the machine has and what its server can do for it: which tiles take a
  /// target.
  final PrinterTraits traits;
  final int? activeExtruder;
  final bool printing;

  @override
  Widget build(BuildContext context) {
    // Dual-head printers (H2D/X2D) report a second nozzle as `nozzle_2` (RIGHT)
    // while the plain `nozzle` key is the LEFT one. Map each to the server's
    // hardware index (0=right/default, 1=left). On single-nozzle machines the
    // plain `nozzle` is the default → index 0.
    final hasSecondNozzle = readings.any(
      (r) => r.kind == TempKind.nozzle && r.index != null,
    );
    // A second head is proven by its own temperature (`nozzle_2`) or by the
    // printer's nozzle list naming a left head (id 1), which a frame can carry
    // before it carries `nozzle_2`. An empty entry proves nothing: a single-nozzle
    // printer's list may hold a stub.
    final dual =
        hasSecondNozzle ||
        (nozzles?.any((n) => n.id == 1 && !n.isEmpty) ?? false);
    int? hardwareIndex(TempReading r) => r.kind != TempKind.nozzle
        ? null
        : (r.index != null ? 0 : (dual ? 1 : 0));
    final tokens = DashTokens.of(context);
    final l10n = AppLocalizations.of(context);
    final digits = tokens.monoDisplay.copyWith(height: 1.0);
    final scaler = MediaQuery.textScalerOf(context);
    final textDirection = Directionality.of(context);
    // A row of three is for the common card only: one nozzle, the bed and the
    // chamber, or, on a printer with no chamber sensor, the nozzle, the bed and
    // the Panda Breath. Two heads or a sensor of another kind make it a grid of
    // four or more, which has no row.
    final row =
        !dual &&
        ((panda == null &&
                readings.length == 3 &&
                readings[0].kind == TempKind.nozzle &&
                readings[1].kind == TempKind.bed &&
                readings[2].kind == TempKind.chamber) ||
            (panda != null &&
                readings.length == 2 &&
                readings[0].kind == TempKind.nozzle &&
                readings[1].kind == TempKind.bed));
    // What each tile spends on its first line before the setpoint: the
    // pictogram with its mark, or the label as text.
    double leadOf(TempReading r) {
      if (r.kind == TempKind.unknown) {
        return _measuredWidth(
          r.label(l10n).toUpperCase(),
          tokens.caption,
          scaler,
          textDirection,
        );
      }
      final tag = tempGlyphTag(r, dualNozzle: dual, l10n: l10n);
      return TempGlyph.extent(scaler) +
          (tag == null
              ? 0
              : DashSpace.xs +
                    _measuredWidth(
                      tag,
                      tokens.monoLabel,
                      scaler,
                      textDirection,
                    ));
    }

    _GaugeTile gauge(TempReading r, {bool compact = false}) => _GaugeTile(
      reading: r,
      printerId: printerId,
      model: model,
      traits: traits,
      nozzleIndex: hardwareIndex(r),
      dualNozzle: dual,
      activeExtruder: activeExtruder,
      printing: printing,
      nozzle: _hotendFigures(nozzles, hardwareIndex(r)),
      compact: compact,
    );
    return LayoutBuilder(
      builder: (context, constraints) {
        const spacing = DashSpace.sm;
        // The Panda Breath is a tile like the others: nozzle, bed and Panda (a P1S
        // has no chamber sensor) are a row of three, as nozzle, bed and chamber
        // are, with their setpoints; a two-nozzle printer with a bed and a
        // chamber is four tiles, which only the dense card draws as a row.
        final tileCount = readings.length + (panda == null ? 0 : 1);
        if (dense && tileCount == 4) {
          final inner =
              (constraints.maxWidth - (tileCount - 1) * spacing) / tileCount -
              tileChromeCompact;
          final widest = max(
            _measuredWidth('000°', tokens.monoTitle, scaler, textDirection),
            [
              for (final r in readings) leadOf(r),
              if (panda != null) TempGlyph.extent(scaler),
            ].fold<double>(0, max),
          );
          if (widest <= inner) {
            return Row(
              children: [
                for (var i = 0; i < readings.length; i++) ...[
                  if (i > 0) const SizedBox(width: spacing),
                  Expanded(
                    child: _GaugeTile(
                      reading: readings[i],
                      printerId: printerId,
                      model: model,
                      traits: traits,
                      nozzleIndex: hardwareIndex(readings[i]),
                      dualNozzle: dual,
                      activeExtruder: activeExtruder,
                      printing: printing,
                      nozzle: _hotendFigures(
                        nozzles,
                        hardwareIndex(readings[i]),
                      ),
                      dense: true,
                    ),
                  ),
                ],
                if (panda case final panda?) ...[
                  if (readings.isNotEmpty) const SizedBox(width: spacing),
                  Expanded(
                    child: _PandaBreathTile(
                      printerId: printerId,
                      panda: panda,
                      dense: true,
                    ),
                  ),
                ],
              ],
            );
          }
        }
        final columns = tempGridColumns(
          width: constraints.maxWidth,
          digits: digits,
          leads: [
            for (final r in readings) leadOf(r),
            if (panda != null) TempGlyph.extent(scaler),
          ],
          setpoint: tokens.micro.copyWith(fontFamily: DashTokens.fontMono),
          scaler: scaler,
          textDirection: textDirection,
          row: row,
        );
        if (columns == 3) {
          return Row(
            children: [
              for (var i = 0; i < readings.length; i++) ...[
                if (i > 0) const SizedBox(width: spacing),
                Expanded(child: gauge(readings[i], compact: true)),
              ],
              if (panda case final panda?) ...[
                const SizedBox(width: spacing),
                Expanded(
                  child: _PandaBreathTile(
                    printerId: printerId,
                    panda: panda,
                    compact: true,
                  ),
                ),
              ],
            ],
          );
        }
        final tileWidth =
            (constraints.maxWidth - spacing * (columns - 1)) / columns;
        return Wrap(
          spacing: spacing,
          runSpacing: spacing,
          children: [
            for (final r in readings)
              SizedBox(width: tileWidth, child: gauge(r)),
            if (panda case final panda?)
              SizedBox(
                width: tileWidth,
                child: _PandaBreathTile(printerId: printerId, panda: panda),
              ),
          ],
        );
      },
    );
  }
}

/// Always-visible fan readings as a grid (Part / Aux L / Aux / Chamber),
/// matching the design. Each cell shows the fan's short label and % in mono.
/// Renders only when the server provides at least one fan reading.
///
/// Cells follow the physical left-to-right order of the fans, so the left
/// auxiliary sits before the right-hand one. Most printers show three; only a
/// P2S with both accessory kits, or an X2D, reaches four.
class _FansGrid extends StatelessWidget {
  const _FansGrid({
    required this.status,
    required this.printerId,
    required this.traits,
  });

  final PrinterStatus status;
  final int printerId;

  /// Which of the fans the provider's route can set; the others are readings.
  final PrinterTraits traits;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    // P2S/X2D name this fan after what it does — see PrinterStatus.
    final exhaust = status.usesExhaustFanLabel;

    // Fan id → server key mapping mirrors the backend fan-speed route:
    // part=cooling, aux2=left aux, aux=big fan 1, chamber=big fan 2.
    final cells = <Widget>[
      if (status.coolingFanSpeed != null)
        _FanCell(
          fan: 'part',
          label: l10n.ctrlFanPartShort,
          sheetLabel: l10n.ctrlFanPart,
          value: status.coolingFanSpeed!,
          printerId: printerId,
          controllable: traits.canSetFanOf('part'),
        ),
      if (status.leftAuxFanSpeed != null)
        _FanCell(
          fan: 'aux2',
          label: l10n.ctrlFanAux2Short,
          sheetLabel: l10n.ctrlFanAux2,
          value: status.leftAuxFanSpeed!,
          printerId: printerId,
          controllable: traits.canSetFanOf('aux2'),
        ),
      if (status.bigFan1Speed != null)
        _FanCell(
          fan: 'aux',
          label: l10n.ctrlFanAuxShort,
          sheetLabel: l10n.ctrlFanAux,
          value: status.bigFan1Speed!,
          printerId: printerId,
          controllable: traits.canSetFanOf('aux'),
        ),
      if (status.chamberFanAvailable)
        _FanCell(
          fan: 'chamber',
          label: exhaust ? l10n.ctrlFanExhaustShort : l10n.ctrlFanChamberShort,
          sheetLabel: exhaust ? l10n.ctrlFanExhaust : l10n.ctrlFanChamber,
          value: status.bigFan2Speed!,
          printerId: printerId,
          controllable: traits.canSetFanOf('chamber'),
        ),
    ];
    if (cells.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.only(top: DashSpace.md),
      child: Row(
        children: [
          for (var i = 0; i < cells.length; i++) ...[
            if (i > 0) const SizedBox(width: DashSpace.sm),
            Expanded(child: cells[i]),
          ],
        ],
      ),
    );
  }
}

class _FanCell extends ConsumerWidget {
  const _FanCell({
    required this.fan,
    required this.label,
    required this.sheetLabel,
    required this.value,
    required this.printerId,
    required this.controllable,
  });

  /// Fan id sent to the server ('part'/'aux'/'aux2'/'chamber').
  final String fan;
  final String label;
  final String sheetLabel;
  final int value;
  final int printerId;

  /// False where the provider has no route for this fan: a reading, not a button.
  final bool controllable;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = DashTokens.of(context);
    final pending = ref.watch(
      controlsProvider.select((s) => s.pendingFor(printerId)),
    );
    final forbidden = ref.watch(
      controlRefusedProvider(ControlPermission.control),
    );
    // Optimistic overlay until real status catches up.
    final shown = pending.fanSpeed(fan) ?? value;
    // Spinning fan gets the cool blue accent; idle stays neutral.
    final valueColor = shown > 0 ? tokens.accentBlueInk : tokens.textPrimary;

    final cell = Container(
      padding: const EdgeInsets.symmetric(
        vertical: DashSpace.md,
        horizontal: DashSpace.sm,
      ),
      decoration: BoxDecoration(
        color: tokens.subCard,
        borderRadius: BorderRadius.circular(DashRadius.lg),
        border: Border.all(color: tokens.subCardBorder),
      ),
      child: Column(
        children: [
          Text(
            label.toUpperCase(),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: tokens.micro,
          ),
          const SizedBox(height: DashSpace.xs),
          // The speed rolls its changed digits, and the ink moves between
          // neutral and blue over a tint when a fan starts or stops.
          TweenAnimationBuilder<Color?>(
            tween: ColorTween(end: valueColor),
            duration: DashMotion.of(context, DashMotion.tint),
            curve: DashMotion.curve,
            builder: (context, ink, _) => DashRollingText(
              '$shown%',
              style: tokens.monoTitle.copyWith(
                color: ink,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
        ],
      ),
    );

    if (forbidden || !controllable) return cell;

    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(DashRadius.lg),
      clipBehavior: Clip.antiAlias,
      child: logTag(
        // Per fan, under the key the server itself uses ('part'/'aux'/'aux2'/
        // 'chamber') — cells sharing one tag could not say which sheet the
        // user opened. Same fix as the temperature tiles.
        'printer.fan_$fan',
        InkWell(
          onTap: () => dashSurfaceSheet<void>(
            context,
            builder: (_) => _FanControlSheet(
              printerId: printerId,
              fan: fan,
              label: sheetLabel,
              initialSpeed: shown,
            ),
          ),
          child: cell,
        ),
      ),
    );
  }
}

/// Bottom sheet to set a fan's speed (%): slider with fine −/+ steppers,
/// quick-pick presets, and Off/Set. Mirrors [_TempControlSheet]; applying
/// closes the sheet and the optimistic value shows on the fan cell right away.
class _FanControlSheet extends ConsumerStatefulWidget {
  const _FanControlSheet({
    required this.printerId,
    required this.fan,
    required this.label,
    required this.initialSpeed,
  });

  final int printerId;
  final String fan;
  final String label;
  final int initialSpeed;

  @override
  ConsumerState<_FanControlSheet> createState() => _FanControlSheetState();
}

class _FanControlSheetState extends ConsumerState<_FanControlSheet> {
  static const _presets = [25, 50, 75, 100];

  late int _speed = widget.initialSpeed.clamp(0, 100);
  bool _busy = false;

  Future<void> _apply(int speed) async {
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    final l10n = AppLocalizations.of(context);
    setState(() => _busy = true);
    try {
      final result = await ref
          .read(controlsProvider.notifier)
          .setFanSpeed(widget.printerId, widget.fan, speed);
      if (!mounted) return;
      navigator.pop();
      snackOutcome(messenger, result, l10n);
    } catch (_) {
      if (mounted) setState(() => _busy = false);
      rethrow;
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = DashTokens.of(context);
    final l10n = AppLocalizations.of(context);
    final accent = _speed > 0 ? t.accentBlue : t.textSecondary;

    return logTag(
      'sheet.fan',
      FittedSheetSurface(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            DashSpace.gutter,
            DashSpace.lg,
            DashSpace.gutter,
            DashSpace.xl,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(widget.label, style: t.titleLg),
              const SizedBox(height: DashSpace.lg),
              _TargetNumeral(
                _speed == 0 ? l10n.ctrlOff : '$_speed%',
                color: accent,
              ),
              const SizedBox(height: DashSpace.sm),
              _StepSlider(
                value: _speed,
                max: 100,
                activeColor: accent,
                onChanged: (v) => setState(() => _speed = v),
                presets: _presets,
                presetLabel: (p) => '$p%',
                idFor: (part) => 'fan.$part',
                lessLabel: l10n.stepDecrease('1%'),
                moreLabel: l10n.stepIncrease('1%'),
              ),
              const SizedBox(height: DashSpace.xl),
              Row(
                children: [
                  Expanded(
                    child: _SheetButton(
                      label: l10n.ctrlOff,
                      id: 'fan.off',
                      onTap: _busy ? null : () => _apply(0),
                    ),
                  ),
                  const SizedBox(width: DashSpace.md),
                  Expanded(
                    child: _SheetButton(
                      label: l10n.ctrlSet,
                      id: 'fan.set',
                      filled: true,
                      busy: _busy,
                      onTap: _busy ? null : () => _apply(_speed),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
