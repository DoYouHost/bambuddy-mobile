import 'package:bambuddy_mobile/core/models/printer.dart';
import 'package:bambuddy_mobile/core/models/smart_plug.dart';
import 'package:bambuddy_mobile/core/theme/dash_theme.dart';
import 'package:bambuddy_mobile/features/dashboard/smart_plugs_providers.dart';
import 'package:bambuddy_mobile/features/dashboard/widgets/power_breakdown_sheet.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers.dart';

/// Plugs whose readings a test moves, as the poll does.
class _MovingPlugs extends SmartPlugsNotifier {
  static _MovingPlugs? current;

  @override
  SmartPlugsState build() {
    current = this;
    return _at(90, 10);
  }

  void put(double x1, double lamp) => state = _at(x1, lamp);

  /// Three groups: X1 (90 W), A1 (10 W) and the lamp, unassigned (50 W).
  void threeGroups() => state = _three(withA1: true);

  /// The same, after A1's plug went away: the lamp's group moves up one place.
  void dropA1() => state = _three(withA1: false);

  static SmartPlugsState _three({required bool withA1}) => SmartPlugsState(
    plugs: [
      const SmartPlug(id: 11, name: 'X1 plug', printerId: 1),
      if (withA1) const SmartPlug(id: 12, name: 'A1 plug', printerId: 2),
      const SmartPlug(id: 10, name: 'Lamp'),
    ],
    statuses: {11: _watts(90), if (withA1) 12: _watts(10), 10: _watts(50)},
  );

  static SmartPlugsState _at(double x1, double lamp) => SmartPlugsState(
    plugs: const [
      SmartPlug(id: 11, name: 'X1 plug', printerId: 1),
      SmartPlug(id: 10, name: 'Lamp'),
    ],
    statuses: {11: _watts(x1), 10: _watts(lamp)},
  );
}

class _FixedPlugs extends SmartPlugsNotifier {
  _FixedPlugs(this._state);
  final SmartPlugsState _state;
  @override
  SmartPlugsState build() => _state;
}

SmartPlugStatus _watts(double? w) => SmartPlugStatus(
  state: 'ON',
  energy: SmartPlugEnergy(power: w),
);

const _x1 = Printer(id: 1, name: 'X1 Carbon');
const _a1 = Printer(id: 2, name: 'A1 mini');

