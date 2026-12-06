import 'package:bambuddy_mobile/core/models/printer.dart';
import 'package:bambuddy_mobile/core/models/printer_create.dart';
import 'package:flutter_test/flutter_test.dart';

/// `require_plate_clear` (server #2860, 1.3.3): a printer's own answer to the
/// app-wide setting. An older server drops it on a `PATCH`, so the key's presence
/// is the only thing that may switch the editor's select and the write on.
void main() {
  Printer printer(Map<String, dynamic> extra) =>
      Printer.fromJson({'id': 1, 'name': 'X1C', ...extra});

  PrinterUpdate update({bool? policy, bool send = true}) => PrinterUpdate(
    name: 'X1',
    ipAddress: '10.0.0.2',
    autoArchive: true,
    isActive: true,
    location: null,
    requirePlateClear: policy,
    served: send ? {PrinterKey.requirePlateClear} : const {},
  );

  group('Printer.requirePlateClear', () {
    test(
      'null still says the server knows the field and follows the setting',
      () {
        final p = printer({'require_plate_clear': null});

        expect(p.servesRequirePlateClear, isTrue);
        expect(p.requirePlateClear, isNull);
      },
    );

    test('on and off are read apart from "follow the setting"', () {
      expect(printer({'require_plate_clear': true}).requirePlateClear, isTrue);
      expect(
        printer({'require_plate_clear': false}).requirePlateClear,
        isFalse,
      );
    });

    test('an older server sends no key at all', () {
      final p = printer(const {});

      expect(p.servesRequirePlateClear, isFalse);
      expect(p.requirePlateClear, isNull);
    });
  });

  group('PrinterUpdate.requirePlateClear', () {
    test('is sent as the three values the server knows', () {
      expect(update(policy: true).toJson()['require_plate_clear'], isTrue);
      expect(update(policy: false).toJson()['require_plate_clear'], isFalse);
      // Null is a real answer here: it hands the decision back to the setting.
      final json = update().toJson();
      expect(json.containsKey('require_plate_clear'), isTrue);
      expect(json['require_plate_clear'], isNull);
    });

    test('is left out for a server that never served it', () {
      expect(
        update(
          policy: true,
          send: false,
        ).toJson().containsKey('require_plate_clear'),
        isFalse,
      );
    });
  });
}
