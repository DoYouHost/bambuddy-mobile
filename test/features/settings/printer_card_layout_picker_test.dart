import 'dart:ui' show Tristate;

import 'package:bambuddy_mobile/core/settings/printer_card_layout.dart';
import 'package:bambuddy_mobile/features/dashboard/card_collapse_providers.dart';
import 'package:bambuddy_mobile/features/settings/printer_card_layout_picker.dart';
import 'package:bambuddy_mobile/providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../helpers.dart';

void main() {
  group('what is stored', () {
    Future<ProviderContainer> container(Map<String, Object> stored) async {
      SharedPreferences.setMockInitialValues(stored);
      final prefs = await SharedPreferences.getInstance();
      final c = ProviderContainer(
        retry: neverRetry,
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
      );
      addTearDown(c.dispose);
      return c;
    }

    test('an install that never chose keeps the standard card', () async {
      final c = await container({});

      expect(c.read(printerCardLayoutProvider), PrinterCardLayout.standard);
    });

    test('reads what it wrote', () async {
      final c = await container({'printer_card_layout': 'dense'});

      expect(c.read(printerCardLayoutProvider), PrinterCardLayout.dense);
    });

    test('a value from a later version reads as the standard card', () async {
      final c = await container({'printer_card_layout': 'ultra'});

      expect(c.read(printerCardLayoutProvider), PrinterCardLayout.standard);
    });

    test('a choice is kept in the preferences', () async {
      final c = await container({});
      final notifier = c.read(printerCardLayoutProvider.notifier);

      await notifier.set(PrinterCardLayout.dense);

      expect(c.read(printerCardLayoutProvider), PrinterCardLayout.dense);
      expect(
        c.read(settingsRepositoryProvider).loadPrinterCardLayout(),
        PrinterCardLayout.dense,
      );
    });
  });

  group('the picker', () {
    late ProviderContainer container;

    Future<void> pump(WidgetTester tester, {double scale = 1}) async {
      useLogicalWindow(tester, const Size(411, 1400));
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      await pumpPhone(
        tester,
        Scaffold(
          body: SingleChildScrollView(
            child: Consumer(
              builder: (context, ref, _) {
                container = ProviderScope.containerOf(context, listen: false);
                return const PrinterCardLayoutPicker();
              },
            ),
          ),
        ),
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
        builder: textScaled(scale),
      );
      await tester.pumpAndSettle();
    }

    bool selected(WidgetTester tester, String id) =>
        tester
            .getSemantics(byLogId(id))
            .getSemanticsData()
            .flagsCollection
            .isSelected ==
        Tristate.isTrue;

    testWidgets('shows both layouts, each as a picture of the screen', (
      tester,
    ) async {
      await pump(tester);

      expect(find.byType(PrinterCardLayoutPreview), findsNWidgets(2));
      expect(find.text(pl.printerCardLayoutStandard), findsOneWidget);
      expect(find.text(pl.printerCardLayoutDense), findsOneWidget);
      expect(find.text(pl.printerCardLayoutDenseDesc), findsOneWidget);
    });

    testWidgets('starts on the standard card', (tester) async {
      final handle = tester.ensureSemantics();
      await pump(tester);

      expect(
        selected(tester, 'app_settings.printer_card_layout.standard'),
        isTrue,
      );
      expect(
        selected(tester, 'app_settings.printer_card_layout.dense'),
        isFalse,
      );
      handle.dispose();
    });

    testWidgets('a tap chooses a layout, saves it and moves the mark', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await pump(tester);

      await tester.tap(byLogId('app_settings.printer_card_layout.dense'));
      await tester.pumpAndSettle();

      expect(
        container.read(printerCardLayoutProvider),
        PrinterCardLayout.dense,
      );
      expect(
        container.read(settingsRepositoryProvider).loadPrinterCardLayout(),
        PrinterCardLayout.dense,
      );
      expect(
        selected(tester, 'app_settings.printer_card_layout.dense'),
        isTrue,
      );
      expect(
        selected(tester, 'app_settings.printer_card_layout.standard'),
        isFalse,
      );

      await tester.tap(byLogId('app_settings.printer_card_layout.standard'));
      await tester.pumpAndSettle();

      expect(
        container.read(printerCardLayoutProvider),
        PrinterCardLayout.standard,
      );
      handle.dispose();
    });

    for (final scale in [1.0, 1.5, 2.0]) {
      testWidgets('holds at text ${(scale * 100).round()} %', (tester) async {
        await pump(tester, scale: scale);

        expect(tester.takeException(), isNull);
        for (final id in [
          'app_settings.printer_card_layout.standard',
          'app_settings.printer_card_layout.dense',
        ]) {
          final rect = tester.getRect(byLogId(id));
          expect(rect.height, greaterThanOrEqualTo(48), reason: id);
          expect(rect.right, lessThanOrEqualTo(411), reason: id);
        }
      });
    }
  });
}
