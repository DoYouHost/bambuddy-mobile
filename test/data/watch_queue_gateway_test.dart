import 'dart:convert';

import 'package:bambuddy_mobile/core/settings/server_profile.dart';
import 'package:bambuddy_mobile/core/watch/wear_queue_op.dart';
import 'package:bambuddy_mobile/data/watch_queue_gateway.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

/// A server answering from [routes] (`'GET /api/v1/queue/?status=pending'`),
/// recording every request. A route it was not given is a 404.
class _Server implements HttpClientAdapter {
  _Server(this.routes);

  final Map<String, Object?> routes;
  final requests = <(String, Object?)>[];

  @override
  void close({bool force = false}) {}

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<List<int>>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    final query = options.queryParameters['status'];
    final line =
        '${options.method} ${options.path}'
        '${query == null ? '' : '?status=$query'}';
    requests.add((line, options.data));
    final known = routes.containsKey(line);
    return ResponseBody.fromString(
      jsonEncode(known ? routes[line] : {'detail': 'Not Found'}),
      known ? 200 : 404,
      headers: {
        'content-type': ['application/json'],
      },
    );
  }

  List<String> get writes => [
    for (final (line, _) in requests)
      if (!line.startsWith('GET')) line,
  ];
}

(WatchQueueGateway, _Server) _gateway(
  Map<String, Object?> routes, {
  AuthMode authMode = AuthMode.jwt,
}) {
  final server = _Server(routes);
  final dio = Dio(BaseOptions(baseUrl: 'http://server.test'))
    ..httpClientAdapter = server;
  return (WatchQueueGateway(dio, authMode: () => authMode), server);
}

const _pending = 'GET /api/v1/queue/?status=pending';
const _printing = 'GET /api/v1/queue/?status=printing';

Map<String, dynamic> _row(
  int id, {
  int? printerId = 1,
  int? createdById = 5,
  String status = 'pending',
}) => {
  'id': id,
  'position': id,
  'status': status,
  'printer_id': printerId,
  'created_by_id': createdById,
  'archive_id': 10 + id,
  'archive_name': 'Gridfinity baseplate 6x4 with magnets v$id',
  'printer_name': 'X1 Carbon Workshop',
  'print_time_seconds': 12345,
  'plate_id': 1,
  'sliced_for_model': 'X1C',
  'ams_mapping': [0, 1, 2, 3],
  // What a full row carries and the watch never reads.
  'filament_type': 'PLA, PETG, PLA, PLA',
  'filament_color': '#FF0000,#00FF00,#0000FF,#FFFFFF',
  'archive_thumbnail': 'archives/${'x' * 120}/thumbnail.png',
  'library_file_thumbnail': null,
  'filament_overrides': List.generate(
    4,
    (i) => {'slot_id': i, 'type': 'PLA', 'color': '#FF0000'},
  ),
  'created_by_username': 'someone',
  'waiting_reason': 'w' * 300,
  'error_message': null,
};

Map<String, Object?> _me(List<String> permissions) => {
  'id': 5,
  'username': 'u',
  'is_admin': false,
  'permissions': permissions,
};

