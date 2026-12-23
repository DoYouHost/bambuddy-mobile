import 'package:app_diagnostics/app_diagnostics.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/api/tls_failure.dart';
import '../../core/format/datetime_format.dart';
import '../../core/theme/dash_theme.dart';
import '../../l10n/app_localizations.dart';

/// The heading and the advice for a refused certificate, from what the
/// handshake said ([failure]) and what the server presented ([cert], null when
/// it could not be read).
///
/// `dart:io` words "the issuer is not known" and "the server left out its
/// intermediate certificate" the same; the issuer on the certificate is what
/// tells a Let's Encrypt chain that is incomplete from a private CA.
({String heading, String hint}) certificateProblemText(
  AppLocalizations l10n,
  TlsFailure failure,
  ServerCertificate? cert,
  String host, {
  required String Function(DateTime) date,
}) {
  final name = _nameToUse(cert, host);
  return switch (failure) {
    TlsFailure.wrongAddress => (
      heading: l10n.certCauseWrongAddress,
      hint: name == null
          ? l10n.certHintWrongAddressNoName
          : l10n.certHintWrongAddress(name, host),
    ),
    TlsFailure.expired => (
      heading: l10n.certCauseExpired,
      hint: cert == null
          ? l10n.certHintClock
          : l10n.certHintExpired(date(cert.notAfter.toLocal())),
    ),
    TlsFailure.notYetValid => (
      heading: l10n.certCauseNotYetValid,
      hint: cert == null
          ? l10n.certHintClock
          : l10n.certHintNotYetValid(date(cert.notBefore.toLocal())),
    ),
    TlsFailure.untrustedIssuer when _isIncompleteChain(cert) => (
      heading: l10n.certCauseIncompleteChain,
      hint: l10n.certHintIncompleteChain,
    ),
    TlsFailure.untrustedIssuer => (
      heading: l10n.certCauseUnknownIssuer,
      hint: l10n.certHintUnknownIssuer,
    ),
    _ => (heading: l10n.errBadCertificate, hint: l10n.certHintOther),
  };
}

/// A Let's Encrypt certificate the phone cannot chain to a root: the server
/// left its intermediate out. A self-signed one has no chain to be missing.
bool _isIncompleteChain(ServerCertificate? cert) =>
    cert != null && cert.isLetsEncrypt && cert.subject != cert.issuer;

/// The name to tell the person to connect with: the subject's common name
/// (never the organisation or the raw subject, which a certificate without one
/// falls back to), unless it is a wildcard pattern or the name they already
/// used (a certificate whose subject matches can still refuse an address its
/// alternative names leave out).
String? _nameToUse(ServerCertificate? cert, String host) {
  final name = cert == null ? null : dnValue(cert.subject, 'CN')?.trim();
  if (name == null || name.isEmpty || name.startsWith('*')) return null;
  return name.toLowerCase() == host.toLowerCase() ? null : name;
}

/// Opens the sheet that explains why [host]:[port] was refused and shows the
/// certificate it presented. Reading it trusts nothing.
Future<void> showCertificateProblemSheet(
  BuildContext context, {
  required TlsFailure failure,
  required String host,
  required int port,
  Future<ServerCertificate?> Function(String host, int port) read =
      fetchServerCertificate,
}) => dashSheet<void>(
  context,
  builder: (_) => CertificateProblemSheet(
    failure: failure,
    host: host,
    port: port,
    read: read,
  ),
);

class CertificateProblemSheet extends StatefulWidget {
  const CertificateProblemSheet({
    super.key,
    required this.failure,
    required this.host,
    required this.port,
    this.read = fetchServerCertificate,
  });

  final TlsFailure failure;
  final String host;
  final int port;

  /// Reads the certificate; swapped in a test that must not open a socket.
  final Future<ServerCertificate?> Function(String host, int port) read;

  @override
  State<CertificateProblemSheet> createState() =>
      _CertificateProblemSheetState();
}

class _CertificateProblemSheetState extends State<CertificateProblemSheet> {
  // A reader that fails in a way it does not expect is an app bug: it is
  // reported, and the sheet still says the certificate is unavailable.
  late final Future<ServerCertificate?> _cert = widget
      .read(widget.host, widget.port)
      .catchError((Object error, StackTrace stack) {
        FlutterError.reportError(
          FlutterErrorDetails(
            exception: error,
            stack: stack,
            library: 'certificate problem sheet',
          ),
        );
        return null;
      });

