import 'package:bambuddy_mobile/core/notifications/notification_prefs.dart';
import 'package:bambuddy_mobile/core/settings/settings_repository.dart';
import 'package:bambuddy_mobile/features/notifications/notification_settings_screen.dart';
import 'package:bambuddy_mobile/providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../helpers.dart';

/// The filament-wait alert (#3590) on the notification settings screen: its
/// switch, the choice of which waits it covers, and what an older server shows.
void main() {
  late SharedPreferences prefs;

  Future<void> open(
    WidgetTester tester, {
    bool served = true,
    double textScale = 1,
  }) async {
    usePhoneWindow(tester, dp: 5000);
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
    await tester.pumpWidget(
      ProviderScope(
        retry: neverRetry,
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          noServerProfileOverride,
          serverUiFlagsProvider.overrideWith((ref) async => const {}),
          queueTodoSupportedProvider.overrideWithValue(AsyncData(served)),
        ],
        child: plApp(
          Builder(
            builder: (context) => MediaQuery(
              data: MediaQuery.of(
                context,
              ).copyWith(textScaler: TextScaler.linear(textScale)),
              child: const NotificationSettingsScreen(),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  NotificationPrefs saved() =>
      SettingsRepository(prefs).loadNotificationPrefs();

  Finder choice() => find.byType(DropdownMenu<bool>);

  bool enabled(WidgetTester tester) =>
      tester.widget<DropdownMenu<bool>>(choice()).enabled;

  Future<void> tapShown(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  Future<void> switchOn(WidgetTester tester) async {
    await tapShown(tester, find.text(pl.notifEvtFilamentWait));
  }

  for (final scale in testTextScales) {
    testWidgets('on, it covers every wait until narrowed, at $scale', (
      tester,
    ) async {
      await open(tester, textScale: scale);
      expect(enabled(tester), isFalse);

      await switchOn(tester);
      expect(saved().isOn(NotifEvent.filamentWait), isTrue);
      expect(saved().filamentWaitNoStockOnly, isFalse);
      expect(enabled(tester), isTrue);
      expect(find.text(pl.notifFilamentWaitNeedsSetting), findsNothing);

      await tapShown(tester, choice());
      await tester.tap(find.text(pl.notifFilamentWaitNoStock).last);
      await tester.pumpAndSettle();

      expect(saved().filamentWaitNoStockOnly, isTrue);
      expect(find.text(pl.notifFilamentWaitNeedsSetting), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('a server without the to-do list offers neither', (tester) async {
    await open(tester, served: false);

    expect(find.text(pl.notifEvtFilamentWait), findsNothing);
    expect(choice(), findsNothing);
  });
}