void main() {
  test('150 queued jobs still fit one relay message', () async {
    final (gateway, _) = _gateway({
      _pending: [for (var i = 1; i <= 150; i++) _row(i)],
      _printing: <Object>[],
    });

    final answer = await gateway.run(WearQueueOp.list, const {});

    expect((answer['items'] as List), hasLength(150));
    // The Data Layer's message limit is about 100 kB.
    expect(utf8.encode(jsonEncode(answer)).length, lessThan(90000));
  });

  test('a row in both answers is listed once, as printing', () async {
    final (gateway, _) = _gateway({
      _pending: [_row(1), _row(2)],
      _printing: [_row(1, status: 'printing')],
    });

    final answer = await gateway.run(WearQueueOp.list, const {});

    final items = (answer['items'] as List).cast<Map<String, dynamic>>();
    expect(items, hasLength(2));
    expect(items.firstWhere((i) => i['id'] == 1)['status'], 'printing');
  });

  // Without it the watch cannot tell which printers may run the job (#3843).
  test('the model a job was sliced for reaches the watch', () async {
    final (gateway, _) = _gateway({
      _pending: [_row(1)],
      _printing: const <Object>[],
    });

    final answer = await gateway.run(WearQueueOp.list, const {});

    expect((answer['items'] as List).single['sliced_for_model'], 'X1C');
  });

  test('a failed queue read is an error, not an empty queue', () async {
    final (gateway, _) = _gateway({_pending: <Object>[]});

    await expectLater(
      gateway.run(WearQueueOp.list, const {}),
      throwsA(anything),
    );
  });

  test('update-own may start its own job and an ownerless one on a printer, '
      'which the start then claims', () async {
    final (gateway, _) = _gateway({
      _pending: [
        _row(1),
        _row(2, createdById: 99),
        _row(3, createdById: null),
        _row(4, createdById: null, printerId: null),
      ],
      _printing: <Object>[],
      'GET /api/v1/auth/me': _me([
        'queue:update_own',
        'queue:start_unreviewed',
      ]),
    });

    final answer = await gateway.run(WearQueueOp.list, const {});

    expect(answer['startable'], [1, 3]);
    expect(answer['claims'], [3, 4]);
    // No update-all: no resume banners, so the skipped jobs are not read.
    expect(answer['blocked'], isEmpty);
    expect(answer['mayDuplicate'], isFalse);
  });

  test('an API key starts only with update-all and claims nothing', () async {
    final (gateway, _) = _gateway({
      _pending: [_row(1, createdById: null)],
      _printing: <Object>[],
      'GET /api/v1/auth/me': _me(['queue:update_own']),
    }, authMode: AuthMode.apiKey);

    final answer = await gateway.run(WearQueueOp.list, const {});

    expect(answer['startable'], isEmpty);
    expect(answer['claims'], isEmpty);
  });

  test('reorder numbers the rows from one in the order given', () async {
    final (gateway, server) = _gateway({
      'POST /api/v1/queue/reorder': {'message': 'ok'},
    });

    await gateway.run(WearQueueOp.reorder, {
      'ids': [3, 1, 2],
    });

    expect(server.requests.single.$2, {
      'items': [
        {'id': 3, 'position': 1},
        {'id': 1, 'position': 2},
        {'id': 2, 'position': 3},
      ],
    });
  });

  test(
    'start puts the job on the printer, saves the mapping, then starts',
    () async {
      final (gateway, server) = _gateway({
        'GET /api/v1/queue/4': _row(4, printerId: null),
        'PATCH /api/v1/queue/4': _row(4),
        'POST /api/v1/queue/4/start': _row(4),
      }, authMode: AuthMode.none);

      await gateway.run(WearQueueOp.start, {
        'itemId': 4,
        'printerId': 1,
        'mapping': [0, -1],
      });

      expect(server.writes, [
        'PATCH /api/v1/queue/4',
        'PATCH /api/v1/queue/4',
        'POST /api/v1/queue/4/start',
      ]);
      expect(server.requests.map((r) => r.$2).whereType<Map>().last, {
        'ams_mapping': [0, -1],
      });
    },
  );

  test(
    'start of an ownerless job by update-own changes nothing first',
    () async {
      final (gateway, server) = _gateway({
        'GET /api/v1/queue/4': _row(4, createdById: null),
        'GET /api/v1/auth/me': _me(['queue:update_own']),
        'POST /api/v1/queue/4/start': _row(4),
      });

      await gateway.run(WearQueueOp.start, {
        'itemId': 4,
        'printerId': 2,
        'mapping': [0],
      });

      expect(server.writes, ['POST /api/v1/queue/4/start']);
    },
  );

  // The watch matches slots itself, so it needs the rules (#3522).
  test('the mapping answer carries the user\'s filament rules', () async {
    Future<Map<String, dynamic>> mapping(Object? policies) async {
      final (gateway, _) = _gateway({
        'GET /api/v1/queue/4': _row(4),
        'GET /api/v1/auth/me': {
          ..._me(const []),
          'filament_policies': policies,
        },
      });
      return gateway.run(WearQueueOp.mapping, {'itemId': 4, 'printerId': 1});
    }

    expect((await mapping(null)).containsKey('filamentPolicies'), isFalse);
    expect(
      (await mapping([
        {
          'group': 'Students',
          'mode': 'block',
          'rules': [
            {'match': 'material', 'value': 'PETG'},
          ],
        },
      ]))['filamentPolicies'],
      [
        {
          'mode': 'block',
          'rules': [
            {'match': 'material', 'value': 'PETG'},
          ],
        },
      ],
    );
  });

  test(
    'clearing the history on a server with the route is one request',
    () async {
      final (gateway, server) = _gateway({
        'GET /api/v1/queue/history': {
          'items': [_row(1)],
          'total': 40,
        },
        'POST /api/v1/queue/history/clear': {'cleared': 39, 'kept': 1},
      });

      final answer = await gateway.run(WearQueueOp.clearHistory, const {});

      expect(answer, {'cleared': 39, 'kept': 1});
      expect(server.writes, ['POST /api/v1/queue/history/clear']);
    },
  );

  test('on an older server clearing removes every row, not one page', () async {
    final (gateway, server) = _gateway({
      for (final status in ['failed', 'skipped', 'cancelled'])
        'GET /api/v1/queue/?status=$status': <Object>[],
      'GET /api/v1/queue/?status=completed': [
        for (var i = 1; i <= 30; i++) _row(i, status: 'completed'),
      ],
      for (var i = 1; i <= 30; i++)
        'DELETE /api/v1/queue/$i': {'deleted': true},
    });

    final answer = await gateway.run(WearQueueOp.clearHistory, const {});

    expect(answer, {'cleared': 30, 'kept': 0});
    expect(server.writes, hasLength(30));
  });

  test('resuming a model without a name sends nothing', () async {
    final (gateway, server) = _gateway({});

    await expectLater(
      gateway.run(WearQueueOp.resumeModel, const {}),
      throwsFormatException,
    );
    expect(server.requests, isEmpty);
  });

  test(
    'the plate setting is unknown, not off, when it cannot be read',
    () async {
      final (gateway, _) = _gateway({});

      expect(await gateway.plateGate(), isNull);
    },
  );

  test('a failed read keeps what an earlier one said', () async {
    final (gateway, server) = _gateway({
      'GET /api/v1/settings': {'require_plate_clear': true},
    });
    await gateway.plateGate();

    server.routes.remove('GET /api/v1/settings');

    expect(await gateway.plateGate(), isTrue);
  });

  test('the plate setting is what the server holds', () async {
    final (gateway, _) = _gateway({
      'GET /api/v1/settings': {'require_plate_clear': true},
    });

    expect(await gateway.plateGate(), isTrue);
  });

  test('without settings:read the plate setting comes from the UI '
      'preferences', () async {
    final (gateway, _) = _gateway({
      'GET /api/v1/settings/ui-preferences': {'require_plate_clear': true},
    });

    expect(await gateway.plateGate(), isTrue);
  });

  test('an argument that is missing is refused before any request', () async {
    final (gateway, server) = _gateway({});

    await expectLater(
      gateway.run(WearQueueOp.cancel, const {}),
      throwsFormatException,
    );
    expect(server.requests, isEmpty);
  });
}
