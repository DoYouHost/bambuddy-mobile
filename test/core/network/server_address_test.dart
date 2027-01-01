import 'dart:async';
import 'dart:io';

import 'package:app_gateway/app_gateway.dart';
import 'package:app_server/app_server.dart';
import 'package:app_util/app_util.dart';
import 'package:bambuddy_mobile/core/api/api_exceptions.dart';
import 'package:bambuddy_mobile/core/api/client_cert.dart';
import 'package:bambuddy_mobile/core/api/tls_overrides.dart';
import 'package:bambuddy_mobile/core/models/printer_status.dart';
import 'package:bambuddy_mobile/core/network/server_address.dart';
import 'package:bambuddy_mobile/core/settings/server_profile.dart';
import 'package:bambuddy_mobile/features/dashboard/ws_providers.dart';
import 'package:bambuddy_mobile/providers.dart';
import 'package:dio/dio.dart';
import 'package:flutter/painting.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../helpers.dart';
import '../../helpers/two_addresses.dart';

// A server with a default address and a home one, each a real socket, and a
// network the test moves. Who was asked, and with what, is read at the servers.

CustomCa get _ca => CustomCa.parse('ca.pem', tlsFixture('ca.pem'))!;

ServiceToken _token(String id) =>
    ServiceToken(host: '127.0.0.1', clientId: id, clientSecret: 's');

