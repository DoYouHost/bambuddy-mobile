import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:bambuddy_mobile/features/camera/mjpeg_view.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../fixtures/tiny_jpeg.dart';
import '../../helpers/scripted_camera.dart';

/// A full page pushed over the view, the way a wall tile opens its camera.
Route<void> _coveringPage() =>
    MaterialPageRoute<void>(builder: (_) => const Text('on top'));

void main() {
  late ScriptedCamera http;
  HttpOverrides? previous;

  setUp(() {
    http = ScriptedCamera();
    previous = HttpOverrides.current;
    HttpOverrides.global = http;
  });

  tearDown(() {
    HttpOverrides.global = previous;
  });

  /// The view under test, with a backoff in milliseconds so a test does not
  /// have to sit out the real one.
  Future<void> show(
    WidgetTester tester, {
    String url = 'http://printer.test/stream?token=t',
    int? cacheWidth,
    bool fadeIn = false,
    bool shown = true,
    bool expand = false,
    Widget? retrying,
    List<Duration> reconnectDelays = const [
      Duration(milliseconds: 100),
      Duration(milliseconds: 200),
      Duration(milliseconds: 400),
    ],
  }) async {
    final view = MjpegView(
      url: url,
      cacheWidth: cacheWidth,
      fadeIn: fadeIn,
      loading: (_) => const Text('connecting'),
      error: (_, _) => const Text('failed'),
      retrying: (_) => retrying ?? const Text('retrying'),
      reconnectDelays: reconnectDelays,
    );
    await tester.pumpWidget(
      MaterialApp(
        home: TickerMode(
          enabled: shown,
          child: expand ? SizedBox.expand(child: view) : view,
        ),
      ),
    );
    // The request is a couple of async gaps away from the first byte.
    await tester.pump();
    await tester.pump();
  }

  /// Fails the stream the view is reading.
  ///
  /// Through `runAsync`, because an error crossing `Stream.timeout` into an
  /// `async*` generator is one of the things fake async does not carry: the
  /// frames themselves arrive on a plain pump, an error does not (a device
  /// proves the real thing in `integration_test/camera_stream_test.dart`).
  Future<void> drop(WidgetTester tester) async {
    final failing = http.attempts.last;
    await tester.runAsync(() async {
      failing.addError(const SocketException('gone'));
      await Future<void>.delayed(const Duration(milliseconds: 20));
    });
    await tester.pump();
  }

  /// Ends every stream the test opened and takes the view down.
  ///
  /// The view closes the socket and lets the resulting error land rather than
  /// cancelling its subscription (see `_stop`), so with a transport that has no
  /// socket to close nothing ends the stream — and its idle timer outlives the
  /// test, which the binding reports as a leak.
  Future<void> quiesce(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.runAsync(() async {
      for (final attempt in http.attempts) {
        // Not awaited: the attempt a status answered was never listened to, and
        // closing a controller nobody reads never completes.
        if (!attempt.isClosed) unawaited(attempt.close());
      }
      await Future<void>.delayed(const Duration(milliseconds: 20));
    });
    await tester.pump();
  }

  testWidgets('a camera that never answers the request is tried again', (
    tester,
  ) async {
    http.silent = true;
    await show(tester);
    expect(http.attempts, hasLength(1));

    // Past the view's idle limit and its first backoff.
    await tester.pump(const Duration(seconds: 16));
    await tester.pump(const Duration(seconds: 1));

    expect(http.attempts.length, greaterThan(1));
    await quiesce(tester);
    // A real socket errors when it is closed; this request only runs out.
    await tester.pump(const Duration(seconds: 15));
  });

  testWidgets('reconnects after the stream drops, backing off as it goes', (
    tester,
  ) async {
    await show(tester);
    expect(http.attempts, hasLength(1));

    Future<void> dropAndWait(Duration delay) async {
      final before = http.attempts.length;
      await drop(tester);
      expect(find.text('failed'), findsOneWidget);
      // One tick short of the wait: a reconnect that fires here is one the
      // backoff is not applying.
      await tester.pump(delay - const Duration(milliseconds: 1));
      expect(http.attempts, hasLength(before));
      await tester.pump(const Duration(milliseconds: 2));
      await tester.pump();
      expect(
        http.attempts,
        hasLength(before + 1),
        reason: 'no reconnect after $delay',
      );
    }

    await dropAndWait(const Duration(milliseconds: 100));
    await dropAndWait(const Duration(milliseconds: 200));
    await dropAndWait(const Duration(milliseconds: 400));
    // The last delay repeats rather than growing without end.
    await dropAndWait(const Duration(milliseconds: 400));
    await quiesce(tester);
  });

  testWidgets('a frame puts the backoff back to the start', (tester) async {
    await show(tester);

    await drop(tester);
    await tester.pump(const Duration(milliseconds: 101));
    await tester.pump();
    expect(http.attempts, hasLength(2));

    http.attempts.last.add(tinyJpeg());
    await tester.pump();
    await tester.pump();
    expect(find.text('failed'), findsNothing);

    await drop(tester);
    // The first delay again, not the second one the next failure in a row
    // would otherwise take.
    await tester.pump(const Duration(milliseconds: 101));
    await tester.pump();
    expect(http.attempts, hasLength(3));
    await quiesce(tester);
  });

  group('fading in', () {
    double shown(WidgetTester tester) => tester
        .widget<Opacity>(
          find.ancestor(of: find.byType(Image), matching: find.byType(Opacity)),
        )
        .opacity;

    testWidgets('the first frame comes up from black, the next ones do not', (
      tester,
    ) async {
      await show(tester, fadeIn: true);

      http.attempts.last.add(tinyJpeg());
      await tester.pump();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      expect(shown(tester), inExclusiveRange(0, 1));

      await tester.pump(const Duration(seconds: 1));
      expect(shown(tester), 1);

      http.attempts.last.add(tinyJpeg());
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      expect(shown(tester), 1, reason: 'a later frame is not a new fade');
      await quiesce(tester);
    });

    testWidgets('a picture coming back after a drop is not faded again', (
      tester,
    ) async {
      await show(tester, fadeIn: true);
      http.attempts.last.add(tinyJpeg());
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));

      await drop(tester);
      await tester.pump(const Duration(milliseconds: 101));
      await tester.pump();
      http.attempts.last.add(tinyJpeg());
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      expect(shown(tester), 1);
      await quiesce(tester);
    });

    testWidgets('a different stream fades in again', (tester) async {
      await show(tester, fadeIn: true);
      http.attempts.last.add(tinyJpeg());
      await tester.pump();
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(shown(tester), 1);

      await show(
        tester,
        fadeIn: true,
        url: 'http://printer.test/other?token=t',
      );
      http.attempts.last.add(tinyJpeg());
      await tester.pump();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      expect(shown(tester), inExclusiveRange(0, 1));
      await quiesce(tester);
    });

    testWidgets('with animations off the first frame is simply there', (
      tester,
    ) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      await show(tester, fadeIn: true);

      http.attempts.last.add(tinyJpeg());
      await tester.pump();
      await tester.pump();

      expect(shown(tester), 1);
      await quiesce(tester);
    });

    testWidgets('left alone it never fades', (tester) async {
      await show(tester);

      http.attempts.last.add(tinyJpeg());
      await tester.pump();
      await tester.pump();

      expect(find.byType(Opacity), findsNothing);
      await quiesce(tester);
    });
  });

  testWidgets('leaves a status for the caller to act on', (tester) async {
    http.stream = 401;
    await show(tester);

    expect(find.text('failed'), findsOneWidget);
    // A re-mint changes the URL and starts a stream that way. Retrying on a
    // timer here would replay the stale token at the server every few seconds.
    await tester.pump(const Duration(seconds: 30));
    expect(http.attempts, hasLength(1));
    await quiesce(tester);
  });

  testWidgets('stops reconnecting once the view is gone', (tester) async {
    await show(tester);
    await drop(tester);

    await tester.pumpWidget(const MaterialApp(home: SizedBox()));
    await tester.pump(const Duration(seconds: 30));

    expect(http.attempts, hasLength(1));
  });

  testWidgets('drops the frame it stopped showing from the image cache', (
    tester,
  ) async {
    await show(tester);
    final cache = PaintingBinding.instance.imageCache;
    cache.clear();

    for (var i = 0; i < 5; i++) {
      http.attempts.last.add(tinyJpeg());
      await tester.pump();
    }

    // Every frame is a cache entry of its own — the key is the identity of the
    // byte list — so without the eviction this is five, and on a real stream it
    // is however many decoded frames fit in 100 MB.
    expect(
      cache.pendingImageCount + cache.liveImageCount,
      lessThanOrEqualTo(2),
    );
    await quiesce(tester);
  });

  /// Feeds one frame and reports what it left in the image cache.
  Future<int> cachedAfterOneFrame(WidgetTester tester) async {
    final cache = PaintingBinding.instance.imageCache;
    cache.clear();
    http.attempts.last.add(tinyJpeg());
    await tester.pump();
    await tester.pump();
    final held = cache.pendingImageCount + cache.liveImageCount;
    expect(held, greaterThan(0), reason: 'nothing was cached to evict');
    return held;
  }

  testWidgets('drops the frame it is still showing when the view goes', (
    tester,
  ) async {
    await show(tester);
    await cachedAfterOneFrame(tester);

    // `_show` only evicts the frame it replaced, so without the eviction in
    // `dispose` the last one outlives the screen — a decoded 1080p frame that
    // nothing will ever ask for again.
    await tester.pumpWidget(const SizedBox());
    final cache = PaintingBinding.instance.imageCache;
    expect(cache.pendingImageCount + cache.liveImageCount, 0);
    await quiesce(tester);
  });

  testWidgets('drops the frame it is still showing when the URL changes', (
    tester,
  ) async {
    await show(tester);
    await cachedAfterOneFrame(tester);

    await show(tester, url: 'http://printer.test/other-stream?token=t');
    final cache = PaintingBinding.instance.imageCache;
    expect(cache.pendingImageCount + cache.liveImageCount, 0);
    await quiesce(tester);
  });

  group('a re-minted token', () {
    testWidgets('leaves a live stream and its picture alone', (tester) async {
      await show(tester);
      final held = await cachedAfterOneFrame(tester);

      await show(tester, url: 'http://printer.test/stream?token=fresh');
      final cache = PaintingBinding.instance.imageCache;
      expect(http.clients, 1, reason: 'no second connection');
      expect(cache.pendingImageCount + cache.liveImageCount, held);
      await quiesce(tester);
    });

    testWidgets('is what the next reconnect carries', (tester) async {
      await show(tester);
      await cachedAfterOneFrame(tester);
      await show(tester, url: 'http://printer.test/stream?token=fresh');

      await drop(tester);
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pump();

      expect(http.urls.last.queryParameters['token'], 'fresh');
      await quiesce(tester);
    });

    testWidgets('restarts a stream that has no picture yet', (tester) async {
      await show(tester);

      await show(tester, url: 'http://printer.test/stream?token=fresh');

      expect(http.clients, 2);
      expect(http.urls.last.queryParameters['token'], 'fresh');
      await quiesce(tester);
    });
  });

  testWidgets('drops a frame decoded at the tile width too', (tester) async {
    await show(tester, cacheWidth: 64);
    await cachedAfterOneFrame(tester);

    await tester.pumpWidget(const SizedBox());
    final cache = PaintingBinding.instance.imageCache;
    expect(cache.pendingImageCount + cache.liveImageCount, 0);
    await quiesce(tester);
  });

  group('sameStreamExceptToken', () {
    const base = 'http://h:8000/api/v1/printers/1/camera/stream';

    test('a new token alone is the same stream', () {
      expect(sameStreamExceptToken('$base?token=a', '$base?token=b'), isTrue);
    });

    test('another printer, host or parameter is another stream', () {
      expect(
        sameStreamExceptToken(
          '$base?token=a',
          'http://h:8000/api/v1/printers/2/camera/stream?token=a',
        ),
        isFalse,
      );
      expect(
        sameStreamExceptToken('$base?token=a', 'http://other:8000/x?token=a'),
        isFalse,
      );
      expect(
        sameStreamExceptToken('$base?token=a&fps=2', '$base?token=b&fps=10'),
        isFalse,
      );
    });

    test('keeps the other parameters in the comparison', () {
      expect(
        sameStreamExceptToken('$base?fps=2&token=a', '$base?token=b&fps=2'),
        isTrue,
      );
    });

    test('gaining or losing the token is not a refresh', () {
      expect(sameStreamExceptToken(base, '$base?token=b'), isFalse);
      expect(sameStreamExceptToken('$base?token=a', base), isFalse);
    });

    test('an unparsable URL is never the same stream', () {
      expect(sameStreamExceptToken('http://[', '$base?token=b'), isFalse);
    });
  });

  testWidgets('does not retry a URL it cannot parse', (tester) async {
    // `Uri.parse` raises before a socket is opened, and the next attempt would
    // be handed the same string: retrying it is the same failure every eight
    // seconds for as long as the screen is open.
    await show(tester, url: 'http://[::1');

    expect(find.text('failed'), findsOneWidget);
    await tester.pump(const Duration(seconds: 30));
    expect(http.attempts, isEmpty);
    expect(http.clients, 1);
  });

  /// Feeds one frame, so the tests below have a picture the view can keep.
  Future<void> feedFrame(WidgetTester tester) async {
    http.attempts.last.add(tinyJpeg());
    await tester.pump();
    await tester.pump();
  }

  testWidgets('the retrying badge keeps its own size under tight constraints', (
    tester,
  ) async {
    // A parent that fills the screen (the full-screen camera inside its zoom)
    // hands the stack tight constraints; the badge must still sit in the corner
    // at its own size, not stretch over the frozen frame.
    await show(
      tester,
      expand: true,
      retrying: const SizedBox.square(key: Key('badge'), dimension: 20),
    );
    await feedFrame(tester);
    await drop(tester);

    expect(tester.getSize(find.byKey(const Key('badge'))), const Size(20, 20));
    expect(
      tester.getTopRight(find.byKey(const Key('badge'))),
      tester.getTopRight(find.byType(Image)),
    );
    await quiesce(tester);
  });

  testWidgets('keeps the last frame while the backoff is retrying', (
    tester,
  ) async {
    await show(tester);
    await feedFrame(tester);

    await drop(tester);
    // A blip is over before anyone has read an error message, so the picture
    // stays and only the indicator says the stream is being picked back up.
    expect(find.text('failed'), findsNothing);
    expect(find.text('retrying'), findsOneWidget);
    expect(find.byType(Image), findsOneWidget);

    // Still the same across the wait and the attempt it opens.
    await tester.pump(const Duration(milliseconds: 101));
    await tester.pump();
    expect(http.attempts, hasLength(2));
    expect(find.text('failed'), findsNothing);
    expect(find.text('retrying'), findsOneWidget);

    await feedFrame(tester);
    expect(find.text('retrying'), findsNothing);
    await quiesce(tester);
  });

  testWidgets('gives the picture up once the backoff has been through its '
      'delays', (tester) async {
    await show(tester);
    await feedFrame(tester);

    // One drop per delay is a blip; the one after it has outlived the whole
    // backoff, and a frozen picture is no longer the honest answer.
    for (final delay in const [100, 200, 400]) {
      await drop(tester);
      expect(find.text('failed'), findsNothing);
      await tester.pump(Duration(milliseconds: delay + 1));
      await tester.pump();
    }
    await drop(tester);

    expect(find.text('failed'), findsOneWidget);
    expect(find.text('retrying'), findsNothing);
    await quiesce(tester);
  });

  testWidgets('hands a status over even when a blip came first', (
    tester,
  ) async {
    await show(tester);
    await feedFrame(tester);
    await drop(tester);
    expect(find.text('failed'), findsNothing);

    // The caller re-mints the token on a 401, which it never sees while the
    // view is holding a picture in front of it.
    http.stream = 401;
    await tester.pump(const Duration(milliseconds: 101));
    await tester.pump();
    await tester.pump();
    expect(find.text('failed'), findsOneWidget);
    await quiesce(tester);
  });

  testWidgets('drops the frame cached at the old width when the width '
      'changes', (tester) async {
    await show(tester, cacheWidth: 64);
    await cachedAfterOneFrame(tester);

    // A phone turned to landscape: the same stream, decoded wider.
    await show(tester, cacheWidth: 128);
    await feedFrame(tester);
    await tester.pumpWidget(const SizedBox());

    // Only the frame at 64 px could still be here — every later one is evicted
    // under the width it was drawn at.
    final cache = PaintingBinding.instance.imageCache;
    expect(cache.pendingImageCount + cache.liveImageCount, 0);
    await quiesce(tester);
  });

  group('decode width', () {
    /// Feeds [wideJpeg] and returns the image the real codec decoded from it.
    Future<ui.Image> decoded(WidgetTester tester) async {
      http.attempts.last.add(wideJpeg());
      await tester.pump();
      await tester.pump();
      // The codec runs outside fake async, so it gets real time to finish in.
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 200)),
      );
      await tester.pump();
      final image = tester.widget<RawImage>(find.byType(RawImage)).image;
      expect(image, isNotNull, reason: 'the frame was not decoded');
      return image!;
    }

    testWidgets('a frame is decoded at cacheWidth, keeping its aspect', (
      tester,
    ) async {
      await show(tester, cacheWidth: 16);

      final image = await decoded(tester);
      expect((image.width, image.height), (16, 9));
      await quiesce(tester);
    });

    testWidgets('a zero cacheWidth decodes at the frame\'s own width', (
      tester,
    ) async {
      // What a box that has not been laid out yet measures; `ResizeImage`
      // with it fails an assert in the codec's target size.
      await show(tester, cacheWidth: 0);

      final image = await decoded(tester);
      expect((image.width, image.height), (32, 18));
      await quiesce(tester);
    });

    testWidgets('a frame narrower than cacheWidth is not blown up', (
      tester,
    ) async {
      await show(tester, cacheWidth: 64);

      final image = await decoded(tester);
      expect((image.width, image.height), (32, 18));
      await quiesce(tester);
    });
  });

  group('out of sight', () {
    /// The navigator of the screen [show] put the view on.
    NavigatorState navigator(WidgetTester tester) =>
        tester.state<NavigatorState>(find.byType(Navigator));

    /// Pushes [_coveringPage] and lets its transition finish — the navigator
    /// turns the tickers of the route underneath off only once it is covered.
    Future<void> cover(WidgetTester tester) async {
      unawaited(navigator(tester).push(_coveringPage()));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
    }

    Future<void> uncover(WidgetTester tester) async {
      navigator(tester).pop();
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      await tester.pump();
    }

    testWidgets('closes the stream under a covering route and keeps the '
        'picture', (tester) async {
      await show(tester);
      await feedFrame(tester);

      await cover(tester);

      expect(http.closed, 1, reason: 'the connection is still open');
      // A stream the view gave up on itself must not reconnect either.
      await tester.pump(const Duration(seconds: 30));
      expect(http.clients, 1);
      expect(find.byType(Image, skipOffstage: false), findsOneWidget);
      await quiesce(tester);
    });

    testWidgets('opens a stream again when the route on top goes, without a '
        'spinner', (tester) async {
      await show(tester);
      await feedFrame(tester);
      await cover(tester);

      await uncover(tester);

      expect(http.clients, 2);
      expect(http.clients - http.closed, 1, reason: 'one live connection');
      expect(find.text('connecting'), findsNothing);
      expect(find.byType(Image), findsOneWidget);
      await quiesce(tester);
    });

    testWidgets('keeps streaming under a dialog', (tester) async {
      await show(tester);
      await feedFrame(tester);

      // Not opaque: the view is still on screen around the dialog.
      unawaited(
        showDialog<void>(
          context: tester.element(find.byType(Image)),
          builder: (_) => const Text('dialog'),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));

      expect(http.closed, 0);
      http.attempts.last.add(tinyJpeg());
      await tester.pump();
      expect(find.byType(Image), findsOneWidget);
      await quiesce(tester);
    });

    testWidgets('cancels a reconnect that was waiting when it got covered', (
      tester,
    ) async {
      // Longer than the push transition, which is what turns tickers off.
      await show(tester, reconnectDelays: const [Duration(seconds: 5)]);
      await feedFrame(tester);
      await drop(tester);
      expect(find.text('retrying'), findsOneWidget);

      await cover(tester);
      await tester.pump(const Duration(seconds: 30));
      expect(http.clients, 1);

      // Back on screen is a fresh start: at once, not after the backoff.
      await uncover(tester);
      expect(http.clients, 2);
      await quiesce(tester);
    });

    testWidgets('does not connect on resume while covered', (tester) async {
      await show(tester);
      await feedFrame(tester);
      await cover(tester);

      for (final state in const [
        AppLifecycleState.inactive,
        AppLifecycleState.hidden,
        AppLifecycleState.paused,
        AppLifecycleState.hidden,
        AppLifecycleState.inactive,
        AppLifecycleState.resumed,
      ]) {
        tester.binding.handleAppLifecycleStateChanged(state);
      }
      await tester.pump();
      await tester.pump();

      expect(http.clients, 1);
      await quiesce(tester);
    });

    testWidgets('connects only once a hidden view is shown', (tester) async {
      // A tab that is not on screen builds its view with tickers off.
      await show(tester, shown: false);
      expect(http.clients, 0);

      await show(tester);
      expect(http.clients, 1);
      expect(http.attempts, hasLength(1));
      await quiesce(tester);
    });

    /// Steps the app into the background and back, the order Android reports.
    void background(WidgetTester tester) {
      for (final state in const [
        AppLifecycleState.inactive,
        AppLifecycleState.hidden,
        AppLifecycleState.paused,
      ]) {
        tester.binding.handleAppLifecycleStateChanged(state);
      }
      addTearDown(
        () => tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.resumed,
        ),
      );
    }

    void foreground(WidgetTester tester) {
      for (final state in const [
        AppLifecycleState.hidden,
        AppLifecycleState.inactive,
        AppLifecycleState.resumed,
      ]) {
        tester.binding.handleAppLifecycleStateChanged(state);
      }
    }

    /// A view whose URL the test changes the way a re-minted token does:
    /// through a rebuild of what is under it, wherever it is in the navigator.
    Future<ValueNotifier<String>> showListening(
      WidgetTester tester, {
      List<Duration> reconnectDelays = const [Duration(seconds: 5)],
    }) async {
      final url = ValueNotifier('http://printer.test/stream?token=old');
      addTearDown(url.dispose);
      await tester.pumpWidget(
        MaterialApp(
          home: ValueListenableBuilder(
            valueListenable: url,
            builder: (_, value, _) => MjpegView(
              url: value,
              reconnectDelays: reconnectDelays,
              loading: (_) => const Text('connecting'),
              error: (_, _) => const Text('failed'),
              retrying: (_) => const Text('retrying'),
            ),
          ),
        ),
      );
      await tester.pump();
      await tester.pump();
      await feedFrame(tester);
      return url;
    }

    void expectReconnectedOnFreshToken(WidgetTester tester) {
      expect(find.text('connecting'), findsNothing);
      expect(find.byType(Image), findsOneWidget);
      expect(http.clients, 2);
      expect(http.urls.last.queryParameters['token'], 'fresh');
    }

    testWidgets('keeps the frame of a covered stream across a re-minted '
        'token', (tester) async {
      final url = await showListening(tester);
      await cover(tester);

      // The hourly re-mint reaches the wall tiles under the camera too — here
      // in the same frame as the pop, the latest it could: the rebuild that
      // carries the token and the one that turns tickers back on are one
      // `update`, where `didUpdateWidget` runs before `didChangeDependencies`.
      url.value = 'http://printer.test/stream?token=fresh';
      await uncover(tester);

      expectReconnectedOnFreshToken(tester);
      await quiesce(tester);
    });

    testWidgets('comes back from the background on the token re-minted '
        'there', (tester) async {
      final url = await showListening(tester);
      background(tester);
      await tester.pump();

      // No frames in the background: the new URL reaches the view only in
      // the first one after resume, which comes after the resume callback.
      url.value = 'http://printer.test/stream?token=fresh';
      foreground(tester);
      await tester.pump();

      expectReconnectedOnFreshToken(tester);
      expect(http.urls.map((u) => u.queryParameters['token']), [
        'old',
        'fresh',
      ]);
      await quiesce(tester);
    });

    testWidgets('keeps the picture of a retrying stream across a re-minted '
        'token', (tester) async {
      final url = await showListening(tester);
      await drop(tester);
      expect(find.text('retrying'), findsOneWidget);

      url.value = 'http://printer.test/stream?token=fresh';
      await tester.pump();
      await tester.pump();

      expectReconnectedOnFreshToken(tester);
      await quiesce(tester);
    });

    testWidgets('does not connect when the app goes back before the first '
        'frame after resume', (tester) async {
      await showListening(tester);
      background(tester);
      await tester.pump();

      // A wake that the user turns straight back off: the vsync that resume
      // asked for still arrives, after the app is already in the background.
      foreground(tester);
      background(tester);
      tester.binding
        ..handleBeginFrame(null)
        ..handleDrawFrame();

      expect(http.clients, 1);
      await quiesce(tester);
    });

    group('a retrying stream keeps its picture, not the error,', () {
      Future<void> showRetrying(WidgetTester tester) async {
        // Longer than a push transition, so the retry is still pending.
        await show(tester, reconnectDelays: const [Duration(seconds: 5)]);
        await feedFrame(tester);
        await drop(tester);
        expect(find.text('retrying'), findsOneWidget);
      }

      testWidgets('when it is uncovered', (tester) async {
        await showRetrying(tester);
        await cover(tester);

        await uncover(tester);

        expect(find.text('failed'), findsNothing);
        expect(find.byType(Image), findsOneWidget);
        expect(http.clients, 2);
        await quiesce(tester);
      });

      testWidgets('when the app comes back', (tester) async {
        await showRetrying(tester);
        background(tester);
        await tester.pump();

        foreground(tester);
        await tester.pump();

        expect(find.text('failed'), findsNothing);
        expect(find.byType(Image), findsOneWidget);
        expect(http.clients, 2);
        await quiesce(tester);
      });
    });

    testWidgets('does not connect to a new URL while hidden', (tester) async {
      await show(tester);
      await feedFrame(tester);
      await show(tester, shown: false);

      await show(
        tester,
        url: 'http://printer.test/other-stream?token=t',
        shown: false,
      );
      expect(http.clients, 1);

      await show(tester, url: 'http://printer.test/other-stream?token=t');
      expect(http.clients, 2);
      expect(http.urls.last.path, '/other-stream');
      await quiesce(tester);
    });
  });
  group('keeping the frame under an error', () {
    final errorKey = UniqueKey();
    var errorBuilds = 0;
    setUp(() => errorBuilds = 0);

    Future<void> showKeeping(
      WidgetTester tester, {
      int restart = 0,
      String url = 'http://printer.test/stream?token=t',
      bool reduced = false,
      bool keep = true,
      List<Duration> delays = const [Duration(milliseconds: 100)],
    }) async {
      await tester.pumpWidget(
        MaterialApp(
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(disableAnimations: reduced),
            child: child!,
          ),
          home: SizedBox.expand(
            child: MjpegView(
              url: url,
              restart: restart,
              keepFrameOnError: keep,
              fadeIn: true,
              fit: BoxFit.cover,
              loading: (_) => const Text('connecting'),
              error: (_, _) {
                errorBuilds++;
                return ColoredBox(key: errorKey, color: Colors.orange);
              },
              retrying: (_) => const Text('retrying'),
              reconnectDelays: delays,
            ),
          ),
        ),
      );
      await tester.pump();
      await tester.pump();
    }

    /// A frame, then a connection that drops and is refused: the error with a
    /// frame behind it.
    Future<void> failAfterAFrame(WidgetTester tester) async {
      http.attempts.last.add(tinyJpeg());
      await tester.pump();
      await tester.pump();
      http.stream = 503;
      await drop(tester);
      await tester.pump(const Duration(milliseconds: 101));
      await tester.pump();
    }

    double errorOpacity(WidgetTester tester) => tester
        .widget<FadeTransition>(
          find
              .ancestor(
                of: find.byKey(errorKey),
                matching: find.byType(FadeTransition),
              )
              .first,
        )
        .opacity
        .value;

    testWidgets('the frame stays under the error', (tester) async {
      await showKeeping(tester);
      await failAfterAFrame(tester);

      expect(find.byKey(errorKey), findsOneWidget);
      expect(find.byType(Image), findsOneWidget);
      await quiesce(tester);
    });

    testWidgets('without the flag the error replaces the frame', (
      tester,
    ) async {
      await showKeeping(tester, keep: false);
      await failAfterAFrame(tester);

      expect(find.byKey(errorKey), findsOneWidget);
      expect(find.byType(Image), findsNothing);
      await quiesce(tester);
    });

    testWidgets('asking again keeps the error and the frame until a frame '
        'comes', (tester) async {
      await showKeeping(tester);
      await failAfterAFrame(tester);
      final before = http.attempts.length;
      http.stream = 200;

      await showKeeping(tester, restart: 1);
      await tester.pump();

      expect(http.attempts, hasLength(before + 1));
      expect(find.byKey(errorKey), findsOneWidget);
      expect(errorOpacity(tester), 1);
      expect(find.byType(Image), findsOneWidget);
      await quiesce(tester);
    });

    testWidgets('the error fades away over the first frame that comes back, '
        'and is not built again for it', (tester) async {
      await showKeeping(tester);
      await failAfterAFrame(tester);
      http.stream = 200;
      await showKeeping(tester, restart: 1);
      final built = errorBuilds;

      http.attempts.last.add(tinyJpeg());
      await tester.pump();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(errorOpacity(tester), inExclusiveRange(0, 1));

      await tester.pump(const Duration(seconds: 1));
      expect(find.byKey(errorKey), findsNothing);
      expect(find.byType(Image), findsOneWidget);
      expect(errorBuilds, built, reason: 'an error that is over is not asked');
      await quiesce(tester);
    });

    testWidgets('a first frame that follows an error does not fade in as '
        'well: the two together would dip to black', (tester) async {
      http.stream = 503;
      await showKeeping(tester);
      expect(find.byKey(errorKey), findsOneWidget);
      expect(find.byType(Image), findsNothing);
      http.stream = 200;

      await showKeeping(tester, restart: 1);
      http.attempts.last.add(tinyJpeg());
      await tester.pump();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      expect(find.byKey(errorKey), findsOneWidget, reason: 'still fading');
      expect(errorOpacity(tester), inExclusiveRange(0, 1));
      expect(
        tester
            .widget<Opacity>(
              find.ancestor(
                of: find.byType(Image),
                matching: find.byType(Opacity),
              ),
            )
            .opacity,
        1,
        reason: 'the picture is there at once, under the fading error',
      );
      await quiesce(tester);
    });

    testWidgets('with animations off the error is gone at once', (
      tester,
    ) async {
      await showKeeping(tester, reduced: true);
      await failAfterAFrame(tester);
      http.stream = 200;
      await showKeeping(tester, restart: 1, reduced: true);

      http.attempts.last.add(tinyJpeg());
      await tester.pump();
      await tester.pump();
      await tester.pump();

      expect(find.byKey(errorKey), findsNothing);
      await quiesce(tester);
    });

    testWidgets('a failure of the stream asked for again leaves the error '
        'where it is, and backs off as a fallback does, not as a blip', (
      tester,
    ) async {
      const delays = [Duration(milliseconds: 100), Duration(milliseconds: 700)];
      await showKeeping(tester, delays: delays);
      await failAfterAFrame(tester);
      http.stream = 200;
      await showKeeping(tester, restart: 1, delays: delays);
      final asked = http.attempts.length;

      await drop(tester);
      // The blip's first wait is 100 ms; a fallback that is already showing
      // waits the last one, 700 ms.
      await tester.pump(const Duration(milliseconds: 150));
      await tester.pump();

      expect(http.attempts, hasLength(asked), reason: 'no early reconnect');
      expect(find.byKey(errorKey), findsOneWidget);
      expect(errorOpacity(tester), 1);
      expect(find.text('retrying'), findsNothing);

      await tester.pump(const Duration(milliseconds: 600));
      await tester.pump();
      expect(http.attempts, hasLength(asked + 1));
      await quiesce(tester);
    });

    testWidgets('a new error while it shows does not rebuild what it draws', (
      tester,
    ) async {
      var mounts = 0;
      await tester.pumpWidget(
        MaterialApp(
          home: SizedBox.expand(
            child: MjpegView(
              url: 'http://printer.test/stream?token=t',
              keepFrameOnError: true,
              loading: (_) => const Text('connecting'),
              error: (_, _) => _Probe(onMount: () => mounts++),
              retrying: (_) => const Text('retrying'),
              reconnectDelays: const [Duration(milliseconds: 100)],
            ),
          ),
        ),
      );
      await tester.pump();
      await tester.pump();
      http.attempts.last.add(tinyJpeg());
      await tester.pump();
      await tester.pump();

      var failures = 0;

      /// Fails the attempt in progress with an exception of its own: the
      /// shared `drop` throws a `const` one, the same object every time.
      Future<void> fail() async {
        final failing = http.attempts.last;
        await tester.runAsync(() async {
          failing.addError(SocketException('gone ${failures++}'));
          await Future<void>.delayed(const Duration(milliseconds: 20));
        });
        await tester.pump();
      }

      Future<void> reopen() async {
        final before = http.attempts.length;
        await tester.pump(const Duration(milliseconds: 101));
        await tester.pump();
        expect(http.attempts.length, before + 1, reason: 'reconnected');
      }

      // The first failure is a blip, the second one is the fallback.
      await fail();
      await reopen();
      await fail();
      expect(mounts, 1);

      // Another failure, a new exception: the same fallback, not a new one.
      await reopen();
      await fail();
      expect(mounts, 1);
      await quiesce(tester);
    });

    testWidgets('a resume does not take the error away before a frame does', (
      tester,
    ) async {
      await showKeeping(tester);
      await failAfterAFrame(tester);
      http.stream = 200;

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      await tester.pump();
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));

      expect(find.byKey(errorKey), findsOneWidget);
      expect(errorOpacity(tester), 1);
      expect(find.text('retrying'), findsNothing);

      http.attempts.last.add(tinyJpeg());
      await tester.pump();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(errorOpacity(tester), inExclusiveRange(0, 1));
      await quiesce(tester);
    });

    testWidgets('asking again does not cut off a stream a resume has already '
        'opened for the error that is held', (tester) async {
      await showKeeping(tester);
      await failAfterAFrame(tester);
      http.stream = 200;
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      await tester.pump();
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump();
      await tester.pump();
      final opened = http.attempts.length;
      expect(find.byKey(errorKey), findsOneWidget, reason: 'still held');

      await showKeeping(tester, restart: 1);
      await tester.pump();

      expect(http.attempts, hasLength(opened));
      await quiesce(tester);
    });

    testWidgets('asking again is ignored while the stream is live', (
      tester,
    ) async {
      await showKeeping(tester);
      http.attempts.last.add(tinyJpeg());
      await tester.pump();
      await tester.pump();
      final before = http.attempts.length;

      await showKeeping(tester, restart: 1);
      await tester.pump();

      expect(http.attempts, hasLength(before));
      await quiesce(tester);
    });

    testWidgets('the picture is the same one before and after the error is '
        'gone, so the frame it holds is not lost', (tester) async {
      await showKeeping(tester);
      await failAfterAFrame(tester);
      http.stream = 200;
      await showKeeping(tester, restart: 1);
      http.attempts.last.add(tinyJpeg());
      await tester.pump();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      final during = tester.state(find.byType(Image));

      await tester.pump(const Duration(seconds: 1));

      expect(find.byKey(errorKey), findsNothing);
      expect(tester.state(find.byType(Image)), same(during));
      await quiesce(tester);
    });

    testWidgets('another stream does not inherit the error', (tester) async {
      await showKeeping(tester);
      await failAfterAFrame(tester);
      http.stream = 200;

      await showKeeping(tester, url: 'http://printer.test/other?token=t');

      expect(find.byKey(errorKey), findsNothing);
      await quiesce(tester);
    });
  });
}

/// Counts how often what an error draws is built from scratch.
class _Probe extends StatefulWidget {
  const _Probe({required this.onMount});

  final VoidCallback onMount;

  @override
  State<_Probe> createState() => _ProbeState();
}

class _ProbeState extends State<_Probe> {
  @override
  void initState() {
    super.initState();
    widget.onMount();
  }

  @override
  Widget build(BuildContext context) => const ColoredBox(color: Colors.orange);
}
