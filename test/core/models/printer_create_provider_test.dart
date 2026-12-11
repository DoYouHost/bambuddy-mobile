import 'package:bambuddy_mobile/core/models/printer.dart';
import 'package:bambuddy_mobile/core/models/printer_create.dart';
import 'package:bambuddy_mobile/core/models/printer_provider.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('PrinterCreate', () {
    test('a Bambu sends what it always did, and no provider', () {
      final body = const PrinterCreate(
        name: 'X1C',
        serialNumber: '01P00A',
        ipAddress: '10.0.0.5',
        accessCode: '12345678',
        model: 'X1C',
        location: 'Shop',
      ).toJson();
      expect(body, {
        'name': 'X1C',
        'ip_address': '10.0.0.5',
        'auto_archive': true,
        'serial_number': '01P00A',
        'access_code': '12345678',
        'model': 'X1C',
        'location': 'Shop',
      });
    });

    test('a Klipper sends its provider and no serial or access code', () {
      final body = const PrinterCreate(
        name: 'Voron',
        ipAddress: '10.0.0.30',
        provider: PrinterProvider.klipper,
        apiUrl: ' http://10.0.0.30:7125 ',
        authToken: 'tok',
        powerWatts: 120,
      ).toJson();
      expect(body, {
        'name': 'Voron',
        'ip_address': '10.0.0.30',
        'auto_archive': true,
        'provider': 'klipper',
        'api_url': 'http://10.0.0.30:7125',
        'auth_token': 'tok',
        'power_watts': 120.0,
      });
    });

    test('an OctoPrint leaves the address to the server', () {
      final body = const PrinterCreate(
        name: 'Ender',
        ipAddress: '',
        provider: PrinterProvider.octoprint,
        apiUrl: 'octopi.local',
        authToken: 'key',
      ).toJson();
      expect(body.containsKey('ip_address'), isFalse);
      expect(body['api_url'], 'octopi.local');
      expect(body['provider'], 'octoprint');
    });

    test('blank optional fields are left out, not sent empty', () {
      final body = const PrinterCreate(
        name: 'Voron',
        ipAddress: '10.0.0.30',
        provider: PrinterProvider.klipper,
        apiUrl: '  ',
        authToken: '',
        providerOptions: ' ',
      ).toJson();
      expect(
        body.keys,
        unorderedEquals(['name', 'ip_address', 'auto_archive', 'provider']),
      );
    });
  });

  group('PrinterUpdate', () {
    const base = PrinterUpdate(
      name: 'Voron',
      ipAddress: '10.0.0.30',
      autoArchive: true,
      isActive: true,
      location: null,
    );

    test('an edit that touches no provider field sends none', () {
      expect(base.toJson().keys, isNot(contains('api_url')));
      expect(base.toJson().keys, isNot(contains('auth_token')));
      expect(base.toJson().keys, isNot(contains('provider_options')));
      expect(base.toJson().keys, isNot(contains('power_watts')));
    });

    test('a typed key goes, a blank one stays home', () {
      const typed = PrinterUpdate(
        name: 'Voron',
        ipAddress: '10.0.0.30',
        autoArchive: true,
        isActive: true,
        location: null,
        authToken: 'new',
        apiUrl: 'http://10.0.0.31:7125',
        providerOptions: '{"username":"u"}',
      );
      expect(typed.toJson()['auth_token'], 'new');
      expect(typed.toJson()['api_url'], 'http://10.0.0.31:7125');
      expect(typed.toJson()['provider_options'], '{"username":"u"}');
    });

    test('clearing the URL sends an explicit null, an empty one nothing', () {
      const base = PrinterUpdate(
        name: 'V',
        ipAddress: 'h',
        autoArchive: true,
        isActive: true,
        location: null,
      );
      expect(base.toJson().containsKey('api_url'), isFalse);
      const cleared = PrinterUpdate(
        name: 'V',
        ipAddress: 'h',
        autoArchive: true,
        isActive: true,
        location: null,
        clearApiUrl: true,
      );
      expect(cleared.toJson().containsKey('api_url'), isTrue);
      expect(cleared.toJson()['api_url'], isNull);
      const empty = PrinterUpdate(
        name: 'V',
        ipAddress: 'h',
        autoArchive: true,
        isActive: true,
        location: null,
        apiUrl: ' ',
      );
      expect(empty.toJson().containsKey('api_url'), isFalse);
    });

    test('a null address is not sent: an OctoPrint follows its URL', () {
      const octo = PrinterUpdate(
        name: 'Ender',
        autoArchive: true,
        isActive: true,
        location: null,
      );
      expect(octo.toJson().containsKey('ip_address'), isFalse);
    });

    test('power is sent only to a server that served it, and null clears', () {
      const set = PrinterUpdate(
        name: 'V',
        ipAddress: 'h',
        autoArchive: true,
        isActive: true,
        location: null,
        powerWatts: 90,
        served: {PrinterKey.powerWatts},
      );
      expect(set.toJson()['power_watts'], 90.0);
      const cleared = PrinterUpdate(
        name: 'V',
        ipAddress: 'h',
        autoArchive: true,
        isActive: true,
        location: null,
        served: {PrinterKey.powerWatts},
      );
      expect(cleared.toJson().containsKey('power_watts'), isTrue);
      expect(cleared.toJson()['power_watts'], isNull);
      const notServed = PrinterUpdate(
        name: 'V',
        ipAddress: 'h',
        autoArchive: true,
        isActive: true,
        location: null,
        powerWatts: 90,
      );
      expect(notServed.toJson().containsKey('power_watts'), isFalse);
    });
  });

  group('Printer', () {
    test('reads provider_options and shows the address without a login', () {
      final p = Printer.fromJson({
        'id': 1,
        'name': 'V',
        'provider': 'klipper',
        'api_url': 'http://root:hunter2@10.0.0.30:7125',
        'provider_options': '{"x":1}',
      });
      expect(p.providerOptions, '{"x":1}');
      expect(p.apiAddress, '10.0.0.30:7125');
      expect(p.apiAddress, isNot(contains('hunter2')));
    });
  });
}
