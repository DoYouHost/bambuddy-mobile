import 'package:app_gateway/app_gateway.dart';
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:app_util/app_util.dart' show CustomCa;
import 'package:bambuddy_mobile/core/api/client_cert.dart';
import 'package:bambuddy_mobile/core/api/edge_access.dart';
import 'package:bambuddy_mobile/core/api/tls_overrides.dart';

import 'package:bambuddy_mobile/core/settings/server_profile.dart';
import 'package:bambuddy_mobile/core/settings/settings_repository.dart';
import 'package:bambuddy_mobile/core/watch/watch_config_sync.dart';
import 'package:bambuddy_mobile/providers.dart';
import 'package:bambuddy_mobile/wear/screens/wear_home.dart';
import 'package:bambuddy_mobile/wear/screens/wear_setup_screen.dart';
import 'package:bambuddy_mobile/wear/wear_app.dart';
import 'package:bambuddy_mobile/wear/wear_colours.dart';
import 'package:bambuddy_mobile/wear/wear_theme.dart';
import 'package:bambuddy_mobile/wear/wear_providers.dart';
import 'package:bambuddy_mobile/wear/wear_transport.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers.dart';

/// What an incoming config is allowed to do on its own.
///
/// The phone pushes its profile on every launch, and this app used to apply
/// every one of those straight into the watch's storage — so a phone that had
/// moved to another server silently moved the watch with it, with nothing on
/// screen saying which server it was now on.

const _workshop = ServerProfile(
  baseUrl: 'http://workshop.local:8000',
  authMode: AuthMode.apiKey,
  label: 'Workshop',
);

const _garage = ServerProfile(
  baseUrl: 'http://garage.local:8000',
  authMode: AuthMode.apiKey,
  label: 'Garage',
);

WatchConfig _configFor(ServerProfile profile, {String key = 'bb_secret'}) =>
    WatchConfig(profile: profile, apiKey: key);

/// Counts how often the profile is read back, which is what an invalidate
/// costs — every provider built on it goes with it.
class _CountingProfile extends ServerProfileNotifier {
  _CountingProfile(this._profile);

  final ServerProfile? _profile;
  int builds = 0;

  @override
  ServerProfile? build() {
    builds++;
    return _profile;
  }
}

/// Stores the profile, and then no secret: the Keystore refuses.
class _HalfApplied extends FakeWatchConfigSync {
  late SettingsRepository settings;

  @override
  Future<void> apply(WatchConfig config) async {
    await settings.saveProfile(config.profile);
    throw StateError('keystore');
  }
}

/// A watch has no WebView to ask, and the real channel answers a test never.
class _NoCookies implements GatewayCookieJar {
  const _NoCookies();

  @override
  Future<String?> header(Uri url) async => null;

  @override
  Future<void> flush() async {}

  @override
  Future<void> clear() async {}
}

