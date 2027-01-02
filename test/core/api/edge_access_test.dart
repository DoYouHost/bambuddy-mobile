import 'package:app_gateway/app_gateway.dart';
import 'dart:convert';
import 'dart:io';

import 'package:app_util/app_util.dart' show CustomCa;
import 'package:bambuddy_mobile/core/api/api_client.dart';
import 'package:bambuddy_mobile/core/api/api_exceptions.dart';
import 'package:bambuddy_mobile/core/api/edge_access.dart';
import 'package:bambuddy_mobile/core/api/tls_overrides.dart';
import 'package:bambuddy_mobile/core/api/ws_client.dart';
import 'package:bambuddy_mobile/core/settings/settings_repository.dart';
import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

final _token = ServiceToken(
  host: '127.0.0.1',
  clientId: 'abc.access',
  clientSecret: 's3cret',
);

final _session = BrowserSession(
  host: '127.0.0.1',
  cookie: 'eyJ.jwt.value',
  expiresAt: DateTime.utc(2027, 1, 2, 3, 4, 5),
);

void main() {
  group('store', () {
    setUp(() => FlutterSecureStorage.setMockInitialValues({}));

    test('writes, reads and removes', () async {
      final store = EdgeAccessStore();
      await store.write(_session);
      expect(await store.read(), _session);
      await store.write(null);
      expect(await store.read(), isNull);
    });

    test('an unreadable entry reads as none', () async {
      FlutterSecureStorage.setMockInitialValues({'edge_access': '{not json'});
      expect(await EdgeAccessStore().read(), isNull);
    });

    test('is not read while preferences say there is none', () async {
      FlutterSecureStorage.setMockInitialValues({
        'edge_access': jsonEncode(_token.toJson()),
      });
      SharedPreferences.setMockInitialValues({});
      final settings = SettingsRepository(
        await SharedPreferences.getInstance(),
      );
      expect(await loadEdgeAccess(settings), isNull);
      await settings.saveHasEdgeAccess(true);
      expect(await loadEdgeAccess(settings), _token);
      await settings.saveHasEdgeAccess(false);
      expect(settings.loadHasEdgeAccess(), isFalse);
    });
  });

  group('on the wire', () {
    late HttpServer tls;
    late HttpServer plain;

    /// What each server heard, in order: scheme, method and the headers that
    /// matter, by name.
    final heard = <Map<String, String>>[];

    Map<String, String> last(String scheme) =>
        heard.lastWhere((h) => h['scheme'] == scheme);

    void record(HttpRequest request, String scheme) {
      heard.add({
        'scheme': scheme,
        'method': request.method,
        for (final name in [
          'cf-access-client-id',
          'cf-access-client-secret',
          'cookie',
        ])
          if (request.headers.value(name) != null)
            name: request.headers.value(name)!,
      });
    }

    /// '<scheme> <method> <path>' of every request, in order.
    final paths = <String>[];

    /// Path to the status and `Location` the server answers it with, for the
    /// redirect tests; `/n/<k>` always redirects to `/n/<k+1>`.
    final redirects = <String, (int, String? Function())>{};

    Future<void> answer(HttpRequest request, String scheme) async {
      record(request, scheme);
      paths.add('$scheme ${request.method} ${request.uri.path}');
      if (WebSocketTransformer.isUpgradeRequest(request)) {
        (await WebSocketTransformer.upgrade(request)).close();
        return;
      }
      final response = request.response;
      final hop = redirects[request.uri.path];
      final chain = RegExp(r'^/n/(\d+)$').firstMatch(request.uri.path);
      if (hop != null) {
        response.statusCode = hop.$1;
        final location = hop.$2();
        if (location != null) response.headers.set('location', location);
      } else if (request.uri.path == '/slowbody') {
        response.statusCode = 302;
        response.headers.set('location', '/after');
        response.write('x');
        await response.flush();
        await Future<void>.delayed(const Duration(milliseconds: 300));
        response.write('y');
      } else if (request.uri.path == '/slow') {
        await Future<void>.delayed(const Duration(milliseconds: 300));
        response.statusCode = 302;
        response.headers.set('location', '/after');
      } else if (chain != null) {
        response.statusCode = 302;
        response.headers.set('location', '/n/${int.parse(chain[1]!) + 1}');
      } else if (request.uri.path == '/body') {
        response.write('chunk1');
        await response.flush();
        response.write('chunk2');
      }
      await response.close();
    }

    setUp(() async {
      // The test binding answers every HttpClient with a canned 400.
      final mocked = HttpOverrides.current;
      HttpOverrides.global = null;
      addTearDown(() => HttpOverrides.global = mocked);
      addTearDown(() => useTls(null, null));
      heard.clear();
      paths.clear();
      redirects.clear();
      final context = SecurityContext()
        ..useCertificateChainBytes(_fixture('server.pem'))
        ..usePrivateKeyBytes(_fixture('server.key'));
      tls = await HttpServer.bindSecure(
        InternetAddress.loopbackIPv4,
        0,
        context,
      );
      plain = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      addTearDown(() => tls.close(force: true));
      addTearDown(() => plain.close(force: true));
      tls.listen((r) => answer(r, 'https'));
      plain.listen((r) => answer(r, 'http'));
    });

    final ca = CustomCa.parse('ca.pem', _fixture('ca.pem'));

    /// Trusts the fixture CA and presents [access] for 127.0.0.1.
    void present(GatewayCredential access) => useTls(ca, null, access);

    Future<void> dioGet(String url) => Dio().get<void>(url);
    String httpsUrl([String host = '127.0.0.1']) =>
        'https://$host:${tls.port}/';

    test('Dio carries a service token to its host', () async {
      present(_token);
      await dioGet(httpsUrl());
      expect(last('https')['cf-access-client-id'], 'abc.access');
      expect(last('https')['cf-access-client-secret'], 's3cret');
    });

    test('Dio carries a browser cookie to its host', () async {
      present(_session);
      await dioGet(httpsUrl());
      expect(last('https')['cookie'], 'CF_Authorization=eyJ.jwt.value');
    });

    test('another host never sees it', () async {
      present(_token);
      await dioGet(httpsUrl('localhost'));
      expect(last('https').keys, ['scheme', 'method']);
    });

    test('plain http to the same host never carries it', () async {
      present(_token);
      await dioGet('http://127.0.0.1:${plain.port}/');
      expect(last('http').keys, ['scheme', 'method']);
    });

    test('the app\'s web socket handshake carries it over wss', () async {
      // `flutter test` has already made the SDK's static WebSocket client by
      // now, without any override, so this is also the case of a credential
      // added while the app runs: the client must be made per connection.
      present(_token);
      final client = WsClient(
        url: Uri.parse('wss://127.0.0.1:${tls.port}/ws'),
        authHeaders: () async => const {},
      );
      addTearDown(client.dispose);
      final connected = client.connectionStates.firstWhere(
        (s) => s == WsConnectionState.connected,
      );
      client.start();
      await connected.timeout(const Duration(seconds: 5));
      expect(last('https')['cf-access-client-id'], 'abc.access');
    });

    test('a ws:// handshake never carries it', () async {
      present(_token);
      final client = WsClient(
        url: Uri.parse('ws://127.0.0.1:${plain.port}/ws'),
        authHeaders: () async => const {},
      );
      addTearDown(client.dispose);
      final connected = client.connectionStates.firstWhere(
        (s) => s == WsConnectionState.connected,
      );
      client.start();
      await connected.timeout(const Duration(seconds: 5));
      expect(last('http').keys, ['scheme', 'method']);
    });

    test('taking it back sends nothing again', () async {
      present(_token);
      useTls(ca, null);
      await dioGet(httpsUrl());
      expect(last('https').keys, ['scheme', 'method']);
    });

    test('a different credential replaces the first one', () async {
      present(_token);
      present(_session);
      await dioGet(httpsUrl());
      expect(last('https')['cookie'], isNotNull);
      expect(last('https').containsKey('cf-access-client-id'), isFalse);
    });

    group('a credential Cloudflare does not accept', () {
      // Access answers a request with a token it does not know by a 302 to its
      // team domain. A request that carries the token never follows that, so
      // the app must still tell the user what it was.
      test('is reported as refused, not as a failure to connect', () async {
        present(_token);
        redirects['/hop'] = (
          302,
          () => 'https://team.cloudflareaccess.com/cdn-cgi/access/login/x',
        );
        try {
          await createBareDio().get<void>('${httpsUrl()}hop');
          fail('let through');
        } on DioException catch (e) {
          expect(mapDioException(e).code, AppErrorCode.edgeAccessRejected);
        }
        // The team domain was never asked.
        expect(paths, ['https GET /hop']);
      });
    });
  });
}

// Fixtures in test/fixtures/tls: a throwaway root CA (its key discarded) and a
// server certificate it signed for localhost and 127.0.0.1.
List<int> _fixture(String name) =>
    File('test/fixtures/tls/$name').readAsBytesSync();
