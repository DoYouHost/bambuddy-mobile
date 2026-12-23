import 'package:collection/collection.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/api_exceptions.dart';
import '../../core/theme/dash_theme.dart';
import '../../core/models/printer_status.dart';
import '../../core/notifications/hms_actions.dart';
import '../../core/notifications/hms_catalog.dart';
import '../../core/printers/hms_readback.dart';
import '../../data/printers_repository.dart';
import '../../features/common/plate_clear.dart';
import '../../l10n/app_localizations.dart';
import '../../l10n/error_messages.dart';
import 'wear_queue_screen.dart';
import '../wear_action.dart';
import '../wear_theme.dart';
import '../wear_providers.dart';
import '../wear_status.dart';
import '../wear_transport.dart';
import '../widgets/wear_center_message.dart';
import '../widgets/wear_confirm_dialog.dart';
import '../widgets/wear_cross_fade.dart';
import '../widgets/wear_face.dart';
import '../widgets/wear_header.dart';
import '../widgets/wear_screen.dart';
import '../widgets/wear_scroll_view.dart';
import '../widgets/wear_settings_entry.dart';
import '../widgets/wear_spinner.dart';
import '../widgets/wear_status_chip.dart';
import '../widgets/wear_toast.dart';

/// Full-screen control page (pushed from the picker). Wraps the body in a
/// Scaffold so it gets its own back-swipe route.
class WearPrinterControlScreen extends StatelessWidget {
  const WearPrinterControlScreen({super.key, required this.printerId});

  final int printerId;

  @override
  Widget build(BuildContext context) =>
      WearScreen(child: WearPrinterControlBody(printerId: printerId));
}

/// Status readout + the four watch actions for one printer. Reads live data
/// from the polled [wearFleetProvider]; actions go through [wearActionsProvider].
class WearPrinterControlBody extends ConsumerStatefulWidget {
  const WearPrinterControlBody({
    super.key,
    required this.printerId,
    this.showSettings = false,
  });

  /// Whether to park the settings entry at the end of the scroll. True only
  /// where this body *is* the home screen (a single printer, no picker to hang
  /// it off); pushed from the list it would be a second door to the same place.
  final bool showSettings;

  final int printerId;

  @override
  ConsumerState<WearPrinterControlBody> createState() =>
      _WearPrinterControlBodyState();
}

