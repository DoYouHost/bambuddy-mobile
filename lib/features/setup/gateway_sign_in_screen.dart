import 'package:app_diagnostics/app_diagnostics.dart';
import 'package:app_gateway/app_gateway.dart';
import 'package:clock/clock.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../../core/api/gateway_check.dart';
import '../../core/auth/oidc.dart';
import '../../core/theme/dash_theme.dart';
import '../../l10n/app_localizations.dart';
import '../../providers.dart';

/// Builds the page the person signs in on; replaced in tests, which have no
/// WebView. [onNavigate] is asked before each address it goes to, and answers
/// whether it may; [onOpened] is told of each it went to, [onLoaded] after each
/// page it finishes, [onFailed] when the page itself could not be loaded.
typedef SignInPageBuilder =
    Widget Function(
      Uri url, {
      required bool Function(Uri url, {bool mainFrame}) onNavigate,
      required void Function(Uri url) onOpened,
      required VoidCallback onLoaded,
      required VoidCallback onFailed,
    });

/// Null in the app: the real WebView.
final signInPageProvider = Provider<SignInPageBuilder?>((_) => null);

/// Asks the server who answers to a session; replaced in tests, which open no
/// socket.
final gatewayIdentifyProvider =
    Provider<Future<GatewayVerdict> Function(Uri, GatewayCredential?)>(
      (_) => identifyServer,
    );

/// What a sign-in window ended with: the gateway's session, what the server sent
/// back from its own identity provider, or both.
typedef SignInOutcome = ({BrowserSession? session, OidcReturn? oidc});

/// One window for every sign-in (#92): the login gateway in front of [server],
/// the server's own identity provider, or one after the other, where a person
/// types a password once because both ask the same provider. Pops with a
/// [SignInOutcome], or null when the person backs out.
///
/// The WebView is only the way there. No script is put into a page and none is
/// read: a gateway's session is taken from the cookie store, and the server's
/// one-time code from the address it redirects to, before the page there can
/// spend it. Its cookies are left in place, so the next sign-in needs no typing
/// for as long as the provider remembers the person.
class GatewaySignInScreen extends ConsumerStatefulWidget {
  /// Starts at the server, which the gateway turns into its own sign-in page.
  /// [afterGateway] is given the session once the server answers to it, and says
  /// where to go on, or null when that was all.
  const GatewaySignInScreen.gateway({
    super.key,
    required this.server,
    this.afterGateway,
    this.identify,
    this.ownCertificates,
  }) : authorize = null;

  /// Starts at [authorize], where the server sends a person to its provider.
  const GatewaySignInScreen.provider({
    super.key,
    required this.server,
    required Uri this.authorize,
  }) : afterGateway = null,
       identify = null,
       ownCertificates = null;

  /// The server's base address.
  final Uri server;
  final Uri? authorize;
  final Future<Uri?> Function(BrowserSession session)? afterGateway;

  /// Whether the address has a certificate of its own; null for what the setup, or
  /// the selected server, is reached with.
  final bool? ownCertificates;

  /// Asks the server instead of [gatewayIdentifyProvider], for an address whose
  /// certificates are not in force yet.
  final Future<GatewayVerdict> Function(Uri, GatewayCredential?)? identify;

  @override
  ConsumerState<GatewaySignInScreen> createState() =>
      _GatewaySignInScreenState();
}

class _GatewaySignInScreenState extends ConsumerState<GatewaySignInScreen> {
  bool _failed = false;

  /// A new WebView per attempt and per address to start at: a failed one is
  /// thrown away rather than reloaded. The cookies are the platform's, not its.
  int _attempt = 0;

  late Uri _start = widget.authorize ?? _root;

  /// Where the server's provider sends the person back to, besides [server].
  late Uri? _returnBase = _baseOf(widget.authorize);

  /// The host of the page on screen: what a person has to see before typing a
  /// password.
  late String _host = _start.host;
  late bool _secure = _start.isScheme('https');

  BrowserSession? _session;
  OidcReturn? _oidc;
  bool _checking = false;
  bool _again = false;
  bool _done = false;

  bool get _forGateway => widget.authorize == null;

  Uri get _root => widget.server.replace(
    path: widget.server.path.endsWith('/')
        ? widget.server.path
        : '${widget.server.path}/',
  );

  static Uri? _baseOf(Uri? authorize) =>
      authorize == null ? null : oidcReturnBase(authorize);

