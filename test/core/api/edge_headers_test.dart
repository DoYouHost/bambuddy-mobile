import 'package:app_gateway/app_gateway.dart';
import 'dart:io';

import 'package:app_util/app_util.dart' show CustomCa;
import 'package:bambuddy_mobile/core/api/client_cert.dart';
import 'package:bambuddy_mobile/core/api/media_auth.dart';
import 'package:bambuddy_mobile/core/api/tls_overrides.dart';
import 'package:bambuddy_mobile/core/settings/server_profile.dart';
import 'package:bambuddy_mobile/features/archive/timelapse_url.dart';
import 'package:bambuddy_mobile/features/gcode/gcode_viewer_screen.dart';
import 'package:bambuddy_mobile/features/gcode/web_page.dart';
import 'package:flutter_test/flutter_test.dart';

// The two stacks that are not `dart:io`, the video player and a page's WebView,
// never meet the HTTP client that adds a gateway's credential (#72, #92) to
// everything else, so what they need it for is fetched through the app.

final _token = ServiceToken(
  host: 'printers.example.com',
  clientId: 'abc.access',
  clientSecret: 's3cret',
);

final _session = BrowserSession(
  host: 'printers.example.com',
  cookie: 'eyJ.jwt',
  expiresAt: DateTime.utc(2030),
);

void main() {
  tearDown(() => useTls(null, null));

  group('the timelapse player', () {
    TimelapseSource source({
      String url =
          'https://printers.example.com/api/v1/archives/1/timelapse?token=t',
      Map<String, String> headers = const {},
    }) => (url: url, auth: MediaAuth(headers: headers));

    Future<Uri> playedFrom(TimelapseSource source) async {
      final player = await timelapsePlayer(source);
      addTearDown(player.dispose);
      // Whatever ExoPlayer is given it takes along on a redirect.
      expect(player.httpHeaders, isEmpty);
      return Uri.parse(player.dataSource);
    }

    test('goes to the server itself with nothing to protect', () async {
      expect((await playedFrom(source())).host, 'printers.example.com');
    });

    test('is bridged for a gateway credential', () async {
      for (final credential in [_token, _session]) {
        useTls(null, null, credential);
        expect((await playedFrom(source())).host, '127.0.0.1');
      }
    });

    test('is bridged for an API key, over plain http too', () async {
      for (final scheme in ['https', 'http']) {
        final bridged = await playedFrom(
          source(
            url: '$scheme://printers.example.com/api/v1/archives/1/timelapse',
            headers: {'X-API-Key': 'bb_key'},
          ),
        );
        expect(bridged.host, '127.0.0.1', reason: scheme);
      }
    });

    test("is not bridged for another host's video", () async {
      useTls(null, null, _token);
      final other = source(url: 'https://cdn.example.net/v.mp4');
      expect((await playedFrom(other)).host, 'cdn.example.net');
    });
  });

  group('the timelapse player behind a private CA or a client certificate', () {
    final ca = CustomCa.parse(
      'ca.pem',
      File('test/fixtures/tls/ca.pem').readAsBytesSync(),
    );
    TimelapseSource source([String host = 'printers.example.com']) => (
      url: 'https://$host/api/v1/archives/1/timelapse?token=t',
      auth: const MediaAuth(headers: {'X-API-Key': 'bb_key'}),
    );

    test('is pointed at the app\'s own loopback, with no headers', () async {
      // ExoPlayer cannot trust the CA, so the app fetches for it (NativeTlsTest).
      useTls(ca, null);
      final player = await timelapsePlayer(source());
      addTearDown(player.dispose);

      final url = Uri.parse(player.dataSource);
      expect(url.host, '127.0.0.1');
      expect(url.isScheme('http'), isTrue);
      expect(player.httpHeaders, isEmpty, reason: 'the bridge has them');
    });

    test('a client certificate alone is enough', () async {
      useTls(
        null,
        ClientCert.parse(
          'phone.p12',
          File('test/fixtures/tls/client.p12').readAsBytesSync(),
          'fixture',
        ).cert,
      );
      final player = await timelapsePlayer(source());
      addTearDown(player.dispose);
      expect(Uri.parse(player.dataSource).host, '127.0.0.1');
    });

    test('gives the listener back with the player', () async {
      useTls(ca, null);
      final player = await timelapsePlayer(source());
      final url = Uri.parse(player.dataSource);

      await player.dispose();

      await expectLater(
        HttpClient().getUrl(url).then((r) => r.close()),
        throwsA(isA<SocketException>()),
      );
    });

    test(
      'is not used for plain http, which a native stack reaches as it is',
      () async {
        useTls(ca, null);
        final player = await timelapsePlayer((
          url: 'http://printers.example.com/api/v1/archives/1/timelapse',
          auth: const MediaAuth(),
        ));
        expect(Uri.parse(player.dataSource).host, 'printers.example.com');
      },
    );
  });

  test('a preview page is bridged for a gateway credential', () async {
    const profile = ServerProfile(
      baseUrl: 'https://printers.example.com',
      authMode: AuthMode.jwt,
    );
    expect(await leaseForPage(profile.baseUrl), isNull);

    useTls(null, null, _session);
    final lease = await leaseForPage(profile.baseUrl);
    addTearDown(lease!.release);
    final source = viewerSource(
      serverUrl: profile.baseUrl,
      path: gcodeSourceUrl(archiveId: 7, libraryFileId: null),
      headers: const {'Authorization': 'Bearer jwt-value'},
      lease: lease,
    );
    expect(source.headers, isEmpty, reason: 'the bridge has them');
    expect(source.baseUrl, startsWith('http://127.0.0.1:'));
  });

  test('the address a page fetches is a path, never another host', () {
    // Its headers are chosen by the server's host, so it has to resolve
    // against it.
    for (final url in [
      gcodeSourceUrl(archiveId: 7, libraryFileId: null),
      gcodeSourceUrl(archiveId: 7, libraryFileId: null, plate: 2),
      gcodeSourceUrl(archiveId: null, libraryFileId: 9),
    ]) {
      final uri = Uri.parse(url);
      expect(uri.hasAuthority, isFalse, reason: url);
      expect(uri.path, startsWith('/'), reason: url);
    }
  });
}
