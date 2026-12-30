import 'package:app_diagnostics/app_diagnostics.dart';
import 'package:app_gateway/app_gateway.dart';
import 'package:app_gateway_ui/app_gateway_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/settings/server_profile.dart';
import '../../core/theme/dash_theme.dart';
import '../../l10n/app_localizations.dart';
import '../../providers.dart';
import 'gateway_sign_in_screen.dart';

// Per container, not global: a sheet torn down with its app never completes,
// and would block the next one for good.
final _sheetOpen = Expando<bool>('gatewaySheetOpen');

/// Where a credential for [host] is tried: the saved server when it is on that
/// host, so its port and path prefix are kept, else the host's root.
Uri gatewayServerFor(ServerProfile? profile, String host) {
  final url = Uri.tryParse(profile?.baseUrl ?? '');
  if (url == null || url.host != host) return Uri(scheme: 'https', host: host);
  return url.replace(
    scheme: 'https',
    port: url.isScheme('https') ? url.port : 443,
  );
}

/// Opens the form for fixed gateway credentials of [server]'s host. True when
/// one was saved, also when it changed nothing: the same one typed again is
/// what a person does once the gateway was fixed, and the server has to be
/// asked again.
Future<bool> openGatewayForm(
  BuildContext context, {
  required Uri server,
  required String area,
  bool cloudflare = false,
}) {
  final container = ProviderScope.containerOf(context, listen: false);
  final saved = container.read(edgeAccessProvider);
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
        profile?.authMode == AuthMode.jwt &&
        Uri.tryParse(profile!.baseUrl)?.host == server.host,
    check: (credential) async => switch (await container.read(
      gatewayIdentifyProvider,
    )(server, credential)) {
      GatewayVerdict.server => null,
      GatewayVerdict.someoneElse => GatewayFormProblem.refused,
      GatewayVerdict.noAnswer => GatewayFormProblem.noAnswer,
    },
    save: (credential) => _replace(container, credential),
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
Future<bool> signInAgain(BuildContext context, {required Uri server}) async {
  final container = ProviderScope.containerOf(context, listen: false);
  final outcome = await openSignInWindow(
    context,
    GatewaySignInScreen.gateway(server: server),
  );
  final session = outcome?.session;
  if (session == null) return false;
  await container.read(tlsIdentityProvider.notifier).setEdge(session);
  return true;
}

/// Saves [access], null to remove. A session that is replaced takes its cookie
/// with it, after the write: when that failed, the session is still in force.
Future<void> _replace(
  ProviderContainer container,
  GatewayCredential? access,
) async {
  final replaced = container.read(edgeAccessProvider);
  await container.read(tlsIdentityProvider.notifier).setEdge(access);
  // As it is now, not as it was asked for: a session saved meanwhile keeps its own.
  if (replaced is BrowserSession &&
      container.read(edgeAccessProvider) is! BrowserSession) {
    // Waited for, or a new sign-in right after would lose its own cookies.
    await container.read(edgeCookieJarProvider).clear();
  }
}

/// What can be done with the saved credential, from its row in settings.
Future<void> showGatewaySheet(
  BuildContext context, {
  required String area,
}) async {
  final container = ProviderScope.containerOf(context, listen: false);
  if (_sheetOpen[container] ?? false) return;
  _sheetOpen[container] = true;
  try {
    await dashSheet<void>(context, builder: (_) => _GatewaySheet(area: area));
  } finally {
    _sheetOpen[container] = false;
  }
}

class _GatewaySheet extends ConsumerStatefulWidget {
  const _GatewaySheet({required this.area});

  /// The screen it was opened from, for the log ids.
  final String area;

  @override
  ConsumerState<_GatewaySheet> createState() => _GatewaySheetState();
}

class _GatewaySheetState extends ConsumerState<_GatewaySheet> {
  /// Held from the first tap: a second one in the same frame reaches its
  /// handler before the buttons are rebuilt disabled.
  bool _busy = false;

  /// Kept from opening: a removal must not empty the sheet on its way out.
  late final GatewayCredential? _saved = ref.read(edgeAccessProvider);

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
    // Not the top route once it was dragged away mid-write: popping then would
    // take the screen behind it.
    if (changed && route?.isCurrent == true) {
      Navigator.of(context).pop();
    } else {
      setState(() => _busy = false);
    }
  }

  Future<bool> _remove() async {
    final l10n = AppLocalizations.of(context);
    final container = ProviderScope.containerOf(context, listen: false);
    final yes = await confirmDialog(
      context,
      id: '${widget.area}.gateway_remove_confirm',
      title: l10n.gatewayRemoveTitle,
      message: l10n.edgeAccessRemoveMessage,
      confirmLabel: l10n.certificateRemoveConfirm,
      destructive: true,
    );
    if (!yes || !mounted) return false;
    await _replace(container, null);
    return true;
  }

  @override
  Widget build(BuildContext context) {
    final saved = _saved;
    if (saved == null) return const SizedBox.shrink();
    final l10n = AppLocalizations.of(context);
    final t = DashTokens.of(context);
    final server = gatewayServerFor(
      ref.read(serverProfileProvider),
      saved.host,
    );
    // Held open while it works: the sheet closes itself when that is done.
    return PopScope(
      canPop: !_busy,
      child: SingleChildScrollView(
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
            Text(saved.host, style: t.monoMicro),
            const SizedBox(height: DashSpace.lg),
            FilledButton(
              style: dashPrimaryButtonStyle(t),
              onPressed: _busy
                  ? null
                  : () => _run(() => signInAgain(context, server: server)),
              child: Text(
                saved.isFixed ? l10n.gatewaySignIn : l10n.gatewaySignInAgain,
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
                        server: server,
                        area: widget.area,
                        cloudflare:
                            saved is BrowserSession && saved.cookie != null,
                      ),
                    ),
              child: Text(l10n.gatewayUseFixed, textAlign: TextAlign.center),
            ).tagged('${widget.area}.gateway_fixed'),
            const SizedBox(height: DashSpace.xs),
            TextButton(
              onPressed: _busy ? null : () => _run(_remove),
              style: TextButton.styleFrom(foregroundColor: t.dangerInk),
              child: Text(l10n.gatewayRemove, textAlign: TextAlign.center),
            ).tagged('${widget.area}.gateway_remove'),
          ],
        ),
      ),
    );
  }
}
