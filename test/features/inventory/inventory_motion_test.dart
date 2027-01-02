import 'package:clock/clock.dart';
import 'package:bambuddy_mobile/core/models/inventory.dart';
import 'package:bambuddy_mobile/core/theme/dash_theme.dart';
import 'package:bambuddy_mobile/features/inventory/inventory_providers.dart';
import 'package:bambuddy_mobile/features/inventory/inventory_screen.dart';
import 'package:bambuddy_mobile/providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers.dart';

/// What the shelf does when something about it changes: the first screenful
/// rises, a filter dims the list and brings it back, a weight rolls its changed
/// digits, a colour (the card, the bar, the swatch) moves instead of switching,
/// and none of it where the system turned animations off.

/// The shelf, with a way to change it under the screen like a refresh does.
class _Shelf extends InventoryNotifier {
  _Shelf(this._first);

  final InventoryState _first;

  @override
  Future<InventoryState> build() async => _first;

  void put(InventoryState next) => state = AsyncData(next);

  // A tab back after 30 s asks to refresh; the fake has no server to ask.
  @override
  Future<void> refresh({bool askBackend = false}) async {}
}

/// A 1000 g spool with [left] grams on it, low below 20 %.
Spool _spool(int id, {double left = 800, String? rgba, String? brand}) => Spool(
  id: id,
  material: 'PLA',
  brand: brand ?? 'B$id',
  labelWeight: 1000,
  weightUsed: 1000 - left,
  rgba: rgba ?? '3A7D6BFF',
  lowStockThresholdPct: 20,
);

InventoryState _state(List<Spool> spools) => InventoryState(spools: spools);

/// The screen as a tab in the shell: the shelf is kept loaded by something
/// else (the sibling), the tab is built once that has happened ([mounted]) and
/// is either the one on screen or not ([shown]).
Widget _tab(
  InventoryState first, {
  required bool mounted,
  required bool shown,
  List<Override>? overrides,
}) => ProviderScope(
  retry: neverRetry,
  overrides:
      overrides ??
      [
        inertGroupSpoolsOverride,
        inventoryProvider.overrideWith(() => _Shelf(first)),
        noServerProfileOverride,
      ],
  child: plApp(
    Column(
      children: [
        Consumer(
          builder: (_, ref, _) {
            ref.watch(inventoryProvider);
            return const SizedBox.shrink();
          },
        ),
        if (mounted)
          Expanded(
            child: TickerMode(enabled: shown, child: const InventoryScreen()),
          ),
      ],
    ),
  ),
);

Widget _screen(
  InventoryState first, {
  bool reduceMotion = false,
  double textScale = 1,
}) => ProviderScope(
  retry: neverRetry,
  overrides: [
    inertGroupSpoolsOverride,
    inventoryProvider.overrideWith(() => _Shelf(first)),
    noServerProfileOverride,
  ],
  child: plApp(
    const InventoryScreen(),
    builder: (context, child) => MediaQuery(
      data: MediaQuery.of(context).copyWith(
        disableAnimations: reduceMotion,
        textScaler: TextScaler.linear(textScale),
      ),
      child: child!,
    ),
  ),
);

ProviderContainer _container(WidgetTester tester) =>
    ProviderScope.containerOf(tester.element(find.byType(InventoryScreen)));

_Shelf _shelf(WidgetTester tester) =>
    _container(tester).read(inventoryProvider.notifier) as _Shelf;

/// The opacity the list is drawn at: 1 when nothing is fading it.
double _listOpacity(WidgetTester tester) => tester
    .widget<SliverFadeTransition>(find.byType(SliverFadeTransition))
    .opacity
    .value;

/// A little way into an animation a change just started: one frame to rebuild
/// (an animation counts from the frame it begins in), then 150 ms of it.
Future<void> _partway(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 150));
}

