import 'package:bambuddy_mobile/features/dashboard/add_printer_screen.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('a priority is up to six ASCII digits', () {
    expect(parseDispatchPriority(' 100000 '), 100000);
    expect(parseDispatchPriority('0'), 0);
    for (final odd in ['', '  ', '0x10', '+5', '-1', '1e3', '1.5', '1234567']) {
      expect(parseDispatchPriority(odd), isNull, reason: odd);
    }
    expect(dispatchPriorityIsValid(''), isTrue);
    expect(dispatchPriorityIsValid('100001'), isFalse);
  });

  test('a capacity is up to three ASCII digits, and zero is none', () {
    expect(parsePlateCapacity(' 999 '), 999);
    for (final none in ['', '0', '000', '0x1', '+5', '1e2', '1000']) {
      expect(parsePlateCapacity(none), isNull, reason: none);
    }
    expect(plateCapacityIsValid(''), isTrue);
    expect(plateCapacityIsValid('0'), isTrue);
    expect(plateCapacityIsValid('1000'), isFalse);
    expect(plateCapacityIsValid('0x1'), isFalse);
  });
}
