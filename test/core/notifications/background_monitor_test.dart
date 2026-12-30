import 'package:bambuddy_mobile/core/notifications/background_monitor.dart';
import 'package:flutter/services.dart';
import 'package:flutter_foreground_task/flutter_foreground_task.dart';
import 'package:flutter_foreground_task/flutter_foreground_task_platform_interface.dart';
import 'package:flutter_test/flutter_test.dart';

/// The plugin's channel, of which only a start is asked here.
class _Platform extends FlutterForegroundTaskPlatform {
  bool running = false;
  String? refusal;
  int starts = 0;

  @override
  Future<bool> get isRunningService async => running;

  @override
  Future<void> startService({
    required AndroidNotificationOptions androidNotificationOptions,
    required IOSNotificationOptions iosNotificationOptions,
    required ForegroundTaskOptions foregroundTaskOptions,
    int? serviceId,
    List<ForegroundServiceTypes>? serviceTypes,
    required String notificationTitle,
    required String notificationText,
    NotificationIcon? notificationIcon,
    List<NotificationButton>? notificationButtons,
    String? notificationInitialRoute,
    Function? callback,
  }) async {
    starts++;
    if (refusal case final code?) throw PlatformException(code: code);
    running = true;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late _Platform platform;

  setUp(() {
    final real = FlutterForegroundTaskPlatform.instance;
    final skipped = FlutterForegroundTask.skipServiceResponseCheck;
    FlutterForegroundTaskPlatform.instance = platform = _Platform();
    FlutterForegroundTask.skipServiceResponseCheck = true;
    FlutterForegroundTask.init(
      androidNotificationOptions: AndroidNotificationOptions(
        channelId: 'c',
        channelName: 'c',
      ),
      iosNotificationOptions: const IOSNotificationOptions(),
      foregroundTaskOptions: ForegroundTaskOptions(
        eventAction: ForegroundTaskEventAction.nothing(),
      ),
    );
    addTearDown(() {
      FlutterForegroundTaskPlatform.instance = real;
      FlutterForegroundTask.skipServiceResponseCheck = skipped;
      FlutterForegroundTask.resetStatic();
    });
  });

  test('a start says whether it was this one that started it', () async {
    expect(await ForegroundServiceMonitor().start(), isTrue);
    expect(await ForegroundServiceMonitor().start(), isFalse);
    expect(platform.starts, 1);
  });

  test('one that came back in the meantime was already running', () async {
    platform.refusal = 'ServiceAlreadyStartedException';
    expect(await ForegroundServiceMonitor().start(), isFalse);
  });

  test('a start Android refused is not reported as one', () async {
    platform.refusal = 'NotAllowed';
    await expectLater(
      ForegroundServiceMonitor().start(),
      throwsA(isA<PlatformException>()),
    );
  });
}
