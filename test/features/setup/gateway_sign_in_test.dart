import 'dart:io';
import 'package:app_util/app_util.dart' show CustomCa;
import 'package:bambuddy_mobile/core/settings/server_profile.dart';
import 'package:bambuddy_mobile/core/settings/settings_repository.dart';
import 'dart:async';

import 'package:app_gateway/app_gateway.dart';
import 'package:bambuddy_mobile/core/api/tls_overrides.dart';
import 'package:bambuddy_mobile/core/auth/oidc.dart';
import 'package:bambuddy_mobile/features/setup/gateway_sign_in_screen.dart';
import 'package:bambuddy_mobile/providers.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../helpers.dart';

// The sign-in window (#92): what it waits for, what it takes from the pages, and
// that it closes once and only itself. The WebView is a stand-in page that is
// told where to go; the cookie store and the server are fakes.

final _server = Uri.parse('https://printers.example.com:8443/bam');
final _authorize = Uri.parse(
  'https://auth.example.com/authorize?redirect_uri='
  '${Uri.encodeComponent('https://bambuddy.example.org/api/v1/auth/oidc/callback')}',
);

class _Jar implements GatewayCookieJar {
  String? value;
  var flushed = 0;
  Completer<void>? flushing;
  var cleared = 0;

  @override
  Future<String?> header(Uri url) async => value;

  @override
  Future<void> flush() async {
    flushed++;
    await flushing?.future;
  }

  @override
  Future<void> clear() async => cleared++;
}

/// The page stand-in: remembers what it was told to call.
class _Pages {
  final starts = <Uri>[];
  late bool Function(Uri url, {bool mainFrame}) navigate;
  late void Function(Uri url) opened;
  late VoidCallback loaded;
  late VoidCallback failed;

  Widget build(
    Uri url, {
    required bool Function(Uri url, {bool mainFrame}) onNavigate,
    required void Function(Uri url) onOpened,
    required VoidCallback onLoaded,
    required VoidCallback onFailed,
  }) {
    if (starts.lastOrNull != url) starts.add(url);
    navigate = onNavigate;
    opened = onOpened;
    loaded = onLoaded;
    failed = onFailed;
    return const Text('page');
  }
}

