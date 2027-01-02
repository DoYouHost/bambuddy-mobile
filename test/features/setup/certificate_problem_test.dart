import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:app_gateway/app_gateway.dart';
import 'package:bambuddy_mobile/core/api/api_client.dart';
import 'package:bambuddy_mobile/core/api/tls_failure.dart';
import 'package:bambuddy_mobile/features/setup/certificate_problem.dart';
import 'package:bambuddy_mobile/features/setup/providers.dart';
import 'package:bambuddy_mobile/features/setup/setup_screen.dart';
import 'package:bambuddy_mobile/providers.dart';
import 'package:dio/dio.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../helpers.dart';

// What a person sees when the server's certificate is refused (#90): a banner on
// the setup screen that names the cause, and a sheet that explains it and shows
// the certificate the server presented. Nothing here trusts a certificate.

const _fingerprint =
    '3F9A1C7E82B04D65AE17C3905D28F6B10C4E9A73B6D1288FE5A307C419FB6D02';

final _letsEncrypt = ServerCertificate(
  subject: '/CN=bambu.example.net',
  issuer: "/C=US/O=Let's Encrypt/CN=R11",
  notBefore: DateTime.utc(2026, 11, 2),
  notAfter: DateTime.utc(2027, 1, 31),
  sha256: _fingerprint,
);

final _privateCa = ServerCertificate(
  subject: '/CN=nas.lan',
  issuer: '/O=Home/CN=Home CA',
  notBefore: DateTime.utc(2026, 1, 1),
  notAfter: DateTime.utc(2036, 1, 1),
  sha256: _fingerprint,
);

/// The day as a test reads it, so a unit test never depends on a locale.
String _day(DateTime d) => '${d.year}-${d.month}-${d.day}';

({String heading, String hint}) _text(
  TlsFailure failure,
  ServerCertificate? cert,
  String host,
) => certificateProblemText(pl, failure, cert, host, date: _day);

/// Answers every request with a refused certificate whose handshake text is
/// [osMessage].
class _RefusingAdapter implements HttpClientAdapter {
  _RefusingAdapter(this.osMessage);

  final String osMessage;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async => throw DioException(
    requestOptions: options,
    type: DioExceptionType.connectionError,
    error: HandshakeException(
      'Handshake error in client',
      OSError(osMessage, 0),
    ),
  );

  @override
  void close({bool force = false}) {}
}

/// A server whose probe goes through (after a redirect to [reached]) and whose
/// login is refused for its certificate: the certificate changed between the two.
class _ProbeOkThenRefusing implements HttpClientAdapter {
  _ProbeOkThenRefusing(this.reached);

  final Uri reached;

