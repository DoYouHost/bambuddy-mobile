import 'dart:async';
import 'dart:io';

import 'package:bambuddy_mobile/core/models/current_user.dart';
import 'package:bambuddy_mobile/core/models/printer.dart';
import 'package:bambuddy_mobile/core/models/printer_status.dart';
import 'package:bambuddy_mobile/core/settings/printer_card_layout.dart';
import 'package:bambuddy_mobile/data/printers_repository.dart';
import 'package:bambuddy_mobile/features/camera/camera_access.dart';
import 'package:bambuddy_mobile/features/camera/camera_pane.dart';
import 'package:bambuddy_mobile/features/camera/camera_view.dart';
import 'package:bambuddy_mobile/features/dashboard/widgets/printer_card.dart';
import 'package:bambuddy_mobile/features/dashboard/ws_providers.dart';
import 'package:bambuddy_mobile/features/wall/wall_camera.dart';
import 'package:bambuddy_mobile/features/wall/wall_tile.dart';
import 'package:bambuddy_mobile/providers.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers.dart';

/// What someone allowed to watch only their own prints meets (#3854): the card's
/// camera, the full-screen view, the Move picture and the wall.

class _Server extends PrintersRepository {
  _Server() : super(Dio());

  /// Answers in order, the last one repeating: a bool, or a Completer to hold.
  List<Object> answers = [true];
  int asked = 0;

  @override
  Future<bool> cameraAccess(int printerId) async {
    final next =
        answers[asked++ < answers.length ? asked - 1 : answers.length - 1];
    return next is Completer<bool> ? next.future : next as bool;
  }
}

class _Statuses extends PrinterStatusesNotifier {
  @override
  Map<int, PrinterStatus> build() => const {};

  void report(String state) => this.state = {
    1: PrinterStatus(id: 1, connected: true, state: state, gcodeFile: 'a'),
  };
}

/// Answers every camera request with [status] and never sends a frame.
class _Camera extends HttpOverrides {
  int status = 200;
  final asked = <Uri>[];

  @override
  HttpClient createHttpClient(SecurityContext? context) => _Client(this);
}

class _Client implements HttpClient {
  _Client(this._camera);

  final _Camera _camera;

  @override
  set connectionTimeout(Duration? value) {}

  @override
  set autoUncompress(bool value) {}

  @override
  Future<HttpClientRequest> getUrl(Uri url) async {
    _camera.asked.add(url);
    return _Request(_camera.status);
  }

