import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/api/api_exceptions.dart';
import '../../core/api/tls_failure.dart';
import '../../core/settings/server_profile.dart';
import '../../core/auth/two_factor.dart';
import 'package:app_diagnostics/app_diagnostics.dart';
import 'package:app_report_ui/app_report_ui.dart' show bugReportRoute;
import '../../core/app_context.dart';
import '../../providers.dart';
import '../../core/theme/dash_theme.dart';
import '../../l10n/app_localizations.dart';
import '../common/qr_scanner_screen.dart';
import '../common/choice_dialog.dart';
import 'api_key_qr.dart';
import 'certificate_problem.dart';
import 'certificate_rows.dart';
import 'edge_access_sheet.dart';
import 'providers.dart';
import 'setup_error_text.dart';

/// Connection setup: URL → auth mode probe → (optional) API key or login+password.
/// API keys recommended: no expiry and scopes, unlike 24-hour JWT.
class SetupScreen extends ConsumerStatefulWidget {
  const SetupScreen({super.key});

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
    final saved = ref.read(serverProfileProvider)?.baseUrl;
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

  /// The server sits behind Cloudflare Access (#72): the error the probe ended
  /// on is the offer to set it up, not only a line of red text.
  static bool _isEdgeAccess(Object error) => error is EdgeAccessException;

  /// The address the last probe asked about. Kept apart from the field, which
  /// the user may have edited since: the offer to set up Cloudflare Access is
  /// about the address that was probed.
  String? _probed;

  Future<void> _probe(String raw) {
    _probed = raw;
    return ref.read(setupControllerProvider.notifier).probe(raw);
  }

  Widget _errorView(AppLocalizations l10n, DashTokens t, Object error) {
    if (_isEdgeAccess(error)) {
      return _EdgeAccessBanner(
        text: setupErrorText(l10n, error),
        onSetUp: _setUpEdgeAccess,
      );
    }
    if (_refusedCertificate(error) case final refused?) {
      return _certificateBanner(l10n, error, refused);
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

  /// The sheet binds the credential to the host Cloudflare is in front of, which
  /// the probe found by following the address: not always the one typed (an
  /// alias redirects to its canonical host first). Saved, it asks the server
  /// again with it, at the address that was probed.
  Future<void> _setUpEdgeAccess() async {
    final error = ref.read(setupControllerProvider).error;
    final probed = _probed;
    if (error is! EdgeAccessException || probed == null) return;
    final saved = await showEdgeAccessSheet(
      context,
      host: error.host,
      area: 'setup',
    );
    if (!saved || !mounted) return;
    await _probe(probed);
  }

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
          title: l10n.connectToServer,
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
          child: Container(
            width: double.infinity,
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
                  style: dashPrimaryButtonStyle(t),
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
                      style: TextButton.styleFrom(
                        foregroundColor: t.textSecondary,
                        textStyle: const TextStyle(
                          fontFamily: DashTokens.fontUi,
                          fontSize: DashFontSize.body,
                          fontWeight: DashWeight.semibold,
                        ),
                      ),
                    ),
                  ),
                ),
                CertificateRows(enabled: !state.busy),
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
                if (state.twoFactor case final challenge?)
                  ..._twoFactorSection(t, l10n, controller, challenge, state)
                else if (state.needsAuth && !state.busy)
                  ..._authSection(t, l10n, controller),
              ],
            ),
          ),
        ),
      ),
    );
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
            style: TextButton.styleFrom(
              foregroundColor: t.textSecondary,
              textStyle: const TextStyle(
                fontFamily: DashTokens.fontUi,
                fontSize: DashFontSize.body,
                fontWeight: DashWeight.semibold,
              ),
            ),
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
            style: TextButton.styleFrom(
              foregroundColor: t.textSecondary,
              textStyle: const TextStyle(
                fontFamily: DashTokens.fontUi,
                fontSize: DashFontSize.body,
                fontWeight: DashWeight.semibold,
              ),
            ),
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
  ) => [
    const SizedBox(height: DashSpace.xl),
    Text(l10n.serverRequiresAuth, style: t.titleSm),
    const SizedBox(height: DashSpace.sm),
    SegmentedButton<bool>(
      segments: [
        ButtonSegment(value: false, label: Text(l10n.authModeApiKey)),
        ButtonSegment(value: true, label: Text(l10n.authModeLogin)),
      ],
      selected: {_useLogin},
      onSelectionChanged: (s) => setState(() => _useLogin = s.first),
    ).tagged('setup.auth_mode'),
    const SizedBox(height: DashSpace.lg),
    if (!_useLogin) ...[
      Text(l10n.apiKeyExplain, style: t.bodySoft),
      const SizedBox(height: DashSpace.md),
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
        style: dashPrimaryButtonStyle(t),
        onPressed: () => controller.connectWithApiKey(_apiKey.text),
        child: Text(l10n.saveAndConnect),
      ).tagged('setup.connect_api_key'),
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
        style: dashPrimaryButtonStyle(t),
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

/// Cloudflare Access wants a credential: a [DashBanner] that opens the set-up.
class _EdgeAccessBanner extends StatelessWidget {
  const _EdgeAccessBanner({required this.text, required this.onSetUp});

  final String text;
  final VoidCallback onSetUp;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return DashBanner(
      id: 'setup.edge_access_set_up',
      title: text,
      subtitle: l10n.edgeAccessSetUp,
      onTap: onSetUp,
    );
  }
}
