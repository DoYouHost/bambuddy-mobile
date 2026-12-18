import 'package:bambuddy_mobile/core/ams/inventory_override.dart';
import 'package:bambuddy_mobile/core/models/available_filament.dart';
import 'package:bambuddy_mobile/core/models/inventory_filament.dart';
import 'package:flutter_test/flutter_test.dart';

FilamentKey _key(String type, String color, [String idx = '']) =>
    (type: type, color: color, idx: idx);

void main() {
  FilamentKey? match(List<FilamentKey> rows, FilamentKey stored) =>
      findStoredMatch(rows, (r) => r, stored);

  test(
    'alpha, hash, case and equivalent types do not make another filament',
    () {
      final row = _key('PA12-CF', 'FF0000');

      expect(match([row], _key('pahT-cf', '#ff0000FF')), row);
      expect(match([row], _key('PA-CF', '00ff00')), isNull);
      expect(match([row], _key('PLA', 'ff0000')), isNull);
    },
  );

  test('a stored variant takes only that variant', () {
    final plain = _key('PLA', 'ff0000');
    final basic = _key('PLA', 'ff0000', 'GFA00');

    expect(match([plain, basic], _key('PLA', 'ff0000', 'GFA00')), basic);
    expect(match([plain], _key('PLA', 'ff0000', 'GFA00')), isNull);
  });

  test('without one it prefers a row without, else takes any', () {
    final plain = _key('PLA', 'ff0000');
    final basic = _key('PLA', 'ff0000', 'GFA00');

    expect(match([basic, plain], _key('PLA', 'ff0000')), plain);
    expect(match([basic], _key('PLA', 'ff0000')), basic);
    expect(match(const [], _key('PLA', 'ff0000')), isNull);
  });

  test('short of stock: none left, not enough, or unknown and silent', () {
    InventoryFilament entry(int spools, double grams) => InventoryFilament(
      type: 'PLA',
      color: 'ff0000',
      spoolCount: spools,
      remainingGrams: grams,
    );

    expect(stockShortfall(entry(0, 0), 10), StockShortfall.noneLeft);
    expect(stockShortfall(entry(1, 99), 100), StockShortfall.notEnough);
    expect(stockShortfall(entry(1, 100), 100), isNull);
    // Spools that never reported a weight are not an empty shelf.
    expect(stockShortfall(entry(2, 0), 100), isNull);
  });

  test('a row with nothing in it parses to an empty entry', () {
    final entry = InventoryFilament.fromJson(const {});

    expect(entry.type, '');
    expect(entry.trayInfoIdx, '');
    expect(entry.spoolCount, 0);
    expect(entry.weightUnknown, isFalse);
  });

  test('a row parses as the server sends it', () {
    final entry = InventoryFilament.fromJson(const {
      'type': 'PLA',
      'color': '#8B4513',
      'tray_info_idx': 'GFA00',
      'subtype': 'Basic',
      'color_name': 'Earth Brown',
      'rgba': '8B4513FF',
      'extra_colors': null,
      'effect_type': null,
      'spool_count': 2,
      'remaining_grams': 1400,
    });

    expect(entry.key, (type: 'PLA', color: '#8B4513', idx: 'GFA00'));
    expect(entry.colorName, 'Earth Brown');
    expect(entry.remainingGrams, 1400);
  });

  group('what a slot offers', () {
    const red = AvailableFilament(type: 'PLA', color: '#FF0000');
    const redStock = InventoryFilament(type: 'PLA', color: 'ff0000FF');
    const blue = InventoryFilament(
      type: 'PLA',
      color: '0000ff',
      trayInfoIdx: 'GFA00',
    );
    const petg = InventoryFilament(type: 'PETG', color: '0000ff');

    SlotChoices offer([OverridePick? pick, String type = 'PLA']) => slotChoices(
      slotType: type,
      available: const [red],
      inventory: const [redStock, blue, petg],
      pick: pick,
    );

    test('the stock of its type that no printer already has loaded', () {
      expect(offer().stocked, [blue]);
      expect(offer().selected, isNull);
    });

    test('a slot of unknown type gets no stock', () {
      expect(offer(null, '').loaded, [red]);
      expect(offer(null, '').stocked, isEmpty);
    });

    test('a pick lands on the loaded row, then on the stock', () {
      final loaded = offer(const OverridePick(type: 'PLA', color: 'ff0000ff'));
      expect(loaded.selected, loadedValue(red));
      expect(loaded.saved, isNull);

      final stocked = offer(const OverridePick(type: 'PLA', color: '0000ff'));
      expect(stocked.selectedStock, blue);
      expect(stocked.selected, 'PLA|0000ff|GFA00');
    });

    test('a pick that is nowhere any more stays as its own row', () {
      const gone = OverridePick(type: 'PLA', color: '123456', idx: 'GFA01');

      final choices = offer(gone);

      expect(choices.saved, gone);
      expect(choices.selected, 'PLA|123456|GFA01');
      expect(choices.selectedStock, isNull);
    });

    // The same colour with and without a variant are two entries on the shelf.
    test('a pick without a variant lands on the entry without one', () {
      const generic = InventoryFilament(
        type: 'PLA',
        color: '0000ff',
        spoolCount: 1,
        remainingGrams: 100,
      );
      const pick = OverridePick(type: 'PLA', color: '0000ff');
      final choices = slotChoices(
        slotType: 'PLA',
        available: const [],
        inventory: const [blue, generic],
        pick: pick,
      );

      expect(choices.selectedStock, generic);
      expect(
        inventoryDemand(
          inventory: const [blue, generic],
          slots: const [(slotId: 1, grams: 250)],
          picks: const {1: pick},
          copies: 1,
        ),
        {'PLA|0000ff|': 250},
      );
    });

    test('a loaded row asks for the variant only when its name says it', () {
      const named = AvailableFilament(
        type: 'PLA',
        color: '#FF0000',
        traySubBrands: 'PLA Matte',
        trayInfoIdx: 'GFA01',
      );
      const nameless = AvailableFilament(
        type: 'PLA',
        color: '#FF0000',
        trayInfoIdx: 'GFL99',
      );
      const noCode = AvailableFilament(
        type: 'PLA',
        color: '#FF0000',
        traySubBrands: 'PLA Silk',
      );

      expect(loadedVariant(named), 'GFA01');
      expect(loadedVariant(nameless), '');
      expect(loadedVariant(noCode), '');
    });

    test('one filament on both nozzles is one row', () {
      const left = AvailableFilament(
        type: 'PLA',
        color: '#FF0000',
        extruderId: 1,
      );

      final choices = slotChoices(
        slotType: 'PLA',
        available: const [red, left],
        inventory: const [],
      );

      expect(choices.loaded, [red]);
    });

    test('a pick without a variant prefers the nameless row of its colour', () {
      const matte = AvailableFilament(
        type: 'PLA',
        color: '#FF0000',
        traySubBrands: 'PLA Matte',
        trayInfoIdx: 'GFA01',
      );

      final choices = slotChoices(
        slotType: 'PLA',
        available: const [matte, red],
        inventory: const [],
        pick: const OverridePick(type: 'PLA', color: '#FF0000'),
      );

      expect(choices.selected, loadedValue(red));
    });

    // Picking such a row sends no variant, so it must be the one shown after.
    test('a named spool without a code stays the one picked', () {
      const basic = AvailableFilament(
        type: 'PLA',
        color: '#FF0000',
        traySubBrands: 'PLA Basic',
        trayInfoIdx: 'GFA00',
      );
      const silk = AvailableFilament(
        type: 'PLA',
        color: '#FF0000',
        traySubBrands: 'PLA Silk',
      );

      final choices = slotChoices(
        slotType: 'PLA',
        available: const [basic, silk],
        inventory: const [],
        pick: OverridePick(
          type: 'PLA',
          color: '#FF0000',
          row: loadedValue(silk),
        ),
      );

      expect(choices.selected, loadedValue(silk));
    });

    test('nozzles that spell one colour two ways give one row', () {
      const other = AvailableFilament(
        type: 'pla',
        color: 'ff0000FF',
        extruderId: 1,
      );

      final choices = slotChoices(
        slotType: 'PLA',
        available: const [red, other],
        inventory: const [],
      );

      expect(choices.loaded, [red]);
    });

    // One printer reports the name and another does not, under one code.
    test('a picked variant lands on the row that names it', () {
      const nameless = AvailableFilament(
        type: 'PLA',
        color: '#FF0000',
        trayInfoIdx: 'GFA00',
      );
      const basic = AvailableFilament(
        type: 'PLA',
        color: '#FF0000',
        traySubBrands: 'PLA Basic',
        trayInfoIdx: 'GFA00',
      );

      final choices = slotChoices(
        slotType: 'PLA',
        available: const [nameless, basic],
        inventory: const [],
        pick: const OverridePick(type: 'PLA', color: '#FF0000', idx: 'GFA00'),
      );

      expect(choices.selected, loadedValue(basic));
    });

    test('of two listings of one spool, the one with its code is kept', () {
      const bare = AvailableFilament(
        type: 'PLA',
        color: '#FF0000',
        traySubBrands: 'PLA Basic',
      );
      const coded = AvailableFilament(
        type: 'PLA',
        color: '#FF0000',
        traySubBrands: 'PLA Basic',
        trayInfoIdx: 'GFA00',
        extruderId: 1,
      );

      final choices = slotChoices(
        slotType: 'PLA',
        available: const [bare, coded],
        inventory: const [],
      );

      expect(choices.loaded, [coded]);
    });

    // The web's filter: `extruder_id == null || extruder_id === nozzle_id`.
    test('a slot printed by one nozzle sees only what feeds it', () {
      const right = AvailableFilament(
        type: 'PLA',
        color: '#00FF00',
        extruderId: 0,
      );
      const left = AvailableFilament(
        type: 'PLA',
        color: '#0000FF',
        extruderId: 1,
      );
      List<AvailableFilament> offered(int? nozzle) => slotChoices(
        slotType: 'PLA',
        available: const [red, right, left],
        inventory: const [],
        nozzle: nozzle,
      ).loaded;

      expect(offered(0), [red, right]);
      expect(offered(1), [red, left]);
      expect(offered(null), [red, right, left]);
    });

    // As the web: what only the other nozzle holds is stock to this slot.
    test('a colour on the other nozzle is offered from the shelf', () {
      const left = AvailableFilament(
        type: 'PLA',
        color: '0000ff',
        extruderId: 1,
      );

      final choices = slotChoices(
        slotType: 'PLA',
        available: const [left],
        inventory: const [blue],
        nozzle: 0,
      );

      expect(choices.loaded, isEmpty);
      expect(choices.stocked, [blue]);
    });

    test('a code on the listing the row does not stand for is found', () {
      const first = AvailableFilament(
        type: 'PLA',
        color: '#FF0000',
        trayInfoIdx: 'GFL99',
      );
      const second = AvailableFilament(
        type: 'PLA',
        color: '#FF0000',
        trayInfoIdx: 'P4d64437',
        extruderId: 1,
      );

      final choices = slotChoices(
        slotType: 'PLA',
        available: const [first, second],
        inventory: const [],
        pick: const OverridePick(
          type: 'PLA',
          color: '#FF0000',
          idx: 'P4d64437',
        ),
      );

      expect(choices.selected, loadedValue(first));
      expect(choices.saved, isNull);
    });

    // One slot takes it from the shelf, another from the spool the other nozzle
    // holds, which names its variant.
    test('a picked variant counts against an entry that names none', () {
      const plain = InventoryFilament(type: 'PLA', color: '0000ff');
      Map<String, double> demand(List<InventoryFilament> inventory) =>
          inventoryDemand(
            inventory: inventory,
            slots: const [(slotId: 1, grams: 60)],
            picks: const {
              1: OverridePick(type: 'PLA', color: '0000ff', idx: 'GFA01'),
            },
            copies: 1,
          );

      expect(demand(const [plain]), {'PLA|0000ff|': 60});
      // Another variant's entry is not it.
      expect(demand(const [blue]), isEmpty);
    });

    test('a row standing for two codes asks for neither', () {
      const basic = AvailableFilament(
        type: 'PLA',
        color: '#FF0000',
        traySubBrands: 'PLA Basic',
        trayInfoIdx: 'GFA00',
      );
      const own = AvailableFilament(
        type: 'PLA',
        color: '#FF0000',
        traySubBrands: 'PLA Basic',
        trayInfoIdx: 'P4d64437',
        extruderId: 1,
      );

      final choices = slotChoices(
        slotType: 'PLA',
        available: const [basic, own],
        inventory: const [],
        pick: const OverridePick(
          type: 'PLA',
          color: '#FF0000',
          idx: 'P4d64437',
        ),
      );

      expect(loadedVariant(choices.loaded.single), '');
      expect(choices.selected, loadedValue(basic));
    });

    // Both ask for no variant, so only the row remembered tells them apart.
    test('the tapped row stays the selected one, whatever else asks alike', () {
      const basic = AvailableFilament(
        type: 'PLA',
        color: '#FF0000',
        traySubBrands: 'PLA Basic',
      );
      String? selected(String row) => slotChoices(
        slotType: 'PLA',
        available: const [basic, red],
        inventory: const [],
        pick: OverridePick(type: 'PLA', color: '#FF0000', row: row),
      ).selected;

      expect(selected(loadedValue(basic)), loadedValue(basic));
      expect(selected(loadedValue(red)), loadedValue(red));
    });

    test('a tapped row that now carries another code is not the pick', () {
      const other = AvailableFilament(
        type: 'PLA',
        color: '#FF0000',
        traySubBrands: 'PLA Basic',
        trayInfoIdx: 'P4d64437',
      );

      final choices = slotChoices(
        slotType: 'PLA',
        available: const [other],
        inventory: const [],
        pick: OverridePick(
          type: 'PLA',
          color: '#FF0000',
          idx: 'GFA00',
          row: loadedValue(other),
        ),
      );

      expect(choices.selected, isNot(loadedValue(other)));
      expect(choices.saved, isNotNull);
    });

    test('a stored variant lands on the row that would send it', () {
      const two = AvailableFilament(
        type: 'PLA',
        color: '#FF0000',
        traySubBrands: 'PLA Basic',
        trayInfoIdx: 'GFA00',
      );
      const same = AvailableFilament(
        type: 'PLA',
        color: '#FF0000',
        traySubBrands: 'PLA Basic',
        trayInfoIdx: 'P4d64437',
        extruderId: 1,
      );
      const custom = AvailableFilament(
        type: 'PLA',
        color: '#FF0000',
        traySubBrands: 'PLA Custom',
        trayInfoIdx: 'P4d64437',
      );

      final choices = slotChoices(
        slotType: 'PLA',
        available: const [two, same, custom],
        inventory: const [],
        pick: const OverridePick(
          type: 'PLA',
          color: '#FF0000',
          idx: 'P4d64437',
        ),
      );

      expect(choices.selected, loadedValue(custom));
    });

    test('demand adds the slots of one entry, over every copy', () {
      final demand = inventoryDemand(
        inventory: const [blue],
        slots: const [(slotId: 1, grams: 100), (slotId: 2, grams: 50)],
        picks: const {
          1: OverridePick(type: 'PLA', color: '0000ff'),
          2: OverridePick(type: 'PLA', color: '#0000FF'),
          3: OverridePick(type: 'PLA', color: '0000ff'),
        },
        copies: 3,
      );

      expect(demand, {'PLA|0000ff|GFA00': 450});
    });
  });
}
