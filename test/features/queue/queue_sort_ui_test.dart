import 'package:bambuddy_mobile/core/models/queue_item.dart';
import 'package:bambuddy_mobile/features/queue/queue_providers.dart';
import 'package:bambuddy_mobile/features/queue/queue_screen.dart';
import 'package:bambuddy_mobile/providers.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../helpers.dart';
import 'queue_fakes.dart';

/// What a user sees of the Queue tab's sort (#3823): the menu, the order of the
/// cards, the drag handles, the dot that says an order is in force, and what
/// shortest-job-first does to all of it.
void main() {
  QueueItem job(int id, int? seconds) => QueueItem.fromJson({
    'id': id,
    'position': id,
    'status': 'pending',
    'archive_name': 'job $id',
    'print_time_seconds': seconds,
  });

  // By position 1..4; by time 2, 4, 1, 3 (3 has none).
  List<QueueItem> items() => [
    job(1, 3000),
    job(2, 600),
    job(3, null),
    job(4, 1800),
  ];

  late SharedPreferences prefs;

  Future<void> open(
    WidgetTester tester, {
    bool shortestFirst = false,
    Map<String, Object> stored = const {},
    double scale = 1,
  }) async {
    SharedPreferences.setMockInitialValues(stored);
    prefs = await SharedPreferences.getInstance();
    await tester.pumpWidget(
      ProviderScope(
        retry: neverRetry,
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          serverSettingsOverride({'queue_shortest_first': shortestFirst}),
          queueProvider.overrideWith(() => FakeQueue(items())),
          noServerProfileOverride,
        ],
        child: plApp(const QueueScreen(), builder: textScaled(scale)),
      ),
    );
    await tester.pumpAndSettle();
  }

  /// The ids of the cards from the top, read off the screen.
  List<int> shown(WidgetTester tester) {
    final found = <(double, int)>[
      for (var id = 1; id <= 4; id++)
        if (find.text('job $id').evaluate().isNotEmpty)
          (tester.getTopLeft(find.text('job $id')).dy, id),
    ]..sort((a, b) => a.$1.compareTo(b.$1));
    return [for (final (_, id) in found) id];
  }

  /// The cards on screen are the top of [expected]: the list builds only what
  /// fits, and at large text that is not all four.
  void expectShown(WidgetTester tester, List<int> expected) {
    final now = shown(tester);
    expect(now.length, greaterThanOrEqualTo(2));
    expect(now, expected.take(now.length).toList());
  }

  Future<void> choose(WidgetTester tester, String entry) async {
    await tester.tap(byLogId('queue.sort'));
    await tester.pumpAndSettle();
    // The tag sits on the label inside the menu row, which the row's own
    // ink covers: the tap lands on the row, as a finger's does.
    await tester.tap(byLogId('queue.sort.$entry'), warnIfMissed: false);
    await tester.pumpAndSettle();
  }

  testWidgets('starts in the server order, with a handle on every card', (
    tester,
  ) async {
    await open(tester);

    expect(shown(tester), [1, 2, 3, 4]);
    expect(byLogId('queue.reorder'), findsNWidgets(4));
    expect(
      tester.widget<Badge>(find.byType(Badge)).isLabelVisible,
      isFalse,
      reason: 'the server order is no news',
    );
  });

  for (final scale in testTextScales) {
    testWidgets('print time puts the short jobs first and takes the handles '
        'away, at $scale text', (tester) async {
      await open(tester, scale: scale);

      await choose(tester, 'printTime');

      expectShown(tester, [2, 4, 1, 3]);
      expect(byLogId('queue.reorder'), findsNothing);
      expect(tester.widget<Badge>(find.byType(Badge)).isLabelVisible, isTrue);
      expect(prefs.getString('queue.pending_sort_by'), 'printTime');
    });
  }

  testWidgets('descending brings the longest up and keeps the unknown last', (
    tester,
  ) async {
    await open(tester);
    await choose(tester, 'printTime');

    await choose(tester, 'desc');

    expect(shown(tester), [1, 4, 2, 3]);
    expect(prefs.getBool('queue.pending_sort_asc'), isFalse);
  });

  testWidgets('going back to position gives the handles back', (tester) async {
    await open(tester);
    await choose(tester, 'printTime');

    await choose(tester, 'position');

    expect(shown(tester), [1, 2, 3, 4]);
    expect(byLogId('queue.reorder'), findsNWidgets(4));
  });

  testWidgets('position descending is a reading order, not a draggable one', (
    tester,
  ) async {
    await open(tester);

    await choose(tester, 'desc');

    expect(shown(tester), [4, 3, 2, 1]);
    expect(byLogId('queue.reorder'), findsNothing);
  });

  testWidgets('the choice is there the next time the app opens', (
    tester,
  ) async {
    await open(
      tester,
      stored: {
        'queue.pending_sort_by': 'printTime',
        'queue.pending_sort_asc': true,
      },
    );

    expect(shown(tester), [2, 4, 1, 3]);
  });

  testWidgets('a value nobody wrote reads as the server order', (tester) async {
    await open(tester, stored: {'queue.pending_sort_by': 'nonsense'});

    expect(shown(tester), [1, 2, 3, 4]);
    expect(byLogId('queue.reorder'), findsNWidgets(4));
  });

  group('with shortest job first on', () {
    testWidgets('the list is in the scheduler\'s order and cannot be dragged', (
      tester,
    ) async {
      await open(tester, shortestFirst: true);

      expect(shown(tester), [2, 4, 1, 3]);
      expect(byLogId('queue.reorder'), findsNothing);
    });

    testWidgets('the sort button says why it does nothing', (tester) async {
      await open(tester, shortestFirst: true);

      await tester.tap(byLogId('queue.sort'));
      await tester.pumpAndSettle();

      expect(find.text(pl.queueSortShortestFirst), findsOneWidget);
      expect(byLogId('queue.sort.printTime'), findsNothing);
    });

    testWidgets('a choice made earlier does not reorder the list', (
      tester,
    ) async {
      await open(
        tester,
        shortestFirst: true,
        stored: {
          'queue.pending_sort_by': 'name',
          'queue.pending_sort_asc': false,
        },
      );

      expect(shown(tester), [2, 4, 1, 3]);
    });
  });

  testWidgets('the History tab has its own sort and not this one', (
    tester,
  ) async {
    await open(tester);

    await tester.tap(find.text(pl.queueHistory));
    await tester.pumpAndSettle();

    expect(byLogId('queue.sort'), findsNothing);
  });
}
