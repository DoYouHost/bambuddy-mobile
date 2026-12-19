import 'package:bambuddy_mobile/core/api/api_exceptions.dart';
import 'package:bambuddy_mobile/core/models/queue_item.dart';
import 'package:bambuddy_mobile/data/library_repository.dart';
import 'package:bambuddy_mobile/data/queue_repository.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import 'contract_harness.dart';

/// `gate_failed_models` on a queue row (server #3965) against a real server: a
/// server that sends it sends a list, one that predates it sends no key, and the
/// app reads both without inventing a held model.
///
/// A failed print needs the scheduler to start a job and the printer to fail it,
/// which the stack cannot stage; the held state itself is covered by the model
/// and widget tests.
void main() {
  group('queue gate models contract', skip: contractSkipReason, () {
    late Dio dio;
    late QueueRepository queue;
    late int printerId;
    late int fileId;

    setUpAll(() async {
      dio = await authenticatedDio();
      queue = QueueRepository(dio);
      printerId =
          ((await dio.get<List<dynamic>>(
                    '/api/v1/printers/',
                  )).data!.firstWhere(isSeededRow)
                  as Map<String, dynamic>)['id']
              as int;
      fileId = (await LibraryRepository(dio).listFiles()).first.id;
    });

    /// A staged job: `manual_start` keeps the scheduler away from it.
    Future<int> stage() async {
      final before = {for (final i in await queue.fetch()) i.id};
      await queue.addFromLibraryFile(
        fileId,
        printerId: printerId,
        options: const QueueCreateOptions(manualStart: true),
      );
      final made = (await queue.fetch()).firstWhere(
        (i) => !before.contains(i.id),
      );
      addTearDown(() async {
        try {
          await queue.delete(made.id);
        } on AppApiException {
          // Already gone, which is all the cleanup wanted.
        }
      });
      return made.id;
    }

    test('the key is a list or absent, and no job is held by it', () async {
      final id = await stage();
      final row =
          (await dio.get<List<dynamic>>(
                '/api/v1/queue/',
                queryParameters: {'status': 'pending'},
              )).data!.firstWhere((r) => (r as Map)['id'] == id)
              as Map<String, dynamic>;
      final job = (await queue.fetch()).firstWhere((i) => i.id == id);

      if (row.containsKey('gate_failed_models')) {
        expect(row['gate_failed_models'], isA<List<dynamic>>());
        expect(job.gateFailedModels, isEmpty);
      } else {
        expect(job.gateFailedModels, isNull);
      }
      expect(gateBlockedModels([job]), isEmpty);
    });
  });
}
