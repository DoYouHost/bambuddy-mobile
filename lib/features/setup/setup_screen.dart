import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/api/api_exceptions.dart';
import '../../core/api/tls_failure.dart';
import '../../core/settings/server_profile.dart';
import '../../core/auth/oidc.dart';
import '../../core/auth/two_factor.dart';
import 'package:app_diagnostics/app_diagnostics.dart';
import 'package:app_gateway/app_gateway.dart' show GatewayCredential;
import 'package:app_server_ui/app_server_ui.dart'
    show ServerLocalizations, ServerRow;
import 'package:app_report_ui/app_report_ui.dart' show bugReportRoute;
import '../../core/app_context.dart';
import '../../providers.dart';
import '../../core/theme/dash_theme.dart';
import '../../l10n/app_localizations.dart';
import '../common/qr_scanner_screen.dart';
import '../common/choice_dialog.dart';
import '../servers/server_items.dart';
import 'api_key_qr.dart';
import 'certificate_problem.dart';
import 'certificate_rows.dart';
import 'gateway_access.dart';
import 'gateway_sign_in_screen.dart';
import 'local_address_screen.dart';
import 'providers.dart';
import 'setup_error_text.dart';

/// Connection setup: URL → auth mode probe → (optional) API key or login+password.
/// API keys recommended: no expiry and scopes, unlike 24-hour JWT.
class SetupScreen extends ConsumerStatefulWidget {
  const SetupScreen({super.key, this.adding = false});

  /// A further server, next to the selected one: opened by `openAddServer`.
  final bool adding;

  @override
  ConsumerState<SetupScreen> createState() => _SetupScreenState();
}

class _SetupScreenState extends ConsumerState<SetupScreen> {
  final _url = TextEditingController();
  final _apiKey = TextEditingController();
  final _username = TextEditingController();
  final _password = TextEditingController();
  final _code = TextEditingController();
  bool _remember = false;
  bool _useLogin = false;

  /// Which second factor the user picked. Null until the challenge arrives —
  /// then it defaults to the server's first offered method.
  TwoFactorMethod? _method;

  @override
  void initState() {
    super.initState();
    // Someone sent back here to sign in again still has their server saved, and
    // the address is the one thing they cannot guess at — it is an IP and a
    // port on their own LAN. Typing it from memory is not part of signing in.
    final saved = widget.adding
        ? null
        : ref.read(serverProfileProvider)?.baseUrl;
    if (saved != null) _url.text = saved;
  }

  @override
  void dispose() {
    _url.dispose();
    _apiKey.dispose();
    _username.dispose();
    _password.dispose();
    _code.dispose();
    super.dispose();
  }

  /// Ask which server the demo should play, then fill the fields with the demo
  /// credentials (store-review mode) and probe right away — the user only has to
  /// tap "Sign in and connect" afterwards. A reviewer who types `demo` into the
  /// address never meets the question: that address is the Bambuddy.
  Future<void> _fillDemo() async {
    final l10n = AppLocalizations.of(context);
    final address = await choiceDialog<String>(
      context,
      title: l10n.tryDemo,
      message: l10n.demoServerBody,
      cancelId: 'setup.demo_cancel',
      choices: [
        for (final choice in DemoConfig.choices)
          (
            id: 'setup.demo_${choice.name.toLowerCase()}',
            value: choice.address,
            title: choice.name,
            description: choice.address == DemoConfig.choices.first.address
                ? l10n.demoBambuddyDesc
                : l10n.demoPrintbuddyDesc,
          ),
      ],
    );
    if (address == null || !mounted) return;
    setState(() {
      _url.text = address;
      _username.text = DemoConfig.username;
      _password.text = DemoConfig.password;
      _useLogin = true;
    });
    _probe(_url.text);
  }

