import 'package:bambuddy_mobile/core/models/queue_todo.dart';
import 'package:flutter_test/flutter_test.dart';

/// `GET /queue/todo` (server #3615): read defensively, since a kind or a field
/// from a newer server must neither crash the screen nor hide the list.
void main() {
  Map<String, dynamic> entry(Map<String, dynamic> extra) => {
    'kind': 'load_filament',
    'jobs': [
      {'id': 1, 'name': 'Bin', 'can_start': false},
    ],
    ...extra,
  };

  QueueTodo parse(List<Map<String, dynamic>> entries, {int? count}) =>
      QueueTodo.fromJson({
        'count': count ?? entries.length,
        'groups': [
          {
            'printer_id': 3,
            'printer_name': 'A1 mini',
            'printer_model': 'A1 mini',
            'entries': entries,
          },
        ],
      });

  group('kinds', () {
    test('every kind the server sends is read by its wire name', () {
      for (final kind in QueueTodoKind.values.where(
        (k) => k != QueueTodoKind.unknown,
      )) {
        expect(QueueTodoKind.of(kind.wire), kind, reason: kind.wire);
      }
    });

    test('one this app does not know is kept as unknown, not dropped', () {
      final todo = parse([
        entry({'kind': 'filament_dry', 'detail': 'Dry it'}),
      ]);

      expect(todo.groups.single.entries.single.kind, QueueTodoKind.unknown);
      expect(todo.groups.single.entries.single.detail, 'Dry it');
    });

    test('a missing or odd kind is unknown as well', () {
      expect(QueueTodoKind.of(null), QueueTodoKind.unknown);
      expect(QueueTodoKind.of(7), QueueTodoKind.unknown);
      expect(QueueTodoKind.of(''), QueueTodoKind.unknown);
    });
  });

  group('a filament', () {
    test('reads the rack hotend it was sliced for', () {
      final f = TodoFilament.fromJson({
        'type': 'PETG',
        'hotend_diameter': '0.6',
        'hotend_volume_type': 'High Flow',
      });

      expect((f.hotendDiameter, f.hotendVolumeType), ('0.6', 'High Flow'));
    });

    test('has no hotend where the server sends none, null or no flow', () {
      for (final (json, diameter) in [
        (<String, dynamic>{'type': 'PLA'}, ''),
        ({'hotend_diameter': null, 'hotend_volume_type': null}, ''),
        ({'hotend_diameter': '0.4'}, '0.4'),
      ]) {
        final f = TodoFilament.fromJson(json);
        expect((f.hotendDiameter, f.hotendVolumeType), (diameter, ''));
      }
    });

    test('a hotend sent as a number is read, not thrown on', () {
      final f = TodoFilament.fromJson({'hotend_diameter': 0.6});

      expect(f.hotendDiameter, '0.6');
    });

    test('reads the swatch, the nozzle and the stock flag', () {
      final f = parse([
        entry({
          'filaments': [
            {
              'type': 'PETG',
              'color': '#FFFFFF',
              'color_name': 'White',
              'no_stock': true,
              'nozzle': 1,
            },
          ],
        }),
      ]).groups.single.entries.single.filaments.single;

      expect(f.label, 'PETG White');
      expect(f.color, '#FFFFFF');
      expect(f.noStock, isTrue);
      expect(f.nozzle, 1);
      expect(f.short, isFalse);
    });

    test('a name with no colour name is the type alone, never "PLA "', () {
      final f = TodoFilament.fromJson({'type': 'PLA', 'color_name': ''});

      expect(f.label, 'PLA');
      expect(f.color, '');
    });

    test('a short spool carries its tray and the grams, ints or doubles', () {
      final f = TodoFilament.fromJson({
        'type': 'PLA',
        'short': true,
        'required_grams': 30,
        'short_trays': [
          {'ams_id': 0, 'tray_id': 1, 'remaining_grams': 12},
          {'ams_id': 255, 'tray_id': 0, 'remaining_grams': null},
        ],
      });

      expect(f.requiredGrams, 30.0);
      expect(f.shortTrays.first.remainingGrams, 12.0);
      expect(f.shortTrays.last.remainingGrams, isNull);
      expect(f.shortTrays.last.amsId, 255);
    });

    test('nonsense is read as nothing, not thrown', () {
      final f = TodoFilament.fromJson({
        'type': null,
        'nozzle': 'left',
        'short_trays': 'none',
        'required_grams': 'many',
      });

      expect(f.type, '');
      expect(f.nozzle, isNull);
      expect(f.shortTrays, isEmpty);
      expect(f.requiredGrams, isNull);
    });
  });

  group('an entry', () {
    test('is "replace a spool" only when every filament is short', () {
      TodoEntry of(List<bool> shorts) => parse([
        entry({
          'filaments': [
            for (final s in shorts) {'type': 'PLA', 'short': s},
          ],
        }),
      ]).groups.single.entries.single;

      expect(of([true, true]).shortOnly, isTrue);
      expect(of([true, false]).shortOnly, isFalse);
      expect(of([false]).shortOnly, isFalse);
      expect(of(const []).shortOnly, isFalse, reason: 'nothing to replace');
    });

    test('a plate-changer entry names the count a refill resets to', () {
      final e = parse([
        entry({'kind': 'plate_changer_empty', 'plate_capacity': 10}),
      ]).groups.single.entries.single;

      expect(e.plateCapacity, 10);
    });

    test('a job is startable only as the server says', () {
      final jobs = parse([
        entry({
          'kind': 'start_staged',
          'jobs': [
            {'id': 1, 'name': 'A', 'can_start': true},
            {'id': 2, 'name': 'B'},
          ],
        }),
      ]).groups.single.entries.single.jobs;

      expect(jobs.map((j) => j.canStart), [true, false]);
    });
  });

  group('the list', () {
    test('counts the entries the server counted', () {
      expect(parse([entry({}), entry({})]).count, 2);
    });

    test('a group with no entries is not shown', () {
      final todo = QueueTodo.fromJson({
        'count': 1,
        'groups': [
          {'printer_id': 1, 'printer_name': 'X1', 'entries': <Object>[]},
          {
            'printer_id': 2,
            'printer_name': 'P1S',
            'entries': [entry({})],
          },
        ],
      });

      expect(todo.groups, hasLength(2));
      expect(todo.shown.map((g) => g.printerName), ['P1S']);
    });

    test('a model group has no printer id and names its model', () {
      final g = QueueTodo.fromJson({
        'count': 1,
        'groups': [
          {
            'printer_id': null,
            'printer_name': 'X1C',
            'target_model': 'X1C',
            'entries': [entry({})],
          },
        ],
      }).groups.single;

      expect(g.printerId, isNull);
      expect(g.targetModel, 'X1C');
    });

    test('empty, odd and missing bodies are an empty list', () {
      expect(QueueTodo.fromJson(const {}).shown, isEmpty);
      expect(QueueTodo.fromJson({'groups': 'x'}).groups, isEmpty);
      expect(QueueTodo.empty.count, 0);
    });

    test('one malformed entry drops that entry, not the list', () {
      final todo = QueueTodo.fromJson({
        'count': 2,
        'groups': [
          {
            'printer_id': 1,
            'printer_name': 'X1',
            'entries': ['broken', entry({})],
          },
        ],
      });

      expect(todo.groups.single.entries, hasLength(1));
    });
  });
}
