import 'package:bambuddy_mobile/core/ams/color_names.dart';
import 'package:bambuddy_mobile/core/models/inventory.dart';
import 'package:bambuddy_mobile/features/inventory/spool_grouping.dart';
import 'package:flutter_test/flutter_test.dart';

Spool _spool(
  int id, {
  String material = 'PLA',
  String? subtype = 'Basic',
  String? brand = 'Bambu Lab',
  String? colorName = 'Black',
  String? rgba = '000000FF',
  String? extraColors,
  String? effectType,
  int labelWeight = 1000,
  double used = 0,
  DateTime? dried,
  String? archivedAt,
  String? location,
  bool synthesized = false,
}) => Spool(
  id: id,
  material: material,
  subtype: subtype,
  brand: brand,
  colorName: colorName,
  colorNameIsSynthesized: synthesized,
  rgba: rgba,
  extraColors: extraColors,
  effectType: effectType,
  labelWeight: labelWeight,
  weightUsed: used,
  lastDriedAt: dried,
  archivedAt: archivedAt,
  storageLocation: location,
);

String? _nameOf(Spool spool, ColorCatalog catalog) =>
    spoolColorName(spool, catalog, clear: 'See-through');

List<MaterialStock> _stock(List<Spool> spools) =>
    stockByColour(spools, ColorCatalog.empty, clear: 'See-through');

