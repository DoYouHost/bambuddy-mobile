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
import '../dashboard/widgets/printer_state_pill.dart';
import 'wall_camera.dart';
import '../../l10n/app_localizations.dart';

/// One printer on the wall: name, state, progress, time left, layer, the first
/// active fault, or that the printer is gone (docs/tv-flavor.md §13.1).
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

class _WallTileState extends ConsumerState<WallTile> {
  final _debounce = OfflineDebounce();

  // No status at all is the roster without a frame: unreachable, as the
  // printer card reads it.
  bool? _reachability(PrinterStatus? status) =>
      status == null ? false : status.connected;

  @override
  void initState() {
    super.initState();
    _debounce.seed(_reachability(widget.item.status));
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
        if (mounted) setState(() {});
      },
    );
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
    final fault = offline
        ? null
        : firstDisplayableHmsError(
            status,
            describe: HmsCatalog.instance.describe,
          );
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
      return _cameraTile(context, status: status, fault: fault);
    }

    return Container(
      decoration: t.cardBox.copyWith(
        border: fault == null
            ? null
            : Border.all(color: t.danger, width: DashStroke.regular),
      ),
      padding: const EdgeInsets.all(DashSpace.md),
      child: Opacity(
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
                    printerStatePill(t, l10n, status, offline: offline),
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
                child: offline
                    ? Icon(
                        Icons.cloud_off_rounded,
                        size: DashIcon.xl,
                        color: t.textTertiary,
                      )
                    : printing && progress != null
                    ? FittedBox(
                        child: Text(
                          '${status!.progressPercent}%',
                          style: t.monoDisplay.copyWith(
                            fontSize: DashFontSize.numeral,
                          ),
                        ),
                      )
                    : const SizedBox.shrink(),
              ),
            ),
            if (printing) ..._progress(t, l10n, status!),
            if (preheat != null) _preheating(t, l10n, status!, preheat),
          ],
        ),
      ),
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
    return logTag(
      'wall.tile',
      Material(
        color: Colors.black,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(DashRadius.xl),
          side: fault == null
              ? BorderSide.none
              : BorderSide(color: danger, width: DashStroke.regular),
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
                        cacheWidth:
                            (box.maxWidth *
                                    MediaQuery.devicePixelRatioOf(context))
                                .round(),
                      ),
                    ),
                    if (fault != null)
                      Align(
                        alignment: AlignmentDirectional.topStart,
                        child: Padding(
                          padding: const EdgeInsets.all(DashSpace.sm),
                          // A pill does not ellipsize; on a narrow tile it
                          // shrinks instead.
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: _faultPill(t, fault),
                          ),
                        ),
                      ),
                    Align(
                      alignment: Alignment.bottomCenter,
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
                                            printerStatePill(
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
                                        _preheating(t, l10n, status!, preheat),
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
  Widget _faultPill(DashTokens t, HmsError fault) => DashPill(
    label: fault.shortCode ?? fault.displayCode,
    accent: t.danger,
    accentInk: t.dangerInk,
    icon: Icons.error_outline_rounded,
    dense: true,
  );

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
          Text(formatMinutes(l10n, remaining), style: t.monoValue),
        if (status.reportsLayers)
          Text(
            'L ${status.layerNum}/${status.totalLayers}',
            style: t.monoLabel,
          ),
      ],
    );
  }
}

/// A long state name shrinks: a tile has no height for a second line.
Widget _statePillBox(BoxConstraints row, Widget pill) => ConstrainedBox(
  constraints: BoxConstraints(maxWidth: row.maxWidth * 0.65),
  child: FittedBox(fit: BoxFit.scaleDown, child: pill),
);
