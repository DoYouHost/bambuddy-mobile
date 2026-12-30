import 'dart:convert';
import 'dart:io';

import 'package:app_gateway/app_gateway.dart';
import 'package:app_util/app_util.dart' show CustomCa;

import 'client_cert.dart';

/// Makes every `HttpClient` this isolate creates from now on trust [ca] on top
/// of the system roots and present [cert] to a server that asks for one; both
/// null takes that back. With nothing to present it still installs
/// [GatewayHttpClient], which keeps the API key from following a redirect to
/// another host; only an override that is not ours is left in place of it.
/// `HttpOverrides.global` is per isolate, so each isolate
/// that talks to the server calls this before its first request, with both
/// halves, so one context is built per change.
///
/// [edge] (#72) is not TLS but rides the same override, because one global
/// decides what every client of the isolate is: it adds the Cloudflare Access
/// credential to the requests for its host.
///
/// shortcut: a client created before the call keeps what it was created with
/// — `Image.network` shares one for the life of the isolate, so a change made
/// while the app runs reaches images after a restart.
void useTls(CustomCa? ca, ClientCert? cert, [GatewayCredential? edge]) {
  final current = HttpOverrides.current;
  if (current is! _TlsOverrides) _before = current;
  final nothing = ca == null && cert == null && edge == null;
  HttpOverrides.global = nothing && _before != null
      ? _before
      : _TlsOverrides(ca, cert, edge);
}

/// The Cloudflare Access credential this isolate presents now, null when it
/// presents none. Read by what has to tell "no credential" from "one that was
/// refused" after the fact.
GatewayCredential? presentedEdgeAccess() => switch (HttpOverrides.current) {
  _TlsOverrides(:final _edge) => _edge,
  _ => null,
};

/// Whether this isolate holds a CA or a client certificate, which only `dart:io`
/// uses. The stacks that are not (ExoPlayer, a WebView) cannot reach a server that
/// needs either, and are bridged through `LoopbackProxy` instead.
bool presentsTlsIdentity() => switch (HttpOverrides.current) {
  _TlsOverrides(:final _hasIdentity) => _hasIdentity,
  _ => false,
};

/// The headers Cloudflare Access wants on a request to [url], for the stacks
/// that do not go through `dart:io` and so never meet [GatewayHttpClient]: the
/// video player (ExoPlayer) and the G-code viewer's WebView. Empty when nothing
/// is presented, or it is not for [url]'s host, or [url] is not https.
///
/// shortcut: ExoPlayer follows a redirect with every header it was given, which
/// `GatewayRequest` prevents for `dart:io`. For the timelapse player that is
/// closed another way: `checkEdgeAccess` asks with a Dart `HEAD` first, and the
/// player is not started for a request Cloudflare Access would redirect. In the
/// WebView a `fetch` carries custom headers across an origin only after a CORS
/// preflight, which Cloudflare's team domain does not grant. A redirect from
/// bambuddy itself would still be followed by the player; it sends none on these
/// routes (its source and a live server). Behind a private CA or a client
/// certificate neither stack is used for the server at all: see `LoopbackProxy`.
Map<String, String> edgeHeadersFor(Uri url) {
  final access = presentedEdgeAccess();
  return access != null && access.appliesTo(url) ? access.headers : const {};
}

/// What was installed before ours — the test binding has overrides of its own
/// — so taking ours back hands it back rather than leaving none.
HttpOverrides? _before;

class _TlsOverrides extends HttpOverrides {
  _TlsOverrides(CustomCa? ca, ClientCert? cert, this._edge)
    : _hasIdentity = ca != null || cert != null,
      _context = ca != null || cert != null
          ? SecurityContext(withTrustedRoots: true)
          : null {
    final context = _context;
    if (context == null) return;
    if (ca != null) context.setTrustedCertificatesBytes(utf8.encode(ca.pem));
    try {
      cert?.applyTo(context);
    } on Object {
      // A stored certificate that no longer loads must not stop `main` before
      // the first frame: connect without it, and settings can remove it.
    }
  }

  final SecurityContext? _context;
  final GatewayCredential? _edge;
  final bool _hasIdentity;

  @override
  HttpClient createHttpClient(SecurityContext? context) {
    return GatewayHttpClient(
      super.createHttpClient(context ?? _context),
      _edge,
    );
  }
}
