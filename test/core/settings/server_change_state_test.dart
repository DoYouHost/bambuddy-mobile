import 'package:bambuddy_mobile/core/notifications/finish_alert_memory.dart';
import 'package:bambuddy_mobile/core/notifications/notification_prefs.dart';
import 'package:bambuddy_mobile/core/settings/server_profile.dart';
import 'package:bambuddy_mobile/core/settings/settings_repository.dart';
import 'package:bambuddy_mobile/features/wall/wall_providers.dart';
import 'package:bambuddy_mobile/providers.dart';
import 'package:clock/clock.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// What the app remembers by row id belongs to the server that issued the id:
/// maintenance items already announced, the last print-ended alert per
/// printer, the printer whose maintenance log was open last, and the printers
/// kept off the wall.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late SettingsRepository settings;
  late FinishAlertMemory Function(String url) finishedOn;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    settings = SettingsRepository(prefs);
    finishedOn = (url) => FinishAlertMemory(prefs, serverId: serverTag(url));
    await settings.saveProfile(_profile(_serverA));
    await settings.saveNotifiedMaintenanceDueIds({
      10,
      12,
    }, serverId: serverTag(_serverA));
    await settings.saveMaintenanceLogPrinter(3);
    await finishedOn(_serverA).remember(
      PostedAlert(
        event: NotifEvent.printFinished,
        printerId: 1,
        id: 1000001,
        title: 'done',
        body: 'job',
        postedAt: clock.now(),
      ),
    );
  });

  test('another server starts with nothing remembered', () async {
    await settings.saveProfile(_profile(_serverB));

    expect(settings.loadNotifiedMaintenanceDueIds(), isEmpty);
    expect(await finishedOn(_serverB).entries(), isEmpty);
    expect(settings.loadMaintenanceLogPrinter(), isNull);
  });

  test('coming back without a sign-out finds it all', () async {
    await settings.saveProfile(_profile(_serverB));
    await settings.saveMaintenanceLogPrinter(1);

    await settings.saveProfile(_profile(_serverA));

    expect(settings.loadNotifiedMaintenanceDueIds(), {10, 12});
    expect(await finishedOn(_serverA).entries(), hasLength(1));
    expect(settings.loadMaintenanceLogPrinter(), 3);
  });

  test("the watch's cached fleet does not survive a sign-out", () async {
    final id = settings.loadProfile()!.id;
    await settings.saveWearFleetCache('{}', serverId: id);

    await settings.removeServer(settings.loadProfile()!.id);

    expect(settings.loadWearFleetCache(id), isNull);
  });

  test('signing out forgets it too', () async {
    await settings.removeServer(settings.loadProfile()!.id);
    await settings.saveProfile(_profile(_serverA));

    expect(settings.loadNotifiedMaintenanceDueIds(), isEmpty);
    expect(await finishedOn(_serverA).entries(), isEmpty);
  });

  // A session that lapsed is signed back into without a sign-out; announcing
  // every overdue item again would be the price of forgetting here.
  test('the same server saved again keeps what it knew', () async {
    await settings.saveProfile(
      const ServerProfile(baseUrl: _serverA, authMode: AuthMode.apiKey),
    );

    expect(settings.loadNotifiedMaintenanceDueIds(), {10, 12});
    expect(await finishedOn(_serverA).entries(), hasLength(1));
    expect(settings.loadMaintenanceLogPrinter(), 3);
  });

  test(
    'the dismissed count of duplicate archives stays on its server',
    () async {
      await settings.saveMergeDismissedAt(4);
      await settings.saveProfile(_profile(_serverB));
      expect(settings.loadMergeDismissedAt(), isNull);

      await settings.saveProfile(_profile(_serverA));
      expect(settings.loadMergeDismissedAt(), 4);

      await settings.removeServer(settings.loadProfile()!.id);
      await settings.saveProfile(_profile(_serverA));
      expect(settings.loadMergeDismissedAt(), isNull);
    },
  );

  group("the alarm's exclusions", () {
    final prefs = NotificationPrefs.defaults.copyWith(
      alarm: const AlarmPrefs(
        enabled: true,
        ringMinutes: 5,
        excludedPrinters: {2},
        excludedLocations: {'Garage'},
      ),
    );
    setUp(() => settings.saveNotificationPrefs(prefs));

    test('are not carried to another server', () async {
      await settings.saveProfile(_profile(_serverB));

      final alarm = settings.loadNotificationPrefs().alarm;
      expect(alarm.excludedPrinters, isEmpty);
      expect(alarm.excludedLocations, isEmpty);
      // The alarm itself is the user's choice, not the server's.
      expect(alarm.enabled, isTrue);
      expect(alarm.ringMinutes, 5);
    });

    test('go with the server when it is signed out of', () async {
      await settings.removeServer(settings.loadProfile()!.id);
      await settings.saveProfile(_profile(_serverA));

      final alarm = settings.loadNotificationPrefs().alarm;
      expect(alarm.excludedPrinters, isEmpty);
      expect(alarm.excludedLocations, isEmpty);
      expect(alarm.enabled, isTrue);
    });

    // A screen still holding the old set would write it back with its next
    // switch.
    test('are read again by settings already built', () async {
      final container = ProviderContainer(
        overrides: [settingsRepositoryProvider.overrideWithValue(settings)],
      );
      addTearDown(container.dispose);
      container.listen(notificationPrefsProvider, (_, _) {});
      expect(container.read(notificationPrefsProvider).alarm.excludedPrinters, {
        2,
      });

      await container
          .read(serverProfileProvider.notifier)
          .save(_profile(_serverB));

      expect(
        container.read(notificationPrefsProvider).alarm.excludedPrinters,
        isEmpty,
      );
    });
  });

  group("the wall's hidden printers", () {
    setUp(() => settings.saveWallHiddenPrinters({2}));

    test('are not carried to another server', () async {
      await settings.saveProfile(_profile(_serverB));

      expect(settings.loadWallHiddenPrinters(), isEmpty);
    });

    test('are not carried there through a sign-out either', () async {
      await settings.removeServer(settings.loadProfile()!.id);
      await settings.saveProfile(_profile(_serverB));

      expect(settings.loadWallHiddenPrinters(), isEmpty);
    });

    test('go with the server when it is signed out of', () async {
      await settings.removeServer(settings.loadProfile()!.id);
      await settings.saveProfile(_profile(_serverA));

      expect(settings.loadWallHiddenPrinters(), isEmpty);
    });

    // Signed out before the address was noted: nothing says the server moved.
    test('stay when the server signed out of is unknown', () async {
      SharedPreferences.setMockInitialValues({
        'wall_hidden_printer_ids': ['2'],
      });
      final fresh = SettingsRepository(await SharedPreferences.getInstance());
      await fresh.saveProfile(_profile(_serverB));

      expect(fresh.loadWallHiddenPrinters(), {2});
    });

    test('are read again by a wall already built', () async {
      final container = ProviderContainer(
        overrides: [settingsRepositoryProvider.overrideWithValue(settings)],
      );
      addTearDown(container.dispose);
      container.listen(wallHiddenPrintersProvider, (_, _) {});
      expect(container.read(wallHiddenPrintersProvider), {2});

      await container
          .read(serverProfileProvider.notifier)
          .save(_profile(_serverB));

      expect(container.read(wallHiddenPrintersProvider), isEmpty);
    });
  });
}

ServerProfile _profile(String url) =>
    ServerProfile(baseUrl: url, authMode: AuthMode.jwt);

const _serverA = 'http://192.168.1.10:8000';
const _serverB = 'http://192.168.1.20:8000';