  /// Pages can finish while the server is still being asked about the last: the
  /// answer then is about a page that is no longer the latest, so the question is
  /// asked once more instead of dropped.
  Future<void> _advance() async {
    if (!mounted || _done || _failed) return;
    final route = ModalRoute.of(context);
    if (_checking) {
      _again = true;
      return;
    }
    // Not the route on top once the person has backed out: the screen is still
    // mounted for the length of the exit animation, and a pop now would close
    // what is underneath it.
    bool gone() => !mounted || _done || _failed || route?.isCurrent != true;
    _checking = true;
    try {
      do {
        _again = false;
        if (_forGateway && _session == null) {
          final session = await _newSession();
          if (gone()) return;
          if (session != null) {
            final next = _oidc == null
                ? await widget.afterGateway?.call(session)
                : null;
            if (gone()) return;
            // Only now: had that thrown, or the page failed meanwhile, the next
            // page tries once more.
            _session = session;
            if (next != null && _oidc == null) {
              _open(next);
              return;
            }
            if (_oidc == null) return _finish();
          } else if (_again) {
            continue;
          } else if (_oidc != null) {
            // The server's code came, and the gateway did not let the app in
            // with these cookies. It is single use, so it starts over.
            setState(() {
              _oidc = null;
              _failed = true;
            });
            return;
          }
        }
        if (_oidc != null) {
          // The provider's session, which the server's code came from.
          await ref.read(edgeCookieJarProvider).flush();
          if (gone()) return;
          return _finish();
        }
      } while (_again);
    } finally {
      _checking = false;
    }
  }

  /// Written to disk at once: the store does so only now and then, and the
  /// provider's session would be lost with the process.
  Future<BrowserSession?> _newSession() async {
    final jar = ref.read(edgeCookieJarProvider);
    final session = await GatewaySignIn(
      server: widget.server,
      jar: jar,
      identify: widget.identify ?? ref.read(gatewayIdentifyProvider),
      now: clock.now,
      serverCookies: const {'2fa_challenge'},
    ).check();
    if (session != null) await jar.flush();
    return session;
  }

  void _open(Uri next) => setState(() {
    _start = next;
    _returnBase = _baseOf(next);
    _host = next.host;
    _secure = next.isScheme('https');
    _attempt++;
  });

  void _finish() {
    _done = true;
    Navigator.of(context).pop<SignInOutcome>((session: _session, oidc: _oidc));
  }

  /// Whether the page may go to [url]. The server's answer is taken here and the
  /// page never gets there, or it would spend the one-time code itself. Only at
  /// the server's own address, not at one that looks like it. Which page sent the
  /// person there is not known, here or in a browser.
  bool _onNavigate(Uri url, {bool mainFrame = true}) {
    // The first answer counts; whatever a page does after it is late.
    if (_done || _failed || _oidc != null || !mounted) return false;
    // Never a frame's: any page can hold one with a code of its own.
    final returned = mainFrame ? oidcReturnOf(url) : null;
    if (returned != null &&
        (_isReturnTo(widget.server, url) || _isReturnTo(_returnBase, url))) {
      _oidc = returned;
      _advance();
      return false;
    }
    if (url.isScheme('https') || url.isScheme('about')) return true;
    // A server on the local network without https has its provider there too.
    return url.isScheme('http') && widget.server.isScheme('http');
  }

  /// Whether [url] is where the server at [base] sends a person back to, and not
  /// another app under the same origin: `/` or `/login` below the base path.
  static bool _isReturnTo(Uri? base, Uri url) {
    if (base == null ||
        url.scheme != base.scheme ||
        url.host.toLowerCase() != base.host.toLowerCase() ||
        url.port != base.port) {
      return false;
    }
    String bare(String path) =>
        path.toLowerCase().replaceFirst(RegExp(r'/+$'), '');
    final path = bare(url.path);
    return path == bare(base.path) || path == '${bare(base.path)}/login';
  }

  void _onOpened(Uri url) {
    if (!mounted || _done || url.host.isEmpty) return;
    final secure = url.isScheme('https');
    if (url.host == _host && secure == _secure) return;
    setState(() {
      _host = url.host;
      _secure = secure;
    });
  }

  void _onFailed() {
    if (mounted && !_done && _oidc == null) setState(() => _failed = true);
  }

