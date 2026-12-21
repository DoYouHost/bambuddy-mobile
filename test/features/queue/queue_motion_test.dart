import 'dart:ui' show Tristate;

import 'package:clock/clock.dart';

import 'package:bambuddy_mobile/core/api/action_outcome.dart';
import 'package:bambuddy_mobile/core/models/printer.dart';
import 'package:bambuddy_mobile/core/models/printer_status.dart';
import 'package:bambuddy_mobile/core/models/queue_item.dart';
import 'package:bambuddy_mobile/core/theme/dash_theme.dart';
import 'package:bambuddy_mobile/features/dashboard/ws_providers.dart';
import 'package:bambuddy_mobile/features/queue/queue_history.dart';
import 'package:bambuddy_mobile/features/queue/queue_item_view.dart';
import 'package:bambuddy_mobile/features/queue/queue_order.dart';
import 'package:bambuddy_mobile/features/queue/queue_providers.dart';
import 'package:bambuddy_mobile/features/queue/queue_selection.dart';
import 'package:bambuddy_mobile/features/queue/queue_screen.dart';
import 'package:bambuddy_mobile/features/shell/root_scaffold.dart';
import 'package:bambuddy_mobile/providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:go_router/go_router.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers.dart';
import 'queue_fakes.dart';

/// The statuses of the printers, which a test can replace under the screen.
class _Live extends PrinterStatusesNotifier {
  _Live(this.initial, this.handle);

  final Map<int, PrinterStatus> initial;
  final _Handle handle;

  @override
  Map<int, PrinterStatus> build() {
    handle.notifier = this;
    return initial;
  }
}

class _Handle {
  _Live? notifier;

  void put(PrinterStatus status) => notifier!.state = {status.id: status};
}

/// The history, empty: the Queue screen builds it when its tab is opened.
class _EmptyHistory extends QueueHistoryNotifier {
  @override
  Future<void> refresh() async {}

  @override
  Future<QueueHistoryState> build() async => (
    items: const <QueueItem>[],
    total: 0,
    serverOrdered: true,
    limit: 50,
    label: '',
  );
}

/// A queue that records the drags the screen reports, instead of sending them.
class _DragQueue extends FakeQueue {
  _DragQueue(super.items);

  final moves = <(int, int)>[];

  @override
  Future<ActionOutcome> reorder(
    int oldIndex,
    int newIndex, {
    bool Function(QueueItem item)? shown,
  }) async {
    moves.add((oldIndex, newIndex));
    return ActionOutcome.ok;
  }
}

/// A printer heating the bed for queue item 1, with the bed at [bed] degrees.
PrinterStatus _heating(int bed) => PrinterStatus.fromJson({
  'id': 1,
  'connected': true,
  'state': 'IDLE',
  'temperatures': {'bed': bed.toDouble(), 'chamber': 30.0},
  'queue_preheat': {
    'queue_item_id': 1,
    'created_by_id': 1,
    'job_name': 'Part 1',
    'stage': 'preheat',
    'bed_target': 90,
    'chamber_target': 45,
    'chamber_measured': true,
    'soak_seconds': 300,
    'soak_ends_at': null,
    'timed_out': false,
    'chamber_reached': null,
    'bed_reached': null,
  },
});

/// A little way into the animation a tap just started: one frame to rebuild (an
/// animation counts from the frame it begins in), then 120 ms of the 400.
Future<void> _partway(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 120));
}

