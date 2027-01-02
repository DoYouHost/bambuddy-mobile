import 'package:app_gateway/app_gateway.dart';
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:bambuddy_mobile/core/api/api_client.dart';
import 'package:bambuddy_mobile/core/api/edge_access.dart';
import 'package:bambuddy_mobile/core/api/tls_overrides.dart';
import 'package:bambuddy_mobile/core/settings/server_profile.dart';
import 'package:bambuddy_mobile/features/setup/gateway_sign_in_screen.dart';
import 'package:bambuddy_mobile/features/setup/providers.dart';
import 'package:bambuddy_mobile/features/setup/setup_screen.dart';
import 'package:bambuddy_mobile/providers.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../helpers.dart';

// The setup screen of a server behind Cloudflare Access (#72): the probe ends on
// the sign-in page, the screen offers to set it up, and what is saved there is
// what the next probe presents.

const _login = 'https://team.cloudflareaccess.com/cdn-cgi/access/login/x';
const _url = 'https://printers.example.com';
const _ownLogin = 'https://auth.example.com/?rd=x';
const _authorize =
    'https://auth.example.com/authorize?redirect_uri='
    'https%3A%2F%2Fprinters.example.com%2Fapi%2Fv1%2Fauth%2Foidc%2Fcallback';
const _authentik = {'id': 2, 'name': 'Authentik'};

/// How the server answers: [behind] is Cloudflare in front, which lets a
/// request through only when it presents a credential; [refusing] is Cloudflare
/// in front that accepts nothing the app presents; [plain] is no Cloudflare;
/// [down] is nothing answering at all, [gateway] is a gateway that is not
/// Cloudflare in front, sending to its own sign-in page.
enum _Mode { behind, refusing, plain, down, gateway }

class _Server implements HttpClientAdapter {
  _Server(this.mode, {this.via});

  _Mode mode;

  /// A host the request is sent on to before Cloudflare, as an alias is.
  final String? via;

  /// A request that carries the credential meets a refused certificate.
  var refuseCertificate = false;

  /// The URL of each request, in order.
  final urls = <Uri>[];

  /// The host of each request, in order.
  final hosts = <String>[];
  var calls = 0;

  /// The server's identity providers, and what trading a code answers.
  List<Map<String, Object?>> providers = const [];
  (int, Map<String, Object?>) exchange = (200, const {});

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    calls++;
    hosts.add(options.uri.host);
    urls.add(options.uri);
    if (mode == _Mode.down) {
      throw DioException.connectionError(
        requestOptions: options,
        reason: 'no route',
      );
    }
    // As `GatewayHttpClient` does it: the URL a request starts on decides whether it
    // carries the credential, and a redirect that follows never adds it.
    final carried = presentedEdgeAccess()?.appliesTo(options.uri) ?? false;
    if (carried && refuseCertificate) {
      throw DioException(
        requestOptions: options,
        type: DioExceptionType.connectionError,
        error: HandshakeException(
          'Handshake error in client',
          OSError('\n\tCERTIFICATE_VERIFY_FAILED: Hostname mismatch', 0),
        ),
      );
    }
    final signIn =
        mode == _Mode.refusing ||
        ((mode == _Mode.behind || mode == _Mode.gateway) && !carried);
    final guarded = Uri.parse('https://${via ?? options.uri.host}/');
    final moved =
        !options.uri.isScheme('https') || options.uri.host != guarded.host;
    if (signIn) {
      return ResponseBody.fromString(
          '<html>Sign in</html>',
          200,
          headers: {
            Headers.contentTypeHeader: ['text/html'],
          },
        )
        ..redirects = [
          if (moved) RedirectRecord(301, 'GET', guarded),
          RedirectRecord(
            302,
            'GET',
            Uri.parse(mode == _Mode.gateway ? _ownLogin : _login),
          ),
        ];
    }
    final path = options.uri.path;
    final (int status, Object body) = switch (path) {
      _ when path.endsWith('/updates/version') => (
        200,
        {'version': '1.3.0', 'repo': 'maziggy/bambuddy'},
      ),
      _ when path.endsWith('/oidc/providers') => (200, providers),
      _ when path.contains('/oidc/authorize/') => (
        200,
        {'auth_url': _authorize},
      ),
      _ when path.endsWith('/oidc/exchange') => exchange,
      _ => (200, {'auth_enabled': true, 'requires_setup': false}),
    };
    return ResponseBody.fromString(
      jsonEncode(body),
      status,
      headers: {
        Headers.contentTypeHeader: ['application/json'],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  late SharedPreferences prefs;
  late ProviderContainer container;
  late _Server server;
  var mode = _Mode.behind;
  String? via;
  late List<(Uri, GatewayCredential?)> checked;
  var verdict = GatewayVerdict.server;
  late _Jar jar;
  late _Pages pages;
  late InMemoryCredentialsStore credentials;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
    mode = _Mode.behind;
    via = null;
    checked = [];
    jar = _Jar();
    pages = _Pages();
    credentials = InMemoryCredentialsStore();
    verdict = GatewayVerdict.server;
    addTearDown(() => useTls(null, null));
  });

