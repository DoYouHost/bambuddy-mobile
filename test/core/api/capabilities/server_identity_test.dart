import 'package:bambuddy_mobile/core/api/capabilities/server_flavor.dart';
import 'package:bambuddy_mobile/core/api/capabilities/server_identity.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('ServerFlavor.fromRepo', () {
    test('the repo name after the slash selects the flavor, any case', () {
      expect(ServerFlavor.fromRepo('maziggy/bambuddy'), ServerFlavor.bambuddy);
      expect(ServerFlavor.fromRepo('Someone/Bambuddy'), ServerFlavor.bambuddy);
      expect(ServerFlavor.fromRepo('maziggy/bambusy'), ServerFlavor.bambuddy);
      expect(
        ServerFlavor.fromRepo('vmhomelab/Printbuddy'),
        ServerFlavor.printbuddy,
      );
      expect(ServerFlavor.fromRepo('printbuddy'), ServerFlavor.printbuddy);
    });

    test('any other name is `other`, never a refusal', () {
      for (final repo in ['acme/bambuddy-tools', 'x/y', 'bambuddy/', '/']) {
        expect(ServerFlavor.fromRepo(repo), ServerFlavor.other, reason: repo);
      }
    });
  });

  group('ServerFlavor.fromId', () {
    test('every registered id reads back', () {
      for (final f in [
        ServerFlavor.bambuddy,
        ServerFlavor.printbuddy,
        ServerFlavor.other,
      ]) {
        expect(ServerFlavor.fromId(f.id), f);
      }
    });

    test(
      'nothing stored is null; an id this build does not know is `other`',
      () {
        expect(ServerFlavor.fromId(null), isNull);
        expect(ServerFlavor.fromId(7), isNull);
        expect(ServerFlavor.fromId('klipperbuddy'), ServerFlavor.other);
        expect(ServerFlavor.fromId(''), ServerFlavor.other);
      },
    );

    test('only a Bambuddy\'s number is trusted', () {
      expect(ServerFlavor.bambuddy.trustsVersionNumber, isTrue);
      expect(ServerFlavor.printbuddy.trustsVersionNumber, isFalse);
      expect(ServerFlavor.other.trustsVersionNumber, isFalse);
    });
  });

  group('ServerIdentity.tryParse', () {
    test('a bambuddy: parsed version, bare label', () {
      final id = ServerIdentity.tryParse({
        'version': '1.2.5.7',
        'repo': 'maziggy/bambuddy',
      })!;
      expect(id.flavor, ServerFlavor.bambuddy);
      expect(id.version?.raw, '1.2.5.7');
      expect(id.label, '1.2.5.7');
    });

    test('the Printbuddy answer, measured: named, version never parsed', () {
      final id = ServerIdentity.tryParse({
        'version': '0.2.5.7b1',
        'display_version': '0.2.5.7b1 (6df5941)',
        'source_ref': '6df5941',
        'repo': 'vmhomelab/Printbuddy',
      })!;
      expect(id.flavor, ServerFlavor.printbuddy);
      expect(id.rawVersion, '0.2.5.7b1');
      expect(
        id.version,
        isNull,
        reason: 'a number that parses must not reach the Bambuddy table',
      );
      expect(id.label, 'Printbuddy 0.2.5.7b1 (6df5941)');
    });

    test('a fork under a third name is accepted, as `other`, untrusted', () {
      final id = ServerIdentity.tryParse({
        'version': '1.2.6',
        'repo': 'acme/farmhand',
      })!;
      expect(id.flavor, ServerFlavor.other);
      expect(id.version, isNull);
      expect(id.label, 'Other 1.2.6');
    });

    test('a blank display_version falls back to the version', () {
      final id = ServerIdentity.tryParse({
        'version': '0.2.5.7b1',
        'display_version': '  ',
        'repo': 'vmhomelab/Printbuddy',
      })!;
      expect(id.label, 'Printbuddy 0.2.5.7b1');
    });

    test('a Bambuddy version nothing parses keeps its text', () {
      final id = ServerIdentity.tryParse({
        'version': 'nightly-2026-09-11',
        'repo': 'maziggy/bambuddy',
      })!;
      expect(id.version, isNull);
      expect(id.label, 'nightly-2026-09-11');
    });

    test('what is not the contract\'s answer is refused', () {
      for (final body in <Object?>[
        null,
        'html',
        42,
        <Object?>[],
        <String, Object?>{},
        {'error': 'Frontend not built'},
        // The generic service the `repo` key keeps out.
        {'version': '1.0.0'},
        {'version': '1.0.0', 'repo': ''},
        {'version': '1.0.0', 'repo': '  '},
        {'version': '1.0.0', 'repo': 7},
        {'version': '', 'repo': 'maziggy/bambuddy'},
        {'version': '   ', 'repo': 'maziggy/bambuddy'},
        {'version': 2, 'repo': 'maziggy/bambuddy'},
        {'repo': 'maziggy/bambuddy'},
      ]) {
        expect(ServerIdentity.tryParse(body), isNull, reason: '$body');
      }
    });
  });
}
