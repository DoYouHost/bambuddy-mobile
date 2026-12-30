import 'package:flutter/semantics.dart';
import 'package:bambuddy_mobile/core/models/printer_status.dart';
import 'package:bambuddy_mobile/core/theme/dash_theme.dart';
import 'package:bambuddy_mobile/features/controller/controller_heat.dart';
import 'package:bambuddy_mobile/features/controller/controller_overview.dart';
import 'package:bambuddy_mobile/features/dashboard/providers.dart';
import 'package:bambuddy_mobile/providers.dart';
import 'package:bambuddy_mobile/features/dashboard/temp_glyph.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers.dart';
import 'controller_harness.dart';

/// What the controller's figures do when the server sends a new reading: the
/// ring glides, the changed digits roll, the pictogram changes colour over a
/// tint, and none of it where the system turned animations off.
class _Live extends FixedDashboard {
  _Live(super.fixed);

  void setStatus(PrinterStatus status) =>
      state = singlePrinterDashboard(status: status, model: 'X1C');
}

PrinterStatus _status({
  double nozzle = 218,
  double target = 220,
  int progress = 34,
  int fan = 70,
  int? aux,
  int? aux2,
  double? nozzle2,
}) => PrinterStatus(
  id: 1,
  connected: true,
  state: 'RUNNING',
  progress: progress.toDouble(),
  remainingTime: 84,
  layerNum: 10,
  totalLayers: 100,
  currentPrint: 'Benchy.3mf',
  coolingFanSpeed: fan,
  bigFan1Speed: aux,
  leftAuxFanSpeed: aux2,
  temperatures: {
    'nozzle': nozzle,
    'nozzle_target': target,
    'nozzle_2': ?nozzle2,
    if (nozzle2 != null) 'nozzle_2_target': 220,
    'bed': 60,
    'bed_target': 60,
    'chamber': 34,
  },
);

const _phone = Size(844, 390);