/// What the queue does when something about it changes: a pick fades in, the
/// first screenful rises, a live figure rolls, and none of it where the system
/// turned animations off.
void main() {
  QueueItem item(int id) => QueueItem.fromJson({
    'id': id,
    'position': id,
    'status': 'pending',
    'archive_name': 'Part $id',
  });

  Widget screen(
    FakeQueue queue, {
    _Handle? live,
    PrinterStatus? status,
    bool reduceMotion = false,
    List<Override> extra = const [],

    /// Puts the screen in a tab's `TickerMode`, on screen or not as this says.
    ValueNotifier<bool>? shown,
  }) => ProviderScope(
    retry: neverRetry,
    overrides: layerOverrides([
      inertQueueOrder,
      queueProvider.overrideWith(() => queue),
      noServerProfileOverride,
      queueHistoryProvider.overrideWith(_EmptyHistory.new),
      printerListProvider.overrideWith((ref) async => const <Printer>[]),
      if (live != null)
        printerStatusesProvider.overrideWith(() => _Live({1: ?status}, live))
      else
        inertStatusesOverride,
    ], extra),
    child: plApp(
      shown == null
          ? const QueueScreen()
          : ValueListenableBuilder<bool>(
              valueListenable: shown,
              builder: (_, on, _) =>
                  TickerMode(enabled: on, child: const QueueScreen()),
            ),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(disableAnimations: reduceMotion),
        child: child!,
      ),
    ),
  );

  /// Opens the screen and lets the first screenful finish, so a test that is
  /// about something else does not start in the middle of it.
  Future<void> open(WidgetTester tester, Widget app) async {
    usePhoneWindow(tester);
    await tester.pumpWidget(app);
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 2));
  }

  Finder card(int id) =>
      find.ancestor(of: find.text('Part $id'), matching: byLogId('queue.card'));

  Color borderOf(WidgetTester tester, int id) {
    final surface = tester.widget<Container>(
      find.descendant(of: card(id), matching: find.byType(Container)).first,
    );
    return ((surface.decoration! as BoxDecoration).border! as Border).top.color;
  }

  /// How far the pick's wash over card [id] has faded in.
  double washOf(WidgetTester tester, int id) => tester
      .widget<FadeTransition>(
        find.descendant(
          of: card(id),
          matching: find.byWidgetPredicate(
            (w) => w is FadeTransition && w.child is ColoredBox,
          ),
        ),
      )
      .opacity
      .value;

  Future<void> startPick(WidgetTester tester, int id) async {
    await tester.longPress(find.text('Part $id'));
    await _partway(tester);
  }

  group('a pick', () {
    testWidgets('fades the tint in and trades the picture for the tick', (
      tester,
    ) async {
      await open(tester, screen(FakeQueue([item(1), item(2)])));
      final rest = borderOf(tester, 1);
      expect(washOf(tester, 1), 0);

      await startPick(tester, 1);

      // Halfway: the card is neither plain nor picked, and both faces are there.
      expect(washOf(tester, 1), inExclusiveRange(0, 1));
      expect(borderOf(tester, 1), isNot(rest));
      expect(find.byType(QueueThumbnail), findsNWidgets(2));
      expect(find.byIcon(Icons.check), findsOneWidget);

      await tester.pumpAndSettle();
      final picked = borderOf(tester, 1);
      expect(washOf(tester, 1), 1);
      expect(picked, isNot(rest));
      expect(find.byType(QueueThumbnail), findsOneWidget);
      expect(find.byIcon(Icons.check), findsOneWidget);
      // The card that was not picked has not moved an inch.
      expect(washOf(tester, 2), 0);
      expect(borderOf(tester, 2), rest);
    });

    testWidgets('gives the picture back, again gradually, when it is undone', (
      tester,
    ) async {
      await open(tester, screen(FakeQueue([item(1), item(2)])));
      await startPick(tester, 1);
      await tester.pumpAndSettle();

      await tester.tap(find.text('Part 1'));
      await _partway(tester);
      expect(washOf(tester, 1), inExclusiveRange(0, 1));
      expect(find.byType(QueueThumbnail), findsNWidgets(2));

      await tester.pumpAndSettle();
      expect(washOf(tester, 1), 0);
      expect(find.byIcon(Icons.check), findsNothing);
      expect(find.byType(QueueThumbnail), findsNWidgets(2));
    });

    testWidgets('is there at once where animations are off', (tester) async {
      await open(
        tester,
        screen(FakeQueue([item(1), item(2)]), reduceMotion: true),
      );
      final rest = borderOf(tester, 1);

      await tester.longPress(find.text('Part 1'));

      expect(washOf(tester, 1), 1);
      expect(borderOf(tester, 1), isNot(rest));
      expect(find.byType(QueueThumbnail), findsOneWidget);
      expect(find.byIcon(Icons.check), findsOneWidget);
    });

    testWidgets('a screen reader meets one picture or one tick, never both', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await open(tester, screen(FakeQueue([item(1), item(2)])));
      await startPick(tester, 1);
      await tester.pumpAndSettle();

      Finder inCard(int id, Finder what) =>
          find.descendant(of: card(id), matching: what);
      // The picked card is a tick and no picture, the other a picture and no tick.
      expect(inCard(1, find.byIcon(Icons.check)), findsOneWidget);
      expect(inCard(1, find.byType(QueueThumbnail)), findsNothing);
      expect(inCard(2, find.byIcon(Icons.check)), findsNothing);
      expect(inCard(2, find.byType(QueueThumbnail)), findsOneWidget);
      expect(
        tester.getSemantics(card(1)).flagsCollection.isSelected,
        Tristate.isTrue,
      );
      expect(
        tester.getSemantics(card(2)).flagsCollection.isSelected,
        Tristate.isFalse,
      );
      handle.dispose();
    });
  });

  group('the first screenful', () {
    int fading(WidgetTester tester) => find
        .descendant(of: find.byType(DashRiseIn), matching: find.byType(Opacity))
        .evaluate()
        .length;

    testWidgets('rises in and then leaves nothing around the cards', (
      tester,
    ) async {
      usePhoneWindow(tester);
      await tester.pumpWidget(screen(FakeQueue([item(1), item(2), item(3)])));
      await tester.pump(const Duration(milliseconds: 200));

      expect(fading(tester), greaterThan(0));
      await tester.pumpAndSettle();

      expect(fading(tester), 0);
      expect(find.text('Part 3'), findsOneWidget);
    });

    for (final (away, replays) in [
      (const Duration(seconds: 10), false),
      (const Duration(seconds: 30), true),
    ]) {
      testWidgets('a tab left for ${away.inSeconds} s '
          '${replays ? 'rises again' : 'stays as it was'} when it returns', (
        tester,
      ) async {
        usePhoneWindow(tester);
        var now = DateTime(2026, 12, 21, 12);
        final shown = ValueNotifier(true);
        addTearDown(shown.dispose);
        Future<void> switchTo(bool on) => withClock(Clock(() => now), () async {
          shown.value = on;
          await tester.pump();
        });

        await withClock(
          Clock(() => now),
          () => tester.pumpWidget(
            screen(FakeQueue([item(1), item(2), item(3)]), shown: shown),
          ),
        );
        await tester.pump(const Duration(milliseconds: 100));
        expect(fading(tester), greaterThan(0), reason: 'the first entrance');
        await tester.pumpAndSettle();
        await tester.pump(const Duration(seconds: 2));
        expect(fading(tester), 0);

        await switchTo(false);
        now = now.add(away);
        await switchTo(true);
        await tester.pump(const Duration(milliseconds: 100));

        expect(fading(tester), replays ? greaterThan(0) : 0);
        await tester.pumpAndSettle();
        expect(fading(tester), 0);
      });
    }

    testWidgets('a job that arrives afterwards is simply there', (
      tester,
    ) async {
      final queue = FakeQueue([item(1), item(2)]);
      await open(tester, screen(queue));

      queue.replace([item(1), item(2), item(3)]);
      await tester.pump();

      expect(find.text('Part 3'), findsOneWidget);
      expect(fading(tester), 0);
    });

    testWidgets('is not played where animations are off', (tester) async {
      usePhoneWindow(tester);
      await tester.pumpWidget(
        screen(FakeQueue([item(1), item(2)]), reduceMotion: true),
      );
      await tester.pump();

      expect(find.text('Part 2'), findsOneWidget);
      expect(fading(tester), 0);
    });

    testWidgets('a card that scrolls into view after the window is simply '
        'there', (tester) async {
      await open(
        tester,
        screen(FakeQueue([for (var i = 1; i <= 14; i++) item(i)])),
      );

      await tester.drag(find.byType(Scrollable).first, const Offset(0, -2500));
      await tester.pump();

      expect(find.text('Part 14'), findsOneWidget);
      expect(fading(tester), 0);
    });

    testWidgets('a card in the air does not play its entrance again', (
      tester,
    ) async {
      await open(tester, screen(FakeQueue([item(1), item(2), item(3)])));
      final handle = find.descendant(
        of: card(2),
        matching: find.byIcon(Icons.drag_indicator),
      );

      final drag = await tester.startGesture(tester.getCenter(handle));
      await tester.pump(const Duration(milliseconds: 100));
      await drag.moveBy(const Offset(0, 40));
      await tester.pump(const Duration(milliseconds: 50));

      expect(fading(tester), 0);
      await drag.up();
      await tester.pumpAndSettle();
    });

    testWidgets('a job that starts printing inside the window does not rise '
        'again', (tester) async {
      final queue = FakeQueue([
        QueueItem.fromJson({
          'id': 1,
          'position': 1,
          'status': 'printing',
          'archive_name': 'Part 1',
        }),
        item(2),
        item(3),
      ]);
      usePhoneWindow(tester);
      await tester.pumpWidget(screen(queue));
      await tester.pump(const Duration(milliseconds: 700));
      await tester.pumpAndSettle();

      queue.replace([
        QueueItem.fromJson({
          'id': 1,
          'position': 1,
          'status': 'printing',
          'archive_name': 'Part 1',
        }),
        QueueItem.fromJson({
          'id': 2,
          'position': 2,
          'status': 'printing',
          'archive_name': 'Part 2',
        }),
        item(3),
      ]);
      await tester.pump();

      expect(fading(tester), 0);
    });

    testWidgets('a queue that fills while the History tab is open plays the '
        'entrance when the Queue tab is back', (tester) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final queue = FakeQueue();
      usePhoneWindow(tester);
      await tester.pumpWidget(
        screen(
          queue,
          extra: [sharedPreferencesProvider.overrideWithValue(prefs)],
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(byLogId('queue.tab_history'));
      await tester.pumpAndSettle();
      queue.replace([item(1), item(2)]);
      await tester.pump();
      await tester.pump(const Duration(seconds: 3));

      await tester.tap(byLogId('queue.tab_queue'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      expect(fading(tester), greaterThan(0));
      await tester.pumpAndSettle();
    });

    testWidgets('an empty queue waits for its first job to play it', (
      tester,
    ) async {
      final queue = FakeQueue();
      usePhoneWindow(tester);
      await tester.pumpWidget(screen(queue));
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 5));

      queue.replace([item(1)]);
      await tester.pump();

      expect(fading(tester), greaterThan(0));
      await tester.pumpAndSettle();
    });
  });

  group('the heating line', () {
    /// The [Text] that shows [line], whether it is plain or mid-roll.
    Text lineShowing(WidgetTester tester, String line) => tester
        .widgetList<Text>(find.byType(Text))
        .singleWhere(
          (t) => (t.textSpan?.toPlainText() ?? t.data ?? '') == line,
        );

    /// How many characters of [text] are held back for the roll to draw (the rest
    /// are the real text, standing still).
    int rolling(Text text) {
      final span = text.textSpan;
      if (span is! TextSpan) return 0;
      return span.children!
          .cast<TextSpan>()
          .where((c) => c.style?.color == const Color(0x00000000))
          .length;
    }

    testWidgets('moves only the digit of the bed that changed', (tester) async {
      final live = _Handle();
      await open(
        tester,
        screen(FakeQueue([item(1)]), live: live, status: _heating(45)),
      );
      String line(int bed) =>
          '${pl.preheatBed('$bed', 90)} · ${pl.preheatChamber('30', 45)}';
      expect(rolling(lineShowing(tester, line(45))), 0);

      live.put(_heating(46));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      expect(rolling(lineShowing(tester, line(46))), 1);
      await tester.pumpAndSettle();
      expect(rolling(lineShowing(tester, line(46))), 0);
    });

    testWidgets('is one plain line where animations are off', (tester) async {
      final live = _Handle();
      await open(
        tester,
        screen(
          FakeQueue([item(1)]),
          live: live,
          status: _heating(45),
          reduceMotion: true,
        ),
      );

      live.put(_heating(46));
      await tester.pump();

      expect(tester.hasRunningAnimations, isFalse);
      expect(
        lineShowing(
          tester,
          '${pl.preheatBed('46', 90)} · ${pl.preheatChamber('30', 45)}',
        ).data,
        isNotNull,
      );
    });
  });

  group('a job that starts printing', () {
    QueueItem printing(int id) => QueueItem.fromJson({
      'id': id,
      'position': id,
      'status': 'printing',
      'archive_name': 'Part $id',
    });

    testWidgets('keeps its card, and the border goes green gradually', (
      tester,
    ) async {
      final queue = FakeQueue([printing(1), item(2), item(3)]);
      await open(tester, screen(queue));
      final rest = borderOf(tester, 2);
      final pinned = borderOf(tester, 1);
      expect(pinned, isNot(rest));

      // Job 2 starts: it leaves the list for the pinned header in this frame.
      queue.replace([printing(1), printing(2), item(3)]);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 120));

      expect(find.text('Part 2'), findsOneWidget);
      expect(borderOf(tester, 2), isNot(rest));
      expect(borderOf(tester, 2), isNot(pinned));
      await tester.pumpAndSettle();
      expect(borderOf(tester, 2), pinned);
    });

    testWidgets('a card that is printing from the first frame is not '
        'animated', (tester) async {
      usePhoneWindow(tester);
      await tester.pumpWidget(screen(FakeQueue([printing(1), item(2)])));
      await tester.pump();
      final first = borderOf(tester, 1);
      await tester.pump(const Duration(milliseconds: 120));

      expect(borderOf(tester, 1), first);
      await tester.pumpAndSettle();
    });

    testWidgets('where animations are off the border is green at once', (
      tester,
    ) async {
      final queue = FakeQueue([printing(1), item(2)]);
      await open(tester, screen(queue, reduceMotion: true));
      final pinned = borderOf(tester, 1);

      queue.replace([printing(1), printing(2)]);
      await tester.pump();

      expect(borderOf(tester, 2), pinned);
    });

    testWidgets('a waiting card can still be dragged beside a pinned one, and '
        'never twice in the tree', (tester) async {
      final queue = _DragQueue([printing(1), item(2), item(3)]);
      await open(tester, screen(queue));

      final handle = find.descendant(
        of: card(2),
        matching: find.byIcon(Icons.drag_indicator),
      );
      final drag = await tester.startGesture(tester.getCenter(handle));
      await tester.pump(const Duration(milliseconds: 100));
      // Past the next card's middle, in two steps as a finger would.
      await drag.moveBy(const Offset(0, 80));
      await tester.pump(const Duration(milliseconds: 100));
      await drag.moveBy(const Offset(0, 120));
      await tester.pump(const Duration(milliseconds: 100));

      // While it is in the air the card is in the overlay and nowhere else.
      expect(tester.takeException(), isNull);
      expect(find.text('Part 2'), findsOneWidget);

      await drag.up();
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('Part 2'), findsOneWidget);
      expect(queue.moves, hasLength(1));
      // The pinned card is not part of what was dragged.
      expect(queue.moves.single.$1, 1);
    });

    /// Drags card 2 into the air, lets [land] replace the queue, and checks that
    /// the screen took it without a key conflict and that card 2 is drawn once.
    Future<void> pollMidDrag(
      WidgetTester tester,
      _DragQueue queue,
      List<QueueItem> landing,
    ) async {
      await open(tester, screen(queue));
      final handle = find.descendant(
        of: card(2),
        matching: find.byIcon(Icons.drag_indicator),
      );
      final drag = await tester.startGesture(tester.getCenter(handle));
      await tester.pump(const Duration(milliseconds: 100));
      await drag.moveBy(const Offset(0, 30));
      await tester.pump(const Duration(milliseconds: 100));

      queue.replace(landing);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      await drag.moveBy(const Offset(0, 10));
      await tester.pump(const Duration(milliseconds: 100));

      expect(tester.takeException(), isNull);
      await drag.up();
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('Part 2'), findsOneWidget);
      expect(tester.getSize(card(2)).height, greaterThan(40));
      // The drag was cancelled when the rows changed, so nothing is sent.
      expect(queue.moves, isEmpty);
    }

    testWidgets('a poll that promotes the dragged job lands without a key '
        'conflict', (tester) async {
      await pollMidDrag(tester, _DragQueue([printing(1), item(2), item(3)]), [
        printing(2),
        item(1),
        item(3),
      ]);
    });

    testWidgets(
      'a card that moved can be dragged without its border moving again',
      (tester) async {
        final queue = _DragQueue([printing(1), item(2), item(3)]);
        await open(tester, screen(queue));
        queue.replace([item(1), item(2), item(3)]);
        await tester.pump();
        await tester.pumpAndSettle();
        final rest = borderOf(tester, 2);
        expect(borderOf(tester, 1), rest);

        final handle = find.descendant(
          of: card(1),
          matching: find.byIcon(Icons.drag_indicator),
        );
        final drag = await tester.startGesture(tester.getCenter(handle));
        await tester.pump(const Duration(milliseconds: 100));
        await drag.moveBy(const Offset(0, 30));
        await tester.pump(const Duration(milliseconds: 60));
        expect(borderOf(tester, 1), rest);
        await drag.up();
        await tester.pumpAndSettle();
      },
    );

    testWidgets('a card that moved and scrolls back into view is simply grey', (
      tester,
    ) async {
      final queue = FakeQueue([
        printing(1),
        for (var i = 2; i <= 14; i++) item(i),
      ]);
      await open(tester, screen(queue));
      queue.replace([for (var i = 1; i <= 14; i++) item(i)]);
      await tester.pump();
      await tester.pumpAndSettle();

      await tester.drag(find.byType(Scrollable).first, const Offset(0, -3000));
      await tester.pump();
      await tester.drag(find.byType(Scrollable).first, const Offset(0, 3000));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 60));
      final rest = borderOf(tester, 2);
      expect(borderOf(tester, 1), rest);
    });

    testWidgets('a poll that moves the dragged job in the list cancels the '
        'drag instead of throwing', (tester) async {
      QueueItem at(int id, int position) => QueueItem.fromJson({
        'id': id,
        'position': position,
        'status': 'pending',
        'archive_name': 'Part $id',
      });
      await pollMidDrag(tester, _DragQueue([at(1, 1), at(2, 2), at(3, 3)]), [
        at(2, 0),
        at(1, 1),
        at(3, 3),
      ]);
    });

    testWidgets('a poll that brings the same rows leaves the drag alone', (
      tester,
    ) async {
      final queue = _DragQueue([printing(1), item(2), item(3)]);
      await open(tester, screen(queue));
      final handle = find.descendant(
        of: card(2),
        matching: find.byIcon(Icons.drag_indicator),
      );
      final drag = await tester.startGesture(tester.getCenter(handle));
      await tester.pump(const Duration(milliseconds: 100));
      await drag.moveBy(const Offset(0, 80));
      await tester.pump(const Duration(milliseconds: 100));

      // The same rows, new objects (what every poll answers with).
      queue.replace([printing(1), item(2), item(3)]);
      await tester.pump();
      await drag.moveBy(const Offset(0, 120));
      await tester.pump(const Duration(milliseconds: 100));
      await drag.up();
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(queue.moves, hasLength(1));
    });

    QueueItem labelled(int id, String label, {String status = 'pending'}) =>
        QueueItem.fromJson({
          'id': id,
          'position': id,
          'status': status,
          'archive_name': 'Part $id',
          'label': label,
        });

    /// Drags card [id] a little and leaves it in the air.
    Future<TestGesture> lift(WidgetTester tester, [int id = 2]) async {
      final handle = find.descendant(
        of: card(id),
        matching: find.byIcon(Icons.drag_indicator),
      );
      final drag = await tester.startGesture(tester.getCenter(handle));
      await tester.pump(const Duration(milliseconds: 100));
      await drag.moveBy(const Offset(0, 30));
      await tester.pump(const Duration(milliseconds: 100));
      return drag;
    }

    final filtered = [
      queueLabelProvider.overrideWithValue(const AsyncData(true)),
    ];

    testWidgets('a poll that changes only rows the label filter hides leaves '
        'the drag alone', (tester) async {
      final queue = _DragQueue([
        labelled(1, 'red'),
        labelled(2, 'red'),
        labelled(3, 'blue'),
      ]);
      await open(tester, screen(queue, extra: filtered));
      ProviderScope.containerOf(
        tester.element(find.byType(QueueScreen)),
      ).read(queueLabelQueryProvider.notifier).set('red');
      await tester.pumpAndSettle();
      final drag = await lift(tester, 1);

      queue.replace([
        labelled(1, 'red'),
        labelled(2, 'red'),
        labelled(3, 'blue'),
        labelled(4, 'blue'),
      ]);
      await tester.pump();
      await drag.moveBy(const Offset(0, 250));
      await tester.pump(const Duration(milliseconds: 100));
      await drag.up();
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(queue.moves, hasLength(1));
    });

    testWidgets('a poll that moves the dragged job within the filtered rows '
        'cancels the drag', (tester) async {
      final queue = _DragQueue([
        labelled(1, 'red'),
        labelled(2, 'red'),
        labelled(3, 'blue'),
      ]);
      await open(tester, screen(queue, extra: filtered));
      ProviderScope.containerOf(
        tester.element(find.byType(QueueScreen)),
      ).read(queueLabelQueryProvider.notifier).set('red');
      await tester.pumpAndSettle();
      final drag = await lift(tester);

      // Job 1 is no longer red, so card 2 is now the first of the rows shown.
      queue.replace([
        labelled(1, 'blue'),
        labelled(2, 'red'),
        labelled(3, 'red'),
      ]);
      await tester.pump();
      await drag.moveBy(const Offset(0, 10));
      await tester.pump(const Duration(milliseconds: 100));
      expect(tester.takeException(), isNull);
      await drag.up();
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(queue.moves, isEmpty);
    });

    testWidgets('a new sort order cancels the drag instead of throwing', (
      tester,
    ) async {
      final queue = _DragQueue([item(1), item(2), item(3)]);
      await open(tester, screen(queue));
      // Card 1 is first by position and last by name, descending.
      final drag = await lift(tester, 1);

      ProviderScope.containerOf(tester.element(find.byType(QueueScreen)))
          .read(queuePendingOrderProvider.notifier)
          .set((by: QueuePendingSort.name, ascending: false));
      await tester.pump();
      await drag.moveBy(const Offset(0, 10));
      await tester.pump(const Duration(milliseconds: 100));
      expect(tester.takeException(), isNull);
      await drag.up();
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(queue.moves, isEmpty);
    });

    testWidgets('typing a label while a card is in the air cancels the drag '
        'instead of throwing', (tester) async {
      final queue = _DragQueue([
        labelled(1, 'blue'),
        labelled(2, 'red'),
        labelled(3, 'red'),
      ]);
      await open(tester, screen(queue, extra: filtered));
      final drag = await lift(tester);

      // Card 2 was second of three and is now first of two.
      ProviderScope.containerOf(
        tester.element(find.byType(QueueScreen)),
      ).read(queueLabelQueryProvider.notifier).set('red');
      await tester.pump();
      await drag.moveBy(const Offset(0, 10));
      await tester.pump(const Duration(milliseconds: 100));
      expect(tester.takeException(), isNull);
      await drag.up();
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(queue.moves, isEmpty);
    });

    testWidgets('a sort order that keeps the rows but ends manual dragging '
        'puts the card back', (tester) async {
      final queue = _DragQueue([item(1), item(2), item(3)]);
      await open(tester, screen(queue));
      final rest = tester.getTopLeft(card(1)).dy;
      final drag = await lift(tester, 1);
      expect(tester.getTopLeft(card(1)).dy, isNot(rest));

      // Part 1, 2, 3 by name, ascending: the same rows, but no handle left.
      ProviderScope.containerOf(tester.element(find.byType(QueueScreen)))
          .read(queuePendingOrderProvider.notifier)
          .set((by: QueuePendingSort.name, ascending: true));
      await tester.pump();
      await drag.moveBy(const Offset(0, 40));
      await tester.pump(const Duration(milliseconds: 400));
      expect(tester.getTopLeft(card(1)).dy, rest);
      await drag.up();
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(queue.moves, isEmpty);
    });

    testWidgets('picking a second card while one is in the air puts the '
        'dragged card back', (tester) async {
      final queue = _DragQueue([item(1), item(2), item(3)]);
      await open(tester, screen(queue));
      final rest = tester.getTopLeft(card(2)).dy;
      final drag = await lift(tester);

      final other = await tester.startGesture(tester.getCenter(card(3)));
      await tester.pump(const Duration(seconds: 1));
      await other.up();
      await tester.pump();
      await drag.moveBy(const Offset(0, 40));
      await tester.pump(const Duration(milliseconds: 400));
      expect(tester.getTopLeft(card(2)).dy, rest);
      await drag.up();
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(queue.moves, isEmpty);
    });

    Finder handleOf(int id) => find.descendant(
      of: card(id),
      matching: find.byIcon(Icons.drag_indicator),
    );

    testWidgets('a poll that removes the row under a finger that has not moved '
        'yet does not break the drag that follows', (tester) async {
      final queue = _DragQueue([item(1), item(2), item(3)]);
      await open(tester, screen(queue));
      final touch = await tester.startGesture(tester.getCenter(handleOf(3)));
      await tester.pump(const Duration(milliseconds: 100));

      queue.replace([item(2), item(3)]);
      await tester.pump();
      await touch.moveBy(const Offset(0, 40));
      await tester.pump(const Duration(milliseconds: 100));
      expect(tester.takeException(), isNull);
      await touch.up();
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(queue.moves, isEmpty);
    });

    testWidgets('a second finger on a handle after a cancel leaves the first '
        'one harmless', (tester) async {
      final queue = _DragQueue([item(1), item(2), item(3)]);
      await open(tester, screen(queue));
      final first = await tester.startGesture(tester.getCenter(handleOf(3)));
      await tester.pump(const Duration(milliseconds: 100));

      queue.replace([item(2), item(3)]);
      await tester.pump();
      final second = await tester.startGesture(tester.getCenter(handleOf(2)));
      await tester.pump(const Duration(milliseconds: 100));
      await first.moveBy(const Offset(0, 40));
      await tester.pump(const Duration(milliseconds: 100));
      await first.up();
      await tester.pump();
      await second.up();
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
    });

    testWidgets('a finger that lands on a handle between the frames of a held '
        'refresh does not start a drag on rows that are gone', (tester) async {
      final queue = _DragQueue([
        labelled(1, 'blue'),
        labelled(2, 'red'),
        labelled(3, 'red'),
      ]);
      await open(tester, screen(queue, extra: filtered));
      ProviderScope.containerOf(
        tester.element(find.byType(QueueScreen)),
      ).read(queueLabelQueryProvider.notifier).set('red');
      // The held frame and its post-frame cancel: the tree still has three rows.
      await tester.pump();
      final touch = await tester.startGesture(tester.getCenter(handleOf(3)));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      await touch.moveBy(const Offset(0, 40));
      await tester.pump(const Duration(milliseconds: 100));
      expect(tester.takeException(), isNull);
      await touch.up();
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(queue.moves, isEmpty);
    });

    testWidgets('a finger that lands on a handle after a refresh and before '
        'its frame does not start a drag on rows that are gone', (
      tester,
    ) async {
      final queue = _DragQueue([item(1), item(2), item(3)]);
      await open(tester, screen(queue));

      queue.replace([item(2), item(3)]);
      // No frame yet: the tree still has three rows.
      final touch = await tester.startGesture(tester.getCenter(handleOf(3)));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      await touch.moveBy(const Offset(0, 40));
      await tester.pump(const Duration(milliseconds: 100));
      expect(tester.takeException(), isNull);
      await touch.up();
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(queue.moves, isEmpty);
    });

    testWidgets('a finger that lands on a handle and moves before the frame of '
        'a refresh does not lift a card over the rows it replaced', (
      tester,
    ) async {
      final queue = _DragQueue([item(1), item(2), item(3)]);
      await open(tester, screen(queue));
      final rest = tester.getTopLeft(card(3)).dy;

      queue.replace([item(2), item(3)]);
      final touch = await tester.startGesture(tester.getCenter(handleOf(3)));
      await touch.moveBy(const Offset(0, 40));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      await touch.moveBy(const Offset(0, 40));
      await tester.pump(const Duration(milliseconds: 400));
      expect(tester.takeException(), isNull);
      expect(tester.getTopLeft(card(3)).dy, lessThanOrEqualTo(rest));
      await touch.up();
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(queue.moves, isEmpty);
    });

    testWidgets('a finger that lands on a handle and moves before the frame of '
        'a pick does not lift a card', (tester) async {
      final queue = _DragQueue([item(1), item(2), item(3)]);
      await open(tester, screen(queue));
      final rest = tester.getTopLeft(card(2)).dy;

      ProviderScope.containerOf(
        tester.element(find.byType(QueueScreen)),
      ).read(queueSelectionProvider.notifier).toggle(3);
      final touch = await tester.startGesture(tester.getCenter(handleOf(2)));
      await touch.moveBy(const Offset(0, 40));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      await touch.moveBy(const Offset(0, 40));
      await tester.pump(const Duration(milliseconds: 400));
      expect(tester.getTopLeft(card(2)).dy, rest);
      await touch.up();
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(queue.moves, isEmpty);
    });

    testWidgets('a pick that starts under a finger that has not moved yet '
        'keeps the card on the ground', (tester) async {
      final queue = _DragQueue([item(1), item(2), item(3)]);
      await open(tester, screen(queue));
      final rest = tester.getTopLeft(card(2)).dy;
      // The pick on card 3 is due at 500 ms; the finger on card 2's handle has
      // been down for 150 of them, too short for a long press of its own.
      final other = await tester.startGesture(tester.getCenter(card(3)));
      await tester.pump(const Duration(milliseconds: 400));
      final touch = await tester.startGesture(tester.getCenter(handleOf(2)));
      await tester.pump(const Duration(milliseconds: 150));
      await other.up();
      await tester.pump();
      await touch.moveBy(const Offset(0, 40));
      await tester.pump(const Duration(milliseconds: 400));
      expect(tester.getTopLeft(card(2)).dy, rest);
      await touch.up();
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(queue.moves, isEmpty);
    });

    testWidgets('a filter that matches nothing while a card is in the air '
        'takes the card down with the list', (tester) async {
      final queue = _DragQueue([labelled(1, 'blue'), labelled(2, 'red')]);
      await open(tester, screen(queue, extra: filtered));
      final drag = await lift(tester);

      ProviderScope.containerOf(
        tester.element(find.byType(QueueScreen)),
      ).read(queueLabelQueryProvider.notifier).set('green');
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      await drag.moveBy(const Offset(0, 10));
      await tester.pump(const Duration(milliseconds: 400));
      expect(tester.takeException(), isNull);
      expect(find.text('Part 2'), findsNothing);
      await drag.up();
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('Part 2'), findsNothing);
      expect(queue.moves, isEmpty);
    });

    testWidgets('a filter that matches nothing in the frame a card is moved '
        'takes the card down with the list', (tester) async {
      final queue = _DragQueue([labelled(1, 'blue'), labelled(2, 'red')]);
      await open(tester, screen(queue, extra: filtered));
      final drag = await lift(tester);

      // The finger moves and the filter changes before the next frame.
      await drag.moveBy(const Offset(0, 20));
      ProviderScope.containerOf(
        tester.element(find.byType(QueueScreen)),
      ).read(queueLabelQueryProvider.notifier).set('green');
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(tester.takeException(), isNull);
      await drag.up();
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('Part 2'), findsNothing);
      expect(queue.moves, isEmpty);
    });

    testWidgets('a queue that empties while a card is in the air takes the '
        'card down with the list', (tester) async {
      final queue = _DragQueue([item(1), item(2), item(3)]);
      await open(tester, screen(queue));
      final drag = await lift(tester);

      queue.replace([]);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      await drag.moveBy(const Offset(0, 10));
      await tester.pump(const Duration(milliseconds: 400));
      expect(tester.takeException(), isNull);
      expect(find.text('Part 2'), findsNothing);
      await drag.up();
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(queue.moves, isEmpty);
    });

    testWidgets('a second finger on another tab takes the card in the air '
        'down', (tester) async {
      final queue = _DragQueue([item(1), item(2), item(3)]);
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      await open(
        tester,
        screen(
          queue,
          extra: [sharedPreferencesProvider.overrideWithValue(prefs)],
        ),
      );
      final drag = await lift(tester);

      await tester.tap(byLogId('queue.tab_history'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('Part 2'), findsNothing);
      await drag.up();
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(queue.moves, isEmpty);
    });

    testWidgets('typing a label where nothing can be dragged shows the rows in '
        'the same frame', (tester) async {
      final queue = _DragQueue([
        labelled(1, 'blue'),
        labelled(2, 'red'),
        labelled(3, 'red'),
      ]);
      await open(tester, screen(queue, extra: filtered));
      final container = ProviderScope.containerOf(
        tester.element(find.byType(QueueScreen)),
      );
      container.read(queuePendingOrderProvider.notifier).set((
        by: QueuePendingSort.name,
        ascending: true,
      ));
      await tester.pumpAndSettle();

      container.read(queueLabelQueryProvider.notifier).set('red');
      await tester.pump();

      expect(find.text('Part 1'), findsNothing);
      expect(find.text('Part 2'), findsOneWidget);
    });

    testWidgets('printing jobs that swap places in the header leave the drag '
        'alone', (tester) async {
      final queue = _DragQueue([printing(1), printing(4), item(2), item(3)]);
      await open(tester, screen(queue));
      final drag = await lift(tester);

      queue.replace([printing(4), printing(1), item(2), item(3)]);
      await tester.pump();
      await drag.moveBy(const Offset(0, 250));
      await tester.pump(const Duration(milliseconds: 100));
      await drag.up();
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(queue.moves, hasLength(1));
    });

    testWidgets('a printing job that goes back to waiting fades back to grey', (
      tester,
    ) async {
      final queue = FakeQueue([printing(1), item(2)]);
      await open(tester, screen(queue));
      final pinned = borderOf(tester, 1);

      queue.replace([item(1), item(2)]);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 120));

      final rest = borderOf(tester, 2);
      expect(borderOf(tester, 1), isNot(pinned));
      expect(borderOf(tester, 1), isNot(rest));
      await tester.pumpAndSettle();
      expect(borderOf(tester, 1), rest);
    });
  });

  group('the count on the Queue tab', () {
    late GoRouter router;

    Future<void> openShell(WidgetTester tester, FakeQueue queue) async {
      usePhoneWindow(tester);
      router = GoRouter(
        routes: [
          StatefulShellRoute(
            navigatorContainerBuilder: shellTabContainer,
            builder: (_, _, shell) => RootScaffold(navigationShell: shell),
            branches: [
              StatefulShellBranch(
                routes: [
                  GoRoute(path: '/', builder: (_, _) => const QueueScreen()),
                ],
              ),
              StatefulShellBranch(
                routes: [
                  GoRoute(path: '/other', builder: (_, _) => const SizedBox()),
                ],
              ),
            ],
          ),
        ],
      );
      await tester.pumpWidget(
        ProviderScope(
          retry: neverRetry,
          overrides: layerOverrides([
            inertQueueOrder,
            queueProvider.overrideWith(() => queue),
            noServerProfileOverride,
            printerListProvider.overrideWith((ref) async => const <Printer>[]),
            inertStatusesOverride,
          ], const []),
          child: plRouterApp(router),
        ),
      );
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 2));
    }

    /// The badge's [Text] on the Queue tab, plain or mid-roll.
    Text badge(WidgetTester tester, String count) => tester
        .widgetList<Text>(
          find.descendant(
            of: byLogId('nav.queue'),
            matching: find.byType(Text),
          ),
        )
        .singleWhere(
          (t) => (t.textSpan?.toPlainText() ?? t.data ?? '') == count,
        );

    testWidgets('another branch takes the card in the air down', (
      tester,
    ) async {
      final queue = _DragQueue([item(1), item(2), item(3)]);
      await openShell(tester, queue);
      final handle = find.descendant(
        of: find.ancestor(
          of: find.text('Part 2'),
          matching: byLogId('queue.card'),
        ),
        matching: find.byIcon(Icons.drag_indicator),
      );
      final drag = await tester.startGesture(tester.getCenter(handle));
      await tester.pump(const Duration(milliseconds: 100));
      await drag.moveBy(const Offset(0, 160));
      await tester.pump(const Duration(milliseconds: 100));

      // The card in the air is the only one on screen.
      expect(find.text('Part 2'), findsOneWidget);
      router.go('/other');
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('Part 2'), findsNothing);
      await drag.up();
      await tester.pumpAndSettle();
      router.go('/');
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(queue.moves, isEmpty);
    });

    testWidgets('rolls the digit when a job leaves the queue', (tester) async {
      final queue = FakeQueue([item(1), item(2), item(3)]);
      await openShell(tester, queue);
      expect(badge(tester, '3').textSpan, isNull);

      queue.replace([item(1), item(2)]);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      expect(badge(tester, '2').textSpan, isA<TextSpan>());
      await tester.pumpAndSettle();
      expect(badge(tester, '2').data, '2');
    });
  });
}
