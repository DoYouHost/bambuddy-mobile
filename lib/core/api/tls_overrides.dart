import 'dart:convert';
import 'dart:io';

import 'package:app_gateway/app_gateway.dart';
import 'package:app_server/app_server.dart';
import 'package:app_util/app_util.dart' show CustomCa;
import 'package:flutter/foundation.dart' show visibleForTesting;

import '../settings/server_profile.dart';
import 'client_cert.dart';

/// What one address of a server is reached with on top of the system: the CA it
/// is trusted by (#62), the certificate the app presents (#65) and the login
/// gateway's credential (#72).
typedef TlsIdentity = ({
  CustomCa? ca,
  ClientCert? cert,
  GatewayCredential? edge,
});

const TlsIdentity noTlsIdentity = (ca: null, cert: null, edge: null);

/// One per isolate, like `HttpOverrides.global`: every client made under
/// [_overrides] asks it at each request, so one that lives as long as the isolate
/// (`Image.network`'s) follows a change too.
final _table = TransportTable();
final _overrides = ServerHttpOverrides(_table);
final _origins = <String, Uri>{};

/// Kept, as a context made again would count as a change of every client.
final _contexts = <(CustomCa?, ClientCert?), SecurityContext?>{};

/// What was installed before ours — the test binding has overrides of its own
/// — so taking ours back hands it back rather than leaving none.
HttpOverrides? _before;

/// Set in the app's own isolate once it runs: `TlsSlotsNotifier` then says what is
/// in force. A notification's button handled there too reads the store, which a
/// change or a sign-out under way has half written.
bool providersKeepIdentity = false;

/// Makes every `HttpClient` of this isolate reach [profile]'s addresses with what
/// is theirs: the local one with [local], everything else with [identity], the
/// default address's. Each isolate that talks to the server calls this before its
/// first request. With nothing to present it is installed all the same: it keeps
/// the API key from following a redirect to another host; only an override that
/// is not ours is then left in place of it.
///
/// "Everything else" is not the default address alone: a label print server
/// behind the same CA is reached with it, and a server being set up.
void useServerIdentity(
  TlsIdentity identity, {
  ServerProfile? profile,
  TlsIdentity local = noTlsIdentity,
}) {
  _selected = (identity: identity, profile: profile, local: local);
  _apply();
}

({TlsIdentity identity, ServerProfile? profile, TlsIdentity local}) _selected =
    (identity: noTlsIdentity, profile: null, local: noTlsIdentity);

final _also = <Object, Map<Uri, TlsIdentity>>{};

/// What [addresses] of other servers are reached with, besides the one of
/// [useServerIdentity], whose own addresses win: a saved server with requests still
/// out or a notification's button to carry out, and one being set up. Without an
/// entry they would be shown the selected server's certificate. An address given
/// [noTlsIdentity] goes with nothing, unless another owner has one for its origin.
/// Replaces what [owner] gave before; empty takes it back.
void presentAlso(Object owner, Map<Uri, TlsIdentity> addresses) {
  if (addresses.isEmpty && !_also.containsKey(owner)) return;
  addresses.isEmpty ? _also.remove(owner) : _also[owner] = addresses;
  _apply();
}

void _apply() {
  final (:identity, :profile, :local) = _selected;
  final given = [for (final addresses in _also.values) ...addresses.entries];
  final others = [
    ...given.where((address) => address.value == noTlsIdentity),
    ...given.where((address) => address.value != noTlsIdentity),
  ];
  final localUrl = Uri.tryParse(profile?.localUrl ?? '');
  final own = profile == null
      ? null
      : TransportTable.originOf(Uri.parse(profile.baseUrl));
  final transports = {
    for (final MapEntry(key: url, value: theirs) in others)
      if (url.host.isNotEmpty && TransportTable.originOf(url) != own)
        TransportTable.originOf(url): (url, _transportOf(theirs)),
    if (profile != null && localUrl != null && localUrl.host.isNotEmpty) ...{
      TransportTable.originOf(localUrl): (localUrl, _transportOf(local)),
      // An entry of its own only next to a local one, to keep its certificate
      // from following a redirect there. Last: two addresses on one origin differ
      // in the path alone, which TLS does not see, and the default one's wins.
      if (Uri.parse(profile.baseUrl) case final url)
        TransportTable.originOf(url): (url, _transportOf(identity)),
    },
  };
  for (final origin in _origins.keys.toList()) {
    if (!transports.containsKey(origin)) {
      _table.set(_origins.remove(origin)!, null);
    }
  }
  for (final MapEntry(key: origin, value: (url, transport))
      in transports.entries) {
    _origins[origin] = url;
    _table.set(url, transport);
  }
  _table.fallback = _transportOf(identity);
  final inUse = {
    for (final used in [identity, local, for (final e in others) e.value])
      (used.ca, used.cert),
  };
  _contexts.removeWhere((key, _) => !inUse.contains(key));

  final current = HttpOverrides.current;
  if (!identical(current, _overrides)) _before = current;
  final nothing = identity == noTlsIdentity && transports.isEmpty;
  HttpOverrides.global = nothing && _before != null ? _before : _overrides;
}

