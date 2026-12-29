import 'dart:async';

import 'package:app_diagnostics/app_diagnostics.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/api/action_outcome.dart';
import '../../core/models/ai_detection.dart';
import '../../core/models/liveview_camera.dart';
import '../../core/theme/dash_theme.dart';
import '../../l10n/app_localizations.dart';
import '../../providers.dart';
import '../common/outcome_snack.dart';
import '../dashboard/ai_detection_providers.dart';
import '../dashboard/controls_providers.dart';
import '../dashboard/providers.dart';
import '../dashboard/ws_providers.dart';
import 'liveview_bar.dart';
import 'liveview_switch.dart';

/// Failure detection waiting for its camera: the one it reads and the one that
/// is live instead.
typedef DetectionPause = ({LiveviewCamera wanted, LiveviewCamera live});

/// Whether detection of a monitored print waits because the printer's other
/// camera is live (#3870), or null.
///
/// Worked out from the cameras and not from [AiDetectionClass.paused]: the
/// server notices a switch at its next check, some ten seconds on, both ways.
final detectionPauseProvider = Provider.autoDispose
    .family<DetectionPause?, int>((ref, printerId) {
      final detection = ref.watch(aiDetectionForProvider(printerId));
      // Not checking for a reason of its own, which switching does not cure.
      if (detection == null || detection.cls == AiDetectionClass.error) {
        return null;
      }
      final status = ref.watch(
        printerStatusesProvider.select((m) => m[printerId]),
      );
      if (!liveviewSwitchApplies(status, externalCamera: false)) return null;
      final printer = ref.watch(
        dashboardProvider.select(
          (d) => d.printers
              ?.where((p) => p.printer.id == printerId)
              .firstOrNull
              ?.printer,
        ),
      );
      if (printer == null || printer.hasExternalCamera) return null;
      final live = status!.activeCamera;
      final wanted = printer.detectionCamera ?? LiveviewCamera.chamber;
      return live == null || live == wanted
          ? null
          : (wanted: wanted, live: live);
    });

/// "Detection paused" as a line of its own, opening the way out of it. Nothing
/// while detection is not paused.
class DetectionPausedLink extends ConsumerStatefulWidget {
  const DetectionPausedLink({super.key, required this.printerId});

  final int printerId;

  @override
  ConsumerState<DetectionPausedLink> createState() =>
      _DetectionPausedLinkState();
}

class _DetectionPausedLinkState extends ConsumerState<DetectionPausedLink> {
  @override
  void initState() {
    super.initState();
    // Detection is polled for the dashboard only; opened from another tab, the
    // camera asks once, and the live camera does the rest.
    Future.microtask(() {
      if (mounted && !ref.read(dashboardWatchedProvider)) {
        unawaited(ref.read(aiDetectionProvider.notifier).refresh());
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final pause = ref.watch(detectionPauseProvider(widget.printerId));
    if (pause == null) return const SizedBox.shrink();
    final t = DashTokens.of(context);
    return Semantics(
      button: true,
      liveRegion: true,
      child: InkWell(
        borderRadius: BorderRadius.circular(DashRadius.md),
        onTap: () => openDetectionPause(context, widget.printerId, pause),
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            minHeight: kMinInteractiveDimension,
          ),
          child: Row(
            children: [
              // Not scaled: at 200 % text the longest word needs the room.
              Icon(
                Icons.visibility_off_outlined,
                size: DashIcon.md,
                applyTextScaling: false,
                color: t.warningInk,
              ),
              const SizedBox(width: DashSpace.sm),
              Expanded(
                child: Text(
                  AppLocalizations.of(context).aiDetectionPaused,
                  style: t.bodyStrong.copyWith(
                    color: t.warningInk,
                    decoration: TextDecoration.underline,
                    decorationColor: t.warningInk,
                  ),
                ),
              ),
            ],
          ),
        ),
      ).tagged('detection.paused'),
    );
  }
}

void openDetectionPause(
  BuildContext context,
  int printerId,
  DetectionPause pause,
) => dashSurfaceSheet<void>(
  context,
  builder: (_) => _DetectionPauseSheet(printerId: printerId, pause: pause),
);

/// Why detection waits and the web's two ways out of it (`CameraNotLiveNotice`):
/// switch back, or have detection read the live camera. A session allowed
/// neither reads the reason only. Closes once detection is no longer paused,
/// whoever saw to it.
class _DetectionPauseSheet extends ConsumerStatefulWidget {
  const _DetectionPauseSheet({required this.printerId, required this.pause});

