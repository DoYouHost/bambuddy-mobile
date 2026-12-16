import 'package:bambuddy_mobile/core/app_context.dart';
import 'package:bambuddy_mobile/features/setup/setup_screen.dart';
import 'package:bambuddy_mobile/providers.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../helpers.dart';

/// "Try the demo" asks which server the demo should play before it fills the
/// form: a Bambuddy, or a Printbuddy that shows only what the fork has.
void main() {
  late SharedPreferences prefs;
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
  });

  Future<void> open(WidgetTester tester, {double scale = 1}) async {
    await pumpPhone(
      tester,
      const SetupScreen(),
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        noServerProfileOverride,
      ],
      builder: textScaled(scale),
    );
    await tester.pump();
  }

  Future<void> askDemo(WidgetTester tester) async {
    await tester.ensureVisible(byLogId('setup.demo'));
    await tester.tap(byLogId('setup.demo'));
    await tester.pumpAndSettle();
  }

  testWidgets('asks which server before anything is filled in', (tester) async {
    await open(tester);
    await askDemo(tester);

    expect(find.text(pl.demoServerBody), findsOneWidget);
    expect(find.text(pl.demoBambuddyDesc), findsOneWidget);
    expect(find.text(pl.demoPrintbuddyDesc), findsOneWidget);
    expect(byLogId('setup.demo_bambuddy'), findsOneWidget);
    expect(byLogId('setup.demo_printbuddy'), findsOneWidget);
    expect(find.text(DemoConfig.username), findsNothing);
  });

  testWidgets('Bambuddy fills the address the store review uses', (
    tester,
  ) async {
    await open(tester);
    await askDemo(tester);
    await tester.tap(byLogId('setup.demo_bambuddy'));
    await tester.pumpAndSettle();

    // The address and the user name are both `demo`.
    expect(find.widgetWithText(TextField, 'demo'), findsNWidgets(2));
    expect(find.widgetWithText(TextField, 'demo-printbuddy'), findsNothing);
  });

  testWidgets('Printbuddy fills its own demo address', (tester) async {
    await open(tester);
    await askDemo(tester);
    await tester.tap(byLogId('setup.demo_printbuddy'));
    await tester.pumpAndSettle();

    expect(find.widgetWithText(TextField, 'demo-printbuddy'), findsOneWidget);
  });

  testWidgets('Cancel leaves the form as it was', (tester) async {
    await open(tester);
    await askDemo(tester);
    await tester.tap(byLogId('setup.demo_cancel'));
    await tester.pumpAndSettle();

    expect(find.byType(AlertDialog), findsNothing);
    expect(find.widgetWithText(TextField, 'demo'), findsNothing);
    expect(find.widgetWithText(TextField, 'demo-printbuddy'), findsNothing);
  });

  for (final scale in [1.0, 1.5, 2.0]) {
    testWidgets('the question fits at text $scale', (tester) async {
      useLogicalWindow(tester, const Size(360, 700));
      await open(tester, scale: scale);
      await askDemo(tester);

      expect(tester.takeException(), isNull);
      for (final id in ['setup.demo_bambuddy', 'setup.demo_printbuddy']) {
        final rect = tester.getRect(byLogId(id));
        expect(rect.left, greaterThanOrEqualTo(0), reason: id);
        expect(rect.right, lessThanOrEqualTo(360), reason: id);
        expect(rect.height, greaterThanOrEqualTo(48), reason: id);
      }
    });
  }
}
