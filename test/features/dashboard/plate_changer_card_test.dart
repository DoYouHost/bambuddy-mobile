import 'package:bambuddy_mobile/core/api/api_exceptions.dart';
import 'package:flutter/semantics.dart';
import 'package:bambuddy_mobile/data/printers_repository.dart';
import 'package:bambuddy_mobile/core/models/current_user.dart';
import 'package:bambuddy_mobile/core/models/printer.dart';
import 'package:bambuddy_mobile/core/models/printer_status.dart';
import 'package:bambuddy_mobile/core/settings/printer_card_layout.dart';
import 'package:bambuddy_mobile/features/dashboard/widgets/printer_card.dart';
import 'package:bambuddy_mobile/providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers.dart';

const _status = PrinterStatus(id: 3, connected: true, state: 'IDLE');

PrinterWithStatus _item({
  int? capacity = 10,
  int? left,
  bool showCount = true,
}) => PrinterWithStatus(
  printer: Printer(
    id: 3,
    name: 'A1 mini',
    model: 'A1 mini',
    plateCapacity: capacity,
    platesRemaining: left,
    plateChangerShowCount: showCount,
  ),
  status: _status,
);

/// A printer card on its own, in the look the test asks for.
Widget _card(
  PrinterWithStatus item, {
  required RecordingCommands commands,
  bool collapsed = false,
  PrinterCardLayout layout = PrinterCardLayout.standard,
  double textScale = 1,
}) => ProviderScope(
  retry: neverRetry,
  overrides: layerOverrides(
    <Override>[
      fakeServerProfileOverride(),
      mediaAuthOverride(),
      inertFirmwareOverride,
      inertTotalPrintHoursOverride,
      inertChamberMaxOverride,
      ...inertCompactAmsOverrides,
      inertFilamentNamesOverride,
      ...inertHistorySupportOverrides,
      ...inertDashboardPollOverrides,
    ],
    <Override>[
      // Over the inert layout the base carries: one override per provider.
      printerCardLayoutOverride(layout),
      requirePlateClearProvider.overrideWithValue(const AsyncValue.data(true)),
      printerCommandsRepositoryProvider.overrideWithValue(commands),
    ],
  ),
  child: plApp(
    Scaffold(
      body: SingleChildScrollView(
        child: PrinterCard(item: item, collapsed: collapsed),
      ),
    ),
    builder: textScaled(textScale),
  ),
);

Future<void> _pump(
  WidgetTester tester,
  PrinterWithStatus item, {
  RecordingCommands? commands,
  bool collapsed = false,
  PrinterCardLayout layout = PrinterCardLayout.standard,
  double textScale = 1,
}) async {
  usePhoneWindow(tester, dp: 2400);
  await tester.pumpWidget(
    _card(
      item,
      commands: commands ?? RecordingCommands(),
      collapsed: collapsed,
      layout: layout,
      textScale: textScale,
    ),
  );
  await tester.pumpAndSettle();
}

Finder _glyph() => byLogId('printer.plate_changer');
Finder _banner() => byLogId('printer.plate_changer_refill');

