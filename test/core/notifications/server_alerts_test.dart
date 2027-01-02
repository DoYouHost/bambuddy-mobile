import 'package:bambuddy_mobile/core/app_context.dart';
import 'package:bambuddy_mobile/core/notifications/alarm_ringer.dart';
import 'package:bambuddy_mobile/core/notifications/edge_session_alert.dart';
import 'package:bambuddy_mobile/core/notifications/notification_prefs.dart';
import 'package:bambuddy_mobile/core/notifications/server_alerts.dart';
import 'package:bambuddy_mobile/core/notifications/notification_service.dart'
    show alertBandWidth;
import 'package:bambuddy_mobile/core/settings/server_profile.dart';
import 'package:bambuddy_mobile/core/settings/settings_repository.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../helpers.dart';

// Which alert ids, which name and which switch are a server's.

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late SharedPreferences prefs;
  late SettingsRepository settings;

  Future<void> open([Map<String, Object> stored = const {}]) async {
    SharedPreferences.setMockInitialValues(stored);
    prefs = await SharedPreferences.getInstance();
    settings = SettingsRepository(prefs);
  }

  setUp(open);

  Future<String> add(String url, {String? label}) async =>
      (await settings.saveProfile(
        ServerProfile(baseUrl: url, authMode: AuthMode.none, label: label),
      )).id;

  group('the ids', () {
    test('of slot 0 are the ones there were before slots', () {
      for (final id in [alertBandWidth, 18 * alertBandWidth + 999999]) {
        expect(alertIdIn(0, id), id);
      }
    });

    test('of two servers never meet, and the last one fits Android', () {
      const first = alertBandWidth;
      const last = alertSlotWidth - 1;
      for (var slot = 1; slot < alertSlotCount; slot++) {
        expect(alertIdIn(slot, first), greaterThan(alertIdIn(slot - 1, last)));
      }
      expect(alertIdIn(alertSlotCount - 1, last), lessThan(1 << 31));
      // A row id past the slot's width stays in the slot.
      expect(alertIdIn(1, alertSlotWidth + 5) ~/ alertSlotWidth, 1);
    });

    test('shift what is posted, looked for and cancelled alike', () async {
      final inner = RecordingNotifications();
      final alerts = ServerAlerts(inner, slot: 2, serverName: () => 'Home');
      await alerts.showAlert(
        event: NotifEvent.printFinished,
        printerId: 1,
        id: 7,
        title: 'T',
        body: 'B',
      );
      await alerts.cancelAlert(7);
      expect(inner.alerts.single['id'], 2 * alertSlotWidth + 7);
      expect(inner.alerts.single['title'], 'T · Home');
      expect(inner.cancelled, [2 * alertSlotWidth + 7]);
    });

    test('of an alarm are shifted too', () async {
      const channel = MethodChannel(
        'page.codeberg.morganmlgman.bambuddy/alarm',
      );
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      Map<Object?, Object?>? sent;
      messenger.setMockMethodCallHandler(channel, (call) async {
        sent = call.arguments as Map;
        return 'player';
      });
      addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
      await AlarmRinger(slot: 1, serverName: () => 'Work').ring(
        id: alarmBand * alertBandWidth + 3,
        title: 'T',
        body: 'B',
        stopLabel: 'S',
        minutes: 1,
        printer: 'P1S',
      );
      expect(sent!['id'], alertSlotWidth + alarmBand * alertBandWidth + 3);
      expect(sent!['printer'], 'P1S · Work');
    });
  });

  group('the slot', () {
    test('of the server from before slots is 0, in every isolate and before '
        'anything is written', () async {
      // 1.0.0, no id, no slots.
      await open({
        'server_profile': '{"baseUrl":"http://old","authMode":"none"}',
      });
      final old = serverTag('http://old');
      expect(settings.alertSlot(old), 0);
      await settings.settleServerIds();
      final other = await add('http://new');
      expect((settings.alertSlot(old), settings.alertSlot(other)), (0, 1));
    });

    test('0 is kept for it when it was signed out of before the '
        'update', () async {
      await open({'signed_out_server_url': 'http://old'});
      expect(settings.alertSlot(await add('http://new')), 1);
      expect(settings.alertSlot(await add('http://old')), 0);
    });

    test('stays whatever is selected, renamed, moved or removed', () async {
      final a = await add('http://a');
      final b = await add('http://b');
      final c = await add('http://c');
      await settings.saveProfile(settings.loadServer(b)!);
      await settings.updateServer(
        settings.loadServer(a)!.withAddresses(baseUrl: 'http://moved'),
      );
      await settings.removeServer(b);
      expect([a, b, c].map(settings.alertSlot), [0, 1, 2]);
      expect(settings.alertSlot(await add('http://d')), 3);
      expect(settings.alertSlot(await add('http://b')), 1);
    });

    test('of a removed server is given away only when none is left', () async {
      final ids = [
        for (var n = 0; n < alertSlotCount; n++) await add('http://s$n'),
      ];
      expect(ids.map(settings.alertSlot).toSet(), hasLength(alertSlotCount));
      final over = await add('http://over');
      expect(settings.alertSlot(over), alertSlotCount - 1);
      await settings.removeServer(ids[4]);
      expect(settings.alertSlot(over), 4);
    });
  });

  group('the name', () {
    test('is said only next to another server', () async {
      final a = await add('http://a', label: 'Home');
      expect(settings.alertServerName(a), isNull);
      final b = await add('http://b');
      expect(settings.alertServerName(a), 'Home');
      expect(settings.alertServerName(b), 'b');
      await settings.removeServer(b);
      expect(settings.alertServerName(a), isNull);
      expect(settings.alertServerName(b), isNull);
    });

    test('has the port for two on one machine', () async {
      final a = await add('http://nas:8000');
      final b = await add('http://nas:8001');
      expect(settings.alertServerName(a), 'nas:8000');
      expect(settings.alertServerName(b), 'nas:8001');
    });
  });

  group('the switch', () {
    test('is on until it is switched off, each server its own', () async {
      final a = await add('http://a');
      final b = await add('http://b');
      expect(settings.loadWatchedServers().map((s) => s.id), [b, a]);
      await settings.saveAlertsMuted(a, true);
      expect(settings.loadWatchedServers().map((s) => s.id), [b]);
      await settings.saveAlertsMuted(a, false);
      expect(settings.loadAlertsMuted(a), isFalse);
    });

    test('is forgotten with the server, and not kept for one that is '
        'gone', () async {
      final a = await add('http://a');
      await add('http://b');
      await settings.saveAlertsMuted(a, true);
      await settings.removeServer(a);
      await settings.saveAlertsMuted(a, true);
      await add('http://a');
      expect(settings.loadAlertsMuted(a), isFalse);
    });

    test('the demo is watched only while it is selected', () async {
      final demo = await add(DemoConfig.baseUrl);
      expect(settings.loadWatchedServers().map((s) => s.id), [demo]);
      final a = await add('http://a');
      expect(settings.loadWatchedServers().map((s) => s.id), [a]);
    });
  });

  group('a gateway that stops accepting the sign-in', () {
    late RecordingNotifications notifications;
    late EdgeSessionAlert alert;
    late String a;
    late String b;

    setUp(() async {
      notifications = RecordingNotifications();
      a = await add('https://a.example', label: 'Home');
      b = await add('https://b.example', label: 'Work');
      alert = EdgeSessionAlert(
        settings: SettingsRepository.opened,
        notifications: notifications,
        l10n: () => en,
      );
    });

    test('is told once for each server, and not again in turns', () async {
      for (var n = 0; n < 3; n++) {
        await Future.wait([alert.ended('a.example'), alert.ended('b.example')]);
      }
      expect(notifications.postedIds, [
        edgeSessionAlertId,
        alertSlotWidth + edgeSessionAlertId,
      ]);
      expect(notifications.alerts.map((alert) => alert['payload']), [
        'edge_session:$a',
        'edge_session:$b',
      ]);
      expect(settings.loadEdgeSessionsEnded(), {'a.example', 'b.example'});
    });

    test('of a muted server is only written down', () async {
      await settings.saveAlertsMuted(b, true);
      await alert.ended('b.example');
      expect(notifications.alerts, isEmpty);
      expect(settings.loadEdgeSessionsEnded(), {'b.example'});
    });

    test('recovers on its own, however busy the other one is', () async {
      final at = DateTime.utc(2027);
      await prefs.setString('edge_session_ended', 'b.example');
      await prefs.setInt('edge_session_ended_at', at.millisecondsSinceEpoch);
      // The other server's answer a moment before must not use up this one's look.
      await alert.accepted('a.example');
      await alert.accepted('b.example');
      expect(notifications.cancelled, [alertSlotWidth + edgeSessionAlertId]);
      expect(settings.loadEdgeSessionsEnded(), isEmpty);
    });
  });
}
