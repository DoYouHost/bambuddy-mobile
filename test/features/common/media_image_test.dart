import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:bambuddy_mobile/core/api/api_exceptions.dart';
import 'package:bambuddy_mobile/core/api/media_auth.dart';
import 'package:bambuddy_mobile/core/settings/server_profile.dart';
import 'package:bambuddy_mobile/providers.dart';
import 'package:bambuddy_mobile/features/common/media_image.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';

import '../../helpers.dart';
import 'picture_server.dart';

class _LostOnce extends Fake implements MediaAuthService {
  int asked = 0;

  @override
  Future<MediaAuth> auth({bool forceRefresh = false}) async => ++asked == 1
      ? throw const NetworkException(AppErrorCode.serverUnreachable)
      : const MediaAuth(queryToken: 'tok');
}

/// Mints tok1, tok2… and keeps the last until it is told to drop it.
class _Counting extends Fake implements MediaAuthService {
  int minted = 0;
  bool _kept = false;

  @override
  Future<MediaAuth> auth({bool forceRefresh = false}) async {
    if (!_kept) minted++;
    _kept = true;
    return MediaAuth(queryToken: 'tok$minted');
  }

  @override
  void invalidate() => _kept = false;
}

void main() {
  /// The `NetworkImage` the tile ended up with, unwrapped from the
  /// `ResizeImage` the decode cap puts around it.
  NetworkImage source(WidgetTester tester) {
    final image = tester.widget<Image>(find.byType(Image));
    final provider = image.image;
    return (provider is ResizeImage ? provider.imageProvider : provider)
        as NetworkImage;
  }

  Future<void> pump(
    WidgetTester tester, {
    required Override auth,
    Override? profile,
    String path = '/api/v1/archives/7/thumbnail',
  }) async {
    await tester.pumpWidget(
      ProviderScope(
        retry: neverRetry,
        overrides: [profile ?? fakeServerProfileOverride(), auth],
        child: plApp(
          MediaImage(
            path: path,
            width: 52,
            height: 52,
            placeholder: (status) => Text('placeholder:${status.name}'),
          ),
        ),
      ),
    );
    await tester.pump();
  }

  testWidgets('a credential lost to the connection is asked for again', (
    tester,
  ) async {
    final auth = _LostOnce();
    await pump(tester, auth: mediaAuthServiceProvider.overrideWithValue(auth));
    expect(find.text('placeholder:unauthenticated'), findsOneWidget);

    await tester.pump(pictureTokenRetryAfter);
    await tester.pump();
    expect(auth.asked, 2);
    expect(source(tester).url, endsWith('?token=tok'));
  });

  testWidgets('pictures refused together ask for one new token', (
    tester,
  ) async {
    final server = PictureServer()
      ..status = (token) => token == 'tok1' ? 401 : 404;
    debugNetworkImageHttpClientProvider = () => server;
    addTearDown(() => debugNetworkImageHttpClientProvider = null);
    final auth = _Counting();
    await tester.pumpWidget(
      ProviderScope(
        retry: neverRetry,
        overrides: [
          fakeServerProfileOverride(),
          mediaAuthServiceProvider.overrideWithValue(auth),
        ],
        child: plApp(
          Column(
            children: [
              for (var i = 0; i < 3; i++)
                MediaImage(
                  path: '/api/v1/archives/$i/thumbnail',
                  placeholder: (status) => Text(status.name),
                ),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(server.tokens, [
      for (final token in ['tok1', 'tok2'])
        for (var i = 0; i < 3; i++) token,
    ]);
    expect(auth.minted, 2);
    debugNetworkImageHttpClientProvider = null;
  });

  for (final lost in [false, true]) {
    testWidgets('a new server never gets the credential of the last, its own '
        '${lost ? 'lost' : 'on its way'}', (tester) async {
      final profile = SwitchableProfile.at('http://a.lan');
      final next = Completer<MediaAuth>();
      await pump(
        tester,
        profile: serverProfileProvider.overrideWith(() => profile),
        auth: mediaAuthProvider.overrideWith(
          (ref) => ref.watch(serverProfileProvider)!.baseUrl == 'http://a.lan'
              ? Future.value(const MediaAuth(headers: {'X-API-Key': 'a'}))
              : next.future,
        ),
      );
      expect(source(tester).url, startsWith('http://a.lan'));

      profile.moveTo('http://b.lan');
      await tester.pump();
      expect(find.byType(Image), findsNothing);
      if (!lost) return;

      next.completeError(
        const NetworkException(AppErrorCode.serverUnreachable),
      );
      await tester.pump();
      expect(find.byType(Image), findsNothing);
      // Asked for again, as the retry of a lost one does.
      ProviderScope.containerOf(
        tester.element(find.byType(MediaImage)),
      ).invalidate(mediaAuthProvider);
      await tester.pump();
      expect(find.byType(Image), findsNothing);
    });
  }

  testWidgets('a token session signs the URL and sends no headers', (
    tester,
  ) async {
    await pump(tester, auth: mediaAuthOverride());

    expect(
      source(tester).url,
      '$fakeServerBaseUrl/api/v1/archives/7/thumbnail?token=tok',
    );
    expect(source(tester).headers, anyOf(isNull, isEmpty));
  });

  testWidgets('an API-key session sends the header and leaves the URL bare', (
    tester,
  ) async {
    // The server refuses a media token minted by an API key, so the credential
    // has nowhere to go but a header — and the URL must stay clean, or the
    // stale-token branch on the server rejects the request before the header
    // is ever read.
    await pump(
      tester,
      auth: mediaAuthProvider.overrideWith(
        (ref) async => const MediaAuth(headers: {'X-API-Key': 'bb_key'}),
      ),
    );

    expect(
      source(tester).url,
      '$fakeServerBaseUrl/api/v1/archives/7/thumbnail',
    );
    expect(source(tester).headers, {'X-API-Key': 'bb_key'});
  });

  testWidgets('a path that already has a query keeps it', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        retry: neverRetry,
        overrides: [fakeServerProfileOverride(), mediaAuthOverride()],
        child: plApp(
          MediaImage(
            path: '/api/v1/printers/1/cover?view=top',
            placeholder: (_) => const SizedBox.shrink(),
          ),
        ),
      ),
    );
    await tester.pump();

    expect(
      source(tester).url,
      '$fakeServerBaseUrl/api/v1/printers/1/cover?view=top&token=tok',
    );
  });

  testWidgets('no server profile is unavailable, never a spinner that spins '
      'for good', (tester) async {
    await pump(
      tester,
      auth: mediaAuthOverride(),
      profile: noServerProfileOverride,
    );

    expect(find.text('placeholder:unavailable'), findsOneWidget);
    expect(find.byType(Image), findsNothing);
  });

  testWidgets('a credential that will not mint reads as unauthenticated', (
    tester,
  ) async {
    await pump(
      tester,
      auth: mediaAuthProvider.overrideWith(
        (ref) async => throw Exception('no mint'),
      ),
    );
    await tester.pump();

    expect(find.text('placeholder:unauthenticated'), findsOneWidget);
  });

  testWidgets('a bounded box caps the decode width and not the height', (
    tester,
  ) async {
    // Capping both makes ResizeImage decode to exactly the box, which stretches
    // a render of another shape instead of letting BoxFit.cover crop it.
    await pump(tester, auth: mediaAuthOverride());

    final resize =
        tester.widget<Image>(find.byType(Image)).image as ResizeImage;
    expect(resize.width, isNotNull);
    expect(resize.height, isNull);
  });

  testWidgets(
    'zoom widens the decode, so the cropped-in part keeps its pixels',
    (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          retry: neverRetry,
          overrides: [fakeServerProfileOverride(), mediaAuthOverride()],
          child: plApp(
            MediaImage(
              path: '/api/v1/archives/7/thumbnail',
              width: 50,
              height: 50,
              zoom: 2,
              placeholder: (_) => const SizedBox.shrink(),
            ),
          ),
        ),
      );
      await tester.pump();

      final resize =
          tester.widget<Image>(find.byType(Image)).image as ResizeImage;
      final dpr = tester.view.devicePixelRatio;
      expect(resize.width, (50 * 2 * dpr).round());
    },
  );

  testWidgets('an unbounded box caps no decode resolution', (tester) async {
    // `cacheWidth` is computed from the box; a photo told to fill the screen
    // has no width to compute from, and `double.infinity` would round to a
    // nonsense target.
    await tester.pumpWidget(
      ProviderScope(
        retry: neverRetry,
        overrides: [fakeServerProfileOverride(), mediaAuthOverride()],
        child: plApp(
          MediaImage(
            path: '/api/v1/archives/7/photos/finish.jpg',
            width: double.infinity,
            height: double.infinity,
            fit: BoxFit.contain,
            placeholder: (_) => const SizedBox.shrink(),
          ),
        ),
      ),
    );
    await tester.pump();

    expect(tester.widget<Image>(find.byType(Image)).image, isA<NetworkImage>());
  });

  group('in demo mode', () {
    final demo = serverProfileOverride(
      const ServerProfile(baseUrl: 'http://demo', authMode: AuthMode.none),
    );

    testWidgets('draws the picture the demo ships, without a credential', (
      tester,
    ) async {
      await pump(
        tester,
        auth: mediaAuthOverride(),
        profile: demo,
        path: '/api/v1/archives/40/thumbnail',
      );

      final provider = tester.widget<Image>(find.byType(Image)).image;
      expect(
        ((provider is ResizeImage ? provider.imageProvider : provider)
                as AssetImage)
            .assetName,
        'assets/demo/thumbs/bag-dispenser.webp',
      );
    });

    testWidgets('says unavailable where the demo has no picture', (
      tester,
    ) async {
      await pump(
        tester,
        auth: mediaAuthOverride(),
        profile: demo,
        path: '/api/v1/library/files/9/thumbnail',
      );

      expect(find.text('placeholder:unavailable'), findsOneWidget);
    });
  });

  group('a picture arriving', () {
    final demo = serverProfileOverride(
      const ServerProfile(baseUrl: 'http://demo', authMode: AuthMode.none),
    );

    /// Mounts a demo thumbnail (the one picture a host test can really decode)
    /// and lets the asset load, so the first frame is the next pump.
    // The first load is the one that fades; a decoded picture comes back from
    // the image cache in the same frame and is shown as it is.
    setUp(() {
      imageCache.clear();
      imageCache.clearLiveImages();
    });

    Future<void> load(
      WidgetTester tester, {
      bool reduceMotion = false,
      Widget Function(MediaImageStatus status)? placeholder,
    }) async {
      await tester.pumpWidget(
        ProviderScope(
          retry: neverRetry,
          overrides: [demo, mediaAuthOverride()],
          child: plApp(
            MediaImage(
              path: '/api/v1/archives/40/thumbnail',
              width: 52,
              height: 52,
              zoom: 1.4,
              placeholder:
                  placeholder ?? (status) => Text('placeholder:${status.name}'),
            ),
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(
                context,
              ).copyWith(disableAnimations: reduceMotion),
              child: child!,
            ),
          ),
        ),
      );
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 300)),
      );
    }

    testWidgets('fades in over the placeholder instead of replacing it', (
      tester,
    ) async {
      await load(tester);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      expect(find.text('placeholder:loading'), findsOneWidget);
      final fading = tester.widget<Opacity>(
        find.descendant(
          of: find.byType(MediaImage),
          matching: find.byType(Opacity),
        ),
      );
      expect(fading.opacity, inExclusiveRange(0, 1));
    });

    testWidgets('leaves only the picture once it has arrived', (tester) async {
      await load(tester);
      await tester.pump();
      await tester.pumpAndSettle();

      expect(find.text('placeholder:loading'), findsNothing);
      expect(find.byType(Image), findsOneWidget);
    });

    testWidgets('is not played where animations are off', (tester) async {
      await load(tester, reduceMotion: true);
      await tester.pump();

      expect(find.text('placeholder:loading'), findsNothing);
      expect(
        find.descendant(
          of: find.byType(MediaImage),
          matching: find.byType(Opacity),
        ),
        findsNothing,
      );
    });

    testWidgets('keeps the placeholder at its own size under a zoomed '
        'picture', (tester) async {
      await load(
        tester,
        placeholder: (_) =>
            const SizedBox(key: Key('placeholder'), width: 52, height: 52),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      // The zoom is applied outside, to everything inside; the counter-scale
      // brings the placeholder back to the size it has before the fade.
      // `getSize` reports the layout box; the zoom is a paint transform, so the
      // drawn size is the distance between the corners.
      final tile = find.byKey(const Key('placeholder'));
      final drawn = tester.getBottomRight(tile) - tester.getTopLeft(tile);
      expect(drawn.dx, closeTo(52, 0.01));
      expect(drawn.dy, closeTo(52, 0.01));
    });

    testWidgets('a picture already in the image cache is there at once', (
      tester,
    ) async {
      await load(tester);
      await tester.pump();
      await tester.pumpAndSettle();

      // The same picture again, as when a list scrolls back over it.
      await tester.pumpWidget(const SizedBox());
      await load(tester);
      await tester.pump();

      expect(find.text('placeholder:loading'), findsNothing);
      expect(
        find.descendant(
          of: find.byType(MediaImage),
          matching: find.byType(Opacity),
        ),
        findsNothing,
      );
    });
  });

  // A picture over a real connection: the one place the swap of a loaded
  // picture, a slow one and a refused one can be told apart. A host test's own
  // HTTP client answers 400 to everything, so the real one is put back.
  group('over a connection', () {
    final png = base64Decode(
      'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNkYPhfDwACh'
      'wGA60e6kgAAAABJRU5ErkJggg==',
    );
    const tile = Key('tile');
    late HttpServer server;
    final gates = <String, Completer<void>>{};

    setUp(() async {
      imageCache.clear();
      imageCache.clearLiveImages();
      gates.clear();
      final previous = HttpOverrides.current;
      HttpOverrides.global = null;
      addTearDown(() => HttpOverrides.global = previous);
      // A kept-alive connection holds a 15 s timer, which the test clock then
      // reports as pending; connections that close at once leave none.
      final client = HttpClient()..idleTimeout = Duration.zero;
      debugNetworkImageHttpClientProvider = () => client;
      addTearDown(() => client.close(force: true));
      server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      server.listen((request) async {
        final path = request.uri.path;
        await gates[path]?.future;
        if (path.startsWith('/bad')) {
          request.response.statusCode = 404;
        } else if (path.startsWith('/chunk')) {
          // Half of the bytes, then a wait: the picture is streaming in, which
          // is what a real server's answer to a big thumbnail looks like.
          request.response
            ..bufferOutput = false
            ..headers.contentType = ContentType('image', 'png')
            ..contentLength = png.length
            ..add(png.sublist(0, 30));
          await request.response.flush();
          await gates['mid$path']?.future;
          request.response.add(png.sublist(30));
        } else {
          request.response
            ..headers.contentType = ContentType('image', 'png')
            ..add(png);
        }
        await request.response.close();
      });
      addTearDown(() => server.close(force: true));
    });

    // The hook is a painting debug variable, which the framework checks is back
    // to null before a test's tear-downs run.
    void connected(
      String name,
      Future<void> Function(WidgetTester tester) body,
    ) => testWidgets(name, (tester) async {
      try {
        await body(tester);
        // Lets the connection's zero-length close timer fire.
        await tester.pump(const Duration(seconds: 1));
      } finally {
        debugNetworkImageHttpClientProvider = null;
      }
    });

    // The same overrides on every mount: new ones would restart the credential,
    // and the placeholder of its loading frame would stand in for the picture.
    late List<Override> overrides;

    late SwitchableProfile profile;

    setUp(() {
      profile = SwitchableProfile.at('http://127.0.0.1:${server.port}');
      overrides = [
        serverProfileProvider.overrideWith(() => profile),
        mediaAuthOverride(),
      ];
    });

    Future<void> mount(
      WidgetTester tester,
      String path, {
      double placeholderSize = 52,
      double zoom = 1.4,
      Key? imageKey,
      bool reduceMotion = false,
    }) async {
      await tester.pumpWidget(
        ProviderScope(
          retry: neverRetry,
          overrides: overrides,
          // Aligned, or the route's tight constraints stretch the placeholder.
          child: plApp(
            Align(
              alignment: Alignment.topLeft,
              child: MediaImage(
                path: path,
                width: 52,
                height: 52,
                zoom: zoom,
                imageKey: imageKey,
                placeholder: (status) => SizedBox(
                  key: tile,
                  width: placeholderSize,
                  height: placeholderSize,
                  child: Text(status.name),
                ),
              ),
            ),
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(
                context,
              ).copyWith(disableAnimations: reduceMotion),
              child: child!,
            ),
          ),
        ),
      );
    }

    /// Lets the request, the response and the decode happen: real I/O, which
    /// the test clock does not drive, so it takes several short rounds.
    Future<void> network(WidgetTester tester) async {
      for (var i = 0; i < 5; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 100)),
        );
        await tester.pump();
      }
    }

    /// Rounds of real I/O until the picture's first frame is on screen and its
    /// fade has begun but not ended.
    Future<void> untilFading(WidgetTester tester) async {
      for (var i = 0; i < 60; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 20)),
        );
        await tester.pump(const Duration(milliseconds: 10));
        if (find
            .byKey(const ValueKey('arriving-picture'))
            .evaluate()
            .isNotEmpty) {
          return;
        }
      }
      fail('the picture never began to fade in');
    }

    /// The size the placeholder is drawn at: the distance between its corners,
    /// since the crop's zoom is a paint transform `getSize` does not see.
    Size drawn(WidgetTester tester) {
      final d =
          tester.getBottomRight(find.byKey(tile)) -
          tester.getTopLeft(find.byKey(tile));
      return Size(d.dx, d.dy);
    }

    connected('a slow picture waits under a placeholder drawn at 52 dp, '
        'not at the zoom of the crop', (tester) async {
      gates['/slow'] = Completer<void>();
      await mount(tester, '/slow');
      await network(tester);

      expect(find.text('loading'), findsOneWidget);
      expect(drawn(tester), const Size(52, 52));
      gates['/slow']!.complete();
      await network(tester);
      await tester.pumpAndSettle();
    });

    connected('a refused picture shows its placeholder at 52 dp too', (
      tester,
    ) async {
      await mount(tester, '/bad');
      await network(tester);
      await tester.pump();

      expect(find.text('unavailable'), findsOneWidget);
      expect(drawn(tester), const Size(52, 52));
    });

    connected('a picture that is replaced keeps the old one on screen '
        'until the new one is there, and does not fade from a placeholder', (
      tester,
    ) async {
      await mount(tester, '/a');
      await network(tester);
      await tester.pumpAndSettle();
      expect(find.byKey(tile), findsNothing);

      gates['/b'] = Completer<void>();
      await mount(tester, '/b');
      await tester.pump();
      await network(tester);

      expect(find.byKey(tile), findsNothing, reason: 'gapless: A stays');
      expect(find.byType(RawImage), findsOneWidget);

      gates['/b']!.complete();
      await network(tester);
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.byKey(tile), findsNothing, reason: 'B does not fade in');
      await tester.pumpAndSettle();
    });

    connected('a picture streaming in does not hide the one it replaces', (
      tester,
    ) async {
      await mount(tester, '/a');
      await network(tester);
      await tester.pumpAndSettle();

      gates['mid/chunk'] = Completer<void>();
      await mount(tester, '/chunk');
      await network(tester);

      expect(find.byKey(tile), findsNothing, reason: 'the old one stays');
      gates['mid/chunk']!.complete();
      await network(tester);
      await tester.pumpAndSettle();
      expect(find.byKey(tile), findsNothing);
    });

    connected('a picture replaced while it is still fading in is kept, not '
        'swapped for a placeholder', (tester) async {
      await mount(tester, '/a');
      await untilFading(tester);

      gates['/b'] = Completer<void>();
      await mount(tester, '/b');
      await tester.pump();
      await network(tester);

      expect(find.byKey(tile), findsNothing);
      gates['/b']!.complete();
      await network(tester);
      await tester.pumpAndSettle();
    });

    connected('a placeholder smaller than the box stays in the middle of it '
        'while the picture fades in', (tester) async {
      await mount(tester, '/a', placeholderSize: 20);
      await untilFading(tester);

      final tileBox = find.byKey(tile);
      final centre =
          (tester.getTopLeft(tileBox) + tester.getBottomRight(tileBox)) / 2;
      expect(centre.dx, closeTo(26, 0.01));
      expect(centre.dy, closeTo(26, 0.01));
      await tester.pumpAndSettle();
    });

    connected('a picture that arrives after the server was gone is an arrival '
        'again, under a placeholder', (tester) async {
      await mount(tester, '/a');
      await network(tester);
      await tester.pumpAndSettle();

      // The server goes away, the path moves on, the server comes back.
      profile.set(null);
      await tester.pump();
      gates['/c'] = Completer<void>();
      await mount(tester, '/c');
      profile.moveTo('http://127.0.0.1:${server.port}');
      await tester.pump();
      await network(tester);

      expect(find.text('loading'), findsOneWidget);
      gates['/c']!.complete();
      await network(tester);
      await tester.pumpAndSettle();
    });

    connected('with animations off a picture still waits under its '
        'placeholder', (tester) async {
      gates['/slow'] = Completer<void>();
      await mount(tester, '/slow', reduceMotion: true);
      await network(tester);

      expect(find.text('loading'), findsOneWidget);
      gates['/slow']!.complete();
      await network(tester);
      await tester.pumpAndSettle();
      expect(find.byKey(tile), findsNothing);
    });

    connected('a zoom that stops or starts under a loaded picture makes the '
        'next one an arrival again', (tester) async {
      await mount(tester, '/a');
      await network(tester);
      await tester.pumpAndSettle();

      gates['/c'] = Completer<void>();
      await mount(tester, '/c', zoom: 1);
      await tester.pump();
      await network(tester);

      expect(find.text('loading'), findsOneWidget);
      gates['/c']!.complete();
      await network(tester);
      await tester.pumpAndSettle();
    });

    connected('a placeholder smaller than the box is where the fade will put '
        'it while the picture loads', (tester) async {
      gates['/slow'] = Completer<void>();
      await mount(tester, '/slow', placeholderSize: 20);
      await network(tester);

      final tileBox = find.byKey(tile);
      final centre =
          (tester.getTopLeft(tileBox) + tester.getBottomRight(tileBox)) / 2;
      expect(centre.dx, closeTo(26, 0.01));
      expect(centre.dy, closeTo(26, 0.01));
      gates['/slow']!.complete();
      await network(tester);
      await tester.pumpAndSettle();
    });

    connected('a new image key under a loaded picture makes the next one an '
        'arrival again', (tester) async {
      await mount(tester, '/a', imageKey: const ValueKey('a'));
      await network(tester);
      await tester.pumpAndSettle();

      gates['/c'] = Completer<void>();
      await mount(tester, '/c', imageKey: const ValueKey('c'));
      await tester.pump();
      await network(tester);

      expect(find.text('loading'), findsOneWidget);
      gates['/c']!.complete();
      await network(tester);
      await tester.pumpAndSettle();
    });
  });
}
