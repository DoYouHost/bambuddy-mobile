import 'dart:async';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:app_gateway/app_gateway.dart';
import 'package:app_server/app_server.dart' show TransportTable;

import 'api_exceptions.dart';
import 'gateway_check.dart';
import 'tls_overrides.dart';

/// Whether a request to [url] has to be fetched by the app for a native stack
/// to get it: the server is https and this isolate holds a CA, a client
/// certificate (#62, #65) or a login gateway's credential for it (#72, #92),
/// which only `dart:io` knows about.
///
/// ExoPlayer (`video_player`) and a WebView run on Android's own network stack,
/// which trusts the system roots and presents no client certificate, whatever the
/// user imported. A gateway's credential it could be handed, but ExoPlayer takes
/// every header along when it follows a redirect, and a page's `fetch` cannot
/// send a cookie.
bool needsLoopbackBridge(Uri url) =>
    url.isScheme('https') &&
    (presentsTlsIdentity(url) || gatewayCheck.sentTo(url) != null);

/// A web server on this device's loopback that fetches a few URLs for a native
/// stack, through `dart:io`: the app's own trust, client certificate and
/// gateway credential apply to what it fetches (#62, #65, #72, #92).
///
/// Anything on the phone can connect to a loopback port, and this one carries
/// the app's credentials, so it is narrow on purpose:
///
/// * it lives only while somebody holds a [LoopbackLease], and a port is opened
///   afresh for the next one;
/// * it serves the URLs it was handed and nothing else, each under its own
///   128-bit random path, and a request for any other path, or for a `Host` that
///   is not the loopback address it listens on (DNS rebinding), is a 404;
/// * GET and HEAD only, and a request is answered from exactly one upstream URL
///   with the headers it was registered with; of what the caller sent only
///   `Range` goes on, and whether it takes gzip.
class LoopbackProxy {
  LoopbackProxy._(this._server);

  final HttpServer _server;
  final _routes = <String, _Route>{};
  final _random = Random.secure();

  var _closed = false;

  /// What the next lease is handed. Shared so that two screens at once use one
  /// listener; closed when the last lease is released.
  static LoopbackProxy? _shared;
  static var _leases = 0;
  static Future<LoopbackProxy>? _starting;

  /// A lease on the shared proxy, started if it is not running. Call
  /// [LoopbackLease.release] when the thing that was exposed is gone.
  static Future<LoopbackLease> lease() async {
    _leases++;
    final starting = _starting ??= _start();
    try {
      return LoopbackLease._(await starting);
    } catch (_) {
      _leases--;
      // Another lease may have started afresh by now.
      if (identical(_starting, starting)) _starting = null;
      rethrow;
    }
  }

  static Future<LoopbackProxy> _start() async {
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    final proxy = LoopbackProxy._(server);
    _shared = proxy;
    server.listen(proxy._serve);
    return proxy;
  }

  static Future<void> _release() async {
    if (--_leases > 0) return;
    final proxy = _shared;
    _shared = null;
    _starting = null;
    await proxy?._close();
  }

  /// The origin it listens on, for a page that has to be same-origin with it.
  String get origin => 'http://127.0.0.1:${_server.port}';

  Uri _expose(Uri upstream, Map<String, String> headers, LoopbackLease lease) {
    final token = _token();
    _routes[token] = _Route(
      upstream,
      headers,
      lease,
      lease._clientOf(upstream),
    );
    lease._owned.add(token);
    return Uri.parse('$origin/$token');
  }

  String _token() {
    final bytes = Uint8List.fromList([
      for (var i = 0; i < 16; i++) _random.nextInt(256),
    ]);
    return [for (final b in bytes) b.toRadixString(16).padLeft(2, '0')].join();
  }

  Future<void> _close() async {
    _closed = true;
    _routes.clear();
    await _server.close(force: true);
  }

  Future<void> _serve(HttpRequest request) async {
    final response = request.response;
    try {
      final route = _routeFor(request);
      if (route == null) {
        response.statusCode = HttpStatus.notFound;
        return;
      }
      if (request.method != 'GET' && request.method != 'HEAD') {
        response.statusCode = HttpStatus.methodNotAllowed;
        response.headers.set(HttpHeaders.allowHeader, 'GET, HEAD');
        return;
      }
      await _forward(request, route);
    } on Object {
      // The caller went away, or the upstream did: nothing left to say.
    } finally {
      try {
        await response.close();
      } on Object {
        // Already gone.
      }
    }
  }

