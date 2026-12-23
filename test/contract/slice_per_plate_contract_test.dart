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

/// One file per plate (#2818): what the slice form sends is cut by a real
/// sidecar into a file for each plate, and an older server, which drops the
/// field, still writes its one multi-plate file.
const _settings = '/api/v1/settings/';

void main() {
  group('one file per plate on a real slicer', skip: slicerSkipReason, () {
    const prefix = 'contract-per-plate';
    const settingKeys = [
      'use_slicer_api',
      'preferred_slicer',
      'bambu_studio_api_url',
    ];

    late Dio dio;
    late SlicerRepository slicer;
    late LibraryRepository library;
    Map<String, dynamic>? settingsBefore;

    Future<List<String>> ownNames() async => [
      for (final f in await library.listFiles())
        if (f.filename.startsWith(prefix)) f.filename,
    ];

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

    // Recorded by `slice_screen_test.dart`: all plates, one file per plate.
    test(
      'what the form sends makes a file for each plate',
      timeout: const Timeout(Duration(minutes: 5)),
      () async {
        final served = await contractServes(ServerFeature.sliceOnePerPlate);
        final id = await uploadModel(
          library,
          '$prefix.3mf',
          twoColourModel(twoPlates: true),
        );
        final before = await ownNames();

        final sent = (await replayWrites(
          dio,
          recordedWrites('slice_per_plate'),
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
        final made = (await ownNames()).toSet().difference(before.toSet());

        expect(job.result!.fileCount, served ? 2 : 1);
        expect(made, hasLength(served ? 2 : 1), reason: '$made');
        if (served) {
          expect(made, everyElement(matches(RegExp(r' - plate [12]\.'))));
        }
        // The id the result names is a file the app can open.
        await dio.get<dynamic>(
          Endpoints.libraryFile(job.result!.libraryFileId!),
        );
      },
    );
  });
}