void main() {
  late SharedPreferences prefs;
  late _Jar jar;
  late _Pages pages;
  late List<(Uri, GatewayCredential?)> asked;
  late Future<GatewayVerdict> Function() verdict;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
    jar = _Jar();
    pages = _Pages();
    asked = [];
    verdict = () async => GatewayVerdict.server;
    addTearDown(() => useTls(null, null));
  });

  /// Pushed from a page behind it, to see what it pops with. The list stays
  /// empty while the window is open.
  Future<List<SignInOutcome?>> open(
    WidgetTester tester,
    Widget window, {
    double scale = 1.0,
    List<Override> extra = const [],
  }) async {
    late BuildContext context;
    await pumpPhone(
      tester,
      Scaffold(
        body: Builder(
          builder: (c) {
            context = c;
            return const Text('behind');
          },
        ),
      ),
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        initialEdgeAccessProvider.overrideWithValue(null),
        edgeCookieJarProvider.overrideWithValue(jar),
        signInPageProvider.overrideWithValue(pages.build),
        gatewayIdentifyProvider.overrideWithValue((server, sent) {
          asked.add((server, sent));
          return verdict();
        }),
        ...extra,
      ],
      builder: textScaled(scale),
    );
    final popped = <SignInOutcome?>[];
    unawaited(
      Navigator.of(context)
          .push<SignInOutcome>(MaterialPageRoute(builder: (_) => window))
          .then(popped.add),
    );
    await tester.pumpAndSettle();
    return popped;
  }

  final gateway = GatewaySignInScreen.gateway(server: _server);
  final provider = GatewaySignInScreen.provider(
    server: _server,
    authorize: _authorize,
  );

  Uri at(String rest) => Uri.parse('$_server$rest');

  testWidgets(
    'a certificate is blamed for a page that does not load only where '
    'the address has one',
    (tester) async {
      final ca = CustomCa.parse(
        'root.pem',
        File('test/fixtures/tls/ca.pem').readAsBytesSync(),
      );
      final settings = SettingsRepository(prefs);
      final selected = await settings.saveProfile(
        const ServerProfile(
          baseUrl: 'https://own.example.com',
          authMode: AuthMode.none,
        ),
      );
      await settings.saveCustomCa(ca, selected.defaultSlot);
      for (final own in [true, false]) {
        await open(
          tester,
          GatewaySignInScreen.gateway(server: _server, ownCertificates: own),
        );
        pages.failed();
        await tester.pumpAndSettle();
        expect(
          find.text(
            own ? pl.gatewayWindowFailedCertificate : pl.edgeAccessSignInFailed,
          ),
          findsOneWidget,
        );
        await tester.pumpWidget(const SizedBox());
      }
    },
  );

  /// One window closed, and nothing behind it.
  void expectClosedOnce(WidgetTester tester) {
    expect(tester.takeException(), isNull);
    expect(find.byType(GatewaySignInScreen), findsNothing);
    expect(find.text('behind'), findsOneWidget);
  }

  group('the gateway', () {
    testWidgets('starts at the server and shows whose page it is', (
      tester,
    ) async {
      await open(tester, gateway);
      expect(pages.starts, [at('/')]);
      expect(find.text('printers.example.com'), findsOneWidget);

      pages.opened(Uri.parse('https://auth.example.com/login'));
      await tester.pump();
      expect(find.text('auth.example.com'), findsOneWidget);
      expect(find.text('printers.example.com'), findsNothing);
    });

    testWidgets('stays while its cookies open nothing', (tester) async {
      final popped = await open(tester, gateway);
      pages.loaded();
      await tester.pumpAndSettle();
      expect(asked, isEmpty, reason: 'no cookie yet');

      jar.value = 'authentik=set-before-anyone-signed-in';
      for (final answer in [
        GatewayVerdict.someoneElse,
        GatewayVerdict.noAnswer,
      ]) {
        verdict = () async => answer;
        pages.loaded();
        await tester.pumpAndSettle();
      }
      expect(asked, hasLength(2));
      expect(popped, isEmpty);
      expect(jar.flushed, 0);
    });

    testWidgets('closes with the session once the server answers to it', (
      tester,
    ) async {
      final popped = await open(tester, gateway);
      jar.value = 'authentik=1; 2fa_challenge=old';
      pages.loaded();
      await tester.pumpAndSettle();

      final outcome = popped.single!;
      expect(outcome.session!.host, 'printers.example.com');
      expect(outcome.session!.cookies, 'authentik=1');
      expect(outcome.oidc, isNull);
      expect(asked.single.$1, _server);
      expect(jar.flushed, 1);
      expect(jar.cleared, 0, reason: 'kept for the next sign-in');
      expectClosedOnce(tester);
    });

    testWidgets('goes on to the provider in the same window', (tester) async {
      final given = <BrowserSession>[];
      final popped = await open(
        tester,
        GatewaySignInScreen.gateway(
          server: _server,
          afterGateway: (session) async {
            given.add(session);
            return _authorize;
          },
        ),
      );
      jar.value = 'authentik=1';
      pages.loaded();
      await tester.pumpAndSettle();
      expect(popped, isEmpty);
      expect(pages.starts, [at('/'), _authorize]);
      expect(find.text('auth.example.com'), findsOneWidget);

      pages.loaded();
      await tester.pumpAndSettle();
      expect(asked, hasLength(1), reason: 'the session is known');

      expect(pages.navigate(at('/login#oidc_token=abc')), isFalse);
      await tester.pumpAndSettle();
      final outcome = popped.single!;
      expect((outcome.oidc! as OidcReturnCode).code, 'abc');
      expect(outcome.session, given.single);
      expectClosedOnce(tester);
    });

    testWidgets('a server that signs in by itself is not sent there twice', (
      tester,
    ) async {
      // bambuddy's autologin: its page starts the sign-in before the session has
      // been looked at.
      var asksForNext = 0;
      final popped = await open(
        tester,
        GatewaySignInScreen.gateway(
          server: _server,
          afterGateway: (_) async {
            asksForNext++;
            return _authorize;
          },
        ),
      );
      jar.value = 'authentik=1';
      expect(pages.navigate(at('/login#oidc_token=abc')), isFalse);
      await tester.pumpAndSettle();

      expect(popped.single!.session!.cookies, 'authentik=1');
      expect(popped.single!.oidc, isA<OidcReturnCode>());
      expect(asksForNext, 0);
      expectClosedOnce(tester);
    });

    testWidgets(
      'a code taken while the next step is looked up is flushed too',
      (tester) async {
        final next = Completer<Uri?>();
        final popped = await open(
          tester,
          GatewaySignInScreen.gateway(
            server: _server,
            afterGateway: (_) => next.future,
          ),
        );
        jar.value = 's=1';
        pages.loaded();
        await tester.pump();
        expect(jar.flushed, 1);
        expect(pages.navigate(at('/login#oidc_token=abc')), isFalse);
        next.complete(_authorize);
        await tester.pumpAndSettle();

        expect(popped.single!.oidc, isA<OidcReturnCode>());
        expect(jar.flushed, 2, reason: "the provider's session came later");
      },
    );

    testWidgets('a code without a session offers to start again', (
      tester,
    ) async {
      final popped = await open(tester, gateway);
      jar.value = 's=1';
      verdict = () async => GatewayVerdict.noAnswer;
      pages.navigate(at('/login#oidc_token=abc'));
      await tester.pumpAndSettle();
      expect(popped, isEmpty);

      verdict = () async => GatewayVerdict.server;
      await tester.tap(byLogId('gateway_sign_in.retry'));
      await tester.pump();
      pages.loaded();
      await tester.pumpAndSettle();
      expect(popped.single!.session!.cookies, 's=1');
      expect(popped.single!.oidc, isNull, reason: 'single use, and old');
    });

    testWidgets('pages finished in one frame close it once', (tester) async {
      final popped = await open(tester, gateway);
      jar.value = 's=1';
      pages
        ..loaded()
        ..loaded()
        ..loaded();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      pages.loaded();
      await tester.pumpAndSettle();
      expect(popped, hasLength(1));
      expectClosedOnce(tester);
    });

    testWidgets('a page that finishes mid-question is asked about again', (
      tester,
    ) async {
      final popped = await open(tester, gateway);
      final first = Completer<GatewayVerdict>();
      verdict = () => first.future;
      jar.value = 's=before';
      pages.loaded();
      await tester.pump();
      jar.value = 's=after';
      verdict = () async => GatewayVerdict.server;
      pages.loaded();
      first.complete(GatewayVerdict.someoneElse);
      await tester.pumpAndSettle();
      expect(popped.single!.session!.cookies, 's=after');
    });

    testWidgets('backing out mid-question closes only the window', (
      tester,
    ) async {
      final popped = await open(tester, gateway);
      final answer = Completer<GatewayVerdict>();
      verdict = () => answer.future;
      jar.value = 's=1';
      pages.loaded();
      await tester.pump();
      // ignore: deprecated_member_use
      await tester.binding.handlePopRoute();
      await tester.pump();
      answer.complete(GatewayVerdict.server);
      await tester.pumpAndSettle();
      expect(popped, [null]);
      expectClosedOnce(tester);
    });
  });

  group('the provider', () {
    testWidgets('starts there, and no gateway is looked for', (tester) async {
      jar.value = 's=1';
      final popped = await open(tester, provider);
      expect(pages.starts, [_authorize]);
      pages.loaded();
      await tester.pumpAndSettle();
      expect(asked, isEmpty);
      expect(popped, isEmpty);
    });

    testWidgets('takes the code from the server or its external address', (
      tester,
    ) async {
      for (final url in [
        at('/login#oidc_token=abc'),
        Uri.parse('https://bambuddy.example.org/login#oidc_token=abc'),
      ]) {
        final popped = await open(tester, provider);
        expect(pages.navigate(url), isFalse, reason: 'the page would spend it');
        await tester.pumpAndSettle();
        expect((popped.single!.oidc! as OidcReturnCode).code, 'abc');
        expect(jar.flushed, greaterThan(0));
        expectClosedOnce(tester);
      }
    });

    testWidgets('takes no code from anywhere else', (tester) async {
      // Somebody's page with a code for an account of their own.
      final popped = await open(tester, provider);
      for (final url in [
        'https://evil.example.net/login#oidc_token=theirs',
        'https://auth.example.com/login#oidc_token=theirs',
        'https://printers.example.com/login#oidc_token=other-port',
        'http://printers.example.com:8443/login#oidc_token=plain',
      ]) {
        pages.navigate(Uri.parse(url));
        await tester.pumpAndSettle();
        expect(popped, isEmpty, reason: url);
      }
    });

    testWidgets('takes no code from a frame inside the page', (tester) async {
      final popped = await open(tester, provider);
      pages.navigate(at('/login#oidc_token=planted'), mainFrame: false);
      await tester.pumpAndSettle();
      expect(popped, isEmpty);

      pages.navigate(at('/login#oidc_token=mine'));
      pages.navigate(at('/login#oidc_token=late'));
      await tester.pumpAndSettle();
      expect((popped.single!.oidc! as OidcReturnCode).code, 'mine');
    });

    testWidgets('takes no code from another app on the same host', (
      tester,
    ) async {
      final popped = await open(tester, provider);
      for (final other in ['/', '/other/login', '/bambuddy/login']) {
        expect(
          pages.navigate(_server.resolve('$other#oidc_token=x')),
          isTrue,
          reason: other,
        );
      }
      await tester.pumpAndSettle();
      expect(popped, isEmpty);
    });

    testWidgets('closes only once the cookies are on disk', (tester) async {
      final popped = await open(tester, provider);
      jar.flushing = Completer();
      pages.navigate(at('/login#oidc_token=mine'));
      // The WebView reports the cancelled load as a finished page.
      pages.loaded();
      await tester.pumpAndSettle();
      expect(popped, isEmpty);
      jar.flushing!.complete();
      await tester.pumpAndSettle();
      expect(popped, hasLength(1));
    });

    testWidgets('says why the server sent the person back', (tester) async {
      final popped = await open(tester, provider);
      expect(pages.navigate(at('/?oidc_error=no_linked_account')), isFalse);
      await tester.pumpAndSettle();
      expect(
        (popped.single!.oidc! as OidcReturnError).error,
        'no_linked_account',
      );
    });
  });

  testWidgets('never leaves https', (tester) async {
    bool goes(String url) => pages.navigate(Uri.parse(url));

    await open(tester, gateway);
    expect(goes('https://auth.example.com/'), isTrue);
    expect(goes('about:blank'), isTrue);
    expect(goes('http://auth.example.com/'), isFalse);
    expect(goes('intent://scan/#Intent;end'), isFalse);
    expect(goes('file:///data/data/x'), isFalse);
  });

  testWidgets('a server on plain http has its provider there', (tester) async {
    bool goes(String url) => pages.navigate(Uri.parse(url));

    await open(
      tester,
      GatewaySignInScreen.provider(
        server: Uri.parse('http://192.168.1.5:8000'),
        authorize: Uri.parse('http://192.168.1.6:9000/authorize'),
      ),
    );
    expect(goes('http://192.168.1.6:9000/login'), isTrue);
    expect(find.byIcon(Icons.lock_open_outlined), findsOneWidget);
    pages.opened(Uri.parse('https://auth.example.com/'));
    await tester.pump();
    expect(find.byIcon(Icons.lock_outline), findsOneWidget);
    pages.opened(Uri.parse('http://auth.example.com/'));
    await tester.pump();
    expect(find.byIcon(Icons.lock_open_outlined), findsOneWidget);
    expect(goes('intent://scan/#Intent;end'), isFalse);
  });

  testWidgets('an answer after the page failed does not outlive the retry', (
    tester,
  ) async {
    final popped = await open(tester, provider);
    pages.failed();
    // The old page is still there until the next frame.
    expect(pages.navigate(at('/login#oidc_token=late')), isFalse);
    await tester.pump();
    await tester.tap(byLogId('gateway_sign_in.retry'));
    await tester.pump();
    expect(pages.navigate(_authorize), isTrue);
    pages.navigate(at('/login#oidc_token=fresh'));
    await tester.pumpAndSettle();
    expect((popped.single!.oidc! as OidcReturnCode).code, 'fresh');
  });

  testWidgets('a session that could not be kept is tried again', (
    tester,
  ) async {
    var tries = 0;
    final reported = <Object>[];
    late List<SignInOutcome?> popped;
    await runZonedGuarded(() async {
      popped = await open(
        tester,
        GatewaySignInScreen.gateway(
          server: _server,
          afterGateway: (_) async {
            if (tries++ == 0) throw StateError('keystore');
            return null;
          },
        ),
      );
      jar.value = 's=1';
      pages.loaded();
      await tester.pumpAndSettle();
    }, (error, _) => reported.add(error));
    expect(reported, [isA<StateError>()]);
    expect(popped, isEmpty);

    pages.loaded();
    await tester.pumpAndSettle();
    expect(popped.single!.session!.cookies, 's=1');
  });

  testWidgets('a page that fails during the next step can be tried again', (
    tester,
  ) async {
    final next = Completer<Uri?>();
    var tries = 0;
    final popped = await open(
      tester,
      GatewaySignInScreen.gateway(
        server: _server,
        afterGateway: (_) => tries++ == 0 ? next.future : Future.value(),
      ),
    );
    jar.value = 's=1';
    pages.loaded();
    await tester.pump();
    pages.failed();
    next.complete(null);
    await tester.pumpAndSettle();
    expect(popped, isEmpty);

    await tester.tap(byLogId('gateway_sign_in.retry'));
    await tester.pump();
    pages.loaded();
    await tester.pumpAndSettle();
    expect(popped.single!.session!.cookies, 's=1');
  });

  testWidgets('a page that was replaced is not listened to', (tester) async {
    final popped = await open(
      tester,
      GatewaySignInScreen.gateway(
        server: _server,
        afterGateway: (_) async => _authorize,
      ),
    );
    final first = pages.navigate;
    final firstOpened = pages.opened;
    final firstFailed = pages.failed;
    jar.value = 's=1';
    pages.loaded();
    await tester.pumpAndSettle();
    expect(pages.starts.last, _authorize);

    expect(first(at('/')), isFalse);
    expect(first(at('/login#oidc_token=old')), isFalse);
    firstOpened(at('/'));
    firstFailed();
    await tester.pumpAndSettle();
    expect(popped, isEmpty);
    expect(find.text('auth.example.com'), findsOneWidget);
    expect(find.text('page'), findsOneWidget);

    pages.navigate(at('/login#oidc_token=new'));
    await tester.pumpAndSettle();
    expect((popped.single!.oidc! as OidcReturnCode).code, 'new');
  });

  testWidgets('the lock says in words what it shows', (tester) async {
    await open(tester, gateway);
    expect(find.bySemanticsLabel(pl.gatewayWindowSecure), findsOneWidget);
    await open(
      tester,
      GatewaySignInScreen.provider(
        server: Uri.parse('http://192.168.1.5:8000'),
        authorize: Uri.parse('http://192.168.1.6:9000/authorize'),
      ),
    );
    expect(find.bySemanticsLabel(pl.gatewayWindowNotSecure), findsOneWidget);
  });

  testWidgets('a page that cannot load offers to try again', (tester) async {
    final popped = await open(tester, gateway);
    jar.value = 's=1';
    pages.failed();
    await tester.pump();
    pages.loaded();
    await tester.pumpAndSettle();
    expect(find.text(pl.edgeAccessSignInFailed), findsOneWidget);
    expect(find.text('page'), findsNothing);
    expect(popped, isEmpty);

    await tester.tap(byLogId('gateway_sign_in.retry'));
    await tester.pump();
    expect(find.text('page'), findsOneWidget);
    pages.loaded();
    await tester.pumpAndSettle();
    expect(popped.single, isNotNull);
  });

  for (final scale in testTextScales) {
    testWidgets('a long host and the failure fit at text scale $scale', (
      tester,
    ) async {
      await open(tester, gateway, scale: scale);
      pages.opened(
        Uri.parse('https://a-very-long-tenant-name.login.auth.example.com/'),
      );
      await tester.pump();
      expect(tester.takeException(), isNull);
      pages.failed();
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  }
}
