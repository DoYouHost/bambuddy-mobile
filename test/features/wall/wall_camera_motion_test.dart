import 'dart:async';
import 'dart:io';

import 'package:bambuddy_mobile/core/api/api_exceptions.dart';
import 'package:bambuddy_mobile/features/camera/camera_view.dart';
import 'package:bambuddy_mobile/features/camera/mjpeg_view.dart';
import 'package:bambuddy_mobile/features/wall/wall_camera.dart';
import 'package:bambuddy_mobile/providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../fixtures/tiny_jpeg.dart';
import '../../helpers.dart';
import '../../helpers/scripted_camera.dart';

/// What a camera tile does when its stream falls away to snapshots and comes
/// back: the picture never goes dark between them, and each change is a fade.
void main() {
  // One for the whole file: `NetworkImage` keeps the first `HttpClient` it
  // makes for the rest of the run, so a server made per test would answer the
  // first test's snapshots only.
  final server = ScriptedCamera();
  HttpOverrides? previous;

  setUp(() {
    server
      ..stream = 200
      ..snapshot = 200
      ..urls.clear()
      ..attempts.clear();
    previous = HttpOverrides.current;
    HttpOverrides.global = server;
  });

  tearDown(() => HttpOverrides.global = previous);

  Future<void> pumpCamera(
    WidgetTester tester, {
    bool reduced = false,
    Future<String> Function()? mint,
    SwitchableProfile? profile,
  }) => pumpPhone(
    tester,
    const Center(
      child: SizedBox(
        width: 260,
        height: 170,
        child: WallCamera(printerId: 1, cacheWidth: 260),
      ),
    ),
    overrides: [
      if (profile == null)
        fakeServerProfileOverride()
      else ...[
        serverProfileProvider.overrideWith(() => profile),
        inertStatusesOverride,
      ],
      cameraTokenProvider.overrideWith((ref) {
        // As the real one: a new server is a new token.
        ref.watch(serverProfileProvider);
        return mint?.call() ?? Future.value('tok');
      }),
    ],
    builder: (context, child) => MediaQuery(
      data: MediaQuery.of(context).copyWith(disableAnimations: reduced),
      child: child!,
    ),
  );

  Future<void> frames(WidgetTester tester) async {
    await tester.pump();
    await tester.pump();
  }

  /// A live frame, then a stream that drops and is refused (503 is the
  /// server's answer while the camera is busy), up to the moment the tile has
  /// fallen to snapshots and the first one has not arrived yet.
  Future<void> fallBack(WidgetTester tester, {bool reduced = false}) async {
    await pumpCamera(tester, reduced: reduced);
    await frames(tester);
    server.attempts.last.add(tinyJpeg());
    await frames(tester);
    server.stream = 503;
    final failing = server.attempts.last;
    await tester.runAsync(() async {
      failing.addError(const SocketException('gone'));
      await Future<void>.delayed(const Duration(milliseconds: 20));
    });
    await tester.pump();
    await tester.pump(const Duration(seconds: 1, milliseconds: 1));
    await frames(tester);
  }

  /// Waits for the snapshot's decode, which runs on a real thread.
  Future<void> untilArrived(WidgetTester tester) async {
    for (var i = 0; i < 100; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await tester.pump();
      final raw = find.byType(RawImage).evaluate();
      if (raw.isNotEmpty &&
          tester.widget<RawImage>(find.byType(RawImage).last).image != null) {
        break;
      }
    }
    await frames(tester);
  }

  Future<void> quiesce(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.runAsync(() async {
      for (final attempt in server.attempts) {
        if (!attempt.isClosed) unawaited(attempt.close());
      }
      await Future<void>.delayed(const Duration(milliseconds: 20));
    });
    await tester.pump();
  }

  double opacityAbove(WidgetTester tester, Finder of) => tester
      .widget<FadeTransition>(
        find.ancestor(of: of, matching: find.byType(FadeTransition)).first,
      )
      .opacity
      .value;

  /// The "live paused" marker's own fade.
  double pill(WidgetTester tester) =>
      opacityAbove(tester, find.text(pl.wallLivePaused));

  /// The snapshot's own fade: its picture is the last one in the tile.
  double snapshot(WidgetTester tester) =>
      opacityAbove(tester, find.byType(Image).last);

  /// Everything the snapshot layer sits in, which fades out when the stream is
  /// back: the second fade above the marker, after the marker's own.
  double layer(WidgetTester tester) => tester
      .widget<FadeTransition>(
        find
            .ancestor(
              of: find.text(pl.wallLivePaused),
              matching: find.byType(FadeTransition),
            )
            .at(1),
      )
      .opacity
      .value;

  int asked(String path) =>
      server.urls.where((u) => u.path.endsWith(path)).length;

  testWidgets('the last live frame stays under the tile until the first '
      'snapshot arrives, with the spinner saying it is not live', (
    tester,
  ) async {
    await fallBack(tester);

    expect(
      find.byType(Image),
      findsNWidgets(2),
      reason: 'the frozen frame and the snapshot waiting to arrive',
    );
    expect(find.byType(CameraRetryingBadge), findsOneWidget);
    expect(pill(tester), 0);
    expect(snapshot(tester), 0);
    await quiesce(tester);
  });

  testWidgets('the snapshot then fades in over it, and the marker with it', (
    tester,
  ) async {
    await fallBack(tester);
    await untilArrived(tester);
    await tester.pump(const Duration(milliseconds: 100));

    expect(snapshot(tester), inExclusiveRange(0, 1));
    expect(pill(tester), inExclusiveRange(0, 1));

    await tester.pump(const Duration(seconds: 1));
    expect(snapshot(tester), 1);
    expect(pill(tester), 1);
    expect(find.byType(CameraRetryingBadge), findsNothing);
    await quiesce(tester);
  });

  testWidgets('the next snapshot replaces it outright, as it always did', (
    tester,
  ) async {
    await fallBack(tester);
    await untilArrived(tester);
    await tester.pump(const Duration(seconds: 1));
    final before = asked('/snapshot');

    await tester.pump(WallCamera.snapshotEvery);
    // Before the new one has arrived: the old one must not be fading away.
    await tester.pump(const Duration(milliseconds: 100));
    expect(snapshot(tester), 1, reason: 'a later snapshot is not a new fade');
    expect(pill(tester), 1);

    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 50)),
    );
    await tester.pump();
    expect(asked('/snapshot'), greaterThan(before));
    expect(snapshot(tester), 1);
    await quiesce(tester);
  });

  testWidgets('a snapshot that does not come leaves the frozen frame under '
      'the marker, not a dark tile or a spinner for ever', (tester) async {
    server.snapshot = 404;
    await fallBack(tester);
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 100)),
    );
    await frames(tester);
    await tester.pump(const Duration(seconds: 1));

    expect(pill(tester), 1);
    expect(find.byType(CameraRetryingBadge), findsNothing);
    expect(find.byType(RawImage), findsWidgets);
    await quiesce(tester);
  });

  group('when the stream is back', () {
    /// The tile asks again after a refusal once [WallCamera.restreamAfter]
    /// has passed, and the stream answers with a frame.
    Future<void> comeBack(WidgetTester tester) async {
      server.stream = 200;
      await tester.pump(WallCamera.restreamAfter);
      await frames(tester);
      server.attempts.last.add(tinyJpeg());
      await frames(tester);
    }

    testWidgets('the snapshot is still there in the first frame, then fades '
        'out over the live picture and takes the marker with it', (
      tester,
    ) async {
      await fallBack(tester);
      await untilArrived(tester);
      await tester.pump(const Duration(seconds: 1));

      await comeBack(tester);
      expect(layer(tester), closeTo(1, 0.05), reason: 'no dark gap');

      await tester.pump(const Duration(milliseconds: 100));
      expect(layer(tester), inExclusiveRange(0, 1));
      expect(find.text(pl.wallLivePaused), findsOneWidget);

      await tester.pump(const Duration(seconds: 1));
      expect(find.text(pl.wallLivePaused), findsNothing);
      expect(find.byType(Image), findsOneWidget);
      await quiesce(tester);
    });

    testWidgets('the snapshots stop, and no stale restream is started', (
      tester,
    ) async {
      await fallBack(tester);
      await untilArrived(tester);
      await tester.pump(const Duration(seconds: 1));
      await comeBack(tester);
      await tester.pump(const Duration(seconds: 1));
      final shots = asked('/snapshot');
      final streams = asked('/stream');

      // The refusal's own timer is long over and must not fire again for an
      // error that has been dealt with: it would restart a healthy stream.
      await tester.pump(WallCamera.restreamAfter * 3);
      await frames(tester);

      expect(asked('/snapshot'), shots);
      expect(asked('/stream'), streams);
      await quiesce(tester);
    });
  });

  group('with tokens that expire', () {
    testWidgets('a new server is never asked with the old one\'s token', (
      tester,
    ) async {
      final profile = SwitchableProfile.at('http://a.lan');
      final gate = Completer<void>();
      var mints = 0;
      await pumpCamera(
        tester,
        profile: profile,
        mint: () async {
          final n = ++mints;
          if (n == 2) await gate.future;
          return 'tok$n';
        },
      );
      await frames(tester);
      List<String?> tokensAt(String host) => [
        for (final u in server.urls)
          if (u.host == host) u.queryParameters['token'],
      ];
      expect(tokensAt('a.lan'), ['tok1']);

      profile.moveTo('http://b.lan');
      await frames(tester);
      expect(mints, 2);
      expect(tokensAt('b.lan'), isEmpty);

      gate.complete();
      await frames(tester);
      expect(tokensAt('b.lan'), ['tok2']);
      await quiesce(tester);
    });

    testWidgets('a refusal does not renew the token of the server moved to '
        'meanwhile', (tester) async {
      server.stream = 401;
      final profile = SwitchableProfile.at('http://a.lan');
      var mints = 0;
      await pumpCamera(
        tester,
        profile: profile,
        mint: () async => 'tok${++mints}',
      );
      // The refusal is met by the build of this frame, and the move comes
      // before anything that build put off.
      void move() => WidgetsBinding.instance.addPostFrameCallback((_) {
        if (find.byType(CircularProgressIndicator).evaluate().isEmpty) {
          return move();
        }
        server.stream = 200;
        profile.moveTo('http://b.lan');
      });
      move();
      await frames(tester);
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await frames(tester);
      await frames(tester);
      expect(server.urls.last.host, 'b.lan');
      expect(mints, 2);
      await quiesce(tester);
    });

    testWidgets('a server taken away leaves the tile empty', (tester) async {
      final profile = SwitchableProfile.at('http://a.lan');
      await pumpCamera(tester, profile: profile);
      await frames(tester);
      expect(find.byType(MjpegView), findsOneWidget);
      profile.set(null);
      await frames(tester);
      expect(tester.takeException(), isNull);
      expect(find.byType(MjpegView), findsNothing);
      await quiesce(tester);
    });

    testWidgets('nor when the new one cannot be had', (tester) async {
      final profile = SwitchableProfile.at('http://a.lan');
      var mints = 0;
      await pumpCamera(
        tester,
        profile: profile,
        mint: () async => ++mints == 1
            ? 'tok1'
            : throw const NetworkException(AppErrorCode.serverUnreachable),
      );
      await frames(tester);
      profile.moveTo('http://b.lan');
      await frames(tester);
      expect(mints, 2);
      expect(server.urls.map((u) => u.host), ['a.lan']);
      await quiesce(tester);
    });

    testWidgets('a refresh that fails leaves the live picture alone', (
      tester,
    ) async {
      var mints = 0;
      await pumpCamera(
        tester,
        profile: SwitchableProfile.at('http://a.lan'),
        mint: () async => ++mints == 1
            ? 'tok1'
            : throw const NetworkException(AppErrorCode.serverUnreachable),
      );
      await frames(tester);
      ProviderScope.containerOf(
        tester.element(find.byType(WallCamera)),
      ).invalidate(cameraTokenProvider);
      await frames(tester);
      expect(mints, 2);
      expect(find.byType(MjpegView), findsOneWidget);
      expect(server.urls, hasLength(1));
      await quiesce(tester);
    });

    testWidgets('a snapshot still asked for with the old token does not '
        'discard the new one', (tester) async {
      server.stream = 503;
      var mints = 0;
      await pumpCamera(tester, mint: () async => 'tok${++mints}');
      await frames(tester);
      await untilArrived(tester);
      await tester.pump(const Duration(seconds: 1));

      // The token is replaced while the stream is being opened again, so the
      // fallback goes on asking with the old one, which the server now refuses.
      server
        ..stream = 200
        ..snapshot = 401;
      ProviderScope.containerOf(
        tester.element(find.byType(WallCamera)),
      ).invalidate(cameraTokenProvider);
      await frames(tester);
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await frames(tester);
      expect(mints, 2);

      await tester.pump(WallCamera.snapshotEvery);
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 100)),
      );
      await frames(tester);

      expect(
        server.urls.any(
          (u) =>
              u.path.endsWith('/snapshot') &&
              u.queryParameters['token'] == 'tok1' &&
              u.queryParameters['n'] == '1',
        ),
        isTrue,
        reason: 'the fallback did ask with the old token',
      );
      expect(mints, 2, reason: 'and its refusal minted nothing');
      await quiesce(tester);
    });

    testWidgets('a refused token that could not be renewed is not asked with '
        'over and over', (tester) async {
      server
        ..stream = 401
        ..snapshot = 401;
      var mints = 0;
      await pumpCamera(
        tester,
        profile: SwitchableProfile.at('http://a.lan'),
        mint: () async => ++mints == 1
            ? 'tok1'
            : throw const NetworkException(AppErrorCode.serverUnreachable),
      );
      Future<void> settle() async {
        await frames(tester);
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 50)),
        );
        await frames(tester);
      }

      await settle();
      await settle();
      expect(mints, 2);
      expect(asked('/snapshot'), 1);
      for (var i = 0; i < 3; i++) {
        await tester.pump(WallCamera.snapshotEvery);
        await settle();
      }
      expect(asked('/snapshot'), 1);
      expect(find.text(pl.wallLivePaused), findsOneWidget);
      await quiesce(tester);
    });

    testWidgets('a stream refused for its token shows no snapshots of the old '
        'one while the new one is on its way', (tester) async {
      server
        ..stream = 401
        ..snapshot = 200;
      var mints = 0;
      final gate = Completer<void>();
      await pumpCamera(
        tester,
        mint: () async {
          final n = ++mints;
          if (n == 2) await gate.future;
          return 'tok$n';
        },
      );
      await frames(tester);
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await frames(tester);
      await tester.pump(const Duration(seconds: 1));

      expect(mints, 2, reason: 'the refusal made one new token');
      expect(asked('/snapshot'), 0);
      expect(find.text(pl.wallLivePaused), findsNothing);
      expect(
        find.byType(CameraRetryingBadge),
        findsOneWidget,
        reason: 'the tile says it is not live while the token is on its way',
      );

      gate.complete();
      await frames(tester);
      await quiesce(tester);
    });
  });

  testWidgets('a refusal of a token that the new one is a prefix of is still '
      'the old one\'s', (tester) async {
    server
      ..stream = 503
      ..snapshot = 401;
    var mints = 0;
    await pumpCamera(
      tester,
      mint: () async {
        final n = ++mints;
        // From here the server takes the token, as it takes a fresh one.
        if (n == 2) server.snapshot = 200;
        return n == 1 ? 'tok10' : 'tok1';
      },
    );
    await frames(tester);
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 100)),
    );
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(seconds: 1));
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
    }

    expect(
      mints,
      2,
      reason: 'the refusal of tok10 made tok1, and nothing more',
    );
    await quiesce(tester);
  });

  group('with animations off', () {
    testWidgets('the snapshot and its marker are simply there', (tester) async {
      await fallBack(tester, reduced: true);
      await untilArrived(tester);
      await tester.pump();

      expect(snapshot(tester), 1);
      expect(pill(tester), 1);
      await quiesce(tester);
    });

    testWidgets('and gone again when the stream is back', (tester) async {
      await fallBack(tester, reduced: true);
      await untilArrived(tester);
      server.stream = 200;
      await tester.pump(WallCamera.restreamAfter);
      await frames(tester);
      server.attempts.last.add(tinyJpeg());
      await frames(tester);
      await tester.pump();

      expect(find.text(pl.wallLivePaused), findsNothing);
      await quiesce(tester);
    });
  });
}
