import 'dart:async';

import 'package:app_server/app_server.dart';
import 'package:bambuddy_mobile/core/api/ws_messages.dart';
import 'package:bambuddy_mobile/core/network/server_address.dart';
import 'package:bambuddy_mobile/core/settings/server_profile.dart';
import 'package:bambuddy_mobile/core/notifications/background_monitor.dart';
import 'package:bambuddy_mobile/core/notifications/background_sync.dart';
import 'package:bambuddy_mobile/core/notifications/finish_alert_memory.dart';
import 'package:bambuddy_mobile/core/notifications/finish_photo_notifier.dart';
import 'package:bambuddy_mobile/core/settings/settings_repository.dart';
import 'package:bambuddy_mobile/core/watch/watch_config_sync.dart';
import 'package:bambuddy_mobile/core/watch/wear_relay_handler.dart';
import 'package:bambuddy_mobile/features/dashboard/background_handover.dart';
import 'package:bambuddy_mobile/features/notifications/finish_photo_providers.dart';
import 'package:bambuddy_mobile/providers.dart';
import 'package:bambuddy_mobile/core/widget/widget_publisher.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart' show StateProvider;
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:watch_connectivity/watch_connectivity.dart';

import '../../helpers.dart';
import '../../helpers/fake_watch_connectivity.dart';
import '../../helpers/two_addresses.dart';

