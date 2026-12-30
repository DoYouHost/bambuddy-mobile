import 'dart:async';

import 'package:bambuddy_mobile/core/models/printer.dart';
import 'package:bambuddy_mobile/core/models/printer_status.dart';
import 'package:bambuddy_mobile/core/watch/wear_queue_op.dart';
import 'package:bambuddy_mobile/data/printers_repository.dart';
import 'package:bambuddy_mobile/providers.dart';
import 'package:bambuddy_mobile/wear/screens/wear_queue_history_screen.dart';
import 'package:bambuddy_mobile/wear/screens/wear_queue_job_screen.dart';
import 'package:bambuddy_mobile/wear/screens/wear_queue_screen.dart';
import 'package:bambuddy_mobile/wear/wear_providers.dart';
import 'package:bambuddy_mobile/wear/wear_queue.dart';
import 'package:bambuddy_mobile/wear/wear_transport.dart';
import 'package:bambuddy_mobile/wear/widgets/wear_row.dart';
import 'package:bambuddy_mobile/wear/widgets/wear_toast.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers.dart';

Map<String, dynamic> _job(
  int id, {
  String status = 'pending',
  int? printerId = 7,
  String? name,
}) => {
  'id': id,
  'position': id,
  'status': status,
  'printer_id': ?printerId,
  if (printerId != null) 'printer_name': 'X1C',
  'archive_id': 100 + id,
  'archive_name': name ?? 'job$id',
  'print_time_seconds': 3600,
};

Map<String, dynamic> _list(
  List<Map<String, dynamic>> items, {
  List<int>? startable,
  List<int> claims = const [],
  bool mayDuplicate = true,
  bool plateGate = false,
  List<Map<String, dynamic>> blocked = const [],
}) => {
  'items': items,
  'startable': startable ?? [for (final i in items) i['id']],
  'claims': claims,
  'mayDuplicate': mayDuplicate,
  'plateGate': plateGate,
  'blocked': blocked,
};

/// One filament, loaded in the first AMS slot in the colour it was sliced in.
Map<String, dynamic> _mapping({String loaded = 'FF0000FF'}) => {
  'item': _job(2),
  'requirements': {
    'filaments': [
      {'slot_id': 1, 'type': 'PLA', 'color': '#FF0000', 'used_grams': 12.0},
    ],
  },
  'status': {
    'id': 7,
    'connected': true,
    'ams': [
      {
        'id': 0,
        'tray': [
          {'id': 0, 'tray_type': 'PLA', 'tray_color': loaded},
          {'id': 1, 'tray_type': 'PETG', 'tray_color': '000000FF'},
        ],
      },
    ],
  },
};

WearFleet _fleet({bool awaitingPlate = false}) => WearFleet(
  printers: [
    PrinterWithStatus(
      printer: const Printer(id: 7, name: 'X1C'),
      status: PrinterStatus(
        id: 7,
        connected: true,
        state: 'IDLE',
        awaitingPlateClear: awaitingPlate,
      ),
    ),
  ],
  queuePending: 2,
);

FakeWearTransport _transport(Map<String, dynamic> list, {WearFleet? fleet}) =>
    FakeWearTransport(fleet: fleet ?? _fleet())
      ..queue[WearQueueOp.list] = list
      ..queue[WearQueueOp.mapping] = _mapping();

_LateTransport _history({List<int> removable = const []}) =>
    _LateTransport(_list(const []))
      ..queue[WearQueueOp.history] = {
        'items': [
          {'id': 5, 'position': 1, 'status': 'failed'},
        ],
        'total': 100,
        'removable': removable,
        'mayClear': false,
      };

/// A phone whose reorder ([holdOp]) can be left unanswered, whose history can start to
/// fail, and whose fleet changes once a plate is cleared.
class _LateTransport extends FakeWearTransport {
  _LateTransport(Map<String, dynamic> list, {WearFleet? fleet})
    : super(fleet: fleet ?? _fleet()) {
    queue[WearQueueOp.list] = list;
    queue[WearQueueOp.mapping] = _mapping();
  }

