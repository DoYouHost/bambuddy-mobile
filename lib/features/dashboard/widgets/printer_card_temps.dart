part of 'printer_card.dart';

/// Temperature tile: the sensor's pictogram (tinted by its heat state), the
/// setpoint beside it, the current value in large mono type and a bar. The
/// chamber's drawing carries its air-duct mode (waves, snowflake, nothing).
///
/// Editable sensors (nozzle/bed always; chamber only when the model has an
/// active heater) are tappable and open [_TempControlSheet]. Setpoint and
/// airduct mode overlay the optimistic override from [controlsProvider] so a
/// just-sent change shows instantly. Read-only when control is forbidden.
///
/// The whole tile is the target and opens [_TempControlSheet]: its "Ustaw" tab
/// to set the temperature, its "Historia temperatur" tab for the chart of the
/// sensors the server keeps history for. A tile that cannot be set (read-only)
/// still opens the sheet when there is a history to show, with the chart alone.
class _GaugeTile extends ConsumerWidget {
  const _GaugeTile({
    required this.reading,
    required this.printerId,
    required this.model,
    required this.traits,
    required this.nozzleIndex,
    required this.dualNozzle,
    required this.activeExtruder,
    required this.printing,
    this.nozzle,
    this.compact = false,
    this.dense = false,
  });

  final TempReading reading;
  final int printerId;

  /// The tile of a row of three: tighter padding, see [tempGridColumns].
  final bool compact;

  /// The tile of the dense card's single row: no setpoint, smaller digits.
  final bool dense;

  /// What this tile's nozzle reports about itself, shown at the end of its
  /// sheet. Null for the other sensors and for a printer that reports none.
  final NozzleRackSlot? nozzle;
  final String? model;

  /// The chamber takes a target when the server says it has a heater; the
  /// nozzle and the bed when the provider's route can set them.
  final PrinterTraits traits;

  /// Hardware nozzle index (0=right/default, 1=left) for nozzle tiles; null for
  /// non-nozzle sensors.
  final int? nozzleIndex;

  /// True on dual-head printers — enables the nozzle switch in the sheet.
  final bool dualNozzle;

  /// Currently active extruder (0/1); drives the switch state in the sheet.
  final int? activeExtruder;

  /// Whether a print is active — the nozzle switch is disabled mid-print.
  final bool printing;

  bool get _isEditable => switch (reading.kind) {
    TempKind.nozzle => traits.canSetNozzleTemp,
    TempKind.bed => traits.canSetBedTemp,
    TempKind.chamber => traits.hasChamberHeater,
    TempKind.unknown => false,
  };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = DashTokens.of(context);
    final l10n = AppLocalizations.of(context);
    final pending = ref.watch(
      controlsProvider.select((s) => s.pendingFor(printerId)),
    );
    final forbidden = ref.watch(
      controlRefusedProvider(ControlPermission.control),
    );
    // Only the chamber gauge scales against the ceiling, so watching it on every
    // tile rebuilds nozzle and bed for nothing when the probe answers. 60 until
    // the server's version is known — see [chamberMaxTargetProvider].
    final chamberMax = reading.kind != TempKind.chamber
        ? 60
        : ref.watch(chamberMaxTargetProvider);

    final actual = reading.actual;
    // Optimistic overlay: setpoint and airduct glyph reflect a just-sent command
    // until real status catches up (see ControlsNotifier.optimisticHold).
    final target = reading.kind == TempKind.unknown
        ? reading.target
        : (pending.tempTarget(reading.raw)?.toDouble() ?? reading.target);
    // The heat state (orange = heating or holding, blue = cooling or idle)
    // colours the pictogram and nothing else on the tile. A sensor without a
    // pictogram (an unknown key) keeps the colour on its text.
    final accent = reading.gaugeColor(t, target: target);
    final airduct = reading.kind == TempKind.chamber
        ? (pending.airductHeating ?? reading.airductIsHeating)
        : reading.airductIsHeating;
    // The pictogram is the tile's only name, so it speaks it, with the duct
    // mode the chamber's drawing shows. The first of two heads is "Nozzle 1",
    // as on the controller, where its text label says the same.
    final name = tempDisplayName(reading, dualNozzle: dualNozzle, l10n: l10n);
    final spoken = [
      name,
      if (airduct != null)
        '${l10n.ctrlAirduct}: ${airduct ? l10n.ctrlAirductHeating : l10n.ctrlAirductCooling}',
    ].join(', ');
    final pictured = reading.kind != TempKind.unknown;