/// Who watches the printers across the app's lifecycle. Run on a bare
/// container on purpose: no screen is mounted in any of these, which is the
/// point of the hand-over living in the app.
void main() {
  late SharedPreferences prefs;
  late List<String> order;
  late _Service service;
  late _Relay relay;
  late _Hunt hunt;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
    order = [];
    service = _Service(order);
    relay = _Relay(order);
    hunt = _Hunt(order, prefs);
  });

  ProviderContainer app(
    WidgetTester tester, {
    bool profile = true,
    List<Override> extra = const [],
  }) {
    final container = ProviderContainer(
      retry: neverRetry,
      overrides: layerOverrides([
        sharedPreferencesProvider.overrideWithValue(prefs),
        credentialsStoreProvider.overrideWithValue(InMemoryCredentialsStore()),
        profile ? fakeServerProfileOverride() : noServerProfileOverride,
        backgroundMonitorProvider.overrideWithValue(service),
        wearRelayHandlerProvider.overrideWithValue(relay),
        finishPhotoNotifierProvider.overrideWithValue(profile ? hunt : null),
        tokenRefresherProvider.overrideWithValue(null),
        cameraTokenRefresherProvider.overrideWithValue(null),
        mediaAuthRefresherProvider.overrideWithValue(null),
      ], extra),
    );
    addTearDown(container.dispose);
    return container;
  }

  // AppLifecycleListener recognises transitions, not states.
  Future<void> background(WidgetTester tester) async {
    for (final s in const [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(s);
    }
    await tester.pump();
  }

  Future<void> foreground(WidgetTester tester) async {
    for (final s in const [
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(s);
    }
    await tester.pump();
  }

  Future<void> launch(WidgetTester tester, ProviderContainer container) async {
    container.read(backgroundHandoverProvider).start();
    await tester.pump();
    order.clear();
  }

  group('coming up', () {
    // A service Android restarted after a swipe-away answers the watch and
    // hunts photos on its own. The relay used to start in `app.dart` before
    // the dashboard's first frame had stopped it.
    testWidgets('a surviving service is stopped before anything is taken', (
      tester,
    ) async {
      service.running = true;

      app(tester).read(backgroundHandoverProvider).start();
      await tester.pump();

      expect(order, ['service stopped', 'relay started', 'hunt started']);
    });

    testWidgets('with no service running, the relay and the hunt start', (
      tester,
    ) async {
      app(tester).read(backgroundHandoverProvider).start();
      await tester.pump();

      expect(order, ['relay started', 'hunt started']);
    });

    testWidgets('started twice, it listens once', (tester) async {
      final handover = app(tester).read(backgroundHandoverProvider)
        ..start()
        ..start();
      await tester.pump();
      order.clear();

      await background(tester);

      expect(order.where((e) => e == 'service started'), hasLength(1));
      handover.dispose();
    });

    // The watch is told the phone has no server; nothing else exists yet.
    testWidgets('without a server only the relay starts', (tester) async {
      app(tester, profile: false).read(backgroundHandoverProvider).start();
      await tester.pump();

      expect(order, ['relay started']);
    });
  });

  group('pause and resume', () {
    testWidgets('the service takes over, then gives everything back', (
      tester,
    ) async {
      await launch(tester, app(tester));

      await background(tester);
      expect(order, ['relay stopped', 'hunt stopped', 'service started']);
      expect(service.running, isTrue);

      order.clear();
      await foreground(tester);
      expect(order, ['service stopped', 'relay started', 'hunt started']);
    });

    // A stop that threw says nothing about whether the service is still up.
    // Taking the relay and the hunt anyway risks two of each; leaving them
    // costs this foreground session its photos, which is the cheaper mistake.
    testWidgets('coming back asks which network it is', (tester) async {
      const profile = ServerProfile(
        baseUrl: 'https://remote.lan',
        localUrl: 'http://home.lan',
        authMode: AuthMode.none,
      );
      final network = FakeNetwork();
      final selector = AddressSelector(
        addresses: addressesOf(profile, ['Home']),
        network: network,
        probe: (_) async => true,
      );
      addTearDown(selector.dispose);
      await selector.start();
      final container = app(
        tester,
        extra: [addressSelectorProvider.overrideWithValue(selector)],
      );
      await launch(tester, container);
      await background(tester);
      // Left meanwhile, and nothing said so.
      network.reading = const NotOnWifi();
      expect(selector.onLocal, isTrue);

      await foreground(tester);
      expect(network.reads, 2);
      expect(selector.onLocal, isFalse);
      selector.dispose();
    });

    testWidgets('the widgets change hands with the service', (tester) async {
      var writes = 0;
      Completer<void>? slow;
      const channel = MethodChannel('home_widget');
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(channel, (
        call,
      ) async {
        final args = call.arguments;
        if (call.method == 'saveWidgetData' &&
            args is Map &&
            args['id'] == 'fleet') {
          writes++;
        }
        return switch (call.method) {
          'getInstalledWidgets' => await (slow?.future ?? Future.value()).then(
            (_) => <Object?>[],
          ),
          'getWidgetData' => null,
          _ => true,
        };
      });
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          channel,
          null,
        ),
      );
      Future<void> publish({String server = 'http://a'}) =>
          WidgetPublisher.publish(
            const {},
            pl,
            server: server,
            describeHms: null,
            fetchCover: (_) async => null,
          );
      await launch(tester, app(tester));
      slow = Completer<void>();
      final late = publish();
      await background(tester);
      slow.complete();
      await late;
      expect(writes, 0, reason: 'the service draws them once it runs');

      await publish();
      await publish();
      expect(writes, 1);

      await foreground(tester);
      await publish();

      expect(writes, 2);

      service.startGate = Completer<void>();
      slow = Completer<void>();
      final last = publish(server: 'http://b');
      await background(tester);
      slow.complete();
      await last;
      expect(writes, 3, reason: 'no service yet, so nothing else would');
      service.startGate!.complete();
      await tester.pump();

      await foreground(tester);
      service
        ..startGate = null
        ..startRefused = true;
      slow = Completer<void>();
      final only = publish(server: 'http://c');
      await background(tester);
      slow.complete();
      await only;
      expect(writes, 4, reason: 'Android refused the service');
    });

    testWidgets('a stop that fails takes nothing back', (tester) async {
      await launch(tester, app(tester));
      await background(tester);
      order.clear();

      service.stopFails = true;
      // The failure goes on to the uncaught handler, as a bug in the app does.
      Object? uncaught;
      await runZonedGuarded(
        () => foreground(tester),
        (error, _) => uncaught = error,
      );

      expect(uncaught, isStateError);
      expect(order, isEmpty);
    });

    testWidgets('with monitoring switched off the service never starts', (
      tester,
    ) async {
      await prefs.setBool('bg_monitoring_enabled', false);
      await launch(tester, app(tester));

      await background(tester);

      expect(service.running, isFalse);
      expect(order, ['hunt stopped'], reason: 'the relay stays with the UI');
    });

    testWidgets('without a server a pause starts nothing', (tester) async {
      await launch(tester, app(tester, profile: false));

      await background(tester);

      expect(order, isEmpty);
    });

    testWidgets(
      'with the selected server muted the service runs for the others '
      'and the relay stays here; with all muted it does not start',
      (tester) async {
        final settings = SettingsRepository(prefs);
        final other = await settings.saveProfile(
          const ServerProfile(baseUrl: 'http://b', authMode: AuthMode.none),
        );
        final container = app(
          tester,
          extra: [
            serverProfileProvider.overrideWith(ServerProfileNotifier.new),
          ],
        );
        final selected = await settings.saveProfile(
          const ServerProfile(baseUrl: 'http://a', authMode: AuthMode.none),
        );
        await container
            .read(alertsMutedProvider(selected.id).notifier)
            .set(true);
        expect(container.read(alertsMutedProvider(selected.id)), isTrue);
        expect(container.read(alertsMutedProvider(other.id)), isFalse);
        await launch(tester, container);
        await background(tester);
        expect(service.running, isTrue);
        expect(order, isNot(contains('relay stopped')));
        await foreground(tester);

        await container.read(alertsMutedProvider(other.id).notifier).set(true);
        await tester.pump(const Duration(milliseconds: 1));
        order.clear();
        await background(tester);
        expect(service.running, isFalse);
        expect(order, ['hunt stopped']);
      },
    );

    testWidgets('a notifier rebuilt in the foreground is started', (
      tester,
    ) async {
      final rebuild = StateProvider<int>((_) => 0);
      final container = app(
        tester,
        extra: [
          finishPhotoNotifierProvider.overrideWith((ref) {
            ref.watch(rebuild);
            return _Hunt(order, prefs);
          }),
        ],
      );
      await launch(tester, container);

      container.read(rebuild.notifier).state++;
      // A bare container flushes on a timer, not on a frame.
      await tester.pump(const Duration(milliseconds: 1));

      expect(order, ['hunt started']);
    });

    testWidgets('one rebuilt in the background is left stopped', (
      tester,
    ) async {
      final rebuild = StateProvider<int>((_) => 0);
      final container = app(
        tester,
        extra: [
          finishPhotoNotifierProvider.overrideWith((ref) {
            ref.watch(rebuild);
            return _Hunt(order, prefs);
          }),
        ],
      );
      await launch(tester, container);
      await background(tester);
      order.clear();

      container.read(rebuild.notifier).state++;
      // A bare container flushes on a timer, not on a frame.
      await tester.pump(const Duration(milliseconds: 1));

      expect(order, isEmpty);
    });
  });

  group('another server', () {
    const a = ServerProfile(baseUrl: 'http://a', authMode: AuthMode.none);
    late SwitchableProfile server;
    late FakeWatchConnectivity watch;

    Future<ProviderContainer> launched(WidgetTester tester) async {
      server = SwitchableProfile(a);
      watch = FakeWatchConnectivity();
      final container = app(
        tester,
        extra: [
          serverProfileProvider.overrideWith(() => server),
          watchConnectivityProvider.overrideWithValue(watch),
          homeNetworksStoreProvider.overrideWithValue(FakeHomeNetworks()),
        ],
      );
      await launch(tester, container);
      return container;
    }

    testWidgets('selected in front starts nothing', (tester) async {
      await launched(tester);
      server.moveTo('http://b');
      await tester.pump(const Duration(milliseconds: 1));
      expect(order, isNot(contains('service started')));
      expect(order, isNot(contains('service stopped')));
    });

    testWidgets('selected behind tells the service, which goes on with the '
        'others', (tester) async {
      await launched(tester);
      await background(tester);
      order.clear();

      server.moveTo('http://b');
      await tester.pump(const Duration(milliseconds: 1));
      expect(order.toSet(), {'service told: servers'});

      order.clear();
      server.set(null);
      await tester.pump(const Duration(milliseconds: 1));
      expect(service.running, isFalse, reason: 'there is nothing to watch');
    });

    testWidgets('removed while this one is selected is told to the '
        'watch', (tester) async {
      final settings = SettingsRepository(prefs);
      await settings.saveProfile(
        const ServerProfile(baseUrl: 'http://b', authMode: AuthMode.none),
      );
      await settings.saveProfile(a);
      final container = await launched(tester);
      watch.contexts.clear();

      // Real platform answers: the secure storage and the cookie store.
      await tester.runAsync(() async {
        await container
            .read(serverProfileProvider.notifier)
            .remove(serverTag('http://b'));
        await pumpEventQueue(times: 50);
      });
      await tester.pump(const Duration(milliseconds: 1));

      expect(WatchConfigCodec.decodeSignedOut(watch.contexts.single), {
        serverTag('http://b'),
      });
      expect(watch.contexts.single['baseUrl'], 'http://a');
    });
  });

  group('several servers', () {
    late SettingsRepository settings;
    late ServerProfile a;
    late ServerProfile b;
    late ProviderContainer container;

    Future<void> launched(WidgetTester tester) async {
      settings = SettingsRepository(prefs);
      b = await settings.saveProfile(
        const ServerProfile(baseUrl: 'http://b', authMode: AuthMode.none),
      );
      a = await settings.saveProfile(
        const ServerProfile(baseUrl: 'http://a', authMode: AuthMode.none),
      );
      container = app(
        tester,
        extra: [
          serverProfileProvider.overrideWith(ServerProfileNotifier.new),
          finishPhotoNotifierProvider.overrideWith((ref) {
            ref.watch(serverProfileProvider);
            return _Hunt(order, prefs);
          }),
        ],
      );
      container.read(backgroundHandoverProvider).start();
      await tester.pump(const Duration(milliseconds: 1));
    }

    List<String> watched() => [
      for (final s in settings.loadServiceServers()) s.baseUrl,
    ];

    testWidgets(
      'in front the service watches the one not on screen, and behind '
      'both, told and not started again',
      (tester) async {
        await launched(tester);
        expect(order, ['relay started', 'hunt started', 'service started']);
        expect(watched(), ['http://b']);

        order.clear();
        await background(tester);
        expect(order, [
          'relay stopped',
          'hunt stopped',
          'service told: servers',
        ]);
        expect(service.running, isTrue);
        expect(watched(), ['http://a', 'http://b']);

        order.clear();
        await foreground(tester);
        expect(order, [
          'service stopped',
          'relay started',
          'hunt started',
          'service started',
        ]);
        expect(watched(), ['http://b']);
      },
    );

    testWidgets('another one on screen: the service is told', (tester) async {
      await launched(tester);
      order.clear();
      await tester.runAsync(
        () => container.read(serverProfileProvider.notifier).select(b.id),
      );
      // The queue lives in the test's time and the selection ran in real time: what
      // one hands to the other takes a turn of each.
      for (var i = 0; i < 5; i++) {
        await tester.pump(const Duration(milliseconds: 1));
        await tester.runAsync(pumpEventQueue);
      }
      expect(order.toSet(), contains('service told: servers'));
      expect(order, isNot(contains('service stopped')));
      expect(watched(), ['http://a']);
    });

    testWidgets('the other one muted, unmuted, and monitoring switched on '
        'again', (tester) async {
      await launched(tester);
      Future<void> mute(bool muted) async {
        await container.read(alertsMutedProvider(b.id).notifier).set(muted);
        await tester.pump(const Duration(milliseconds: 1));
      }

      await mute(true);
      expect(service.running, isFalse);
      await mute(false);
      expect(service.running, isTrue);

      final monitoring = container.read(bgMonitoringEnabledProvider.notifier);
      await monitoring.set(false);
      await container.read(backgroundHandoverProvider).stopDisabledService();
      expect(service.running, isFalse);
      await monitoring.set(true);
      await tester.pump(const Duration(milliseconds: 1));
      expect(service.running, isTrue);
      expect(settings.loadAlertsMuted(a.id), isFalse);
    });

    testWidgets('muted, unmuted and muted while the service is coming up: it '
        'is not started again', (tester) async {
      service.startGate = Completer<void>();
      await launched(tester);
      for (final muted in [true, false, true]) {
        await container.read(alertsMutedProvider(b.id).notifier).set(muted);
        await tester.pump(const Duration(milliseconds: 1));
      }
      service.startGate!.complete();
      await tester.pump(const Duration(milliseconds: 1));
      expect(service.running, isFalse);
      expect(order.where((o) => o == 'service started'), hasLength(1));
    });

    // Started again from behind, it may be refused by Android.
    testWidgets('the other one muted and the app left at once: the service '
        'goes on', (tester) async {
      await launched(tester);
      order.clear();
      await container.read(alertsMutedProvider(b.id).notifier).set(true);
      // Heard now, and the app leaves before the stop it asks for has its turn.
      container.read(serversProvider);
      await background(tester);
      await tester.pump(const Duration(milliseconds: 1));
      expect(order, isNot(contains('service stopped')));
      expect(service.running, isTrue);
      expect(watched(), ['http://a']);
    });

    Future<void> settle(WidgetTester tester) async {
      for (var i = 0; i < 5; i++) {
        await tester.pump(const Duration(milliseconds: 1));
        await tester.runAsync(pumpEventQueue);
      }
    }

    Future<void> mute(
      WidgetTester tester,
      ServerProfile server,
      bool on,
    ) async {
      await container.read(alertsMutedProvider(server.id).notifier).set(on);
      await tester.pump(const Duration(milliseconds: 1));
    }

    Future<void> select(WidgetTester tester, ServerProfile server) async {
      await tester.runAsync(
        () => container.read(serverProfileProvider.notifier).select(server.id),
      );
      await settle(tester);
      expect(container.read(serverProfileProvider)?.id, server.id);
    }

    // Both would write the same memory of alerts that wait for a photo.
    group('another one on screen, its photos are not hunted', () {
      testWidgets('before the service let go of it', (tester) async {
        await launched(tester);
        order.clear();
        service.syncGate = Completer<void>();
        await select(tester, b);
        expect(order, isNot(contains('hunt started')));

        service.syncGate!.complete();
        await settle(tester);
        expect(order.first, 'service told: servers');
        expect(order, contains('hunt started'));
      });

      testWidgets('nor when the stop that should end it is skipped', (
        tester,
      ) async {
        await launched(tester);
        final busy = service.syncGate = Completer<void>();
        await mute(tester, a, true);
        await select(tester, b);
        await mute(tester, a, false);
        order.clear();
        final told = service.syncGate = Completer<void>();
        busy.complete();
        await settle(tester);
        expect(order, [
          'service told: servers',
        ], reason: 'still of the old one');

        told.complete();
        await settle(tester);
        expect(order, contains('hunt started'));
        expect(order, isNot(contains('service stopped')));
      });

      testWidgets('after a stop that failed', (tester) async {
        await launched(tester);
        await mute(tester, a, true);
        order.clear();
        service.stopFails = true;
        await select(tester, b);
        expect(order, isEmpty);
      });
    });

    testWidgets('a change made in front does not reach the service behind', (
      tester,
    ) async {
      service.startGate = Completer<void>();
      await launched(tester);
      await mute(tester, b, true);
      await mute(tester, b, false);
      order.clear();
      await background(tester);
      service.startGate!.complete();
      await settle(tester);
      expect(order.where((o) => o == 'service told: servers'), hasLength(1));
      expect(watched(), ['http://a', 'http://b']);
    });

    testWidgets('away before the service was up, it gets them all', (
      tester,
    ) async {
      service.startGate = Completer<void>();
      await launched(tester);
      await background(tester);
      service.startGate!.complete();
      await tester.pump(const Duration(milliseconds: 1));
      expect(service.running, isTrue);
      expect(order.last, 'service told: servers');
      expect(watched(), ['http://a', 'http://b']);
    });
  });

  // Starting and stopping the service are platform calls that take time, and
  // the app can change its mind before one lands. Whichever isolate ends up
  // running, it must be exactly one.
  group('a lifecycle change before the last one landed', () {
    testWidgets('paused again while the stop is in the air', (tester) async {
      await launch(tester, app(tester));
      await background(tester);
      order.clear();

      service.stopGate = Completer<void>();
      await foreground(tester);
      await background(tester);
      service.stopGate!.complete();
      await tester.pump();

      expect(order, isNot(contains('hunt started')));
      expect(order, isNot(contains('relay started')));
      expect(service.running, isTrue, reason: 'the service has to watch');
    });

    testWidgets('paused while a surviving service is being stopped', (
      tester,
    ) async {
      service
        ..running = true
        ..stopGate = Completer<void>();
      app(tester).read(backgroundHandoverProvider).start();
      await tester.pump();

      await background(tester);
      service.stopGate!.complete();
      await tester.pump();

      expect(order, isNot(contains('hunt started')));
      expect(order, isNot(contains('relay started')));
      expect(service.running, isTrue, reason: 'the service has to watch');
    });

    testWidgets('out, back and out again keeps the service that is starting', (
      tester,
    ) async {
      await launch(tester, app(tester));
      service.startGate = Completer<void>();
      await background(tester);
      await foreground(tester);
      await background(tester);
      service.startGate!.complete();
      await tester.pump();

      expect(service.running, isTrue);
      expect(order, isNot(contains('service stopped')));
      expect(order.where((e) => e == 'service started'), hasLength(1));
      expect(order, isNot(contains('relay started')));

      await foreground(tester);
      expect(service.running, isFalse);
      expect(order.last, 'hunt started');
    });

    testWidgets('back, out and back again starts nothing', (tester) async {
      await launch(tester, app(tester));
      await background(tester);
      order.clear();
      service.stopGate = Completer<void>();
      await foreground(tester);
      await background(tester);
      await foreground(tester);
      service.stopGate!.complete();
      await tester.pump();

      expect(service.running, isFalse);
      expect(order, isNot(contains('service started')));
      expect(order.last, 'hunt started');
    });

    testWidgets('out again with monitoring off, the late stop still runs', (
      tester,
    ) async {
      final container = app(tester);
      await launch(tester, container);
      service.startGate = Completer<void>();
      await background(tester);
      await foreground(tester);
      await prefs.setBool('bg_monitoring_enabled', false);
      container.invalidate(bgMonitoringEnabledProvider);
      await background(tester);
      service.startGate!.complete();
      await tester.pump(const Duration(milliseconds: 1));

      expect(service.running, isFalse);
    });

    testWidgets('resumed while the start is in the air', (tester) async {
      await launch(tester, app(tester));

      service.startGate = Completer<void>();
      await background(tester);
      await foreground(tester);
      service.startGate!.complete();
      await tester.pump();

      expect(service.running, isFalse, reason: 'the app is in the foreground');
      expect(order.last, 'hunt started');
    });
  });

  group('the service lane in the log', () {
    /// One record per thing that actually happened to the service. `ui_stop`
    /// used to be written for having *asked*, and the app asks on every
    /// resume whether or not monitoring is on.
    Future<String> record(
      WidgetTester tester,
      Future<void> Function(ProviderContainer container) run,
    ) async {
      final recorder = testRecorder();
      addTearDown(recorder.discard);
      await tester.runAsync(recorder.start);
      await run(app(tester));
      return (await tester.runAsync(recorder.stop))!;
    }

    // The exact field, not the bare word: `ui_stop_survivor` contains it.
    const stopRecord = '"evt":"ui_stop"';

    testWidgets('a resume that stopped nothing writes no stop', (tester) async {
      await prefs.setBool('bg_monitoring_enabled', false);
      final log = await record(tester, (container) async {
        await launch(tester, container);
        await background(tester);
        await foreground(tester);
      });

      expect(log, isNot(contains(stopRecord)));
    });

    testWidgets('a resume that really stopped one writes it', (tester) async {
      final log = await record(tester, (container) async {
        await launch(tester, container);
        await background(tester);
        await foreground(tester);
      });

      expect(log, contains(stopRecord));
      expect(log, contains('"evt":"ui_start"'));
    });

    testWidgets('a start Android refused is no start', (tester) async {
      service.startRefused = true;
      final log = await record(tester, (container) async {
        await launch(tester, container);
        await background(tester);
      });

      expect(log, contains('"evt":"ui_start_refused"'));
      expect(log, contains('NotAllowed'));
      expect(log, isNot(contains('"evt":"ui_start"')));
    });

    testWidgets('a survivor stopped at launch has a verb of its own', (
      tester,
    ) async {
      service.running = true;
      final log = await record(
        tester,
        (container) => launch(tester, container),
      );

      expect(log, contains('"evt":"ui_stop_survivor"'));
    });

    testWidgets(
      'switching monitoring off stops a running service and says so',
      (tester) async {
        final log = await record(tester, (container) async {
          await launch(tester, container);
          service.running = true;
          await container
              .read(backgroundHandoverProvider)
              .stopDisabledService();
        });

        expect(service.running, isFalse);
        expect(log, contains('"evt":"ui_stop_disabled"'));
      },
    );
  });
}

