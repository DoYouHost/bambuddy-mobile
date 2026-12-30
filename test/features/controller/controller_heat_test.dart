import 'package:bambuddy_mobile/core/api/api_exceptions.dart';
import 'package:bambuddy_mobile/core/models/printer.dart';
import 'package:bambuddy_mobile/core/models/printer_status.dart';
import 'package:bambuddy_mobile/data/printers_repository.dart';
import 'package:bambuddy_mobile/features/controller/controller_heat.dart';
import 'package:bambuddy_mobile/features/dashboard/controls_providers.dart';
import 'package:bambuddy_mobile/features/dashboard/providers.dart';
import 'package:bambuddy_mobile/providers.dart';
import 'package:dash_kit/dash_kit.dart';
import 'package:bambuddy_mobile/features/controller/scale_to_fit.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../helpers.dart';
import 'controller_harness.dart';

const _phone = Size(844, 390);

PrinterStatus _status({
  Map<String, double>? temps,
  String state = 'IDLE',
  int? extruder,
  int? airduct,
  bool? heater,
}) => PrinterStatus(
  id: 1,
  connected: true,
  supportsChamberHeater: heater,
  state: state,
  activeExtruder: extruder,
  airductMode: airduct,
  coolingFanSpeed: 70,
  bigFan1Speed: 40,
  bigFan2Speed: 0,
  temperatures:
      temps ??
      const {
        'nozzle': 218,
        'nozzle_target': 220,
        'bed': 60,
        'bed_target': 60,
        'chamber': 34,
      },
);