void main() {
  late FakeWatchConfigSync sync;

  setUp(() => sync = FakeWatchConfigSync());

  tearDown(() => sync.pushes.close());

  /// `WearApp` brings its own MaterialApp, so no `plApp` wrapper.
  Future<ProviderContainer> pumpApp(
    WidgetTester tester, {
    ServerProfile? profile,
    ServerProfileNotifier? notifier,
  }) async {
    final container = await pumpWear(
      tester,
      const WearApp(),
      wrapInApp: false,
      overrides: [
        if (notifier != null)
          serverProfileProvider.overrideWith(() => notifier)
        else
          serverProfileOverride(profile),
        watchConfigSyncProvider.overrideWithValue(sync),
        // The fake's empty fleet keeps `WearHome` off the network: it renders
        // its "no printers" message instead of polling.
        wearTransportProvider.overrideWith(
          (ref) => HybridWearTransport(relay: FakeWearTransport()),
        ),
        edgeCookieJarProvider.overrideWithValue(const _NoCookies()),
        // The platform is asked whether a service runs, and a test answers never.
        inertBackgroundMonitorOverride,
      ],
    );
    // On disk too: what an adopted config brought is stored per server.
    if (profile != null) {
      await container
          .read(sharedPreferencesProvider)
          .setString('server_profile', jsonEncode(profile.toJson()));
    }
    return container;
  }

  testWidgets('a push for the server already running is adopted silently', (
    tester,
  ) async {
    final container = await pumpApp(tester, profile: _workshop);

    // Same server, fresh secret — this is how a rotated JWT reaches the watch,
    // and stopping to ask about it would be noise on every phone launch.
    sync.pushes.add(_configFor(_workshop, key: 'bb_rotated'));
    await tester.pumpAndSettle();

    expect(sync.applied.single.apiKey, 'bb_rotated');
    expect(container.read(pendingWatchConfigProvider), isNull);
  });

  testWidgets('a push naming another server is offered, never applied', (
    tester,
  ) async {
    final container = await pumpApp(tester, profile: _workshop);

    sync.pushes.add(_configFor(_garage));
    await tester.pumpAndSettle();

    expect(sync.applied, isEmpty);
    expect(container.read(pendingWatchConfigProvider)?.profile.label, 'Garage');
  });

  testWidgets('the config it is already running is not re-read', (
    tester,
  ) async {
    final profile = _CountingProfile(_workshop);
    final container = await pumpApp(tester, notifier: profile);
    // As the real sync leaves it; the fake one stores nothing.
    await container.read(settingsRepositoryProvider).saveProfile(_workshop);
    expect(profile.builds, 1);

    // Re-reading the profile rebuilds `wearTransportProvider` with it, which
    // disposes the relay's reply listener under whatever request is on the
    // bridge — and the phone pushes this same config at every launch, so that
    // was a relay timeout charged to every cold start. The rotated secret it
    // carries needs no re-read: `authHeaders` reads the store per request.
    sync.pushes.add(_configFor(_workshop, key: 'bb_rotated'));
    await tester.pumpAndSettle();

    expect(sync.applied.single.apiKey, 'bb_rotated');
    expect(profile.builds, 1, reason: 'nothing about the server changed');
  });

  group('a sign-out on the phone', () {
    setUp(() => FlutterSecureStorage.setMockInitialValues({}));
    tearDown(() => useTls(null, null));

    final token = ServiceToken(
      host: 'workshop.local',
      clientId: 'abc.access',
      clientSecret: 's3cret',
    );

    /// The watch on [_workshop] for real: stored, with its secret and what the
    /// phone sent along.
    Future<ProviderContainer> onWorkshop(WidgetTester tester) async {
      final container = await pumpApp(tester);
      await container.read(serverProfileProvider.notifier).save(_workshop);
      await container
          .read(credentialsStoreProvider)
          .forServer(_workshop.id)
          .writeApiKey('bb_secret');
      await container.read(tlsIdentityProvider.notifier).setEdge(token);
      await tester.pumpAndSettle();
      expect(find.byType(WearHome), findsOneWidget);
      return container;
    }

    void expectLeft(ProviderContainer container) {
      expect(find.byType(WearSetupScreen), findsOneWidget);
      expect(container.read(serverProfileProvider), isNull);
      expect(container.read(settingsRepositoryProvider).loadProfile(), isNull);
      expect(container.read(edgeAccessProvider), isNull);
    }

    testWidgets('signs the watch out of that server, whatever is open', (
      tester,
    ) async {
      final container = await onWorkshop(tester);
      unawaited(
        Navigator.of(tester.element(find.byType(WearHome))).push(
          MaterialPageRoute<void>(builder: (_) => const Text('a printer')),
        ),
      );
      await tester.pumpAndSettle();

      sync.signOuts.add({_workshop.id});
      await tester.pumpAndSettle();

      expectLeft(container);
      expect(find.text('a printer'), findsNothing);
      expect(
        await container
            .read(credentialsStoreProvider)
            .forServer(_workshop.id)
            .readApiKey(),
        isNull,
      );
    });

    testWidgets('of another server leaves the watch where it is', (
      tester,
    ) async {
      final container = await onWorkshop(tester);

      sync.signOuts.add({_garage.id});
      await tester.pumpAndSettle();

      expect(find.byType(WearHome), findsOneWidget);
      expect(container.read(edgeAccessProvider), token);
    });

    testWidgets('of one left over on the watch takes that one alone', (
      tester,
    ) async {
      final container = await onWorkshop(tester);
      final settings = container.read(settingsRepositoryProvider);
      await settings.saveProfile(_garage);
      await settings.saveProfile(_workshop);
      await container
          .read(credentialsStoreProvider)
          .forServer(_garage.id)
          .writeApiKey('left');

      sync.signOuts.add({_garage.id});
      await tester.pumpAndSettle();

      expect([for (final s in settings.loadServers()) s.id], [_workshop.id]);
      expect(
        await container
            .read(credentialsStoreProvider)
            .forServer(_garage.id)
            .readApiKey(),
        isNull,
      );
      expect(find.byType(WearHome), findsOneWidget);
    });

    testWidgets('of some other server does not undo a handover that stopped '
        'half-way', (tester) async {
      final half = sync = _HalfApplied();
      final container = await pumpApp(
        tester,
        notifier: ServerProfileNotifier(),
      );
      half.settings = container.read(settingsRepositoryProvider);
      await half.settings.saveProfile(_workshop);
      container.invalidate(serverProfileProvider);
      await tester.pumpAndSettle();
      final pending = container.read(pendingWatchConfigProvider.notifier);
      await expectLater(pending.adopt(_configFor(_garage)), throwsStateError);
      await tester.pumpAndSettle();

      sync.signOuts.add({'somewhere else'});
      await tester.pumpAndSettle();

      expect(container.read(serverProfileProvider)?.baseUrl, _garage.baseUrl);
      expect(
        [for (final s in half.settings.loadServers()) s.baseUrl],
        [_garage.baseUrl],
      );
    });

    testWidgets('withdraws an offer of that server', (tester) async {
      final container = await pumpApp(tester);
      final offered = _garage.withId(_garage.id);
      sync.pushes.add(_configFor(offered));
      await tester.pumpAndSettle();
      expect(container.read(pendingWatchConfigProvider), isNotNull);

      sync.signOuts.add({_garage.id});
      await tester.pumpAndSettle();

      expect(container.read(pendingWatchConfigProvider), isNull);
    });

    testWidgets('while the watch app was closed is heard at its start', (
      tester,
    ) async {
      sync = FakeWatchConfigSync(latchedSignedOut: {_workshop.id});
      final container = await pumpApp(tester, profile: _workshop);
      await tester.pumpAndSettle();

      expect(find.byType(WearSetupScreen), findsOneWidget);
      expect(container.read(serverProfileProvider), isNull);
    });
  });

  group('the CA', () {
    late HttpOverrides? saved;
    setUp(() => saved = HttpOverrides.current);
    tearDown(() => HttpOverrides.global = saved);

    final ca = CustomCa.parse(
      'root.pem',
      File('test/fixtures/tls/ca.pem').readAsBytesSync(),
    );
    WatchConfig withCa(CustomCa? ca) =>
        WatchConfig(profile: _workshop, apiKey: 'bb_secret', ca: ca);

    testWidgets('rides along on a silent adopt and rebuilds the client', (
      tester,
    ) async {
      final container = await pumpApp(tester, profile: _workshop);
      final before = container.read(apiClientProvider);

      sync.pushes.add(withCa(ca));
      await tester.pumpAndSettle();

      expect(container.read(customCaProvider)?.name, 'root.pem');
      expect(
        container.read(settingsRepositoryProvider).loadCustomCa()?.pem,
        ca!.pem,
      );
      expect(HttpOverrides.current, isNot(same(saved)));
      // Dio keeps the HttpClient of its first request, so the old one would
      // never trust the CA. Rebuilt through `bareDioProvider`.
      expect(container.read(apiClientProvider), isNot(same(before)));
    });

    testWidgets('is stored before the profile is', (tester) async {
      sync = FakeWatchConfigSync(applyGate: Completer<void>());
      final container = await pumpApp(tester, profile: _workshop);

      final adopting = container
          .read(pendingWatchConfigProvider.notifier)
          .adopt(withCa(ca));
      await tester.pump();

      // A profile written first and a CA write that then failed left a server
      // the watch could not reach after every restart.
      expect(container.read(customCaProvider)?.name, 'root.pem');
      sync.applyGate!.complete();
      await adopting;
    });

    testWidgets('the same CA again keeps the client', (tester) async {
      final container = await pumpApp(tester, profile: _workshop);
      await container
          .read(pendingWatchConfigProvider.notifier)
          .adopt(withCa(ca));
      final before = container.read(apiClientProvider);

      await container
          .read(pendingWatchConfigProvider.notifier)
          .adopt(withCa(ca));

      expect(container.read(apiClientProvider), same(before));
    });

    testWidgets('a phone that dropped its CA clears the watch\'s', (
      tester,
    ) async {
      final container = await pumpApp(tester, profile: _workshop);
      await container
          .read(pendingWatchConfigProvider.notifier)
          .adopt(withCa(ca));

      await container
          .read(pendingWatchConfigProvider.notifier)
          .adopt(withCa(null));

      expect(container.read(customCaProvider), isNull);
      expect(container.read(settingsRepositoryProvider).loadCustomCa(), isNull);
    });
  });

  group('the client certificate', () {
    late HttpOverrides? saved;
    setUp(() {
      saved = HttpOverrides.current;
      FlutterSecureStorage.setMockInitialValues({});
    });
    tearDown(() {
      useTls(null, null);
      HttpOverrides.global = saved;
    });

    final cert = ClientCert.parse(
      'phone.p12',
      File('test/fixtures/tls/client.p12').readAsBytesSync(),
      'fixture',
    ).cert;
    WatchConfig withCert(ClientCert? cert) =>
        WatchConfig(profile: _workshop, apiKey: 'bb_secret', clientCert: cert);

    testWidgets('rides along on a silent adopt and rebuilds the client', (
      tester,
    ) async {
      final container = await pumpApp(tester, profile: _workshop);
      final before = container.read(apiClientProvider);

      sync.pushes.add(withCert(cert));
      await tester.pumpAndSettle();

      expect(container.read(clientCertProvider), cert);
      expect(
        await loadClientCert(container.read(settingsRepositoryProvider)),
        cert,
      );
      expect(container.read(apiClientProvider), isNot(same(before)));
    });

    testWidgets('two pushes in a row are adopted one after the other', (
      tester,
    ) async {
      final gate = Completer<void>();
      addTearDown(() => gate.isCompleted ? null : gate.complete());
      sync = FakeWatchConfigSync(applyGate: gate);
      final container = await pumpApp(tester, profile: _workshop);
      final adopt = container.read(pendingWatchConfigProvider.notifier).adopt;

      final added = adopt(withCert(cert));
      final removed = adopt(withCert(null));
      await tester.pump();
      expect(sync.applied, hasLength(1), reason: 'the second waits its turn');

      gate.complete();
      await Future.wait([added, removed]);
      expect(sync.applied, hasLength(2));
      expect(container.read(clientCertProvider), isNull);
      expect(
        container.read(settingsRepositoryProvider).loadHasClientCert(),
        isFalse,
      );
    });

    testWidgets('a phone that dropped it clears the watch\'s', (tester) async {
      final container = await pumpApp(tester, profile: _workshop);
      final adopt = container.read(pendingWatchConfigProvider.notifier).adopt;
      await adopt(withCert(cert));
      expect(container.read(clientCertProvider), cert);

      await adopt(withCert(null));

      expect(container.read(clientCertProvider), isNull);
      expect(
        container.read(settingsRepositoryProvider).loadHasClientCert(),
        isFalse,
      );
    });
  });

  group('the Cloudflare Access credential', () {
    setUp(() => FlutterSecureStorage.setMockInitialValues({}));
    tearDown(() => useTls(null, null));

    final token = ServiceToken(
      host: 'workshop.example.com',
      clientId: 'abc.access',
      clientSecret: 's3cret',
    );
    WatchConfig withEdge(GatewayCredential? edge) =>
        WatchConfig(profile: _workshop, apiKey: 'bb_secret', edge: edge);

    testWidgets('rides along on a silent adopt, stored and presented', (
      tester,
    ) async {
      final container = await pumpApp(tester, profile: _workshop);

      sync.pushes.add(withEdge(token));
      await tester.pumpAndSettle();

      expect(container.read(edgeAccessProvider), isA<ServiceToken>());
      expect(
        await loadEdgeAccess(container.read(settingsRepositoryProvider)),
        isA<ServiceToken>(),
      );
      expect(presentedEdgeAccess(), isA<ServiceToken>());
    });

    testWidgets('a phone that dropped it clears the watch\'s', (tester) async {
      final container = await pumpApp(tester, profile: _workshop);
      final adopt = container.read(pendingWatchConfigProvider.notifier).adopt;
      await adopt(withEdge(token));
      expect(container.read(edgeAccessProvider), isNotNull);

      await adopt(withEdge(null));

      expect(container.read(edgeAccessProvider), isNull);
      expect(presentedEdgeAccess(), isNull);
      expect(
        container.read(settingsRepositoryProvider).loadHasEdgeAccess(),
        isFalse,
      );
    });

    testWidgets('the certificates a push carries are kept with it', (
      tester,
    ) async {
      // setAll replaces setBoth on the watch: a push with a credential and no
      // CA must not leave the CA of an earlier one behind.
      final container = await pumpApp(tester, profile: _workshop);
      final adopt = container.read(pendingWatchConfigProvider.notifier).adopt;
      await adopt(
        WatchConfig(
          profile: _workshop,
          apiKey: 'bb_secret',
          edge: token,
          ca: CustomCa.parse(
            'a.pem',
            File('test/fixtures/tls/ca.pem').readAsBytesSync(),
          ),
        ),
      );
      expect(container.read(customCaProvider), isNotNull);

      await adopt(withEdge(token));

      expect(container.read(customCaProvider), isNull);
      expect(container.read(edgeAccessProvider), isA<ServiceToken>());
    });
  });

  testWidgets('adopting a different server does re-read it', (tester) async {
    final profile = _CountingProfile(_workshop);
    final container = await pumpApp(tester, notifier: profile);

    // The switch the setup screen offers, taken.
    await container
        .read(pendingWatchConfigProvider.notifier)
        .adopt(_configFor(_garage));
    await tester.pumpAndSettle();

    expect(profile.builds, 2);
  });

  testWidgets('with nothing configured the push still waits for a tap', (
    tester,
  ) async {
    final container = await pumpApp(tester);

    sync.pushes.add(_configFor(_workshop));
    await tester.pumpAndSettle();

    expect(sync.applied, isEmpty);
    expect(container.read(pendingWatchConfigProvider), isNotNull);
    // And the setup screen is what shows it. English here, not Polish: this
    // pumps `WearApp`, which builds its own MaterialApp on the system locale,
    // rather than the `plApp` harness the other wear tests wrap widgets in.
    await revealOnWatch(tester, find.text('Use this server'));
    expect(find.text('Use this server'), findsOneWidget);
  });

  group("the phone's accent", () {
    const blue = (
      seed: Color(0xFF2E7DD7),
      variant: DynamicSchemeVariant.tonalSpot,
    );
    Color primary(WidgetTester tester) => Theme.of(
      tester.element(find.byType(Scaffold).first),
    ).colorScheme.primary;

    testWidgets('is taken from a push that is only offered', (tester) async {
      final container = await pumpApp(tester, profile: _workshop);

      sync.pushes.add(
        WatchConfig(profile: _garage, apiKey: 'bb_secret', accent: blue),
      );
      await tester.pumpAndSettle();

      expect(sync.applied, isEmpty);
      expect(container.read(wearPhoneAccentProvider), blue);
      expect(primary(tester), wearSeedScheme(blue).primary);
    });

    testWidgets('a live push beats the latched one read at cold start', (
      tester,
    ) async {
      final gate = Completer<void>();
      sync = FakeWatchConfigSync(
        pending: WatchConfig(profile: _garage, apiKey: 'bb_old', accent: blue),
        pendingGate: gate,
      );
      final container = await pumpApp(tester, profile: _workshop);

      sync.pushes.add(_configFor(_workshop, key: 'bb_new'));
      await tester.pumpAndSettle();
      gate.complete();
      await tester.pumpAndSettle();

      expect(container.read(wearPhoneAccentProvider), isNull);
      expect(container.read(pendingWatchConfigProvider), isNull);
      expect(sync.applied.single.apiKey, 'bb_new');
    });

    testWidgets('the face choice comes with it, and goes with it', (
      tester,
    ) async {
      final container = await pumpApp(tester, profile: _workshop);
      sync.pushes.add(
        WatchConfig(
          profile: _workshop,
          apiKey: 'bb_secret',
          accent: blue,
          watchFace: true,
        ),
      );
      await tester.pumpAndSettle();
      expect(container.read(wearFaceColoursProvider), isTrue);

      sync.pushes.add(_configFor(_workshop));
      await tester.pumpAndSettle();
      expect(container.read(wearFaceColoursProvider), isFalse);
    });

    testWidgets('goes back to green when the phone does', (tester) async {
      final container = await pumpApp(tester, profile: _workshop);
      sync.pushes.add(
        WatchConfig(profile: _workshop, apiKey: 'bb_secret', accent: blue),
      );
      await tester.pumpAndSettle();

      sync.pushes.add(_configFor(_workshop));
      await tester.pumpAndSettle();

      expect(container.read(wearPhoneAccentProvider), isNull);
      expect(primary(tester), wearTheme().colorScheme.primary);
    });
  });
}
