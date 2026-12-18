import 'package:bambuddy_mobile/core/models/spool_nozzle_range.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('readNozzleRange', () {
    test('reads a range, spaces around the numbers included', () {
      expect(readNozzleRange('190', ' 230 ').range, (min: 190, max: 230));
      expect(readNozzleRange('1', '500').range, (min: 1, max: 500));
      expect(readNozzleRange('220', '220').range, (min: 220, max: 220));
    });

    test('two blanks are no range and no error', () {
      for (final blank in ['', '   ']) {
        final read = readNozzleRange(blank, blank);
        expect(read.range, isNull);
        expect(read.error, isNull);
      }
    });

    test('one end alone is not a range', () {
      expect(readNozzleRange('190', '').error, NozzleRangeError.incomplete);
      expect(readNozzleRange(' ', '230').error, NozzleRangeError.incomplete);
    });

    test('refuses what is not whole degrees from 1 to 500, ascending', () {
      for (final (min, max) in [
        ('0', '200'),
        ('-5', '200'),
        ('200', '501'),
        ('230', '190'),
        ('190.5', '230'),
        ('190,5', '230'),
        ('abc', '230'),
        ('190', '99999999999999999999'),
      ]) {
        final read = readNozzleRange(min, max);
        expect(read.error, NozzleRangeError.invalid, reason: '$min-$max');
        expect(read.range, isNull, reason: '$min-$max');
      }
    });
  });
}
