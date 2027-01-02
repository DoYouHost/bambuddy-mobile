import 'package:bambuddy_mobile/core/models/archive.dart';
import 'package:bambuddy_mobile/features/archive/archive_providers.dart';
import 'package:bambuddy_mobile/features/archive/archive_screen.dart';
import 'package:bambuddy_mobile/providers.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../helpers.dart';

Archive _a(int id, String name, String colours) => Archive(
  id: id,
  filename: '$name.gcode.3mf',
  status: 'completed',
  printName: name,
  filamentColor: colours,
);

void main() {
  for (final scale in testTextScales) {
    testWidgets('the colour swatches narrow the list, and two of them offer '
        'any or all, at text scale $scale', (tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = scale;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      usePhoneWindow(tester);
      await pumpPhone(
        tester,
        const ArchiveScreen(),
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          noServerProfileOverride,
          archiveListOverride([
            _a(1, 'red', '#FF0000'),
            _a(2, 'blue', '#0000FF'),
          ]),
        ],
      );
      await tester.pumpAndSettle();

      Future<void> tap(Finder target) async {
        await tester.ensureVisible(target);
        await tester.tap(target);
        await tester.pumpAndSettle();
      }

      Finder swatch(String hex) => find.byTooltip(hex);

      // The file-type chips have an "all" of their own.
      Finder mode(String label) => find.descendant(
        of: find.byType(SegmentedButton<ColorFilterMode>),
        matching: find.text(label),
      );

      // The sheet builds its rows lazily: the swatches are the last one.
      Future<void> showSwatches() async {
        await tester.scrollUntilVisible(
          swatch('#0000FF'),
          100,
          scrollable: find
              .descendant(
                of: byLogId('sheet.archive_filters'),
                matching: find.byType(Scrollable),
              )
              .first,
        );
        await tester.pumpAndSettle();
      }

      Future<void> closeSheet() async {
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
      }

      await tap(byLogId('archive.filters'));
      await showSwatches();
      expect(mode(pl.archiveColorModeAll), findsNothing);
      expect(
        tester.getSize(swatch('#FF0000')).shortestSide,
        greaterThanOrEqualTo(kMinInteractiveDimension),
      );
      await tap(swatch('#FF0000'));
      // One colour: still nothing to combine.
      expect(mode(pl.archiveColorModeAll), findsNothing);
      await closeSheet();
      expect(find.text('red'), findsOneWidget);
      expect(find.text('blue'), findsNothing);

      // Back in the sheet the pick is still there; a second colour is "any".
      await tap(byLogId('archive.filters'));
      await showSwatches();
      await tap(swatch('#0000FF'));
      await closeSheet();
      expect(find.text('red'), findsOneWidget);
      expect(find.text('blue'), findsOneWidget);

      await tap(byLogId('archive.filters'));
      await showSwatches();
      await tap(mode(pl.archiveColorModeAll));
      await closeSheet();
      expect(find.text('red'), findsNothing);
      expect(find.text('blue'), findsNothing);

      await tap(byLogId('archive.filters'));
      await showSwatches();
      await tap(mode(pl.archiveColorModeAny));
      await closeSheet();
      expect(find.text('red'), findsOneWidget);
      expect(find.text('blue'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
