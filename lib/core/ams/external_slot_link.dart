/// The link of an external spool input, read the way the server stores it
/// (`schemas/printer.py::_validate_external_slot_link`) and the web opens it
/// (`utils/externalSlot.ts::safeExternalLink`, #3874).
///
/// Stricter than `webLinkOrNull` on purpose: the page opened has to be the one
/// that was saved, so nothing a browser would rewrite gets through (a space, a
/// backslash, a `%` in the host, a short or hex IPv4 address, an IPv6 zone, a
/// port outside 1 to 65535). The server checks on save; this checks again where
/// the link is opened, so a row written some other way is never launched.
String? safeExternalLink(String? link) {
  final trimmed = link?.trim();
  if (trimmed == null || trimmed.isEmpty || _unsafeChars.hasMatch(trimmed)) {
    return null;
  }
  final scheme = _scheme.firstMatch(trimmed);
  if (scheme == null) return null;
  if (!_authorityIsExact(trimmed.substring(scheme.end))) return null;
  final uri = Uri.tryParse(trimmed);
  if (uri == null || uri.host.isEmpty) return null;
  return trimmed;
}

/// Whitespace, control characters (DEL included), invisible formatting
/// characters (zero-width space, bidi marks) and backslashes, which a browser
/// reads as "/".
final _unsafeChars = RegExp(r'[\s\p{Cc}\p{Cf}\\]', unicode: true);
final _scheme = RegExp(r'^https?://', caseSensitive: false);

/// Characters a browser refuses or rewrites in a host name; "%" is decoded.
final _forbiddenHostChars = RegExp(r'[ #%/:<>?@\[\\\]^|]');

/// A host a browser reads as an IPv4 address ends in a number (decimal or hex).
final _endsInNumber = RegExp(r'^(?:\d+|0[xX][0-9a-fA-F]*)$');
final _ipv4Part = RegExp(r'^(?:0|[1-9]\d{0,2})$');
final _port = RegExp(r'^\d{1,5}$');

/// Whether the host and port of [rest] (the link after `scheme://`) are ones a
/// browser opens as written.
bool _authorityIsExact(String rest) {
  final authority = rest.split(RegExp(r'[/?#]')).first;
  final hostPort = authority.substring(authority.lastIndexOf('@') + 1);
  String? port;
  if (hostPort.startsWith('[')) {
    final close = hostPort.indexOf(']');
    if (close < 0) return false;
    // The server reads the literal as an IPv6 address; Uri alone also takes an
    // IPvFuture one (`[v1.x]`) and the zone of an address (`%25eth0`).
    try {
      Uri.parseIPv6Address(hostPort.substring(1, close));
    } on FormatException {
      return false;
    }
    final after = hostPort.substring(close + 1);
    if (after.isNotEmpty && !after.startsWith(':')) return false;
    port = after.isEmpty ? null : after.substring(1);
  } else {
    final colon = hostPort.indexOf(':');
    final host = colon < 0 ? hostPort : hostPort.substring(0, colon);
    port = colon < 0 ? null : hostPort.substring(colon + 1);
    if (host.isEmpty || _forbiddenHostChars.hasMatch(host)) return false;
    final labels = host.split('.');
    // "example.com." ends in an empty label; the one before it is the last.
    final last = labels.last.isNotEmpty || labels.length == 1
        ? labels.last
        : labels[labels.length - 2];
    if (_endsInNumber.hasMatch(last) &&
        (labels.length != 4 ||
            !labels.every(
              (p) => _ipv4Part.hasMatch(p) && int.parse(p) <= 255,
            ))) {
      return false;
    }
  }
  if (port != null && port.isNotEmpty) {
    final n = _port.hasMatch(port) ? int.parse(port) : 0;
    if (n < 1 || n > 65535) return false;
  }
  return true;
}
