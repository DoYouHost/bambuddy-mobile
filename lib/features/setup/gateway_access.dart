import 'package:app_diagnostics/app_diagnostics.dart';
import 'package:app_gateway/app_gateway.dart';
import 'package:app_gateway_ui/app_gateway_ui.dart';
import 'package:collection/collection.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/api/gateway_check.dart';
import '../../core/api/tls_overrides.dart' show TlsIdentity;
import '../../core/settings/server_keys.dart';
import '../../core/settings/server_profile.dart';
import '../../core/theme/dash_theme.dart';
import '../../l10n/app_localizations.dart';
import '../../providers.dart';
import 'address_draft.dart';
import 'gateway_sign_in_screen.dart';

// Per container, not global: a sheet torn down with its app never completes,
// and would block the next one for good.
final _sheetOpen = Expando<bool>('gatewaySheetOpen');

/// Tries an address that is not in force; replaced in tests, which open no socket.
final addressProbeProvider =
    Provider<
      Future<({AddressAnswer answer, String url})> Function(String, TlsIdentity)
    >((_) => tryAddress);

/// The notifier of [slot], null for the selected server's default address.
NotifierProvider<TlsIdentityNotifier, TlsIdentity> _identityOf(TlsSlot? slot) =>
    slot == null ? tlsIdentityProvider : addressTlsProvider(slot);

/// The address of [profile] that is on [host].
Uri? _addressOn(ServerProfile? profile, String host) =>
    [profile?.baseUrl, profile?.localUrl]
        .map((url) => Uri.tryParse(url ?? ''))
        .firstWhereOrNull((url) => url?.host == host);

/// Where a credential for [host] is tried: the saved server when it is on that
/// host, so its port and path prefix are kept, else the host's root.
Uri gatewayServerFor(ServerProfile? profile, String host) {
  final url = _addressOn(profile, host);
  if (url == null) return Uri(scheme: 'https', host: host);
  return url.replace(
    scheme: 'https',
    port: url.isScheme('https') ? url.port : 443,
  );
}

/// Opens the form for fixed gateway credentials of [server]'s host. True when
/// one was saved, also when it changed nothing: the same one typed again is
/// what a person does once the gateway was fixed, and the server has to be
/// asked again. It is kept for [slot], here and below the selected server's
/// default address without one. With a [draft], an address of the selected
/// server that is being edited, it is kept there and tried with its certificates.
Future<bool> openGatewayForm(
  BuildContext context, {
  required Uri server,
  required String area,
  bool cloudflare = false,
  TlsSlot? slot,
  AddressDraft? draft,
}) {
  final container = ProviderScope.containerOf(context, listen: false);
  final saved = draft == null
      ? container.read(_identityOf(slot)).edge
      : draft.value.edge;
  final profile = container.read(serverProfileProvider);
  return showGatewayFormSheet(
    context,
    host: server.host,
    area: area,
    current: saved != null && saved.appliesTo(server) ? saved : null,
    detected: cloudflare ? GatewayPreset.cloudflare : null,
    // A password sign-in sends its token in the header Basic would take.
    passwordSignIn:
        area != 'setup' &&
        (draft != null
            ? draft.authMode == AuthMode.jwt
            : profile?.authMode == AuthMode.jwt &&
                  _addressOn(profile, server.host) != null),
    check: (credential) async => draft == null
        ? switch (await container.read(gatewayIdentifyProvider)(
            server,
            credential,
          )) {
            GatewayVerdict.server => null,
            GatewayVerdict.someoneElse => GatewayFormProblem.refused,
            GatewayVerdict.noAnswer => GatewayFormProblem.noAnswer,
          }
        : switch ((await container.read(addressProbeProvider)('$server', (
            ca: draft.value.ca,
            cert: draft.value.cert,
            edge: credential,
          ))).answer) {
            AddressAnswer.server => null,
            AddressAnswer.gateway ||
            AddressAnswer.somethingElse => GatewayFormProblem.refused,
            AddressAnswer.certificate ||
            AddressAnswer.none => GatewayFormProblem.noAnswer,
          },
    save: (credential) async => draft == null
        ? await replaceGatewayCredential(container, credential, slot)
        : draft.setEdge(credential),
  );
}

