import 'package:bambuddy_mobile/core/api/api_exceptions.dart';
import 'package:bambuddy_mobile/core/api/endpoints.dart';
import 'package:bambuddy_mobile/core/models/liveview_camera.dart';
import 'package:bambuddy_mobile/core/models/plate_check.dart';
import 'package:bambuddy_mobile/core/models/printer.dart';
import 'package:bambuddy_mobile/data/printers_repository.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import 'contract_harness.dart';
import 'sent_writes.dart';

/// The check that the plate is empty at print start: its two settings, the
/// check itself and the pictures it compares with, on real stills from the
/// stand-in camera (tool/ci/fake_wled.py). Every write is the screen's own,
/// recorded by plate_check_screen_test.dart.
void main() {
  late Dio dio;
  late PrintersRepository printers;
  late int printerId;
  final serial = 'CONTRACTPLATE${DateTime.now().millisecondsSinceEpoch}';
  final skip =
      brokerSkipReason ??
      ((contractWledUrl ?? '').isEmpty ? 'no stand-in camera' : null);

  setUpAll(() async {
    if (skip != null) return;
    dio = await authenticatedDio();
    printers = PrintersRepository(dio);
    printerId = await createBrokerPrinter(
      dio,
      name: 'contract-plate',
      serial: serial,
      model: 'H2D',
    );
  });

  Future<List<PlateReference>> photos() async =>
      (await printers.fetchPlateReferences(printerId)).items;

  tearDownAll(() async {
    if (skip != null) return;
    // Always the first: the server renumbers the rest.
    for (var n = (await photos()).length; n > 0; n--) {
      await printers.deletePlateReference(printerId, 0);
    }
    await dio.delete<dynamic>(Endpoints.printer(printerId));
  });

  Future<Printer> row() async =>
      (await printers.fetchPrinters()).firstWhere((p) => p.id == printerId);

  /// Points the printer's external camera at one of the two stills.
  Future<void> cameraSees(String still) => dio.patch<dynamic>(
    Endpoints.printer(printerId),
    data: {
      'external_camera_enabled': true,
      'external_camera_type': 'snapshot',
      'external_camera_url': '$contractWledUrl/plate/$still.png',
    },
  );

  /// Replays the recording [name]; its picture is the live one at [index].
  Future<void> replay(String name, {int? index}) async {
    final answers = await replayWrites(dio, [
      for (final w in recordedWrites(name))
        (
          method: w.method,
          path: index == null
              ? w.path
              : w.path.replaceFirst(RegExp(r'\d+$'), '$index'),
          body: w.body,
          query: w.query,
        ),
    ], item: printerId);
    for (final answer in answers) {
      expect(answer.statusCode, 200, reason: '$name: ${answer.data}');
    }
  }

  group('plate check', skip: skip, () {
    test('the switch and the area are saved, and nothing else moves', () async {
      final before = await row();
      expect(before.servesPlateCheck, isTrue);
      expect(before.plateDetectionEnabled, isFalse);

      await replay('plate_check_enable');
      expect((await row()).plateDetectionEnabled, isTrue);
      // The recorded area is also what a server with none saved answers, so
      // another one is there first.
      const other = PlateArea(x: .1, y: .1, w: .2, h: .2);
      await printers.savePlateArea(printerId, other);
      expect((await printers.checkPlate(printerId)).area, other);
      await replay('plate_check_area');
      final after = await row();
      expect(after.plateDetectionEnabled, isTrue);
      expect((await printers.checkPlate(printerId)).area, PlateArea.fallback);

      // The edit form's save keeps both.
      const moved = PlateArea(x: .2, y: .3, w: .4, h: .5);
      await printers.savePlateArea(printerId, moved);
      await printers.updatePrinter(printerId, saveOf(after));
      final saved = await row();
      expect(saved.plateDetectionEnabled, isTrue);
      expect((await printers.checkPlate(printerId)).area, moved);
    });

    test('first photo, then an empty plate, then something on it', () async {
      await printers.savePlateArea(printerId, PlateArea.fallback);
      await cameraSees('empty');
      final first = await printers.checkPlate(printerId);
      expect(first.needsCalibration, isTrue);
      expect(await photos(), isEmpty);

      await replay('plate_check_photo');
      final [photo] = await photos();
      expect(photo.label, isEmpty);
      expect(photo.takenOn, isNotNull);
      expect(photo.camera, isNull);

      final empty = await printers.checkPlate(printerId);
      expect(empty.failure, isNull);
      expect(empty.needsCalibration, isFalse);
      expect(empty.isEmpty, isTrue);
      expect(empty.picture, isNotNull);

      await cameraSees('object');
      final busy = await printers.checkPlate(printerId);
      expect(busy.failure, isNull);
      expect(busy.isEmpty, isFalse);
      expect(busy.differencePercent, greaterThan(1));
      expect(busy.confidence, inInclusiveRange(0, 1));

      // The area is what is compared: beside the object the plate is empty.
      const beside = PlateArea(x: .05, y: .05, w: .3, h: .3);
      await printers.savePlateArea(printerId, beside);
      final elsewhere = await printers.checkPlate(printerId);
      expect(elsewhere.area, beside);
      expect(elsewhere.isEmpty, isTrue);
    });

    test('a photo is shown, named, unnamed and deleted', () async {
      final [photo] = await photos();
      final token = await dio.post<Map<String, dynamic>>(
        Endpoints.cameraStreamToken,
      );
      final thumbnail = await dio.get<List<int>>(
        Endpoints.plateReferenceThumbnail(printerId, photo.index),
        queryParameters: {'token': token.data!['token']},
        options: Options(responseType: ResponseType.bytes),
      );
      expect(thumbnail.data, isNotEmpty);

      const name = 'Gładka & "nowa"';
      await printers.renamePlateReference(printerId, photo.index, name);
      expect((await photos()).single.label, name);
      // Names it the same way, then takes the name away.
      await replay('plate_check_rename', index: photo.index);
      expect((await photos()).single.label, isEmpty);

      await replay('plate_check_delete', index: photo.index);
      expect(await photos(), isEmpty);
      await expectLater(
        printers.deletePlateReference(printerId, photo.index),
        throwsA(isA<ApiException>().having((e) => e.statusCode, 'status', 404)),
      );
    });

    test('a sixth photo takes the place of the oldest', () async {
      for (var i = 0; i < 6; i++) {
        expect(await printers.addPlateReference(printerId), isTrue);
        final last = (await photos()).last;
        await printers.renamePlateReference(printerId, last.index, 'photo $i');
      }
      final list = await printers.fetchPlateReferences(printerId);
      expect(list.max, 5);
      expect(list.items, hasLength(5));
      expect(list.items.map((p) => p.label), isNot(contains('photo 0')));

      // The later ones move down a place, so an index read before is another
      // photo afterwards.
      final second = list.items[1];
      await printers.deletePlateReference(printerId, list.items.first.index);
      expect(
        (await photos()).firstWhere((p) => p.label == second.label).index,
        second.index - 1,
      );
    });

    test('a camera that gives no picture', () async {
      await cameraSees('missing');
      expect(await printers.addPlateReference(printerId), isFalse);
      final check = await printers.checkPlate(printerId);
      expect(check.failure, isNotNull);
      expect(check.picture, isNull);
    }, timeout: const Timeout(Duration(minutes: 2)));

    test('the BirdsEye camera has an area of its own', () async {
      if (!(await row()).servedKeys.contains('plate_detection_roi_birdseye')) {
        return;
      }
      const chamber = PlateArea(x: .1, y: .1, w: .2, h: .2);
      await printers.savePlateArea(printerId, chamber);
      await dio.patch<dynamic>(
        Endpoints.printer(printerId),
        data: {'external_camera_enabled': false},
      );
      await reportUntil(
        dio,
        printerId: printerId,
        serial: serial,
        what: 'BirdsEye live',
        report: {
          'command': 'push_status',
          'gcode_state': 'IDLE',
          'ipcam': {
            'support_liveview_cams': [4, 5],
            'current_liveview': 5,
          },
        },
        ready: (s) => s.activeCamera == LiveviewCamera.birdseye,
      );
      const top = PlateArea(x: .3, y: .3, w: .2, h: .2);
      await printers.savePlateArea(
        printerId,
        top,
        camera: LiveviewCamera.birdseye,
      );
      expect((await printers.checkPlate(printerId)).area, top);
      await replay('plate_check_area_birdseye');
      final check = await printers.checkPlate(printerId);
      expect(check.camera, LiveviewCamera.birdseye);
      expect(check.area, PlateArea.fallback);
    }, timeout: const Timeout(Duration(minutes: 2)));
  });
}
