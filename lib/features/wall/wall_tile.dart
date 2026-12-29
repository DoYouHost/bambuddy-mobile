import 'dart:math' as math;

import 'package:app_diagnostics/app_diagnostics.dart';
import 'package:clock/clock.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/models/queue_preheat.dart';
import '../common/queue_preheat_view.dart';
import '../../core/format/duration_format.dart';
import '../../core/models/printer_status.dart';
import '../../core/printers/printer_traits.dart';
import '../../core/notifications/hms_catalog.dart';
import '../../core/printers/offline_debounce.dart';
import '../../core/theme/dash_theme.dart';
import '../../data/printers_repository.dart';
import '../camera/camera_access.dart';
import '../camera/camera_view.dart';
import '../camera/liveview_bar.dart';
import '../camera/liveview_switch.dart';
import '../dashboard/widgets/printer_state_pill.dart';
import 'wall_camera.dart';
import 'wall_halo.dart';
import '../../l10n/app_localizations.dart';

/// One printer on the wall: name, state, progress, time left, layer, the first
/// active fault, or that the printer is gone (docs/40-tv-flavor.md §6.1).
///
/// Offline follows the printer card's rule ([OfflineDebounce]), so the wall and
/// the dashboard beneath it never disagree about the same printer.
class WallTile extends ConsumerStatefulWidget {
  const WallTile({
    super.key,
    required this.item,
    this.inTouchSince,
    this.camera = false,
  });

  final PrinterWithStatus item;

  /// Draw the printer's camera behind its status. An offline printer gets the
  /// status card whatever this says: it has no stream to show.
  final bool camera;

  /// When the line to the server came up — see `PrinterCard.inTouchSince`.
  final DateTime? inTouchSince;

  @override
  ConsumerState<WallTile> createState() => _WallTileState();
}

/// What the halo around a tile is signalling.
enum _Signal { fault, finish }

class _WallTileState extends ConsumerState<WallTile> {
  final _debounce = OfflineDebounce();

  /// Bumped when a print ends or a fault appears *while the wall is watching*,
  /// which is what [WallHalo] plays on. A tile built already in that state
  /// stays quiet.
  int _signalEpoch = 0;
  _Signal _signal = _Signal.fault;

  /// A print finished under our eyes: its tick is drawn on rather than shown.
  bool _celebrated = false;

  /// The fault pill pops in: set by the frame that brought the fault, taken by
  /// the pill that is built for it, so a pill built again later (a camera
  /// switched on or off) is simply drawn.
  bool _popFault = false;

  /// What the camera's own mark takes of the top-end corner
  /// ([WallCamera.onCorner]).
  double _corner = 0;

  /// The last status this tile showed while it was reachable, which a new frame
  /// is compared with. Not the previous frame: that may be one the offline
  /// tile ignored, or one from a printer that had just dropped. Null until the tile has shown one, so the first thing it
  /// ever shows is not news.
  PrinterStatus? _seen;

  static bool _finished(PrinterStatus? status) =>
      switch (status?.state?.toUpperCase()) {
        'FINISH' || 'FINISHED' => true,
        _ => false,
      };

  static HmsError? _faultOf(PrinterStatus? status) =>
      firstDisplayableHmsError(status, describe: HmsCatalog.instance.describe);

  // No status at all is the roster without a frame: unreachable, as the
  // printer card reads it.
  bool? _reachability(PrinterStatus? status) =>
      status == null ? false : status.connected;

  @override
  void initState() {
    super.initState();
    _debounce.seed(_reachability(widget.item.status));
    if (!_debounce.offline) _seen = widget.item.status;
  }

