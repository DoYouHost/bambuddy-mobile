import 'package:app_gateway/app_gateway.dart';
import 'dart:convert';

import 'package:bambuddy_mobile/core/app_context.dart';
import 'package:bambuddy_mobile/core/settings/server_profile.dart';
import 'package:bambuddy_mobile/core/watch/watch_config_sync.dart';
import 'package:bambuddy_mobile/core/watch/watch_push.dart';
import 'package:bambuddy_mobile/providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../helpers.dart';
import '../../helpers/fake_watch_connectivity.dart';

// What the phone hands the watch (#72): the Cloudflare Access credential rides
// with the rest, because the watch has no screen to set it up with.

void main() {
  const profile = ServerProfile(
    baseUrl: 'https://printers.example.com',
    authMode: AuthMode.none,
  );
  final token = ServiceToken(
    host: 'printers.example.com',
    clientId: 'abc.access',
    clientSecret: 's3cret',
  );

  Future<Map<String, dynamic>?> pushed({GatewayCredential? edge}) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final watch = FakeWatchConnectivity();
    final container = ProviderContainer(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        serverProfileOverride(profile),
        initialEdgeAccessProvider.overrideWithValue(edge),
        watchConfigSyncProvider.overrideWithValue(
          WatchConfigSync(
            watch: watch,
            credentials: InMemoryCredentialsStore(),
          ),
        ),
      ],
    );
    addTearDown(container.dispose);
    pushConfigToWatch(container.read);
    await Future<void>.delayed(Duration.zero);
    return watch.contexts.isEmpty ? null : watch.contexts.single;
  }

  test('sends the credential the phone presents', () async {
    final map = (await pushed(edge: token))!;
    final back = jsonDecode(map['edge']! as String) as Map<String, dynamic>;
    expect(back['clientId'], 'abc.access');
  });

  test('sends none when the phone has none', () async {
    final map = (await pushed())!;
    expect(map.keys, isNot(contains('edge')));
  });

  group('a sign-out on the phone', () {
    late FakeWatchConnectivity watch;
    late ProviderContainer container;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      watch = FakeWatchConnectivity();
      final vault = InMemoryCredentialsStore();
      container = ProviderContainer(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          credentialsStoreProvider.overrideWithValue(vault),
          watchConfigSyncProvider.overrideWithValue(
            WatchConfigSync(watch: watch, credentials: vault),
          ),
        ],
      );
      addTearDown(container.dispose);
    });

    Future<Map<String, dynamic>> push() async {
      pushConfigToWatch(container.read);
      await pumpEventQueue();
      return watch.contexts.last;
    }

    ServerProfileNotifier server() =>
        container.read(serverProfileProvider.notifier);

    test(
      'replaces the config, its secrets included, with the server left',
      () async {
        await server().save(profile);
        final id = container.read(serverProfileProvider)!.id;
        expect(WatchConfigCodec.decodeSignedOut(await push()), isEmpty);

        await server().clear();
        final map = await push();

        expect(map.keys, unorderedEquals(['v', 'signedOut']));
        expect(WatchConfigCodec.decodeSignedOut(map), {id});
        expect(WatchConfigCodec.decode(map), isNull, reason: 'an older watch');
      },
    );

    test('is still told with the next server, and no more after a sign-in '
        'there', () async {
      const other = ServerProfile(
        baseUrl: 'http://garage.local:8000',
        authMode: AuthMode.none,
      );
      await server().save(profile);
      final id = container.read(serverProfileProvider)!.id;
      await server().clear();
      await server().save(other);

      final onOther = await push();
      expect(WatchConfigCodec.decode(onOther)!.profile.baseUrl, other.baseUrl);
      expect(WatchConfigCodec.decodeSignedOut(onOther), {id});

      await server().save(profile);
      expect(WatchConfigCodec.decodeSignedOut(await push()), isEmpty);
    });

    test('is not written over by a push still reading its secrets', () async {
      final sync = container.read(watchConfigSyncProvider);
      final slow = sync.push(
        const ServerProfile(
          baseUrl: 'http://garage.local:8000',
          authMode: AuthMode.jwt,
        ),
      );
      await sync.pushSignedOut({'a'});
      await slow;
      expect(watch.contexts, hasLength(1));
      expect(WatchConfigCodec.decodeSignedOut(watch.contexts.single), {'a'});
    });

    test('a phone that never had a server sends nothing', () async {
      pushConfigToWatch(container.read);
      await pumpEventQueue();
      expect(watch.contexts, isEmpty);
    });

    test('leaving the demo does not end the watch\'s own', () async {
      await server().save(
        const ServerProfile(
          baseUrl: DemoConfig.baseUrl,
          authMode: AuthMode.none,
        ),
      );
      await server().clear();
      pushConfigToWatch(container.read);
      await pumpEventQueue();
      expect(watch.contexts, isEmpty);
    });
  });
}
