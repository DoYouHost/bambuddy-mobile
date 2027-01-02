import 'package:bambuddy_mobile/core/api/capabilities/server_flavor.dart';
import 'package:bambuddy_mobile/core/settings/server_profile.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('normalizeBaseUrl', () {
    test('bare host gets http:// (default for LAN/self-hosted)', () {
      expect(
        ServerProfile.normalizeBaseUrl('bambu.morganmlg.com'),
        'http://bambu.morganmlg.com',
      );
    });

    test('host:port without scheme gets http://', () {
      expect(
        ServerProfile.normalizeBaseUrl('192.168.1.10:8000'),
        'http://192.168.1.10:8000',
      );
    });

    test('explicit https is preserved', () {
      expect(
        ServerProfile.normalizeBaseUrl('https://bambu.morganmlg.com'),
        'https://bambu.morganmlg.com',
      );
    });

    test('explicit http is preserved', () {
      expect(ServerProfile.normalizeBaseUrl('http://host'), 'http://host');
    });

    test('a pasted API prefix is dropped, or every path would double it', () {
      expect(
        ServerProfile.normalizeBaseUrl('192.168.1.50:8000/api/v1/'),
        'http://192.168.1.50:8000',
      );
      expect(
        ServerProfile.normalizeBaseUrl('https://host/proxy/api/v1'),
        'https://host/proxy',
      );
    });
  });

  group('displayName', () {
    test('the label wins — it is what the user called it', () {
      expect(
        const ServerProfile(
          baseUrl: 'http://192.168.1.10:8000',
          authMode: AuthMode.none,
          label: 'Workshop',
        ).displayName,
        'Workshop',
      );
    });

    test('a blank label is no label', () {
      expect(
        const ServerProfile(
          baseUrl: 'http://192.168.1.10:8000',
          authMode: AuthMode.none,
          label: '   ',
        ).displayName,
        '192.168.1.10',
      );
    });

    test('no label → the host, which is what tells two LAN servers apart', () {
      expect(
        const ServerProfile(
          baseUrl: 'http://printer.local:8000',
          authMode: AuthMode.none,
        ).displayName,
        'printer.local',
      );
    });

    test('a url with no host falls back to the url rather than to nothing', () {
      expect(
        const ServerProfile(
          baseUrl: 'garbage',
          authMode: AuthMode.none,
        ).displayName,
        'garbage',
      );
    });
  });

  group('flavor', () {
    test('a profile written before the field reads back unchanged', () {
      // What 1.0.0 stored: no `flavor` key at all.
      final profile = ServerProfile.fromJson({
        'baseUrl': 'http://h',
        'authMode': 'jwt',
        'label': 'Workshop',
      });
      expect(profile.flavor, isNull);
      expect(profile.effectiveFlavor, ServerFlavor.bambuddy);
      expect(profile.toJson(), {
        'id': serverTag('http://h'),
        'baseUrl': 'http://h',
        'authMode': 'jwt',
        'label': 'Workshop',
      }, reason: 'a downgrade reads past the id it does not know');
    });

    test('round-trips, and an id from a newer build is `other`', () {
      final printbuddy = ServerProfile.fromJson(
        const ServerProfile(
          baseUrl: 'http://h',
          authMode: AuthMode.none,
          flavor: ServerFlavor.printbuddy,
        ).toJson(),
      );
      expect(printbuddy.flavor, ServerFlavor.printbuddy);

      final unknown = ServerProfile.fromJson({
        'baseUrl': 'http://h',
        'authMode': 'none',
        'flavor': 'klipperbuddy',
      });
      expect(unknown.flavor, ServerFlavor.other);
      expect(
        ServerProfile.fromJson({'baseUrl': 'h', 'flavor': 3}).flavor,
        isNull,
      );
    });

    test('equality sees the effective flavor, not the stored null', () {
      const unflavored = ServerProfile(
        baseUrl: 'http://h',
        authMode: AuthMode.none,
      );
      const stored = ServerProfile(
        baseUrl: 'http://h',
        authMode: AuthMode.none,
        flavor: ServerFlavor.bambuddy,
      );
      const printbuddy = ServerProfile(
        baseUrl: 'http://h',
        authMode: AuthMode.none,
        flavor: ServerFlavor.printbuddy,
      );
      expect(unflavored, stored);
      expect(unflavored, isNot(printbuddy));
    });
  });
}
