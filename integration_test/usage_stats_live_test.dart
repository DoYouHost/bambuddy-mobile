import 'package:app_usage/app_usage.dart';
import 'package:bambuddy_mobile/core/api/endpoints.dart';
import 'package:bambuddy_mobile/core/usage/usage_providers.dart';
import 'package:bambuddy_mobile/core/usage/usage_stats.dart';
import 'package:bambuddy_mobile/features/shell/root_scaffold.dart';
import 'package:bambuddy_mobile/providers.dart';
import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:integration_test/integration_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/demo_session.dart';

/// Puts real traffic from the real app on the wire to a real Aptabase, so the
/// dashboard can be looked at. A person reads the result there; the test only
/// prints what it did.
///
/// The server is the throwaway docker stack of docs/30-usage-stats.md, reached from
/// the emulator at 10.0.2.2. Profile mode, so `isDebug` is false and the events
/// land in the *release* view:
///
///     flutter drive --profile --driver=test_driver/integration_test.dart \
///         --target=integration_test/usage_stats_live_test.dart \
///         -d emulator-5554 --flavor mobile \
///         --dart-define=USAGE_APP_KEY=A-SH-… --dart-define=USAGE_HOST=http://10.0.2.2:18000
///
/// Two things differ from a real session, on purpose. The app is in the demo,
/// which is paused for statistics, so the pause is lifted here; and today is
/// "finished" by moving the clock a day on for the flush, since the statistics
/// are only sent once a day is over.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  // `just test` runs every file here with `flutter test` and no defines; this one
  // needs a server and a profile-mode drive, so it stands aside until asked for.
  testWidgets('a session reaches the dashboard', skip: !UsageConfig.isConfigured, (
    tester,
  ) async {
    await enterDemo(tester);

    final container = ProviderScope.containerOf(
      tester.element(find.byType(RootScaffold)),
    );
    final reporter = container.read(usageReporterProvider);
    reporter.isPaused = () => false;
    expect(
      identical(UsageStats.reporter, reporter),
      isTrue,
      reason: 'the shell is not the tour sandbox',
    );
    final controller = container.read(usageControllerProvider.notifier);
    await controller.setConsent(UsageConsent.granted);
    await pumpFor(tester, const Duration(seconds: 1));
    // ignore: avoid_print
    print(
      'LIVE after consent: available=${container.read(usageAvailableProvider)} '
      'consent=${reporter.consent} state=${container.read(usageControllerProvider)} '
      'sameReporter=${identical(UsageStats.reporter, reporter)} '
      'stored=${container.read(settingsRepositoryProvider).loadUsageStats()}',
    );

    // The shell's own tabs: each press is a tap and a screen.
    for (final tab in const [
      'nav.queue',
      'nav.archive',
      'nav.filaments',
      'nav.maintenance',
      'nav.dashboard',
    ]) {
      await tester.tap(find.bySemanticsIdentifier(tab));
      await pumpFor(tester, const Duration(seconds: 2));
      // ignore: avoid_print
      print('LIVE tapped $tab');
    }

    // Screens that no tab leads to.
    final router = GoRouter.of(tester.element(find.byType(RootScaffold)));
    for (final route in const ['/stats', '/finance', '/settings/app']) {
      router.go(route);
      await pumpFor(tester, const Duration(seconds: 2));
      // ignore: avoid_print
      print('LIVE opened $route');
    }
    router.go('/');
    await pumpFor(tester, const Duration(seconds: 2));

    // Writes the demo accepts, through the app's own client.
    final dio = container.read(apiClientProvider).dio;
    await dio.post<Object?>(Endpoints.printPause(1));
    await dio.post<Object?>(Endpoints.printResume(1));
    // ignore: avoid_print
    print('LIVE paused and resumed printer 1');

    final settings = container.read(settingsRepositoryProvider);
    // ignore: avoid_print
    print('LIVE stored before flush: ${settings.loadUsageStats()}');
    try {
      await AptabaseTransport(
        appKey: UsageConfig.appKey,
        host: UsageConfig.host,
      ).send('screen:/live_probe', day: '2099-01-01');
      // ignore: avoid_print
      print('LIVE direct transport send: ok');
    } on Object catch (e) {
      // ignore: avoid_print
      print('LIVE direct transport send FAILED: $e');
    }

    // Today is over: hand the day to the SDK, then let the app go inactive,
    // which is when the SDK sends what it holds.
    await withClock(
      Clock.fixed(DateTime.now().add(const Duration(days: 1))),
      reporter.flush,
    );
    // ignore: avoid_print
    print('LIVE stored after flush: ${settings.loadUsageStats()}');
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    await pumpFor(tester, const Duration(seconds: 5));
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);

    final prefs = await SharedPreferences.getInstance();
    await prefs.reload();
    final queued = prefs.getKeys().where((k) => k.startsWith('aptabase_'));
    // ignore: avoid_print
    print('LIVE events still queued on the phone: ${queued.length}');

    // Leaves the tap probe detached, as a user withdrawing consent would.
    await controller.setConsent(UsageConsent.denied);
    expect(queued, isEmpty, reason: 'everything was handed to the server');
  }, timeout: const Timeout(Duration(minutes: 6)));
}
