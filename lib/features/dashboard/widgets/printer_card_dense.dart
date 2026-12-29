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
/// The decisions and the sizes are in docs/30-screens.md ("The dense card").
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
    final traits = traitsOf(item.printer, status);
    final model = traits.bambuModel;
    const gap = SizedBox(height: DashSpace.md);
    final preheat = status?.shownPreheat;
    final refused = ref.watch(
      controlRefusedProvider(ControlPermission.control),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _HeaderLine(
          leading: _PlateChangerGlyph(
            printer: item.printer,
            child: _DenseGlyph(tokens: t, status: status),
          ),
          leadingWidth: _PlateChangerGlyph.leadingWidth(item.printer),
          leadingGap: _PlateChangerGlyph.leadingGap(item.printer),
          name: name,
          editable: item.printer,
          status: const SizedBox.shrink(),
          toggle: toggle,
        ),
        // On the card's own left edge, with everything below it. Under the name
        // it sat a glyph's width in, a line nothing else lined up with.
        _DenseMetaLine(printerId: printerId),
        if (status != null)
          _PlateClearBanner(
            printerId: printerId,
            status: status,
            plateOverride: item.printer.requirePlateClear,
          ),
        _PlateChangerBanner(printer: item.printer),
        // Sections that come and go with the printer's state grow in and
        // out of the card rather than popping. Keyed, because the widgets
        // around them come and go too (the plate-clear banner above, the
        // temperatures and everything from the tools down) when a frame has no
        // status, and a section matched by place would be built again at once
        // instead of leaving.
        DashSectionReveal(
          key: const ValueKey('section.hms'),
          gap: DashSpace.md,
          child: hmsErrors.isEmpty
              ? null
              : _HmsErrorsPanel(
                  printerId: printerId,
                  printerName: name,
                  errors: hmsErrors,
                ),
        ),
        DashSectionReveal(
          key: const ValueKey('section.print'),
          gap: DashSpace.md,
          child: printing && status != null
              ? _DensePrintStrip(printerId: printerId, status: status)
              : null,
        ),
        DashSectionReveal(
          key: const ValueKey('section.preheat'),
          gap: DashSpace.md,
          child: !printing && preheat != null
              ? PreheatPanel(
                  preheat: preheat,
                  temperatures: status!.temperatures,
                )
              : null,
        ),
        if (readings.isNotEmpty || status?.pandaBreath != null) ...[
          gap,
          _TempGrid(
            readings: readings,
            panda: status?.pandaBreath,
            printerId: printerId,
            model: model,
            traits: traits,
            activeExtruder: status?.activeExtruder,
            printing: printing,
            nozzles: status?.nozzleRack,
            dense: true,
          ),
        ],
        if (status != null) ...[
          // Each of these owns its gap, so a row with nothing in it leaves none.
          _DenseTools(
            printerId: printerId,
            printerName: name,
            model: model,
            status: status,
            printing: printing,
            canMove: canMove,
            hasFans: hasFans,
            traits: traits,
          ),
          // The reason there is no light or move, as on the standard card. While
          // printing the strip says it, in place of Pause and Stop.
          if (refused && !printing && (status.connected ?? false))
            const _ForbiddenNote(),
          _DenseFilament(item: item, status: status),
          _DenseFooter(
            printerId: printerId,
            status: status,
            doorSensor: traits.hasDoorSensor,
          ),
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
    // A frame that says the printer went away, still inside the debounce: the
    // glyph is the only status on this card, so it greys out as the standard
    // card's does, whatever the frame says about a print.
    final offline = status?.connected == false;
    final paused = status?.isPaused ?? false;
    final printing = (status?.isPrinting ?? false) && !paused && !offline;
    final failed = status?.state?.toUpperCase() == 'FAILED';
    // Amber and red mean a pause and a failure, so printing, which is neither,
    // keeps the green of a ready printer and is told apart by its ring.
    final tint = offline
        ? null
        : failed
        ? tokens.dangerInk
        : paused
        ? tokens.warningInk
        : status?.shownPreheat != null
        ? tokens.accentOrangeInk
        : null;
    final ringColor = tokens.accentGreenInk;
    final progress = status?.progress;
    final fraction = printing && progress != null
        ? (progress / 100).clamp(0.0, 1.0)
        : 0.0;
    return Semantics(
      container: true,
      label: _stateChipLabel(l10n, status),
      child: ExcludeSemantics(
        // `begin` is what a card meeting a running print for the first time
        // grows the ring from; after that the ring follows the progress, and
        // shrinks away when the print ends.
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: fraction),
          duration: DashMotion.of(context, DashMotion.value),
          curve: DashMotion.curve,
          child: _IconSquare(tokens: tokens, offline: offline, tint: tint),
          builder: (context, shown, square) => CustomPaint(
            foregroundPainter: shown > 0
                ? _ProgressRing(fraction: shown, color: ringColor)
                : null,
            child: square,
          ),
        ),
      ),
    );
  }
}

