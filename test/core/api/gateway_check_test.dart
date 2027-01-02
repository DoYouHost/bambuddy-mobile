import 'dart:convert';
import 'dart:io';

import 'package:app_gateway/app_gateway.dart';
import 'package:app_util/app_util.dart' show CustomCa;
import 'package:bambuddy_mobile/core/api/api_client.dart';
import 'package:bambuddy_mobile/core/api/api_exceptions.dart';
import 'package:bambuddy_mobile/core/api/gateway_check.dart';
import 'package:bambuddy_mobile/core/api/loopback_proxy.dart';
import 'package:bambuddy_mobile/core/api/tls_overrides.dart';
import 'package:bambuddy_mobile/core/api/ws_client.dart';
import 'package:bambuddy_mobile/core/auth/auth_service.dart';
import 'package:bambuddy_mobile/core/settings/server_profile.dart';
import 'package:bambuddy_mobile/core/settings/sign_in_reason.dart';
import 'package:bambuddy_mobile/features/dashboard/ws_providers.dart'
    show wsUrlFor;
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers.dart';

// A login gateway in front of bambuddy (#92), on real sockets: whose answer it
// was decides whether a saved password survives. The refusals are the ones
// Authentik, Authelia, Tinyauth and oauth2-proxy gave on a bench.

typedef _Reply = ({
  int status,
  String body,
  String type,
  Map<String, String> headers,
});

_Reply _json(int status, Object? body) => (
  status: status,
  body: jsonEncode(body),
  type: 'application/json',
  headers: const {},
);

_Reply _text(
  int status,
  String type, [
  String body = '<html>Sign in</html>',
  Map<String, String> headers = const {},
]) => (status: status, body: body, type: type, headers: headers);

final _version = _json(200, {'version': '1.4.1', 'repo': 'maziggy/bambuddy'});
final _refusedByServer = _json(401, {'detail': 'Not authenticated'});

final _token = ServiceToken(
  host: '127.0.0.1',
  clientId: 'abc.access',
  clientSecret: 's3cret',
);

