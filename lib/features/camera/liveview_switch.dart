import 'package:clock/clock.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/action_outcome.dart';
import '../../core/api/api_exceptions.dart';
import '../../core/models/ai_detection.dart';
import '../../core/models/liveview_camera.dart';
import '../../core/models/printer.dart';
import '../../core/models/printer_status.dart';
import '../../providers.dart';
import '../dashboard/controls_providers.dart';
import '../dashboard/providers.dart';
import '../dashboard/ws_providers.dart';

/// Whether the live-view switch applies (#3870): connected, two cameras, the
/// printer's own.
bool liveviewSwitchApplies(
  PrinterStatus? status, {
  required bool externalCamera,
}) =>
    !externalCamera &&
    status?.connected == true &&
    (status?.cameras?.length ?? 0) > 1;

/// Whether the printer's picture comes from an external camera; an unread roster
/// counts as one.
bool liveviewExternalOf(DashboardState dashboard, int printerId) =>
    dashboard.printers?.any(
      (p) => p.printer.id == printerId && p.printer.hasExternalCamera,
    ) ??
    true;

/// Whether a printer's pictures say which camera is live. Asks for the roster
/// only for a printer with two cameras, since that starts its poll.
final liveviewShownProvider = Provider.autoDispose.family<bool, int>((
  ref,
  printerId,
) {
  final (applies, named) = ref.watch(
    printerStatusesProvider.select(
      (m) => (
        liveviewSwitchApplies(m[printerId], externalCamera: false),
        m[printerId]?.activeCamera != null,
      ),
    ),
  );
  if (!applies) return false;
  if (ref.watch(
    dashboardProvider.select((d) => liveviewExternalOf(d, printerId)),
  )) {
    return false;
  }
  // A camera this build does not know has no name, only a switch.
  return named || !ref.watch(controlRefusedProvider(ControlPermission.control));
});

/// Whether to offer the choice of failure detection's camera, as the web's
/// `pickerApplies`. An offline printer lists no cameras, so a choice saved
/// before (only possible with two) keeps it shown.
bool detectionCameraPickerApplies(Printer printer, PrinterStatus? status) {
  if (printer.hasExternalCamera) return false;
  final cameras = status?.cameras?.length ?? 0;
  if (cameras > 1) return true;
  return cameras == 0 &&
      (printer.detectionCamera != null ||
          printer.detectionCameraAtPrintStart == true);
}

/// Failure detection waiting for its camera: the one it reads and the one that
/// is live instead.
typedef DetectionPause = ({LiveviewCamera wanted, LiveviewCamera live});

/// Whether detection of a monitored print waits because the printer's other
/// camera is live (#3870), or null.
///
/// Worked out from the cameras and not from [AiDetectionClass.paused]: the
/// server notices a switch at its next check, some ten seconds on, both ways.
DetectionPause? detectionPauseOf(
  AiDetection? detection,
  PrinterStatus? status,
  Printer? printer,
) {
  // An error is not checking for a reason of its own, which switching does not
  // cure.
  if (detection == null || detection.cls == AiDetectionClass.error) return null;
  if (printer == null ||
      !liveviewSwitchApplies(
        status,
        externalCamera: printer.hasExternalCamera,
      )) {
    return null;
  }
  final live = status!.activeCamera;
  final wanted = printer.detectionCamera ?? LiveviewCamera.chamber;
  return live == null || live == wanted ? null : (wanted: wanted, live: live);
}

/// How long after a 504 the printer may still switch and it counts as ours,
/// and how long a confirmed switch waits for its status.
const liveviewLateSwitch = Duration(seconds: 10);

/// What became of a switch. No `==`, so two alike are still two pieces of news.
class LiveviewResult {
  LiveviewResult(this.camera, this.outcome);

  final LiveviewCamera camera;
  final ActionOutcome outcome;

  /// Set by whoever tells the user, so that it is told once.
  bool said = false;
}

