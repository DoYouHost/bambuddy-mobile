import 'package:clock/clock.dart';
import 'package:bambuddy_mobile/core/models/archive.dart';
import 'package:bambuddy_mobile/core/models/no_3mf_warning.dart';
import 'package:bambuddy_mobile/features/archive/archive_providers.dart';
import 'package:bambuddy_mobile/features/archive/archive_screen.dart';
import 'package:bambuddy_mobile/core/theme/dash_theme.dart';
import 'package:bambuddy_mobile/providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../helpers.dart';

/// What the archive list does when something about it changes: the first
/// screenful rises in, a filter fades the list back in, and none of it where the
/// system turned animations off.
late SharedPreferences _prefs;

Archive _archive(int id, {bool favorite = false}) => Archive(
  id: id,
  filename: 'part_$id.gcode.3mf',
  status: 'completed',
  printName: 'Part $id',
  isFavorite: favorite,
);

/// The list, with a way to change it under the screen like a refresh does.
class _Archives extends ArchiveNotifier {
  _Archives(this._items);

  final List<Archive> _items;

  @override
  Future<List<Archive>> build() async => _items;

  void setAll(List<Archive> items) => state = AsyncData(items);

  // A tab back after 30 s asks to refresh; the fake has no server to ask.
  @override
  Future<void> refresh() async {}
}

List<Override> _overrides(List<Archive> items) => [
  archiveProvider.overrideWith(() => _Archives(items)),
  no3mfWarningProvider.overrideWith((ref) async => No3mfWarning.none),
  sharedPreferencesProvider.overrideWithValue(_prefs),
  noServerProfileOverride,
];

/// The screen as a tab in the shell: the list is kept loaded by something
/// else (the sibling), the tab is built once that has happened ([mounted]) and
/// is either the one on screen or not ([shown]).
Widget _tab(
  List<Archive> items, {
  required bool mounted,
  required bool shown,
  List<Override>? overrides,
}) => ProviderScope(
  retry: neverRetry,
  overrides: overrides ?? _overrides(items),
  child: plApp(
    Column(
      children: [
        Consumer(
          builder: (_, ref, _) {
            ref.watch(archiveProvider);
            return const SizedBox.shrink();
          },
        ),
        if (mounted)
          Expanded(
            child: TickerMode(enabled: shown, child: const ArchiveScreen()),
          ),
      ],
    ),
  ),
);

Widget _screen(List<Archive> items, {bool reduceMotion = false}) =>
    ProviderScope(
      retry: neverRetry,
      overrides: _overrides(items),
      child: plApp(
        const ArchiveScreen(),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(disableAnimations: reduceMotion),
          child: child!,
        ),
      ),
    );

ProviderContainer _container(WidgetTester tester) =>
    ProviderScope.containerOf(tester.element(find.byType(ArchiveScreen)));

