part of 'printer_card.dart';

/// Bottom sheet to start, change and stop AMS drying for one unit.
///
/// Idle it shows the dryer's slots with what the server's drying plan gives each
/// spool (#3892), then the filament, temperature and duration pickers, which
/// start from the plan, and a pinned Start. While a cycle runs it shows the time
/// left, the readings and Change | Stop; Change opens the pickers again with a
/// Restart, which stops the cycle and starts the new one. A server before the
/// plan gets the sheet it always had, with no slots and no error line.
class _DryingSheet extends ConsumerStatefulWidget {
  const _DryingSheet({
    required this.printerId,
    required this.amsId,
    required this.amsLabel,
    required this.unit,
  });

  final int printerId;
  final int amsId;
  final String amsLabel;

  /// The unit as it was when the sheet opened; the live one is read from the
  /// printer's status, so the time left and the trays follow the printer.
  final AmsUnit unit;

  @override
  ConsumerState<_DryingSheet> createState() => _DryingSheetState();
}

/// How long a restart waits for the AMS to finish stopping the old cycle before
/// it gives up without starting the new one (`DRYING_RESTART_POLLS`).
const _restartPolls = 15;
const _restartPollEvery = Duration(seconds: 1);

/// A spool dried within this long is marked on its row: a week covers "dried it
/// on the weekend, am I drying it again?" (`RECENTLY_DRIED_DAYS`).
const _recentlyDried = Duration(days: 7);

class _DryingSheetState extends ConsumerState<_DryingSheet> {
  static const _durationPresets = [4, 6, 8, 12];

  String _filament = 'PLA';
  int _temp = 55;
  int _hours = 4;
  bool _busy = false;

  /// The table the pickers seed from — the server's own, or the bundled
  /// fallback until its settings have arrived.
  Map<String, DryPreset> _presets = defaultDryingPresets;

  /// Whether anything here has been chosen by hand. The server's table can land
  /// after this sheet opened — on a cold start it usually does — and it is
  /// adopted then, but only while this is false: a table arriving under the
  /// user's finger must not move a temperature they have just set.
  bool _touched = false;

  /// Which pickers the user has set by hand, by name. The plan can arrive after
  /// the sheet opened and when a tray changes under it, and re-seeds only the
  /// ones not in here.
  final _edited = <String>{};

  DryStartMode _startMode = DryStartMode.now;
  int _delayMinutes = 60;

  /// Chosen in [DryStartMode.atTime]; null until the picker has run once.
  DateTime? _startAt;

  /// The settings of a running cycle, opened with Change. The cycle keeps
  /// running until Restart.
  bool _changing = false;

  /// Whether the pickers are those of a running cycle (Change). They are only
  /// while it runs, or a restart is under way or has just been refused: a cycle
  /// that ends under them turns the sheet back into a plain start
  /// (`dryingInChangeView`).
  bool _inChange(AmsUnit unit) =>
      _changing && (unit.isDrying || _busy || _restartRefused);

  /// The switch: turn the unit's spools during the cycle. What is sent is
  /// [_rotating], which also needs the unit's spools to be free to turn.
  bool _rotate = false;

  /// The slot rows are folded into one line until it is tapped.
  bool _slotsOpen = false;

  /// Why the last Restart sent nothing; shown under the pickers.
  bool _restartRefused = false;

  /// AMS-HT tops out at 85 °C; AMS 2 Pro at 65 °C.
  bool get _isHt => widget.unit.isHtDryModule;
  int get _maxTemp => dryingMaxTemp(ht: _isHt);
  List<int> get _tempPresets =>
      _isHt ? const [45, 65, 75, 85] : const [45, 55, 65];

  @override
  void initState() {
    super.initState();
    // Directly, not through `setState`: this runs before the first build.
    _adopt(ref.read(dryingPresetsProvider));
  }

  /// Not drying and not winding down: the state a start can be sent from.
  static bool _isIdle(AmsUnit unit) =>
      (unit.dryTime ?? 0) == 0 && (unit.dryStatus ?? 0) == 0;

  /// The unit as the printer reports it now; what the sheet opened with when
  /// the printer has dropped off.
  AmsUnit _liveOf(ProviderContainer providers) {
    for (final unit
        in providers.read(printerStatusesProvider)[widget.printerId]?.ams ??
            const <AmsUnit>[]) {
      if (unit.id == widget.amsId) return unit;
    }
    return widget.unit;
  }

  /// The material the sheet opens on, as the web's drying popover picks it:
  /// the first loaded tray, and on an AMS 3H the first in its dryer's slots,
  /// the only ones it dries (`openDryingPopover`).
  String? get _seedType {
    final unit = widget.unit;
    final trays = unit.trays ?? const <AmsTray>[];
    // An AMS 3H that has not said which slots its dryer heats has no spool to
    // open on: the others are not dried, and would name the filament.
    if (unit.isAms3h && unit.dryerSlots.isEmpty) return null;
    final dryer = unit.isAms3h ? unit.dryerSlots : const <int>[];
    for (final (i, tray) in trays.indexed) {
      if (dryer.isNotEmpty && !dryer.contains(unit.slotAt(i))) continue;
      final type = tray.trayType;
      if (type != null && type.isNotEmpty) return type;
    }
    return null;
  }

  /// Takes [presets] as the table to seed from, and re-seeds the pickers.
  void _adopt(Map<String, DryPreset> presets) {
    _presets = presets;
    _filament = dryingPresetKey(_seedType, presets);
    // A table the server configured need not contain PLA — open on the first
    // filament it does have, so the dropdown always has its own value in it.
    if (!_presets.containsKey(_filament)) {
      _filament = _presets.keys.firstOrNull ?? _filament;
    }
    _applyFilament(_filament);
  }

  /// Selecting a filament sets the recommended temp + duration for this AMS
  /// module type (AMS 2 Pro vs AMS-HT). The user can still fine-tune the
  /// sliders. Callers own the `setState`, because two of them also have to
  /// record that the choice was the user's.
  ///
  /// A preset above what the module can reach is clamped rather than offered:
  /// the server validates 45-85 °C whatever the module is, while an AMS 2 Pro
  /// stops at 65, so a table configured for AMS-HT must not send a temperature
  /// this hardware cannot hold.
  void _applyFilament(String filament) {
    final p = _presets[filament];
    _filament = filament;
    if (p != null) {
      _temp = (_isHt ? p.htTemp : p.temp).clamp(dryingMinTemp, _maxTemp);
      _hours = (_isHt ? p.htHours : p.hours).clamp(1, 24);
    }
  }

  /// Starts the pickers from the server's plan, except the ones the user has set
  /// by hand in this open (`dryingPlan` effect, `PrintersPage.tsx`).
  void _seedFrom(DryingPlan plan) {
    final seed = dryingSeedOf(plan, maxTemp: _maxTemp);
    if (seed.temp != null && !_edited.contains('temp')) _temp = seed.temp!;
    if (seed.hours != null && !_edited.contains('hours')) _hours = seed.hours!;
    if (seed.filament != null && !_edited.contains('filament')) {
      _filament = seed.filament!;
    }
  }

