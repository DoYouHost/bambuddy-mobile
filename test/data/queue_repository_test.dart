import 'package:bambuddy_mobile/core/api/api_exceptions.dart';
import 'package:bambuddy_mobile/core/api/server_version_service.dart';
import 'package:bambuddy_mobile/core/models/calibration_option.dart';
import 'package:bambuddy_mobile/core/models/queue_item.dart';
import 'package:bambuddy_mobile/core/models/variant_group.dart';
import 'package:bambuddy_mobile/data/queue_repository.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http_mock_adapter/http_mock_adapter.dart';

import '../helpers.dart';

void main() {
  late Dio dio;
  late DioAdapter adapter;
  late QueueRepository repo;

  setUp(() {
    dio = testDio();
    adapter = mockServer(dio);
    repo = QueueRepository(dio);
  });

  test('fetch: parses list, id and statusKind are correct', () async {
    adapter.onGet(
      '/api/v1/queue/',
      (server) => server.reply(200, [readFixture('queue_item.json')]),
    );

    final items = await repo.fetch();

    expect(items, hasLength(1));
    expect(items.first.id, 78);
    expect(items.first.statusKind, QueueItemStatusKind.printing);
  });

  test('fetch: real server response parses in full', () async {
    // Fixture captured from a live bambuddy (see test/fixtures/README.md).
    // This is a tripwire on the contract: when the server changes the type of
    // a field the generated `fromJson` throws hard on, `parseJsonList` will
    // silently drop records and the queue screen will go empty with no error.
    final payload = readFixture('queue_list.json') as List<dynamic>;
    adapter.onGet('/api/v1/queue/', (server) => server.reply(200, payload));

    final items = await repo.fetch();

    expect(
      items,
      hasLength(payload.length),
      reason: 'not a single record may drop during parsing',
    );
    expect(items.map((i) => i.id), payload.map((r) => (r as Map)['id']));
  });

  test('fetch: 1.2.5 server response does not drop a single record', () async {
    // This is the empty screen from the report: three calibration fields came
    // in as strings, the generated cast to bool threw on EVERY record and the
    // list came out empty with a 200 status.
    final payload = readFixture('queue_list_tristate.json') as List<dynamic>;
    adapter.onGet('/api/v1/queue/', (server) => server.reply(200, payload));

    final items = await repo.fetch();

    expect(items, hasLength(payload.length));
    expect(items.map((i) => i.bedLevelling), [
      CalibrationOption.off,
      CalibrationOption.auto,
    ]);
    expect(items.map((i) => i.nozzleOffsetCali), [
      CalibrationOption.auto,
      CalibrationOption.off,
    ]);
    expect(
      items.where((i) => i.isActive),
      hasLength(2),
      reason: 'pending + printing — the queue screen has something to show',
    );
  });

  test('fetch: non-AMS items and odd names pass through without loss', () async {
    final payload = readFixture('queue_list.json') as List<dynamic>;
    adapter.onGet('/api/v1/queue/', (server) => server.reply(200, payload));

    final items = await repo.fetch();
    final fromLibrary = items.firstWhere((i) => i.libraryFileId != null);
    final external = items.firstWhere(
      (i) => i.amsMapping?.contains(254) ?? false,
    );
    final scheduled = items.firstWhere((i) => i.scheduledTime != null);

    expect(fromLibrary.libraryFileName, endsWith('.gcode.3mf'));
    expect(external.amsMapping, contains(254));
    expect(scheduled.scheduledTime, isA<DateTime>());
    // The server also returns names with broken encoding — must not crash anything.
    expect(items.map((i) => i.displayName), isNot(contains(isNull)));
  });

  test('fetch: history does not land in the active queue', () async {
    // This whole response is finished items (completed/cancelled/failed) —
    // exactly what looks like an "empty queue" on screen, and that's
    // correct: only pending/scheduled/printing/paused are active.
    final payload = readFixture('queue_list.json') as List<dynamic>;
    adapter.onGet('/api/v1/queue/', (server) => server.reply(200, payload));

    final items = await repo.fetch();

    expect(items.where((i) => i.isActive), isEmpty);
    expect(items.map((i) => i.statusKind).toSet(), {
      QueueItemStatusKind.completed,
      QueueItemStatusKind.cancelled,
      QueueItemStatusKind.failed,
    }, reason: 'no status from this response may land in unknown');
  });

  group('fetchActive', () {
    /// Two filtered requests instead of one for everything — matching on
    /// `queryParameters` is the point of the test here, not decoration.
    void mockStatus(String status, List<dynamic> reply) => adapter.onGet(
      '/api/v1/queue/',
      (server) => server.reply(200, reply),
      queryParameters: {'status': status},
    );

    Map<String, dynamic> item(int id, String status) => {
      'id': id,
      'position': 1,
      'status': status,
    };

    test(
      'asks separately for pending and printing, merges responses',
      () async {
        mockStatus('pending', [item(2, 'pending'), item(3, 'pending')]);
        mockStatus('printing', [item(1, 'printing')]);

        final items = await repo.fetchActive();

        expect(items.map((i) => i.id).toSet(), {1, 2, 3});
        expect(
          items.where((i) => i.statusKind == QueueItemStatusKind.printing),
          hasLength(1),
        );
      },
    );

    test(
      'an item that moved between responses appears once, as printing',
      () async {
        // Race built into two requests: the scheduler started 7 after the
        // pending list had been built.
        mockStatus('pending', [item(7, 'pending')]);
        mockStatus('printing', [item(7, 'printing')]);

        final items = await repo.fetchActive();

        expect(items, hasLength(1));
        expect(items.single.statusKind, QueueItemStatusKind.printing);
      },
    );

    test('an empty queue is an empty list, not an error', () async {
      mockStatus('pending', const []);
      mockStatus('printing', const []);

      expect(await repo.fetchActive(), isEmpty);
    });

    test('an error from either request does not get lost', () async {
      // The screen must show an error, not "empty queue" — that's the
      // difference between "server did not answer" and "nothing to print".
      mockStatus('pending', const []);
      adapter.onGet(
        '/api/v1/queue/',
        (server) => server.reply(500, {'detail': 'boom'}),
        queryParameters: {'status': 'printing'},
      );

      await expectLater(repo.fetchActive(), throwsA(isA<AppApiException>()));
    });
  });

  group('startNextPending (the watch button)', () {
    void mockPending(int printerId, List<dynamic> reply) => adapter.onGet(
      '/api/v1/queue/',
      (server) => server.reply(200, reply),
      queryParameters: {'printer_id': printerId, 'status': 'pending'},
    );

    // Positions all default to 1 on a real server, so every item here keeps
    // that unless a test is about position itself.
    Map<String, dynamic> item(
      int id, {
      int position = 1,
      int? printerId,
      String? targetModel,
      String? targetLocation,
      bool variants = false,
    }) => {
      'id': id,
      'position': position,
      'status': 'pending',
      'printer_id': printerId,
      'target_model': targetModel,
      'target_location': targetLocation,
      if (variants)
        'variants': [
          {
            'library_file_id': 1,
            'filename': 'a.gcode.3mf',
            'target_model': 'X1C',
            'position': 0,
          },
        ],
    };

    void mockAssign(int id) => adapter.onPatch(
      '/api/v1/queue/$id',
      (server) => server.reply(200, item(id, printerId: 1)),
      data: {'printer_id': 1, 'target_model': null},
    );

    void mockStart(int id) => adapter.onPost(
      '/api/v1/queue/$id/start',
      (server) => server.reply(200, item(id)),
    );

    final emptyQueue = throwsA(
      isA<StateError>().having((e) => e.message, 'message', 'empty-queue'),
    );

    test('this printer\'s own job beats older unassigned ones', () async {
      // Same position, and the "any X1C" job has the lower id: an id tiebreak
      // alone would start it instead of the one queued for this printer. No
      // unassigned listing is mocked — asking for it would fail the test.
      mockPending(1, [item(4, targetModel: 'X1C'), item(25, printerId: 1)]);
      mockStart(25);
      final sent = captureRequests(dio);

      await repo.startNextPending(1);

      expect(sent.calls, ['GET /api/v1/queue/', 'POST /api/v1/queue/25/start']);
    });

    test('an "any model" job for this printer is assigned with its model '
        'cleared', () async {
      mockPending(1, [item(4, targetModel: 'X1C')]);
      mockAssign(4);
      mockStart(4);
      final sent = captureRequests(dio);

      await repo.startNextPending(1);

      expect(sent.calls, [
        'GET /api/v1/queue/',
        'PATCH /api/v1/queue/4',
        'POST /api/v1/queue/4/start',
      ]);
      // The model has to go with the assignment, or the server answers 400.
      expect(sent.requests[1].data, {'printer_id': 1, 'target_model': null});
    });

    test('a job for the model in another location is left alone', () async {
      // The printer listing ignores `target_location`; the scheduler does not.
      mockPending(1, [item(4, targetModel: 'X1C', targetLocation: 'Office')]);
      adapter.onGet(
        '/api/v1/printers/',
        (server) => server.reply(200, [
          {'id': 1, 'name': 'X1C', 'location': 'Workshop'},
        ]),
      );
      mockPending(-1, [
        item(4, targetModel: 'X1C', targetLocation: 'Office'),
        item(9),
      ]);
      mockAssign(9);
      mockStart(9);
      final sent = captureRequests(dio);

      await repo.startNextPending(1);

      expect(sent.calls.last, 'POST /api/v1/queue/9/start');
      expect(sent.calls, isNot(contains('PATCH /api/v1/queue/4')));
    });

    test('from the unassigned list only jobs with no model and no '
        'alternatives', () async {
      mockPending(1, const []);
      mockPending(-1, [
        item(6, targetModel: 'A1'),
        item(7, variants: true),
        item(8, position: 2),
      ]);
      mockAssign(8);
      mockStart(8);
      final sent = captureRequests(dio);

      await repo.startNextPending(1);

      expect(sent.calls.skip(2), [
        'PATCH /api/v1/queue/8',
        'POST /api/v1/queue/8/start',
      ]);
    });

    test('a refused start puts the assignment back', () async {
      // 409 is the server's filament-deficit answer. Left assigned, the job
      // would lose "any X1C" for good and no other printer would take it.
      mockPending(1, [item(4, targetModel: 'X1C')]);
      mockAssign(4);
      adapter.onPost(
        '/api/v1/queue/4/start',
        (server) => server.reply(409, {
          'detail': {'code': 'insufficient_filament', 'deficit': <dynamic>[]},
        }),
      );
      adapter.onPatch(
        '/api/v1/queue/4',
        (server) => server.reply(200, item(4, targetModel: 'X1C')),
        data: {'printer_id': null, 'target_model': 'X1C', 'ams_mapping': null},
      );
      final sent = captureRequests(dio);

      await expectLater(
        repo.startNextPending(1),
        throwsA(isA<AppApiException>()),
      );
      expect(sent.calls.last, 'PATCH /api/v1/queue/4');
      expect(sent.statuses.last, 200);
    });

    test('a refused listing reaches the watch as the server error', () async {
      // The relay maps AppApiException to its code; anything else is the
      // generic `phone-error`, which hides a missing permission.
      adapter.onGet(
        '/api/v1/queue/',
        (server) => server.reply(403, {'detail': 'queue:read'}),
        queryParameters: {'printer_id': 1, 'status': 'pending'},
      );

      await expectLater(
        repo.startNextPending(1),
        throwsA(isA<AppApiException>()),
      );
    });

    test('jobs only for other models → empty-queue, nothing written', () async {
      mockPending(1, const []);
      mockPending(-1, [item(6, targetModel: 'A1')]);
      final sent = captureRequests(dio);

      await expectLater(repo.startNextPending(1), emptyQueue);
      expect(sent.calls.where((c) => !c.startsWith('GET')), isEmpty);
    });
  });

  test('reorder: sends POST and completes without exception', () async {
    adapter.onPost(
      '/api/v1/queue/reorder',
      (server) => server.reply(200, null),
      data: {
        'items': [
          {'id': 78, 'position': 1},
          {'id': 79, 'position': 2},
        ],
      },
    );

    await repo.reorder([(id: 78, position: 1), (id: 79, position: 2)]);
    // No exception = success.
  });

  group('a removal refused by the server', () {
    // All three routes answer 400 by naming the status they found, and that
    // status is the whole explanation — issue #35 reached the reporter's screen
    // as "server error 400" because the plain mapper drops a 400's detail.
    for (final (name, path, call)
        in <(String, String, Future<void> Function(QueueRepository))>[
          ('cancel', '/api/v1/queue/78/cancel', (r) => r.cancel(78)),
          ('stop', '/api/v1/queue/78/stop', (r) => r.stop(78)),
        ]) {
      test('$name keeps the sentence naming the status', () async {
        adapter.onPost(
          path,
          (server) => server.reply(400, {
            'detail': "Cannot cancel item with status 'printing'",
          }),
        );

        await expectLater(
          call(repo),
          throwsA(
            isA<AppApiException>().having(
              (e) => e.detail,
              'detail',
              "Cannot cancel item with status 'printing'",
            ),
          ),
        );
      });
    }

    test('delete keeps it too', () async {
      adapter.onDelete(
        '/api/v1/queue/78',
        (server) => server.reply(400, {
          'detail': 'Cannot delete item that is currently printing',
        }),
      );

      await expectLater(
        repo.delete(78),
        throwsA(
          isA<AppApiException>().having(
            (e) => e.detail,
            'detail',
            'Cannot delete item that is currently printing',
          ),
        ),
      );
    });
  });

  test(
    'delete: sends DELETE /queue/78 and completes without exception',
    () async {
      adapter.onDelete('/api/v1/queue/78', (server) => server.reply(200, null));

      await repo.delete(78);
    },
  );

  test(
    'start: sends POST /queue/78/start and completes without exception',
    () async {
      adapter.onPost(
        '/api/v1/queue/78/start',
        (server) => server.reply(200, null),
      );

      await repo.start(78);
    },
  );

  test(
    'cancel: sends POST /queue/78/cancel and completes without exception',
    () async {
      adapter.onPost(
        '/api/v1/queue/78/cancel',
        (server) => server.reply(200, null),
      );

      await repo.cancel(78);
    },
  );

  test(
    'addFromArchive: sends POST /queue/ and completes without exception',
    () async {
      adapter.onPost(
        '/api/v1/queue/',
        (server) => server.reply(200, null),
        data: {'archive_id': 77, 'printer_id': 1, 'quantity': 1},
      );

      await repo.addFromArchive(77, printerId: 1);
    },
  );

  test(
    'addFromArchive with insertAtTop: adds insert_at_top=true (reprint)',
    () async {
      adapter.onPost(
        '/api/v1/queue/',
        (server) => server.reply(200, null),
        data: {
          'archive_id': 77,
          'printer_id': 1,
          'quantity': 1,
          'insert_at_top': true,
        },
      );

      await repo.addFromArchive(77, printerId: 1, insertAtTop: true);
    },
  );

  test('addFromArchive with options: full config goes with the POST', () async {
    // The heart of the race fix: the item is created already configured, so
    // the scheduler has no way to grab it mid-setup.
    adapter.onPost(
      '/api/v1/queue/',
      (server) => server.reply(200, null),
      data: {
        'archive_id': 77,
        'printer_id': 1,
        'quantity': 1,
        'ams_mapping': [2, -1],
        'manual_start': true,
        'require_previous_success': false,
        'auto_off_after': false,
        'bed_levelling': true,
        'flow_cali': false,
        'vibration_cali': true,
        'layer_inspect': false,
        'timelapse': false,
        'preheat_override': 'inherit',
      },
    );

    await repo.addFromArchive(
      77,
      printerId: 1,
      options: const QueueCreateOptions(
        amsMapping: [2, -1],
        manualStart: true,
        requirePreviousSuccess: false,
        autoOffAfter: false,
        bedLevelling: CalibrationOption.on,
        flowCali: CalibrationOption.off,
        vibrationCali: true,
        layerInspect: false,
        timelapse: false,
        preheatOverride: 'inherit',
      ),
    );
  });

  test(
    'addFromLibraryFile with schedule: scheduled_time and target model',
    () async {
      adapter.onPost(
        '/api/v1/queue/',
        (server) => server.reply(200, null),
        data: {
          'library_file_id': 12,
          'quantity': 1,
          'target_model': 'X2D',
          'target_location': 'Garage',
          'scheduled_time': '2026-07-28T20:00:00.000Z',
        },
      );

      await repo.addFromLibraryFile(
        12,
        options: const QueueCreateOptions(
          targetModel: 'X2D',
          targetLocation: 'Garage',
          scheduledTime: '2026-07-28T20:00:00.000Z',
        ),
      );
    },
  );

  group('ask for outcome (#1898)', () {
    test('a row that carries the flag shows the server keeps it', () async {
      adapter.onGet(
        '/api/v1/queue/',
        (server) => server.reply(200, [
          {
            ...readFixture('queue_item.json') as Map<String, dynamic>,
            'confirm_outcome': true,
          },
        ]),
      );

      final item = (await repo.fetch()).single;

      expect(repo.outcomeCapability.observedAnswer, isTrue);
      expect(item.confirmOutcome, isTrue);
    });

    // The fixture predates the feature, which is what an older server sends.
    test('a row without it is an older server', () async {
      adapter.onGet(
        '/api/v1/queue/',
        (server) => server.reply(200, [readFixture('queue_item.json')]),
      );

      final item = (await repo.fetch()).single;

      expect(repo.outcomeCapability.observedAnswer, isFalse);
      expect(item.confirmOutcome, isFalse);
    });

    test('an empty queue says nothing either way', () async {
      adapter.onGet('/api/v1/queue/', (server) => server.reply(200, []));

      await repo.fetch();

      expect(repo.outcomeCapability.observedAnswer, isNull);
    });

    test('the flag rides with a create and an update', () async {
      adapter
        ..onPost(
          '/api/v1/queue/',
          (server) => server.reply(200, null),
          data: {'archive_id': 77, 'quantity': 1, 'confirm_outcome': true},
        )
        ..onPatch(
          '/api/v1/queue/5',
          (server) => server.reply(200, null),
          data: {'confirm_outcome': false},
        );

      await repo.addFromArchive(
        77,
        options: const QueueCreateOptions(confirmOutcome: true),
      );
      await repo.updateItem(5, confirmOutcome: false);
    });
  });

  group('more models a job may run on (#2590)', () {
    test('a refused start puts the job back without a model whose printers '
        'are off', () async {
      final dio = testDio();
      final server = ScriptedAdapter((o) {
        final body = o.data;
        if (o.path.endsWith('/start')) {
          return jsonReply({'detail': 'short of filament'}, 409);
        }
        if (body is Map && body.containsKey('extra_target_models')) {
          return jsonReply({'detail': 'No active printers'}, 400);
        }
        return jsonReply({'id': 7});
      });
      dio.httpClientAdapter = server;
      final job = QueueItem.fromJson({
        'id': 7,
        'position': 1,
        'status': 'pending',
        'target_model': 'X1C',
        'extra_target_models': ['P1S'],
      });

      await expectLater(
        QueueRepository(dio).startOnPrinter(job, 1),
        throwsA(isA<AppApiException>()),
      );

      final last = server.requests.last.data as Map<String, dynamic>;
      expect(last['target_model'], 'X1C');
      expect(last['printer_id'], isNull);
      expect(last, isNot(contains('extra_target_models')));
    });

    const extras = QueueCreateOptions(
      targetModel: 'X1C',
      extraTargetModels: ['P1S'],
    );

    test('are sent on create only when there are some', () {
      expect(extras.toJson(triState: true)['extra_target_models'], ['P1S']);
      for (final none in [null, const <String>[]]) {
        expect(
          QueueCreateOptions(
            targetModel: 'X1C',
            extraTargetModels: none,
          ).toJson(triState: true),
          isNot(contains('extra_target_models')),
        );
      }
    });

    test('are not sent without a target model', () {
      expect(
        const QueueCreateOptions(
          extraTargetModels: ['P1S'],
        ).toJson(triState: true),
        isNot(contains('extra_target_models')),
      );
    });

    test('survive the order the copies are filed under', () {
      final options = extras.withOrder(
        plateId: null,
        batchId: 1,
        confirmOutcome: null,
      );
      expect(options.extraTargetModels, ['P1S']);
    });

    test('a row without the key is an older server', () async {
      adapter.onGet(
        '/api/v1/queue/',
        (server) => server.reply(200, [readFixture('queue_item.json')]),
      );

      final item = (await repo.fetch()).single;

      expect(item.extraTargetModels, isEmpty);
      expect(repo.extraModelsCapability.observedAnswer, isFalse);
    });
  });

  group('clears its own plate (#3576)', () {
    Map<String, dynamic> row({
      bool? clears,
      List<Map<String, dynamic>>? variants,
    }) => {
      ...readFixture('queue_item.json') as Map<String, dynamic>,
      'clears_plate': ?clears,
      'variants': ?variants,
    };

    test('a row that carries the flag shows the server keeps it', () async {
      adapter.onGet(
        '/api/v1/queue/',
        (server) => server.reply(200, [row(clears: true)]),
      );

      final item = (await repo.fetch()).single;

      expect(repo.clearsPlateCapability.observedAnswer, isTrue);
      expect(item.clearsPlate, isTrue);
    });

    test('a row without it is an older server', () async {
      adapter.onGet(
        '/api/v1/queue/',
        (server) => server.reply(200, [readFixture('queue_item.json')]),
      );

      final item = (await repo.fetch()).single;

      expect(repo.clearsPlateCapability.observedAnswer, isFalse);
      expect(item.clearsPlate, isFalse);
    });

    test('an empty queue says nothing either way', () async {
      adapter.onGet('/api/v1/queue/', (server) => server.reply(200, []));

      await repo.fetch();

      expect(repo.clearsPlateCapability.observedAnswer, isNull);
    });

    test('alternatives that differ read as partial, all or none do not', () {
      PrintVariant v(bool clears) => PrintVariant(
        libraryFileId: 1,
        filename: 'a.3mf',
        targetModel: 'X1C',
        position: 0,
        clearsPlate: clears,
      );
      QueueItem item(List<bool> flags) => QueueItem.fromJson({
        ...readFixture('queue_item.json') as Map<String, dynamic>,
        'variants': [
          for (final (i, f) in flags.indexed)
            {
              'library_file_id': i,
              'filename': 'a$i.3mf',
              'target_model': 'X1C',
              'position': i,
              'clears_plate': f,
            },
        ],
      });

      expect(item([true, false]).clearsPlatePartially, isTrue);
      expect(item([true, true]).clearsPlatePartially, isFalse);
      expect(item([false, false]).clearsPlatePartially, isFalse);
      expect(item(const []).clearsPlatePartially, isFalse);
      expect(v(true).clearsPlate, isTrue);
    });

    test('the flag rides with a create, an update and a bulk update', () async {
      adapter
        ..onPost(
          '/api/v1/queue/',
          (server) => server.reply(200, null),
          data: {'archive_id': 77, 'quantity': 1, 'clears_plate': true},
        )
        ..onPatch(
          '/api/v1/queue/5',
          (server) => server.reply(200, null),
          data: {'clears_plate': false},
        )
        ..onPatch(
          '/api/v1/queue/bulk',
          (server) =>
              server.reply(200, {'updated_count': 2, 'skipped_count': 0}),
          data: {
            'item_ids': [5, 6],
            'clears_plate': true,
          },
        );

      await repo.addFromArchive(
        77,
        options: const QueueCreateOptions(clearsPlate: true),
      );
      await repo.updateItem(5, clearsPlate: false);
      final result = await repo.bulkUpdate([
        5,
        6,
      ], const QueueBulkChanges(clearsPlate: true));

      expect(result.updated, 2);
    });

    test('an untouched flag is left out, so the server inherits it', () async {
      adapter.onPost(
        '/api/v1/queue/',
        (server) => server.reply(200, null),
        data: {'archive_id': 77, 'quantity': 1},
      );

      await repo.addFromArchive(77, options: const QueueCreateOptions());
    });

    test('a bulk change with only the flag is not empty, and none is', () {
      expect(const QueueBulkChanges(clearsPlate: false).isEmpty, isFalse);
      expect(const QueueBulkChanges().isEmpty, isTrue);
    });

    test(
      'a refused switch-on keeps the sentence that names the permission',
      () async {
        adapter.onPatch(
          '/api/v1/queue/5',
          (server) => server.reply(403, {
            'detail': 'Setting clears_plate requires printers:clear_plate',
          }),
          data: {'clears_plate': true},
        );

        await expectLater(
          repo.updateItem(5, clearsPlate: true),
          throwsA(
            isA<AuthException>().having(
              (e) => e.detail,
              'detail',
              contains('printers:clear_plate'),
            ),
          ),
        );
      },
    );
  });

  group('the to-do list (#3615)', () {
    const todo = '/api/v1/queue/todo';

    test('a 200 is read, and says the server has the route', () async {
      adapter.onGet(
        todo,
        (server) => server.reply(200, {
          'count': 1,
          'groups': [
            {
              'printer_id': 3,
              'printer_name': 'A1 mini',
              'entries': [
                {'kind': 'plate_clear', 'jobs': <Object>[]},
              ],
            },
          ],
        }),
      );

      final got = await repo.fetchTodo();

      expect(got.count, 1);
      expect(repo.todoCapability.observedAnswer, isTrue);
    });

    for (final status in [422, 404]) {
      test(
        'an older server\'s $status is nothing to do, and no route',
        () async {
          // `todo` is read as a job id there, which is no int.
          adapter.onGet(
            todo,
            (server) => server.reply(status, {'detail': 'x'}),
          );

          final got = await repo.fetchTodo();

          expect(got.count, 0);
          expect(repo.todoCapability.observedAnswer, isFalse);
        },
      );
    }

    test('a refusal is this session\'s, not the server\'s age', () async {
      adapter.onGet(todo, (server) => server.reply(403, {'detail': 'no'}));

      final got = await repo.fetchTodo();

      expect(got.count, 0);
      expect(
        repo.todoCapability.observedAnswer,
        isFalse,
        reason: 'refused reads as unavailable to this session',
      );
    });

    test('a 500 is an error, not an old server', () async {
      adapter.onGet(todo, (server) => server.reply(500, {'detail': 'boom'}));

      await expectLater(repo.fetchTodo(), throwsA(isA<ApiException>()));
      expect(repo.todoCapability.observedAnswer, isNull);
    });
  });

  group('calibrations on save', () {
    /// Repository asking the stubbed server for its version.
    QueueRepository repoFor(String version) {
      adapter.onGet(
        '/api/v1/updates/version',
        (server) =>
            server.reply(200, {'version': version, 'repo': 'maziggy/bambuddy'}),
      );
      return QueueRepository(dio, ServerVersionService(dio));
    }

    test('on/off always as boolean — even on server 1.2.5', () async {
      adapter.onPost(
        '/api/v1/queue/',
        (server) => server.reply(200, null),
        data: {
          'archive_id': 77,
          'quantity': 1,
          'bed_levelling': true,
          'flow_cali': false,
        },
      );

      await repoFor('1.2.5.1').addFromArchive(
        77,
        options: const QueueCreateOptions(
          bedLevelling: CalibrationOption.on,
          flowCali: CalibrationOption.off,
        ),
      );
    });

    test('auto goes as a string to a server that can handle it', () async {
      adapter.onPost(
        '/api/v1/queue/',
        (server) => server.reply(200, null),
        data: {'archive_id': 77, 'quantity': 1, 'bed_levelling': 'auto'},
      );

      await repoFor('1.2.5.1').addFromArchive(
        77,
        options: const QueueCreateOptions(bedLevelling: CalibrationOption.auto),
      );
    });

    test(
      'creating: auto on an old server goes the way the form showed it',
      () async {
        // `auto` only lands here as a choice remembered from a newer server. The
        // old one has nowhere to store it, and the form then shows a two-state
        // toggle in the ON position — so ON must go out. Omitting the key would
        // hand the decision to the server, whose default for `flow_cali` is
        // `false`, so the screen would say one thing while saving another.
        adapter.onPost(
          '/api/v1/queue/',
          (server) => server.reply(200, null),
          data: {
            'archive_id': 77,
            'quantity': 1,
            'bed_levelling': true,
            'flow_cali': true,
          },
        );

        await repoFor('0.2.4.9').addFromArchive(
          77,
          options: const QueueCreateOptions(
            bedLevelling: CalibrationOption.auto,
            flowCali: CalibrationOption.auto,
          ),
        );
      },
    );

    test('editing: auto on an old server still drops from the body', () async {
      // Opposite of creating: here there IS a stored value to protect.
      // Sending a boolean would overwrite the user's auto with on/off on a
      // field they may not have touched.
      adapter.onPatch(
        '/api/v1/queue/9',
        (server) => server.reply(200, null),
        data: {'flow_cali': false},
      );

      await repoFor('0.2.4.9').updateItem(
        9,
        bedLevelling: CalibrationOption.auto,
        flowCali: CalibrationOption.off,
      );
    });

    test('unknown version behaves like an older one', () async {
      adapter.onGet(
        '/api/v1/updates/version',
        (server) => server.reply(500, null),
      );
      adapter.onPatch(
        '/api/v1/queue/9',
        (server) => server.reply(200, null),
        data: {'bed_levelling': true},
      );

      await QueueRepository(dio, ServerVersionService(dio)).updateItem(
        9,
        bedLevelling: CalibrationOption.on,
        nozzleOffsetCali: CalibrationOption.auto,
      );
    });

    test('our server 0.2.5b2: booleans confirmed by a live query', () async {
      // Verified 2026-07-30 by curling our own server: `.[0].bed_levelling`
      // returns `true`. So 0.2.5b2 is BEFORE the tri-state change — the
      // version number gave the same answer, but by coincidence, not proof.
      final repo = repoFor('0.2.5b2');
      adapter.onGet(
        '/api/v1/queue/',
        (server) => server.reply(200, [
          {'id': 1, 'position': 1, 'status': 'pending', 'bed_levelling': true},
        ]),
      );
      await repo.fetch();

      expect(await repo.triStateCapability.supported, isFalse);
    });

    test('what the server actually sent beats the version number', () async {
      // Same version number, but if the server were sending strings —
      // observation should win. Gating by number is formally undecidable here:
      // 0.2.5b2 is a beta of the same cycle that shipped as 1.2.5, and sorts
      // below it in every ordering.
      final repo = repoFor('0.2.5b2');
      expect(
        await repo.triStateCapability.supported,
        isFalse,
        reason: 'before seeing anything — be cautious',
      );

      adapter.onGet(
        '/api/v1/queue/',
        (server) => server.reply(200, [
          {
            'id': 1,
            'position': 1,
            'status': 'pending',
            'bed_levelling': 'auto',
          },
        ]),
      );
      await repo.fetch();

      expect(
        await repo.triStateCapability.supported,
        isTrue,
        reason: 'strings in the response are proof, not a hint',
      );
    });

    test('booleans in the response keep us on the old shape', () async {
      // Opposite direction: the server calls itself 1.2.5, but if it were
      // sending booleans, observation should win too — we won't send it a string.
      final repo = repoFor('1.2.5.1');
      adapter.onGet(
        '/api/v1/queue/',
        (server) => server.reply(200, [
          {'id': 1, 'position': 1, 'status': 'pending', 'bed_levelling': true},
        ]),
      );
      await repo.fetch();

      expect(await repo.triStateCapability.supported, isFalse);
    });

    test('a response without calibration fields settles nothing', () async {
      final repo = repoFor('1.2.5.1');
      adapter.onGet(
        '/api/v1/queue/',
        (server) => server.reply(200, [
          {'id': 1, 'position': 1, 'status': 'pending'},
        ]),
      );
      await repo.fetch();

      expect(
        await repo.triStateCapability.supported,
        isTrue,
        reason: 'no observation → version decides',
      );
    });

    test('after observation, auto goes out to server 0.2.5b2', () async {
      final repo = repoFor('0.2.5b2');
      adapter
        ..onGet(
          '/api/v1/queue/',
          (server) => server.reply(200, [
            {
              'id': 1,
              'position': 1,
              'status': 'pending',
              'nozzle_offset_cali': 'auto',
            },
          ]),
        )
        ..onPatch(
          '/api/v1/queue/9',
          (server) => server.reply(200, null),
          data: {'bed_levelling': 'auto'},
        );

      await repo.fetch();
      await repo.updateItem(9, bedLevelling: CalibrationOption.auto);
    });

    test(
      'also works without a version service — reading calls have none',
      () async {
        adapter.onPatch(
          '/api/v1/queue/9',
          (server) => server.reply(200, null),
          data: {'flow_cali': false},
        );

        await QueueRepository(dio).updateItem(
          9,
          flowCali: CalibrationOption.off,
          bedLevelling: CalibrationOption.auto,
        );
      },
    );
  });

  test('empty options add nothing to the body', () async {
    // Null in [QueueCreateOptions] means "unset" — the key must NOT go out,
    // because there is nothing to clear on creation, and the server has its
    // own defaults.
    adapter.onPost(
      '/api/v1/queue/',
      (server) => server.reply(200, null),
      data: {'archive_id': 77, 'printer_id': 1, 'quantity': 1},
    );

    await repo.addFromArchive(
      77,
      printerId: 1,
      options: const QueueCreateOptions(),
    );
  });

  group('cost center', () {
    test('a create books the job to it', () async {
      adapter.onPost(
        '/api/v1/queue/',
        (server) => server.reply(200, null),
        data: {
          'archive_id': 77,
          'printer_id': 1,
          'quantity': 1,
          'cost_center_id': 4,
        },
      );

      await repo.addFromArchive(
        77,
        printerId: 1,
        options: const QueueCreateOptions(costCenterId: 4),
      );
    });

    test('an edit sends it, and says nothing when there is none', () async {
      adapter
        ..onPatch(
          '/api/v1/queue/5',
          (server) => server.reply(200, null),
          data: {'cost_center_id': 4},
        )
        ..onPatch(
          '/api/v1/queue/6',
          (server) => server.reply(200, null),
          data: {'timelapse': true},
        );

      await repo.updateItem(5, costCenterId: 4);
      await repo.updateItem(6, timelapse: true);
    });
  });

  group('addCrossModel (#671)', () {
    test('sends variants in order and WITHOUT printer_id', () async {
      // The server rejects printer_id together with variants outright — naming
      // a printer defeats the point of offering alternatives.
      adapter.onPost(
        '/api/v1/queue/',
        (s) => s.reply(200, {'id': 1}),
        data: {
          'variants': [
            {'library_file_id': 7},
            {'library_file_id': 8},
          ],
          'quantity': 1,
        },
      );

      await repo.addCrossModel([7, 8]);
    });
  });

  group('history', () {
    test('asks for each finished status and keeps every answer', () async {
      for (final (id, status) in const [
        (1, 'completed'),
        (2, 'failed'),
        (3, 'skipped'),
        (4, 'cancelled'),
      ]) {
        adapter.onGet(
          '/api/v1/queue/',
          (server) => server.reply(200, [
            {
              'id': id,
              'position': 1,
              'status': status,
              if (status == 'failed')
                'error_message': 'Nozzle rack pick no longer fits the printer',
              'created_by_username': 'ola',
            },
          ]),
          queryParameters: {'status': status},
        );
      }

      final items = await repo.fetchHistory();

      expect(items.map((i) => i.id).toSet(), {1, 2, 3, 4});
      final failed = items.singleWhere((i) => i.id == 2);
      expect(failed.errorMessage, startsWith('Nozzle rack pick'));
      expect(failed.createdByUsername, 'ola');
      expect(
        items.singleWhere((i) => i.id == 3).statusKind,
        QueueItemStatusKind.skipped,
      );
    });

    group('the paged route (#2960)', () {
      const history = '/api/v1/queue/history';
      const page = {'sort_by': 'name', 'reverse': true, 'limit': 50};

      void olderServer() {
        // `/queue/{item_id}` takes the path there, and "history" is no int.
        adapter.onGet(
          history,
          (server) => server.reply(422, {'detail': 'not an int'}),
          queryParameters: page,
        );
        for (final (id, status) in const [
          (1, 'completed'),
          (2, 'failed'),
          (3, 'skipped'),
          (4, 'cancelled'),
        ]) {
          adapter.onGet(
            '/api/v1/queue/',
            (server) => server.reply(200, [
              {'id': id, 'position': 1, 'status': status},
            ]),
            queryParameters: {'status': status},
          );
        }
      }

      Future<QueueHistoryPage> read() =>
          repo.fetchHistoryPage(sortBy: 'name', reverse: true, limit: 50);

      test('one request, in the server\'s order, with the total', () async {
        adapter.onGet(
          history,
          (server) => server.reply(200, {
            'items': [
              {'id': 2, 'position': 1, 'status': 'failed'},
              {'id': 1, 'position': 1, 'status': 'completed'},
            ],
            'total': 230,
            'locations': <String>[],
          }),
          queryParameters: page,
        );
        final sent = captureRequests(dio);

        final got = await read();

        expect(sent.calls, ['GET $history']);
        expect(got.items.map((i) => i.id), [2, 1]);
        expect(got.total, 230);
        expect(got.serverOrdered, isTrue);
      });

      test(
        'the history alone answers whether the flag is kept (#3576)',
        () async {
          // The active queue can be empty, and then it answers nothing.
          for (final (rows, kept) in [
            (
              [
                {
                  'id': 1,
                  'position': 1,
                  'status': 'completed',
                  'clears_plate': false,
                },
              ],
              true,
            ),
            (
              [
                {'id': 1, 'position': 1, 'status': 'completed'},
              ],
              false,
            ),
          ]) {
            dio = testDio();
            adapter = mockServer(dio);
            repo = QueueRepository(dio);
            adapter.onGet(
              history,
              (server) => server.reply(200, {'items': rows, 'total': 1}),
              queryParameters: page,
            );

            await read();

            expect(repo.clearsPlateCapability.observedAnswer, kept);
          }
        },
      );

      test(
        'an older server: the whole history, asked once per server',
        () async {
          olderServer();
          final sent = captureRequests(dio);

          final got = await read();
          expect(got.serverOrdered, isFalse);
          expect(got.items, hasLength(4));
          expect(got.total, 4);

          sent.requests.clear();
          await read();
          expect(sent.paths, isNot(contains(history)));
        },
      );

      test('a 500 says nothing about the route', () async {
        adapter.onGet(
          history,
          (server) => server.reply(500, {'detail': 'boom'}),
          queryParameters: page,
        );

        await expectLater(read(), throwsA(isA<AppApiException>()));
      });

      test('clearing goes through the route once it has answered', () async {
        adapter
          ..onGet(
            history,
            (server) => server.reply(200, {'items': [], 'total': 0}),
            queryParameters: page,
          )
          ..onPost(
            '$history/clear',
            (server) => server.reply(200, {'cleared': 5, 'kept': 1}),
          );
        await read();
        final sent = captureRequests(dio);

        expect(await repo.clearHistory(const []), (cleared: 5, kept: 1));
        expect(sent.calls, ['POST $history/clear']);
      });

      test('on an older server, one DELETE per row shown', () async {
        olderServer();
        final shown = (await read()).items;
        for (final item in shown) {
          adapter.onDelete(
            '/api/v1/queue/${item.id}',
            (server) => server.reply(200, {'message': 'Queue item deleted'}),
          );
        }
        final sent = captureRequests(dio);

        expect(await repo.clearHistory(shown), (cleared: 4, kept: 0));
        expect(sent.calls, everyElement(startsWith('DELETE')));
      });
    });

    test('a delete the server turned into a cancel says so', () async {
      adapter
        ..onDelete(
          '/api/v1/queue/5',
          (server) => server.reply(200, {
            'message': 'Item cancelled',
            'deleted': false,
          }),
        )
        ..onDelete(
          '/api/v1/queue/6',
          (server) => server.reply(200, {'message': 'Queue item deleted'}),
        );

      expect(await repo.delete(5), isFalse);
      expect(await repo.delete(6), isTrue);
    });
  });

  test('a refused create keeps the server\'s reason', () async {
    // A billing server's 400 names the missing cost center; without the
    // detail the user reads "error 400" and nothing else (#3256).
    adapter.onPost(
      '/api/v1/queue/',
      (server) => server.reply(400, {
        'detail': 'Cost center is required when billing is enabled',
      }),
      data: Matchers.any,
    );

    await expectLater(
      repo.addFromLibraryFile(1),
      throwsA(
        isA<AppApiException>().having(
          (e) => e.detail,
          'detail',
          'Cost center is required when billing is enabled',
        ),
      ),
    );
  });
}