  Completer<void>? hold;
  WearQueueOp holdOp = WearQueueOp.reorder;
  Exception? readError;
  Exception? mappingError;
  bool fleetFailsAfterPlate = false;
  final historyLimits = <Object?>[];
  WearFleet? fleetAfterPlate;

  @override
  Future<WearFleet> getFleet() async {
    final cleared = commands.contains('clearPlate:7');
    if (cleared && fleetFailsAfterPlate) throw WearRelayTimeout();
    return cleared
        ? fleetAfterPlate ?? await super.getFleet()
        : super.getFleet();
  }

  @override
  Future<Map<String, dynamic>> queueCall(
    WearQueueOp op, [
    Map<String, dynamic> args = const {},
  ]) async {
    if (op == WearQueueOp.history) historyLimits.add(args['limit']);
    final error = switch (op) {
      WearQueueOp.history => readError,
      WearQueueOp.mapping => mappingError,
      _ => null,
    };
    if (error != null) throw error;
    final answer = await super.queueCall(op, args);
    if (op == holdOp) await hold?.future;
    return answer;
  }
}

Future<void> _pump(
  WidgetTester tester,
  FakeWearTransport transport, {
  Widget screen = const WearQueueScreen(),
}) => pumpWear(
  tester,
  screen,
  overrides: [
    noServerProfileOverride,
    wearTransportProvider.overrideWith(
      (ref) => HybridWearTransport(relay: transport),
    ),
  ],
);

/// Takes the screen down so the poll's timer goes with it.
Future<void> _leave(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(seconds: 10));
}

Finder _row(String title) => find.widgetWithText(WearRow, title);

/// As lists: a record compares its map by identity.
List<List<Object?>> _sent(FakeWearTransport t) => [
  for (final (op, args) in t.queueCommands) [op, args],
];