  Future<void> _run(Future<ActionOutcome> Function() action) async {
    final messenger = ScaffoldMessenger.of(context);
    final l10n = AppLocalizations.of(context);
    setState(() => _busy = true);
    final result = await action();
    if (mounted) closeOwnRoute(context);
    snackOutcome(messenger, result, l10n);
  }

  /// Hands the run to the server's scheduler instead of the printer.
  ///
  /// The sheet stays open until the server answers, and closes on the way out.
  /// The handles are still taken first, because the user can dismiss it under
  /// the request — see [detachFrom].
  Future<void> _schedule(DateTime startAfter) async {
    final l10n = AppLocalizations.of(context);
    final (:providers, :messenger) = detachFrom(context);
    final repository = providers.read(scheduledDryingRepositoryProvider);
    setState(() => _busy = true);
    try {
      await repository.create(
        printerId: widget.printerId,
        amsId: widget.amsId,
        temp: _temp,
        durationHours: _hours,
        filament: _filament,
        rotateTray: _rotating(
          _liveOf(providers),
          providers.read(printerStatusesProvider)[widget.printerId],
        ),
        startAfter: startAfter,
      );
      providers.invalidate(scheduledDryingsProvider);
      if (mounted) closeOwnRoute(context);
      messenger.snack(l10n.ctrlDryScheduled, clearQueue: true);
    } on AppApiException catch (e) {
      showApiFailure(messenger, e, l10n, action: 'drying.schedule');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  /// No `firstDate`: a run can only be scheduled forward, so today is the
  /// earliest day worth showing.
  Future<void> _pickStartAt() async {
    final picked = await pickDateTime(context, initial: _startAt);
    if (picked == null || !mounted) return;
    setState(() => _startAt = picked);
  }

  /// Stops the cycle once the user has said so: it can be twelve hours of
  /// heating and a thumb lands where it should not.
  Future<void> _stop() async {
    final l10n = AppLocalizations.of(context);
    final confirmed = await confirmDialog(
      context,
      id: 'drying.stop_confirm',
      title: l10n.ctrlDryStopTitle,
      message: l10n.ctrlDryStopBody(widget.amsLabel),
      confirmLabel: l10n.ctrlStop,
    );
    if (confirmed != true || !mounted) return;
    await _run(
      () => ref
          .read(controlsProvider.notifier)
          .stopDrying(widget.printerId, amsId: widget.amsId),
    );
  }

  /// Change on a running cycle: the pickers for a new one, over the plan, with
  /// nothing sent until Restart.
  void _change(DryingPlan? plan) => setState(() {
    _changing = true;
    _restartRefused = false;
    _startMode = DryStartMode.now;
    _edited.clear();
    if (plan != null) _seedFrom(plan);
  });

  /// Stops the running cycle, waits for the AMS to be idle, and starts the one
  /// the pickers describe. Nothing is started while the old one still winds
  /// down: the start would be accepted and the old cycle's cooling would read as
  /// the new one having begun (`restartDryingMutation`).
  ///
  /// It does not depend on the sheet staying open: once the old cycle is
  /// stopped, closing the sheet must not leave the dryer cold with the new one
  /// never started, so everything after the first `await` goes through the
  /// handles taken before it ([detachFrom]).
  Future<void> _restart() async {
    final l10n = AppLocalizations.of(context);
    final (:providers, :messenger) = detachFrom(context);
    final controls = providers.read(controlsProvider.notifier);
    final server = providers.read(serverProfileProvider);
    // The same number is another printer on another server.
    bool moved() => providers.read(serverProfileProvider) != server;
    final temp = _temp;
    final hours = _hours;
    final filament = _filament;
    final wantRotate = _rotate;
    setState(() {
      _busy = true;
      _restartRefused = false;
    });
    final stopped = await controls.stopDrying(
      widget.printerId,
      amsId: widget.amsId,
    );
    if (!stopped.isOk) {
      if (mounted) setState(() => _busy = false);
      snackOutcome(messenger, stopped, l10n);
      return;
    }
    var idle = false;
    for (var poll = 0; poll < _restartPolls && !idle && !moved(); poll++) {
      idle = _isIdle(_liveOf(providers));
      if (!idle && poll + 1 < _restartPolls) {
        await Future<void>.delayed(_restartPollEvery);
      }
    }
    if (!idle) {
      if (mounted) {
        setState(() {
          _busy = false;
          _restartRefused = true;
        });
      }
      // The sheet says it itself, unless nobody is looking at it.
      final seen = mounted && ownRouteShown(context);
      if (!seen) {
        messenger.snack(l10n.ctrlDryRestartNotIdle);
      }
      return;
    }
    // Decided now, not when Restart was tapped: a spool fed to the toolhead
    // during the wait locks the unit, and the firmware refuses a start that
    // turns them.
    final result = await controls.startDrying(
      widget.printerId,
      amsId: widget.amsId,
      temp: temp,
      duration: hours,
      filament: filament,
      rotateTray:
          wantRotate &&
          _rotating(
            _liveOf(providers),
            providers.read(printerStatusesProvider)[widget.printerId],
            wanted: true,
          ),
    );
    if (mounted) closeOwnRoute(context);
    snackOutcome(messenger, result, l10n);
  }

  @override
  Widget build(BuildContext context) {
    // The server's settings are fetched once per session and can land after
    // this sheet opened — see [_touched].
    ref.listen(dryingPresetsProvider, (_, next) {
      if (!mounted) return;
      setState(() {
        // The table is the one a later filament choice reads, hand-set or not.
        if (_touched) {
          _presets = next;
          return;
        }
        _adopt(next);
        // The plan outranks the table: one that landed first must not be
        // overwritten by a table that lands after it.
        final plan = ref.read(dryingPlanProvider(_planKey)).value;
        if (plan != null) _seedFrom(plan);
      });
    });

    final unit =
        ref.watch(
          printerStatusesProvider.select((all) {
            for (final u in all[widget.printerId]?.ams ?? const <AmsUnit>[]) {
              if (u.id == widget.amsId) return u;
            }
            return null;
          }),
        ) ??
        widget.unit;
    final printing = ref.watch(
      printerStatusesProvider.select((all) {
        final status = all[widget.printerId];
        return '${status?.state}|${[for (final t in status?.vtTray ?? const <AmsTray>[]) '${t.id}:${t.trayType}:${t.trayInfoIdx}'].join(',')}';
      }),
    );
    // A cycle that ends under its own settings turns them back into a plain
    // start, and one that begins afterwards shows as running: neither leaves
    // the sheet stuck in Change (`dryingInChangeView`).
    ref.listen(
      printerStatusesProvider.select((all) {
        for (final u in all[widget.printerId]?.ams ?? const <AmsUnit>[]) {
          if (u.id == widget.amsId) return u.isDrying;
        }
        return widget.unit.isDrying;
      }),
      (was, now) {
        if (mounted && was == true && !now && !_busy) {
          setState(() {
            _changing = false;
            _restartRefused = false;
          });
        }
      },
    );
    // A restart that gave up waiting leaves the sheet in Change, with its
    // warning. Cooling or stopping can take longer than the wait; when the
    // dryer does reach idle that is over, and the plain start is what is left.
    ref.listen(
      printerStatusesProvider.select((all) {
        for (final u in all[widget.printerId]?.ams ?? const <AmsUnit>[]) {
          if (u.id == widget.amsId) return _isIdle(u);
        }
        // No report: that says nothing about the dryer, and must not read as idle.
        return null;
      }),
      (was, now) {
        if (mounted &&
            was == false &&
            now == true &&
            !_busy &&
            _restartRefused) {
          setState(() {
            _changing = false;
            _restartRefused = false;
          });
        }
      },
    );
    final planKey = _planKey = (
      printerId: widget.printerId,
      amsId: widget.amsId,
      signature: _signature(
        unit,
        printing,
        ref.watch(assignedSpoolsProvider(widget.printerId)),
      ),
    );
    ref.listen(dryingPlanProvider(planKey), (_, next) {
      final plan = next.value;
      if (mounted && plan != null) setState(() => _seedFrom(plan));
    });
    final planAsync = ref.watch(dryingPlanProvider(planKey));
    final plan = planAsync.value;
    final planOffered = ref.watch(dryingPlanSupportedProvider).orFalse;
    final planLoading = planOffered && planAsync.isLoading;
    final planFailed = planOffered && planAsync.hasError && plan == null;

    final t = DashTokens.of(context);
    final l10n = AppLocalizations.of(context);
    final changing = _inChange(unit);
    final status = unit.isDrying && !changing;

    return logTag(
      'sheet.drying',
      FittedSheetSurface(
        // Scrollable, and `Flexible` so a short sheet still ends where its
        // content does: the slots, the pickers and the start-time row are more
        // than a 360×640 screen has room for at a large system text size. The
        // button that acts on them is pinned under the scroll, or it would be
        // the first thing to go.
        child: Flexible(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Flexible(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(
                    DashSpace.gutter,
                    DashSpace.lg,
                    DashSpace.gutter,
                    DashSpace.lg,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        children: [
                          Text(l10n.ctrlDry, style: t.titleLg),
                          const Spacer(),
                          Text(
                            widget.amsLabel,
                            style: t.body.copyWith(color: t.textSecondary),
                          ),
                        ],
                      ),
                      const SizedBox(height: DashSpace.lg),
                      // Above both bodies: it explains a running cycle nobody
                      // started just as much as it explains one about to be.
                      const _AutoDryingNote(),
                      if (status)
                        ..._runningBody(unit, plan, planKey, t, l10n)
                      else
                        ..._setupBody(
                          unit,
                          plan,
                          planKey,
                          planOffered: planOffered,
                          loading: planLoading,
                          failed: planFailed,
                          t: t,
                          l10n: l10n,
                        ),
                    ],
                  ),
                ),
              ),
              _footer(status, unit, plan, planLoading, t, l10n),
            ],
          ),
        ),
      ),
    );
  }

  /// Whether a slot of [unit] has its filament in the tube, which locks the
  /// whole unit: its spools turn as one mechanism, so one loaded slot stops all
  /// of them (`amsHasLoadedTray`). Bambu reports a tray in the tube as state 11;
  /// the active slot and each hotend's feed are asked too, since the state code
  /// differs by firmware.
  static bool _loadedInTube(AmsUnit unit, PrinterStatus? status) {
    final trays = unit.trays ?? const <AmsTray>[];
    if (trays.any((t) => t.state == 11)) return true;
    final id = unit.id;
    // A unit with no id is none of the printer's: nothing it reports names it.
    if (id == null) return false;
    final now = status?.trayNow;
    if (now != null) {
      for (final (i, _) in trays.indexed) {
        if (globalTrayId(
              amsId: id,
              trayId: unit.slotAt(i),
              amsType: unit.amsType,
            ) ==
            now) {
          return true;
        }
      }
    }
    return (status?.extruderSlots?.values ?? const <ExtruderSlot>[]).any(
      (slot) => slot.amsId == id && slot.hasFilament,
    );
  }

  /// Whether the spools are turned in the cycle that is sent: the switch is on
  /// and nothing locks them. An AMS 3H cannot turn them, so it never is.
  bool _rotating(AmsUnit unit, PrinterStatus? status, {bool? wanted}) =>
      (wanted ?? _rotate) && !unit.isAms3h && !_loadedInTube(unit, status);

  /// The key the build last asked the plan under, for a listener that fires
  /// outside it.
  late DryingPlanKey _planKey;

  /// What the plan depends on, as the web keys its query (`dryingPlanKey`): the
  /// dryer's slots and what each holds, whether the printer prints (the plan is
  /// cooler while it does), a rack's external inputs, and the spools the
  /// inventory has assigned to the unit's slots.
  String _signature(
    AmsUnit unit,
    String printerFacts,
    AssignedSpools assigned,
  ) => [
    unit.dryerSlots.join(','),
    for (final (i, tray) in (unit.trays ?? const <AmsTray>[]).indexed)
      '${tray.id}:${tray.trayType}:${tray.trayInfoIdx}:${tray.exists}:${tray.state}:${assigned.forAmsSlot(unit.id ?? 0, unit.slotAt(i))?.id}',
    printerFacts,
  ].join('|');

  /// The one row of buttons under the scroll: Start or Schedule; Change | Stop
  /// on a running cycle; Back | Restart on its settings.
  Widget _footer(
    bool status,
    AmsUnit unit,
    DryingPlan? plan,
    bool planLoading,
    DashTokens t,
    AppLocalizations l10n,
  ) {
    final Widget buttons;
    if (status) {
      buttons = Row(
        children: [
          Expanded(
            child: _SheetButton(
              label: l10n.change,
              id: 'drying.change',
              busy: false,
              onTap: _busy ? null : () => _change(plan),
            ),
          ),
          const SizedBox(width: DashSpace.md),
          Expanded(
            flex: 2,
            child: _SheetButton(
              label: l10n.ctrlStop,
              id: 'drying.stop',
              danger: true,
              busy: _busy,
              onTap: _busy ? null : _stop,
            ),
          ),
        ],
      );
    } else if (_inChange(unit)) {
      buttons = Row(
        children: [
          Expanded(
            child: _SheetButton(
              label: l10n.back,
              id: 'drying.change_back',
              busy: false,
              onTap: _busy
                  ? null
                  : () => setState(() {
                      _changing = false;
                      _restartRefused = false;
                    }),
            ),
          ),
          const SizedBox(width: DashSpace.md),
          Expanded(
            flex: 2,
            child: _SheetButton(
              label: l10n.ctrlDryRestart,
              id: 'drying.restart',
              filled: true,
              busy: _busy,
              onTap: _busy || planLoading ? null : _restart,
            ),
          ),
        ],
      );
    } else {
      // Two buttons rather than one with a chosen id: an identifier picked by
      // an expression is invisible to the scan that keeps the log's action
      // tags pointing at real controls (`action_tag_vocabulary_test`).
      buttons = _startMode == DryStartMode.now
          ? _SheetButton(
              label: l10n.ctrlDryStart,
              id: 'drying.start',
              filled: true,
              busy: _busy,
              onTap: _busy || planLoading ? null : _submit,
            )
          : _SheetButton(
              label: l10n.ctrlDrySchedule,
              id: 'drying.schedule',
              filled: true,
              busy: _busy,
              onTap: _busy || planLoading ? null : _submit,
            );
    }
    return Container(
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: t.subCardBorder)),
      ),
      padding: const EdgeInsets.fromLTRB(
        DashSpace.gutter,
        DashSpace.md,
        DashSpace.gutter,
        DashSpace.lg,
      ),
      child: buttons,
    );
  }

  /// The running cycle: time left and its length, the readings, the dryer's
  /// slots. The bar needs the cycle's length, which only a cycle started from
  /// Bambuddy has (`dry_duration_hours`); one started at the printer shows the
  /// time alone.
  List<Widget> _runningBody(
    AmsUnit unit,
    DryingPlan? plan,
    DryingPlanKey planKey,
    DashTokens t,
    AppLocalizations l10n,
  ) {
    final heat = t.accentOrangeInk;
    final left = unit.dryTime ?? 0;
    final totalHours = unit.dryDurationHours;
    final totalMinutes = totalHours == null ? null : totalHours * 60;
    // A length of zero or less has no share to draw: 0 / 0 is NaN, and the bar
    // then fails to lay out.
    final showBar =
        !unit.isDryingParked &&
        totalMinutes != null &&
        totalMinutes > 0 &&
        left <= totalMinutes;
    String degrees(num? value) => value == null ? '–' : '${value.round()}°C';
    final reading = unit.isAms3h ? unit.dryerTemp : unit.temp;
    final humidity = unit.isAms3h ? unit.dryerHumidity : unit.humidity;
    Widget stat(String label, String value, {bool end = false}) => Column(
      crossAxisAlignment: end
          ? CrossAxisAlignment.end
          : CrossAxisAlignment.start,
      children: [
        Text(label, style: t.micro.copyWith(color: t.textSecondary)),
        Text(value, style: t.bodyStrong),
      ],
    );
    return [
      if (unit.isDryingParked) ...[
        Row(
          children: [
            Icon(
              Icons.hourglass_empty,
              size: DashIcon.md,
              color: t.textTertiary,
            ),
            const SizedBox(width: DashSpace.sm),
            Expanded(
              child: Text(
                l10n.ctrlDryNotRunning,
                style: t.body.copyWith(color: t.textSecondary),
              ),
            ),
          ],
        ),
        const SizedBox(height: DashSpace.sm),
        Text(l10n.ctrlDryNotRunningHint, style: t.bodySoft),
      ] else
        Row(
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            Expanded(child: _timeLeft(left, heat, t, l10n)),
            if (showBar)
              Text(
                l10n.ctrlDryOfTotal(formatMinutes(l10n, totalMinutes)),
                style: t.micro.copyWith(color: t.textSecondary),
              ),
          ],
        ),
      if (showBar) ...[
        const SizedBox(height: DashSpace.sm),
        ClipRRect(
          borderRadius: BorderRadius.circular(DashRadius.xs),
          child: LinearProgressIndicator(
            value: ((totalMinutes - left) / totalMinutes).clamp(0.0, 1.0),
            minHeight: DashSize.d8,
            color: t.accentOrange,
            backgroundColor: t.subCard,
          ),
        ),
      ],
      const SizedBox(height: DashSpace.lg),
      Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Flexible(
            child: stat(
              [
                l10n.heaterHistoryTarget,
                if (unit.dryFilament case final f? when f.isNotEmpty) f,
              ].join(' · '),
              degrees(unit.dryTargetTemp),
            ),
          ),
          const SizedBox(width: DashSpace.md),
          stat(l10n.ctrlDryStatNow, degrees(reading)),
          const SizedBox(width: DashSpace.md),
          stat(
            l10n.amsHistoryHumidity,
            humidity == null ? '–' : '$humidity%',
            end: true,
          ),
        ],
      ),
      const SizedBox(height: DashSpace.lg),
      _DryerSlots(
        printerId: widget.printerId,
        unit: unit,
        plan: plan,
        runTemp: unit.dryTargetTemp,
        showDried: false,
        collapsible: false,
        open: true,
        onToggle: () {},
        onUseTemp: (_) {},
        header: null,
        enabled: !_busy,
        maxTemp: _maxTemp,
      ),
    ];
  }

  /// "5h 12m left", the time large and the words around it in the order the
  /// language puts them.
  Widget _timeLeft(
    int minutes,
    Color heat,
    DashTokens t,
    AppLocalizations l10n,
  ) {
    const token = '\u0000';
    final parts = l10n.ctrlDryLeft(token).split(token);
    final time = TextSpan(
      text: formatMinutes(l10n, minutes),
      style: TextStyle(
        fontFamily: DashTokens.fontMono,
        fontSize: DashFontSize.hero,
        fontWeight: DashWeight.bold,
        color: heat,
      ),
    );
    return Text.rich(
      TextSpan(
        style: t.body.copyWith(color: t.textSecondary),
        children: [
          if (parts.isNotEmpty) TextSpan(text: parts.first),
          time,
          if (parts.length > 1) TextSpan(text: parts.sublist(1).join(token)),
        ],
      ),
    );
  }

  /// "Rotate spool during drying" (the web's switch): not on an AMS 3H, which
  /// cannot turn its spools, and off, with the reason under it, while a slot is
  /// loaded to the toolhead.
  List<Widget> _rotateRow(AmsUnit unit, DashTokens t, AppLocalizations l10n) {
    if (unit.isAms3h) return const [];
    final blocked = ref.watch(
      printerStatusesProvider.select(
        (all) => _loadedInTube(unit, all[widget.printerId]),
      ),
    );
    final on = _rotate && !blocked;
    return [
      const SizedBox(height: DashSpace.sm),
      Semantics(
        toggled: on,
        enabled: !blocked,
        label: l10n.ctrlDryRotate,
        excludeSemantics: true,
        onTap: blocked || _busy
            ? null
            : () => setState(() => _rotate = !_rotate),
        child: InkWell(
          onTap: blocked || _busy
              ? null
              : () => setState(() => _rotate = !_rotate),
          borderRadius: BorderRadius.circular(DashRadius.md),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: DashSize.d48),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    l10n.ctrlDryRotate,
                    style: t.body.copyWith(
                      color: blocked ? t.textTertiary : t.textPrimary,
                    ),
                  ),
                ),
                PillSwitch(on: on, tokens: t),
              ],
            ),
          ),
        ),
      ).tagged('drying.rotate'),
      if (blocked) Text(l10n.ctrlDryRotateUnavailable, style: t.bodySoft),
    ];
  }

  List<Widget> _setupBody(
    AmsUnit unit,
    DryingPlan? plan,
    DryingPlanKey planKey, {
    required bool planOffered,
    required bool loading,
    required bool failed,
    required DashTokens t,
    required AppLocalizations l10n,
  }) {
    final showSlots = planOffered && (plan != null || loading || failed);
    return [
      if (unit.isAms3h && unit.dryerSlots.length == 2 && !showSlots) ...[
        Text(
          l10n.dryAms3hSlots(unit.dryerSlots[0] + 1, unit.dryerSlots[1] + 1),
          style: t.bodySoft,
        ),
        const SizedBox(height: DashSpace.md),
      ],
      if (showSlots) ...[
        _DryerSlots(
          printerId: widget.printerId,
          unit: unit,
          plan: plan,
          runTemp: _temp,
          showDried: true,
          collapsible: true,
          open: _slotsOpen,
          onToggle: () => setState(() => _slotsOpen = !_slotsOpen),
          onUseTemp: (temp) => setState(() {
            _touched = true;
            _edited.add('temp');
            _temp = temp.clamp(dryingMinTemp, _maxTemp);
          }),
          currentTemp: _temp,
          currentHours: _hours,
          loading: loading,
          failed: failed,
          enabled: !_busy,
          maxTemp: _maxTemp,
          header: '$_temp°C · ${l10n.ctrlDryHours(_hours)}',
        ),
        const SizedBox(height: DashSpace.lg),
      ],
      _filamentCombo(t, l10n),
      const SizedBox(height: DashSpace.lg),
      _DrySlider(
        id: 'drying.temp',
        label: l10n.ctrlDryTemp,
        lessLabel: l10n.dryTempLess,
        moreLabel: l10n.dryTempMore,
        valueText: '$_temp°',
        value: _temp,
        min: dryingMinTemp,
        max: _maxTemp,
        presets: _tempPresets,
        presetLabel: (p) => '$p°',
        onChanged: (v) => setState(() {
          _touched = true;
          _edited.add('temp');
          _temp = v;
        }),
      ),
      const SizedBox(height: DashSpace.lg),
      _DrySlider(
        id: 'drying.hours',
        label: l10n.ctrlDryDuration,
        lessLabel: l10n.dryTimeLess,
        moreLabel: l10n.dryTimeMore,
        valueText: l10n.ctrlDryHours(_hours),
        value: _hours,
        min: 1,
        max: 24,
        presets: _durationPresets,
        presetLabel: (p) => l10n.ctrlDryHours(p),
        onChanged: (v) => setState(() {
          _touched = true;
          _edited.add('hours');
          _hours = v;
        }),
      ),
      ..._rotateRow(unit, t, l10n),
      if (!_inChange(unit)) ..._startWhen(l10n),
      if (_restartRefused) ...[
        const SizedBox(height: DashSpace.lg),
        Text(
          l10n.ctrlDryRestartNotIdle,
          style: t.bodySoft.copyWith(color: t.warningInk),
        ),
      ],
    ];
  }

  /// Keyed by its value: the field takes its selection only when it is built,
  /// and the plan can name another filament after the sheet has opened.
  Widget _filamentCombo(DashTokens t, AppLocalizations l10n) =>
      KeyedSubtree(key: ValueKey(_filament), child: _filamentField(t, l10n));

  Widget _filamentField(
    DashTokens t,
    AppLocalizations l10n,
  ) => dashCombo<String>(
    context,
    id: 'drying.filament',
    initialSelection: _filament,
    menuHeight: 280,
    label: Text(l10n.ctrlDryFilament),
    textStyle: t.bodyStrong,
    // Tighter than the form chrome: this one sits inside a card, where
    // the 14 px radius and the taller field read as a second card.
    decorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: t.subCard,
      contentPadding: const EdgeInsets.symmetric(
        horizontal: DashSpace.lg,
        vertical: DashSpace.md,
      ),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(DashRadius.md),
        borderSide: BorderSide(color: t.subCardBorder),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(DashRadius.md),
        borderSide: BorderSide(color: t.subCardBorder),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(DashRadius.md),
        borderSide: BorderSide(color: t.accentGreen),
      ),
    ),
    onSelected: (v) {
      if (v == null) return;
      setState(() {
        _touched = true;
        _edited.addAll(const ['temp', 'hours', 'filament']);
        _applyFilament(v);
      });
    },
    entries: [
      // Preset keys are Bambu material names, so the pick rides in the
      // `mat` field instead of turning the identifier into content. The
      // plan's own material is offered too when the table has no row for it.
      for (final f in [
        ..._presets.keys,
        if (!_presets.containsKey(_filament)) _filament,
      ])
        DropdownMenuEntry(
          value: f,
          label: f,
          labelWidget: logTagMaterial('drying.filament_option', f, Text(f)),
        ),
    ],
  );

  /// The start-time picker, on a server that has somewhere to put a schedule.
  ///
  /// Before any answer the sheet shows nothing rather than a picker that could
  /// vanish under the user's finger; the listing behind it runs whenever a
  /// drying-capable card is built, so by the time this sheet opens it has
  /// almost always answered.
  List<Widget> _startWhen(AppLocalizations l10n) {
    // A 403 on scheduling takes the picker away while the sheet is open; the
    // mode it set has to go with it, or the button below keeps scheduling.
    ref.listen(scheduledDryingSupportedProvider, (_, next) {
      if (!next.orFalse) setState(() => _startMode = DryStartMode.now);
    });
    final offered = ref.watch(scheduledDryingSupportedProvider).orFalse;
    if (!offered) return const [];
    return [
      const SizedBox(height: DashSpace.lg),
      _DryStartPicker(
        mode: _startMode,
        delayMinutes: _delayMinutes,
        at: _startAt,
        onMode: (v) => setState(() => _startMode = v),
        onDelay: (v) => setState(() => _delayMinutes = v),
        onPickTime: _pickStartAt,
      ),
    ];
  }

  /// Start now, or schedule — one button, because the mode above it already
  /// says which of the two it is.
  void _submit() {
    final l10n = AppLocalizations.of(context);
    final start = dryingStart(
      mode: _startMode,
      delayMinutes: _delayMinutes,
      at: _startAt,
    );
    final problem = start.problem;
    if (problem != null) {
      ScaffoldMessenger.of(context).snack(switch (problem) {
        DryingStartProblem.noTimePicked => l10n.ctrlDryPickTime,
        DryingStartProblem.timeInPast => l10n.ctrlDryScheduleTimePast,
      }, clearQueue: true);
      return;
    }
    final startAfter = start.startAfter;
    if (startAfter == null) {
      _run(
        () => ref
            .read(controlsProvider.notifier)
            .startDrying(
              widget.printerId,
              amsId: widget.amsId,
              temp: _temp,
              duration: _hours,
              filament: _filament,
              rotateTray: _rotating(
                _liveOf(ProviderScope.containerOf(context)),
                ref.read(printerStatusesProvider)[widget.printerId],
              ),
            ),
      );
      return;
    }
    _schedule(startAfter);
  }
}

