import 'dart:async';

import 'package:bambuddy_mobile/core/api/api_exceptions.dart';
import 'package:bambuddy_mobile/core/models/ai_detection.dart';
import 'package:bambuddy_mobile/core/models/liveview_camera.dart';
import 'package:bambuddy_mobile/core/models/printer.dart';
import 'package:bambuddy_mobile/core/models/printer_status.dart';
import 'package:bambuddy_mobile/core/settings/server_profile.dart';
import 'package:bambuddy_mobile/data/ai_detection_repository.dart';
import 'package:bambuddy_mobile/data/printers_repository.dart';
import 'package:bambuddy_mobile/features/camera/detection_pause.dart';
import 'package:bambuddy_mobile/features/camera/liveview_switch.dart';
import 'package:bambuddy_mobile/features/dashboard/controls_providers.dart';
import 'package:bambuddy_mobile/features/dashboard/providers.dart';
import 'package:bambuddy_mobile/features/dashboard/ws_providers.dart';
import 'package:bambuddy_mobile/providers.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../contract/sent_writes.dart';
import '../../helpers.dart';

const _chamber = LiveviewCamera.chamber;
const _birdseye = LiveviewCamera.birdseye;

PrinterStatus _status({
  LiveviewCamera? active = _birdseye,
  bool connected = true,
  List<LiveviewCamera>? cameras = LiveviewCamera.values,
}) => PrinterStatus(
  id: 1,
  connected: connected,
  cameras: cameras,
  activeCamera: active,
);

DashboardState _roster({LiveviewCamera? reads, bool external = false}) =>
    DashboardState(
      printers: [
        PrinterWithStatus(
          printer: Printer(
            id: 1,
            name: 'H2D',
            detectionCamera: reads,
            hasExternalCamera: external,
          ),
        ),
      ],
    );

/// A roster whose re-read brings [next].
class _Profile extends ServerProfileNotifier {
  @override
  ServerProfile? build() =>
      const ServerProfile(baseUrl: 'http://a.lan', authMode: AuthMode.none);

  void move() => state = const ServerProfile(
    baseUrl: 'http://b.lan',
    authMode: AuthMode.none,
  );
}

class _Dashboard extends FixedDashboard {
  _Dashboard(super.fixed);

  DashboardState? next;
  var rereads = 0;

  @override
  Future<void> reread() async {
    rereads++;
    if (next case final next?) state = next;
  }
}

/// Holds a save until the test lets it go.
class _Printers extends PrintersRepository {
  _Printers(super.dio, this.held);

  final Future<void>? Function() held;

  @override
  Future<Printer> saveDetectionCamera(
    int printerId, {
    LiveviewCamera? camera,
    bool? atPrintStart,
  }) async {
    await held();
    return super.saveDetectionCamera(
      printerId,
      camera: camera,
      atPrintStart: atPrintStart,
    );
  }
}

class _Detection extends AiDetectionRepository {
  _Detection(this.status) : super(Dio());

  final AiDetectionStatus status;
  var reads = 0;

  @override
  Future<AiDetectionStatus?> fetch() async {
    reads++;
    return status;
  }
}

class _OffScreen extends DashboardWatched {
  @override
  bool build() => false;
}

AiDetectionStatus _detects(AiDetectionClass? cls) => AiDetectionStatus(
  enabled: true,
  perPrinter: {if (cls != null) 1: AiDetection(cls: cls)},
);

