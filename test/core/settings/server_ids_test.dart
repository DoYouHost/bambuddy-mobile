import 'dart:convert';

import 'package:bambuddy_mobile/core/models/failure_analysis.dart';
import 'package:bambuddy_mobile/core/notifications/finish_alert_memory.dart';
import 'package:bambuddy_mobile/core/notifications/notification_prefs.dart';
import 'package:bambuddy_mobile/core/settings/server_keys.dart';
import 'package:bambuddy_mobile/core/settings/server_profile.dart';
import 'package:bambuddy_mobile/core/settings/settings_repository.dart';
import 'package:bambuddy_mobile/core/settings/sign_in_reason.dart';
import 'package:bambuddy_mobile/data/failure_analysis_cache.dart';
import 'package:bambuddy_mobile/features/setup/providers.dart';
import 'package:bambuddy_mobile/features/stats/stats_providers.dart';
import 'package:bambuddy_mobile/features/tour/tour_sandbox.dart';
import 'package:bambuddy_mobile/providers.dart';
import 'package:clock/clock.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../helpers.dart';

const _a = 'http://192.168.1.10:8000';
const _b = 'http://192.168.1.20:8000';

/// What 1.0.0 had on disk, key by key as it spelled them.
Map<String, Object> _prefsOf100() => {
  'server_profile': jsonEncode({
    'baseUrl': _a,
    'authMode': 'jwt',
    'label': 'Home',
  }),
  'maintenance_notified_due_ids': ['10', '12'],
  'filament_wait_notified': ['7:PLA'],
  'maintenance_dirty': true,
  'maintenance_log_printer': 3,
  'finish_alert_last': jsonEncode({
    '1': {
      'event': 'printFinished',
      'printerId': 1,
      'id': 1000001,
      'title': 'done',
      'body': 'job',
      'payload': null,
      'postedAt': DateTime(2026, 12, 20, 12).millisecondsSinceEpoch,
    },
  }),
  'wear_fleet_cache': jsonEncode({
    'baseUrl': _a,
    'fleet': {'printers': <Object>[]},
  }),
  'archive_no3mf_dismissed': true,
  'archive_merge_dismissed_at': 4,
  'wall_hidden_printer_ids': ['2'],
  'dashboard_view': jsonEncode({'location': 'Garage'}),
  'sign_in_required': true,
  'sign_in_reason': 'twoFactorRequired',
  'notification_prefs': jsonEncode({
    ...NotificationPrefs.defaults.toJson(),
    'bedCooledTemp': 41,
    'alarm': {
      'enabled': true,
      'excludedPrinters': [2],
      'excludedLocations': ['Garage'],
    },
  }),
  'ams_view': 'tiles',
};

const _secretsOf100 = {
  'jwt': 'jwt-a',
  'api_key': 'key-a',
  'username': 'ana',
  'password': 'secret-a',
};

/// Preferences whose process dies at the [survives]th write from now: that one
/// and every later one never happen.
class _Dying extends MemoryPreferences {
  int? survives;

  Future<bool> _write(Future<bool> Function() write) {
    final left = survives;
    if (left == null) return write();
    if (left == 0) throw const _Killed();
    survives = left - 1;
    return write();
  }

  @override
  Future<bool> setBool(String key, bool value) =>
      _write(() => super.setBool(key, value));
  @override
  Future<bool> setInt(String key, int value) =>
      _write(() => super.setInt(key, value));
  @override
  Future<bool> setString(String key, String value) =>
      _write(() => super.setString(key, value));
  @override
  Future<bool> setStringList(String key, List<String> value) =>
      _write(() => super.setStringList(key, value));
  @override
  Future<bool> remove(String key) => _write(() => super.remove(key));
}

class _Killed implements Exception {
  const _Killed();
}

/// Notes what the secure storage holds when the profile is about to move.
class _Watched extends SettingsRepository {
  _Watched(super.prefs);

  Map<String, String>? atTheMove;

  @override
  Future<ServerProfile> saveProfile(ServerProfile given) async {
    atTheMove = await const FlutterSecureStorage().readAll();
    return super.saveProfile(given);
  }
}

class _Answers implements HttpClientAdapter {
  @override
  Future<ResponseBody> fetch(RequestOptions options, _, _) async =>
      jsonReply(switch (options.path.split('/').last) {
        'status' => readFixture('auth_status_enabled.json'),
        'version' => {'version': '1.2.6', 'repo': 'maziggy/bambuddy'},
        'login' => {'access_token': 'jwt-b'},
        _ => <Object>[],
      }, 200);

  @override
  void close({bool force = false}) {}
}

