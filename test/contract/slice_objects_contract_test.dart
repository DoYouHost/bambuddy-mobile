import 'dart:convert';

import 'package:archive/archive.dart';
import 'package:bambuddy_mobile/core/api/endpoints.dart';
import 'package:bambuddy_mobile/core/api/server_version.dart';
import 'package:bambuddy_mobile/data/library_repository.dart';
import 'package:bambuddy_mobile/data/slicer_repository.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import 'contract_harness.dart';
import 'sent_writes.dart';
import 'slice_models.dart';

/// Turning an object before a slice (#3971): the turn the form sends is cut by
/// a real sidecar, and an older server, which drops the field, cuts the file as
/// it lies.

void main() {
  group('object rotation on a real slicer', skip: slicerSkipReason, () {
    const prefix = 'contract-objects';

    late Dio dio;
    late SlicerRepository slicer;
    late LibraryRepository library;
    Future<void> Function()? restoreSettings;

    setUpAll(() async {
      dio = await authenticatedDio();
      slicer = SlicerRepository(dio);
      library = LibraryRepository(dio);
      restoreSettings = await useSlicer(dio);
    });

    tearDownAll(() async {
      final restore = restoreSettings;
      if (restore == null) return;
      try {
        await restore();
      } finally {
        for (final file in await library.listFiles()) {
          if (file.filename.startsWith(prefix)) {
            await library.deleteFile(file.id);
          }
        }
      }
    });

    // Recorded by `slice_screen_test.dart`: the bar turned a quarter about Y.
    test(
      'what the form sends is how the object is cut',
      timeout: const Timeout(Duration(minutes: 5)),
      () async {
        final served = await contractServes(ServerFeature.sliceObjectRotations);
        final id = await uploadModel(library, '$prefix.stl', barStl());

        final sent = (await replayWrites(
          dio,
          recordedWrites('slice_objects'),
          item: id,
        )).single;
        expect(sent.statusCode, 202, reason: '${sent.data}');
        final job = await finishedSliceJob(slicer, sent);
        expect(job.isCompleted, isTrue, reason: '${job.errorDetail}');

        final bytes = (await dio.get<List<int>>(
          '${Endpoints.libraryFile(job.result!.libraryFileId!)}/download',
          options: Options(responseType: ResponseType.bytes),
        )).data!;
        final gcode = utf8.decode(
          ZipDecoder()
              .decodeBytes(bytes)
              .findFile('Metadata/plate_1.gcode')!
              .content,
          allowMalformed: true,
        );
        final height = double.parse(
          RegExp(r'; max_z_height: ([\d.]+)').firstMatch(gcode)![1]!,
        );
        expect(height, closeTo(served ? 60 : 10, 0.5));
      },
    );
  });
}
