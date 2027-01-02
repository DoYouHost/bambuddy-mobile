import 'package:bambuddy_mobile/core/api/capabilities/server_identity.dart';
import 'package:bambuddy_mobile/core/api/server_version.dart';
import 'package:bambuddy_mobile/core/usage/usage_server.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  String? sent(String? raw) => usageServerVersion(ServerVersion.tryParse(raw));

  test('a release is its numbers', () {
    expect(sent('1.3.3'), '1.3.3');
    expect(sent('v1.3.3'), '1.3.3');
  });

  test('the older four-part scheme keeps its fourth number', () {
    expect(sent('1.2.5.1'), '1.2.5.1');
    expect(sent('0.2.4.9'), '0.2.4.9');
  });

  test('a prerelease and a daily build are the release they lead to', () {
    expect(sent('1.2.6b1'), '1.2.6');
    expect(sent('1.2.6b1-daily.20260729'), '1.2.6');
    expect(sent('1.3.0rc2'), '1.3.0');
  });

  test('what does not parse, or has no value, is not sent', () {
    expect(sent(null), isNull);
    expect(sent(''), isNull);
    expect(sent('my printer farm'), isNull);
    expect(sent('latest'), isNull);
  });

  test('text after the numbers never reaches the result', () {
    // The parser reads the leading numbers; whatever a server appends is gone.
    final result = sent('1.3.3 home.example.com token=abc');
    expect(result, '1.3.3');
    expect(RegExp(r'^\d+(\.\d+){2,3}$').hasMatch(result!), isTrue);
  });

  test('a server version the numbers cannot hold is not made up', () {
    expect(sent('9999999999999999999999.1.1'), isNull);
  });

  group('usageServer', () {
    ({String version, String? family})? counted(Object? body) =>
        usageServer(ServerIdentity.tryParse(body));

    test('a Bambuddy has no family, so its id stays what it was', () {
      expect(counted({'version': '1.3.3', 'repo': 'maziggy/bambuddy'}), (
        version: '1.3.3',
        family: null,
      ));
      expect(counted({'version': '1.2.6b1', 'repo': 'maziggy/bambuddy'}), (
        version: '1.2.6',
        family: null,
      ));
    });

    test('a Printbuddy carries its numbers and its family', () {
      expect(
        counted({
          'version': '0.2.5.7b1',
          'display_version': '0.2.5.7b1 (6df5941)',
          'repo': 'vmhomelab/Printbuddy',
        }),
        (version: '0.2.5.7', family: 'printbuddy'),
      );
    });

    test(
      'the family is this app\'s id, never what the server called itself',
      () {
        // A repo with a hostname or a note in it is just an unmeasured fork.
        expect(
          counted({
            'version': '1.0.0',
            'repo': 'home.example.com/my printer farm',
          }),
          (version: '1.0.0', family: 'other'),
        );
      },
    );

    test('nothing to count: no answer, or numbers that do not parse', () {
      expect(usageServer(null), isNull);
      expect(
        counted({'version': 'nightly', 'repo': 'vmhomelab/Printbuddy'}),
        isNull,
      );
      expect(counted({'version': '1.0.0'}), isNull);
    });
  });
}
