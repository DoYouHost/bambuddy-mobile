import 'dart:async';
import 'dart:io';

import 'package:app_util/app_util.dart' show CustomCa;
import 'package:bambuddy_mobile/core/api/api_client.dart';
import 'package:bambuddy_mobile/core/api/api_exceptions.dart';
import 'package:bambuddy_mobile/core/api/tls_overrides.dart';
import 'package:bambuddy_mobile/core/api/ws_client.dart';
import 'package:bambuddy_mobile/core/auth/auth_service.dart';
import 'package:bambuddy_mobile/core/notifications/background_api.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../helpers.dart';

// `dart:io` hands `X-API-Key` to whatever host a redirect names. Real sockets,
// with nothing imported and no Cloudflare credential: how most installs run.

const _key = 'bb_secret';

void main() {
  late HttpServer server;
  late HttpServer secure;

  /// '<scheme> <host> <path> <key or ->' of every request, in order.
  final heard = <String>[];

  /// What every path but `/final` redirects to, unless [hops] names it.
  late String target;
  final hops = <String, String>{};

  /// Paths answered 401 until the request carries a login.
  final guarded = <String>{};

  Future<void> answer(HttpRequest request, String scheme) async {
    final path = request.uri.path;
    final key = request.headers.value('x-api-key') ?? '-';
    heard.add('$scheme ${request.headers.host} $path $key');
    if (guarded.contains(path) &&
        request.headers.value('authorization') == null) {
      request.response.statusCode = 401;
      request.response.headers.set('www-authenticate', 'Basic realm="r"');
    } else if (path != '/final') {
      request.response.statusCode = 302;
      request.response.headers.set('location', hops[path] ?? target);
    } else if (WebSocketTransformer.isUpgradeRequest(request)) {
      await (await WebSocketTransformer.upgrade(request)).close();
      return;
    }
    await request.response.close();
  }

  String http([String host = '127.0.0.1']) => 'http://$host:${server.port}';
  String https([String host = '127.0.0.1']) => 'https://$host:${secure.port}';

  setUp(() async {
    // The test binding answers every HttpClient with a canned 400.
    final mocked = HttpOverrides.current;
    HttpOverrides.global = null;
    addTearDown(() => HttpOverrides.global = mocked);
    heard.clear();
    hops.clear();
    guarded.clear();
    server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    addTearDown(() => server.close(force: true));
    server.listen((r) => answer(r, 'http'));
    secure = await HttpServer.bindSecure(
      InternetAddress.loopbackIPv4,
      0,
      SecurityContext()
        ..useCertificateChain('test/fixtures/tls/server.pem')
        ..usePrivateKey('test/fixtures/tls/server.key'),
    );
    addTearDown(() => secure.close(force: true));
    secure.listen((r) => answer(r, 'https'));
    useTls(null, null);
  });

  void trustFixtureCa() => useTls(
    CustomCa.parse(
      'ca.pem',
      File('test/fixtures/tls/ca.pem').readAsBytesSync(),
    ),
    null,
  );

  Future<int?> get(String url, {String? key = _key}) async {
    final response = await Dio().get<void>(
      url,
      options: Options(
        headers: {'X-API-Key': ?key},
        validateStatus: (_) => true,
      ),
    );
    return response.statusCode;
  }

  test('another host is not asked, and never hears the key', () async {
    target = '${http('localhost')}/final';
    expect(await get('${http()}/hop'), 302);
    expect(heard, ['http 127.0.0.1 /hop $_key']);
  });

  test('nor is another port, which is another service', () async {
    target = 'http://127.0.0.1:1/final';
    expect(await get('${http()}/hop'), 302);
  });

  test('nor the same host over plain http, from https', () async {
    trustFixtureCa();
    target = '${http()}/final';
    expect(await get('${https()}/hop'), 302);
    expect(heard, ['https 127.0.0.1 /hop $_key']);
  });

  test('the same origin is followed with the key', () async {
    target = '/final';
    expect(await get('${http()}/hop'), 200);
    expect(heard.last, 'http 127.0.0.1 /final $_key');
  });

  test('so is a proxy that moves its own host to https', () async {
    trustFixtureCa();
    target = '${https()}/final';
    expect(await get('${http()}/hop'), 200);
    expect(heard.last, 'https 127.0.0.1 /final $_key');
  });

  test('but not one that moves to https on another host', () async {
    trustFixtureCa();
    target = '${https('localhost')}/final';
    expect(await get('${http()}/hop'), 302);
    expect(heard, hasLength(1));
  });

  group('after the move to https, the next hop is judged from there:', () {
    setUp(() {
      trustFixtureCa();
      hops['/hop'] = '${https()}/second';
    });

    test('back to plain http is refused', () async {
      target = '${http()}/final';
      expect(await get('${http()}/hop'), 302);
      expect(heard.last, 'https 127.0.0.1 /second $_key');
    });

    test('another https port is refused', () async {
      target = 'https://127.0.0.1:1/final';
      expect(await get('${http()}/hop'), 302);
      expect(heard.last, 'https 127.0.0.1 /second $_key');
    });

    test('also after dart:io has answered a login on the way', () async {
      // The retry starts the response's list of redirects afresh.
      guarded.add('/second');
      target = '${http()}/final';
      final client = HttpClient();
      // Added when asked: known beforehand, it would go out with no 401.
      client.authenticate = (url, scheme, realm) async {
        client.addCredentials(
          url,
          realm!,
          HttpClientBasicCredentials('u', 'p'),
        );
        return true;
      };
      addTearDown(() => client.close(force: true));
      final request = await client.getUrl(Uri.parse('${http()}/hop'));
      request.headers.set('X-API-Key', _key);
      expect((await request.close()).statusCode, 302);
      expect(heard, [
        'http 127.0.0.1 /hop $_key',
        'https 127.0.0.1 /second $_key',
        'https 127.0.0.1 /second $_key',
      ]);
    });

    test('a relative path stays there and is followed', () async {
      target = '/final';
      expect(await get('${http()}/hop'), 200);
      expect(heard.last, 'https 127.0.0.1 /final $_key');
    });
  });

  group('giving up closes the connection', () {
    /// A server that answers the n-th request with the n-th of [answers], and
    /// tells when it has the last one and when the connection is closed.
    Future<({int port, Future<void> last, Future<void> closed})> scripted(
      List<String> answers, {
      Duration wait = Duration.zero,
    }) async {
      final listener = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
      addTearDown(listener.close);
      final last = Completer<void>();
      final closed = Completer<void>();
      var asked = 0;
      listener.listen((socket) {
        addTearDown(socket.destroy);
        socket.done.ignore();
        void gone() {
          if (asked == answers.length && !closed.isCompleted) closed.complete();
        }

        socket.listen(
          (_) async {
            final answer = answers[asked++];
            if (asked == answers.length) last.complete();
            await Future<void>.delayed(wait);
            socket.write(answer);
          },
          onDone: gone,
          onError: (Object _) => gone(),
        );
      });
      return (port: listener.port, last: last.future, closed: closed.future);
    }

    Future<void> giveUp(
      ({int port, Future<void> last, Future<void> closed}) server, {
      required Duration after,
    }) async {
      final client = HttpClient();
      addTearDown(() => client.close(force: true));
      final request = await client.getUrl(
        Uri.parse('http://127.0.0.1:${server.port}/'),
      );
      final failed = expectLater(
        request.close(),
        throwsA(isA<HttpException>()),
      );
      await server.last;
      await Future<void>.delayed(after);
      request.abort();
      await failed;
      await server.closed.timeout(const Duration(seconds: 3));
    }

    test('while the body of a redirect stalls', () async {
      final server = await scripted([
        'HTTP/1.1 302 Found\r\nLocation: /x\r\nContent-Length: 9\r\n\r\na',
      ]);
      await giveUp(server, after: const Duration(milliseconds: 100));
    });

    test('while the next hop has not answered, and then never ends', () async {
      final server = await scripted([
        'HTTP/1.1 302 Found\r\nLocation: /x\r\nContent-Length: 0\r\n\r\n',
        'HTTP/1.1 200 OK\r\nContent-Length: 9\r\n\r\na',
      ], wait: const Duration(milliseconds: 200));
      await giveUp(server, after: Duration.zero);
    });
  });

  test('a request without the key follows to any host, as before', () async {
    target = '${http('localhost')}/final';
    expect(await get('${http()}/hop', key: null), 200);
    expect(heard.last, 'http localhost /final -');
  });

  test('a request opened without a URL is guarded too', () async {
    target = '${http('localhost')}/final';
    final client = HttpClient();
    addTearDown(() => client.close(force: true));
    final request = await client.get('127.0.0.1', server.port, '/hop');
    request.headers.set('X-API-Key', _key);
    expect((await request.close()).statusCode, 302);
    expect(heard, hasLength(1));
  });

  test('the web socket handshake does not take it along', () async {
    target = '${http('localhost')}/final';
    final client = WsClient(
      url: Uri.parse('ws://127.0.0.1:${server.port}/ws'),
      authHeaders: () async => const {'X-API-Key': _key},
    );
    addTearDown(client.dispose);
    client.start();
    // Long enough for the second host to have been asked, had it been.
    await Future<void>.delayed(const Duration(milliseconds: 500));
    expect(heard, isNotEmpty);
    expect(heard, everyElement('http 127.0.0.1 /ws $_key'));
  });

  test('a background isolate is guarded with nothing imported', () async {
    HttpOverrides.global = null;
    SharedPreferences.setMockInitialValues({});
    await buildBackgroundApiClient(await SharedPreferences.getInstance());
    target = '${http('localhost')}/final';
    expect(await get('${http()}/hop'), 302);
    expect(heard, hasLength(1));
  });

  test('a login page behind a redirect does not verify a key', () async {
    // Followed, it answers 200 and the key was stored as proven.
    target = '${http('localhost')}/final';
    final store = InMemoryCredentialsStore();
    await expectLater(
      AuthService(
        bareDio: createBareDio(),
        credentials: store,
      ).verifyAndStoreApiKey(serverId: 'srv', baseUrl: http(), apiKey: _key),
      throwsA(isA<EdgeAccessException>()),
    );
    expect(await store.readApiKey(), isNull);
    // Whoever answers there is asked who it is, without the key.
    expect(heard.where((h) => h.endsWith(_key)), hasLength(1));
    expect(heard, hasLength(greaterThan(1)));
  });
}
