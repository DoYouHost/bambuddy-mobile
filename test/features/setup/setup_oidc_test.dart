import 'package:app_gateway/app_gateway.dart';
import 'package:bambuddy_mobile/core/api/api_exceptions.dart';
import 'package:bambuddy_mobile/core/auth/auth_service.dart';
import 'package:bambuddy_mobile/core/auth/oidc.dart';
import 'package:bambuddy_mobile/core/auth/two_factor.dart';
import 'package:bambuddy_mobile/core/settings/server_profile.dart';
import 'package:bambuddy_mobile/features/setup/providers.dart';
import 'package:bambuddy_mobile/providers.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http_mock_adapter/http_mock_adapter.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../helpers.dart';

const _server = 'https://bambuddy.example.com';
const _api = '$_server/api/v1';

class _Jar implements GatewayCookieJar {
  int cleared = 0;

  @override
  Future<String?> header(Uri url) async => null;
  @override
  Future<void> flush() async {}
  @override
  Future<void> clear() async => cleared++;
}

/// Answers as far as the second factor; everything after it is a fault that is
/// not the server's.
class _BrokenAuth implements AuthService {
  static const twoFactorUser = 'has-2fa';

  @override
  Future<AuthProbeResult> probeAuthStatus(String baseUrl) async {
    if (baseUrl != _server) throw StateError('broken');
    return (
      authEnabled: true,
      requiresSetup: false,
      baseUrl: baseUrl,
      flavor: null,
    );
  }

  @override
  Future<List<OidcProvider>> oidcProviders(String baseUrl) async => const [];

  @override
  Future<LoginResult> login({
    required String serverId,
    required String baseUrl,
    required String username,
    required String password,
    bool remember = false,
  }) async => username == twoFactorUser
      ? const LoginNeedsTwoFactor(
          TwoFactorChallenge(
            preAuthToken: 't',
            methods: [TwoFactorMethod.totp, TwoFactorMethod.email],
          ),
        )
      : throw StateError('broken');

  @override
  dynamic noSuchMethod(Invocation invocation) => throw StateError('broken');
}