  @override
  void didUpdateWidget(WallTile oldWidget) {
    super.didUpdateWidget(oldWidget);
    final since = widget.inTouchSince;
    _debounce.observe(
      _reachability(widget.item.status),
      debounce:
          since == null || clock.now().difference(since) >= _debounce.window,
      onSustained: () {
        // The tick is not there while the tile is offline, so it is not drawn
        // on again when the printer comes back already finished.
        if (mounted) setState(() => _celebrated = false);
      },
    );
    final now = widget.item.status;
    _popFault = false;
    // An offline tile shows neither a fault nor a tick, so it signals nothing
    // (a frame that says nothing of the line leaves it offline).
    if (_debounce.offline) {
      _celebrated = false;
    } else if (now != null && now.connected != false) {
      // Only a frame from a reachable printer: one that says it dropped carries
      // no displayable faults, and counting that as "none" would make them new
      // again when the printer answers.
      final was = _seen;
      if (was != null) {
        if (was.isPrinting && _finished(now)) {
          _signal = _Signal.finish;
          _signalEpoch++;
          _celebrated = true;
        } else if (_faultOf(was) == null && _faultOf(now) != null) {
          _signal = _Signal.fault;
          _signalEpoch++;
          _popFault = true;
        }
      }
      _seen = now;
    }
    if (!_finished(now)) _celebrated = false;
  }

