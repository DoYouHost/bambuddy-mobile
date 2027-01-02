import 'package:bambuddy_mobile/core/models/queue_item.dart';
import 'package:bambuddy_mobile/features/queue/queue_order.dart';
import 'package:clock/clock.dart';
import 'package:flutter_test/flutter_test.dart';

/// The Queue tab's sort, copied from the web's `QueuePage.tsx` and
/// `utils/queueOrder.ts`: what each key compares, where a job with no time
/// goes, and what shortest-job-first does to all of it.
void main() {
  QueueItem job(
    int id, {
    int? position,
    String status = 'pending',
    String? name,
    String? printer,
    int? seconds,
    String? scheduled,
    bool jumped = false,
    int? printerId,
    List<Map<String, dynamic>>? variants,
  }) => QueueItem.fromJson({
    'id': id,
    'position': position ?? id,
    'status': status,
    'archive_name': name ?? 'job $id',
    'printer_name': printer,
    'printer_id': printerId,
    'print_time_seconds': seconds,
    'scheduled_time': scheduled,
    'been_jumped': jumped,
    'variants': ?variants,
  });

  List<int> ids(List<QueueItem> items) => [for (final i in items) i.id];

  List<int> arranged(
    List<QueueItem> items,
    QueuePendingSort by, {
    bool ascending = true,
    bool sjf = false,
  }) => ids(
    arrangeQueue(items, (by: by, ascending: ascending), shortestFirst: sjf),
  );

  group('print time', () {
    final items = [
      job(1, seconds: 3000),
      job(2),
      job(3, seconds: 600),
      job(4, seconds: 0),
      job(5, seconds: 1800),
    ];

    test('shortest first, and a job with no time last', () {
      expect(arranged(items, QueuePendingSort.printTime), [3, 5, 1, 2, 4]);
    });

    test('descending brings the longest up, and still ends on the unknown', () {
      expect(arranged(items, QueuePendingSort.printTime, ascending: false), [
        1,
        5,
        3,
        2,
        4,
      ]);
    });

    test('a time of 0 is none, as on the web', () {
      expect(
        comparePrintTime(
          job(1, seconds: 0),
          job(2, seconds: 5),
          ascending: true,
        ),
        1,
      );
    });

    test('nothing to sort and one job are left alone', () {
      expect(arranged(const [], QueuePendingSort.printTime), isEmpty);
      expect(arranged([job(1)], QueuePendingSort.printTime), [1]);
    });

    test('equal times keep the server order', () {
      final tied = [
        job(1, seconds: 600),
        job(2, seconds: 600),
        job(3, seconds: 600),
      ];
      expect(arranged(tied, QueuePendingSort.printTime), [1, 2, 3]);
      expect(arranged(tied, QueuePendingSort.printTime, ascending: false), [
        1,
        2,
        3,
      ]);
    });
  });

  group('the other keys', () {
    test('name ignores case', () {
      final items = [
        job(1, name: 'beta'),
        job(2, name: 'Alpha'),
        job(3, name: 'gamma'),
      ];
      expect(arranged(items, QueuePendingSort.name), [2, 1, 3]);
      expect(arranged(items, QueuePendingSort.name, ascending: false), [
        3,
        1,
        2,
      ]);
    });

    test('printer sorts by the printer name', () {
      final items = [job(1, printer: 'X1C'), job(2), job(3, printer: 'A1')];
      expect(arranged(items, QueuePendingSort.printer), [2, 3, 1]);
    });

    test('schedule puts ASAP first and reads a far placeholder as ASAP', () {
      withClock(Clock.fixed(DateTime.utc(2026, 12, 1)), () {
        final items = [
          job(1, scheduled: '2026-12-20T10:00:00'),
          job(2, scheduled: '2026-12-10T10:00:00'),
          job(3),
          job(4, scheduled: '2099-01-01T00:00:00'),
        ];
        expect(arranged(items, QueuePendingSort.schedule), [3, 4, 2, 1]);
        expect(arranged(items, QueuePendingSort.schedule, ascending: false), [
          1,
          2,
          3,
          4,
        ]);
      });
    });

    test(
      'position descending reverses the order, equal positions stay put',
      () {
        final items = [
          job(1, position: 1),
          job(2, position: 1),
          job(3, position: 2),
        ];
        // As the web's stable sort: the tie keeps the server's order.
        expect(arranged(items, QueuePendingSort.position, ascending: false), [
          3,
          1,
          2,
        ]);
      },
    );
  });

  group('rows that are not waiting', () {
    test('a printing or paused row keeps its slot while the others move', () {
      final items = [
        job(1, status: 'printing', seconds: 9000),
        job(2, seconds: 3000),
        job(3, status: 'paused', seconds: 10),
        job(4, seconds: 600),
      ];
      expect(arranged(items, QueuePendingSort.printTime), [1, 4, 3, 2]);
    });
  });

  group('the server order', () {
    test('position ascending hands back the very list it was given', () {
      final items = [job(2), job(1)];
      expect(
        identical(
          arrangeQueue(items, queueManualOrder, shortestFirst: false),
          items,
        ),
        isTrue,
      );
    });

    test('only that order, off shortest-first, can be dragged', () {
      expect(
        queueOrderIsManual(queueManualOrder, shortestFirst: false),
        isTrue,
      );
      expect(
        queueOrderIsManual(queueManualOrder, shortestFirst: true),
        isFalse,
      );
      for (final order in [
        (by: QueuePendingSort.position, ascending: false),
        (by: QueuePendingSort.printTime, ascending: true),
        (by: QueuePendingSort.name, ascending: true),
      ]) {
        expect(queueOrderIsManual(order, shortestFirst: false), isFalse);
      }
    });
  });

  group('shortest job first', () {
    test(
      'lists the queue as the scheduler takes it, whatever sort is chosen',
      () {
        final items = [
          job(1, seconds: 3000),
          job(2),
          job(3, seconds: 600),
          job(4, seconds: 1800),
        ];
        for (final by in QueuePendingSort.values) {
          for (final ascending in [true, false]) {
            expect(arranged(items, by, ascending: ascending, sjf: true), [
              3,
              4,
              1,
              2,
            ]);
          }
        }
      },
    );

    test('a job something jumped ahead of goes first, however long it is', () {
      final items = [job(1, seconds: 600), job(2, seconds: 9000, jumped: true)];
      expect(arranged(items, QueuePendingSort.position, sjf: true), [2, 1]);
    });

    test('equal times fall back to position, then id', () {
      final items = [
        job(5, position: 2, seconds: 600),
        job(3, position: 1, seconds: 600),
        job(4, position: 1, seconds: 600),
      ];
      expect(arranged(items, QueuePendingSort.position, sjf: true), [3, 4, 5]);
    });

    test(
      'a job with versions is ordered by its shortest, but shown at its longest',
      () {
        Map<String, dynamic> v(String m, int s, {bool available = true}) => {
          'library_file_id': 1,
          'filename': '$m.3mf',
          'target_model': m,
          'position': 0,
          'print_time_seconds': s,
          'file_available': available,
        };
        final versions = job(
          1,
          seconds: 2700,
          variants: [
            v('P1S', 1500),
            v('X1C', 2700),
            v('A1', 60, available: false),
          ],
        );
        expect(schedulingPrintTime(versions), 1500);
        expect(
          arranged(
            [job(2, seconds: 2000), versions],
            QueuePendingSort.position,
            sjf: true,
          ),
          [1, 2],
        );
      },
    );

    test('versions with no time of their own (a server before #3823) are '
        'ordered by the row\'s time', () {
      Map<String, dynamic> v(String m) => {
        'library_file_id': 1,
        'filename': '$m.3mf',
        'target_model': m,
        'position': 0,
        'file_available': true,
      };
      final older = job(1, seconds: 600, variants: [v('P1S'), v('X1C')]);

      expect(schedulingPrintTime(older), 600);
      expect(
        arranged(
          [job(2, seconds: 3000), older],
          QueuePendingSort.position,
          sjf: true,
        ),
        [1, 2],
      );
    });

    test('versions none of which can print and a row with no time are '
        'unknown', () {
      Map<String, dynamic> v(String m) => {
        'library_file_id': 1,
        'filename': '$m.3mf',
        'target_model': m,
        'position': 0,
        'print_time_seconds': 600,
        'file_available': false,
      };
      final none = job(1, variants: [v('P1S')]);

      expect(schedulingPrintTime(none), isNull);
    });

    test('once a printer has taken a version, its own time counts', () {
      final taken = job(
        1,
        seconds: 2700,
        printerId: 3,
        variants: const [
          {
            'library_file_id': 1,
            'filename': 'a',
            'target_model': 'P1S',
            'position': 0,
            'print_time_seconds': 60,
          },
        ],
      );
      expect(schedulingPrintTime(taken), 2700);
    });
  });

  group('what "Start next" and the count follow', () {
    final items = [
      job(1, status: 'printing', seconds: 100),
      job(2, seconds: 3000),
      job(3, seconds: 600),
    ];

    test(
      'the server order without shortest-first, the scheduler\'s with it',
      () {
        expect(ids(queuedInSchedulerOrder(items, shortestFirst: false)), [
          2,
          3,
        ]);
        expect(ids(queuedInSchedulerOrder(items, shortestFirst: true)), [3, 2]);
      },
    );

    test('never the order picked for reading', () {
      // The chosen sort is an argument of arrangeQueue only, not of this.
      expect(ids(queuedInSchedulerOrder(items, shortestFirst: false)).first, 2);
    });
  });
}
