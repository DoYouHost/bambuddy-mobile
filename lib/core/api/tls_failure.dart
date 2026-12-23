import 'dart:async';
import 'dart:io';

import 'package:crypto/crypto.dart' as crypto;

/// Why `dart:io` refused a server's certificate, read from the BoringSSL text
/// of the handshake error (the only place the reason survives: the
/// `badCertificateCallback` gets the leaf alone, no chain and no error code).
///
/// [untrustedIssuer] is two causes `dart:io` words the same — a server that
/// leaves out its intermediate certificate and an issuer the phone does not
/// know; [ServerCertificate.isLetsEncrypt] tells them apart where it matters.
enum TlsFailure { wrongAddress, expired, notYetValid, untrustedIssuer, other }

/// The wording is what BoringSSL printed through `dart:io` for each fixture in
/// `test/fixtures/tls/chain`, measured on 2026-12-23: the hostname and IP
/// mismatches, the expiry, "not yet valid" and "unable to get local issuer
/// certificate". "unable to get issuer certificate" and the hyphenated
/// "self-signed" are OpenSSL spellings kept as aliases, with no fixture.
TlsFailure classifyTlsFailure(String? osMessage) {
  final text = (osMessage ?? '').toLowerCase();
  if (text.contains('hostname mismatch') ||
      text.contains('ip address mismatch')) {
    return TlsFailure.wrongAddress;
  }
  if (text.contains('certificate has expired')) return TlsFailure.expired;
  if (text.contains('certificate is not yet valid')) {
    return TlsFailure.notYetValid;
  }
  if (text.contains('unable to get local issuer certificate') ||
      text.contains('unable to get issuer certificate') ||
      text.contains('self signed certificate') ||
      text.contains('self-signed certificate')) {
    return TlsFailure.untrustedIssuer;
  }
  return TlsFailure.other;
}

/// What a server presented, for the person to read. Not a trust decision: the
/// app never trusts a certificate on the strength of having shown it.
class ServerCertificate {
  const ServerCertificate({
    required this.subject,
    required this.issuer,
    required this.notBefore,
    required this.notAfter,
    required this.sha256,
  });

  /// `dart:io` hands over a distinguished name as `/C=US/O=Org/CN=name`.
  final String subject;
  final String issuer;
  final DateTime notBefore;
  final DateTime notAfter;

  /// Upper-case hex of the DER, 64 characters.
  final String sha256;

  factory ServerCertificate.fromX509(X509Certificate cert) => ServerCertificate(
    subject: cert.subject,
    issuer: cert.issuer,
    notBefore: cert.startValidity,
    notAfter: cert.endValidity,
    sha256: _hex(crypto.sha256.convert(cert.der).bytes),
  );

  /// The name to show for [subject]: its common name, else its organisation.
  String get subjectName => dnName(subject);
  String get issuerName => dnName(issuer);

  /// Let's Encrypt names its issuers `R10`..`R14` and `E5`..`E9` under the
  /// organisation "Let's Encrypt".
  bool get isLetsEncrypt =>
      dnValue(issuer, 'O')?.toLowerCase() == "let's encrypt";

  /// The fingerprint in groups of eight, for a person comparing it by eye.
  List<String> get fingerprintGroups => [
    for (var i = 0; i < sha256.length; i += 8)
      sha256.substring(i, i + 8 > sha256.length ? sha256.length : i + 8),
  ];
}

/// The value of [key] in a `dart:io` distinguished name (`/C=US/CN=name`), or
/// null. A backslash escapes a slash or another backslash inside a value.
String? dnValue(String dn, String key) {
  for (final part in _splitDn(dn)) {
    final eq = part.indexOf('=');
    if (eq > 0 && part.substring(0, eq).toUpperCase() == key.toUpperCase()) {
      final value = part.substring(eq + 1).trim();
      return value.isEmpty ? null : value;
    }
  }
  return null;
}

/// [dn] cut at its unescaped slashes, with `\/` and `\\` resolved.
List<String> _splitDn(String dn) {
  final parts = <String>[];
  final current = StringBuffer();
  for (var i = 0; i < dn.length; i++) {
    final c = dn[i];
    if (c == r'\' &&
        i + 1 < dn.length &&
        (dn[i + 1] == r'\' || dn[i + 1] == '/')) {
      current.write(dn[++i]);
    } else if (c == '/') {
      parts.add(current.toString());
      current.clear();
    } else {
      current.write(c);
    }
  }
  return parts..add(current.toString());
}

/// The name a person recognises in [dn]: CN, else O, else the whole string.
String dnName(String dn) => dnValue(dn, 'CN') ?? dnValue(dn, 'O') ?? dn;

String _hex(List<int> bytes) => [
  for (final b in bytes) b.toRadixString(16).padLeft(2, '0').toUpperCase(),
].join();

/// Connects once to [host]:[port] and returns the certificate the server
/// presented, or null when none could be read (the server is down or silent, it
/// is not TLS, or it answered with a certificate this phone already trusts).
///
/// Always answers `false` to the bad-certificate question: this reads a
/// certificate, it never accepts one. [timeout] covers the TCP connect and the
/// handshake separately: `SecureSocket.connect` applies it to the connect only,
/// so a server that accepts and then says nothing would hold the sheet open.
Future<ServerCertificate?> fetchServerCertificate(
  String host,
  int port, {
  Duration timeout = const Duration(seconds: 5),
}) async {
  X509Certificate? seen;
  // A RawSocket kept apart from the TLS layer, not `SecureSocket.connect`: the
  // handshake has no handle of its own, and a server that accepted the
  // connection and never answered would stay connected after the timeout. This
  // one is closed from here.
  RawSocket? raw;
  try {
    raw = await RawSocket.connect(host, port, timeout: timeout);
    final secured = await RawSecureSocket.secure(
      raw,
      host: host,
      onBadCertificate: (cert) {
        seen = cert;
        return false;
      },
    ).timeout(timeout);
    await secured.close();
  } on HandshakeException {
    // The expected end: the certificate was refused after it was seen.
  } on SocketException {
    return null;
  } on TimeoutException {
    return null;
  } on TlsException {
    return null;
  } finally {
    // Not awaited: a socket that is being torn down owes nothing to the caller.
    raw?.close().then<void>((_) {}, onError: (Object _) {});
  }
  final cert = seen;
  return cert == null ? null : ServerCertificate.fromX509(cert);
}