  /// The copy button says so from the first copy on, as the API key dialog does
  /// (a snack bar could land under a route with no Scaffold); a second tap
  /// copies again and changes nothing on screen.
  bool _copied = false;

  Future<void> _copy(ServerCertificate cert) async {
    await Clipboard.setData(ClipboardData(text: cert.sha256));
    if (mounted) setState(() => _copied = true);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final t = DashTokens.of(context);
    return ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.9,
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
          DashSpace.gutter,
          0,
          DashSpace.gutter,
          DashSpace.lg,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Semantics(
              header: true,
              child: Text(l10n.certProblemTitle, style: t.titleMd),
            ),
            const SizedBox(height: DashSpace.sm),
            FutureBuilder<ServerCertificate?>(
              future: _cert,
              builder: (context, snapshot) {
                if (snapshot.connectionState != ConnectionState.done) {
                  return const Padding(
                    padding: EdgeInsets.all(DashSpace.lg),
                    child: DashLoading(),
                  );
                }
                return _body(context, l10n, t, snapshot.data);
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _body(
    BuildContext context,
    AppLocalizations l10n,
    DashTokens t,
    ServerCertificate? cert,
  ) {
    final text = certificateProblemText(
      l10n,
      widget.failure,
      cert,
      widget.host,
      date: DateTimeFormats.of(context).dateNamedMonth,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // The diagnosis replaces a spinner: read it out when it arrives.
        MergeSemantics(
          child: Semantics(
            liveRegion: true,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  text.heading,
                  style: t.bodyBold.copyWith(color: t.dangerInk),
                ),
                const SizedBox(height: DashSpace.xs),
                Text(text.hint, style: t.bodySoft),
              ],
            ),
          ),
        ),
        const SizedBox(height: DashSpace.lg),
        Text(l10n.certSheetSent, style: t.bodyBold),
        const SizedBox(height: DashSpace.sm),
        if (cert == null)
          Text(l10n.certUnavailable, style: t.bodySoft)
        else ...[
          _Facts(cert: cert),
          const SizedBox(height: DashSpace.xs),
          TextButton.icon(
            onPressed: () => _copy(cert),
            icon: Icon(_copied ? Icons.check : Icons.copy, size: DashIcon.md),
            // A live region, so the change from "Copy" to "Copied" is read out.
            label: Semantics(
              liveRegion: _copied,
              child: Text(
                _copied ? l10n.certFingerprintCopied : l10n.certCopyFingerprint,
              ),
            ),
          ).tagged('setup.certificate_copy_fingerprint'),
        ],
        const SizedBox(height: DashSpace.xs),
        Text(l10n.certViewNote, style: t.labelSoft),
      ],
    );
  }
}

/// The certificate as plain facts: who it is for, who vouched for it, when it is
/// good, and the fingerprint to compare with the one the server's owner knows.
class _Facts extends StatelessWidget {
  const _Facts({required this.cert});

  final ServerCertificate cert;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final t = DashTokens.of(context);
    final formats = DateTimeFormats.of(context);
    String day(DateTime d) => formats.dateNamedMonth(d.toLocal());
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(DashSpace.md),
      decoration: t.subCardBox(DashRadius.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _fact(t, l10n.certIssuedTo, _orDash(cert.subjectName)),
          _fact(t, l10n.certIssuedBy, _orDash(cert.issuerName)),
          _fact(
            t,
            l10n.certValid,
            '${day(cert.notBefore)} – ${day(cert.notAfter)}',
          ),
          Text(l10n.certFingerprint, style: t.labelSoft),
          const SizedBox(height: DashSpace.xs),
          // One value for a screen reader, not a stop per group of eight.
          Semantics(
            container: true,
            label: cert.fingerprintGroups.join(' '),
            child: ExcludeSemantics(
              child: Wrap(
                spacing: DashSpace.sm,
                runSpacing: DashSpace.xs,
                children: [
                  for (final group in cert.fingerprintGroups)
                    Text(group, style: t.monoLabel),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// A certificate can name nobody (a SAN-only one has an empty subject).
  static String _orDash(String value) => value.trim().isEmpty ? '—' : value;

  Widget _fact(DashTokens t, String label, String value) => Padding(
    padding: const EdgeInsets.only(bottom: DashSpace.sm),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: t.labelSoft),
        Text(value, style: t.bodyStrong),
      ],
    ),
  );
}
