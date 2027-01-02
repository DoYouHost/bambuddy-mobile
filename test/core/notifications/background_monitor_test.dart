import 'package:bambuddy_mobile/core/notifications/background_monitor.dart';
import 'package:bambuddy_mobile/core/notifications/background_sync.dart';
import 'package:flutter/services.dart';
import 'package:flutter_foreground_task/flutter_foreground_task.dart';
import 'package:flutter_foreground_task/flutter_foreground_task_platform_interface.dart';
import 'package:flutter_test/flutter_test.dart';

/// The plugin's channel, of which only a start is asked here.
class _Platform extends FlutterForegroundTaskPlatform {
  bool running = false;
  String? refusal;
  int starts = 0;
  final sent = <Object>[];
  void Function(Object data)? onSent;

  @override
  void sendDataToTask(Object data) {
    sent.add(data);
    onSent?.call(data);
  }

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

  group('a change of the saved servers', () {
    Future<bool> told() async {
      var done = false;
      final sync = Future.value(
        ForegroundServiceMonitor().sync(BackgroundSync.servers),
      ).then((_) => done = true);
      await pumpEventQueue();
      final early = done;
      for (final callback in [...FlutterForegroundTask.dataCallbacks]) {
        callback({'ack': 'another'});
      }
      await pumpEventQueue();
      expect(done, early, reason: 'the answer to something else');
      for (final callback in [...FlutterForegroundTask.dataCallbacks]) {
        callback({'ack': (platform.sent.last as Map)['ack']});
      }
      await sync;
      return early;
    }

    test('is over once the service has acted on it', () async {
      platform.running = true;
      expect(await told(), isFalse);
      expect(
        BackgroundSync.parse(platform.sent.single),
        BackgroundSync.servers,
      );
      expect(FlutterForegroundTask.dataCallbacks, isEmpty);
    });

    test('waits for no service, and not for ever', () async {
      await ForegroundServiceMonitor().sync(BackgroundSync.servers);
      expect(platform.sent, isEmpty);

      final wait = ForegroundServiceMonitor.answerWithin;
      addTearDown(() => ForegroundServiceMonitor.answerWithin = wait);
      ForegroundServiceMonitor.answerWithin = const Duration(milliseconds: 20);
      platform.running = true;
      await ForegroundServiceMonitor().sync(BackgroundSync.servers);
      expect(FlutterForegroundTask.dataCallbacks, isEmpty);
    });
  });
}