void main() {
  late HeardServer remote;
  late HeardServer home;
  late FakeNetwork network;
  late FakeHomeNetworks networks;
  late ProviderContainer container;
  late ServerProfile profile;

  setUp(() {
    // The test binding answers every HttpClient with a canned 400.
    final mocked = HttpOverrides.current;
    HttpOverrides.global = null;
    addTearDown(() => HttpOverrides.global = mocked);
    addTearDown(() => useTls(null, null));
    addTearDown(ServerReachability.instance.forget);
    network = FakeNetwork();
    networks = FakeHomeNetworks();
  });

  Future<void> start({
    bool tls = false,
    bool local = true,
    AuthMode mode = AuthMode.apiKey,
    TlsIdentity identity = noTlsIdentity,
    TlsIdentity localIdentity = noTlsIdentity,
    List<Override> extra = const [],
  }) async {
    remote = await HeardServer.start(tls: tls);
    home = await HeardServer.start(tls: tls);
    profile = ServerProfile(
      id: 'srv',
      baseUrl: remote.url,
      localUrl: local ? home.url : null,
      authMode: mode,
    );
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    container = ProviderContainer(
      retry: neverRetry,
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        serverProfileProvider.overrideWith(() => SwitchableProfile(profile)),
        credentialsStoreProvider.overrideWithValue(
          InMemoryCredentialsStore()..apiKey = 'bb_key',
        ),
        networkSourceProvider.overrideWithValue(network),
        homeNetworksStoreProvider.overrideWithValue(networks),
        initialHomeNetworksProvider.overrideWithValue(const ['Home']),
        inertBackgroundMonitorOverride,
        ...extra,
      ],
    );
    addTearDown(container.dispose);
    useServerIdentity(identity, profile: profile, local: localIdentity);
  }

  Dio api() => container.read(apiClientProvider).dio;
  String? inUse() => container.read(serverUrlProvider);

  group('a server with one address', () {
    test('never asks the network, nor for home networks', () async {
      await start(local: false);
      await api().get<void>('/echo');
      network.move(const NotOnWifi());
      await container.read(addressSelectorProvider)!.refresh();
      await api().get<void>('/echo');

      expect(network.reads + network.listens + networks.reads, 0);
      expect(remote.asked, ['GET /echo', 'GET /echo']);
    });

    test('a local address on no network is none', () {
      const profile = ServerProfile(
        baseUrl: 'https://a',
        localUrl: 'http://b',
        authMode: AuthMode.none,
      );
      for (final wifi in [
        <String>[],
        ['', '  '],
      ]) {
        expect(addressesOf(profile, wifi).map((a) => a.url), ['https://a']);
      }
      expect(addressesOf(profile, ['x', '']).last.wifi, ['x']);
    });

    test('a stored local address that is none is left out', () {
      const profile = ServerProfile(
        baseUrl: 'https://a',
        localUrl: 'printers.local',
        authMode: AuthMode.none,
      );
      expect(addressesOf(profile, ['x']), hasLength(1));
      useServerIdentity(noTlsIdentity, profile: profile);
    });
  });

  group('requests', () {
    test('the first waits for the network to be judged, and goes home with '
        'the sign-in', () async {
      network.gate = Completer();
      await start();
      final asked = api().get<void>('/echo');
      await Future<void>.delayed(const Duration(milliseconds: 50));
      expect(remote.asked, isEmpty);

      network.gate!.complete();
      await asked;

      expect(remote.asked, isEmpty);
      expect(home.asked.last, 'GET /echo');
      expect(home.secrets, ['bb_key'], reason: 'the probe carried none');
      expect(inUse(), home.url);
      expect(ServerReachability.instance.reachable.value, isTrue);
    });

    for (final (name, reading) in [
      ('a stranger\'s Wi-Fi', const OnWifi('Cafe')),
      ('mobile data', const NotOnWifi()),
      ('an unknown network', const WifiUnknown(WifiUnknownReason.permission)),
    ]) {
      test('on $name the home address is not even asked', () async {
        network.reading = reading;
        await start();
        await api().get<void>('/echo');
        expect(remote.asked, ['GET /echo']);
        expect(home.asked, isEmpty);
      });
    }

    test('another machine at the home address is not the server', () async {
      await start();
      home.version = null;
      await api().get<void>('/echo');
      expect(remote.asked, ['GET /echo']);
      expect(home.secrets, isEmpty);
    });

    test('nor is an address that redirects', () async {
      await start();
      home.redirect = remote.url;
      await api().get<void>('/echo');
      expect(inUse(), remote.url);
      expect(home.secrets, isEmpty);
    });

    test('a read cut off by leaving is asked again, a write is not', () async {
      await start();
      await api().get<void>('/echo');
      void leave() {
        network.move(const NotOnWifi());
        home.stop().ignore();
      }

      home.onSlow = leave;
      final read = api()
          .get<void>('/slow')
          .then((_) => null, onError: (e) => e);
      // The default server answers /slow never as well; it was asked, which is
      // the point.
      remote.onSlow = () {};
      await until(() => remote.asked.contains('GET /slow'), 'the repeat');
      read.ignore();
    });

    test('a write cut off by leaving is not sent again', () async {
      await start();
      await api().get<void>('/echo');
      home.onSlow = () {
        network.move(const NotOnWifi());
        home.stop().ignore();
      };

      await expectLater(
        api().post<void>('/slow'),
        throwsA(isA<DioException>()),
      );
      await api().get<void>('/echo');

      expect(home.asked.where((a) => a == 'POST /slow'), hasLength(1));
      expect(remote.asked, ['GET /echo']);
    });

    test('a home server that went away leaves the default one in use, and the '
        'banner with it', () async {
      await start();
      await api().get<void>('/echo');
      await home.stop();

      await api().get<void>('/echo');
      await pumpEventQueue();

      expect(remote.asked, ['GET /echo']);
      expect(inUse(), remote.url);
      expect(ServerReachability.instance.reachable.value, isTrue);
    });

    test('a late answer from the address left says nothing about the one in '
        'use', () async {
      network.reading = const NotOnWifi();
      await start();
      // A write, which is not asked again at the other address.
      final late = api().post<void>('/slow');
      remote.onSlow = () {
        network.move(homeWifi);
        Future<void>.delayed(
          const Duration(milliseconds: 200),
          remote.stop,
        ).ignore();
      };
      await late.then((_) {}, onError: (_) {});
      expect(inUse(), home.url);
      expect(ServerReachability.instance.reachable.value, isTrue);
    });

    test('an expired sign-in is renewed at home, where the password '
        'then goes', () async {
      await start(mode: AuthMode.jwt);
      (container.read(credentialsStoreProvider) as InMemoryCredentialsStore)
        ..jwt = 'old'
        ..username = 'u'
        ..password = 'p';
      await container.read(settingsRepositoryProvider).saveProfile(profile);

      await api().get<void>('/renewed');

      expect(home.asked, contains('POST /api/v1/auth/login'));
      expect(home.secrets.last, 'Bearer fresh');
      expect(remote.asked, isEmpty);
    });

    test('the client, its repositories and the version stay', () async {
      await start();
      final client = container.read(apiClientProvider);
      final versions = container.read(serverVersionServiceProvider);
      await client.dio.get<void>('/echo');
      network.move(const NotOnWifi());
      await client.dio.get<void>('/echo');

      expect(container.read(apiClientProvider), same(client));
      expect(container.read(serverVersionServiceProvider), same(versions));
      expect(remote.asked, ['GET /echo']);
    });
  });

  test('the socket moves with its statuses', () async {
    network.reading = const NotOnWifi();
    await start();
    container.listen(printerStatusesProvider, (_, _) {});
    await until(() => remote.hasSocket, 'the first socket');
    remote.push({
      'type': 'printer_status',
      'printer_id': 1,
      'data': {'state': 'RUNNING', 'connected': true},
    });
    Map<int, PrinterStatus> statuses() =>
        container.read(printerStatusesProvider);
    await until(() => statuses().isNotEmpty, 'the status');
    final client = container.read(wsClientProvider);

    network.move(homeWifi);
    await until(() => home.hasSocket, 'the socket at home');
    await until(() => !remote.hasSocket, 'the old one closed');

    expect(statuses().keys, [1]);
    expect(container.read(wsClientProvider), same(client));
    expect(home.socketsOpened, 1);

    // The home server dies with no request under way: the socket alone finds out.
    final before = remote.socketsOpened;
    await home.stop();
    await until(() => remote.socketsOpened > before, 'back at the default');
  });

  group('each address is reached with its own', () {
    Future<void> settled() async {
      container.read(apiClientProvider);
      await container.read(addressSelectorProvider)!.settledUrl();
    }

    test('the CA of the local one is not used for the default', () async {
      await start(tls: true, localIdentity: (ca: _ca, cert: null, edge: null));
      await api().get<void>('/echo');
      expect(inUse(), home.url);

      network.move(const NotOnWifi());
      await expectLater(api().get<void>('/echo'), throwsA(isA<DioException>()));
      expect(remote.asked, isEmpty);
    });

    test('nor the other way round', () async {
      await start(tls: true, identity: (ca: _ca, cert: null, edge: null));
      await settled();
      expect(inUse(), remote.url, reason: 'the home one is not trusted');
      await api().get<void>('/echo');
      expect(remote.asked, ['GET /echo']);
      expect(home.asked, isEmpty);
    });

    test('a gateway credential goes to its address alone', () async {
      await start(
        tls: true,
        identity: (ca: _ca, cert: null, edge: _token('remote')),
        localIdentity: (ca: _ca, cert: null, edge: _token('home')),
      );
      await api().get<void>('/echo');
      network.move(const NotOnWifi());
      await api().get<void>('/echo');

      expect(home.gateway.toSet(), {'home'});
      expect(remote.gateway, ['remote']);
    });

    test('a gateway that refuses at home is named with the home credential, '
        'and asked about with no other', () async {
      final ended = <String>[];
      GatewaySessionSignal.listener = (host, _) => ended.add(host);
      addTearDown(() => GatewaySessionSignal.listener = null);
      await start(
        tls: true,
        identity: (ca: _ca, cert: null, edge: null),
        localIdentity: (ca: _ca, cert: null, edge: _token('home')),
      );
      await api().get<void>('/echo');
      home.refused = true;

      await expectLater(
        api().get<void>('/api/v1/archives/'),
        throwsA(
          isA<DioException>().having(
            (e) => e.error,
            'error',
            isA<EdgeAccessException>().having(
              (e) => e.code,
              'code',
              AppErrorCode.edgeAccessRejected,
            ),
          ),
        ),
      );
      expect(ended, ['127.0.0.1']);
      expect(home.gateway.toSet(), {'home'});
      expect(remote.asked, isEmpty, reason: 'a refusal is no dead address');
    });

    test('a local one without any shows none of the default\'s', () async {
      await start(
        tls: true,
        identity: (ca: _ca, cert: null, edge: _token('remote')),
        localIdentity: (ca: _ca, cert: null, edge: null),
      );
      await api().get<void>('/echo');
      expect(inUse(), home.url);
      expect(home.gateway.toSet(), {null});
    });

    test('on one origin the default address\'s is in force', () {
      const shared = ServerProfile(
        baseUrl: 'https://printers.example.com/a',
        localUrl: 'https://printers.example.com/b',
        authMode: AuthMode.none,
      );
      useServerIdentity(
        (ca: null, cert: null, edge: _token('default')),
        profile: shared,
        local: (ca: null, cert: null, edge: _token('local')),
      );
      expect(
        presentedEdgeAccess(Uri.parse(shared.localUrl!)),
        _token('default'),
      );
    });

    test('anything else is reached as with one address', () async {
      // A label print server behind the user's own CA.
      await start(
        tls: true,
        identity: (ca: _ca, cert: null, edge: null),
        localIdentity: noTlsIdentity,
      );
      final labels = await HeardServer.start(tls: true);
      await Dio().get<void>('${labels.url}/echo');
      expect(labels.asked, ['GET /echo']);
    });

    testWidgets('a picture follows a change made while the app runs', (
      tester,
    ) async {
      await tester.runAsync(() async {
        await start(tls: true, local: false);
        // `Image.network` makes one client for the life of the isolate.
        Future<Object?> load(String path) {
          final done = Completer<Object?>();
          NetworkImage('${remote.url}$path')
              .resolve(ImageConfiguration.empty)
              .addListener(
                ImageStreamListener(
                  (_, _) => done.complete(null),
                  onError: (error, _) => done.complete(error),
                ),
              );
          return done.future;
        }

        expect(await load('/echo?a'), isA<HandshakeException>());
        await container.read(tlsIdentityProvider.notifier).setCa(_ca);
        // JSON, so no picture; but the server was asked.
        expect(await load('/echo?b'), isNot(isA<HandshakeException>()));
        expect(remote.asked, ['GET /echo']);
      });
    });
  });

  group('editing the addresses', () {
    test(
      'a local one added is used at once, and told to the service',
      () async {
        await start(local: false);
        final client = container.read(apiClientProvider);
        await api().get<void>('/echo');

        await container
            .read(serverProfileProvider.notifier)
            .setAddresses(
              baseUrl: remote.url,
              localUrl: home.url,
              homeNetworks: ['Home'],
            );
        await api().get<void>('/echo');

        expect(home.asked.last, 'GET /echo');
        expect(container.read(apiClientProvider), same(client));
        expect(networks.saved, {
          'srv': ['Home'],
        });
        final stored = container
            .read(settingsRepositoryProvider)
            .loadProfile()!;
        expect((stored.id, stored.localUrl), ('srv', home.url));
      },
    );

    test('one taken away goes with its networks and secrets', () async {
      networks.saved = {
        'srv': ['Home'],
        'other': ['Work'],
      };
      await start();
      final slot = profile.localSlot;
      await container
          .read(addressTlsProvider(slot).notifier)
          .setEdge(_token('home'));
      final settings = container.read(settingsRepositoryProvider);
      expect(settings.loadHasEdgeAccess(slot), isTrue);

      await container
          .read(serverProfileProvider.notifier)
          .setAddresses(baseUrl: remote.url);
      await api().get<void>('/echo');

      expect(remote.asked, ['GET /echo']);
      expect(networks.saved.keys, ['other']);
      expect(settings.loadHasEdgeAccess(slot), isFalse);
      expect(
        (await const FlutterSecureStorage(
          aOptions: AndroidOptions(storageNamespace: 'edge_access'),
        ).readAll()).keys.where((k) => k.contains('local')),
        isEmpty,
      );
    });

    test('the default one moves the server, which stays itself', () async {
      await start(local: false);
      final elsewhere = await HeardServer.start();
      await container
          .read(serverProfileProvider.notifier)
          .setAddresses(baseUrl: elsewhere.url);
      await api().get<void>('/echo');
      expect(elsewhere.asked, ['GET /echo']);
      expect(container.read(serverProfileProvider)!.id, 'srv');
    });
  });

  test('the slot in use follows the address', () async {
    await start();
    expect(container.read(tlsSlotInUseProvider), profile.defaultSlot);
    await container.read(addressSelectorProvider)!.settledUrl();
    await pumpEventQueue();
    expect(container.read(tlsSlotInUseProvider), profile.localSlot);
  });

  test('a stored certificate of one address is not read for the other', () {
    const cert = ClientCert(name: 'a', data: 'AAAA', password: '');
    useServerIdentity(
      (ca: null, cert: cert, edge: null),
      profile: const ServerProfile(
        baseUrl: 'https://a',
        localUrl: 'https://b',
        authMode: AuthMode.none,
      ),
    );
    expect(presentsTlsIdentity(Uri.parse('https://a/x')), isTrue);
    expect(presentsTlsIdentity(Uri.parse('https://b/x')), isFalse);
    expect(presentsTlsIdentity(Uri.parse('https://c/x')), isTrue);
  });
}