/// An arc round the glyph square, from the top centre and counterclockwise, as
/// long as the print is done.
class _ProgressRing extends CustomPainter {
  const _ProgressRing({required this.fraction, required this.color});

  final double fraction;
  final Color color;

  /// How far the ring stands off the square. Its corner radius grows by the
  /// same amount, so the ring stays concentric with the square's corners.
  static const _outset = 3.0;

  /// `addRRect` always starts on the left edge, so the path is built by hand to
  /// start at the top centre.
  static Path _path(Rect rect, double r) {
    const quarter = -pi / 2;
    return Path()
      ..moveTo(rect.center.dx, rect.top)
      ..lineTo(rect.left + r, rect.top)
      ..arcTo(
        Rect.fromLTWH(rect.left, rect.top, 2 * r, 2 * r),
        -pi / 2,
        quarter,
        false,
      )
      ..lineTo(rect.left, rect.bottom - r)
      ..arcTo(
        Rect.fromLTWH(rect.left, rect.bottom - 2 * r, 2 * r, 2 * r),
        pi,
        quarter,
        false,
      )
      ..lineTo(rect.right - r, rect.bottom)
      ..arcTo(
        Rect.fromLTWH(rect.right - 2 * r, rect.bottom - 2 * r, 2 * r, 2 * r),
        pi / 2,
        quarter,
        false,
      )
      ..lineTo(rect.right, rect.top + r)
      ..arcTo(
        Rect.fromLTWH(rect.right - 2 * r, rect.top, 2 * r, 2 * r),
        0,
        quarter,
        false,
      )
      ..lineTo(rect.center.dx, rect.top);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final path = _path(
      (Offset.zero & size).inflate(_outset),
      DashRadius.md + _outset,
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
        if (hasFirmware) _FirmwareLine(printerId: printerId, inline: true),
        if (hasHours) _TotalPrintTimeLine(printerId: printerId, inline: true),
      ],
    );
  }
}

