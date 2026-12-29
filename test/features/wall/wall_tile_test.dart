import 'dart:io';

import 'package:bambuddy_mobile/core/models/printer.dart';
import 'package:bambuddy_mobile/core/models/printer_status.dart';
import 'package:bambuddy_mobile/core/theme/dash_theme.dart';
import 'package:bambuddy_mobile/data/printers_repository.dart';
import 'package:bambuddy_mobile/features/camera/camera_access.dart';
import 'package:bambuddy_mobile/features/camera/camera_view.dart';
import 'package:bambuddy_mobile/features/wall/wall_camera.dart';
import 'package:bambuddy_mobile/features/wall/wall_halo.dart';
import 'package:bambuddy_mobile/features/wall/wall_tile.dart';
import 'package:bambuddy_mobile/providers.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers.dart';
import '../../helpers/scripted_camera.dart';
import '../controller/controller_harness.dart' show rolling, rollingChars;

const _printer = Printer(id: 1, name: 'X1C-01');

/// Whether the account may watch the camera, which a test flips under a tile.
class _Access extends Notifier<CameraAccess> {
  @override
  CameraAccess build() => CameraAccess.notOwnPrint;

  void allow() => state = CameraAccess.allowed;
}

final _accessProvider = NotifierProvider<_Access, CameraAccess>(_Access.new);

final _server = ScriptedCamera();

/// Scripts the camera server's answers for the rest of the test.
ScriptedCamera _serve({required int stream, int snapshot = 404}) {
  final previous = HttpOverrides.current;
  HttpOverrides.global = _server
    ..stream = stream
    ..snapshot = snapshot
    ..urls.clear();
  addTearDown(() => HttpOverrides.global = previous);
  return _server;
}

const _printing = PrinterStatus(
  id: 1,
  connected: true,
  state: 'RUNNING',
  progress: 64,
  remainingTime: 72,
  layerNum: 142,
  totalLayers: 220,
);

/// A fault the card would list: it carries a message, and a numeric code whose
/// short form is `0300_8004`.
const _fault = HmsError(
  code: '0x8004',
  attr: 0x03008004,
  severity: 2,
  message: 'Filament ran out',
);

Future<void> pumpTile(
  WidgetTester tester,
  PrinterStatus? status, {
  Size size = const Size(260, 170),
  Printer printer = _printer,
  bool camera = false,
  double textScale = 1,
}) => pumpPhone(
  tester,
  Center(
    child: SizedBox.fromSize(
      size: size,
      child: WallTile(
        item: PrinterWithStatus(printer: printer, status: status),
        camera: camera,
      ),
    ),
  ),
  overrides: [
    fakeServerProfileOverride(),
    inertStatusesOverride,
    cameraTokenProvider.overrideWith((ref) async => 'tok'),
  ],
  builder: textScaled(textScale),
);