/// The switching of one printer's live view from this app.
class LiveviewSwitchState {
  const LiveviewSwitchState({
    this.attempt = 0,
    this.pending,
    this.settled,
    this.last,
  });

  /// Which switch this is, so a viewer claims each one once.
  final int attempt;

  /// The camera being switched to, while the request runs.
  final LiveviewCamera? pending;

  /// A switch that was confirmed, or answered 504, and until when its status
  /// change still counts as ours.
  final ({LiveviewCamera camera, DateTime until, bool confirmed})? settled;

  /// How the last switch ended, for the UI to say once.
  final LiveviewResult? last;

  /// The camera of a switch the printer did not confirm (504), for "try again".
  /// Read with [unconfirmedUntil]: nothing clears it when that passes.
  LiveviewCamera? get unconfirmed =>
      settled?.confirmed == false ? settled!.camera : null;

  DateTime? get unconfirmedUntil =>
      settled?.confirmed == false ? settled!.until : null;

  /// Whether the live view turning to [camera] at [now] is this app's doing.
  bool claims(LiveviewCamera camera, DateTime now) =>
      pending == camera ||
      (settled?.camera == camera && !now.isAfter(settled!.until));
}

final liveviewSwitchProvider =
    NotifierProvider<LiveviewSwitchNotifier, Map<int, LiveviewSwitchState>>(
      LiveviewSwitchNotifier.new,
    );

/// Switches live views, one switch at a time per printer across every surface
/// showing it (the web's `useLiveviewCamera`). Watch it while a switch can be
/// started: an unwatched provider does not hear the late confirmation.
class LiveviewSwitchNotifier extends Notifier<Map<int, LiveviewSwitchState>> {
  int _server = 0;
  int _attempts = 0;
  final _seen = <int, LiveviewCamera>{};

  @override
  Map<int, LiveviewSwitchState> build() {
    ref.watch(serverProfileProvider);
    _server++;
    _seen.clear();
    ref.listen(printerStatusesProvider, (_, next) => _confirmLate(next));
    return const {};
  }

  /// Whether no other viewer of the printer has seen [camera] live yet, so that
  /// a change is told once: a wall tile under the full screen it opened hears
  /// of it as well.
  bool firstToSee(int printerId, LiveviewCamera camera) {
    if (_seen[printerId] == camera) return false;
    _seen[printerId] = camera;
    return true;
  }

  /// Null when nothing was sent (that camera is live, or a switch is running),
  /// or when the answer came for a server no longer in use.
  Future<LiveviewResult?> switchTo(int printerId, LiveviewCamera camera) async {
    final live = ref.read(printerStatusesProvider)[printerId]?.activeCamera;
    if (camera == live || state[printerId]?.pending != null) return null;
    final attempt = ++_attempts;
    final server = _server;
    _set(printerId, LiveviewSwitchState(attempt: attempt, pending: camera));
    try {
      await ref
          .read(printerCommandsRepositoryProvider)
          .setLiveviewCamera(printerId, camera);
      if (!ref.mounted || server != _server) return null;
      // Status first: whoever sees it change still finds the switch pending.
      ref
          .read(printerStatusesProvider.notifier)
          .liveviewSwitched(printerId, camera);
      return _settle(printerId, attempt, camera, ActionOutcome.ok);
    } catch (e) {
      if (!ref.mounted || server != _server) {
        if (e is! AppApiException) rethrow;
        return null;
      }
      if (e is! AppApiException) {
        _set(printerId, LiveviewSwitchState(attempt: attempt));
        rethrow;
      }
      // The report may have arrived while the server was giving up.
      if (_isLate(e) &&
          ref.read(printerStatusesProvider)[printerId]?.activeCamera ==
              camera) {
        ref
            .read(printerStatusesProvider.notifier)
            .liveviewSwitched(printerId, camera);
        return _settle(printerId, attempt, camera, ActionOutcome.ok);
      }
      final outcome = ActionOutcome.failed(e, action: 'printer.liveview');
      if (outcome.isForbidden) {
        ref
            .read(controlsProvider.notifier)
            .noteRefused(ControlPermission.control);
      }
      return _settle(printerId, attempt, camera, outcome);
    }
  }

