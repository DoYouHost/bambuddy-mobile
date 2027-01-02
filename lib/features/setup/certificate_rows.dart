import 'package:app_diagnostics/app_diagnostics.dart';
import 'package:app_util/app_util.dart' show CustomCa;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/api/client_cert.dart';
import '../../core/api/tls_overrides.dart' show TlsIdentity;
import '../../core/theme/dash_theme.dart';
import '../../l10n/app_localizations.dart';
import '../../providers.dart';
import '../common/device_files.dart';
import 'address_draft.dart';

/// The CA (#62) and the client certificate (#65) behind one import button:
/// the file says which it is. A key, or a password, makes it the client
/// certificate, even one that fails to load; a bare certificate is a CA. Each kind has one slot, so an
/// import replaces what was there and the button never hides. Any file type:
/// the picker filters by MIME type, and `.pem`, `.der` or a file with no
/// extension would not be offered at all, so the parsers are the filter.
class CertificateRows extends ConsumerStatefulWidget {
  const CertificateRows({
    super.key,
    this.enabled = true,
    this.area = 'setup',
    this.draft,
  });

  final bool enabled;

  /// The screen the controls log under.
  final String area;

  /// Changed in place of what is stored, for an address that is being edited.
  final AddressDraft? draft;

  @override
  ConsumerState<CertificateRows> createState() => _CertificateRowsState();
}

class _CertificateRowsState extends ConsumerState<CertificateRows> {
  /// A second tap while the picker opens would fail as "already active" and
  /// read as a broken file.
  bool _picking = false;

  /// The setup's: of the server being added, never of the selected one meanwhile.
  NotifierProvider<TlsIdentityNotifier, TlsIdentity> get _stored =>
      addressTlsProvider(ref.read(setupTlsSlotProvider));

  Future<void> _setCa(CustomCa? ca) async => widget.draft == null
      ? await ref.read(_stored.notifier).setCa(ca)
      : widget.draft!.setCa(ca);

  Future<void> _setCert(ClientCert? cert) async => widget.draft == null
      ? await ref.read(_stored.notifier).setCert(cert)
      : widget.draft!.setCert(cert);

  @override
  Widget build(BuildContext context) => switch (widget.draft) {
    null => _rows(
      context,
      ref.watch(addressTlsProvider(ref.watch(setupTlsSlotProvider))),
    ),
    final draft => ValueListenableBuilder(
      valueListenable: draft,
      builder: (context, identity, _) => _rows(context, identity),
    ),
  };

  Widget _rows(BuildContext context, TlsIdentity identity) {
    final l10n = AppLocalizations.of(context);
    final t = DashTokens.of(context);
    final (:ca, :cert, edge: _) = identity;
    final enabled = widget.enabled && !_picking;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (ca != null)
          DashInstalledRow(
            id: '${widget.area}.ca_remove',
            icon: Icons.verified_user,
            label: l10n.customCaTrusted(ca.name),
            removeTooltip: l10n.customCaRemove,
            confirmTitle: l10n.customCaRemoveTitle,
            confirmMessage: l10n.customCaRemoveMessage,
            confirmLabel: l10n.certificateRemoveConfirm,
            onRemove: enabled ? () => _setCa(null) : null,
          ),
        if (cert != null)
          DashInstalledRow(
            id: '${widget.area}.client_cert_remove',
            icon: Icons.badge,
            label: l10n.clientCertInUse(cert.name),
            removeTooltip: l10n.clientCertRemove,
            confirmTitle: l10n.clientCertRemoveTitle,
            confirmMessage: l10n.clientCertRemoveMessage,
            confirmLabel: l10n.certificateRemoveConfirm,
            onRemove: enabled ? () => _setCert(null) : null,
          ),
        logTag(
          '${widget.area}.cert_import',
          TextButton.icon(
            onPressed: enabled ? () => _import(l10n) : null,
            icon: Icon(
              Icons.verified_user_outlined,
              size: DashIcon.md,
              color: t.textSecondary,
            ),
            label: Text(l10n.certificateImport),
            style: TextButton.styleFrom(foregroundColor: t.textSecondary),
          ),
        ),
      ],
    );
  }

  Future<void> _import(AppLocalizations l10n) async {
    if (_picking) return;
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _picking = true);
    try {
      final picked = await pickFileFromDevice();
      if (!mounted) return;
      if (picked.outcome == DeviceFileOutcome.failed) {
        messenger.snack(l10n.customCaPickFailed);
        return;
      }
      final file = picked.file;
      if (file == null) return;
      final bytes = await readSmallPickedFile(file, ClientCert.maxBytes);
      if (!mounted) return;
      // The client certificate goes first: CustomCa.parse takes the
      // certificates out of any PEM, a bundle with a key included.
      var client = ClientCert.parse(file.name, bytes, '');
      final locked = client.wrongPassword;
      if (locked) {
        final password = await showDialog<String>(
          context: context,
          builder: (_) =>
              _PasswordDialog(id: '${widget.area}.client_cert_password'),
        );
        if (password == null || !mounted) return;
        client = ClientCert.parse(file.name, bytes, password);
      }
      if (client.cert case final cert?) {
        await _setCert(cert);
        return;
      }
      // A password or a key says the file is a client certificate; the CA
      // slot would keep its certificate and drop the reason it failed.
      if (locked || ClientCert.holdsKey(bytes)) {
        messenger.snack(
          client.wrongPassword
              ? l10n.clientCertWrongPassword
              : l10n.clientCertInvalid,
        );
        return;
      }
      final ca = CustomCa.parse(file.name, bytes);
      if (ca == null) {
        messenger.snack(l10n.certificateInvalid);
        return;
      }
      await _setCa(ca);
    } finally {
      if (mounted) setState(() => _picking = false);
    }
  }
}

/// Not `promptName`: that trims, and a password may end in a space, and shows
/// what is typed.
class _PasswordDialog extends StatefulWidget {
  const _PasswordDialog({required this.id});

  final String id;

  @override
  State<_PasswordDialog> createState() => _PasswordDialogState();
}

class _PasswordDialogState extends State<_PasswordDialog> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final labels = MaterialLocalizations.of(context);
    return logSurface(
      widget.id,
      AlertDialog(
        scrollable: true,
        title: Text(l10n.clientCertPasswordTitle),
        content: TextField(
          controller: _controller,
          autofocus: true,
          obscureText: true,
          enableSuggestions: false,
          autocorrect: false,
          keyboardType: TextInputType.visiblePassword,
          decoration: InputDecoration(labelText: l10n.passwordLabel),
          onSubmitted: (v) => Navigator.pop(context, v),
        ).tagged('${widget.id}.field'),
        actions: [
          logTag(
            '${widget.id}.cancel',
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(labels.cancelButtonLabel),
            ),
          ),
          logTag(
            '${widget.id}.save',
            FilledButton(
              onPressed: () => Navigator.pop(context, _controller.text),
              child: Text(labels.okButtonLabel),
            ),
          ),
        ],
      ),
    );
  }
}
