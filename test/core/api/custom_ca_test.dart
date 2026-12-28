import 'dart:convert';
import 'dart:io';

import 'package:app_util/app_util.dart' show CustomCa;
import 'package:bambuddy_mobile/core/api/api_exceptions.dart';
import 'package:bambuddy_mobile/core/api/tls_overrides.dart';
import 'package:bambuddy_mobile/core/notifications/background_api.dart';
import 'package:bambuddy_mobile/core/settings/settings_repository.dart';
import 'package:bambuddy_mobile/providers.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

// Fixtures in test/fixtures/tls: a throwaway root CA (its key discarded) and a
// server certificate it signed for localhost and 127.0.0.1.
List<int> _fixture(String name) =>
    File('test/fixtures/tls/$name').readAsBytesSync();

void main() {
  group('trust', () {
    late HttpServer server;
    late Uri url;

    setUp(() async {
      // The test binding answers every HttpClient with a canned 400; these
      // tests need the real handshake.
      final mocked = HttpOverrides.current;
      HttpOverrides.global = null;
      addTearDown(() => HttpOverrides.global = mocked);
      final context = SecurityContext()
        ..useCertificateChainBytes(_fixture('server.pem'))
        ..usePrivateKeyBytes(_fixture('server.key'));
      server = await HttpServer.bindSecure('127.0.0.1', 0, context);
      server.listen(
        (r) => r.response
          ..write('ok')
          ..close(),
      );
      url = Uri.parse('https://127.0.0.1:${server.port}/');
    });

    tearDown(() async {
      useTls(null, null);
      await server.close(force: true);
    });

    Future<String> get() async {
      final client = HttpClient();
      try {
        final response = await (await client.getUrl(url)).close();
        return await response.transform(utf8.decoder).join();
      } finally {
        client.close(force: true);
      }
    }

    test('a server signed by a private CA is refused without it', () {
      expect(get(), throwsA(isA<HandshakeException>()));
    });

    test(
      'is reached once its CA is trusted, and refused again after',
      () async {
        useTls(CustomCa.parse('root.pem', _fixture('ca.pem')), null);
        expect(await get(), 'ok');
        useTls(null, null);
        await expectLater(get(), throwsA(isA<HandshakeException>()));
      },
    );

    test('a client made before the CA keeps distrusting', () async {
      final before = HttpClient();
      addTearDown(() => before.close(force: true));
      useTls(CustomCa.parse('root.pem', _fixture('ca.pem')), null);
      await expectLater(
        before.getUrl(url).then((r) => r.close()),
        throwsA(isA<HandshakeException>()),
      );
    });

    test('a background isolate trusts the CA stored in prefs', () async {
      final ca = CustomCa.parse('root.pem', _fixture('ca.pem'));
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      await SettingsRepository(prefs).saveCustomCa(ca);
      await buildBackgroundApiClient(prefs);
      expect(await get(), 'ok');
    });

    test('Dio maps the refusal to the certificate error', () async {
      final dio = Dio();
      addTearDown(dio.close);
      try {
        await dio.getUri<String>(url);
        fail('the handshake should have failed');
      } on DioException catch (e) {
        expect(mapDioException(e).code, AppErrorCode.badCertificate);
      }
    });
  });

  test('plain http on an https port stays a connection error', () async {
    final mocked = HttpOverrides.current;
    HttpOverrides.global = null;
    addTearDown(() => HttpOverrides.global = mocked);
    final plain = await HttpServer.bind('127.0.0.1', 0);
    addTearDown(() => plain.close(force: true));
    plain.listen((r) => r.response.close());
    final dio = Dio();
    addTearDown(dio.close);
    try {
      await dio.getUri<String>(Uri.parse('https://127.0.0.1:${plain.port}/'));
      fail('the handshake should have failed');
    } on DioException catch (e) {
      expect(e.error, isA<HandshakeException>());
      expect(mapDioException(e).code, AppErrorCode.connectionError);
    }
  });

  test('taking the CA back leaves an override that is not ours', () {
    final foreign = _Foreign();
    final mocked = HttpOverrides.current;
    HttpOverrides.global = foreign;
    addTearDown(() => HttpOverrides.global = mocked);
    useTls(null, null);
    expect(HttpOverrides.current, same(foreign));
  });

  test('taking the CA back restores an override that was there before', () {
    final foreign = _Foreign();
    final mocked = HttpOverrides.current;
    HttpOverrides.global = foreign;
    addTearDown(() => HttpOverrides.global = mocked);
    useTls(CustomCa.parse('root.pem', _fixture('ca.pem')), null);
    expect(HttpOverrides.current, isNot(same(foreign)));
    useTls(null, null);
    expect(HttpOverrides.current, same(foreign));
  });

  test('two changes started together end as the later one', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final container = ProviderContainer(
      overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
    );
    addTearDown(container.dispose);
    addTearDown(() => useTls(null, null));
    final notifier = container.read(tlsIdentityProvider.notifier);
    await Future.wait([
      notifier.setCa(CustomCa.parse('root.pem', _fixture('ca.pem'))),
      notifier.setCa(null),
    ]);
    expect(container.read(customCaProvider), isNull);
    expect(SettingsRepository(prefs).loadCustomCa(), isNull);
  });

  test('changing the CA gives sign-in a fresh Dio', () async {
    SharedPreferences.setMockInitialValues({});
    final container = ProviderContainer(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(
          await SharedPreferences.getInstance(),
        ),
      ],
    );
    addTearDown(container.dispose);
    addTearDown(() => useTls(null, null));
    final before = container.read(bareDioProvider);
    await container
        .read(tlsIdentityProvider.notifier)
        .setCa(CustomCa.parse('root.pem', _fixture('ca.pem')));
    expect(container.read(bareDioProvider), isNot(same(before)));
    expect(container.read(customCaProvider)?.name, 'root.pem');
  });
}

class _Foreign extends HttpOverrides {}
