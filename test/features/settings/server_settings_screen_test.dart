import 'package:bambuddy_mobile/core/models/current_user.dart';
import 'package:bambuddy_mobile/core/models/spoolbuddy_device.dart';
import 'package:bambuddy_mobile/core/settings/server_profile.dart';
import 'package:bambuddy_mobile/data/server_settings_repository.dart';
import 'package:bambuddy_mobile/data/spoolbuddy_repository.dart';
import 'package:bambuddy_mobile/features/settings/server_settings_screen.dart';
import 'package:bambuddy_mobile/providers.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers.dart';

/// The hub is one entry in the drawer for everything that belongs to the
/// server. What it must not do is inherit the administration gate: that gate
/// answers "no" for an anonymous session and for an API key, and both of those
/// have settings to read — an anonymous one on a server with authentication off
/// has settings to *write*.
void main() {
  Future<void> pumpHub(
    WidgetTester tester, {
    AuthMode authMode = AuthMode.none,
    CurrentUser? user,
    AsyncValue<bool> profileDefaults = const AsyncData(false),
    AsyncValue<bool> wled = const AsyncData(false),
    Map<String, dynamic> serverSettings = const {},
    List<SpoolBuddyDevice> spoolbuddies = const [],
  }) async {
    await pumpPhone(
      tester,
      const ServerSettingsScreen(),
      overrides: [
        fakeServerProfileOverride(authMode: authMode),
        currentUserOverride(user),
        profileDefaultsSupportedProvider.overrideWithValue(profileDefaults),
        wledSupportedProvider.overrideWithValue(wled),
        serverSettingsRepositoryProvider.overrideWithValue(
          _SettingsRepo(serverSettings),
        ),
        spoolbuddyRepositoryProvider.overrideWithValue(_Kiosks(spoolbuddies)),
      ],
    );
    await tester.pumpAndSettle();
  }

  testWidgets('the profile defaults entry waits for a server that has them', (
    tester,
  ) async {
    await pumpHub(tester, profileDefaults: const AsyncData(true));
    expect(find.text(pl.profileDefaultsTitle), findsOneWidget);
  });

  testWidgets('a server without profile defaults, or one that has not '
      'answered yet, shows no entry', (tester) async {
    await pumpHub(tester);
    expect(find.text(pl.profileDefaultsTitle), findsNothing);

    await pumpHub(tester, profileDefaults: const AsyncLoading());
    expect(find.text(pl.profileDefaultsTitle), findsNothing);
  });

  testWidgets('the pause warning entry is offered only to a server that '
      'answers its key', (tester) async {
    await pumpHub(tester, serverSettings: {'pause_warning_minutes': 5});
    expect(find.text(pl.pauseWarningTitle), findsOneWidget);
  });

  testWidgets('a server that does not send the key shows no pause warning '
      'entry', (tester) async {
    await pumpHub(tester, serverSettings: {'queue_shortest_first': true});
    expect(find.text(pl.pauseWarningTitle), findsNothing);
  });

  testWidgets('the archive entry is offered only to a server that answers '
      'its key', (tester) async {
    await pumpHub(
      tester,
      serverSettings: {'delete_timelapse_from_printer': false},
    );
    expect(find.text(pl.archiveSettingsTitle), findsOneWidget);

    await pumpHub(tester, serverSettings: {'queue_shortest_first': true});
    expect(find.text(pl.archiveSettingsTitle), findsNothing);
  });

  testWidgets('WLED is offered on a server that keeps the mapping', (
    tester,
  ) async {
    await pumpHub(tester, wled: const AsyncData(true));
    expect(byLogId('server_settings.wled'), findsOneWidget);
  });

  testWidgets('WLED is not offered on an older server, nor while it has not '
      'answered', (tester) async {
    await pumpHub(tester);
    expect(byLogId('server_settings.wled'), findsNothing);

    await pumpHub(tester, wled: const AsyncLoading());
    expect(byLogId('server_settings.wled'), findsNothing);
  });

  testWidgets('WLED is not offered to an API key, which cannot change a '
      'printer', (tester) async {
    await pumpHub(
      tester,
      authMode: AuthMode.apiKey,
      wled: const AsyncData(true),
    );
    expect(byLogId('server_settings.wled'), findsNothing);
  });

  testWidgets('SpoolBuddy is offered for a device that has the scale setting '
      'only', (tester) async {
    final entry = byLogId('server_settings.spoolbuddy');
    await pumpHub(tester);
    expect(entry, findsNothing);

    await pumpHub(
      tester,
      spoolbuddies: const [SpoolBuddyDevice(deviceId: 'old')],
    );
    expect(entry, findsNothing);

    await pumpHub(
      tester,
      spoolbuddies: const [
        SpoolBuddyDevice(deviceId: 'a', scanStartWeight: 20),
      ],
    );
    expect(entry, findsOneWidget);
  });

  testWidgets('SpoolBuddy is not offered without the inventory permission', (
    tester,
  ) async {
    await pumpHub(
      tester,
      authMode: AuthMode.jwt,
      user: const CurrentUser(id: 1, username: 'jan', isAdmin: false),
      spoolbuddies: const [
        SpoolBuddyDevice(deviceId: 'a', scanStartWeight: 20),
      ],
    );
    expect(byLogId('server_settings.spoolbuddy'), findsNothing);
  });

  testWidgets('an anonymous session gets the settings entries', (tester) async {
    await pumpHub(tester);

    expect(find.text(pl.queueSettingsTitle), findsOneWidget);
    expect(find.text(pl.maintenanceSettingsTitle), findsOneWidget);
    expect(find.text(pl.cloudAccountMenu), findsOneWidget);
    expect(
      find.text(pl.adminTitle),
      findsNothing,
      reason: 'nobody to attribute an account change to',
    );
  });

  testWidgets('an API-key session gets them too', (tester) async {
    await pumpHub(tester, authMode: AuthMode.apiKey);

    expect(find.text(pl.queueSettingsTitle), findsOneWidget);
    expect(
      find.text(pl.adminTitle),
      findsNothing,
      reason: 'a key is refused every administrative permission',
    );
  });

  testWidgets('an admin gets administration as one more entry', (tester) async {
    await pumpHub(
      tester,
      authMode: AuthMode.jwt,
      user: const CurrentUser(id: 1, username: 'ola', isAdmin: true),
    );

    expect(find.text(pl.queueSettingsTitle), findsOneWidget);
    expect(find.text(pl.adminTitle), findsOneWidget);
  });
}

/// The settings a server answers, with nothing to write.
class _SettingsRepo extends ServerSettingsRepository {
  _SettingsRepo(this._settings) : super(Dio());

  final Map<String, dynamic> _settings;

  @override
  Future<Map<String, dynamic>> fetch() async => _settings;
}

class _Kiosks extends SpoolBuddyRepository {
  _Kiosks(this.list) : super(Dio());

  final List<SpoolBuddyDevice> list;

  @override
  Future<List<SpoolBuddyDevice>> devices() async => list;
}