  ResponseBody _json(Object body, {Uri? via}) {
    final response = ResponseBody.fromString(
      jsonEncode(body),
      200,
      headers: {
        Headers.contentTypeHeader: ['application/json'],
      },
    );
    if (via != null) response.redirects = [RedirectRecord(301, 'GET', via)];
    return response;
  }

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    final path = options.uri.path;
    if (path.endsWith('/auth/status')) {
      return _json({
        'auth_enabled': true,
        'requires_setup': false,
      }, via: reached.replace(path: '/api/v1/auth/status'));
    }
    if (path.endsWith('/updates/version')) {
      return _json({'version': '1.3.0', 'repo': 'maziggy/bambuddy'});
    }
    throw DioException(
      requestOptions: options,
      type: DioExceptionType.connectionError,
      error: HandshakeException(
        'Handshake error in client',
        OSError('\n\tCERTIFICATE_VERIFY_FAILED: Hostname mismatch', 0),
      ),
    );
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  group('certificateProblemText', () {
    test('a Let\'s Encrypt issuer with no chain is an incomplete chain', () {
      final text = _text(TlsFailure.untrustedIssuer, _letsEncrypt, 'h');
      expect(text.heading, pl.certCauseIncompleteChain);
      expect(text.hint, pl.certHintIncompleteChain);
    });

    test('any other unknown issuer is an issuer the phone does not trust', () {
      final text = _text(TlsFailure.untrustedIssuer, _privateCa, 'h');
      expect(text.heading, pl.certCauseUnknownIssuer);
      expect(text.hint, pl.certHintUnknownIssuer);
    });

    test(
      'an unreadable certificate is still an unknown issuer, not a guess',
      () {
        final text = _text(TlsFailure.untrustedIssuer, null, 'h');
        expect(text.heading, pl.certCauseUnknownIssuer);
      },
    );

    test('a wrong address names both what was issued and what was asked', () {
      final text = _text(TlsFailure.wrongAddress, _letsEncrypt, '192.168.1.50');
      expect(text.heading, pl.certCauseWrongAddress);
      expect(
        text.hint,
        pl.certHintWrongAddress('bambu.example.net', '192.168.1.50'),
      );
    });

    test('a subject that is the name already used is not advice', () {
      final same = ServerCertificate(
        subject: '/CN=Printers.Example.com',
        issuer: '/CN=R11',
        notBefore: DateTime.utc(2026),
        notAfter: DateTime.utc(2027),
        sha256: _fingerprint,
      );
      final text = _text(TlsFailure.wrongAddress, same, 'printers.example.com');
      expect(text.hint, pl.certHintWrongAddressNoName);
    });

    test('a wildcard subject is not a name to connect with', () {
      final wild = ServerCertificate(
        subject: '/CN=*.example.com',
        issuer: '/CN=R11',
        notBefore: DateTime.utc(2026),
        notAfter: DateTime.utc(2027),
        sha256: _fingerprint,
      );
      final text = _text(TlsFailure.wrongAddress, wild, '192.168.1.50');
      expect(text.hint, pl.certHintWrongAddressNoName);
    });

    test('a wrong address with no certificate read says so without a name', () {
      final text = _text(TlsFailure.wrongAddress, null, 'h');
      expect(text.hint, pl.certHintWrongAddressNoName);
    });

    test('an expired certificate names the day it ended', () {
      final text = _text(TlsFailure.expired, _letsEncrypt, 'h');
      expect(text.heading, pl.certCauseExpired);
      expect(text.hint, pl.certHintExpired('2027-1-31'));
    });

    test('a certificate not valid yet names the day it starts', () {
      final text = _text(TlsFailure.notYetValid, _letsEncrypt, 'h');
      expect(text.heading, pl.certCauseNotYetValid);
      expect(text.hint, pl.certHintNotYetValid('2026-11-2'));
    });

    test(
      'a date cause with no certificate read keeps the cause, with no day',
      () {
        final expired = _text(TlsFailure.expired, null, 'h');
        expect(expired.heading, pl.certCauseExpired);
        expect(expired.hint, pl.certHintClock);
        final early = _text(TlsFailure.notYetValid, null, 'h');
        expect(early.heading, pl.certCauseNotYetValid);
        expect(early.hint, pl.certHintClock);
      },
    );

    test('a certificate with no subject is not "issued to" nothing', () {
      final bare = ServerCertificate(
        subject: '',
        issuer: '/CN=R11',
        notBefore: DateTime.utc(2026),
        notAfter: DateTime.utc(2027),
        sha256: _fingerprint,
      );
      final text = _text(TlsFailure.wrongAddress, bare, 'h');
      expect(text.hint, pl.certHintWrongAddressNoName);
    });

    test('a subject with no common name is not a name to connect with', () {
      for (final subject in ['/O=Acme Corp', '/C=US', '/CN=*.example.com']) {
        final cert = ServerCertificate(
          subject: subject,
          issuer: '/CN=R11',
          notBefore: DateTime.utc(2026),
          notAfter: DateTime.utc(2027),
          sha256: _fingerprint,
        );
        expect(
          _text(TlsFailure.wrongAddress, cert, 'h').hint,
          pl.certHintWrongAddressNoName,
          reason: subject,
        );
      }
    });

    test(
      'a self-signed certificate is not a Let\'s Encrypt chain gone short',
      () {
        final selfSigned = ServerCertificate(
          subject: "/O=Let's Encrypt/CN=nas.lan",
          issuer: "/O=Let's Encrypt/CN=nas.lan",
          notBefore: DateTime.utc(2026),
          notAfter: DateTime.utc(2027),
          sha256: _fingerprint,
        );
        expect(
          _text(TlsFailure.untrustedIssuer, selfSigned, 'h').heading,
          pl.certCauseUnknownIssuer,
        );
      },
    );

    test('an unknown reason keeps the original wording', () {
      final text = _text(TlsFailure.other, _letsEncrypt, 'h');
      expect(text.heading, pl.errBadCertificate);
    });
  });