void main() {
  late RecordingCommands commands;

  Future<void> pump(
    WidgetTester tester,
    PrinterStatus status, {
    String model = 'X1C',
    Size size = _phone,
    bool refused = false,
  }) async {
    commands = RecordingCommands();
    await pumpControllerPanel(
      tester,
      scaledControllerBody(const ControllerHeat(printerId: 1)),
      status: status,
      model: model,
      size: size,
      overrides: [
        printerCommandsRepositoryProvider.overrideWithValue(commands),
        if (refused)
          controlRefusedProvider(
            ControlPermission.control,
          ).overrideWithValue(true),
      ],
    );
  }

  Future<void> tapStep(WidgetTester tester, String id, {int index = 0}) async {
    await tester.tap(byLogId(id).at(index));
    await tester.pump();
  }

  group('a fan', () {
    testWidgets('reading out of range is shown at the end, not a crash', (
      tester,
    ) async {
      await pump(
        tester,
        const PrinterStatus(
          id: 1,
          connected: true,
          state: 'IDLE',
          coolingFanSpeed: 120,
          temperatures: {'nozzle': 30, 'bed': 25},
        ),
      );

      expect(tester.takeException(), isNull);
      expect(find.text('100%'), findsOneWidget);
    });
  });

  group('the targets', () {
    testWidgets('show each heater with the target it is heading for', (
      tester,
    ) async {
      await pump(tester, _status());

      // The reading is in the ring, the target only on the button.
      expect(find.text('218°'), findsOneWidget);
      expect(find.text('220'), findsOneWidget);
      expect(find.text('220°'), findsNothing);
      expect(find.text('60°'), findsOneWidget);
      expect(find.text('60'), findsOneWidget);
    });

    testWidgets('keep the target off the ring, a heater with none says Off', (
      tester,
    ) async {
      await pump(
        tester,
        _status(
          temps: const {
            'nozzle': 230,
            'nozzle_target': 200,
            'bed': 40,
            'chamber': 34,
          },
        ),
      );

      expect(find.text('230°'), findsOneWidget);
      expect(find.text('200'), findsOneWidget);
      expect(find.text('200°'), findsNothing);
      expect(find.text(pl.ctrlOff), findsNWidgets(2), reason: 'bed, chamber');
    });

    testWidgets(
      'plus raises the nozzle and minus lowers the bed, one step each',
      (tester) async {
        await pump(tester, _status());

        await tapStep(tester, 'controller.heat_plus');
        expect(commands.calls, ['nozzle:1:225:0']);

        await tapStep(tester, 'controller.heat_minus', index: 1);
        expect(commands.calls, ['nozzle:1:225:0', 'bed:1:55']);
      },
    );

    testWidgets('at zero the target reads Off and cannot go lower', (
      tester,
    ) async {
      await pump(
        tester,
        _status(temps: const {'nozzle': 30, 'bed': 25, 'chamber': 20}),
      );

      expect(
        find.descendant(
          of: byLogId('controller.heat_target'),
          matching: find.text(pl.ctrlOff),
        ),
        findsNWidgets(2),
      );
      await tester.tap(byLogId('controller.heat_minus').first);
      await tester.pump();

      expect(commands.calls, isEmpty);
    });

    testWidgets('the ceiling stops plus, and a step never overshoots it', (
      tester,
    ) async {
      await pump(
        tester,
        _status(temps: const {'nozzle': 298, 'nozzle_target': 298, 'bed': 25}),
      );

      await tapStep(tester, 'controller.heat_plus');

      expect(commands.calls, ['nozzle:1:300:0']);
    });

    testWidgets('a target already at the ceiling cannot be raised', (
      tester,
    ) async {
      await pump(
        tester,
        _status(temps: const {'nozzle': 300, 'nozzle_target': 300, 'bed': 25}),
      );

      await tester.tap(byLogId('controller.heat_plus').first);
      await tester.pump();

      expect(commands.calls, isEmpty);
    });
  });

  group('typing a target', () {
    Future<void> openKeypad(WidgetTester tester, {int index = 0}) async {
      await tester.tap(byLogId('controller.heat_target').at(index));
      await settle(tester);
    }

    Future<void> typeDigits(WidgetTester tester, String digits) async {
      for (final digit in digits.split('')) {
        await tester.tap(byLogId('controller.heat_target_key.$digit'));
        await tester.pump();
      }
    }

    Future<void> confirm(WidgetTester tester) async {
      await tester.tap(byLogId('controller.heat_target_set'));
      await settle(tester);
    }

    /// What the target button of the heater at [index] says.
    Finder typedIn(String text, {int index = 0}) => find.descendant(
      of: byLogId('controller.heat_target').at(index),
      matching: find.text(text),
    );

    testWidgets('sets the number that was typed', (tester) async {
      await pump(tester, _status());
      await openKeypad(tester);

      await typeDigits(tester, '230');
      await confirm(tester);

      expect(commands.calls, ['nozzle:1:230:0']);
    });

    testWidgets('holds a number above the ceiling to it', (tester) async {
      await pump(tester, _status());
      await openKeypad(tester);

      await typeDigits(tester, '999');
      await confirm(tester);

      expect(commands.calls, ['nozzle:1:300:0']);
    });

    testWidgets('holds a number to the ceiling of that heater', (tester) async {
      await pump(tester, _status(heater: true), model: 'H2D');
      await openKeypad(tester, index: 2);

      await typeDigits(tester, '999');
      await confirm(tester);

      expect(commands.calls, ['chamber:1:60']);
    });

    testWidgets('marks the button that takes the digits while it is open', (
      tester,
    ) async {
      await pump(tester, _status());
      BorderSide? border(int index) => tester
          .widget<FilledButton>(
            find.descendant(
              of: byLogId('controller.heat_target').at(index),
              matching: find.byType(FilledButton),
            ),
          )
          .style
          ?.side
          ?.resolve({});
      final accent = DashTokens.of(
        tester.element(find.byType(ControllerHeat)),
      ).accent;
      expect(border(0)?.color, isNot(accent));

      await openKeypad(tester);
      expect(border(0)?.color, accent);
      // Only the one being typed in.
      expect(border(1)?.color, isNot(accent));

      await tester.tap(byLogId('controller.heat_target_cancel'));
      await settle(tester);
      expect(border(0)?.color, isNot(accent));
    });

    testWidgets('a lone 0 switches the heater off', (tester) async {
      await pump(tester, _status());
      await openKeypad(tester);

      await typeDigits(tester, '0');
      await confirm(tester);

      expect(commands.calls, ['nozzle:1:0:0']);
    });

    testWidgets('a second 0 is still just 0', (tester) async {
      await pump(tester, _status());
      await openKeypad(tester);

      await typeDigits(tester, '00');
      expect(typedIn('0'), findsOneWidget);
      await confirm(tester);

      expect(commands.calls, ['nozzle:1:0:0']);
    });

    testWidgets('a leading 0 gives way to the next digit', (tester) async {
      await pump(tester, _status());
      await openKeypad(tester);

      await typeDigits(tester, '05');
      expect(typedIn('5'), findsOneWidget);
      await confirm(tester);

      expect(commands.calls, ['nozzle:1:5:0']);
    });

    testWidgets('the first digit replaces the target the button showed', (
      tester,
    ) async {
      await pump(tester, _status());
      await openKeypad(tester);
      expect(typedIn('220'), findsOneWidget);

      await typeDigits(tester, '2');
      expect(typedIn('2'), findsOneWidget);
      await typeDigits(tester, '5');
      expect(typedIn('25'), findsOneWidget);
      await confirm(tester);

      expect(commands.calls, ['nozzle:1:25:0']);
    });

    testWidgets('takes no more than three digits', (tester) async {
      await pump(tester, _status());
      await openKeypad(tester);

      await typeDigits(tester, '2305');
      expect(typedIn('230'), findsOneWidget);
      await confirm(tester);

      expect(commands.calls, ['nozzle:1:230:0']);
    });

    testWidgets('confirming with nothing typed sends nothing', (tester) async {
      await pump(tester, _status());
      await openKeypad(tester);

      await confirm(tester);

      expect(commands.calls, isEmpty);
      expect(byLogId('controller.heat_target_key.1'), findsNothing);
    });

    testWidgets('cancelling sends nothing and gives the button back', (
      tester,
    ) async {
      await pump(tester, _status());
      await openKeypad(tester);
      await typeDigits(tester, '230');

      await tester.tap(byLogId('controller.heat_target_cancel'));
      await settle(tester);

      expect(commands.calls, isEmpty);
      expect(typedIn('220'), findsOneWidget);
    });

    testWidgets('a tap outside closes it and sends nothing', (tester) async {
      await pump(tester, _status());
      await openKeypad(tester);
      await typeDigits(tester, '230');

      await tester.tapAt(const Offset(4, 200));
      await settle(tester);

      expect(commands.calls, isEmpty);
      expect(byLogId('controller.heat_target_key.1'), findsNothing);
      expect(typedIn('220'), findsOneWidget);
    });

    testWidgets('is laid out as a keypad', (tester) async {
      await pump(tester, _status());
      await openKeypad(tester);

      Rect key(String id) =>
          tester.getRect(byLogId('controller.heat_target_$id'));
      Rect digit(int d) => key('key.$d');
      for (final row in const [
        [1, 2, 3],
        [4, 5, 6],
        [7, 8, 9],
      ]) {
        expect(digit(row[1]).top, digit(row[0]).top);
        expect(digit(row[2]).top, digit(row[0]).top);
        expect(digit(row[0]).left, lessThan(digit(row[1]).left));
        expect(digit(row[1]).left, lessThan(digit(row[2]).left));
      }
      expect(digit(4).top, greaterThan(digit(1).top));
      expect(digit(7).top, greaterThan(digit(4).top));
      expect(digit(0).top, greaterThan(digit(7).top));
      expect(digit(0).center.dx, digit(8).center.dx);
      // ✕ and ✓ flank the 0 on its row.
      expect(key('cancel').top, digit(0).top);
      expect(key('cancel').right, lessThan(digit(0).left));
      expect(key('set').top, digit(0).top);
      expect(key('set').left, greaterThan(digit(0).right));
      expect(tester.takeException(), isNull);
    });

    testWidgets('is dragged by its handle, keys and all', (tester) async {
      await pump(tester, _status());
      await openKeypad(tester);
      final before = tester.getRect(byLogId('controller.heat_target_key.5'));

      await tester.drag(
        byLogId('controller.heat_target_handle'),
        const Offset(-120, 30),
      );
      await tester.pump();

      final moved = tester
          .getRect(byLogId('controller.heat_target_key.5'))
          .center;
      expect(
        (moved - before.center - const Offset(-120, 30)).distance,
        lessThan(0.01),
      );
      // Still a keypad after the move.
      await typeDigits(tester, '7');
      await confirm(tester);
      expect(commands.calls, ['nozzle:1:7:0']);
    });

    testWidgets('grows with the screen, as the body behind it does', (
      tester,
    ) async {
      await pump(tester, _status());
      await openKeypad(tester);
      final phone = tester.getRect(byLogId('controller.heat_target_key.5'));
      final phoneBody = tester.getRect(byLogId('controller.heat_minus').first);
      await tester.tap(byLogId('controller.heat_target_cancel'));
      await settle(tester);

      await pump(tester, _status(), size: const Size(1280, 800));
      await openKeypad(tester);
      final tablet = tester.getRect(byLogId('controller.heat_target_key.5'));
      final tabletBody = tester.getRect(byLogId('controller.heat_minus').first);

      // A key is bigger on the tablet, by what a button of the screen behind
      // it is: one scale for the whole controller.
      expect(tablet.width, greaterThan(phone.width * 1.3));
      expect(
        tablet.width / phone.width,
        closeTo(tabletBody.width / phoneBody.width, 0.02),
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('stays on the screen and clear of the field on a tablet', (
      tester,
    ) async {
      await pump(tester, _status(), size: const Size(1280, 800));
      for (final index in [0, 1]) {
        await openKeypad(tester, index: index);
        final field = tester.getRect(
          byLogId('controller.heat_target').at(index),
        );
        final keys = [
          for (final d in [1, 2, 3, 4, 5, 6, 7, 8, 9, 0])
            tester.getRect(byLogId('controller.heat_target_key.$d')),
          tester.getRect(byLogId('controller.heat_target_cancel')),
          tester.getRect(byLogId('controller.heat_target_set')),
        ];
        final pad = keys.reduce((a, b) => a.expandToInclude(b));

        expect(pad.overlaps(field), isFalse, reason: 'heater $index');
        expect(pad.top, greaterThan(0));
        expect(pad.bottom, lessThan(800));
        expect(pad.left, greaterThan(0));
        expect(pad.right, lessThan(1280));

        await tester.tap(byLogId('controller.heat_target_cancel'));
        await settle(tester);
      }
    });

    testWidgets('stays clear of the button being typed in', (tester) async {
      await pump(tester, _status());
      for (final index in [0, 1]) {
        await openKeypad(tester, index: index);
        final field = tester.getRect(
          byLogId('controller.heat_target').at(index),
        );
        final keys = [
          for (final d in [1, 2, 3, 4, 5, 6, 7, 8, 9, 0])
            tester.getRect(byLogId('controller.heat_target_key.$d')),
          tester.getRect(byLogId('controller.heat_target_cancel')),
          tester.getRect(byLogId('controller.heat_target_set')),
        ];
        final pad = keys.reduce((a, b) => a.expandToInclude(b));

        expect(pad.overlaps(field), isFalse, reason: 'heater $index');
        expect(pad.top, greaterThan(0));
        expect(pad.bottom, lessThan(_phone.height));

        await tester.tap(byLogId('controller.heat_target_cancel'));
        await settle(tester);
      }
    });
  });

  group('the heater cards', () {
    for (final size in const [Size(844, 390), Size(1280, 800)]) {
      for (final (name, model, temps) in [
        ('three heaters', 'X1C', null),
        (
          'four heaters on two nozzles',
          'H2D',
          const {
            'nozzle': 250.0,
            'nozzle_target': 250.0,
            'nozzle_2': 50.0,
            'bed': 70.0,
            'bed_target': 70.0,
            'chamber': 41.0,
            'chamber_target': 45.0,
          },
        ),
      ]) {
        testWidgets('with $name keep their text at its natural size at '
            '${size.width.round()}x${size.height.round()}', (tester) async {
          await pump(
            tester,
            _status(temps: temps),
            model: model,
            size: size,
          );

          // No text in a card is scaled to fit: a FittedBox around text is what
          // made each card's text a size of its own. (The pictogram's SVG has a
          // FittedBox of its own, with no text in it.)
          expect(
            find.descendant(
              of: find.byType(ControllerHeat),
              matching: find.ancestor(
                of: find.byType(Text),
                matching: find.byType(FittedBox),
              ),
            ),
            findsNothing,
          );
          expect(tester.takeException(), isNull);
        });
      }
    }
  });

  group('four heaters and the fans', () {
    const dual = {
      'nozzle': 250.0,
      'nozzle_target': 250.0,
      'nozzle_2': 50.0,
      'bed': 70.0,
      'bed_target': 70.0,
      'chamber': 41.0,
    };

    for (final (name, refused, textScale) in [
      ('with a refused session above them', true, 1.0),
      ('under a larger system font', false, 1.3),
    ]) {
      testWidgets('fit $name', (tester) async {
        tester.platformDispatcher.textScaleFactorTestValue = textScale;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

        await pump(
          tester,
          _status(temps: dual),
          model: 'H2D',
          refused: refused,
        );

        // A fan card cannot shrink: the banner takes its height off the
        // heaters, not off the fans.
        expect(tester.takeException(), isNull);
      });
    }
  });

  testWidgets(
    'a chamber without a heater keeps its row at the buttons\' height',
    (tester) async {
      // Two nozzles on a model whose chamber cannot be heated: four cards, the
      // last one read-only, in the row of the stacked layout.
      await pump(
        tester,
        _status(
          temps: const {
            'nozzle': 250.0,
            'nozzle_target': 250.0,
            'nozzle_2': 50.0,
            'bed': 70.0,
            'bed_target': 70.0,
            'chamber': 41.0,
          },
        ),
      );

      final lock = tester.getSize(
        find
            .ancestor(
              of: find.byIcon(Icons.lock_outline),
              matching: find.byType(SizedBox),
            )
            .first,
      );
      final field = tester.getSize(byLogId('controller.heat_target').first);
      expect(lock.height, field.height, reason: 'one row, one height');

      // The steppers are that size too. An IconButton keeps a 48 dp touch area
      // around what it draws, so it is the style that says how big it is.
      final minus = tester.widget<IconButton>(
        find.descendant(
          of: byLogId('controller.heat_minus').first,
          matching: find.byType(IconButton),
        ),
      );
      expect(minus.style?.minimumSize?.resolve({}), Size.square(field.height));
    },
  );

  group('the ring of a heater card', () {
    double ring(WidgetTester tester) =>
        tester.getSize(find.byType(CircularProgressIndicator).first).width;

    for (final (name, model, temps, growth) in [
      // The reading beside the ring is 144 dp wide in the test font and about
      // 90 on screen, so the room a card has for its ring is understated here.
      ('three heaters', 'X1C', null, 1.02),
      (
        'four heaters',
        'H2D',
        const {
          'nozzle': 250.0,
          'nozzle_target': 250.0,
          'nozzle_2': 50.0,
          'bed': 70.0,
          'bed_target': 70.0,
          'chamber': 41.0,
        },
        1.15,
      ),
    ]) {
      testWidgets('with $name takes the room a bigger screen gives it', (
        tester,
      ) async {
        await pump(tester, _status(temps: temps), model: model);
        final phone = ring(tester);

        await pump(
          tester,
          _status(temps: temps),
          model: model,
          size: const Size(1280, 800),
        );
        final tablet = ring(tester);
        final card = tester.getSize(
          find.byType(CircularProgressIndicator).first,
        );

        // Bigger than at the phone's size, and no wider than its card.
        expect(tablet, greaterThan(phone * growth));
        expect(card.width, lessThanOrEqualTo(card.height + 0.01));
        expect(tester.takeException(), isNull);
      });
    }
  });

  group('the text of a heater card', () {
    const dual = {
      'nozzle': 250.0,
      'nozzle_target': 250.0,
      'nozzle_2': 50.0,
      'bed': 70.0,
      'bed_target': 70.0,
      'chamber': 41.0,
      'chamber_target': 0.0,
    };

    for (final size in const [Size(844, 390), Size(1280, 800)]) {
      testWidgets('is never cut short on four heaters at '
          '${size.width.round()}x${size.height.round()}', (tester) async {
        // Chamber off, so its button says "Off" and not a number.
        await pump(
          tester,
          _status(temps: dual, heater: true),
          model: 'H2D',
          size: size,
        );

        final texts = find.descendant(
          of: find.byWidgetPredicate(
            (w) => w.runtimeType.toString() == '_HeaterCard',
          ),
          matching: find.byType(Text),
        );
        expect(texts.evaluate(), isNotEmpty);
        for (final e in texts.evaluate()) {
          final paragraph = e.renderObject! as RenderParagraph;
          final text = paragraph.text.toPlainText();
          final style = paragraph.text.style;
          if (style?.fontFamily != DashTokens.fontMono) {
            // The test font is as wide as it is tall, about twice Manrope's
            // advance, so UI text is measured by what it is given against
            // 0.62 em a letter, which the widest weight stays under. The
            // numbers are mono and narrower than the test font too, so they
            // are held to the real thing.
            expect(
              paragraph.constraints.maxWidth,
              greaterThanOrEqualTo(
                text.length * (style?.fontSize ?? 14) * 0.62,
              ),
              reason: text,
            );
          } else {
            expect(paragraph.didExceedMaxLines, isFalse, reason: text);
          }
        }
      });
    }
  });

  testWidgets('a keypad left open under a field that goes away still works', (
    tester,
  ) async {
    useLogicalWindow(tester, _phone);
    SharedPreferences.setMockInitialValues({});
    final sp = await SharedPreferences.getInstance();
    final commands = RecordingCommands();
    final visible = ValueNotifier(true);
    await pumpPhone(
      tester,
      Scaffold(
        body: ValueListenableBuilder<bool>(
          valueListenable: visible,
          builder: (_, shown, _) => shown
              ? const ScaleToFit(child: ControllerHeat(printerId: 1))
              : const SizedBox(),
        ),
      ),
      overrides: [
        sharedPreferencesProvider.overrideWithValue(sp),
        noServerProfileOverride,
        printerCommandsRepositoryProvider.overrideWithValue(commands),
        fixedDashboardOverride(
          DashboardState(
            printers: [
              PrinterWithStatus(
                printer: const Printer(id: 1, name: 'P', model: 'X1C'),
                status: _status(),
              ),
            ],
          ),
        ),
        inertStatusesOverride,
      ],
    );
    await tester.pump();
    await tester.tap(byLogId('controller.heat_target').first);
    await settle(tester);

    // The roster loses the printer under the open keypad.
    visible.value = false;
    await tester.pump();
    expect(byLogId('controller.heat_target'), findsNothing);
    await tester.tap(byLogId('controller.heat_target_key.5'));
    await tester.pump();
    await tester.tap(byLogId('controller.heat_target_set'));
    await settle(tester);

    // Nothing to set it on, and no use of what was disposed.
    expect(tester.takeException(), isNull);
    expect(commands.calls, isEmpty);
  });

  group('the ring of a heater', () {
    const dual = {
      'nozzle': 250.0,
      'nozzle_target': 250.0,
      'nozzle_2': 50.0,
      'bed': 70.0,
      'bed_target': 70.0,
      'chamber': 41.0,
    };

    testWidgets('holds the reading of every heater on three', (tester) async {
      await pump(tester, _status());

      expect(find.text('218°'), findsOneWidget);
      expect(find.text('220'), findsOneWidget, reason: 'the button');
    });

    testWidgets('holds the reading of every heater on four', (tester) async {
      await pump(tester, _status(temps: dual), model: 'H2D');

      // The nozzle's 250° and the second one's 50°, each in its own ring.
      expect(find.text('250°'), findsOneWidget);
      expect(find.text('50°'), findsOneWidget);
      expect(find.text('250'), findsOneWidget, reason: 'the button');
    });

    testWidgets('sizes the reading by the ring, whichever card it is in', (
      tester,
    ) async {
      await pump(
        tester,
        _status(temps: dual),
        model: 'H2D',
        size: const Size(1280, 800),
      );

      for (final ring in find.byType(CircularProgressIndicator).evaluate()) {
        final side = tester.getSize(find.byWidget(ring.widget)).width;
        final element = find
            .descendant(
              of: find
                  .ancestor(
                    of: find.byWidget(ring.widget),
                    matching: find.byType(Stack),
                  )
                  .first,
              matching: find.byType(Text),
            )
            .evaluate()
            .single;
        final reading = element.widget as Text;
        expect(
          reading.style!.fontSize! / side,
          closeTo(0.28, 0.001),
          reason: reading.data,
        );
        // Not scaled again by the system font, which the ring already counts.
        expect(MediaQuery.textScalerOf(element), TextScaler.noScaling);
      }
    });
  });

  group('the chamber', () {
    testWidgets('of a printer without a heater can only be read', (
      tester,
    ) async {
      await pump(tester, _status());

      expect(find.text(pl.controllerNoChamberHeater), findsOneWidget);
      // Nozzle and bed have steppers; the chamber does not.
      expect(byLogId('controller.heat_plus'), findsNWidgets(2));
    });

    // As the web: `supports_chamber_heater === true`, whatever the model.
    for (final (model, heater) in [
      ('X1E', true),
      ('H2D', false),
      ('H2D', null),
    ]) {
      testWidgets('takes a target on a $model the server says $heater of', (
        tester,
      ) async {
        await pump(tester, _status(heater: heater), model: model);

        expect(
          byLogId('controller.heat_plus'),
          findsNWidgets(heater == true ? 3 : 2),
        );
        expect(
          find.text(pl.controllerNoChamberHeater),
          heater == true ? findsNothing : findsOneWidget,
        );
      });
    }

    testWidgets('of a printer with a heater has a stepper of its own', (
      tester,
    ) async {
      await pump(tester, _status(heater: true), model: 'H2D');

      expect(find.text(pl.controllerNoChamberHeater), findsNothing);
      expect(byLogId('controller.heat_plus'), findsNWidgets(3));

      await tapStep(tester, 'controller.heat_plus', index: 2);

      expect(commands.calls, ['chamber:1:5']);
    });

    testWidgets('shows its airduct and flips it', (tester) async {
      await pump(tester, _status(airduct: 0), model: 'H2D');

      expect(find.text(pl.ctrlAirductCooling), findsOneWidget);

      await tester.tap(byLogId('controller.airduct'));
      await tester.pump();

      expect(commands.calls, ['airduct:1:true']);
    });

    group('under a print', () {
      Future<void> openAsk(WidgetTester tester) async {
        await pump(tester, _status(airduct: 0, state: 'RUNNING'), model: 'H2D');
        await tester.tap(byLogId('controller.airduct'));
        await settle(tester);
      }

      testWidgets('asks first, and sends nothing until it is confirmed', (
        tester,
      ) async {
        await openAsk(tester);

        expect(find.text(pl.ctrlAirductPrintTitle), findsOneWidget);
        expect(find.text(pl.ctrlAirductPrintBody), findsOneWidget);
        expect(commands.calls, isEmpty);
      });

      testWidgets('switches once it is confirmed', (tester) async {
        await openAsk(tester);

        await tester.tap(byLogId('controller.airduct_print.confirm'));
        await settle(tester);

        expect(commands.calls, ['airduct:1:true']);
      });

      testWidgets('leaves the flap alone when it is declined', (tester) async {
        await openAsk(tester);

        await tester.tap(byLogId('controller.airduct_print.cancel'));
        await settle(tester);

        expect(commands.calls, isEmpty);
        expect(find.text(pl.ctrlAirductPrintTitle), findsNothing);
      });
    });

    testWidgets('when idle switches without asking', (tester) async {
      await pump(tester, _status(airduct: 0), model: 'H2D');

      await tester.tap(byLogId('controller.airduct'));
      await settle(tester);

      expect(find.text(pl.ctrlAirductPrintTitle), findsNothing);
      expect(commands.calls, ['airduct:1:true']);
    });

    testWidgets('has no airduct on a printer without one', (tester) async {
      await pump(tester, _status(airduct: 0));

      expect(byLogId('controller.airduct'), findsNothing);
    });
  });

  group('two nozzles', () {
    const temps = {
      'nozzle': 38.0,
      'nozzle_2': 218.0,
      'nozzle_2_target': 220.0,
      'bed': 60.0,
      'bed_target': 60.0,
    };

    testWidgets('mark the active one and offer the other', (tester) async {
      await pump(tester, _status(temps: temps, extruder: 0), model: 'H2D');

      expect(find.text(pl.ctrlNozzleActive), findsOneWidget);
      expect(byLogId('controller.activate_nozzle'), findsOneWidget);
      expect(find.text(pl.tempNozzleNumbered('1')), findsOneWidget);
      expect(find.text(pl.tempNozzleNumbered('2')), findsOneWidget);
    });

    testWidgets('activating the left head selects extruder 1', (tester) async {
      await pump(tester, _status(temps: temps, extruder: 0), model: 'H2D');

      await tester.tap(byLogId('controller.activate_nozzle'));
      await tester.pump();

      expect(commands.calls, ['extruder:1:1']);
    });

    testWidgets('is locked while printing', (tester) async {
      await pump(
        tester,
        _status(temps: temps, extruder: 0, state: 'RUNNING'),
        model: 'H2D',
      );

      await tester.tap(byLogId('controller.activate_nozzle'));
      await tester.pump();

      expect(commands.calls, isEmpty);
      expect(find.byIcon(Icons.lock_outline), findsOneWidget);
    });

    testWidgets('a target goes to the head it belongs to', (tester) async {
      await pump(tester, _status(temps: temps, extruder: 0), model: 'H2D');

      // The first card is the plain key, which is the left head: index 1.
      await tapStep(tester, 'controller.heat_plus', index: 0);
      // The second is `nozzle_2`, the right head: index 0.
      await tapStep(tester, 'controller.heat_plus', index: 1);

      expect(commands.calls, ['nozzle:1:5:1', 'nozzle:1:225:0']);
    });

    testWidgets('one nozzle has no switch at all', (tester) async {
      await pump(tester, _status());

      expect(byLogId('controller.activate_nozzle'), findsNothing);
      expect(find.text(pl.ctrlNozzleActive), findsNothing);
    });
  });

  group('the fans', () {
    testWidgets('are listed with what they run at', (tester) async {
      await pump(tester, _status());

      expect(byLogId('controller.fan.part'), findsOneWidget);
      expect(byLogId('controller.fan.aux'), findsOneWidget);
      expect(byLogId('controller.fan.chamber'), findsOneWidget);
      expect(find.text('70%'), findsOneWidget);
    });

    testWidgets('a tap on the slider sets that fan', (tester) async {
      await pump(tester, _status());

      await tester.tap(byLogId('controller.fan.part'));
      await tester.pump();

      expect(commands.calls, ['fan:1:part:50']);
    });

    testWidgets('a refusal that lands under a held thumb lets the card go', (
      tester,
    ) async {
      await pump(tester, _status());
      commands.error = const AuthException(AppErrorCode.forbidden);
      final box = tester.getRect(byLogId('controller.fan.part'));

      final gesture = await tester.startGesture(box.center);
      await gesture.moveBy(Offset(box.width * 0.2, 0));
      await tester.pump();
      expect(find.text('70%'), findsNothing, reason: 'the finger is elsewhere');

      // Another command is refused while the finger is still down.
      await tapStep(tester, 'controller.heat_plus');
      await settle(tester);
      await gesture.up();
      await tester.pumpAndSettle();

      // The card shows what the printer says again, not where it was held.
      expect(find.text('70%'), findsOneWidget);
    });

    testWidgets('a drag sets that fan where it is dropped and stays there', (
      tester,
    ) async {
      await pump(tester, _status());
      final slider = byLogId('controller.fan.part');
      double thumb() => tester
          .widget<Slider>(
            find.descendant(of: slider, matching: find.byType(Slider)).first,
          )
          .value;

      // A finger, with frames between its moves as on a device: `drag` would
      // lift it before the slider had drawn a single one.
      final box = tester.getRect(slider);
      final gesture = await tester.startGesture(box.center);
      await gesture.moveBy(Offset(box.width * 0.25, 0));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 16));
      await gesture.up();
      await tester.pump();

      final sent = commands.calls.where((c) => c.startsWith('fan:1:part:'));
      expect(sent, hasLength(1), reason: 'one command, on release');
      final value = int.parse(sent.single.split(':').last);
      expect(value, greaterThan(50));
      expect(value % 5, 0, reason: 'the slider moves in steps of five');
      // Dropped, and the thumb has no trip back to the old value (70) to make:
      // from the first frame it is within a step of what was sent, and it ends
      // on it, within the hold of the optimistic value.
      for (final ms in [0, 60, 60]) {
        await tester.pump(Duration(milliseconds: ms));
        expect(thumb(), closeTo(value.toDouble(), 5.001), reason: 'at +$ms');
      }
      await tester.pump(const Duration(milliseconds: 500));
      expect(thumb(), closeTo(value.toDouble(), 0.001));
    });
  });

  group('a session the server refuses', () {
    testWidgets('is told so, and every control is dead', (tester) async {
      await pump(tester, _status());
      commands.error = const AuthException(AppErrorCode.forbidden);

      await tapStep(tester, 'controller.heat_plus');
      await settle(tester);
      commands.calls.clear();

      expect(find.text(pl.ctrlForbidden), findsOneWidget);
      // The refusal is a snack bar over the controls; let it go so the taps
      // below reach them.
      await tester.pump(const Duration(seconds: 10));
      await tester.pumpAndSettle();
      await tester.tap(byLogId('controller.heat_plus').first);
      await tester.tap(byLogId('controller.fan.part'));
      await tester.pump();

      expect(commands.calls, isEmpty);
    });
  });

  group('the layout', () {
    for (final size in const [
      Size(844, 390),
      Size(1229, 540),
      Size(740, 320),
      Size(1280, 800),
    ]) {
      testWidgets('fills ${size.width.round()}x${size.height.round()} without '
          'scrolling', (tester) async {
        await pump(tester, _status(), model: 'H2D', size: size);

        expect(
          find.descendant(
            of: find.byType(ControllerHeat),
            matching: find.byType(Scrollable),
          ),
          findsNothing,
        );
        expect(tester.takeException(), isNull);
        final bottom = tester.getRect(find.byType(ControllerHeat)).bottom;
        expect(
          tester.getRect(byLogId('controller.fan.part')).bottom,
          lessThanOrEqualTo(bottom),
        );
      });
    }
  });
}