void main() {
  for (final scale in testTextScales) {
    testWidgets('a printing tile keeps its caption inside it at text $scale', (
      tester,
    ) async {
      await pumpTile(tester, _printing, textScale: scale, camera: true);

      expect(tester.takeException(), isNull);
      final tile = tester.getRect(find.byType(WallTile));
      final name = tester.getRect(find.text('X1C-01'));
      expect(name.top, greaterThanOrEqualTo(tile.top));
      expect(name.right, lessThanOrEqualTo(tile.right));
      expect(
        tester.getRect(find.text('RUNNING')).right,
        lessThanOrEqualTo(tile.right),
      );
    });
  }

  testWidgets('a print shows its state, percent, time left and layer', (
    tester,
  ) async {
    await pumpTile(tester, _printing);

    expect(find.text('X1C-01'), findsOneWidget);
    expect(find.text('RUNNING'), findsOneWidget);
    expect(find.text('64%'), findsOneWidget);
    expect(find.text('L 142/220'), findsOneWidget);
    expect(find.text(pl.durationHoursMinutes(1, 12)), findsOneWidget);
  });

  testWidgets('a paused print keeps its progress', (tester) async {
    await pumpTile(
      tester,
      const PrinterStatus(
        id: 1,
        connected: true,
        state: 'PAUSE',
        progress: 18,
        remainingTime: 220,
        layerNum: 31,
        totalLayers: 190,
      ),
    );

    expect(find.text('PAUSE'), findsOneWidget);
    expect(find.text('18%'), findsOneWidget);
  });

  testWidgets('an idle printer shows its state and no print', (tester) async {
    await pumpTile(
      tester,
      const PrinterStatus(id: 1, connected: true, state: 'IDLE'),
    );

    expect(find.text('IDLE'), findsOneWidget);
    expect(find.textContaining('%'), findsNothing);
    expect(find.textContaining('L '), findsNothing);
  });

  testWidgets('a fault names its code on the tile', (tester) async {
    await pumpTile(
      tester,
      const PrinterStatus(
        id: 1,
        connected: true,
        state: 'PAUSE',
        progress: 18,
        remainingTime: 220,
        hmsErrors: [_fault],
      ),
    );

    expect(find.text('0300_8004'), findsOneWidget);
  });

  testWidgets('a printer the server cannot reach reads offline', (
    tester,
  ) async {
    await pumpTile(
      tester,
      const PrinterStatus(
        id: 1,
        connected: false,
        state: 'RUNNING',
        progress: 64,
        remainingTime: 72,
        hmsErrors: [_fault],
      ),
    );

    expect(find.text(pl.statusOffline), findsOneWidget);
    expect(find.text('64%'), findsNothing, reason: 'the last frame is stale');
    expect(find.text('0300_8004'), findsNothing);
    expect(find.byIcon(Icons.cloud_off_rounded), findsOneWidget);
  });

  testWidgets(
    'a connected printer with no state reads online, as on the card',
    (tester) async {
      await pumpTile(tester, const PrinterStatus(id: 1, connected: true));

      expect(find.text('ONLINE'), findsOneWidget);
    },
  );

  testWidgets('a printer with no status yet reads offline too', (tester) async {
    await pumpTile(tester, null);

    expect(find.text(pl.statusOffline), findsOneWidget);
  });

  testWidgets('a disconnect is believed only after the card\'s 15 s', (
    tester,
  ) async {
    await pumpTile(tester, _printing);
    await pumpTile(
      tester,
      const PrinterStatus(id: 1, connected: false, state: 'RUNNING'),
    );
    expect(find.text(pl.statusOffline), findsNothing);

    await tester.pump(const Duration(seconds: 15));
    expect(find.text(pl.statusOffline), findsOneWidget);
  });

  testWidgets('a long name and a fault fit the smallest tile', (tester) async {
    await pumpTile(
      tester,
      const PrinterStatus(
        id: 1,
        connected: true,
        state: 'RUNNING',
        progress: 64,
        remainingTime: 72,
        layerNum: 142,
        totalLayers: 220,
        hmsErrors: [_fault],
      ),
      size: const Size(200, 120),
      printer: const Printer(id: 1, name: 'Bambu Lab X1-Carbon Combo, shelf 3'),
    );

    expect(tester.takeException(), isNull);
  });

  testWidgets('a print that reads no layers shows no L 0/0', (tester) async {
    await pumpTile(
      tester,
      const PrinterStatus(
        id: 1,
        connected: true,
        state: 'RUNNING',
        progress: 12,
        layerNum: 0,
        totalLayers: 0,
      ),
    );
    await tester.pump();

    expect(find.text('L 0/0'), findsNothing);
    expect(find.text('12%'), findsOneWidget);
  });

  group('a machine with no camera set up', () {
    Printer klipper({bool camera = false}) => Printer.fromJson({
      'id': 1,
      'name': 'X1C-01',
      'provider': 'klipper',
      if (camera) ...{
        'external_camera_enabled': true,
        'external_camera_url': 'http://cam.local/stream',
      },
    });

    testWidgets('gets the tile without a picture, camera wall or not', (
      tester,
    ) async {
      await pumpTile(tester, _printing, camera: true, printer: klipper());
      await tester.pump();

      expect(find.byType(WallCamera), findsNothing);
      expect(find.text('X1C-01'), findsOneWidget);
      expect(find.text('64%'), findsOneWidget);
    });

    testWidgets('gets its picture once one is set up', (tester) async {
      await pumpTile(
        tester,
        _printing,
        camera: true,
        printer: klipper(camera: true),
      );
      await tester.pump();

      expect(find.byType(WallCamera), findsOneWidget);
    });
  });

  group('with a camera', () {
    testWidgets('keeps the status on the picture, without the big percent', (
      tester,
    ) async {
      await pumpTile(tester, _printing, camera: true);
      await tester.pump();

      expect(byLogId('wall.tile'), findsOneWidget);
      expect(find.text('X1C-01'), findsOneWidget);
      expect(find.text('RUNNING'), findsOneWidget);
      expect(find.text('L 142/220'), findsOneWidget);
      expect(find.text('64%'), findsNothing);
    });

    testWidgets('a busy camera shows its snapshot under a marker', (
      tester,
    ) async {
      // 503 is the server's answer while the camera is busy: a status, which
      // the stream's own backoff does not retry.
      _serve(stream: 503, snapshot: 200);

      await pumpTile(tester, _printing, camera: true);
      await tester.pump();
      await tester.pump();
      // The decode runs on a real thread, so a fixed wait is too short on a
      // loaded machine (a parallel run): wait until it lands, with a ceiling.
      for (var i = 0; i < 100; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 50)),
        );
        await tester.pump();
        if (find.byType(RawImage).evaluate().isNotEmpty &&
            tester.widget<RawImage>(find.byType(RawImage).first).image !=
                null) {
          break;
        }
      }

      expect(find.text(pl.wallLivePaused), findsOneWidget);
      final shot = tester.widget<RawImage>(find.byType(RawImage).first);
      expect(shot.image, isNotNull, reason: 'the snapshot was decoded');
    });

    testWidgets('drops a snapshot cached at the old width when the tile '
        'resizes', (tester) async {
      _serve(stream: 503, snapshot: 200);
      final cache = PaintingBinding.instance.imageCache..clear();
      int held() =>
          cache.currentSize + cache.liveImageCount + cache.pendingImageCount;
      Future<void> showAt(Size size) async {
        await pumpTile(tester, _printing, camera: true, size: size);
        await tester.pump();
        await tester.pump();
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 100)),
        );
        await tester.pump();
      }

      await showAt(const Size(260, 170));
      expect(held(), greaterThan(0), reason: 'nothing was cached to evict');

      // The wall re-flowing its grid, or the phone turned.
      await showAt(const Size(320, 200));
      await tester.pumpWidget(const SizedBox());
      await tester.pump();

      expect(held(), 0);
    });

    testWidgets('drops a snapshot cached under the old token on a re-mint', (
      tester,
    ) async {
      _serve(stream: 503, snapshot: 200);
      final cache = PaintingBinding.instance.imageCache..clear();
      int held() =>
          cache.currentSize + cache.liveImageCount + cache.pendingImageCount;
      var mints = 0;
      Future<void> settleShot() async {
        await tester.pump();
        await tester.pump();
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 100)),
        );
        await tester.pump();
      }

      await pumpPhone(
        tester,
        Center(
          child: SizedBox(
            width: 260,
            height: 170,
            child: WallTile(
              item: PrinterWithStatus(printer: _printer, status: _printing),
              camera: true,
            ),
          ),
        ),
        overrides: [
          fakeServerProfileOverride(),
          inertStatusesOverride,
          cameraTokenProvider.overrideWith((ref) async => 'tok${++mints}'),
        ],
      );
      await settleShot();
      expect(held(), greaterThan(0), reason: 'nothing was cached to evict');

      ProviderScope.containerOf(
        tester.element(find.byType(WallTile)),
      ).invalidate(cameraTokenProvider);
      await settleShot();
      expect(mints, 2);
      await tester.pumpWidget(const SizedBox());
      await tester.pump();

      expect(held(), 0);
    });

    testWidgets('a snapshot for a tile not laid out yet still decodes', (
      tester,
    ) async {
      _serve(stream: 503, snapshot: 200);

      // A zero width is what a box measures before layout, and `ResizeImage`
      // with it fails `TargetImageSize`'s assert.
      await pumpPhone(
        tester,
        const SizedBox(
          width: 260,
          height: 170,
          child: WallCamera(printerId: 1, cacheWidth: 0),
        ),
        overrides: [
          fakeServerProfileOverride(),
          inertStatusesOverride,
          cameraTokenProvider.overrideWith((ref) async => 'tok'),
        ],
      );
      await tester.pump();
      await tester.pump();
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 100)),
      );
      await tester.pump();

      final shot = tester.widget<RawImage>(find.byType(RawImage).first);
      expect(shot.image, isNotNull, reason: 'the snapshot was decoded');
    });

    testWidgets('asks for a refused stream again after a minute', (
      tester,
    ) async {
      final server = _serve(stream: 503);
      int streams() =>
          server.urls.where((u) => u.path.endsWith('/stream')).length;

      await pumpTile(tester, _printing, camera: true);
      await tester.pump();
      await tester.pump();
      expect(streams(), 1);

      await tester.pump(WallCamera.restreamAfter);
      await tester.pump();
      expect(streams(), 2);
    });

    testWidgets('a snapshot refused with 401 has the token minted again', (
      tester,
    ) async {
      _serve(stream: 404, snapshot: 401);
      var mints = 0;
      // The server takes the fresh token, as it would an expired one's
      // replacement: a 401 for every token ends in a chain of re-mints, which
      // is nothing a real server does.
      Future<String> mint() async {
        final n = ++mints;
        if (n == 2) _server.snapshot = 200;
        return 'tok$n';
      }

      await pumpPhone(
        tester,
        Center(
          child: SizedBox(
            width: 260,
            height: 170,
            child: WallTile(
              item: PrinterWithStatus(printer: _printer, status: _printing),
              camera: true,
            ),
          ),
        ),
        overrides: [
          fakeServerProfileOverride(),
          inertStatusesOverride,
          cameraTokenProvider.overrideWith((ref) => mint()),
        ],
      );
      await tester.pump();
      await tester.pump();
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 100)),
      );
      for (var i = 0; i < 5; i++) {
        await tester.pump();
      }

      expect(mints, 2);
      expect(
        _server.urls.any(
          (u) =>
              u.path.endsWith('/snapshot') &&
              u.queryParameters['token'] == 'tok2',
        ),
        isTrue,
        reason: 'the snapshot is asked for again with the fresh token',
      );
    });

    testWidgets('opens the full-screen camera on a tap', (tester) async {
      await pumpTile(tester, _printing, camera: true);
      await tester.pump();

      await tester.tap(byLogId('wall.tile'));
      await tester.pumpAndSettle();

      expect(find.byType(CameraView), findsOneWidget);
    });

    group('under the full-screen camera it opened', () {
      /// Opens the tile's camera and returns how many times [path] had been
      /// asked for once the camera was on screen.
      Future<int> openCamera(
        WidgetTester tester,
        ScriptedCamera server,
        String path,
      ) async {
        await tester.tap(byLogId('wall.tile'));
        await tester.pumpAndSettle();
        expect(find.byType(CameraView), findsOneWidget);
        return server.urls.where((u) => u.path.endsWith(path)).length;
      }

      testWidgets('does not ask for a refused stream again', (tester) async {
        final server = _serve(stream: 503);
        await pumpTile(tester, _printing, camera: true);
        await tester.pump();
        await tester.pump();

        final asked = await openCamera(tester, server, '/stream');
        await tester.pump(WallCamera.restreamAfter * 3);
        await tester.pump();

        // The camera on top asked once; a tile restreaming behind it would be
        // one more per minute, each one an upstream started on the server.
        expect(
          server.urls.where((u) => u.path.endsWith('/stream')).length,
          asked,
        );
      });

      testWidgets('skips its snapshots, and takes them again once back', (
        tester,
      ) async {
        final server = _serve(stream: 503, snapshot: 200);
        int shots() =>
            server.urls.where((u) => u.path.endsWith('/snapshot')).length;
        await pumpTile(tester, _printing, camera: true);
        await tester.pump();
        await tester.pump();
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 100)),
        );
        await tester.pump();
        expect(shots(), greaterThan(0));

        final asked = await openCamera(tester, server, '/snapshot');
        for (var i = 0; i < 3; i++) {
          await tester.pump(WallCamera.snapshotEvery);
          await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 20)),
          );
        }
        expect(shots(), asked);

        tester.state<NavigatorState>(find.byType(Navigator)).pop();
        await tester.pumpAndSettle();
        await tester.pump(WallCamera.snapshotEvery);
        await tester.pump();
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 20)),
        );
        expect(shots(), greaterThan(asked));
      });
    });

    testWidgets('an offline printer gets the status card, not a dead stream', (
      tester,
    ) async {
      await pumpTile(
        tester,
        const PrinterStatus(id: 1, connected: false),
        camera: true,
      );

      expect(byLogId('wall.tile'), findsNothing);
      expect(find.text(pl.statusOffline), findsOneWidget);
    });
  });

  // A camera tile re-themes itself dark over its picture; it must keep the brand the
  // user chose rather than fall back to the green one.
  testWidgets('the tile keeps the chosen brand in its dark theme', (
    tester,
  ) async {
    const blue = DashBrand(
      dark: DashAccent(fill: Color(0xFF9FC5FF), ink: Color(0xFF9FC5FF)),
      light: DashAccent(fill: Color(0xFF4A7FD0), ink: Color(0xFF2A5AA0)),
      onAccent: Color(0xFF0A1830),
    );
    await pumpPhone(
      tester,
      Theme(
        data: buildDashThemeData(Brightness.light, brand: blue),
        child: Center(
          child: SizedBox(
            width: 260,
            height: 170,
            child: WallTile(
              item: const PrinterWithStatus(
                printer: _printer,
                status: _printing,
              ),
              camera: true,
            ),
          ),
        ),
      ),
      overrides: [
        fakeServerProfileOverride(),
        inertStatusesOverride,
        cameraTokenProvider.overrideWith((ref) async => 'tok'),
      ],
    );

    await tester.pump();

    final t = DashTokens.of(tester.element(find.text('X1C-01')));
    expect(t.brightness, Brightness.dark);
    expect(t.brand, blue);
  });

  group('what moves', () {
    PrinterStatus at(
      double progress, {
      String state = 'RUNNING',
      List<HmsError> faults = const [],
      bool connected = true,
    }) => PrinterStatus(
      id: 1,
      connected: connected,
      state: state,
      progress: progress,
      remainingTime: 72,
      layerNum: 142,
      totalLayers: 220,
      hmsErrors: faults,
    );

    /// The shadow the tile's halo is drawing now; empty when it is at rest.
    List<BoxShadow> halo(WidgetTester tester) {
      final box = tester.widget<DecoratedBox>(
        find
            .descendant(
              of: find.byType(WallHalo),
              matching: find.byType(DecoratedBox),
            )
            .first,
      );
      return (box.decoration as BoxDecoration).boxShadow ?? const [];
    }

    Future<void> reduceMotion(WidgetTester tester) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
    }

    Future<void> next(
      WidgetTester tester,
      PrinterStatus status, {
      bool camera = false,
    }) async {
      await pumpTile(tester, status, camera: camera);
      await tester.pump();
    }

    testWidgets('the percentage rolls to the new figure and then stands', (
      tester,
    ) async {
      await pumpTile(tester, at(64));
      expect(rolling(tester), isFalse, reason: 'a first draw does not roll');

      await next(tester, at(65));
      await tester.pump(const Duration(milliseconds: 100));

      expect(rollingChars(tester).keys, contains('65%'));
      await tester.pumpAndSettle();
      expect(rolling(tester), isFalse);
      expect(find.text('65%'), findsOneWidget);
    });

    testWidgets('with animations off the percentage just changes', (
      tester,
    ) async {
      await reduceMotion(tester);
      await pumpTile(tester, at(64));

      await next(tester, at(65));
      await tester.pump(const Duration(milliseconds: 100));

      expect(rolling(tester), isFalse);
      expect(find.text('65%'), findsOneWidget);
    });

    group('a print that ends while the wall is watching', () {
      testWidgets('flashes green once, draws the tick on and settles', (
        tester,
      ) async {
        await pumpTile(tester, at(100));
        expect(halo(tester), isEmpty);

        await next(tester, at(100, state: 'FINISH'));
        await tester.pump(const Duration(milliseconds: 200));
        expect(halo(tester), isNotEmpty);
        final colour = halo(tester).single.color;
        expect(colour.g, greaterThan(colour.r), reason: 'green, not red');
        final tick = tester.widget<Align>(
          find
              .ancestor(
                of: find.byIcon(Icons.check_rounded),
                matching: find.byType(Align),
              )
              .first,
        );
        expect(tick.widthFactor, lessThan(1), reason: 'being drawn on');

        await tester.pump(const Duration(milliseconds: 1500));
        expect(halo(tester), isEmpty, reason: 'one flash, then still');
        expect(find.byIcon(Icons.check_rounded), findsOneWidget);
        await tester.pumpAndSettle();
      });

      testWidgets('is not flashed at by a tile built already finished', (
        tester,
      ) async {
        await pumpTile(tester, at(100, state: 'FINISH'));
        await tester.pump(const Duration(milliseconds: 100));

        expect(halo(tester), isEmpty);
        final tick = tester.widget<Align>(
          find
              .ancestor(
                of: find.byIcon(Icons.check_rounded),
                matching: find.byType(Align),
              )
              .first,
        );
        expect(tick.widthFactor, 1, reason: 'there at once, not drawn on');
      });

      testWidgets('is not flashed at again by the frames that follow', (
        tester,
      ) async {
        await pumpTile(tester, at(100));
        await next(tester, at(100, state: 'FINISH'));
        await tester.pumpAndSettle();

        await next(tester, at(100, state: 'FINISH'));
        await tester.pump(const Duration(milliseconds: 100));

        expect(halo(tester), isEmpty);
      });

      testWidgets('is not drawn on again when the printer reconnects', (
        tester,
      ) async {
        await pumpTile(tester, at(100));
        await next(tester, at(100, state: 'FINISH'));
        await tester.pumpAndSettle();

        await next(tester, at(100, state: 'FINISH', connected: false));
        await tester.pump(const Duration(seconds: 15));
        await tester.pumpAndSettle();
        expect(find.byIcon(Icons.cloud_off_rounded), findsOneWidget);

        await next(tester, at(100, state: 'FINISH'));
        await tester.pump(const Duration(milliseconds: 100));

        final tick = tester.widget<Align>(
          find
              .ancestor(
                of: find.byIcon(Icons.check_rounded),
                matching: find.byType(Align),
              )
              .first,
        );
        expect(tick.widthFactor, 1);
        expect(halo(tester), isEmpty);
      });

      testWidgets('is not drawn on later, when a camera that hid it goes', (
        tester,
      ) async {
        _serve(stream: 503);
        await pumpTile(tester, at(100), camera: true);
        await tester.pump();
        await next(tester, at(100, state: 'FINISH'), camera: true);
        await tester.pump(const Duration(seconds: 2));

        await next(tester, at(100, state: 'FINISH'));
        await tester.pump(const Duration(milliseconds: 100));

        final tick = tester.widget<Align>(
          find
              .ancestor(
                of: find.byIcon(Icons.check_rounded),
                matching: find.byType(Align),
              )
              .first,
        );
        expect(tick.widthFactor, 1);
      });

      testWidgets('is not drawn on again when the tile is built again', (
        tester,
      ) async {
        _serve(stream: 503);
        await pumpTile(tester, at(100));
        await next(tester, at(100, state: 'FINISH'));
        await tester.pumpAndSettle();

        await next(tester, at(100, state: 'FINISH'), camera: true);
        await tester.pump();
        await next(tester, at(100, state: 'FINISH'));
        await tester.pump(const Duration(milliseconds: 100));

        final tick = tester.widget<Align>(
          find
              .ancestor(
                of: find.byIcon(Icons.check_rounded),
                matching: find.byType(Align),
              )
              .first,
        );
        expect(tick.widthFactor, 1);
      });

      testWidgets('is not flashed at when the print failed', (tester) async {
        await pumpTile(tester, at(40));

        await next(tester, at(40, state: 'FAILED'));
        await tester.pump(const Duration(milliseconds: 200));

        expect(halo(tester), isEmpty);
        expect(find.byIcon(Icons.check_rounded), findsNothing);
      });

      testWidgets('crossfades the state pill instead of cutting', (
        tester,
      ) async {
        await pumpTile(tester, at(100));

        await next(tester, at(100, state: 'FINISH'));
        await tester.pump(const Duration(milliseconds: 100));
        expect(find.text('RUNNING'), findsOneWidget);
        expect(find.text('FINISH'), findsOneWidget);

        await tester.pumpAndSettle();
        expect(find.text('RUNNING'), findsNothing);
      });

      testWidgets('stays quiet with animations off', (tester) async {
        await reduceMotion(tester);
        await pumpTile(tester, at(100));

        await next(tester, at(100, state: 'FINISH'));
        await tester.pump(const Duration(milliseconds: 100));

        expect(halo(tester), isEmpty);
        expect(find.byIcon(Icons.check_rounded), findsOneWidget);
      });
    });

    group('a fault that appears while the wall is watching', () {
      testWidgets('pulses twice in red, pops its pill in, then stops', (
        tester,
      ) async {
        await pumpTile(tester, at(40));

        await next(tester, at(40, faults: [_fault]));
        await tester.pump(const Duration(milliseconds: 100));
        expect(halo(tester), isNotEmpty);
        final colour = halo(tester).single.color;
        expect(colour.r, greaterThan(colour.g), reason: 'red, not green');
        final pill = tester.widget<Opacity>(
          find
              .ancestor(
                of: find.text('0300_8004'),
                matching: find.byType(Opacity),
              )
              .first,
        );
        expect(pill.opacity, lessThan(1), reason: 'popping in');

        await tester.pump(DashMotion.enter);
        expect(halo(tester), isNotEmpty, reason: 'a second pulse');

        await tester.pump(DashMotion.enter);
        expect(halo(tester), isEmpty, reason: 'two pulses, then still');
      });

      testWidgets('is not pulsed at when it was there from the start', (
        tester,
      ) async {
        await pumpTile(tester, at(40, faults: [_fault]));
        await tester.pump(const Duration(milliseconds: 100));

        expect(halo(tester), isEmpty);
        final pill = tester.widget<Opacity>(
          find
              .ancestor(
                of: find.text('0300_8004'),
                matching: find.byType(Opacity),
              )
              .first,
        );
        expect(pill.opacity, 1);
      });

      testWidgets('is not pulsed at again by the frames that follow', (
        tester,
      ) async {
        await pumpTile(tester, at(40));
        await next(tester, at(40, faults: [_fault]));
        await tester.pumpAndSettle();

        await next(tester, at(41, faults: [_fault]));
        await tester.pump(const Duration(milliseconds: 100));

        expect(halo(tester), isEmpty);
      });

      testWidgets('is not pulsed at on an offline printer', (tester) async {
        await pumpTile(tester, at(40, connected: false));

        await next(tester, at(40, connected: false, faults: [_fault]));
        await tester.pump(const Duration(milliseconds: 100));

        expect(halo(tester), isEmpty);
      });

      testWidgets('is not pulsed at by a frame that says nothing of the line', (
        tester,
      ) async {
        await pumpTile(tester, at(40, connected: false));

        // A partial frame: no `connected`, so the tile stays offline.
        await next(
          tester,
          const PrinterStatus(id: 1, state: 'RUNNING', hmsErrors: [_fault]),
        );
        await tester.pump(const Duration(milliseconds: 100));

        expect(find.byIcon(Icons.cloud_off_rounded), findsOneWidget);
        expect(halo(tester), isEmpty);
      });

      testWidgets('is not pulsed at by the first frame a tile ever shows', (
        tester,
      ) async {
        await pumpTile(tester, null);

        await next(tester, at(40, faults: [_fault]));
        await tester.pump(const Duration(milliseconds: 100));

        expect(halo(tester), isEmpty);
        final pill = tester.widget<Opacity>(
          find
              .ancestor(
                of: find.text('0300_8004'),
                matching: find.byType(Opacity),
              )
              .first,
        );
        expect(pill.opacity, 1, reason: 'the fault was there, not new');
      });

      testWidgets('is not pulsed at again when the printer comes back', (
        tester,
      ) async {
        await pumpTile(tester, at(40, faults: [_fault]));
        await next(tester, at(40, connected: false, faults: [_fault]));
        await tester.pump(const Duration(seconds: 15));
        await tester.pumpAndSettle();
        expect(find.byIcon(Icons.cloud_off_rounded), findsOneWidget);

        await next(tester, at(40, faults: [_fault]));
        await tester.pump(const Duration(milliseconds: 100));

        expect(halo(tester), isEmpty);
        final pill = tester.widget<Opacity>(
          find
              .ancestor(
                of: find.text('0300_8004'),
                matching: find.byType(Opacity),
              )
              .first,
        );
        expect(pill.opacity, 1);
      });

      testWidgets('brings the border in over a tint, not at once', (
        tester,
      ) async {
        await pumpTile(tester, at(40));

        await next(tester, at(40, faults: [_fault]));
        await tester.pump(const Duration(milliseconds: 100));

        final border = tester
            .widget<AnimatedContainer>(find.byType(AnimatedContainer))
            .decoration;
        expect(border, isNotNull);
        await tester.pumpAndSettle();
        final danger = DashTokens.of(
          tester.element(find.text('X1C-01')),
        ).danger;
        final box = tester.widget<DecoratedBox>(
          find
              .descendant(
                of: find.byType(AnimatedContainer),
                matching: find.byType(DecoratedBox),
              )
              .first,
        );
        expect(
          ((box.decoration as BoxDecoration).border! as Border).top.color,
          danger,
        );
      });

      testWidgets('stays quiet with animations off', (tester) async {
        await reduceMotion(tester);
        await pumpTile(tester, at(40));

        await next(tester, at(40, faults: [_fault]));
        await tester.pump(const Duration(milliseconds: 100));

        expect(halo(tester), isEmpty);
        expect(find.text('0300_8004'), findsOneWidget);
      });
    });

    testWidgets('an offline printer dims over a tint and its cloud fades in', (
      tester,
    ) async {
      await pumpTile(tester, at(40));

      await next(tester, at(40, connected: false));
      await tester.pump(const Duration(seconds: 15));
      await tester.pump(const Duration(milliseconds: 100));

      final dimming = tester.widget<FadeTransition>(
        find
            .descendant(
              of: find.byType(AnimatedOpacity),
              matching: find.byType(FadeTransition),
            )
            .first,
      );
      expect(dimming.opacity.value, inExclusiveRange(0.55, 1));
      await tester.pumpAndSettle();
      expect(find.byIcon(Icons.cloud_off_rounded), findsOneWidget);
      final settled = tester.widget<FadeTransition>(
        find
            .descendant(
              of: find.byType(AnimatedOpacity),
              matching: find.byType(FadeTransition),
            )
            .first,
      );
      expect(settled.opacity.value, 0.55);
    });

    group('with a camera', () {
      testWidgets('a fault brings the red ring in over a tint', (tester) async {
        _serve(stream: 503);
        await pumpTile(tester, at(40), camera: true);
        await tester.pump();

        await next(tester, at(40, faults: [_fault]), camera: true);
        await tester.pump(const Duration(milliseconds: 100));

        final ring = find.byWidgetPredicate((w) {
          if (w is! DecoratedBox) return false;
          final d = w.decoration;
          final b = d is BoxDecoration ? d.border : null;
          return b is Border &&
              b.top.width == DashStroke.regular &&
              b.top.color.a > 0 &&
              b.top.color.a < 1;
        });
        expect(ring, findsOneWidget, reason: 'mid-tint, neither bare nor full');
        await tester.pump(const Duration(seconds: 2));
      });

      testWidgets('decodes the picture at a stepped width', (tester) async {
        _serve(stream: 503);
        await pumpTile(tester, at(40), camera: true);
        await tester.pump();

        // The tile is 260 logical px wide: its pixels, rounded up to a step.
        final pixels = 260 * tester.view.devicePixelRatio;
        final decoded = tester
            .widget<WallCamera>(find.byType(WallCamera))
            .cacheWidth;
        expect(decoded % 128, 0);
        expect(decoded, inInclusiveRange(pixels, pixels + 127));
        expect(decodeWidth(0), 0, reason: 'a tile not laid out yet');
        expect(decodeWidth(128), 128);
        expect(decodeWidth(129), 256);
      });

      testWidgets('a pill is not popped in twice when the camera is let in', (
        tester,
      ) async {
        _serve(stream: 503);
        late ProviderContainer container;
        Future<void> show(PrinterStatus status) => pumpPhone(
          tester,
          Consumer(
            builder: (context, ref, _) {
              container = ProviderScope.containerOf(context);
              return Center(
                child: SizedBox(
                  width: 260,
                  height: 170,
                  child: WallTile(
                    item: PrinterWithStatus(printer: _printer, status: status),
                    camera: true,
                  ),
                ),
              );
            },
          ),
          overrides: [
            fakeServerProfileOverride(),
            inertStatusesOverride,
            cameraTokenProvider.overrideWith((ref) async => 'tok'),
            cameraAccessProvider.overrideWith(
              (ref, id) => ref.watch(_accessProvider),
            ),
          ],
        );
        await show(at(40));
        await tester.pump();
        await show(at(40, faults: [_fault]));
        await tester.pump(const Duration(seconds: 1));
        expect(
          find.text('0300_8004'),
          findsOneWidget,
          reason: 'the status card',
        );

        container.read(_accessProvider.notifier).allow();
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));

        final pill = tester.widget<Opacity>(
          find
              .ancestor(
                of: find.text('0300_8004'),
                matching: find.byType(Opacity),
              )
              .first,
        );
        expect(pill.opacity, 1, reason: 'a pill built again is simply drawn');
        await tester.pump(const Duration(seconds: 2));
      });

      testWidgets('the caption keeps its own state when a fault comes', (
        tester,
      ) async {
        _serve(stream: 503);
        await pumpTile(tester, at(40), camera: true);
        await tester.pump();
        final pill = tester.state(find.byType(AnimatedSwitcher));

        await next(tester, at(40, faults: [_fault]), camera: true);
        await tester.pump(const Duration(milliseconds: 100));

        expect(
          tester.state(find.byType(AnimatedSwitcher)),
          same(pill),
          reason:
              'built again, its crossfade and rolling figures would restart',
        );
        await tester.pump(const Duration(seconds: 2));
      });

      testWidgets('the stream is not restarted when a fault comes and goes', (
        tester,
      ) async {
        final server = _serve(stream: 503);
        await pumpTile(tester, at(40), camera: true);
        await tester.pump();
        await tester.pump();
        final camera = tester.state(find.byType(WallCamera));
        final asked = server.urls.length;

        await next(tester, at(40, faults: [_fault]), camera: true);
        await tester.pump(const Duration(seconds: 1));
        await next(tester, at(40), camera: true);
        await tester.pump(const Duration(seconds: 1));

        expect(tester.state(find.byType(WallCamera)), same(camera));
        expect(server.urls.length, asked);
      });
    });
  });
}