  /// Open the QR scanner and apply a scanned bambuddy config code. The code
  /// carries the server URL + API key together, so we fill both and re-probe;
  /// the user just reviews and taps "Save and connect".
  Future<void> _scanApiKey() async {
    final l10n = AppLocalizations.of(context);
    final cfg = await Navigator.of(context).push<ScannedApiKeyConfig>(
      MaterialPageRoute(
        builder: (_) => QrScannerScreen<ScannedApiKeyConfig>(
          title: l10n.scanApiKeyTitle,
          hint: l10n.scanApiKeyHint,
          extract: parseScannedApiKey,
        ),
      ),
    );
    if (cfg == null || !mounted) return;
    setState(() {
      _apiKey.text = cfg.apiKey;
      _useLogin = false; // a scanned config is always an API key
      if (cfg.baseUrl != null) _url.text = cfg.baseUrl!;
    });
    // A combined code carries the URL: probe it so the auth section appears with
    // the key already filled. A key-only code leaves the current URL untouched.
    if (cfg.baseUrl != null) {
      await _probe(cfg.baseUrl!);
    }
  }

  /// The address the last probe asked about. Kept apart from the field, which
  /// the user may have edited since: what is offered for a gateway is about the
  /// address that was probed.
  String? _probed;

  Future<void> _probe(String raw) {
    _probed = raw;
    return ref.read(setupControllerProvider.notifier).probe(raw);
  }

  Widget _errorView(AppLocalizations l10n, DashTokens t, Object error) {
    if (error is EdgeAccessException) return _gatewaySection(l10n, t, error);
    if (_refusedCertificate(error) case final refused?) {
      return _certificateBanner(l10n, error, refused);
    }
    final provider = ref.read(setupControllerProvider).usedProvider;
    if (error == SetupErrorCode.oidcNoAccount && provider != null) {
      return DashBanner(
        id: 'setup.oidc_no_account',
        title: l10n.oidcNoAccountTitle,
        subtitle: l10n.oidcNoAccountBody(provider.name),
        icon: Icons.person_off_outlined,
        announce: true,
      );
    }
    return Text(
      setupErrorText(l10n, error),
      style: t.body.copyWith(color: t.dangerInk),
    );
  }

  /// The refusal behind [error], when the server's certificate was refused.
  static NetworkException? _refusedCertificate(Object error) =>
      error is NetworkException && error.code == AppErrorCode.badCertificate
      ? error
      : null;

  /// The host and port to read the refused certificate from. Once a probe has
  /// reached the server that is the address it reached (after its redirects);
  /// before, the one typed. Only an https hop can refuse a certificate: an
  /// address typed as http reached it by a redirect whose port Dio does not
  /// report, and the port typed belongs to the http hop, so 443 is the better
  /// guess. (An alias that redirects before the probe succeeds is read at the
  /// typed host.)
  ({String host, int port})? get _probedTarget {
    final state = ref.read(setupControllerProvider);
    final raw = state.baseUrl ?? state.attempted ?? _probed;
    if (raw == null) return null;
    final uri = Uri.tryParse(ServerProfile.normalizeBaseUrl(raw));
    if (uri == null || uri.host.isEmpty) return null;
    return (
      host: uri.host,
      port: uri.isScheme('https') && uri.hasPort ? uri.port : 443,
    );
  }

  Widget _certificateBanner(
    AppLocalizations l10n,
    Object error,
    NetworkException refused,
  ) {
    final target = _probedTarget;
    return DashBanner(
      id: 'setup.certificate_problem',
      title: l10n.certProblemTitle,
      subtitle: setupErrorText(l10n, error),
      announce: true,
      onTap: target == null
          ? null
          : () => showCertificateProblemSheet(
              context,
              failure: refused.tlsFailure ?? TlsFailure.other,
              host: target.host,
              port: target.port,
              read: ref.read(serverCertificateReaderProvider),
            ),
    );
  }

