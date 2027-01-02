import 'server_profile.dart';

Uri _parsed(String url) => Uri.tryParse(url) ?? Uri();

/// Not `authority`, which may hold a password.
String hostAndPort(String url) {
  final uri = _parsed(url);
  return uri.hasPort ? '${uri.host}:${uri.port}' : uri.host;
}

/// What each of [servers] is called, by id: its own name, else its host. Hosts that
/// are alike are told apart by the port, then the local address, then the whole
/// address.
Map<String, String> serverNames(List<ServerProfile> servers) {
  String host(ServerProfile s) => _parsed(s.baseUrl).host;
  String port(ServerProfile s) => '${host(s)}:${_parsed(s.baseUrl).port}';
  final levels = <String Function(ServerProfile)>[
    host,
    port,
    (s) => s.localUrl == null
        ? port(s)
        : '${port(s)} · ${hostAndPort(s.localUrl!)}',
  ];
  final unnamed = [
    for (final s in servers)
      if (s.label == null) s,
  ];
  bool tells(String Function(ServerProfile) name, ServerProfile one) =>
      name(one).isNotEmpty &&
      unnamed.every((s) => s.id == one.id || name(s) != name(one));
  return {
    for (final s in servers)
      s.id:
          s.label ??
          levels.where((name) => tells(name, s)).firstOrNull?.call(s) ??
          // Said in notifications too, so without a password.
          Uri.tryParse(s.baseUrl)?.replace(userInfo: '').toString() ??
          s.baseUrl,
  };
}
