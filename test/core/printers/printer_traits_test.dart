import 'package:bambuddy_mobile/core/models/printer.dart';
import 'package:bambuddy_mobile/core/models/printer_provider.dart';
import 'package:bambuddy_mobile/core/models/printer_status.dart';
import 'package:bambuddy_mobile/core/printers/printer_traits.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers.dart';

Printer printer(PrinterProvider provider, {String? model}) =>
    Printer(id: 1, name: 'p', provider: provider, model: model);

PrinterStatus status(Map<String, dynamic> json) =>
    PrinterStatus.fromJson({'id': 1, ...json});

Map<String, dynamic> fixture(String name) =>
    readFixture('printbuddy/status_$name.json') as Map<String, dynamic>;

void main() {
  group('a Bambu, from either server', () {
    final p = printer(PrinterProvider.bambu, model: 'X1C');

    test('has its light, its door and its HMS before anything is known', () {
      final t = traitsOf(p, null);

      expect(t.hasChamberLight, isTrue);
      expect(t.hasDoorSensor, isTrue);
      expect(t.hasHms, isTrue);
      expect(t.bambuModel, 'X1C');
    });

    test('takes its hardware from the Bambu table', () {
      expect(
        traitsOf(printer(PrinterProvider.bambu, model: 'P2S'), null).hasAirduct,
        isTrue,
      );
      expect(
        traitsOf(printer(PrinterProvider.bambu, model: 'X1C'), null).hasAirduct,
        isFalse,
      );
      expect(
        traitsOf(printer(PrinterProvider.bambu, model: 'H2D'), null).dualNozzle,
        isTrue,
      );
      expect(
        traitsOf(
          printer(PrinterProvider.bambu, model: 'A1 mini'),
          null,
        ).bedSlinger,
        isTrue,
      );
    });

    test('the row\'s model outranks a frame\'s, as the cards always read it', () {
      // The row always names the model; a frame does only once the socket is up,
      // and may carry an internal code instead.
      final t = traitsOf(
        printer(PrinterProvider.bambu, model: 'X1C'),
        status({'model': 'H2D'}),
      );

      expect(t.bambuModel, 'X1C');
      expect(t.dualNozzle, isFalse);
    });

    test('a frame\'s model stands in where the row has none', () {
      final t = traitsOf(
        printer(PrinterProvider.bambu),
        status({'model': 'H2D'}),
      );

      expect(t.bambuModel, 'H2D');
      expect(t.dualNozzle, isTrue);
    });

    test('a blank model is no model, on either side', () {
      // Before this a blank frame model shadowed the row's, and a merge kept it.
      for (final blank in ['', '   ']) {
        final fromFrame = traitsOf(
          printer(PrinterProvider.bambu, model: 'H2D'),
          status({'model': blank}),
        );
        final fromRow = traitsOf(
          printer(PrinterProvider.bambu, model: blank),
          status({'model': 'H2D'}),
        );

        expect(fromFrame.bambuModel, 'H2D', reason: 'blank frame "$blank"');
        expect(fromFrame.dualNozzle, isTrue);
        expect(fromRow.bambuModel, 'H2D', reason: 'blank row "$blank"');
      }
      expect(
        traitsOf(printer(PrinterProvider.bambu, model: ''), null).bambuModel,
        isNull,
      );
    });

    test('a Bambuddy row (no provider at all) is the same', () {
      final t = traitsOf(const Printer(id: 1, name: 'p', model: 'P1S'), null);

      expect(t.provider, PrinterProvider.bambu);
      expect(t.hasChamberLight, isTrue);
    });

    test('an explicit "no light" from the server is believed', () {
      expect(
        traitsOf(p, status({'chamber_light_supported': false})).hasChamberLight,
        isFalse,
      );
    });
  });

  group('a machine that is not a Bambu', () {
    test('its free-text model is never looked up in the Bambu table', () {
      // "P2S" is a Bambu; a Voron someone named that is not one.
      for (final provider in [
        PrinterProvider.klipper,
        PrinterProvider.octoprint,
        PrinterProvider.prusalink,
        PrinterProvider.fromWire('acme'),
      ]) {
        final t = traitsOf(printer(provider, model: 'P2S'), null);

        expect(t.bambuModel, isNull, reason: provider.id);
        expect(t.hasAirduct, isFalse, reason: provider.id);
        expect(t.dualNozzle, isFalse, reason: provider.id);
        expect(t.bedSlinger, isFalse, reason: provider.id);
      }
    });

    test('has no door sensor, whatever the constant false says', () {
      final t = traitsOf(
        printer(PrinterProvider.klipper),
        status({'door_open': false}),
      );

      expect(t.hasDoorSensor, isFalse);
    });

    test('has no light unless it says it does; null is not a yes', () {
      final klipper = printer(PrinterProvider.klipper);

      expect(traitsOf(klipper, null).hasChamberLight, isFalse);
      expect(
        traitsOf(
          klipper,
          status({'chamber_light_supported': null}),
        ).hasChamberLight,
        isFalse,
      );
      expect(
        traitsOf(
          klipper,
          status({'chamber_light_supported': false}),
        ).hasChamberLight,
        isFalse,
      );
      expect(
        traitsOf(
          klipper,
          status({'chamber_light_supported': true}),
        ).hasChamberLight,
        isTrue,
      );
    });

    test('has an HMS panel only once it has a fault to put in it', () {
      final klipper = printer(PrinterProvider.klipper);
      final fault = status({
        'hms_errors': [
          {'code': '0x1', 'attr': 1, 'module': 1, 'severity': 1},
        ],
      });

      expect(traitsOf(klipper, null).hasHms, isFalse);
      expect(
        traitsOf(klipper, status({'hms_errors': const []})).hasHms,
        isFalse,
      );
      expect(traitsOf(klipper, fault).hasHms, isTrue);
    });
  });

  group('the chamber heater', () {
    test(
      'is what the machine reports: Bambu\'s flag or the provider\'s detection',
      () {
        final klipper = printer(PrinterProvider.klipper);

        expect(traitsOf(klipper, null).hasChamberHeater, isFalse);
        expect(
          traitsOf(
            klipper,
            status({'chamber_heater_supported': true}),
          ).hasChamberHeater,
          isTrue,
        );
        expect(
          traitsOf(
            klipper,
            status({'supports_chamber_heater': true}),
          ).hasChamberHeater,
          isTrue,
        );
        expect(
          traitsOf(
            klipper,
            status({
              'chamber_heater_supported': false,
              'supports_chamber_heater': false,
            }),
          ).hasChamberHeater,
          isFalse,
        );
      },
    );
  });

  group('filament units', () {
    test('come from the payload, never from the provider', () {
      final u1 = traitsOf(
        printer(PrinterProvider.klipper),
        PrinterStatus.fromJson(fixture('snapmaker_u1')),
      );
      final klipper = traitsOf(
        printer(PrinterProvider.klipper),
        PrinterStatus.fromJson(fixture('klipper')),
      );
      final bambu = traitsOf(
        printer(PrinterProvider.bambu),
        PrinterStatus.fromJson(fixture('bambu')),
      );

      expect(
        u1.hasAms,
        isTrue,
        reason: 'a Snapmaker U1 reports its feeders there',
      );
      expect(klipper.hasAms, isFalse);
      expect(bambu.hasAms, isTrue);
      expect(traitsOf(printer(PrinterProvider.bambu), null).hasAms, isFalse);
    });

    test('tool slots and a Z offset are read off what was reported', () {
      final t = traitsOf(
        printer(PrinterProvider.klipper),
        status({
          'tool_slots': [
            {'id': 0},
          ],
          'z_offset': 0.1,
        }),
      );

      expect(t.usesToolSlots, isTrue);
      expect(t.hasZOffset, isTrue);
      expect(
        traitsOf(printer(PrinterProvider.klipper), null).usesToolSlots,
        isFalse,
      );
      expect(
        traitsOf(printer(PrinterProvider.klipper), null).hasZOffset,
        isFalse,
      );
    });
  });

  test('nothing known about either is a Bambu that has said nothing', () {
    final t = traitsOf(null, null);

    expect(t.provider, PrinterProvider.bambu);
    expect(t.hasAms, isFalse);
    expect(t.hasAirduct, isFalse);
    expect(t.dualNozzle, isFalse);
    expect(t.hasChamberHeater, isFalse);
  });

  group(
    'what the provider\'s route can do (server routes, measured on a Klipper and an OctoPrint)',
    () {
      // One row per provider: speed, skip objects, G-code (every jog and home),
      // nozzle and bed targets, the part fan.
      const table = <String, (bool, bool, bool, bool, bool, bool)>{
        'bambu': (true, true, true, true, true, true),
        'klipper': (false, false, true, true, true, true),
        'mainsail': (false, false, true, true, true, true),
        'fluidd': (false, false, true, true, true, true),
        'octoprint': (false, false, true, true, true, true),
        'prusalink': (false, false, true, true, true, false),
        'prusaconnect': (false, false, true, true, true, false),
        'elegoo_sdcp': (false, false, false, false, false, true),
      };

      for (final MapEntry(key: id, value: row) in table.entries) {
        test(id, () {
          final t = traitsOf(printer(PrinterProvider.fromWire(id)), null);
          expect((
            t.canSetSpeed,
            t.canSkipObjects,
            t.canSendGcode,
            t.canSetNozzleTemp,
            t.canSetBedTemp,
            t.canSetFan,
          ), row);
        });
      }

      test('every provider this build knows has a row', () {
        expect(
          PrinterProvider.registry.map((p) => p.id).toSet(),
          table.keys.toSet(),
        );
      });

      test('a provider nobody measured is offered no control', () {
        final t = traitsOf(
          printer(PrinterProvider.fromWire('creality_cloud')),
          null,
        );
        expect(t.canSetSpeed || t.canSkipObjects || t.canSendGcode, isFalse);
        expect(t.canSetNozzleTemp || t.canSetBedTemp || t.canSetFan, isFalse);
      });

      test('a Bambu\'s four fans, a Klipper\'s part fan only', () {
        final bambu = traitsOf(
          printer(PrinterProvider.bambu, model: 'X1C'),
          null,
        );
        for (final fan in ['part', 'aux', 'aux2', 'chamber']) {
          expect(bambu.canSetFanOf(fan), isTrue, reason: fan);
        }
        final klipper = traitsOf(printer(PrinterProvider.klipper), null);
        expect(klipper.canSetFanOf('part'), isTrue);
        for (final fan in ['aux', 'aux2', 'chamber']) {
          expect(klipper.canSetFanOf(fan), isFalse, reason: fan);
        }
        final prusa = traitsOf(printer(PrinterProvider.prusalink), null);
        expect(prusa.canSetFanOf('part'), isFalse);
      });

      test('a Bambu behind a server that says nothing keeps them all', () {
        // No provider on the row is a Bambu: a Bambuddy's every printer.
        final t = traitsOf(
          const Printer(id: 1, name: 'X1C', model: 'X1C'),
          null,
        );
        expect(t.canSetSpeed && t.canSkipObjects && t.canSendGcode, isTrue);
      });
    },
  );

  group('the camera', () {
    Printer row(String provider, {bool? enabled, String? url}) =>
        Printer.fromJson({
          'id': 1,
          'name': 'p',
          'provider': provider,
          'external_camera_enabled': ?enabled,
          'external_camera_url': ?url,
        });
    const online = PrinterStatus(id: 1, connected: true);
    const offline = PrinterStatus(id: 1, connected: false);

    test('a Bambu has its own, set up or not', () {
      expect(traitsOf(row('bambu'), null).hasCamera, isTrue);
      expect(traitsOf(null, null).hasCamera, isTrue);
    });

    for (final provider in [
      'klipper',
      'mainsail',
      'fluidd',
      'octoprint',
      'prusalink',
      'prusaconnect',
      'somethingnew',
    ]) {
      test('a $provider has what was set up and nothing more', () {
        expect(traitsOf(row(provider), online).hasCamera, isFalse);
        expect(
          traitsOf(
            row(provider, enabled: true, url: 'http://c'),
            null,
          ).hasCamera,
          isTrue,
        );
      });
    }

    test('a URL switched off, blank or missing is no camera', () {
      expect(
        traitsOf(
          row('klipper', enabled: false, url: 'http://c'),
          online,
        ).hasCamera,
        isFalse,
      );
      expect(
        traitsOf(row('klipper', enabled: true, url: '  '), online).hasCamera,
        isFalse,
      );
      expect(
        traitsOf(row('klipper', enabled: true), online).hasCamera,
        isFalse,
      );
    });

    test('an Elegoo has its own stream while connected, not before', () {
      expect(traitsOf(row('elegoo_sdcp'), online).hasCamera, isTrue);
      expect(traitsOf(row('elegoo_sdcp'), offline).hasCamera, isFalse);
      expect(traitsOf(row('elegoo_sdcp'), null).hasCamera, isFalse);
    });

    test('the URL is never kept, userinfo and all', () {
      final printer = row(
        'octoprint',
        enabled: true,
        url: 'http://user:secret@cam/stream',
      );
      expect(printer.hasExternalCamera, isTrue);
      expect(printer.toString(), isNot(contains('secret')));
    });
  });

  group('the printer\'s files', () {
    Printer row(String provider) =>
        Printer.fromJson({'id': 1, 'name': 'p', 'provider': provider});

    // browse, download, delete — per provider's client in `printer_providers/`.
    for (final (provider, browse, download, delete) in [
      ('bambu', true, true, true),
      ('klipper', true, true, false),
      ('mainsail', true, true, false),
      ('fluidd', true, true, false),
      ('octoprint', true, true, true),
      ('prusalink', true, true, true),
      ('elegoo_sdcp', true, false, false),
      ('prusaconnect', false, false, false),
      ('somethingnew', true, false, false),
    ]) {
      test('$provider: browse $browse, download $download, delete $delete', () {
        final traits = traitsOf(row(provider), null);
        expect(traits.canBrowseFiles, browse);
        expect(traits.canDownloadFiles, download);
        expect(traits.canDeleteFiles, delete);
      });
    }

    test('nothing known is a Bambu, which can do all of it', () {
      final traits = traitsOf(null, null);
      expect([
        traits.canBrowseFiles,
        traits.canDownloadFiles,
        traits.canDeleteFiles,
      ], everyElement(isTrue));
    });
  });

  group('uploading to the printer and printing from it', () {
    Printer row(String provider) =>
        Printer.fromJson({'id': 1, 'name': 'p', 'provider': provider});

    // upload, start — `files/upload` and `files/start` over each provider's
    // client: an Elegoo's `upload_file` takes no `storage` (the route passes it),
    // a Prusa Connect's refuses both.
    for (final (provider, upload, start) in [
      ('bambu', true, true),
      ('klipper', true, true),
      ('mainsail', true, true),
      ('fluidd', true, true),
      ('octoprint', true, true),
      ('prusalink', true, true),
      ('elegoo_sdcp', false, true),
      ('prusaconnect', false, false),
      ('somethingnew', false, false),
    ]) {
      test('$provider: upload $upload, start $start', () {
        final traits = traitsOf(row(provider), null);
        expect(traits.canUploadFiles, upload);
        expect(traits.canStartFromStorage, start);
      });
    }
  });
}
