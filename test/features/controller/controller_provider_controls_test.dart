import 'package:bambuddy_mobile/core/models/printer_provider.dart';
import 'package:bambuddy_mobile/core/models/printer_status.dart';
import 'package:bambuddy_mobile/features/controller/controller_heat.dart';
import 'package:bambuddy_mobile/features/controller/controller_move.dart';
import 'package:bambuddy_mobile/features/camera/camera_pane.dart';
import 'package:bambuddy_mobile/features/controller/controller_overview.dart';
import 'package:bambuddy_mobile/features/wall/wall_camera.dart';
import 'package:bambuddy_mobile/providers.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers.dart';
import 'controller_harness.dart';

/// The controller screen's panels for a printer that is not a Bambu. They used
/// to read the printer's free-text model and offer every Bambu control; the
/// server answers a bare 500 to a speed change and a skip-objects list on any
/// other provider, so those are not offered (docs/10-server-contract-traps.md).
const _phone = Size(844, 390);

PrinterStatus _printing({bool? light}) => PrinterStatus(
  id: 1,
  connected: true,
  state: 'RUNNING',
  progress: 40,
  currentPrint: 'part.gcode',
  temperatures: const {'nozzle': 200, 'bed': 60},
  chamberLightSupported: light,
);

PrinterStatus _idle() => PrinterStatus(
  id: 1,
  connected: true,
  state: 'IDLE',
  temperatures: const {'nozzle': 25, 'bed': 24, 'chamber': 30},
);