/// The running print in one strip: the cover (with the AI verdict as a badge),
/// the name over the bar with its percentage, the time, layer and next pause, and
/// Pause and Stop. At a large text size the two buttons drop under the rest, so
/// the figures keep their width.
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
    // The AI verdict is the cover's badge, not an item: four items fit two lines
    // where five took three.
    final meta = _printMeta(
      context,
      ref,
      l10n,
      status,
      printerId,
      withAi: false,
    );
    final refused = ref.watch(
      controlRefusedProvider(ControlPermission.control),
    );
    final controls = _ControlsActions(
      printerId: printerId,
      status: status,
      iconOnly: true,
    );

    // The name and the bar share the column beside the cover, so the bar has no
    // row of its own: the buttons are 48 dp, and the two fit that height.
    final head = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (name != null)
          Text(
            name,
            style: t.body,
            maxLines: 1,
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
        const SizedBox(height: DashSpace.xs),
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
              DashRollingText('${status.progressPercent}%', style: t.monoValue),
            ],
          ],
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
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // The badge hangs off the cover's corner, and the stack is as big as
              // the two together: a hit test stops at the stack's own edge, so a
              // badge outside it could not be tapped on its rim.
              Stack(
                children: [
                  Padding(
                    padding: const EdgeInsetsDirectional.only(
                      end: DashSpace.xs,
                      bottom: DashSpace.xs,
                    ),
                    child: _CoverThumbnail(
                      coverUrl: status.isCalibration ? null : status.coverUrl,
                      size: DashSize.d48,
                    ),
                  ),
                  PositionedDirectional(
                    end: 0,
                    bottom: 0,
                    child: _AiBadge(printerId: printerId),
                  ),
                ],
              ),
              const SizedBox(width: DashSpace.md),
              Expanded(child: head),
              if (!below && !refused) ...[
                const SizedBox(width: DashSpace.sm),
                controls,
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

/// The AI failure-detection verdict as a round badge on the cover's corner: the
/// eye of [aiDetectionMetaItem] in the verdict's colour, ringed in it; a warning
/// and a failure have an icon of their own, so colour is not all that tells them
/// from "Safe". They are never nothing, and the sentence the
/// standard card prints is the badge's spoken name and what a tap shows. No
/// entry, no badge — as there is no item.
class _AiBadge extends ConsumerWidget {
  const _AiBadge({required this.printerId});

  final int printerId;

  static const _size = DashSize.d24;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final detection = ref.watch(aiDetectionForProvider(printerId));
    final pause = ref.watch(detectionPauseProvider(printerId));
    final item = aiDetectionMetaItem(context, l10n, detection);
    if (item == null) return const SizedBox.shrink();
    final t = DashTokens.of(context);
    final colour = pause != null ? t.warningInk : item.color ?? t.textSecondary;
    // Colour must not be the only difference between "Safe" and "Failure": the
    // two that ask for a look have an icon of their own.
    final icon = switch (detection?.cls) {
      _ when pause != null => Icons.visibility_off_outlined,
      AiDetectionClass.warning => Icons.warning_amber_rounded,
      AiDetectionClass.failure => Icons.error_outline,
      _ => item.icon,
    };
    final sentence = item.semanticLabel ?? item.text;
    // A 48 dp target over the cover's corner, with the 24 dp badge in its own
    // corner: the sentence behind the badge (an error's reason, a score) is only
    // read by a tap, so the tap is a touch target.
    final badge = SizedBox.square(
      dimension: kMinInteractiveDimension,
      child: Align(
        alignment: AlignmentDirectional.bottomEnd,
        child: Container(
          width: _size,
          height: _size,
          decoration: BoxDecoration(
            color: t.overlaySurface,
            shape: BoxShape.circle,
            border: Border.all(color: colour, width: DashStroke.regular),
          ),
          child: Icon(icon, size: DashIcon.xs, color: colour),
        ),
      ),
    );
    if (pause != null) {
      return Semantics(
        button: true,
        label: l10n.aiDetectionPaused,
        excludeSemantics: true,
        onTap: () => openDetectionPause(context, printerId, pause),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => openDetectionPause(context, printerId, pause),
          child: badge,
        ),
      ).tagged('detection.paused');
    }
    return Semantics(
      label: sentence,
      excludeSemantics: true,
      child: Tooltip(
        message: item.tooltip ?? sentence,
        triggerMode: TooltipTriggerMode.tap,
        excludeFromSemantics: true,
        child: badge,
      ),
    );
  }
}

/// The tools in one row. Each is a 48 dp button that opens what its tile or sheet
/// opens in the standard card, so nothing is new but the place:
///
/// - light: switches it (state in the icon);
/// - fans: a sheet with the fan cells;
/// - air purifier, where one is attached: its sheet;
/// - move while idle, speed while printing (the card's own locks apply);
/// - files and camera: their screens;
/// - skip objects, while printing.
///
/// At most six without a purifier, which a 294 dp card (a 360 dp phone) holds at
/// 48 dp each; one more, or a narrower card, wraps the last onto a second row
/// rather than shrinking a target.
class _DenseTools extends ConsumerWidget {
  const _DenseTools({
    required this.printerId,
    required this.printerName,
    required this.model,
    required this.status,
    required this.printing,
    required this.canMove,
    required this.hasFans,
    required this.traits,
  });

