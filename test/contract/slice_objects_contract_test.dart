import 'dart:convert';

import 'package:archive/archive.dart';
import 'package:bambuddy_mobile/core/api/endpoints.dart';
import 'package:bambuddy_mobile/core/api/server_version.dart';
import 'package:bambuddy_mobile/core/models/slice_job.dart';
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
const _settings = '/api/v1/settings/';

void main() {
  group('object rotation on a real slicer', skip: slicerSkipReason, () {
    const prefix = 'contract-objects';
    const settingKeys = [
      'use_slicer_api',
      'preferred_slicer',
      'bambu_studio_api_url',
    ];

    late Dio dio;
    late SlicerRepository slicer;
    late LibraryRepository library;
    Map<String, dynamic>? settingsBefore;

    setUpAll(() async {
      dio = await authenticatedDio();
      slicer = SlicerRepository(dio);
      library = LibraryRepository(dio);
      final settings = (await dio.get<Map<String, dynamic>>(_settings)).data!;
      settingsBefore = {for (final k in settingKeys) k: settings[k]};
      await dio.patch<dynamic>(
        _settings,
        data: {
          'use_slicer_api': true,
          'preferred_slicer': 'bambu_studio',
          'bambu_studio_api_url': contractSlicerUrl,
        },
      );
    });

    tearDownAll(() async {
      final before = settingsBefore;
      if (before == null) return;
      try {
        await dio.patch<dynamic>(_settings, data: before);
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
        final jobId = (sent.data as Map<String, dynamic>)['job_id'] as int;
        final job = await pollUntil<SliceJob>(
          'slice job $jobId',
          () async {
            final job = await slicer.job(jobId);
            return job.isTerminal ? job : null;
          },
          within: const Duration(minutes: 4),
          every: const Duration(seconds: 2),
        );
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
