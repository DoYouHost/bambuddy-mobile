import 'package:bambuddy_mobile/core/models/loaded_spools.dart';
import 'package:bambuddy_mobile/core/slicer/slice_nozzles.dart';
import 'package:flutter_test/flutter_test.dart';

// The cases of the web's `sliceNozzleSide.test.ts`, then the flow default's.
LoadedSpoolNozzle _n(int id, String? diameter, [String? flow]) =>
    LoadedSpoolNozzle(extruderId: id, diameter: diameter, flow: flow);

LoadedSpoolPrinter _h2d(String name, String? left, String? right) =>
    LoadedSpoolPrinter(
      id: name.length,
      name: name,
      model: 'H2D',
      nozzles: [_n(0, right, highFlow), _n(1, left, standardFlow)],
    );

LoadedSpoolPrinter _p2s(String name, List<LoadedSpoolNozzle> nozzles) =>
    LoadedSpoolPrinter(id: name.length, name: name, nozzles: nozzles);

void main() {
  test('the side is offered on dual-nozzle printers without a rack', () {
    expect(hasNozzleSideChoice('H2D'), isTrue);
    expect(hasNozzleSideChoice('X2D'), isTrue);
    expect(hasNozzleSideChoice('O1D'), isTrue);
    expect(hasNozzleSideChoice('H2C'), isFalse);
    expect(hasNozzleSideChoice('P2S'), isFalse);
    expect(hasNozzleSideChoice(null), isFalse);
  });

  test('the flow is offered on every model sold with both', () {
    expect(hasNozzleFlowChoice('P2S'), isTrue);
    expect(hasNozzleFlowChoice('H2C'), isTrue);
    expect(hasNozzleFlowChoice('A model nobody listed'), isTrue);
    for (final single in ['A1', 'A1 Mini', 'A1M', 'A2L', 'N1', 'N2S', 'A04']) {
      expect(hasNozzleFlowChoice(single), isFalse, reason: single);
    }
    expect(hasNozzleFlowChoice(null), isFalse);
    expect(hasNozzleFlowChoice('  '), isFalse);
  });

  test('the size comes from the profile name', () {
    expect(profileNozzleDiameter('Bambu Lab P2S 0.8 nozzle'), '0.8');
    expect(profileNozzleDiameter('My H2D 0.4nozzle'), '0.4');
    expect(profileNozzleDiameter('My printer'), isNull);
    expect(profileNozzleDiameter(null), isNull);
  });

  test('every printer that reports both sizes is read, by extruder', () {
    final printers = [_h2d('Attic', null, '0.4'), _h2d('Farm', '0.2', '0.4')];
    expect(fittedSides(printers, 'H2D'), [
      (printerName: 'Farm', left: '0.2', right: '0.4'),
    ]);
    expect(fittedSides(printers, 'H2C'), isEmpty);
  });

  test('Auto goes where the sizes of every printer decide', () {
    final mixed = fittedSides([_h2d('Farm', '0.2', '0.4')], 'H2D');
    expect(autoSide(mixed, '0.4'), rightSide);
    expect(autoSide(mixed, '0.2'), leftSide);
    expect(autoSide(mixed, '0.6'), isNull);
    expect(autoSide(mixed, null), isNull);
    expect(autoSide(const [], '0.4'), isNull);
    final disagree = fittedSides([
      _h2d('A', '0.2', '0.4'),
      _h2d('B', '0.4', '0.2'),
    ], 'H2D');
    expect(autoSide(disagree, '0.4'), isNull);
    expect(resolvedSide(autoSideChoice, disagree, '0.4'), leftSide);
    expect(resolvedSide(autoSideChoice, mixed, '0.4'), rightSide);
    expect(resolvedSide(leftSide, mixed, '0.4'), leftSide);
  });

  test('the first printer a side does not fit is named', () {
    final fitted = fittedSides([
      _h2d('A', '0.4', '0.4'),
      _h2d('B', '0.2', '0.4'),
    ], 'H2D');
    final misfit = sideMisfit(fitted, leftSide, '0.4')!;
    expect(misfit.printerName, 'B');
    expect(misfitSize(misfit, leftSide), '0.2');
    expect(sideMisfit(fitted, rightSide, '0.4'), isNull);
    expect(sideMisfit(fitted, leftSide, null), isNull);
  });

  group('the flow default', () {
    test('needs the profile size only on the sides the slice uses', () {
      final printers = [_h2d('Farm', '0.2', '0.4')];
      expect(defaultNozzleFlows(printers, 'H2D', '0.4'), isNull);
      final right = defaultNozzleFlows(
        printers,
        'H2D',
        '0.4',
        usedSides: {rightSide},
      )!;
      expect(right.flows, [standardFlow, highFlow]);
      expect(right.printerName, 'Farm');
      expect(
        defaultNozzleFlows(printers, 'H2D', '0.4', usedSides: {leftSide}),
        isNull,
      );
    });

    test('skips a printer that cannot tell for the next one', () {
      final found = defaultNozzleFlows(
        [
          _p2s('Silent', [_n(0, '0.4')]),
          _p2s('Other size', [_n(0, '0.6', highFlow)]),
          _p2s('Talks', [_n(0, '0.4', highFlow)]),
        ],
        'P2S',
        '0.4',
      )!;
      expect(found.flows, [highFlow]);
      expect(found.printerName, 'Talks');
    });

    test('is nothing without a printer, a nozzle or a choice', () {
      expect(defaultNozzleFlows(const [], 'P2S', '0.4'), isNull);
      expect(
        defaultNozzleFlows([_p2s('Bare', const [])], 'P2S', '0.4'),
        isNull,
      );
      expect(
        defaultNozzleFlows(
          [
            _p2s('Mini', [_n(0, '0.4', standardFlow)]),
          ],
          'A1 Mini',
          '0.4',
        ),
        isNull,
      );
    });

    test('reads a rack as one nozzle where its nozzles of the size agree', () {
      LoadedSpoolPrinter h2c(List<LoadedSpoolNozzle> rack) =>
          LoadedSpoolPrinter(
            id: 1,
            name: 'Rack',
            nozzles: [_n(1, '0.4', standardFlow)],
            rack: rack,
          );
      final agreed = defaultNozzleFlows(
        [
          h2c([
            _n(0, '0.4', highFlow),
            _n(0, '0.4', highFlow),
            _n(0, '0.6', standardFlow),
          ]),
        ],
        'H2C',
        '0.4',
      );
      expect(agreed?.flows, [standardFlow, highFlow]);
      for (final rack in [
        <LoadedSpoolNozzle>[],
        [_n(0, '0.4', highFlow), _n(0, '0.4', standardFlow)],
        [_n(0, '0.4', highFlow), _n(0, '0.4')],
        [_n(0, '0.6', highFlow)],
      ]) {
        expect(defaultNozzleFlows([h2c(rack)], 'H2C', '0.4'), isNull);
      }
    });
  });

  group('reading the row', () {
    test('takes the nozzles and the rack, and notes the key', () {
      final p = LoadedSpoolPrinter.fromJson({
        'id': 3,
        'name': 'Farm',
        'nozzles': [
          {'extruder_id': 1, 'diameter': '0.4', 'flow': 'High Flow'},
          {'extruder_id': 0, 'diameter': null, 'flow': null},
        ],
        'rack': <Object>[],
      });
      expect(p.nozzles.map((n) => n.extruderId), [1, 0]);
      expect(p.nozzles.first.flow, highFlow);
      expect(p.nozzles.last.diameter, isNull);
      expect(p.reportsRack, isTrue);
    });

    test('an older server\'s row has neither', () {
      final p = LoadedSpoolPrinter.fromJson({'id': 3, 'name': 'Old'});
      expect(p.nozzles, isEmpty);
      expect(p.rack, isEmpty);
      expect(p.reportsRack, isFalse);
    });
  });
}
