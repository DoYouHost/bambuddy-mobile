part of 'printer_card.dart';

/// The dense card ([PrinterCardLayout.dense]): a printer with an AMS on one
/// screen. Same data and the same sheets as the standard card, arranged so that
/// nothing hides behind "Details":
///
/// - the printer glyph is the state (green, with a progress ring while printing,
///   amber paused, red failed) and there is no status chip;
/// - firmware and hours are one line under the name;
/// - while printing, a strip with the cover, progress and Pause/Stop;
/// - the temperatures in one row;
/// - the tools in one row of icons, each opening what its tile opened;
/// - the filament, always shown as compact tiles;
/// - Wi-Fi, the door and the smart plug in the last line.
///
/// The decisions and the sizes are in docs/screens.md ("The dense card").
class _DenseCard extends ConsumerWidget {
  const _DenseCard({
    required this.item,
    required this.status,
    required this.printing,
    required this.canMove,
    required this.hasFans,
    required this.readings,
    required this.hmsErrors,
    required this.toggle,
  });

  final PrinterWithStatus item;
  final PrinterStatus? status;
  final bool printing;
  final bool canMove;
  final bool hasFans;
  final List<TempReading> readings;
  final List<HmsError> hmsErrors;
  final Widget? toggle;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = DashTokens.of(context);
    final printerId = item.printer.id;
    final name = item.printer.name;
    final status = this.status;
    final model = item.printer.model ?? status?.model;
    const gap = SizedBox(height: DashSpace.md);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _HeaderLine(
          leading: _DenseGlyph(tokens: t, status: status),
          name: name,
          editable: item.printer,
          status: const SizedBox.shrink(),
          toggle: toggle,
        ),
        // On the card's own left edge, with everything below it. Under the name
        // it sat a glyph's width in, a line nothing else lined up with.
        _DenseMetaLine(printerId: printerId),
        if (status != null)
          _PlateClearBanner(printerId: printerId, status: status),
        if (hmsErrors.isNotEmpty) ...[
          gap,
          _HmsErrorsPanel(
            printerId: printerId,
            printerName: name,
            errors: hmsErrors,
          ),
        ],
        if (printing && status != null) ...[
          gap,
          _DensePrintStrip(printerId: printerId, status: status),
        ],
        if (readings.isNotEmpty || status?.pandaBreath != null) ...[
          gap,
          _TempGrid(
            readings: readings,
            panda: status?.pandaBreath,
            printerId: printerId,
            model: model,
            chamberHeater: status?.supportsChamberHeater == true,
            activeExtruder: status?.activeExtruder,
            printing: printing,
            nozzles: status?.nozzleRack,
            dense: true,
          ),
        ],
        if (status != null) ...[
          gap,
          _DenseTools(
            printerId: printerId,
            printerName: name,
            model: model,
            status: status,
            printing: printing,
            canMove: canMove,
            hasFans: hasFans,
          ),
          _DenseFilament(item: item, status: status),
          gap,
          _DenseFooter(printerId: printerId, status: status),
        ],
      ],
    );
  }
}

/// The printer glyph as the status. Green is the ready look (the same as the
/// standard card's); green with a ring that fills as the print does is printing;
/// amber is paused; red is failed. The word is the glyph's
/// spoken name, so the colour is never the only carrier.
class _DenseGlyph extends StatelessWidget {
  const _DenseGlyph({required this.tokens, required this.status});

  final DashTokens tokens;
  final PrinterStatus? status;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final status = this.status;
    final paused = status?.isPaused ?? false;
    final printing = (status?.isPrinting ?? false) && !paused;
    final failed = status?.state?.toUpperCase() == 'FAILED';
    // Amber and red mean a pause and a failure, so printing, which is neither,
    // keeps the green of a ready printer and is told apart by its ring.
    final tint = failed
        ? tokens.dangerInk
        : paused
        ? tokens.warningInk
        : null;
    final ringColor = tokens.accentGreenInk;
    final progress = status?.progress;
    return Semantics(
      container: true,
      label: _stateChipLabel(l10n, status),
      child: ExcludeSemantics(
        child: CustomPaint(
          foregroundPainter: printing && progress != null
              ? _ProgressRing(
                  fraction: (progress / 100).clamp(0.0, 1.0),
                  color: ringColor,
                )
              : null,
          child: _IconSquare(tokens: tokens, offline: false, tint: tint),
        ),
      ),
    );
  }
}

/// An arc round the glyph square, from the top, as long as the print is done.
class _ProgressRing extends CustomPainter {
  const _ProgressRing({required this.fraction, required this.color});