String _authUrl(String returnsTo) => Uri.https('id.example.com', '/authorize', {
  'redirect_uri': '$returnsTo/api/v1/auth/oidc/callback',
}).toString();

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late DioAdapter adapter;
  late ProviderContainer container;
  late InMemoryCredentialsStore credentials;
  late _Jar jar;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final dio = Dio();
    adapter = mockServer(dio);
    credentials = InMemoryCredentialsStore();
    jar = _Jar();
    container = ProviderContainer(
      retry: neverRetry,
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        credentialsStoreProvider.overrideWithValue(credentials),
        bareDioProvider.overrideWithValue(dio),
        edgeCookieJarProvider.overrideWithValue(jar),
      ],
    );
    container.listen(setupControllerProvider, (_, _) {});
    addTearDown(container.dispose);
    adapter
      ..onGet(
        '$_api/updates/version',
        (s) => s.reply(200, {'version': '1.2.5', 'repo': 'maziggy/bambuddy'}),
      )
      ..onGet(
        '$_api/auth/status',
        (s) => s.reply(200, readFixture('auth_status_enabled.json')),
      );
  });

  SetupController controller() =>
      container.read(setupControllerProvider.notifier);
  SetupState state() => container.read(setupControllerProvider);
  ServerProfile? saved() => container.read(serverProfileProvider);

  void offers(List<Map<String, Object?>> providers) => adapter.onGet(
    '$_api/auth/oidc/providers',
    (s) => s.reply(200, providers),
  );
  void authorizes(int id, String returnsTo) => adapter.onGet(
    '$_api/auth/oidc/authorize/$id',
    (s) => s.reply(200, {'auth_url': _authUrl(returnsTo)}),
  );
  void exchanges(int status, Object body) => adapter.onPost(
    '$_api/auth/oidc/exchange',
    (s) => s.reply(status, body),
    data: {'oidc_token': 'code-1'},
  );

  const authentik = {'id': 2, 'name': 'Authentik'};
  const google = {'id': 3, 'name': 'Google'};

  group('the providers the probe finds', () {
    test('are offered', () async {
      offers([authentik, google]);
      await controller().probe(_server);
      expect(state().needsAuth, isTrue);
      expect(state().oidcProviders.map((p) => p.name), ['Authentik', 'Google']);
    });

    test('a failure to read them leaves the other ways in', () async {
      adapter.onGet('$_api/auth/oidc/providers', (s) => s.reply(500, 'boom'));
      await controller().probe(_server);
      expect(state().needsAuth, isTrue);
      expect(state().error, isNull);
      expect(state().oidcProviders, isEmpty);
    });

    test('none when the gateway takes the session header', () async {
      offers([authentik]);
      await container
          .read(tlsIdentityProvider.notifier)
          .setEdge(
            buildGatewayCredential(
              preset: GatewayPreset.authentik,
              host: 'bambuddy.example.com',
              first: 'robot',
              second: 'secret',
            ),
          );
      expect(container.read(edgeAccessProvider)!.takesAuthorization, isTrue);
      await controller().probe(_server);
      expect(state().needsAuth, isTrue);
      expect(state().oidcProviders, isEmpty);
    });
  });

  group('authorizeUrl', () {
    test('answers where to sign in', () async {
      offers([authentik]);
      authorizes(2, _server);
      await controller().probe(_server);
      final url = await controller().authorizeUrl(state().oidcProviders.single);
      expect(url?.host, 'id.example.com');
      expect(state().busy, isFalse);
      expect(state().error, isNull);
    });

    test('a server that does not know its own address is explained', () async {
      offers([authentik]);
      authorizes(2, 'http://localhost:5173');
      await controller().probe(_server);
      expect(
        await controller().authorizeUrl(state().oidcProviders.single),
        isNull,
      );
      expect(state().error, SetupErrorCode.oidcNoExternalUrl);
      expect(state().busy, isFalse);
    });

    test('a double tap asks once', () async {
      offers([authentik]);
      authorizes(2, _server);
      await controller().probe(_server);
      final provider = state().oidcProviders.single;
      final both = await Future.wait([
        controller().authorizeUrl(provider),
        controller().authorizeUrl(provider),
      ]);
      expect(both.nonNulls, hasLength(1));
    });
  });

  group('passedGateway', () {
    test('goes on to the only provider', () async {
      offers([authentik]);
      authorizes(2, _server);
      final next = await controller().passedGateway(_server);
      expect(next?.host, 'id.example.com');
    });

    test('renewing a saved server behind a gateway of another address adds no '
        'other', () async {
      await container
          .read(settingsRepositoryProvider)
          .saveProfile(
            const ServerProfile(
              baseUrl: 'http://printers.lan:8000',
              authMode: AuthMode.jwt,
            ),
          );
      container.invalidate(serverProfileProvider);
      final slot = container.read(setupTlsSlotProvider);
      offers([authentik]);
      authorizes(2, _server);

      expect(await controller().passedGateway(_server), isNotNull);

      expect(container.read(addingServerProvider), isFalse);
      expect(container.read(setupTlsSlotProvider), slot);
      expect(slot.serverId, isNotNull);
    });

    test('several: the one marked for autologin, else the person', () async {
      offers([
        authentik,
        {...google, 'is_autologin': true},
      ]);
      authorizes(3, _server);
      expect(await controller().passedGateway(_server), isNotNull);

      offers([authentik, google]);
      expect(await controller().passedGateway(_server), isNull);
    });

    test('a server without sign-in has nowhere to go on to', () async {
      adapter.onGet(
        '$_api/auth/status',
        (s) => s.reply(200, readFixture('auth_status_disabled.json')),
      );
      offers([authentik]);
      authorizes(2, _server);
      expect(await controller().passedGateway(_server), isNull);
    });

    test('a failure and a localhost return are left to the screen', () async {
      offers([authentik]);
      adapter.onGet('$_api/auth/oidc/authorize/2', (s) => s.reply(502, 'x'));
      expect(await controller().passedGateway(_server), isNull);
      authorizes(2, 'http://localhost:5173');
      expect(await controller().passedGateway(_server), isNull);
    });
  });

  group('connectWithOidc', () {
    Future<void> probed() async {
      offers([authentik]);
      await controller().probe(_server);
    }

    test('a code signs in', () async {
      await probed();
      exchanges(200, readFixture('login_response_ok.json'));
      await controller().connectWithOidc(const OidcReturnCode('code-1'));
      expect(state().error, isNull);
      expect(saved()?.authMode, AuthMode.jwt);
      expect(saved()?.baseUrl, _server);
      expect(credentials.jwt, startsWith('eyJ'));
    });

    test('an account with 2FA goes on to the code step', () async {
      await probed();
      exchanges(200, readFixture('login_response_2fa.json'));
      await controller().connectWithOidc(const OidcReturnCode('code-1'));
      expect(state().twoFactor?.preAuthToken, 'pre-auth-xyz');
      expect(state().busy, isFalse);
      expect(saved(), isNull);
    });

    test('a used code is no wrong password', () async {
      await probed();
      exchanges(401, {'detail': 'Invalid or expired OIDC exchange token'});
      await controller().connectWithOidc(const OidcReturnCode('code-1'));
      expect(state().error, SetupErrorCode.oidcFailed);
      expect(state().busy, isFalse);
      expect(saved(), isNull);
    });

    test('a server fault keeps its own message', () async {
      await probed();
      exchanges(500, {'detail': 'x'});
      await controller().connectWithOidc(const OidcReturnCode('code-1'));
      expect(state().error, isA<ApiException>());
      expect(state().busy, isFalse);
    });

    test('an account the server does not know names the provider', () async {
      await probed();
      await controller().connectWithOidc(
        const OidcReturnError('no_linked_account'),
      );
      expect(state().error, SetupErrorCode.oidcNoAccount);
      expect(state().usedProvider?.name, 'Authentik');
      await controller().connectWithOidc(const OidcReturnError('expired'));
      expect(state().error, SetupErrorCode.oidcFailed);
    });

    test('before a probe it does nothing', () async {
      await controller().connectWithOidc(const OidcReturnCode('code-1'));
      expect(state().error, isNull);
      expect(saved(), isNull);
    });
  });

  group('a fault of the app releases the form', () {
    const provider = OidcProvider(id: 2, name: 'Authentik');
    late ProviderContainer broken;

    setUp(() async {
      broken = ProviderContainer(
        retry: neverRetry,
        overrides: [
          sharedPreferencesProvider.overrideWithValue(
            await SharedPreferences.getInstance(),
          ),
          authServiceProvider.overrideWithValue(_BrokenAuth()),
        ],
      );
      broken.listen(setupControllerProvider, (_, _) {});
      addTearDown(broken.dispose);
    });

    final actions = <String, Future<void> Function(SetupController)>{
      'the probe': (c) => c.probe('https://broken.example.com'),
      'the address of a provider': (c) => c.authorizeUrl(provider),
      'a code': (c) => c.connectWithOidc(const OidcReturnCode('code-1')),
      'an API key': (c) => c.connectWithApiKey('bb_key'),
      'a password': (c) =>
          c.connectWithLogin(username: 'ann', password: 'pw', remember: false),
      'a second factor': (c) =>
          c.verifyTwoFactor(method: TwoFactorMethod.totp, code: '123456'),
      'a mailed code': (c) => c.sendTwoFactorEmailCode(),
    };
    for (final MapEntry(key: name, value: action) in actions.entries) {
      test(name, () async {
        final controller = broken.read(setupControllerProvider.notifier);
        await controller.probe(_server);
        await controller.connectWithLogin(
          username: _BrokenAuth.twoFactorUser,
          password: 'pw',
          remember: false,
        );
        expect(broken.read(setupControllerProvider).busy, isFalse);
        // Rethrown, so it reaches the report.
        await expectLater(action(controller), throwsA(isA<StateError>()));
        expect(broken.read(setupControllerProvider).busy, isFalse);
      });
    }
  });

  test('a session that arrives after the screen has gone is dropped', () async {
    final late = controller();
    container.dispose();
    await late.keepSession(
      BrowserSession.fromHeader(host: 'bambuddy.example.com', header: 's=1')!,
    );
  });

  test('logging out forgets the cookies of the sign-in window', () async {
    await container
        .read(serverProfileProvider.notifier)
        .save(const ServerProfile(baseUrl: _server, authMode: AuthMode.none));
    final clearedAtSignOut = <int>[];
    container.listen(
      serverProfileProvider,
      (_, _) => clearedAtSignOut.add(jar.cleared),
    );
    await container.read(serverProfileProvider.notifier).clear();
    expect(clearedAtSignOut, [1], reason: 'before the next sign-in can start');
  });
}