void main() {
  group('detection is paused', () {
    DetectionPause? pauseOf({
      AiDetectionClass? detection = AiDetectionClass.safe,
      PrinterStatus? status,
      DashboardState? roster,
    }) {
      final c = ProviderContainer(
        overrides: [
          aiDetectionOverride(_detects(detection)),
          printerStatusesProvider.overrideWith(
            () => FixedStatuses({1: status ?? _status()}),
          ),
          fixedDashboardOverride(roster ?? _roster()),
        ],
      );
      addTearDown(c.dispose);
      return c.read(detectionPauseProvider(1));
    }

    test('while the other camera is live, before the server says so', () {
      expect(pauseOf(), (wanted: _chamber, live: _birdseye));
      expect(pauseOf(detection: AiDetectionClass.paused), isNotNull);
      expect(pauseOf(detection: AiDetectionClass.unknown), isNotNull);
      expect(
        pauseOf(
          status: _status(active: _chamber),
          roster: _roster(reads: _birdseye),
        ),
        (wanted: _birdseye, live: _chamber),
      );
    });

    test('not once its camera is live, though the server still says so', () {
      for (final detection in AiDetectionClass.values) {
        expect(
          pauseOf(
            detection: detection,
            status: _status(active: _chamber),
          ),
          isNull,
        );
      }
      expect(pauseOf(roster: _roster(reads: _birdseye)), isNull);
    });

    test('not for a print nobody watches, or one failing otherwise', () {
      expect(pauseOf(detection: null), isNull);
      expect(pauseOf(detection: AiDetectionClass.error), isNull);
    });

    test('not without two cameras of its own to tell apart', () {
      expect(pauseOf(status: _status(active: null)), isNull);
      expect(pauseOf(status: _status(connected: false)), isNull);
      expect(pauseOf(status: _status(cameras: const [_birdseye])), isNull);
      expect(pauseOf(status: _status(cameras: null)), isNull);
      expect(pauseOf(roster: _roster(external: true)), isNull);
      expect(pauseOf(roster: const DashboardState()), isNull);
    });
  });

  late RecordingCommands commands;
  late FixedStatuses statuses;
  late _Dashboard dashboard;
  late RequestLog log;
  late int saveAnswer;
  Completer<void>? saveGate;
  late ValueNotifier<bool> onScreen;
  setUp(() {
    commands = RecordingCommands();
    saveAnswer = 200;
    saveGate = null;
    onScreen = ValueNotifier(true);
  });

  final link = byLogId('detection.paused');
  final back = byLogId('detection.switch_back');
  final readLive = byLogId('detection.read_live');
  final why = find.text(
    pl.aiDetectionPausedWhy(pl.liveviewChamber, 'BirdsEye'),
  );

  Future<void> pump(
    WidgetTester tester, {
    double scale = 1,
    bool mayControl = true,
    bool mayUpdate = true,
    bool open = true,
  }) async {
    usePhoneWindow(tester);
    statuses = FixedStatuses({1: _status()});
    dashboard = _Dashboard(_roster());
    final dio = testDio()
      ..httpClientAdapter = ScriptedAdapter((RequestOptions _) {
        return saveAnswer == 200
            ? jsonReply({
                'id': 1,
                'name': 'H2D',
                'detection_camera': 'birdseye',
              })
            : jsonReply({'detail': 'boom'}, saveAnswer);
      });
    log = captureRequests(dio);
    await pumpPhone(
      tester,
      Scaffold(
        body: ValueListenableBuilder(
          valueListenable: onScreen,
          builder: (_, shown, _) => shown
              ? const DetectionPausedLink(printerId: 1)
              : const SizedBox(),
        ),
      ),
      builder: textScaled(scale),
      overrides: [
        serverProfileProvider.overrideWith(_Profile.new),
        aiDetectionOverride(_detects(AiDetectionClass.safe)),
        printerStatusesProvider.overrideWith(() => statuses),
        dashboardProvider.overrideWith(() => dashboard),
        printerCommandsRepositoryProvider.overrideWithValue(commands),
        printersRepositoryProvider.overrideWithValue(
          _Printers(dio, () => saveGate?.future),
        ),
        canUpdatePrintersProvider.overrideWithValue(mayUpdate),
        if (!mayControl)
          controlRefusedProvider(
            ControlPermission.control,
          ).overrideWithValue(true),
      ],
    );
    await tester.pump();
    if (open) {
      await tester.tap(link);
      await tester.pumpAndSettle();
      expect(why, findsOneWidget);
    }
  }

  testWidgets('switching back ends the pause and closes the sheet only', (
    tester,
  ) async {
    await pump(tester);
    await tester.tap(back);
    await tester.pumpAndSettle();

    expect(commands.calls, ['liveview:1:chamber']);
    expect(why, findsNothing);
    expect(link, findsNothing);
    expect(find.byType(DetectionPausedLink), findsOneWidget);
    expect(find.text(pl.liveviewSwitched(pl.liveviewChamber)), findsOneWidget);
  });

  testWidgets('while it switches neither way out can be tapped', (
    tester,
  ) async {
    final held = commands.gate = Completer<void>();
    await pump(tester);
    await tester.tap(back);
    await tester.pump();
    expect(find.text(pl.liveviewSwitching(pl.liveviewChamber)), findsOneWidget);
    await tester.tap(back);
    await tester.tap(readLive);
    await tester.pump();
    expect(commands.calls, hasLength(1));
    expect(writesOf(log.requests), isEmpty);
    held.complete();
    await tester.pumpAndSettle();
    expect(why, findsNothing);
  });

  testWidgets('not confirmed: "Try again" is within reach, the pause stays', (
    tester,
  ) async {
    commands.error = const ApiException(
      AppErrorCode.badResponse,
      statusCode: 504,
    );
    await pump(tester);
    await tester.tap(back);
    await tester.pumpAndSettle();
    expect(why, findsNothing);
    expect(link, findsOneWidget);

    commands.error = null;
    await tester.tap(find.text(pl.retry));
    await tester.pumpAndSettle();
    expect(link, findsNothing);
    expect(find.text(pl.liveviewSwitched(pl.liveviewChamber)), findsOneWidget);
    await tester.pump(const Duration(seconds: 11));
  });

  testWidgets('dismissed mid-switch, the page under the sheet stays', (
    tester,
  ) async {
    final held = commands.gate = Completer<void>();
    await pump(tester);
    await tester.tap(back);
    await tester.pump();
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    held.complete();
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.byType(DetectionPausedLink), findsOneWidget);
    expect(find.text(pl.liveviewSwitched(pl.liveviewChamber)), findsOneWidget);
  });

  testWidgets('detecting with the live camera saves it once and moves none', (
    tester,
  ) async {
    final held = saveGate = Completer<void>();
    await pump(tester);
    dashboard.next = _roster(reads: _birdseye);
    await tester.tap(readLive);
    await tester.pump();
    await tester.tap(readLive);
    await tester.tap(back);
    held.complete();
    await tester.pumpAndSettle();

    expect(writesOf(log.requests), hasLength(1));
    expectSentAsRecorded('detection_read_live', writesOf(log.requests));
    expect(commands.calls, isEmpty);
    expect(why, findsNothing);
    expect(link, findsNothing);
    expect(find.byType(DetectionPausedLink), findsOneWidget);
    expect(find.text(pl.editPrinterSaved), findsOneWidget);
  });

  testWidgets('a save answered after a move to another server says nothing', (
    tester,
  ) async {
    final held = saveGate = Completer<void>();
    await pump(tester);
    final container = ProviderScope.containerOf(tester.element(why));
    await tester.tap(readLive);
    await tester.pump();
    (container.read(serverProfileProvider.notifier) as _Profile).move();
    held.complete();
    await tester.pumpAndSettle();
    expect(dashboard.rereads, 0);
    expect(find.byType(SnackBar), findsNothing);
    expect(why, findsNothing);
  });

  testWidgets('left mid-save, with no roster to re-read, it still says so', (
    tester,
  ) async {
    final held = saveGate = Completer<void>();
    await pump(tester);
    await tester.tap(readLive);
    await tester.pump();
    await tester.binding.handlePopRoute();
    onScreen.value = false;
    await tester.pumpAndSettle();
    held.complete();
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(dashboard.rereads, 0);
    expect(find.text(pl.editPrinterSaved), findsOneWidget);
  });

  testWidgets('the pause ending while the sheet slides away changes nothing', (
    tester,
  ) async {
    await pump(tester);
    await tester.binding.handlePopRoute();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    final before = tester.getTopLeft(why).dy;
    statuses.report({1: _status(active: _chamber)});
    await tester.pump();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(tester.getTopLeft(why).dy, greaterThan(before));
    await tester.pumpAndSettle();
    expect(why, findsNothing);
    expect(find.byType(DetectionPausedLink), findsOneWidget);
  });

  testWidgets('a dialog that came on top stays when the sheet closes', (
    tester,
  ) async {
    await pump(tester);
    unawaited(
      showDialog<void>(
        context: tester.element(why),
        builder: (_) => const Dialog(child: Text('on top')),
      ),
    );
    await tester.pumpAndSettle();
    statuses.report({1: _status(active: _chamber)});
    await tester.pumpAndSettle();
    expect(find.text('on top'), findsOneWidget);
    expect(why, findsNothing);
  });

  testWidgets('a pause over before the sheet is built closes it', (
    tester,
  ) async {
    await pump(tester, open: false);
    await tester.tap(link);
    statuses.report({1: _status(active: _chamber)});
    await tester.pumpAndSettle();
    expect(why, findsNothing);
    expect(find.byType(DetectionPausedLink), findsOneWidget);
  });

  testWidgets('a refused save says so and the pause stays', (tester) async {
    saveAnswer = 500;
    await pump(tester);
    await tester.tap(readLive);
    await tester.pumpAndSettle();
    expect(find.text(pl.editPrinterSaved), findsNothing);
    expect(find.byType(SnackBar), findsOneWidget);
    expect(why, findsNothing);
    expect(link, findsOneWidget);
  });

  testWidgets('the camera switched elsewhere closes the sheet', (tester) async {
    await pump(tester);
    statuses.report({1: _status(active: _chamber)});
    await tester.pumpAndSettle();
    expect(why, findsNothing);
    expect(find.byType(DetectionPausedLink), findsOneWidget);
  });

  testWidgets('each way out needs its own right; the reason needs none', (
    tester,
  ) async {
    await pump(tester, mayControl: false);
    expect(back, findsNothing);
    expect(readLive, findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    await pump(tester, mayUpdate: false);
    expect(back, findsOneWidget);
    expect(readLive, findsNothing);

    await tester.pumpWidget(const SizedBox());
    await pump(tester, mayControl: false, mayUpdate: false);
    expect(back, findsNothing);
    expect(readLive, findsNothing);
    expect(why, findsOneWidget);
  });

  testWidgets('from another tab detection is asked about once', (tester) async {
    final detection = _Detection(_detects(AiDetectionClass.safe));
    await pumpPhone(
      tester,
      const Scaffold(body: DetectionPausedLink(printerId: 1)),
      overrides: [
        fakeServerProfileOverride(),
        aiDetectionRepositoryProvider.overrideWithValue(detection),
        dashboardWatchedProvider.overrideWith(_OffScreen.new),
        printerStatusesProvider.overrideWith(
          () => FixedStatuses({1: _status()}),
        ),
        fixedDashboardOverride(_roster()),
      ],
    );
    await tester.pumpAndSettle();
    expect(link, findsOneWidget);
    await tester.pump(const Duration(seconds: 30));
    expect(detection.reads, 1);
  });

  for (final scale in testTextScales) {
    testWidgets('fits at $scale', (tester) async {
      await pump(tester, scale: scale);
      expect(tester.takeException(), isNull);
      await tester.ensureVisible(readLive);
      expect(tester.getSize(readLive).height, greaterThanOrEqualTo(48));
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(tester.getSize(link).height, greaterThanOrEqualTo(48));
    });
  }
}
