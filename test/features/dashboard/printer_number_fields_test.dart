import 'package:bambuddy_mobile/features/dashboard/add_printer_screen.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('a priority is up to six ASCII digits', () {
    expect(parseDispatchPriority(' 100000 '), 100000);
    expect(parseDispatchPriority('0'), 0);
    for (final odd in ['', '  ', '0x10', '+5', '-1', '1e3', '1.5', '1234567']) {
      expect(parseDispatchPriority(odd), isNull, reason: odd);
    }
  });

  group('dispatchPriorityIsValid', () {
    test('a whole number from 0 to the server\'s ceiling, or empty', () {
      for (final ok in ['', '  ', '0', '7', ' 12 ', '100000']) {
        expect(dispatchPriorityIsValid(ok), isTrue, reason: '"$ok"');
      }
    });

    test('anything else is refused before the server 422s it', () {
      for (final bad in [
        '-1',
        '100001',
        '1.5',
        '1,5',
        'abc',
        '1e3',
        '٣',
        '0x10',
        '+5',
        '-0',
        '1000000',
      ]) {
        expect(dispatchPriorityIsValid(bad), isFalse, reason: '"$bad"');
      }
    });
  });

  test('a capacity is up to three ASCII digits, and zero is none', () {
    expect(parsePlateCapacity(' 999 '), 999);
    for (final none in ['', '0', '000', '0x1', '+5', '1e2', '1000']) {
      expect(parsePlateCapacity(none), isNull, reason: none);
    }
    for (final ok in ['', '  ', '0', '7', ' 999 ']) {
      expect(plateCapacityIsValid(ok), isTrue, reason: '"$ok"');
    }
    expect(plateCapacityIsValid('1000'), isFalse);
    expect(plateCapacityIsValid('0x1'), isFalse);
  });
}