  group('the sheet', () {
    String? copied;

    setUp(() {
      copied = null;
      TestWidgetsFlutterBinding.ensureInitialized();
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, (call) async {
            if (call.method == 'Clipboard.setData') {
              copied = (call.arguments as Map)['text'] as String;
            }
            return null;
          });
      addTearDown(
        () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(SystemChannels.platform, null),
      );
    });

    Future<void> pumpSheet(
      WidgetTester tester, {
      required Future<ServerCertificate?> Function(String, int) read,
      TlsFailure failure = TlsFailure.wrongAddress,
      double scale = 1,
    }) => pumpPhone(
      tester,
      Scaffold(
        body: CertificateProblemSheet(
          failure: failure,
          host: '192.168.1.50',
          port: 443,
          read: read,
        ),
      ),
      builder: textScaled(scale),
    );

    for (final scale in testTextScales) {
      testWidgets(
        'shows the cause, the advice and the certificate at ${scale}x',
        (tester) async {
          await pumpSheet(
            tester,
            read: (_, _) async => _letsEncrypt,
            scale: scale,
          );
          await tester.pumpAndSettle();

          expect(find.text(pl.certProblemTitle), findsOneWidget);
          expect(find.text(pl.certCauseWrongAddress), findsOneWidget);
          expect(
            find.text(
              pl.certHintWrongAddress('bambu.example.net', '192.168.1.50'),
            ),
            findsOneWidget,
          );
          expect(find.text('bambu.example.net'), findsOneWidget);
          expect(find.text('R11'), findsOneWidget);
          expect(find.text('3F9A1C7E'), findsOneWidget);
          expect(find.text(pl.certViewNote), findsOneWidget);
          expect(tester.takeException(), isNull);
        },
      );
    }

    testWidgets('waits for the certificate with a spinner, then replaces it', (
      tester,
    ) async {
      final pending = Completer<ServerCertificate?>();
      await pumpSheet(tester, read: (_, _) => pending.future);
      await tester.pump();

      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(find.text(pl.certCauseWrongAddress), findsNothing);

      pending.complete(_letsEncrypt);
      await tester.pumpAndSettle();
      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(find.text(pl.certCauseWrongAddress), findsOneWidget);
    });

    testWidgets(
      'reads the certificate once, for the host and port it was given',
      (tester) async {
        final asked = <(String, int)>[];
        await pumpSheet(
          tester,
          read: (h, p) async {
            asked.add((h, p));
            return _letsEncrypt;
          },
        );
        await tester.pumpAndSettle();
        // A change of window size rebuilds the sheet's state.
        tester.view.physicalSize = const Size(500, 900);
        addTearDown(tester.view.resetPhysicalSize);
        await tester.pumpAndSettle();

        expect(asked, [('192.168.1.50', 443)]);
      },
    );

    testWidgets(
      'says so when the certificate could not be read, and offers no copy',
      (tester) async {
        await pumpSheet(tester, read: (_, _) async => null);
        await tester.pumpAndSettle();

        expect(find.text(pl.certUnavailable), findsOneWidget);
        expect(find.text(pl.certCopyFingerprint), findsNothing);
        expect(find.text(pl.certCauseWrongAddress), findsOneWidget);
      },
    );

    testWidgets('copies the whole fingerprint, and says it did', (
      tester,
    ) async {
      await pumpSheet(tester, read: (_, _) async => _letsEncrypt);
      await tester.pumpAndSettle();

      final copy = byLogId('setup.certificate_copy_fingerprint');
      await tester.ensureVisible(copy);
      await tester.tap(copy);
      await tester.pumpAndSettle();

      expect(copied, _fingerprint);
      expect(find.text(pl.certFingerprintCopied), findsOneWidget);
      expect(find.text(pl.certCopyFingerprint), findsNothing);
    });

    testWidgets('the fingerprint is one value for a screen reader', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await pumpSheet(tester, read: (_, _) async => _letsEncrypt);
      await tester.pumpAndSettle();

      expect(
        find.bySemanticsLabel(
          RegExp(r'3F9A1C7E 82B04D65 AE17C390 5D28F6B1 0C4E9A73 B6D1288F'),
        ),
        findsOneWidget,
      );
      expect(find.bySemanticsLabel('3F9A1C7E'), findsNothing);
      handle.dispose();
    });