    final editable = _isEditable && !forbidden;
    // Shown until the server says otherwise (see the latch): a tab that
    // appeared once the version landed would shift the sheet under the thumb.
    final hasHistory =
        _heaterHistoryKinds.contains(reading.raw) &&
        ref.watch(heaterHistorySupportedProvider).orFalse;

    final tile = _TempTileFace(
      label: reading.label(l10n),
      target: target,
      accent: accent,
      targetInk: reading.gaugeInk(t, target: target),
      actual: actual,
      fraction: actual == null ? 0 : actual / reading.gaugeMax(chamberMax),
      pictogram: pictured
          ? TempGlyph(
              kind: reading.kind,
              color: reading.gaugeInk(t, target: target),
              airductIsHeating: airduct,
              semanticLabel: spoken,
            )
          : null,
      pictogramTag: tempGlyphTag(reading, dualNozzle: dualNozzle, l10n: l10n),
      compact: compact || dense,
      dense: dense,
    );

    if (!editable && !hasHistory) return tile;

    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(DashRadius.lg),
      clipBehavior: Clip.antiAlias,
      child: logTag(
        // Per sensor, under the same name the WebSocket frame uses for it
        // (`nozzle_2`, `bed`, …): one shared tag could not say which tile was
        // tapped, and on a dual-head printer that is the whole question.
        reading.logId,
        InkWell(
          onTap: () => _openSheet(
            context,
            target?.round() ?? 0,
            editable: editable,
            hasHistory: hasHistory,
          ),
          child: tile,
        ),
      ),
    );
  }

  void _openSheet(
    BuildContext context,
    int initialTarget, {
    required bool editable,
    required bool hasHistory,
  }) {
    dashSurfaceSheet<void>(
      context,
      builder: (_) => _TempControlSheet(
        printerId: printerId,
        reading: reading,
        model: model,
        nozzleIndex: nozzleIndex ?? 0,
        initialTarget: initialTarget,
        dualNozzle: dualNozzle,
        activeExtruder: activeExtruder,
        printing: printing,
        editable: editable,
        hasHistory: hasHistory,
        nozzle: nozzle,
      ),
    );
  }
}

/// What a temperature tile shows: the sensor's name and the setpoint on one
/// line, the reading in large digits under them, and a bar. The name is the
/// [pictogram] where the sensor has one, otherwise the [label] as text.
/// [fraction] is clamped here.
///
/// With a [pictogram] the heat colour is on the pictogram alone; the setpoint,
/// the digits and the bar stay neutral. Without one (an unknown sensor)
/// [accent] and [targetInk] colour the setpoint and the bar.
class _TempTileFace extends StatelessWidget {
  const _TempTileFace({
    required this.label,
    required this.target,
    required this.accent,
    required this.targetInk,
    required this.actual,
    required this.fraction,
    this.pictogram,
    this.pictogramTag,
    this.compact = false,
    this.dense = false,
    this.glyph,
    this.glyphColor,
    this.glyphLabel,
  });

  final String label;
  final double? target;
  final Color accent;
  final Color targetInk;
  final double? actual;
  final double fraction;

  /// The sensor's drawing, already tinted by the caller.
  final Widget? pictogram;

  /// The mark beside the pictogram: L or R on two heads, a rack position.
  final String? pictogramTag;

  /// Tighter padding for the tile of a row of three.
  final bool compact;

  /// The tile of the dense card's single row. The setpoint is left to the
  /// sheet a tap opens: four across leave no room for it beside the name, and
  /// the heat state is already the pictogram's colour.
  final bool dense;