  final double fraction;
  final Color color;

  /// How far the ring stands off the square.
  static const _outset = 3.0;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = (Offset.zero & size).inflate(_outset);
    final path = Path()
      ..addRRect(
        RRect.fromRectAndRadius(rect, const Radius.circular(DashRadius.md)),
      );
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = DashStroke.regular
      ..strokeCap = StrokeCap.round
      ..color = color;
    for (final metric in path.computeMetrics()) {
      canvas.drawPath(metric.extractPath(0, metric.length * fraction), paint);
    }
  }

  @override
  bool shouldRepaint(_ProgressRing old) =>
      old.fraction != fraction || old.color != color;
}

/// Firmware and total print hours as one line under the header — what the
/// standard card keeps in its second header row. Nothing at all while neither is
/// known, so the header is not taller for a line with nothing on it.
class _DenseMetaLine extends ConsumerWidget {
  const _DenseMetaLine({required this.printerId});

  final int printerId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final firmware = ref.watch(printerFirmwareProvider(printerId));
    final hours = ref.watch(printerTotalPrintHoursProvider(printerId));
    final hasFirmware = firmware != null && firmware.hasVersion;
    final hasHours = hours != null && hours > 0;
    if (!hasFirmware && !hasHours) return const SizedBox.shrink();
    return Wrap(
      spacing: DashSpace.md,
      runSpacing: DashSpace.xs,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        if (hasFirmware) _FirmwareLine(printerId: printerId),
        if (hasHours) _TotalPrintTimeLine(printerId: printerId),
      ],
    );
  }
}

/// The running print in one strip: the cover, the name, the bar with its
/// percentage, the time and layer, and Pause and Stop. At a large text size the
/// two buttons drop under the rest, so the figures keep their width.
class _DensePrintStrip extends ConsumerWidget {
  const _DensePrintStrip({required this.printerId, required this.status});

  final int printerId;
  final PrinterStatus status;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = DashTokens.of(context);
    final l10n = AppLocalizations.of(context);
    final progress = status.progress;
    final name = status.currentPrint ?? status.gcodeFile;
    final stage = status.preparingStage;
    final meta = _printMeta(context, ref, l10n, status, printerId);
    final refused = ref.watch(
      controlRefusedProvider(ControlPermission.control),
    );
    final controls = _ControlsActions(
      printerId: printerId,
      status: status,
      iconOnly: true,
    );

    final head = Column(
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
        if (stage != null)
          Padding(
            padding: const EdgeInsets.only(top: DashSpace.xs),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.autorenew,
                  size: DashIcon.sm,
                  color: t.accentGreenInk,
                ),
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
          ),
      ],
    );

    final below = dashLargeText(context);
    return Container(
      padding: const EdgeInsets.all(DashSpace.md),
      decoration: t.subCardBox(DashRadius.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // The cover, the name and the buttons; the bar and the figures under
          // them take the whole width, where beside the cover each figure got a
          // line of its own.
          Row(
            children: [
              _CoverThumbnail(
                coverUrl: status.isCalibration ? null : status.coverUrl,
                size: DashSize.d48,
              ),
              const SizedBox(width: DashSpace.md),
              Expanded(child: head),
              if (!below && !refused) ...[
                const SizedBox(width: DashSpace.sm),
                controls,
              ],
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
              if (progress != null && stage == null) ...[
                const SizedBox(width: DashSpace.sm),
                Text('${status.progressPercent}%', style: t.monoValue),
              ],
            ],
          ),
          if (meta.isNotEmpty) ...[
            const SizedBox(height: DashSpace.md),
            PrintMetaRow(items: meta),
          ],
          // Nothing to press: the reason takes the buttons' place.
          if (refused) const _ForbiddenNote(),
          if (below && !refused) ...[
            const SizedBox(height: DashSpace.sm),
            Align(alignment: AlignmentDirectional.centerEnd, child: controls),
          ],
        ],
      ),
    );
  }
}

/// The tools in one row. Each is a 48 dp button that opens what its tile or sheet
/// opens in the standard card, so nothing is new but the place:
///
/// - light: switches it (state in the icon);
/// - fans: a sheet with the fan cells;
/// - move while idle, speed while printing (the card's own locks apply);
/// - files and camera: their screens;
/// - skip objects, while printing.
///
/// At most six, which a 294 dp card (a 360 dp phone) holds at 48 dp each; a
/// narrower card wraps the last onto a second row rather than shrinking a target.
class _DenseTools extends ConsumerWidget {
  const _DenseTools({
    required this.printerId,
    required this.printerName,
    required this.model,
    required this.status,
    required this.printing,
    required this.canMove,
    required this.hasFans,
  });

