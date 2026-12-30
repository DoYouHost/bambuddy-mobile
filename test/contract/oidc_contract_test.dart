import 'package:bambuddy_mobile/core/api/api_client.dart';
import 'package:bambuddy_mobile/core/api/api_exceptions.dart';
import 'package:bambuddy_mobile/core/auth/auth_service.dart';
import 'package:bambuddy_mobile/core/auth/credentials_store.dart';
import 'package:bambuddy_mobile/core/auth/oidc.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import 'contract_harness.dart';

/// OIDC sign-in, as far as a server with no identity provider can answer.
void main() {
  group('oidc contract', skip: contractSkipReason, () {
    late Dio dio;
    late InMemoryCredentialsStore store;
    late AuthService auth;

    setUp(() {
      dio = createBareDio();
      store = InMemoryCredentialsStore();
      auth = AuthService(bareDio: dio, credentials: store);
    });

    test('the provider list is a public JSON array', () async {
      final raw = await dio.get<Object?>('$contractBaseUrl$oidcProvidersPath');

      expect(raw.data, isA<List<dynamic>>());
      expect(
        await auth.oidcProviders(contractBaseUrl),
        hasLength((raw.data! as List).length),
      );
    });

    test('a code the server never issued is unauthorized', () async {
      await expectLater(
        auth.exchangeOidcCode(contractBaseUrl, 'never-issued'),
        throwsA(
          isA<AuthException>().having(
            (e) => e.code,
            'code',
            AppErrorCode.unauthorized,
          ),
        ),
      );
      expect(store.jwt, isNull);
    });

    test('authorize of an unknown provider is a 404', () async {
      await expectLater(
        auth.oidcAuthorizeUrl(contractBaseUrl, 999999),
        throwsA(
          isA<ApiException>().having((e) => e.statusCode, 'statusCode', 404),
        ),
      );
    });
  });
}
