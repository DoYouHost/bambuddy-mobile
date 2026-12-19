import 'package:bambuddy_mobile/core/api/api_exceptions.dart';
import 'package:bambuddy_mobile/core/api/server_version.dart';
import 'package:bambuddy_mobile/core/models/queue_item.dart';
import 'package:bambuddy_mobile/core/settings/server_profile.dart';
import 'package:bambuddy_mobile/core/watch/wear_queue_op.dart';
import 'package:bambuddy_mobile/data/library_repository.dart';
import 'package:bambuddy_mobile/data/queue_repository.dart';
import 'package:bambuddy_mobile/data/watch_queue_gateway.dart';
import 'package:bambuddy_mobile/wear/screens/wear_queue_mapping_screen.dart';
import 'package:bambuddy_mobile/wear/wear_queue.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import 'contract_harness.dart';

/// What the watch's queue screens ask for and send, run against a real server
/// through the class both of the watch's transports use, with the arguments the
/// screens pass (`test/wear/wear_queue_test.dart`).
void main() {
  group('watch queue contract', skip: contractSkipReason, () {
    late Dio dio;
    late QueueRepository queue;
    late WatchQueueGateway gateway;
    late int printerId;
    late int fileId;

    setUpAll(() async {
      dio = await authenticatedDio();
      queue = QueueRepository(dio);
      gateway = WatchQueueGateway(dio, authMode: () => AuthMode.jwt);
      printerId =
          ((await dio.get<List<dynamic>>(
                    '/api/v1/printers/',
                  )).data!.firstWhere(isSeededRow)
                  as Map<String, dynamic>)['id']
              as int;
      fileId = (await LibraryRepository(dio).listFiles()).first.id;
    });

    Future<void> remove(int id) async {
      try {
        await queue.delete(id);
      } on AppApiException {
        // Already gone, which is all the cleanup wanted.
      }
    }

    /// A staged job, which the scheduler leaves alone.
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
      addTearDown(() => remove(made.id));
      return made.id;
    }

    Future<WearQueue> list() async =>
        WearQueue.fromJson(await gateway.run(WearQueueOp.list, const {}));

    test('the plate setting beside the fleet is readable', () async {
      expect(await gateway.plateGate(), isNotNull);
    });

    test('the list parses and an admin may start what waits', () async {
      final id = await stage();

      final shown = await list();

      final item = shown.byId(id)!;
      expect(item.statusKind, QueueItemStatusKind.pending);
      expect(item.printerId, printerId);
      expect(item.libraryFileId, fileId);
      expect(item.manualStart, isTrue);
      expect(shown.startable, contains(id));
      expect(shown.claims, isNot(contains(id)));
    });

    test('a dragged order is stored', () async {
      final a = await stage();
      final b = await stage();
      final others = [
        for (final i in (await list()).items)
          if (i.id != a && i.id != b) i.id,
      ];

      await gateway.run(WearQueueOp.reorder, {
        'ids': [...others, b, a],
      });

      final order = [for (final i in (await list()).items) i.id];
      expect(order.indexOf(b), lessThan(order.indexOf(a)));
    });

    test('the mapping reads, and what is saved is what comes back', () async {
      final id = await stage();

      final data = wearMappingFromJson(
        await gateway.run(WearQueueOp.mapping, {
          'itemId': id,
          'printerId': printerId,
        }),
      );
      expect(data.item.id, id);

      await gateway.run(WearQueueOp.saveMapping, {
        'itemId': id,
        'mapping': [1, -1],
      });
      final saved = (await queue.fetch()).firstWhere((i) => i.id == id);
      expect(saved.amsMapping, [1, -1]);

      await gateway
          .run(WearQueueOp.rereadAms, {'printerId': printerId})
          .catchError((Object _) => <String, dynamic>{});
    });

    test(
      'duplicate is offered and works from the server that has it',
      () async {
        final served = await contractServes(ServerFeature.queueDuplicate);
        final id = await stage();

        if (!served) return;
        final answer = await gateway.run(WearQueueOp.duplicate, {'itemId': id});

        expect(answer, {'created': 1, 'skipped': 0});
        for (final item in await queue.fetch()) {
          if (item.id > id) addTearDown(() => remove(item.id));
        }
      },
    );

    test('resuming a printer with nothing held restores nothing', () async {
      final answer = await gateway.run(WearQueueOp.resumePrinter, {
        'printerId': printerId,
      });

      expect(answer, {'restored': 0});
    });

    test('a cancelled job moves to the history, can be removed, and the '
        'history clears', () async {
      final a = await stage();
      final b = await stage();
      await gateway.run(WearQueueOp.cancel, {'itemId': a});
      await gateway.run(WearQueueOp.cancel, {'itemId': b});
      expect((await list()).byId(a), isNull);

      Future<List<int>> history() async {
        final answer = await gateway.run(WearQueueOp.history, {'limit': 20});
        expect(answer['mayClear'], isTrue);
        return [
          for (final row in answer['items'] as List) (row as Map)['id'] as int,
        ];
      }

      expect(await history(), containsAll([a, b]));
      expect(await gateway.run(WearQueueOp.delete, {'itemId': a}), {
        'deleted': true,
      });
      expect(await history(), isNot(contains(a)));

      // On a connection that has read no history yet, which must not turn a
      // clear into deleting nothing.
      final cleared = await WatchQueueGateway(
        dio,
        authMode: () => AuthMode.jwt,
      ).run(WearQueueOp.clearHistory, const {});

      expect(cleared['cleared'], greaterThanOrEqualTo(1));
      expect(await history(), isEmpty);
    });

    test('a start of a job that has gone is the server\'s refusal', () async {
      final id = await stage();
      await queue.delete(id);

      await expectLater(
        gateway.run(WearQueueOp.start, {'itemId': id, 'printerId': printerId}),
        throwsA(isA<AppApiException>()),
      );
    });
  });
}
