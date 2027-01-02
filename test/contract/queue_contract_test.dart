import 'dart:math';

import 'package:bambuddy_mobile/core/ams/filament_mapping.dart';
import 'package:bambuddy_mobile/core/api/endpoints.dart';
import 'package:bambuddy_mobile/core/models/queue_item.dart';
import 'package:bambuddy_mobile/data/library_repository.dart';
import 'package:bambuddy_mobile/data/printers_repository.dart';
import 'package:bambuddy_mobile/data/queue_repository.dart';
import 'package:bambuddy_mobile/data/slicer_repository.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import 'contract_harness.dart';
import 'sent_writes.dart';

void main() {
  group('queue contract', skip: contractSkipReason, () {
    late Dio dio;
    late QueueRepository queue;

    setUpAll(() async {
      dio = await authenticatedDio();
      queue = QueueRepository(dio);
    });

    test('Endpoints.queue requires trailing slash', () {
      expect(Endpoints.queue, endsWith('/'));
    });

    test('GET /queue/ decodes list into QueueItem', () async {
      final items = await queue.fetch();

      expect(items, isA<List<QueueItem>>());
      if (items.isNotEmpty) {
        final item = items.first;
        expect(item.id, greaterThan(0));
        expect(item.position, greaterThanOrEqualTo(0));
        expect(item.status, isNotNull);
        expect(item.statusKind, isNot(equals(QueueItemStatusKind.unknown)));
      }
    });

    test('fetchActive filters for pending and printing jobs', () async {
      final active = await queue.fetchActive();

      expect(active, isA<List<QueueItem>>());
      for (final item in active) {
        expect(
          item.statusKind,
          anyOf(QueueItemStatusKind.pending, QueueItemStatusKind.printing),
        );
      }
    });

    test('color_substitutions is a list or null, never anything else', () async {
      // Written only when a job is dispatched on a printer (#3279), which the
      // seeded server never does, so this proves the shape an idle queue and an
      // older server (no key at all) send, not a substitution's content; that
      // is covered by the model and widget tests from the server's schema.
      final raw = (await dio.get<List<dynamic>>(
        Endpoints.queue,
      )).data!.cast<Map<String, dynamic>>();
      expect(raw, isNotEmpty);
      for (final row in raw) {
        expect(row['color_substitutions'], anyOf(isNull, isA<List<dynamic>>()));
      }
      for (final item in await queue.fetch()) {
        expect(item.colorSubstitutions, isEmpty);
      }
    });

    test('reorder endpoint responds with valid status code', () async {
      final items = await queue.fetch();
      if (items.isEmpty) return;

      final item = items.first;

      // Reorder with the current single ID preserves order
      await expectLater(queue.reorder([(id: item.id, position: 0)]), completes);
    });

    test(
      'the seeded print maps onto the seeded printer as the web maps it',
      () async {
        // The whole path the mapping sheet takes, against the server's own
        // answers: the plate's used filaments (no full_slots), the live slots,
        // the grams the "prefer lowest" sort reads and the setting itself.
        final printers = PrintersRepository(dio);
        final printerId =
            ((await dio.get<List<dynamic>>(
                      '/api/v1/printers/',
                    )).data!.firstWhere(isSeededRow)
                    as Map<String, dynamic>)['id']
                as int;
        final item = (await queue.fetch()).firstWhere(
          (i) => i.libraryFileId != null,
        );

        final requirements = await SlicerRepository(dio).filamentRequirements(
          id: item.libraryFileId!,
          isArchive: false,
          fullSlots: false,
        );
        expect(requirements, isNotEmpty);
        for (final r in requirements) {
          expect(r.slotId, greaterThan(0));
          expect(
            r.trayInfoIdx,
            isNotNull,
            reason: 'tray_info_idx is always sent',
          );
        }

        final status = await printers.fetchStatus(printerId);
        final loaded = buildLoadedFilaments(status);
        expect(
          [for (final f in loaded) f.globalTrayId],
          [0, 1],
          reason: 'the seed loads red and green PLA in AMS 0',
        );

        final remain = await printers.fetchInventoryRemain(printerId);
        expect(remain.grams, isA<Map<int, double>>());
        final settings = (await dio.get<Map<String, dynamic>>(
          '/api/v1/settings/',
        )).data!;
        expect(settings['prefer_lowest_filament'], isA<bool?>());

        final mapping = buildAmsMapping(
          buildFilamentComparison(
            requirements,
            loaded,
            const {},
            preferLowest: effectivePreferLowest(
              settings['prefer_lowest_filament'] as bool?,
              status?.amsFilamentBackup,
            ),
            inventoryByTrayId: remain.grams,
            ftsActive: status?.filaSwitch?.installed ?? false,
          ),
        );
        expect(
          mapping,
          hasLength(requirements.map((r) => r.slotId).reduce(max)),
        );
        for (final global in mapping!) {
          expect(global == -1 || global == 0 || global == 1, isTrue);
        }
      },
    );

    test('a save without ams_mapping keeps the stored one', () async {
      // What the edit form relies on when the printer reports no loaded slot:
      // like the web, it sends no mapping then, and that must not clear it.
      // On a printer job — a model job keeps no mapping at all (#3239).
      final printerId =
          ((await dio.get<List<dynamic>>(
                    '/api/v1/printers/',
                  )).data!.firstWhere(isSeededRow)
                  as Map<String, dynamic>)['id']
              as int;
      final item = (await queue.fetch()).firstWhere(
        (i) => i.libraryFileId != null,
      );
      addTearDown(
        () => queue.updateItem(
          item.id,
          printerId: item.printerId,
          targetModel: item.targetModel,
          amsMapping: item.amsMapping,
        ),
      );
      await queue.updateItem(item.id, printerId: printerId, targetModel: null);

      await queue.setAmsMapping(item.id, [1]);
      await queue.updateItem(item.id, manualStart: item.manualStart);
      final kept = (await queue.fetch()).firstWhere((i) => i.id == item.id);
      expect(kept.amsMapping, [1]);
    });

    test('a printer job keeps its changed slots, null clears them', () async {
      // What the edit form sends for one printer (`printerOverridesForPlate`
      // on the web). The server narrows the list to the slots the plate
      // prints, so the slot comes from the plate's own requirements.
      final printerId =
          ((await dio.get<List<dynamic>>(
                    '/api/v1/printers/',
                  )).data!.firstWhere(isSeededRow)
                  as Map<String, dynamic>)['id']
              as int;
      final item = (await queue.fetch()).firstWhere(
        (i) => i.libraryFileId != null,
      );
      final slot = (await SlicerRepository(dio).filamentRequirements(
        id: item.libraryFileId!,
        isArchive: false,
        fullSlots: false,
      )).first.slotId;
      addTearDown(
        () => queue.updateItem(
          item.id,
          printerId: item.printerId,
          targetModel: item.targetModel,
          filamentOverrides: item.filamentOverrides,
        ),
      );

      await queue.updateItem(
        item.id,
        printerId: printerId,
        targetModel: null,
        filamentOverrides: [
          {
            'slot_id': slot,
            'type': 'PETG',
            'color': '#00FF00',
            'color_name': 'Green',
            'tray_info_idx': 'GFG00',
            'force_color_match': true,
          },
        ],
      );
      final kept = (await queue.fetch()).firstWhere((i) => i.id == item.id);
      expect(kept.filamentOverrides?.single['force_color_match'], isTrue);
      // The stored variant comes back for the next edit to keep.
      expect(kept.filamentOverrides?.single['tray_info_idx'], 'GFG00');

      await queue.updateItem(item.id, filamentOverrides: null);
      final cleared = (await queue.fetch()).firstWhere((i) => i.id == item.id);
      expect(cleared.filamentOverrides, isNull);
    });

    test('a forced slot sent as the print form builds it is kept', () async {
      // A tick over a hand-picked tray (#3445): the tray's own filament, on a
      // job for one printer.
      final printerId =
          ((await dio.get<List<dynamic>>(
                    '/api/v1/printers/',
                  )).data!.firstWhere(isSeededRow)
                  as Map<String, dynamic>)['id']
              as int;
      final file = (await LibraryRepository(
        dio,
      ).listFiles()).firstWhere((f) => f.filename == 'contract-probe.3mf');
      final before = {for (final i in await queue.fetch()) i.id};

      final res = (await replayWrites(
        dio,
        recordedWrites('queue_create_forced_tray'),
        ids: {'library_file_id': file.id, 'printer_id': printerId},
      )).single;

      expect(res.statusCode, 200, reason: '${res.data}');
      final job = (await queue.fetch()).firstWhere(
        (i) => !before.contains(i.id),
      );
      addTearDown(() => queue.delete(job.id));
      // The server drops an override of a slot the plate does not print.
      final slots = await SlicerRepository(
        dio,
      ).filamentRequirements(id: file.id, isArchive: false, fullSlots: false);
      if (!slots.any((r) => r.slotId == 1)) {
        return markTestSkipped('the probe file prints no slot 1');
      }
      // Before #3133 only a job for "any model" kept its overrides: the create is
      // accepted and they are dropped. 1.2.5.7 has it.
      if (await contractBaseBelow((1, 2, 5, 7))) {
        expect(job.filamentOverrides, isNull);
        return;
      }
      expect(job.filamentOverrides?.single, {
        'slot_id': 1,
        'type': 'PLA',
        'color': '#0000FF',
        'color_name': 'Blue',
        'tray_info_idx': 'GFA00',
        'force_color_match': true,
      });
    });

    test('a rack pick comes back keyed by group, null clears it', () async {
      // What the mapping's rack picker writes (#1784): every group once one is
      // picked, as `{group: position}` with the keys stringified on the wire.
      final printerId =
          ((await dio.get<List<dynamic>>(
                    '/api/v1/printers/',
                  )).data!.firstWhere(isSeededRow)
                  as Map<String, dynamic>)['id']
              as int;
      final item = (await queue.fetch()).firstWhere(
        (i) => i.libraryFileId != null,
      );
      addTearDown(
        () => queue.updateItem(
          item.id,
          printerId: item.printerId,
          targetModel: item.targetModel,
          nozzleRackChoice: item.nozzleRackChoice,
        ),
      );

      // The field came in 1.2.5.3. An older server does not list it and drops
      // what is sent without a word: the app has to write it without an error
      // and read it back as "not chosen".
      final listed =
          (await dio.get<List<dynamic>>('/api/v1/queue/')).data!.first
              as Map<String, dynamic>;
      if (!listed.containsKey('nozzle_rack_choice')) {
        await queue.updateItem(
          item.id,
          printerId: printerId,
          targetModel: null,
          nozzleRackChoice: const {1: 3, 2: 3},
        );
        final read = (await queue.fetch()).firstWhere((i) => i.id == item.id);
        expect(read.nozzleRackChoice, isNull);
        return;
      }

      await queue.updateItem(
        item.id,
        printerId: printerId,
        targetModel: null,
        nozzleRackChoice: const {1: 3, 2: 3},
      );
      final kept = (await queue.fetch()).firstWhere((i) => i.id == item.id);
      // Two groups on one position is stored as sent: refusing it is the
      // dispatcher's job, and the picker leaves it to that, as the web does.
      expect(kept.nozzleRackChoice, {1: 3, 2: 3});

      await queue.updateItem(item.id, nozzleRackChoice: null);
      final cleared = (await queue.fetch()).firstWhere((i) => i.id == item.id);
      expect(cleared.nozzleRackChoice, isNull);
    });

    test(
      'a cancelled item reaches the history, and leaves it on delete',
      () async {
        final file = (await LibraryRepository(
          dio,
        ).listFiles()).firstWhere((f) => f.filename == 'contract-probe.3mf');
        final before = {for (final i in await queue.fetch()) i.id};
        await queue.addFromLibraryFile(
          file.id,
          options: const QueueCreateOptions(manualStart: true),
        );
        final id = (await queue.fetch())
            .firstWhere((i) => !before.contains(i.id))
            .id;

        await queue.cancel(id);
        final history = await queue.fetchHistory();
        final cancelled = history.singleWhere((i) => i.id == id);
        expect(cancelled.statusKind, QueueItemStatusKind.cancelled);
        // The row's "added by"; the contract user queued it.
        expect(cancelled.createdByUsername, isNotEmpty);
        expect(
          history.every(
            (i) => const {
              QueueItemStatusKind.completed,
              QueueItemStatusKind.failed,
              QueueItemStatusKind.skipped,
              QueueItemStatusKind.cancelled,
            }.contains(i.statusKind),
          ),
          isTrue,
        );

        expect(await queue.delete(id), isTrue);
        expect((await queue.fetchHistory()).any((i) => i.id == id), isFalse);
      },
    );

    test(
      'the paged history lists it, and the clear button empties it',
      () async {
        final file = (await LibraryRepository(
          dio,
        ).listFiles()).firstWhere((f) => f.filename == 'contract-probe.3mf');
        final before = {for (final i in await queue.fetch()) i.id};
        await queue.addFromLibraryFile(
          file.id,
          options: const QueueCreateOptions(manualStart: true),
        );
        final id = (await queue.fetch())
            .firstWhere((i) => !before.contains(i.id))
            .id;
        await queue.cancel(id);

        // A repository of its own: the route latch starts unknown.
        final paged = QueueRepository(dio);
        final page = await paged.fetchHistoryPage(
          sortBy: 'date',
          reverse: false,
          limit: 1000,
        );
        expect(page.items.map((i) => i.id), contains(id));
        expect(page.total, greaterThanOrEqualTo(1));
        if (!page.serverOrdered) {
          markTestSkipped(
            'no GET /queue/history here; the four reads stand in',
          );
          expect(await queue.delete(id), isTrue);
          return;
        }
        expect(page.total, page.items.length);

        final res = (await replayWrites(
          dio,
          recordedWrites('queue_history_clear'),
        )).single;

        expect(res.statusCode, 200);
        expect(res.data, {
          'cleared': greaterThanOrEqualTo(1),
          'kept': isA<int>(),
        });
        final after = await paged.fetchHistoryPage(
          sortBy: 'date',
          reverse: false,
          limit: 1000,
        );
        expect(after.items.map((i) => i.id), isNot(contains(id)));
      },
    );
  });
}
