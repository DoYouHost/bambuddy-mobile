import 'package:bambuddy_mobile/core/api/server_version.dart';
import 'package:bambuddy_mobile/data/library_repository.dart';
import 'package:bambuddy_mobile/data/slicer_repository.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import 'contract_harness.dart';
import 'sent_writes.dart';
import 'slice_models.dart';

/// Copies of a plate (#3865): what the slice form sends is cut by a real sidecar
/// with the plate's objects twice over, and an older server, which drops the
/// field, cuts them once.

void main() {
  group('copies of a plate on a real slicer', skip: slicerSkipReason, () {
    const prefix = 'contract-copies';

    late Dio dio;
    late SlicerRepository slicer;
    late LibraryRepository library;

    setUpAll(() async {
      dio = await authenticatedDio();
      slicer = SlicerRepository(dio);
      library = LibraryRepository(dio);
      deleteUploadsAfter(library, prefix);
      await useSlicer(dio);
    });

    // Recorded by `slice_screen_test.dart`: two copies of plate 1. Plate 1 of
    // the model holds one cube, so two copies take about twice the filament.
    test(
      'what the form sends prints the plate twice',
      timeout: const Timeout(Duration(minutes: 8)),
      () async {
        final served = await contractServes(ServerFeature.sliceCopies);
        final id = await uploadModel(
          library,
          '$prefix.3mf',
          twoColourModel(twoPlates: true),
        );
        final recorded = recordedWrites('slice_copies').single;
        final once = (
          method: recorded.method,
          path: recorded.path,
          query: recorded.query,
          body: {...recorded.body! as Map<String, dynamic>}..remove('copies'),
        );

        final grams = <double>[];
        for (final sent in await replayWrites(dio, [
          once,
          recorded,
        ], item: id)) {
          expect(sent.statusCode, 202, reason: '${sent.data}');
          final job = await finishedSliceJob(slicer, sent);
          expect(job.isCompleted, isTrue, reason: '${job.errorDetail}');
          grams.add(job.result!.filamentUsedG!);
        }

        if (served) {
          expect(grams[1], greaterThan(grams[0] * 1.6), reason: '$grams');
        } else {
          expect(grams[1], closeTo(grams[0], 0.1), reason: '$grams');
        }
      },
    );

    test('copies with every plate are refused', () async {
      if (!await contractServes(ServerFeature.sliceCopies)) {
        markTestSkipped('this server has no copies');
        return;
      }
      final id = await uploadModel(
        library,
        '$prefix-all.3mf',
        twoColourModel(twoPlates: true),
      );
      final recorded = recordedWrites('slice_copies').single;

      final sent = (await replayWrites(dio, [
        (
          method: recorded.method,
          path: recorded.path,
          query: recorded.query,
          body: {...recorded.body! as Map<String, dynamic>, 'plate': 0},
        ),
      ], item: id)).single;

      expect(sent.statusCode, 422, reason: '${sent.data}');
      expect('${sent.data}', contains('copies need one plate'));
    });
  });
}