void main() {
  late HttpServer server;
  late HttpServer portal;

  /// What answers each path; [everything] answers the rest.
  final answers = <String, _Reply>{};
  late _Reply everything;

  /// Whether a request without [_token] is refused by a gateway in front.
  var guarded = false;

  /// '<method> <path>' of every request, and the headers of the last one.
  final heard = <String>[];
  final portalHeard = <String>[];
  late HttpHeaders lastHeaders;

  late String base;

  /// What each gateway answers a request it does not accept.
  Map<String, _Reply> refusals() => {
    'Authentik': _text(302, 'text/html', '', {
      'location': 'https://localhost:${portal.port}/application/o/authorize/',
    }),
    'Authelia': _text(401, 'text/html; charset=utf-8', '<html/>', {
      'location': 'https://localhost:${portal.port}/?rd=x',
    }),
    'Tinyauth': _json(401, {'message': 'Unauthorized', 'status': 401}),
    'oauth2-proxy': _text(403, 'text/html'),
  };

  setUp(() async {
    // The test binding answers every HttpClient with a canned 400.
    final mocked = HttpOverrides.current;
    HttpOverrides.global = null;
    addTearDown(() {
      useTls(null, null);
      HttpOverrides.global = mocked;
    });
    answers.clear();
    heard.clear();
    portalHeard.clear();
    guarded = false;
    everything = _json(404, {'detail': 'Not Found'});

    Future<HttpServer> bind() => HttpServer.bindSecure(
      InternetAddress.loopbackIPv4,
      0,
      SecurityContext()
        ..useCertificateChain('test/fixtures/tls/server.pem')
        ..usePrivateKey('test/fixtures/tls/server.key'),
    );
    server = await bind();
    portal = await bind();
    addTearDown(() => server.close(force: true));
    addTearDown(() => portal.close(force: true));
    base = 'https://127.0.0.1:${server.port}';
    server.listen((request) async {
      heard.add('${request.method} ${request.uri.path}');
      lastHeaders = request.headers;
      final passed =
          !guarded || request.headers.value('cf-access-client-id') != null;
      final reply = passed
          ? answers[request.uri.path] ?? everything
          : refusals()['Tinyauth']!;
      final response = request.response..statusCode = reply.status;
      response.headers.set('content-type', reply.type);
      reply.headers.forEach(response.headers.set);
      if (request.method != 'HEAD') response.write(reply.body);
      await response.close();
    });
    portal.listen((request) async {
      final upgrade = request.headers.value('upgrade') ?? '-';
      portalHeard.add('${request.uri.path} $upgrade');
      request.response.headers.set('content-type', 'text/html');
      request.response.write('<html>Sign in</html>');
      await request.response.close();
    });
  });

  void install([GatewayCredential? credential]) => useTls(
    CustomCa.parse(
      'ca.pem',
      File('test/fixtures/tls/ca.pem').readAsBytesSync(),
    ),
    null,
    credential,
  );

  void behind(_Reply gateway) {
    answers.clear();
    everything = gateway;
  }

  const version = '/api/v1/updates/version';
  const printers = '/api/v1/printers/';
  const login = '/api/v1/auth/login';

  /// bambuddy with its login on.
  void behindNothing() {
    answers[version] = _version;
    answers[printers] = _refusedByServer;
  }

  test('serverOf is what stands before the API', () {
    Uri? of(String url) => serverOf(Uri.parse(url));
    expect(of('http://h:8000/api/v1/printers/'), Uri.parse('http://h:8000'));
    expect(
      of('https://h/sub/api/v1/archives/1/timelapse?token=t'),
      Uri.parse('https://h/sub'),
    );
    expect(of('https://relay.example.net/bambuddy/report'), isNull);
    expect(of('https://h/api/v10/x'), isNull);
    expect(of('/api/v1/printers/'), isNull);
  });

  test("isServerAnswer is FastAPI's detail, in whatever form it came", () {
    const body = '{"detail":"Not authenticated"}';
    for (final own in [jsonDecode(body), body, utf8.encode(body)]) {
      expect(isServerAnswer(own), isTrue, reason: '${own.runtimeType}');
    }
    for (final other in [
      null,
      '',
      const <int>[],
      const [0xff, 0xfe],
      '<html/>',
      '[]',
      const {'message': 'Unauthorized', 'status': 401},
    ]) {
      expect(isServerAnswer(other), isFalse, reason: '$other');
    }
  });

  group('who is there', () {
    Future<GatewayVerdict> ask([GatewayCredential? sent]) =>
        identifyServer(Uri.parse(base), sent);

    setUp(install);

    test('a bambuddy says so', () async {
      behindNothing();
      expect(await ask(), GatewayVerdict.server);
      expect(heard, ['GET $version', 'GET $printers']);
    });

    test('one older than the version route is known by its printers', () async {
      answers[printers] = _json(200, <Object>[]);
      expect(await ask(), GatewayVerdict.server);
      answers[printers] = _refusedByServer;
      expect(await ask(), GatewayVerdict.server);
    });

    test('a gateway that lets the version through is still one', () async {
      // Left open for an uptime monitor, say.
      for (final refusal in refusals().values) {
        behind(refusal);
        answers[version] = _version;
        expect(await ask(), GatewayVerdict.someoneElse);
      }
    });

    test('a 404 everywhere is not a bambuddy', () async {
      expect(await ask(), GatewayVerdict.someoneElse);
    });

    test('nor is another service that answers in JSON', () async {
      everything = _json(200, {'version': '1.0.0'});
      expect(await ask(), GatewayVerdict.someoneElse);
      everything = _text(200, 'application/json', 'not json');
      expect(await ask(), GatewayVerdict.someoneElse);
    });

    for (final name in ['Authentik', 'Authelia', 'Tinyauth', 'oauth2-proxy']) {
      test('$name is someone else, with a credential and without', () async {
        behind(refusals()[name]!);
        expect(await ask(), GatewayVerdict.someoneElse);
        expect(await ask(_token), GatewayVerdict.someoneElse);
      });
    }

    test('a server that is down or busy has not answered', () async {
      for (final code in [500, 502, 503, 504, 429]) {
        everything = _text(code, 'text/html');
        expect(await ask(), GatewayVerdict.noAnswer, reason: '$code');
      }
      await server.close(force: true);
      expect(await ask(), GatewayVerdict.noAnswer);
    });

    test('nor has one that takes too long', () async {
      final silent = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
      addTearDown(silent.close);
      expect(
        await identifyServer(
          Uri.parse('http://127.0.0.1:${silent.port}'),
          null,
          limit: const Duration(milliseconds: 100),
        ),
        GatewayVerdict.noAnswer,
      );
    });

    test('carries the credential in question, not the installed one', () async {
      behindNothing();
      install(_token);
      await ask();
      expect(lastHeaders.value('cf-access-client-id'), isNull);
      await ask(
        ServiceToken(
          host: '127.0.0.1',
          clientId: 'candidate',
          clientSecret: 's',
        ),
      );
      expect(lastHeaders.value('cf-access-client-id'), 'candidate');
    });
  });

  group("a gateway's refusal and the saved password", () {
    late InMemoryCredentialsStore store;
    late AuthService auth;
    late Dio api;
    final signIns = <SignInReason>[];

    setUp(() async {
      install();
      signIns.clear();
      store = InMemoryCredentialsStore()..jwt = 'old';
      await store.writeRememberedLogin('ann', 'pw');
      auth = AuthService(
        bareDio: createBareDio(),
        credentials: store,
        onSignInRequired: (_, reason) async => signIns.add(reason),
      );
      api = ApiClient(
        profile: ServerProfile(baseUrl: base, authMode: AuthMode.jwt),
        credentials: store,
        refreshAuth: () => auth.silentReLogin(base, serverId: serverTag(base)),
      ).dio;
    });

    Future<AppApiException> failure() async {
      try {
        await guard(() => api.get<dynamic>(printers));
      } on AppApiException catch (e) {
        return e;
      }
      fail('the request was answered');
    }

    Future<void> expectStillSignedIn() async {
      expect((await store.readRememberedLogin())?.password, 'pw');
      expect(signIns, isEmpty);
    }

    for (final name in ['Authentik', 'Authelia', 'Tinyauth', 'oauth2-proxy']) {
      test('REST: $name keeps it, and no sign-in is tried', () async {
        behind(refusals()[name]!);
        final error = await failure();
        expect(error, isA<EdgeAccessException>());
        expect(error.code, AppErrorCode.edgeAccessRequired);
        expect((error as EdgeAccessException).httpsPort, server.port);
        expect(heard, isNot(contains('POST $login')));
        await expectStillSignedIn();
      });

      test('REST: $name met by the renewal itself keeps it too', () async {
        // bambuddy's 401 starts the renewal, and the gateway's session ends
        // before that arrives.
        behind(refusals()[name]!);
        answers[printers] = _refusedByServer;
        expect(await failure(), isA<EdgeAccessException>());
        expect(heard, contains('POST $login'));
        await expectStillSignedIn();
      });

      test('WebSocket: $name keeps it, and no sign-in is tried', () async {
        behind(refusals()[name]!);
        final client = WsClient(
          url: wsUrlFor(base),
          authHeaders: () async => const {'Authorization': 'Bearer old'},
          queryToken: () async => 'secret',
          whoAnswered: (sent) => whoAnswered(base, sent),
          refreshAuth: () async =>
              await auth.silentReLogin(base, serverId: serverTag(base)) != null,
        );
        addTearDown(client.dispose);
        client.start();
        await client.connectionStates.firstWhere(
          (s) => s == WsConnectionState.waitingRetry,
        );
        expect(heard, contains('GET /api/v1/ws'));
        expect(heard, isNot(contains('POST $login')));
        expect(
          portalHeard.where((h) => h.endsWith('websocket')),
          isEmpty,
          reason: 'the handshake is not taken there',
        );
        await expectStillSignedIn();
      });
    }

    test('nobody can say: no status, and it is kept', () async {
      everything = _text(503, 'text/html');
      answers[printers] = _text(401, 'text/plain', '401 Unauthorized');
      final error = await failure();
      expect(error, isA<NetworkException>());
      expect(error.statusCode, isNull);
      expect(heard, isNot(contains('POST $login')));
      await expectStillSignedIn();
    });

    test('a gateway that guards only the login keeps it', () async {
      // Everything that says who is there is let through.
      behindNothing();
      everything = _text(401, 'text/plain', '401 Unauthorized');
      expect(await failure(), isA<NetworkException>());
      expect(heard, contains('POST $login'));
      await expectStillSignedIn();
    });

    test(
      'WebSocket: a sign-in finished meanwhile is not asked about',
      () async {
        // The handshake went out with nothing; what is installed by the time it
        // is refused would be accepted, and says nothing about that refusal.
        GatewayCredential? askedWith = _token;
        behind(_text(403, 'text/plain', ''));
        final client = WsClient(
          url: wsUrlFor(base),
          authHeaders: () async => const {},
          whoAnswered: (sent) async {
            askedWith = sent;
            return GatewayVerdict.noAnswer;
          },
        );
        addTearDown(client.dispose);
        client.start();
        await pumpEventQueue(times: 1);
        install(_token);
        await client.connectionStates.firstWhere(
          (s) => s == WsConnectionState.waitingRetry,
        );
        expect(askedWith, isNull);
      },
    );

    test("bambuddy's own refusal still ends the session", () async {
      everything = _refusedByServer;
      expect(await failure(), isA<AuthException>());
      expect(await store.readRememberedLogin(), isNull);
      expect(signIns, [SignInReason.credentialsRejected]);
    });

    test("bambuddy's 403 reaches the screen with its reason", () async {
      answers[printers] = _json(403, {'detail': 'Missing printers:read'});
      final error = await failure();
      expect(error.code, AppErrorCode.forbidden);
      expect(error.detail, 'Missing printers:read');
      expect(heard, ['GET $printers'], reason: 'nothing else is asked');
    });

    test('WebSocket: bambuddy refusing the handshake renews once', () async {
      // Its refusal is a 403 of plain text, as a gateway's may be.
      answers['/api/v1/ws'] = _text(403, 'text/plain', '');
      behindNothing();
      var renewals = 0;
      final client = WsClient(
        url: wsUrlFor(base),
        authHeaders: () async => const {},
        whoAnswered: (sent) => whoAnswered(base, sent),
        refreshAuth: () async {
          renewals++;
          return false;
        },
      );
      addTearDown(client.dispose);
      client.start();
      await client.connectionStates.firstWhere(
        (s) => s == WsConnectionState.waitingRetry,
      );
      expect(renewals, 1);
    });

    test('a page in place of an upgrade is asked about too', () async {
      behind(_text(200, 'text/html'));
      install(_token);
      final ended = <String>[];
      GatewaySessionSignal.listener = (host, _) => ended.add(host);
      addTearDown(() => GatewaySessionSignal.listener = null);
      final client = WsClient(
        url: wsUrlFor(base),
        authHeaders: () async => const {},
        whoAnswered: (sent) => whoAnswered(base, sent),
      );
      addTearDown(client.dispose);
      client.start();
      await client.connectionStates.firstWhere(
        (s) => s == WsConnectionState.waitingRetry,
      );
      expect(ended, ['127.0.0.1']);
    });
  });

  group('the loopback bridge', () {
    Future<(int, String, EdgeAccessException?)> fetch({
      Map<String, String> headers = const {},
    }) async {
      final lease = await LoopbackProxy.lease();
      final client = HttpClient();
      try {
        final url = lease.expose(
          Uri.parse('$base/api/v1/archives/1/timelapse'),
          headers: headers,
        );
        final request = await client.getUrl(url)
          ..followRedirects = false;
        final response = await request.close();
        final body = await utf8.decodeStream(response);
        return (response.statusCode, body, lease.refused);
      } finally {
        client.close(force: true);
        await lease.release();
      }
    }

    for (final name in ['Authentik', 'Authelia', 'Tinyauth', 'oauth2-proxy']) {
      test('$name is told to the screen, and signalled', () async {
        final ended = <(String, bool)>[];
        GatewaySessionSignal.listener = (host, token) =>
            ended.add((host, token));
        addTearDown(() => GatewaySessionSignal.listener = null);
        behind(refusals()[name]!);

        install();
        var (status, body, refused) = await fetch();
        expect((status, body), (502, ''));
        expect(refused?.code, AppErrorCode.edgeAccessRequired);
        expect(ended, isEmpty);

        install(_token);
        (status, body, refused) = await fetch();
        expect((status, body), (502, ''));
        expect(refused?.code, AppErrorCode.edgeAccessRejected);
        expect(refused?.host, '127.0.0.1');
        expect(ended, [('127.0.0.1', true)]);
      });
    }

    test("bambuddy's own refusal goes on whole", () async {
      install(_token);
      everything = _refusedByServer;
      final (status, body, refused) = await fetch();
      expect(status, 401);
      expect(jsonDecode(body), {'detail': 'Not authenticated'});
      expect(refused, isNull);
      expect(heard, hasLength(1));
    });

    test("bambuddy's compressed refusal is known too", () async {
      final packed = gzip.encode(utf8.encode('{"detail":"No"}'));
      server.close(force: true).ignore();
      server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      server.listen((request) async {
        heard.add(request.uri.path);
        request.response.statusCode = 401;
        request.response.headers.set('content-encoding', 'gzip');
        request.response.add(packed);
        await request.response.close();
      });
      base = 'http://127.0.0.1:${server.port}';
      final (status, body, _) = await fetch();
      expect((status, body), (401, '{"detail":"No"}'));
      expect(heard, hasLength(1), reason: 'nothing had to be asked');
    });

    test('a refusal too long to be bambuddy\'s is not kept', () async {
      install();
      behindNothing();
      answers['/api/v1/archives/1/timelapse'] = _text(
        403,
        'text/html',
        'x' * (5 * 1024),
      );
      final (status, body, _) = await fetch();
      expect((status, body), (403, ''));
    });

    test('a sign-in page is no video, with no credential either', () async {
      install();
      behind(_text(200, 'text/html'));
      final (status, _, refused) = await fetch(headers: {'X-API-Key': 'k'});
      expect(status, 502);
      expect(refused?.code, AppErrorCode.edgeAccessRequired);
    });

    test('nor is it one as the answer to a range', () async {
      install();
      behind(_text(206, 'text/html'));
      final (status, _, refused) = await fetch(headers: {'Range': 'bytes=0-'});
      expect(status, 502);
      expect(refused?.code, AppErrorCode.edgeAccessRequired);
    });

    test('a refusal cut off half-way is a failure, not an empty 200', () async {
      final raw = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
      addTearDown(raw.close);
      raw.listen((socket) {
        socket.listen((_) async {
          socket.write(
            'HTTP/1.1 401 Unauthorized\r\nContent-Type: application/json\r\n'
            'Content-Length: 100\r\n\r\n{"det',
          );
          await socket.flush();
          socket.destroy();
        }, onError: (_) {});
      });
      base = 'http://127.0.0.1:${raw.port}';
      final (status, body, refused) = await fetch();
      expect((status, body, refused), (502, '', null));
    });

    test('a lease presents what is in force when it is taken', () async {
      install();
      final older = await LoopbackProxy.lease();
      addTearDown(older.release);
      install(_token);
      await fetch();
      expect(lastHeaders.value('cf-access-client-id'), 'abc.access');
    });

    test('a saved http address the server moves to https', () async {
      // A request goes with the credential of the address it starts at, so this
      // one arrived without, however good the credential is.
      final secure = base;
      final plain = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      addTearDown(() => plain.close(force: true));
      plain.listen((request) {
        request.response.redirect(Uri.parse('$secure${request.uri}'));
      });
      base = 'http://127.0.0.1:${plain.port}';
      behindNothing();
      guarded = true;
      install(_token);
      final (status, _, refused) = await fetch();
      expect(status, 502);
      expect(refused?.code, AppErrorCode.edgeAccessRequired);
      expect(refused?.httpsPort, Uri.parse(secure).port);
    });

    test('a suspect nobody vouches for is no answer', () async {
      install(_token);
      everything = _text(503, 'text/html');
      answers['/api/v1/archives/1/timelapse'] = _text(403, 'text/html');
      final (status, _, refused) = await fetch();
      expect(status, 502);
      expect(refused, isNull);
    });

    test('nothing is fetched from the address of a redirect', () async {
      // Followed, the sign-in page would come back as the video, with a 200.
      install();
      answers['/api/v1/archives/1/timelapse'] = refusals()['Authentik']!;
      behindNothing();
      final (status, body, refused) = await fetch();
      expect((status, body), (302, ''));
      expect(refused, isNull);
      expect(portalHeard, isEmpty);
    });
  });
}
