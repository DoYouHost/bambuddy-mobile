/// The two things a printer row's provider fields need that are not plain
/// strings: a URL shown without its login, and the JSON text of
/// `provider_options` edited one key at a time.
library;

import 'dart:convert';

/// `host[:port]` of [url], without scheme, login or path; null when nothing is
/// left. A login runs to the last `@` before the first `/`, `?` or `#`, so one
/// that holds an `@` of its own is cut whole, as the server's masking does. Also
/// reads what was typed without a scheme.
String? addressOfUrl(String? url) {
  var rest = url?.trim() ?? '';
  rest = rest.replaceFirst(RegExp(r'^[A-Za-z][A-Za-z0-9+.\-]*://'), '');
  final end = rest.indexOf(RegExp(r'[/?#]'));
  if (end != -1) rest = rest.substring(0, end);
  rest = rest.substring(rest.lastIndexOf('@') + 1);
  return rest.isEmpty ? null : rest;
}

/// The string at [key] of the JSON object in [raw], or null: not set, not an
/// object, not JSON.
String? providerOption(String? raw, String key) {
  final map = _object(raw);
  final value = map?[key];
  return value is String && value.trim().isNotEmpty ? value : null;
}

/// [raw] with [key] set to [value] (removed when [value] is blank), every other
/// key as it was. Null when [raw] is text that is not a JSON object: the caller
/// leaves such a value alone rather than replace what it cannot read.
String? withProviderOption(String? raw, String key, String? value) {
  final map = (raw == null || raw.trim().isEmpty)
      ? <String, Object?>{}
      : _object(raw);
  if (map == null) return null;
  final next = {...map};
  final text = value?.trim() ?? '';
  if (text.isEmpty) {
    next.remove(key);
  } else {
    next[key] = text;
  }
  return jsonEncode(next);
}

Map<String, Object?>? _object(String? raw) {
  if (raw == null || raw.trim().isEmpty) return null;
  try {
    final decoded = jsonDecode(raw);
    return decoded is Map ? decoded.cast<String, Object?>() : null;
  } on FormatException {
    return null;
  }
}
