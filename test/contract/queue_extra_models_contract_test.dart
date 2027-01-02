import 'package:bambuddy_mobile/core/api/api_exceptions.dart';
import 'package:bambuddy_mobile/core/api/endpoints.dart';
import 'package:bambuddy_mobile/core/models/queue_item.dart';
import 'package:bambuddy_mobile/data/library_repository.dart';
import 'package:bambuddy_mobile/data/queue_repository.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import 'contract_harness.dart';
import 'sent_writes.dart';

/// "Also print on" (#2590) against a real server: what the form sends is kept,
/// cleared and dropped as the app expects, and a server before it takes the
/// writes and keeps nothing.
void main() {
  group('extra target models contract', skip: contractSkipReason, () {
    late Dio dio;
    late QueueRepository queue;
    late bool served;
    late int fileId;
    final printers = <int>[];

    setUpAll(() async {
      dio = await authenticatedDio();
      queue = QueueRepository(dio);
      // The document, not the version: the dailies of 1.4.1b1 have the field
      // and the 1.4.1 release does not.
      final document = await dio.get<String>(
        Endpoints.openApi,
        options: Options(responseType: ResponseType.plain),
      );
      served = document.data!.contains('"extra_target_models"');
      fileId = (await LibraryRepository(dio).listFiles()).first.id;
      for (final (i, model) in ['X1C', 'P1S', 'A1 mini'].indexed) {
        printers.add(
          await createBrokerPrinter(
            dio,
            name: 'Contract extra $model',
            serial: '00M00A00000259$i',
            model: model,
          ),
        );
      }
    });

    tearDownAll(() async {
      for (final id in printers) {
        await dio.delete<dynamic>(Endpoints.printer(id));
      }
    });

    Future<QueueItem> row(int id) async =>
        (await queue.fetch()).firstWhere((i) => i.id == id);

    /// The job the form's recorded create makes, held so nothing runs it.
    Future<int> create() async {
      final before = {for (final i in await queue.fetch()) i.id};
      final recorded = recordedWrites('queue_extra_models').single;
      final sent = (await replayWrites(
        dio,
        [
          (
            method: recorded.method,
            path: recorded.path,
            body: {
              ...recorded.body! as Map<String, dynamic>,
              'manual_start': true,
            },
            query: recorded.query,
          ),
        ],
        ids: {'library_file_id': fileId},
      )).single;
      expect(sent.statusCode, 200, reason: '${sent.data}');
      final made = (await queue.fetch()).firstWhere(
        (i) => !before.contains(i.id),
      );
      addTearDown(() => queue.delete(made.id));
      return made.id;
    }

    test('what the form sends is kept', () async {
      final item = await row(await create());

      expect(item.targetModel, 'X1C');
      expect(item.extraTargetModels, served ? ['P1S'] : isEmpty);
    });

    test('a list naming the model alone is cleared and filled again', () async {
      final id = await create();

      await queue.updateItem(id, extraTargetModels: const <String>[]);
      expect((await row(id)).extraTargetModels, isEmpty);

      await queue.updateItem(id, extraTargetModels: ['p1s']);
      // Stored in the printers' spelling.
      expect((await row(id)).extraTargetModels, served ? ['P1S'] : isEmpty);
    });

    test('a printer of its own drops the models', () async {
      final id = await create();

      await queue.updateItem(id, printerId: printers[0], targetModel: null);

      expect((await row(id)).extraTargetModels, isEmpty);
    });

    test('a model of another family is refused', () async {
      if (!served) return markTestSkipped('the server predates #2590');
      final id = await create();

      await expectLater(
        queue.updateItem(id, extraTargetModels: ['A1 mini']),
        throwsA(isA<AppApiException>()),
      );
      expect((await row(id)).extraTargetModels, ['P1S']);
    });
  });
}
