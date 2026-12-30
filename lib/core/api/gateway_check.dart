import 'dart:convert';

import 'package:app_diagnostics/app_diagnostics.dart' show HttpProbe;
import 'package:app_gateway/app_gateway.dart';
import 'package:dio/dio.dart';
import 'package:dio/io.dart';

import '../app_context.dart' show DemoConfig;
import '../diagnostics/report_config.dart';
import 'capabilities/server_identity.dart';
import 'endpoints.dart';
import 'tls_overrides.dart';

/// The one check of this isolate, shared by every client of the server: REST,
/// the WebSocket and the loopback bridge.
final gatewayCheck = GatewayCheck(
  presented: presentedEdgeAccess,
  identify: identifyServer,
  isServerAnswer: isServerAnswer,
);

/// The base address of the server a request to [url] is for: what stands before
/// the API's own prefix. Null for an address that is not one of its API, such as
/// the bug-report relay's.
Uri? serverOf(Uri url) {
  final prefix = url.path.indexOf('${Endpoints.apiPrefix}/');
  if (prefix < 0 || url.host.isEmpty) return null;
  return Uri(
    scheme: url.scheme,
    host: url.host,
    port: url.port,
    path: url.path.substring(0, prefix),
  );
}

/// Whether [body] is how bambuddy words a 401 or 403: FastAPI's `detail`. Bytes
/// and text are read too, for a request that did not ask for JSON.
bool isServerAnswer(Object? body) {
  final Object? json;
  try {
    json = switch (body) {
      final List<int> bytes => jsonDecode(utf8.decode(bytes)),
      final String text => jsonDecode(text),
      _ => body,
    };
  } on FormatException {
    return false;
  }
  return json is Map && json.containsKey('detail');
}

/// Asks the server at [server] who it is, presenting [sent] and nothing else:
/// no login and no API key, so an address that is not the server learns neither.
Future<GatewayVerdict> identifyServer(
  Uri server,
  GatewayCredential? sent, {
  Duration limit = const Duration(seconds: 10),
}) async {
  // Answered inside the app; there is no such host to ask.
  if (DemoConfig.isDemoUrl(server.toString())) return GatewayVerdict.server;
  final dio =
      Dio(
          BaseOptions(
            // Read by hand: a page that says it is JSON must not throw.
            responseType: ResponseType.plain,
            validateStatus: (_) => true,
          ),
        )
        ..httpClientAdapter = IOHttpClientAdapter(
          createHttpClient: () => createServerHttpClient(credential: sent),
        )
        ..interceptors.add(HttpProbe(config: bambuddyHttpProbe));
  try {
    return await _identify(dio, server).timeout(limit);
  } on Object {
    return GatewayVerdict.noAnswer;
  } finally {
    dio.close(force: true);
  }
}

/// The version says whether it is a bambuddy, or nothing on a build before
/// 2025-12-01, which has no such route. The printers say whether it can be
/// reached: they are never public while a login is on, and a gateway may let the
/// version through for an uptime monitor.
Future<GatewayVerdict> _identify(Dio dio, Uri server) async {
  final version = await dio.get<String>('$server${Endpoints.updatesVersion}');
  final known = switch (version.statusCode) {
    200 when ServerIdentity.tryParse(_jsonOrNull(version.data)) != null => null,
    404 => null,
    _ => _refusedBy(version),
  };
  if (known != null && known != GatewayVerdict.server) return known;

  final printers = await dio.get<String>('$server${Endpoints.printers}');
  return printers.statusCode == 200 && _jsonOrNull(printers.data) is List
      ? GatewayVerdict.server
      : _refusedBy(printers);
}

/// Whose an answer is that did not give what was asked for.
GatewayVerdict _refusedBy(Response<String> answer) =>
    switch (answer.statusCode ?? 0) {
      429 || >= 500 => GatewayVerdict.noAnswer,
      401 || 403 when isServerAnswer(answer.data) => GatewayVerdict.server,
      _ => GatewayVerdict.someoneElse,
    };

Object? _jsonOrNull(String? text) {
  try {
    return jsonDecode(text ?? '');
  } on FormatException {
    return null;
  }
}

/// [GatewayCheck.judge] for the server saved as [baseUrl], for a client whose
/// refusals carry no body to go by. [presented] is what was in force when the
/// refused request left.
Future<GatewayVerdict> whoAnswered(
  String baseUrl,
  GatewayCredential? presented,
) {
  final server = Uri.parse(baseUrl);
  final sent = presented != null && presented.appliesTo(server)
      ? presented
      : null;
  return gatewayCheck.judge(server, sent);
}