/// One slot of the dryer as the sheet draws it.
class _DryerRow {
  const _DryerRow({
    required this.slot,
    required this.trayIndex,
    required this.material,
    required this.rest,
    required this.colour,
    required this.empty,
    required this.notLoaded,
    required this.bypass,
    required this.label,
    this.dried,
    this.planTemp,
    this.tray,
  });

  /// 0-based slot in the unit.
  final int slot;

  /// Where the slot's tray is in [AmsUnit.trays]; null for a slot that has none.
  final int? trayIndex;
  final AmsTray? tray;

  /// "PLA", stood out; null for an empty slot.
  final String? material;

  /// "Basic Gray": the rest of the name, quieter.
  final String rest;

  /// The spool's colour for its swatch.
  final String? colour;
  final bool empty;
  final bool notLoaded;
  final bool bypass;

  /// The whole name, for a sentence: "PLA Basic Gray".
  final String label;

  /// When the inventory spool in the slot was last dried, if within the week.
  final DateTime? dried;

  /// The temperature the plan gives this spool; null where it has none.
  final int? planTemp;

  bool get hasSpool => !empty;
}

/// The dryer's slots as the web's `buildDryerTiles` finds them: an AMS-HT's one
/// slot, the AMS 3H's two dryer slots, every slot of an AMS 2 Pro. A slot the
/// printer reports empty but the inventory (or the plan, for a rack's bypass
/// inlet) says holds a spool is shown as that spool.
List<_DryerRow> _dryerRows(
  AppLocalizations l10n,
  ColorCatalog catalog,
  AmsUnit unit,
  DryingPlan? plan,
  AssignedSpools assigned,
) {
  final trays = unit.trays ?? const <AmsTray>[];
  final isHt = (unit.id ?? 0) >= 128 || unit.isAmsHt == true;
  final slots = [
    if (unit.isAms3h)
      ...unit.dryerSlots
    else if (isHt) ...[
      if (trays.isNotEmpty) unit.slotAt(0),
    ] else
      for (var i = 0; i < trays.length; i++) unit.slotAt(i),
  ]..sort();
  final now = clock.now();
  return [
    for (final slot in slots)
      () {
        final index = [
          for (var i = 0; i < trays.length; i++)
            if (unit.slotAt(i) == slot) i,
        ].firstOrNull;
        final tray = index == null ? null : trays[index];
        final planned = plan?.tray(slot);
        final loaded = tray != null && !tray.isEmpty;
        final bypass = !loaded && (planned?.bypass ?? false);
        // A bypass inlet's filament is what is in the dryer, not what the slot
        // was last assigned: the server plans the inlet first (`blank_slot_trays`).
        final spool = bypass ? null : assigned.forAmsSlot(unit.id ?? 0, slot);
        final notLoaded =
            !loaded && (planned?.assignedNotLoaded ?? false) && !bypass;
        final present = loaded || notLoaded || bypass;
        String label = '';
        String? material;
        String rest = '';
        String? colour;
        if (loaded) {
          final naming = slotNaming(
            l10n,
            catalog,
            tray,
            spool,
            null,
            filamentName: planned?.name,
          );
          material = tray.trayType?.trim();
          label = [
            naming.name,
            naming.colour,
          ].where((s) => s.isNotEmpty).join(' ');
          colour = tray.trayColor;
        } else if (present) {
          material = planned?.material ?? spool?.material;
          label = [
            spool?.displayName ?? planned?.name ?? material,
            spool?.colorName,
          ].whereType<String>().where((s) => s.isNotEmpty).join(' ');
          colour = spool?.rgba;
        }
        if (material != null && material.isNotEmpty) {
          rest = label.toLowerCase().startsWith(material.toLowerCase())
              ? label.substring(material.length).trim()
              : label;
        }
        final driedAt = spool?.lastDriedAt;
        return _DryerRow(
          slot: slot,
          trayIndex: index,
          tray: tray,
          material: present ? material : null,
          rest: rest,
          colour: colour,
          empty: !present,
          notLoaded: notLoaded,
          bypass: bypass,
          label: label.isEmpty ? (material ?? '') : label,
          dried:
              present &&
                  driedAt != null &&
                  now.difference(driedAt) < _recentlyDried
              ? driedAt
              : null,
          planTemp: planned?.temp,
        );
      }(),
  ];
}

