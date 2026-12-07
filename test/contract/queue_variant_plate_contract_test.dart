import 'package:bambuddy_mobile/core/api/endpoints.dart';
import 'package:bambuddy_mobile/data/library_repository.dart';
import 'package:bambuddy_mobile/data/queue_repository.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import 'contract_harness.dart';
import 'sent_writes.dart';

/// Each alternative of a cross-model job as the queue reports it (server #3846):
/// its plate and its filament overrides. A server before it names no plate, and
/// the app then says nothing about either.
void main() {
  group('queue variant plate contract', skip: contractSkipReason, () {
    late Dio dio;
    late QueueRepository queue;
    late int seededFileId;
    late int otherFileId;

    setUpAll(() async {
      dio = await authenticatedDio();
      queue = QueueRepository(dio);
      final seeded = (await LibraryRepository(
        dio,
      ).listFiles()).firstWhere((f) => f.filename == 'contract-probe.3mf');
      seededFileId = seeded.id;
      final bytes = (await dio.get<List<int>>(
        '${Endpoints.libraryFile(seeded.id)}/download',
        options: Options(responseType: ResponseType.bytes),
      )).data!;
      otherFileId =
          (await dio.post<Map<String, dynamic>>(
                Endpoints.libraryFiles,
                data: FormData.fromMap({
                  'file': MultipartFile.fromBytes(
                    bytes,
                    filename: 'variant-plate.3mf',
                  ),
                }),
              )).data!['id']
              as int;
    });

    tearDownAll(() => LibraryRepository(dio).deleteFile(otherFileId));

    test('each alternative carries its plate and overrides', () async {
      const override = {'slot_id': 1, 'type': 'PLA', 'color': '#00FF00'};
      final created = await dio.post<Map<String, dynamic>>(
        Endpoints.queue,
        data: {
          'variants': [
            {
              'library_file_id': seededFileId,
              'target_model': 'X1C',
              'plate_id': 1,
              'filament_overrides': [override],
            },
            {'library_file_id': otherFileId, 'target_model': 'P1S'},
          ],
          'manual_start': true,
        },
        options: Options(validateStatus: (_) => true),
      );
      if (created.statusCode != 200) {
        return markTestSkipped('server has no cross-model jobs (#671)');
      }
      final id = created.data!['id'] as int;
      addTearDown(() => queue.delete(id));

      final item = (await queue.fetch(
        status: 'pending',
      )).firstWhere((q) => q.id == id);
      final first = item.variants.first;
      final second = item.variants.last;

      // What `queue_versions_ui_test.dart` saw the edit screen send: the server
      // takes it and leaves the versions as they were.
      final saved = (await replayWrites(
        dio,
        recordedWrites('queue_versions_edit'),
        item: id,
      )).single;
      expect(saved.statusCode, 200, reason: '${saved.data}');
      final after = (await queue.fetch(
        status: 'pending',
      )).firstWhere((q) => q.id == id);
      expect(after.variants.map((v) => v.libraryFileId), [
        seededFileId,
        otherFileId,
      ]);
      expect(after.printerId, isNull);

      if (!first.plateReported) {
        expect(second.plateReported, isFalse);
        return markTestSkipped('the server predates #3846');
      }
      expect(first.plateId, 1);
      expect(first.filamentOverrides!.single['color'], '#00FF00');
      expect(second.plateReported, isTrue);
      expect(second.plateId, isNull);
      expect(second.filamentOverrides, isNull);
    });
  });
}
