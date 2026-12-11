import 'dart:async';
import 'dart:io';

import 'package:bambuddy_mobile/core/models/printer.dart';
import 'package:bambuddy_mobile/core/models/printer_status.dart';
import 'package:bambuddy_mobile/core/theme/dash_theme.dart';
import 'package:bambuddy_mobile/data/printers_repository.dart';
import 'package:bambuddy_mobile/features/camera/camera_view.dart';
import 'package:bambuddy_mobile/features/wall/wall_camera.dart';
import 'package:bambuddy_mobile/features/wall/wall_tile.dart';
import 'package:bambuddy_mobile/providers.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../fixtures/tiny_jpeg.dart';
import '../../helpers.dart';

const _printer = Printer(id: 1, name: 'X1C-01');

/// A camera server scripted per route: the stream and the snapshot each answer
/// with their own status, and a snapshot that succeeds carries a real JPEG.
///
/// One instance for the whole file, re-scripted per test: `NetworkImage` keeps a
/// single shared `HttpClient` for the process, so a server installed by a later
/// test would never be asked for a snapshot.
class _CameraServer extends HttpOverrides {
  int stream = 404;
  int snapshot = 404;

  /// Every URL asked for, in order.
  final asked = <Uri>[];

  @override
  HttpClient createHttpClient(SecurityContext? context) => _Client(this);
}

class _Client implements HttpClient {
  _Client(this._server);

  final _CameraServer _server;

  @override
  set connectionTimeout(Duration? value) {}

  @override
  set autoUncompress(bool value) {}

  @override
  Future<HttpClientRequest> getUrl(Uri url) async {
    _server.asked.add(url);
    final snapshot = url.path.endsWith('/snapshot');
    final status = snapshot ? _server.snapshot : _server.stream;
    return _Request(
      _Response(status, snapshot && status == 200 ? tinyJpeg() : const []),
    );
  }

  @override
  void close({bool force = false}) {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Request implements HttpClientRequest {
  _Request(this._response);

  final HttpClientResponse _response;

  @override
  Future<HttpClientResponse> close() async => _response;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Response extends Stream<List<int>> implements HttpClientResponse {
  _Response(this.statusCode, this._body);

  @override
  final int statusCode;

  final List<int> _body;

  @override
  int get contentLength => _body.length;

  @override
  HttpClientResponseCompressionState get compressionState =>
      HttpClientResponseCompressionState.notCompressed;

  @override
  StreamSubscription<List<int>> listen(
    void Function(List<int> event)? onData, {
    Function? onError,
    void Function()? onDone,
    bool? cancelOnError,
  }) =>
      (_body.isEmpty
              ? const Stream<List<int>>.empty()
              : Stream<List<int>>.value(_body))
          .listen(onData, onError: onError, onDone: onDone);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

final _server = _CameraServer();

/// Scripts the camera server's answers for the rest of the test.
_CameraServer _serve({required int stream, int snapshot = 404}) {
  final previous = HttpOverrides.current;
  HttpOverrides.global = _server
    ..stream = stream
    ..snapshot = snapshot
    ..asked.clear();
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
    cameraTokenProvider.overrideWith((ref) async => 'tok'),
  ],
  builder: textScaled(textScale),
);

void main() {
  for (final scale in [1.0, 1.5, 2.0]) {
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
          server.asked.where((u) => u.path.endsWith('/stream')).length;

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
          cameraTokenProvider.overrideWith((ref) async => 'tok${++mints}'),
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
        _CameraServer server,
        String path,
      ) async {
        await tester.tap(byLogId('wall.tile'));
        await tester.pumpAndSettle();
        expect(find.byType(CameraView), findsOneWidget);
        return server.asked.where((u) => u.path.endsWith(path)).length;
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
          server.asked.where((u) => u.path.endsWith('/stream')).length,
          asked,
        );
      });

      testWidgets('skips its snapshots, and takes them again once back', (
        tester,
      ) async {
        final server = _serve(stream: 503, snapshot: 200);
        int shots() =>
            server.asked.where((u) => u.path.endsWith('/snapshot')).length;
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
        cameraTokenProvider.overrideWith((ref) async => 'tok'),
      ],
    );

    await tester.pump();

    final t = DashTokens.of(tester.element(find.text('X1C-01')));
    expect(t.brightness, Brightness.dark);
    expect(t.brand, blue);
  });
}
