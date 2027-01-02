import 'dart:async';

import 'package:flutter/foundation.dart' show mapEquals, visibleForTesting;
import 'package:flutter/services.dart' show PlatformException;
import 'package:flutter_foreground_task/flutter_foreground_task.dart';

import '../app_context.dart';
import 'background_sync.dart';
import 'print_monitor_task_handler.dart';

/// The foreground service's own notification. Passed explicitly because the
/// plugin otherwise picks 1000 — where the print alert bands start, so an alert
/// for the printer with that row id would take the service's notification over
/// and the next service update would wipe the alert. Kept below every band in
/// [PrintMonitor].
const int foregroundServiceNotificationId = 1;

/// Keeping print monitoring alive while the app is not in the foreground.
/// Knows no transport details on purpose — lifecycle code only calls
/// [start]/[stop].
abstract class BackgroundMonitor {
  /// Starts monitoring in the background (idempotent).
  ///
  /// Returns whether it actually started something. False means a service was
  /// already running — and one left over from before never runs its start-up
  /// code again, so anything the app decided since has not reached it.
  ///
  /// Throws when the platform refused, with nothing running then.
  Future<bool> start();

  /// Stops monitoring in the background (idempotent).
  ///
  /// Returns whether it actually stopped something. Callers log against this
  /// rather than against having asked, so a stop only reaches the record when a
  /// service really ended.
  Future<bool> stop();

  /// Whether monitoring is currently running.
  Future<bool> isRunning();

  /// Tells a monitor that is already running to re-read [what] from preferences.
  /// For [BackgroundSync.servers] it is over once the monitor has acted on it, or
  /// has had long enough: a removed server is then not watched any more.
  ///
  /// Why it is needed at all is [BackgroundSync]'s own doc.
  FutureOr<void> sync(BackgroundSync what);
}

/// Hosts [PrintMonitorTaskHandler] in its own isolate inside a real Android
/// foreground service.
class ForegroundServiceMonitor implements BackgroundMonitor {
  @override
  Future<bool> start() async {
    if (await FlutterForegroundTask.isRunningService) return false;
    final l10n = systemAppLocalizations();
    final result = await FlutterForegroundTask.startService(
      serviceId: foregroundServiceNotificationId,
      // Must name the same type the manifest declares, or `startForeground`
      // throws on Android 14+. Why this one rather than `dataSync` is in the
      // manifest, next to the declaration.
      serviceTypes: const [ForegroundServiceTypes.connectedDevice],
      notificationTitle: l10n.bgServiceTitle,
      notificationText: l10n.bgServiceText,
      // The manifest's meta-data names `ic_stat_notify`; without it the
      // plugin falls back to the launcher icon. Kept across `updateService`.
      notificationIcon: const NotificationIcon(
        metaDataName:
            'page.codeberg.morganmlgman.bambuddy_mobile.NOTIFICATION_ICON',
      ),
      callback: startCallback,
    );
    // The plugin catches everything and hands it back as a value.
    if (result is ServiceRequestFailure) {
      // Android restarted an old one since the question above. Its own side
      // reports that under the same name.
      final error = result.error;
      if (error is ServiceAlreadyStartedException ||
          error is PlatformException &&
              error.code == 'ServiceAlreadyStartedException') {
        return false;
      }
      throw error;
    }
    return true;
  }

  /// Over the communication port `main` already opens — the only way to reach an
  /// isolate that is past its own start-up.
  @override
  Future<void> sync(BackgroundSync what) async {
    if (what != BackgroundSync.servers) {
      return FlutterForegroundTask.sendDataToTask(what.message);
    }
    try {
      if (!await FlutterForegroundTask.isRunningService) return;
    } on Object {
      // No platform to run one.
      return;
    }
    // Numbered, or the answer to an earlier message would end the wait for this one.
    final ack = {BackgroundSync.ackKey: ++_asked};
    final done = Completer<void>();
    void onAnswer(Object data) {
      if (mapEquals(data is Map ? data : null, ack) && !done.isCompleted) {
        done.complete();
      }
    }

    FlutterForegroundTask.addTaskDataCallback(onAnswer);
    try {
      FlutterForegroundTask.sendDataToTask({...what.message, ...ack});
      await done.future.timeout(answerWithin, onTimeout: () {});
    } finally {
      FlutterForegroundTask.removeTaskDataCallback(onAnswer);
    }
  }

  static int _asked = 0;

  /// How long a service may take to act. Changed by tests only.
  @visibleForTesting
  static Duration answerWithin = const Duration(seconds: 3);

  @override
  Future<bool> stop() async {
    if (!await FlutterForegroundTask.isRunningService) return false;
    await FlutterForegroundTask.stopService();
    return true;
  }

  @override
  Future<bool> isRunning() => FlutterForegroundTask.isRunningService;
}
