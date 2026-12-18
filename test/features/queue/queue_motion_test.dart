import 'dart:ui' show Tristate;

import 'package:bambuddy_mobile/core/models/printer.dart';
import 'package:bambuddy_mobile/core/models/printer_status.dart';
import 'package:bambuddy_mobile/core/models/queue_item.dart';
import 'package:bambuddy_mobile/core/theme/dash_theme.dart';
import 'package:bambuddy_mobile/features/dashboard/ws_providers.dart';
import 'package:bambuddy_mobile/features/queue/queue_item_view.dart';
import 'package:bambuddy_mobile/features/queue/queue_providers.dart';
import 'package:bambuddy_mobile/features/queue/queue_screen.dart';
import 'package:bambuddy_mobile/features/shell/root_scaffold.dart';
import 'package:bambuddy_mobile/providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_test/flutter_test.dart';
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
  }) => ProviderScope(
    retry: neverRetry,
    overrides: layerOverrides([
      inertQueueOrder,
      queueProvider.overrideWith(() => queue),
      noServerProfileOverride,
      printerListProvider.overrideWith((ref) async => const <Printer>[]),
      if (live != null)
        printerStatusesProvider.overrideWith(() => _Live({1: ?status}, live))
      else
        inertStatusesOverride,
    ], const []),
    child: plApp(
      const QueueScreen(),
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

  group('the count on the Queue tab', () {
    Future<void> openShell(WidgetTester tester, FakeQueue queue) async {
      usePhoneWindow(tester);
      final router = GoRouter(
        routes: [
          StatefulShellRoute.indexedStack(
            builder: (_, _, shell) => RootScaffold(navigationShell: shell),
            branches: [
              StatefulShellBranch(
                routes: [
                  GoRoute(path: '/', builder: (_, _) => const QueueScreen()),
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
