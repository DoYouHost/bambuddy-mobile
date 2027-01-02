import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:app_gateway/app_gateway.dart';
import 'package:app_util/app_util.dart' show CustomCa;
import 'package:bambuddy_mobile/core/api/edge_access.dart';
import 'package:bambuddy_mobile/core/api/tls_overrides.dart';
import 'package:bambuddy_mobile/core/notifications/background_sync.dart';
import 'package:bambuddy_mobile/core/notifications/notification_service.dart'
    show alertBandWidth;
import 'package:bambuddy_mobile/core/notifications/print_monitor_task_handler.dart';
import 'package:bambuddy_mobile/core/notifications/server_alerts.dart';
import 'package:bambuddy_mobile/core/settings/server_profile.dart';
import 'package:bambuddy_mobile/core/settings/settings_repository.dart';
import 'package:bambuddy_mobile/core/widget/widget_publisher.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_foreground_task/flutter_foreground_task.dart';
import 'package:flutter_foreground_task/flutter_foreground_task_platform_interface.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../helpers/two_addresses.dart';

// One service, several servers: whole handler, real sockets on loopback.

class _Task extends FlutterForegroundTaskPlatform {
  int stopped = 0;

  @override
  Future<bool> get isRunningService async => true;

  @override
  Future<void> stopService() async => stopped++;
}

/// Answers once it is told to.
class _SlowNetworks extends FakeHomeNetworks {
  final asked = Completer<void>();
  final answer = Completer<void>();