  final int printerId;
  final DetectionPause pause;

  @override
  ConsumerState<_DetectionPauseSheet> createState() =>
      _DetectionPauseSheetState();
}

class _DetectionPauseSheetState extends ConsumerState<_DetectionPauseSheet> {
  bool _saving = false;
  bool _closed = false;

  /// Once, and its own route: an action and the pause it ends would each close
  /// one, and a dialog or a page may have come on top by then. Removing a sheet
  /// that is already sliding away does nothing.
  void _close() {
    if (_closed || !mounted) return;
    _closed = true;
    final route = ModalRoute.of(context);
    if (route == null) return;
    if (route.isCurrent) {
      Navigator.of(context).pop();
    } else {
      Navigator.of(context).removeRoute(route);
    }
  }

  Future<void> _switchBack() async {
    final messenger = ScaffoldMessenger.of(context);
    final l10n = AppLocalizations.of(context);
    final switches = ref.read(liveviewSwitchProvider.notifier);
    final result = await switches.switchTo(
      widget.printerId,
      widget.pause.wanted,
    );
    if (result != null && messenger.mounted) {
      sayLiveviewResult(messenger, l10n, switches, widget.printerId, result);
    }
    _close();
  }

  Future<void> _readLive() async {
    final messenger = ScaffoldMessenger.of(context);
    final l10n = AppLocalizations.of(context);
    final printers = ref.read(printersRepositoryProvider);
    // Not `ref`: the save outlives a sheet dismissed meanwhile.
    final container = ProviderScope.containerOf(context, listen: false);
    final server = container.read(serverProfileProvider);
    bool sameServer() => container.read(serverProfileProvider) == server;
    setState(() => _saving = true);
    try {
      final outcome = await runAction(
        () => printers.saveDetectionCamera(
          widget.printerId,
          camera: widget.pause.live,
        ),
        logId: 'detection.read_live',
        onSuccess: () async {
          if (sameServer() && container.exists(dashboardProvider)) {
            await container.read(dashboardProvider.notifier).refresh();
          }
        },
      );
      if (messenger.mounted && sameServer()) {
        snackOutcome(messenger, outcome, l10n, fallback: l10n.editPrinterSaved);
      }
      _close();
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    // Watched, not listened to: it may have changed before the first build.
    if (ref.watch(detectionPauseProvider(widget.printerId)) != widget.pause) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _close());
    }
    final t = DashTokens.of(context);
    final l10n = AppLocalizations.of(context);
    final wanted = liveviewCameraName(l10n, widget.pause.wanted);
    final live = liveviewCameraName(l10n, widget.pause.live);
    final pending = ref.watch(
      liveviewSwitchProvider.select((m) => m[widget.printerId]?.pending),
    );
    final idle = pending == null && !_saving;
    Widget hint(String text) => Padding(
      padding: const EdgeInsets.only(top: DashSpace.xs),
      child: Text(text, style: t.label, textAlign: TextAlign.center),
    );

    return FittedSheetSurface(
      child: SingleChildScrollView(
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
            Row(
              children: [
                Icon(Icons.visibility_off_outlined, color: t.warningInk),
                const SizedBox(width: DashSpace.sm),
                Expanded(child: Text(l10n.aiDetectionPaused, style: t.titleLg)),
              ],
            ),
            const SizedBox(height: DashSpace.md),
            Text(l10n.aiDetectionPausedWhy(wanted, live), style: t.body),
            if (!ref.watch(
              controlRefusedProvider(ControlPermission.control),
            )) ...[
              const SizedBox(height: DashSpace.xl),
              FilledButton(
                style: dashPrimaryButtonStyle(t),
                onPressed: idle ? _switchBack : null,
                child: Text(
                  pending == null
                      ? l10n.aiDetectionSwitchBack(wanted)
                      : l10n.liveviewSwitching(
                          liveviewCameraName(l10n, pending),
                        ),
                  textAlign: TextAlign.center,
                ),
              ).tagged('detection.switch_back'),
              hint(l10n.editPrinterDetectionAtStartHelp),
            ],
            if (ref.watch(canUpdatePrintersProvider)) ...[
              const SizedBox(height: DashSpace.lg),
              OutlinedButton(
                onPressed: idle ? _readLive : null,
                child: Text(
                  l10n.aiDetectionReadLive(live),
                  textAlign: TextAlign.center,
                ),
              ).tagged('detection.read_live'),
              hint(l10n.aiDetectionReadLiveHelp),
            ],
          ],
        ),
      ),
    );
  }
}