  final int printerId;
  final String printerName;
  final String? model;
  final PrinterStatus status;
  final bool printing;
  final bool canMove;
  final bool hasFans;

  /// What the machine has and what its server can do for it.
  final PrinterTraits traits;

  /// From this many tools the row is spread over the card's width.
  static const _spreadFrom = 5;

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
      if (connected && !refused && traits.hasChamberLight)
        _ToolButton(
          id: 'controls.light',
          icon: lightOn ? Icons.lightbulb : Icons.lightbulb_outline,
          tooltip: l10n.ctrlLight,
          active: lightOn,
          toggled: lightOn,
          busy: lightBusy,
          onPressed: lightBusy
              ? null
              : () => _setChamberLight(context, ref, printerId, on: !lightOn),
        ),
      if (connected && hasFans)
        _ToolButton(
          id: 'printer.fans',
          icon: Icons.mode_fan_off_outlined,
          tooltip: l10n.ctrlFans,
          onPressed: () => dashSurfaceSheet<void>(
            context,
            builder: (_) => _FansSheet(
              status: status,
              printerId: printerId,
              traits: traits,
            ),
          ),
        ),
      if (status.airPurifier case final purifier?)
        _PurifierToolButton(printerId: printerId, purifier: purifier),
      if (connected && !refused && printing && traits.canSetSpeed)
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
              traits: traits,
            ),
          ),
        ),
      if (connected) ...[
        if (traits.canBrowseFiles)
          _ToolButton(
            id: 'printer.files',
            icon: Icons.folder_outlined,
            tooltip: l10n.pfmTooltip,
            onPressed: () => push(
              PrinterFileManagerScreen(
                printerId: printerId,
                printerName: printerName,
                traits: traits,
              ),
            ),
          ),
        CameraGate(
          printerId: printerId,
          hasCamera: traits.hasCamera,
          builder: (context, refusal) => _ToolButton(
            id: 'printer.camera',
            icon: Icons.videocam_outlined,
            tooltip: refusal ?? l10n.cameraTooltip,
            onPressed: refusal != null
                ? null
                : () => push(
                    CameraView(printerId: printerId, printerName: printerName),
                  ),
          ),
        ),
        if (printing && traits.canSkipObjects)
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

    // Five or six fill the card, so they are spread over it. No `spacing`: a
    // minimum gap would put the sixth button of a printing printer on a second
    // row on a 360 dp phone, which has 294 dp inside the card for 6 x 48. Fewer
    // sit together at the start, and are not pushed to the card's two edges.
    // As wide as the card, or `spaceBetween` has no room to spread them in. A
    // card too narrow for one row of them (split screen) sits them together
    // too: `spaceBetween` spreads each run, so two on a second row would land
    // on the two edges.
    return Padding(
      padding: const EdgeInsets.only(top: DashSpace.md),
      child: LayoutBuilder(
        builder: (context, box) => SizedBox(
          width: double.infinity,
          child:
              tools.length >= _spreadFrom &&
                  box.maxWidth >= tools.length * kMinInteractiveDimension
              ? Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  runSpacing: DashSpace.sm,
                  children: tools,
                )
              : Wrap(
                  spacing: DashSpace.sm,
                  runSpacing: DashSpace.sm,
                  children: tools,
                ),
        ),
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
    this.colours,
    this.busy = false,
    this.toggled,
  });

  /// Set on a tool that is a switch: whether it is on, for a reader. The tint
  /// says it to the eye.
  final bool? toggled;

  /// Name for the diagnostic log; the tooltip is user-facing text.
  final String id;
  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;
  final bool active;

  /// The tint and ink of a tool whose state is more than on or off.
  final (Color, Color)? colours;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final t = DashTokens.of(context);
    final (tint, fg) =
        colours ??
        (active ? (t.accentGreen, t.accentGreenInk) : (null, t.textPrimary));
    return logTag(
      id,
      Semantics(
        toggled: toggled,
        child: IconButton(
          tooltip: tooltip,
          onPressed: onPressed,
          icon: busy ? _btnSpinner : Icon(icon, size: DashIcon.md),
          style: _toolStyle(t, fg: fg, tint: tint),
        ),
      ),
    );
  }
}

