import 'dart:io';

import 'package:app_util/app_util.dart' show CustomCa;
import 'package:bambuddy_mobile/core/api/client_cert.dart';
import 'package:bambuddy_mobile/core/api/tls_overrides.dart';
import 'package:bambuddy_mobile/features/settings/server_screen.dart';
import 'package:bambuddy_mobile/features/setup/address_draft.dart';
import 'package:bambuddy_mobile/providers.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../helpers.dart';

final _ca = CustomCa.parse(
  'root.pem',
  File('test/fixtures/tls/ca.pem').readAsBytesSync(),
);
final _cert = ClientCert.parse(
  'phone.p12',
  File('test/fixtures/tls/client.p12').readAsBytesSync(),
  'fixture',
).cert;

void main() {
  late AddressDraft draft;

  Future<void> pump(
    WidgetTester tester, {
    bool ca = false,
    bool cert = false,
    double scale = 1.0,
  }) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    draft = AddressDraft((
      ca: ca ? _ca : null,
      cert: cert ? _cert : null,
      edge: null,
    ));
    await pumpPhone(
      tester,
      AddressCertificatesScreen(draft),
      overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
      builder: textScaled(scale),
    );
  }

  final removeAll = byLogId('server.certificates_remove_all');

  testWidgets('offers the import and no "remove all" while empty', (
    tester,
  ) async {
    await pump(tester);

    expect(byLogId('server.cert_import'), findsOneWidget);
    expect(removeAll, findsNothing);
  });

  testWidgets('one certificate is removed by its own button only', (
    tester,
  ) async {
    await pump(tester, cert: true);

    expect(find.byTooltip(pl.clientCertRemove), findsOneWidget);
    expect(removeAll, findsNothing);
  });

  testWidgets('"remove all" asks first, then removes both from the draft', (
    tester,
  ) async {
    await pump(tester, ca: true, cert: true);

    await tester.tap(removeAll);
    await tester.pumpAndSettle();
    await tester.tap(byLogId('server.certificates_remove_all_confirm.cancel'));
    await tester.pumpAndSettle();
    expect(draft.certificatesChanged, isFalse);

    await tester.tap(removeAll);
    await tester.pumpAndSettle();
    await tester.tap(byLogId('server.certificates_remove_all_confirm.confirm'));
    await tester.pumpAndSettle();

    expect(draft.value, noTlsIdentity);
    expect(draft.saved, isNot(noTlsIdentity));
    expect(removeAll, findsNothing);
    expect(byLogId('server.cert_import'), findsOneWidget);
  });

  testWidgets('each row logs under the server page', (tester) async {
    await pump(tester, ca: true, cert: true);

    expect(byLogId('server.ca_remove'), findsOneWidget);
    expect(byLogId('server.client_cert_remove'), findsOneWidget);
  });

  for (final scale in testTextScales) {
    testWidgets('fits with both at text scale $scale', (tester) async {
      await pump(tester, ca: true, cert: true, scale: scale);

      expect(tester.takeException(), isNull);
      expect(removeAll, findsOneWidget);
    });
  }
}