/// [useServerIdentity] for a server with one address.
@visibleForTesting
void useTls(CustomCa? ca, ClientCert? cert, [GatewayCredential? edge]) =>
    useServerIdentity((ca: ca, cert: cert, edge: edge));

AddressTransport _transportOf(TlsIdentity identity) => AddressTransport(
  context: _contexts.putIfAbsent((
    identity.ca,
    identity.cert,
  ), () => _contextOf(identity.ca, identity.cert)),
  credential: identity.edge,
);

SecurityContext? _contextOf(CustomCa? ca, ClientCert? cert) {
  if (ca == null && cert == null) return null;
  final context = SecurityContext(withTrustedRoots: true);
  if (ca != null) context.setTrustedCertificatesBytes(utf8.encode(ca.pem));
  try {
    cert?.applyTo(context);
  } on Object {
    // A stored certificate that no longer loads must not stop `main` before
    // the first frame: connect without it, and settings can remove it.
  }
  return context;
}

/// What a request to [url] is made with now, null without our overrides. Without
/// a [url], the default address's.
AddressTransport? _transportTo(Uri? url) => switch (HttpOverrides.current) {
  ServerHttpOverrides() => url == null ? _table.fallback : _table[url],
  _ => null,
};

/// The gateway credential this isolate presents to [url]'s origin now, null when
/// it presents none. Read by what has to tell "no credential" from "one that was
/// refused" after the fact.
GatewayCredential? presentedEdgeAccess([Uri? url]) =>
    _transportTo(url)?.credential;

/// Whether this isolate holds a CA or a client certificate for [url]'s origin,
/// which only `dart:io` uses. The stacks that are not (ExoPlayer, a WebView)
/// cannot reach a server that needs either, and are bridged through
/// `LoopbackProxy` instead.
bool presentsTlsIdentity([Uri? url]) => _transportTo(url)?.context != null;

/// A client for the server at [url] that presents exactly [credential], whatever
/// is installed, over the CA and client certificate in force there. A plain
/// `HttpClient()` carries the installed credential, so it can neither try another
/// one nor ask without any. It keeps the context it was made with: use it for
/// that one origin.
///
/// [pinned] keeps every request on its origin (http to https on the same host
/// aside): for one that carries a secret the client does not know as such, a
/// token in its URL or a session's headers.
HttpClient createServerHttpClient({
  required GatewayCredential? credential,
  Uri? url,
  bool pinned = false,
}) => GatewayHttpClient(
  HttpOverrides.current is ServerHttpOverrides
      ? _PlainClients().createHttpClient(_transportTo(url)?.context)
      : HttpClient(),
  credential,
  // As the table does: an address's own certificate is not shown elsewhere.
  pinned: pinned || (url != null && _table.entryOf(url)?.context != null),
);

/// A client that presents exactly [identity], whatever is in force: for an address
/// that is not saved yet.
HttpClient createHttpClientWith(TlsIdentity identity) {
  final context = _contextOf(identity.ca, identity.cert);
  return GatewayHttpClient(
    HttpOverrides.current is ServerHttpOverrides
        ? _PlainClients().createHttpClient(context)
        : HttpClient(context: context),
    identity.edge,
    pinned: context != null,
  );
}

/// `dart:io`'s own clients, past the overrides in force.
class _PlainClients extends HttpOverrides {}
