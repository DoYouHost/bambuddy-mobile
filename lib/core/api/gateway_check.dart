import 'dart:convert';

import 'package:app_diagnostics/app_diagnostics.dart' show HttpProbe;
import 'package:app_gateway/app_gateway.dart';
import 'package:app_server/app_server.dart' show TransportTable;
import 'package:app_util/app_util.dart' show baseUrlFromReached;
import 'package:dio/dio.dart';
import 'package:dio/io.dart';

import '../app_context.dart' show DemoConfig;
import '../diagnostics/report_config.dart';
import 'api_exceptions.dart';
import 'capabilities/server_identity.dart';
import 'endpoints.dart';
import 'tls_overrides.dart';

/// The one check of this isolate, shared by every client of the server: REST,
/// the WebSocket and the loopback bridge.
final GatewayCheck gatewayCheck = _CheckByOrigin(presentedEdgeAccess);

/// [gatewayCheck] for a client whose requests go to [address]: what it takes for
/// the credential in force is the one of that address.
GatewayCheck gatewayCheckAt(Uri Function() address) =>
    _CheckByOrigin(() => presentedEdgeAccess(address()));

/// A [GatewayCheck] knows one credential in force, and the two addresses of a
/// server have one each: every origin is asked about on its own, with its own.
class _CheckByOrigin extends GatewayCheck {
  _CheckByOrigin(GatewayCredential? Function() presented)
    : super(
        presented: presented,
        identify: identifyServer,
        isServerAnswer: isServerAnswer,
      );

  // Shared by all of them, so that one question serves every client.
  static final _checks = <String, GatewayCheck>{};

  static GatewayCheck _of(Uri url) => _checks.putIfAbsent(
    TransportTable.originOf(url),
    () => GatewayCheck(
      presented: () => presentedEdgeAccess(url),
      identify: identifyServer,
      isServerAnswer: isServerAnswer,
    ),
  );

  @override
  GatewayCredential? sentTo(Uri url) => _of(url).sentTo(url);

  @override
  Future<GatewayVerdict> judge(Uri server, GatewayCredential? sent) =>
      _of(server).judge(server, sent);
}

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
/// Without [follow] an address that redirects is not the server.
Future<GatewayVerdict> identifyServer(
  Uri server,
  GatewayCredential? sent, {
  Duration limit = const Duration(seconds: 10),
  bool follow = true,
}) async {
  // Answered inside the app; there is no such host to ask.
  if (DemoConfig.isDemoUrl(server.toString())) return GatewayVerdict.server;
  final dio =
      Dio(
          BaseOptions(
            // Read by hand: a page that says it is JSON must not throw.
            responseType: ResponseType.plain,
            followRedirects: follow,
            validateStatus: (_) => true,
          ),
        )
        ..httpClientAdapter = IOHttpClientAdapter(
          createHttpClient: () =>
              createServerHttpClient(credential: sent, url: server),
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

/// What is at an address somebody typed.
enum AddressAnswer { server, gateway, somethingElse, certificate, none }

/// Tries [url] with exactly [identity], whatever is in force, and installs
/// nothing: the address is not saved yet. Like [identifyServer] it sends nothing
/// of the sign-in. The `url` it answers is the one reached, after redirects.
Future<({AddressAnswer answer, String url})> tryAddress(
  String url,
  TlsIdentity identity, {
  Duration limit = const Duration(seconds: 10),
}) async {
  final dio =
      Dio(
          BaseOptions(
            responseType: ResponseType.plain,
            validateStatus: (_) => true,
          ),
        )
        ..httpClientAdapter = IOHttpClientAdapter(
          createHttpClient: () => createHttpClientWith(identity),
        )
        ..interceptors.add(HttpProbe(config: bambuddyHttpProbe));
  try {
    final tried = await _try(dio, url, identity.edge).timeout(limit);
    // The credential goes over https alone, so a gateway cannot be passed at the
    // http address of its host (#72).
    final typed = Uri.parse(url);
    final secured = typed.replace(scheme: 'https', port: 443);
    final edge = identity.edge;
    if (tried.answer == AddressAnswer.gateway &&
        edge != null &&
        !edge.appliesTo(Uri.parse(tried.url)) &&
        edge.appliesTo(secured)) {
      try {
        return await _try(dio, '$secured', edge).timeout(limit);
      } on Object catch (e) {
        // Nothing over https: what answered is still the gateway.
        if (!_isCertificateProblem(e)) return tried;
        rethrow;
      }
    }
    return tried;
  } on Object catch (e) {
    return (
      answer: _isCertificateProblem(e)
          ? AddressAnswer.certificate
          : AddressAnswer.none,
      url: url,
    );
  } finally {
    dio.close(force: true);
  }
}

bool _isCertificateProblem(Object error) =>
    error is DioException &&
    switch (mapDioException(error).code) {
      AppErrorCode.badCertificate || AppErrorCode.clientCertRefused => true,
      _ => false,
    };

Future<({AddressAnswer answer, String url})> _try(
  Dio dio,
  String url,
  GatewayCredential? edge,
) async {
  final first = await dio.get<String>('$url${Endpoints.updatesVersion}');
  final reached = baseUrlFromReached(
    first.realUri,
    requested: url,
    endpointSuffix: Endpoints.updatesVersion,
  );
  if (isClientCertPage(first.statusCode, first.data)) {
    return (answer: AddressAnswer.certificate, url: reached);
  }
  final verdict = await _identify(dio, Uri.parse(reached));
  if (verdict == GatewayVerdict.server) {
    return (answer: AddressAnswer.server, url: reached);
  }
  if (verdict == GatewayVerdict.noAnswer) {
    return (answer: AddressAnswer.none, url: url);
  }
  final refusal = await dio.get<String>('$reached${Endpoints.printers}');
  final status = refusal.statusCode ?? 0;
  final asked = Uri.parse(reached);
  final guarded = gatewayCheck.isSuspect(
    status: status,
    html: '${refusal.headers.value('content-type')}'.contains('html'),
    elsewhere:
        (status >= 300 && status < 400) ||
        TransportTable.originOf(refusal.realUri) !=
            TransportTable.originOf(asked),
    sent: edge != null && edge.appliesTo(asked) ? edge : null,
    body: refusal.data,
  );
  return (
    answer: guarded ? AddressAnswer.gateway : AddressAnswer.somethingElse,
    url: reached,
  );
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
