import 'dart:convert';

import 'package:app_gateway/app_gateway.dart';
import 'package:bambuddy_mobile/core/api/edge_access.dart';
import 'package:bambuddy_mobile/core/api/server_identity_store.dart';
import 'package:bambuddy_mobile/core/api/tls_overrides.dart';
import 'package:bambuddy_mobile/core/app_context.dart';
import 'package:bambuddy_mobile/core/settings/server_keys.dart';
import 'package:bambuddy_mobile/core/settings/server_profile.dart';
import 'package:bambuddy_mobile/core/settings/settings_repository.dart';
import 'package:bambuddy_mobile/features/tour/tour_sandbox.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/namespaced_secure_storage.dart';
import '../../helpers/two_addresses.dart';

const _a = 'https://a.lan';
const _b = 'https://b.lan';
const _c = 'https://c.lan';

/// Preferences whose process dies at the [survives]th write from now.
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

/// Preferences that refuse one key, as Android does with a `false`.
class _Refusing extends MemoryPreferences {
  _Refusing([this.refused = 'other_servers']);

  String refused;

  @override
  Future<bool> setString(String key, String value) async =>
      key != refused && await super.setString(key, value);

  @override
  Future<bool> remove(String key) async =>
      key != refused && await super.remove(key);
}

ServerProfile _at(String url) =>
    ServerProfile(baseUrl: url, authMode: AuthMode.jwt);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late _Dying prefs;
  late SettingsRepository settings;
  late NamespacedSecureStorage storage;
  late FakeHomeNetworks networks;

  void fresh() {
    prefs = _Dying();
    settings = SettingsRepository(prefs);
    storage = NamespacedSecureStorage.install();
    networks = FakeHomeNetworks();
  }

  setUp(() {
    fresh();
    addTearDown(() => useTls(null, null));
    const channel = MethodChannel(
      'page.codeberg.morganmlgman.bambuddy/edge_cookie',
    );
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          ..setMockMethodCallHandler(channel, (_) async => null);
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
  });

  List<String> urls() => [for (final s in settings.loadServers()) s.baseUrl];

  /// A server with something of every kind that is stored per server.
  Future<String> signIn(String url) async {
    final id = settings.serverIdFor(url);
    await settings.credentials.forServer(id).writeJwt('jwt of $url');
    final edge = ServiceToken(
      host: Uri.parse(url).host,
      clientId: 'id',
      clientSecret: 's',
    );
    await EdgeAccessStore().write(
      edge,
      settings.tlsNames((serverId: id, local: false))(EdgeAccessStore.key),
    );
    await settings.saveHasEdgeAccess(true, (serverId: id, local: false));
    await networks.write(id, ['Wi-Fi of $url']);
    await settings.saveProfile(_at(url));
    await settings.saveWallHiddenPrinters({1});
    await settings.saveMergeDismissedAt(4);
    await settings.saveDashboardView({'location': url});
    await settings.saveNotifiedMaintenanceDueIds({10}, serverId: id);
    await settings.saveSignInRequired(true);
    await prefs.setString(
      ServerKeys.of(prefs, id)('${SettingsRepository.failureCachePrefix}all'),
      '{}',
    );
    final notif = settings.loadNotificationPrefs();
    await settings.saveNotificationPrefs(
      notif.copyWith(
        bedCooledTemp: 41,
        alarm: notif.alarm.copyWith(excludedPrinters: {2}),
      ),
    );
    return id;
  }

  /// Everything of [id], wherever it is.
  Future<void> expectWhole(String id, String url, {String? why}) async {
    expect(
      await settings.credentials.forServer(id).readJwt(),
      'jwt of $url',
      reason: why,
    );
    final tls = await loadTlsIdentity(settings, (serverId: id, local: false));
    expect(tls.edge?.host, Uri.parse(url).host, reason: why);
    expect(networks.saved[id], ['Wi-Fi of $url'], reason: why);
    expect(settings.loadNotifiedMaintenanceDueIds(serverId: id), {
      10,
    }, reason: why);
  }

  Map<String, Object?> onDisk() => {
    for (final key in prefs.getKeys()) key: prefs.get(key),
  };

  group('the list', () {
    test('has the selected one first and the rest as they were added, each '
        'once', () async {
      expect(settings.loadServers(), isEmpty);
      for (final url in [_a, _b, _c]) {
        await settings.saveProfile(_at(url));
      }
      expect(urls(), [_c, _a, _b]);
      await settings.saveProfile(settings.loadServers()[1]);
      expect(urls(), [_a, _b, _c]);
      await settings.saveProfile(settings.loadServers()[1]);
      expect(urls(), [_b, _a, _c]);
      await settings.saveProfile(_at(_b));
      expect(urls(), [_b, _a, _c]);
    });

    test('one server writes no list, so an update rewrites nothing', () async {
      await settings.saveProfile(_at(_a));
      await settings.saveProfile(settings.loadProfile()!);
      expect(prefs.containsKey('other_servers'), isFalse);
    });

    test('an entry that cannot be read costs itself alone', () async {
      await settings.saveProfile(_at(_a));
      await prefs.setString(
        'other_servers',
        jsonEncode([
          {'authMode': 'jwt'},
          null,
          _at(_b).toJson(),
          _at(_b).toJson(),
        ]),
      );
      expect(urls(), [_a, _b]);
      await prefs.setString('other_servers', '[{');
      expect(urls(), [_a]);
    });

    test('a new address is not taken for a saved server\'s old one', () async {
      await settings.saveProfile(_at(_a));
      await settings.saveProfile(
        settings.loadProfile()!.withAddresses(baseUrl: _c),
      );
      await settings.saveProfile(_at(_b));
      final id = settings.serverIdFor(_a);
      expect([
        for (final s in settings.loadServers()) s.id,
      ], isNot(contains(id)));
      expect(settings.serverIdFor(_c), serverTag(_a));
    });

    test('when it cannot be written, the server is not left', () async {
      final refusing = SettingsRepository(_Refusing());
      await refusing.saveProfile(_at(_a));
      await expectLater(refusing.saveProfile(_at(_b)), throwsStateError);
      expect(refusing.loadProfile()!.baseUrl, _a);
    });

    test('a selected one that cannot be read gives way to the next', () async {
      for (final damaged in ['{', null]) {
        fresh();
        for (final url in [_a, _b, _c]) {
          await signIn(url);
        }
        damaged == null
            ? await prefs.remove('server_profile')
            : await prefs.setString('server_profile', damaged);

        await settings.settleServerIds();
        await finishSignOut(settings, networks: networks);

        expect(settings.loadProfile()?.baseUrl, _a);
        expect(urls(), [_a, _b]);
        await expectWhole(serverTag(_a), _a);
      }
    });

    test('a removal that cannot be marked does not begin', () async {
      final refusing = SettingsRepository(_Refusing('sign_out_pending'));
      await refusing.saveProfile(_at(_a));
      await expectLater(
        refusing.removeServer(serverTag(_a)),
        throwsA(isA<StateError>()),
      );
      expect(refusing.loadProfile()?.baseUrl, _a);
    });

    test('a server still marked as left is not signed in to again', () async {
      final prefs = _Refusing('');
      final refusing = SettingsRepository(prefs);
      await refusing.saveProfile(_at(_a));
      await refusing.removeServer(serverTag(_a));
      prefs.refused = 'sign_out_pending';
      await expectLater(refusing.saveProfile(_at(_a)), throwsStateError);
      expect(
        refusing.loadProfile(),
        isNull,
        reason: 'the next start would forget it',
      );
    });

    test('a late change does not bring back a removed server', () async {
      await settings.saveProfile(_at(_a));
      final a = settings.loadProfile()!;
      await settings.saveProfile(_at(_b));
      await settings.removeServer(a.id);
      await settings.updateServer(a.withLabel('Late'));
      await settings.saveNotifiedMaintenanceDueIds({1}, serverId: a.id);
      expect(urls(), [_b]);
      expect(settings.loadNotifiedMaintenanceDueIds(serverId: a.id), isEmpty);
    });
  });

  group('killed after any write', () {
    /// Runs [act] dying after every number of writes until one that gets through,
    /// each time from [start], and then starts the app again.
    Future<void> everywhere(
      Future<void> Function() start,
      Future<void> Function() act,
      Future<void> Function(String why) check,
    ) async {
      for (var at = 0; ; at++) {
        expect(at, lessThan(60), reason: 'never gets through');
        fresh();
        await start();
        prefs.survives = at;
        var through = true;
        try {
          await act();
        } on _Killed {
          through = false;
        }
        prefs.survives = null;
        final ids = [for (final s in settings.loadServers()) s.id];
        expect(ids.toSet(), hasLength(ids.length), reason: 'twice at $at');
        await settings.settleServerIds();
        await finishSignOut(settings, networks: networks);
        await check('died at $at');
        if (through) return;
      }
    }

    test('adding a server loses neither', () async {
      await everywhere(() => signIn(_a), () => settings.saveProfile(_at(_b)), (
        why,
      ) async {
        expect(urls(), contains(_a), reason: why);
        await expectWhole(serverTag(_a), _a, why: why);
      });
    });

    test('selecting one loses none', () async {
      await everywhere(
        () async {
          for (final url in [_a, _b, _c]) {
            await signIn(url);
          }
        },
        () => settings.saveProfile(settings.loadServer(serverTag(_a))!),
        (why) async {
          expect(urls().toSet(), {_a, _b, _c}, reason: why);
          for (final url in [_a, _b, _c]) {
            await expectWhole(serverTag(url), url, why: why);
          }
        },
      );
    });

    for (final (what, gone) in [('selected', _c), ('another', _b)]) {
      test('removing the $what one is finished or not begun', () async {
        await everywhere(
          () async {
            for (final url in [_a, _b, _c]) {
              await signIn(url);
            }
          },
          () => settings.removeServer(serverTag(gone)),
          (why) async {
            final stay = {_a, _b, _c}..remove(gone);
            final left = urls();
            for (final url in stay) {
              expect(left, contains(url), reason: why);
              await expectWhole(serverTag(url), url, why: why);
            }
            if (left.contains(gone)) {
              await expectWhole(serverTag(gone), gone, why: why);
              return;
            }
            expect(left, hasLength(2));
            expect(settings.loadProfile(), isNotNull, reason: why);
            final id = serverTag(gone);
            expect(prefs.getKeys().where((k) => k.contains(id)), isEmpty);
            expect(
              [for (final entries in storage.namespaces.values) ...entries.keys]
                  .where((k) => k.contains(id)),
              isEmpty,
              reason: why,
            );
            expect(networks.saved.keys, isNot(contains(id)));
            expect(settings.loadSignOutPending(), isEmpty);
            expect(settings.loadSignedOutIds(), {id});
          },
        );
      });
    }
  });

  group('removing', () {
    test('takes the user\'s choices too, and nothing of another server\'s or '
        'the app\'s', () async {
      await signIn(_a);
      await settings.removeServer(serverTag(_a));
      await settings.saveProfile(_at(_a));
      expect(settings.loadWallHiddenPrinters(), isEmpty);
      expect(settings.loadMergeDismissedAt(), isNull);
      expect(settings.loadDashboardView(), isEmpty);
      expect(settings.loadSignInRequired(), isFalse);
      expect(settings.loadNotificationPrefs().alarm.excludedPrinters, isEmpty);
      expect(settings.loadNotificationPrefs().bedCooledTemp, 41);
    });

    // 1.0.0's server has the bare names, where the app's own settings are too.
    test('the server from before ids keeps the app\'s own settings', () async {
      await prefs.setString(
        'server_profile',
        jsonEncode({'baseUrl': _a, 'authMode': 'jwt'}),
      );
      await settings.settleServerIds();
      await signIn(_a);
      await settings.saveWallKeepAwake(false);
      await signIn(_b);

      await settings.removeServer(serverTag(_a));
      await finishSignOut(settings, networks: networks);

      expect(settings.loadWallKeepAwake(), isFalse);
      expect(settings.loadNotificationPrefs().bedCooledTemp, 41);
      await expectWhole(serverTag(_b), _b);
      expect(settings.loadWallHiddenPrinters(), {1});
      expect(settings.loadNotificationPrefs().alarm.excludedPrinters, {2});
      expect(prefs.containsKey('wall_hidden_printer_ids'), isFalse);
      expect(storage.namespaces['edge_access']!.keys, [
        'edge_access@${serverTag(_b)}',
      ]);
    });

    test('two that failed are both finished, whichever is selected', () async {
      for (final url in [_a, _b, _c]) {
        await signIn(url);
      }
      await settings.removeServer(serverTag(_a));
      await settings.removeServer(serverTag(_b));
      storage.refusesDelete = true;
      await finishSignOut(settings, networks: networks);
      expect(settings.loadSignOutPending(), {serverTag(_a), serverTag(_b)});

      storage.refusesDelete = false;
      await finishSignOut(settings, networks: networks);
      expect(settings.loadSignOutPending(), isEmpty);
      expect(urls(), [_c]);
      await expectWhole(serverTag(_c), _c);
      expect(storage.namespaces['edge_access'], hasLength(1));
    });

    test('the demo goes like any other, and the watch keeps its own', () async {
      await settings.saveProfile(_at(_a));
      await settings.saveProfile(
        const ServerProfile(
          baseUrl: DemoConfig.baseUrl,
          authMode: AuthMode.none,
        ),
      );
      expect(urls(), [DemoConfig.baseUrl, _a]);
      await settings.removeServer(settings.loadProfile()!.id);
      expect(urls(), [_a]);
      expect(settings.loadSignedOutIds(), isEmpty);
    });
  });

  group('the next start', () {
    test('takes what a sign-in stored and never saved', () async {
      await signIn(_a);
      await settings.saveSignInPending('b', true);
      await settings.credentials.forServer('b').writeJwt('jwt-b');

      await finishSignOut(settings, networks: networks);

      expect(await settings.credentials.forServer('b').readJwt(), isNull);
      expect(settings.loadSignInPending(), isEmpty);
      await expectWhole(serverTag(_a), _a);
    });

    test('keeps one that was saved with its mark still there', () async {
      final id = await signIn(_a);
      await settings.saveSignInPending(id, true);
      await finishSignOut(settings, networks: networks);
      expect(urls(), [_a]);
      await expectWhole(id, _a);
      expect(settings.loadSignInPending(), isEmpty);
    });

    test('drops the draft of an added server, not of the first', () async {
      await settings.saveHasEdgeAccess(true, draftTlsSlot);
      await EdgeAccessStore().write(
        ServiceToken(host: 'b.lan', clientId: 'i', clientSecret: 's'),
      );
      await finishSignOut(settings, networks: networks);
      expect(storage.namespaces['edge_access'], isNotEmpty);

      await settings.saveProfile(_at(_a));
      await finishSignOut(settings, networks: networks);
      expect(storage.namespaces['edge_access'], isEmpty);
      expect(settings.loadHasEdgeAccess(draftTlsSlot), isFalse);
    });

    test('changes nothing where there is nothing to finish', () async {
      await signIn(_a);
      await signIn(_b);
      final before = onDisk();
      await finishSignOut(settings, networks: networks);
      expect(onDisk(), before);
    });
  });

  test('a server signed in to again is not told to the watch as left, at any '
      'write', () async {
    for (var at = 0; at < 8; at++) {
      fresh();
      await settings.saveProfile(_at(_a));
      await settings.removeServer(serverTag(_a));
      expect(settings.loadSignedOutIds(), {serverTag(_a)});
      prefs.survives = at;
      try {
        await settings.saveProfile(_at(_a));
      } on _Killed {
        // The next start.
      }
      prefs.survives = null;
      final saved = settings.loadProfile() != null;
      expect(settings.loadSignedOutIds(), saved ? isEmpty : hasLength(1));
      await finishSignOut(settings, networks: networks);
      expect(settings.loadProfile() != null, saved, reason: 'at $at');
    }
  });
}