/// Scrolls the screen on top to [finder] and taps it.
Future<void> _tapOn(WidgetTester tester, Finder finder) async {
  if (finder.evaluate().isEmpty) {
    await tester.scrollUntilVisible(
      finder,
      40,
      scrollable: find.byType(Scrollable).last,
    );
  }
  await revealOnWatch(tester, finder);
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

/// [_tapOn] for a button that turns into a spinner, which never settles.
Future<void> _tapOnRunning(WidgetTester tester, Finder finder) async {
  if (finder.evaluate().isEmpty) {
    await tester.scrollUntilVisible(
      finder,
      40,
      scrollable: find.byType(Scrollable).last,
    );
  }
  await revealOnWatch(tester, finder);
  await tester.tap(finder);
  await settle(tester);
}

Future<void> _openJob(WidgetTester tester, String name) =>
    _tapOn(tester, _row(name));

Future<void> _answer(WidgetTester tester) =>
    _tapOn(tester, find.byTooltip(pl.wearConfirm));

void main() {
  group('the list', () {
    testWidgets('shows the printing job first and numbers the waiting ones', (
      tester,
    ) async {
      await _pump(
        tester,
        _transport(_list([_job(2), _job(1, status: 'printing', name: 'live')])),
      );

      expect(find.text('${pl.navQueue} · 1'), findsOneWidget);
      expect(
        tester.getTopLeft(_row('live')).dy,
        lessThan(tester.getTopLeft(_row('job2')).dy),
      );
      await _leave(tester);
    });

    testWidgets('a failed read offers a retry', (tester) async {
      await _pump(
        tester,
        FakeWearTransport(fleet: _fleet(), error: WearRelayTimeout()),
      );

      expect(find.text(pl.wearPhoneNoResponse), findsOneWidget);
      expect(find.text(pl.retry), findsOneWidget);
      await _leave(tester);
    });

    testWidgets('resuming after a failure asks first', (tester) async {
      final transport = _transport(
        _list(
          [_job(2)],
          blocked: [
            {'printerId': 7, 'name': 'X1C', 'skipped': 2},
          ],
        ),
      );
      await _pump(tester, transport);

      await _tapOn(tester, find.text(pl.queueResumeButton));
      expect(_sent(transport), isEmpty);
      await _answer(tester);

      expect(_sent(transport), [
        [
          WearQueueOp.resumePrinter,
          {'printerId': 7},
        ],
      ]);
      await _leave(tester);
    });
  });

  group('dragging', () {
    final three = [_job(1), _job(2), _job(3)];

    Future<TestGesture> lift(WidgetTester tester, String name) async {
      await revealOnWatch(tester, _row(name));
      final gesture = await tester.startGesture(tester.getCenter(_row(name)));
      await tester.pump(kLongPressTimeout + const Duration(milliseconds: 100));
      return gesture;
    }

    testWidgets('a long press and a drag onto another row sends the new order '
        'once, the printing job still first', (tester) async {
      final transport = _transport(
        _list([_job(9, status: 'printing', name: 'live'), ...three]),
      );
      await _pump(tester, transport);

      final gesture = await lift(tester, 'job1');
      await gesture.moveTo(tester.getCenter(_row('job2')));
      await tester.pump();
      expect(_sent(transport), isEmpty);
      await gesture.up();
      await tester.pumpAndSettle();

      expect(_sent(transport), [
        [
          WearQueueOp.reorder,
          {
            'ids': [9, 2, 1, 3],
          },
        ],
      ]);
      await _leave(tester);
    });

    testWidgets('held at the lower edge, the list scrolls and the job can '
        'reach the end of a long queue', (tester) async {
      final transport = _transport(
        _list([for (var i = 1; i <= 12; i++) _job(i)]),
      );
      await _pump(tester, transport);

      final gesture = await lift(tester, 'job1');
      final face = tester.view.physicalSize / tester.view.devicePixelRatio;
      await gesture.moveTo(Offset(face.width / 2, face.height - 2));
      for (var i = 0; i < 200; i++) {
        await tester.pump(const Duration(milliseconds: 50));
      }
      await gesture.up();
      await tester.pumpAndSettle();

      final ids = transport.queueCommands.single.$2['ids'] as List<int>;
      expect(ids.indexOf(1), greaterThanOrEqualTo(9));
      expect([...ids]..sort(), [for (var i = 1; i <= 12; i++) i]);
      await _leave(tester);
    });

    testWidgets('dropped where it was, nothing is sent', (tester) async {
      final transport = _transport(_list(three));
      await _pump(tester, transport);

      final gesture = await lift(tester, 'job2');
      await gesture.up();
      await tester.pumpAndSettle();

      expect(_sent(transport), isEmpty);
      await _leave(tester);
    });

    testWidgets('a short tap opens the job instead of lifting it', (
      tester,
    ) async {
      final transport = _transport(_list(three));
      await _pump(tester, transport);

      await _openJob(tester, 'job2');

      expect(find.text(pl.queueStart), findsOneWidget);
      expect(_sent(transport), isEmpty);
      await _leave(tester);
    });

    testWidgets('the poll waits while a job is lifted', (tester) async {
      final transport = _transport(_list(three));
      await _pump(tester, transport);
      final gesture = await lift(tester, 'job1');
      final reads = transport.calls.where((c) => c == 'queue:list').length;

      await tester.pump(wearQueuePollInterval * 2);

      expect(transport.calls.where((c) => c == 'queue:list').length, reads);
      await gesture.up();
      await tester.pumpAndSettle();
      await _leave(tester);
    });

    testWidgets('a refused order is rolled back and says why', (tester) async {
      final transport = _transport(_list(three))
        ..queueError = WearRelayTimeout();
      await _pump(tester, transport);

      final gesture = await lift(tester, 'job1');
      await gesture.moveTo(tester.getCenter(_row('job2')));
      await tester.pump();
      await gesture.up();
      await tester.pumpAndSettle();

      expect(find.text(pl.wearPhoneNoResponse), findsOneWidget);
      await revealOnWatch(tester, _row('job1'));
      expect(
        tester.getTopLeft(_row('job1')).dy,
        lessThan(tester.getTopLeft(_row('job2')).dy),
      );
      await _leave(tester);
    });

    testWidgets('a screen reader can move a job without dragging', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      final transport = _transport(_list(three));
      await _pump(tester, transport);

      final actions = tester
          .widgetList<Semantics>(find.byType(Semantics))
          .map((s) => s.properties.customSemanticsActions)
          .nonNulls
          .first;
      // The first waiting job can only go down.
      expect(actions, hasLength(1));
      actions.values.single();
      await tester.pumpAndSettle();

      expect(transport.queueCommands.single.$2['ids'], [2, 1, 3]);
      handle.dispose();
      await _leave(tester);
    });
  });

  group('a job', () {
    testWidgets('cancelling a waiting job asks nothing, as on the phone', (
      tester,
    ) async {
      final transport = _transport(_list([_job(2)]));
      await _pump(tester, transport);
      await _openJob(tester, 'job2');

      await _tapOn(tester, find.text(pl.queueCancel));

      expect(_sent(transport), [
        [
          WearQueueOp.cancel,
          {'itemId': 2},
        ],
      ]);
      await _leave(tester);
    });

    testWidgets('taking a printing row out asks first', (tester) async {
      final transport = _transport(_list([_job(2, status: 'printing')]));
      await _pump(tester, transport);
      await _openJob(tester, 'job2');
      expect(find.text(pl.queueStart), findsNothing);

      // The fleet says idle, so the printer is not showing the print.
      await _tapOn(tester, find.text(pl.queueRemove));
      expect(_sent(transport), isEmpty);
      await _answer(tester);

      expect(_sent(transport), [
        [
          WearQueueOp.stop,
          {'itemId': 2},
        ],
      ]);
      await _leave(tester);
    });

    testWidgets('duplicates only where it may', (tester) async {
      final transport = _transport(_list([_job(2)], mayDuplicate: false));
      await _pump(tester, transport);
      await _openJob(tester, 'job2');

      expect(find.text(pl.queueDuplicate), findsNothing);
      await _leave(tester);
    });

    testWidgets('offers no start without the right to', (tester) async {
      final transport = _transport(_list([_job(2)], startable: const []));
      await _pump(tester, transport);
      await _openJob(tester, 'job2');

      expect(find.text(pl.queueStart), findsNothing);
      await _leave(tester);
    });

    testWidgets('start goes through the mapping, and backing out of it sends '
        'nothing', (tester) async {
      final transport = _transport(_list([_job(2)]));
      await _pump(tester, transport);
      await _openJob(tester, 'job2');

      await _tapOn(tester, find.text(pl.queueStart));
      expect(find.text(pl.mappingStatusReady), findsOneWidget);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(_sent(transport), isEmpty);

      await _tapOn(tester, find.text(pl.queueStart));
      await _tapOn(tester, find.widgetWithText(FilledButton, pl.queueStart));

      expect(_sent(transport), [
        [
          WearQueueOp.start,
          {
            'itemId': 2,
            'printerId': 7,
            'mapping': [0],
          },
        ],
      ]);
      await _leave(tester);
    });

    testWidgets('a filament the user may not print with is left unmapped', (
      tester,
    ) async {
      final transport = _transport(_list([_job(2)]))
        ..queue[WearQueueOp.mapping] = {
          ..._mapping(),
          'filamentPolicies': [
            {
              'mode': 'block',
              'rules': [
                {'match': 'material', 'value': 'PLA'},
              ],
            },
          ],
        };
      await _pump(tester, transport);
      await _openJob(tester, 'job2');

      await _tapOn(tester, find.text(pl.queueStart));
      expect(find.text(pl.mappingStatusReady), findsNothing);
      expect(find.text(pl.mappingStatusBlocked), findsOneWidget);
      expect(find.text(pl.filamentBlockedFile('PLA')), findsOneWidget);
      // The slot says why, and the picker will not take it.
      final reason = find.text(pl.filamentBlockedSlot('PLA'));
      await _tapOn(tester, find.textContaining(pl.mappingNeedsShort));
      await _tapOn(tester, reason);
      expect(find.text(pl.mappingAuto), findsOneWidget);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      await _tapOn(tester, find.widgetWithText(FilledButton, pl.queueStart));

      expect(_sent(transport).single[1], {
        'itemId': 2,
        'printerId': 7,
        'mapping': [-1],
      });
      await _leave(tester);
    });

    testWidgets('a job with no printer asks for one first', (tester) async {
      final transport = _transport(_list([_job(2, printerId: null)]));
      await _pump(tester, transport);
      await _openJob(tester, 'job2');
      // Nothing to map before a printer is chosen.
      expect(find.text(pl.queueFilamentMapping), findsNothing);

      await _tapOn(tester, find.text(pl.queueStart));
      expect(find.text(pl.pickPrinterTitle), findsOneWidget);
      await _tapOn(tester, _row('X1C'));
      await _tapOn(tester, find.widgetWithText(FilledButton, pl.queueStart));

      expect(transport.queueCommands.single.$2['printerId'], 7);
      await _leave(tester);
    });

    testWidgets('a printer of another model is listed off', (tester) async {
      final transport = _transport(
        _list([
          {..._job(2, printerId: null), 'sliced_for_model': 'X1C'},
        ]),
        fleet: const WearFleet(
          printers: [
            PrinterWithStatus(
              printer: Printer(id: 7, name: 'Desk', model: 'A1 mini'),
            ),
            PrinterWithStatus(
              printer: Printer(id: 8, name: 'Workshop', model: 'P1S'),
            ),
          ],
          queuePending: 1,
        ),
      );
      await _pump(tester, transport);
      await _openJob(tester, 'job2');
      await _tapOn(tester, find.text(pl.queueStart));

      expect(find.text(pl.wearPrinterOtherModel), findsOneWidget);
      expect(tester.widget<WearRow>(_row('Desk')).onTap, isNull);
      expect(tester.widget<WearRow>(_row('Workshop')).onTap, isNotNull);
      await _leave(tester);
    });

    testWidgets('a job the start claims is released with no questions', (
      tester,
    ) async {
      final transport = _transport(_list([_job(2)], claims: const [2]));
      await _pump(tester, transport);
      await _openJob(tester, 'job2');

      await _tapOn(tester, find.text(pl.queueStart));

      expect(_sent(transport), [
        [
          WearQueueOp.start,
          {'itemId': 2, 'printerId': 7},
        ],
      ]);
      await _leave(tester);
    });

    testWidgets('a claimed start still asks about the plate', (tester) async {
      final transport = _transport(
        _list([_job(2)], claims: const [2], plateGate: true),
        fleet: _fleet(awaitingPlate: true),
      );
      await _pump(tester, transport);
      await _openJob(tester, 'job2');

      await _tapOn(tester, find.text(pl.queueStart));
      expect(find.text(pl.plateClearTitle), findsOneWidget);
      expect(_sent(transport), isEmpty);
      await _answer(tester);

      expect(transport.commands, ['clearPlate:7']);
      expect(_sent(transport), [
        [
          WearQueueOp.start,
          {'itemId': 2, 'printerId': 7},
        ],
      ]);
      await _leave(tester);
    });

    testWidgets(
      'a plate to clear is asked about, and refusing starts nothing',
      (tester) async {
        final transport = _transport(
          _list([_job(2)], plateGate: true),
          fleet: _fleet(awaitingPlate: true),
        );
        await _pump(tester, transport);
        await _openJob(tester, 'job2');
        await _tapOn(tester, find.text(pl.queueStart));
        await _tapOn(tester, find.widgetWithText(FilledButton, pl.queueStart));
        expect(find.text(pl.plateClearTitle), findsOneWidget);

        await _tapOn(tester, find.byTooltip(pl.cancel));
        expect(transport.commands, isEmpty);

        await _tapOn(tester, find.text(pl.queueStart));
        await _tapOn(tester, find.widgetWithText(FilledButton, pl.queueStart));
        await _answer(tester);

        expect(transport.commands, ['clearPlate:7']);
        expect(transport.queueCommands.single.$1, WearQueueOp.start);
        await _leave(tester);
      },
    );

    testWidgets('a cached frame\'s plate setting does not overrule the '
        'queue\'s', (tester) async {
      final cached = _fleet(awaitingPlate: true);
      final transport = _transport(
        _list([_job(2)], plateGate: true),
        fleet: WearFleet(
          printers: cached.printers,
          plateGate: false,
          stale: true,
        ),
      );
      await _pump(tester, transport);
      await _openJob(tester, 'job2');
      await _tapOn(tester, find.text(pl.queueStart));
      await _tapOn(tester, find.widgetWithText(FilledButton, pl.queueStart));

      expect(find.text(pl.plateClearTitle), findsOneWidget);
      await _tapOn(tester, find.byTooltip(pl.cancel));
      await _leave(tester);
    });

    testWidgets('another slot picked by hand is what gets saved', (
      tester,
    ) async {
      final transport = _transport(_list([_job(2)]));
      await _pump(tester, transport);
      await _openJob(tester, 'job2');
      await _tapOn(tester, find.text(pl.queueFilamentMapping));

      await _tapOn(tester, find.textContaining(pl.mappingNeedsShort));
      expect(find.text(pl.mappingAuto), findsOneWidget);
      await _tapOn(tester, find.textContaining('A2 ·'));
      expect(find.text(pl.mappingManual), findsOneWidget);
      await _tapOn(tester, find.widgetWithText(FilledButton, pl.fmSave));

      expect(_sent(transport), [
        [
          WearQueueOp.saveMapping,
          {
            'itemId': 2,
            'mapping': [1],
          },
        ],
      ]);
      await _leave(tester);
    });
  });

  testWidgets('offers no mapping where it could not be saved: a printing job '
      'and one a start would claim', (tester) async {
    final transport = _transport(
      _list([_job(1, status: 'printing'), _job(2)], claims: const [2]),
    );
    await _pump(tester, transport);

    for (final name in ['job1', 'job2']) {
      await _openJob(tester, name);
      expect(find.text(pl.queueFilamentMapping), findsNothing, reason: name);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
    }
    await _leave(tester);
  });

  group('history', () {
    Map<String, dynamic> history({
      int total = 1,
      List<int> removable = const [5],
      bool mayClear = true,
    }) => {
      'items': [
        {
          'id': 5,
          'position': 1,
          'status': 'failed',
          'archive_name': 'vase',
          'printer_name': 'X1C',
        },
      ],
      'total': total,
      'removable': removable,
      'mayClear': mayClear,
    };

    testWidgets('removes a row after asking', (tester) async {
      final transport = FakeWearTransport()
        ..queue[WearQueueOp.history] = history();
      await _pump(tester, transport, screen: const WearQueueHistoryScreen());

      await _tapOn(tester, _row('vase'));
      expect(_sent(transport), isEmpty);
      await _answer(tester);

      expect(_sent(transport), [
        [
          WearQueueOp.delete,
          {'itemId': 5},
        ],
      ]);
      await _leave(tester);
    });

    testWidgets('offers neither removal without the right to', (tester) async {
      final transport = FakeWearTransport()
        ..queue[WearQueueOp.history] = history(
          removable: const [],
          mayClear: false,
        );
      await _pump(tester, transport, screen: const WearQueueHistoryScreen());

      expect(tester.widget<WearRow>(_row('vase')).onTap, isNull);
      expect(find.text(pl.queueHistoryClear), findsNothing);
      await _leave(tester);
    });

    testWidgets('clearing asks first', (tester) async {
      final transport = FakeWearTransport()
        ..queue[WearQueueOp.history] = history(total: 40);
      await _pump(tester, transport, screen: const WearQueueHistoryScreen());

      await _tapOn(tester, find.text(pl.queueHistoryClear));
      expect(find.text(pl.queueHistoryClearMessage(40)), findsOneWidget);
      await _answer(tester);

      expect(transport.queueCommands.single.$1, WearQueueOp.clearHistory);
      await _leave(tester);
    });
  });

  group('what happens while a request is out', () {
    for (final (label, op) in [
      (pl.queueCancel, WearQueueOp.cancel),
      (pl.queueStart, WearQueueOp.start),
    ]) {
      testWidgets('a job swiped away before "$label" is answered leaves the '
          'queue open', (tester) async {
        final transport = _LateTransport(_list([_job(2)]))..holdOp = op;
        await _pump(tester, transport);
        await _openJob(tester, 'job2');
        final answer = transport.hold = Completer<void>();
        await _tapOnRunning(tester, find.text(label));
        if (op == WearQueueOp.start) {
          // The mapping comes first.
          await _tapOnRunning(
            tester,
            find.widgetWithText(FilledButton, pl.queueStart),
          );
        }
        expect(_sent(transport).last.first, op);

        await tester.binding.handlePopRoute();
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));
        answer.complete();
        await tester.pumpAndSettle();

        expect(find.byType(WearQueueScreen), findsOneWidget);
        expect(find.byType(WearQueueJobScreen), findsNothing);
        await _leave(tester);
      });
    }

    testWidgets('a poll cannot bring back the order from before the drag', (
      tester,
    ) async {
      final transport = _LateTransport(_list([_job(1), _job(2), _job(3)]));
      await _pump(tester, transport);
      final container = ProviderScope.containerOf(
        tester.element(find.byType(WearQueueScreen)),
      );
      final answer = transport.hold = Completer<void>();
      final done = container.read(wearQueueProvider.notifier).reorder([
        2,
        1,
        3,
      ]);
      await tester.pump();

      await tester.pump(wearQueuePollInterval * 2);

      expect(
        [for (final i in container.read(wearQueueProvider).value!.items) i.id],
        [2, 1, 3],
      );
      answer.complete();
      await done;
      await _leave(tester);
    });

    testWidgets('an order that misses a job still sends it', (tester) async {
      final transport = _transport(_list([_job(1), _job(2), _job(3)]));
      await _pump(tester, transport);
      final container = ProviderScope.containerOf(
        tester.element(find.byType(WearQueueScreen)),
      );

      await container.read(wearQueueProvider.notifier).reorder([2, 1]);
      await tester.pumpAndSettle();

      expect(transport.queueCommands.single.$2['ids'], [2, 1, 3]);
      await _leave(tester);
    });

    testWidgets('after a refused start the cleared plate is not asked about '
        'again', (tester) async {
      final transport = _LateTransport(
        _list([_job(2)], plateGate: true),
        fleet: _fleet(awaitingPlate: true),
      )..fleetAfterPlate = _fleet();
      transport.queueError = WearRelayTimeout();
      await _pump(tester, transport);
      await _openJob(tester, 'job2');
      await _tapOn(tester, find.text(pl.queueStart));
      await _tapOn(tester, find.widgetWithText(FilledButton, pl.queueStart));
      await _answer(tester);
      await tester.pump(wearToastDuration);

      await _tapOn(tester, find.text(pl.queueStart));
      await _tapOn(tester, find.widgetWithText(FilledButton, pl.queueStart));

      expect(find.text(pl.plateClearTitle), findsNothing);
      expect(transport.commands, ['clearPlate:7']);
      await _leave(tester);
    });

    testWidgets('a cleared plate stays cleared when the fleet cannot be read '
        'again', (tester) async {
      final transport = _LateTransport(
        _list([_job(2)], plateGate: true),
        fleet: _fleet(awaitingPlate: true),
      )..fleetFailsAfterPlate = true;
      transport.queueError = WearRelayTimeout();
      await _pump(tester, transport);
      await _openJob(tester, 'job2');
      await _tapOn(tester, find.text(pl.queueStart));
      await _tapOn(tester, find.widgetWithText(FilledButton, pl.queueStart));
      await _answer(tester);
      await tester.pump(wearToastDuration);

      await _tapOn(tester, find.text(pl.queueStart));
      await _tapOn(tester, find.widgetWithText(FilledButton, pl.queueStart));

      expect(find.text(pl.plateClearTitle), findsNothing);
      expect(transport.commands, ['clearPlate:7']);
      await _leave(tester);
    });

    testWidgets('trying a failed longer page again asks for the same page', (
      tester,
    ) async {
      final transport = _history();
      await _pump(tester, transport, screen: const WearQueueHistoryScreen());
      transport.readError = WearRelayTimeout();
      await _tapOn(tester, find.text(pl.queueHistoryShowMore));
      await tester.pump(wearToastDuration);

      await _tapOn(tester, find.text(pl.queueHistoryShowMore));

      expect(transport.historyLimits, [20, 40, 40]);
      await _leave(tester);
    });

    testWidgets('a removal whose list cannot be read again says that, not '
        'that all is well', (tester) async {
      final transport = _history(removable: const [5]);
      await _pump(tester, transport, screen: const WearQueueHistoryScreen());
      await _tapOn(tester, _row('#5'));
      transport.readError = WearRelayTimeout();

      await _answer(tester);

      expect(transport.queueCommands.single.$1, WearQueueOp.delete);
      expect(find.text(pl.wearPhoneNoResponse), findsOneWidget);
      expect(find.text(pl.queueHistoryRemoved), findsNothing);
      await _leave(tester);
    });

    testWidgets('a failed AMS re-read says so and keeps the slots', (
      tester,
    ) async {
      final transport = _LateTransport(_list([_job(2)]));
      await _pump(tester, transport);
      await _openJob(tester, 'job2');
      await _tapOn(tester, find.text(pl.queueFilamentMapping));
      transport.mappingError = WearRelayTimeout();

      await _tapOn(tester, find.text(pl.mappingReRead));
      await tester.pump(const Duration(milliseconds: 600));
      await tester.pump();

      expect(find.text(pl.wearPhoneNoResponse), findsOneWidget);
      await tester.pump(wearToastDuration);
      await tester.pumpAndSettle();
      await revealOnWatch(tester, find.textContaining(pl.mappingNeedsShort));
      await _leave(tester);
    });

    testWidgets('a longer history page that fails says so', (tester) async {
      final transport = _LateTransport(_list(const []))
        ..queue[WearQueueOp.history] = {
          'items': [
            {'id': 5, 'position': 1, 'status': 'failed'},
          ],
          'total': 40,
          'removable': <int>[],
          'mayClear': false,
        };
      await _pump(tester, transport, screen: const WearQueueHistoryScreen());
      transport.readError = WearRelayTimeout();

      await _tapOn(tester, find.text(pl.queueHistoryShowMore));

      expect(find.text(pl.wearPhoneNoResponse), findsOneWidget);
      expect(_row('#5'), findsOneWidget);
      await _leave(tester);
    });
  });

  for (final scale in testTextScales) {
    testWidgets('list, job and mapping fit at $scale text', (tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = scale;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      const name = 'a_very_long_plate_name_that_never_ends_v12';
      final transport = _transport(
        _list(
          [_job(2, name: name)],
          blocked: [
            {'printerId': 7, 'name': 'X1C Workshop', 'skipped': 12},
          ],
        ),
      )..queue[WearQueueOp.mapping] = _mapping(loaded: '00FF00FF');
      await _pump(tester, transport);
      expect(tester.takeException(), isNull);

      await _openJob(tester, name);
      expect(tester.takeException(), isNull);
      await _tapOn(tester, find.text(pl.queueStart));
      expect(tester.takeException(), isNull);
      await _tapOn(tester, find.widgetWithText(FilledButton, pl.queueStart));
      expect(tester.takeException(), isNull);
      expect(transport.queueCommands.single.$1, WearQueueOp.start);
      await _leave(tester);
    });
  }

  testWidgets('an order still out to the last server does not let a poll move '
      'the rows dragged on this one', (tester) async {
    final last = _LateTransport(_list([_job(1), _job(2)]))
      ..hold = Completer<void>();
    final next = _LateTransport(_list([_job(1), _job(2)]));
    var now = last;
    final c = ProviderContainer(
      retry: neverRetry,
      overrides: [
        wearTransportProvider.overrideWith(
          (ref) => HybridWearTransport(relay: now),
        ),
      ],
    );
    c.listen(wearQueueProvider, (_, _) {});
    await c.read(wearQueueProvider.future);
    final queue = c.read(wearQueueProvider.notifier);
    final sending = queue.reorder([2, 1]);
    await tester.pump();

    now = next;
    c.invalidate(wearTransportProvider);
    await c.read(wearQueueProvider.future);
    queue.hold();
    final reads = next.calls.length;
    last.hold!.complete();
    await sending;
    await queue.refresh();
    expect(next.calls, hasLength(reads));

    queue.release();
    await queue.refresh();
    expect(next.calls.length, greaterThan(reads));
    c.dispose();
  });
}
