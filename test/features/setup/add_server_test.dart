import 'dart:async';
import 'dart:io';

import 'package:app_gateway/app_gateway.dart';
import 'package:app_util/app_util.dart';
import 'package:bambuddy_mobile/core/api/api_exceptions.dart';
import 'package:bambuddy_mobile/core/api/edge_access.dart';
import 'package:bambuddy_mobile/core/api/server_identity_store.dart';
import 'package:bambuddy_mobile/core/api/tls_overrides.dart';
import 'package:bambuddy_mobile/core/auth/auth_service.dart';
import 'package:bambuddy_mobile/core/auth/credentials_store.dart';
import 'package:bambuddy_mobile/core/app_context.dart';
import 'package:bambuddy_mobile/core/auth/oidc.dart';
import 'package:bambuddy_mobile/core/models/current_user.dart';
import 'package:bambuddy_mobile/core/settings/server_keys.dart';
import 'package:bambuddy_mobile/core/settings/server_profile.dart';
import 'package:bambuddy_mobile/core/settings/settings_repository.dart';
import 'package:bambuddy_mobile/features/setup/providers.dart';
import 'package:bambuddy_mobile/providers.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../helpers.dart';
import '../../helpers/two_addresses.dart';

// A further server is added next to one that is in use. Both are real sockets on
// one host, so a credential or certificate that strays is read at the server.

CustomCa get _ca => CustomCa.parse('ca.pem', tlsFixture('ca.pem'))!;

ServiceToken _token(String id) =>
    ServiceToken(host: '127.0.0.1', clientId: id, clientSecret: 's');

/// Every address leads to [_url], which wants a sign-in.
class _LeadsTo extends AuthService {
  _LeadsTo(this._url, CredentialsVault vault)
    : super(bareDio: Dio(), credentials: vault);

  final String _url;

  @override
  Future<AuthProbeResult> probeAuthStatus(String baseUrl) async =>
      (authEnabled: true, requiresSetup: false, baseUrl: _url, flavor: null);

  @override
  Future<List<OidcProvider>> oidcProviders(String baseUrl) async => const [];
}

/// Lets the key in and stores it, once told to.
class _SlowAuth extends AuthService {
  _SlowAuth(this._vault) : super(bareDio: Dio(), credentials: _vault);

  final CredentialsVault _vault;
  final gate = Completer<void>();

  @override
  Future<void> verifyAndStoreApiKey({
    required String serverId,
    required String baseUrl,
    required String apiKey,
  }) async {
    await gate.future;
    await _vault.forServer(serverId).writeApiKey(apiKey);
  }

  @override
  Future<AuthProbeResult> probeAuthStatus(String baseUrl) async =>
      (authEnabled: true, requiresSetup: false, baseUrl: baseUrl, flavor: null);

  @override
  Future<Never> oidcProviders(String baseUrl) =>
      throw const ApiException(AppErrorCode.malformedResponse);
}

class _Unsaved extends SettingsRepository {
  _Unsaved(super.prefs);

  bool refuses = false;

  @override
  Future<ServerProfile> saveProfile(ServerProfile given) => refuses
      ? Future.error(StateError('not written'))
      : super.saveProfile(given);
}

/// Notes which sign-ins the next start would still clean up after at each write.
class _MarkedEdges extends EdgeAccessStore {
  _MarkedEdges(this._pending);

  final Set<String> Function() _pending;
  final writes = <(String, Set<String>)>[];

  @override
  Future<void> write(
    GatewayCredential? access, [
    String name = EdgeAccessStore.key,
  ]) {
    if (access != null) writes.add((name, _pending()));
    return super.write(access, name);
  }
}

