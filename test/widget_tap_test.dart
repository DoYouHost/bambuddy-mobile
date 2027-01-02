import 'dart:async';

import 'package:bambuddy_mobile/app.dart';
import 'package:bambuddy_mobile/features/bug_report/report_wiring.dart';
import 'package:bambuddy_mobile/features/dashboard/dashboard_screen.dart';
import 'package:bambuddy_mobile/providers.dart';
import 'package:bambuddy_mobile/router.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'a11y/a11y_harness.dart';
import 'helpers.dart';

/// The whole app on the demo server, tapped on from a home-screen widget.
void main() {
  for (final (tap, uri) in const [
    ('a printer', 'bambuddy://widget?printer=2'),
    ('the rest of the widget', 'bambuddy://widget'),
  ]) {
    testWidgets('a tap on $tap opens the printers screen', (tester) async {
      useLogicalWindow(tester, a11yWindow);
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      late MockStreamHandlerEventSink taps;
      tester.binding.defaultBinaryMessenger.setMockStreamHandler(
        const EventChannel('home_widget/updates'),
        MockStreamHandler.inline(
          onListen: (_, sink) {
            taps = sink;
          },
        ),
      );
      await tester.pumpWidget(
        ProviderScope(
          retry: neverRetry,
          overrides: [
            ...a11yPlatformOverrides,
            credentialsStoreProvider.overrideWithValue(
              InMemoryCredentialsStore(),
            ),
            sharedPreferencesProvider.overrideWithValue(prefs),
            a11yDemoProfileOverride,
            reportBindingsOverride,
          ],
          child: const BambuddyApp(),
        ),
      );
      await tester.pump(const Duration(seconds: 2));
      final router = ProviderScope.containerOf(
        tester.element(find.byType(BambuddyApp)),
      ).read(routerProvider);
      String path() =>
          router.routerDelegate.currentConfiguration.last.matchedLocation;
      unawaited(router.push('/settings/app'));
      await tester.pump(const Duration(seconds: 1));
      expect(path(), '/settings/app');
      unawaited(
        showDialog<void>(
          context: rootNavigatorKey.currentContext!,
          builder: (_) => const Text('dialog'),
        ),
      );
      await tester.pump(const Duration(seconds: 1));
      expect(find.text('dialog'), findsOneWidget);

      taps.success(uri);
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));

      expect(path(), '/');
      expect(find.text('dialog'), findsNothing);
      expect(find.byType(DashboardScreen).hitTestable(), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(minutes: 1));
    });
  }
}