  Future<void> pump(
    WidgetTester tester, {
    double scale = 1.0,
    List<Override> extra = const [],
    GatewayCredential? saved,
    Future<GatewayVerdict>? answer,
    List<Map<String, Object?>> providers = const [],
    Override? profile,
  }) async {
    if (saved != null) useTls(null, null, saved);
    server = _Server(mode, via: via)..providers = providers;
    final dio = createBareDio(
      check: fakeGatewayCheck(GatewayVerdict.someoneElse),
    )..httpClientAdapter = server;
    await pumpPhone(
      tester,
      Consumer(
        builder: (context, ref, _) {
          container = ProviderScope.containerOf(context);
          return const SetupScreen();
        },
      ),
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        profile ?? noServerProfileOverride,
        credentialsStoreProvider.overrideWithValue(credentials),
        edgeCookieJarProvider.overrideWithValue(jar),
        signInPageProvider.overrideWithValue(pages.build),
        bareDioProvider.overrideWithValue(dio),
        initialEdgeAccessProvider.overrideWithValue(saved),
        gatewayIdentifyProvider.overrideWithValue((uri, credential) async {
          checked.add((uri, credential));
          return answer ?? verdict;
        }),
        ...extra,
      ],
      builder: textScaled(scale),
    );
    await tester.pump();
  }

  Future<void> probe(WidgetTester tester, [String url = _url]) async {
    await tester.enterText(find.byType(TextField).first, url);
    await tester.tap(byLogId('setup.test_connection'));
    await tester.pumpAndSettle();
  }

  final fixed = byLogId('setup.gateway_fixed');
  final signIn = byLogId('setup.gateway_sign_in');
  final idField = byLogId('setup.gateway_first');
  final secretField = byLogId('setup.gateway_second');
  final save = byLogId('setup.gateway_save');

  bool saveEnabled(WidgetTester tester) =>
      tester
          .widget<FilledButton>(
            find.descendant(of: save, matching: find.byType(FilledButton)),
          )
          .onPressed !=
      null;

  Future<void> openForm(WidgetTester tester) async {
    await tester.ensureVisible(fixed);
    await tester.tap(fixed);
    await tester.pumpAndSettle();
  }

  Future<void> fill(
    WidgetTester tester, [
    String id = 'abc.access',
    String secret = 's3cret',
  ]) async {
    await tester.enterText(idField, id);
    await tester.enterText(secretField, secret);
    await tester.pump();
  }

  Future<void> submit(WidgetTester tester) async {
    await tester.ensureVisible(save);
    await tester.tap(save);
    await tester.pumpAndSettle();
  }

  Future<void> saveToken(WidgetTester tester) async {
    await openForm(tester);
    await fill(tester);
    await submit(tester);
  }

  Future<void> pickKind(WidgetTester tester, GatewayPreset preset) async {
    await tester.tap(byLogId('setup.gateway_kind'));
    await tester.pumpAndSettle();
    final row = byLogId('setup.gateway_kind.${preset.id}').last;
    await tester.ensureVisible(row);
    await tester.tap(row);
    await tester.pumpAndSettle();
  }

  testWidgets('a server behind Cloudflare Access is offered the set-up', (
    tester,
  ) async {
    await pump(tester);
    await probe(tester);

    expect(find.text(pl.gatewayBehindTitle), findsOneWidget);
    expect(
      tester.getSemantics(find.text(pl.gatewayBehindTitle)),
      isSemantics(isLiveRegion: true),
    );
    expect(find.text('printers.example.com'), findsOneWidget);
    expect(signIn, findsOneWidget);
    expect(fixed, findsOneWidget);
    expect(find.text(pl.gatewayExpiryNote), findsOneWidget);
    expect(find.text(pl.errNotBambuddy), findsNothing);
  });

  testWidgets('another gateway is offered the same ways in', (tester) async {
    mode = _Mode.gateway;
    await pump(tester);
    await probe(tester);

    expect(find.text(pl.gatewayBehindTitle), findsOneWidget);
    expect(fixed, findsOneWidget);
    expect(signIn, findsOneWidget);
    expect(find.text(pl.gatewayExpiryNote), findsOneWidget);
  });

  testWidgets('signing in saves the session and probes again', (tester) async {
    await pump(tester);
    await probe(tester);
    final before = server.calls;

    // Two taps in one frame.
    final press = tester
        .widget<FilledButton>(
          find.descendant(of: signIn, matching: find.byType(FilledButton)),
        )
        .onPressed!;
    press();
    press();
    await tester.pumpAndSettle();
    expect(pages.opened, hasLength(1));
    jar.cookies = 'CF_Authorization=${_jwt()}';
    pages.loaded();
    await tester.pumpAndSettle();

    expect(container.read(edgeAccessProvider), isA<BrowserSession>());
    expect(server.calls, greaterThan(before));
    expect(container.read(setupControllerProvider).probe, isNotNull);
  });

  final provider = byLogId('setup.oidc_sign_in');
  final signedIn = (
    200,
    jsonDecode(readFixtureString('login_response_ok.json'))
        as Map<String, Object?>,
  );

  /// Not `pumpAndSettle`: the spinner turns until the router leaves the screen.
  Future<void> connected(WidgetTester tester) async {
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  Future<void> tapInView(WidgetTester tester, Finder target) async {
    await tester.ensureVisible(target);
    await tester.tap(target);
    await tester.pumpAndSettle();
  }

  group('one sign-in for the gateway and the server', () {
    testWidgets('goes on to the provider in the same window and connects', (
      tester,
    ) async {
      mode = _Mode.gateway;
      await pump(tester, providers: [_authentik]);
      server.exchange = signedIn;
      await probe(tester);
      await tapInView(tester, signIn);
      expect(pages.opened, [Uri.parse('$_url/')]);

      jar.cookies = 'authentik_proxy=a';
      pages.loaded();
      await tester.pumpAndSettle();
      expect(pages.opened.last, Uri.parse(_authorize));

      expect(
        pages.navigate(Uri.parse('$_url/login#oidc_token=code-1')),
        isFalse,
      );
      await connected(tester);

      expect(find.text('page'), findsNothing);
      expect(container.read(serverProfileProvider)?.baseUrl, _url);
      expect(credentials.jwt, isNotNull);
      expect(
        (container.read(edgeAccessProvider)! as BrowserSession).cookies,
        'authentik_proxy=a',
      );
    });

    testWidgets('backing out of the second half keeps the first', (
      tester,
    ) async {
      mode = _Mode.gateway;
      await pump(tester, providers: [_authentik]);
      await probe(tester);
      await tapInView(tester, signIn);
      jar.cookies = 'authentik_proxy=a';
      pages.loaded();
      await tester.pumpAndSettle();
      // ignore: deprecated_member_use
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();

      expect(find.text(pl.gatewayBehindTitle), findsNothing);
      expect(provider, findsOneWidget);
      expect(container.read(serverProfileProvider), isNull);
    });

    testWidgets('nor when the very same session was let in again', (
      tester,
    ) async {
      final session = BrowserSession.fromHeader(
        host: 'printers.example.com',
        header: 'authentik_proxy=a',
      )!;
      mode = _Mode.refusing;
      await pump(tester, saved: session, providers: [_authentik]);
      await probe(tester);
      expect(find.text(pl.gatewayRefusedTitle), findsOneWidget);

      server.mode = _Mode.plain;
      await tapInView(tester, signIn);
      jar.cookies = session.cookies;
      pages.loaded();
      await tester.pumpAndSettle();
      // ignore: deprecated_member_use
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();

      expect(find.text(pl.gatewayRefusedTitle), findsNothing);
      expect(provider, findsOneWidget);
    });

    testWidgets('a session that could not be kept is not probed with', (
      tester,
    ) async {
      mode = _Mode.gateway;
      final reported = <Object>[];
      late int before;
      await runZonedGuarded(() async {
        await pump(
          tester,
          extra: [edgeAccessStoreProvider.overrideWithValue(_FailingStore())],
        );
        await probe(tester);
        before = server.calls;
        await tapInView(tester, signIn);
        jar.cookies = 'authentik_proxy=a';
        pages.loaded();
        await tester.pumpAndSettle();
        // ignore: deprecated_member_use
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
      }, (error, _) => reported.add(error));

      expect(reported, [isA<StateError>()]);
      expect(server.calls, before);
      expect(signIn, findsOneWidget);
      expect(container.read(edgeAccessProvider), isNull);
    });

    testWidgets('backing out while the session is written still counts it', (
      tester,
    ) async {
      mode = _Mode.gateway;
      final store = _SlowStore();
      await pump(
        tester,
        providers: [_authentik],
        extra: [edgeAccessStoreProvider.overrideWithValue(store)],
      );
      await probe(tester);
      await tapInView(tester, signIn);
      jar.cookies = 'authentik_proxy=a';
      pages.loaded();
      await tester.pumpAndSettle();
      // ignore: deprecated_member_use
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      final before = server.urls.length;
      store.gate.complete();
      await tester.pumpAndSettle();

      expect(find.text(pl.gatewayBehindTitle), findsNothing);
      expect(provider, findsOneWidget);
      expect(
        server.urls.skip(before).where((u) => u.path.contains('/authorize/')),
        isEmpty,
        reason: 'the window it was for is gone',
      );
    });

    testWidgets('both ways in tapped in one frame open one', (tester) async {
      mode = _Mode.gateway;
      await pump(tester);
      await probe(tester);
      final window = tester
          .widget<FilledButton>(
            find.descendant(of: signIn, matching: find.byType(FilledButton)),
          )
          .onPressed!;
      final form = tester
          .widget<TextButton>(
            find.descendant(of: fixed, matching: find.byType(TextButton)),
          )
          .onPressed!;
      window();
      form();
      await tester.pumpAndSettle();
      expect(pages.opened, hasLength(1));
      // ignore: deprecated_member_use
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(save, findsNothing, reason: 'not under it either');
    });

    testWidgets('no window over a probe that has just started', (tester) async {
      mode = _Mode.gateway;
      await pump(tester);
      await probe(tester);
      final window = tester
          .widget<FilledButton>(
            find.descendant(of: signIn, matching: find.byType(FilledButton)),
          )
          .onPressed!;
      unawaited(container.read(setupControllerProvider.notifier).probe(_url));
      window();
      await tester.pumpAndSettle();
      expect(pages.opened, isEmpty);
      expect(signIn, findsOneWidget);
    });

    testWidgets('backing out at once asks nothing', (tester) async {
      mode = _Mode.gateway;
      await pump(tester);
      await probe(tester);
      final before = server.calls;
      await tapInView(tester, signIn);
      // ignore: deprecated_member_use
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();

      expect(server.calls, before);
      expect(signIn, findsOneWidget);
    });
  });

  group('the provider button', () {
    setUp(() => mode = _Mode.plain);

    testWidgets('is not there on a server without one', (tester) async {
      await pump(tester);
      await probe(tester);
      expect(provider, findsNothing);
      expect(find.text(pl.setupOr), findsNothing);
      expect(byLogId('setup.auth_mode'), findsOneWidget);
    });

    testWidgets('signs in through the provider, next to the other ways', (
      tester,
    ) async {
      await pump(tester, providers: [_authentik]);
      server.exchange = signedIn;
      await probe(tester);
      expect(find.text(pl.oidcSignIn('Authentik')), findsOneWidget);
      expect(find.text(pl.setupOr), findsOneWidget);
      expect(byLogId('setup.auth_mode'), findsOneWidget);

      // Two taps in one frame.
      final press = tester
          .widget<FilledButton>(
            find.descendant(of: provider, matching: find.byType(FilledButton)),
          )
          .onPressed!;
      press();
      press();
      await tester.pumpAndSettle();
      expect(pages.opened, [Uri.parse(_authorize)]);

      pages.navigate(Uri.parse('$_url/login#oidc_token=code-1'));
      await connected(tester);
      expect(container.read(serverProfileProvider)?.baseUrl, _url);
    });

    testWidgets('an account the server does not know is said with its name', (
      tester,
    ) async {
      await pump(
        tester,
        providers: [
          {'id': 1, 'name': 'Google'},
          _authentik,
        ],
      );
      await probe(tester);
      await tapInView(tester, provider.last);
      pages.navigate(Uri.parse('$_url/?oidc_error=no_linked_account'));
      await tester.pumpAndSettle();

      expect(find.text(pl.oidcNoAccountTitle), findsOneWidget);
      expect(find.text(pl.oidcNoAccountBody('Authentik')), findsOneWidget);
      expect(provider, findsNWidgets(2), reason: 'can be tried again');
    });
  });

  group('the cookies the window starts with', () {
    setUp(() => mode = _Mode.plain);

    Future<void> openTwice(WidgetTester tester) async {
      await probe(tester);
      for (var i = 0; i < 2; i++) {
        await tapInView(tester, provider);
        // ignore: deprecated_member_use
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
      }
    }

    testWidgets('are cleared once for another server', (tester) async {
      await pump(
        tester,
        providers: [_authentik],
        profile: serverProfileOverride(
          const ServerProfile(
            baseUrl: 'https://old.example.com',
            authMode: AuthMode.none,
          ),
        ),
      );
      await openTwice(tester);
      expect(jar.cleared, 1);
    });

    testWidgets('are cleared at the next try when the first failed', (
      tester,
    ) async {
      final reported = <Object>[];
      await runZonedGuarded(() async {
        await pump(tester, providers: [_authentik]);
        jar.clearError = StateError('webview');
        await probe(tester);
        await tapInView(tester, provider);
        expect(pages.opened, isEmpty);
        await tapInView(tester, provider);
      }, (error, _) => reported.add(error));
      expect(reported, [isA<StateError>()]);
      expect(jar.cleared, 2);
      expect(pages.opened, hasLength(1));
    });

    testWidgets('of a sign-in given up at another server are cleared', (
      tester,
    ) async {
      // The app was closed in between: only what is on disk is left.
      final saved = serverProfileOverride(
        const ServerProfile(baseUrl: _url, authMode: AuthMode.none),
      );
      await pump(tester, providers: [_authentik], profile: saved);
      await probe(tester, 'https://other.example.com');
      await tapInView(tester, provider);
      expect(jar.cleared, 1);

      await tester.pumpWidget(const SizedBox());
      await pump(tester, providers: [_authentik], profile: saved);
      await probe(tester);
      await tapInView(tester, provider);
      expect(jar.cleared, 2);
    });

    testWidgets('are kept for the saved one', (tester) async {
      await pump(
        tester,
        providers: [_authentik],
        profile: serverProfileOverride(
          const ServerProfile(baseUrl: _url, authMode: AuthMode.none),
        ),
      );
      await openTwice(tester);
      expect(jar.cleared, 0);
    });
  });

  testWidgets(
    'an unknown gateway: a wrong password stays in the form, the right one '
    'is saved and probed with',
    (tester) async {
      mode = _Mode.gateway;
      verdict = GatewayVerdict.someoneElse;
      await pump(tester);
      await probe(tester);
      final before = server.calls;

      await openForm(tester);
      await pickKind(tester, GatewayPreset.authentik);
      await fill(tester, 'ann', 'wrong');
      await submit(tester);

      expect(find.text(gatewayPl.gatewayFormRefused), findsOneWidget);
      expect(container.read(edgeAccessProvider), isNull);
      expect(server.calls, before);

      verdict = GatewayVerdict.server;
      await fill(tester, 'ann', 'right');
      await submit(tester);

      expect(save, findsNothing);
      expect(
        (container.read(edgeAccessProvider)! as HeaderCredential).preset,
        GatewayPreset.authentik,
      );
      expect(server.calls, greaterThan(before));
      expect(container.read(setupControllerProvider).probe, isNotNull);
    },
  );

  testWidgets('leaving while it is being checked saves nothing', (
    tester,
  ) async {
    final answer = Completer<GatewayVerdict>();
    await pump(tester, answer: answer.future);
    await probe(tester);
    await openForm(tester);
    await fill(tester);
    await tester.tap(save);
    await tester.pump();

    Navigator.of(tester.element(save)).pop();
    await tester.pumpAndSettle();
    answer.complete(GatewayVerdict.server);
    await tester.pumpAndSettle();

    expect(container.read(edgeAccessProvider), isNull);
    expect(find.byType(SetupScreen), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a gateway that takes Authorization leaves the API key only', (
    tester,
  ) async {
    mode = _Mode.gateway;
    await pump(tester);
    await probe(tester);
    await openForm(tester);
    await pickKind(tester, GatewayPreset.authelia);
    await fill(tester, 'ann', 'pw');
    await submit(tester);

    expect(find.text(pl.gatewayKeyTitle), findsOneWidget);
    expect(find.text(pl.gatewayKeyExplain(pl.apiKeyExplain)), findsOneWidget);
    expect(byLogId('setup.api_key'), findsOneWidget);
    expect(byLogId('setup.connect_api_key'), findsOneWidget);
    expect(byLogId('setup.auth_mode'), findsNothing);
    expect(byLogId('setup.password'), findsNothing);
  });

  testWidgets('a service token leaves both ways to sign in', (tester) async {
    await pump(tester);
    await probe(tester);
    await saveToken(tester);

    expect(byLogId('setup.auth_mode'), findsOneWidget);
    expect(find.text(pl.gatewayKeyTitle), findsNothing);
  });

  testWidgets('an alias binds the credential to the host Cloudflare guards', (
    tester,
  ) async {
    // The address typed redirects to its canonical host first, and it is that
    // host that every later request goes to.
    via = 'www.example.com';
    await pump(tester);
    await probe(tester);

    expect(find.text('www.example.com'), findsOneWidget);
    await saveToken(tester);

    expect(container.read(edgeAccessProvider)!.host, 'www.example.com');
    expect(checked.single.$1, Uri.parse('https://www.example.com'));
  });

  testWidgets('a server that is not behind it shows no such offer', (
    tester,
  ) async {
    mode = _Mode.plain;
    await pump(tester);
    await probe(tester);

    expect(fixed, findsNothing);
    expect(container.read(setupControllerProvider).probe, isNotNull);
  });

  testWidgets('the path and port of the address are checked too', (
    tester,
  ) async {
    await pump(tester);
    await probe(tester, 'https://printers.example.com:8443/bambuddy/');
    await saveToken(tester);

    expect(
      checked.single.$1,
      Uri.parse('https://printers.example.com:8443/bambuddy'),
    );
  });

  testWidgets('the same token typed again asks the server again', (
    tester,
  ) async {
    // Once the policy is fixed on the Cloudflare side, the token that was
    // refused is the right one: nothing changes in the app, and the server is
    // still asked.
    mode = _Mode.refusing;
    await pump(tester);
    await probe(tester);

    await saveToken(tester);
    final before = server.calls;
    await saveToken(tester);

    expect(server.calls, greaterThan(before));
  });

  testWidgets(
    'asks about the address that was probed, not the one edited since',
    (tester) async {
      await pump(tester);
      await probe(tester);
      server.hosts.clear();

      await tester.enterText(
        find.byType(TextField).first,
        'https://elsewhere.example.org',
      );
      await saveToken(tester);

      expect(server.hosts, isNotEmpty);
      expect(server.hosts.toSet(), {'printers.example.com'});
    },
  );

  testWidgets('a server that does not answer gets no such offer either', (
    tester,
  ) async {
    mode = _Mode.down;
    await pump(tester);
    await probe(tester);

    expect(find.text(pl.errServerUnreachable), findsOneWidget);
    expect(fixed, findsNothing);
  });

  testWidgets('saving the token asks the server again with it', (tester) async {
    await pump(tester);
    await probe(tester);
    final before = server.calls;

    await openForm(tester);
    expect(saveEnabled(tester), isFalse);

    await tester.enterText(idField, '  abc.access ');
    await tester.pump();
    expect(saveEnabled(tester), isFalse, reason: 'the secret is missing');
    await tester.enterText(secretField, ' s3cret ');
    await tester.pump();
    expect(saveEnabled(tester), isTrue);

    await tester.tap(save);
    await tester.pumpAndSettle();

    final saved = container.read(edgeAccessProvider);
    expect(saved, isA<ServiceToken>());
    expect((saved! as ServiceToken).clientId, 'abc.access');
    expect((saved as ServiceToken).clientSecret, 's3cret');
    expect(saved.host, 'printers.example.com');
    expect(server.calls, greaterThan(before), reason: 'probed again');
    expect(fixed, findsNothing);
    expect(find.text(pl.gatewayBehindTitle), findsNothing);
    expect(container.read(setupControllerProvider).probe, isNotNull);
  });

  testWidgets('a saved token Cloudflare refuses is said, and can be replaced', (
    tester,
  ) async {
    mode = _Mode.refusing;
    await pump(
      tester,
      saved: ServiceToken(
        host: 'printers.example.com',
        clientId: 'abc.access',
        clientSecret: 'old',
      ),
    );
    await probe(tester);

    expect(find.text(pl.gatewayRefusedTitle), findsOneWidget);
    expect(find.text(pl.gatewayBehindTitle), findsNothing);
    // The id is what the person recognises it by.
    await openForm(tester);
    expect(find.widgetWithText(TextField, 'abc.access'), findsOneWidget);
    expect(saveEnabled(tester), isFalse, reason: 'the secret is typed again');
  });

  // An address typed without a scheme is plain http, which never carries the
  // token, and an alias is a host it is not for: Cloudflare moves both to the
  // guarded address, and the probe has to be asked there.
  for (final (typed, alias) in <(String, String?)>[
    ('printers.example.com', null),
    ('http://printers.example.com:8000', null),
    ('https://example.com', 'www.example.com'),
    // The port is the one of the hop that went to Cloudflare, not a fixed 443.
    ('https://example.com', 'www.example.com:8443'),
    ('http://printers.example.com:8080', 'printers.example.com:8443'),
  ]) {
    testWidgets('a saved token connects from $typed', (tester) async {
      via = alias;
      await pump(tester);
      await probe(tester, typed);
      await saveToken(tester);

      final reached = 'https://${alias ?? 'printers.example.com'}';
      expect(find.text(pl.gatewayRefusedTitle), findsNothing);
      expect(container.read(setupControllerProvider).probe, isNotNull);
      expect(container.read(setupControllerProvider).baseUrl, reached);
    });
  }

  // The certificate is read from the host the credential moved the probe to,
  // not from the alias that was typed.
  testWidgets('a refused certificate is read at the host the probe moved to', (
    tester,
  ) async {
    via = 'www.example.com';
    final asked = <(String, int)>[];
    await pump(
      tester,
      extra: [
        serverCertificateReaderProvider.overrideWithValue((host, port) async {
          asked.add((host, port));
          return null;
        }),
      ],
    );
    await probe(tester, 'printers.example.com');
    await saveToken(tester);
    server.refuseCertificate = true;

    await tester.tap(byLogId('setup.test_connection'));
    await tester.pumpAndSettle();
    await tester.tap(byLogId('setup.certificate_problem'));
    await tester.pumpAndSettle();

    expect(asked, [('www.example.com', 443)]);
  });

  testWidgets('a token refused from an http address is tried on https once', (
    tester,
  ) async {
    mode = _Mode.refusing;
    await pump(tester);
    await probe(tester, 'printers.example.com');
    await saveToken(tester);
    server.urls.clear();

    await tester.tap(byLogId('setup.test_connection'));
    await tester.pumpAndSettle();

    // Two questions each: the version, then the sign-in state.
    expect(server.urls.map((u) => u.scheme), [
      'http',
      'http',
      'https',
      'https',
    ]);
    expect(find.text(pl.gatewayRefusedTitle), findsOneWidget);
  });

  for (final scale in testTextScales) {
    testWidgets('providers fit at text scale $scale', (tester) async {
      tester.view.physicalSize = const Size(360 * 3, 640 * 3);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      mode = _Mode.plain;
      await pump(
        tester,
        scale: scale,
        providers: [
          _authentik,
          {'id': 3, 'name': 'Identity provider of a very long company name'},
        ],
      );
      await probe(tester);
      expect(provider, findsNWidgets(2));
      for (final button in provider.evaluate()) {
        expect(button.size!.height, greaterThanOrEqualTo(48));
      }
      await tapInView(tester, provider.last);
      pages.navigate(Uri.parse('$_url/?oidc_error=no_linked_account'));
      await tester.pumpAndSettle();
      expect(find.text(pl.oidcNoAccountTitle), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    for (final gateway in [_Mode.behind, _Mode.gateway]) {
      testWidgets('${gateway.name}: fits at text scale $scale', (tester) async {
        tester.view.physicalSize = const Size(360 * 3, 640 * 3);
        tester.view.devicePixelRatio = 3;
        addTearDown(tester.view.reset);
        mode = gateway;
        await pump(tester, scale: scale);
        await probe(tester);
        expect(tester.takeException(), isNull);

        await openForm(tester);
        if (gateway == _Mode.gateway) {
          await pickKind(tester, GatewayPreset.authentik);
        }
        await fill(tester);
        await submit(tester);
        // The API key form after a Basic credential, the usual one otherwise.
        expect(tester.takeException(), isNull);
      });
    }
  }
}

String _jwt() {
  String part(Object o) =>
      base64Url.encode(utf8.encode(jsonEncode(o))).replaceAll('=', '');
  final exp = DateTime.utc(2100).millisecondsSinceEpoch ~/ 1000;
  return '${part({'alg': 'RS256'})}.${part({'exp': exp})}.sig';
}

class _FailingStore extends EdgeAccessStore {
  @override
  Future<void> write(
    GatewayCredential? access, [
    String name = EdgeAccessStore.key,
  ]) async => throw StateError('keystore');
}

/// Holds a write until [gate].
class _SlowStore extends EdgeAccessStore {
  final gate = Completer<void>();

  @override
  Future<void> write(
    GatewayCredential? access, [
    String name = EdgeAccessStore.key,
  ]) async {
    await gate.future;
    await super.write(access, name);
  }
}

class _Jar implements GatewayCookieJar {
  String? cookies;
  var cleared = 0;

  @override
  Future<String?> header(Uri url) async => cookies;

  @override
  Future<void> flush() async {}

  /// Thrown by the first clear.
  Object? clearError;

  @override
  Future<void> clear() async {
    cleared++;
    if (clearError case final error?) {
      clearError = null;
      throw error;
    }
  }
}

/// Stands in for the WebView: the pages it was sent to, and its callbacks.
class _Pages {
  final opened = <Uri>[];
  late bool Function(Uri url) navigate;
  late VoidCallback loaded;

  Widget build(
    Uri url, {
    required bool Function(Uri url) onNavigate,
    required void Function(Uri url) onOpened,
    required VoidCallback onLoaded,
    required VoidCallback onFailed,
  }) {
    if (opened.lastOrNull != url) opened.add(url);
    navigate = onNavigate;
    loaded = onLoaded;
    return const Text('page');
  }
}
