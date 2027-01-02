import 'package:bambuddy_mobile/core/models/inventory_filament.dart';
import 'package:bambuddy_mobile/core/ams/color_names.dart';
import 'package:bambuddy_mobile/features/queue/queue_stock_text.dart';
import 'package:bambuddy_mobile/core/theme/dash_theme.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers.dart';

InventoryFilament _stock({
  String type = 'PLA',
  String? subtype,
  String? colorName,
  int spools = 2,
  double grams = 800,
}) => InventoryFilament(
  type: type,
  color: '#FF0000',
  subtype: subtype,
  colorName: colorName,
  spoolCount: spools,
  remainingGrams: grams,
);

void main() {
  group('ownColorName', () {
    test('a name the user can read is kept', () {
      expect(ownColorName(_stock(colorName: 'Jade White')), 'Jade White');
    });

    test('a Bambu colour code is not a name', () {
      expect(ownColorName(_stock(colorName: 'A06-D0')), isNull);
    });

    test('no name at all stays null', () {
      expect(ownColorName(_stock()), isNull);
    });
  });

  group('stockLabel', () {
    String label(InventoryFilament f) => stockLabel(pl, ColorCatalog.empty, f);

    test('a subtype that already says the type is not repeated', () {
      expect(
        label(_stock(subtype: 'PLA Matte', colorName: 'Red')),
        'PLA Matte (Red)',
      );
    });

    test('a subtype that does not say the type is put in front of it', () {
      expect(
        label(_stock(subtype: 'Silk', colorName: 'Red')),
        'Silk PLA (Red)',
      );
    });

    test('with no subtype the type stands alone', () {
      expect(label(_stock(colorName: 'Red')), 'PLA (Red)');
    });
  });

  group('stockMeta', () {
    test('no spool left says so', () {
      expect(stockMeta(pl, _stock(spools: 0)), pl.queueStockNone);
    });

    test('under a kilo is grams, rounded', () {
      expect(
        stockMeta(pl, _stock(grams: 612.4)),
        '${pl.queueStockSpools(2)} · 612 g',
      );
    });

    test('a kilo and over is kilos with one decimal', () {
      expect(
        stockMeta(pl, _stock(grams: 1250)),
        '${pl.queueStockSpools(2)} · 1,3 kg',
      );
    });
  });

  group('stockWarning', () {
    String? warn(InventoryFilament f, double need, {bool waits = false}) =>
        (stockWarning(pl, f, need, waits: waits) as InlineNote?)?.text;

    test('enough on the shelf says nothing', () {
      expect(warn(_stock(grams: 500), 200), isNull);
    });

    test('nothing left says so, and that the job waits only when forced', () {
      expect(warn(_stock(spools: 0), 10), pl.queueStockNoneWarning);
      expect(
        warn(_stock(spools: 0), 10, waits: true),
        '${pl.queueStockNoneWarning} ${pl.queueStockNoneWaits}',
      );
    });

    test(
      'less than the job needs gives both figures, rounded the safe way',
      () {
        expect(
          warn(_stock(grams: 100.9), 300.2),
          pl.queueStockShortWarning(301, 100),
        );
      },
    );

    test('a spool of unknown weight is not a shortfall', () {
      expect(warn(_stock(grams: 0), 300), isNull);
    });
  });
}