/// "3d ago", "5h ago": as short as a row allows.
String _driedAge(AppLocalizations l10n, DateTime at) {
  final age = clock.now().difference(at);
  return age.inDays >= 1
      ? l10n.ctrlDryAgoDays(age.inDays)
      : l10n.ctrlDryAgoHours(age.inHours.clamp(1, 23));
}

/// The dryer's slots with what the plan says under them: a heading with what
/// Start will run, one row per spool (folded into one line until tapped), and the
/// plan's warnings. The same rows, without the last-dried marks, sit under a
/// running cycle.
class _DryerSlots extends ConsumerWidget {
  const _DryerSlots({
    required this.printerId,
    required this.unit,
    required this.plan,
    required this.runTemp,
    required this.showDried,
    required this.collapsible,
    required this.open,
    required this.onToggle,
    required this.onUseTemp,
    required this.header,
    this.currentTemp,
    this.currentHours,
    this.loading = false,
    this.failed = false,
    this.enabled = true,
    this.maxTemp = 85,
  });

  final int printerId;
  final AmsUnit unit;
  final DryingPlan? plan;

  /// The temperature the dryer runs, or Start will run: the row that equals it
  /// is white, and one below it amber.
  final int? runTemp;
  final bool showDried;

  /// Folded into one "3 spools" line (the start view) or always open (a running
  /// cycle's, which has room).
  final bool collapsible;
  final bool open;
  final VoidCallback onToggle;
  final ValueChanged<int> onUseTemp;

