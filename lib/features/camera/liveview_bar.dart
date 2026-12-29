import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/api/action_outcome.dart';
import '../../core/api/api_exceptions.dart';
import '../../core/models/liveview_camera.dart';
import '../../core/models/printer_status.dart';
import '../../core/theme/dash_theme.dart';
import '../../l10n/app_localizations.dart';
import '../../l10n/error_messages.dart';
import '../dashboard/controls_providers.dart';
import '../dashboard/providers.dart';
import '../dashboard/ws_providers.dart';
import 'detection_pause.dart';
import 'liveview_switch.dart';

/// Names a live-view camera. BirdsEye is Bambu's product name, never translated.
String liveviewCameraName(AppLocalizations l10n, LiveviewCamera camera) =>
    switch (camera) {
      LiveviewCamera.chamber => l10n.liveviewChamber,
      LiveviewCamera.birdseye => 'BirdsEye',
    };

/// How long "Try again" stays within reach, as on the web.
const _retryShownFor = Duration(seconds: 10);

/// Says how a switch ended, once. Touches neither `context` nor `ref`: "Try
/// again" outlives the screen that offered it.
void sayLiveviewResult(
  ScaffoldMessengerState messenger,
  AppLocalizations l10n,
  LiveviewSwitchNotifier switches,
  int printerId,
  LiveviewResult result,
) {
  if (result.said) return;
  result.said = true;
  final camera = result.camera;
  switch (result.outcome) {
    case ActionOk():
      messenger.snack(
        l10n.liveviewSwitched(liveviewCameraName(l10n, camera)),
        clearQueue: true,
      );
    case ActionFailed(error: ApiException(statusCode: 504)):
      messenger.snack(
        l10n.liveviewNotConfirmed,
        clearQueue: true,
        duration: _retryShownFor,
        persist: false,
        action: SnackBarAction(
          label: l10n.retry,
          onPressed: () async {
            final again = await switches.retry(printerId, result);
            if (again != null && messenger.mounted) {
              sayLiveviewResult(messenger, l10n, switches, printerId, again);
            }
          },
        ),
      );
    case final failed:
      if (failed.messageFor(l10n) case final message?) {
        messenger.snack(message, clearQueue: true);
      }
  }
}

/// Under the picture of a printer with two live-view cameras (#3870): the
/// switch, or only which one is live for a session that may not control. Empty
/// for any other printer. Also what tells the user how a switch ended and that
/// somebody else made one.
class LiveviewBar extends ConsumerStatefulWidget {
  const LiveviewBar({super.key, required this.printerId});

  final int printerId;

  @override
  ConsumerState<LiveviewBar> createState() => _LiveviewBarState();
}

class _LiveviewBarState extends ConsumerState<LiveviewBar> {
  final _changes = LiveviewChangeDetector();

  int get _id => widget.printerId;

  /// Asked only for a printer with two cameras: this starts the roster poll
  /// where no dashboard runs one. An unread roster counts as external, so that
  /// no switch is offered that may do nothing to the picture.
  bool _externalOf(DashboardState dashboard) =>
      dashboard.printers?.any(
        (p) => p.printer.id == _id && p.printer.hasExternalCamera,
      ) ??
      true;

  LiveviewSwitchState _switchOf(Map<int, LiveviewSwitchState> all) =>
      all[_id] ?? const LiveviewSwitchState();

  ({LiveviewCamera camera, bool ours})? _observe(PrinterStatus? status) =>
      _changes.observe(
        status,
        externalCamera:
            (status?.cameras?.length ?? 0) > 1 &&
            _externalOf(ref.read(dashboardProvider)),
        own: _switchOf(ref.read(liveviewSwitchProvider)),
      );

  @override
  void initState() {
    super.initState();
    _observe(ref.read(printerStatusesProvider)[_id]);
  }

  void _switch(LiveviewCamera camera) =>
      ref.read(liveviewSwitchProvider.notifier).switchTo(_id, camera);

  void _say(LiveviewResult result) => sayLiveviewResult(
    ScaffoldMessenger.of(context),
    AppLocalizations.of(context),
    ref.read(liveviewSwitchProvider.notifier),
    _id,
    result,
  );

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    ref.listen(liveviewSwitchProvider.select((m) => m[_id]?.last), (_, last) {
      if (last != null) _say(last);
    });
    ref.listen(printerStatusesProvider.select((m) => m[_id]), (_, status) {
      final change = _observe(status);
      if (change == null || change.ours) return;
      ScaffoldMessenger.of(context).snack(
        l10n.liveviewChangedElsewhere(liveviewCameraName(l10n, change.camera)),
        clearQueue: true,
      );
    });

    final status = ref.watch(printerStatusesProvider.select((m) => m[_id]));
    if (!liveviewSwitchApplies(status, externalCamera: false)) {
      return const SizedBox.shrink();
    }
    // The camera live when the external one goes is a first sighting.
    ref.listen(
      dashboardProvider.select(_externalOf),
      (_, _) => _observe(ref.read(printerStatusesProvider)[_id]),
    );
    if (ref.watch(dashboardProvider.select(_externalOf))) {
      return const SizedBox.shrink();
    }
    final active = status!.activeCamera;
    final Widget child;
    if (ref.watch(controlRefusedProvider(ControlPermission.control))) {
      // A camera this build does not know is not named.
      if (active == null) return const SizedBox.shrink();
      child = Text(
        l10n.liveviewNow(liveviewCameraName(l10n, active)),
        textAlign: TextAlign.center,
        style: const TextStyle(color: Colors.white),
      );
    } else {
      child = DashSegToggle<LiveviewCamera?>(
        id: 'camera.switch',
        selected: active,
        segments: [
          for (final camera in status.cameras!)
            (
              value: camera,
              label: liveviewCameraName(l10n, camera),
              icon: null,
            ),
        ],
        onChanged: (camera) => _switch(camera!),
      );
    }
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(DashSpace.lg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            DetectionPausedLink(printerId: _id),
            child,
          ],
        ),
      ),
    );
  }
}

/// Over the picture while a switch runs: the printer takes seconds to answer.
class LiveviewSwitching extends ConsumerWidget {
  const LiveviewSwitching({super.key, required this.printerId});

  final int printerId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pending = ref.watch(
      liveviewSwitchProvider.select((m) => m[printerId]?.pending),
    );
    if (pending == null) return const SizedBox.shrink();
    final l10n = AppLocalizations.of(context);
    return IgnorePointer(
      child: Semantics(
        liveRegion: true,
        child: Container(
          margin: const EdgeInsets.all(DashSpace.lg),
          padding: const EdgeInsets.all(DashSpace.md),
          decoration: BoxDecoration(
            color: Colors.black87,
            borderRadius: BorderRadius.circular(DashRadius.lg),
          ),
          child: Text(
            l10n.liveviewSwitching(liveviewCameraName(l10n, pending)),
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.white),
          ),
        ),
      ),
    );
  }
}