  /// A glyph before the digits (the Panda Breath's offline cloud).
  final IconData? glyph;

  /// [accent] when null.
  final Color? glyphColor;

  /// The glyph's accessible name, for one that says something the digits do
  /// not (an offline heater shows a dash).
  final String? glyphLabel;

  @override
  Widget build(BuildContext context) {
    final t = DashTokens.of(context);
    final target = this.target;
    final hasTarget = target != null && target > 0;
    final actual = this.actual;
    final pictogram = this.pictogram;
    final neutral = pictogram != null;
    if (dense) {
      return Container(
        padding: const EdgeInsets.all(DashSpace.sm),
        decoration: t.subCardBox(DashRadius.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            // The sensor's drawing, or its name where it has none (an unknown
            // key), as the standard tile does.
            if (pictogram == null)
              Text(
                label.toUpperCase(),
                style: t.caption,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              )
            else
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  pictogram,
                  if (pictogramTag case final tag?) ...[
                    const SizedBox(width: DashSpace.xs),
                    ExcludeSemantics(child: Text(tag, style: t.monoLabel)),
                  ],
                ],
              ),
            const SizedBox(height: DashSpace.xs),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                // The Panda Breath's offline cloud, which says what a dash alone
                // would not.
                if (glyph != null) ...[
                  Icon(
                    glyph,
                    size: DashIcon.sm,
                    color: glyphColor ?? accent,
                    semanticLabel: glyphLabel,
                  ),
                  const SizedBox(width: DashSpace.xs),
                ],
                DashRollingText(
                  actual == null ? '—' : '${actual.toStringAsFixed(0)}°',
                  style: t.monoTitle,
                ),
              ],
            ),
            const SizedBox(height: DashSpace.xs),
            ExcludeSemantics(
              child: DashProgressBar(
                value: fraction.clamp(0.0, 1.0),
                height: DashBar.thin,
                color: t.textSecondary,
              ),
            ),
          ],
        ),
      );
    }
    return Container(
      padding: EdgeInsets.all(compact ? DashSpace.sm : DashSpace.md),
      decoration: t.subCardBox(DashRadius.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          // Name left, setpoint right on the same line: the digits keep a row
          // of their own below, and the tile loses a line of height.
          Row(
            children: [
              Expanded(
                child: pictogram == null
                    ? Text(
                        label.toUpperCase(),
                        style: t.caption,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      )
                    : Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            pictogram,
                            if (pictogramTag case final tag?) ...[
                              const SizedBox(width: DashSpace.xs),
                              // The pictogram already speaks the full name.
                              ExcludeSemantics(
                                child: Text(tag, style: t.monoLabel),
                              ),
                            ],
                          ],
                        ),
                      ),
              ),
              const SizedBox(width: DashSpace.xs),
              // The setpoint: an arrow and the number, "-" when none is set.
              Icon(
                Icons.arrow_forward,
                size: DashIcon.xs,
                color: hasTarget
                    ? (neutral ? t.textSecondary : accent)
                    : t.textTertiary,
              ),
              const SizedBox(width: DashSpace.xs),
              Text(
                hasTarget ? '${target.toStringAsFixed(0)}°' : '-',
                style: t.micro.copyWith(
                  color: hasTarget
                      ? (neutral ? t.textSecondary : targetInk)
                      : t.textTertiary,
                  fontFamily: DashTokens.fontMono,
                ),
              ),
            ],
          ),
          const SizedBox(height: DashSpace.sm),
          // The digits own their row: nothing sits beside them, so they keep
          // their full size at every text size (the grid goes to one column when
          // they or the name line would not fit, see [tempGridColumns]).
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (glyph != null) ...[
                Icon(
                  glyph,
                  size: DashIcon.md,
                  color: glyphColor ?? accent,
                  semanticLabel: glyphLabel,
                ),
                const SizedBox(width: DashSpace.xs),
              ],
              DashRollingText(
                actual == null ? '—' : '${actual.toStringAsFixed(0)}°',
                style: t.monoDisplay.copyWith(height: 1.0),
              ),
            ],
          ),
          const SizedBox(height: DashSpace.sm),
          ExcludeSemantics(
            child: DashProgressBar(
              value: fraction.clamp(0.0, 1.0),
              height: DashBar.thin,
              color: neutral ? t.textSecondary : accent,
            ),
          ),
        ],
      ),
    );
  }
}