  final int printerId;
  final String printerName;
  final String? model;
  final PrinterStatus status;
  final bool printing;
  final bool canMove;
  final bool hasFans;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final refused = ref.watch(
      controlRefusedProvider(ControlPermission.control),
    );
    final connected = status.connected ?? false;
    final pending = ref.watch(
      controlsProvider.select((s) => s.pendingFor(printerId)),
    );
    final lightOn = pending.light ?? status.chamberLight ?? false;
    final lightBusy = pending.isBusy(ControlAction.light);
    Future<void> push(Widget screen) => Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => screen));

    final tools = <Widget>[
      if (connected && !refused)
        _ToolButton(
          id: 'controls.light',
          icon: lightOn ? Icons.lightbulb : Icons.lightbulb_outline,
          tooltip: l10n.ctrlLight,
          active: lightOn,
          busy: lightBusy,
          onPressed: lightBusy
              ? null
              : () => _setChamberLight(context, ref, printerId, on: !lightOn),
        ),
      if (hasFans)
        _ToolButton(
          id: 'printer.fans',
          icon: Icons.mode_fan_off_outlined,
          tooltip: l10n.ctrlFans,
          onPressed: () => dashSurfaceSheet<void>(
            context,
            builder: (_) => _FansSheet(status: status, printerId: printerId),
          ),
        ),
      if (connected && !refused && printing)
        _SpeedToolButton(printerId: printerId, status: status)
      else if (canMove && !refused)
        _ToolButton(
          id: 'printer.move',
          icon: Icons.open_with,
          tooltip: l10n.ctrlMove,
          onPressed: () => dashSurfaceSheet<void>(
            context,
            builder: (_) => _MovementSheet(
              printerId: printerId,
              printerName: printerName,
              model: model,
            ),
          ),
        ),
      if (connected) ...[
        _ToolButton(
          id: 'printer.files',
          icon: Icons.folder_outlined,
          tooltip: l10n.pfmTooltip,
          onPressed: () => push(
            PrinterFileManagerScreen(
              printerId: printerId,
              printerName: printerName,
            ),
          ),
        ),
        _ToolButton(
          id: 'printer.camera',
          icon: Icons.videocam_outlined,
          tooltip: l10n.cameraTooltip,
          onPressed: () =>
              push(CameraView(printerId: printerId, printerName: printerName)),
        ),
        if (printing)
          _ToolButton(
            id: 'printer.skip_objects',
            icon: Icons.layers_clear_outlined,
            tooltip: l10n.skipObjectsTitle,
            onPressed: () => push(
              SkipObjectsScreen(printerId: printerId, printerName: printerName),
            ),
          ),
      ],
    ];
    if (tools.isEmpty) return const SizedBox.shrink();

    // No `spacing`: `spaceBetween` spreads the room, and a minimum gap would put
    // the sixth button of a printing printer on a second row on a 360 dp phone,
    // which has 294 dp inside the card for 6 x 48.
    // As wide as the card, or `spaceBetween` has no room to spread them in.
    return SizedBox(
      width: double.infinity,
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        runSpacing: DashSpace.sm,
        children: tools,
      ),
    );
  }
}

/// A tool of the dense card: a square 48 dp button, tinted while it is on.
class _ToolButton extends StatelessWidget {
  const _ToolButton({
    required this.id,
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    this.active = false,
    this.busy = false,
  });

  /// Name for the diagnostic log; the tooltip is user-facing text.
  final String id;
  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;
  final bool active;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final t = DashTokens.of(context);
    final fg = active ? t.accentGreenInk : t.textPrimary;
    return logTag(
      id,
      IconButton(
        tooltip: tooltip,
        onPressed: onPressed,
        icon: busy ? _btnSpinner : Icon(icon, size: DashIcon.md),
        style: _toolStyle(t, fg: fg, active: active),
      ),
    );
  }
}

ButtonStyle _toolStyle(
  DashTokens t, {
  required Color fg,
  bool active = false,
}) => IconButton.styleFrom(
  backgroundColor: active
      ? t.accentGreen.withValues(alpha: DashAlpha.wash)
      : t.subCard,
  foregroundColor: fg,
  disabledForegroundColor: t.textTertiary,
  fixedSize: const Size.square(kMinInteractiveDimension),
  minimumSize: const Size.square(kMinInteractiveDimension),
  padding: EdgeInsets.zero,
  shape: RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(DashRadius.lg),
    side: BorderSide(
      color: active
          ? t.accentGreen.withValues(alpha: DashAlpha.scrim)
          : t.subCardBorder,
    ),
  ),
);