void main() {
  late RecordingCommands commands;

  Future<void> pump(
    WidgetTester tester,
    Widget panel,
    PrinterStatus status, {
    required PrinterProvider provider,
    String? model,
    bool externalCamera = false,
  }) async {
    commands = RecordingCommands();
    await pumpControllerPanel(
      tester,
      scaledControllerBody(panel),
      status: status,
      model: model,
      provider: provider,
      externalCamera: externalCamera,
      size: _phone,
      overrides: [
        printerCommandsRepositoryProvider.overrideWithValue(commands),
        ...inertDashboardPollOverrides,
      ],
    );
  }

  group('the camera of a Klipper', () {
    // The live camera setting is on by default. A Klipper's address is not a
    // stream, so the picture appears only for a camera somebody set up.
    testWidgets('is not streamed on the overview with none set up', (
      tester,
    ) async {
      await pump(
        tester,
        const ControllerOverview(printerId: 1),
        _printing(),
        provider: PrinterProvider.klipper,
      );
      expect(find.byType(WallCamera), findsNothing);
    });

    testWidgets('is streamed on the overview once one is set up', (
      tester,
    ) async {
      await pump(
        tester,
        const ControllerOverview(printerId: 1),
        _printing(),
        provider: PrinterProvider.klipper,
        externalCamera: true,
      );
      expect(find.byType(WallCamera), findsOneWidget);
    });

    testWidgets('has no card on the move tab with none set up', (tester) async {
      await pump(
        tester,
        const ControllerMove(printerId: 1),
        _idle(),
        provider: PrinterProvider.klipper,
      );
      expect(find.byType(CameraPane), findsNothing);
    });

    testWidgets('has its card on the move tab once one is set up', (
      tester,
    ) async {
      await pump(
        tester,
        const ControllerMove(printerId: 1),
        _idle(),
        provider: PrinterProvider.klipper,
        externalCamera: true,
      );
      expect(find.byType(CameraPane), findsOneWidget);
    });
  });

  group('the overview while printing', () {
    for (final provider in [
      PrinterProvider.klipper,
      PrinterProvider.octoprint,
    ]) {
      testWidgets('a ${provider.id} has pause and stop, not speed or skip', (
        tester,
      ) async {
        await pump(
          tester,
          const ControllerOverview(printerId: 1),
          _printing(),
          provider: provider,
        );
        expect(byLogId('controller.pause'), findsOneWidget);
        expect(byLogId('controller.speed'), findsNothing);
        expect(byLogId('controller.skip_objects'), findsNothing);
      });
    }

    testWidgets('a Bambu has both, as ever', (tester) async {
      await pump(
        tester,
        const ControllerOverview(printerId: 1),
        _printing(),
        provider: PrinterProvider.bambu,
        model: 'X1C',
      );
      expect(byLogId('controller.speed'), findsOneWidget);
      expect(byLogId('controller.skip_objects'), findsOneWidget);
    });

    testWidgets(
      'a light the machine says it has is offered, one it says it has not is not',
      (tester) async {
        await pump(
          tester,
          const ControllerOverview(printerId: 1),
          _printing(light: true),
          provider: PrinterProvider.klipper,
        );
        expect(byLogId('controller.light'), findsOneWidget);
      },
    );

    testWidgets('a Klipper that says it has none gets no switch', (
      tester,
    ) async {
      await pump(
        tester,
        const ControllerOverview(printerId: 1),
        _printing(light: false),
        provider: PrinterProvider.klipper,
      );
      expect(byLogId('controller.light'), findsNothing);
    });

    testWidgets('a Bambu has its light without being told', (tester) async {
      await pump(
        tester,
        const ControllerOverview(printerId: 1),
        _printing(),
        provider: PrinterProvider.bambu,
        model: 'X1C',
      );
      expect(byLogId('controller.light'), findsOneWidget);
    });
  });

  group('the move tab', () {
    testWidgets('a Klipper jogs X, Y and Z, Z in G-code\'s own terms', (
      tester,
    ) async {
      await pump(
        tester,
        const ControllerMove(printerId: 1),
        _idle(),
        provider: PrinterProvider.klipper,
      );
      await tester.tap(byLogId('controller.jog_y_plus'));
      await tester.tap(byLogId('controller.jog_z_up'));
      await tester.tap(byLogId('controller.jog_z_down'));
      await tester.pump();
      // Z+ is +10, Z− is −10, and nothing is looked up, flipped or refused.
      expect(commands.calls, [
        'xyJog:1:0.0:10.0',
        'bedJog:1:10.0:false',
        'bedJog:1:-10.0:false',
      ]);
      expect(find.text('Z+'), findsOneWidget);
      expect(find.text('Z\u2212'), findsOneWidget);
      expect(find.text(pl.ctrlMoveZUp), findsNothing);
      expect(find.text(pl.ctrlMoveZNoModel), findsNothing);
    });

    testWidgets('a Klipper called A1 is not flipped like a Bambu A1', (
      tester,
    ) async {
      // The row's model is free text on a Printbuddy. A Bambu's rule would turn
      // it into a bed-slinger's direction (and ask the server for its
      // generation); for this machine the arrows are the G-code axis, whatever
      // the name says.
      await pump(
        tester,
        const ControllerMove(printerId: 1),
        _idle(),
        provider: PrinterProvider.klipper,
        model: 'A1',
      );
      await tester.tap(byLogId('controller.jog_z_up'));
      await tester.pump();
      expect(commands.calls, ['bedJog:1:10.0:false']);
    });

    testWidgets('an Elegoo takes no movement and says so', (tester) async {
      await pump(
        tester,
        const ControllerMove(printerId: 1),
        _idle(),
        provider: PrinterProvider.elegooSdcp,
      );
      expect(find.text(pl.controllerMoveUnsupported), findsOneWidget);
      await tester.tap(byLogId('controller.jog_y_plus'), warnIfMissed: false);
      await tester.pump();
      expect(commands.calls, isEmpty);
    });

    testWidgets('a Bambu moves in Z as it did', (tester) async {
      await pump(
        tester,
        const ControllerMove(printerId: 1),
        _idle(),
        provider: PrinterProvider.bambu,
        model: 'X1C',
      );
      expect(byLogId('controller.jog_z_up'), findsOneWidget);
      expect(find.text(pl.controllerMoveUnsupported), findsNothing);
    });
  });

  group('the heat tab', () {
    testWidgets('a Klipper named P2S has no airduct switch', (tester) async {
      await pump(
        tester,
        const ControllerHeat(printerId: 1),
        _idle(),
        provider: PrinterProvider.klipper,
        model: 'P2S',
      );
      expect(byLogId('controller.airduct'), findsNothing);
    });

    testWidgets('an Elegoo\'s nozzle and bed are not "no chamber heater"', (
      tester,
    ) async {
      await pump(
        tester,
        const ControllerHeat(printerId: 1),
        _idle(),
        provider: PrinterProvider.elegooSdcp,
      );
      // The chamber is the one reading that says it; the others say what is true.
      expect(find.text(pl.controllerNoChamberHeater), findsOneWidget);
      expect(find.text(pl.controllerNoTargetControl), findsNWidgets(2));
    });

    testWidgets('a P2S behind a Printbuddy keeps it', (tester) async {
      await pump(
        tester,
        const ControllerHeat(printerId: 1),
        _idle(),
        provider: PrinterProvider.bambu,
        model: 'P2S',
      );
      expect(byLogId('controller.airduct'), findsOneWidget);
    });
  });
}