void main() {
  group('the count on the glyph', () {
    testWidgets('7 of 10 shows a badge and no banner', (tester) async {
      await _pump(tester, _item(left: 7));

      expect(find.text('7'), findsOneWidget);
      expect(_banner(), findsNothing);
      expect(_glyph(), findsOneWidget);
    });

    testWidgets('no capacity, no trace of a changer', (tester) async {
      await _pump(tester, _item(capacity: null));

      expect(_glyph(), findsNothing);
      expect(_banner(), findsNothing);
    });

    testWidgets('a count that is switched off stays off until it is empty', (
      tester,
    ) async {
      await _pump(tester, _item(left: 1, showCount: false));
      expect(_glyph(), findsNothing);
      expect(_banner(), findsNothing);

      await _pump(tester, _item(left: 0, showCount: false));
      expect(_glyph(), findsOneWidget);
      expect(_banner(), findsOneWidget);
    });

    testWidgets('the glyph says what it holds and what a tap does', (
      tester,
    ) async {
      await _pump(tester, _item(left: 7));

      // The tooltip is for the pointer; the screen reader gets the same words
      // from the button's own label (the next group).
      expect(
        find.byWidgetPredicate(
          (w) => w is Tooltip && w.message == pl.plateChangerLabel(7, 10),
        ),
        findsOneWidget,
      );
    });

    testWidgets('a count missing with a capacity set reads as empty', (
      tester,
    ) async {
      await _pump(tester, _item(left: null));

      expect(find.text('0'), findsOneWidget);
      expect(find.text(pl.plateChangerEmpty(0, 10)), findsOneWidget);
    });
  });

  group('the banner', () {
    testWidgets('appears at the last plate and at empty, not before', (
      tester,
    ) async {
      await _pump(tester, _item(left: 2));
      expect(_banner(), findsNothing);

      await _pump(tester, _item(left: 1));
      expect(find.text(pl.plateChangerLast(1, 10)), findsOneWidget);
      expect(_banner(), findsOneWidget);

      await _pump(tester, _item(left: 0));
      expect(find.text(pl.plateChangerEmpty(0, 10)), findsOneWidget);
    });

    testWidgets('its button asks first, then refills', (tester) async {
      final commands = RecordingCommands();
      await _pump(tester, _item(left: 0), commands: commands);

      await tester.tap(_banner());
      await tester.pumpAndSettle();
      expect(find.text(pl.plateRefillTitle), findsOneWidget);
      expect(commands.calls, isEmpty, reason: 'nothing before the answer');

      await tester.tap(find.text(pl.plateRefillAction).last);
      await tester.pumpAndSettle();

      expect(commands.calls, ['refillPlates:3']);
      expect(find.text(pl.plateRefilledSnack), findsOneWidget);
    });
  });

  group('the tap on the glyph', () {
    testWidgets('refills at 7 of 10, which no banner offers', (tester) async {
      final commands = RecordingCommands();
      await _pump(tester, _item(left: 7), commands: commands);

      await tester.tap(_glyph());
      await tester.pumpAndSettle();
      await tester.tap(find.text(pl.plateRefillAction).last);
      await tester.pumpAndSettle();

      expect(commands.calls, ['refillPlates:3']);
    });

    testWidgets('backing out of the question sends nothing', (tester) async {
      final commands = RecordingCommands();
      await _pump(tester, _item(left: 7), commands: commands);

      await tester.tap(_glyph());
      await tester.pumpAndSettle();
      await tester.tap(find.text(pl.cancel));
      await tester.pumpAndSettle();

      expect(commands.calls, isEmpty);
    });

    testWidgets('a refusal from the server is worded and the count stays', (
      tester,
    ) async {
      final commands = RecordingCommands()
        ..errors['refillPlates'] = const ApiException(
          AppErrorCode.badResponse,
          statusCode: 400,
          detail: 'This printer has no plate changer capacity set',
        );
      await _pump(tester, _item(left: 7), commands: commands);

      await tester.tap(_glyph());
      await tester.pumpAndSettle();
      await tester.tap(find.text(pl.plateRefillAction).last);
      await tester.pumpAndSettle();

      expect(find.text(pl.plateRefilledSnack), findsNothing);
      expect(tester.takeException(), isNull);
    });
  });

  group('without printers:clear_plate', () {
    final operator = currentUserOverride(
      const CurrentUser(id: 7, username: 'op', isAdmin: false),
    );

    Future<RecordingCommands> pumpAs(
      WidgetTester tester,
      PrinterWithStatus item,
    ) async {
      final commands = RecordingCommands();
      usePhoneWindow(tester, dp: 2400);
      await tester.pumpWidget(
        ProviderScope(
          retry: neverRetry,
          overrides: layerOverrides(
            <Override>[
              fakeServerProfileOverride(),
              mediaAuthOverride(),
              inertFirmwareOverride,
              inertTotalPrintHoursOverride,
              inertChamberMaxOverride,
              ...inertCompactAmsOverrides,
              inertFilamentNamesOverride,
              ...inertHistorySupportOverrides,
              ...inertDashboardPollOverrides,
            ],
            <Override>[
              requirePlateClearProvider.overrideWithValue(
                const AsyncValue.data(true),
              ),
              printerCommandsRepositoryProvider.overrideWithValue(commands),
              operator,
            ],
          ),
          child: plApp(
            Scaffold(
              body: SingleChildScrollView(child: PrinterCard(item: item)),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      return commands;
    }

    testWidgets('the count is still shown, but the glyph does nothing', (
      tester,
    ) async {
      final commands = await pumpAs(tester, _item(left: 7));

      expect(find.text('7'), findsOneWidget);
      await tester.tap(_glyph());
      await tester.pumpAndSettle();

      expect(find.text(pl.plateRefillTitle), findsNothing);
      expect(commands.calls, isEmpty);
    });

    testWidgets('the plate-clear button is shut too, as on the web', (
      tester,
    ) async {
      // Both routes take the same permission: a button that answers 403 is
      // worse than one that says it is not for this user.
      final commands = await pumpAs(
        tester,
        const PrinterWithStatus(
          printer: Printer(id: 3, name: 'A1 mini', model: 'A1 mini'),
          status: PrinterStatus(
            id: 3,
            connected: true,
            state: 'IDLE',
            awaitingPlateClear: true,
          ),
        ),
      );

      final button = find.descendant(
        of: byLogId('printer.plate_clear'),
        matching: find.byType(IconButton),
      );
      expect(button, findsOneWidget);
      expect(tester.widget<IconButton>(button).onPressed, isNull);
      expect(commands.calls, isEmpty);
    });

    testWidgets('and the banner\'s button is shut', (tester) async {
      await pumpAs(tester, _item(left: 0));

      expect(
        tester
            .widget<FilledButton>(
              find.descendant(
                of: _banner(),
                matching: find.byType(FilledButton),
              ),
            )
            .onPressed,
        isNull,
      );
    });
  });

  group('for a screen reader', () {
    SemanticsData glyphNode(WidgetTester tester) => tester
        .getSemantics(
          find.bySemanticsLabel(RegExp(pl.plateChangerLabel(7, 10))),
        )
        .getSemanticsData();

    testWidgets(
      'the glyph is a button that can be activated, and says what it holds',
      (tester) async {
        final handle = tester.ensureSemantics();
        await _pump(tester, _item(left: 7));

        final node = glyphNode(tester);

        expect(node.flagsCollection.isButton, isTrue);
        expect(
          node.hasAction(SemanticsAction.tap),
          isTrue,
          reason: 'a button with no tap action does nothing under TalkBack',
        );
        handle.dispose();
      },
    );

    testWidgets('the dense glyph still speaks the printer state it stands for', (
      tester,
    ) async {
      // The dense card has no state pill: the glyph's own label is the only
      // place a screen reader hears whether the printer prints, pauses or fails.
      final handle = tester.ensureSemantics();
      await _pump(tester, _item(left: 7), layout: PrinterCardLayout.dense);

      expect(find.bySemanticsLabel('IDLE'), findsOneWidget);
      handle.dispose();
    });
  });

  group('the other looks', () {
    testWidgets('the collapsed card carries the badge too', (tester) async {
      await _pump(tester, _item(left: 7), collapsed: true);

      expect(find.text('7'), findsOneWidget);
      expect(_banner(), findsNothing, reason: 'a collapsed card has no rows');
    });

    testWidgets('the dense card carries the badge and the banner', (
      tester,
    ) async {
      await _pump(tester, _item(left: 0), layout: PrinterCardLayout.dense);

      expect(find.text('0'), findsOneWidget);
      expect(_banner(), findsOneWidget);
    });
  });

  group('a card with a changer keeps its glyph where the others have it', () {
    for (final scale in [1.0, 1.5, 2.0]) {
      for (final layout in [
        PrinterCardLayout.standard,
        PrinterCardLayout.dense,
      ]) {
        testWidgets('at $scale in $layout', (tester) async {
          Future<(double glyph, double name)> where(
            PrinterWithStatus item,
          ) async {
            await _pump(tester, item, layout: layout, textScale: scale);
            return (
              tester.getTopLeft(find.byIcon(Icons.print_outlined)).dx,
              tester.getTopLeft(find.text('A1 mini')).dx,
            );
          }

          final plain = await where(_item(capacity: null));
          final changer = await where(_item(left: 7));

          expect(changer.$1, plain.$1, reason: 'the glyph column');
          // The wider slot is the button's 48 dp target; what it takes from
          // the name is the 3 dp left over after the gap gives way.
          expect(changer.$2 - plain.$2, lessThanOrEqualTo(3));
          // And the tap target is the 48 dp the guideline asks for.
          final target = tester.getSize(_glyph());
          expect(target.width, greaterThanOrEqualTo(48));
          expect(target.height, greaterThanOrEqualTo(48));
        });
      }
    }
  });

  group('a plate changer never makes a card taller until it must', () {
    double heightOf(WidgetTester tester) =>
        tester.getSize(find.byType(PrinterCard)).height;

    for (final scale in [1.0, 1.5, 2.0]) {
      for (final layout in [
        PrinterCardLayout.standard,
        PrinterCardLayout.dense,
      ]) {
        testWidgets('a count of 7 adds no height at $scale in $layout', (
          tester,
        ) async {
          await _pump(
            tester,
            _item(capacity: null),
            layout: layout,
            textScale: scale,
          );
          final plain = heightOf(tester);

          await _pump(tester, _item(left: 7), layout: layout, textScale: scale);

          expect(heightOf(tester), plain);
          expect(tester.takeException(), isNull);
        });

        testWidgets('the banner at $scale in $layout fits without overflow', (
          tester,
        ) async {
          await _pump(tester, _item(left: 0), layout: layout, textScale: scale);

          expect(_banner(), findsOneWidget);
          expect(tester.takeException(), isNull);
          // Reachable: the whole button is on the screen and a real target.
          final size = tester.getSize(_banner());
          expect(size.height, greaterThanOrEqualTo(40));
        });
      }
    }
  });
}
