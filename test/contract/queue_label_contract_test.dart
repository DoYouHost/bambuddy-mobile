import 'package:bambuddy_mobile/core/api/api_exceptions.dart';
import 'package:bambuddy_mobile/core/models/queue_item.dart';
import 'package:bambuddy_mobile/data/library_repository.dart';
import 'package:bambuddy_mobile/data/queue_repository.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import 'contract_harness.dart';
import 'sent_writes.dart';

/// The queue job's own label (server #3847) against a real server: how it is
/// stored, what narrows the history and its clear, and that a server before it
/// takes the writes and keeps nothing.
void main() {
  group('queue label contract', skip: contractSkipReason, () {
    late Dio dio;
    late QueueRepository queue;
    late int printerId;
    late int fileId;
    late bool served;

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
      // The row is the evidence: a version number cannot tell the daily builds
      // before #3847 from those after it.
      await queue.addFromLibraryFile(
        fileId,
        printerId: printerId,
        options: const QueueCreateOptions(manualStart: true),
      );
      final row =
          (await dio.get<List<dynamic>>(
                '/api/v1/queue/',
                queryParameters: {'status': 'pending'},
              )).data!.last
              as Map<String, dynamic>;
      served = row.containsKey('label');
      await queue.delete(row['id'] as int);
    });

    Future<void> remove(int id) async {
      try {
        await queue.delete(id);
      } on AppApiException {
        // Already gone, which is all the cleanup wanted.
      }
    }

    /// A staged job: `manual_start` keeps the scheduler away from it.
    Future<int> stage([String? label]) async {
      final before = {for (final i in await queue.fetch()) i.id};
      await queue.addFromLibraryFile(
        fileId,
        printerId: printerId,
        options: QueueCreateOptions(manualStart: true, label: label),
      );
      final made = (await queue.fetch()).firstWhere(
        (i) => !before.contains(i.id),
      );
      addTearDown(() => remove(made.id));
      return made.id;
    }

    Future<String?> labelOf(int id) async =>
        (await queue.fetch()).firstWhere((i) => i.id == id).label;

    test('a create, an edit and a bulk edit store it trimmed', () async {
      if (!served) return markTestSkipped('the server predates #3847');
      final a = await stage('  Order #7652  ');
      final b = await stage();
      expect(await labelOf(a), 'Order #7652');
      expect(await labelOf(b), isNull);

      await queue.updateItem(b, label: 'Order #7700');
      expect(await labelOf(b), 'Order #7700');
      await queue.updateItem(b, label: '   ');
      expect(await labelOf(b), isNull);

      await queue.bulkUpdate([a, b], const QueueBulkChanges(label: 'Batch 9'));
      expect([await labelOf(a), await labelOf(b)], ['Batch 9', 'Batch 9']);
      await queue.bulkUpdate([a, b], const QueueBulkChanges(label: null));
      expect([await labelOf(a), await labelOf(b)], [null, null]);
    });

    test('a hundred characters are taken and one more is refused', () async {
      if (!served) return markTestSkipped('the server predates #3847');
      final a = await stage();
      final longest = 'x' * queueLabelMaxLength;

      await queue.updateItem(a, label: longest);
      expect(await labelOf(a), longest);

      await expectLater(
        queue.updateItem(a, label: '${longest}x'),
        throwsA(isA<AppApiException>()),
      );
    });

    test('the history and its clear keep to the label', () async {
      if (!served) return markTestSkipped('the server predates #3847');
      final tag = 'ct-${DateTime.now().microsecondsSinceEpoch}';
      final wanted = await stage('$tag order');
      final other = await stage('$tag-other');
      final bare = await stage();
      for (final id in [wanted, other, bare]) {
        await queue.cancel(id);
      }
      Future<Set<int>> history([String label = '']) async => {
        for (final item in (await queue.fetchHistoryPage(
          sortBy: 'date',
          reverse: false,
          limit: 1000,
          label: label,
        )).items)
          item.id,
      };

      expect(await history('$tag ORDER'), {wanted});
      expect(await history(tag), {wanted, other});

      await queue.clearHistory(const [], label: '$tag order');

      final left = await history();
      expect(left, isNot(contains(wanted)));
      expect(left, containsAll([other, bare]));
    });

    test('a copy of a job keeps its label', () async {
      if (!served) return markTestSkipped('the server predates #3847');
      final a = await stage('Order #7652');

      final copy = (await queue.duplicate([a])).created.single;
      addTearDown(() => remove(copy));

      expect(await labelOf(copy), 'Order #7652');
    });

    // The recordings are what `queue_label_ui_test.dart` saw the screens send.
    test('what the print form sends creates and edits the label', () async {
      if (!served) return markTestSkipped('the server predates #3847');
      final before = {for (final i in await queue.fetch()) i.id};
      final created = (await replayWrites(
        dio,
        recordedWrites('queue_label_create'),
        ids: {'library_file_id': fileId, 'printer_id': printerId},
      )).single;
      expect(created.statusCode, 200, reason: '${created.data}');
      final made = (await queue.fetch()).firstWhere(
        (i) => !before.contains(i.id),
      );
      addTearDown(() => remove(made.id));
      expect(made.label, '#7652');

      final edited = (await replayWrites(
        dio,
        recordedWrites('queue_label_edit'),
        item: made.id,
        ids: {'printer_id': printerId},
      )).single;
      expect(edited.statusCode, 200, reason: '${edited.data}');
      expect(await labelOf(made.id), '#7700');
    });

    test('what the bulk edit sends sets and removes it', () async {
      if (!served) return markTestSkipped('the server predates #3847');
      final a = await stage();
      final b = await stage();
      Future<void> replay(String name) async {
        final res = (await replayWrites(
          dio,
          recordedWrites(name),
          ids: {
            'item_ids': [a, b],
          },
        )).single;
        expect(res.statusCode, 200, reason: '${res.data}');
      }

      await replay('queue_label_bulk_set');
      expect([await labelOf(a), await labelOf(b)], ['#7700', '#7700']);
      await replay('queue_label_bulk_remove');
      expect([await labelOf(a), await labelOf(b)], [null, null]);
    });

    test('what the filtered clear sends removes only the labelled', () async {
      if (!served) return markTestSkipped('the server predates #3847');
      final labelled = await stage('#7652');
      final bare = await stage();
      await queue.cancel(labelled);
      await queue.cancel(bare);

      final res = (await replayWrites(
        dio,
        recordedWrites('queue_label_history_clear'),
      )).single;

      expect(res.statusCode, 200, reason: '${res.data}');
      final left = {for (final i in await queue.fetchHistory()) i.id};
      expect(left, isNot(contains(labelled)));
      expect(left, contains(bare));
    });

    test('a filtered drag moves two jobs and leaves the one between', () async {
      if (!served) return markTestSkipped('the server predates #3847');
      final a = await stage('#7652');
      final hidden = await stage();
      final c = await stage('#7652');
      Future<Map<int, int>> positions() async => {
        for (final i in await queue.fetch(status: 'pending')) i.id: i.position,
      };
      final before = await positions();

      // The recorded request moves the third job over the first, around the
      // hidden second; the ids and places here are this server's.
      final recorded = recordedWrites('queue_label_reorder').single;
      expect(((recorded.body as Map)['items'] as List).map((e) => e['id']), [
        81,
        79,
      ]);
      final res = await dio.request<dynamic>(
        recorded.path,
        options: Options(method: recorded.method),
        data: {
          'items': [
            {'id': c, 'position': before[a]},
            {'id': a, 'position': before[c]},
          ],
        },
      );

      expect(res.statusCode, 200);
      final after = await positions();
      expect(after[hidden], before[hidden]);
      expect(after[c], before[a]);
      expect(after[a], before[c]);
    });

    test('a server before it takes the writes and keeps nothing', () async {
      if (served) return markTestSkipped('the server keeps labels');
      final a = await stage('Order #7652');
      await queue.updateItem(a, label: 'Order #7700');
      expect(await labelOf(a), isNull);
      // A filtered clear there would remove the whole history: none is sent.
      await queue.cancel(a);
      expect(await queue.clearHistory(const [], label: 'x'), (
        cleared: 0,
        kept: 0,
      ));
      // The label alone is nothing to change there.
      final b = await stage();
      await expectLater(
        queue.bulkUpdate([b], const QueueBulkChanges(label: 'x')),
        throwsA(isA<AppApiException>()),
      );
    });
  });
}