  void _retry() => setState(() {
    _failed = false;
    _host = _start.host;
    _secure = _start.isScheme('https');
    _attempt++;
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final t = DashTokens.of(context);
    final builder = ref.watch(signInPageProvider) ?? _webView;
    // A page that was replaced may still report what it was doing.
    final attempt = _attempt;
    bool current() => attempt == _attempt;
    return DashBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: dashAppBar(
          context,
          titleWidget: Row(
            children: [
              Icon(
                _secure ? Icons.lock_outline : Icons.lock_open_outlined,
                size: DashIcon.sm,
                color: t.textSecondary,
                semanticLabel: _secure
                    ? l10n.gatewayWindowSecure
                    : l10n.gatewayWindowNotSecure,
              ),
              const SizedBox(width: DashSpace.sm),
              Expanded(
                child: Align(
                  alignment: AlignmentDirectional.centerStart,
                  // Reversed, so a host too long for the bar shows its end: that
                  // is the part that says whose it is.
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    reverse: true,
                    child: Text(_host, style: t.bodyStrong, maxLines: 1),
                  ),
                ),
              ),
            ],
          ),
        ),
        body: _failed
            ? _Failed(
                message: _hasOwnCertificates
                    ? l10n.gatewayWindowFailedCertificate
                    : l10n.edgeAccessSignInFailed,
                onRetry: _retry,
              )
            : KeyedSubtree(
                key: ValueKey(_attempt),
                child: builder(
                  _start,
                  onNavigate: (url, {mainFrame = true}) =>
                      current() && _onNavigate(url, mainFrame: mainFrame),
                  onOpened: (url) => current() ? _onOpened(url) : null,
                  onLoaded: () => current() ? _advance() : null,
                  onFailed: () => current() ? _onFailed() : null,
                ),
              ),
      ),
    );
  }

  /// The WebView knows neither, so a server that needs one cannot load there.
  bool get _hasOwnCertificates {
    if (widget.ownCertificates case final own?) return own;
    final now = ref.read(addressTlsProvider(ref.read(setupTlsSlotProvider)));
    return now.ca != null || now.cert != null;
  }

  Widget _webView(
    Uri url, {
    required bool Function(Uri url, {bool mainFrame}) onNavigate,
    required void Function(Uri url) onOpened,
    required VoidCallback onLoaded,
    required VoidCallback onFailed,
  }) => _SignInWebView(
    url: url,
    onNavigate: onNavigate,
    onOpened: onOpened,
    onLoaded: onLoaded,
    onFailed: onFailed,
  );
}

class _Failed extends StatelessWidget {
  const _Failed({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final t = DashTokens.of(context);
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(DashSpace.gutter),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(message, style: t.bodySoft, textAlign: TextAlign.center),
            const SizedBox(height: DashSpace.md),
            FilledButton(
              onPressed: onRetry,
              child: Text(l10n.retry),
            ).tagged('gateway_sign_in.retry'),
          ],
        ),
      ),
    );
  }
}

class _SignInWebView extends StatefulWidget {
  const _SignInWebView({
    required this.url,
    required this.onNavigate,
    required this.onOpened,
    required this.onLoaded,
    required this.onFailed,
  });

  final Uri url;
  final bool Function(Uri url, {bool mainFrame}) onNavigate;
  final void Function(Uri url) onOpened;
  final VoidCallback onLoaded;
  final VoidCallback onFailed;

  @override
  State<_SignInWebView> createState() => _SignInWebViewState();
}

class _SignInWebViewState extends State<_SignInWebView> {
  late final WebViewController _controller;

  /// The last address refused in the main frame. The WebView reports the
  /// cancelled load as a finished page, and sometimes as a failed one.
  String? _refused;

  NavigationDecision _decide(NavigationRequest request) {
    final url = Uri.tryParse(request.url);
    if (url != null && widget.onNavigate(url, mainFrame: request.isMainFrame)) {
      return NavigationDecision.navigate;
    }
    if (request.isMainFrame) _refused = request.url;
    return NavigationDecision.prevent;
  }

  @override
  void initState() {
    super.initState();
    _controller = WebViewController()
      // Identity providers' sign-in pages do not work without it. The user agent
      // is left as the WebView has it: some providers refuse an embedded browser,
      // and posing as another one would be a lie to them.
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setNavigationDelegate(
        NavigationDelegate(
          onNavigationRequest: _decide,
          onPageStarted: _opened,
          onUrlChange: (change) => _opened(change.url),
          onPageFinished: (_) => widget.onLoaded(),
          // A sub-resource failing is the page's own affair.
          onWebResourceError: (error) {
            if (error.isForMainFrame == true && error.url != _refused) {
              widget.onFailed();
            }
          },
        ),
      )
      ..loadRequest(widget.url);
  }

  void _opened(String? address) {
    final url = address == null ? null : Uri.tryParse(address);
    if (url != null && address != _refused) widget.onOpened(url);
  }

  @override
  Widget build(BuildContext context) => WebViewWidget(controller: _controller);
}
