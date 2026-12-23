import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:bambuddy_mobile/core/api/api_exceptions.dart';
import 'package:bambuddy_mobile/core/api/custom_ca.dart';
import 'package:bambuddy_mobile/core/api/tls_failure.dart';
import 'package:bambuddy_mobile/core/api/tls_overrides.dart';
import 'package:crypto/crypto.dart' as crypto;
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

// Fixtures in test/fixtures/tls/chain: a throwaway root, an intermediate named
// like a Let's Encrypt one, and leaves signed by it; every key but the leaves'
// was discarded. The valid ones last a hundred years, so no test here depends
// on the date; the expired and not-yet-valid ones are 2000 and 2099.
const _dir = 'test/fixtures/tls/chain';

/// The SHA-256 of the first certificate in [pem], worked out here from the file,
/// not by the code under test.
String _fingerprint(String pem) {
  final body = RegExp(
    r'-----BEGIN CERTIFICATE-----([^-]+)-----END CERTIFICATE-----',
  ).firstMatch(File('$_dir/$pem').readAsStringSync())![1]!;
  final der = base64.decode(body.replaceAll(RegExp(r'\s'), ''));
  return crypto.sha256.convert(der).toString().toUpperCase();
}

Future<HttpServer> _serve(String chain, String key) async {
  final context = SecurityContext()
    ..useCertificateChain('$_dir/$chain')
    ..usePrivateKey('$_dir/$key');
  final server = await HttpServer.bindSecure(
    InternetAddress.loopbackIPv4,
    0,
    context,
  );
  server.listen((request) => request.response.close());
  addTearDown(() => server.close(force: true));
  return server;
}

/// What a request to [host] on [server] ends in, trusting the fixture root.
Future<Object> _request(
  HttpServer server,
  String host, {
  bool trustRoot = true,
}) async {
  // An unrelated CA stands in for "nothing imported": useTls with neither would
  // leave the test binding's mock client in place and nothing would connect.
  useTls(
    CustomCa.parse(
      'ca.pem',
      File(
        trustRoot ? '$_dir/root.pem' : 'test/fixtures/tls/ca.pem',
      ).readAsBytesSync(),
    ),
    null,
  );
  addTearDown(() => useTls(null, null));
  try {
    return await Dio().get<dynamic>('https://$host:${server.port}/');
  } on DioException catch (e) {
    return mapDioException(e);
  }
}

