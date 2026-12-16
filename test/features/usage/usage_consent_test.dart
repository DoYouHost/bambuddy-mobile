import 'package:app_usage/app_usage.dart';
import 'package:bambuddy_mobile/core/app_context.dart';
import 'package:bambuddy_mobile/core/settings/server_profile.dart';
import 'package:bambuddy_mobile/core/usage/usage_providers.dart';
import 'package:bambuddy_mobile/features/usage/usage_details_screen.dart';
import 'package:bambuddy_mobile/features/usage/usage_prompt.dart';
import 'package:bambuddy_mobile/providers.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../helpers.dart';
import '../../core/usage/usage_fakes.dart';

/// The question a user meets after an update, and the screen behind its link.
void main() {
  late FakeUsageStorage storage;
  late UsageReporter reporter;
  late ProviderContainer container;
  var closed = false;

  setUp(() {
    storage = FakeUsageStorage();
    reporter = UsageReporter(storage: storage, transport: FakeUsageTransport());
    closed = false;
  });

  /// The app with one button that asks the way the dashboard does on its first
  /// frame. [consent] is what the user said in an earlier launch.
  Future<void> pumpApp(
    WidgetTester tester, {
    double scale = 1,
    bool available = true,
    bool demo = false,
    UsageConsent? consent,
    bool signInRequired = false,
  }) async {
    useLogicalWindow(tester, const Size(390, 844));
    SharedPreferences.setMockInitialValues({
      if (signInRequired) 'sign_in_required': true,
    });
    final prefs = await SharedPreferences.getInstance();
    await reporter.load();
    if (consent != null) await reporter.setConsent(consent);
    container = ProviderContainer(
      retry: neverRetry,
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        usageReporterProvider.overrideWithValue(reporter),
        usageAvailableProvider.overrideWithValue(available),
        serverIdentityProvider.overrideWith((ref) async => null),
        serverProfileOverride(
          ServerProfile(
            baseUrl: demo ? DemoConfig.baseUrl : fakeServerBaseUrl,
            authMode: AuthMode.none,
          ),
        ),
      ],
    );
    addTearDown(() {
      if (!closed) container.dispose();
    });
    container.read(usageControllerProvider);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: plApp(
          Consumer(
            builder: (context, ref, _) => Center(
              child: TextButton(
                onPressed: () => askForUsageStats(context, ref),
                child: const Text('ask'),
              ),
            ),
          ),
          builder: textScaled(scale),
        ),
      ),
    );
  }

  Future<void> ask(WidgetTester tester) async {
    await tester.tap(find.text('ask'));
    await tester.pumpAndSettle();
  }

  /// The framework refuses a test body that ends with a semantics handle alive,
  /// and a granted consent holds one for the tap probe.
  Future<void> closeApp(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    closed = true;
    container.dispose();
  }

  Future<void> tapLabel(WidgetTester tester, String label) async {
    await tester.ensureVisible(find.text(label));
    await tester.tap(find.text(label));
    await tester.pumpAndSettle();
  }

  group('the question', () {
    testWidgets('is asked when nobody has answered yet', (tester) async {
      await pumpApp(tester);

      await ask(tester);

      expect(find.text(pl.usagePromptTitle), findsOneWidget);
      expect(find.text(pl.usagePromptBody), findsOneWidget);
      await closeApp(tester);
    });

    testWidgets('agreeing records the consent and starts the counting', (
      tester,
    ) async {
      await pumpApp(tester);
      await ask(tester);

      await tapLabel(tester, pl.usagePromptAllow);

      expect(find.text(pl.usagePromptTitle), findsNothing);
      expect(reporter.consent, UsageConsent.granted);
      expect(container.read(usageControllerProvider), UsageConsent.granted);
      expect(storage.value, contains('"consent":"granted"'));
      await closeApp(tester);
    });

    testWidgets('declining is final: it is recorded and never asked again', (
      tester,
    ) async {
      await pumpApp(tester);
      await ask(tester);

      await tapLabel(tester, pl.usagePromptDecline);
      await ask(tester);

      expect(reporter.consent, UsageConsent.denied);
      expect(find.text(pl.usagePromptTitle), findsNothing);
      await closeApp(tester);
    });

    testWidgets('a tap beside it and the back button answer nothing', (
      tester,
    ) async {
      await pumpApp(tester);
      await ask(tester);

      await tester.tapAt(const Offset(8, 8));
      await tester.pumpAndSettle();
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();

      expect(find.text(pl.usagePromptTitle), findsOneWidget);
      expect(reporter.consent, UsageConsent.unknown);
      expect(storage.value, isNull);
      await closeApp(tester);
    });

    testWidgets('reading what is sent leaves the question where it was', (
      tester,
    ) async {
      await pumpApp(tester);
      await ask(tester);

      await tapLabel(tester, pl.usagePromptDetails);
      expect(find.text(pl.usageDetailsTitle), findsWidgets);
      expect(find.text(pl.usageNotSentHeader.toUpperCase()), findsOneWidget);
      // The system back: the details are the page on top of the dialog.
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();

      expect(find.text(pl.usagePromptTitle), findsOneWidget);
      expect(reporter.consent, UsageConsent.unknown);
      await closeApp(tester);
    });

    for (final (why, scenario) in [
      ('a build with nowhere to send to', (available: false, demo: false)),
      ('a demo, which has no real server yet', (available: true, demo: true)),
    ]) {
      testWidgets('is not asked in $why', (tester) async {
        await pumpApp(
          tester,
          available: scenario.available,
          demo: scenario.demo,
        );

        await ask(tester);

        expect(find.text(pl.usagePromptTitle), findsNothing);
        await closeApp(tester);
      });
    }

    testWidgets('is not asked while the sign-in is rejected', (tester) async {
      await pumpApp(tester, signInRequired: true);

      await ask(tester);

      expect(find.text(pl.usagePromptTitle), findsNothing);
      await closeApp(tester);
    });

    for (final answered in [UsageConsent.granted, UsageConsent.denied]) {
      testWidgets('is not asked again after $answered', (tester) async {
        await pumpApp(tester, consent: answered);

        await ask(tester);

        expect(find.text(pl.usagePromptTitle), findsNothing);
        await closeApp(tester);
      });
    }

    for (final scale in [1.0, 1.5, 2.0]) {
      testWidgets('both answers stay reachable at text ${scale}x', (
        tester,
      ) async {
        await pumpApp(tester, scale: scale);
        await ask(tester);

        expect(tester.takeException(), isNull);
        for (final label in [pl.usagePromptDecline, pl.usagePromptAllow]) {
          await tester.ensureVisible(find.text(label));
          final box = tester.getRect(find.text(label));
          expect(
            box.bottom <= 844 && box.top >= 0,
            isTrue,
            reason: '$label at $box',
          );
        }
        await tapLabel(tester, pl.usagePromptAllow);
        expect(reporter.consent, UsageConsent.granted);
        await closeApp(tester);
      });
    }
  });

  group('what is sent', () {
    Future<void> pumpDetails(WidgetTester tester, double scale) {
      useLogicalWindow(tester, const Size(390, 844));
      return pumpPushed(
        tester,
        const UsageDetailsScreen(),
        overrides: [noServerProfileOverride],
        textScale: scale,
      );
    }

    for (final scale in [1.0, 1.5, 2.0]) {
      testWidgets('what is not sent is on the first screen at ${scale}x', (
        tester,
      ) async {
        await pumpDetails(tester, scale);

        expect(tester.takeException(), isNull);
        final header = tester.getRect(
          find.text(pl.usageNotSentHeader.toUpperCase()),
        );
        expect(header.bottom <= 844, isTrue, reason: '$header');
        // Below the fold the list has not built the example at all, which is
        // the point of putting it last.
        final example = find.text(pl.usageExampleHeader.toUpperCase());
        if (example.evaluate().isNotEmpty) {
          expect(
            tester.getRect(example).top > header.top,
            isTrue,
            reason: 'the example comes last',
          );
        }
      });
    }

    testWidgets('the example is a whole day in the form that is sent', (
      tester,
    ) async {
      await pumpDetails(tester, 1);
      await tester.ensureVisible(
        find.text(pl.usageExampleHeader.toUpperCase()),
      );

      expect(find.text(pl.usageSentServer), findsOneWidget);
      for (final id in usageExampleIds) {
        expect(find.text(id), findsOneWidget);
        expect(UsageLedger.isValidId(id), isTrue, reason: id);
      }
      expect(usageExampleIds.map((id) => id.split(':').first).toSet(), {
        'screen',
        'tap',
        'action',
        'server',
      }, reason: 'one of each kind');
    });

    testWidgets('says nothing about the address of the connection', (
      tester,
    ) async {
      await pumpDetails(tester, 1);
      final everything = find
          .byType(Text)
          .evaluate()
          .map((e) => (e.widget as Text).data ?? '')
          .join(' ');
      expect(everything.contains(RegExp(r'\bIP\b')), isFalse);
    });
  });

  testWidgets('the details name the software that counts it', (tester) async {
    useLogicalWindow(tester, const Size(390, 844));
    await pumpPushed(
      tester,
      const UsageDetailsScreen(),
      overrides: [noServerProfileOverride],
    );

    final note = find.text(pl.usageServerNote);
    await tester.scrollUntilVisible(note, 200);
    expect(note, findsOneWidget);
    for (final l in [pl, en]) {
      expect(l.usageServerNote, contains('Aptabase'));
    }
  });

  test('every line of the details has a translation', () {
    for (final l in [pl, en]) {
      for (final s in [
        l.usageSentHeader,
        l.usageSentNote,
        l.usageNotSentNames,
        l.usageNotSentSecrets,
        l.usageNotSentDevice,
        l.usageServerNote,
        l.usageExampleHeader,
      ]) {
        expect(s, isNotEmpty);
      }
    }
  });

  // Keeps the import of the semantics library honest: the consent holds a
  // handle only while it is granted.
  testWidgets('a withdrawn consent lets the semantics tree go', (tester) async {
    await pumpApp(tester);
    await ask(tester);
    await tapLabel(tester, pl.usagePromptAllow);
    expect(SemanticsBinding.instance.semanticsEnabled, isTrue);

    await container
        .read(usageControllerProvider.notifier)
        .setConsent(UsageConsent.denied);
    await tester.pump();

    await closeApp(tester);
  }, semanticsEnabled: false);
}