/// Sensor keys the server records history for — bambuddy's own `VALID_KINDS`
/// (`printer_sensor_history.py`). A key outside this set gets no history tab:
/// the endpoint would answer with an empty series for it.
const _heaterHistoryKinds = {'nozzle', 'nozzle_2', 'bed', 'chamber'};

/// What the status pill says for a printer the card does not show as offline:
/// the server's own state, or a word for its absence.
String _stateChipLabel(AppLocalizations l10n, PrinterStatus? status) {
  if (status == null) return l10n.statusUnavailable;
  if (status.shownPreheat case final preheat?) {
    return preheatStageLabel(l10n, preheat);
  }
  return status.state ??
      ((status.connected ?? false) ? l10n.online : l10n.offline);
}

/// Status pill in the card header ("IDLE", "RUNNING", "OFFLINE"). Connected →
/// green; offline → red tinted with a vivid border.
///
/// [offline] is the only thing that decides the paint, so it must be passed
/// wherever the printer is unreachable — including the window in which the card
/// still shows its body (see the grace period in `PrinterCard`). A chip that
/// took "connected" as a hint and painted green anyway is how an OFFLINE label
/// ended up in the green pill.
class _StateChip extends StatelessWidget {
  const _StateChip({
    required this.label,
    this.offline = false,
    this.heating = false,
  });

  final String label;
  final bool offline;

  /// A queue job is preheating the printer (#3839).
  final bool heating;

  @override
  Widget build(BuildContext context) {
    final t = DashTokens.of(context);
    final scheme = Theme.of(context).colorScheme;
    final Color bg;
    final Color fg;
    final BoxBorder? border;
    if (offline) {
      bg = scheme.error.withValues(alpha: DashAlpha.wash);
      fg = scheme.error;
      border = Border.all(color: scheme.error, width: DashStroke.regular);
    } else if (heating) {
      bg = t.accentOrange.withValues(alpha: DashAlpha.wash);
      fg = t.accentOrangeInk;
      border = null;
    } else {
      bg = t.accentGreen.withValues(alpha: DashAlpha.wash);
      fg = t.accentGreenInk;
      border = null;
    }
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: DashSpace.md,
        vertical: DashSpace.sm,
      ),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(DashRadius.lg),
        border: border,
      ),
      child: Text(
        label.toUpperCase(),
        maxLines: 1,
        softWrap: false,
        overflow: TextOverflow.ellipsis,
        style: t.pillText(fg),
      ),
    );
  }
}

/// Bottom sheet of a temperature tile. Its "Ustaw" tab sets the sensor's target
/// temperature: a slider with fine −/+ steppers, plus Off/Set. Its "Historia
/// temperatur" tab draws the sensor's history ([HeaterHistoryPanel]); the tabs
/// are there only when both exist, and a tile that cannot be set opens the
/// history alone. For the chamber on airduct-capable models it also
/// exposes a cooling/heating flap toggle, applied immediately (its own command).
/// Applying a target closes the sheet — the optimistic setpoint shows on the
/// gauge right away (see [_GaugeTile]).
class _TempControlSheet extends ConsumerStatefulWidget {
  const _TempControlSheet({
    required this.printerId,
    required this.reading,
    required this.model,
    required this.nozzleIndex,
    required this.initialTarget,
    required this.dualNozzle,
    required this.activeExtruder,
    required this.printing,
    required this.editable,
    required this.hasHistory,
    this.nozzle,
  });

  /// The nozzle's own figures, for a nozzle sheet.
  final NozzleRackSlot? nozzle;

  final int printerId;
  final TempReading reading;
  final String? model;
  final int nozzleIndex;
  final int initialTarget;
  final bool dualNozzle;
  final int? activeExtruder;
  final bool printing;

