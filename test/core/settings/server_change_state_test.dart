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
  late FinishAlertMemory finished;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    settings = SettingsRepository(prefs);
    finished = FinishAlertMemory(prefs);
    await settings.saveProfile(_profile(_serverA));
    await settings.saveNotifiedMaintenanceDueIds({10, 12}, serverUrl: _serverA);
    await settings.saveMaintenanceLogPrinter(3);
    await finished.remember(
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
    expect(await finished.entries(), isEmpty);
    expect(settings.loadMaintenanceLogPrinter(), isNull);
  });

  test("the watch's cached fleet does not survive a server change", () async {
    await settings.saveWearFleetCache('{}');

    await settings.saveProfile(_profile(_serverB));

    expect(settings.loadWearFleetCache(), isNull);
  });

  test('signing out forgets it too', () async {
    await settings.clearProfile();
    await settings.saveProfile(_profile(_serverA));

    expect(settings.loadNotifiedMaintenanceDueIds(), isEmpty);
    expect(await finished.entries(), isEmpty);
  });

  // A session that lapsed is signed back into without a sign-out; announcing
  // every overdue item again would be the price of forgetting here.
  test('the same server saved again keeps what it knew', () async {
    await settings.saveProfile(
      const ServerProfile(baseUrl: _serverA, authMode: AuthMode.apiKey),
    );

    expect(settings.loadNotifiedMaintenanceDueIds(), {10, 12});
    expect(await finished.entries(), hasLength(1));
    expect(settings.loadMaintenanceLogPrinter(), 3);
  });

  test(
    'the dismissed count of duplicate archives stays on its server',
    () async {
      await settings.saveMergeDismissedAt(4);
      await settings.clearProfile();
      await settings.saveProfile(_profile(_serverA));
      expect(settings.loadMergeDismissedAt(), 4);

      await settings.saveProfile(_profile(_serverB));
      expect(settings.loadMergeDismissedAt(), isNull);
    },
  );

  group("the wall's hidden printers", () {
    setUp(() => settings.saveWallHiddenPrinters({2}));

    test('are not carried to another server', () async {
      await settings.saveProfile(_profile(_serverB));

      expect(settings.loadWallHiddenPrinters(), isEmpty);
    });

    test('are not carried there through a sign-out either', () async {
      await settings.clearProfile();
      await settings.saveProfile(_profile(_serverB));

      expect(settings.loadWallHiddenPrinters(), isEmpty);
    });

    test('stay through a sign-out from the same server', () async {
      await settings.clearProfile();
      await settings.saveProfile(_profile(_serverA));

      expect(settings.loadWallHiddenPrinters(), {2});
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
