import 'dart:convert';

import 'package:app_gateway/app_gateway.dart';
import 'package:app_util/app_util.dart' show CustomCa;
import 'package:bambuddy_mobile/core/api/client_cert.dart';
import 'package:bambuddy_mobile/core/api/server_identity_store.dart';
import 'package:bambuddy_mobile/core/api/tls_overrides.dart';
import 'package:bambuddy_mobile/core/app_context.dart';
import 'package:bambuddy_mobile/core/notifications/background_api.dart';
import 'package:bambuddy_mobile/core/settings/server_keys.dart';
import 'package:bambuddy_mobile/core/settings/server_profile.dart';
import 'package:bambuddy_mobile/core/settings/settings_repository.dart';
import 'package:bambuddy_mobile/features/tour/tour_sandbox.dart';
import 'package:bambuddy_mobile/providers.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers.dart';
import '../../helpers/namespaced_secure_storage.dart';
import '../../helpers/two_addresses.dart';

// Where the certificates and gateway credentials of each address are kept, from
// what 1.0.0 stored on: whose they are, who takes them over and what a sign-out
// leaves.

const _a = 'https://a.example.com';
const _b = 'https://b.example.com';

CustomCa get _ca => CustomCa.parse('ca.pem', tlsFixture('ca.pem'))!;

ClientCert get _cert =>
    ClientCert.parse('phone.p12', tlsFixture('client.p12'), 'fixture').cert!;

ServiceToken _token(String host) =>
    ServiceToken(host: host, clientId: 'id', clientSecret: 's');

/// Preferences whose process dies at the [survives]th write from now.
class _Dying extends MemoryPreferences {
  int? survives;

  Future<bool> _write(Future<bool> Function() write) {
    final left = survives;
    if (left == null) return write();
    if (left == 0) throw PlatformException(code: 'killed');
    survives = left - 1;
    return write();
  }

  @override
  Future<bool> setBool(String key, bool value) =>
      _write(() => super.setBool(key, value));
  @override
  Future<bool> setString(String key, String value) =>
      _write(() => super.setString(key, value));
  @override
  Future<bool> setStringList(String key, List<String> value) =>
      _write(() => super.setStringList(key, value));
  @override
  Future<bool> remove(String key) => _write(() => super.remove(key));
}

/// Says there are none, as the real one does when the file cannot be read.
class _Unreadable extends FakeHomeNetworks {
  @override
  Future<List<String>> read(String serverId) async => const [];
}