  /// The server is behind a login gateway: the ways in, in place of a line of
  /// red text. The host shown is the one the gateway guards, which the probe
  /// found by following the address: not always the one typed.
  Widget _gatewaySection(
    AppLocalizations l10n,
    DashTokens t,
    EdgeAccessException refused,
  ) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Semantics(
        liveRegion: true,
        child: Text(
          refused.code == AppErrorCode.edgeAccessRejected
              ? l10n.gatewayRefusedTitle
              : l10n.gatewayBehindTitle,
          style: t.titleSm,
        ),
      ),
      const SizedBox(height: DashSpace.xs),
      Text(refused.host, style: t.monoMicro),
      const SizedBox(height: DashSpace.lg),
      FilledButton(
        style: dashPrimaryButtonStyle(t),
        onPressed: () => _signInToGateway(refused),
        child: Text(l10n.gatewaySignIn, textAlign: TextAlign.center),
      ).tagged('setup.gateway_sign_in'),
      const SizedBox(height: DashSpace.xs),
      Center(
        child: TextButton(
          onPressed: () => _useFixedCredentials(refused),
          style: _quietButtonStyle(t),
          child: Text(l10n.gatewayUseFixed, textAlign: TextAlign.center),
        ).tagged('setup.gateway_fixed'),
      ),
      InlineNote(l10n.gatewayExpiryNote, icon: Icons.info_outline),
    ],
  );

  GatewayCredential? get _gatewayCredential =>
      ref.read(addressTlsProvider(ref.read(setupTlsSlotProvider))).edge;

  /// A second tap in the frame of the first would push a second window, or the
  /// form over it. Held for the local address page too.
  bool _signingIn = false;

  bool get _occupied => _signingIn || ref.read(setupControllerProvider).busy;

  Future<void> _signInToGateway(EdgeAccessException refused) async {
    final probed = _probed;
    if (_occupied || probed == null) return;
    _signingIn = true;
    try {
      final controller = ref.read(setupControllerProvider.notifier);
      final server = _guarded(refused, probed);
      var passed = false;
      var closed = false;
      // Done once the session is written, or could not be.
      Completer<void>? keeping;
      final outcome = await openSignInWindow(
        context,
        GatewaySignInScreen.gateway(
          server: server,
          afterGateway: (session) async {
            final kept = keeping = Completer<void>();
            try {
              await controller.keepSession(session);
              passed = true;
            } finally {
              kept.complete();
            }
            return closed ? null : controller.passedGateway('$server');
          },
        ),
      );
      closed = true;
      await keeping?.future;
      if (!mounted) return;
      if (outcome?.session case final session?
          when session != _gatewayCredential) {
        await controller.keepSession(session);
        if (!mounted) return;
      }
      // Backing out of the second half leaves the first one done.
      if (outcome == null && !passed) return;
      await _probe(probed);
      if (!mounted) return;
      if (outcome?.oidc case final oidc?
          when ref.read(setupControllerProvider).needsAuth) {
        await controller.connectWithOidc(oidc);
      }
    } finally {
      _signingIn = false;
    }
  }

  Future<void> _signInWith(OidcProvider provider) async {
    final base = ref.read(setupControllerProvider).baseUrl;
    if (_occupied || base == null) return;
    _signingIn = true;
    try {
      final controller = ref.read(setupControllerProvider.notifier);
      final authorize = await controller.authorizeUrl(provider);
      if (authorize == null || !mounted) return;
      final outcome = await openSignInWindow(
        context,
        GatewaySignInScreen.provider(
          server: Uri.parse(base),
          authorize: authorize,
        ),
      );
      if (outcome?.oidc case final oidc? when mounted) {
        await controller.connectWithOidc(oidc);
      }
    } finally {
      _signingIn = false;
    }
  }

  /// The server behind the gateway: on the host the gateway guards, under the
  /// path that was typed.
  static Uri _guarded(EdgeAccessException refused, String probed) => Uri(
    scheme: 'https',
    host: refused.host,
    port: refused.httpsPort,
    path: Uri.parse(ServerProfile.normalizeBaseUrl(probed)).path,
  );

  Future<void> _useFixedCredentials(EdgeAccessException refused) async {
    final probed = _probed;
    if (_occupied || probed == null) return;
    _signingIn = true;
    try {
      final saved = await openGatewayForm(
        context,
        server: _guarded(refused, probed),
        area: 'setup',
        cloudflare: refused.cloudflare,
        slot: ref.read(setupTlsSlotProvider),
      );
      if (saved && mounted) await _probe(probed);
    } finally {
      _signingIn = false;
    }
  }

  static ButtonStyle _quietButtonStyle(DashTokens t) => TextButton.styleFrom(
    foregroundColor: t.textSecondary,
    textStyle: const TextStyle(
      fontFamily: DashTokens.fontUi,
      fontSize: DashFontSize.body,
      fontWeight: DashWeight.semibold,
    ),
  );

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final t = DashTokens.of(context);
    final state = ref.watch(setupControllerProvider);
    final controller = ref.read(setupControllerProvider.notifier);

    return DashBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: dashAppBar(
          context,
          title: widget.adding
              ? ServerLocalizations.of(context).serverAddServer
              : l10n.connectToServer,
          // Reachable before there is a server at all — a setup that will not
          // connect is one of the reports worth having.
          actions: [
            logTag(
              'setup.bug_report',
              IconButton(
                onPressed: () => context.push(bugReportRoute),
                tooltip: l10n.bugReportTitle,
                icon: Icon(Icons.bug_report_outlined, color: t.textSecondary),
              ),
            ),
          ],
        ),
        body: SingleChildScrollView(
          padding: screenListPadding(context),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                padding: const EdgeInsets.all(DashSpace.lg),
                decoration: t.cardBox,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    logTag(
                      'setup.server_url',
                      TextField(
                        controller: _url,
                        enabled: !state.busy,
                        keyboardType: TextInputType.url,
                        autocorrect: false,
                        style: t.bodyStrong,
                        decoration: dashFieldDecoration(
                          t,
                          labelText: l10n.serverAddressLabel,
                          hintText: l10n.serverAddressHint,
                          helperText: l10n.serverAddressHelper,
                          suffixIcon: IconButton(
                            onPressed: state.busy ? null : _scanApiKey,
                            tooltip: l10n.scanApiKeyTitle,
                            icon: Icon(
                              Icons.qr_code_scanner,
                              color: t.textSecondary,
                            ),
                          ).tagged('setup.scan_api_key'),
                        ),
                        onSubmitted: _probe,
                      ),
                    ),
                    const SizedBox(height: DashSpace.md),
                    FilledButton(
                      // Once the server or its gateway has answered, the next step
                      // is below.
                      style:
                          state.baseUrl != null ||
                              state.error is EdgeAccessException
                          ? dashNeutralButtonStyle(t)
                          : dashPrimaryButtonStyle(t),
                      onPressed: state.busy ? null : () => _probe(_url.text),
                      child: Text(l10n.testConnection),
                    ).tagged('setup.test_connection'),
                    const SizedBox(height: DashSpace.xs),
                    Center(
                      child: logTag(
                        'setup.demo',
                        TextButton.icon(
                          onPressed: state.busy ? null : _fillDemo,
                          icon: Icon(
                            Icons.play_circle_outline,
                            size: DashIcon.md,
                            color: t.textSecondary,
                          ),
                          label: Text(l10n.tryDemo),
                          style: _quietButtonStyle(t),
                        ),
                      ),
                    ),
                    CertificateRows(enabled: !state.busy),
                    ?_localAddressRow(t, controller, state),
                    if (state.busy)
                      const Padding(
                        padding: EdgeInsets.all(DashSpace.lg),
                        child: DashLoading(),
                      ),
                    if (state.error case final error?)
                      Padding(
                        padding: const EdgeInsets.only(top: DashSpace.lg),
                        child: _errorView(l10n, t, error),
                      ),
                    if (state.savedServer case final saved?)
                      Padding(
                        padding: const EdgeInsets.only(top: DashSpace.lg),
                        child: DashBanner(
                          id: 'setup.already_added',
                          tone: DashBannerTone.info,
                          title: l10n.serverAlreadyAdded,
                          icon: Icons.dns_outlined,
                          announce: true,
                          actionLabel: l10n.serverOpenSaved,
                          onTap: () => _openSaved(saved),
                        ),
                      ),
                    if (state.twoFactor case final challenge?)
                      ..._twoFactorSection(
                        t,
                        l10n,
                        controller,
                        challenge,
                        state,
                      )
                    else if (state.needsAuth && !state.busy)
                      ..._authSection(t, l10n, controller),
                  ],
                ),
              ),
              if (!widget.adding) ..._otherServers(t, busy: state.busy),
            ],
          ),
        ),
      ),
    );
  }

  /// The way to the others while the selected server wants a sign-in: without it a
  /// session that ended would hold them all.
  List<Widget> _otherServers(DashTokens t, {required bool busy}) {
    final others = [
      for (final server in ref.watch(serverItemsProvider))
        if (!server.selected) server,
    ];
    if (others.isEmpty) return const [];
    return [
      const SizedBox(height: DashSpace.xl),
      SettingsSectionHeader(ServerLocalizations.of(context).serverServers),
      SettingsCard(
        rows: [
          for (final server in others)
            ServerRow(
              id: 'setup.server_select',
              title: server.name,
              value: server.host,
              icon: Icons.dns_outlined,
              onTap: busy ? null : () => _openSaved(server.id),
            ),
        ],
      ),
    ];
  }

  Future<void> _openSaved(String id) async {
    if (_occupied) return;
    _signingIn = true;
    try {
      final container = ProviderScope.containerOf(context, listen: false);
      final stays = container.read(serverProfileProvider)?.id == id;
      await container.read(addingServerProvider.notifier).cancel();
      await container.read(serverProfileProvider.notifier).select(id);
      // Another server opens its own dashboard (`routerProvider`).
      if (stays && mounted) {
        Navigator.of(context).popUntil((route) => route.isFirst);
      }
    } finally {
      _signingIn = false;
    }
  }

  /// The optional step, offered and never forced: it asks for location, and
  /// Google Play wants a feature that does to be seen where a server is added.
  Widget? _localAddressRow(
    DashTokens t,
    SetupController controller,
    SetupState state,
  ) {
    final server = ServerLocalizations.of(context);
    if (DemoConfig.isDemoUrl(state.baseUrl ?? '') ||
        !widget.adding && ref.watch(serverProfileProvider)?.localUrl != null) {
      return null;
    }
    final local = controller.localAddress;
    if (local == null) {
      return ServerRow(
        id: 'setup.local_address',
        title: server.serverAddLocal,
        value: server.serverAddLocalNote,
        icon: Icons.add_rounded,
        ink: t.accentInk,
        onTap: state.busy ? null : () => _addLocalAddress(controller),
      );
    }
    return Padding(
      padding: const EdgeInsets.only(left: DashSpace.md),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(server.serverLocalTitle, style: t.titleSm),
                Text(local.url, style: t.labelSoft),
              ],
            ),
          ),
          IconButton(
            onPressed: state.busy
                ? null
                : () => setState(() => controller.localAddress = null),
            tooltip: server.serverRemoveLocal,
            color: t.textSecondary,
            icon: const Icon(Icons.close),
          ).tagged('setup.local_address_remove'),
        ],
      ),
    );
  }

  Future<void> _addLocalAddress(SetupController controller) async {
    if (_occupied) return;
    _signingIn = true;
    try {
      final local = await Navigator.of(context).push<LocalAddress>(
        MaterialPageRoute(builder: (_) => const LocalAddressScreen()),
      );
      if (local != null && mounted) {
        setState(() => controller.localAddress = local);
      }
    } finally {
      _signingIn = false;
    }
  }

  /// Step two of a login the server answered with `requires_2fa`.
  ///
  /// Replaces the login form rather than appearing under it: the password is
  /// already accepted at this point, and leaving its fields on screen invites
  /// re-submitting them, which mints a second challenge and voids this one.
  List<Widget> _twoFactorSection(
    DashTokens t,
    AppLocalizations l10n,
    SetupController controller,
    TwoFactorChallenge challenge,
    SetupState state,
  ) {
    final method = _method ?? challenge.methods.first;
    return [
      const SizedBox(height: DashSpace.xl),
      Text(l10n.twoFactorTitle, style: t.titleSm),
      const SizedBox(height: DashSpace.sm),
      if (challenge.methods.length > 1) ...[
        SegmentedButton<TwoFactorMethod>(
          showSelectedIcon: false,
          segments: [
            for (final m in challenge.methods)
              ButtonSegment(value: m, label: Text(_methodLabel(l10n, m))),
          ],
          selected: {method},
          // Clearing the field on a switch: a 6-digit TOTP left in place while
          // the user moves to backup codes would be submitted as an 8-character
          // one and burn an attempt against the 5-per-15-minutes limit.
          onSelectionChanged: (s) => setState(() {
            _method = s.first;
            _code.clear();
          }),
        ).tagged('setup.two_factor_method'),
        const SizedBox(height: DashSpace.md),
      ],
      Text(
        _methodExplain(l10n, method, sent: state.emailCodeSent),
        style: t.bodySoft,
      ),
      const SizedBox(height: DashSpace.md),
      logTag(
        'setup.two_factor_code',
        TextField(
          controller: _code,
          enabled: !state.busy,
          autofocus: true,
          autocorrect: false,
          enableSuggestions: false,
          maxLength: method.codeLength,
          keyboardType: method.isNumericCode
              ? TextInputType.number
              : TextInputType.visiblePassword,
          textCapitalization: TextCapitalization.characters,
          inputFormatters: [
            if (method.isNumericCode)
              FilteringTextInputFormatter.digitsOnly
            else
              FilteringTextInputFormatter.allow(RegExp('[A-Za-z0-9]')),
          ],
          style: t.monoHeadline.copyWith(letterSpacing: DashTracking.wide),
          decoration: dashFieldDecoration(
            t,
            labelText: l10n.twoFactorCodeLabel,
          ),
          onSubmitted: (v) =>
              controller.verifyTwoFactor(method: method, code: v),
        ),
      ),
      if (method == TwoFactorMethod.email)
        logTag(
          'setup.two_factor_send_email',
          TextButton.icon(
            onPressed: state.busy ? null : controller.sendTwoFactorEmailCode,
            icon: Icon(
              Icons.mail_outline,
              size: DashIcon.md,
              color: t.textSecondary,
            ),
            label: Text(
              state.emailCodeSent
                  ? l10n.twoFactorResendEmail
                  : l10n.twoFactorSendEmail,
            ),
            style: _quietButtonStyle(t),
          ),
        ),
      const SizedBox(height: DashSpace.xs),
      FilledButton(
        style: dashPrimaryButtonStyle(t),
        onPressed: state.busy
            ? null
            : () =>
                  controller.verifyTwoFactor(method: method, code: _code.text),
        child: Text(l10n.twoFactorVerify),
      ).tagged('setup.two_factor_verify'),
      const SizedBox(height: DashSpace.xs),
      Center(
        child: logTag(
          'setup.two_factor_cancel',
          TextButton(
            onPressed: state.busy
                ? null
                : () {
                    _code.clear();
                    setState(() => _method = null);
                    controller.cancelTwoFactor();
                  },
            style: _quietButtonStyle(t),
            child: Text(l10n.twoFactorBack),
          ),
        ),
      ),
      const SizedBox(height: DashSpace.xs),
      Text(l10n.twoFactorSessionNote, style: t.label),
    ];
  }

  String _methodLabel(AppLocalizations l10n, TwoFactorMethod method) =>
      switch (method) {
        TwoFactorMethod.totp => l10n.twoFactorMethodTotp,
        TwoFactorMethod.email => l10n.twoFactorMethodEmail,
        TwoFactorMethod.backup => l10n.twoFactorMethodBackup,
      };

  String _methodExplain(
    AppLocalizations l10n,
    TwoFactorMethod method, {
    required bool sent,
  }) => switch (method) {
    TwoFactorMethod.totp => l10n.twoFactorExplainTotp,
    TwoFactorMethod.email =>
      sent ? l10n.twoFactorExplainEmailSent : l10n.twoFactorExplainEmail,
    TwoFactorMethod.backup => l10n.twoFactorExplainBackup,
  };

  List<Widget> _authSection(
    DashTokens t,
    AppLocalizations l10n,
    SetupController controller,
  ) {
    final saved = ref
        .watch(addressTlsProvider(ref.watch(setupTlsSlotProvider)))
        .edge;
    final url = Uri.tryParse(ref.read(setupControllerProvider).baseUrl ?? '');
    // A gateway that takes the Authorization header leaves no room for a
    // sign-in token: the API key is the only way in.
    if (saved != null &&
        url != null &&
        saved.appliesTo(url) &&
        saved.takesAuthorization) {
      return [
        const SizedBox(height: DashSpace.xl),
        Text(l10n.gatewayKeyTitle, style: t.titleSm),
        const SizedBox(height: DashSpace.sm),
        Text(l10n.gatewayKeyExplain(l10n.apiKeyExplain), style: t.bodySoft),
        const SizedBox(height: DashSpace.md),
        ..._apiKeyFields(t, l10n, controller, dashPrimaryButtonStyle(t)),
      ];
    }
    final providers = ref.read(setupControllerProvider).oidcProviders;
    // One main way in per screen: the provider's button, when there is one.
    final connectStyle = providers.isEmpty
        ? dashPrimaryButtonStyle(t)
        : dashNeutralButtonStyle(t);
    return [
      const SizedBox(height: DashSpace.xl),
      Text(l10n.serverRequiresAuth, style: t.titleSm),
      if (providers.isEmpty)
        const SizedBox(height: DashSpace.sm)
      else ...[
        for (final provider in providers) ...[
          const SizedBox(height: DashSpace.md),
          _providerButton(l10n, t, provider),
        ],
        _OrLine(l10n.setupOr),
      ],
      SegmentedButton<bool>(
        showSelectedIcon: false,
        segments: [
          ButtonSegment(value: false, label: Text(l10n.apiKeyLabel)),
          ButtonSegment(value: true, label: Text(l10n.passwordLabel)),
        ],
        selected: {_useLogin},
        onSelectionChanged: (s) => setState(() => _useLogin = s.first),
      ).tagged('setup.auth_mode'),
      const SizedBox(height: DashSpace.lg),
      if (!_useLogin) ...[
        Text(l10n.apiKeyExplain, style: t.bodySoft),
        const SizedBox(height: DashSpace.md),
        ..._apiKeyFields(t, l10n, controller, connectStyle),
      ] else ...[
        Text(l10n.loginExplain, style: t.bodySoft),
        const SizedBox(height: DashSpace.md),
        logTag(
          'setup.username',
          TextField(
            controller: _username,
            autocorrect: false,
            style: t.bodyStrong,
            decoration: dashFieldDecoration(t, labelText: l10n.usernameLabel),
          ),
        ),
        const SizedBox(height: DashSpace.md),
        logTag(
          'setup.password',
          TextField(
            controller: _password,
            obscureText: true,
            style: t.bodyStrong,
            decoration: dashFieldDecoration(t, labelText: l10n.passwordLabel),
          ),
        ),
        CheckboxListTile(
          value: _remember,
          onChanged: (v) => setState(() => _remember = v ?? false),
          title: Text(l10n.rememberMe, style: t.bodyStrong),
          subtitle: Text(
            l10n.rememberMeSubtitle,
            style: t.labelSoft.copyWith(color: t.textSecondary),
          ),
          activeColor: t.accentGreen,
          checkColor: t.onAccent,
          controlAffinity: ListTileControlAffinity.leading,
          contentPadding: EdgeInsets.zero,
        ).tagged('setup.remember_me'),
        FilledButton(
          style: connectStyle,
          onPressed: () => controller.connectWithLogin(
            username: _username.text.trim(),
            password: _password.text,
            remember: _remember,
          ),
          child: Text(l10n.signInAndConnect),
        ).tagged('setup.connect_login'),
      ],
    ];
  }

  Widget _providerButton(
    AppLocalizations l10n,
    DashTokens t,
    OidcProvider provider,
  ) => FilledButton(
    style: dashPrimaryButtonStyle(t),
    onPressed: () => _signInWith(provider),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Icon(Icons.login, size: DashIcon.md),
        const SizedBox(width: DashSpace.sm),
        // The name is the administrator's, of any length.
        Flexible(
          child: Text(
            l10n.oidcSignIn(provider.name),
            textAlign: TextAlign.center,
          ),
        ),
      ],
    ),
  ).tagged('setup.oidc_sign_in');

  List<Widget> _apiKeyFields(
    DashTokens t,
    AppLocalizations l10n,
    SetupController controller,
    ButtonStyle connectStyle,
  ) => [
    logTag(
      'setup.api_key',
      TextField(
        controller: _apiKey,
        autocorrect: false,
        style: t.monoValue,
        decoration: dashFieldDecoration(
          t,
          labelText: l10n.apiKeyLabel,
          hintText: 'bb_…',
          suffixIcon: IconButton(
            onPressed: _scanApiKey,
            tooltip: l10n.scanApiKeyTitle,
            icon: Icon(Icons.qr_code_scanner, color: t.textSecondary),
          ).tagged('setup.scan_api_key'),
        ),
      ),
    ),
    const SizedBox(height: DashSpace.md),
    FilledButton(
      style: connectStyle,
      onPressed: () => controller.connectWithApiKey(_apiKey.text),
      child: Text(l10n.saveAndConnect),
    ).tagged('setup.connect_api_key'),
  ];
}

class _OrLine extends StatelessWidget {
  const _OrLine(this.label);

  final String label;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: DashSpace.lg),
    child: Row(
      children: [
        const Expanded(child: Divider()),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: DashSpace.md),
          child: Text(label, style: DashTokens.of(context).bodySoft),
        ),
        const Expanded(child: Divider()),
      ],
    ),
  );
}