void main() {
  List<List<int>> rows(List<Spool> spools, {Set<int> assigned = const {}}) => [
    for (final row in groupSpools(
      spools,
      isAssigned: (s) => assigned.contains(s.id),
    ))
      [for (final s in row) s.id],
  ];

  group('groupSpools', () {
    test('folds identical new spools where the first of them stands', () {
      expect(
        rows([
          _spool(4, brand: 'eSUN'),
          _spool(1),
          _spool(5, colorName: 'Red', rgba: 'FF0000FF'),
          _spool(3),
          _spool(2),
        ]),
        [
          [4],
          [1, 3, 2],
          [5],
        ],
      );
    });

    test('an empty shelf has no rows and one spool is its own', () {
      expect(rows([]), isEmpty);
      expect(rows([_spool(1)]), [
        [1],
      ]);
    });

    test('a used or assigned spool stays out, and where it was', () {
      expect(
        rows(
          [_spool(1), _spool(2, used: 0.1), _spool(3), _spool(4)],
          assigned: {3},
        ),
        [
          [1, 4],
          [2],
          [3],
        ],
      );
    });

    final other = <String, Spool>{
      'material': _spool(2, material: 'PETG'),
      'subtype': _spool(2, subtype: 'Matte'),
      'brand': _spool(2, brand: 'eSUN'),
      'colour name': _spool(2, colorName: 'Charcoal'),
      'colour': _spool(2, rgba: '111111FF'),
      'gradient stops': _spool(2, extraColors: 'ff0000,00ff00'),
      'effect': _spool(2, effectType: 'silk'),
      'label weight': _spool(2, labelWeight: 750),
      'drying date': _spool(2, dried: DateTime.utc(2026, 10, 5)),
      // Compared as stored, like the web, so both show the same groups.
      'letter case': _spool(2, brand: 'bambu lab'),
    };
    for (final MapEntry(key: what, value: spool) in other.entries) {
      test('another $what is another group', () {
        expect(rows([_spool(1), spool]), hasLength(2));
      });
    }

    test(
      'a missing field equals a blank one, and a shelf is no difference',
      () {
        expect(
          rows([
            _spool(1, subtype: null, location: 'A'),
            _spool(2, subtype: '', location: 'B'),
          ]),
          hasLength(1),
        );
      },
    );
  });

  group('spoolColorName', () {
    const catalog = ColorCatalog(byHex: {'000000': 'Catalogue black'});

    test('a name somebody set wins over the catalogue', () {
      expect(_nameOf(_spool(1), catalog), 'Black');
    });

    test('an RFID code and a stand-in give way to the catalogue', () {
      expect(
        _nameOf(_spool(1, colorName: 'A06-D0'), catalog),
        'Catalogue black',
      );
      expect(
        _nameOf(_spool(1, colorName: 'Silk+', synthesized: true), catalog),
        'Catalogue black',
      );
    });

    test('a blank name is no name', () {
      for (final blank in ['', '  ']) {
        expect(
          _nameOf(_spool(1, colorName: blank), catalog),
          'Catalogue black',
        );
      }
    });

    test('without a catalogue entry the stand-in is used, a code never', () {
      expect(
        _nameOf(
          _spool(1, colorName: 'Silk+', synthesized: true),
          ColorCatalog.empty,
        ),
        'Silk+',
      );
      expect(
        _nameOf(_spool(1, colorName: 'A06-D0'), ColorCatalog.empty),
        isNull,
      );
    });

    test('a transparent spool is clear, not the black of its digits', () {
      expect(
        _nameOf(_spool(1, colorName: null, rgba: '00000000'), catalog),
        'See-through',
      );
    });

    test('odd colours name nothing', () {
      for (final rgba in [null, '', '#', 'zzz', 'nonsense']) {
        expect(
          _nameOf(_spool(1, colorName: null, rgba: rgba), catalog),
          isNull,
          reason: '$rgba',
        );
      }
    });
  });

  group('stockByColour', () {
    test('counts used spools of every brand and no archived one', () {
      final [pla] = _stock([
        _spool(1, used: 340),
        _spool(2),
        _spool(3, brand: 'eSUN', colorName: 'black'),
        _spool(4, archivedAt: '2026-10-01'),
      ]);
      final [black] = pla.colours;
      expect(black.spoolCount, 3);
      expect(black.remaining, 2660);
      expect(black.brands, ['Bambu Lab', 'eSUN']);
      expect(black.sample.id, 2);
      expect(pla.remaining, 2660);
    });

    test('letter case splits neither a material nor a subtype', () {
      final [pla] = _stock([
        _spool(1),
        _spool(2, material: 'pla', subtype: 'basic'),
      ]);
      expect(pla.colours.single.spoolCount, 2);
    });

    test('one maker spelled two ways is listed once', () {
      final [pla] = _stock([_spool(1), _spool(2, brand: 'bambu lab')]);
      expect(pla.colours.single.brands, ['Bambu Lab']);
    });

    test('a matte spool is a row of its own', () {
      final [pla] = _stock([_spool(1), _spool(2, subtype: 'Matte', used: 500)]);
      expect(pla.colours.map((c) => (c.subtype, c.remaining)), [
        ('Basic', 1000.0),
        ('Matte', 500.0),
      ]);
    });

    test('materials and their colours come heaviest first', () {
      final stock = _stock([
        _spool(1, material: 'PETG', used: 900),
        _spool(2, colorName: 'Red', used: 700),
        _spool(3, colorName: 'White'),
      ]);
      expect(stock.map((m) => m.material), ['PLA', 'PETG']);
      expect(stock.first.colours.map((c) => c.colorName), ['White', 'Red']);
    });

    test('a spool used past its label weighs nothing, never less', () {
      final [pla] = _stock([_spool(1, used: 1200), _spool(2, used: 900)]);
      expect(pla.remaining, 100);
    });

    test('a nameless colour is called by its hex, and nothing by nothing', () {
      final [pla] = _stock([
        _spool(1, colorName: null, rgba: '12ab34FF'),
        _spool(2, colorName: null, rgba: null, used: 1),
      ]);
      expect(pla.colours.map((c) => c.colorName), ['#12AB34', '']);
    });

    test('an empty shelf has no stock', () {
      expect(_stock(const []), isEmpty);
    });
  });

  test('a Spoolman spool keeps its gradient and the stand-in flag', () {
    final spool = Spool.fromSpoolman({
      'id': 1,
      'color_name': 'Silk+',
      'color_name_is_synthesized': true,
      'extra_colors': 'ff0000,00ff00',
    });
    expect(spool.extraColors, 'ff0000,00ff00');
    expect(spool.colorNameIsSynthesized, isTrue);
    expect(Spool.fromSpoolman({'id': 2}).colorNameIsSynthesized, isFalse);
  });

  test('saving a Spoolman spool never touches its gradient', () {
    final before = Spool.fromSpoolman({
      'id': 1,
      'material': 'PLA',
      'extra_colors': 'ff0000,00ff00',
    });
    final body = const SpoolDraft(
      material: 'PLA',
    ).clearing(before).toSpoolmanJson();
    expect(body.keys, isNot(contains('extra_colors')));
  });
}
