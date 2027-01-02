import 'package:app_server_ui/app_server_ui.dart' show AddressCheckProblem;
import 'package:bambuddy_mobile/core/api/gateway_check.dart';
import 'package:bambuddy_mobile/core/api/tls_overrides.dart';
import 'package:bambuddy_mobile/features/setup/address_check.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('an address is kept as typed once it leads nowhere any more', () async {
    var answer = (answer: AddressAnswer.server, url: 'https://real.example');
    final check = AddressCheck((_, _) async => answer);
    const typed = 'http://alias.example';

    expect(await check(typed, noTlsIdentity), isNull);
    expect(check.toSave(typed), 'https://real.example');

    answer = (answer: AddressAnswer.none, url: typed);
    expect(await check(typed, noTlsIdentity), AddressCheckProblem.noAnswer);
    expect(check.toSave(typed), typed);
  });
}