void main() {
  group('groupPlugsByPrinter', () {
    test('keeps the order printers are given in, unassigned last', () {
      final groups = groupPlugsByPrinter(
        const [
          SmartPlug(id: 10, name: 'Lamp'),
          SmartPlug(id: 11, name: 'X1 plug', printerId: 1),
          SmartPlug(id: 12, name: 'A1 plug', printerId: 2),
          SmartPlug(id: 13, name: 'X1 fan', printerId: 1),
        ],
        const [_x1, _a1],
      );
      expect(groups.map((g) => g.printer?.name), [
        'X1 Carbon',
        'A1 mini',
        null,
      ]);
      expect(groups[0].plugs.map((p) => p.id), [11, 13]);
      expect(groups.last.plugs.single.id, 10);
    });

    test('a plug for an unknown printer counts as unassigned', () {
      final groups = groupPlugsByPrinter(
        const [SmartPlug(id: 1, name: 'Orphan', printerId: 99)],
        const [_x1],
      );
      expect(groups.single.printer, isNull);
    });

    test('keeps disabled plugs', () {
      final groups = groupPlugsByPrinter(
        const [SmartPlug(id: 1, printerId: 1, enabled: false)],
        const [_x1],
      );
      expect(groups.single.plugs.single.id, 1);
    });

    test('no plugs, no groups', () {
      expect(groupPlugsByPrinter(const [], const [_x1]), isEmpty);
    });
  });

  testWidgets('sums a printer\'s plugs and lists them under it', (
    tester,
  ) async {
    await pumpPhone(
      tester,
      const Scaffold(body: PowerBreakdownSheet(printers: [_x1, _a1])),
      overrides: [
        smartPlugsProvider.overrideWith(
          () => _FixedPlugs(
            SmartPlugsState(
              plugs: const [
                SmartPlug(id: 11, name: 'X1 plug', printerId: 1),
                SmartPlug(id: 13, name: 'X1 fan', printerId: 1),
                SmartPlug(id: 12, name: 'A1 plug', printerId: 2),
                SmartPlug(id: 10, name: 'Lamp'),
              ],
              statuses: {
                11: _watts(90),
                13: _watts(5),
                12: _watts(null),
                10: _watts(2),
              },
            ),
          ),
        ),
      ],
    );

    expect(find.text('97\u00A0W'), findsOneWidget); // total
    expect(find.text('95\u00A0W'), findsOneWidget); // X1 group
    expect(find.text('X1 fan'), findsOneWidget);
    expect(find.text('90\u00A0W'), findsOneWidget); // X1 plug inside the group
    // A single plug is named but carries no watts of its own, and its silent
    // reading is a dash on the printer row.
    expect(find.text('A1 plug'), findsOneWidget);
    expect(find.text('—'), findsOneWidget);
    expect(find.bySemanticsLabel(pl.plugStateOn), findsNWidgets(4));
    // The bar has a run for X1 and the lamp, none for the silent A1 — in the
    // colours of their tiles (X1 first, A1 second, the lamp third).
    final runs = tester
        .widgetList<ColoredBox>(
          find.byWidgetPredicate(
            (w) => w is ColoredBox && seriesPalette.contains(w.color),
          ),
        )
        .map((b) => b.color);
    expect(runs, [seriesPalette[0], seriesPalette[2]]);
    // And they are drawn: a run with no height passed the colour check above.
    for (final run
        in find
            .byWidgetPredicate(
              (w) => w is ColoredBox && seriesPalette.contains(w.color),
            )
            .evaluate()) {
      expect(tester.getSize(find.byWidget(run.widget)).height, greaterThan(0));
    }
    expect(find.text('Lamp'), findsOneWidget);
  });

  group('when a reading changes', () {
    Future<void> pumpMoving(WidgetTester tester, {bool reduceMotion = false}) =>
        pumpPhone(
          tester,
          const Scaffold(body: PowerBreakdownSheet(printers: [_x1, _a1])),
          overrides: [smartPlugsProvider.overrideWith(_MovingPlugs.new)],
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(disableAnimations: reduceMotion),
            child: child!,
          ),
        );

    /// The width of the bar's run in [color] (the first tile's, the printer's).
    double run(WidgetTester tester, Color color) => tester
        .getSize(
          find.byWidgetPredicate((w) => w is ColoredBox && w.color == color),
        )
        .width;

    testWidgets('the bar glides to the new shares while the figures roll', (
      tester,
    ) async {
      await pumpMoving(tester);
      final before = run(tester, seriesPalette[0]);

      _MovingPlugs.current!.put(10, 10);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 150));
      final between = run(tester, seriesPalette[0]);
      expect(
        tester.widget<Text>(find.text('20\u00A0W')).textSpan,
        isA<TextSpan>(),
        reason: 'the total is rolling',
      );
      await tester.pumpAndSettle();
      final after = run(tester, seriesPalette[0]);

      expect(after, lessThan(before));
      expect(between, lessThan(before));
      expect(between, greaterThan(after));
    });

    testWidgets('a run that stops drawing shrinks away and one that starts '
        'grows from nothing', (tester) async {
      await pumpMoving(tester);
      final lamp = find.byWidgetPredicate(
        (w) => w is ColoredBox && w.color == seriesPalette[1],
      );
      expect(lamp, findsOneWidget);

      _MovingPlugs.current!.put(90, 0);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 150));
      expect(lamp, findsOneWidget, reason: 'still on its way out');
      await tester.pumpAndSettle();
      expect(lamp, findsNothing);

      _MovingPlugs.current!.put(90, 10);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 150));
      expect(lamp, findsOneWidget);
      final between = tester.getSize(lamp).width;
      await tester.pumpAndSettle();
      expect(between, lessThan(tester.getSize(lamp).width));
    });

    testWidgets('a group that is still there keeps its own run when another '
        'group goes away', (tester) async {
      await pumpMoving(tester);
      _MovingPlugs.current!.threeGroups();
      await tester.pumpAndSettle();
      // The lamp is the third group, then the second: it changes colour with
      // its place, and its watts must not move.
      double ratio() =>
          tester
              .getSize(
                find.byWidgetPredicate(
                  (w) => w is ColoredBox && w.color == seriesPalette[1],
                ),
              )
              .width /
          tester
              .getSize(
                find.byWidgetPredicate(
                  (w) => w is ColoredBox && w.color == seriesPalette[0],
                ),
              )
              .width;

      _MovingPlugs.current!.dropA1();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      expect(ratio(), closeTo(50 / 90, 0.05));
      await tester.pumpAndSettle();
      expect(ratio(), closeTo(50 / 90, 0.05));
    });

    testWidgets('the bar empties along with the power, not at its very end', (
      tester,
    ) async {
      await pumpMoving(tester);
      final track = tester.getSize(
        find.byWidgetPredicate(
          (w) => w is ColoredBox && w.color == seriesPalette[0],
        ),
      );
      final full = track.width;

      _MovingPlugs.current!.put(0, 0);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 150));
      final between = tester
          .getSize(
            find.byWidgetPredicate(
              (w) => w is ColoredBox && w.color == seriesPalette[0],
            ),
          )
          .width;

      // The shares do not change while the power goes, so the whole bar has
      // to narrow, not only its runs.
      expect(between, lessThan(full * 0.9));
      expect(between, greaterThan(0));
      await tester.pumpAndSettle();
      expect(
        find.byWidgetPredicate(
          (w) => w is ColoredBox && seriesPalette.contains(w.color),
        ),
        findsNothing,
      );
    });

    testWidgets('a bar that starts from nothing fills along with the power', (
      tester,
    ) async {
      await pumpMoving(tester);
      _MovingPlugs.current!.put(0, 0);
      await tester.pumpAndSettle();

      _MovingPlugs.current!.put(90, 10);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 150));
      final between = tester
          .getSize(
            find.byWidgetPredicate(
              (w) => w is ColoredBox && w.color == seriesPalette[0],
            ),
          )
          .width;
      await tester.pumpAndSettle();
      final full = tester
          .getSize(
            find.byWidgetPredicate(
              (w) => w is ColoredBox && w.color == seriesPalette[0],
            ),
          )
          .width;

      expect(between, lessThan(full * 0.9));
      expect(between, greaterThan(0), reason: 'already on its way');
    });

    testWidgets('a reading of a few hundredths of a watt still fills the bar '
        'along with the rest, not at the last moment', (tester) async {
      await pumpMoving(tester);
      _MovingPlugs.current!.put(0, 0);
      await tester.pumpAndSettle();

      _MovingPlugs.current!.put(0.06, 0);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 150));
      final run = find.byWidgetPredicate(
        (w) => w is ColoredBox && w.color == seriesPalette[0],
      );

      expect(run, findsOneWidget, reason: 'already on its way in');
      final between = tester.getSize(run).width;
      await tester.pumpAndSettle();
      final full = tester.getSize(run).width;
      expect(between, lessThan(full * 0.9));
      expect(between, greaterThan(0), reason: 'already on its way');
    });

    testWidgets('a bar that starts from nothing is full at once where '
        'animations are off', (tester) async {
      Finder run() => find.byWidgetPredicate(
        (w) => w is ColoredBox && w.color == seriesPalette[0],
      );

      await pumpMoving(tester, reduceMotion: true);
      final full = tester.getSize(run()).width;
      _MovingPlugs.current!.put(0, 0);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 1));
      expect(run(), findsNothing);

      _MovingPlugs.current!.put(90, 10);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 1));

      expect(tester.getSize(run()).width, closeTo(full, 0.5));
    });

    testWidgets('a reading that is not a number is no reading, not a crash', (
      tester,
    ) async {
      await pumpMoving(tester);

      _MovingPlugs.current!.put(double.nan, double.infinity);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 150));

      expect(tester.takeException(), isNull);
      expect(find.text('—'), findsWidgets);
      await tester.pumpAndSettle();
    });

    testWidgets('is instant where animations are off', (tester) async {
      await pumpMoving(tester, reduceMotion: true);

      _MovingPlugs.current!.put(10, 10);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 1));

      expect(
        run(tester, seriesPalette[0]),
        closeTo(run(tester, seriesPalette[1]), 1),
      );
      expect(tester.widget<Text>(find.text('20\u00A0W')).data, '20\u00A0W');
    });
  });
}
