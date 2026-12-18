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
}
