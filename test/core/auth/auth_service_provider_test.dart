import 'dart:async';

import 'package:bambuddy_mobile/core/settings/server_profile.dart';
import 'package:bambuddy_mobile/core/settings/settings_repository.dart';
import 'package:bambuddy_mobile/providers.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../helpers.dart';

class _Gated implements HttpClientAdapter {
  final gate = Completer<void>();

  @override
  Future<ResponseBody> fetch(_, _, _) async {
    await gate.future;
    return jsonReply(readFixture('login_response_ok.json'), 200);
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  // One password on both servers, so only the address tells them apart.
  test('a re-login outlives its service, and still asks the server', () async {
    SharedPreferences.setMockInitialValues({});
    final settings = SettingsRepository(await SharedPreferences.getInstance());
    const serverA = ServerProfile(
      baseUrl: 'http://a:8000',
      authMode: AuthMode.jwt,
    );
    await settings.saveProfile(serverA);
    final store = InMemoryCredentialsStore()
      ..username = 'ana'
      ..password = 'same';
    final server = _Gated();
    final container = ProviderContainer(
      overrides: [
        settingsRepositoryProvider.overrideWithValue(settings),
        credentialsStoreProvider.overrideWithValue(store),
        bareDioProvider.overrideWith(
          (ref) => Dio()..httpClientAdapter = server,
        ),
      ],
    );
    addTearDown(container.dispose);

    final late = container
        .read(authServiceProvider)
        .silentReLogin(serverA.baseUrl, serverId: serverTag(serverA.baseUrl));
    await pumpEventQueue();
    // A certificate change, then another server, and this one removed.
    container.invalidate(bareDioProvider);
    container.read(authServiceProvider);
    await settings.saveProfile(
      const ServerProfile(baseUrl: 'http://b:8000', authMode: AuthMode.jwt),
    );
    await settings.removeServer(serverTag(serverA.baseUrl));
    store.jwt = 'jwt-b';
    server.gate.complete();

    expect(await late, isNull);
    expect(store.jwt, 'jwt-b');
  });
}
