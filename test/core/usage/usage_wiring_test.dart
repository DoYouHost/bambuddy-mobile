import 'dart:typed_data';

import 'package:app_diagnostics/app_diagnostics.dart';
import 'package:app_usage/app_usage.dart';
import 'package:app_usage_ui/app_usage_ui.dart';
import 'package:bambuddy_mobile/core/api/api_client.dart';
import 'package:bambuddy_mobile/core/api/capabilities/server_identity.dart';
import 'package:bambuddy_mobile/core/api/server_version.dart';
import 'package:bambuddy_mobile/core/app_context.dart';
import 'package:bambuddy_mobile/core/diagnostics/report_config.dart';
import 'package:bambuddy_mobile/core/settings/server_profile.dart';
import 'package:bambuddy_mobile/features/bug_report/report_wiring.dart';
import 'package:bambuddy_mobile/providers.dart';
import 'package:bambuddy_mobile/router.dart';
import 'package:bambuddy_mobile/features/usage/usage_wiring.dart';
import 'package:clock/clock.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/semantics.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../helpers.dart';
import 'usage_fakes.dart';

class _Adapter implements HttpClientAdapter {
  _Adapter(this.status);
  final int status;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async => ResponseBody.fromString('{}', status);

  @override
  void close({bool force = false}) {}
}