class _WearPrinterControlBodyState extends ConsumerState<WearPrinterControlBody>
    with WearAction {
  PrinterWithStatus? _find(List<PrinterWithStatus> printers) =>
      printers.firstWhereOrNull((p) => p.printer.id == widget.printerId);

  /// Whether what is on screen came from the cache rather than from the server
  /// ([WearFleetCache]) — and therefore whether a command may be sent at all.
  ///
  /// A cached frame says what the *previous* run saw. Stop, Resume and the
  /// firmware's own remediation buttons all act on a job identified by nothing
  /// more than the printer, so a Stop aimed at what the watch last saw can land
  /// on whatever is running now. Reading a stale progress bar for a second
  /// costs nothing; commanding from one is the risk this whole feature would
  /// otherwise have introduced.
  ///
  /// One-way: `refresh` only ever replaces the state with a live fleet or keeps
  /// the one it has, so a screen that has gone live never goes back.
  bool get _stale => ref.read(wearFleetProvider).value?.stale ?? false;

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(wearFleetProvider);
    final l10n = AppLocalizations.of(context);
    // Pushed from the picker, this screen sits above the home screen that would
    // otherwise report the failure — so it has to report it itself. Without
    // this it answered a dead bridge with "printer unavailable", which names
    // the wrong thing and offers no way to try again.
    if (async.hasError) {
      return WearCenterMessage(
        text: l10n.wearConnectionFailed,
        onRetry: () => ref.invalidate(wearFleetProvider),
      );
    }
    final fleet = async.drawable;
    final printers = fleet?.printers ?? const <PrinterWithStatus>[];
    final item = _find(printers);
    if (item == null) {
      // The one thing on this screen that never reaches `WearScrollView`, so
      // the only one that has to ask for the round-safe rectangle itself.
      return WearFace(
        child: Center(child: wearBodyLine(l10n.wearPrinterUnavailable)),
      );
    }
    final status = item.status;
    final state = wearStateOf(status);

    return Stack(
      children: [
        wearDimIfStale(
          stale: fleet?.stale ?? false,
          child: WearScrollView(
            curved: true,
            onRefresh: () => ref.read(wearFleetProvider.notifier).refresh(),
            children: [
              WearHeader(item.printer.name),
              const SizedBox(height: WearSpace.titleToContent),
              Center(child: WearStatusChip(state: state)),
              // Why the screen is dim and why nothing can be pressed. Without
              // it a cached frame is a control screen whose every button is
              // greyed out for no stated reason.
              if (fleet?.stale ?? false) ...[
                const SizedBox(height: DashSpace.sm),
                Text(
                  l10n.wearWaitingForState,
                  textAlign: TextAlign.center,
                  style: WearText.body.copyWith(color: wearInert),
                ),
              ],
              const SizedBox(height: DashSpace.md),
              if (status?.isJobActive ?? false) _progress(l10n, status),
              const SizedBox(height: DashSpace.md),
              ..._faults(item),
              ..._actions(item, fleet),
              ..._plug(item),
              Padding(
                padding: const EdgeInsets.only(top: WearSpace.inGroup),
                child: WearQueueEntry(pending: fleet?.queuePending),
              ),
              if (widget.showSettings) ...[
                const SizedBox(height: DashSpace.xs),
                const WearSettingsEntry(),
              ],
            ],
          ),
        ),
        WearBusyVeil(busy: busy),
      ],
    );
  }

  Widget _progress(AppLocalizations l10n, PrinterStatus? s) {
    final pct = s?.progressPercent ?? 0;
    // While the printer names a preparation stage, the stage takes the
    // percentage's place and the bar runs indeterminate, as on the phone's card.
    final stage = s?.preparingStage;
    final eta = formatEta(l10n, s?.remainingTime);
    final layers = (s != null && s.reportsLayers)
        ? 'L ${s.layerNum}/${s.totalLayers}'
        : '';
    // Keyed by what each part is, so a part that appears or goes (the time
    // left at the end of a print) does not hand its figure to its neighbour.
    final parts = [
      ('lead', stage ?? '$pct%'),
      if (eta.isNotEmpty) ('eta', eta),
      if (layers.isNotEmpty) ('layers', layers),
    ];
    // The radius is the height so the bar's ends are round rather than merely
    // softened; two numbers that have to agree, written once.
    const barHeight = 6.0;
    return Column(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(barHeight),
          // Glides from wherever it is, so a poll that moves 1% is a nudge and
          // one after a long gap is a slide. Kept mounted through a named
          // stage (which only hides its value), so the first percentage after
          // one glides too instead of arriving on a fresh builder.
          child: TweenAnimationBuilder<double>(
            tween: Tween(end: pct / 100),
            duration: DashMotion.of(context, DashMotion.value),
            curve: DashMotion.curve,
            builder: (_, shown, _) => LinearProgressIndicator(
              value: stage != null ? null : shown,
              minHeight: barHeight,
              backgroundColor: wearSurfaceHigh,
            ),
          ),
        ),
        const SizedBox(height: DashSpace.sm),
        // One line whatever the watch's font scale is: wrapped, its second line
        // lands in the viewport's fade, and a half-dimmed "111/264" reads as a
        // rendering fault rather than a readout. Only ever shrinks — at the
        // default scale nothing is scaled at all.
        FittedBox(
          fit: BoxFit.scaleDown,
          // One rolling figure per part: the roll compares from the right, so
          // a part that changes length ("1h 0min" to "59min") would otherwise
          // shift every character before it and roll the percentage too.
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final (i, (id, text)) in parts.indexed) ...[
                // The dots are decoration: a screen reader reads the readout as
                // one line without them.
                if (i > 0)
                  ExcludeSemantics(
                    key: ValueKey('sep-$id'),
                    child: const Text('  ·  ', style: WearText.body),
                  ),
                DashRollingText(
                  text,
                  key: ValueKey(id),
                  maxLines: 1,
                  style: WearText.body,
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  /// Faults worth putting on screen. The shared filter already answers "none"
  /// for a printer out of reach, which matters more here than on the phone: the
  /// watch has no collapsed-card state to hide them in, so last-known faults
  /// would sit under the OFFLINE chip looking current, each offering a button
  /// the server answers with "Printer not connected".
  List<HmsError> _displayableFaults(PrinterWithStatus item) =>
      displayableHmsErrors(item.status, describe: HmsCatalog.instance.describe);

  /// Every action the faults on screen are offering, so the generic lifecycle
  /// buttons can stand down where they would duplicate one.
  Set<String> _faultActions(PrinterWithStatus item) => {
    for (final e in _displayableFaults(item))
      if (e.fullCode != null) ...hmsRenderableActions(e.actions),
  };

  /// Active faults, each with the buttons its firmware offers.
  ///
  /// The same rule as the phone decides what appears: a fault the catalog
  /// cannot name is not shown, and a fault without a `full_code` gets no
  /// buttons because nothing would identify it to the printer. What differs is
  /// the shape — a watch has no room for a row of buttons, so each action is a
  /// full-width row, and the description is capped at three lines with the rest
  /// a tap away.
  List<Widget> _faults(PrinterWithStatus item) {
    final l10n = AppLocalizations.of(context);
    final faults = _displayableFaults(item);
    if (faults.isEmpty) return const [];

    final actions = ref.read(wearActionsProvider);
    final id = widget.printerId;
    // What "dismiss all" found when it read the printer back; the toast words it.
    int? stillReported;
    return [
      for (final fault in faults)
        Padding(
          padding: const EdgeInsets.only(bottom: DashSpace.sm),
          child: _WearFault(
            fault: fault,
            // Same gate as every other command on this screen.
            busy: busy || _stale,
            onAction: (action) => action == hmsStopAction
                ? _confirmHmsStop(actions, id, fault, item.printer.name)
                : _run(
                    () => actions.executeHmsAction(
                      id,
                      printError: fault.fullCode!,
                      action: action,
                      jobId: fault.jobId,
                    ),
                  ),
          ),
        ),
      Padding(
        padding: const EdgeInsets.only(bottom: DashSpace.sm),
        child: _btn(
          l10n.hmsDismissAll,
          Icons.done_all,
          () async => stillReported = await actions.clearHmsErrors(id),
          okText: () => hmsDismissedMessage(l10n, stillReported),
        ),
      ),
    ];
  }

  Future<void> _confirmHmsStop(
    WearActions actions,
    int id,
    HmsError fault,
    String name,
  ) async {
    final ok = await wearConfirm(
      context,
      icon: Icons.stop_rounded,
      title: AppLocalizations.of(context).hmsStopConfirmTitle,
      subtitle: name,
    );
    if (!ok) return;
    await _run(
      () => actions.executeHmsAction(
        id,
        printError: fault.fullCode!,
        action: hmsStopAction,
        jobId: fault.jobId,
      ),
    );
  }

  List<Widget> _actions(PrinterWithStatus item, WearFleet? fleet) {
    final queuePending = fleet?.queuePending;
    final l10n = AppLocalizations.of(context);
    final status = item.status;
    // The job decides the buttons, not the status bucket: a printing machine
    // with an HMS fault is in the error bucket and still has a print to stop.
    final jobActive = status?.isJobActive ?? false;
    final id = widget.printerId;
    final actions = ref.read(wearActionsProvider);
    // Read out at build time rather than inside the failure callback: the
    // callback is the one place `ref` would already be safe (it only fires
    // while mounted), and this way every surface reaches the latch the same way.
    final plateGate = ref.read(offlinePlateClearProvider.notifier);
    final buttons = <Widget>[];
    // What the faults above already offer. Two identical buttons stacked on a
    // 1.4" screen is a coin flip, and the fault's own is the one that carries
    // the code the firmware needs — so the generic one steps aside.
    final offeredByFaults = _faultActions(item);

    if (jobActive && !(status?.isPaused ?? false)) {
      buttons.add(_btn(l10n.ctrlPause, Icons.pause, () => actions.pause(id)));
    } else if (jobActive &&
        offeredByFaults.intersection(hmsResumeActions).isEmpty) {
      buttons.add(
        _btn(l10n.ctrlResume, Icons.play_arrow, () => actions.resume(id)),
      );
    }

    // Clear plate: when it is offered — an unreachable printer included, and
    // why — is [plateClearOffered], the same reading the phone card uses. The
    // failure it words itself is the pre-#2864 server refusing to release the
    // gate on a printer it cannot reach; that also withdraws this button.
    // Never asked of the server for a cached frame: its buttons cannot be
    // pressed, and a failed ask would be remembered as "off".
    if (plateClearOffered(
      ref,
      status,
      required: _stale ? fleet?.plateGate ?? false : fleet?.plateGate,
      printerOverride: item.printer.requirePlateClear,
    )) {
      buttons.add(
        _btn(
          l10n.wearClearPlate,
          Icons.cleaning_services,
          () => actions.clearPlate(id),
          okMsg: l10n.wearPlateCleared,
          errMsg: (error) =>
              recordPlateClearRefusal(plateGate, _serverSaid(error))
              ? l10n.wearPlateNeedsOnline
              : null,
        ),
      );
    }

    // Start next from queue: offered when the printer isn't actively printing
    // AND something is actually waiting (null count = unknown → keep offering).
    // Items already printing don't count as pending.
    if (!jobActive) {
      if (queuePending == null || queuePending > 0) {
        buttons.add(
          _btn(
            l10n.queueStartNext,
            Icons.playlist_play,
            () => actions.startNext(id),
            okMsg: l10n.wearStarted,
          ),
        );
      } else {
        buttons.add(_hint(Icons.playlist_remove, l10n.queueEmpty));
      }
    }

    // Stop: destructive → behind a confirm dialog. Skipped when a fault already
    // offers its own stop, for the same reason as resume above.
    if (jobActive && !offeredByFaults.contains(hmsStopAction)) {
      buttons.add(
        _btn(
          l10n.ctrlStop,
          Icons.stop,
          () => _confirmStop(actions, id, item.printer.name),
          color: wearDestructive,
        ),
      );
    }

    if (buttons.isEmpty) {
      buttons.add(_hint(Icons.block, l10n.wearNoActions));
    }
    return [
      for (final b in buttons)
        Padding(
          padding: const EdgeInsets.only(bottom: WearSpace.inGroup),
          child: b,
        ),
    ];
  }

  /// The printer's smart plug, last under the actions, by the phone's rules:
  /// there while the printer is offline (the way to wake it), locked during a
  /// print, for a monitor-only or unreachable plug and after a 403, and every
  /// switch asks first. The second line is the reading, or why it is locked —
  /// the watch has no tooltip to say it in.
  List<Widget> _plug(PrinterWithStatus item) {
    final plug = ref.watch(wearPlugProvider(widget.printerId));
    if (plug == null) return const [];
    final forbidden = ref.watch(wearPlugForbiddenProvider);

    final l10n = AppLocalizations.of(context);
    final (plug: config, :status) = plug.reading;
    final on = plug.isOn;
    // Not the bare `isPrinting`: a dropped printer can keep reporting its job.
    final printing = item.status?.isJobActive ?? false;
    final reachable = status?.isReachable ?? true;
    final reason = printing
        ? l10n.widgetStatusPrinting
        : config.isMonitorOnly
        ? l10n.smartPlugMonitorOnly
        : !reachable
        ? l10n.smartPlugUnreachable
        : forbidden
        ? l10n.ctrlForbidden
        : null;
    final power = status?.powerW;
    final reading = !on
        ? l10n.smartPlugOff
        : power == null
        ? l10n.smartPlugOn
        : '${l10n.smartPlugOn} · ${l10n.powerWatts(power.round())}';
    final scheme = Theme.of(context).colorScheme;

    return [
      FilledButton.icon(
        onPressed: reason != null || busy || _stale
            ? null
            : () => _confirmPlug(config.id, item.printer.name, !on),
        icon: Icon(on ? Icons.power : Icons.power_off),
        style: FilledButton.styleFrom(
          backgroundColor: wearSurface,
          foregroundColor: scheme.onSurface,
          iconColor: on ? scheme.primary : null,
          side: on && reason == null ? BorderSide(color: scheme.primary) : null,
          disabledBackgroundColor: wearSurfaceHigh,
          disabledForegroundColor: wearInert,
        ),
        label: SizedBox(
          width: double.infinity,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _label(l10n.controllerPower),
              // Wraps, unlike every other label here: a reason cut short
              // explains nothing.
              Text(reason ?? reading, style: wearButtonSecondaryLabel),
            ],
          ),
        ),
      ),
    ];
  }

  Future<void> _confirmPlug(int plugId, String name, bool on) async {
    final l10n = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final body = on
        ? l10n.smartPlugOnConfirmBody
        : l10n.smartPlugOffConfirmBody;
    final ok = await wearConfirm(
      context,
      icon: on ? Icons.power : Icons.power_off,
      title: on ? l10n.smartPlugOnConfirmTitle : l10n.smartPlugOffConfirmTitle,
      subtitle: '$name · $body',
      // Red for cutting the power only, as on the phone.
      confirmColor: on ? scheme.primary : wearDestructive,
      onConfirmColor: on ? scheme.onPrimary : Colors.white,
    );
    if (!ok || !mounted) return;
    // The question can outlive what it was asked about: the plug unassigned, the
    // watch moved to another server, or a print started meanwhile.
    final fleet = ref.read(wearFleetProvider).value?.printers ?? const [];
    if (_find(fleet)?.status?.isJobActive ?? false) {
      wearToast(
        context,
        l10n.smartPlugCantPowerOff,
        tone: WearToastTone.failure,
      );
      return;
    }
    final provider = wearPlugProvider(widget.printerId);
    if (ref.read(provider)?.reading.plug.id != plugId) return;
    await _run(() => ref.read(provider.notifier).switchPlug(plugId, on: on));
  }

  Widget _btn(
    String label,
    IconData icon,
    Future<void> Function() action, {
    String? okMsg,
    String Function()? okText,
    Color? color,
    _WearFailureText? errMsg,
  }) => FilledButton.icon(
    onPressed: busy || _stale
        ? null
        : () => _run(action, okMsg: okMsg, okText: okText, errMsg: errMsg),
    icon: WearCrossFade(value: icon, child: Icon(icon)),
    label: WearCrossFade(value: label, child: _label(label)),
    style: color != null
        ? FilledButton.styleFrom(backgroundColor: color)
        : null,
  );

  /// Non-actionable placeholder (empty queue / no actions): a button that is
  /// not on offer, so an actually disabled one rather than a pill shaped to
  /// pass for it.
  ///
  /// It used to restate the theme by hand — height 44, radius 22,
  /// `WearText.strong` — which is the trap this repo has a rule about: three
  /// numbers that have to be edited in two places to stay true, and the button
  /// theme is the one that moves. Disabled, it takes its height, its stadium
  /// and its type from the same place as the buttons it stands among, and a
  /// screen reader gets "dimmed button" instead of a shape it cannot name.
  Widget _hint(IconData icon, String label) => FilledButton.icon(
    onPressed: null,
    icon: Icon(icon),
    label: _label(label),
    style: FilledButton.styleFrom(
      disabledBackgroundColor: wearSurfaceHigh,
      disabledForegroundColor: wearInert,
    ),
  );

  /// Ellipsized rather than wrapped, for every button on this screen: a label
  /// that wraps takes the row's height with it, and the round-safe width is
  /// narrower than any of these labels was written against.
  Widget _label(String label) =>
      Text(label, maxLines: 1, overflow: TextOverflow.ellipsis);

  Future<void> _confirmStop(WearActions actions, int id, String name) async {
    final ok = await wearConfirm(
      context,
      icon: Icons.stop_rounded,
      title: AppLocalizations.of(context).ctrlStopConfirmTitle,
      subtitle: name,
    );
    // Called directly, and correctly so: this whole method already runs inside
    // `_run`, because `_btn` wraps whatever it is given. Wrapping again is not
    // belt and braces — `WearAction.run` opens with `if (_busy) return`, so the
    // inner call is a silent no-op and the button stops working. The fault
    // card's own stop looks different for the same reason: it reaches
    // `_confirmHmsStop` without passing through `_btn`, so it wraps itself.
    if (ok) await actions.stop(id);
  }

  /// Runs an action behind the full-screen busy veil, then refreshes the poll.
  ///
  /// Both outcomes go to a passing message rather than to text on the screen:
  /// these are commands on live printer state, repeatable by tapping again, and
  /// a red line under one of eight buttons in a scrolling list is missed. The
  /// refresh is why this wrapper still exists on top of [run] — nothing else on
  /// the watch has a poll to pull.
  Future<void> _run(
    Future<void> Function() action, {
    String? okMsg,
    String Function()? okText,
    _WearFailureText? errMsg,
  }) async {
    // The buttons are already disabled while [_stale]; this is the backstop for
    // a path that reaches here without one — the two confirm dialogs, which are
    // open across an await.
    if (_stale) return;
    return run(
      () async {
        await action();
        await ref.read(wearFleetProvider.notifier).refresh();
      },
      onDone: () {
        // [okText] for a sentence that depends on what the action found out.
        final text = okText?.call() ?? okMsg;
        if (text != null) {
          wearToast(context, text, tone: WearToastTone.success);
        }
      },
      onError: (error) => wearToast(
        context,
        errMsg?.call(error) ?? _shortError(AppLocalizations.of(context), error),
        tone: WearToastTone.failure,
      ),
    );
  }
}