ButtonStyle _toolStyle(DashTokens t, {required Color fg, Color? tint}) =>
    IconButton.styleFrom(
      backgroundColor: tint?.withValues(alpha: DashAlpha.wash) ?? t.subCard,
      foregroundColor: fg,
      disabledForegroundColor: t.textTertiary,
      fixedSize: const Size.square(kMinInteractiveDimension),
      minimumSize: const Size.square(kMinInteractiveDimension),
      padding: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(DashRadius.lg),
        side: BorderSide(
          color: tint?.withValues(alpha: DashAlpha.scrim) ?? t.subCardBorder,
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
class _FansSheet extends ConsumerWidget {
  const _FansSheet({
    required this.status,
    required this.printerId,
    required this.traits,
  });

  /// The status the sheet was opened with, for the moment the live map has no
  /// entry for this printer.
  final PrinterStatus status;
  final int printerId;
  final PrinterTraits traits;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = DashTokens.of(context);
    final l10n = AppLocalizations.of(context);
    // Live, as the standard card's cells are: a sheet that kept the status it was
    // opened with showed the old speed again as soon as the optimistic one lapsed.
    final live = ref.watch(printerStatusesProvider.select((s) => s[printerId]));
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
                  // A printer that went away has no fan speeds left to list.
                  if ((live ?? status).connected == false)
                    Padding(
                      padding: const EdgeInsets.only(top: DashSpace.md),
                      child: Text(
                        l10n.statusOffline,
                        style: t.bodyPlain.copyWith(color: t.textSecondary),
                      ),
                    )
                  else
                    _FansGrid(
                      status: live ?? status,
                      printerId: printerId,
                      traits: traits,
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
    printerName: item.printer.name,
    dense: true,
  );
}

/// Wi-Fi, the door and the smart plug, in the card's last line. The plug is a 48
/// dp button here with its power draw, and not an icon among the header's, so
/// the tools stay one row on any printer.
class _DenseFooter extends ConsumerWidget {
  const _DenseFooter({
    required this.printerId,
    required this.status,
    required this.doorSensor,
  });

  final int printerId;
  final PrinterStatus status;
  final bool doorSensor;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final figures = _infoFigures(context, status, doorSensor: doorSensor);
    final hasPlug = ref.watch(
      smartPlugsProvider.select((s) => s.plugForPrinterCard(printerId) != null),
    );
    if (figures.isEmpty && !hasPlug) return const SizedBox.shrink();
    final readings = Wrap(
      spacing: DashSpace.lg,
      runSpacing: DashSpace.sm,
      children: figures,
    );
    final plug = hasPlug
        ? _SmartPlugButton(
            printerId: printerId,
            printing: status.isPrinting,
            pill: true,
          )
        : null;
    return Padding(
      padding: const EdgeInsets.only(top: DashSpace.md),
      // At a large text size the readings and a plug with its watts do not
      // share one line, and the readings were left a sliver: the plug goes under.
      child: dashLargeText(context)
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (figures.isNotEmpty) readings,
                if (plug != null) ...[
                  if (figures.isNotEmpty) const SizedBox(height: DashSpace.sm),
                  Align(alignment: AlignmentDirectional.centerEnd, child: plug),
                ],
              ],
            )
          : Row(
              children: [
                Expanded(child: readings),
                if (plug != null) ...[
                  const SizedBox(width: DashSpace.sm),
                  plug,
                ],
              ],
            ),
    );
  }
}

/// The smart plug as a footer button: its icon, and the power draw while it is
/// on. The tooltip carries the state and the reason a dead button is dead.
///
/// Switching moves: the label grows out of the button (and shrinks away again,
/// still showing the last reading while it does) over [DashMotion.value]; the
/// icon cross-fades and the ink, the border and the dimming of a locked button
/// change over [DashMotion.tint]. The reading itself rolls its changed digits.
class _PlugPill extends StatefulWidget {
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
  State<_PlugPill> createState() => _PlugPillState();
}