/// What the user does on one day, and what has left the phone by the next.
void main() {
  final monday = DateTime(2026, 12, 7, 9);
  final tuesday = DateTime(2026, 12, 8, 9);

  late FakeUsageStorage storage;
  late FakeUsageTransport transport;
  late UsageReporter reporter;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    storage = FakeUsageStorage();
    transport = FakeUsageTransport();
    reporter = UsageReporter(storage: storage, transport: transport);
    await reporter.load();
  });

  tearDown(() => UsageStats.reporter = null);

  /// Everything handed to the transport once the day is over.
  Future<List<String>> nextDay() async {
    await withClock(Clock.fixed(tuesday), reporter.flush);
    return transport.sent.toList();
  }

  group('what the app sends to the server', () {
    Future<Dio> dioAnswering(int status) async {
      UsageStats.reporter = reporter;
      return createBareDio()
        ..options.baseUrl = 'http://server.test'
        ..httpClientAdapter = _Adapter(status);
    }

    test('a write the server accepted is an action', () async {
      await reporter.setConsent(UsageConsent.granted);
      final dio = await dioAnswering(200);

      await withClock(
        Clock.fixed(monday),
        () => dio.post('/api/v1/queue/7/start'),
      );

      expect(await nextDay(), ['action:POST:/api/v1/queue/:id/start']);
    });

    test(
      'the prefix the server is served under never leaves the phone',
      () async {
        await reporter.setConsent(UsageConsent.granted);
        final dio = await dioAnswering(200);
        dio.options.baseUrl = 'https://home.example.com/my-printers';

        await withClock(
          Clock.fixed(monday),
          () => dio.post('/api/v1/queue/7/start'),
        );

        expect(await nextDay(), ['action:POST:/api/v1/queue/:id/start']);
      },
    );

    test('a file name in the path is a value, even in lowercase', () async {
      await reporter.setConsent(UsageConsent.granted);
      final dio = await dioAnswering(200);

      await withClock(
        Clock.fixed(monday),
        () => dio.delete('/api/v1/projects/5/attachments/john_doe'),
      );

      expect(await nextDay(), [
        'action:DELETE:/api/v1/projects/:id/attachments/:id',
      ]);
    });

    test('a read, a sign-in and a refused write are not', () async {
      await reporter.setConsent(UsageConsent.granted);
      final ok = await dioAnswering(200);
      final refused = await dioAnswering(409);

      await withClock(Clock.fixed(monday), () async {
        await ok.get('/api/v1/queue');
        await ok.post('/api/v1/auth/login');
        await ok.post('/api/v1/printers/3/camera/token');
        try {
          await refused.delete('/api/v1/queue/7');
        } on DioException {
          // The refusal is the case under test.
        }
      });

      expect(await nextDay(), isEmpty);
    });

    test('before the user has agreed nothing is recorded', () async {
      final dio = await dioAnswering(200);

      await withClock(Clock.fixed(monday), () => dio.post('/api/v1/queue'));

      expect(await nextDay(), isEmpty);
    });

    test('another isolate has no reporter, and so no tracker', () {
      UsageStats.reporter = null;
      expect(
        createBareDio().interceptors.whereType<UsageActionTracker>(),
        isEmpty,
      );
    });
  });

  group('which screens are opened', () {
    testWidgets('the real router reports the screen it shows', (tester) async {
      final prefs = await SharedPreferences.getInstance();
      await reporter.setConsent(UsageConsent.granted);
      final container = ProviderContainer(
        retry: neverRetry,
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          usageReporterProvider.overrideWithValue(reporter),
          diagnosticRecorderProvider.overrideWith(
            (ref) => DiagnosticRecorder(
              sessions: ref
                  .watch(settingsRepositoryProvider)
                  .diagnosticsSessions,
              redactor: bambuddyRedactor,
              sessionDuration: recordingLimit,
              sessionBytes: recordingSizeLimit,
              loadFacts: () async => const SessionFacts(app: '1.0.0+1'),
              resolveDirectory: () async => null,
            ),
          ),
          reportBindingsOverride,
        ],
      );
      addTearDown(container.dispose);
      final router = container.read(routerProvider);

      await withClock(Clock.fixed(monday), () async {
        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: plRouterApp(router),
          ),
        );
        await tester.pumpAndSettle();
      });

      expect(await nextDay(), ['screen:/setup']);
    });
  });

  group('which controls are pressed', () {
    late ProviderContainer container;
    var disposed = false;

    /// The app with one named button, a profile of [profile], and the
    /// controller read the way `BambuddyApp` reads it.
    Future<void> pumpApp(
      WidgetTester tester, {
      String id = 'queue.add',
      ServerProfile? profile,
      bool available = true,
    }) async {
      disposed = false;
      container = ProviderContainer(
        retry: neverRetry,
        overrides: [
          usageReporterProvider.overrideWithValue(reporter),
          usageAvailableProvider.overrideWithValue(available),
          usageBindingsOverride,
          serverIdentityProvider.overrideWith((ref) async => null),
          serverProfileOverride(
            profile ??
                ServerProfile(
                  baseUrl: fakeServerBaseUrl,
                  authMode: AuthMode.none,
                ),
          ),
        ],
      );
      addTearDown(() {
        if (!disposed) container.dispose();
      });
      container.read(usageControllerProvider);
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: plApp(
            Center(
              child: logTag(
                id,
                ElevatedButton(onPressed: () {}, child: const Text('Add')),
              ),
            ),
          ),
        ),
      );
      await tester.pump();
    }

    /// The framework refuses a test body that ends with a semantics handle
    /// alive, so the app is torn down inside it.
    Future<void> closeApp(WidgetTester tester) async {
      await tester.pumpWidget(const SizedBox());
      disposed = true;
      container.dispose();
    }

    Future<void> tapAdd(WidgetTester tester) =>
        withClock(Clock.fixed(monday), () async {
          await tester.tap(find.text('Add'));
          await tester.pump();
        });

    Future<void> grant(WidgetTester tester) async {
      await container
          .read(usageControllerProvider.notifier)
          .setConsent(UsageConsent.granted);
      await tester.pump();
    }

    testWidgets('a tap before the user agreed leaves nothing', (tester) async {
      await pumpApp(tester);

      await tapAdd(tester);
      final sent = await nextDay();
      await closeApp(tester);

      expect(sent, isEmpty);
    });

    testWidgets('after the user agrees, a pressed control is counted', (
      tester,
    ) async {
      await pumpApp(tester);
      await grant(tester);

      await tapAdd(tester);
      await tapAdd(tester);
      final sent = await nextDay();
      await closeApp(tester);

      expect(sent, ['tap:queue.add'], reason: 'once, however often');
    });

    testWidgets(
      'withdrawing consent drops the day, stops the counting and lets the '
      'semantics tree go',
      (tester) async {
        await pumpApp(tester);
        expect(SemanticsBinding.instance.semanticsEnabled, isFalse);
        await grant(tester);
        expect(
          SemanticsBinding.instance.semanticsEnabled,
          isTrue,
          reason: 'the probe names a tap from the tree',
        );
        await tapAdd(tester);

        await container
            .read(usageControllerProvider.notifier)
            .setConsent(UsageConsent.denied);
        await tester.pump();
        expect(SemanticsBinding.instance.semanticsEnabled, isFalse);
        await tapAdd(tester);
        final sent = await nextDay();
        await closeApp(tester);

        expect(sent, isEmpty);
        expect(transport.discards, 1);
      },
      // The harness holds a handle of its own by default, which would hide the
      // one this asks about.
      semanticsEnabled: false,
    );

    testWidgets('a demo is not counted', (tester) async {
      await pumpApp(
        tester,
        profile: ServerProfile(
          baseUrl: DemoConfig.baseUrl,
          authMode: AuthMode.none,
        ),
      );
      await grant(tester);

      await tapAdd(tester);
      final sent = await nextDay();
      await closeApp(tester);

      expect(sent, isEmpty);
    });

    testWidgets('a build with nowhere to send to ignores the consent', (
      tester,
    ) async {
      await pumpApp(tester, available: false);
      await grant(tester);

      await tapAdd(tester);
      final sent = await nextDay();
      await closeApp(tester);

      expect(reporter.consent, UsageConsent.unknown);
      expect(sent, isEmpty);
    });

    testWidgets('the filament on a tile never leaves the phone', (
      tester,
    ) async {
      await pumpApp(tester, id: 'inventory.spool@PETG');
      await grant(tester);

      await tapAdd(tester);
      final sent = await nextDay();
      await closeApp(tester);

      expect(sent, ['tap:inventory.spool']);
    });

    testWidgets('a value the app does not know is not sent either', (
      tester,
    ) async {
      await pumpApp(tester, id: 'inventory.spool@Kitchen');
      await grant(tester);

      await tapAdd(tester);
      final sent = await nextDay();
      await closeApp(tester);

      expect(sent.any((id) => id.contains('Kitchen')), isFalse);
    });

    testWidgets('consent given in an earlier launch is still in force', (
      tester,
    ) async {
      await reporter.setConsent(UsageConsent.granted);
      final reopened = UsageReporter(storage: storage, transport: transport);
      await reopened.load();
      reporter = reopened;

      await pumpApp(tester);
      await tester.pump();

      await tapAdd(tester);
      final sent = await nextDay();
      await closeApp(tester);

      expect(sent, ['tap:queue.add']);
    });
  });

  group('which server it talked to', () {
    late ProviderContainer container;
    var reads = 0;
    ServerVersion? reported;

    /// Wins over [reported] when a test needs a flavor other than a Bambuddy.
    ServerIdentity? reportedIdentity;
    var disposed = false;

    tearDown(() => reportedIdentity = null);

    ProviderContainer build({bool demo = false}) {
      reads = 0;
      container = ProviderContainer(
        retry: neverRetry,
        overrides: [
          usageReporterProvider.overrideWithValue(reporter),
          usageAvailableProvider.overrideWithValue(true),
          usageBindingsOverride,
          serverIdentityProvider.overrideWith((ref) async {
            reads++;
            return reportedIdentity ?? bambuddyIdentity(reported);
          }),
          serverProfileOverride(
            ServerProfile(
              baseUrl: demo ? DemoConfig.baseUrl : fakeServerBaseUrl,
              authMode: AuthMode.none,
            ),
          ),
        ],
      );
      disposed = false;
      addTearDown(() {
        if (!disposed) container.dispose();
      });
      container.read(usageControllerProvider);
      return container;
    }

    /// Consent holds the tap probe's semantics handle, which the framework
    /// refuses to find alive at the end of a test body.
    void close() {
      disposed = true;
      container.dispose();
    }

    setUp(() => reported = ServerVersion.tryParse('1.3.3b1'));

    /// The server's answer lands, and what is derived from it is refreshed on a
    /// timer, which only elapsed time runs.
    Future<void> settleServer(WidgetTester tester) async {
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 10));
    }

    Future<void> grant(WidgetTester tester) async {
      await container
          .read(usageControllerProvider.notifier)
          .setConsent(UsageConsent.granted);
      await settleServer(tester);
    }

    testWidgets('is not even read before the user has agreed', (tester) async {
      build();
      await tester.pump();

      expect(reads, 0);
      expect(await nextDay(), isEmpty);
      close();
    });

    testWidgets('a Printbuddy is counted as one, never as a Bambuddy', (
      tester,
    ) async {
      reportedIdentity = ServerIdentity.tryParse({
        'version': '0.2.5.7b1',
        'display_version': '0.2.5.7b1 (6df5941)',
        'repo': 'vmhomelab/Printbuddy',
      });
      build();
      await withClock(Clock.fixed(monday), () => grant(tester));

      expect(await nextDay(), ['server:printbuddy:0.2.5.7']);
      close();
    });

    testWidgets('a fork nobody has measured is counted as `other`', (
      tester,
    ) async {
      reportedIdentity = ServerIdentity.tryParse({
        'version': '3.1.0',
        'repo': 'acme/farmhand',
      });
      build();
      await withClock(Clock.fixed(monday), () => grant(tester));

      expect(await nextDay(), ['server:other:3.1.0']);
      close();
    });

    testWidgets('after the user agrees, its numbers are counted once', (
      tester,
    ) async {
      build();
      await withClock(Clock.fixed(monday), () => grant(tester));

      expect(await nextDay(), ['server:1.3.3']);
      close();
    });

    testWidgets('withdrawing consent stops it, and a change is not heard', (
      tester,
    ) async {
      build();
      await withClock(Clock.fixed(monday), () => grant(tester));
      await container
          .read(usageControllerProvider.notifier)
          .setConsent(UsageConsent.denied);

      reported = ServerVersion.tryParse('1.4.0');
      final readsBefore = reads;
      await withClock(Clock.fixed(monday), () async {
        container.invalidate(serverIdentityProvider);
        // A refresh is scheduled on a timer, which only elapsed time runs.
        await tester.pump(const Duration(milliseconds: 10));
      });

      expect(await nextDay(), isEmpty);
      expect(reads, readsBefore, reason: 'nobody is listening any more');
      close();
    });

    testWidgets('agreeing again after withdrawing counts it afresh', (
      tester,
    ) async {
      build();
      await withClock(Clock.fixed(monday), () => grant(tester));
      await container
          .read(usageControllerProvider.notifier)
          .setConsent(UsageConsent.denied);
      // Withdrawing emptied the day, and the version has not changed since: only
      // a new subscription can put it back.
      await withClock(Clock.fixed(monday), () => grant(tester));

      expect(await nextDay(), ['server:1.3.3']);
      close();
    });

    /// How many times the midnight call fires between [a] and [b]: the same rule
    /// as the ticker, which is five seconds past each local midnight.
    int midnightsBetween(DateTime a, DateTime b) {
      var count = 0;
      while (!DateTime(
        a.year,
        a.month,
        a.day + count + 1,
      ).add(const Duration(seconds: 5)).isAfter(b)) {
        count++;
      }
      return count;
    }

    testWidgets('a phone that is never resumed still reports every day', (
      tester,
    ) async {
      build();
      final start = tester.binding.clock.now();
      await withClock(tester.binding.clock, () => grant(tester));

      // No resume, no navigation, no tap: only the clock.
      await tester.pump(const Duration(hours: 50));

      final nights = midnightsBetween(start, tester.binding.clock.now());
      expect(nights, greaterThanOrEqualTo(2));
      expect(
        transport.sent.where((id) => id == 'server:1.3.3'),
        hasLength(nights),
        reason: 'each midnight sends the day that ended, which had the server',
      );
      close();
    });

    testWidgets('nothing is scheduled before the user has agreed', (
      tester,
    ) async {
      build();
      await tester.pump(const Duration(hours: 50));

      expect(transport.sent, isEmpty);
      close();
    });

    testWidgets(
      'a switch flipped twice at once ends where the second flip was',
      (tester) async {
        build();
        final controller = container.read(usageControllerProvider.notifier);
        await withClock(Clock.fixed(monday), () => grant(tester));

        final off = controller.setConsent(UsageConsent.denied);
        final on = controller.setConsent(UsageConsent.granted);
        await Future.wait([off, on]);

        expect(reporter.consent, UsageConsent.granted);
        expect(
          container.read(usageControllerProvider),
          UsageConsent.granted,
          reason: 'what the screen shows is what the reporter holds',
        );
        close();
      },
    );

    testWidgets('and the other way round', (tester) async {
      build();
      final controller = container.read(usageControllerProvider.notifier);

      final on = controller.setConsent(UsageConsent.granted);
      final off = controller.setConsent(UsageConsent.denied);
      await Future.wait([on, off]);

      expect(reporter.consent, UsageConsent.denied);
      expect(container.read(usageControllerProvider), UsageConsent.denied);
      close();
    });

    testWidgets('a demo version does not stand for the next server', (
      tester,
    ) async {
      // In the demo, a version is read and counted for nobody. Leaving it for a
      // server that says nothing must not leave that version standing.
      reported = ServerVersion.tryParse('1.3.3b1');
      final container = ProviderContainer(
        retry: neverRetry,
        overrides: [
          usageReporterProvider.overrideWithValue(reporter),
          usageAvailableProvider.overrideWithValue(true),
          usageBindingsOverride,
          serverIdentityProvider.overrideWith((ref) async {
            ref.watch(serverProfileProvider);
            return bambuddyIdentity(reported);
          }),
          serverProfileProvider.overrideWith(SwitchableProfile.new),
        ],
      );
      addTearDown(container.dispose);
      final profile =
          container.read(serverProfileProvider.notifier) as SwitchableProfile;
      profile.set(
        ServerProfile(baseUrl: DemoConfig.baseUrl, authMode: AuthMode.none),
      );
      container.read(usageControllerProvider);
      await withClock(Clock.fixed(monday), () async {
        await container
            .read(usageControllerProvider.notifier)
            .setConsent(UsageConsent.granted);
        await settleServer(tester);
      });

      reported = null;
      profile.set(
        ServerProfile(baseUrl: fakeServerBaseUrl, authMode: AuthMode.none),
      );
      await tester.pump(const Duration(milliseconds: 10));
      await withClock(Clock.fixed(tuesday), reporter.newDay);
      await withClock(Clock.fixed(DateTime(2026, 12, 9, 9)), reporter.flush);

      expect(transport.sent, isNot(contains('server:1.3.3')));
      container.dispose();
    });

    testWidgets('a server that stops answering does not keep the old version', (
      tester,
    ) async {
      // Riverpod hands the last good value to a provider that is loading or has
      // failed: reading it would count the previous server's version for the next
      // one, every day, for as long as the new one says nothing.
      reported = ServerVersion.tryParse('1.3.3b1');
      var answers = true;
      final container = ProviderContainer(
        retry: neverRetry,
        overrides: [
          usageReporterProvider.overrideWithValue(reporter),
          usageAvailableProvider.overrideWithValue(true),
          usageBindingsOverride,
          serverIdentityProvider.overrideWith((ref) async {
            ref.watch(serverProfileProvider);
            if (!answers) throw StateError('no answer');
            return bambuddyIdentity(reported);
          }),
          serverProfileProvider.overrideWith(SwitchableProfile.new),
        ],
      );
      addTearDown(container.dispose);
      final profile =
          container.read(serverProfileProvider.notifier) as SwitchableProfile;
      profile.set(
        ServerProfile(baseUrl: fakeServerBaseUrl, authMode: AuthMode.none),
      );
      container.read(usageControllerProvider);
      await withClock(Clock.fixed(monday), () async {
        await container
            .read(usageControllerProvider.notifier)
            .setConsent(UsageConsent.granted);
        await settleServer(tester);
      });

      answers = false;
      profile.set(
        ServerProfile(baseUrl: 'http://other.test', authMode: AuthMode.none),
      );
      await tester.pump(const Duration(milliseconds: 10));
      await withClock(Clock.fixed(tuesday), reporter.newDay);
      await withClock(Clock.fixed(DateTime(2026, 12, 9, 9)), reporter.flush);

      expect(transport.sent.where((id) => id == 'server:1.3.3'), hasLength(1));
      container.dispose();
    });

    testWidgets('a server the user has left is not counted on the next day', (
      tester,
    ) async {
      // As in the app: with no profile the last client stands in, so the
      // identity keeps the answer of the server that was left.
      final container = ProviderContainer(
        retry: neverRetry,
        overrides: [
          usageReporterProvider.overrideWithValue(reporter),
          usageAvailableProvider.overrideWithValue(true),
          usageBindingsOverride,
          serverIdentityProvider.overrideWith(
            (ref) async => bambuddyIdentity(reported),
          ),
          serverProfileProvider.overrideWith(
            () => SwitchableProfile.at(fakeServerBaseUrl),
          ),
        ],
      );
      addTearDown(container.dispose);
      await withClock(Clock.fixed(monday), () async {
        await container
            .read(usageControllerProvider.notifier)
            .setConsent(UsageConsent.granted);
        await settleServer(tester);
      });

      (container.read(serverProfileProvider.notifier) as SwitchableProfile).set(
        null,
      );
      await settleServer(tester);
      await withClock(Clock.fixed(tuesday), reporter.newDay);
      await withClock(Clock.fixed(DateTime(2026, 12, 9, 9)), reporter.flush);

      expect(transport.sent, [
        'server:1.3.3',
      ], reason: 'the day it was used, and no day after');
      container.dispose();
    });

    testWidgets('a demo has no server worth counting', (tester) async {
      build(demo: true);
      await withClock(Clock.fixed(monday), () => grant(tester));

      expect(await nextDay(), isEmpty);
      close();
    });

    testWidgets('a server that says nothing leaves nothing', (tester) async {
      reported = null;
      build();
      await withClock(Clock.fixed(monday), () => grant(tester));

      expect(await nextDay(), isEmpty);
      close();
    });

    testWidgets('a resume on a new day counts the server again', (
      tester,
    ) async {
      build();
      await withClock(Clock.fixed(monday), () => grant(tester));
      // Monday is over and the app stayed open: nothing changed the version, so
      // only the resume can put it on Tuesday.
      await withClock(Clock.fixed(tuesday), () async {
        tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.inactive,
        );
        tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.resumed,
        );
        await tester.pump();
      });
      transport.sent.clear();
      await withClock(Clock.fixed(DateTime(2026, 12, 9, 9)), reporter.flush);

      expect(transport.sent, ['server:1.3.3']);
      close();
    });
  });
}