  /// Whether the temperature can be set from here (not read-only, not refused).
  final bool editable;

  /// Whether the server keeps a history for this sensor and this session may
  /// read it.
  final bool hasHistory;

  @override
  ConsumerState<_TempControlSheet> createState() => _TempControlSheetState();
}

class _TempControlSheetState extends ConsumerState<_TempControlSheet>
    with SingleTickerProviderStateMixin {
  /// The server's chamber ceiling — 60 until the version is known, so it is
  /// watched: a sheet opened in the first moments of a cold start would
  /// otherwise keep the lower ceiling for its whole life.
  int get _chamberMax => ref.watch(chamberMaxTargetProvider);

  /// Not clamped: a target set elsewhere above this sheet's range (65 °C while
  /// the ceiling still reads 60, a nozzle above 300) is the printer's current
  /// setting, and applying the sheet untouched must not lower it.
  late int _target = widget.initialTarget;
  late bool? _airductHeating = widget.reading.airductIsHeating;
  bool _busy = false;

  /// Nozzle we're switching to, until the live status confirms it. While set
  /// (and not yet reflected) the switch shows a spinner and is locked.
  int? _switchingTo;

  TempReading get _reading => widget.reading;

  /// Two tabs when the sheet can both set and show history; otherwise unused.
  late final TabController _tabs = TabController(length: 2, vsync: this)
    ..addListener(() {
      if (mounted) setState(() {});
    });

  bool get _tabbed => widget.editable && widget.hasHistory;

  /// The history is on screen: its tab is picked, or it is all the sheet has.
  bool get _showHistory => !widget.editable || (_tabbed && _tabs.index == 1);

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  Future<void> _apply(int target) async {
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    final l10n = AppLocalizations.of(context);
    setState(() => _busy = true);
    try {
      final notifier = ref.read(controlsProvider.notifier);
      final result = switch (_reading.kind) {
        TempKind.nozzle => await notifier.setNozzleTemp(
          widget.printerId,
          _reading.raw,
          target,
          nozzle: widget.nozzleIndex,
        ),
        TempKind.bed => await notifier.setBedTemp(widget.printerId, target),
        TempKind.chamber => await notifier.setChamberTemp(
          widget.printerId,
          target,
        ),
        TempKind.unknown => ActionOutcome.ok,
      };
      if (!mounted) return;
      navigator.pop();
      snackOutcome(messenger, result, l10n);
    } catch (_) {
      if (mounted) setState(() => _busy = false);
      rethrow;
    }
  }

  Future<void> _setAirduct(bool heating) async {
    final messenger = ScaffoldMessenger.of(context);
    final l10n = AppLocalizations.of(context);
    final previous = _airductHeating;
    setState(() => _airductHeating = heating);
    final result = await ref
        .read(controlsProvider.notifier)
        .setAirduct(widget.printerId, heating: heating);
    if (!mounted) return;
    final failure = result.messageFor(l10n);
    if (failure != null) {
      setState(() => _airductHeating = previous); // revert on failure
      messenger.snack(failure, clearQueue: true);
    }
  }

  /// Make this nozzle the active extruder (dual-head only). Keeps the sheet
  /// open so the user can also set its temperature; state is optimistic.
  Future<void> _switchNozzle() async {
    final messenger = ScaffoldMessenger.of(context);
    final l10n = AppLocalizations.of(context);
    setState(() => _switchingTo = widget.nozzleIndex);
    final result = await ref
        .read(controlsProvider.notifier)
        .setExtruder(widget.printerId, widget.nozzleIndex);
    if (!mounted) return;
    final failure = result.messageFor(l10n);
    if (failure == null) return; // keep locked until live confirms
    setState(() => _switchingTo = null); // command failed — release the lock
    messenger.snack(failure, clearQueue: true);
  }

  /// Active-extruder control shown in the nozzle sheet on dual-head printers:
  /// a compact tag when this nozzle is already active, else an "Activate"
  /// button that selects it.
  Widget _nozzleSwitch(
    DashTokens t,
    AppLocalizations l10n, {
    required bool isActive,
    required bool busy,
    required bool enabled,
  }) {
    if (isActive) {
      return logTag(
        'sheet.temperature',
        Row(
          children: [
            Icon(
              Icons.check_circle,
              size: DashIcon.sm,
              color: t.accentGreenInk,
            ),
            const SizedBox(width: DashSpace.sm),
            Text(
              l10n.ctrlNozzleActive,
              style: t.label.copyWith(color: t.accentGreenInk),
            ),
          ],
        ),
      );
    }
    return Align(
      alignment: Alignment.centerLeft,
      child: Material(
        color: t.subCard,
        borderRadius: BorderRadius.circular(DashRadius.md),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: enabled ? _switchNozzle : null,
          child: Container(
            constraints: const BoxConstraints(
              minHeight: kMinInteractiveDimension,
            ),
            padding: const EdgeInsets.symmetric(horizontal: DashSpace.md),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(DashRadius.md),
              border: Border.all(color: t.subCardBorder),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                busy
                    ? const DashSpinner(size: DashSize.d16)
                    : Icon(
                        Icons.swap_horiz,
                        size: DashIcon.sm,
                        color: enabled ? t.textPrimary : t.textTertiary,
                      ),
                const SizedBox(width: DashSpace.sm),
                Text(
                  l10n.ctrlActivate,
                  style: t.bodyBold.copyWith(
                    color: enabled ? t.textPrimary : t.textTertiary,
                  ),
                ),
              ],
            ),
          ),
        ).tagged('printer.switch_nozzle'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = DashTokens.of(context);
    final l10n = AppLocalizations.of(context);
    final max = _reading.maxTarget(_chamberMax);
    final showAirduct =
        _reading.kind == TempKind.chamber && supportsAirduct(widget.model);
    // Nozzle switch (dual-head only): the active extruder comes from LIVE
    // status (poll/WS), so the lock persists through the physical switch.
    final showNozzleSwitch =
        _reading.kind == TempKind.nozzle && widget.dualNozzle;
    final liveExtruder =
        ref.watch(
          printerStatusesProvider.select(
            (m) => m[widget.printerId]?.activeExtruder,
          ),
        ) ??
        widget.activeExtruder;
    // Confirmed once live status reports the requested nozzle — release the
    // lock (post-frame to avoid setState during build).
    if (_switchingTo != null && liveExtruder == _switchingTo) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) setState(() => _switchingTo = null);
      });
    }
    final switching =
        _switchingTo == widget.nozzleIndex &&
        liveExtruder != widget.nozzleIndex;
    final isActiveNozzle = liveExtruder == widget.nozzleIndex;
    // With the airduct in Cooling, M141 does nothing, so a chamber target can
    // only be set once the flap is switched to Heating.
    final chamberGated = _reading.kind == TempKind.chamber && showAirduct;
    final tempEnabled = !chamberGated || (_airductHeating ?? false);

    return FittedSheetSurface(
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
            if (_tabbed) ...[
              TabBar(
                controller: _tabs,
                labelColor: t.accentInk,
                unselectedLabelColor: t.textSecondary,
                indicatorColor: t.accent,
                dividerColor: t.subCardBorder,
                tabs: [
                  Tab(child: logTag('temperature.tab_set', Text(l10n.ctrlSet))),
                  Tab(
                    child: logTag(
                      'temperature.tab_history',
                      Text(l10n.heaterHistoryTitle),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: DashSpace.lg),
            ],
            Row(
              children: [
                // The heat state tints the pictogram only, as on the tile; the
                // name beside it is text, so the drawing is left unspoken.
                TempGlyph(
                  kind: _reading.kind,
                  color: _reading.gaugeInk(t, target: _target.toDouble()),
                  airductIsHeating: _reading.kind == TempKind.chamber
                      ? _airductHeating
                      : null,
                ),
                const SizedBox(width: DashSpace.sm),
                Text(
                  tempDisplayName(
                    _reading,
                    dualNozzle: widget.dualNozzle,
                    l10n: l10n,
                  ),
                  style: t.titleLg,
                ),
                const Spacer(),
                Text(
                  _reading.actual == null
                      ? '—'
                      : '${_reading.actual!.toStringAsFixed(0)}°',
                  style: t.monoTitle.copyWith(
                    fontWeight: DashWeight.regular,
                    color: t.textSecondary,
                  ),
                ),
              ],
            ),
            if (_showHistory) ...[
              const SizedBox(height: DashSpace.lg),
              HeaterHistoryPanel(
                printerId: widget.printerId,
                kind: _reading.raw,
              ),
            ] else ...[
              if (showNozzleSwitch) ...[
                const SizedBox(height: DashSpace.md),
                _nozzleSwitch(
                  t,
                  l10n,
                  isActive: isActiveNozzle,
                  busy: switching,
                  enabled: !widget.printing && !switching,
                ),
              ],
              const SizedBox(height: DashSpace.lg),
              // Dim + block the target editor when a chamber target can't
              // take effect (airduct not in Heating).
              _HeldWhen(
                held: !tempEnabled,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _TargetNumeral(
                      _target == 0 ? l10n.ctrlOff : '$_target°',
                      color: t.textPrimary,
                    ),
                    const SizedBox(height: DashSpace.sm),
                    _StepSlider(
                      value: _target,
                      max: max,
                      activeColor: t.accent,
                      onChanged: (v) => setState(() => _target = v),
                      presets: _reading.presets(_chamberMax),
                      presetLabel: (p) => '$p°',
                      idFor: (part) => 'temperature.$part',
                      lessLabel: '−1°',
                      moreLabel: '+1°',
                    ),
                  ],
                ),
              ),
              if (showAirduct) ...[
                const SizedBox(height: DashSpace.md),
                _AirductToggle(
                  heating: _airductHeating,
                  onChanged: _busy ? null : _setAirduct,
                ),
              ],
              const SizedBox(height: DashSpace.xl),
              Row(
                children: [
                  Expanded(
                    child: _SheetButton(
                      label: l10n.ctrlOff,
                      id: 'temperature.off',
                      onTap: _busy ? null : () => _apply(0),
                    ),
                  ),
                  const SizedBox(width: DashSpace.md),
                  Expanded(
                    child: _SheetButton(
                      label: l10n.ctrlSet,
                      id: 'temperature.set',
                      filled: true,
                      busy: _busy,
                      onTap: (_busy || !tempEnabled)
                          ? null
                          : () => _apply(_target),
                    ),
                  ),
                ],
              ),
            ],
            if (_reading.kind == TempKind.nozzle && widget.nozzle != null)
              _NozzleSection(widget.nozzle!),
          ],
        ),
      ),
    );
  }
}

