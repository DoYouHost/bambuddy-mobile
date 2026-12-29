import 'dart:async';

import 'package:bambuddy_mobile/core/api/api_exceptions.dart';
import 'package:bambuddy_mobile/core/models/ai_detection.dart';
import 'package:bambuddy_mobile/core/models/liveview_camera.dart';
import 'package:bambuddy_mobile/core/models/printer.dart';
import 'package:bambuddy_mobile/core/models/printer_status.dart';
import 'package:bambuddy_mobile/data/printer_commands_repository.dart';
import 'package:bambuddy_mobile/data/printers_repository.dart';
import 'package:bambuddy_mobile/features/camera/camera_access.dart';
import 'package:bambuddy_mobile/features/camera/camera_view.dart';
import 'package:bambuddy_mobile/features/camera/liveview_bar.dart';
import 'package:bambuddy_mobile/features/dashboard/controls_providers.dart';
import 'package:bambuddy_mobile/features/dashboard/providers.dart';
import 'package:bambuddy_mobile/features/dashboard/ws_providers.dart';
import 'package:bambuddy_mobile/providers.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http_mock_adapter/http_mock_adapter.dart';
import 'package:material_ui/material_ui.dart';

import '../../a11y/a11y_harness.dart' show a11yDemoProfile;
import '../../contract/sent_writes.dart';
import '../../helpers.dart';

const _chamber = LiveviewCamera.chamber;
const _birdseye = LiveviewCamera.birdseye;

PrinterStatus _status({
  LiveviewCamera? active = _chamber,
  bool connected = true,
  List<LiveviewCamera>? cameras = LiveviewCamera.values,
}) => PrinterStatus(
  id: 6,
  connected: connected,
  cameras: cameras,
  activeCamera: active,
);

DashboardState _roster(bool external) => DashboardState(
  printers: [
    PrinterWithStatus(
      printer: Printer(id: 6, name: 'H2D', hasExternalCamera: external),
    ),
  ],
);

class _Dashboard extends FixedDashboard {
  _Dashboard(super.fixed);

  void read(DashboardState next) => state = next;
}

var _snacks = 0;

/// Counts what is said: a snack repeated at once looks like one.
class _CountingMessenger extends ScaffoldMessenger {
  const _CountingMessenger({required super.child});

  @override
  ScaffoldMessengerState createState() => _CountingMessengerState();
}

class _CountingMessengerState extends ScaffoldMessengerState {
  @override
  ScaffoldFeatureController<SnackBar, SnackBarClosedReason> showSnackBar(
    SnackBar snackBar, {
    AnimationStyle? snackBarAnimationStyle,
  }) {
    _snacks++;
    return super.showSnackBar(
      snackBar,
      snackBarAnimationStyle: snackBarAnimationStyle,
    );
  }
}

class _Opener extends StatelessWidget {
  const _Opener(this.screen);

  final Widget screen;

  @override
  Widget build(BuildContext context) => TextButton(
    onPressed: () => Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => screen)),
    child: const Text('open'),
  );
}

