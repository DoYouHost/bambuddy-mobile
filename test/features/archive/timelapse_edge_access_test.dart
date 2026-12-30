import 'dart:io';

import 'package:app_gateway/app_gateway.dart';
import 'package:app_util/app_util.dart' show CustomCa;
import 'package:bambuddy_mobile/core/api/api_client.dart';
import 'package:bambuddy_mobile/core/api/media_auth.dart';
import 'package:bambuddy_mobile/core/api/tls_overrides.dart';
import 'package:bambuddy_mobile/core/settings/server_profile.dart';
import 'package:bambuddy_mobile/features/archive/timelapse_screen.dart';
import 'package:bambuddy_mobile/providers.dart';
import 'package:dio/dio.dart';
import 'package:flutter/services.dart' show PlatformException;
import 'package:flutter/widgets.dart' show SizedBox;
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
// ignore: depend_on_referenced_packages
import 'package:video_player_platform_interface/video_player_platform_interface.dart';

import '../../helpers.dart';

// A login gateway (#72, #92) in front of the timelapse. The player only knows
// that a video did not load, so the reason comes from the bridge it plays
// through, or from asking the server the same question over HTTP.

/// A player that fetches what it is given, as ExoPlayer does, and fails on
/// anything but a video: over its events, as the real one, never by throwing.
class _FetchingPlatform extends VideoPlayerPlatform {
  final asked = <Uri>[];

  @override
  Future<void> init() async {}

  @override
  Future<int?> createWithOptions(VideoCreationOptions options) async {
    asked.add(Uri.parse(options.dataSource.uri!));
    return asked.length - 1;
  }

  @override
  Future<void> setPreventsDisplaySleepDuringVideoPlayback(
    int playerId,
    bool preventsDisplaySleepDuringVideoPlayback,
  ) async {}

  @override
  Stream<VideoEvent> videoEventsFor(int playerId) async* {
    final client = HttpClient();
    final answer = await (await client.getUrl(asked[playerId])).close();
    await answer.drain<void>();
    client.close(force: true);
    throw PlatformException(code: 'VideoError', message: '$answer');
  }

  @override
  Future<void> dispose(int playerId) async {}
}

void main() {
  late SharedPreferences prefs;
  late HttpServer server;
  late _FetchingPlatform player;
  final heard = <String>[];

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
    VideoPlayerPlatform.instance = player = _FetchingPlatform();
    heard.clear();
    final mocked = HttpOverrides.current;
    HttpOverrides.global = null;
    addTearDown(() {
      useTls(null, null);
      HttpOverrides.global = mocked;
    });
  });

  Future<void> pumpScreen(
    WidgetTester tester, {
    required int status,
    required String body,
    GatewayCredential? credential,
  }) async {
    await tester.runAsync(() async {
      server = await HttpServer.bindSecure(
        InternetAddress.loopbackIPv4,
        0,
        SecurityContext()
          ..useCertificateChain('test/fixtures/tls/server.pem')
          ..usePrivateKey('test/fixtures/tls/server.key'),
      );
    });
    addTearDown(() => server.close(force: true));
    server.listen((request) async {
      heard.add('${request.method} ${request.uri.path}');
      request.response.statusCode = status;
      request.response.write(body);
      await request.response.close();
    });
    useTls(
      CustomCa.parse(
        'ca.pem',
        File('test/fixtures/tls/ca.pem').readAsBytesSync(),
      ),
      null,
      credential,
    );
    final profile = ServerProfile(
      baseUrl: 'https://127.0.0.1:${server.port}',
      authMode: AuthMode.none,
    );
    await pumpPhone(
      tester,
      const TimelapseScreen(archiveId: 42),
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        serverProfileOverride(profile),
        credentialsStoreProvider.overrideWithValue(InMemoryCredentialsStore()),
        mediaAuthServiceProvider.overrideWithValue(_FakeMediaAuth()),
        apiClientProvider.overrideWithValue(
          ApiClient(profile: profile, credentials: InMemoryCredentialsStore()),
        ),
      ],
    );
  }

  Future<void> waitFor(WidgetTester tester, Finder finder) async {
    for (var i = 0; i < 60 && finder.evaluate().isEmpty; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 25)),
      );
      // Not a bare pump: `dart:io` waits on timers of this fake clock too.
      await tester.pump(const Duration(milliseconds: 1));
    }
    expect(finder, findsOneWidget, reason: '$heard ${player.asked}');
  }

  /// Leaves the screen, which gives the bridge back, and lets its connections
  /// time out.
  Future<void> leave(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    for (var i = 0; i < 4; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 25)),
      );
      await tester.pump(const Duration(seconds: 20));
    }
  }

  testWidgets('a credential the gateway refuses is said, at once', (
    tester,
  ) async {
    await pumpScreen(
      tester,
      status: 401,
      body: '{"message":"Unauthorized","status":401}',
      credential: ServiceToken(
        host: '127.0.0.1',
        clientId: 'abc.access',
        clientSecret: 's3cret',
      ),
    );
    await waitFor(tester, find.text(pl.errEdgeAccessRejected));

    expect(find.text(pl.timelapseError), findsNothing);
    // No second try with a fresh token: it would meet the same gateway.
    expect(player.asked, hasLength(1));
    expect(player.asked.single.host, '127.0.0.1');
    expect(player.asked.single.port, isNot(server.port), reason: 'bridged');
    await leave(tester);
  });

  testWidgets("the server's own refusal keeps its status", (tester) async {
    await pumpScreen(tester, status: 403, body: '{"detail":"No permission"}');
    await waitFor(tester, find.text(pl.timelapseHttpError(403)));

    expect(player.asked, hasLength(2), reason: 'a fresh token is tried once');
    expect(heard, everyElement('GET /api/v1/archives/42/timelapse'));
    await leave(tester);
  });
}

class _FakeMediaAuth extends MediaAuthService {
  _FakeMediaAuth()
    : super.forIsolate(
        dio: Dio(),
        authMode: AuthMode.none,
        credentials: InMemoryCredentialsStore(),
      );

  @override
  Future<MediaAuth> auth({bool forceRefresh = false}) async =>
      const MediaAuth(queryToken: 't');
}