  /// The printer has not confirmed in time, but may still switch.
  bool _isLate(Object? error) =>
      error is ApiException && error.statusCode == 504;

  /// [switchTo] again after [failed], or its success if the printer switched
  /// after all. The button outlives the screen, so it does nothing once that
  /// is old news: a switch to another camera, or another server.
  Future<LiveviewResult?> retry(int printerId, LiveviewResult failed) async {
    final camera = failed.camera;
    final switching = state[printerId];
    final last = switching?.last;
    if (switching == null || last?.camera != camera) return null;
    if (ref.read(printerStatusesProvider)[printerId]?.activeCamera == camera) {
      return last!.outcome.isOk
          ? last
          : _settle(printerId, switching.attempt, camera, ActionOutcome.ok);
    }
    return switchTo(printerId, camera);
  }

  LiveviewResult _settle(
    int printerId,
    int attempt,
    LiveviewCamera camera,
    ActionOutcome outcome,
  ) {
    final late = outcome is ActionFailed && _isLate(outcome.error);
    final result = LiveviewResult(camera, outcome);
    _set(
      printerId,
      LiveviewSwitchState(
        attempt: attempt,
        settled: outcome.isOk || late
            ? (
                camera: camera,
                until: clock.now().add(liveviewLateSwitch),
                confirmed: outcome.isOk,
              )
            : null,
        last: result,
      ),
    );
    return result;
  }

  /// Turns a 504 into a success once a status names the camera in time.
  void _confirmLate(Map<int, PrinterStatus> statuses) {
    for (final MapEntry(key: id, value: switching) in state.entries) {
      final settled = switching.settled;
      if (settled == null ||
          settled.confirmed ||
          statuses[id]?.activeCamera != settled.camera ||
          clock.now().isAfter(settled.until)) {
        continue;
      }
      _set(
        id,
        LiveviewSwitchState(
          attempt: switching.attempt,
          settled: (
            camera: settled.camera,
            until: settled.until,
            confirmed: true,
          ),
          last: LiveviewResult(settled.camera, ActionOutcome.ok),
        ),
      );
    }
  }

  void _set(int printerId, LiveviewSwitchState next) =>
      state = {...state, printerId: next};
}

/// Follows one viewer's printer for "the live camera changed". The server
/// restarts its own capture inside the open stream on a switch, so the viewer
/// keeps its connection; this only says that the picture is about to change,
/// and whether to tell the user somebody else did it.
class LiveviewChangeDetector {
  LiveviewCamera? _seen;
  int? _claimed;

  /// Null unless the camera differs from the last one seen. The first sighting,
  /// a disconnect and an external camera are never changes.
  ({LiveviewCamera camera, bool ours})? observe(
    PrinterStatus? status, {
    required bool externalCamera,
    required LiveviewSwitchState own,
  }) {
    if (externalCamera) {
      // Forgotten: the camera named once it is turned off is a first sighting.
      _seen = null;
      return null;
    }
    final camera = status?.activeCamera;
    if (camera == null || status?.connected == false) return null;
    final seen = _seen;
    _seen = camera;
    if (seen == null) {
      // A viewer opened after our switch was over must not take a later one for
      // it. One still unconfirmed may yet come.
      if (own.pending == null && own.unconfirmed == null) {
        _claimed = own.attempt;
      }
      return null;
    }
    if (seen == camera) return null;
    final ours = own.attempt != _claimed && own.claims(camera, clock.now());
    if (ours) _claimed = own.attempt;
    return (camera: camera, ours: ours);
  }
}