  @override
  void dispose() {
    _debounce.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = DashTokens.of(context);
    final l10n = AppLocalizations.of(context);
    final status = widget.item.status;
    final offline = _debounce.offline;
    final fault = offline ? null : _faultOf(status);
    final printing = !offline && (status?.isPrinting ?? false);
    final preheat = offline ? null : status?.shownPreheat;
    final progress = status?.progress;
    // An account that may not watch, or a machine with no camera set up, gets the
    // tile without a picture.
    if (widget.camera &&
        !offline &&
        traitsOf(widget.item.printer, status).hasCamera &&
        ref.watch(cameraAccessProvider(widget.item.printer.id)) ==
            CameraAccess.allowed) {
      return _halo(t, _cameraTile(context, status: status, fault: fault));
    }

    return _halo(
      t,
      AnimatedContainer(
        duration: DashMotion.of(context, DashMotion.value),
        curve: DashMotion.curve,
        decoration: t.cardBox.copyWith(
          border: fault == null
              ? null
              : Border.all(color: t.danger, width: DashStroke.regular),
        ),
        padding: const EdgeInsets.all(DashSpace.md),
        child: AnimatedOpacity(
          duration: DashMotion.of(context, DashMotion.value),
          curve: DashMotion.curve,
          opacity: offline ? 0.55 : 1,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              LayoutBuilder(
                builder: (context, row) => Row(
                  children: [
                    Expanded(
                      child: Text(
                        widget.item.printer.name,
                        style: t.titleMd,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: DashSpace.sm),
                    _statePillBox(
                      row,
                      _pill(t, l10n, status, offline: offline),
                    ),
                  ],
                ),
              ),
              if (fault != null) ...[
                const SizedBox(height: DashSpace.sm),
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: _faultPill(t, fault),
                ),
              ],
              Expanded(
                child: Center(
                  // The offline cloud, the percentage and the finished tick
                  // trade places over a tint rather than cut.
                  child: AnimatedSwitcher(
                    duration: DashMotion.of(context, DashMotion.tint),
                    child: offline
                        ? Icon(
                            Icons.cloud_off_rounded,
                            key: const ValueKey('offline'),
                            size: DashIcon.xl,
                            color: t.textTertiary,
                          )
                        : printing && progress != null
                        ? FittedBox(
                            key: const ValueKey('percent'),
                            child: DashRollingText(
                              '${status!.progressPercent}%',
                              style: t.monoDisplay.copyWith(
                                fontSize: DashFontSize.numeral,
                              ),
                            ),
                          )
                        : _finished(status)
                        ? _finishTick(t)
                        : const SizedBox.shrink(key: ValueKey('none')),
                  ),
                ),
              ),
              if (printing) ..._progress(t, l10n, status!),
              if (preheat != null) _preheating(t, l10n, status!, preheat),
            ],
          ),
        ),
      ),
    );
  }

  /// The tile's one-shot halo: green when a print ends, red when a fault
  /// appears. Always in the tree (an empty shadow when idle), so the camera
  /// stream under it is never rebuilt when a halo starts or stops.
  Widget _halo(DashTokens t, Widget tile) => switch (_signal) {
    _Signal.finish => WallHalo(
      epoch: _signalEpoch,
      color: t.accentGreen,
      reach: DashSpace.md,
      blur: DashSpace.lg,
      pulse: DashMotion.enter * 2,
      child: tile,
    ),
    _Signal.fault => WallHalo(
      epoch: _signalEpoch,
      color: t.danger,
      pulses: 2,
      reach: DashSpace.lg,
      child: tile,
    ),
  };

  /// The state pill, crossfading when its label or colour changes (printing
  /// to finished, online to offline).
  Widget _pill(
    DashTokens t,
    AppLocalizations l10n,
    PrinterStatus? status, {
    required bool offline,
  }) {
    final pill = printerStatePill(t, l10n, status, offline: offline);
    return AnimatedSwitcher(
      duration: DashMotion.of(context, DashMotion.tint),
      child: KeyedSubtree(
        key: ValueKey((pill.label, pill.accent)),
        child: pill,
      ),
    );
  }

  /// Drawn on left to right when the print ended while the wall was watching,
  /// there at once when the tile was built already finished.
  Widget _finishTick(DashTokens t) => TweenAnimationBuilder<double>(
    key: const ValueKey('tick'),
    tween: Tween(begin: _celebrated ? 0 : 1, end: 1),
    duration: DashMotion.of(context, DashMotion.value),
    curve: DashMotion.curve,
    builder: (context, v, tick) => ClipRect(
      child: Align(
        alignment: AlignmentDirectional.centerStart,
        widthFactor: v,
        child: tick,
      ),
    ),
    child: FittedBox(
      child: Icon(
        Icons.check_rounded,
        size: DashFontSize.numeral,
        color: t.accentGreenInk,
      ),
    ),
  );

  /// The fault and the camera's name over the picture. With a mark in the far
  /// corner too, the name moves up to it and is dropped when there is no room
  /// for all three.
  Widget _topEdge(
    BuildContext context,
    BoxConstraints box,
    DashTokens t,
    HmsError? fault, {
    required bool named,
  }) {
    final corner = named && fault != null ? _corner : 0.0;
    final shared = corner > 0;
    // One tree whatever is shown, or the pill would pop in again and the
    // switch forget the live camera.
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (fault != null)
          Flexible(
            key: const ValueKey('fault'),
            flex: shared ? 0 : LiveviewChip.restFlex,
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: shared
                    ? math.max(
                        0,
                        box.maxWidth - corner - LiveviewChip.bareWidth(context),
                      )
                    : double.infinity,
              ),
              child: Padding(
                padding: const EdgeInsetsDirectional.only(
                  start: DashSpace.md,
                  top: DashSpace.md,
                ),
                // A pill does not ellipsize; on a narrow tile it shrinks
                // instead.
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: _faultPill(t, fault),
                ),
              ),
            ),
          ),
        // Mounted while it shows nothing too: it remembers the live one while
        // the printer is briefly away.
        Flexible(
          key: const ValueKey('camera'),
          flex: named ? LiveviewChip.flex : 0,
          fit: shared ? FlexFit.tight : FlexFit.loose,
          child: Align(
            alignment: shared
                ? AlignmentDirectional.topEnd
                : AlignmentDirectional.topStart,
            widthFactor: shared ? null : 1,
            heightFactor: 1,
            child: LiveviewChip(
              printerId: widget.item.printer.id,
              nameOptional: shared,
            ),
          ),
        ),
        if (shared) SizedBox(width: corner),
        if (named && fault == null) const Spacer(flex: LiveviewChip.restFlex),
      ],
    );
  }

  /// The camera fills the tile and the status sits on a scrim at its foot,
  /// drawn in the dark theme: the picture behind it is dark in either.
  Widget _cameraTile(
    BuildContext context, {
    required PrinterStatus? status,
    required HmsError? fault,
  }) {
    final l10n = AppLocalizations.of(context);
    final danger = DashTokens.of(context).danger;
    final printer = widget.item.printer;
    final printing = status?.isPrinting ?? false;
    final named = ref.watch(liveviewShownProvider(printer.id));
    // This tile draws no tick, so a print that ended under it is not drawn on
    // later, when the camera goes off and the tick appears.
    _celebrated = false;
    return logTag(
      'wall.tile',
      Material(
        color: Colors.black,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(DashRadius.xl),
        ),
        child: InkWell(
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) =>
                  CameraView(printerId: printer.id, printerName: printer.name),
            ),
          ),
          child: Theme(
            data: buildDashThemeData(
              Brightness.dark,
              brand: DashTokens.of(context).brand,
            ),
            child: Builder(
              builder: (context) {
                final t = DashTokens.of(context);
                return Stack(
                  fit: StackFit.expand,
                  children: [
                    LayoutBuilder(
                      builder: (context, box) => WallCamera(
                        printerId: printer.id,
                        cacheWidth: decodeWidth(
                          box.maxWidth * MediaQuery.devicePixelRatioOf(context),
                        ),
                        crowded: fault != null,
                        onCorner: (width) {
                          if (mounted) setState(() => _corner = width);
                        },
                      ),
                    ),
                    Align(
                      key: const ValueKey('corner'),
                      alignment: AlignmentDirectional.topStart,
                      child: LayoutBuilder(
                        builder: (context, box) =>
                            _topEdge(context, box, t, fault, named: named),
                      ),
                    ),
                    Align(
                      key: const ValueKey('caption'),
                      alignment: Alignment.bottomCenter,
                      // Its shade reaches the camera switch on a small tile
                      // and would take the taps.
                      child: IgnorePointer(
                        child: DecoratedBox(
                          decoration: const BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [Colors.transparent, Color(0xD9000000)],
                            ),
                          ),
                          child: SizedBox(
                            width: double.infinity,
                            child: Padding(
                              padding: const EdgeInsets.fromLTRB(
                                DashSpace.md,
                                DashSpace.xl,
                                DashSpace.md,
                                DashSpace.md,
                              ),
                              // A tile has a fixed size; at large text the caption
                              // scales down to it rather than spilling over the edge.
                              child: LayoutBuilder(
                                builder: (context, box) => FittedBox(
                                  fit: BoxFit.scaleDown,
                                  alignment: Alignment.bottomCenter,
                                  child: SizedBox(
                                    width: box.maxWidth,
                                    child: Column(
                                      mainAxisSize: MainAxisSize.min,
                                      crossAxisAlignment:
                                          CrossAxisAlignment.stretch,
                                      children: [
                                        Row(
                                          children: [
                                            Expanded(
                                              child: Text(
                                                printer.name,
                                                style: t.titleMd,
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                              ),
                                            ),
                                            const SizedBox(width: DashSpace.sm),
                                            _statePillBox(
                                              box,
                                              _pill(
                                                t,
                                                l10n,
                                                status,
                                                offline: false,
                                              ),
                                            ),
                                          ],
                                        ),
                                        if (printing) ...[
                                          const SizedBox(height: DashSpace.sm),
                                          ..._progress(t, l10n, status!),
                                        ],
                                        if (status?.shownPreheat
                                            case final preheat?) ...[
                                          const SizedBox(height: DashSpace.sm),
                                          _preheating(
                                            t,
                                            l10n,
                                            status!,
                                            preheat,
                                          ),
                                        ],
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    // Over the picture, as the shape's own stroke was: the red
                    // ring comes in over a tint when a fault appears.
                    Positioned.fill(
                      child: IgnorePointer(
                        child: TweenAnimationBuilder<Color?>(
                          tween: ColorTween(
                            end: fault == null
                                ? danger.withValues(alpha: 0)
                                : danger,
                          ),
                          duration: DashMotion.of(context, DashMotion.value),
                          curve: DashMotion.curve,
                          builder: (context, colour, _) => DecoratedBox(
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(
                                DashRadius.xl,
                              ),
                              border: Border.all(
                                color: colour ?? Colors.transparent,
                                width: DashStroke.regular,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  /// Bambu's short form (`0300_8004`): the full code the panel prints beside
  /// the same fault overflows a small tile's pill.
  Widget _faultPill(DashTokens t, HmsError fault) {
    final pops = _popFault;
    _popFault = false;
    return TweenAnimationBuilder<double>(
      // Pops in when the fault appears under the wall's eyes; a fault already
      // there when the tile was built is simply drawn.
      tween: Tween(begin: pops ? 0 : 1, end: 1),
      duration: DashMotion.of(context, DashMotion.tint),
      curve: Curves.easeOutBack,
      builder: (context, v, pill) => Opacity(
        opacity: v.clamp(0.0, 1.0),
        child: Transform.scale(scale: 0.6 + 0.4 * v, child: pill),
      ),
      child: DashPill(
        label: fault.shortCode ?? fault.displayCode,
        accent: t.danger,
        accentInk: t.dangerInk,
        icon: Icons.error_outline_rounded,
        dense: true,
      ),
    );
  }

  /// A job preheating the printer (#3839): the bar, the soak's countdown and
  /// the job. No Start now, as on the web's wall.
  Widget _preheating(
    DashTokens t,
    AppLocalizations l10n,
    PrinterStatus status,
    QueuePreheat preheat,
  ) => PreheatClock(
    preheat: preheat,
    builder: (context, now) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        PreheatBar(
          preheat: preheat,
          temperatures: status.temperatures,
          height: DashSize.d4,
          now: now,
        ),
        const SizedBox(height: DashSpace.sm),
        Wrap(
          spacing: DashSpace.md,
          runSpacing: DashSpace.xs,
          children: [
            if (preheatTimeLeft(l10n, preheat, now) case final left?)
              Text(left, style: t.monoValue),
            if (preheat.jobName case final name?)
              Text(
                name,
                style: t.monoLabel,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
          ],
        ),
      ],
    ),
  );

  List<Widget> _progress(
    DashTokens t,
    AppLocalizations l10n,
    PrinterStatus status,
  ) {
    final progress = status.progress;
    return [
      DashProgressBar(
        value: progress == null ? null : (progress / 100).clamp(0.0, 1.0),
        height: DashSize.d4,
        radius: DashRadius.xs,
        color: status.isPaused ? t.accentOrange : null,
      ),
      const SizedBox(height: DashSpace.sm),
      _meta(t, l10n, status),
    ];
  }

  Widget _meta(DashTokens t, AppLocalizations l10n, PrinterStatus status) {
    final remaining = status.remainingTime;
    return Wrap(
      spacing: DashSpace.md,
      runSpacing: DashSpace.xs,
      children: [
        if (remaining != null && remaining > 0)
          DashRollingText(formatMinutes(l10n, remaining), style: t.monoValue),
        if (status.reportsLayers)
          DashRollingText(
            'L ${status.layerNum}/${status.totalLayers}',
            style: t.monoLabel,
          ),
      ],
    );
  }
}

/// The width a tile's picture is decoded at: the tile's, rounded up to a step.
/// The side panel slides open and shut, so the tile's width changes every frame
/// for a moment; without the step each frame would decode at a new size.
@visibleForTesting
int decodeWidth(double pixels) => (pixels / 128).ceil() * 128;

/// A long state name shrinks: a tile has no height for a second line.
Widget _statePillBox(BoxConstraints row, Widget pill) => ConstrainedBox(
  constraints: BoxConstraints(maxWidth: row.maxWidth * 0.65),
  child: FittedBox(fit: BoxFit.scaleDown, child: pill),
);
