import 'package:bambuddy_mobile/features/wall/wall_rows.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

const _rowHeight = 40.0;

void main() {
  late ValueNotifier<List<int>> items;

  Future<void> pumpRows(WidgetTester tester, List<int> first, {Widget? empty}) {
    items = ValueNotifier(first);
    addTearDown(items.dispose);
    return tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ValueListenableBuilder<List<int>>(
            valueListenable: items,
            builder: (_, list, _) => SingleChildScrollView(
              child: WallRows<int>(
                items: list,
                idOf: (i) => i,
                empty: empty,
                builder: (i) =>
                    SizedBox(height: _rowHeight, child: Text('row $i')),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Finder room(int i) => find
      .ancestor(of: find.text('row $i'), matching: find.byType(SizeTransition))
      .first;

  double height(WidgetTester tester, int i) => tester.getSize(room(i)).height;

  double shown(WidgetTester tester, int i) => tester
      .widget<FadeTransition>(
        find
            .ancestor(
              of: find.text('row $i'),
              matching: find.byType(FadeTransition),
            )
            .first,
      )
      .opacity
      .value;

  Future<void> change(WidgetTester tester, List<int> next) async {
    items.value = next;
    await tester.pump();
  }

  testWidgets('the rows a list starts with are there at once', (tester) async {
    await pumpRows(tester, [1, 2]);

    expect(height(tester, 1), _rowHeight);
    expect(shown(tester, 2), 1);
  });

  testWidgets('a row that arrives opens its room and fades in', (tester) async {
    await pumpRows(tester, [1]);

    await change(tester, [1, 2]);
    await tester.pump(const Duration(milliseconds: 100));
    expect(height(tester, 2), inExclusiveRange(0, _rowHeight));
    expect(shown(tester, 2), inExclusiveRange(0, 1));
    expect(
      height(tester, 1),
      _rowHeight,
      reason: 'the others stay as they are',
    );

    await tester.pumpAndSettle();
    expect(height(tester, 2), _rowHeight);
    expect(shown(tester, 2), 1);
  });

  testWidgets('a row that leaves fades out and closes its room, then goes', (
    tester,
  ) async {
    await pumpRows(tester, [1, 2, 3]);

    await change(tester, [1, 3]);
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('row 2'), findsOneWidget, reason: 'still closing');
    expect(height(tester, 2), inExclusiveRange(0, _rowHeight));
    expect(shown(tester, 2), lessThan(1));

    await tester.pumpAndSettle();
    expect(find.text('row 2'), findsNothing);
    expect(
      tester.getTopLeft(find.text('row 3')).dy,
      tester.getTopLeft(find.text('row 1')).dy + _rowHeight,
      reason: 'the room is closed',
    );
  });

  testWidgets('a closing row keeps its place among the others', (tester) async {
    await pumpRows(tester, [1, 2, 3]);

    await change(tester, [1, 3, 4]);
    await tester.pump(const Duration(milliseconds: 50));

    double top(int i) => tester.getTopLeft(find.text('row $i')).dy;
    expect(top(1), lessThan(top(2)));
    expect(top(2), lessThan(top(3)));
    await tester.pumpAndSettle();
  });

  testWidgets('a row that comes back while it is closing stays', (
    tester,
  ) async {
    await pumpRows(tester, [1, 2]);

    await change(tester, [1]);
    await tester.pump(const Duration(milliseconds: 100));
    await change(tester, [1, 2]);
    await tester.pumpAndSettle();

    expect(find.text('row 2'), findsOneWidget);
    expect(height(tester, 2), _rowHeight);
    expect(shown(tester, 2), 1);
  });

  testWidgets('a reordered list is just reordered', (tester) async {
    await pumpRows(tester, [1, 2, 3]);

    await change(tester, [3, 1, 2]);
    await tester.pump(const Duration(milliseconds: 100));

    double top(int i) => tester.getTopLeft(find.text('row $i')).dy;
    expect(top(3), lessThan(top(1)));
    expect(top(1), lessThan(top(2)));
    expect(height(tester, 3), _rowHeight, reason: 'not opened again');
  });

  testWidgets('two rows with the same id are both drawn, not a crash', (
    tester,
  ) async {
    await pumpRows(tester, [1, 1, 2]);
    expect(find.text('row 1'), findsNWidgets(2));

    await change(tester, [1, 2]);
    await tester.pumpAndSettle();
    expect(find.text('row 1'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('an id that looks like a made-up one does not clash with it', (
    tester,
  ) async {
    items = ValueNotifier(<int>[]);
    addTearDown(items.dispose);
    // Rows 0 and 1 share an id; the third has the id the second would be given.
    final ids = <Object>['x', 'x', ('x', 1)];
    await tester.pumpWidget(
      MaterialApp(
        home: WallRows<int>(
          items: const [0, 1, 2],
          idOf: (i) => ids[i],
          builder: (i) => Text('row $i'),
        ),
      ),
    );

    expect(tester.takeException(), isNull);
    expect(find.byType(Text), findsNWidgets(3));
  });

  group('the empty note', () {
    testWidgets('waits for the last row to close, and goes when one comes', (
      tester,
    ) async {
      await pumpRows(tester, [1], empty: const Text('nothing'));
      expect(find.text('nothing'), findsNothing);

      await change(tester, []);
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.text('row 1'), findsOneWidget);
      expect(find.text('nothing'), findsNothing, reason: 'still closing');

      await tester.pumpAndSettle();
      expect(find.text('nothing'), findsOneWidget);

      await change(tester, [1]);
      expect(find.text('nothing'), findsNothing);
      await tester.pumpAndSettle();
    });

    testWidgets('is there from the start for a list that starts empty', (
      tester,
    ) async {
      await pumpRows(tester, [], empty: const Text('nothing'));

      expect(find.text('nothing'), findsOneWidget);
    });
  });

  group('with animations off', () {
    testWidgets('a row appears and goes at once', (tester) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      await pumpRows(tester, [1]);

      await change(tester, [1, 2]);
      expect(height(tester, 2), _rowHeight);
      expect(shown(tester, 2), 1);

      await change(tester, [1]);
      expect(find.text('row 2'), findsNothing);
    });
  });
}
