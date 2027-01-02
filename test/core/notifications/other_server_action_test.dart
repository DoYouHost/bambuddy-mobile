import 'dart:io';

import 'package:app_gateway/app_gateway.dart';
import 'package:app_util/app_util.dart';
import 'package:bambuddy_mobile/core/api/edge_access.dart';
import 'package:bambuddy_mobile/core/api/tls_overrides.dart';
import 'package:bambuddy_mobile/core/notifications/background_api.dart';
import 'package:bambuddy_mobile/core/notifications/hms_stop_request.dart';
import 'package:bambuddy_mobile/core/notifications/launch_relay.dart';
import 'package:bambuddy_mobile/core/notifications/outcome_alert.dart';
import 'package:bambuddy_mobile/core/settings/server_profile.dart';
import 'package:bambuddy_mobile/core/settings/settings_repository.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../helpers/two_addresses.dart';

// A notification of one saved server, tapped while another one is selected.

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late SettingsRepository settings;
  late HeardServer theirs;
  late HeardServer selected;
  late String id;
  late List<String> opened;

  setUp(() async {
    final mocked = HttpOverrides.current;
    HttpOverrides.global = null;
    addTearDown(() => HttpOverrides.global = mocked);
    addTearDown(() => useTls(null, null));
    addTearDown(ServerReachability.instance.forget);
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});
    settings = SettingsRepository(await SharedPreferences.getInstance());
    theirs = await HeardServer.start();
    selected = await HeardServer.start();
    for (final (server, key) in [(theirs, 'key-1'), (selected, 'key-2')]) {
      final profile = await settings.saveProfile(
        ServerProfile(baseUrl: server.url, authMode: AuthMode.apiKey),
      );
      await settings.credentials.forServer(profile.id).writeApiKey(key);
    }
    id = serverTag(theirs.url);
    opened = [];
    openServer = (server) async {
      opened.add(server);
      return settings.loadServer(server) != null;
    };
    addTearDown(() => openServer = null);
    hmsStopRequests.take();
    outcomePrompts.take();
  });

  NotificationResponse tap(String payload, {String? action}) =>
      NotificationResponse(
        notificationResponseType: action == null
            ? NotificationResponseType.selectedNotification
            : NotificationResponseType.selectedNotificationAction,
        id: 1,
        actionId: action,
        payload: payload,
      );
  String fault([String? server]) =>
      hmsPayload(printerId: 3, fullCode: '03008004', serverId: server ?? id);

  final buttons = <String, (String Function(), String)>{
    'Resume': (fault, 'hms:RESUME_PRINTING'),
    'Good': (() => outcomePayload(7, id), 'outcome:good'),
    'Mark done': (
      () => maintenancePayload([10], serverId: id),
      maintenancePerformActionId,
    ),
  };
  for (final MapEntry(key: name, value: (payload, action)) in buttons.entries) {
    test('"$name" acts on its own server, with its own key, and selects '
        'nothing', () async {
      await handleNotificationAction(tap(payload(), action: action));

      expect(theirs.asked.where((r) => !r.startsWith('GET')), hasLength(1));
      expect(theirs.secrets.toSet(), {'key-1'});
      expect(selected.asked, isEmpty);
      expect(opened, isEmpty);
      expect(settings.loadProfile()!.baseUrl, selected.url);
    });

    test('"$name" of a server that was removed does nothing', () async {
      final removed = payload();
      await settings.removeServer(id);
      await handleNotificationAction(tap(removed, action: action));
      expect(theirs.asked + selected.asked, isEmpty);
    });
  }

  test('its certificates are in force for as long as it takes', () async {
    useServerIdentity(noTlsIdentity, profile: settings.loadProfile());
    final slot = (serverId: id, local: false);
    await settings.saveHasEdgeAccess(true, slot);
    await EdgeAccessStore().write(
      ServiceToken(host: 'h', clientId: 'i', clientSecret: 's'),
      settings.tlsNames(slot)(EdgeAccessStore.key),
    );
    final url = Uri.parse(theirs.url);
    final visit = Object();
    final api = await buildBackgroundApiClient(
      await SharedPreferences.getInstance(),
      visit: (serverId: id, owner: visit),
      networks: FakeHomeNetworks(),
      network: FakeNetwork(),
    );
    addTearDown(api!.selector!.dispose);
    expect(presentedEdgeAccess(url)?.host, 'h');
    expect(presentedEdgeAccess(Uri.parse(selected.url)), isNull);
    presentAlso(visit, const {});
    expect(presentedEdgeAccess(url), isNull);
  });

  test(
    'nor is it asked with what the selected one had at that address when the '
    'isolate was last used',
    () async {
      final edge = ServiceToken(host: 'a', clientId: 'i', clientSecret: 's');
      useServerIdentity(
        (ca: null, cert: null, edge: edge),
        profile: ServerProfile(baseUrl: theirs.url, authMode: AuthMode.apiKey),
      );
      expect(presentedEdgeAccess(Uri.parse(theirs.url)), edge);
      final visit = Object();
      addTearDown(() => presentAlso(visit, const {}));
      final api = await buildBackgroundApiClient(
        await SharedPreferences.getInstance(),
        visit: (serverId: id, owner: visit),
        networks: FakeHomeNetworks(),
        network: FakeNetwork(),
      );
      addTearDown(api!.selector!.dispose);
      expect(presentedEdgeAccess(Uri.parse(theirs.url)), isNull);
    },
  );

  test('a server removed meanwhile is not marked for a refresh', () async {
    await settings.removeServer(id);
    await settings.setMaintenanceDirty(true, serverId: id);
    expect(
      (await SharedPreferences.getInstance()).getKeys().where(
        (k) => k.startsWith('maintenance_dirty'),
      ),
      isEmpty,
    );
  });

  test('a server that does not answer is not the app\'s', () async {
    ServerReachability.instance.sawAnswer();
    final payload = fault();
    await theirs.stop();
    await handleNotificationAction(tap(payload, action: 'hms:RESUME_PRINTING'));
    expect(ServerReachability.instance.reachable.value, isTrue);
  });

  test('"Mark done" is announced again on its own server', () async {
    await settings.saveNotifiedMaintenanceDueIds({10, 11}, serverId: id);
    await settings.saveNotifiedMaintenanceDueIds({
      10,
    }, serverId: settings.loadProfile()!.id);
    await handleNotificationAction(
      tap(
        maintenancePayload([10], serverId: id),
        action: maintenancePerformActionId,
      ),
    );
    await settings.reloaded();
    expect(settings.loadNotifiedMaintenanceDueIds(serverId: id), {11});
    expect(settings.loadNotifiedMaintenanceDueIds(), {10});
  });

  group('a tap that opens the app selects the server first', () {
    test('the question how a print came out', () async {
      await handleNotificationAction(tap(outcomePayload(7, id)));
      expect(opened, [id]);
      expect(outcomePrompts.take(), 7);
    });

    test('also one that is selected already, whose screens may still be '
        'coming', () async {
      final now = settings.loadProfile()!.id;
      await handleNotificationAction(tap(outcomePayload(7, now)));
      expect(opened, [now]);
    });

    test('a stop to confirm', () async {
      await handleNotificationAction(tap(fault(), action: 'hms:STOP_PRINTING'));
      expect(opened, [id]);
      expect(hmsStopRequests.take()?.printerId, 3);
    });

    test('a stop overtaken by another switch leaves the fault '
        'announced', () async {
      AndroidFlutterLocalNotificationsPlugin.registerWith();
      const plugin = MethodChannel('dexterous.com/flutter/local_notifications');
      final cancelled = <Object?>[];
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            ..setMockMethodCallHandler(plugin, (call) async {
              if (call.method == 'cancel') cancelled.add(call.arguments);
              return null;
            });
      addTearDown(() => messenger.setMockMethodCallHandler(plugin, null));
      openServer = (_) async => false;

      final stop = tap(fault(), action: 'hms:STOP_PRINTING');
      await handleNotificationAction(stop);
      expect(hmsStopRequests.take(), isNull);
      expect(cancelled, isEmpty);

      await settings.removeServer(id);
      await handleNotificationAction(stop);
      expect(cancelled, hasLength(1));
    });

    test('a fault and a maintenance alert', () async {
      await handleNotificationAction(tap(fault()));
      await handleNotificationAction(
        tap(maintenancePayload([10], serverId: id)),
      );
      expect(opened, [id, id]);
      expect(theirs.asked + selected.asked, isEmpty);
    });

    test('every other alert, and an old one opens the app as it '
        'is', () async {
      for (final (kind, fields) in [
        ('printer', [3]),
        ('edge_session', <int>[]),
        ('filament_wait', <int>[]),
      ]) {
        await handleNotificationAction(
          tap(taggedPayload(kind, fields, serverId: id)),
        );
      }
      expect(opened, [id, id, id]);
      for (final old in ['printer:3', 'edge_session', '']) {
        await handleNotificationAction(tap(old));
      }
      expect(opened, hasLength(3));
    });

    test('of a removed one, or with no app to do it, opens '
        'nothing', () async {
      openServer = null;
      await handleNotificationAction(tap(outcomePayload(7, id)));
      await handleNotificationAction(
        tap(fault('gone'), action: 'hms:STOP_PRINTING'),
      );
      expect(outcomePrompts.take(), isNull);
      expect(hmsStopRequests.take(), isNull);
    });
  });
}