/// Quick-pick temperature preset pill. Selected when it matches the current
/// slider target — highlighted with the accent green, otherwise a dark pill.
class _PresetChip extends StatelessWidget {
  const _PresetChip({
    required this.label,
    required this.selected,
    required this.id,
    required this.onTap,
    this.mono = true,
  });

  final String label;

  /// Mono for a number; a word (a mode name) takes the body face.
  final bool mono;

  /// Diagnostic identifier — see [_SheetButton.id]. The chips of the
  /// temperature, fan, drying and movement sheets are the same widget.
  final String id;

  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final t = DashTokens.of(context);
    final fg = selected ? t.accentGreenInk : t.textPrimary;
    return Material(
      color: selected
          ? t.accentGreen.withValues(alpha: DashAlpha.wash)
          : t.subCard,
      borderRadius: BorderRadius.circular(DashRadius.md),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            minHeight: kMinInteractiveDimension,
          ),
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(DashRadius.md),
              border: Border.all(
                color: selected
                    ? t.accentGreen.withValues(alpha: DashAlpha.scrim)
                    : t.subCardBorder,
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: DashSpace.lg),
              // widthFactor keeps the pill as wide as its label; the minimum
              // height is only for the touch target.
              child: Center(
                widthFactor: 1,
                child: Text(
                  label,
                  style: (mono ? t.monoValue : t.bodyBold).copyWith(color: fg),
                ),
              ),
            ),
          ),
        ),
        // Which chip is the current one is otherwise painted and nothing else:
        // a reader would announce seven identical buttons.
      ).tagged(id, selected: selected),
    );
  }
}

