import 'package:bambuddy_mobile/core/models/inventory.dart';
import 'package:bambuddy_mobile/features/inventory/inventory_providers.dart';
import 'package:bambuddy_mobile/features/inventory/inventory_screen.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:bambuddy_mobile/providers.dart';

import '../../helpers.dart';

/// The spool tile's meta line: weight, material number, drying date and AMS
/// slot. On one line they shared the width, which clipped the slot to
/// "AMS-A ·…" once and later the weight to "#1 · 6…". Every part now shows in
/// full, and the line wraps when it has to.
void main() {
  Future<void> pumpShelf(
    WidgetTester tester, {
    required Size surface,
    double textScale = 1.0,
    bool crowded = false,
  }) async {
    tester.view.physicalSize = surface;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    // A four-digit label weight and a three-digit remainder: the longest the
    // weight half realistically gets, which is when the row is tightest.
    // [crowded] adds the other two things the row can carry, a material number
    // and a last-dried date, which is when the three fixed parts compete.
    final spool = Spool(
      id: 128,
      material: 'PETG',
      brand: 'Polymaker',
      subtype: 'Translucent',
      labelWeight: 1000,
      weightUsed: 340,
      materialNumber: crowded ? 'BL-PLA-BK-1' : null,
      lastDriedAt: crowded ? DateTime(2026, 10, 28) : null,
    );
    const assignment = SpoolAssignment(
      spoolId: 128,
      printerId: 1,
      amsId: 0,
      trayId: 0,
    );

    await tester.pumpWidget(
      ProviderScope(
        retry: neverRetry,
        overrides: [
          inertGroupSpoolsOverride,
          inventoryProvider.overrideWith(
            () => FixedInventory(
              InventoryState(spools: [spool], assignments: [assignment]),
            ),
          ),
          noServerProfileOverride,
        ],
        child: plApp(const InventoryScreen(), builder: textScaled(textScale)),
      ),
    );
    await settle(tester);
  }

  /// The parts of the crowded tile's line, as the Polish app writes them.
  final weight = find.text('#128 · ${pl.inventoryRemaining('660')} / 1000g');
  final number = find.text('BL-PLA-BK-1');
  // Beside its icon, whatever the device's date format makes of the day.
  final dried = find.descendant(
    of: find
        .ancestor(of: find.byIcon(Icons.air), matching: find.byType(Row))
        .first,
    matching: find.byType(Text),
  );
  final slot = find.text('AMS-A · 1');

  /// What [part] was really painted with: a style inherited from above can cut
  /// a `Text` whose own fields say nothing about it.
  RenderParagraph paragraphOf(WidgetTester tester, Finder part) =>
      tester.renderObject<RenderParagraph>(
        find.descendant(of: part, matching: find.byType(RichText)),
      );

  /// How many lines [part] was laid out on.
  int linesOf(WidgetTester tester, Finder part) {
    final paragraph = paragraphOf(tester, part);
    return paragraph
        .getBoxesForSelection(
          TextSelection(
            baseOffset: 0,
            extentOffset: paragraph.text.toPlainText().length,
          ),
        )
        .map((box) => box.top.round())
        .toSet()
        .length;
  }

  for (final scale in testTextScales) {
    testWidgets('every part is whole on a 360 dp phone at ${scale}x text', (
      tester,
    ) async {
      await pumpShelf(
        tester,
        surface: const Size(360, 1600),
        textScale: scale,
        crowded: true,
      );

      for (final part in [weight, number, dried, slot]) {
        expect(part, findsOneWidget);
        final paragraph = paragraphOf(tester, part);
        final what = paragraph.text.toPlainText();
        expect(paragraph.softWrap, isTrue, reason: what);
        expect(paragraph.maxLines, isNull, reason: what);
        expect(paragraph.overflow, TextOverflow.clip, reason: what);
        expect(paragraph.didExceedMaxLines, isFalse, reason: what);
      }
      // The short parts have room on a line of their own at any size.
      for (final part in [number, dried, slot]) {
        expect(linesOf(tester, part), 1);
      }
      expect(tester.takeException(), isNull, reason: 'and nothing overflows');
    });
  }

  testWidgets('a line that fits stays one line', (tester) async {
    await pumpShelf(tester, surface: const Size(600, 900));

    expect(tester.getCenter(slot).dy, tester.getCenter(weight).dy);
    expect(linesOf(tester, weight), 1);
  });

  testWidgets('a line that does not fit wraps and keeps the weight on one '
      'line', (tester) async {
    await pumpShelf(tester, surface: const Size(360, 640), crowded: true);

    expect(linesOf(tester, weight), 1);
    expect(tester.getCenter(slot).dy, greaterThan(tester.getCenter(weight).dy));
  });

  // The *Low* badge shares the title row with the material tag. On a narrow
  // phone at large text the two together are wider than the row, and the title
  // between them has nothing left to give: the row overflowed by 14 dp at 320 dp
  // and 2.0x. From the large-text scale the badge moves to a line of its own
  // under the title, like a pill does elsewhere in the app.
  group('a low spool', () {
    Future<void> pumpLow(
      WidgetTester tester, {
      required double textScale,
      required bool selecting,
      double width = 320,
      double used = 950,
      bool crowded = false,
    }) async {
      tester.view.physicalSize = Size(width, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      final spool = Spool(
        id: 128,
        material: 'PETG-CF',
        brand: 'Polymaker',
        subtype: 'Translucent',
        labelWeight: 1000,
        weightUsed: used,
        lowStockThresholdPct: 20,
        materialNumber: crowded ? 'BL-PLA-BK-1' : null,
        lastDriedAt: crowded ? DateTime(2026, 10, 28) : null,
      );
      await tester.pumpWidget(
        ProviderScope(
          retry: neverRetry,
          overrides: [
            inertGroupSpoolsOverride,
            inventoryProvider.overrideWith(
              () => FixedInventory(InventoryState(spools: [spool])),
            ),
            noServerProfileOverride,
          ],
          child: plApp(const InventoryScreen(), builder: textScaled(textScale)),
        ),
      );
      await settle(tester);
      if (selecting) {
        await tester.longPress(find.textContaining('Polymaker'));
        await settle(tester);
      }
    }

    final badge = find.text(pl.inventoryLowStock.toUpperCase());

    for (final scale in testTextScales) {
      for (final selecting in [false, true]) {
        testWidgets('fits a 320 dp phone at ${scale}x text'
            '${selecting ? ', being picked' : ''}', (tester) async {
          await pumpLow(tester, textScale: scale, selecting: selecting);

          expect(badge, findsOneWidget);
          expect(tester.takeException(), isNull, reason: 'nothing overflows');
        });
      }
    }

    // The weight, which starts the meta line.
    final weightLine = find.textContaining('#128 ·');
    for (final scale in testTextScales) {
      testWidgets('a spool that is not low takes no room for a badge, at '
          '${scale}x text', (tester) async {
        await pumpLow(
          tester,
          textScale: scale,
          selecting: false,
          width: 360,
          used: 300,
        );

        // Nothing of it is drawn, not even the line's padding.
        expect(
          tester.getSize(find.byKey(const ValueKey('low_badge_room'))).height,
          0,
        );
        expect(
          tester.getTopLeft(weightLine).dx,
          tester.getTopLeft(find.byType(LinearProgressIndicator)).dx,
        );
      });

      testWidgets('crowded and low it still fits 320 dp at ${scale}x text', (
        tester,
      ) async {
        await pumpLow(
          tester,
          textScale: scale,
          selecting: false,
          crowded: true,
        );

        expect(badge, findsOneWidget);
        expect(tester.takeException(), isNull, reason: 'nothing overflows');
      });
    }

    testWidgets('keeps the badge beside the title at the default text', (
      tester,
    ) async {
      await pumpLow(tester, textScale: 1.0, selecting: false, width: 360);

      final title = find.text('Polymaker PETG-CF Translucent');
      expect(tester.getCenter(badge).dy, tester.getCenter(title).dy);
    });

    testWidgets('drops the badge below the title at large text', (
      tester,
    ) async {
      await pumpLow(
        tester,
        textScale: testTextScales.first,
        selecting: false,
        width: 360,
      );

      final title = find.text('Polymaker PETG-CF Translucent');
      expect(
        tester.getTopLeft(badge).dy,
        greaterThan(tester.getBottomLeft(title).dy),
      );
    });
  });
}
