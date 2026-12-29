import 'package:bambuddy_mobile/core/api/api_exceptions.dart';
import 'package:bambuddy_mobile/core/api/endpoints.dart';
import 'package:bambuddy_mobile/core/models/liveview_camera.dart';
import 'package:bambuddy_mobile/core/models/printer.dart';
import 'package:bambuddy_mobile/core/models/printer_status.dart';
import 'package:bambuddy_mobile/data/printer_commands_repository.dart';
import 'package:bambuddy_mobile/data/printers_repository.dart';
import 'package:bambuddy_mobile/features/camera/liveview_switch.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import 'contract_harness.dart';
import 'sent_writes.dart';

/// The two live-view cameras (#3870): what the status says, the switch and its
/// refusals, and the detection camera settings. A server before it sends no
/// `cameras` key, has no route, and the app offers nothing.
void main() {
  late Dio dio;
  late PrintersRepository printers;
  late PrinterCommandsRepository commands;
  late int printerId;
  final serial = 'CONTRACTCAM${DateTime.now().millisecondsSinceEpoch}';
  late bool hasCameras;

  setUpAll(() async {
    if (brokerSkipReason != null) return;
    dio = await authenticatedDio();
    printers = PrintersRepository(dio);
    commands = PrinterCommandsRepository(dio);
    printerId = await createBrokerPrinter(
      dio,
      name: 'contract-cameras',
      serial: serial,
      model: 'H2D',
    );
    final raw = (await dio.get<Map<String, dynamic>>(
      Endpoints.printerStatus(printerId),
    )).data!;
    hasCameras = raw.containsKey('cameras');
  });

  tearDownAll(() async {
    if (brokerSkipReason != null) return;
    await dio.delete<dynamic>(Endpoints.printer(printerId));
  });

  Map<String, Object?> report(int live, {List<int> cameras = const [4, 5]}) => {
    'command': 'push_status',
    'gcode_state': 'IDLE',
    'ipcam': {'support_liveview_cams': cameras, 'current_liveview': live},
  };

  Future<PrinterStatus> reported(
    String what,
    Map<String, Object?> print,
    bool Function(PrinterStatus) ready,
  ) => reportUntil(
    dio,
    printerId: printerId,
    serial: serial,
    report: print,
    what: what,
    ready: ready,
  );

  Future<Printer> row() async =>
      (await printers.fetchPrinters()).firstWhere((p) => p.id == printerId);

  Matcher refused(int status) => throwsA(
    isA<ApiException>().having((e) => e.statusCode, 'status', status),
  );

  group('live-view cameras', skip: brokerSkipReason, () {
    test('switch, confirm, and every refusal', () async {
      if (!hasCameras) {
        final status = await reported(
          'the printer connected',
          report(4),
          (s) => s.connected == true,
        );
        expect(status.cameras, isNull);
        expect(status.activeCamera, isNull);
        expect(liveviewSwitchApplies(status, externalCamera: false), isFalse);
        expect(detectionCameraPickerApplies(await row(), status), isFalse);
        await expectLater(
          commands.setLiveviewCamera(printerId, LiveviewCamera.birdseye),
          throwsA(
            isA<ApiException>().having(
              (e) => e.statusCode,
              'status',
              anyOf(404, 405),
            ),
          ),
        );
        return;
      }

      final both = await reported(
        'both cameras',
        report(4),
        (s) => s.cameras?.length == 2,
      );
      expect(both.cameras, LiveviewCamera.values);
      expect(both.activeCamera, LiveviewCamera.chamber);
      expect(liveviewSwitchApplies(both, externalCamera: false), isTrue);

      // Nobody reports the new camera: not confirmed.
      await expectLater(
        commands.setLiveviewCamera(printerId, LiveviewCamera.birdseye),
        refused(504),
      );

      late Future<void> switching;
      // The switch goes out under `camera`, not `print`.
      final sent = await firstMessage('device/$serial/request', () async {
        // What the screen's switch sends.
        switching = replayWrites(
          dio,
          recordedWrites('liveview_switch'),
          item: printerId,
        ).then((answers) => expect(answers.single.statusCode, 200));
      }, where: (m) => m['camera'] != null);
      expect(
        sent['camera'],
        allOf(
          containsPair('command', 'change_liveview_cam_idx'),
          containsPair('camera_id', 5),
        ),
      );
      await publishReport(serial, report(5));
      await switching;
      expect(
        (await printers.fetchStatus(printerId))!.activeCamera,
        LiveviewCamera.birdseye,
      );

      await reported(
        'one camera',
        report(4, cameras: [4]),
        (s) => s.cameras?.length == 1,
      );
      await expectLater(
        commands.setLiveviewCamera(printerId, LiveviewCamera.birdseye),
        refused(400),
      );

      await dio.patch<dynamic>(
        Endpoints.printer(printerId),
        data: {
          'external_camera_enabled': true,
          'external_camera_url': 'http://$contractBrokerIp:1/stream',
          'external_camera_type': 'mjpeg',
        },
      );
      expect((await row()).hasExternalCamera, isTrue);
      await expectLater(
        commands.setLiveviewCamera(printerId, LiveviewCamera.birdseye),
        refused(409),
      );
    }, timeout: const Timeout(Duration(minutes: 2)));

    test('the detection settings are saved and read back', () async {
      final before = await row();
      if (!hasCameras) {
        expect(before.servesDetectionCamera, isFalse);
        expect(before.servedKeys, isNot(contains('detection_camera')));
        return;
      }
      expect(before.servesDetectionCamera, isTrue);
      expect(before.detectionCamera, isNull);
      expect(before.detectionCameraAtPrintStart, isFalse);

      // What the edit form sends.
      final [answer] = await replayWrites(
        dio,
        recordedWrites('detection_camera'),
        item: printerId,
      );
      expect(answer.statusCode, 200, reason: '${answer.data}');
      var after = await row();
      expect(after.detectionCamera, LiveviewCamera.birdseye);
      expect(after.detectionCameraAtPrintStart, isTrue);

      // The edit form's save keeps both.
      await printers.updatePrinter(printerId, saveOf(after));
      after = await row();
      expect(after.detectionCamera, LiveviewCamera.birdseye);
      expect(after.detectionCameraAtPrintStart, isTrue);

      // The paused sheet's "Detect with": the camera, and nothing else.
      await printers.saveDetectionCamera(
        printerId,
        camera: LiveviewCamera.chamber,
      );
      final [readLive] = await replayWrites(
        dio,
        recordedWrites('detection_read_live'),
        item: printerId,
      );
      expect(readLive.statusCode, 200, reason: '${readLive.data}');
      after = await row();
      expect(after.detectionCamera, LiveviewCamera.birdseye);
      expect(after.detectionCameraAtPrintStart, isTrue);
    });
  });
}
