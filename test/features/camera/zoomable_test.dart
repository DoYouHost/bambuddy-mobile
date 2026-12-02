import 'package:bambuddy_mobile/features/camera/zoomable.dart';
import 'package:flutter/gestures.dart' show kDoubleTapMinTime;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers.dart';

void main() {
  group('cameraDecodeWidth', () {
    test('is the box in physical pixels while the picture is not zoomed', () {
      expect(cameraDecodeWidth(400, 2.5, zoomed: false), 1000);
    });

    test('is as many times larger as the zoom reaches once zoomed', () {
      // A narrow tile: 5x of 300 px is still under the camera's own width.
      expect(cameraDecodeWidth(100, 3, zoomed: true), 1500);
    });

    test('never asks for more than the camera sends', () {
      expect(
        cameraDecodeWidth(411, 2.625, zoomed: true),
        maxCameraWidth.round(),
      );
    });

    test('a box not laid out yet decodes at zero, which MjpegView ignores', () {
      expect(cameraDecodeWidth(0, 3, zoomed: false), 0);
      expect(cameraDecodeWidth(0, 3, zoomed: true), 0);
    });
  });

  group('Zoomable', () {
    late List<bool> seen;

    Future<void> pump(WidgetTester tester) async {
      seen = [];
      await pumpPhone(
        tester,
        SizedBox(
          width: 300,
          height: 200,
          child: Zoomable(
            builder: (_, zoomed) {
              seen.add(zoomed);
              return const ColoredBox(color: Colors.red);
            },
          ),
        ),
      );
    }

    InteractiveViewer viewer(WidgetTester tester) =>
        tester.widget<InteractiveViewer>(find.byType(InteractiveViewer));

    double scale(WidgetTester tester) =>
        viewer(tester).transformationController!.value.getMaxScaleOnAxis();

    Future<void> pinchOut(WidgetTester tester, {double by = 60}) async {
      final centre = tester.getCenter(find.byType(Zoomable));
      final a = await tester.startGesture(
        centre - const Offset(20, 0),
        pointer: 1,
      );
      final b = await tester.startGesture(
        centre + const Offset(20, 0),
        pointer: 2,
      );
      await a.moveBy(Offset(-by, 0));
      await b.moveBy(Offset(by, 0));
      await a.up();
      await b.up();
      await tester.pumpAndSettle();
    }

    Future<void> doubleTap(WidgetTester tester, Offset at) async {
      await tester.tapAt(at);
      await tester.pump(kDoubleTapMinTime);
      await tester.tapAt(at);
      await tester.pumpAndSettle();
    }

    testWidgets('starts unzoomed and with panning off, so a finger on it '
        'still reaches the sheet behind', (tester) async {
      await pump(tester);

      expect(seen.last, isFalse);
      expect(viewer(tester).panEnabled, isFalse);
      expect(scale(tester), 1);
    });

    testWidgets('a pinch zooms in, tells the builder and lets it pan', (
      tester,
    ) async {
      await pump(tester);

      await pinchOut(tester);

      expect(scale(tester), greaterThan(1));
      expect(seen.last, isTrue);
      expect(viewer(tester).panEnabled, isTrue);
    });

    testWidgets('a huge pinch stops at the maximum', (tester) async {
      await pump(tester);

      await pinchOut(tester, by: 140);

      expect(scale(tester), lessThanOrEqualTo(Zoomable.defaultMaxScale + 1e-6));
    });

    testWidgets(
      'a double tap zooms about the finger, and a second one resets',
      (tester) async {
        await pump(tester);
        final box = tester.getRect(find.byType(Zoomable));
        final at = box.topLeft + const Offset(60, 40);

        await doubleTap(tester, at);

        expect(scale(tester), closeTo(Zoomable.doubleTapScale, 1e-6));
        expect(seen.last, isTrue);
        // The point under the finger stays under it.
        final m = viewer(tester).transformationController!;
        final local = at - box.topLeft;
        final scene = m.toScene(local);
        expect(scene.dx, closeTo(local.dx, 1e-6));
        expect(scene.dy, closeTo(local.dy, 1e-6));

        await doubleTap(tester, at);

        expect(scale(tester), 1);
        expect(seen.last, isFalse);
      },
    );

    testWidgets('a single tap changes nothing', (tester) async {
      await pump(tester);

      await tester.tap(find.byType(Zoomable));
      await tester.pumpAndSettle();

      expect(scale(tester), 1);
    });
  });
}
