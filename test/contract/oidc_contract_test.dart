import 'package:bambuddy_mobile/core/settings/server_profile.dart';
import 'package:bambuddy_mobile/core/api/api_client.dart';
import 'package:bambuddy_mobile/core/api/api_exceptions.dart';
import 'package:bambuddy_mobile/core/auth/auth_service.dart';
import 'package:bambuddy_mobile/core/auth/credentials_store.dart';
import 'package:bambuddy_mobile/core/auth/oidc.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import 'contract_harness.dart';

/// OIDC sign-in, as far as a server can answer without an identity provider to
/// send anybody to.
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

    test('a configured provider is offered, and authorize knows it', () async {
      final admin = await authenticatedDio();
      final created = await admin.post<Map<String, dynamic>>(
        oidcProvidersPath,
        data: {
          'name': 'Contract provider',
          // Reserved and never resolves (RFC 2606).
          'issuer_url': 'https://idp.invalid',
          'client_id': 'contract',
          'client_secret': 'contract-secret',
          'is_autologin': true,
        },
      );
      final id = created.data!['id'] as int;
      addTearDown(() => admin.delete<Object?>('$oidcProvidersPath/$id'));

      final offered = (await auth.oidcProviders(
        contractBaseUrl,
      )).singleWhere((p) => p.id == id);
      expect(offered.name, 'Contract provider');
      expect(offered.hasIcon, isFalse);
      final raw = await dio.get<List<dynamic>>(
        '$contractBaseUrl$oidcProvidersPath',
      );
      final entry = raw.data!.cast<Map<String, dynamic>>().singleWhere(
        (p) => p['id'] == id,
      );
      // Unknown to the servers before #1589.
      expect(offered.isAutologin, entry['is_autologin'] ?? false);

      // The server gets as far as asking the provider, which is not there.
      await expectLater(
        auth.oidcAuthorizeUrl(contractBaseUrl, id),
        throwsA(
          isA<AppApiException>().having(
            (e) => e.statusCode,
            'statusCode',
            allOf(isNotNull, isNot(404), isNot(401)),
          ),
        ),
      );
    });

    test('a code the server never issued is unauthorized', () async {
      await expectLater(
        auth.exchangeOidcCode(
          contractBaseUrl,
          'never-issued',
          serverId: serverTag(contractBaseUrl),
        ),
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