  /// What Start will run, written on the right of the heading; null on a running
  /// cycle's.
  final String? header;
  final int? currentTemp;
  final int? currentHours;
  final bool loading;
  final bool failed;

  /// Whether a row opens its slot. Not while the sheet has a request out: a sheet
  /// opened on top of it would take the sheet's own close for its own.
  final bool enabled;

  /// The hottest this dryer goes, which bounds what the pull-out note offers.
  final int maxTemp;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final t = DashTokens.of(context);
    final rows = _dryerRows(
      l10n,
      ref.watchColorNames(),
      unit,
      plan,
      ref.watch(assignedSpoolsProvider(printerId)),
    );
    if (rows.isEmpty) {
      // An AMS 3H that has not said which slots its dryer heats: say so, with
      // the plan's own states, rather than nothing.
      if (!unit.isAms3h) return const SizedBox.shrink();
      Widget note(String text, Color color) => Padding(
        padding: const EdgeInsets.only(top: DashSpace.sm),
        child: Text(text, style: t.bodySoft.copyWith(color: color)),
      );
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SectionLabel(l10n.ctrlDryDryerSlots),
          note(l10n.ctrlDryDryerSlotsUnknown, t.textSecondary),
          if (loading) note(l10n.ctrlDryPlanLoading, t.textSecondary),
          if (failed) note(l10n.ctrlDryPlanFailed, t.warningInk),
        ],
      );
    }
    final spools = rows.where((r) => r.hasSpool).length;
    final show = !collapsible || open;
    final p = plan;
    final notes = p == null || currentTemp == null
        ? null
        : dryingPlanNotes(p, currentTemp!);
    String spoolAt(int slot) {
      final row = rows.where((r) => r.slot == slot).firstOrNull;
      final label = row?.label ?? '';
      return label.isEmpty ? l10n.ctrlDrySlotN(slot + 1) : label;
    }

    String slotsText(List<int> slots) =>
        [for (final s in slots) s + 1].join(', ');
    Widget line(String text, {Color? color}) => Padding(
      padding: const EdgeInsets.only(top: DashSpace.sm),
      child: Text(
        text,
        style: t.bodySoft.copyWith(color: color ?? t.textSecondary),
      ),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            Expanded(child: SectionLabel(l10n.ctrlDryDryerSlots)),
            if (header != null) Text(header!, style: t.monoLabel),
          ],
        ),
        if (collapsible)
          Semantics(
            button: true,
            expanded: open,
            child: InkWell(
              onTap: onToggle,
              borderRadius: BorderRadius.circular(DashRadius.md),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: DashSize.d48),
                child: Row(
                  children: [
                    _Swatches([
                      for (final r in rows)
                        if (r.hasSpool) r,
                    ]),
                    const SizedBox(width: DashSpace.md),
                    Expanded(
                      child: Text(l10n.ctrlDrySpools(spools), style: t.body),
                    ),
                    Icon(
                      open ? Icons.expand_less : Icons.expand_more,
                      color: t.textSecondary,
                    ),
                  ],
                ),
              ),
            ),
          ).tagged('drying.slots_toggle'),
        if (show)
          for (final row in rows)
            _DryerSlotRow(
              row: row,
              runTemp: runTemp,
              showTemp: p?.temp != null,
              showDried: showDried,
              flagOver: showDried,
              unit: unit,
              printerId: printerId,
              enabled: enabled,
            ),
        if (loading) line(l10n.ctrlDryPlanLoading),
        if (failed) line(l10n.ctrlDryPlanFailed, color: t.warningInk),
        if (p != null && !p.hasSettings && !loading)
          line(l10n.ctrlDryPlanNoSettings),
        if (notes != null && p != null && p.hasSettings) ...[
          if (notes.overSlots.isNotEmpty)
            line(
              l10n.ctrlDryOverLimit(
                notes.overSlots.length,
                currentTemp!,
                slotsText(notes.overSlots),
              ),
              color: t.warningInk,
            )
          else if (notes.heldBack != null || notes.timeBy != null)
            line(
              [
                if (notes.heldBack case final held?)
                  held.slots.length > 1
                      ? l10n.ctrlDryWantsTempSlots(
                          slotsText(held.slots),
                          held.temp,
                        )
                      : l10n.ctrlDryWantsTemp(
                          spoolAt(held.slots.single),
                          held.temp,
                        ),
                if (notes.timeBy case final by?)
                  l10n.ctrlDryTimeBy(by.count, by.hours, slotsText(by.slots)),
              ].join(' · '),
            ),
          if (notes.pullOut) _pullOut(context, l10n, t, p, spoolAt),
          for (final slot in notes.notDryable)
            line(
              l10n.ctrlDryNotFullyDryable(
                l10n.ctrlDrySpoolSlot(spoolAt(slot), slot + 1),
              ),
              color: t.warningInk,
            ),
          for (final slot in notes.noSettings)
            line(
              l10n.ctrlDryNoSettingsFor(
                l10n.ctrlDrySpoolSlot(spoolAt(slot), slot + 1),
              ),
            ),
        ],
      ],
    );
  }

  /// Studio recommends more than the inlet allows: the sheet starts at the safe
  /// temperature, as auto-drying does, and offers the higher one as an opt-in for
  /// someone willing to pull the filament ends out first.
  Widget _pullOut(
    BuildContext context,
    AppLocalizations l10n,
    DashTokens t,
    DryingPlan plan,
    String Function(int slot) spoolAt,
  ) {
    // Both are held to what the dryer reaches: the button sets the sheet's
    // temperature, which cannot leave that range, and a label for one that does
    // would promise a value the slider cannot hold.
    final higher = plan.temp!.clamp(dryingMinTemp, maxTemp);
    final safe = plan.inletSafeTemp!.clamp(dryingMinTemp, maxTemp);
    // Nothing to opt into when the two are the same once held there.
    if (higher <= safe) return const SizedBox.shrink();
    final atHigher = currentTemp == higher;
    return Padding(
      padding: const EdgeInsets.only(top: DashSpace.md),
      child: Container(
        padding: const EdgeInsets.all(DashSpace.md),
        decoration: BoxDecoration(
          color: t.warning.withValues(alpha: DashAlpha.wash),
          border: Border.all(
            color: t.warning.withValues(alpha: DashAlpha.outline),
          ),
          borderRadius: BorderRadius.circular(DashRadius.lg),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              l10n.ctrlDryPullOut(
                higher,
                [
                  for (final s in plan.pullOutSlots)
                    l10n.ctrlDrySpoolSlot(spoolAt(s), s + 1),
                ].join(', '),
                safe,
              ),
              style: t.bodySoft.copyWith(color: t.warningInk),
            ),
            const SizedBox(height: DashSpace.md),
            // A filled button with dark ink: an outlined one in the note's own
            // colour disappears into it.
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: t.warning,
                foregroundColor: t.onAccent,
                minimumSize: const Size.fromHeight(kMinInteractiveDimension),
              ),
              onPressed: () => onUseTemp(atHigher ? safe : higher),
              child: Text(
                atHigher
                    ? l10n.ctrlDryKeepLoaded(safe)
                    : l10n.ctrlDryPullOutFirst(higher),
                textAlign: TextAlign.center,
              ),
            ).tagged(atHigher ? 'drying.keep_loaded' : 'drying.pull_out'),
          ],
        ),
      ),
    );
  }
}

