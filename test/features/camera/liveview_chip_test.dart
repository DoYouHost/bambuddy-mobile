import 'dart:async';
import 'dart:io';

import 'package:bambuddy_mobile/core/api/api_exceptions.dart';
import 'package:bambuddy_mobile/core/models/liveview_camera.dart';
import 'package:bambuddy_mobile/core/models/printer.dart';
import 'package:bambuddy_mobile/core/models/printer_status.dart';
import 'package:bambuddy_mobile/core/theme/dash_theme.dart';
import 'package:bambuddy_mobile/data/printer_commands_repository.dart';
import 'package:bambuddy_mobile/data/printers_repository.dart';
import 'package:bambuddy_mobile/features/camera/camera_access.dart';
import 'package:bambuddy_mobile/features/camera/camera_pane.dart';
import 'package:bambuddy_mobile/features/camera/camera_view.dart';
import 'package:bambuddy_mobile/features/camera/liveview_bar.dart';
import 'package:bambuddy_mobile/features/dashboard/controls_providers.dart';
import 'package:bambuddy_mobile/features/dashboard/providers.dart';
import 'package:bambuddy_mobile/features/wall/wall_camera.dart';
import 'package:bambuddy_mobile/features/wall/wall_tile.dart';
import 'package:bambuddy_mobile/features/dashboard/ws_providers.dart';
import 'package:bambuddy_mobile/l10n/app_localizations.dart';
import 'package:bambuddy_mobile/providers.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http_mock_adapter/http_mock_adapter.dart';
import 'package:material_ui/material_ui.dart';

import '../../contract/sent_writes.dart';
import '../../fixtures/tiny_jpeg.dart';
import '../../helpers.dart';
import '../../helpers/counting_messenger.dart';
import '../../helpers/scripted_camera.dart';

const _chamber = LiveviewCamera.chamber;
const _birdseye = LiveviewCamera.birdseye;

const _fault = HmsError(
  code: '0x8004',
  attr: 0x03008004,
  severity: 2,
  message: 'Filament ran out',
);

PrinterStatus _status({
  LiveviewCamera? active = _chamber,
  bool connected = true,
  List<LiveviewCamera>? cameras = LiveviewCamera.values,
  List<HmsError> faults = const [],
}) => PrinterStatus(
  id: 6,
  connected: connected,
  state: 'RUNNING',
  progress: 42,
  remainingTime: 53,
  layerNum: 110,
  totalLayers: 264,
  cameras: cameras,
  activeCamera: active,
  hmsErrors: faults,
);

/// The small pictures that carry the switch: a wall tile, at the smallest size
/// the wall gives one, and the picture beside the movement buttons.
enum _Surface { tile, pane }

class _Picture extends ConsumerWidget {
  const _Picture(this.surface, this.printer);

  final _Surface surface;
  final Printer printer;

  @override
  Widget build(BuildContext context, WidgetRef ref) => switch (surface) {
    _Surface.tile => WallTile(
      camera: true,
      item: PrinterWithStatus(
        printer: printer,
        status: ref.watch(printerStatusesProvider)[6],
      ),
    ),
    _Surface.pane => const CameraPane(printerId: 6, printerName: 'H2D'),
  };
}

/// The fault, the switch and [mark] side by side inside the tile, the fault
/// still there to be read.
void _expectTopEdge(WidgetTester tester, Finder chip, Finder mark) {
  final tile = tester.getRect(find.byType(_Picture));
  final fault = tester.getRect(find.widgetWithText(DashPill, '0300_8004'));
  final target = tester.getRect(chip);
  final corner = tester.getRect(mark);
  expect(fault.left, greaterThan(tile.left));
  expect(fault.width, greaterThan(0));
  expect(fault.right, lessThanOrEqualTo(target.left + .01));
  expect(target.right, lessThanOrEqualTo(corner.left + .01));
  expect(corner.right, lessThan(tile.right));
  expect(tile.expandToInclude(target), tile);
}

