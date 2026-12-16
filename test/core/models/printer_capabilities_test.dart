import 'package:bambuddy_mobile/core/models/printer_capabilities.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('printer_capabilities', () {
    // The add form stores "H2D Pro" with its space, which the server strips
    // before matching (`_normalize_model`, #3335).
    test('an H2D Pro as it is stored has its flap and two nozzles', () {
      for (final model in ['H2D Pro', 'h2d pro', 'H2D-Pro', ' H2D Pro ']) {
        expect(supportsAirduct(model), isTrue, reason: model);
        expect(hasDualNozzle(model), isTrue, reason: model);
      }
      for (final model in ['H2S', 'H3C', 'X1C', '', null]) {
        expect(hasDualNozzle(model), isFalse, reason: '$model');
      }
    });

    test('the offset calibration is for two nozzles and for a hotend rack', () {
      for (final model in ['H2D', 'H2C', 'X2D', 'N6', 'H3C', 'N10', 'P3C']) {
        expect(supportsNozzleOffsetCali(model), isTrue, reason: model);
      }
      for (final model in ['N11', 'p 3c', 'H3C ']) {
        expect(supportsNozzleOffsetCali(model), isTrue, reason: model);
      }
      for (final model in [
        'H2S',
        'P1S',
        'X1C',
        'A1',
        'P2S',
        'Voron',
        '',
        null,
      ]) {
        expect(supportsNozzleOffsetCali(model), isFalse, reason: '$model');
      }
    });

    group('supportsAirduct', () {
      test('returns true for models with airduct flap', () {
        expect(supportsAirduct('P2S'), isTrue);
        expect(supportsAirduct('X2D'), isTrue);
        expect(supportsAirduct('H2C'), isTrue);
        expect(supportsAirduct('H2D'), isTrue);
        expect(supportsAirduct('N7'), isTrue);
        expect(supportsAirduct('N6'), isTrue);
      });

      test('the H3C, by name and by its N10 code', () {
        expect(supportsAirduct('H3C'), isTrue);
        expect(supportsAirduct('N10'), isTrue);
      });

      test('the P3C, by name and by its N11 code', () {
        expect(supportsAirduct('P3C'), isTrue);
        expect(supportsAirduct('N11'), isTrue);
      });

      test('normalizes case and surrounding whitespace', () {
        expect(supportsAirduct('  p2s  '), isTrue);
        expect(supportsAirduct('h2d'), isTrue);
      });

      test('returns false for models without airduct flap', () {
        expect(supportsAirduct('X1C'), isFalse);
        expect(supportsAirduct('P1S'), isFalse);
        expect(supportsAirduct('A1'), isFalse);
        expect(supportsAirduct(null), isFalse);
      });
    });
  });

  group('isBedSlinger', () {
    test('A1 family and A2L, in every spelling the server stores', () {
      for (final m in ['A1', 'A1 mini', 'A1-Mini', 'A1M', 'A2L', 'N1', 'N2S']) {
        expect(isBedSlinger(m), isTrue, reason: m);
      }
      for (final m in ['N9', 'A04', 'A11', 'A12']) {
        expect(isBedSlinger(m), isTrue, reason: m);
      }
    });

    test('bed-on-Z printers and missing models are not', () {
      for (final m in ['X1C', 'P1S', 'P2S', 'H2D', 'H2C', 'X1E', '', null]) {
        expect(isBedSlinger(m), isFalse, reason: '$m');
      }
    });
  });
}
