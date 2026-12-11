import 'dart:convert';

import 'package:bambuddy_mobile/core/models/printer_provider_options.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('addressOfUrl', () {
    test('drops the scheme, the path and a login', () {
      expect(addressOfUrl('http://192.168.1.20:7125/'), '192.168.1.20:7125');
      expect(addressOfUrl('https://octopi.local/api?x=1#y'), 'octopi.local');
      expect(
        addressOfUrl('http://user:pass@192.168.1.20:7125'),
        '192.168.1.20:7125',
      );
    });

    test('a login that holds an @ goes whole', () {
      expect(addressOfUrl('http://us@er:p@ss@host:80/x'), 'host:80');
      expect(addressOfUrl('http://a:b/c@d@host'), 'a:b');
    });

    test('reads what was typed without a scheme, login included', () {
      expect(addressOfUrl('octopi.local:5000'), 'octopi.local:5000');
      expect(addressOfUrl('user:secret@octopi.local'), 'octopi.local');
    });

    test('a query or a fragment cannot smuggle a login back in', () {
      expect(addressOfUrl('http://host?next=a@b'), 'host');
      expect(addressOfUrl('http://host#a@b'), 'host');
    });

    test('nothing to show is null', () {
      expect(addressOfUrl(null), isNull);
      expect(addressOfUrl(''), isNull);
      expect(addressOfUrl('   '), isNull);
      expect(addressOfUrl('http://'), isNull);
      expect(addressOfUrl('http://user:pass@'), isNull);
    });
  });

  group('providerOption', () {
    test('reads a string key', () {
      expect(providerOption('{"username":"maker"}', 'username'), 'maker');
    });

    test('anything else is null', () {
      expect(providerOption(null, 'username'), isNull);
      expect(providerOption('', 'username'), isNull);
      expect(providerOption('not json', 'username'), isNull);
      expect(providerOption('[1]', 'username'), isNull);
      expect(providerOption('{"username":5}', 'username'), isNull);
      expect(providerOption('{"username":" "}', 'username'), isNull);
    });
  });

  group('withProviderOption', () {
    Map<String, Object?> decode(String? s) =>
        jsonDecode(s!) as Map<String, Object?>;

    test('sets a key and keeps every other one', () {
      final out = withProviderOption(
        '{"prusalink_api_mode":"modern","camera_url":"rtsp://x","username":"old"}',
        'username',
        ' maker2 ',
      );
      expect(decode(out), {
        'prusalink_api_mode': 'modern',
        'camera_url': 'rtsp://x',
        'username': 'maker2',
      });
    });

    test('starts an object from nothing', () {
      expect(decode(withProviderOption(null, 'username', 'maker')), {
        'username': 'maker',
      });
      expect(decode(withProviderOption('  ', 'username', 'maker')), {
        'username': 'maker',
      });
    });

    test('a blank value removes the key and nothing else', () {
      expect(
        decode(withProviderOption('{"username":"a","x":1}', 'username', '')),
        {'x': 1},
      );
      expect(withProviderOption('{"username":"a"}', 'username', null), '{}');
    });

    test('text that is not an object is never replaced', () {
      expect(withProviderOption('oops', 'username', 'maker'), isNull);
      expect(withProviderOption('[1,2]', 'username', 'maker'), isNull);
    });
  });
}
