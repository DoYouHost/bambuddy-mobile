import 'package:bambuddy_mobile/core/models/air_purifier.dart';
import 'package:bambuddy_mobile/core/models/printer_status.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  // The shape `AirPurifierStatus` serialises to (schemas/printer.py).
  const full = <String, dynamic>{
    'mode': 'silent',
    'pm25': 12,
    'fan_rpm': 900,
    'filter_used': 180,
    'filter_life': 720,
    'filter_used_percent': 25,
  };

  group('airPurifierFromJson', () {
    test('reads every field', () {
      final p = airPurifierFromJson(full)!;
      expect(p.knownMode, AirPurifierMode.silent);
      expect(p.pm25, 12);
      expect(p.fanRpm, 900);
      expect(p.filterUsed, 180);
      expect(p.filterLife, 720);
      expect(p.filterUsedPercent, 25);
    });

    test('null or a non-object is no purifier', () {
      expect(airPurifierFromJson(null), isNull);
      expect(airPurifierFromJson('nonsense'), isNull);
      expect(airPurifierFromJson(const <Object>[]), isNull);
    });

    test('a purifier that has reported little keeps the rest null', () {
      final p = airPurifierFromJson({'mode': null, 'pm25': 3})!;
      expect(p.knownMode, isNull);
      expect(p.pm25, 3);
      expect(p.fanRpm, isNull);
      expect(p.filterUsedPercent, isNull);
    });

    test('odd types do not throw', () {
      final p = airPurifierFromJson({
        'mode': 7,
        'pm25': '64',
        'fan_rpm': true,
        'filter_used': <Object>[],
      })!;
      expect(p.knownMode, isNull);
      expect(p.pm25, 64);
      expect(p.fanRpm, isNull);
      expect(p.filterUsed, isNull);
    });

    test('a mode this app does not know is kept as sent', () {
      final p = airPurifierFromJson({...full, 'mode': 'turbo'})!;
      expect(p.mode, 'turbo');
      expect(p.knownMode, isNull);
      expect(p.tone, AirPurifierTone.normal);
    });

    test('modes are offered in the web order', () {
      expect(AirPurifierMode.values.map((m) => m.wire), [
        'auto',
        'max',
        'standard',
        'silent',
        'off',
      ]);
    });
  });

  group('tone', () {
    AirPurifierTone tone(int? pm25, [String mode = 'auto']) =>
        AirPurifierState(mode: mode, pm25: pm25).tone;

    test('turns over 50 and over 100, not at them', () {
      expect(tone(null), AirPurifierTone.normal);
      expect(tone(50), AirPurifierTone.normal);
      expect(tone(51), AirPurifierTone.elevated);
      expect(tone(100), AirPurifierTone.elevated);
      expect(tone(101), AirPurifierTone.high);
    });

    test('off is muted, unless the air is dirty', () {
      expect(tone(null, 'off'), AirPurifierTone.off);
      expect(tone(50, 'off'), AirPurifierTone.off);
      expect(tone(51, 'off'), AirPurifierTone.elevated);
      expect(tone(300, 'off'), AirPurifierTone.high);
    });
  });

  group('on a printer status', () {
    Map<String, dynamic> frame({Object? purifier = _absent, bool on = true}) =>
        {
          'id': 1,
          'connected': on,
          'state': on ? 'IDLE' : null,
          if (purifier != _absent) 'air_purifier': purifier,
        };
    final attached = PrinterStatus.fromJson(frame(purifier: full));

    test('is read from air_purifier', () {
      expect(attached.airPurifier?.pm25, 12);
    });

    test('an older server sends no key: no purifier', () {
      expect(PrinterStatus.fromJson(frame()).airPurifier, isNull);
    });

    test('a frame with null takes a removed purifier away', () {
      final after = PrinterStatus.fromJson(frame(purifier: null));
      expect(after.mergedWith(attached).airPurifier, isNull);
    });

    test('an offline printer shows none, whatever the server still holds', () {
      final gone = PrinterStatus.fromJson(frame(purifier: full, on: false));
      expect(gone.mergedWith(attached).airPurifier, isNull);
      expect(gone.mergedWith(null).airPurifier, isNull);
    });

    test('releasing the plate gate keeps it', () {
      expect(attached.plateGateCleared().airPurifier, attached.airPurifier);
    });

    test('statuses that differ only in the purifier are not equal', () {
      final same = PrinterStatus.fromJson(frame(purifier: full));
      final other = PrinterStatus.fromJson(
        frame(purifier: {...full, 'pm25': 13}),
      );
      expect(attached, same);
      expect(attached.hashCode, same.hashCode);
      expect(attached, isNot(other));
    });
  });
}

const _absent = Object();