class _PlugPillState extends State<_PlugPill> {
  /// The last reading there was, kept on screen while the label shrinks away.
  String? _lastLabel;

  /// A pill that appeared without a reading builds its label's growth only when
  /// the first one arrives, and that growth has to start from nothing: a tween
  /// built with only an end starts there.
  late final bool _startedOff;

  @override
  void initState() {
    super.initState();
    _startedOff = widget.label == null;
  }

  @override
  Widget build(BuildContext context) {
    final t = DashTokens.of(context);
    final radius = BorderRadius.circular(DashRadius.lg);
    final onPressed = widget.onPressed;
    _lastLabel = widget.label ?? _lastLabel;
    final tint = DashMotion.of(context, DashMotion.tint);
    // While it cannot be switched (a print, a key that may not, a monitor-only
    // plug) the icon and the border are dimmed, as the header's icon button is;
    // the power draw is a reading, and stays as readable as it was.
    final locked = onPressed == null;
    final edge = locked
        ? widget.borderColor.withValues(
            alpha: widget.borderColor.a * DashAlpha.outline,
          )
        : widget.borderColor;
    return logTag(
      'printer.smart_plug',
      Semantics(
        button: true,
        enabled: onPressed != null,
        label: widget.tooltip,
        // The `InkWell` is excluded with the rest, so the tap is named here.
        onTap: onPressed,
        excludeSemantics: true,
        child: Tooltip(
          message: widget.tooltip,
          excludeFromSemantics: true,
          child: TweenAnimationBuilder<Color?>(
            tween: ColorTween(end: edge),
            duration: tint,
            curve: DashMotion.curve,
            builder: (context, shownEdge, child) => Material(
              color: t.subCard,
              shape: RoundedRectangleBorder(
                borderRadius: radius,
                side: BorderSide(color: shownEdge!),
              ),
              child: child,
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
                  child: TweenAnimationBuilder<Color?>(
                    tween: ColorTween(end: widget.color),
                    duration: tint,
                    curve: DashMotion.curve,
                    builder: (context, ink, _) => Row(
                      mainAxisSize: MainAxisSize.min,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        // Dimmed with the border, over the same tint, when the
                        // button locks.
                        TweenAnimationBuilder<double>(
                          tween: Tween(end: locked ? DashAlpha.outline : 1),
                          duration: tint,
                          curve: DashMotion.curve,
                          builder: (context, alpha, _) => AnimatedSwitcher(
                            duration: tint,
                            child: Icon(
                              widget.icon,
                              key: ValueKey(widget.icon),
                              size: DashIcon.md,
                              color: ink!.withValues(alpha: ink.a * alpha),
                            ),
                          ),
                        ),
                        _label(t, ink!),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// The reading, which grows out of the button's width as the plug comes on
  /// and shrinks back into it as it goes off. At zero width it is not in the
  /// tree at all, so a plug that is off has no text for a finder to match (a
  /// reader hears the tooltip, the button's semantics excluding what is inside).
  Widget _label(DashTokens t, Color ink) {
    final text = _lastLabel;
    if (text == null) return const SizedBox.shrink();
    final reading = Padding(
      padding: const EdgeInsetsDirectional.only(start: DashSpace.sm),
      child: DashRollingText(text, style: t.monoValue.copyWith(color: ink)),
    );
    return TweenAnimationBuilder<double>(
      tween: Tween(
        begin: _startedOff ? 0 : 1,
        end: widget.label == null ? 0 : 1,
      ),
      duration: DashMotion.of(context, DashMotion.value),
      curve: DashMotion.enterCurve,
      child: reading,
      builder: (context, grown, child) {
        if (grown == 0) return const SizedBox.shrink();
        // Always an `Opacity` (it paints straight through at 1): a different
        // widget type under the `Align` at the end of the growth would build
        // the rolling text again and cut a roll that is still running.
        return ClipRect(
          child: Align(
            alignment: AlignmentDirectional.centerStart,
            widthFactor: grown,
            child: Opacity(opacity: grown, child: child),
          ),
        );
      },
    );
  }
}