Future<void> _fill(SharedPreferences prefs, Map<String, Object> values) async {
  for (final MapEntry(:key, :value) in values.entries) {
    switch (value) {
      case final bool v:
        await prefs.setBool(key, v);
      case final int v:
        await prefs.setInt(key, v);
      case final String v:
        await prefs.setString(key, v);
      case final List<String> v:
        await prefs.setStringList(key, v);
    }
  }
}

ServerProfile _profile(String url, [String? id]) =>
    ServerProfile(baseUrl: url, authMode: AuthMode.jwt, id: id);

Future<void> _expectAllOfA(SharedPreferences prefs) async {
  final settings = SettingsRepository(prefs);
  final profile = settings.loadProfile()!;
  expect(profile.id, serverTag(_a));
  expect(profile.label, 'Home');
  expect(settings.loadNotifiedMaintenanceDueIds(), {10, 12});
  expect(settings.loadNotifiedFilamentWaits(), {'7:PLA'});
  expect(settings.maintenanceDirty(), isTrue);
  expect(settings.loadMaintenanceLogPrinter(), 3);
  expect(settings.loadWearFleetCache(profile.id), isNotNull);
  expect(settings.loadSignInRequired(), isTrue);
  expect(settings.loadSignInReason(), SignInReason.twoFactorRequired);
  _expectChoicesOfA(settings);
  await withClock(Clock.fixed(DateTime(2026, 12, 20, 12, 5)), () async {
    expect(
      await FinishAlertMemory(prefs, serverId: profile.id).entries(),
      hasLength(1),
    );
  });
  final own = settings.credentials.forServer(profile.id);
  expect(await own.readJwt(), 'jwt-a');
  expect(await own.readApiKey(), 'key-a');
  expect(await own.readRememberedLogin(), (
    username: 'ana',
    password: 'secret-a',
  ));
}

void _expectChoicesOfA(SettingsRepository settings) {
  expect(settings.loadNo3mfDismissed(), isTrue);
  expect(settings.loadMergeDismissedAt(), 4);
  expect(settings.loadWallHiddenPrinters(), {2});
  expect(settings.loadDashboardView(), {'location': 'Garage'});
  final notif = settings.loadNotificationPrefs();
  expect(notif.bedCooledTemp, 41);
  expect(notif.alarm.enabled, isTrue);
  expect(notif.alarm.excludedPrinters, {2});
  expect(notif.alarm.excludedLocations, {'Garage'});
}

