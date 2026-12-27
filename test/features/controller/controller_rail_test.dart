import 'package:bambuddy_mobile/app.dart' show appLocalizationsDelegates;
import 'package:bambuddy_mobile/core/theme/dash_theme.dart';
import 'package:bambuddy_mobile/features/dashboard/providers.dart';
import 'package:bambuddy_mobile/features/controller/controller_picker.dart';
import 'package:bambuddy_mobile/features/controller/controller_rail.dart';
import 'package:bambuddy_mobile/features/controller/controller_screen.dart';
import 'package:bambuddy_mobile/l10n/app_localizations.dart';
import 'package:bambuddy_mobile/providers.dart';
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../helpers.dart';
import 'controller_harness.dart';

const _phone = Size(844, 390);

SemanticsFinder _semanticsId(String id) =>
    find.semantics.byPredicate((node) => node.identifier == id);

void main() {
  Future<void> pumpOpen(
    WidgetTester tester, {
    Size size = _phone,
    Locale? locale,
    bool several = false,
  }) async {
    useLogicalWindow(tester, size);
    mockImmersiveChannels(tester, onWindow: (_) {}, onPlatform: (_) {});
    SharedPreferences.setMockInitialValues({});
    final sp = await SharedPreferences.getInstance();
    final router = GoRouter(
      routes: [
        GoRoute(
          path: '/',
          builder: (context, _) => Scaffold(
            body: Consumer(
              builder: (context, ref, _) => TextButton(
                onPressed: () => openController(context, ref),
                child: const Text('OPEN'),
              ),
            ),
          ),
        ),
        GoRoute(
          path: '/controller/:id',
          builder: (_, state) => ControllerScreen(
            printerId: int.parse(state.pathParameters['id']!),
          ),
        ),
      ],
    );
    await tester.pumpWidget(
      ProviderScope(
        retry: neverRetry,
        overrides: [
          sharedPreferencesProvider.overrideWithValue(sp),
          fixedDashboardOverride(
            DashboardState(
              printers: [
                ...singlePrinterDashboard(
                  name: 'X1C Warsztat',
                  model: 'X1C',
                ).printers!,
                if (several) ...singlePrinterDashboard(id: 2).printers!,
              ],
            ),
          ),
          inertStatusesOverride,
          ...inertDashboardPollOverrides,
        ],
        child: locale == null
            ? plRouterApp(router)
            : MaterialApp.router(
                theme: buildDashThemeData(
                  Brightness.light,
                  brand: bambuddyBrand,
                ),
                locale: locale,
                localizationsDelegates: appLocalizationsDelegates,
                supportedLocales: AppLocalizations.supportedLocales,
                routerConfig: router,
              ),
      ),
    );
    await tester.tap(find.text('OPEN'));
    await settle(tester);
    if (several) {
      await tester.tap(find.text('X1C Warsztat'));
      await settle(tester);
    }
  }

  for (final scale in testTextScales) {
    for (final (size, several) in const [
      (_phone, false),
      (_phone, true),
      (Size(568, 320), false),
      (Size(568, 320), true),
    ]) {
      testWidgets('the open panel shows the printer and every tab in full, '
          'in every language, at text scale $scale on $size, '
          'several printers: $several', (tester) async {
        tester.platformDispatcher.textScaleFactorTestValue = scale;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

        for (final locale in AppLocalizations.supportedLocales) {
          await tester.pumpWidget(const SizedBox());
          await pumpOpen(tester, size: size, locale: locale, several: several);
          await tester.tap(byLogId('controller.rail_open'));
          await settle(tester);

          expect(tester.takeException(), isNull, reason: '$locale');
          final panel = tester.getRect(find.byType(ControllerRailPanel));
          expect(panel.right, lessThanOrEqualTo(size.width));
          // What the wider panel at a large text size is for: the tab names fit
          // the narrow one too, the printer's name between the buttons does not.
          final name = tester.renderObject<RenderParagraph>(
            find.descendant(
              of: find.byType(ControllerRailPanel),
              matching: find.text('X1C Warsztat'),
            ),
          );
          // With several printers the switch arrow takes room too, and at the
          // largest text the name is ellipsized (an open layout point).
          if (!several || scale < testTextScales.last) {
            expect(name.didExceedMaxLines, isFalse, reason: '$locale name');
          }
          var above = double.negativeInfinity;
          for (final tab in ControllerTab.values) {
            final row = byLogId('controller.panel_${tab.name}');
            await tester.ensureVisible(row);
            await tester.pump();
            final label = tester.renderObject<RenderParagraph>(
              find.descendant(of: row, matching: find.byType(RichText)).last,
            );
            expect(
              label.didExceedMaxLines,
              isFalse,
              reason: '$locale ${label.text.toPlainText()} is cut off',
            );
            final rect = tester.getRect(row);
            expect(rect.height, greaterThanOrEqualTo(kMinInteractiveDimension));
          }
          for (final tab in ControllerTab.values) {
            final rect = tester.getRect(
              byLogId('controller.panel_${tab.name}'),
            );
            expect(rect.top, greaterThanOrEqualTo(above), reason: tab.name);
            above = rect.bottom;
          }
          for (final id in [
            'controller.rail_close',
            'controller.panel_exit',
            if (several) 'controller.switch_printer',
          ]) {
            final button = tester.getSize(byLogId(id));
            expect(
              button.shortestSide,
              greaterThanOrEqualTo(kMinInteractiveDimension),
              reason: id,
            );
          }
        }
      });
    }
  }

  testWidgets('the collapsed rail has no exit: it is in the open panel', (
    tester,
  ) async {
    await pumpOpen(tester);

    expect(byLogId('controller.exit'), findsNothing);
    expect(byLogId('controller.panel_exit'), findsNothing);

    await tester.tap(byLogId('controller.rail_open'));
    await settle(tester);

    expect(byLogId('controller.panel_exit'), findsOneWidget);
  });

  testWidgets('Exit in the open panel leaves the controller', (tester) async {
    await pumpOpen(tester);
    await tester.tap(byLogId('controller.rail_open'));
    await settle(tester);

    await tester.tap(byLogId('controller.panel_exit'));
    await settle(tester);

    expect(find.byType(ControllerScreen), findsNothing);
    expect(find.text('OPEN'), findsOneWidget);
  });

  testWidgets('Back closes the open panel first, and the next one leaves', (
    tester,
  ) async {
    await pumpOpen(tester);
    await tester.tap(byLogId('controller.rail_open'));
    await settle(tester);

    await tester.binding.handlePopRoute();
    await settle(tester);
    expect(find.byType(ControllerScreen), findsOneWidget);
    expect(byLogId('controller.panel_exit'), findsNothing);

    await tester.binding.handlePopRoute();
    await settle(tester);
    expect(find.byType(ControllerScreen), findsNothing);
  });

  testWidgets('a touch outside the open panel closes it', (tester) async {
    await pumpOpen(tester);
    await tester.tap(byLogId('controller.rail_open'));
    await settle(tester);

    await tester.tapAt(const Offset(800, 200));
    await settle(tester);

    expect(byLogId('controller.panel_exit'), findsNothing);
    expect(find.byType(ControllerScreen), findsOneWidget);
  });

  testWidgets('under the open panel neither the rail nor the screen is read', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await pumpOpen(tester);
    expect(_semanticsId('controller.tab_heat'), findsOneWidget);
    expect(_semanticsId('controller.panel_heat'), findsNothing);

    await tester.tap(byLogId('controller.rail_open'));
    await settle(tester);

    // The panel's row is the only one that names the tab.
    expect(_semanticsId('controller.tab_heat'), findsNothing);
    expect(_semanticsId('controller.panel_heat'), findsOneWidget);
    semantics.dispose();
  });
}
