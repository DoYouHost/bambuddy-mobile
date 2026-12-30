import 'dart:async';

import 'package:bambuddy_mobile/core/models/ai_detection.dart';
import 'package:bambuddy_mobile/core/models/liveview_camera.dart';
import 'package:bambuddy_mobile/core/models/printer.dart';
import 'package:bambuddy_mobile/core/models/printer_status.dart';
import 'package:bambuddy_mobile/core/models/plate_check.dart';
import 'package:bambuddy_mobile/features/camera/camera_view.dart';
import 'package:bambuddy_mobile/features/camera/plate_area_screen.dart';
import 'package:bambuddy_mobile/features/camera/plate_check_screen.dart';
import 'package:bambuddy_mobile/data/printers_repository.dart';
import 'package:bambuddy_mobile/features/dashboard/providers.dart';
import 'package:bambuddy_mobile/features/dashboard/ws_providers.dart';
import 'package:bambuddy_mobile/providers.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers.dart';
import 'a11y_harness.dart';

/// Rendered contrast and touch targets of the full-screen camera view, on the
/// demo's own frames (printer 1 streams, printer 3 has none) and on the token
/// states the live view passes through. Not covered: the live MJPEG picture
/// itself and the wall tile's snapshot fallback, which need a socket to a
/// camera and draw pixels no widget test can produce.
void main() {
  a11ySurface(
    'camera, demo frame',
    home: () => const CameraView(printerId: 1, printerName: 'X1 Carbon'),
    shows: find.text('X1 Carbon'),
  );

  a11ySurface(
    'camera, demo printer without a picture',
    home: () => const CameraView(printerId: 3, printerName: 'A1 mini'),
    shows: find.text(pl.cameraDemoUnavailable),
  );

  // The demo's H2D: two live-view cameras (#3870).
  a11ySurface(
    'camera, two cameras',
    overrides: [
      printerStatusesProvider.overrideWith(
        () => FixedStatuses(const {
          6: PrinterStatus(
            id: 6,
            connected: true,
            cameras: LiveviewCamera.values,
            activeCamera: LiveviewCamera.chamber,
          ),
        }),
      ),
    ],
    home: () => const CameraView(printerId: 6, printerName: 'H2D'),
    shows: byLogId('camera.switch').first,
  );

  // The plate check: printer 1 has photos, 2 takes its first, 3 is offline.
  for (final (name, id, shows) in [
    ('with photos', 1, 'plate_check.add_photo'),
    ('first photo', 2, 'plate_check.first_photo'),
    ('not run', 3, 'plate_check.check_now'),
  ]) {
    a11ySurface(
      'plate check, $name',
      home: () => PlateCheckScreen(printerId: id),
      shows: byLogId(shows),
    );
  }
  a11ySurface(
    'plate check, menu of a photo',
    home: () => const PlateCheckScreen(printerId: 1),
    arrange: (tester) =>
        a11yTap(tester, byLogId('plate_check.photo_menu').first),
    shows: byLogId('plate_check.rename_photo'),
  );
  a11ySurface(
    'plate check, its area',
    home: () => const PlateAreaScreen(
      printerId: 1,
      area: PlateArea.fallback,
      camera: null,
      onSaved: _nothing,
    ),
    shows: byLogId('plate_check.area_save'),
  );

  // Its live view on the camera detection does not read, and the way out.
  final paused = [
    aiDetectionOverride(
      const AiDetectionStatus(
        enabled: true,
        perPrinter: {6: AiDetection(cls: AiDetectionClass.paused)},
      ),
    ),
    fixedDashboardOverride(
      const DashboardState(
        printers: [PrinterWithStatus(printer: Printer(id: 6, name: 'H2D'))],
      ),
    ),
    printerStatusesProvider.overrideWith(
      () => FixedStatuses(const {
        6: PrinterStatus(
          id: 6,
          connected: true,
          cameras: LiveviewCamera.values,
          activeCamera: LiveviewCamera.birdseye,
        ),
      }),
    ),
  ];
  a11ySurface(
    'camera, detection paused',
    overrides: paused,
    home: () => const CameraView(printerId: 6, printerName: 'H2D'),
    shows: byLogId('detection.paused'),
  );
  a11ySurface(
    'camera, detection paused, its sheet',
    overrides: paused,
    home: () => const CameraView(printerId: 6, printerName: 'H2D'),
    arrange: (tester) async {
      await tester.tap(byLogId('detection.paused'));
      await tester.pumpAndSettle();
    },
    shows: byLogId('detection.switch_back'),
  );

  a11ySurface(
    'camera, connecting',
    demo: false,
    overrides: [
      fakeServerProfileOverride(),
      cameraTokenProvider.overrideWith((ref) => Completer<String>().future),
    ],
    home: () => const CameraView(printerId: 1, printerName: 'X1 Carbon'),
    shows: find.text(pl.cameraConnecting),
  );

  a11ySurface(
    'camera, stream refused',
    demo: false,
    overrides: [
      fakeServerProfileOverride(),
      cameraTokenProvider.overrideWith(
        (ref) => throw Exception('auth failure'),
      ),
    ],
    home: () => const CameraView(printerId: 1, printerName: 'X1 Carbon'),
    shows: byLogId('camera.retry'),
  );

  // The badge MjpegView draws over the frozen last frame while it retries.
  a11ySurface(
    'camera, retrying badge',
    home: () => const Scaffold(
      backgroundColor: Colors.black,
      body: Align(alignment: Alignment.topLeft, child: CameraRetryingBadge()),
    ),
    shows: find.byType(CameraRetryingBadge),
  );
}

void _nothing() {}