/// The opacity the list is drawn at: 1 when nothing is fading it.
double _listOpacity(WidgetTester tester) => tester
    .widget<SliverFadeTransition>(find.byType(SliverFadeTransition))
    .opacity
    .value;

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    _prefs = await SharedPreferences.getInstance();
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
      await tester.pumpWidget(
        _screen([for (var i = 1; i <= 3; i++) _archive(i)]),
      );
      await tester.pump(const Duration(milliseconds: 200));

      expect(fading(tester), greaterThan(0));
      await tester.pumpAndSettle();

      expect(fading(tester), 0);
      expect(find.text('Part 3'), findsOneWidget);
    });

    testWidgets('is not played where animations are off', (tester) async {
      usePhoneWindow(tester);
      await tester.pumpWidget(
        _screen([_archive(1), _archive(2)], reduceMotion: true),
      );
      await tester.pump();

      expect(find.text('Part 2'), findsOneWidget);
      expect(fading(tester), 0);
    });

    testWidgets('a print that arrives after the window is simply there', (
      tester,
    ) async {
      usePhoneWindow(tester);
      await tester.pumpWidget(_screen([_archive(1), _archive(2)]));
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 2));

      // A refresh brings one more.
      (_container(tester).read(archiveProvider.notifier) as _Archives).setAll([
        _archive(1),
        _archive(2),
        _archive(3),
      ]);
      await tester.pump();

      expect(find.text('Part 3'), findsOneWidget);
      expect(fading(tester), 0);
    });

    testWidgets('a tab built hidden with its list opens the window when it is '
        'shown, not while it waits', (tester) async {
      usePhoneWindow(tester);
      final two = [_archive(1), _archive(2)];
      // The list is already loaded when the hidden tab is first built.
      await tester.pumpWidget(_tab(two, mounted: false, shown: false));
      await tester.pumpAndSettle();
      await tester.pumpWidget(_tab(two, mounted: true, shown: false));
      await tester.pump(const Duration(seconds: 2));
      await tester.pumpWidget(_tab(two, mounted: true, shown: true));
      await tester.pumpAndSettle();

      (_container(tester).read(archiveProvider.notifier) as _Archives).setAll([
        ...two,
        _archive(3),
      ]);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      expect(
        fading(tester),
        greaterThan(0),
        reason: 'the window was shut by a timer that ran while hidden',
      );
      await tester.pumpAndSettle();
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
        // One set of overrides, so the list is not read again at each switch:
        // the tab stays mounted with its rows, as in the shell.
        final items = [for (var i = 1; i <= 3; i++) _archive(i)];
        final overrides = _overrides(items);
        Future<void> show(bool shown) => withClock(
          Clock(() => now),
          () => tester.pumpWidget(
            _tab(items, mounted: true, shown: shown, overrides: overrides),
          ),
        );
        // The list is loaded before the tab is built, as in the shell.
        await tester.pumpWidget(
          _tab(items, mounted: false, shown: false, overrides: overrides),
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

    testWidgets('a card that scrolls into view after the window is simply '
        'there', (tester) async {
      usePhoneWindow(tester);
      await tester.pumpWidget(
        _screen([for (var i = 1; i <= 30; i++) _archive(i)]),
      );
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 2));

      await tester.drag(find.byType(Scrollable).first, const Offset(0, -6000));
      await tester.pump();

      expect(find.text('Part 30'), findsOneWidget);
      expect(fading(tester), 0);
    });

    testWidgets('a filter applied inside the window leaves nothing '
        'half-faded', (tester) async {
      usePhoneWindow(tester);
      await tester.pumpWidget(
        _screen([_archive(1), _archive(2, favorite: true), _archive(3)]),
      );
      await tester.pump(const Duration(milliseconds: 100));

      _container(tester).read(archiveFiltersProvider.notifier).state =
          const ArchiveFilters(favoritesOnly: true);
      await tester.pumpAndSettle();

      // Only the favourite is left, and nothing is stuck half-faded.
      expect(find.text('Part 2'), findsOneWidget);
      expect(find.text('Part 1'), findsNothing);
      expect(fading(tester), 0);
    });
  });

  group('inside the entrance window', () {
    // The opacity DashRiseIn draws the card of archive [id] at.
    double rising(WidgetTester tester, int id) => tester
        .widget<Opacity>(
          find
              .descendant(
                of: find.byKey(ValueKey('archive_row_$id')),
                matching: find.byType(Opacity),
              )
              .first,
        )
        .opacity;

    testWidgets('a card swiped while it rises keeps its swipe when the rise '
        'ends', (tester) async {
      usePhoneWindow(tester);
      await tester.pumpWidget(_screen([_archive(1), _archive(2)]));
      await tester.pump(const Duration(milliseconds: 100));

      final held = await tester.startGesture(
        tester.getCenter(find.text('Part 1')),
      );
      await held.moveBy(const Offset(-60, 0));
      await held.moveBy(const Offset(-60, 0));
      await tester.pump();
      final swiped = tester.getTopLeft(find.text('Part 1')).dx;

      // Past the longest rise (a staggered card's delay and its 500 ms).
      await tester.pump(const Duration(milliseconds: 1200));

      expect(tester.getTopLeft(find.text('Part 1')).dx, swiped);
      await held.up();
      await tester.pumpAndSettle();
    });

    testWidgets('a filter that moves a card up lets it go on rising instead '
        'of starting over', (tester) async {
      usePhoneWindow(tester);
      await tester.pumpWidget(
        _screen([_archive(1), _archive(2, favorite: true), _archive(3)]),
      );
      // One frame to build (an animation counts from the frame it starts in),
      // then 300 ms of it.
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      final before = rising(tester, 2);
      expect(before, inExclusiveRange(0, 1));

      _container(tester).read(archiveFiltersProvider.notifier).state =
          const ArchiveFilters(favoritesOnly: true);
      await tester.pump(const Duration(milliseconds: 16));

      expect(rising(tester, 2), greaterThanOrEqualTo(before));
      await tester.pumpAndSettle();
    });
  });

  group('multi-selecting', () {
    testWidgets('starting a selection keeps every row built, so none rises '
        'again', (tester) async {
      usePhoneWindow(tester);
      await tester.pumpWidget(_screen([_archive(1), _archive(2)]));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      Element rise(int id) => tester.element(
        find.descendant(
          of: find.byKey(ValueKey('archive_row_$id')),
          matching: find.byType(DashRiseIn),
        ),
      );
      final before = rise(2);

      await tester.longPress(find.text('Part 1'));
      await tester.pump();

      expect(rise(2), same(before));
      await tester.pumpAndSettle();
    });

    testWidgets('a row held mid-swipe by one finger is put back when another '
        'starts a selection', (tester) async {
      usePhoneWindow(tester);
      await tester.pumpWidget(_screen([_archive(1), _archive(2)]));
      await tester.pumpAndSettle();
      final home = tester.getTopLeft(find.text('Part 1')).dx;

      final swipe = await tester.startGesture(
        tester.getCenter(find.text('Part 1')),
      );
      await swipe.moveBy(const Offset(-60, 0));
      await swipe.moveBy(const Offset(-60, 0));
      await tester.pump();

      // A second finger long-presses another row.
      final pick = await tester.startGesture(
        tester.getCenter(find.text('Part 2')),
        pointer: 2,
      );
      await tester.pump(const Duration(seconds: 1));
      await pick.up();
      await swipe.up();
      await tester.pumpAndSettle();

      expect(
        tester.getTopLeft(find.text('Part 1')).dx,
        home,
        reason: 'the row must not stay shifted over an empty space',
      );
    });

    testWidgets('a row deleted elsewhere under a swipe does not hold the '
        'selection off', (tester) async {
      usePhoneWindow(tester);
      await tester.pumpWidget(_screen([_archive(1), _archive(2)]));
      await tester.pumpAndSettle();

      final swipe = await tester.startGesture(
        tester.getCenter(find.text('Part 1')),
      );
      await swipe.moveBy(const Offset(-60, 0));
      await swipe.moveBy(const Offset(-60, 0));
      await tester.pump();

      // Another device deletes it while the finger is still down.
      (_container(tester).read(archiveProvider.notifier) as _Archives).setAll([
        _archive(2),
      ]);
      await tester.pump();
      await swipe.up();
      await tester.pumpAndSettle();

      await tester.longPress(find.text('Part 2'));
      await tester.pumpAndSettle();

      expect(find.text(pl.archiveSelectedCount(1)), findsOneWidget);
    });

    testWidgets(
      'a swiped row that leaves the tree under a finger does not hold '
      'the selection off',
      (tester) async {
        usePhoneWindow(tester);
        await tester.pumpWidget(_screen([_archive(1), _archive(2)]));
        await tester.pumpAndSettle();

        final swipe = await tester.startGesture(
          tester.getCenter(find.text('Part 1')),
        );
        await swipe.moveBy(const Offset(-60, 0));
        await swipe.moveBy(const Offset(-60, 0));
        await tester.pump();

        // The calendar replaces the list, and the list comes back: the row's
        // swipe was disposed without ever reporting that it ended.
        await tester.tap(find.byIcon(Icons.calendar_month));
        await tester.pumpAndSettle();
        await tester.tap(find.byIcon(Icons.view_list));
        await tester.pumpAndSettle();
        await swipe.up();
        await tester.pumpAndSettle();

        await tester.longPress(find.text('Part 2'));
        await tester.pumpAndSettle();

        expect(find.text(pl.archiveSelectedCount(1)), findsOneWidget);
      },
    );

    testWidgets('a swipe does nothing while rows are being picked', (
      tester,
    ) async {
      usePhoneWindow(tester);
      await tester.pumpWidget(_screen([_archive(1), _archive(2)]));
      await tester.pumpAndSettle();
      await tester.longPress(find.text('Part 1'));
      await tester.pumpAndSettle();

      await tester.drag(find.text('Part 2'), const Offset(-400, 0));
      await tester.pumpAndSettle();

      expect(find.byType(AlertDialog), findsNothing);
      expect(find.text('Part 2'), findsOneWidget);
    });

    testWidgets('a swipe asks to delete again once the selection is cleared', (
      tester,
    ) async {
      usePhoneWindow(tester);
      await tester.pumpWidget(_screen([_archive(1), _archive(2)]));
      await tester.pumpAndSettle();
      await tester.longPress(find.text('Part 1'));
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.close));
      await tester.pumpAndSettle();

      await tester.drag(find.text('Part 2'), const Offset(-400, 0));
      await tester.pumpAndSettle();

      expect(find.byType(AlertDialog), findsOneWidget);
    });
  });

  group('a change of filter', () {
    final items = [_archive(1), _archive(2, favorite: true), _archive(3)];

    testWidgets('does not dim the list the first time it is drawn', (
      tester,
    ) async {
      usePhoneWindow(tester);
      await tester.pumpWidget(_screen(items));
      await tester.pump();

      expect(_listOpacity(tester), 1);
    });

    testWidgets('dims the list and settles back to full', (tester) async {
      usePhoneWindow(tester);
      await tester.pumpWidget(_screen(items));
      await tester.pumpAndSettle();

      _container(tester).read(archiveFiltersProvider.notifier).state =
          const ArchiveFilters(favoritesOnly: true);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      expect(_listOpacity(tester), lessThan(1));
      expect(find.text('Part 1'), findsNothing, reason: 'rows leave at once');

      await tester.pumpAndSettle();
      expect(_listOpacity(tester), 1);
      expect(find.text('Part 2'), findsOneWidget);
    });

    testWidgets('also plays for the sort order', (tester) async {
      usePhoneWindow(tester);
      await tester.pumpWidget(_screen(items));
      await tester.pumpAndSettle();

      _container(tester).read(archiveFiltersProvider.notifier).state =
          const ArchiveFilters(sort: ArchiveSort.nameAsc);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      expect(_listOpacity(tester), lessThan(1));
      await tester.pumpAndSettle();
    });

    testWidgets('tells {"A,B"} from {"A", "B"}', (tester) async {
      usePhoneWindow(tester);
      await tester.pumpWidget(_screen([_archive(1), _archive(2)]));
      await tester.pumpAndSettle();
      final filters = _container(tester).read(archiveFiltersProvider.notifier);
      filters.state = const ArchiveFilters(colors: {'A,B'});
      await tester.pumpAndSettle();

      filters.state = const ArchiveFilters(colors: {'A', 'B'});
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      expect(_listOpacity(tester), lessThan(1));
      await tester.pumpAndSettle();
    });

    testWidgets('does not play for typing in the search field', (tester) async {
      usePhoneWindow(tester);
      await tester.pumpWidget(_screen(items));
      await tester.pumpAndSettle();

      _container(tester).read(archiveFiltersProvider.notifier).state =
          const ArchiveFilters(query: 'Part 2');
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      expect(_listOpacity(tester), 1);
      expect(find.text('Part 1'), findsNothing);
    });

    testWidgets('does not play for the same filters set again', (tester) async {
      usePhoneWindow(tester);
      await tester.pumpWidget(_screen(items));
      await tester.pumpAndSettle();

      // A new object holding the same choices, as the sheet's "clear" writes.
      _container(tester).read(archiveFiltersProvider.notifier).state =
          const ArchiveFilters();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      expect(_listOpacity(tester), 1);
    });

    testWidgets('is not played where animations are off', (tester) async {
      usePhoneWindow(tester);
      await tester.pumpWidget(_screen(items, reduceMotion: true));
      await tester.pumpAndSettle();

      _container(tester).read(archiveFiltersProvider.notifier).state =
          const ArchiveFilters(favoritesOnly: true);
      await tester.pump();

      expect(_listOpacity(tester), 1);
      expect(find.text('Part 2'), findsOneWidget);
    });

    testWidgets('a filter with no match still fades in its message', (
      tester,
    ) async {
      usePhoneWindow(tester);
      await tester.pumpWidget(_screen([_archive(1)]));
      await tester.pumpAndSettle();

      _container(tester).read(archiveFiltersProvider.notifier).state =
          const ArchiveFilters(favoritesOnly: true);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      expect(_listOpacity(tester), lessThan(1));
      await tester.pumpAndSettle();
      expect(find.text(pl.archiveNoMatches), findsOneWidget);
    });
  });

  // A card at 200 % text is taller; the rise and the fade move nothing, so the
  // list still ends where it did without them.
  for (final scale in testTextScales) {
    testWidgets('the list lays out the same once settled at $scale text', (
      tester,
    ) async {
      usePhoneWindow(tester);
      await tester.pumpWidget(
        ProviderScope(
          retry: neverRetry,
          overrides: [
            archiveListOverride([for (var i = 1; i <= 4; i++) _archive(i)]),
            no3mfWarningProvider.overrideWith((ref) async => No3mfWarning.none),
            sharedPreferencesProvider.overrideWithValue(_prefs),
            noServerProfileOverride,
          ],
          child: plApp(const ArchiveScreen(), builder: textScaled(scale)),
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('Part 1'), findsOneWidget);
    });
  }
}