/// Round −/+ button flanking the target slider.
class _StepButton extends StatelessWidget {
  const _StepButton({
    required this.icon,
    required this.id,
    required this.label,
    required this.onTap,
  });

  final IconData icon;

  /// The accessible name: a minus or a plus beside a slider says nothing alone.
  /// The step and its unit, as the controller's buttons spell it.
  final String label;

  /// Diagnostic identifier. Required for the same reason as on [_SheetButton]:
  /// this button is shared by the temperature, fan and drying sheets, and a tag
  /// baked into the widget made every one of them log as the temperature's.
  final String id;

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = DashTokens.of(context);
    return Material(
      color: t.subCard,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(DashRadius.md),
        side: BorderSide(color: t.subCardBorder),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: SizedBox.square(
          dimension: kMinInteractiveDimension,
          child: Icon(
            icon,
            size: DashIcon.md,
            color: t.textPrimary,
            semanticLabel: label,
          ),
        ),
      ).tagged(id),
    );
  }
}

/// Cooling/Heating segmented toggle for the chamber airduct flap.
class _AirductToggle extends StatelessWidget {
  const _AirductToggle({required this.heating, required this.onChanged});

  final bool? heating;
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) {
    final t = DashTokens.of(context);
    final l10n = AppLocalizations.of(context);
    return BesideOrBelow(
      label: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.air, size: DashIcon.sm, color: t.textSecondary),
          const SizedBox(width: DashSpace.sm),
          Text(
            l10n.ctrlAirduct,
            style: t.body.copyWith(color: t.textSecondary),
          ),
        ],
      ),
      control: SegmentedButton<bool>(
        showSelectedIcon: false,
        segments: [
          ButtonSegment(
            value: false,
            icon: const Icon(Icons.ac_unit, size: DashIcon.sm),
            label: Text(l10n.ctrlAirductCooling),
          ),
          ButtonSegment(
            value: true,
            icon: const Icon(Icons.local_fire_department, size: DashIcon.sm),
            label: Text(l10n.ctrlAirductHeating),
          ),
        ],
        selected: {heating ?? false},
        onSelectionChanged: onChanged == null
            ? null
            : (s) => onChanged!(s.first),
      ).tagged('controls.airduct'),
    );
  }
}

