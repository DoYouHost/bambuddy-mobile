import 'package:app_gateway/app_gateway.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/settings/server_keys.dart';
import '../../../l10n/app_localizations.dart';
import '../../../providers.dart';
import '../../setup/gateway_access.dart';
import 'connection_banner.dart';

/// Says the gateway stopped accepting the credential (#72) and offers the way out
/// from the banner: signing in again for a browser session, the form for fixed
/// credentials. Only while the saved credential is for the host that was refused
/// and the app is at that host: a banner for one the person has since replaced,
/// removed or moved away from would be stale news.
class EdgeSessionBanner extends ConsumerStatefulWidget {
  const EdgeSessionBanner({super.key});

  @override
  ConsumerState<EdgeSessionBanner> createState() => _EdgeSessionBannerState();
}

class _EdgeSessionBannerState extends ConsumerState<EdgeSessionBanner> {
  bool _busy = false;

  /// Held until the way out is over, so a second tap in the frame of the first
  /// cannot push a second screen. Lowered on the error path too, which is
  /// rethrown: a bug in the app belongs in the report, and the banner must not
  /// stay dead behind it.
  Future<void> _fix(GatewayCredential saved, TlsSlot slot) async {
    if (_busy) return;
    setState(() => _busy = true);
    final server = gatewayServerFor(
      ref.read(serverProfileProvider),
      saved.host,
    );
    try {
      if (saved.isFixed) {
        await openGatewayForm(
          context,
          server: server,
          area: 'dashboard',
          slot: slot,
        );
      } else {
        await signInAgain(context, server: server, slot: slot);
      }
    } catch (_) {
      if (mounted) setState(() => _busy = false);
      rethrow;
    }
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final ended = ref.watch(edgeSessionEndedProvider);
    final slot = ref.watch(tlsSlotInUseProvider);
    final saved = ref.watch(addressTlsProvider(slot)).edge;
    final host = Uri.tryParse(ref.watch(serverUrlProvider) ?? '')?.host;
    if (ended == null ||
        saved == null ||
        saved.host != ended ||
        host != ended) {
      return const SizedBox.shrink();
    }
    final l10n = AppLocalizations.of(context);
    final (message, label, id) = switch (saved) {
      BrowserSession() => (
        l10n.edgeSessionBanner,
        l10n.edgeAccessSignIn,
        'dashboard.edge_session_sign_in',
      ),
      ServiceToken() || HeaderCredential() => (
        l10n.edgeTokenBanner,
        l10n.edgeAccessSetUp,
        'dashboard.edge_token_replace',
      ),
    };
    return ConnectionBanner(
      id: id,
      message: message,
      actionLabel: label,
      onAction: _busy ? null : () => _fix(saved, slot),
    );
  }
}