/// The spools' colours overlapping, on the folded line.
class _Swatches extends StatelessWidget {
  const _Swatches(this.rows);

  final List<_DryerRow> rows;

  @override
  Widget build(BuildContext context) {
    final t = DashTokens.of(context);
    const size = DashSize.d20;
    const step = DashSize.d12;
    final span = size + step * max(rows.length - 1, 0);
    return SizedBox(
      width: span,
      height: size,
      child: Stack(
        children: [
          for (final (i, row) in rows.indexed)
            Positioned(
              left: i * step,
              child: Container(
                width: size,
                height: size,
                decoration: BoxDecoration(
                  color: colorFromHex(row.colour),
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: t.subCard,
                    width: DashStroke.regular,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// One dryer slot: swatch, spool, a mark for one dried this week, and the
/// temperature the plan gives it. A tap opens the slot, where a spool is
/// assigned, as it does from the filament list.
class _DryerSlotRow extends ConsumerWidget {
  const _DryerSlotRow({
    required this.row,
    required this.runTemp,
    required this.showTemp,
    required this.showDried,
    required this.flagOver,
    required this.unit,
    required this.printerId,
    required this.enabled,
  });

  final _DryerRow row;
  final int? runTemp;
  final bool showTemp;
  final bool showDried;
  final bool flagOver;
  final AmsUnit unit;
  final int printerId;
  final bool enabled;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final t = DashTokens.of(context);
    final temp = row.planTemp;
    // A spool the plan gives less than the dryer's floor is held to the floor,
    // which is as low as the dryer goes: it is not "over" for that.
    final over =
        temp != null &&
        flagOver &&
        runTemp != null &&
        max(temp, dryingMinTemp) < runTemp!;
    final tempColor = over
        ? t.warningInk
        : temp != null && temp == runTemp
        ? t.textPrimary
        : t.textSecondary;
    final tag = row.notLoaded
        ? l10n.ctrlDrySlotNotLoaded
        : row.bypass
        ? l10n.ctrlDrySlotBypass
        : null;
    final body = ConstrainedBox(
      constraints: const BoxConstraints(minHeight: DashSize.d48),
      child: Row(
        children: [
          Container(
            width: DashSize.d20,
            height: DashSize.d20,
            decoration: BoxDecoration(
              color: row.empty ? null : colorFromHex(row.colour),
              shape: BoxShape.circle,
              border: Border.all(color: t.textTertiary),
            ),
          ),
          const SizedBox(width: DashSpace.md),
          Expanded(
            child: row.empty
                ? Text(
                    l10n.traySlotEmpty,
                    style: t.body.copyWith(color: t.textTertiary),
                  )
                : Text.rich(
                    TextSpan(
                      children: [
                        TextSpan(text: row.material ?? '', style: t.bodyStrong),
                        if (row.rest.isNotEmpty)
                          TextSpan(
                            text: ' ${row.rest}',
                            style: t.body.copyWith(color: t.textSecondary),
                          ),
                        if (tag != null)
                          TextSpan(
                            text: ' $tag',
                            style: t.micro.copyWith(color: t.textSecondary),
                          ),
                      ],
                    ),
                  ),
          ),
          if (showDried && row.dried != null) ...[
            const SizedBox(width: DashSpace.sm),
            Icon(Icons.history, size: DashIcon.xs, color: t.textSecondary),
            const SizedBox(width: DashSpace.xs),
            Text(
              _driedAge(l10n, row.dried!),
              style: t.micro.copyWith(color: t.textSecondary),
            ),
          ],
          if (showTemp && !row.empty) ...[
            const SizedBox(width: DashSpace.sm),
            SizedBox(
              width: DashSize.d48,
              child: Text(
                temp == null ? '–' : '$temp°',
                textAlign: TextAlign.end,
                style: t.monoLabel.copyWith(
                  color: tempColor,
                  fontWeight: over || temp == runTemp
                      ? DashWeight.semibold
                      : null,
                ),
              ),
            ),
          ],
        ],
      ),
    );
    final index = row.trayIndex;
    final unitIndex = ref
        .read(printerStatusesProvider)[printerId]
        ?.ams
        ?.indexWhere((u) => u.id == unit.id);
    // A slot opens only where the filament list opens it: a tray of the unit,
    // not a rack's bypass inlet, which is an external input.
    final canOpen =
        enabled &&
        index != null &&
        !row.bypass &&
        unitIndex != null &&
        unitIndex >= 0;
    if (!canOpen) return body.tagged('drying.slot');
    return Semantics(
      button: true,
      hint: l10n.ctrlDrySlotAssign,
      child: InkWell(
        borderRadius: BorderRadius.circular(DashRadius.md),
        onTap: () {
          final status = ref.read(printerStatusesProvider)[printerId];
          if (status == null) return;
          final nozzleCount = ref
              .read(printerListProvider)
              .value
              ?.where((p) => p.id == printerId)
              .firstOrNull
              ?.nozzleCount;
          showAmsSlotSheet(
            context,
            ref,
            status: status,
            nozzleCount: nozzleCount,
            unitIndex: unitIndex,
            trayIndex: index,
          );
        },
        child: body,
      ),
    ).tagged('drying.slot');
  }
}

/// Labelled value + slider (with −/+ steppers and presets) used twice in the
/// drying sheet (temperature and duration).
class _DrySlider extends StatelessWidget {
  const _DrySlider({
    required this.id,
    required this.label,
    required this.valueText,
    required this.value,
    required this.min,
    required this.max,
    required this.presets,
    required this.presetLabel,
    required this.lessLabel,
    required this.moreLabel,
    required this.onChanged,
  });

  /// Diagnostic prefix for this row's controls (`drying.temp` →
  /// `drying.temp_slider`, `drying.temp_preset`, …). The drying sheet builds two
  /// of these rows, so a tag baked into the widget could not say whether the
  /// user changed the temperature or the hours.
  final String id;

  final String label;
  final String lessLabel;
  final String moreLabel;
  final String valueText;
  final int value;
  final int min;
  final int max;
  final List<int> presets;
  final String Function(int) presetLabel;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final t = DashTokens.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            Text(label, style: t.body.copyWith(color: t.textSecondary)),
            const Spacer(),
            Text(valueText, style: t.monoTitle),
          ],
        ),
        _StepSlider(
          value: value,
          min: min,
          max: max,
          activeColor: t.accentOrange,
          // Without it a reader announces the position as a percentage
          // ("25%"), which says nothing about a dryer: the same wording
          // the presets carry is what the value means.
          semanticFormatter: (v) => presetLabel(v.round()),
          onChanged: onChanged,
          presets: presets,
          presetLabel: presetLabel,
          presetGap: DashSpace.sm,
          idFor: (part) => '${id}_$part',
          lessLabel: lessLabel,
          moreLabel: moreLabel,
        ),
      ],
    );
  }
}
