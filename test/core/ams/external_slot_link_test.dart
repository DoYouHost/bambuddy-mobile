import 'package:bambuddy_mobile/core/ams/external_slot_link.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('safeExternalLink', () {
    test('keeps an http or https address as it was written', () {
      expect(safeExternalLink('http://feeder.local/'), 'http://feeder.local/');
      expect(
        safeExternalLink('https://dryer.example.com:8443/status?x=1#top'),
        'https://dryer.example.com:8443/status?x=1#top',
      );
      expect(safeExternalLink('HTTP://Feeder.Local'), 'HTTP://Feeder.Local');
      expect(
        safeExternalLink('  http://192.168.1.40:8080/  '),
        'http://192.168.1.40:8080/',
      );
      expect(safeExternalLink('http://[::1]:8080/'), 'http://[::1]:8080/');
      expect(
        safeExternalLink('http://user@host.lan/'),
        'http://user@host.lan/',
      );
      expect(safeExternalLink('http://example.com./'), 'http://example.com./');
    });

    test('says no to nothing and to blanks', () {
      expect(safeExternalLink(null), isNull);
      expect(safeExternalLink(''), isNull);
      expect(safeExternalLink('   '), isNull);
    });

    test('refuses every scheme that is not http or https', () {
      for (final link in [
        'javascript:alert(1)',
        'data:text/html,<b>x</b>',
        'file:///etc/passwd',
        'intent://scan#Intent;scheme=zxing;end',
        'ftp://feeder.local/',
        'feeder.local',
        '//feeder.local',
        'http:/feeder.local',
        'http//feeder.local',
      ]) {
        expect(safeExternalLink(link), isNull, reason: link);
      }
    });

    test('refuses what a browser would rewrite into another page', () {
      for (final link in [
        'http://feeder local/', // a space
        'http://feeder.local/a b',
        'http://feeder.local\\path', // a backslash reads as "/"
        'http://feeder.local/\u200Bx', // a zero-width space
        'http://feeder.local/\u202Ex', // a bidi override
        'http://feeder.local/\nx', // a control character
        'http://feeder.local/\u007Fx', // DEL
        'http://%66eeder.local/', // "%" in a host is decoded
        'http://fe^eder.local/',
        'http://fe|eder.local/',
        'http://[fe80::1%25eth0]/', // an IPv6 zone
        'http://[::1]x/',
        'http://[::1/',
      ]) {
        expect(safeExternalLink(link), isNull, reason: link);
      }
    });

    test('has a host, and a numeric one is four decimal parts', () {
      expect(safeExternalLink('http://'), isNull);
      expect(safeExternalLink('http:///path'), isNull);
      expect(safeExternalLink('http://:80/'), isNull);
      for (final link in [
        'http://127.1/', // short IPv4
        'http://2130706433/', // one number
        'http://0x7f.0.0.1/', // hex part
        'http://1.2.3/',
        'http://1.2.3.4.5/',
        'http://256.1.1.1/',
        'http://01.2.3.4/', // leading zero
        'http://0x7f000001/',
        'http://host.123/', // ends in a number but is not four parts
      ]) {
        expect(safeExternalLink(link), isNull, reason: link);
      }
      expect(safeExternalLink('http://0.0.0.0/'), 'http://0.0.0.0/');
      expect(safeExternalLink('http://255.255.255.255/'), isNotNull);
      expect(safeExternalLink('http://feeder1.local/'), isNotNull);
    });

    test('an IPv6 literal is an address, as the server reads it', () {
      expect(safeExternalLink('http://[::1]/'), isNotNull);
      expect(safeExternalLink('http://[::ffff:1.2.3.4]:8080/'), isNotNull);
      for (final link in [
        'http://[v1.foo]/', // IPvFuture: Uri takes it, the server does not
        'http://[zz]/',
        'http://[]/',
        'http://[1:2:3]/',
        'http://[::1%25eth0]/',
      ]) {
        expect(safeExternalLink(link), isNull, reason: link);
      }
    });

    test('space at the ends goes, as what is sent is trimmed; inside it '
        'stays refused', () {
      // The editor sends the trimmed text, so a BOM at an edge never reaches
      // the server, which would refuse it as an invisible character.
      expect(safeExternalLink('\uFEFFhttp://a.lan/'), 'http://a.lan/');
      expect(safeExternalLink('http://a.lan/\u00A0'), 'http://a.lan/');
      expect(safeExternalLink('http://a.\uFEFFlan/'), isNull);
      // A control character at the edge is refused here, where the server's
      // strip would drop it: the safe side, and not a key a phone has.
      expect(safeExternalLink('\x1Chttp://a.lan/'), isNull);
    });

    test('takes a port from 1 to 65535 and nothing else', () {
      expect(safeExternalLink('http://feeder.local:1/'), isNotNull);
      expect(safeExternalLink('http://feeder.local:65535/'), isNotNull);
      expect(safeExternalLink('http://feeder.local:/'), isNotNull);
      for (final port in [
        '0',
        '65536',
        '99999',
        '123456',
        '80a',
        '-1',
        ' 80',
      ]) {
        expect(
          safeExternalLink('http://feeder.local:$port/'),
          isNull,
          reason: port,
        );
      }
      expect(safeExternalLink('http://[::1]:0/'), isNull);
      expect(safeExternalLink('http://[::1]:70000/'), isNull);
    });
  });
}