void main() {
  late _Dying prefs;
  late SettingsRepository settings;
  late NamespacedSecureStorage storage;
  late FakeHomeNetworks networks;

  setUp(() {
    prefs = _Dying();
    settings = SettingsRepository(prefs);
    storage = NamespacedSecureStorage.install();
    networks = FakeHomeNetworks();
    addTearDown(() => useTls(null, null));
    // Android's CookieManager.
    const channel = MethodChannel(
      'page.codeberg.morganmlgman.bambuddy/edge_cookie',
    );
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          ..setMockMethodCallHandler(channel, (_) async => null);
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
  });

  /// As 1.0.0 stored it.
  Future<void> storedBy100({bool signedIn = true}) async {
    if (signedIn) {
      await prefs.setString(
        'server_profile',
        jsonEncode({'baseUrl': _a, 'authMode': 'none'}),
      );
    }
    await prefs.setString('custom_ca', jsonEncode(_ca.toJson()));
    await prefs.setBool('has_client_cert', true);
    await prefs.setBool('has_edge_access', true);
    storage.namespaces['client_cert'] = {
      'client_cert': jsonEncode(_cert.toJson()),
    };
    storage.namespaces['edge_access'] = {
      'edge_access': jsonEncode(_token('a.example.com').toJson()),
    };
  }

  final whole = (ca: _ca, cert: _cert, edge: _token('a.example.com'));

  Map<String, Object?> onDisk() => {
    for (final key in prefs.getKeys()) key: prefs.get(key),
  };
  Set<String> secrets() => {
    for (final entries in storage.namespaces.values) ...entries.keys,
  };

  /// What says something about a CA, a certificate, a credential or a network.
  List<String> traces() => [
    ...prefs.getKeys().where(
      (k) => k.contains(RegExp('custom_ca|client_cert|edge_access')),
    ),
    ...secrets(),
    ...networks.saved.keys,
  ];

  Future<ProviderContainer> app() async {
    await settings.settleServerIds();
    await finishSignOut(settings, networks: networks);
    final access = await openServerAccess(settings, networks: networks);
    final container = ProviderContainer(
      retry: neverRetry,
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        initialClientCertProvider.overrideWithValue(access.identity.cert),
        initialEdgeAccessProvider.overrideWithValue(access.identity.edge),
        initialLocalTlsProvider.overrideWithValue(access.local),
        initialHomeNetworksProvider.overrideWithValue(access.homeNetworks),
        homeNetworksStoreProvider.overrideWithValue(networks),
        networkSourceProvider.overrideWithValue(FakeNetwork()),
        inertBackgroundMonitorOverride,
      ],
    );
    addTearDown(container.dispose);
    return container;
  }

  ServerProfile to(String url) =>
      ServerProfile(baseUrl: url, authMode: AuthMode.none);

  group('an update from 1.0.0', () {
    test('uses what is there and rewrites none of it', () async {
      await storedBy100();
      final container = await app();
      final before = onDisk();

      expect(container.read(tlsIdentityProvider), whole);
      expect(presentedEdgeAccess(Uri.parse('$_a/x')), whole.edge);
      expect(presentsTlsIdentity(Uri.parse('$_a/x')), isTrue);
      expect(secrets(), {'client_cert', 'edge_access'});
      expect(onDisk(), before);
      expect(networks.reads, 0);
    });

    test('a background isolate that runs first reads the same', () async {
      await storedBy100();
      final before = onDisk();
      final api = await buildBackgroundApiClient(
        prefs,
        networks: networks,
        network: FakeNetwork(),
      );
      addTearDown(api!.selector!.dispose);
      expect(presentedEdgeAccess(), whole.edge);
      expect(onDisk(), before);
    });

    test('what was kept after a sign-out serves the next one, whole', () async {
      await storedBy100(signedIn: false);
      final container = await app();
      expect(container.read(tlsIdentityProvider), whole);

      await container.read(serverProfileProvider.notifier).save(to(_b));

      final id = settings.loadProfile()!.id;
      expect(container.read(tlsIdentityProvider), whole);
      expect(presentsTlsIdentity(Uri.parse(_b)), isTrue);
      expect(secrets(), {'client_cert@$id', 'edge_access@$id'});
      expect(prefs.getKeys().where((k) => k.startsWith('custom_ca')), [
        'custom_ca@$id',
      ]);

      // And after a restart.
      final again = await app();
      expect(again.read(tlsIdentityProvider), whole);
    });

    test('trying the demo leaves it for a real server', () async {
      await storedBy100(signedIn: false);
      final container = await app();
      final servers = container.read(serverProfileProvider.notifier);
      await servers.save(to('http://demo'));
      await servers.clear();
      expect(container.read(tlsIdentityProvider), whole);
      expect((await app()).read(tlsIdentityProvider), whole);
    });
  });

  test('another server gets nothing of the first one\'s, which keeps '
      'all', () async {
    await storedBy100();
    final container = await app();
    final first = settings.loadProfile()!;

    await container.read(serverProfileProvider.notifier).save(to(_b));

    expect(container.read(tlsIdentityProvider), noTlsIdentity);
    expect(presentsTlsIdentity(Uri.parse(_b)), isFalse);
    expect(
      presentedEdgeAccess(Uri.parse('$_a/x')),
      whole.edge,
      reason: 'what is still out to it finishes with its own',
    );
    expect(await loadTlsIdentity(settings, first.defaultSlot), whole);
  });

  test('the same server signed in to again keeps its local address', () async {
    await storedBy100();
    final container = await app();
    final servers = container.read(serverProfileProvider.notifier);
    await servers.setAddresses(
      baseUrl: _a,
      localUrl: 'http://10.0.0.2',
      homeNetworks: ['Home'],
    );
    await servers.save(
      const ServerProfile(baseUrl: _a, authMode: AuthMode.apiKey),
    );
    expect(settings.loadProfile()!.localUrl, 'http://10.0.0.2');
    expect(container.read(homeNetworksProvider), ['Home']);
  });

  group('editing the addresses', () {
    const home = 'https://10.0.0.2';
    late ProviderContainer container;
    late ServerProfileNotifier servers;

    setUp(() async {
      await storedBy100();
      container = await app();
      servers = container.read(serverProfileProvider.notifier);
      await servers.setAddresses(
        baseUrl: _a,
        localUrl: home,
        homeNetworks: ['Home'],
      );
      await container
          .read(addressTlsProvider(settings.loadProfile()!.localSlot).notifier)
          .setAll(_ca, _cert, _token('10.0.0.2'));
    });

    TlsIdentity of(TlsSlot slot) => container.read(tlsSlotsProvider)[slot]!;

    test('another host keeps the certificates, not the credential', () async {
      await servers.setAddresses(
        baseUrl: _b,
        localUrl: 'https://10.0.0.3',
        homeNetworks: ['Home'],
      );
      final profile = settings.loadProfile()!;
      for (final slot in [profile.defaultSlot, profile.localSlot]) {
        expect(of(slot), (ca: _ca, cert: _cert, edge: null));
        expect(await loadTlsIdentity(settings, slot), of(slot));
      }
    });

    test('the same host on another port keeps all of it', () async {
      await servers.setAddresses(
        baseUrl: '$_a:8443',
        localUrl: '$home:8443',
        homeNetworks: ['Home'],
      );
      final profile = settings.loadProfile()!;
      expect(of(profile.defaultSlot), whole);
      expect(of(profile.localSlot).edge, _token('10.0.0.2'));
      expect(presentedEdgeAccess(Uri.parse('$home:8443')), _token('10.0.0.2'));
    });

    test('a notification button in the app leaves what is in force', () async {
      addTearDown(() => providersKeepIdentity = false);
      // As a sign-out under way has it.
      await settings.saveHasEdgeAccess(false, settings.defaultTlsSlot);

      providersKeepIdentity = true;
      await openServerAccess(settings, networks: networks);
      expect(presentedEdgeAccess(Uri.parse(_a)), _token('a.example.com'));

      // Another isolate has only the store to go by.
      providersKeepIdentity = false;
      await openServerAccess(settings, networks: networks);
      expect(presentedEdgeAccess(Uri.parse(_a)), isNull);
    });

    test('a removal the keystore refuses changes nothing', () async {
      storage.refusesDelete = true;

      await expectLater(
        servers.setAddresses(baseUrl: _a),
        throwsA(isA<PlatformException>()),
      );

      final profile = container.read(serverProfileProvider)!;
      expect(profile.localUrl, home);
      expect(settings.loadProfile(), profile);
      expect(container.read(homeNetworksProvider), ['Home']);
      expect(networks.saved[profile.id], ['Home']);
      expect(of(profile.localSlot).cert, _cert);

      storage.refusesDelete = false;
      await servers.setAddresses(baseUrl: _a);
      expect(settings.loadProfile()!.localUrl, isNull);
      expect(networks.saved, isEmpty);
      expect(of(profile.localSlot), noTlsIdentity);
    });
  });

  group('signing out', () {
    Future<ProviderContainer> withBoth() async {
      await storedBy100();
      final container = await app();
      await container
          .read(serverProfileProvider.notifier)
          .setAddresses(
            baseUrl: _a,
            localUrl: 'https://10.0.0.2',
            homeNetworks: ['Home'],
          );
      await container
          .read(addressTlsProvider(settings.loadProfile()!.localSlot).notifier)
          .setAll(_ca, _cert, _token('10.0.0.2'));
      return container;
    }

    test('forgets both addresses, the networks and the draft', () async {
      final container = await withBoth();
      expect(secrets(), hasLength(4));

      await container.read(serverProfileProvider.notifier).clear();

      expect(traces(), isEmpty);
      expect(settings.loadSignOutPending(), isEmpty);
      expect(prefs.getString('server_profile'), isNull);
      expect(container.read(tlsIdentityProvider), noTlsIdentity);
      expect(presentsTlsIdentity(Uri.parse(_a)), isFalse);
      expect(presentedEdgeAccess(Uri.parse('https://10.0.0.2')), isNull);
    });

    test('of a second server leaves the first one\'s', () async {
      await storedBy100();
      final container = await app();
      final first = settings.loadProfile()!;
      final servers = container.read(serverProfileProvider.notifier);
      await servers.save(to(_b));
      await servers.clear();

      expect(container.read(serverProfileProvider)!.id, first.id);
      expect(container.read(tlsIdentityProvider), whole);
      expect(await loadTlsIdentity(settings, first.defaultSlot), whole);

      // A draft imported now is not written over it either.
      await container.read(addingServerProvider.notifier).begin();
      await container
          .read(addressTlsProvider(draftTlsSlot).notifier)
          .setEdge(_token('c.example.com'));
      expect(await loadTlsIdentity(settings, first.defaultSlot), whole);
      await servers.save(to('https://c.example.com'));
      expect(container.read(edgeAccessProvider), _token('c.example.com'));
      expect(secrets().where((k) => k.endsWith('@draft')), isEmpty);
    });

    test('killed anywhere, it is over after the next start', () async {
      // Past the last write a sign-out makes, where nothing is cut short.
      for (var at = 1; at <= 30; at++) {
        prefs = _Dying();
        settings = SettingsRepository(prefs);
        storage = NamespacedSecureStorage.install();
        networks = FakeHomeNetworks();
        final container = await withBoth();
        prefs.survives = at;
        try {
          await container.read(serverProfileProvider.notifier).clear();
        } on PlatformException {
          // The process is gone.
        }
        prefs.survives = null;
        final next = await app();
        expect(traces(), isEmpty, reason: 'died at write $at');
        expect(next.read(serverProfileProvider), isNull, reason: '$at');
        expect(next.read(tlsIdentityProvider), noTlsIdentity);
      }
    });

    test('removes networks it could not read', () async {
      networks = _Unreadable();
      final container = await withBoth();
      await container.read(serverProfileProvider.notifier).clear();
      expect(networks.saved, isEmpty);
    });

    test('of the demo, killed anywhere, leaves the draft', () async {
      for (var at = 0; at <= 15; at++) {
        prefs = _Dying();
        settings = SettingsRepository(prefs);
        storage = NamespacedSecureStorage.install();
        await storedBy100(signedIn: false);
        final container = await app();
        final servers = container.read(serverProfileProvider.notifier);
        await servers.save(to(DemoConfig.baseUrl));
        prefs.survives = at;
        try {
          await servers.clear();
        } on PlatformException {
          // The process is gone.
        }
        prefs.survives = null;
        final next = await app();
        if (next.read(serverProfileProvider) != null) continue;
        expect(next.read(tlsIdentityProvider), whole, reason: 'write $at');
      }
    });

    test('one unfinished does not touch a sign-in made since', () async {
      await storedBy100();
      await app();
      final id = settings.loadProfile()!.id;
      await settings.saveSignOutPending(id, true);
      await settings.saveProfile(settings.loadProfile()!);
      final next = await app();
      expect(next.read(serverProfileProvider)!.id, id);
      expect(next.read(tlsIdentityProvider), whole);
    });
  });
}