/// A button's own wording for a failure, where the generic [_shortError] would
/// send the user the wrong way. Null falls back to it.
typedef _WearFailureText = String? Function(Object error);

/// What the server wrote, out of whatever this screen's transport threw: the
/// relay forwards the detail without its status code, direct REST keeps both.
String? _serverSaid(Object error) => switch (error) {
  WearRelayRemoteError e => e.reason,
  AppApiException e => e.detail,
  _ => null,
};

/// One fault on the watch: what it is, then a full-width button per action.
///
/// Buttons never share a row here — a 1.4" screen turns two side by side into
/// two things nobody can hit, and hitting the wrong one means stopping a print.
class _WearFault extends StatefulWidget {
  const _WearFault({
    required this.fault,
    required this.busy,
    required this.onAction,
  });

  final HmsError fault;
  final bool busy;
  final void Function(String action) onAction;

  @override
  State<_WearFault> createState() => _WearFaultState();
}

class _WearFaultState extends State<_WearFault> {
  bool _fullText = false;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final description = hmsLabel(
      widget.fault,
      description: HmsCatalog.instance.describe(widget.fault),
    );
    // Bambu's descriptions run to 330 characters; three lines is what a watch
    // can spend before the buttons fall off the screen.
    final actions = widget.fault.fullCode == null
        ? const <String>[]
        : hmsRenderableActions(widget.fault.actions);
    return Container(
      padding: const EdgeInsets.all(DashSpace.md),
      decoration: wearTintedBox(wearDestructive),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.warning_amber_rounded,
                size: DashIcon.sm,
                color: wearFaultText,
              ),
              const SizedBox(width: DashSpace.xs),
              Expanded(
                child: Text(
                  widget.fault.displayCode,
                  style: WearText.body.copyWith(
                    color: wearFaultText,
                    fontWeight: DashWeight.semibold,
                  ),
                ),
              ),
            ],
          ),
          if (description != null) ...[
            const SizedBox(height: DashSpace.xs),
            GestureDetector(
              onTap: () => setState(() => _fullText = !_fullText),
              child: Text(
                description,
                maxLines: _fullText ? null : 3,
                overflow: _fullText ? null : TextOverflow.ellipsis,
                // Looser lines: this runs to three of them and is the only
                // paragraph on the watch anyone has to actually read.
                style: WearText.body.copyWith(height: DashLeading.snug),
              ),
            ),
          ],
          for (final action in actions) ...[
            const SizedBox(height: DashSpace.sm),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: widget.busy ? null : () => widget.onAction(action),
                style: FilledButton.styleFrom(
                  visualDensity: VisualDensity.compact,
                  padding: const EdgeInsets.symmetric(horizontal: DashSpace.md),
                  // A step down from the theme's button text: these stack one
                  // per action inside an already-boxed fault.
                  textStyle: WearText.body.copyWith(
                    fontWeight: DashWeight.semibold,
                  ),
                  backgroundColor: action == hmsStopAction
                      ? wearDestructive
                      : null,
                ),
                child: Text(
                  hmsActionLabel(l10n, action),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

String _shortError(AppLocalizations l10n, Object e) {
  // The button is offered on the fleet-wide pending count, so "empty" would
  // contradict it whenever the waiting jobs belong to other printers.
  if (e is StateError && e.message == 'empty-queue') {
    return l10n.wearNothingQueuedHere;
  }
  if (e is WearRelayUnreachable) return l10n.wearPhoneUnreachable;
  if (e is WearRelayTimeout) return l10n.wearPhoneNoResponse;
  // Relayed server error: the phone forwards the AppErrorCode name.
  if (e is WearRelayRemoteError) {
    final reason = e.reason;
    // A rule the server refused on (`badResponse`) is quoted in its own English
    // like on the phone; any other code keeps the watch's own words. Relayed,
    // the status is gone, so a 422 from a route that keeps its detail is quoted
    // the same way.
    if (e.code == AppErrorCode.badResponse.name &&
        reason != null &&
        reason.trim().isNotEmpty) {
      return wearShortText(reason.trim(), max: wearToastMaxChars);
    }
    if (e.code != AppErrorCode.forbidden.name) return l10n.ctrlFailed;
    // Same policy as the phone: quote the server when it explained itself.
    return reason == null ? l10n.errForbidden : l10n.errForbiddenDetail(reason);
  }
  if (e is AppApiException) return e.localized(l10n);
  // Not localizable, so it is quoted as-is — trimmed to what the message can
  // hold before it takes itself away.
  return wearShortText(e.toString(), max: wearToastMaxChars);
}
