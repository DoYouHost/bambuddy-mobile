import 'dart:async';
import 'dart:io';

import 'package:app_gateway/app_gateway.dart';
import 'package:app_util/app_util.dart';
import 'package:bambuddy_mobile/core/api/capabilities/server_flavor.dart';
import 'package:bambuddy_mobile/core/api/tls_overrides.dart';
import 'package:bambuddy_mobile/core/network/server_address.dart';
import 'package:bambuddy_mobile/core/notifications/background_monitor.dart';
import 'package:bambuddy_mobile/core/notifications/background_sync.dart';
import 'package:bambuddy_mobile/core/notifications/server_alerts.dart';
import 'package:bambuddy_mobile/core/settings/server_profile.dart';
import 'package:bambuddy_mobile/core/settings/settings_repository.dart';
import 'package:bambuddy_mobile/providers.dart';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../helpers/two_addresses.dart';

// Two saved servers and what happens between them, read at real sockets.

CustomCa get _ca => CustomCa.parse('ca.pem', tlsFixture('ca.pem'))!;

ServiceToken _token(String id) =>
    ServiceToken(host: '127.0.0.1', clientId: id, clientSecret: 's');

void main() {
  late SharedPreferences prefs;
  late SettingsRepository settings;
  late ProviderContainer container;
  late HeardServer a;
  late HeardServer b;
  late FakeHomeNetworks networks;
  late FakeNetwork network;
  late List<String> cookies;
  late _Monitor monitor;
  const storage = FlutterSecureStorage();

  late String idA;
  late String idB;

  ServerProfileNotifier servers() =>
      container.read(serverProfileProvider.notifier);
  Dio api() => container.read(apiClientProvider).dio;
  List<String> ids() => [for (final s in container.read(serversProvider)) s.id];

  /// Signed in to A and then to B, which is left selected.
  setUp(() async {
    final mocked = HttpOverrides.current;
    HttpOverrides.global = null;
    addTearDown(() => HttpOverrides.global = mocked);
    addTearDown(() => useTls(null, null));
    addTearDown(ServerReachability.instance.forget);
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
    settings = SettingsRepository(prefs);
    networks = FakeHomeNetworks();
    network = FakeNetwork();
    cookies = [];
    const channel = MethodChannel(
      'page.codeberg.morganmlgman.bambuddy/edge_cookie',
    );
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          ..setMockMethodCallHandler(channel, (call) async {
            cookies.add(call.method);
            return null;
          });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
    a = await HeardServer.start(tls: true);
    b = await HeardServer.start(tls: true);
    container = ProviderContainer(
      retry: neverRetry,
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        homeNetworksStoreProvider.overrideWithValue(networks),
        networkSourceProvider.overrideWithValue(network),
        backgroundMonitorProvider.overrideWithValue(monitor = _Monitor()),
      ],
    );
    addTearDown(container.dispose);
    for (final (server, name) in [(a, 'a'), (b, 'b')]) {
      final id = settings.serverIdFor(server.url);
      final own = container.read(credentialsStoreProvider).forServer(id);
      await own.writeJwt('jwt-$name');
      await own.writeRememberedLogin(name, 'secret-$name');
      await servers().save(
        ServerProfile(baseUrl: server.url, authMode: AuthMode.jwt),
      );
      await container
          .read(tlsIdentityProvider.notifier)
          .setAll(_ca, null, _token(name));
    }
    idA = serverTag(a.url);
    idB = serverTag(b.url);
    a.asked.clear();
    b.asked.clear();
  });

  test('selecting one brings its own sign-in, certificates and networks, and '
      'changes no secret', () async {
    await servers().select(idA);
    await servers().setAddresses(
      baseUrl: a.url,
      localUrl: 'https://10.0.0.2',
      homeNetworks: ['Cellar'],
    );
    final before = Map.of(await storage.readAll());
    expect(await servers().select(idB), isTrue);
    expect(container.read(homeNetworksProvider), isEmpty);
    await api().get<void>('/echo');
    expect((b.secrets.last, b.gateway.last), ('Bearer jwt-b', 'b'));

    expect(await servers().select(idA), isTrue);
    expect(ids(), [idA, idB]);
    expect(settings.loadProfile()!.id, idA);
    expect(container.read(homeNetworksProvider), ['Cellar']);
    await api().get<void>('/echo');
    expect((a.secrets.last, a.gateway.last), ('Bearer jwt-a', 'a'));
    expect(b.asked, ['GET /echo']);
    expect(await storage.readAll(), before);

    expect(await servers().select('nobody'), isFalse);
    expect(container.read(serverProfileProvider)!.id, idA);
  });

  test('several tapped at once end at the last', () async {
    await Future.wait([
      servers().select(idA),
      servers().select(idB),
      servers().select(idA),
    ]);
    expect(container.read(serverProfileProvider)!.id, idA);
    expect(ids(), [idA, idB]);
  });

  test('a write on its way to the server left arrives there with its own, '
      'and one made through its client later too', () async {
    final old = api();
    final asked = Completer<void>();
    b.onSlow = asked.complete;
    final late = old.post<void>('/slow');
    await asked.future;

    await servers().select(idA);
    await old.post<void>('/echo');

    expect(b.asked, ['POST /slow', 'POST /echo']);
    expect(b.secrets.toSet(), {'Bearer jwt-b'});
    expect(b.gateway.toSet(), {'b'});
    expect(a.asked, isEmpty);

    // Its end says nothing about the server in use.
    await api().get<void>('/echo');
    final ended = expectLater(late, throwsA(isA<DioException>()));
    await b.stop();
    await ended;
    expect(ServerReachability.instance.reachable.value, isTrue);
  });

  test('a renewal answered after the switch is the old server\'s', () async {
    final auth = container.read(authServiceProvider);
    final renewed = auth.silentReLogin(b.url, serverId: idB);
    await servers().select(idA);
    expect(await renewed, 'fresh');
    final vault = container.read(credentialsStoreProvider);
    expect(await vault.forServer(idB).readJwt(), 'fresh');
    expect(await vault.forServer(idA).readJwt(), 'jwt-a');
    expect(a.asked, isEmpty);
  });

  test('a flavor heard late is kept for its own server', () async {
    await servers().select(idA);
    await servers().observeFlavor(ServerFlavor.printbuddy, serverId: idB);
    expect(container.read(serverProfileProvider)!.flavor, isNull);
    expect(
      container.read(serversProvider).last.flavor,
      ServerFlavor.printbuddy,
    );
  });

  test('a server that is not selected is named and moved without the app '
      'noticing', () async {
    final client = container.read(apiClientProvider);
    await servers().rename(idA, '  Garage ');
    await servers().setAddresses(
      serverId: idA,
      baseUrl: a.url,
      localUrl: 'https://10.0.0.2',
      homeNetworks: ['Home'],
    );

    final saved = container.read(serversProvider).last;
    expect((saved.id, saved.label), (idA, 'Garage'));
    expect(saved.localUrl, 'https://10.0.0.2');
    expect(networks.saved[idA], ['Home']);
    expect(container.read(homeNetworksProvider), isEmpty);
    expect(container.read(apiClientProvider), same(client));

    await servers().rename(idA, ' ');
    expect(container.read(serversProvider).last.label, isNull);
    await servers().rename(idB, 'Attic');
    expect(container.read(serverProfileProvider)!.label, 'Attic');
    expect(container.read(apiClientProvider), same(client));
  });

  test('the local address follows the server', () async {
    await servers().setAddresses(
      serverId: idA,
      baseUrl: a.url,
      localUrl: a.url.replaceFirst('127.0.0.1', 'localhost'),
      homeNetworks: ['Home'],
    );
    expect(container.read(serverUrlProvider), b.url);
    await servers().select(idA);
    final selector = container.read(addressSelectorProvider)!;
    await selector.settledUrl();
    expect(network.reads, greaterThan(0));
    expect(
      selector.lastReading,
      homeWifi,
      reason: 'the networks of A were known as it was selected',
    );
  });

  group('removing', () {
    test('another one leaves the app where it is', () async {
      final client = container.read(apiClientProvider);
      await servers().remove(idA);

      expect(ids(), [idB]);
      expect(container.read(apiClientProvider), same(client));
      expect((await storage.readAll()).keys, everyElement(contains(idB)));
      expect(presentedEdgeAccess(Uri.parse(b.url)), _token('b'));
      expect(settings.loadSignedOutIds(), {idA});
      await api().get<void>('/echo');
      expect(b.secrets.last, 'Bearer jwt-b');
    });

    test('the service lets it go while its secrets are still there, and its '
        'alerts are taken down', () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      addTearDown(() => debugDefaultTargetPlatformOverride = null);
      AndroidFlutterLocalNotificationsPlugin.registerWith();
      const plugin = MethodChannel('dexterous.com/flutter/local_notifications');
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      final log = <String>[];
      messenger.setMockMethodCallHandler(plugin, (call) async {
        if (call.method == 'getActiveNotifications') {
          return [
            for (final slot in [0, 1]) {'id': alertIdIn(slot, 1000001)},
            {'id': 1},
          ];
        }
        log.add('${call.method} ${(call.arguments as Map)['id']}');
        return null;
      });
      addTearDown(() => messenger.setMockMethodCallHandler(plugin, null));
      monitor.onServers = () async {
        await Future<void>.delayed(const Duration(milliseconds: 20));
        final secrets = await storage.readAll();
        log.add(
          'told: saved ${settings.loadServer(idA) != null}, '
          'secrets ${secrets.keys.any((key) => key.contains(idA))}',
        );
      };

      await servers().remove(idA);

      expect(log, ['told: saved false, secrets true', 'cancel 1000001']);
      expect(
        (await storage.readAll()).keys.any((key) => key.contains(idA)),
        isFalse,
      );
    });

    test('the selected one goes to the next, the last one to the '
        'setup', () async {
      await servers().remove(idB);
      expect(container.read(serverProfileProvider)!.id, idA);
      await api().get<void>('/echo');
      expect((a.secrets.last, a.gateway.last), ('Bearer jwt-a', 'a'));
      expect((await storage.readAll()).keys, everyElement(contains(idA)));

      await servers().clear();
      expect(container.read(serverProfileProvider), isNull);
      expect(ids(), isEmpty);
      expect(await storage.readAll(), isEmpty);
      expect(presentsTlsIdentity(Uri.parse(a.url)), isFalse);
    });

    test('twice, or one that is not there, is nothing', () async {
      await Future.wait([servers().remove(idA), servers().remove(idA)]);
      await servers().remove('nobody');
      expect(ids(), [idB]);
      expect(settings.loadSignedOutIds(), {idA});
    });

    test('a renewal answered afterwards is not stored', () async {
      final renewed = container
          .read(authServiceProvider)
          .silentReLogin(a.url, serverId: idA);
      await servers().remove(idA);
      await renewed;
      expect((await storage.readAll()).keys, everyElement(contains(idB)));
    });

    test('keeps the sign-in window\'s cookies while they are of a server that '
        'stays', () async {
      await servers().setAddresses(
        serverId: idA,
        baseUrl: 'https://a.example.com',
      );
      await settings.saveSignInCookieHost('127.0.0.1');
      await servers().remove(idA);
      expect(cookies, isEmpty);

      await servers().remove(idB);
      expect(cookies, ['clear']);
      expect(settings.loadSignInCookieHost(), isNull);
    });
  });
}

class _Monitor implements BackgroundMonitor {
  Future<void> Function()? onServers;

  @override
  Future<bool> start() async => false;
  @override
  Future<bool> stop() async => false;
  @override
  Future<bool> isRunning() async => false;
  @override
  Future<void> sync(BackgroundSync what) async {
    if (what == BackgroundSync.servers) await onServers?.call();
  }
}