  @override
  Future<List<String>> read(String serverId) async {
    if (!asked.isCompleted) asked.complete();
    await answer.future;
    return const [];
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  const plugin = MethodChannel('dexterous.com/flutter/local_notifications');
  const ongoing = MethodChannel('page.codeberg.morganmlgman.bambuddy/ongoing');
  const alarm = MethodChannel('page.codeberg.morganmlgman.bambuddy/alarm');
  const widgets = MethodChannel('home_widget');

  late _Task task;
  late SettingsRepository settings;
  late HeardServer home;
  late HeardServer work;
  late String homeId;
  late String workId;
  late List<Map<Object?, Object?>> shown;
  late List<int> cancelled;
  late List<int> alarmsStopped;
  late List<Map<Object?, Object?>> bar;
  late List<String> fleets;
  late PrintMonitorTaskHandler handler;

  Future<String> save(HeardServer server, String key, {String? label}) async {
    final profile = await settings.saveProfile(
      ServerProfile(
        baseUrl: server.url,
        authMode: AuthMode.apiKey,
        label: label,
      ),
    );
    await settings.credentials.forServer(profile.id).writeApiKey(key);
    final slot = (serverId: profile.id, local: false);
    await settings.saveHasEdgeAccess(true, slot);
    await EdgeAccessStore().write(
      ServiceToken(host: '127.0.0.1', clientId: 'gw-$key', clientSecret: 's'),
      settings.tlsNames(slot)(EdgeAccessStore.key),
    );
    return profile.id;
  }

  Future<void> select(String id) =>
      settings.saveProfile(settings.loadServer(id)!);

  setUp(() async {
    final mocked = HttpOverrides.current;
    HttpOverrides.global = null;
    addTearDown(() => HttpOverrides.global = mocked);
    addTearDown(() => useTls(null, null));
    addTearDown(() {
      GatewaySessionSignal.listener = null;
      GatewaySessionSignal.acceptedListener = null;
    });
    final real = FlutterForegroundTaskPlatform.instance;
    final skipped = FlutterForegroundTask.skipServiceResponseCheck;
    FlutterForegroundTaskPlatform.instance = task = _Task();
    FlutterForegroundTask.skipServiceResponseCheck = true;
    addTearDown(() {
      FlutterForegroundTaskPlatform.instance = real;
      FlutterForegroundTask.skipServiceResponseCheck = skipped;
    });
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
    AndroidFlutterLocalNotificationsPlugin.registerWith();

    shown = [];
    cancelled = [];
    alarmsStopped = [];
    bar = [];
    fleets = [];
    messenger
      ..setMockMethodCallHandler(plugin, (call) async {
        switch (call.method) {
          case 'initialize':
            return true;
          case 'show':
            shown.add(call.arguments as Map);
          case 'cancel':
            cancelled.add((call.arguments as Map)['id'] as int);
          case 'getActiveNotifications':
            return [
              for (final alert in shown) {'id': alert['id']},
              {'id': 1},
            ];
        }
        return null;
      })
      ..setMockMethodCallHandler(ongoing, (call) async {
        bar.add(call.arguments as Map);
        return true;
      })
      ..setMockMethodCallHandler(alarm, (call) async {
        if (call.method == 'stop') {
          alarmsStopped.add((call.arguments as Map)['id'] as int);
        }
        return null;
      })
      ..setMockMethodCallHandler(widgets, (call) async {
        final args = call.arguments;
        if (args is Map && args['id'] == 'fleet' && args['data'] is String) {
          fleets.add(args['data'] as String);
        }
        return switch (call.method) {
          'getInstalledWidgets' => <Object?>[],
          'getWidgetData' => null,
          _ => true,
        };
      });
    addTearDown(() {
      for (final channel in [plugin, ongoing, alarm, widgets]) {
        messenger.setMockMethodCallHandler(channel, null);
      }
    });
    WidgetPublisher.forget();

    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});
    settings = SettingsRepository(await SharedPreferences.getInstance());
    home = await HeardServer.start();
    work = await HeardServer.start();
    homeId = await save(home, 'key-home', label: 'Home');
    workId = await save(work, 'key-work', label: 'Work');
    await select(homeId);
    handler = PrintMonitorTaskHandler(
      homeNetworks: FakeHomeNetworks(),
      network: FakeNetwork(),
    );
    addTearDown(() => handler.onDestroy(DateTime.now(), false));
  });

  Future<void> start({bool both = true}) async {
    await handler.onStart(DateTime.now(), TaskStarter.developer);
    await until(() => home.hasSocket, 'the socket to Home');
    if (both) await until(() => work.hasSocket, 'the socket to Work');
  }

  /// As the app does it: what changed is on disk, and the service is told.
  Future<void> tell() async {
    handler.onReceiveData(BackgroundSync.servers.message);
    await pumpEventQueue();
  }

  void frame(
    HeardServer server,
    String state, {
    int printer = 1,
    double progress = 50,
    int minutes = 60,
  }) => server.push({
    'type': 'printer_status',
    'printer_id': printer,
    'data': {
      'id': printer,
      'name': 'P1S',
      'connected': true,
      'state': state,
      'progress': progress,
      'remaining_time': minutes,
      'current_print': 'Benchy',
      'layer_num': 9,
    },
  });

  List<Object?> ids() => [for (final alert in shown) alert['id']];
  Map<Object?, Object?> alert(int id) =>
      shown.lastWhere((alert) => alert['id'] == id);

  const finished = alertBandWidth + 1;
  const finishedAtWork = alertSlotWidth + finished;

  test('a print that ends on the same printer id of two servers is two '
      'alerts, each saying whose', () async {
    await start();
    frame(home, 'RUNNING');
    frame(work, 'RUNNING');
    await until(() => bar.isNotEmpty && bar.last['title'] == '2 printing');
    frame(work, 'FINISH', progress: 100);
    await until(() => ids().contains(finishedAtWork), 'the alert from Work');
    expect(ids(), [finishedAtWork]);
    frame(home, 'FINISH', progress: 100);
    await until(() => ids().contains(finished), 'the alert from Home');

    expect(alert(finished)['title'], 'Print finished · Home');
    expect(alert(finished)['payload'], 'printer:1:$homeId');
    expect(alert(finishedAtWork)['title'], 'Print finished · Work');
    expect(alert(finishedAtWork)['payload'], 'printer:1:$workId');
    await until(() => bar.last['printing'] == false, 'nothing printing');
  });

  test('the same archive asks once for each server', () async {
    await start();
    for (final server in [home, work]) {
      server.push({
        'type': 'print_confirm_request',
        'printer_id': 1,
        'data': {'archive_id': 7, 'print_name': 'Benchy'},
      });
    }
    await until(() => shown.length == 2, 'both questions');
    const question = 14 * alertBandWidth + 7;
    expect(ids().toSet(), {question, alertSlotWidth + question});
    expect(alert(question)['payload'], 'outcome:7:$homeId');
    expect(alert(alertSlotWidth + question)['payload'], 'outcome:7:$workId');
  });

  test('with one server saved the alert is as it always was', () async {
    await settings.removeServer(workId);
    await start(both: false);
    frame(home, 'RUNNING');
    await until(() => bar.isNotEmpty, 'the bar');
    frame(home, 'FINISH', progress: 100);
    await until(() => shown.isNotEmpty, 'the alert');
    expect(ids(), [finished]);
    expect(shown.single['title'], 'Print finished');
    expect(work.asked, isEmpty);
  });

  test('a server that dies leaves the other one as it was', () async {
    await start();
    frame(home, 'RUNNING');
    await until(() => bar.isNotEmpty, 'the bar');
    await work.stop();
    await Future<void>.delayed(const Duration(milliseconds: 300));
    frame(home, 'FINISH', progress: 100);
    await until(() => ids().contains(finished), 'the alert from Home');
    expect(home.socketsOpened, 1);
  });

  test('one that is not there when the service starts does not keep the '
      'others waiting', () async {
    await home.stop();
    await handler.onStart(DateTime.now(), TaskStarter.developer);
    await until(() => work.hasSocket, 'the socket to Work');
    frame(work, 'RUNNING');
    await until(() => bar.isNotEmpty, 'the bar');
    expect(task.stopped, 0);
  });

  test('each server is shown its own key and gateway credential, whichever is '
      'selected and however long it is watched', () async {
    for (final id in [homeId, workId]) {
      await settings.removeServer(id);
    }
    // The gateway credential goes over https alone.
    home = await HeardServer.start(tls: true);
    work = await HeardServer.start(tls: true);
    workId = await save(work, 'key-work', label: 'Work');
    homeId = await save(home, 'key-home', label: 'Home');
    final ca = CustomCa.parse('ca.pem', tlsFixture('ca.pem'));
    for (final id in [homeId, workId]) {
      await settings.saveCustomCa(ca, (serverId: id, local: false));
    }
    await start();
    await select(workId);
    await tell();
    await settings.saveAlertsMuted(homeId, true);
    await tell();
    await until(() => !home.hasSocket, 'Home let go');
    // What is late is shown nothing, and not what the selected server is.
    expect(presentedEdgeAccess(Uri.parse(home.url)), isNull);
    expect(presentedEdgeAccess(Uri.parse(work.url)), isNotNull);
    await settings.saveAlertsMuted(homeId, false);
    await tell();
    await until(() => home.hasSocket, 'Home again');

    expect(home.secrets.toSet(), {'key-home'});
    expect(home.gateway.toSet(), {'gw-key-home'});
    expect(work.secrets.toSet(), {'key-work'});
    expect(work.gateway.toSet(), {'gw-key-work'});
    expect(work.socketsOpened, 1);
  });

  test('ended while it is still coming up, it leaves no socket', () async {
    await settings.saveAlertsMuted(workId, true);
    await settings.updateServer(
      settings
          .loadServer(homeId)!
          .withAddresses(baseUrl: home.url, localUrl: 'http://10.0.0.1'),
    );
    final slow = _SlowNetworks();
    final early = PrintMonitorTaskHandler(
      homeNetworks: slow,
      network: FakeNetwork(),
    );
    final starting = early.onStart(DateTime.now(), TaskStarter.developer);
    await slow.asked.future;
    await early.onDestroy(DateTime.now(), false);
    slow.answer.complete();
    await starting;
    await Future<void>.delayed(const Duration(milliseconds: 300));
    expect(home.asked, isEmpty);
    expect(home.socketsOpened, 0);
  });

  test('an address a server had goes with nothing once it has moved, selected '
      'meanwhile or not', () async {
    await start();
    final left = Uri.parse(work.url);
    expect(presentedEdgeAccess(left), isNotNull);
    await select(workId);
    await tell();
    final moved = await HeardServer.start();
    await settings.updateServer(
      settings.loadServer(workId)!.withAddresses(baseUrl: moved.url),
    );
    await tell();
    await until(() => moved.hasSocket, 'the new address');
    expect(presentedEdgeAccess(left), isNull);
    expect(presentedEdgeAccess(Uri.parse(moved.url)), isNotNull);
  });

  group('with the app in front', () {
    test('the server on screen is the app\'s, and the service\'s once it is '
        'gone', () async {
      await settings.saveAppInFront(true);
      await handler.onStart(DateTime.now(), TaskStarter.developer);
      await until(() => work.hasSocket, 'the socket to Work');
      expect(home.socketsOpened, 0);
      expect(home.asked, isEmpty);

      await settings.saveAppInFront(false);
      await tell();
      await until(() => home.hasSocket, 'the socket to Home');
      expect(work.socketsOpened, 1, reason: 'it goes on as it was');

      await settings.saveAppInFront(true);
      await tell();
      await until(() => !home.hasSocket, 'Home let go');
      expect(work.socketsOpened, 1);
    });

    test('a service Android brought back takes the app for gone', () async {
      await settings.saveAppInFront(true);
      await handler.onStart(DateTime.now(), TaskStarter.system);
      await until(() => home.hasSocket && work.hasSocket, 'both');
    });
  });

  test('other choices of alerts are followed from the next word on', () async {
    await start();
    await tell();
    expect((home.socketsOpened, work.socketsOpened), (1, 1));
    await settings.saveNotificationPrefs(
      settings.loadNotificationPrefs().copyWith(bedCooledTemp: 41),
    );
    await tell();
    await until(
      () => home.socketsOpened == 2 && work.socketsOpened == 2,
      'both begun anew',
    );
  });

  group('while the service runs', () {
    test('a server is added, and the other one\'s socket stays', () async {
      await settings.removeServer(workId);
      await start(both: false);
      await save(work, 'key-work', label: 'Work');
      await select(homeId);
      await tell();
      await until(() => work.hasSocket, 'the new one');
      expect(home.socketsOpened, 1);
    });

    test('one is removed with its alert on the screen', () async {
      await start();
      for (final server in [home, work]) {
        frame(server, 'RUNNING');
      }
      await until(() => bar.isNotEmpty && bar.last['title'] == '2 printing');
      for (final server in [home, work]) {
        frame(server, 'FINISH', progress: 100);
      }
      await until(() => shown.length == 2, 'both alerts');
      shown.add({'id': alertSlotWidth + 18 * alertBandWidth + 1});

      final slot = settings.alertSlot(workId);
      await settings.removeServer(workId);
      await tell();
      await until(() => !work.hasSocket, 'Work let go');
      expect(settings.alertSlot(workId), slot);
      await takeAlertsDown(settings.alertSlot(workId));

      expect(cancelled, [finishedAtWork]);
      expect(alarmsStopped, [alertSlotWidth + 18 * alertBandWidth + 1]);
      expect(home.socketsOpened, 1);
      final asked = work.asked.length;
      await Future<void>.delayed(const Duration(milliseconds: 300));
      expect(work.asked, hasLength(asked));
    });

    test('one is muted while it prints: the bar is the other\'s, and it says '
        'nothing more', () async {
      await start();
      frame(work, 'RUNNING', minutes: 5, progress: 90);
      await until(() => bar.isNotEmpty, 'the bar');
      frame(home, 'RUNNING', progress: 20);
      await until(() => bar.last['title'] == '2 printing', 'both counted');
      expect(bar.last['progress'], 90, reason: 'the first to finish leads');

      await settings.saveAlertsMuted(workId, true);
      await tell();
      await until(() => !work.hasSocket, 'Work let go');
      await until(() => bar.last['title'] == 'Benchy', 'the one that is left');
      expect(bar.last['progress'], 20);
      expect(task.stopped, 0);

      await settings.saveAlertsMuted(homeId, true);
      await tell();
      await until(() => task.stopped == 1, 'the service ending');
    });

    test('another one is selected: the widgets and the watch relay follow, no '
        'socket does', () async {
      await start();
      frame(home, 'RUNNING');
      frame(work, 'RUNNING');
      await until(() => fleets.isNotEmpty, 'the widgets');
      expect(fleets.every((f) => jsonDecode(f)['server'] == homeId), isTrue);

      await select(workId);
      await tell();
      await until(
        () => jsonDecode(fleets.last)['server'] == workId,
        'the widgets of Work',
      );
      expect((home.socketsOpened, work.socketsOpened), (1, 1));
    });

    test('the watch relay is let go while the selected server is '
        'muted', () async {
      await start();
      Future<String?> claim() async =>
          (await settings.reloaded()).loadWearRelayClaim();
      expect(await claim(), isNotNull);
      await settings.saveAlertsMuted(homeId, true);
      await tell();
      await until(() => !home.hasSocket, 'Home let go');
      await pumpEventQueue();
      expect(await claim(), isNull);
      expect(work.hasSocket, isTrue);
    });
  });

  test('with every server muted it does not stay', () async {
    await settings.saveAlertsMuted(homeId, true);
    await settings.saveAlertsMuted(workId, true);
    await handler.onStart(DateTime.now(), TaskStarter.system);
    expect(task.stopped, 1);
    expect(home.asked + work.asked, isEmpty);
  });
}
