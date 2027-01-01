import 'dart:async';

import 'package:bambuddy_mobile/core/api/api_client.dart';
import 'package:bambuddy_mobile/core/api/capabilities/server_flavor.dart';
import 'package:bambuddy_mobile/core/auth/credentials_store.dart';
import 'package:bambuddy_mobile/core/settings/server_profile.dart';
import 'package:bambuddy_mobile/core/settings/settings_repository.dart';
import 'package:bambuddy_mobile/providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// A store whose write of a printbuddy profile is held until the test says so:
/// the slow disk that lets a report heard before a logout land after it.
class _HeldWrite extends SettingsRepository {
  _HeldWrite(super.prefs);

  final release = Completer<void>();

  @override
  Future<ServerProfile> saveProfile(ServerProfile profile) async {
    if (profile.flavor == ServerFlavor.printbuddy) await release.future;
    return super.saveProfile(profile);
  }
}

/// What the profile does with the flavor a server reports about itself, and
/// what that costs the rest of the app (docs/20-printbuddy-support.md §4.1): a real
/// flip rebuilds the client — and with it every repository and its latches — and
/// anything else rebuilds nothing.
void main() {
  const url = 'http://192.168.1.10:8000';
  late SettingsRepository settings;
  late ProviderContainer container;
  late List<ApiClient> built;

  /// A profile stored by [stored] (`null` = written by a build before flavors).
  Future<void> setUpProfile({
    ServerFlavor? stored,
    String? label,
    SettingsRepository Function(SharedPreferences)? store,
  }) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    settings = (store ?? SettingsRepository.new)(prefs);
    await settings.saveProfile(
      ServerProfile(
        baseUrl: url,
        authMode: AuthMode.apiKey,
        flavor: stored,
        label: label,
      ),
    );
    container = ProviderContainer(
      retry: neverRetry,
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        settingsRepositoryProvider.overrideWithValue(settings),
        credentialsStoreProvider.overrideWithValue(InMemoryCredentialsStore()),
      ],
    );
    addTearDown(container.dispose);
    built = [];
    container.listen(
      apiClientProvider,
      (_, next) => built.add(next),
      fireImmediately: true,
    );
    built.clear();
  }

  ServerProfileNotifier notifier() =>
      container.read(serverProfileProvider.notifier);

  test('a profile written before flavors reads as a bambuddy', () async {
    await setUpProfile();

    final profile = container.read(serverProfileProvider)!;
    expect(profile.flavor, isNull);
    expect(profile.effectiveFlavor, ServerFlavor.bambuddy);
  });

  test('null becoming bambuddy is stored and rebuilds nothing', () async {
    // Every install does this once, on the first launch after the upgrade.
    await setUpProfile();

    await notifier().observeFlavor(
      ServerFlavor.bambuddy,
      serverId: serverTag(url),
    );

    expect(settings.loadProfile()!.flavor, ServerFlavor.bambuddy);
    await container.pump();
    expect(built, isEmpty, reason: 'no client, repository or socket rebuilt');
  });

  test(
    'a flip to printbuddy under an unchanged URL rebuilds the client',
    () async {
      // No tap on "Change server": the server behind the address was replaced.
      await setUpProfile(stored: ServerFlavor.bambuddy);

      await notifier().observeFlavor(
        ServerFlavor.printbuddy,
        serverId: serverTag(url),
      );

      expect(settings.loadProfile()!.flavor, ServerFlavor.printbuddy);
      expect(
        container.read(serverProfileProvider)!.flavor,
        ServerFlavor.printbuddy,
      );
      await container.pump();
      expect(built, hasLength(1));
    },
  );

  test(
    'a first observation of printbuddy over an unflavored profile flips once',
    () async {
      await setUpProfile();

      await notifier().observeFlavor(
        ServerFlavor.printbuddy,
        serverId: serverTag(url),
      );
      await notifier().observeFlavor(
        ServerFlavor.printbuddy,
        serverId: serverTag(url),
      );

      await container.pump();
      expect(built, hasLength(1), reason: 'the second report changes nothing');
    },
  );

  test('back to bambuddy is a flip as well', () async {
    await setUpProfile(stored: ServerFlavor.printbuddy);

    await notifier().observeFlavor(
      ServerFlavor.bambuddy,
      serverId: serverTag(url),
    );

    await container.pump();
    expect(built, hasLength(1));
    expect(settings.loadProfile()!.flavor, ServerFlavor.bambuddy);
  });

  test('nothing is written for a demo profile or without one', () async {
    await setUpProfile();
    await notifier().clear();
    built.clear();

    await notifier().observeFlavor(
      ServerFlavor.printbuddy,
      serverId: serverTag(url),
    );

    expect(settings.loadProfile(), isNull);
    await container.pump();
    expect(built, isEmpty);
  });

  group('a report that arrives out of turn', () {
    test('after a logout does not bring the profile back', () async {
      // The read was in flight when the user tapped "Logout", and its write is
      // slow: it would land after the clear.
      late _HeldWrite held;
      await setUpProfile(
        stored: ServerFlavor.bambuddy,
        store: (prefs) => held = _HeldWrite(prefs),
      );

      final heard = notifier().observeFlavor(
        ServerFlavor.printbuddy,
        serverId: serverTag(url),
      );
      final loggedOut = notifier().clear();
      await pumpEventQueue();
      held.release.complete();
      await Future.wait([heard, loggedOut]);

      expect(container.read(serverProfileProvider), isNull);
      expect(settings.loadProfile(), isNull);
    });

    test(
      'about the server the user left changes the new one nothing',
      () async {
        await setUpProfile(stored: ServerFlavor.bambuddy);
        const other = 'http://192.168.1.20:8000';

        final saved = notifier().save(
          const ServerProfile(baseUrl: other, authMode: AuthMode.jwt),
        );
        final heard = notifier().observeFlavor(
          ServerFlavor.printbuddy,
          serverId: serverTag(url),
        );
        await Future.wait([saved, heard]);

        final profile = container.read(serverProfileProvider)!;
        expect(profile.baseUrl, other);
        expect(profile.flavor, isNull);
        expect(settings.loadProfile()!.baseUrl, other);
        expect(settings.loadProfile()!.flavor, isNull);
      },
    );
  });

  group('save', () {
    test('a connect that observed nothing keeps the known flavor', () async {
      // A gated version route (401/403) says nothing about who is behind it.
      await setUpProfile(stored: ServerFlavor.printbuddy);

      await notifier().save(
        const ServerProfile(baseUrl: url, authMode: AuthMode.jwt),
      );

      expect(
        container.read(serverProfileProvider)!.flavor,
        ServerFlavor.printbuddy,
      );
      expect(settings.loadProfile()!.flavor, ServerFlavor.printbuddy);
    });

    test('another address does not inherit it', () async {
      await setUpProfile(stored: ServerFlavor.printbuddy);

      await notifier().save(
        const ServerProfile(
          baseUrl: 'http://192.168.1.20:8000',
          authMode: AuthMode.jwt,
        ),
      );

      expect(container.read(serverProfileProvider)!.flavor, isNull);
    });

    test('an observed flavor replaces the known one', () async {
      await setUpProfile(stored: ServerFlavor.printbuddy);

      await notifier().save(
        const ServerProfile(
          baseUrl: url,
          authMode: AuthMode.jwt,
          flavor: ServerFlavor.bambuddy,
        ),
      );

      expect(
        container.read(serverProfileProvider)!.flavor,
        ServerFlavor.bambuddy,
      );
    });

    test('renaming the server rebuilds no client', () async {
      // The client is built from address, auth mode and flavor only.
      await setUpProfile(stored: ServerFlavor.bambuddy);

      await notifier().save(
        const ServerProfile(
          baseUrl: url,
          authMode: AuthMode.apiKey,
          flavor: ServerFlavor.bambuddy,
          label: 'Workshop',
        ),
      );

      await container.pump();
      expect(built, isEmpty);
    });

    test('a different auth mode does rebuild it', () async {
      await setUpProfile(stored: ServerFlavor.bambuddy);

      await notifier().save(
        const ServerProfile(
          baseUrl: url,
          authMode: AuthMode.jwt,
          flavor: ServerFlavor.bambuddy,
        ),
      );

      await container.pump();
      expect(built, hasLength(1));
    });
  });
}
