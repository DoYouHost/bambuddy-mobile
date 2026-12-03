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

    test('a phone wider than the camera decodes the same zoomed or not', () {
      // 2400 px of box: more than the camera sends, zoomed or not.
      expect(cameraDecodeWidth(800, 3, zoomed: false), 1920);
      expect(cameraDecodeWidth(800, 3, zoomed: true), 1920);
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
      // In steps: one jump is read as the scale of its first sample only.
      for (var i = 0; i < 10; i++) {
        await a.moveBy(Offset(-by / 10, 0));
        await b.moveBy(Offset(by / 10, 0));
        await tester.pump();
      }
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

      await pinchOut(tester, by: 400);

      expect(scale(tester), closeTo(Zoomable.defaultMaxScale, 1e-6));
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

    testWidgets('a double tap never zooms past the maximum it was given', (
      tester,
    ) async {
      seen = [];
      await pumpPhone(
        tester,
        SizedBox(
          width: 300,
          height: 200,
          child: Zoomable(
            maxScale: 2,
            builder: (_, zoomed) {
              seen.add(zoomed);
              return const ColoredBox(color: Colors.red);
            },
          ),
        ),
      );

      await doubleTap(tester, tester.getCenter(find.byType(Zoomable)));

      expect(scale(tester), closeTo(2, 1e-6));
    });

    testWidgets('a zoomed picture goes back to normal when the room changes', (
      tester,
    ) async {
      final size = ValueNotifier(const Size(300, 200));
      addTearDown(size.dispose);
      await pumpPhone(
        tester,
        ValueListenableBuilder<Size>(
          valueListenable: size,
          // Centred, or the root's tight constraints would ignore the size.
          builder: (_, s, _) => Center(
            child: SizedBox(
              width: s.width,
              height: s.height,
              child: Zoomable(
                builder: (_, _) => const ColoredBox(color: Colors.red),
              ),
            ),
          ),
        ),
      );
      await pinchOut(tester);
      expect(scale(tester), greaterThan(1));

      // The phone is turned: the offset was in pixels of the old room.
      size.value = const Size(200, 300);
      await tester.pumpAndSettle();

      expect(scale(tester), 1);
    });

    testWidgets('what the picture shows besides the picture puts the zoom '
        'back, so it is on screen', (tester) async {
      final stalled = ValueNotifier(false);
      addTearDown(stalled.dispose);
      await pumpPhone(
        tester,
        SizedBox(
          width: 300,
          height: 200,
          child: Zoomable(
            builder: (_, _) => ValueListenableBuilder<bool>(
              valueListenable: stalled,
              builder: (_, isStalled, _) => isStalled
                  ? const ResetsZoom(child: Text('stalled'))
                  : const ColoredBox(color: Colors.red),
            ),
          ),
        ),
      );
      await pinchOut(tester);
      expect(scale(tester), greaterThan(1));

      stalled.value = true;
      await tester.pumpAndSettle();

      expect(scale(tester), 1);
    });

    testWidgets(
      'while that is on screen the picture cannot be zoomed away from '
      'it',
      (tester) async {
        final stalled = ValueNotifier(true);
        addTearDown(stalled.dispose);
        await pumpPhone(
          tester,
          SizedBox(
            width: 300,
            height: 200,
            child: Zoomable(
              builder: (_, _) => ValueListenableBuilder<bool>(
                valueListenable: stalled,
                builder: (_, isStalled, _) => isStalled
                    ? const ResetsZoom(child: Text('stalled'))
                    : const ColoredBox(color: Colors.red),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await pinchOut(tester);
        expect(
          scale(tester),
          1,
          reason: 'a pinch does nothing under the badge',
        );
        await doubleTap(tester, tester.getCenter(find.byType(Zoomable)));
        expect(scale(tester), 1, reason: 'nor does a double tap');

        // Gone, and the picture zooms again.
        stalled.value = false;
        await tester.pumpAndSettle();
        await pinchOut(tester);
        expect(scale(tester), greaterThan(1));
      },
    );

    testWidgets('a tap on a button over a stalled picture lands at once, not '
        'after the double-tap window', (tester) async {
      var taps = 0;
      await pumpPhone(
        tester,
        SizedBox(
          width: 300,
          height: 200,
          child: Zoomable(
            builder: (_, _) => Center(
              child: ResetsZoom(
                child: FilledButton(
                  onPressed: () => taps++,
                  child: const Text('Retry'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pump();

      await tester.tap(find.text('Retry'));
      await tester.pump();

      expect(taps, 1);
    });

    testWidgets('a reset asked for after the picture is gone takes no error '
        'with it', (tester) async {
      final show = ValueNotifier(true);
      addTearDown(show.dispose);
      ZoomScope? scope;
      await pumpPhone(
        tester,
        ValueListenableBuilder<bool>(
          valueListenable: show,
          builder: (_, shown, _) => shown
              ? SizedBox(
                  width: 300,
                  height: 200,
                  child: Zoomable(
                    // Inside the scope, as a ResetsZoom is.
                    builder: (_, _) => Builder(
                      builder: (context) {
                        scope = ZoomScope.maybeOf(context);
                        return const SizedBox();
                      },
                    ),
                  ),
                )
              : const SizedBox(),
        ),
      );
      expect(scope, isNotNull);
      // Zoomed in, so that the reset has something to change.
      await pinchOut(tester);

      // A ResetsZoom that was mounted with the picture asks after the frame; by
      // then the picture can be gone and its controller disposed.
      show.value = false;
      await tester.pump();
      scope!.reset();

      expect(tester.takeException(), isNull);
    });

    testWidgets('a single tap changes nothing', (tester) async {
      await pump(tester);

      await tester.tap(find.byType(Zoomable));
      await tester.pumpAndSettle();

      expect(scale(tester), 1);
    });
  });
}