    testWidgets('the copy confirmation is read out', (tester) async {
      final handle = tester.ensureSemantics();
      await pumpSheet(tester, read: (_, _) async => _letsEncrypt);
      await tester.pumpAndSettle();
      final copy = byLogId('setup.certificate_copy_fingerprint');
      await tester.ensureVisible(copy);
      await tester.tap(copy);
      await tester.pumpAndSettle();

      expect(
        tester
            .getSemantics(find.text(pl.certFingerprintCopied))
            .getSemanticsData()
            .flagsCollection
            .isLiveRegion,
        isTrue,
      );
      handle.dispose();
    });

    testWidgets('the diagnosis is read out when it replaces the spinner', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await pumpSheet(tester, read: (_, _) async => _letsEncrypt);
      await tester.pumpAndSettle();

      expect(
        tester
            .getSemantics(find.text(pl.certCauseWrongAddress))
            .getSemanticsData()
            .flagsCollection
            .isLiveRegion,
        isTrue,
      );
      handle.dispose();
    });

    testWidgets('a reader that breaks is reported and the sheet says so', (
      tester,
    ) async {
      await pumpSheet(tester, read: (_, _) async => throw StateError('boom'));
      await tester.pumpAndSettle();

      expect(find.text(pl.certUnavailable), findsOneWidget);
      expect(tester.takeException(), isA<StateError>());
    });

    testWidgets('an empty subject shows a dash, not a blank line', (
      tester,
    ) async {
      final bare = ServerCertificate(
        subject: '',
        issuer: '/CN=R11',
        notBefore: DateTime.utc(2026),
        notAfter: DateTime.utc(2027),
        sha256: _fingerprint,
      );
      await pumpSheet(tester, read: (_, _) async => bare);
      await tester.pumpAndSettle();

      expect(find.text('—'), findsOneWidget);
    });

    testWidgets(
      'a long certificate name does not overflow at the largest scale',
      (tester) async {
        final long = ServerCertificate(
          subject: '/CN=${'a-very-long-printer-room-name.' * 4}example.net',
          issuer: '/O=${'An Authority With A Long Name ' * 3}/CN=Root',
          notBefore: DateTime.utc(2026, 1, 1),
          notAfter: DateTime.utc(2027, 1, 1),
          sha256: _fingerprint,
        );
        await pumpSheet(
          tester,
          read: (_, _) async => long,
          scale: testTextScales.last,
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
      },
    );
  });

  group('the setup screen', () {
    late SharedPreferences prefs;
    final asked = <(String, int)>[];

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      FlutterSecureStorage.setMockInitialValues({});
      prefs = await SharedPreferences.getInstance();
      asked.clear();
    });

    Future<void> pump(
      WidgetTester tester,
      String osMessage, {
      ServerCertificate? presented,
      double scale = 1,
    }) async {
      final dio = createBareDio()
        ..httpClientAdapter = _RefusingAdapter(osMessage);
      await pumpPhone(
        tester,
        const SetupScreen(),
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          noServerProfileOverride,
          credentialsStoreProvider.overrideWithValue(
            InMemoryCredentialsStore(),
          ),
          bareDioProvider.overrideWithValue(dio),
          serverCertificateReaderProvider.overrideWithValue((host, port) async {
            asked.add((host, port));
            return presented;
          }),
        ],
        builder: textScaled(scale),
      );
      await tester.pump();
    }

    Future<void> probe(WidgetTester tester, String url) async {
      await tester.enterText(find.byType(TextField).first, url);
      await tester.tap(byLogId('setup.test_connection'));
      await tester.pumpAndSettle();
    }

    const mismatch =
        '\n\tCERTIFICATE_VERIFY_FAILED: Hostname mismatch(handshake.cc:320)';
    final banner = byLogId('setup.certificate_problem');

    for (final scale in testTextScales) {
      testWidgets(
        'a refused certificate becomes a banner naming the cause at ${scale}x',
        (tester) async {
          await pump(tester, mismatch, scale: scale);
          await probe(tester, 'https://printers.example.com');

          expect(banner, findsOneWidget);
          expect(find.text(pl.certProblemTitle), findsOneWidget);
          expect(find.text(pl.certCauseWrongAddress), findsOneWidget);
          expect(tester.takeException(), isNull);
        },
      );
    }

    testWidgets('tapping it opens the sheet for the address that was probed', (
      tester,
    ) async {
      await pump(tester, mismatch, presented: _letsEncrypt);
      await probe(tester, 'https://printers.example.com');

      await tester.tap(banner);
      await tester.pumpAndSettle();

      expect(asked, [('printers.example.com', 443)]);
      expect(
        find.text(
          pl.certHintWrongAddress('bambu.example.net', 'printers.example.com'),
        ),
        findsOneWidget,
      );
    });

    testWidgets(
      'a refusal after the probe reached the server reads where it reached',
      (tester) async {
        // http://alias:8080 redirected to https://real.example.com:8443 and the
        // probe passed; the key check is the call that meets the refusal.
        final dio =
            createBareDio(check: fakeGatewayCheck(GatewayVerdict.server))
              ..httpClientAdapter = _ProbeOkThenRefusing(
                Uri.parse('https://real.example.com:8443'),
              );
        await pumpPhone(
          tester,
          const SetupScreen(),
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            noServerProfileOverride,
            credentialsStoreProvider.overrideWithValue(
              InMemoryCredentialsStore(),
            ),
            bareDioProvider.overrideWithValue(dio),
            serverCertificateReaderProvider.overrideWithValue((
              host,
              port,
            ) async {
              asked.add((host, port));
              return _letsEncrypt;
            }),
          ],
        );
        await tester.pump();
        await probe(tester, 'http://alias.example.com:8080');
        await tester.enterText(byLogId('setup.api_key'), 'bb_secret');
        await tester.ensureVisible(byLogId('setup.connect_api_key'));
        await tester.tap(byLogId('setup.connect_api_key'));
        await tester.pumpAndSettle();

        expect(banner, findsOneWidget);
        await tester.tap(banner);
        await tester.pumpAndSettle();

        expect(asked, [('real.example.com', 8443)]);
      },
    );

    testWidgets('an https address keeps its port', (tester) async {
      await pump(tester, mismatch, presented: _letsEncrypt);
      await probe(tester, 'https://printers.example.com:8443');

      await tester.tap(banner);
      await tester.pumpAndSettle();

      expect(asked, [('printers.example.com', 8443)]);
    });

    testWidgets('an http address reads 443: its port is the http hop\'s', (
      tester,
    ) async {
      await pump(tester, mismatch, presented: _letsEncrypt);
      await probe(tester, 'http://printers.example.com:8080');

      await tester.tap(banner);
      await tester.pumpAndSettle();

      expect(asked, [('printers.example.com', 443)]);
    });

    testWidgets('an address typed with no scheme reads port 443', (
      tester,
    ) async {
      await pump(tester, mismatch, presented: _letsEncrypt);
      await probe(tester, 'printers.example.com');

      await tester.tap(banner);
      await tester.pumpAndSettle();

      expect(asked, [('printers.example.com', 443)]);
    });

    testWidgets('an expired certificate says so in the banner', (tester) async {
      await pump(
        tester,
        '\n\tCERTIFICATE_VERIFY_FAILED: certificate has expired(handshake.cc:320)',
      );
      await probe(tester, 'https://printers.example.com');

      expect(find.text(pl.certCauseExpired), findsOneWidget);
    });

    testWidgets('an unknown issuer keeps the original line under the title', (
      tester,
    ) async {
      await pump(
        tester,
        '\n\tCERTIFICATE_VERIFY_FAILED: unable to get local issuer certificate(handshake.cc:320)',
      );
      await probe(tester, 'https://printers.example.com');

      expect(banner, findsOneWidget);
      expect(find.text(pl.errBadCertificate), findsOneWidget);
    });

    testWidgets('a refusal with a reason nobody knows is still a banner', (
      tester,
    ) async {
      await pump(tester, '\n\tCERTIFICATE_VERIFY_FAILED: something new');
      await probe(tester, 'https://printers.example.com');

      expect(banner, findsOneWidget);
      expect(find.text(pl.errBadCertificate), findsOneWidget);
    });

    testWidgets('a failure that is not a certificate shows no banner', (
      tester,
    ) async {
      final dio = createBareDio()..httpClientAdapter = _DownAdapter();
      await pumpPhone(
        tester,
        const SetupScreen(),
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          noServerProfileOverride,
          credentialsStoreProvider.overrideWithValue(
            InMemoryCredentialsStore(),
          ),
          bareDioProvider.overrideWithValue(dio),
        ],
      );
      await tester.pump();
      await probe(tester, 'https://printers.example.com');

      expect(banner, findsNothing);
      expect(find.text(pl.errServerUnreachable), findsOneWidget);
    });
  });
}

class _DownAdapter implements HttpClientAdapter {
  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async => throw DioException.connectionError(
    requestOptions: options,
    reason: 'no route',
  );

  @override
  void close({bool force = false}) {}
}
