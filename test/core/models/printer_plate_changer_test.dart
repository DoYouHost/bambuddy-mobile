import 'package:bambuddy_mobile/core/models/printer.dart';
import 'package:bambuddy_mobile/core/models/printer_create.dart';
import 'package:flutter_test/flutter_test.dart';

/// The plate changer's three fields (server #3575, 1.3.3). An older server drops
/// them on a `PATCH`, so `plate_capacity` being in the row is the only thing that
/// may switch the editor's fields and the write on.
void main() {
  Printer printer(Map<String, dynamic> extra) =>
      Printer.fromJson({'id': 1, 'name': 'A1', ...extra});

  PrinterUpdate update({int? capacity, bool show = true, bool send = true}) =>
      PrinterUpdate(
        name: 'A1',
        ipAddress: '10.0.0.2',
        autoArchive: true,
        isActive: true,
        location: null,
        plateCapacity: capacity,
        plateChangerShowCount: show,
        served: send
            ? {PrinterKey.plateCapacity, PrinterKey.plateChangerShowCount}
            : const {},
      );

  group('Printer plate changer', () {
    test('a changer is read with its count and the display flag', () {
      final p = printer({
        'plate_capacity': 10,
        'plates_remaining': 3,
        'plate_changer_show_count': false,
      });

      expect(p.servesPlateChanger, isTrue);
      expect(p.plateCapacity, 10);
      expect(p.platesLeft, 3);
      expect(p.plateChangerShowCount, isFalse);
    });

    test('no changer: the key is there, null, and nothing is counted', () {
      final p = printer({'plate_capacity': null, 'plates_remaining': null});

      expect(p.servesPlateChanger, isTrue);
      expect(p.platesLeft, isNull);
      expect(p.plateChangerShowCount, isTrue);
    });

    test('a capacity with no count reads as empty, as the scheduler does', () {
      expect(printer({'plate_capacity': 10}).platesLeft, 0);
    });

    test('the count is held between zero and the capacity', () {
      expect(
        printer({'plate_capacity': 10, 'plates_remaining': -2}).platesLeft,
        0,
      );
      expect(
        printer({'plate_capacity': 10, 'plates_remaining': 12}).platesLeft,
        10,
      );
    });

    test('a capacity below one is no changer, and does not throw', () {
      // The server refuses to store one, but a row read back is not checked.
      for (final capacity in [0, -1]) {
        final p = printer({'plate_capacity': capacity, 'plates_remaining': 2});

        expect(p.platesLeft, isNull, reason: 'capacity $capacity');
      }
    });

    test('an older server sends no key at all', () {
      final p = printer(const {});

      expect(p.servesPlateChanger, isFalse);
      expect(p.platesLeft, isNull);
    });
  });

  group('PrinterUpdate plate changer', () {
    test('sends the capacity and the flag, and never the count', () {
      final json = update(capacity: 10, show: false).toJson();

      expect(json['plate_capacity'], 10);
      expect(json['plate_changer_show_count'], isFalse);
      expect(json.containsKey('plates_remaining'), isFalse);
    });

    test('null capacity turns counting off', () {
      final json = update().toJson();

      expect(json.containsKey('plate_capacity'), isTrue);
      expect(json['plate_capacity'], isNull);
    });

    test('a capacity outside 1 to 999 is held to the server\'s bounds', () {
      expect(update(capacity: 5000).toJson()['plate_capacity'], 999);
      expect(update(capacity: 0).toJson()['plate_capacity'], 1);
    });

    test(
      'a key left out of served is not sent, so an unchanged field stays home',
      () {
        final json = PrinterUpdate(
          name: 'A1',
          ipAddress: '10.0.0.2',
          autoArchive: true,
          isActive: true,
          location: null,
          plateCapacity: 10,
          served: {PrinterKey.plateChangerShowCount},
        ).toJson();

        expect(json.containsKey('plate_capacity'), isFalse);
        expect(json['plate_changer_show_count'], isTrue);
      },
    );

    test('is left out for a server that never served it', () {
      final json = update(capacity: 10, send: false).toJson();

      expect(json.containsKey('plate_capacity'), isFalse);
      expect(json.containsKey('plate_changer_show_count'), isFalse);
    });
  });
}