/// Opens [window] over cookies of its own server only: those of another one are
/// cleared first. Null when the person backed out of it, or left meanwhile.
Future<SignInOutcome?> openSignInWindow(
  BuildContext context,
  GatewaySignInScreen window,
) async {
  final container = ProviderScope.containerOf(context, listen: false);
  final settings = container.read(settingsRepositoryProvider);
  final host = window.server.host;
  final held =
      settings.loadSignInCookieHost() ??
      Uri.tryParse(container.read(serverProfileProvider)?.baseUrl ?? '')?.host;
  if (held != host) await container.read(edgeCookieJarProvider).clear();
  await settings.saveSignInCookieHost(host);
  if (!context.mounted) return null;
  return Navigator.of(
    context,
  ).push<SignInOutcome>(MaterialPageRoute(builder: (_) => window));
}

/// Signs in once more at the gateway in front of [server]. The saved credential
/// stays in force until there is a new session. True when there is.
Future<bool> signInAgain(
  BuildContext context, {
  required Uri server,
  TlsSlot? slot,
}) async {
  final container = ProviderScope.containerOf(context, listen: false);
  final outcome = await openSignInWindow(
    context,
    GatewaySignInScreen.gateway(server: server),
  );
  final session = outcome?.session;
  if (session == null) return false;
  await container.read(_identityOf(slot).notifier).setEdge(session);
  return true;
}

/// Saves [access], null to remove. A session that is replaced takes its cookie
/// with it, after the write: when that failed, the session is still in force.
Future<void> replaceGatewayCredential(
  ProviderContainer container,
  GatewayCredential? access, [
  TlsSlot? slot,
]) async {
  final identity = _identityOf(slot);
  final replaced = container.read(identity).edge;
  await container.read(identity.notifier).setEdge(access);
  // As it is now, not as it was asked for: a session saved meanwhile keeps its own.
  if (replaced is BrowserSession &&
      container.read(identity).edge is! BrowserSession) {
    // Waited for, or a new sign-in right after would lose its own cookies.
    await container.read(edgeCookieJarProvider).clear();
  }
}

/// [edge] when it is for [host]: an address that moves to another one does not
/// take it along.
GatewayCredential? credentialFor(GatewayCredential? edge, String? host) =>
    edge?.host == host?.toLowerCase() ? edge : null;

/// How the gateway in front of [server] is passed: signing in, fixed credentials,
/// or neither any more. All of it goes to [draft].
Future<void> showGatewaySheet(
  BuildContext context, {
  required String area,
  required Uri server,
  required AddressDraft draft,
}) async {
  final container = ProviderScope.containerOf(context, listen: false);
  if (_sheetOpen[container] ?? false) return;
  _sheetOpen[container] = true;
  try {
    await dashSheet<void>(
      context,
      builder: (_) => _GatewaySheet(area: area, server: server, draft: draft),
    );
  } finally {
    _sheetOpen[container] = false;
  }
}

class _GatewaySheet extends StatefulWidget {
  const _GatewaySheet({
    required this.area,
    required this.server,
    required this.draft,
  });

  /// The screen it was opened from, for the log ids.
  final String area;
  final Uri server;
  final AddressDraft draft;

  @override
  State<_GatewaySheet> createState() => _GatewaySheetState();
}

class _GatewaySheetState extends State<_GatewaySheet> {
  /// Held from the first tap: a second one in the same frame reaches its
  /// handler before the buttons are rebuilt disabled.
  bool _busy = false;

  /// Kept from opening: a removal must not change the sheet on its way out.
  late final GatewayCredential? _saved = credentialFor(
    widget.draft.value.edge,
    widget.server.host,
  );