void _expectNothingOfA(SettingsRepository settings) {
  expect(settings.loadNotifiedMaintenanceDueIds(), isEmpty);
  expect(settings.loadNotifiedFilamentWaits(), isEmpty);
  expect(settings.maintenanceDirty(), isFalse);
  expect(settings.loadMaintenanceLogPrinter(), isNull);
  expect(settings.loadSignInRequired(), isFalse);
  expect(settings.loadNo3mfDismissed(), isFalse);
  expect(settings.loadMergeDismissedAt(), isNull);
  expect(settings.loadWallHiddenPrinters(), isEmpty);
  expect(settings.loadDashboardView(), isEmpty);
  final notif = settings.loadNotificationPrefs();
  expect(notif.alarm.excludedPrinters, isEmpty);
  expect(notif.alarm.excludedLocations, isEmpty);
  // App-wide.
  expect(notif.bedCooledTemp, 41);
  expect(notif.alarm.enabled, isTrue);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late _Dying prefs;
  late SettingsRepository settings;
  const storage = FlutterSecureStorage();

  setUp(() {
    FlutterSecureStorage.setMockInitialValues({..._secretsOf100});
    prefs = _Dying();
    settings = SettingsRepository(prefs);
  });

  group('an install of 1.0.0', () {
    setUp(() => _fill(prefs, _prefsOf100()));

    // The service and a notification button may run before the app is opened.
    test('is read whole before anything was migrated', () async {
      await _expectAllOfA(prefs);
    });

    test('keeps everything, migrated once or twice', () async {
      await settings.settleServerIds();
      await _expectAllOfA(prefs);
      final once = {for (final k in prefs.getKeys()) k: prefs.get(k)};

      await settings.settleServerIds();

      expect({for (final k in prefs.getKeys()) k: prefs.get(k)}, once);
      expect(
        (jsonDecode(prefs.getString('server_profile')!) as Map)['id'],
        serverTag(_a),
      );
      expect(await storage.readAll(), _secretsOf100);
    });

    for (final writes in [0, 1, 2]) {
      test('survives the process dying after $writes writes', () async {
        prefs.survives = writes;
        try {
          await settings.settleServerIds();
        } on _Killed {
          // The next start.
        }
        prefs.survives = null;
        await _expectAllOfA(prefs);
        await settings.settleServerIds();
        await _expectAllOfA(prefs);
      });
    }

    test('another server sees none of it, and leaves it whole', () async {
      final b = await settings.saveProfile(_profile(_b));
      _expectNothingOfA(settings);

      // The same printer ids, and a word of its own on everything.
      await settings.saveNotifiedMaintenanceDueIds({10}, serverId: b.id);
      await settings.saveMaintenanceLogPrinter(1);
      await settings.saveMergeDismissedAt(9);
      await settings.saveWallHiddenPrinters({1, 2, 3});
      await settings.saveDashboardView({'location': 'Attic'});
      final notif = settings.loadNotificationPrefs();
      await settings.saveNotificationPrefs(
        notif.copyWith(alarm: notif.alarm.copyWith(excludedPrinters: {1})),
      );
      await settings.credentials.forServer(b.id).writeJwt('jwt-b');
      expect(settings.loadNotificationPrefs().alarm.excludedPrinters, {1});

      await settings.saveProfile(_profile(_a).withId(serverTag(_a)));
      _expectChoicesOfA(settings);
      expect(settings.loadNotifiedMaintenanceDueIds(), {10, 12});
      expect(settings.loadMaintenanceLogPrinter(), 3);
      expect(
        await settings.credentials.forServer(serverTag(_a)).readJwt(),
        'jwt-a',
      );
    });

    for (var writes = 0; writes < 5; writes++) {
      test('moving dies after $writes writes: one server or the other, and '
          'nothing of the first is lost', () async {
        prefs.survives = writes;
        try {
          await settings.saveProfile(_profile(_b));
        } on _Killed {
          // The next start.
        }
        prefs.survives = null;
        await settings.settleServerIds();
        expect(settings.loadProfile()!.baseUrl, isIn([_a, _b]));
        await settings.saveProfile(_profile(_a));
        _expectChoicesOfA(settings);
        expect(
          await settings.credentials.forServer(serverTag(_a)).readJwt(),
          'jwt-a',
        );
      });
    }

    test('signed out of before it was migrated, nothing of it is left to the '
        'next server or to itself', () async {
      await settings.removeServer(settings.loadProfile()!.id);

      await settings.saveProfile(_profile(_b));
      _expectNothingOfA(settings);
      await settings.saveProfile(_profile(_a));
      _expectNothingOfA(settings);
    });
  });

  test('1.0.0 signed out did not say of which server: the next one signed in '
      'to keeps the choices', () async {
    final left = _prefsOf100()
      ..remove('server_profile')
      ..remove('sign_in_required')
      ..remove('sign_in_reason');
    await _fill(prefs, left);
    await settings.settleServerIds();

    final id = settings.serverIdFor(_b);
    await settings.credentials.forServer(id).writeJwt('jwt-b');
    await settings.saveProfile(_profile(_b));

    _expectChoicesOfA(settings);
    expect(await settings.credentials.forServer(id).readJwt(), 'jwt-b');

    // Only the first.
    await settings.saveProfile(_profile('http://c:8000'));
    _expectNothingOfA(settings);
  });

  test(
    'the address a later build noted on sign-out names the server',
    () async {
      final left = _prefsOf100()..remove('server_profile');
      await _fill(prefs, {...left, 'signed_out_server_url': _a});

      await settings.saveProfile(_profile(_b));
      expect(settings.loadWallHiddenPrinters(), isEmpty);
      await settings.saveProfile(_profile(_a));
      expect(settings.loadWallHiddenPrinters(), {2});
    },
  );

  group('ids', () {
    test('no server has no claim to the bare names', () {
      expect(const ServerKeys('', owner: '').bare, isFalse);
      expect(const ServerKeys(null, owner: null).bare, isTrue);
    });

    test('signing in again at the same address keeps the id', () async {
      await settings.saveProfile(_profile(_a, 'moved-here'));
      expect(settings.serverIdFor(_a), 'moved-here');
      expect((await settings.saveProfile(_profile(_a))).id, 'moved-here');

      await settings.saveProfile(_profile(_b));
      expect(settings.serverIdFor(_a), 'moved-here');
    });

    // It began at A and has moved; another server answers at A now.
    test('an id in use by another address is not handed out', () async {
      await settings.saveProfile(_profile(_b, serverTag(_a)));

      final id = settings.serverIdFor(_a);

      expect(id, isNot(serverTag(_a)));
      expect(settings.serverIdFor(_a), id);
      await settings.saveProfile(_profile(_a));
      expect(settings.loadProfile()!.id, id);
    });

    test('a changed address is the same server with the same values', () async {
      await _fill(prefs, _prefsOf100());
      await settings.saveProfile(_profile(_b, serverTag(_a)));
      _expectChoicesOfA(settings);
      expect(
        await settings.credentials
            .forServer(settings.loadProfile()!.id)
            .readJwt(),
        'jwt-a',
      );
    });

    test('are part of what makes two profiles equal', () {
      expect(_profile(_a), _profile(_a, serverTag(_a)));
      expect(_profile(_a), isNot(_profile(_a, 'other')));
    });
  });

  group('signing in and out through the app', () {
    late ProviderContainer container;

    setUp(() async {
      await _fill(prefs, _prefsOf100());
      await settings.settleServerIds();
      container = ProviderContainer(
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
      );
      addTearDown(container.dispose);
    });

    test('a sign-in stores its secrets before the profile moves, and apart '
        'from those of the server still in use', () async {
      final watched = _Watched(prefs);
      final app = ProviderContainer(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          settingsRepositoryProvider.overrideWithValue(watched),
          bareDioProvider.overrideWithValue(
            Dio()..httpClientAdapter = _Answers(),
          ),
        ],
      );
      addTearDown(app.dispose);
      app.listen(setupControllerProvider, (_, _) {});
      final setup = app.read(setupControllerProvider.notifier);
      await setup.probe(_b);
      await setup.connectWithLogin(
        username: 'bob',
        password: 'secret-b',
        remember: true,
      );

      final id = serverTag(_b);
      expect(watched.atTheMove, {
        ..._secretsOf100,
        'jwt@$id': 'jwt-b',
        'username@$id': 'bob',
        'password@$id': 'secret-b',
      });
      expect(app.read(serverProfileProvider)!.id, id);
    });

    test('signing out of one server leaves the other its secrets', () async {
      final b = await settings.saveProfile(_profile(_b));
      await settings.credentials.forServer(b.id).writeJwt('jwt-b');

      await container.read(serverProfileProvider.notifier).clear();

      expect(await storage.readAll(), _secretsOf100);
      expect(container.read(serverProfileProvider)!.id, serverTag(_a));
    });

    test('and the other way round', () async {
      await settings.credentials.forServer('b').writeJwt('jwt-b');

      await container.read(serverProfileProvider.notifier).clear();

      expect(await storage.readAll(), {'jwt@b': 'jwt-b'});
    });

    test('a sign-out cut short is finished by the next sign-in', () async {
      // The profile went, the process died before the secrets.
      await settings.removeServer(settings.loadProfile()!.id);

      await container
          .read(serverProfileProvider.notifier)
          .save(_profile(_b, 'b'));

      expect(await storage.readAll(), isEmpty);
    });

    test('and if that one is cut short as well, by the one after', () async {
      await settings.removeServer(settings.loadProfile()!.id);
      prefs.survives = 0;

      await expectLater(
        container.read(serverProfileProvider.notifier).save(_profile(_b, 'b')),
        throwsA(isA<_Killed>()),
      );

      // Nothing would name the old server once the new one is saved.
      expect(await storage.readAll(), isEmpty);
    });

    for (final (mode, kept) in [
      (AuthMode.none, <String>{}),
      (AuthMode.jwt, {'jwt', 'username', 'password'}),
      (AuthMode.apiKey, {'api_key'}),
    ]) {
      test(
        'a sign-in of mode ${mode.name} keeps no secret of another',
        () async {
          await settings.removeServer(settings.loadProfile()!.id);
          await container
              .read(serverProfileProvider.notifier)
              .save(ServerProfile(baseUrl: _a, authMode: mode));
          expect((await storage.readAll()).keys.toSet(), kept);
        },
      );
    }

    test('a store taken for the old server never answers with the new one\'s '
        'token', () async {
      final old = container
          .read(credentialsStoreProvider)
          .forServer(container.read(serverProfileProvider)!.id);
      final id = settings.serverIdFor(_b);

      await container
          .read(credentialsStoreProvider)
          .forServer(id)
          .writeJwt('jwt-b');
      expect(await old.readJwt(), 'jwt-a');
      await container.read(serverProfileProvider.notifier).save(_profile(_b));
      expect(await old.readJwt(), 'jwt-a');
      expect(
        await container.read(credentialsStoreProvider).forServer(id).readJwt(),
        'jwt-b',
      );
    });
  });

  test('a cleared failure cache is one server\'s', () async {
    await _fill(prefs, _prefsOf100());
    FailureAnalysisCache cache(String id) =>
        FailureAnalysisCache(prefs, serverId: id, flavor: 'bambuddy');
    final filter = const StatsFilter();
    final entry = FailureCacheEntry(
      analysis: FailureAnalysis.fromJson(const {}),
      coveredThrough: null,
      fetchedAt: DateTime(2026),
    );
    await cache(serverTag(_a)).save(filter, entry);
    await cache('b').save(filter, entry);

    await cache(serverTag(_a)).clear();
    expect(cache(serverTag(_a)).load(filter), isNull);
    expect(cache('b').load(filter), isNotNull);

    await cache(serverTag(_a)).save(filter, entry);
    await cache('b').clear();
    expect(cache(serverTag(_a)).load(filter), isNotNull);
  });
}