  @override
  void close({bool force = false}) {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Request implements HttpClientRequest {
  _Request(this._status);

  final int _status;

  @override
  Future<HttpClientResponse> close() async => _Response(_status);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Response extends Stream<List<int>> implements HttpClientResponse {
  _Response(this.statusCode);

  @override
  final int statusCode;

  /// Silent and open, as a live stream between frames.
  @override
  StreamSubscription<List<int>> listen(
    void Function(List<int> event)? onData, {
    Function? onError,
    void Function()? onDone,
    bool? cancelOnError,
  }) => StreamController<List<int>>().stream.listen(onData);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

CurrentUser _user(Set<String> permissions) => CurrentUser(
  id: 2,
  username: 'anna',
  isAdmin: false,
  permissions: permissions,
);

final _ownOnly = _user({Permissions.cameraViewOwn});
const _printer = Printer(id: 1, name: 'X1C-01', model: 'X1C');
const _idle = PrinterStatus(id: 1, connected: true, state: 'IDLE');

void main() {
  late _Server server;
  late _Camera camera;
  late ProviderContainer container;
  late int minted;
  HttpOverrides? previous;

  setUp(() {
    server = _Server();
    camera = _Camera();
    minted = 0;
    previous = HttpOverrides.current;
    HttpOverrides.global = camera;
  });
  tearDown(() => HttpOverrides.global = previous);

  Future<void> pump(
    WidgetTester tester,
    Widget child, {
    CurrentUser? user,
    PrinterCardLayout layout = PrinterCardLayout.standard,
    double textScale = 1,
  }) async {
    usePhoneWindow(tester, dp: 2400);
    await tester.pumpWidget(
      ProviderScope(
        retry: neverRetry,
        overrides: layerOverrides(
          [
            fakeServerProfileOverride(),
            mediaAuthOverride(),
            ...inertPrinterCardOverrides,
          ],
          [
            printerCardLayoutOverride(layout),
            currentUserOverride(user ?? _ownOnly),
            printersRepositoryProvider.overrideWithValue(server),
            printerStatusesProvider.overrideWith(_Statuses.new),
            cameraTokenProvider.overrideWith((ref) async {
              minted++;
              return 'tok';
            }),
          ],
        ),
        // As in the app, the account is known before any camera is on screen.
        child: plApp(
          Scaffold(
            body: Consumer(
              builder: (_, ref, _) => ref.watch(currentUserProvider).hasValue
                  ? child
                  : const SizedBox(),
            ),
          ),
          builder: textScaled(textScale),
        ),
      ),
    );
    container = ProviderScope.containerOf(
      tester.element(find.byType(Scaffold).first),
    );
    await tester.pump();
  }

  Future<void> report(WidgetTester tester, String state) async {
    (container.read(printerStatusesProvider.notifier) as _Statuses).report(
      state,
    );
    // The status, the question it raises, the answer.
    for (var i = 0; i < 4; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  /// Takes the tree down, with its streams and re-ask timers.
  Future<void> leave(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    // A silent stream's idle timeout outlives its view ([MjpegView]).
    await tester.pump(const Duration(seconds: 20));
  }

  final button = byLogId('printer.camera');

  bool pressable(WidgetTester tester) =>
      tester
          .widget<IconButton>(
            find.descendant(of: button, matching: find.byType(IconButton)),
          )
          .onPressed !=
      null;

  const card = SingleChildScrollView(
    child: PrinterCard(
      item: PrinterWithStatus(printer: _printer, status: _idle),
    ),
  );

  for (final layout in PrinterCardLayout.values) {
    testWidgets('${layout.name} card: the camera opens for an own print and '
        'closes with it', (tester) async {
      await pump(tester, card, layout: layout);
      await report(tester, 'IDLE');

      expect(pressable(tester), isFalse);
      await tester.longPress(button);
      await tester.pumpAndSettle();
      expect(find.text(pl.cameraOwnPrintOnly), findsOneWidget);

      await report(tester, 'RUNNING');
      expect(pressable(tester), isTrue);
      await tester.tap(button);
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(find.byType(CameraView), findsOneWidget);
      expect(find.byType(CameraRefused), findsNothing);
      expect(camera.asked, isNotEmpty);

      await report(tester, 'FINISH');

      expect(find.text(pl.cameraOwnPrintOnly), findsWidgets);
      expect(byLogId('camera.retry'), findsNothing);
      await leave(tester);
    });
  }

  testWidgets('with no camera permission the button says so', (tester) async {
    await pump(tester, card, user: _user(const {}));
    await report(tester, 'RUNNING');

    expect(pressable(tester), isFalse);
    await tester.longPress(button);
    await tester.pumpAndSettle();
    expect(find.text(pl.cameraNoPermission), findsOneWidget);
    await leave(tester);
  });

  testWidgets('with camera:view the button works on an idle printer', (
    tester,
  ) async {
    await pump(tester, card, user: _user({Permissions.cameraView}));
    await report(tester, 'IDLE');

    expect(pressable(tester), isTrue);
    expect(server.asked, 0);
    await leave(tester);
  });

  const view = CameraView(printerId: 1, printerName: 'X1C-01');

  testWidgets('a refused stream asks again and says why, with no retry', (
    tester,
  ) async {
    camera.status = 403;
    server.answers = [true, false];
    await pump(tester, view);

    await report(tester, 'RUNNING');

    expect(find.text(pl.cameraOwnPrintOnly), findsOneWidget);
    expect(byLogId('camera.retry'), findsNothing);
    await leave(tester);
  });

  testWidgets('a refusal the server then takes back keeps the retry', (
    tester,
  ) async {
    camera.status = 403;
    await pump(tester, view);

    await report(tester, 'RUNNING');

    expect(byLogId('camera.retry'), findsOneWidget);
    expect(find.text(pl.cameraOwnPrintOnly), findsNothing);
    // The phone is turned: the view is rebuilt around the same refusal.
    tester.view.physicalSize = tester.view.physicalSize.flipped;
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    // Once for the print, once for the refusal; a rebuild asks nothing more.
    expect(server.asked, 2);
    await leave(tester);
  });

  testWidgets('a retry tapped before the answer lands ends in the reason too', (
    tester,
  ) async {
    camera.status = 403;
    final held = Completer<bool>();
    server.answers = [true, held];
    await pump(tester, view);
    await report(tester, 'RUNNING');

    await tester.tap(byLogId('camera.retry'));
    await tester.pump(const Duration(milliseconds: 100));
    held.complete(false);
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.text(pl.cameraOwnPrintOnly), findsOneWidget);
    expect(byLogId('camera.retry'), findsNothing);
    await leave(tester);
  });

  // The run of a print that just started is written a moment late.
  testWidgets('the picture comes back once the server says yes again', (
    tester,
  ) async {
    camera.status = 403;
    server.answers = [true, false, true];
    await pump(tester, view);
    await report(tester, 'RUNNING');
    expect(find.byType(CameraRefused), findsOneWidget);
    camera
      ..status = 200
      ..asked.clear();

    await tester.pump(cameraAccessRecheck);
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.byType(CameraRefused), findsNothing);
    expect(camera.asked, isNotEmpty);
    await leave(tester);
  });

  testWidgets('a closed camera mints no token and opens no stream', (
    tester,
  ) async {
    await pump(tester, view);

    await report(tester, 'IDLE');

    expect(find.text(pl.cameraOwnPrintOnly), findsOneWidget);
    expect(minted, 0);
    expect(camera.asked, isEmpty);
    await leave(tester);
  });

  for (final scale in [1.0, 2.0]) {
    testWidgets('the Move picture says why in its place, at $scale', (
      tester,
    ) async {
      await pump(
        tester,
        const SizedBox(
          width: 360,
          child: AspectRatio(
            aspectRatio: 16 / 9,
            child: CameraPane(printerId: 1, printerName: 'X1C-01'),
          ),
        ),
        textScale: scale,
      );

      await report(tester, 'IDLE');

      expect(find.text(pl.cameraOwnPrintOnly), findsOneWidget);
      // Nothing to enlarge.
      expect(byLogId('camera.enlarge'), findsNothing);
      expect(tester.takeException(), isNull);
      await leave(tester);
    });
  }

  testWidgets('the wall draws the camera only during an own print', (
    tester,
  ) async {
    await pump(
      tester,
      const SizedBox(
        width: 360,
        height: 240,
        child: WallTile(
          item: PrinterWithStatus(printer: _printer, status: _idle),
          camera: true,
        ),
      ),
    );
    await report(tester, 'IDLE');
    expect(find.byType(WallCamera), findsNothing);

    await report(tester, 'RUNNING');

    expect(find.byType(WallCamera), findsOneWidget);
    await leave(tester);
  });
}