  /// Closes the sheet when [action] changed the credential.
  Future<void> _run(Future<bool> Function() action) async {
    if (_busy) return;
    setState(() => _busy = true);
    final route = ModalRoute.of(context);
    final bool changed;
    try {
      changed = await action();
    } catch (_) {
      // The app's bug: released, and rethrown into the report.
      if (mounted) setState(() => _busy = false);
      rethrow;
    }
    if (!mounted) return;
    // Not the top route once it was dragged away: popping then would take the
    // screen behind it.
    if (changed && route?.isCurrent == true) {
      Navigator.of(context).pop();
    } else {
      setState(() => _busy = false);
    }
  }

  Future<bool> _signIn() async {
    final probe = ProviderScope.containerOf(
      context,
      listen: false,
    ).read(addressProbeProvider);
    final outcome = await openSignInWindow(
      context,
      GatewaySignInScreen.gateway(
        server: widget.server,
        ownCertificates:
            widget.draft.value.ca != null || widget.draft.value.cert != null,
        identify: (server, credential) async =>
            switch ((await probe('$server', (
              ca: widget.draft.value.ca,
              cert: widget.draft.value.cert,
              edge: credential,
            ))).answer) {
              AddressAnswer.server => GatewayVerdict.server,
              AddressAnswer.gateway ||
              AddressAnswer.somethingElse => GatewayVerdict.someoneElse,
              AddressAnswer.certificate ||
              AddressAnswer.none => GatewayVerdict.noAnswer,
            },
      ),
    );
    final session = outcome?.session;
    if (session == null || !mounted) return false;
    widget.draft.setEdge(session);
    return true;
  }

  Future<bool> _remove() async {
    final l10n = AppLocalizations.of(context);
    final yes = await confirmDialog(
      context,
      id: '${widget.area}.gateway_remove_confirm',
      title: l10n.gatewayRemoveTitle,
      message: l10n.edgeAccessRemoveMessage,
      confirmLabel: l10n.certificateRemoveConfirm,
      destructive: true,
    );
    if (!yes || !mounted) return false;
    widget.draft.setEdge(null);
    return true;
  }

  @override
  Widget build(BuildContext context) {
    final saved = _saved;
    final l10n = AppLocalizations.of(context);
    final t = DashTokens.of(context);
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(
        DashSpace.gutter,
        0,
        DashSpace.gutter,
        DashSpace.lg,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(l10n.gatewayTitle, style: t.titleMd),
          const SizedBox(height: DashSpace.xs),
          Text(widget.server.host, style: t.monoMicro),
          const SizedBox(height: DashSpace.lg),
          FilledButton(
            style: dashPrimaryButtonStyle(t),
            onPressed: _busy ? null : () => _run(_signIn),
            child: Text(
              saved == null || saved.isFixed
                  ? l10n.gatewaySignIn
                  : l10n.gatewaySignInAgain,
              textAlign: TextAlign.center,
            ),
          ).tagged('${widget.area}.gateway_sign_in'),
          const SizedBox(height: DashSpace.sm),
          FilledButton(
            style: dashNeutralButtonStyle(t),
            onPressed: _busy
                ? null
                : () => _run(
                    () => openGatewayForm(
                      context,
                      server: widget.server,
                      area: widget.area,
                      cloudflare:
                          saved is BrowserSession && saved.cookie != null,
                      draft: widget.draft,
                    ),
                  ),
            child: Text(l10n.gatewayUseFixed, textAlign: TextAlign.center),
          ).tagged('${widget.area}.gateway_fixed'),
          if (saved != null) ...[
            const SizedBox(height: DashSpace.xs),
            TextButton(
              onPressed: _busy ? null : () => _run(_remove),
              style: TextButton.styleFrom(foregroundColor: t.dangerInk),
              child: Text(l10n.gatewayRemove, textAlign: TextAlign.center),
            ).tagged('${widget.area}.gateway_remove'),
          ],
        ],
      ),
    );
  }
}