/// A service whose start and stop take as long as the test says, and which
/// answers as the real one does: by whether one is running right then.
class _Service implements BackgroundMonitor {
  _Service(this._order);

  final List<String> _order;
  bool running = false;
  Completer<void>? startGate;
  Completer<void>? stopGate;
  Completer<void>? syncGate;
  bool stopFails = false;

  /// Android said no.
  bool startRefused = false;

  @override
  Future<bool> start() async {
    if (running) return false;
    await startGate?.future;
    if (startRefused) throw PlatformException(code: 'NotAllowed');
    running = true;
    _order.add('service started');
    return true;
  }

  @override
  Future<bool> stop() async {
    if (stopFails) throw StateError('platform refused');
    if (!running) return false;
    await stopGate?.future;
    running = false;
    _order.add('service stopped');
    return true;
  }

  @override
  Future<bool> isRunning() async => running;

  @override
  Future<void> sync(BackgroundSync what) async {
    await syncGate?.future;
    if (what == BackgroundSync.servers) _order.add('service told: servers');
  }
}

class _Relay extends WearRelayHandler {
  _Relay(this._order)
    : super(watch: WatchConnectivity(), dio: () => null, serverId: () => null);

  final List<String> _order;

  @override
  Future<void> start() async => _order.add('relay started');

  @override
  Future<void> stop() async => _order.add('relay stopped');
}

/// Counts the hand-off alone; what the notifier does inside is covered by its
/// own test.
class _Hunt extends FinishPhotoNotifier {
  _Hunt(this._order, SharedPreferences prefs)
    : super(
        updates: const Stream<WsArchiveUpdated>.empty(),
        fetchArchive: (_) async => null,
        recentArchives: (_) async => const [],
        fetchPicture: (_, _, _) async => null,
        notifications: RecordingNotifications(),
        memory: FinishAlertMemory(prefs, serverId: 'srv'),
        isEnabled: () => true,
      );

  final List<String> _order;

  @override
  void start() => _order.add('hunt started');

  @override
  Future<void> stop() async => _order.add('hunt stopped');
}