FixedStatuses statusesOf(WidgetTester tester) =>
    ProviderScope.containerOf(
          tester.element(find.byType(LiveviewChip)),
        ).read(printerStatusesProvider.notifier)
        as FixedStatuses;

void main() {
  late RecordingCommands commands;
  late FixedStatuses statuses;
  setUp(() => commands = RecordingCommands());

  Future<void> pump(
    WidgetTester tester,
    _Surface surface, {
    PrinterStatus? status,
    bool external = false,
    bool refused = false,
    double scale = 1,
    Size size = const Size(253, 120),
    PrinterCommandsRepository? repo,
    bool stream = false,
    Size? window,
    Locale? locale,
  }) async {
    window == null ? usePhoneWindow(tester) : useLogicalWindow(tester, window);
    statuses = FixedStatuses({6: status ?? _status()});
    final printer = Printer(id: 6, name: 'H2D', hasExternalCamera: external);
    final picture = Center(
      child: SizedBox.fromSize(
        size: size,
        child: Builder(
          builder: (context) => Localizations.override(
            context: context,
            locale: locale,
            child: _Picture(surface, printer),
          ),
        ),
      ),
    );
    await pumpPhone(
      tester,
      Scaffold(
        body: Builder(
          builder: (context) => TextButton(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => Scaffold(body: picture)),
            ),
            child: const Text('open'),
          ),
        ),
      ),
      overrides: [
        serverProfileProvider.overrideWith(
          () => SwitchableProfile.at(fakeServerBaseUrl),
        ),
        cameraTokenProvider.overrideWith(
          (ref) => stream ? Future.value('tok') : Completer<String>().future,
        ),
        cameraAccessProvider(6).overrideWithValue(CameraAccess.allowed),
        printerCommandsRepositoryProvider.overrideWithValue(repo ?? commands),
        printerStatusesProvider.overrideWith(() => statuses),
        fixedDashboardOverride(
          DashboardState(printers: [PrinterWithStatus(printer: printer)]),
        ),
        if (refused)
          controlRefusedProvider(
            ControlPermission.control,
          ).overrideWithValue(true),
      ],
      builder: (context, child) =>
          CountingMessenger(child: textScaled(scale)(context, child)),
    );
    await tester.tap(find.text('open'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
  }

  // The camera's spinner never settles.
  Future<void> settle(WidgetTester tester) async {
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
  }

  Future<void> leave(WidgetTester tester) async {
    await tester.binding.handlePopRoute();
    await settle(tester);
  }

  final chip = byLogId('camera.switch_chip');

  for (final surface in _Surface.values) {
    group(surface.name, () {
      testWidgets('names the live camera; a tap switches to the other one and '
          'back', (tester) async {
        await pump(tester, surface);
        expect(find.text(pl.liveviewChamber), findsOneWidget);

        await tester.tap(chip);
        await settle(tester);
        expect(commands.calls, ['liveview:6:birdseye']);
        expect(find.text(pl.liveviewSwitched('BirdsEye')), findsOneWidget);
        expect(find.text('BirdsEye'), findsOneWidget);
        expect(find.byType(CameraView), findsNothing);

        await tester.tap(chip);
        await settle(tester);
        expect(commands.calls.last, 'liveview:6:chamber');
      });

      testWidgets('while it runs it names the camera to come, and taps neither '
          'send nor open anything', (tester) async {
        final held = commands.gate = Completer<void>();
        await pump(tester, surface);
        await tester.tap(chip);
        await tester.pump();
        expect(find.text('BirdsEye'), findsOneWidget);

        await tester.tap(chip);
        await tester.pump(const Duration(seconds: 1));
        expect(commands.calls, hasLength(1));
        expect(find.byType(CameraView), findsNothing);
        held.complete();
        await settle(tester);
      });

      testWidgets('a refusal is said and the old camera named again', (
        tester,
      ) async {
        commands.error = const ApiException(
          AppErrorCode.badResponse,
          statusCode: 400,
        );
        await pump(tester, surface);
        await tester.tap(chip);
        await settle(tester);
        expect(find.byType(SnackBar), findsOneWidget);
        expect(find.text(pl.liveviewChamber), findsOneWidget);
      });

      testWidgets('a refusal is said after the picture was left', (
        tester,
      ) async {
        final held = commands.gate = Completer<void>();
        await pump(tester, surface);
        await tester.tap(chip);
        await tester.pump();
        await leave(tester);
        expect(find.byType(LiveviewChip), findsNothing);

        commands.error = const ApiException(
          AppErrorCode.badResponse,
          statusCode: 400,
        );
        held.complete();
        await settle(tester);
        expect(find.byType(SnackBar), findsOneWidget);
      });

      testWidgets('a session that may not control reads the name only', (
        tester,
      ) async {
        await pump(tester, surface, refused: true);
        expect(chip, findsNothing);
        expect(find.text(pl.liveviewChamber), findsOneWidget);
      });

      testWidgets('a live camera this build does not know: the switch stays', (
        tester,
      ) async {
        await pump(tester, surface, status: _status(active: null));
        expect(find.text(pl.cameraTooltip), findsOneWidget);
        await tester.tap(chip);
        await settle(tester);
        expect(commands.calls, ['liveview:6:chamber']);
      });

      testWidgets('it is a button that says what it does', (tester) async {
        final handle = tester.ensureSemantics();
        await pump(tester, surface);
        expect(
          tester.getSemantics(
            find.bySemanticsLabel(pl.aiDetectionSwitchBack('BirdsEye')),
          ),
          isSemantics(
            isButton: true,
            hasTapAction: true,
            value: pl.liveviewNow(pl.liveviewChamber),
          ),
        );
        handle.dispose();
      });

      testWidgets('the write it sends is the full screen\'s', (tester) async {
        final dio = testDio();
        mockServer(dio).onPost(
          '/api/v1/printers/6/camera/liveview',
          (server) => server.reply(200, {'active_camera': 'birdseye'}),
          data: Matchers.any,
          queryParameters: {'camera': 'birdseye'},
        );
        final log = captureRequests(dio);
        await pump(tester, surface, repo: PrinterCommandsRepository(dio));
        await tester.tap(chip);
        await settle(tester);
        // Replayed by `liveview_camera_contract_test.dart`.
        expectSentAsRecorded('liveview_switch', writesOf(log.requests));
      });

      for (final (name, status, external) in [
        ('an older server', _status(cameras: null, active: null), false),
        ('one camera', _status(cameras: const [_chamber]), false),
        ('an external camera', _status(), true),
        ('an offline printer', _status(connected: false), false),
      ]) {
        testWidgets('$name: no label', (tester) async {
          await pump(tester, surface, status: status, external: external);
          expect(chip, findsNothing);
          expect(find.text(pl.liveviewChamber), findsNothing);
        });
      }

      for (final (scale, active, l10n) in [
        for (final scale in [1.0, ...testTextScales]) ...[
          (scale, _birdseye, pl),
          // The longest name of a camera in any language.
          (scale, _chamber, lookupAppLocalizations(const Locale('es'))),
        ],
      ]) {
        final name = liveviewCameraName(l10n, active);
        testWidgets('$name fits at $scale, beside "live paused" or a fault', (
          tester,
        ) async {
          final previous = HttpOverrides.current;
          HttpOverrides.global = ScriptedCamera()
            ..stream = 503
            ..snapshot = 404;
          addTearDown(() => HttpOverrides.global = previous);
          await pump(
            tester,
            surface,
            // The narrowest tile of a wall that scrolls (`wallColumns`).
            size: Size(214 * scale, 120 * scale),
            window: landscapeRedmi,
            scale: scale,
            status: _status(active: active),
            stream: true,
            locale: Locale(l10n.localeName),
          );
          await settle(tester);
          expect(tester.takeException(), isNull);

          final picture = tester.getRect(find.byType(_Picture));
          final target = tester.getRect(chip);
          expect(target.height, greaterThanOrEqualTo(48));
          expect(target.width, greaterThanOrEqualTo(48));
          expect(picture.expandToInclude(target), picture);
          expect(
            tester
                .getRect(find.descendant(of: chip, matching: find.byType(Icon)))
                .right,
            lessThan(
              tester
                  .getRect(find.widgetWithText(DashPill, l10n.wallLivePaused))
                  .left,
            ),
          );
          // The tile's own caption stays readable under it.
          if (surface == _Surface.tile) {
            expect(
              tester.getRect(find.text(name)).bottom,
              lessThanOrEqualTo(tester.getRect(find.text('H2D')).top),
            );
          }

          statuses.report({
            6: _status(active: active, faults: const [_fault]),
          });
          await settle(tester);
          expect(tester.takeException(), isNull);
          if (surface == _Surface.tile) {
            _expectTopEdge(
              tester,
              chip,
              find.byIcon(Icons.pause_circle_outline_rounded),
            );
            expect(
              tester.getRect(chip).top,
              target.top,
              reason: 'not over the caption',
            );
          }
          await leave(tester);
        });
      }
    });
  }

  for (final surface in _Surface.values) {
    for (final (name, away) in [
      ('offline', _status(active: _birdseye, connected: false)),
      (
        'listing one camera',
        _status(active: _birdseye, cameras: const [_birdseye]),
      ),
    ]) {
      testWidgets('${surface.name}: a switch made with the printer briefly '
          '$name is still news', (tester) async {
        await pump(tester, surface);
        statuses.report({6: away});
        await tester.pump(const Duration(milliseconds: 100));
        statuses.report({6: _status(active: _birdseye)});
        await settle(tester);
        expect(
          find.text(pl.liveviewChangedElsewhere('BirdsEye')),
          findsOneWidget,
        );
      });
    }

    testWidgets('${surface.name}: switched back elsewhere after our own '
        'switch is news', (tester) async {
      await pump(tester, surface, status: _status(active: _birdseye));
      // Told once already, which must not silence it below.
      statuses.report({6: _status()});
      await settle(tester);
      ScaffoldMessenger.of(tester.element(chip)).clearSnackBars();
      await settle(tester);
      await tester.tap(chip);
      await settle(tester);
      statuses.report({6: _status(active: _birdseye)});
      await settle(tester);
      statuses.report({6: _status()});
      await settle(tester);
      expect(
        find.text(pl.liveviewChangedElsewhere(pl.liveviewChamber)),
        findsOneWidget,
      );
    });

    testWidgets('${surface.name}: switched while nobody looked, then back in '
        'view, is news', (tester) async {
      await pump(tester, surface, status: _status(active: _birdseye));
      // Told once already, which must not silence it below.
      statuses.report({6: _status()});
      await settle(tester);
      ScaffoldMessenger.of(tester.element(chip)).clearSnackBars();
      await settle(tester);
      await leave(tester);
      statuses.report({6: _status(active: _birdseye)});
      await tester.tap(find.text('open'));
      await settle(tester);
      expect(find.byType(SnackBar), findsNothing);
      statuses.report({6: _status()});
      await settle(tester);
      expect(
        find.text(pl.liveviewChangedElsewhere(pl.liveviewChamber)),
        findsOneWidget,
      );
    });
  }

  // Tiles `wallColumns` gives: ten printers on a phone, a small phone with the
  // panel open, a split screen, large text on a foldable.
  for (final (size, scale) in [
    (const Size(192, 122), 1.0),
    (const Size(150, 163), testTextScales.first),
    (const Size(128, 146), 1.0),
    (const Size(248, 283), testTextScales.last),
  ]) {
    testWidgets('a $size tile at $scale holds the switch', (tester) async {
      final previous = HttpOverrides.current;
      HttpOverrides.global = ScriptedCamera()
        ..stream = 503
        ..snapshot = 404;
      addTearDown(() => HttpOverrides.global = previous);
      await pump(
        tester,
        _Surface.tile,
        size: size,
        scale: scale,
        status: _status(active: _birdseye),
        stream: true,
      );
      await settle(tester);
      expect(tester.takeException(), isNull);
      final tile = tester.getRect(find.byType(_Picture));
      final target = tester.getRect(chip);
      expect(target.width, greaterThanOrEqualTo(48));
      expect(target.height, greaterThanOrEqualTo(48));
      expect(tile.expandToInclude(target), tile);
      expect(
        target.right,
        lessThan(
          tester.getRect(find.widgetWithText(DashPill, pl.wallLivePaused)).left,
        ),
      );
      // Narrower, or at large text, the name is cut short.
      if (size.width == 192) {
        expect(
          tester
              .renderObject<RenderParagraph>(find.text('BirdsEye'))
              .didExceedMaxLines,
          isFalse,
        );
      }
      await leave(tester);
    });
  }

  group('a fault, the name and a mark of the camera on one top edge', () {
    late ScriptedCamera server;
    setUp(() {
      final previous = HttpOverrides.current;
      HttpOverrides.global = server = ScriptedCamera()
        ..stream = 503
        ..snapshot = 404;
      addTearDown(() => HttpOverrides.global = previous);
    });
    final paused = find.byIcon(Icons.pause_circle_outline_rounded);
    final faulty = _status(active: _birdseye, faults: const [_fault]);

    /// Until the snapshot is answered: it is asked for on a real client.
    Future<void> untilPaused(WidgetTester tester) async {
      final marker = find.byWidgetPredicate(
        (w) => w is Icon && w.icon == Icons.pause_circle_outline_rounded,
      );
      bool said() =>
          marker.evaluate().isNotEmpty &&
          find.byType(CameraRetryingBadge).evaluate().isEmpty;
      for (var i = 0; i < 100 && !said(); i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 20)),
        );
        await tester.pump();
      }
      expect(said(), isTrue);
      await settle(tester);
    }

    Future<void> leaveAppAndReturn(WidgetTester tester) async {
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      await tester.pump();
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    }

    /// A stream left open has a timer that outlives the test.
    Future<void> hangUp(WidgetTester tester) async {
      await tester.pumpWidget(const SizedBox());
      await tester.runAsync(() async {
        unawaited(server.attempts.last.close());
        await Future<void>.delayed(const Duration(milliseconds: 20));
      });
      await tester.pump();
    }

    for (final (size, scale, named) in [
      (const Size(128, 146), 1.0, false),
      (const Size(192, 122), 1.0, false),
      (const Size(270, 120), 1.0, true),
      (const Size(150, 163), testTextScales.first, false),
      (const Size(213, 130), testTextScales.first, false),
      (const Size(340, 200), testTextScales.first, true),
      (const Size(248, 283), testTextScales.last, false),
      (const Size(460, 260), testTextScales.last, true),
    ]) {
      testWidgets('a paused $size tile at $scale ${named ? 'keeps' : 'drops'} '
          'the name', (tester) async {
        final handle = tester.ensureSemantics();
        await pump(
          tester,
          _Surface.tile,
          size: size,
          window: landscapeRedmi,
          scale: scale,
          status: faulty,
          stream: true,
        );
        await untilPaused(tester);
        expect(tester.takeException(), isNull);
        _expectTopEdge(tester, chip, paused);
        final name = find.text('BirdsEye');
        expect(name, named ? findsOneWidget : findsNothing);
        if (named) {
          expect(
            tester.renderObject<RenderParagraph>(name).didExceedMaxLines,
            isFalse,
          );
        }
        // Nothing seen is lost to a screen reader.
        expect(find.text(pl.wallLivePaused), findsNothing);
        expect(
          find.bySemanticsLabel(RegExp(pl.wallLivePaused)),
          findsOneWidget,
        );
        expect(
          tester.getSemantics(chip),
          isSemantics(
            isButton: true,
            hasTapAction: true,
            value: pl.liveviewNow('BirdsEye'),
          ),
        );
        await tester.tap(chip);
        await settle(tester);
        expect(commands.calls, hasLength(1));
        await leave(tester);
        handle.dispose();
      });
    }

    testWidgets('the fault gone, the marker says it in words again', (
      tester,
    ) async {
      await pump(
        tester,
        _Surface.tile,
        size: const Size(192, 122),
        status: faulty,
        stream: true,
      );
      await untilPaused(tester);
      expect(find.text('BirdsEye'), findsNothing);
      statuses.report({6: _status(active: _birdseye, faults: const [])});
      await settle(tester);
      expect(find.text('BirdsEye'), findsOneWidget);
      expect(find.text(pl.wallLivePaused), findsOneWidget);
      await leave(tester);
    });

    testWidgets('a fault that comes while the stream is asked for again finds '
        'the marker out of its way', (tester) async {
      final marked = _status(active: _birdseye);
      await pump(
        tester,
        _Surface.tile,
        size: const Size(192, 122),
        status: marked,
        stream: true,
      );
      await untilPaused(tester);
      expect(find.text(pl.wallLivePaused), findsOneWidget);

      // Back from another app: the stream is asked for again, and until it
      // answers the last marker is what the tile holds.
      server.stream = 200;
      final asked = server.attempts.length;
      await leaveAppAndReturn(tester);
      await settle(tester);
      expect(server.attempts.length, greaterThan(asked));
      statuses.report({6: faulty});
      await settle(tester);
      expect(find.text(pl.wallLivePaused), findsNothing);
      _expectTopEdge(tester, chip, paused);

      statuses.report({6: _status(active: _birdseye, faults: const [])});
      await settle(tester);
      expect(find.text(pl.wallLivePaused), findsOneWidget);
      await hangUp(tester);
    });

    testWidgets('a spinner gone while the marker still fades leaves it its '
        'room', (tester) async {
      await pump(
        tester,
        _Surface.tile,
        size: const Size(192, 122),
        status: faulty,
        stream: true,
      );
      await untilPaused(tester);
      server.stream = 200;
      final asked = server.attempts.length;
      await tester.pump(WallCamera.restreamAfter);
      await tester.pump();
      await tester.pump();
      expect(server.attempts.length, greaterThan(asked));
      // The picture is back and the marker fades; the stream drops again and
      // the app is left and returned to before it is gone.
      server.attempts.last.add(tinyJpeg());
      await tester.pump();
      await tester.pump();
      await tester.runAsync(() async {
        server.attempts.last.addError(const SocketException('gone'));
        await Future<void>.delayed(const Duration(milliseconds: 20));
      });
      await tester.pump();
      await tester.pump();
      expect(find.byType(CameraRetryingBadge), findsOneWidget);
      expect(paused, findsOneWidget);
      await leaveAppAndReturn(tester);
      await tester.pump();
      await tester.pump();
      expect(find.byType(CameraRetryingBadge), findsNothing);
      _expectTopEdge(tester, chip, paused);
      await hangUp(tester);
    });

    testWidgets('a fault never overlaps the marker, not for one frame', (
      tester,
    ) async {
      await pump(
        tester,
        _Surface.tile,
        size: const Size(192, 122),
        status: _status(active: _birdseye),
        stream: true,
      );
      await untilPaused(tester);
      statuses.report({6: faulty});
      await tester.pump();
      _expectTopEdge(tester, chip, paused);
      await leave(tester);
    });

    testWidgets('a stream being retried keeps its spinner clear, and the name '
        'returns with the picture', (tester) async {
      server.stream = 200;
      await pump(
        tester,
        _Surface.tile,
        size: const Size(192, 122),
        status: faulty,
        stream: true,
      );
      server.attempts.last.add(tinyJpeg());
      await settle(tester);
      expect(find.text('BirdsEye'), findsOneWidget);

      final dropped = server.attempts.last;
      await tester.runAsync(() async {
        dropped.addError(const SocketException('gone'));
        await Future<void>.delayed(const Duration(milliseconds: 20));
      });
      await tester.pump();
      await tester.pump();
      final spinner = find.byType(CameraRetryingBadge);
      expect(spinner, findsOneWidget);
      expect(find.text('BirdsEye'), findsNothing);
      _expectTopEdge(
        tester,
        chip,
        find.descendant(
          of: spinner,
          matching: find.byType(CircularProgressIndicator),
        ),
      );

      for (var i = 0; i < 40 && identical(server.attempts.last, dropped); i++) {
        await tester.pump(const Duration(seconds: 1));
      }
      server.attempts.last.add(tinyJpeg());
      await settle(tester);
      expect(spinner, findsNothing);
      expect(find.text('BirdsEye'), findsOneWidget);
      await hangUp(tester);
    });

    testWidgets('without control the name is cut short, never dropped', (
      tester,
    ) async {
      await pump(
        tester,
        _Surface.tile,
        size: const Size(192, 122),
        refused: true,
        status: faulty,
        stream: true,
      );
      await untilPaused(tester);
      expect(tester.takeException(), isNull);
      expect(find.text('BirdsEye'), findsOneWidget);
      _expectTopEdge(tester, find.text('BirdsEye'), paused);
      await leave(tester);
    });

    testWidgets('one camera: the fault is beside the words', (tester) async {
      await pump(
        tester,
        _Surface.tile,
        status: _status(cameras: const [_chamber], faults: const [_fault]),
        stream: true,
      );
      await untilPaused(tester);
      expect(find.text(pl.wallLivePaused), findsOneWidget);
      await leave(tester);
    });
  });

  testWidgets('another printer in the same place is not a switch', (
    tester,
  ) async {
    final id = ValueNotifier(6);
    addTearDown(id.dispose);
    usePhoneWindow(tester);
    await pumpPhone(
      tester,
      Scaffold(
        body: ValueListenableBuilder(
          valueListenable: id,
          builder: (_, id, _) => LiveviewChip(printerId: id),
        ),
      ),
      overrides: [
        fakeServerProfileOverride(),
        printerStatusesProvider.overrideWith(
          () => FixedStatuses({6: _status(), 7: _status(active: _birdseye)}),
        ),
        fixedDashboardOverride(const DashboardState(printers: [])),
      ],
    );
    expect(find.text(pl.liveviewChamber), findsOneWidget);
    id.value = 7;
    await settle(tester);
    // Any news of the printer, its camera as it was.
    statusesOf(tester).report({
      6: _status(),
      7: _status(active: _birdseye, faults: const [_fault]),
    });
    await settle(tester);
    expect(find.text('BirdsEye'), findsOneWidget);
    expect(find.byType(SnackBar), findsNothing);
  });

  testWidgets('a tile is read from the top: fault, then name', (tester) async {
    final handle = tester.ensureSemantics();
    await pump(tester, _Surface.tile, status: _status(faults: const [_fault]));
    expect(
      find.bySemanticsLabel(RegExp(r'0300_8004[\s\S]*H2D')),
      findsOneWidget,
    );
    handle.dispose();
  });

  for (final (name, external, cameras) in [
    ('an external camera\'s printer', true, LiveviewCamera.values),
    ('a printer listing one camera at a time', false, null),
  ]) {
    testWidgets('$name says nothing of a change', (tester) async {
      PrinterStatus live(LiveviewCamera camera) =>
          _status(active: camera, cameras: cameras ?? [camera]);
      await pump(
        tester,
        _Surface.pane,
        external: external,
        status: live(_chamber),
      );
      for (final camera in [_birdseye, _chamber]) {
        statuses.report({6: live(camera)});
        await settle(tester);
      }
      expect(find.byType(SnackBar), findsNothing);
    });
  }

  testWidgets('the same printer id on another server is not a switch', (
    tester,
  ) async {
    await pump(tester, _Surface.pane);
    final profile =
        ProviderScope.containerOf(
              tester.element(find.byType(LiveviewChip)),
            ).read(serverProfileProvider.notifier)
            as SwitchableProfile;
    profile.moveTo('http://b.lan');
    await settle(tester);
    statuses.report({6: _status(active: _birdseye)});
    await settle(tester);
    expect(find.text('BirdsEye'), findsOneWidget);
    expect(find.byType(SnackBar), findsNothing);
    // One made there is still told.
    statuses.report({6: _status()});
    await settle(tester);
    expect(
      find.text(pl.liveviewChangedElsewhere(pl.liveviewChamber)),
      findsOneWidget,
    );
  });

  testWidgets('a switch under way is a disabled button to a screen reader', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    final held = commands.gate = Completer<void>();
    await pump(tester, _Surface.pane);
    await tester.tap(chip);
    await tester.pump();
    expect(
      tester.getSemantics(
        find.bySemanticsLabel(pl.liveviewSwitching('BirdsEye')),
      ),
      isSemantics(
        isButton: true,
        hasEnabledState: true,
        isEnabled: false,
        hasTapAction: false,
        isLiveRegion: true,
      ),
    );
    held.complete();
    await settle(tester);
    handle.dispose();
  });

  testWidgets('no name to show leaves a fault its full size too', (
    tester,
  ) async {
    await pump(
      tester,
      _Surface.tile,
      size: const Size(192, 122),
      refused: true,
      status: _status(active: null, faults: const [_fault]),
    );
    final pill = find.widgetWithText(DashPill, '0300_8004');
    expect(
      tester.getRect(pill).width,
      closeTo(tester.getSize(pill).width, .01),
    );
  });

  testWidgets('one camera leaves a fault its full size', (tester) async {
    await pump(
      tester,
      _Surface.tile,
      size: const Size(214, 120),
      status: _status(cameras: const [_chamber], faults: const [_fault]),
    );
    final pill = find.widgetWithText(DashPill, '0300_8004');
    expect(
      tester.getRect(pill).width,
      closeTo(tester.getSize(pill).width, .01),
    );
  });

  testWidgets('without control a tap on the name opens the tile\'s camera', (
    tester,
  ) async {
    await pump(tester, _Surface.tile, refused: true);
    await tester.tap(find.text(pl.liveviewChamber));
    await settle(tester);
    expect(find.byType(CameraView), findsOneWidget);
  });

  group('the full screen over the picture it was opened from', () {
    for (final surface in _Surface.values) {
      Future<void> openFull(WidgetTester tester) async {
        await pump(tester, surface);
        if (surface == _Surface.tile) {
          await tester.tapAt(
            tester.getBottomLeft(byLogId('wall.tile')) + const Offset(20, -20),
          );
        } else {
          await tester.tap(byLogId('camera.enlarge'));
        }
        await settle(tester);
        expect(find.byType(CameraView), findsOneWidget);
        snacksShown = 0;
      }

      /// Lets what is on screen go, so that a snack seen later is a new one.
      Future<void> outlast(WidgetTester tester) async {
        for (var i = 0; i < 12; i++) {
          await tester.pump(const Duration(seconds: 1));
        }
        expect(find.byType(SnackBar), findsNothing);
      }

      testWidgets('${surface.name}: a switch made there is not told again '
          'underneath', (tester) async {
        await openFull(tester);
        await tester.tap(
          find.descendant(
            of: byLogId('camera.switch'),
            matching: find.text('BirdsEye'),
          ),
        );
        await settle(tester);
        statuses.report({6: _status(active: _birdseye)});
        expect(find.text(pl.liveviewSwitched('BirdsEye')), findsOneWidget);
        await outlast(tester);

        await leave(tester);
        expect(snacksShown, 1);
        expect(find.text('BirdsEye'), findsOneWidget);
      });

      testWidgets('${surface.name}: one made elsewhere is told once', (
        tester,
      ) async {
        await openFull(tester);
        statuses.report({6: _status(active: _birdseye)});
        await settle(tester);
        expect(
          find.text(pl.liveviewChangedElsewhere('BirdsEye')),
          findsOneWidget,
        );
        await outlast(tester);

        await leave(tester);
        expect(snacksShown, 1);
        // And the next one is news again.
        statuses.report({6: _status()});
        await settle(tester);
        expect(
          find.text(pl.liveviewChangedElsewhere(pl.liveviewChamber)),
          findsOneWidget,
        );
      });
    }
  });
}