/// Speed, as the standard card's picker but as a tool: the same four-item menu.
class _SpeedToolButton extends ConsumerWidget {
  const _SpeedToolButton({required this.printerId, required this.status});

  final int printerId;
  final PrinterStatus status;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = DashTokens.of(context);
    final l10n = AppLocalizations.of(context);
    final pending = ref.watch(
      controlsProvider.select((s) => s.pendingFor(printerId)),
    );
    final level = pending.speedLevel ?? status.speedLevel;
    final busy = pending.isBusy(ControlAction.speed);
    return PopupMenuButton<int>(
      enabled: !busy,
      tooltip: l10n.ctrlSpeed,
      itemBuilder: (_) => _speedMenuItems(l10n, level),
      onSelected: (mode) async {
        final result = await ref
            .read(controlsProvider.notifier)
            .setSpeed(printerId, mode);
        if (!context.mounted) return;
        snackOutcome(ScaffoldMessenger.of(context), result, l10n);
      },
      style: _toolStyle(t, fg: t.textPrimary),
      icon: busy ? _btnSpinner : const Icon(Icons.speed, size: DashIcon.md),
    ).tagged('controls.speed');
  }
}

/// The fans as a sheet: the cells the standard card lists under "Details", each
/// opening its own speed sheet as it does there.
class _FansSheet extends StatelessWidget {
  const _FansSheet({required this.status, required this.printerId});

  final PrinterStatus status;
  final int printerId;

  @override
  Widget build(BuildContext context) {
    final t = DashTokens.of(context);
    final l10n = AppLocalizations.of(context);
    return logTag(
      'sheet.fans',
      FittedSheetSurface(
        child: Flexible(
          child: SingleChildScrollView(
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
                  Text(l10n.ctrlFans, style: t.titleLg),
                  _FansGrid(status: status, printerId: printerId),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The filament block, always open: compact tiles for every AMS unit and the
/// external spools ([_DetailsPanel] with `dense`).
class _DenseFilament extends StatelessWidget {
  const _DenseFilament({required this.item, required this.status});

  final PrinterWithStatus item;
  final PrinterStatus status;

  @override
  Widget build(BuildContext context) => _DetailsPanel(
    status: status,
    serial: item.printer.serialNumber,
    nozzleCount: item.printer.nozzleCount,
    dense: true,
  );
}

/// Wi-Fi, the door and the smart plug, in the card's last line. The plug is a 48
/// dp button here with its power draw, and not an icon among the header's, so
/// the tools stay one row on any printer.
class _DenseFooter extends ConsumerWidget {
  const _DenseFooter({required this.printerId, required this.status});

  final int printerId;
  final PrinterStatus status;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final figures = _infoFigures(context, status);
    final hasPlug = ref.watch(
      smartPlugsProvider.select((s) => s.plugForPrinterCard(printerId) != null),
    );
    if (figures.isEmpty && !hasPlug) return const SizedBox.shrink();
    return Row(
      children: [
        Expanded(
          child: Wrap(
            spacing: DashSpace.lg,
            runSpacing: DashSpace.sm,
            children: figures,
          ),
        ),
        if (hasPlug) ...[
          const SizedBox(width: DashSpace.sm),
          _SmartPlugButton(
            printerId: printerId,
            printing: status.isPrinting,
            pill: true,
          ),
        ],
      ],
    );
  }
}

/// The smart plug as a footer button: its icon, and the power draw while it is
/// on. The tooltip carries the state and the reason a dead button is dead.
class _PlugPill extends StatelessWidget {
  const _PlugPill({
    required this.tooltip,
    required this.icon,
    required this.label,
    required this.color,
    required this.borderColor,
    required this.onPressed,
  });

  final String tooltip;
  final IconData icon;
  final String? label;
  final Color color;
  final Color borderColor;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final t = DashTokens.of(context);
    final radius = BorderRadius.circular(DashRadius.lg);
    return logTag(
      'printer.smart_plug',
      Tooltip(
        message: tooltip,
        child: Material(
          color: t.subCard,
          shape: RoundedRectangleBorder(
            borderRadius: radius,
            side: BorderSide(color: borderColor),
          ),
          child: InkWell(
            borderRadius: radius,
            onTap: onPressed,
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                minWidth: kMinInteractiveDimension,
                minHeight: kMinInteractiveDimension,
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: DashSpace.md),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(icon, size: DashIcon.md, color: color),
                    if (label case final text?) ...[
                      const SizedBox(width: DashSpace.sm),
                      Text(text, style: t.monoValue.copyWith(color: color)),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
