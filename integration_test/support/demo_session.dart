import 'package:bambuddy_mobile/core/app_context.dart' show DemoConfig;
import 'package:bambuddy_mobile/features/shell/root_scaffold.dart';
import 'package:bambuddy_mobile/features/tour/tour_screen.dart' show TourScreen;
import 'package:bambuddy_mobile/l10n/app_localizations.dart';
import 'package:bambuddy_mobile/main.dart' as app;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Pumps real frames for [total]: an integration test lives on wall-clock time,
/// and `pumpAndSettle` never returns on a screen that keeps animating.
Future<void> pumpFor(WidgetTester tester, Duration total) async {
  final end = DateTime.now().add(total);
  while (DateTime.now().isBefore(end)) {
    await tester.pump(const Duration(milliseconds: 50));
  }
}

Future<void> waitFor(WidgetTester tester, Finder finder) async {
  for (var i = 0; i < 400 && finder.evaluate().isEmpty; i++) {
    await tester.pump(const Duration(milliseconds: 50));
  }
  if (finder.evaluate().isEmpty) {
    // What is on screen instead, so a failed wait says where the flow stopped.
    final texts = find
        .byType(Text)
        .evaluate()
        .map((e) => (e.widget as Text).data)
        .whereType<String>();
    // ignore: avoid_print
    print('WAITED FOR $finder, SCREEN SHOWS: ${texts.take(25).toList()}');
  }
  expect(finder, findsWidgets);
}

/// Starts the real app and gets it past the setup screen into the demo, the way
/// a reviewer does. An install that already has the demo skips the steps.
Future<void> enterDemo(WidgetTester tester) async {
  // The dashboard's first frame asks for the notification permission, a system
  // dialog nothing here can answer; the prompt is the app's own and has its own
  // tests, so this run starts as if it had been answered.
  final prefs = await SharedPreferences.getInstance();
  await prefs.setBool('notif_onboarded', true);
  app.main();
  await pumpFor(tester, const Duration(seconds: 3));

  final demo = find.byIcon(Icons.play_circle_outline);
  if (demo.evaluate().isNotEmpty) {
    await tester.tap(demo);
    // The demo asks which server it should play before it fills anything in;
    // these tests drive the Bambuddy one.
    final bambuddy = find.text(DemoConfig.choices.first.name);
    await waitFor(tester, bambuddy);
    await tester.tap(bambuddy);
    // The demo probe may connect by itself or stop at "Sign in"; either way the
    // shell is what ends the wait.
    for (
      var i = 0;
      i < 200 && find.byType(RootScaffold).evaluate().isEmpty;
      i++
    ) {
      await tester.pump(const Duration(milliseconds: 50));
      final navigators = find.byType(Navigator);
      if (navigators.evaluate().isEmpty) continue;
      final l10n = AppLocalizations.of(tester.element(navigators.first));
      final connect = find.text(l10n.signInAndConnect);
      if (connect.evaluate().isNotEmpty) {
        await tester.tap(connect);
        await pumpFor(tester, const Duration(seconds: 1));
      }
    }
  }
  await waitFor(tester, find.byType(RootScaffold));
  await pumpFor(tester, const Duration(seconds: 3));
  await skipTour(tester);
}

/// The first demo sign-in on an install starts the guided tour, which runs the
/// app's screens over its own sandbox router and container. Anything measured
/// or driven while it is up is the tour's, not the app's; skipping it lands on
/// the real shell.
Future<void> skipTour(WidgetTester tester) async {
  final skip = find.descendant(
    of: find.byType(TourScreen),
    matching: find.byIcon(Icons.close),
  );
  if (skip.evaluate().isEmpty) return;
  await tester.tap(skip.first);
  await pumpFor(tester, const Duration(seconds: 2));
  await waitFor(tester, find.byType(RootScaffold));
  await pumpFor(tester, const Duration(seconds: 2));
  expect(
    find.byType(TourScreen),
    findsNothing,
    reason: 'the tour is still on screen',
  );
}
