import 'package:bambuddy_mobile/core/printers/bed_jog.dart';
import 'package:flutter_test/flutter_test.dart';

double? up(String? model, BedJogConvention c) =>
    bedJogDistance(up: true, step: 10, model: model, convention: c);

double? down(String? model, BedJogConvention c) =>
    bedJogDistance(up: false, step: 10, model: model, convention: c);

void main() {
  group('bedJogDependsOnServer mirrors the old A1_MODELS lookup', () {
    test('the six names the old server flipped', () {
      for (final m in ['A1', 'a1 mini', ' A1-MINI ', 'A1MINI', 'N1', 'n2s']) {
        expect(bedJogDependsOnServer(m), isTrue, reason: m);
      }
    });

    test('bed-slingers the old server never flipped', () {
      // A2L and the alternate codes were missing from its list; "A1M" did not
      // survive `.strip().upper()` either.
      for (final m in ['A2L', 'A1M', 'N9', 'A04', 'A11', 'A12', 'X1C', null]) {
        expect(bedJogDependsOnServer(m), isFalse, reason: '$m');
      }
    });
  });

  group('bedJogDistance', () {
    test('bed-on-Z: up raises the plate and closes the gap, on any server', () {
      for (final c in BedJogConvention.values) {
        expect(up('X1C', c), -10);
        expect(down('X1C', c), 10);
      }
    });

    test('A2L: up lifts the toolhead, on any server', () {
      for (final c in BedJogConvention.values) {
        expect(up('A2L', c), 10);
        expect(down('A2L', c), -10);
      }
    });

    test('A1 on a flipping server keeps what the app always sent', () {
      expect(up('A1 mini', BedJogConvention.flippedOnA1), -10);
      expect(down('A1 mini', BedJogConvention.flippedOnA1), 10);
    });

    test('A1 on a fixed server opens the gap for up', () {
      expect(up('A1', BedJogConvention.direct), 10);
      expect(down('A1', BedJogConvention.direct), -10);
    });

    test('A1 with the convention unknown sends nothing', () {
      expect(up('A1', BedJogConvention.unknown), isNull);
      expect(down('N2S', BedJogConvention.unknown), isNull);
    });

    test(
      'no model sends nothing: plate or toolhead, the gaps are opposite',
      () {
        for (final c in BedJogConvention.values) {
          expect(up(null, c), isNull);
          expect(down('  ', c), isNull);
        }
      },
    );
  });

  group('a machine that is not a Bambu', () {
    test('Z+ is +step and Z− is −step, whatever the model or the server', () {
      for (final model in [null, '', 'A1', 'P1S', 'Voron 2.4']) {
        for (final convention in BedJogConvention.values) {
          expect(
            bedJogDistance(
              up: true,
              step: 10,
              model: model,
              convention: convention,
              bambu: false,
            ),
            10,
            reason: '$model $convention',
          );
          expect(
            bedJogDistance(
              up: false,
              step: 10,
              model: model,
              convention: convention,
              bambu: false,
            ),
            -10,
            reason: '$model $convention',
          );
        }
      }
    });

    test('a Bambu is unchanged: no model, no answer', () {
      expect(
        bedJogDistance(
          up: true,
          step: 10,
          model: null,
          convention: BedJogConvention.direct,
        ),
        isNull,
      );
    });
  });
}
