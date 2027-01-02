import 'dart:ui' show CheckedState, SemanticsAction;

import 'package:bambuddy_mobile/core/settings/ams_view.dart';
import 'package:bambuddy_mobile/features/dashboard/card_collapse_providers.dart';
import 'package:bambuddy_mobile/features/settings/ams_view_picker.dart';
import 'package:bambuddy_mobile/providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../helpers.dart';

const _ids = {
  AmsView.list: 'app_settings.ams_view.list',
  AmsView.tiles: 'app_settings.ams_view.tiles',
  AmsView.short: 'app_settings.ams_view.short',
};

void main() {
  late ProviderContainer container;

  Future<void> pump(
    WidgetTester tester, {
    double scale = 1,
    Map<String, Object> stored = const {},
  }) async {
    useLogicalWindow(tester, const Size(411, 1400));
    SharedPreferences.setMockInitialValues(stored);
    final prefs = await SharedPreferences.getInstance();
    await pumpPhone(
      tester,
      Scaffold(
        body: SingleChildScrollView(
          child: Consumer(
            builder: (context, ref, _) {
              container = ProviderScope.containerOf(context, listen: false);
              return const AmsViewPicker();
            },
          ),
        ),
      ),
      overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
      builder: textScaled(scale),
    );
    await tester.pumpAndSettle();
  }

  // The tile's own node, which its texts, its tap and its mark are merged into.
  Finder tile(AmsView view) =>
      find.descendant(of: byLogId(_ids[view]!), matching: find.byType(InkWell));

  bool selected(WidgetTester tester, AmsView view) =>
      tester
          .getSemantics(tile(view))
          .getSemanticsData()
          .flagsCollection
          .isChecked ==
      CheckedState.isTrue;

  testWidgets('shows the three views, each as a picture of the filament', (
    tester,
  ) async {
    await pump(tester);

    for (final id in _ids.values) {
      expect(byLogId(id), findsOneWidget, reason: id);
    }
    expect(find.byType(AmsViewPreview), findsNWidgets(3));
    expect(find.text(pl.amsViewList), findsOneWidget);
    expect(find.text(pl.amsViewTiles), findsOneWidget);
    expect(find.text(pl.amsViewShort), findsOneWidget);
  });

  testWidgets('an install that never chose has the list marked', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await pump(tester);

    expect(selected(tester, AmsView.list), isTrue);
    expect(selected(tester, AmsView.tiles), isFalse);
    expect(selected(tester, AmsView.short), isFalse);
    handle.dispose();
  });

  testWidgets('an install that had the old compact switch on has the tiles '
      'marked', (tester) async {
    final handle = tester.ensureSemantics();
    await pump(tester, stored: {'compact_ams_layout': true});

    expect(selected(tester, AmsView.tiles), isTrue);
    expect(selected(tester, AmsView.list), isFalse);
    handle.dispose();
  });

  testWidgets('a tile is named by its title and its description, and is a '
      'button in a group of three', (tester) async {
    final handle = tester.ensureSemantics();
    await pump(tester);

    final data = tester.getSemantics(tile(AmsView.short)).getSemanticsData();
    expect(data.label, contains(pl.amsViewShort));
    expect(data.label, contains(pl.amsViewShortDesc));
    expect(data.flagsCollection.isInMutuallyExclusiveGroup, isTrue);
    expect(data.hasAction(SemanticsAction.tap), isTrue);
    handle.dispose();
  });

  testWidgets('a tap chooses a view, saves it and moves the mark', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await pump(tester);

    await tester.tap(byLogId(_ids[AmsView.short]!));
    await tester.pumpAndSettle();

    expect(container.read(amsViewProvider), AmsView.short);
    expect(
      container.read(settingsRepositoryProvider).loadAmsView(),
      AmsView.short,
    );
    expect(selected(tester, AmsView.short), isTrue);
    expect(selected(tester, AmsView.list), isFalse);

    await tester.tap(byLogId(_ids[AmsView.list]!));
    await tester.pumpAndSettle();

    expect(container.read(amsViewProvider), AmsView.list);
    handle.dispose();
  });

  testWidgets('the pictures differ: a list, tiles with a name line, shorter '
      'tiles without one', (tester) async {
    await pump(tester);

    Size sizeOf(AmsView v) => tester.getSize(
      find.descendant(
        of: byLogId(_ids[v]!),
        matching: find.byType(AmsViewPreview),
      ),
    );
    // One height for the three, so the tiles of a row line up.
    expect(sizeOf(AmsView.list).height, sizeOf(AmsView.tiles).height);
    expect(sizeOf(AmsView.tiles).height, sizeOf(AmsView.short).height);
    // Drawn differently: the swatch of a short tile is half as tall.
    Iterable<Element> swatches(AmsView v) => find
        .descendant(of: byLogId(_ids[v]!), matching: find.byType(AspectRatio))
        .evaluate();
    expect(swatches(AmsView.list), isEmpty);
    final tiles = tester.getSize(
      find.byWidget(swatches(AmsView.tiles).first.widget),
    );
    final short = tester.getSize(
      find.byWidget(swatches(AmsView.short).first.widget),
    );
    expect(short.height, lessThan(tiles.height));
  });

  for (final scale in testTextScales) {
    testWidgets('holds at text ${(scale * 100).round()} %', (tester) async {
      await pump(tester, scale: scale);

      expect(tester.takeException(), isNull);
      for (final id in _ids.values) {
        final rect = tester.getRect(byLogId(id));
        expect(rect.height, greaterThanOrEqualTo(48), reason: id);
        expect(rect.right, lessThanOrEqualTo(411), reason: id);
      }
    });
  }

  testWidgets('at a large text size the tiles stack, one per row', (
    tester,
  ) async {
    await pump(tester, scale: testTextScales.last);

    final tops = [
      for (final id in _ids.values) tester.getRect(byLogId(id)).top,
    ];
    expect(tops.toSet(), hasLength(3));
  });

  testWidgets('at the default size they share a row', (tester) async {
    await pump(tester);

    final tops = [
      for (final id in _ids.values) tester.getRect(byLogId(id)).top,
    ];
    expect(tops.toSet(), hasLength(1));
  });
}