/// The switch under the picture (#3870), through the screen that shows it.
void main() {
  late RecordingCommands commands;
  late FixedStatuses statuses;
  _Dashboard? dashboard;
  setUp(() {
    commands = RecordingCommands();
    dashboard = null;
  });

  Future<void> pump(
    WidgetTester tester, {
    PrinterStatus? status,
    bool external = false,
    bool refused = false,
    bool detecting = false,
    CameraAccess access = CameraAccess.allowed,
    double scale = 1,
    bool demo = false,
    bool pushed = false,
    bool roster = true,
    PrinterCommandsRepository? repo,
  }) async {
    usePhoneWindow(tester);
    statuses = FixedStatuses({6: status ?? _status()});
    final overrides = [
      demo
          ? serverProfileOverride(a11yDemoProfile)
          : fakeServerProfileOverride(),
      cameraTokenProvider.overrideWith((ref) => Completer<String>().future),
      cameraAccessProvider(6).overrideWithValue(access),
      if (!demo)
        printerCommandsRepositoryProvider.overrideWithValue(repo ?? commands),
      aiDetectionOverride(
        AiDetectionStatus(
          enabled: true,
          perPrinter: {
            if (detecting) 6: const AiDetection(cls: AiDetectionClass.safe),
          },
        ),
      ),
      printerStatusesProvider.overrideWith(() => statuses),
      dashboardProvider.overrideWith(
        () => dashboard = _Dashboard(
          roster ? _roster(external) : const DashboardState(),
        ),
      ),
      if (refused)
        controlRefusedProvider(
          ControlPermission.control,
        ).overrideWithValue(true),
    ];
    const screen = CameraView(printerId: 6, printerName: 'H2D');
    await pumpPhone(
      tester,
      // The page underneath has a Scaffold, as the shell does: a snack stays.
      pushed ? const Scaffold(body: _Opener(screen)) : screen,
      overrides: overrides,
      builder: (context, child) =>
          _CountingMessenger(child: textScaled(scale)(context, child)),
    );
    if (pushed) {
      await tester.tap(find.text('open'));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
    }
    await tester.pump();
  }

  // The spinner under the bar never settles.
  Future<void> settle(WidgetTester tester) async {
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
  }

  final toggle = byLogId('camera.switch');
  Finder segment(String label) =>
      find.descendant(of: toggle, matching: find.text(label));

  testWidgets('two cameras: both named, a tap switches and says who follows', (
    tester,
  ) async {
    await pump(tester);
    expect(toggle, findsNWidgets(2));

    await tester.tap(segment('BirdsEye'));
    await settle(tester);

    expect(commands.calls, ['liveview:6:birdseye']);
    expect(find.text(pl.liveviewSwitched('BirdsEye')), findsOneWidget);
    // The camera on screen now asks for nothing.
    await tester.tap(segment('BirdsEye'));
    await settle(tester);
    expect(commands.calls, hasLength(1));
  });

  testWidgets('while it runs the picture says so and taps do nothing', (
    tester,
  ) async {
    final held = commands.gate = Completer<void>();
    await pump(tester);

    await tester.tap(segment('BirdsEye'));
    await tester.pump();
    expect(find.text(pl.liveviewSwitching('BirdsEye')), findsOneWidget);
    await tester.tap(segment('BirdsEye'));
    await tester.tap(segment(pl.liveviewChamber));
    await tester.pump();
    expect(commands.calls, hasLength(1));

    held.complete();
    await settle(tester);
    expect(find.text(pl.liveviewSwitching('BirdsEye')), findsNothing);
  });

  testWidgets('leaving mid-switch is not an error', (tester) async {
    final held = commands.gate = Completer<void>();
    await pump(tester);
    await tester.tap(segment('BirdsEye'));
    await tester.pump();

    await tester.pumpWidget(const SizedBox());
    held.complete();
    await tester.pump(const Duration(seconds: 1));
    expect(tester.takeException(), isNull);
  });

  testWidgets('not confirmed (504) offers the same switch again', (
    tester,
  ) async {
    commands.error = const ApiException(
      AppErrorCode.badResponse,
      statusCode: 504,
    );
    await pump(tester);
    await tester.tap(segment('BirdsEye'));
    await settle(tester);
    expect(find.text(pl.liveviewNotConfirmed), findsOneWidget);

    commands.error = null;
    await tester.tap(find.text(pl.retry));
    await settle(tester);
    expect(commands.calls, ['liveview:6:birdseye', 'liveview:6:birdseye']);
    expect(find.text(pl.liveviewSwitched('BirdsEye')), findsOneWidget);
    await tester.pump(const Duration(seconds: 11));
  });

  testWidgets(
    '"Try again" still works, and answers, after leaving the camera',
    (tester) async {
      commands.error = const ApiException(
        AppErrorCode.badResponse,
        statusCode: 504,
      );
      await pump(tester, pushed: true);
      await tester.tap(segment('BirdsEye'));
      await settle(tester);
      await tester.binding.handlePopRoute();
      await settle(tester);
      expect(find.byType(CameraView), findsNothing);

      commands.error = null;
      await tester.tap(find.text(pl.retry));
      await settle(tester);
      expect(tester.takeException(), isNull);
      expect(commands.calls, hasLength(2));
      expect(find.text(pl.liveviewSwitched('BirdsEye')), findsOneWidget);
      await tester.pump(const Duration(seconds: 11));
    },
  );

  testWidgets('"Try again" on a switch that came through says so', (
    tester,
  ) async {
    commands.error = const ApiException(
      AppErrorCode.badResponse,
      statusCode: 504,
    );
    await pump(tester, pushed: true);
    await tester.tap(segment('BirdsEye'));
    await settle(tester);
    await tester.binding.handlePopRoute();
    await settle(tester);
    statuses.report({6: _status(active: _birdseye)});
    await settle(tester);

    await tester.tap(find.text(pl.retry));
    await settle(tester);
    expect(find.text(pl.liveviewSwitched('BirdsEye')), findsOneWidget);
    expect(commands.calls, hasLength(1));
    await tester.pump(const Duration(seconds: 11));
  });

  testWidgets('"Try again" with the camera reopened is answered once', (
    tester,
  ) async {
    commands.error = const ApiException(
      AppErrorCode.badResponse,
      statusCode: 504,
    );
    await pump(tester, pushed: true);
    await tester.tap(segment('BirdsEye'));
    await settle(tester);
    await tester.binding.handlePopRoute();
    await settle(tester);
    await tester.tap(find.text('open'));
    await settle(tester);
    expect(find.byType(CameraView), findsOneWidget);

    commands.error = null;
    _snacks = 0;
    await tester.tap(find.text(pl.retry));
    await settle(tester);
    expect(_snacks, 1);
    expect(find.text(pl.liveviewSwitched('BirdsEye')), findsOneWidget);
    await tester.pump(const Duration(seconds: 11));
  });

  testWidgets('an unread roster offers no switch: the camera may be external', (
    tester,
  ) async {
    await pump(tester, roster: false);
    expect(toggle, findsNothing);
  });

  testWidgets('one camera starts no roster poll', (tester) async {
    await pump(tester, status: _status(cameras: const [_chamber]));
    expect(dashboard, isNull);
  });

  testWidgets('a roster read later brings the switch and the news', (
    tester,
  ) async {
    await pump(tester, roster: false);
    dashboard!.read(_roster(false));
    await tester.pump();
    expect(toggle, findsWidgets);

    statuses.report({6: _status(active: _birdseye)});
    await settle(tester);
    expect(find.text(pl.liveviewChangedElsewhere('BirdsEye')), findsOneWidget);
  });

  testWidgets('a late confirmation replaces the "not confirmed"', (
    tester,
  ) async {
    commands.error = const ApiException(
      AppErrorCode.badResponse,
      statusCode: 504,
    );
    await pump(tester);
    await tester.tap(segment('BirdsEye'));
    await settle(tester);

    statuses.report({6: _status(active: _birdseye)});
    await settle(tester);
    expect(find.text(pl.liveviewNotConfirmed), findsNothing);
    expect(find.text(pl.liveviewSwitched('BirdsEye')), findsOneWidget);
  });

  testWidgets('any other refusal is said and nothing switches', (tester) async {
    commands.error = const ApiException(
      AppErrorCode.badResponse,
      statusCode: 400,
    );
    await pump(tester);
    await tester.tap(segment('BirdsEye'));
    await settle(tester);
    expect(find.byType(SnackBar), findsOneWidget);
    expect(find.text(pl.liveviewSwitched('BirdsEye')), findsNothing);
  });

  testWidgets('a switch made elsewhere is told as one', (tester) async {
    await pump(tester);
    statuses.report({6: _status(active: _birdseye)});
    await settle(tester);
    expect(find.text(pl.liveviewChangedElsewhere('BirdsEye')), findsOneWidget);
    expect(commands.calls, isEmpty);
  });

  testWidgets('a session that may not control reads which one is live', (
    tester,
  ) async {
    await pump(tester, refused: true);
    expect(toggle, findsNothing);
    expect(find.text(pl.liveviewNow(pl.liveviewChamber)), findsOneWidget);
  });

  testWidgets(
    'a switch away from the camera detection reads says so above it',
    (tester) async {
      await pump(tester, detecting: true);
      final paused = byLogId('detection.paused');
      expect(paused, findsNothing);
      await tester.tap(segment('BirdsEye'));
      statuses.report({6: _status(active: _birdseye)});
      await settle(tester);
      expect(
        tester.getBottomLeft(paused).dy,
        lessThanOrEqualTo(tester.getTopLeft(toggle.first).dy),
      );
      await tester.tap(segment(pl.liveviewChamber));
      statuses.report({6: _status()});
      await settle(tester);
      expect(paused, findsNothing);
    },
  );

  testWidgets('a live camera this build does not know: the switch stays', (
    tester,
  ) async {
    await pump(tester, status: _status(active: null));
    expect(toggle, findsNWidgets(2));
    await tester.tap(segment(pl.liveviewChamber));
    await settle(tester);
    expect(commands.calls, ['liveview:6:chamber']);
  });

  final hidden = <String, Future<void> Function(WidgetTester)>{
    'an older server': (t) =>
        pump(t, status: _status(cameras: null, active: null)),
    'one camera': (t) => pump(t, status: _status(cameras: const [_chamber])),
    'an external camera': (t) => pump(t, external: true),
    'an offline printer': (t) => pump(t, status: _status(connected: false)),
    'a camera this account may not watch': (t) =>
        pump(t, access: CameraAccess.notOwnPrint),
  };
  for (final MapEntry(:key, :value) in hidden.entries) {
    testWidgets('$key: no switch', (tester) async {
      await value(tester);
      expect(toggle, findsNothing);
      expect(find.text(pl.liveviewNow(pl.liveviewChamber)), findsNothing);
    });
  }

  testWidgets('the demo shows another picture after a switch', (tester) async {
    String shown() {
      final image = tester.widget<Image>(find.byType(Image)).image;
      return ((image is ResizeImage ? image.imageProvider : image)
              as AssetImage)
          .assetName;
    }

    await pump(tester, demo: true);
    final before = shown();
    await tester.tap(segment('BirdsEye'));
    await settle(tester);
    expect(shown(), isNot(before));

    await tester.tap(segment(pl.liveviewChamber));
    await settle(tester);
    expect(shown(), before);
  });

  testWidgets('the write the switch sends, recorded for the live server', (
    tester,
  ) async {
    final dio = testDio();
    mockServer(dio).onPost(
      '/api/v1/printers/6/camera/liveview',
      (server) => server.reply(200, {'active_camera': 'birdseye'}),
      data: Matchers.any,
      queryParameters: {'camera': 'birdseye'},
    );
    final log = captureRequests(dio);
    await pump(tester, repo: PrinterCommandsRepository(dio));
    await tester.tap(segment('BirdsEye'));
    await settle(tester);

    // Replayed by `liveview_camera_contract_test.dart`.
    expectSentAsRecorded('liveview_switch', writesOf(log.requests));
  });

  for (final scale in testTextScales) {
    testWidgets('fits at $scale, with the switch running', (tester) async {
      commands.gate = Completer<void>();
      await pump(tester, scale: scale);
      await tester.tap(segment('BirdsEye'));
      await tester.pump();
      expect(tester.takeException(), isNull);
      expect(find.byType(LiveviewSwitching), findsOneWidget);
    });
  }
}
