import 'dart:async';
import 'dart:io';

import 'package:bambuddy_mobile/core/settings/server_profile.dart';
import 'package:bambuddy_mobile/features/camera/camera_view.dart';
import 'package:bambuddy_mobile/features/camera/demo_camera_feed.dart';
import 'package:bambuddy_mobile/providers.dart';
import 'package:bambuddy_mobile/features/camera/mjpeg_view.dart';
import 'package:material_ui/material_ui.dart';
import 'package:app_server/app_server.dart';
import 'package:bambuddy_mobile/core/network/server_address.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers.dart';
import '../../helpers/two_addresses.dart';
import '../../helpers/scripted_camera.dart';

void main() {
  group('CameraView', () {
    // The harness app is light, and this screen is black whatever the theme.
    testWidgets('asks for white status icons on its black ground', (
      tester,
    ) async {
      await pumpPhone(
        tester,
        const CameraView(printerId: 1, printerName: 'Lab P1S'),
        overrides: [
          fakeServerProfileOverride(),
          inertStatusesOverride,
          cameraTokenProvider.overrideWith((ref) => Completer<String>().future),
        ],
      );
      await tester.pump();

      expect(statusIconsOf(tester), Brightness.light);
    });

    testWidgets('its back arrow and name read on black under a light theme', (
      tester,
    ) async {
      await pumpPushed(
        tester,
        const CameraView(printerId: 1, printerName: 'Lab P1S'),
        overrides: [
          fakeServerProfileOverride(),
          inertStatusesOverride,
          cameraTokenProvider.overrideWith((ref) => Completer<String>().future),
        ],
      );

      expect(
        find.descendant(
          of: find.byType(AppBar),
          matching: find.text('Lab P1S'),
        ),
        findsOneWidget,
      );
      expectBarReadsOnBlack(tester);
    });

    Future<void> pumpDemo(WidgetTester tester, int printerId) => pumpPhone(
      tester,
      CameraView(printerId: printerId, printerName: 'Demo X1C'),
      overrides: [
        serverProfileOverride(
          const ServerProfile(baseUrl: 'http://demo', authMode: AuthMode.none),
        ),
      ],
    );

    testWidgets('in demo mode loops the recording of the printing job', (
      tester,
    ) async {
      String shown() {
        final p = tester.widget<Image>(find.byType(Image)).image;
        return ((p is ResizeImage ? p.imageProvider : p) as AssetImage)
            .assetName;
      }

      await pumpDemo(tester, 1);
      await tester.pump();
      expect(shown(), 'assets/demo/camera/bag-dispenser-00.webp');

      await tester.pump(DemoCameraFeed.frameEvery);
      expect(shown(), 'assets/demo/camera/bag-dispenser-01.webp');
      expect(find.byIcon(Icons.videocam_off), findsNothing);
    });

    testWidgets('in demo mode explains a printer with no frame (offline)', (
      tester,
    ) async {
      await pumpDemo(tester, 3);
      await settle(tester);

      expect(find.byIcon(Icons.videocam_off), findsOneWidget);
      expect(find.text('Demo X1C'), findsOneWidget);
    });

    testWidgets('in demo mode the notice does not zoom or pan', (tester) async {
      await pumpDemo(tester, 3);
      await settle(tester);

      final viewer = tester.widget<InteractiveViewer>(
        find.byType(InteractiveViewer),
      );
      expect(viewer.scaleEnabled, isFalse);
      expect(viewer.panEnabled, isFalse);
    });

    testWidgets('renders loading view while camera token is loading', (
      tester,
    ) async {
      final completer = Completer<String>();

      await pumpPhone(
        tester,
        const CameraView(printerId: 1, printerName: 'Lab P1S'),
        overrides: [
          fakeServerProfileOverride(),
          inertStatusesOverride,
          cameraTokenProvider.overrideWith((ref) => completer.future),
        ],
      );
      await tester.pump();

      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(find.text('Lab P1S'), findsOneWidget);
    });

    testWidgets('renders error view with retry button on token failure', (
      tester,
    ) async {
      await pumpPhone(
        tester,
        const CameraView(printerId: 1, printerName: 'Lab P1S'),
        overrides: [
          fakeServerProfileOverride(),
          inertStatusesOverride,
          cameraTokenProvider.overrideWith(
            (ref) => throw Exception('auth failure'),
          ),
        ],
      );
      await settle(tester);

      expect(find.byIcon(Icons.videocam_off), findsOneWidget);
      expect(find.byType(FilledButton), findsOneWidget);
      expect(find.text('Lab P1S'), findsOneWidget);
    });

    testWidgets(
      'points the stream at the printer route with the minted token',
      (tester) async {
        await pumpPhone(
          tester,
          const CameraView(printerId: 7, printerName: 'Farm A1'),
          overrides: [
            fakeServerProfileOverride(),
            inertStatusesOverride,
            cameraTokenProvider.overrideWith(
              (ref) async => 'secret-stream-token',
            ),
          ],
        );
        await settle(tester);

        // What the stream does with the URL is covered on a device, in
        // `integration_test/camera_stream_test.dart`.
        final view = tester.widget<MjpegView>(find.byType(MjpegView));
        expect(view.url, contains('/api/v1/printers/7/camera/stream'));
        expect(view.url, contains('token=secret-stream-token'));
      },
    );

    testWidgets('an expired token says connecting, not failed, until the next '
        'one comes', (tester) async {
      final server = ScriptedCamera()..stream = 401;
      final previous = HttpOverrides.current;
      HttpOverrides.global = server;
      addTearDown(() => HttpOverrides.global = previous);
      final next = Completer<String>();
      var mints = 0;
      await pumpPhone(
        tester,
        const CameraView(printerId: 7, printerName: 'Farm A1'),
        overrides: [
          fakeServerProfileOverride(),
          inertStatusesOverride,
          cameraTokenProvider.overrideWith(
            (ref) => ++mints == 1 ? Future.value('tok') : next.future,
          ),
        ],
      );
      for (var i = 0; i < 6; i++) {
        await tester.pump(const Duration(milliseconds: 50));
      }
      expect(mints, 2);
      expect(find.text(pl.cameraConnecting), findsOneWidget);
      expect(find.text(pl.cameraError), findsNothing);

      server.stream = 500;
      next.complete('tok2');
      for (var i = 0; i < 6; i++) {
        await tester.pump(const Duration(milliseconds: 50));
      }
      expect(find.text(pl.cameraError), findsOneWidget);
    });

    testWidgets('moves to the address in use, with the same token', (
      tester,
    ) async {
      const profile = ServerProfile(
        baseUrl: 'https://remote.lan',
        localUrl: 'http://home.lan',
        authMode: AuthMode.none,
      );
      final network = FakeNetwork(const NotOnWifi());
      final selector = AddressSelector(
        addresses: addressesOf(profile, ['Home']),
        network: network,
        probe: (_) async => true,
      );
      addTearDown(selector.dispose);
      selector.start().ignore();
      var mints = 0;
      await pumpPhone(
        tester,
        const CameraView(printerId: 7, printerName: 'Farm A1'),
        overrides: [
          serverProfileOverride(profile),
          addressSelectorProvider.overrideWithValue(selector),
          inertStatusesOverride,
          cameraTokenProvider.overrideWith((ref) {
            mints++;
            return 'tok';
          }),
        ],
      );
      await tester.pump();
      String url() => tester.widget<MjpegView>(find.byType(MjpegView)).url;
      expect(url(), startsWith('https://remote.lan/'));

      network.move(homeWifi);
      await tester.pump();
      await tester.pump();
      expect(url(), startsWith('http://home.lan/'));
      expect(url(), endsWith('token=tok'));
      expect(mints, 1);
      // Its timers would outlive the test.
      selector.dispose();
    });

    testWidgets('a new server never gets the token of the last', (
      tester,
    ) async {
      final profile = SwitchableProfile.at('http://a.lan');
      await pumpPhone(
        tester,
        const CameraView(printerId: 7, printerName: 'Farm A1'),
        overrides: [
          serverProfileProvider.overrideWith(() => profile),
          inertStatusesOverride,
          cameraTokenProvider.overrideWith(
            (ref) => ref.watch(serverProfileProvider)!.baseUrl == 'http://a.lan'
                ? Future.value('tok')
                : Completer<String>().future,
          ),
        ],
      );
      await tester.pump();
      expect(find.byType(MjpegView), findsOneWidget);

      profile.moveTo('http://b.lan');
      await tester.pump();
      expect(find.byType(MjpegView), findsNothing);
      expect(find.text(pl.cameraConnecting), findsOneWidget);
    });

    testWidgets('decodes the stream at the width it is shown at', (
      tester,
    ) async {
      // A Pixel 7a: 1080 x 2400 physical pixels. A 1080p camera frame decoded
      // at its own 1920 px would cost three times the memory per frame.
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.625;
      addTearDown(tester.view.reset);
      await pumpPhone(
        tester,
        const CameraView(printerId: 7, printerName: 'Farm A1'),
        overrides: [
          fakeServerProfileOverride(),
          inertStatusesOverride,
          cameraTokenProvider.overrideWith((ref) async => 'tok'),
        ],
      );
      await settle(tester);

      int? decodeWidth() =>
          tester.widget<MjpegView>(find.byType(MjpegView)).cacheWidth;
      expect(decodeWidth(), 1080);

      // Turned to landscape the picture is drawn wider, but never decoded wider
      // than the camera sends: a 1080p frame is not upscaled, and zooming must
      // not change the width and restart the decode.
      tester.view.physicalSize = const Size(2400, 1080);
      await tester.pump();
      expect(decodeWidth(), 1920);
    });
  });
}