void main() {
  late _Live live;
  late RecordingCommands commands;

  Future<void> pump(
    WidgetTester tester,
    Widget screen,
    PrinterStatus status, {
    bool reduceMotion = false,
    double textScale = 1,
  }) async {
    if (reduceMotion) {
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
    }
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    commands = RecordingCommands();
    live = _Live(singlePrinterDashboard(status: status, model: 'X1C'));
    await pumpControllerPanel(
      tester,
      screen,
      status: status,
      size: _phone,
      overrides: [
        printerCommandsRepositoryProvider.overrideWithValue(commands),
        dashboardProvider.overrideWith(() => live),
        ...inertDashboardPollOverrides,
      ],
    );
  }

  Widget heat() => scaledControllerBody(const ControllerHeat(printerId: 1));
  Widget overview() => const Scaffold(body: ControllerOverview(printerId: 1));

  /// The nozzle's ring, the first one on the Heat tab.
  double ringValue(WidgetTester tester) => tester
      .widget<CircularProgressIndicator>(
        find.byType(CircularProgressIndicator).first,
      )
      .value!;

  Color glyphInk(WidgetTester tester) =>
      tester.widget<TempGlyph>(find.byType(TempGlyph).first).color;

  group('the Heat ring', () {
    testWidgets('glides to a new reading and settles on it', (tester) async {
      await pump(tester, heat(), _status(nozzle: 100));
      final before = ringValue(tester);

      live.setStatus(_status(nozzle: 200));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 120));

      final mid = ringValue(tester);
      expect(mid, greaterThan(before), reason: 'moving');
      await tester.pumpAndSettle();
      final after = ringValue(tester);
      expect(after, greaterThan(mid), reason: 'not there yet at 120 ms');
      expect(after, closeTo(200 / 300, 0.001));
    });

    testWidgets('rolls only the digits that changed', (tester) async {
      await pump(tester, heat(), _status(nozzle: 218));
      expect(rolling(tester), isFalse, reason: 'still on the first frame');

      live.setStatus(_status(nozzle: 219));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      // 218° to 219°: the last digit moves, the rest stands still.
      expect(rollingChars(tester), {'219°': '9'});

      await tester.pumpAndSettle();
      expect(rolling(tester), isFalse);
      expect(find.text('219°'), findsOneWidget);
    });

    testWidgets('changes the pictogram colour over a tint, not in a frame', (
      tester,
    ) async {
      // At its target the nozzle is orange; with no target it is blue.
      await pump(tester, heat(), _status());
      final atTarget = glyphInk(tester);

      live.setStatus(_status(target: 0));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 60));
      final mid = glyphInk(tester);
      await tester.pumpAndSettle();
      final off = glyphInk(tester);

      expect(off, isNot(atTarget));
      expect(mid, isNot(atTarget), reason: 'already on its way');
      expect(mid, isNot(off), reason: 'not there yet');
    });

    testWidgets('does none of it where animations are off', (tester) async {
      await pump(tester, heat(), _status(nozzle: 100), reduceMotion: true);
      final atTarget = glyphInk(tester);

      live.setStatus(_status(nozzle: 200, target: 0));
      await tester.pump();
      await tester.pump();

      expect(ringValue(tester), closeTo(200 / 300, 0.001));
      expect(rolling(tester), isFalse);
      expect(glyphInk(tester), isNot(atTarget));
      expect(find.text('200°'), findsOneWidget);
    });

    for (final scale in testTextScales) {
      testWidgets('is not scaled again by $scale x text', (tester) async {
        await pump(tester, heat(), _status(), textScale: scale);

        // The ring already counts the system font, so the figure inside it
        // reads the scaler as 1.
        final scaler = MediaQuery.textScalerOf(
          tester.element(find.text('218°').first),
        );
        expect(scaler.scale(10), 10);
      });
    }
  });

  group('the Overview', () {
    testWidgets('rolls the percentage of the print', (tester) async {
      await pump(tester, overview(), _status(progress: 34));
      expect(find.text('34%'), findsOneWidget);

      live.setStatus(_status(progress: 35));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(rolling(tester), isTrue);

      await tester.pumpAndSettle();
      expect(find.text('35%'), findsOneWidget);
    });

    testWidgets('is never scaled past 1 by the system font', (tester) async {
      await pump(tester, overview(), _status(), textScale: testTextScales.last);

      final scaler = MediaQuery.textScalerOf(tester.element(find.text('34%')));
      expect(scaler.scale(10), 10);
    });

    testWidgets('rolls a temperature reading and its target', (tester) async {
      await pump(tester, overview(), _status(nozzle: 218, target: 220));
      expect(find.textContaining('218°'), findsWidgets);

      live.setStatus(_status(nozzle: 219, target: 230));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      // Each figure rolls its own changed digit: 218 to 219, 220 to 230.
      expect(rollingChars(tester), {'219°': '9', ' / 230°': '3'});

      await tester.pumpAndSettle();
      expect(find.text('219°'), findsWidgets);
      expect(find.text(' / 230°'), findsWidgets);
    });

    testWidgets('shows the new reading at once where animations are off', (
      tester,
    ) async {
      await pump(tester, overview(), _status(progress: 34), reduceMotion: true);

      live.setStatus(_status(progress: 35));
      await tester.pump();

      expect(find.text('35%'), findsOneWidget);
      expect(rolling(tester), isFalse);
    });
  });

  group('a fan on the Heat tab', () {
    testWidgets('rolls only the digit that changed', (tester) async {
      await pump(tester, heat(), _status(fan: 70));
      expect(find.text('70%'), findsOneWidget);

      live.setStatus(_status(fan: 75));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(rollingChars(tester), {'75%': '5'});

      await tester.pumpAndSettle();
      expect(find.text('75%'), findsOneWidget);
      expect(rolling(tester), isFalse);
    });

    testWidgets('moves its ink between off and blue over a tint', (
      tester,
    ) async {
      await pump(tester, heat(), _status(fan: 0));
      // The fan's figure: "off" or a percentage; the heaters' end in a degree.
      Color? ink() => tester
          .widget<DashRollingText>(
            find
                .byWidgetPredicate(
                  (w) =>
                      w is DashRollingText &&
                      (w.data == pl.ctrlOff || w.data.endsWith('%')),
                )
                .first,
          )
          .style
          ?.color;
      final off = ink();

      live.setStatus(_status(fan: 50));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 60));
      final mid = ink();
      await tester.pumpAndSettle();
      final on = ink();

      expect(on, isNot(off));
      expect(mid, isNot(off), reason: 'already on its way');
      expect(mid, isNot(on), reason: 'not there yet');
    });

    testWidgets('moves its slider to what the printer says, not in a frame', (
      tester,
    ) async {
      await pump(tester, heat(), _status(fan: 20));
      double thumb() => tester.widget<Slider>(find.byType(Slider).first).value;
      expect(thumb(), 20);

      live.setStatus(_status(fan: 80));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 120));
      expect(thumb(), inExclusiveRange(20, 80));

      await tester.pumpAndSettle();
      expect(thumb(), 80);
    });

    testWidgets('puts its slider there at once where animations are off', (
      tester,
    ) async {
      await pump(tester, heat(), _status(fan: 20), reduceMotion: true);

      live.setStatus(_status(fan: 80));
      await tester.pump();
      await tester.pump();

      expect(tester.widget<Slider>(find.byType(Slider).first).value, 80);
    });

    testWidgets('changes at once where animations are off', (tester) async {
      await pump(tester, heat(), _status(fan: 70), reduceMotion: true);

      live.setStatus(_status(fan: 75));
      await tester.pump();

      expect(find.text('75%'), findsOneWidget);
      expect(rolling(tester), isFalse);
    });
  });

  group('the cards of the Heat tab when the printer reports another set', () {
    // A slider's own card, as the Slider that sits in it.
    double thumbOf(WidgetTester tester, String fan) => tester
        .widget<Slider>(
          find.descendant(
            of: byLogId('controller.fan.$fan'),
            matching: find.byType(Slider),
          ),
        )
        .value;

    testWidgets('a fan that turns up does not take the drag of the one it '
        'pushes along', (tester) async {
      await pump(tester, heat(), _status(fan: 70, aux: 30));
      final box = tester.getRect(byLogId('controller.fan.aux'));

      // A finger holds the aux fan's thumb a good way up.
      final gesture = await tester.startGesture(box.center);
      await gesture.moveBy(Offset(box.width * 0.3, 0));
      await tester.pump();
      final held = thumbOf(tester, 'aux');
      expect(held, greaterThan(50));

      // A frame with a left aux fan in it: the list was [part, aux] and is now
      // [part, aux2, aux].
      live.setStatus(_status(fan: 70, aux: 30, aux2: 50));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));

      expect(thumbOf(tester, 'aux2'), 50, reason: 'its own, not the finger\'s');
      expect(thumbOf(tester, 'aux'), held, reason: 'still under the finger');
      await gesture.up();
      await tester.pumpAndSettle();
    });

    testWidgets('a fan that turns up starts on its own value, not on the '
        'one it pushes along', (tester) async {
      await pump(tester, heat(), _status(fan: 70, aux: 30));

      live.setStatus(_status(fan: 70, aux: 30, aux2: 90));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      expect(thumbOf(tester, 'aux2'), 90, reason: 'no glide from 30');
      expect(thumbOf(tester, 'aux'), 30);
    });

    testWidgets('a heater that turns up moves no ring of the others', (
      tester,
    ) async {
      await pump(tester, heat(), _status(nozzle: 218));
      List<double> rings() => [
        for (final r in tester.widgetList<CircularProgressIndicator>(
          find.byType(CircularProgressIndicator),
        ))
          r.value!,
      ];
      final before = rings();

      live.setStatus(_status(nozzle: 218, nozzle2: 60));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      final early = rings();
      await tester.pumpAndSettle();
      final late = rings();

      expect(late, hasLength(before.length + 1));
      for (var i = 0; i < early.length; i++) {
        expect(early[i], closeTo(late[i], 0.001), reason: 'ring $i');
      }
    });
  });

  group('a fan held without moving', () {
    testWidgets('shows what the finger holds when the printer says another', (
      tester,
    ) async {
      // A thumb at rest on its division: a finger landing exactly on it makes
      // the slider report a start and nothing more, no division is crossed.
      await pump(tester, heat(), _status(fan: 70));
      final slider = find.byType(Slider).first;
      final box = tester.getRect(slider);
      final gesture = await tester.startGesture(
        Offset(box.left + 24 + (box.width - 48) * 0.7, box.center.dy),
      );
      await tester.pump();
      expect(find.text('70%'), findsOneWidget);

      live.setStatus(_status(fan: 30));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));

      expect(tester.widget<Slider>(slider).value, 70, reason: 'the finger');
      expect(find.text('70%'), findsOneWidget, reason: 'and the card says so');
      expect(find.text('30%'), findsNothing);
      await gesture.up();
      await tester.pumpAndSettle();
    });
  });

  group('a fan stepped or caught', () {
    testWidgets('is sent where a reader or a key steps it', (tester) async {
      final handle = tester.ensureSemantics();
      await pump(tester, heat(), _status(fan: 70));

      final node = find.semantics.byAction(SemanticsAction.increase).first;
      tester.semantics.increase(node);
      await tester.pump();
      await tester.pumpAndSettle();

      expect(commands.calls, ['fan:1:part:75']);
      handle.dispose();
    });

    testWidgets('caught on its way and let go is sent on its division', (
      tester,
    ) async {
      await pump(tester, heat(), _status(fan: 20));
      live.setStatus(_status(fan: 80));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 120));
      final slider = find.byType(Slider).first;
      final mid = tester.widget<Slider>(slider).value;
      final box = tester.getRect(slider);
      final gesture = await tester.startGesture(
        Offset(box.left + 24 + (box.width - 48) * mid / 100, box.center.dy),
      );
      await tester.pump();
      await gesture.up();
      await tester.pumpAndSettle();

      expect(commands.calls, hasLength(1));
      final sent = int.parse(commands.calls.single.split(':').last);
      expect(sent % 5, 0, reason: 'sent ${commands.calls.single}');
    });
  });
}