void main() {
  group('classifyTlsFailure', () {
    // The texts BoringSSL printed through dart:io for each fixture.
    const cases = {
      'CERTIFICATE_VERIFY_FAILED: Hostname mismatch(handshake.cc:320)':
          TlsFailure.wrongAddress,
      'CERTIFICATE_VERIFY_FAILED: IP address mismatch(handshake.cc:320)':
          TlsFailure.wrongAddress,
      'CERTIFICATE_VERIFY_FAILED: certificate has expired(handshake.cc:320)':
          TlsFailure.expired,
      'CERTIFICATE_VERIFY_FAILED: certificate is not yet valid(handshake.cc:320)':
          TlsFailure.notYetValid,
      'CERTIFICATE_VERIFY_FAILED: unable to get local issuer certificate(handshake.cc:320)':
          TlsFailure.untrustedIssuer,
      'CERTIFICATE_VERIFY_FAILED: unable to get issuer certificate(handshake.cc:320)':
          TlsFailure.untrustedIssuer,
      'CERTIFICATE_VERIFY_FAILED: self signed certificate in certificate chain(handshake.cc:320)':
          TlsFailure.untrustedIssuer,
      'CERTIFICATE_VERIFY_FAILED: self signed certificate(handshake.cc:320)':
          TlsFailure.untrustedIssuer,
      'CERTIFICATE_VERIFY_FAILED: self-signed certificate in certificate chain':
          TlsFailure.untrustedIssuer,
    };
    for (final MapEntry(:key, :value) in cases.entries) {
      test('reads "$key" as $value', () {
        expect(classifyTlsFailure('\n\t$key'), value);
      });
    }

    test('does not care about case or surrounding text', () {
      expect(
        classifyTlsFailure('  HOSTNAME MISMATCH  '),
        TlsFailure.wrongAddress,
      );
    });

    test('a CRL that is not yet valid is not the certificate', () {
      expect(
        classifyTlsFailure('CERTIFICATE_VERIFY_FAILED: CRL is not yet valid'),
        TlsFailure.other,
      );
    });

    test('an empty, missing or unknown text is "other"', () {
      expect(classifyTlsFailure(null), TlsFailure.other);
      expect(classifyTlsFailure(''), TlsFailure.other);
      expect(classifyTlsFailure('   '), TlsFailure.other);
      expect(
        classifyTlsFailure('CERTIFICATE_VERIFY_FAILED: something new'),
        TlsFailure.other,
      );
      expect(classifyTlsFailure('Connection reset by peer'), TlsFailure.other);
    });
  });

  group('distinguished names', () {
    test('takes the value of a key', () {
      expect(dnValue('/C=US/O=Let\'s Encrypt/CN=R11', 'CN'), 'R11');
      expect(dnValue('/C=US/O=Let\'s Encrypt/CN=R11', 'o'), "Let's Encrypt");
    });

    test('an escaped slash stays in the value', () {
      expect(dnValue(r'/O=A\/B/CN=host', 'O'), 'A/B');
    });

    test('an escaped backslash does not escape the slash after it', () {
      expect(dnValue(r'/O=A\\/CN=host', 'O'), r'A\');
      expect(dnValue(r'/O=A\\/CN=host', 'CN'), 'host');
    });

    test('a missing or empty key is null', () {
      expect(dnValue('/C=US', 'CN'), isNull);
      expect(dnValue('/CN=/O=x', 'CN'), isNull);
      expect(dnValue('', 'CN'), isNull);
      expect(dnValue('garbage', 'CN'), isNull);
    });

    test('the name falls back from CN to O to the whole text', () {
      expect(dnName('/O=Org/CN=host'), 'host');
      expect(dnName('/O=Org'), 'Org');
      expect(dnName('/C=US'), '/C=US');
    });
  });

  group('ServerCertificate.isLetsEncrypt', () {
    ServerCertificate by(String issuer) => ServerCertificate(
      subject: '/CN=x',
      issuer: issuer,
      notBefore: DateTime.utc(2026),
      notAfter: DateTime.utc(2027),
      sha256: 'A' * 64,
    );

    test('is the issuer organisation, not any text that mentions it', () {
      expect(by("/C=US/O=Let's Encrypt/CN=R11").isLetsEncrypt, isTrue);
      expect(by("/O=let's encrypt/CN=E5").isLetsEncrypt, isTrue);
      expect(by("/O=Let's Encrypt Test CA/CN=R11").isLetsEncrypt, isFalse);
      expect(by("/O=Homelab/CN=Not Let's Encrypt").isLetsEncrypt, isFalse);
      expect(by('').isLetsEncrypt, isFalse);
    });
  });

  group('against a real TLS server', () {
    test('a full chain from the imported root is trusted', () async {
      final server = await _serve('fullchain-name.pem', 'leaf-name.key');
      final result = await _request(server, 'localhost');
      expect(result, isA<Response<dynamic>>());
    });

    final failures = {
      'an expired certificate': (
        'fullchain-expired.pem',
        'leaf-expired.key',
        'localhost',
        TlsFailure.expired,
      ),
      'a certificate that is not valid yet': (
        'fullchain-future.pem',
        'leaf-future.key',
        'localhost',
        TlsFailure.notYetValid,
      ),
      'a certificate for an IP reached by name': (
        'fullchain-ip.pem',
        'leaf-ip.key',
        'localhost',
        TlsFailure.wrongAddress,
      ),
      'a certificate for a name reached by IP': (
        'fullchain-name.pem',
        'leaf-name.key',
        '127.0.0.1',
        TlsFailure.wrongAddress,
      ),
      'a server that leaves out its intermediate': (
        'leaf-name.pem',
        'leaf-name.key',
        'localhost',
        TlsFailure.untrustedIssuer,
      ),
    };
    for (final MapEntry(:key, :value) in failures.entries) {
      test('$key is refused as ${value.$4}', () async {
        final server = await _serve(value.$1, value.$2);
        final result = await _request(server, value.$3);
        expect(result, isA<NetworkException>());
        expect((result as NetworkException).code, AppErrorCode.badCertificate);
        expect(result.tlsFailure, value.$4);
      });
    }

    test('a root nobody imported is an untrusted issuer', () async {
      final server = await _serve('fullchain-name.pem', 'leaf-name.key');
      final result = await _request(server, 'localhost', trustRoot: false);
      expect(
        (result as NetworkException).tlsFailure,
        TlsFailure.untrustedIssuer,
      );
    });
  });

  group('fetchServerCertificate', () {
    test('reads what a server with a full chain presented', () async {
      final server = await _serve('fullchain-name.pem', 'leaf-name.key');
      final cert = await fetchServerCertificate('127.0.0.1', server.port);
      expect(cert, isNotNull);
      expect(cert!.subjectName, 'bambu.test');
      expect(cert.issuerName, 'R11');
      expect(cert.isLetsEncrypt, isTrue);
      expect(cert.sha256, _fingerprint('leaf-name.pem'));
      expect(cert.sha256, hasLength(64));
      expect(cert.fingerprintGroups, hasLength(8));
      expect(cert.fingerprintGroups.join(), cert.sha256);
      expect(cert.notAfter.isAfter(DateTime.utc(2100)), isTrue);
    });

    test('reads the leaf of a server that sends no intermediate', () async {
      final server = await _serve('leaf-name.pem', 'leaf-name.key');
      final cert = await fetchServerCertificate('127.0.0.1', server.port);
      expect(cert!.sha256, _fingerprint('leaf-name.pem'));
    });

    test('reads an expired and a not yet valid certificate', () async {
      final expired = await _serve('fullchain-expired.pem', 'leaf-expired.key');
      final old = await fetchServerCertificate('127.0.0.1', expired.port);
      expect(old!.notAfter.year, 2001);
      final future = await _serve('fullchain-future.pem', 'leaf-future.key');
      final soon = await fetchServerCertificate('127.0.0.1', future.port);
      expect(soon!.notBefore.year, 2099);
    });

    test('reads one for another name than the address asked', () async {
      final server = await _serve('fullchain-ip.pem', 'leaf-ip.key');
      final cert = await fetchServerCertificate('localhost', server.port);
      expect(cert!.sha256, _fingerprint('leaf-ip.pem'));
    });

    test(
      'is null, and soon, for a server that accepts and never speaks',
      () async {
        final tarpit = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
        final held = <Socket>[];
        final closedByClient = Completer<void>();
        tarpit.listen((socket) {
          held.add(socket);
          // The client hanging up shows as the stream ending.
          socket.listen(
            (_) {},
            onDone: closedByClient.complete,
            onError: (Object _) => closedByClient.complete(),
          );
        });
        addTearDown(() async {
          for (final s in held) {
            s.destroy();
          }
          await tarpit.close();
        });
        final watch = Stopwatch()..start();
        final cert = await fetchServerCertificate(
          '127.0.0.1',
          tarpit.port,
          timeout: const Duration(seconds: 1),
        );
        expect(cert, isNull);
        expect(watch.elapsed, lessThan(const Duration(seconds: 4)));
        await closedByClient.future.timeout(
          const Duration(seconds: 2),
          onTimeout: () =>
              fail('the connection was left open after the timeout'),
        );
      },
    );

    test(
      'never completes the handshake: the server sees no connection',
      () async {
        final context = SecurityContext()
          ..useCertificateChain('$_dir/fullchain-name.pem')
          ..usePrivateKey('$_dir/leaf-name.key');
        final server = await SecureServerSocket.bind(
          InternetAddress.loopbackIPv4,
          0,
          context,
        );
        addTearDown(server.close);
        var completed = 0;
        server.listen((socket) {
          completed++;
          socket.destroy();
        }, onError: (Object _) {});

        final cert = await fetchServerCertificate('127.0.0.1', server.port);
        await Future<void>.delayed(const Duration(milliseconds: 300));

        expect(cert, isNotNull);
        expect(completed, 0, reason: 'the certificate was read, not accepted');
      },
    );

    test('is null where nothing listens', () async {
      final probe = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
      final port = probe.port;
      await probe.close();
      expect(await fetchServerCertificate('127.0.0.1', port), isNull);
    });

    test('is null for a server that does not speak TLS', () async {
      final plain = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      addTearDown(() => plain.close(force: true));
      plain.listen((r) => r.response.close());
      expect(
        await fetchServerCertificate(
          '127.0.0.1',
          plain.port,
          timeout: const Duration(seconds: 2),
        ),
        isNull,
      );
    });
  });
}