void main() {
  group('the first screenful', () {
    // The tile draws an `Opacity` of its own (a dimmed swatch for an archived
    // spool, at full strength otherwise): only one below 1 is a rise.
    int fading(WidgetTester tester) => find
        .descendant(
          of: find.byType(DashRiseIn),
          matching: find.byWidgetPredicate(
            (w) => w is Opacity && w.opacity < 1,
          ),
        )
        .evaluate()
        .length;

    testWidgets('rises in and then leaves nothing around the tiles', (
      tester,
    ) async {
      usePhoneWindow(tester);
      await tester.pumpWidget(
        _screen(_state([for (var i = 1; i <= 3; i++) _spool(i)])),
      );
      await tester.pump(const Duration(milliseconds: 200));

      expect(fading(tester), greaterThan(0));
      await tester.pumpAndSettle();

      expect(fading(tester), 0);
      expect(find.text('B3 PLA'), findsOneWidget);
    });

    testWidgets('is not played where animations are off', (tester) async {
      usePhoneWindow(tester);
      await tester.pumpWidget(
        _screen(_state([_spool(1), _spool(2)]), reduceMotion: true),
      );
      await tester.pump();

      expect(find.text('B2 PLA'), findsOneWidget);
      expect(fading(tester), 0);
    });

    testWidgets('a spool that arrives after the window is simply there', (
      tester,
    ) async {
      usePhoneWindow(tester);
      await tester.pumpWidget(_screen(_state([_spool(1), _spool(2)])));
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 2));

      _shelf(tester).put(_state([_spool(1), _spool(2), _spool(3)]));
      await tester.pump();

      expect(find.text('B3 PLA'), findsOneWidget);
      expect(fading(tester), 0);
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
        // One set of overrides, so the shelf is not read again at each switch:
        // the tab stays mounted with its rows, as in the shell.
        final shelf = _state([_spool(1), _spool(2), _spool(3)]);
        final overrides = [
          inertGroupSpoolsOverride,
          inventoryProvider.overrideWith(() => _Shelf(shelf)),
          noServerProfileOverride,
        ];
        Future<void> show(bool shown) => withClock(
          Clock(() => now),
          () => tester.pumpWidget(
            _tab(shelf, mounted: true, shown: shown, overrides: overrides),
          ),
        );
        // The shelf is loaded before the tab is built, as in the shell.
        await tester.pumpWidget(
          _tab(shelf, mounted: false, shown: false, overrides: overrides),
        );
        await tester.pumpAndSettle();
        await show(true);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));
        expect(fading(tester), greaterThan(0), reason: 'the first entrance');
        await tester.pumpAndSettle();
        await tester.pump(const Duration(seconds: 2));
        expect(fading(tester), 0);

        await show(false);
        now = now.add(away);
        await show(true);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));

        expect(fading(tester), replays ? greaterThan(0) : 0);
        await tester.pumpAndSettle();
        expect(fading(tester), 0);
      });
    }

    testWidgets('a tab built hidden with its shelf opens the window when it is '
        'shown, not while it waits', (tester) async {
      usePhoneWindow(tester);
      final two = _state([_spool(1), _spool(2)]);
      // The shelf is already loaded when the hidden tab is first built.
      await tester.pumpWidget(_tab(two, mounted: false, shown: false));
      await tester.pumpAndSettle();
      await tester.pumpWidget(_tab(two, mounted: true, shown: false));
      await tester.pump(const Duration(seconds: 2));
      await tester.pumpWidget(_tab(two, mounted: true, shown: true));
      await tester.pumpAndSettle();

      _shelf(tester).put(_state([_spool(1), _spool(2), _spool(3)]));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      expect(
        fading(tester),
        greaterThan(0),
        reason: 'the window was shut by a timer that ran while hidden',
      );
      await tester.pumpAndSettle();
    });

    testWidgets('a tile that scrolls into view after the window is simply '
        'there', (tester) async {
      usePhoneWindow(tester);
      await tester.pumpWidget(
        _screen(_state([for (var i = 1; i <= 30; i++) _spool(i)])),
      );
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 2));

      await tester.drag(find.byType(Scrollable).first, const Offset(0, -9000));
      await tester.pump();

      expect(find.text('B30 PLA'), findsOneWidget);
      expect(fading(tester), 0);
    });

    testWidgets('a filter inside the window lets a tile that moves up go on '
        'rising instead of starting over', (tester) async {
      usePhoneWindow(tester);
      await tester.pumpWidget(
        _screen(_state([_spool(1), _spool(2, left: 50), _spool(3)])),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      double rising(int id) => tester
          .widget<Opacity>(
            find
                .descendant(
                  of: find.byKey(ValueKey('spool_row_$id')),
                  matching: find.byType(Opacity),
                )
                .first,
          )
          .opacity;
      final before = rising(2);
      expect(before, inExclusiveRange(0, 1));

      _container(tester).read(inventoryFiltersProvider.notifier).state =
          const InventoryFilters(lowStockOnly: true);
      await tester.pump(const Duration(milliseconds: 16));

      expect(rising(2), greaterThanOrEqualTo(before));
      await tester.pumpAndSettle();
    });

    testWidgets('picking a spool keeps every tile built, so none rises '
        'again', (tester) async {
      usePhoneWindow(tester);
      await tester.pumpWidget(_screen(_state([_spool(1), _spool(2)])));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      Element rise(int id) =>
          tester.element(find.byKey(ValueKey('spool_row_$id')));
      final before = rise(2);

      await tester.longPress(find.text('B1 PLA'));
      await tester.pump();

      expect(rise(2), same(before));
      await tester.pumpAndSettle();
    });
  });

  group('a change of filter', () {
    final shelf = _state([_spool(1), _spool(2, left: 50), _spool(3)]);

    testWidgets('does not dim the list the first time it is drawn', (
      tester,
    ) async {
      usePhoneWindow(tester);
      await tester.pumpWidget(_screen(shelf));
      await tester.pump();

      expect(_listOpacity(tester), 1);
    });

    testWidgets('dims the list and settles back to full', (tester) async {
      usePhoneWindow(tester);
      await tester.pumpWidget(_screen(shelf));
      await tester.pumpAndSettle();

      _container(tester).read(inventoryFiltersProvider.notifier).state =
          const InventoryFilters(lowStockOnly: true);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      expect(_listOpacity(tester), lessThan(1));
      expect(find.text('B1 PLA'), findsNothing, reason: 'rows leave at once');

      await tester.pumpAndSettle();
      expect(_listOpacity(tester), 1);
      expect(find.text('B2 PLA'), findsOneWidget);
    });

    testWidgets('also plays for the sort order', (tester) async {
      usePhoneWindow(tester);
      await tester.pumpWidget(_screen(shelf));
      await tester.pumpAndSettle();

      _container(tester).read(inventoryFiltersProvider.notifier).state =
          const InventoryFilters(sort: InventorySort.usage);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      expect(_listOpacity(tester), lessThan(1));
      await tester.pumpAndSettle();
    });

    testWidgets('plays for the direction of a sort that has one', (
      tester,
    ) async {
      usePhoneWindow(tester);
      await tester.pumpWidget(_screen(shelf));
      await tester.pumpAndSettle();
      final filters = _container(
        tester,
      ).read(inventoryFiltersProvider.notifier);
      filters.state = const InventoryFilters(sort: InventorySort.usage);
      await tester.pumpAndSettle();

      filters.state = const InventoryFilters(
        sort: InventorySort.usage,
        descending: false,
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      expect(_listOpacity(tester), lessThan(1));
      await tester.pumpAndSettle();
    });

    testWidgets('does not play for the direction of the standard order, which '
        'has none', (tester) async {
      usePhoneWindow(tester);
      await tester.pumpWidget(_screen(shelf));
      await tester.pumpAndSettle();

      _container(tester).read(inventoryFiltersProvider.notifier).state =
          const InventoryFilters(descending: false);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      expect(_listOpacity(tester), 1);
    });

    testWidgets('tells {"A,B"} from {"A", "B"}', (tester) async {
      usePhoneWindow(tester);
      await tester.pumpWidget(_screen(shelf));
      await tester.pumpAndSettle();
      final filters = _container(
        tester,
      ).read(inventoryFiltersProvider.notifier);
      filters.state = const InventoryFilters(brands: {'A,B'});
      await tester.pumpAndSettle();

      filters.state = const InventoryFilters(brands: {'A', 'B'});
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      expect(_listOpacity(tester), lessThan(1));
      await tester.pumpAndSettle();
    });

    testWidgets('does not play for typing in the search field', (tester) async {
      usePhoneWindow(tester);
      await tester.pumpWidget(_screen(shelf));
      await tester.pumpAndSettle();

      _container(tester).read(inventoryQueryProvider.notifier).state = 'B2';
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      expect(_listOpacity(tester), 1);
      expect(find.text('B1 PLA'), findsNothing);
    });

    testWidgets('does not play for the same filters set again', (tester) async {
      usePhoneWindow(tester);
      await tester.pumpWidget(_screen(shelf));
      await tester.pumpAndSettle();

      _container(tester).read(inventoryFiltersProvider.notifier).state =
          const InventoryFilters();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      expect(_listOpacity(tester), 1);
    });

    testWidgets('is not played where animations are off', (tester) async {
      usePhoneWindow(tester);
      await tester.pumpWidget(_screen(shelf, reduceMotion: true));
      await tester.pumpAndSettle();

      _container(tester).read(inventoryFiltersProvider.notifier).state =
          const InventoryFilters(lowStockOnly: true);
      await tester.pump();

      expect(_listOpacity(tester), 1);
      expect(find.text('B2 PLA'), findsOneWidget);
    });

    testWidgets('a filter that matches nothing still fades in its message', (
      tester,
    ) async {
      usePhoneWindow(tester);
      await tester.pumpWidget(_screen(_state([_spool(1)])));
      await tester.pumpAndSettle();

      _container(tester).read(inventoryFiltersProvider.notifier).state =
          const InventoryFilters(lowStockOnly: true);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      expect(_listOpacity(tester), lessThan(1));
      await tester.pumpAndSettle();
      expect(find.text(pl.inventoryNoMatches), findsOneWidget);
    });
  });

  group('the weight', () {
    // The tile's weight, as the one rolling text it is.
    Text weight(WidgetTester tester, String grams) => tester.widget<Text>(
      find.text('#1 · ${pl.inventoryRemaining(grams)} / 1000g'),
    );

    testWidgets('rolls only the digits that changed, and settles to a plain '
        'text', (tester) async {
      usePhoneWindow(tester);
      await tester.pumpWidget(_screen(_state([_spool(1, left: 842)])));
      await tester.pumpAndSettle();
      expect(weight(tester, '842').textSpan, isNull);

      _shelf(tester).put(_state([_spool(1, left: 802)]));
      await _partway(tester);

      expect(weight(tester, '802').textSpan, isA<TextSpan>());
      await tester.pumpAndSettle();
      expect(weight(tester, '802').data, isNotNull);
    });

    testWidgets('is a plain text where animations are off', (tester) async {
      usePhoneWindow(tester);
      await tester.pumpWidget(
        _screen(_state([_spool(1, left: 842)]), reduceMotion: true),
      );
      await tester.pumpAndSettle();

      _shelf(tester).put(_state([_spool(1, left: 802)]));
      await _partway(tester);

      expect(weight(tester, '802').textSpan, isNull);
    });

    for (final scale in testTextScales) {
      testWidgets('fits its line mid-roll at $scale text', (tester) async {
        usePhoneWindow(tester);
        await tester.pumpWidget(
          ProviderScope(
            retry: neverRetry,
            overrides: [
              inertGroupSpoolsOverride,
              inventoryProvider.overrideWith(
                () => _Shelf(_state([_spool(1, left: 1000)])),
              ),
              noServerProfileOverride,
            ],
            child: plApp(const InventoryScreen(), builder: textScaled(scale)),
          ),
        );
        await tester.pumpAndSettle();

        _shelf(tester).put(_state([_spool(1, left: 99)]));
        await _partway(tester);

        expect(tester.takeException(), isNull);
        await tester.pumpAndSettle();
      });
    }
  });

  group('crossing the low-stock line', () {
    // The tile's card: the decoration the tile paints right now, which an
    // `AnimatedContainer` does not say in its own fields.
    Color cardColour(WidgetTester tester) {
      final card = find.ancestor(
        of: find.text('B1 PLA'),
        matching: find.byType(AnimatedContainer),
      );
      final box = find.descendant(
        of: card.first,
        matching: find.byType(DecoratedBox),
      );
      return ((tester.widget<DecoratedBox>(box.first)).decoration
                  as BoxDecoration)
              .color ??
          Colors.transparent;
    }

    Color barColour(WidgetTester tester) => tester
        .widget<LinearProgressIndicator>(find.byType(LinearProgressIndicator))
        .color!;

    testWidgets('the card and the bar change colour gradually', (tester) async {
      usePhoneWindow(tester);
      await tester.pumpWidget(_screen(_state([_spool(1, left: 800)])));
      await tester.pumpAndSettle();
      final calmCard = cardColour(tester);
      final calmBar = barColour(tester);

      _shelf(tester).put(_state([_spool(1, left: 50)]));
      await _partway(tester);

      expect(cardColour(tester), isNot(calmCard));
      expect(barColour(tester), isNot(calmBar));
      final midCard = cardColour(tester);
      final midBar = barColour(tester);

      await tester.pumpAndSettle();
      expect(cardColour(tester), isNot(midCard));
      expect(barColour(tester), isNot(midBar));
      expect(find.text(pl.inventoryLowStock.toUpperCase()), findsOneWidget);
    });

    testWidgets('the card and the bar change at once where animations are '
        'off', (tester) async {
      usePhoneWindow(tester);
      await tester.pumpWidget(
        _screen(_state([_spool(1, left: 800)]), reduceMotion: true),
      );
      await tester.pumpAndSettle();
      final calmCard = cardColour(tester);
      final calmBar = barColour(tester);

      _shelf(tester).put(_state([_spool(1, left: 50)]));
      await tester.pump();
      final card = cardColour(tester);
      final bar = barColour(tester);

      // Changed, and already where it ends up.
      expect(card, isNot(calmCard));
      expect(bar, isNot(calmBar));
      await tester.pumpAndSettle();
      expect(cardColour(tester), card);
      expect(barColour(tester), bar);
    });

    // The room the badge takes in the title row.
    double room(WidgetTester tester) =>
        tester.getSize(find.byKey(const ValueKey('low_badge_room'))).width;

    testWidgets('the badge makes room for itself over a tint, not in one '
        'frame', (tester) async {
      usePhoneWindow(tester);
      await tester.pumpWidget(_screen(_state([_spool(1, left: 800)])));
      await tester.pumpAndSettle();
      expect(room(tester), 0);

      _shelf(tester).put(_state([_spool(1, left: 50)]));
      await _partway(tester);

      final mid = room(tester);
      expect(mid, greaterThan(0));
      await tester.pumpAndSettle();
      expect(room(tester), greaterThan(mid), reason: 'still growing at 150 ms');
    });

    testWidgets('the badge gives the room back while it fades, not after '
        'it', (tester) async {
      usePhoneWindow(tester);
      await tester.pumpWidget(_screen(_state([_spool(1, left: 50)])));
      await tester.pumpAndSettle();
      final full = room(tester);
      expect(full, greaterThan(0));

      _shelf(tester).put(_state([_spool(1, left: 800)]));
      await _partway(tester);

      // Fading and closing together: already narrower at 150 ms.
      expect(room(tester), lessThan(full));
      expect(room(tester), greaterThan(0));
      await tester.pumpAndSettle();
      expect(room(tester), 0);
      expect(find.text(pl.inventoryLowStock.toUpperCase()), findsNothing);
    });

    for (final low in [true, false]) {
      testWidgets('the badge comes and goes at once where animations are off '
          '(${low ? 'in' : 'out'})', (tester) async {
        usePhoneWindow(tester);
        await tester.pumpWidget(
          _screen(
            _state([_spool(1, left: low ? 800 : 50)]),
            reduceMotion: true,
          ),
        );
        await tester.pumpAndSettle();

        _shelf(tester).put(_state([_spool(1, left: low ? 50 : 800)]));
        await tester.pump();
        await tester.pump();

        expect(
          find.text(pl.inventoryLowStock.toUpperCase()),
          low ? findsOneWidget : findsNothing,
        );
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('at large text the badge opens a line gradually, and the tile '
        'does not jump', (tester) async {
      tester.view.physicalSize = const Size(320, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        _screen(_state([_spool(1, left: 700)]), textScale: testTextScales.last),
      );
      await tester.pumpAndSettle();
      final tile = find.byKey(const ValueKey('spool_row_1'));
      final calm = tester.getSize(tile).height;

      _shelf(tester).put(_state([_spool(1, left: 50)]));
      await _partway(tester);
      final mid = tester.getSize(tile).height;
      final badgeTop = tester
          .getTopLeft(find.text(pl.inventoryLowStock.toUpperCase()))
          .dy;
      await tester.pumpAndSettle();
      final low = tester.getSize(tile).height;
      final settledTop = tester
          .getTopLeft(find.text(pl.inventoryLowStock.toUpperCase()))
          .dy;

      expect(mid, greaterThan(calm));
      expect(mid, lessThan(low), reason: 'still opening at 150 ms');
      expect(
        badgeTop,
        closeTo(settledTop, 0.5),
        reason: 'opens downward from its top edge, not out from its middle',
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('a tile that is low from the first frame is drawn low, with no '
        'transition', (tester) async {
      usePhoneWindow(tester);
      await tester.pumpWidget(_screen(_state([_spool(1, left: 50)])));
      await tester.pumpAndSettle();
      final settled = cardColour(tester);
      final bar = barColour(tester);

      // Mounted afresh, not updated in place: the first frame of a new tile.
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpWidget(_screen(_state([_spool(1, left: 50)])));
      await tester.pump();

      expect(cardColour(tester), settled);
      expect(barColour(tester), bar);
      expect(find.text(pl.inventoryLowStock.toUpperCase()), findsOneWidget);
    });
  });

  group('the swatch', () {
    Color swatchColour(WidgetTester tester) {
      final box = find.descendant(
        of: find.byType(SpoolSwatch),
        matching: find.byType(DecoratedBox),
      );
      return ((tester.widget<DecoratedBox>(box.first)).decoration
                  as BoxDecoration)
              .color ??
          Colors.transparent;
    }

    testWidgets('moves from one colour to the other', (tester) async {
      usePhoneWindow(tester);
      await tester.pumpWidget(_screen(_state([_spool(1, rgba: 'E07B39FF')])));
      await tester.pumpAndSettle();
      const before = Color(0xFFE07B39);
      expect(swatchColour(tester), before);

      _shelf(tester).put(_state([_spool(1, rgba: '3B6FB6FF')]));
      await _partway(tester);

      expect(swatchColour(tester), isNot(before));
      expect(swatchColour(tester), isNot(const Color(0xFF3B6FB6)));
      await tester.pumpAndSettle();
      expect(swatchColour(tester), const Color(0xFF3B6FB6));
    });

    testWidgets('changes at once where animations are off', (tester) async {
      usePhoneWindow(tester);
      await tester.pumpWidget(
        _screen(_state([_spool(1, rgba: 'E07B39FF')]), reduceMotion: true),
      );
      await tester.pumpAndSettle();

      _shelf(tester).put(_state([_spool(1, rgba: '3B6FB6FF')]));
      await tester.pump();
      await tester.pump();

      expect(swatchColour(tester), const Color(0xFF3B6FB6));
    });

    testWidgets('one that is not asked to animate changes at once, as in a '
        'list whose rows are matched by place', (tester) async {
      Widget swatch(String rgba) => plApp(
        Align(
          alignment: Alignment.topLeft,
          child: SpoolSwatch(rgba: rgba),
        ),
      );
      await tester.pumpWidget(swatch('E07B39FF'));
      await tester.pumpAndSettle();

      await tester.pumpWidget(swatch('3B6FB6FF'));
      await tester.pump();

      expect(swatchColour(tester), const Color(0xFF3B6FB6));
    });

    testWidgets('is shown as it is the first time', (tester) async {
      usePhoneWindow(tester);
      await tester.pumpWidget(_screen(_state([_spool(1, rgba: '3B6FB6FF')])));
      await tester.pump();

      expect(swatchColour(tester), const Color(0xFF3B6FB6));
    });
  });

  group('the figures above the shelf', () {
    testWidgets('roll the count when a filter changes it', (tester) async {
      usePhoneWindow(tester);
      await tester.pumpWidget(
        _screen(_state([for (var i = 1; i <= 12; i++) _spool(i)])),
      );
      await tester.pumpAndSettle();
      Text count(String text) => tester.widget<Text>(find.text(text));
      expect(count(pl.inventorySpoolCount(12)).textSpan, isNull);

      _container(tester).read(inventoryQueryProvider.notifier).state = 'B1';
      await _partway(tester);

      // B1, B10, B11, B12.
      expect(count(pl.inventorySpoolCount(4)).textSpan, isA<TextSpan>());
      await tester.pumpAndSettle();
    });
  });
}
