import 'package:bambuddy_mobile/core/models/printer.dart';
import 'package:bambuddy_mobile/core/models/printer_provider.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers.dart';

Map<String, dynamic> row(String provider) =>
    (readFixture('printbuddy/printers_list.json') as List)
        .cast<Map<String, dynamic>>()
        .firstWhere((r) => r['provider'] == provider);

void main() {
  group('PrinterProvider.fromWire', () {
    test('every provider Printbuddy accepts has an entry, by its wire value', () {
      // `printbuddy/services/printer_providers/factory.py::SUPPORTED_PROVIDERS`.
      const wire = [
        'bambu',
        'klipper',
        'mainsail',
        'fluidd',
        'prusalink',
        'prusaconnect',
        'elegoo_sdcp',
        'octoprint',
      ];
      for (final id in wire) {
        final provider = PrinterProvider.fromWire(id);
        expect(provider.known, isTrue, reason: id);
        expect(provider.id, id);
      }
      expect(PrinterProvider.registry.map((p) => p.id), wire);
    });

    test(
      'nothing, empty and blank are a Bambu: every printer of a Bambuddy',
      () {
        for (final raw in <Object?>[null, '', '   ', 7, true, <String>[]]) {
          expect(
            PrinterProvider.fromWire(raw),
            PrinterProvider.bambu,
            reason: '$raw',
          );
        }
      },
    );

    test('the spelling is the server\'s: trimmed and lower-cased', () {
      expect(PrinterProvider.fromWire('  Klipper '), PrinterProvider.klipper);
      expect(
        PrinterProvider.fromWire('ELEGOO_SDCP'),
        PrinterProvider.elegooSdcp,
      );
    });

    test('a value this build has never seen is kept, unknown, not guessed', () {
      final p = PrinterProvider.fromWire('Acme_3000');

      expect(p.known, isFalse);
      expect(p.id, 'acme_3000');
      expect(p.isBambu, isFalse);
      expect(p.isMoonraker, isFalse);
      expect(p, PrinterProvider.fromWire('acme_3000'), reason: 'equal by id');
      expect(p, isNot(PrinterProvider.bambu));
    });

    test('Moonraker is one firmware reached three ways', () {
      expect(PrinterProvider.klipper.isMoonraker, isTrue);
      expect(PrinterProvider.mainsail.isMoonraker, isTrue);
      expect(PrinterProvider.fluidd.isMoonraker, isTrue);
      expect(PrinterProvider.octoprint.isMoonraker, isFalse);
      expect(PrinterProvider.bambu.isMoonraker, isFalse);
    });
  });

  group('Printer.fromJson on what Printbuddy sends', () {
    test('every provider\'s captured row decodes, and says what it is', () {
      expect(Printer.fromJson(row('bambu')).provider, PrinterProvider.bambu);
      expect(
        Printer.fromJson(row('klipper')).provider,
        PrinterProvider.klipper,
      );
      expect(
        Printer.fromJson(row('octoprint')).provider,
        PrinterProvider.octoprint,
      );
    });

    test('an HTTP provider names where its firmware is reached', () {
      final klipper = Printer.fromJson(row('klipper'));

      expect(klipper.apiUrl, startsWith('http://'));
      expect(klipper.apiUrl, endsWith(':7125'));
      expect(Printer.fromJson(row('bambu')).apiUrl, isNull);
    });

    test('a row from a Bambuddy has no provider and is a Bambu', () {
      final bambuddy = Printer.fromJson(
        (readFixture('printers_list.json') as List)
            .cast<Map<String, dynamic>>()
            .first,
      );

      expect(bambuddy.provider, PrinterProvider.bambu);
      expect(bambuddy.apiUrl, isNull);
      expect(bambuddy.powerWatts, isNull);
    });

    test('a provider from a newer Printbuddy does not crash the row', () {
      final printer = Printer.fromJson({
        ...row('klipper'),
        'provider': 'creality_next',
      });

      expect(printer.provider.known, isFalse);
      expect(printer.provider.id, 'creality_next');
      expect(printer.name, 'Contract Klipper');
    });

    test('power and the picture are read leniently', () {
      final printer = Printer.fromJson({
        ...row('klipper'),
        'power_watts': '125.5',
        'custom_image_filename': 'printer_2.png',
      });

      expect(printer.powerWatts, 125.5);
      expect(printer.customImageFilename, 'printer_2.png');
      expect(
        Printer.fromJson({...row('klipper'), 'power_watts': 'lots'}).powerWatts,
        isNull,
      );
    });

    test(
      'the provider\'s secret key is on the wire, and the model only notes that',
      () {
        // `auth_token` is the provider's API secret, sent to a caller with
        // `printers:update`; the model sees its key through `servedKeys` and
        // nothing else (`printer_secret_guard_test` keeps it that way).
        expect(
          Printer.fromJson(row('octoprint')).servedKeys,
          contains('auth_token'),
        );
      },
    );
  });
}