/// Filled (primary) or outlined (secondary) action button in the temp sheet.
class _SheetButton extends StatelessWidget {
  const _SheetButton({
    required this.label,
    required this.id,
    required this.onTap,
    this.filled = false,
    this.danger = false,
    this.busy = false,
  });

  final String label;

  /// Diagnostic identifier, per button rather than per widget: "Off" and "Set"
  /// sit side by side and do opposite things, and a shared tag made the log
  /// claim a cancelled heat-up was the user applying a temperature.
  final String id;

  final VoidCallback? onTap;
  final bool filled;

  /// A button that ends something (Stop), in the danger colour.
  final bool danger;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final t = DashTokens.of(context);
    final fg = danger
        ? t.dangerInk
        : filled
        ? t.accentGreenInk
        : t.textPrimary;
    return Material(
      color: danger
          ? t.danger.withValues(alpha: DashAlpha.wash)
          : filled
          ? t.accentGreen.withValues(alpha: DashAlpha.wash)
          : t.subCard,
      borderRadius: BorderRadius.circular(DashRadius.lg),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(
            minHeight: kMinInteractiveDimension,
          ),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(DashRadius.lg),
            border: Border.all(
              color: danger
                  ? t.danger.withValues(alpha: DashAlpha.scrim)
                  : filled
                  ? t.accentGreen.withValues(alpha: DashAlpha.scrim)
                  : t.subCardBorder,
            ),
          ),
          alignment: Alignment.center,
          child: busy
              ? const DashSpinner()
              : Text(label, style: t.titleSm.copyWith(color: fg)),
        ),
      ).tagged(id),
    );
  }
}