  _Route? _routeFor(HttpRequest request) {
    if (_closed) return null;
    final host = request.headers.host;
    final port = request.headers.port;
    if (host != '127.0.0.1' || port != _server.port) return null;
    final segments = request.uri.pathSegments;
    if (segments.length != 1) return null;
    return _routes[segments.single];
  }

  /// Headers worth handing back: what a media player or `fetch` reads to size,
  /// seek and cache. The rest of the upstream's are its own business.
  static const _passed = [
    HttpHeaders.contentTypeHeader,
    HttpHeaders.contentEncodingHeader,
    HttpHeaders.contentLengthHeader,
    HttpHeaders.contentRangeHeader,
    HttpHeaders.acceptRangesHeader,
    HttpHeaders.etagHeader,
    HttpHeaders.lastModifiedHeader,
  ];

  /// The values of a header the caller sent, as one: a header sent on several
  /// lines parses to several values, and `HttpHeaders.value` throws on that.
  static String? _joined(HttpHeaders headers, String name) =>
      headers[name]?.join(', ');

  /// Whether an `Accept-Encoding` takes gzip. One with a weight counts as not:
  /// it may be zero, and the bytes as they are always do.
  static final _takesGzip = RegExp(
    r'(^|,)\s*gzip\s*(,|$)',
    caseSensitive: false,
  );

  Future<void> _forward(HttpRequest request, _Route route) async {
    final HttpClientResponse answer;
    // Read here because it tells whose refusal it is.
    Uint8List? refusal;
    var refused = false;
    try {
      final upstream = await route.upstream.client.openUrl(
        request.method,
        route.url,
      );
      route.headers.forEach(upstream.headers.set);
      final range = _joined(request.headers, HttpHeaders.rangeHeader);
      if (range != null) upstream.headers.set(HttpHeaders.rangeHeader, range);
      // What the caller can take, not what `dart:io` would ask for on its own: a
      // media player asks for the bytes as they are, a page for gzip, and is told
      // which it got by the `Content-Encoding` that is passed back. Nothing but
      // gzip, which is what a refusal can be read in here.
      final accepted = _joined(
        request.headers,
        HttpHeaders.acceptEncodingHeader,
      );
      upstream.headers.set(
        HttpHeaders.acceptEncodingHeader,
        accepted != null && _takesGzip.hasMatch(accepted) ? 'gzip' : 'identity',
      );
      answer = await upstream.close();
      refused = answer.statusCode == 401 || answer.statusCode == 403;
      if (refused) refusal = await _refusalOf(answer);
    } on Object {
      // Nothing came back, or not all of a refusal: the caller is told so, not
      // handed an empty 200.
      request.response.statusCode = HttpStatus.badGateway;
      return;
    }

    final response = request.response;
    final status = answer.statusCode;
    if (!await _isServers(route, answer, refusal)) {
      if (!refused) unawaited(answer.listen(null).cancel());
      response.statusCode = HttpStatus.badGateway;
      return;
    }
    if (refused && refusal == null) {
      response.statusCode = status;
      return;
    }
    // A redirect to another origin is handed back as it is, with no `Location`
    // the caller could follow.
    response.statusCode = status;
    for (final name in _passed) {
      final value = answer.headers[name]?.first;
      if (value != null) response.headers.set(name, value);
    }
    if (refusal != null) {
      if (request.method != 'HEAD') response.add(refusal);
      return;
    }
    if (request.method == 'HEAD') {
      await answer.drain<void>();
      return;
    }
    // The body follows the caller's pace, and ends with it: a player that seeks
    // away, or a screen that is left, closes its socket, and that ends the read
    // and with it the upstream connection (measured against a raw socket, which
    // sees the close; an `HttpServer` swallows what it writes to a closed peer
    // and cannot tell).
    await response.addStream(answer);
  }

  /// Far past any refusal bambuddy writes, and little enough to unpack whole:
  /// gzip grows a thousandfold at most.
  static const _longestRefusal = 4 * 1024;

  /// The body of a refusal, or null when it is too long to be bambuddy's; the
  /// rest is then left unread.
  static Future<Uint8List?> _refusalOf(HttpClientResponse answer) async {
    final body = BytesBuilder(copy: false);
    await for (final part in answer) {
      body.add(part);
      if (body.length > _longestRefusal) return null;
    }
    return body.takeBytes();
  }

