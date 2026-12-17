import 'package:bambuddy_mobile/core/api/endpoints.dart';
import 'package:bambuddy_mobile/data/library_repository.dart';
import 'package:bambuddy_mobile/data/queue_repository.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import 'contract_harness.dart';

/// The time of each alternative of a job (server #3823) against a real server:
/// what a version carries, and that the job's own time is the one of its
/// versions. The versions here are two copies of one file, so every time is
/// equal and the job reads as exact; that the longest of different times wins is
/// the unit tests' (`queue_time_up_to_test.dart`). A server before it sends
/// neither key, and the app then reads the job as exact.
void main() {
  group('queue variant time contract', skip: contractSkipReason, () {
    late Dio dio;
    late QueueRepository queue;
    late int seededFileId;
    late int otherFileId;

    setUpAll(() async {
      dio = await authenticatedDio();
      queue = QueueRepository(dio);
      final library = LibraryRepository(dio);
      final seeded = (await library.listFiles()).firstWhere(
        (f) => f.filename == 'contract-probe.3mf',
      );
      seededFileId = seeded.id;
      final bytes = (await dio.get<List<int>>(
        '${Endpoints.libraryFile(seeded.id)}/download',
        options: Options(responseType: ResponseType.bytes),
      )).data!;
      final uploaded = await dio.post<Map<String, dynamic>>(
        Endpoints.libraryFiles,
        data: FormData.fromMap({
          'file': MultipartFile.fromBytes(bytes, filename: 'variant-time.3mf'),
        }),
      );
      otherFileId = uploaded.data!['id'] as int;
    });

    tearDownAll(() => LibraryRepository(dio).deleteFile(otherFileId));

    test('a version carries its time and the job shows it', () async {
      final created = await dio.post<Map<String, dynamic>>(
        Endpoints.queue,
        data: {
          'variants': [
            {'library_file_id': seededFileId, 'target_model': 'X1C'},
            {'library_file_id': otherFileId, 'target_model': 'P1S'},
          ],
          'manual_start': true,
        },
        options: Options(validateStatus: (_) => true),
      );
      // An older server refuses a job with neither file nor archive; any other
      // refusal is a failure, not a missing feature.
      if (created.statusCode == 400 &&
          '${created.data}'.contains('Either archive_id or library_file_id')) {
        markTestSkipped('server has no cross-model jobs (#671)');
        return;
      }
      expect(created.statusCode, 200, reason: '${created.data}');
      final id = created.data!['id'] as int;
      addTearDown(() => queue.delete(id));

      final raw = (await dio.get<List<dynamic>>(
        Endpoints.queue,
        queryParameters: {'status': 'pending'},
      )).data!.cast<Map<String, dynamic>>().firstWhere((r) => r['id'] == id);
      final rawVariants = (raw['variants'] as List)
          .cast<Map<String, dynamic>>();
      final item = (await queue.fetch(
        status: 'pending',
      )).firstWhere((q) => q.id == id);

      if (!rawVariants.first.containsKey('print_time_seconds')) {
        expect(
          item.variants.map((v) => v.printTimeSeconds),
          everyElement(isNull),
        );
        expect(item.printTimeIsUpTo, isFalse);
        return;
      }
      final times = [
        for (final v in rawVariants) v['print_time_seconds'] as int?,
      ];
      expect([for (final v in item.variants) v.printTimeSeconds], times);
      expect(item.variants.every((v) => v.fileAvailable), isTrue);
      final known = times.nonNulls.where((t) => t > 0).toList();
      // The seeded probe is sliced, so it has a time: without one this test
      // would pass having checked nothing.
      expect(known, isNotEmpty, reason: 'the probe has a print time');
      expect(
        item.printTimeSeconds,
        known.reduce((a, b) => a > b ? a : b),
        reason: 'the longest version, until a printer takes one',
      );
      // The same file twice: every time is equal, so the job is exact.
      expect(item.printTimeIsUpTo, isFalse);
    });
  });
}
