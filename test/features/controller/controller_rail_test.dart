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

Finder _panelPill() => find.descendant(
  of: find.byType(ControllerRailPanel),
  matching: find.byType(DashPill),
);

void main() {
  Future<void> pumpOpen(
    WidgetTester tester, {
    Size size = _phone,
    Locale? locale,
    bool several = false,
    String name = 'X1C Warsztat',
    String? model = 'X1C',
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
                ...singlePrinterDashboard(name: name, model: model).printers!,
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
      await tester.tap(find.text(name));
      await settle(tester);
    }
  }

  for (final scale in testTextScales) {
    for (final (size, several) in const [
      (_phone, false),
      (_phone, true),
      (Size(568, 320), false),
      (Size(568, 320), true),
      // A split screen.
      (Size(360, 640), true),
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
          final panel = tester.getRect(
            find
                .descendant(
                  of: find.byType(ControllerRailPanel),
                  matching: find.byType(Material),
                )
                .first,
          );
          expect(panel.right, lessThanOrEqualTo(size.width));
          final name = tester.renderObject<RenderParagraph>(
            find.descendant(
              of: find.byType(ControllerRailPanel),
              matching: find.text('X1C Warsztat'),
            ),
          );
          expect(name.didExceedMaxLines, isFalse, reason: '$locale name');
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

  // Beside the pill such a name would wrap; the pill moves under it instead.
  testWidgets('the state pill gives way to a long name', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = testTextScales.last;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    const long = 'Drukarka w warsztacie';

    await pumpOpen(
      tester,
      size: const Size(568, 320),
      several: true,
      name: long,
    );
    await tester.tap(byLogId('controller.rail_open'));
    await settle(tester);

    expect(tester.takeException(), isNull);
    final name = tester.renderObject<RenderParagraph>(
      find.descendant(
        of: find.byType(ControllerRailPanel),
        matching: find.text(long),
      ),
    );
    expect(
      name.size.width,
      greaterThanOrEqualTo(name.getMaxIntrinsicWidth(double.infinity) - 1),
    );
    expect(
      tester.getRect(_panelPill()).top,
      greaterThanOrEqualTo(tester.getRect(find.text(long).last).bottom),
    );
  });

  testWidgets('the state pill stays beside a name that leaves it room', (
    tester,
  ) async {
    await pumpOpen(tester);
    await tester.tap(byLogId('controller.rail_open'));
    await settle(tester);

    final name = find.descendant(
      of: find.byType(ControllerRailPanel),
      matching: find.text('X1C Warsztat'),
    );
    expect(
      tester.getRect(_panelPill()).top,
      lessThan(tester.getRect(name).bottom),
    );
  });

  testWidgets('a one-letter name still gives the switcher a full tap target', (
    tester,
  ) async {
    await pumpOpen(tester, several: true, name: 'A', model: null);
    await tester.tap(byLogId('controller.rail_open'));
    await settle(tester);

    expect(
      tester.getSize(byLogId('controller.switch_printer')).width,
      greaterThanOrEqualTo(kMinInteractiveDimension),
    );
  });

  testWidgets('every control of the rail and the panel is read as a button', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await pumpOpen(tester, several: true);
    void isButton(String id) => expect(
      tester.getSemantics(byLogId(id)),
      isSemantics(isButton: true),
      reason: id,
    );
    isButton('controller.rail_open');
    isButton('controller.tab_heat');

    await tester.tap(byLogId('controller.rail_open'));
    await settle(tester);
    for (final id in [
      'controller.rail_close',
      'controller.switch_printer',
      'controller.panel_exit',
      'controller.panel_heat',
    ]) {
      isButton(id);
    }
    semantics.dispose();
  });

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

    // Beside the panel, and under it: it is only as tall as its content.
    for (final outside in const [Offset(800, 200), Offset(200, 370)]) {
      await tester.tapAt(outside);
      await settle(tester);

      expect(
        byLogId('controller.panel_exit'),
        findsNothing,
        reason: '$outside',
      );
      expect(find.byType(ControllerScreen), findsOneWidget);
      await tester.tap(byLogId('controller.rail_open'));
      await settle(tester);
    }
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
