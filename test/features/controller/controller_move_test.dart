import 'dart:async';
import 'dart:convert';

import 'package:bambuddy_mobile/core/api/api_exceptions.dart';
import 'package:bambuddy_mobile/core/models/printer_status.dart';
import 'package:bambuddy_mobile/core/printers/bed_jog.dart';
import 'package:bambuddy_mobile/core/theme/dash_theme.dart';
import 'package:bambuddy_mobile/features/camera/camera_pane.dart';
import 'package:bambuddy_mobile/features/camera/camera_view.dart';
import 'package:bambuddy_mobile/features/controller/controller_move.dart';
import 'package:bambuddy_mobile/features/dashboard/controls_providers.dart';
import 'package:bambuddy_mobile/providers.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers.dart';
import 'controller_harness.dart';

const _phone = Size(844, 390);

PrinterStatus _status({
  String state = 'IDLE',
  bool connected = true,
  int? extruder,
  bool twoNozzles = false,
}) => PrinterStatus(
  id: 1,
  connected: connected,
  state: state,
  activeExtruder: extruder,
  temperatures: {'nozzle': 25, if (twoNozzles) 'nozzle_2': 25, 'bed': 24},
);

void main() {
  late RecordingCommands commands;

  Future<void> pump(
    WidgetTester tester,
    PrinterStatus status, {
    String? model = 'X1C',
    BedJogConvention? convention,
    Size size = _phone,
    bool camera = false,
  }) async {
    commands = RecordingCommands();
    await pumpControllerPanel(
      tester,
      scaledControllerBody(const ControllerMove(printerId: 1)),
      status: status,
      model: model,
      size: size,
      // The camera card changes the layout of the whole tab, so the tests of
      // that layout run without it and the camera has a group of its own.
      prefs: {
        'controller_prefs': jsonEncode({'live_camera': camera}),
      },
      overrides: [
        printerCommandsRepositoryProvider.overrideWithValue(commands),
        if (convention != null)
          bedJogConventionProvider.overrideWith((ref) async => convention),
      ],
    );
  }

  Future<void> tap(WidgetTester tester, String id, {int index = 0}) async {
    await tester.tap(byLogId(id).at(index));
    await tester.pump();
  }

  group('the buttons\' colour', () {
    /// The wash an enabled button is filled with, resolved from its style.
    Color? wash(WidgetTester tester, String id) => tester
        .widget<FilledButton>(
          find.descendant(
            of: byLogId(id),
            matching: find.byWidgetPredicate((w) => w is FilledButton),
          ),
        )
        .style!
        .backgroundColor!
        .resolve({});

    testWidgets('come from the theme accent, not a colour of their own', (
      tester,
    ) async {
      await pump(tester, _status());
      final t = DashTokens.of(tester.element(find.byType(ControllerMove)));
      final accent = t.accent.withValues(alpha: DashAlpha.wash);

      for (final id in [
        'controller.jog_y_plus',
        'controller.jog_z_up',
        'controller.home',
        'controller.jog_extrude',
        'controller.jog_retract',
      ]) {
        expect(wash(tester, id), accent, reason: id);
      }
    });
  });

  group('the X/Y pad', () {
    testWidgets('sends a relative jog of the step in the arrow\'s direction', (
      tester,
    ) async {
      await pump(tester, _status());

      await tap(tester, 'controller.jog_y_plus');
      await tap(tester, 'controller.jog_x_minus');

      expect(commands.calls, ['xyJog:1:0.0:10.0', 'xyJog:1:-10.0:0.0']);
    });

    testWidgets('each arrow names its axis and sign for a screen reader', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await pump(tester, _status());

      // Plus and minus, not left and right: which way the toolhead goes is the
      // printer's business.
      for (final label in [
        pl.ctrlMoveAxisPlus('Y'),
        pl.ctrlMoveAxisMinus('Y'),
        pl.ctrlMoveAxisPlus('X'),
        pl.ctrlMoveAxisMinus('X'),
      ]) {
        expect(find.bySemanticsLabel(label), findsOneWidget, reason: label);
      }
      handle.dispose();
    });

    testWidgets('follows the step that was chosen', (tester) async {
      await pump(tester, _status());

      await tap(tester, 'controller.step_preset', index: 0);
      await tap(tester, 'controller.jog_x_plus');

      expect(commands.calls, ['xyJog:1:1.0:0.0']);
    });

    testWidgets('waits for the jog in flight before taking another', (
      tester,
    ) async {
      await pump(tester, _status());
      commands.gate = Completer<void>();

      await tap(tester, 'controller.jog_y_plus');
      // The rest of the pad looks as dead as it is.
      expect(
        tester
            .widget<FilledButton>(
              find.descendant(
                of: byLogId('controller.jog_x_plus'),
                matching: find.byType(FilledButton),
              ),
            )
            .onPressed,
        isNull,
      );
      await tap(tester, 'controller.jog_x_plus');
      commands.gate!.complete();
      await tester.pump();

      expect(commands.calls, ['xyJog:1:0.0:10.0']);
    });
  });

  group('Z', () {
    testWidgets('sends what bedJogDistance says for this model', (
      tester,
    ) async {
      await pump(tester, _status());

      await tap(tester, 'controller.jog_z_up');
      await tap(tester, 'controller.jog_z_down');

      final up = bedJogDistance(
        up: true,
        step: 10,
        model: 'X1C',
        convention: BedJogConvention.direct,
      );
      final down = bedJogDistance(
        up: false,
        step: 10,
        model: 'X1C',
        convention: BedJogConvention.direct,
      );
      expect(commands.calls, ['bedJog:1:$up:false', 'bedJog:1:$down:false']);
      expect(up, -down!, reason: 'the two arrows are opposite');
    });

    testWidgets('on an A1 the server\'s convention may flip the sign', (
      tester,
    ) async {
      await pump(
        tester,
        _status(),
        model: 'A1',
        convention: BedJogConvention.flippedOnA1,
      );
      await tester.pump();

      await tap(tester, 'controller.jog_z_up');

      final flipped = bedJogDistance(
        up: true,
        step: 10,
        model: 'A1',
        convention: BedJogConvention.flippedOnA1,
      );
      expect(commands.calls, ['bedJog:1:$flipped:false']);
    });

    testWidgets('a direction that cannot be known is a note, not a guess', (
      tester,
    ) async {
      await pump(
        tester,
        _status(),
        model: 'A1',
        convention: BedJogConvention.unknown,
      );
      await tester.pump();

      expect(find.text(pl.ctrlMoveZUnknownDirection), findsOneWidget);
      expect(byLogId('controller.jog_z_up'), findsNothing);
    });

    testWidgets('a printer without a model gets the note about it', (
      tester,
    ) async {
      await pump(tester, _status(), model: null);

      expect(find.text(pl.ctrlMoveZNoModel), findsOneWidget);
      expect(byLogId('controller.jog_z_up'), findsNothing);
    });
  });

  group('extrude and retract', () {
    testWidgets('move the filament by the length, forward or back', (
      tester,
    ) async {
      await pump(tester, _status());

      await tap(tester, 'controller.jog_extrude');
      await tap(tester, 'controller.jog_retract');

      expect(commands.calls, ['extruderJog:1:10.0', 'extruderJog:1:-10.0']);
    });

    testWidgets('follow the length that was chosen', (tester) async {
      await pump(tester, _status());

      await tap(tester, 'controller.length_preset', index: 2);
      await tap(tester, 'controller.jog_extrude');

      expect(commands.calls, ['extruderJog:1:25.0']);
    });

    testWidgets('on one nozzle there is nothing to choose between', (
      tester,
    ) async {
      await pump(tester, _status());

      expect(byLogId('controller.jog_nozzle'), findsNothing);
    });
  });

  group('two nozzles', () {
    testWidgets('choose which one extrudes, and select it on the printer', (
      tester,
    ) async {
      await pump(tester, _status(twoNozzles: true, extruder: 0), model: 'H2D');

      expect(byLogId('controller.jog_nozzle'), findsNWidgets(2));

      // Nozzle 1 is the left head, hardware index 1.
      await tap(tester, 'controller.jog_nozzle', index: 0);

      expect(commands.calls, ['extruder:1:1']);
    });

    testWidgets('leave the active one alone', (tester) async {
      await pump(tester, _status(twoNozzles: true, extruder: 0), model: 'H2D');

      // Nozzle 2 is the right head, index 0, which is already active.
      await tap(tester, 'controller.jog_nozzle', index: 1);

      expect(commands.calls, isEmpty);
    });
  });

  group('home', () {
    testWidgets('runs the full home and says it started', (tester) async {
      await pump(tester, _status());

      await tap(tester, 'controller.home');
      await tester.pump();

      expect(commands.calls, ['homeAxes:1']);
      expect(find.text(pl.ctrlMoveHomeStarted), findsOneWidget);
    });
  });

  group('when it is not allowed', () {
    testWidgets('a running print locks every control and says why', (
      tester,
    ) async {
      await pump(tester, _status(state: 'RUNNING'));

      expect(find.text(pl.controllerMoveLocked), findsOneWidget);
      for (final id in [
        'controller.jog_y_plus',
        'controller.jog_z_up',
        'controller.jog_extrude',
        'controller.home',
      ]) {
        await tap(tester, id);
      }
      await tap(tester, 'controller.step_preset', index: 0);

      expect(commands.calls, isEmpty);
    });

    testWidgets('a printer that does not answer cannot be moved', (
      tester,
    ) async {
      await pump(tester, _status(connected: false));

      await tap(tester, 'controller.jog_x_plus');

      expect(commands.calls, isEmpty);
    });

    testWidgets('a jog that fails with an unexpected error does not lock the '
        'pad, and the error is still reported', (tester) async {
      await pump(tester, _status());
      commands.error = StateError('unreadable answer');

      final errors = await tapCapturingErrors(
        tester,
        byLogId('controller.jog_x_plus').first,
        animated: true,
      );
      commands
        ..calls.clear()
        ..error = null;
      await tap(tester, 'controller.jog_x_plus');

      expect(errors.single, isA<StateError>());
      expect(commands.calls, isNotEmpty, reason: 'the next jog goes out');
    });

    testWidgets('a session the server refuses is told so and locked out', (
      tester,
    ) async {
      await pump(tester, _status());
      commands.error = const AuthException(AppErrorCode.forbidden);

      await tap(tester, 'controller.jog_x_plus');
      await settle(tester);
      commands.calls.clear();

      expect(find.text(pl.ctrlForbidden), findsOneWidget);
      await tap(tester, 'controller.jog_x_plus');

      expect(commands.calls, isEmpty);
    });
  });

  group('the size of the controls', () {
    const jogs = [
      'controller.jog_x_plus',
      'controller.jog_y_minus',
      'controller.jog_z_up',
      'controller.jog_z_down',
      'controller.jog_extrude',
      'controller.jog_retract',
      'controller.home',
    ];

    testWidgets('every jog is a real touch target at the design size', (
      tester,
    ) async {
      await pump(tester, _status());

      for (final id in jogs) {
        final size = tester.getRect(byLogId(id)).size;
        expect(size.height, greaterThanOrEqualTo(44), reason: id);
        expect(size.width, greaterThanOrEqualTo(44), reason: id);
      }
    });

    testWidgets('and they grow when the screen does', (tester) async {
      await pump(tester, _status());
      final small = tester.getRect(byLogId('controller.jog_z_up')).size;

      await pump(tester, _status(), size: const Size(1280, 800));
      final large = tester.getRect(byLogId('controller.jog_z_up')).size;

      expect(large.height, greaterThan(small.height * 1.3));
      expect(large.width, greaterThan(small.width * 1.3));
    });

    testWidgets('Z fills the pad\'s height between its two buttons', (
      tester,
    ) async {
      await pump(tester, _status());

      final up = tester.getRect(byLogId('controller.jog_z_up'));
      final down = tester.getRect(byLogId('controller.jog_z_down'));
      final top = tester.getRect(byLogId('controller.jog_y_plus'));
      final bottom = tester.getRect(byLogId('controller.jog_y_minus'));
      expect(up.top, closeTo(top.top, 0.5));
      expect(down.bottom, closeTo(bottom.bottom, 0.5));
      // Taller than a pad arrow, and only a gap between them.
      expect(up.height, greaterThan(top.height * 1.3));
      expect(down.top - up.bottom, lessThan(up.height / 4));
    });

    testWidgets('Extrude and Retract fill their card under the lengths', (
      tester,
    ) async {
      await pump(tester, _status());

      final length = tester.getRect(byLogId('controller.length_preset').last);
      final extrude = tester.getRect(byLogId('controller.jog_extrude'));
      final retract = tester.getRect(byLogId('controller.jog_retract'));
      expect(extrude.top - length.bottom, lessThan(extrude.height / 4));
      expect(retract.top - extrude.bottom, lessThan(extrude.height / 4));
    });

    testWidgets('the pad\'s arrows fill their cells, no gap in the middle', (
      tester,
    ) async {
      await pump(tester, _status());

      final up = tester.getRect(byLogId('controller.jog_y_plus'));
      final right = tester.getRect(byLogId('controller.jog_x_plus'));
      final left = tester.getRect(byLogId('controller.jog_x_minus'));
      final down = tester.getRect(byLogId('controller.jog_y_minus'));
      // The left and right arrows are as wide as the up and down ones are,
      // and the three rows touch only through the gaps between them.
      expect(left.width, closeTo(up.width, 0.5));
      expect(right.width, closeTo(up.width, 0.5));
      expect(right.top - up.bottom, lessThan(up.height / 4));
      expect(down.top - right.bottom, lessThan(up.height / 4));
    });

    testWidgets('are filled, locked or not, never a bare outline', (
      tester,
    ) async {
      await pump(tester, _status(state: 'RUNNING'));

      for (final id in ['controller.jog_x_plus', 'controller.jog_z_up']) {
        final button = buttonAt(tester, id);
        expect(button.onPressed, isNull, reason: '$id is locked in a print');
        final fill = button.style?.backgroundColor?.resolve({
          WidgetState.disabled,
        });
        expect(fill, isNotNull, reason: id);
        expect(fill!.a, greaterThan(0.05), reason: id);
      }
    });

    testWidgets('the step row lines up with the pad and Z above it', (
      tester,
    ) async {
      await pump(tester, _status());

      Rect at(String id, {bool last = false}) =>
          tester.getRect(last ? byLogId(id).last : byLogId(id).first);
      final steps = byLogId('controller.step_preset');
      final firstStep = tester.getRect(steps.first);
      final lastStep = tester.getRect(steps.last);
      final home = at('controller.home');

      // The presets span the pad's width, edge to edge...
      expect(firstStep.left, closeTo(at('controller.jog_x_minus').left, 0.5));
      expect(lastStep.right, closeTo(at('controller.jog_x_plus').right, 0.5));
      // ...and Home spans Z's.
      expect(home.left, closeTo(at('controller.jog_z_up').left, 0.5));
      expect(home.right, closeTo(at('controller.jog_z_up').right, 0.5));
      // Same top and bottom, so it is one row.
      expect(home.top, closeTo(firstStep.top, 0.5));
      expect(home.bottom, closeTo(firstStep.bottom, 0.5));
    });

    testWidgets('the axes share one card', (tester) async {
      await pump(tester, _status());

      // The pad and Z sit side by side in the same box, not in two.
      final pad = tester.getRect(byLogId('controller.jog_x_plus'));
      final z = tester.getRect(byLogId('controller.jog_z_up'));
      expect(pad.right, lessThan(z.left));
      expect(
        (pad.center.dy - z.center.dy).abs(),
        lessThan(200),
        reason: 'on one row',
      );
    });
  });

  group('with the camera', () {
    const jogs = [
      'controller.jog_x_plus',
      'controller.jog_y_minus',
      'controller.jog_z_up',
      'controller.jog_z_down',
      'controller.jog_extrude',
      'controller.jog_retract',
      'controller.home',
    ];

    testWidgets('the picture is on the tab, and nothing on it scrolls', (
      tester,
    ) async {
      await pump(tester, _status(), camera: true);

      expect(find.byType(CameraPane), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(ControllerMove),
          matching: find.byType(SingleChildScrollView),
        ),
        findsNothing,
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('every jog is still a touch target at the design size', (
      tester,
    ) async {
      // The design size exactly: the body's 800 x 360 plus the padding the
      // harness puts round it.
      await pump(tester, _status(), camera: true, size: const Size(832, 392));

      for (final id in jogs) {
        final size = tester.getRect(byLogId(id)).size;
        expect(size.height, greaterThanOrEqualTo(44), reason: id);
        expect(size.width, greaterThanOrEqualTo(44), reason: id);
      }
    });

    testWidgets('on a wider screen the picture gives way, and the buttons '
        'under it stay touch targets', (tester) async {
      // 1000 x 392: a long phone. The column is wider and a 1.9:1 picture
      // would be taller than the extruder card has room for.
      await pump(
        tester,
        _status(twoNozzles: true, extruder: 0),
        camera: true,
        size: const Size(1000, 392),
      );

      expect(tester.takeException(), isNull);
      for (final id in [
        'controller.jog_extrude',
        'controller.jog_retract',
        'controller.jog_nozzle',
        'controller.length_preset',
      ]) {
        final size = tester.getRect(byLogId(id).first).size;
        expect(size.height, greaterThanOrEqualTo(44), reason: id);
      }
    });

    test(
      'the picture is left out where the column has no room worth drawing',
      () {
        // The extruder card's least (186: padding and border 26, title 44, the
        // choices 56, the buttons 44, three gaps of 8 less the one below) and the
        // gap under the picture.
        const least = 186.0 + 8;
        expect(ControllerMove.cameraHeightCap(least + 55), isNull);
        expect(ControllerMove.cameraHeightCap(least + 56), 56);
        expect(ControllerMove.cameraHeightCap(0), isNull);
      },
    );

    testWidgets('two nozzles at a text size just under the large one keep '
        'their labels on one line, cut rather than wrapped', (tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = 1.29;
      addTearDown(tester.platformDispatcher.clearAllTestValues);
      await pump(
        tester,
        _status(twoNozzles: true, extruder: 0),
        camera: true,
        size: const Size(832, 392),
      );

      expect(tester.takeException(), isNull);
      for (final choice in byLogId('controller.jog_nozzle').evaluate()) {
        final label = find.descendant(
          of: find.byWidget(choice.widget),
          matching: find.byType(Text),
        );
        expect(tester.getSize(label).height, lessThan(40));
        final text = tester.widget<Text>(label);
        expect(text.maxLines, 1);
        expect(text.overflow, TextOverflow.ellipsis);
      }
    });

    testWidgets('the extruder sits under the picture, Extrude beside Retract', (
      tester,
    ) async {
      await pump(tester, _status(), camera: true);

      final picture = tester.getRect(find.byType(CameraPane));
      final length = tester.getRect(byLogId('controller.length_preset').first);
      final extrude = tester.getRect(byLogId('controller.jog_extrude'));
      final retract = tester.getRect(byLogId('controller.jog_retract'));
      final z = tester.getRect(byLogId('controller.jog_z_up'));
      expect(length.top, greaterThan(picture.bottom));
      expect(extrude.top, greaterThan(length.bottom));
      expect(retract.top, closeTo(extrude.top, 0.5));
      expect(retract.left, greaterThan(extrude.right));
      expect(picture.left, greaterThan(z.right), reason: 'the axes come first');
    });

    testWidgets(
      'on two nozzles the choice is in the card\'s title, and works',
      (tester) async {
        await pump(
          tester,
          _status(extruder: 0, twoNozzles: true),
          camera: true,
          // The design size exactly: the body's 800 x 360 plus the padding the
          // harness puts round it.
          size: const Size(832, 392),
        );

        final choice = tester.getRect(byLogId('controller.jog_nozzle').first);
        final extrude = tester.getRect(byLogId('controller.jog_extrude'));
        expect(choice.height, greaterThanOrEqualTo(44));
        expect(choice.bottom, lessThan(extrude.top));

        await tap(tester, 'controller.jog_nozzle', index: 0);
        expect(commands.calls, contains('extruder:1:1'));
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets('extrude and retract still send the chosen length', (
      tester,
    ) async {
      await pump(tester, _status(), camera: true);

      await tap(tester, 'controller.length_preset', index: 2);
      await tap(tester, 'controller.jog_extrude');
      await tester.pump();
      await tap(tester, 'controller.jog_retract');

      expect(commands.calls.where((c) => c.startsWith('extruderJog')), [
        'extruderJog:1:25.0',
        'extruderJog:1:-25.0',
      ]);
    });

    testWidgets('the "Live camera" setting off brings the old layout back', (
      tester,
    ) async {
      await pump(tester, _status(), camera: false);

      expect(find.byType(CameraPane), findsNothing);
      final extrude = tester.getRect(byLogId('controller.jog_extrude'));
      final retract = tester.getRect(byLogId('controller.jog_retract'));
      expect(retract.top, greaterThan(extrude.bottom), reason: 'stacked');
    });

    testWidgets('a printer that does not answer has no picture to show', (
      tester,
    ) async {
      await pump(tester, _status(connected: false), camera: true);

      expect(find.byType(CameraPane), findsNothing);
    });

    testWidgets('at a large text size, where the tab scrolls, the picture '
        'is left to the Overview', (tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = 2.0;
      addTearDown(tester.platformDispatcher.clearAllTestValues);
      await pump(tester, _status(), camera: true);

      expect(find.byType(CameraPane), findsNothing);
    });

    testWidgets('the picture opens the full-screen camera', (tester) async {
      await pump(tester, _status(), camera: true);

      await tester.tap(byLogId('camera.enlarge'));
      await settle(tester);

      expect(find.byType(CameraView), findsOneWidget);
    });
  });

  group('controls that do the same kind of thing', () {
    for (final size in const [Size(844, 390), Size(1280, 800)]) {
      testWidgets('are one size in every card at '
          '${size.width.round()}x${size.height.round()}', (tester) async {
        await pump(tester, _status(), size: size);

        Size of(String id) => tester.getRect(byLogId(id).first).size;
        // The step chips sit in the axes card, the length chips in the
        // extruder's; one scale over the body keeps them the same.
        expect(
          of('controller.step_preset').height,
          closeTo(of('controller.length_preset').height, 0.01),
        );
        expect(
          of('controller.jog_z_up').height,
          closeTo(of('controller.jog_extrude').height, 0.01),
          reason: 'jogs share one height',
        );
        expect(
          of('controller.jog_z_down').height,
          closeTo(of('controller.jog_retract').height, 0.01),
          reason: 'the second button of each pair too',
        );
        expect(
          of('controller.jog_x_plus').height,
          closeTo(of('controller.jog_y_minus').height, 0.01),
          reason: 'the rows of the pad are one height',
        );
        expect(
          of('controller.home').height,
          closeTo(of('controller.step_preset').height, 0.01),
          reason: 'Home sits in the step row, at its height',
        );
      });
    }
  });

  group('the jogs', () {
    testWidgets('fill the width of their cards, leaving no empty band', (
      tester,
    ) async {
      await pump(tester, _status(), size: const Size(1280, 600));

      final right = tester.getRect(byLogId('controller.jog_x_plus'));
      final zUp = tester.getRect(byLogId('controller.jog_z_up'));
      final extrude = tester.getRect(byLogId('controller.jog_extrude'));
      final length = tester.getRect(byLogId('controller.length_preset').last);
      // The pad reaches the Z column, and Extrude spans its card like the
      // presets above it.
      expect(zUp.left - right.right, lessThan(48));
      expect(extrude.right, closeTo(length.right, 0.5));
    });
  });

  group('the step', () {
    testWidgets('sits with the axes it moves, not with the extruder', (
      tester,
    ) async {
      await pump(tester, _status());

      final pad = tester.getRect(byLogId('controller.jog_y_minus'));
      final step = tester.getRect(byLogId('controller.step_preset').first);
      final home = tester.getRect(byLogId('controller.home'));
      final extruder = tester.getRect(byLogId('controller.jog_extrude'));
      expect(step.top, greaterThan(pad.bottom), reason: 'under the pad');
      expect(home.top, greaterThan(pad.bottom));
      expect(home.right, lessThan(extruder.left), reason: 'not in its card');
    });
  });

  group('the layout', () {
    for (final size in const [
      Size(844, 390),
      Size(1229, 540),
      Size(740, 320),
      Size(1280, 800),
    ]) {
      testWidgets('fits ${size.width.round()}x${size.height.round()} without '
          'scrolling', (tester) async {
        await pump(
          tester,
          _status(twoNozzles: true, extruder: 0),
          model: 'H2D',
          size: size,
        );

        expect(
          find.descendant(
            of: find.byType(ControllerMove),
            matching: find.byType(Scrollable),
          ),
          findsNothing,
        );
        expect(tester.takeException(), isNull);
      });
    }
  });
}
