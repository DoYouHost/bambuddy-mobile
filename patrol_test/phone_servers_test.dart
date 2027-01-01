import 'package:bambuddy_mobile/core/settings/settings_repository.dart';
import 'package:bambuddy_mobile/main.dart' as app;
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:patrol/patrol.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../test/helpers.dart' show byLogId;
import 'support/device_server.dart';

/// Several servers, and a local address on the home Wi-Fi, on a real Android: the
/// location dialogs, a Wi-Fi that goes away and comes back, the foreground service
/// and the notification shade. None of them answers a host test.
///
/// The test switches the device's Wi-Fi off and on, so run it on an emulator:
///   patrol test -t patrol_test/phone_servers_test.dart --flavor mobile -d SERIAL
/// That also runs the native tests of the flavor, and PrintAlarmTest fails in this
/// build; `just test-device` has the filter that leaves them out.

/// Neither the spinners nor the polls ever let the tree settle.
const _config = PatrolTesterConfig(settlePolicy: SettlePolicy.trySettle);

/// What the emulator's Wi-Fi is called.
const _wifi = 'AndroidWifi';

final _notifications = FlutterLocalNotificationsPlugin();

/// The whole app, past the questions of a first run that are not the subject.
Future<void> _launch() async {
  final prefs = await SharedPreferences.getInstance();
  await SettingsRepository(prefs).saveTourSeen();
  await prefs.setBool('notif_onboarded', true);
  await app.main();
}

Finder _field(String id) =>
    find.descendant(of: byLogId(id), matching: find.byType(EditableText));

Future<DeviceServer> _server(String printer) async {
  final server = await DeviceServer.start(printer);
  addTearDown(server.stop);
  return server;
}

/// Polls in real time: what it waits for comes over a socket or from Android.
Future<void> _until(
  PatrolIntegrationTester $,
  String what,
  Future<bool> Function() done,
) async {
  final waited = Stopwatch()..start();
  while (!await done()) {
    if (waited.elapsed > const Duration(seconds: 45)) fail('timed out: $what');
    const turn = Duration(milliseconds: 250);
    // Behind, Android draws no frame, and a pump would wait for one for good.
    WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed
        ? await $.pump(turn)
        : await Future<void>.delayed(turn);
  }
}

Future<void> _connect(PatrolIntegrationTester $, DeviceServer server) async {
  await $(_field('setup.server_url')).enterText(server.url);
  await $(byLogId('setup.test_connection')).tap();
  await _until($, 'the dashboard of ${server.printer}', () async {
    // The question about usage statistics lies over the first dashboard.
    final decline = byLogId('usage_prompt.decline');
    if (decline.evaluate().isNotEmpty) await $(decline).tap();
    return find.text(server.printer).hitTestable().evaluate().isNotEmpty;
  });
}

/// Android's own page, where "all the time" has been since Android 11.
Future<void> _allowAllTheTime(PatrolIntegrationTester $) async {
  await $.platform.android.tap(
    AndroidSelector(
      resourceName:
          'com.android.permissioncontroller:id/allow_always_radio_button',
    ),
  );
  await $.platform.android.pressBack();
}

void main() {
  patrolTest(
    'the local address is used on the home Wi-Fi only, in front and behind',
    config: _config,
    ($) async {
      final everywhere = await _server('Reached by default');
      final home = await _server('Reached at home');
      addTearDown($.platform.mobile.enableWifi);

      Future<void> onAir(DeviceServer on, DeviceServer off, String when) =>
          _until($, when, () async => on.watched && !off.watched);

      await _launch();
      await $(byLogId('setup.local_address')).tap();
      await $(_field('setup.local_url')).enterText(home.url);
      await $(byLogId('setup.network_add_current')).tap();
      await $(byLogId('setup.location_disclosure.confirm')).tap();
      await $.platform.mobile.grantPermissionWhenInUse();
      await $(byLogId('setup.background_disclosure.confirm')).tap();
      await _allowAllTheTime($);
      await $(_wifi).waitUntilVisible();
      await $(byLogId('setup.local_save')).tap();
      await $(_field('setup.server_url')).enterText(everywhere.url);
      await $(byLogId('setup.test_connection')).tap();

      await $(home.printer).waitUntilExists();
      final decline = byLogId('usage_prompt.decline');
      if (decline.evaluate().isNotEmpty) await $(decline).tap();
      await onAir(home, everywhere, 'at home');

      await $.platform.mobile.disableWifi();
      await onAir(everywhere, home, 'away from home');
      await $(everywhere.printer).waitUntilVisible();
      expect(byLogId('setup.test_connection'), findsNothing);

      await $.platform.mobile.enableWifi();
      await onAir(home, everywhere, 'home again');
      await $(home.printer).waitUntilVisible();

      // From here on it is the service that listens, which reads the network's name
      // only with location allowed all the time.
      await $.platform.mobile.pressHome();
      await onAir(home, everywhere, 'behind, at home');
      await $.platform.mobile.disableWifi();
      await onAir(everywhere, home, 'behind, away from home');
      await $.platform.mobile.enableWifi();
      await onAir(home, everywhere, 'behind, home again');

      await $.platform.mobile.openApp();
      await $(home.printer).waitUntilVisible();
    },
  );

  patrolTest(
    'a print that ends on the server not on screen is told, and its alert '
    'opens that server',
    config: _config,
    ($) async {
      final attic = await _server('Attic printer');
      final office = await _server('Office printer');

      Future<List<String>> alertsFrom(DeviceServer server) async => [
        for (final n in await _notifications.getActiveNotifications())
          if (n.title?.contains(server.host) ?? false) n.title!,
      ];

      await _launch();
      await _connect($, attic);
      final allowed = _notifications
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >()!
          .requestNotificationsPermission();
      await $.platform.mobile.grantPermissionWhenInUse();
      expect(await allowed, isTrue);

      await $(byLogId('chrome.drawer')).tap();
      await $(byLogId('drawer.app_settings')).tap();
      // With one server saved, adding another is on that server's page.
      await $(byLogId('app_settings.server')).scrollTo().tap();
      await $(byLogId('server.add_server')).scrollTo().tap();
      await _connect($, office);
      await _until($, 'both are watched', () async {
        return attic.watched && office.watched;
      });

      attic.finishPrint();
      await _until($, 'an alert from the server not on screen', () async {
        return (await alertsFrom(attic)).isNotEmpty;
      });
      expect(await alertsFrom(attic), hasLength(1));
      expect(await alertsFrom(office), isEmpty);
      expect($(office.printer), findsWidgets);

      await $.platform.mobile.openNotifications();
      await $.platform.android.tapOnNotificationBySelector(
        AndroidSelector(textContains: attic.host),
      );
      await $(attic.printer).waitUntilVisible();

      await $.platform.mobile.pressHome();
      await _until($, 'the service watches both', () async {
        return attic.watched && office.watched;
      });
      office.finishPrint();
      await _until($, 'an alert with the app away', () async {
        return (await alertsFrom(office)).isNotEmpty;
      });
    },
  );
}