  /// [body] as it reads: the bridge asks for what its caller can take, so it may
  /// be packed.
  static List<int>? _unpacked(HttpClientResponse answer, List<int>? body) {
    final packed =
        answer.headers[HttpHeaders.contentEncodingHeader]?.first == 'gzip';
    if (body == null || !packed) return body;
    try {
      return gzip.decode(body);
    } on FormatException {
      return null;
    }
  }

  /// Whether [answer] is the server's own, asked of the server when it may be a
  /// gateway's. The gateway's refusal is left on the route's lease.
  Future<bool> _isServers(
    _Route route,
    HttpClientResponse answer,
    List<int>? refusal,
  ) async {
    final saved = serverOf(route.url);
    if (saved == null) return true;
    // Pinned, so the only move there can be is the host's own to https.
    final reached = answer.redirects.fold(
      route.url,
      (at, hop) => at.resolveUri(hop.location),
    );
    final server = saved.replace(scheme: reached.scheme, port: reached.port);
    final credential = route.upstream.credential;
    // By where the request started: the client adds it there and at no redirect.
    final sent = credential != null && credential.appliesTo(route.url)
        ? credential
        : null;
    // Nothing fetched through here is a page, so one is a sign-in even where no
    // credential was sent.
    final page =
        answer.headers.contentType?.mimeType == ContentType.html.mimeType;
    final whole =
        answer.statusCode == HttpStatus.ok ||
        answer.statusCode == HttpStatus.partialContent;
    if (!(page && whole) &&
        !gatewayCheck.isSuspect(
          status: answer.statusCode,
          html: page,
          // The client follows to every address it may, so one left over points away.
          elsewhere: answer.isRedirect,
          sent: sent,
          body: _unpacked(answer, refusal),
        )) {
      return true;
    }
    switch (await gatewayCheck.judge(server, sent)) {
      case GatewayVerdict.server:
        return true;
      case GatewayVerdict.noAnswer:
        return false;
      case GatewayVerdict.someoneElse:
        route.lease._refused = EdgeAccessException(
          sent == null
              ? AppErrorCode.edgeAccessRequired
              : AppErrorCode.edgeAccessRejected,
          host: server.host,
          httpsPort: server.isScheme('https') ? server.port : 443,
        );
        return false;
    }
  }
}

/// The client for one origin and the credential it presents.
typedef _Upstream = ({HttpClient client, GatewayCredential? credential});

class _Route {
  const _Route(this.url, this.headers, this.lease, this.upstream);

  final Uri url;
  final Map<String, String> headers;
  final LoopbackLease lease;
  final _Upstream upstream;
}

/// A hold on the shared [LoopbackProxy]. Released once, by whoever exposed
/// something through it.
class LoopbackLease {
  LoopbackLease._(this._proxy);

  final LoopbackProxy _proxy;

  /// By origin, with what was in force when its first URL was exposed, whatever
  /// is installed later.
  final _upstreams = <String, _Upstream>{};

  /// Not decompressing: the caller does, as it would from the server, and what
  /// is sent on is the bytes `Content-Length` counts. Pinned: a route's headers
  /// are a session's, and never leave its origin.
  _Upstream _clientOf(Uri url) =>
      _upstreams.putIfAbsent(TransportTable.originOf(url), () {
        final credential = presentedEdgeAccess(url);
        return (
          client: createServerHttpClient(
            credential: credential,
            url: url,
            pinned: true,
          )..autoUncompress = false,
          credential: credential,
        );
      });
  final _owned = <String>[];
  var _released = false;

  /// The gateway's refusal of something fetched under this lease. The caller of
  /// the bridge only sees a 502, so whoever shows the failure asks here.
  EdgeAccessException? get refused => _refused;
  EdgeAccessException? _refused;

  /// The origin the proxy listens on.
  String get origin => _proxy.origin;

  /// The loopback URL that serves [upstream], fetched with [headers].
  Uri expose(Uri upstream, {Map<String, String> headers = const {}}) {
    if (_released) throw StateError('The lease has been released');
    return _proxy._expose(upstream, headers, this);
  }

  /// Takes this lease's URLs down with it, even while another lease keeps the
  /// listener up: a URL carries the credentials of whoever exposed it.
  Future<void> release() async {
    if (_released) return;
    _released = true;
    _owned.forEach(_proxy._routes.remove);
    for (final upstream in _upstreams.values) {
      upstream.client.close(force: true);
    }
    await LoopbackProxy._release();
  }
}