void main() {
  late SharedPreferences prefs;
  late SettingsRepository settings;
  late ProviderContainer container;
  late HeardServer inUse;
  late HeardServer other;
  const storage = FlutterSecureStorage();

  final own = (ca: _ca, cert: null, edge: _token('own'));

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
    inUse = await HeardServer.start(tls: true);
    other = await HeardServer.start(tls: true);
  });

  Future<void> start({List<Override> extra = const [], String? on}) async {
    await settings.saveProfile(
      ServerProfile(baseUrl: on ?? inUse.url, authMode: AuthMode.none),
    );
    container = ProviderContainer(
      retry: neverRetry,
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        homeNetworksStoreProvider.overrideWithValue(FakeHomeNetworks()),
        networkSourceProvider.overrideWithValue(FakeNetwork()),
        inertBackgroundMonitorOverride,
        ...extra,
      ],
    );
    addTearDown(container.dispose);
    await container
        .read(tlsIdentityProvider.notifier)
        .setAll(own.ca, own.cert, own.edge);
  }

  Future<void> ask(Dio dio) => dio.get<void>('/echo');
  Dio api() => container.read(apiClientProvider).dio;
  SetupController open() {
    container.listen(setupControllerProvider, (_, _) {});
    return container.read(setupControllerProvider.notifier);
  }

  SetupState shown() => container.read(setupControllerProvider);
  TlsIdentityNotifier draft() => container.read(
    addressTlsProvider(container.read(setupTlsSlotProvider)).notifier,
  );

  Future<Map<String, String>> secrets() async =>
      Map.of(await storage.readAll());

  test('is asked with what the person gave it, and never with the selected '
      'server\'s', () async {
    await start();
    await container.read(addingServerProvider.notifier).begin();
    expect(container.read(setupTlsSlotProvider), draftTlsSlot);
    final setup = open();

    // Signed by the CA that only the other server was given.
    await setup.probe(other.url);
    expect(shown().error, isA<AppApiException>());
    expect(other.asked, isEmpty);

    await draft().setCa(_ca);
    await draft().setEdge(_token('draft'));
    await setup.probe(other.url);
    // The version route answers, `/auth/status` is a 404 and so a server without
    // sign-in.
    expect(shown().error, isNull);

    expect(other.gateway.toSet(), {'draft'});
    expect(inUse.asked, isEmpty);
    final servers = container.read(serversProvider);
    expect([for (final s in servers) s.baseUrl], [other.url, inUse.url]);
    expect(container.read(tlsIdentityProvider).edge, _token('draft'));
    expect(container.read(addingServerProvider), isFalse);

    await ask(api());
    expect(other.gateway.toSet(), {'draft'});
    expect(
      await loadTlsIdentity(settings, servers.last.defaultSlot),
      own,
      reason: 'the first one keeps its own',
    );
    expect((await secrets()).keys.where((k) => k.contains('draft')), isEmpty);
  });

  test('the selected server works on meanwhile with its own, and hears nothing '
      'of the other', () async {
    await start();
    await ask(api());
    final client = container.read(apiClientProvider);
    await container.read(addingServerProvider.notifier).begin();
    await draft().setEdge(_token('draft'));
    final url = other.url;
    await other.stop();
    await open().probe(url);
    expect(shown().error, isA<AppApiException>());

    expect(ServerReachability.instance.reachable.value, isTrue);
    await ask(api());
    expect(container.read(apiClientProvider), same(client));
    expect(inUse.gateway.toSet(), {'own'});
    expect(container.read(tlsIdentityProvider), own);
  });

  test('given up, it leaves nothing and the selected one as it was', () async {
    await start();
    final before = await secrets();
    final servers = container.read(serversProvider);
    await container.read(addingServerProvider.notifier).begin();
    await draft().setAll(_ca, null, _token('draft'));
    expect(await secrets(), isNot(before));

    await container.read(addingServerProvider.notifier).cancel();

    expect(await secrets(), before);
    expect(prefs.getKeys().where((k) => k.contains('draft')), isEmpty);
    expect(container.read(serversProvider), servers);
    expect(container.read(tlsIdentityProvider), own);
    expect(presentedEdgeAccess(Uri.parse(other.url)), own.edge);
    await ask(api());
    expect(inUse.gateway, ['own']);
  });

  test('leaving the setup gives it up as well', () async {
    await start();
    final before = await secrets();
    await container.read(addingServerProvider.notifier).begin();
    final screen = container.listen(setupControllerProvider, (_, _) {});
    await draft().setEdge(_token('draft'));
    screen.close();
    await pumpEventQueue(times: 50);
    expect(container.read(addingServerProvider), isFalse);
    expect(await secrets(), before);
  });

  test('opened again while the last one is given up, it keeps what it is '
      'given', () async {
    await start();
    final adding = container.read(addingServerProvider.notifier);
    await adding.begin();
    await draft().setEdge(_token('first'));
    final leaving = adding.cancel();
    await adding.begin();
    await draft().setEdge(_token('draft'));
    await leaving;
    await pumpEventQueue(times: 50);

    expect(container.read(addingServerProvider), isTrue);
    expect(container.read(setupTlsSlotProvider), draftTlsSlot);
    expect(
      (await secrets()).values.where((v) => v.contains('"draft"')),
      hasLength(1),
    );
    expect(container.read(tlsIdentityProvider), own);
  });

  test('so too next to the demo alone', () async {
    await start(on: DemoConfig.baseUrl);
    final adding = container.read(addingServerProvider.notifier);
    await adding.begin();
    await draft().setEdge(_token('first'));
    // What the drop has to wait for.
    final profiles = container.read(serverProfileProvider.notifier);
    for (var i = 0; i < 20; i++) {
      unawaited(profiles.rename(settings.loadProfile()!.id, 'Demo $i'));
    }
    unawaited(adding.cancel());
    await adding.begin();
    await draft().setEdge(_token('draft'));
    await pumpEventQueue(times: 50);
    expect(
      (await secrets()).values.where((v) => v.contains('"draft"')),
      hasLength(1),
    );
  });

  test('one that could not be saved is taken away at the next start', () async {
    final failing = _Unsaved(prefs);
    late _SlowAuth auth;
    await start(
      extra: [
        settingsRepositoryProvider.overrideWithValue(failing),
        authServiceProvider.overrideWith(
          (ref) => auth = _SlowAuth(ref.watch(credentialsStoreProvider)),
        ),
      ],
    );
    final before = await secrets();
    await container.read(addingServerProvider.notifier).begin();
    await draft().setEdge(_token('draft'));
    final setup = open();
    await setup.probe(other.url);
    failing.refuses = true;
    auth.gate.complete();
    await expectLater(setup.connectWithApiKey('bb_key'), throwsStateError);
    expect(container.read(serversProvider), hasLength(1));
    expect(await secrets(), isNot(before));

    await finishSignOut(settings, networks: FakeHomeNetworks());
    expect(await secrets(), before);
    expect(settings.loadSignInPending(), isEmpty);
  });

  test('selecting a saved server meanwhile gives it up', () async {
    await start();
    final profiles = container.read(serverProfileProvider.notifier);
    await profiles.save(
      ServerProfile(baseUrl: other.url, authMode: AuthMode.none),
    );
    final before = await secrets();
    await container.read(addingServerProvider.notifier).begin();
    await draft().setEdge(_token('draft'));
    expect(await secrets(), isNot(before));

    await profiles.select(serverTag(inUse.url));

    expect(container.read(addingServerProvider), isFalse);
    expect(await secrets(), before);
  });

  test('a server without a sign-in is marked before it is given '
      'anything', () async {
    final edges = _MarkedEdges(() => settings.loadSignInPending());
    await start(extra: [edgeAccessStoreProvider.overrideWithValue(edges)]);
    await container.read(addingServerProvider.notifier).begin();
    await draft().setAll(_ca, null, _token('draft'));
    await open().probe(other.url);

    final id = serverTag(other.url);
    final given = edges.writes.where((w) => w.$1.contains(id)).toList();
    expect(given, isNotEmpty);
    expect(given.every((w) => w.$2.contains(id)), isTrue);
    expect(settings.loadSignInPending(), isEmpty);
  });

  // The expired session opens the setup on the selected server; the person may
  // type another address there.
  test(
    'another address typed over the saved one is a further server',
    () async {
      await start();
      expect(
        container.read(setupTlsSlotProvider),
        settings.loadProfile()!.defaultSlot,
      );
      await open().probe(other.url);
      expect(container.read(setupTlsSlotProvider), draftTlsSlot);
      expect(other.asked, isEmpty, reason: 'its CA is not known');
      expect(container.read(tlsIdentityProvider), own);
    },
  );

  test('a saved address is recognised before it is asked anything, whatever '
      'was given for it', () async {
    await start();
    for (final typed in [inUse.url, '${inUse.url}/', '${inUse.url}/api/v1']) {
      await container.read(addingServerProvider.notifier).begin();
      await draft().setAll(_ca, null, _token('stray'));
      final screen = container.listen(setupControllerProvider, (_, _) {});
      await container.read(setupControllerProvider.notifier).probe(typed);
      expect(shown().savedServer, serverTag(inUse.url), reason: typed);
      expect(shown().error, isNull);
      expect(shown().needsAuth, isFalse);
      screen.close();
      await pumpEventQueue(times: 50);
    }
    expect(inUse.asked, isEmpty);
    expect(container.read(serversProvider), hasLength(1));
    expect(container.read(tlsIdentityProvider), own);
    expect((await secrets()).values.where((v) => v.contains('stray')), isEmpty);
  });

  Future<HeardServer> aliasOf(HeardServer server) async =>
      await HeardServer.start()
        ..redirect = server.url;

  test('so is the local address, and one a redirect leads to', () async {
    final plain = await HeardServer.start();
    await settings.saveProfile(
      ServerProfile(
        baseUrl: plain.url,
        localUrl: 'http://10.0.0.5:8000',
        authMode: AuthMode.none,
      ),
    );
    await start();
    await container.read(addingServerProvider.notifier).begin();
    final setup = open();
    await setup.probe('10.0.0.5:8000');
    expect(shown().savedServer, serverTag(plain.url));

    final alias = await aliasOf(plain);
    await setup.probe(alias.url);
    expect(alias.asked, isNotEmpty);
    expect(shown().savedServer, serverTag(plain.url));
    expect(container.read(serversProvider), hasLength(2));
    expect(container.read(serverProfileProvider)!.baseUrl, inUse.url);
  });

  test('signing in again to the selected server is no adding, by an alias '
      'neither', () async {
    final plain = await HeardServer.start();
    await start();
    final servers = container.read(serverProfileProvider.notifier);
    await servers.save(
      ServerProfile(baseUrl: plain.url, authMode: AuthMode.none),
    );
    final setup = open();
    await setup.probe((await aliasOf(plain)).url);
    expect(shown().savedServer, isNull);
    expect(shown().error, isNull);
    expect(container.read(serverProfileProvider)!.baseUrl, plain.url);
    expect(container.read(serversProvider), hasLength(2));
  });

  test('and that sign-in goes on with its own certificates', () async {
    await start(
      extra: [
        authServiceProvider.overrideWith(
          (ref) => _LeadsTo(inUse.url, ref.watch(credentialsStoreProvider)),
        ),
      ],
    );
    await open().probe('http://alias.example.com');
    expect(shown().needsAuth, isTrue);
    expect(container.read(addingServerProvider), isFalse);
    expect(
      container.read(setupTlsSlotProvider),
      settings.loadProfile()!.defaultSlot,
    );
  });

  test('a second server behind the same door is given the key to it', () async {
    await start();
    await container.read(addingServerProvider.notifier).begin();
    await open().probe('${inUse.url}/second');
    // Nothing answers under that path here; what it was asked with is the point.
    expect(inUse.gateway.toSet(), {'own'});
    await container
        .read(serverProfileProvider.notifier)
        .save(
          ServerProfile(
            baseUrl: '${inUse.url}/second',
            authMode: AuthMode.none,
          ),
        );
    expect(container.read(tlsIdentityProvider), own);
    expect(container.read(serversProvider), hasLength(2));
  });

  group('a sign-in still out when the person leaves', () {
    late _SlowAuth auth;

    Future<(Future<void>, ProviderSubscription<SetupState>)> signIn() async {
      await start(
        extra: [
          authServiceProvider.overrideWith(
            (ref) => auth = _SlowAuth(ref.watch(credentialsStoreProvider)),
          ),
        ],
      );
      await container.read(addingServerProvider.notifier).begin();
      final screen = container.listen(setupControllerProvider, (_, _) {});
      final setup = container.read(setupControllerProvider.notifier);
      await setup.probe(other.url);
      final signingIn = setup.connectWithApiKey('bb_key');
      await pumpEventQueue(times: 50);
      expect(settings.loadSignInPending(), {serverTag(other.url)});
      return (signingIn, screen);
    }

    Future<void> expectNothing() async {
      expect(container.read(serversProvider), hasLength(1));
      expect(container.read(serverProfileProvider)!.baseUrl, inUse.url);
      expect((await secrets()).values, isNot(contains('bb_key')));
      expect(settings.loadSignInPending(), isEmpty);
    }

    test('the screen', () async {
      final (signingIn, screen) = await signIn();
      screen.close();
      await pumpEventQueue(times: 50);
      auth.gate.complete();
      await signingIn;
      await expectNothing();
    });

    test('by the button', () async {
      final (signingIn, _) = await signIn();
      await container.read(addingServerProvider.notifier).cancel();
      auth.gate.complete();
      await signingIn;
      await expectNothing();
    });

    test('is saved for one who stayed', () async {
      final (signingIn, _) = await signIn();
      auth.gate.complete();
      await signingIn;
      expect(container.read(serverProfileProvider)!.baseUrl, other.url);
      expect((await secrets()).values, contains('bb_key'));
      expect(settings.loadSignInPending(), isEmpty);
    });
  });

  test('who signed in there is not taken for the user here until the server '
      'changes', () async {
    await start();
    final seen = <(String?, String?)>[];
    container.listen(
      currentUserProvider,
      (_, now) => seen.add((
        container.read(serverProfileProvider)?.baseUrl,
        now.value?.username,
      )),
    );
    const bob = CurrentUser(id: 2, username: 'bob', isAdmin: true);
    await container
        .read(serverProfileProvider.notifier)
        .save(
          ServerProfile(baseUrl: other.url, authMode: AuthMode.jwt),
          user: bob,
        );
    expect((await container.read(currentUserProvider.future))?.username, 'bob');
    await container
        .read(serverProfileProvider.notifier)
        .select(serverTag(inUse.url));
    expect(container.read(currentUserProvider).value, isNull);
    expect(await container.read(currentUserProvider.future), isNull);
  });
}
