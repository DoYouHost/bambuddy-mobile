import 'package:bambuddy_mobile/core/models/swatch_code.dart';
import 'package:bambuddy_mobile/features/inventory/inventory_providers.dart';
import 'package:bambuddy_mobile/features/swatches/swatch_providers.dart';
import 'package:bambuddy_mobile/features/swatches/swatches_screen.dart';
import 'package:bambuddy_mobile/providers.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../helpers.dart';

const _black = SwatchCode(
  code: 'K7M2XQ',
  material: 'PLA',
  brand: 'Bambu Lab',
  colorName: 'Black',
  rgba: '000000FF',
);

const _white = FilamentIdentity(
  material: 'PETG',
  brand: 'Bambu Lab',
  colorName: 'White',
  rgba: 'FFFFFFFF',
);

/// The count beside the section titled [title].
Finder _count(String title, int count) => find.descendant(
  of: find
      .ancestor(of: find.text(title.toUpperCase()), matching: find.byType(Row))
      .first,
  matching: find.text('$count'),
);

void main() {
  for (final scale in testTextScales) {
    testWidgets('the section headers count what is listed under them, at text '
        'scale $scale', (tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = scale;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      usePhoneWindow(tester);
      await pumpPhone(
        tester,
        const SwatchesScreen(),
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          noServerProfileOverride,
          swatchCodesProvider.overrideWith(_Codes.new),
          uncodedFilamentsProvider.overrideWithValue(const [_white]),
          inventoryProvider.overrideWith(
            () => FixedInventory(InventoryState()),
          ),
        ],
      );
      await tester.pumpAndSettle();

      expect(_count(pl.swatchSectionCodes, 1), findsOneWidget);

      await tester.enterText(byLogId('swatches.search'), 'zzzz');
      await tester.pumpAndSettle();
      expect(_count(pl.swatchSectionCodes, 0), findsOneWidget);
      expect(find.text(pl.swatchNoMatch('zzzz')), findsOneWidget);

      await tester.enterText(byLogId('swatches.search'), '');
      await tester.pumpAndSettle();
      expect(_count(pl.swatchSectionCodes, 1), findsOneWidget);

      await tester.scrollUntilVisible(
        find.text(pl.swatchSectionUncoded.toUpperCase()),
        100,
        scrollable: find.byType(Scrollable).first,
      );
      expect(_count(pl.swatchSectionUncoded, 1), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}

class _Codes extends SwatchCodesNotifier {
  @override
  List<SwatchCode> build() => const [_black];
}
