import 'dart:io' show HandshakeException;

import 'package:app_diagnostics/app_diagnostics.dart';
import 'package:app_gateway/app_gateway.dart';
import 'package:app_util/app_util.dart';
import 'package:dio/dio.dart';
import 'tls_failure.dart';

/// Error codes for the API/auth layer. The core layer is UI-independent:
/// translation to text happens at display time (see
/// `lib/l10n/error_messages.dart`).
enum AppErrorCode {
  serverUnreachable,
  unauthorized,

  /// 403 — authenticated but not permitted. Unlike [unauthorized] this is not
  /// session expiry, so it blocks the action rather than signing the user out.
  forbidden,
  badResponse,
  badCertificate,

  /// A proxy with mutual TLS refused the app: no client certificate, or one it
  /// does not accept (#65). The remedy is the certificate, not the address.
  clientCertRefused,

  /// A request ended on a login gateway's sign-in page (#72): the server sits
  /// behind a login gateway and the app has no credential it accepts. The
  /// remedy is the credential, not the address.
  edgeAccessRequired,

  /// As [edgeAccessRequired], with a credential saved: the gateway did not
  /// accept it. A service token revoked or outside its policy, or a browser
  /// session that has ended.
  edgeAccessRejected,
  connectionError,
  malformedResponse,

  /// The address answers, but not as bambuddy — usually the web page the SPA
  /// catch-all serves for an address pasted with a path after
  /// the port (`host:8000/printers`). Not [connectionError]: the host answered.
  notBambuddy,
  invalidCredentials,

  /// A second factor is needed and the caller cannot ask for one — silent
  /// re-login from an interceptor or the background isolate. The interactive
  /// path gets a `TwoFactorChallenge` instead and never sees this.
  twoFactorUnsupported,

  /// The challenge survives a wrong code, so the user just types the next one.
  twoFactorCodeRejected,

  /// The pre-auth token is gone — elapsed, spent, or the `2fa_challenge` binding
  /// failed, which is what a proxy dropping `Set-Cookie` looks like. Only the
  /// password step produces a new one.
  twoFactorChallengeExpired,

  /// TOTP turned off between the two steps, or a backup code on an account
  /// without TOTP.
  twoFactorMethodUnavailable,

  /// No SMTP configured, or the send failed. Another method still works.
  twoFactorEmailUnavailable,

  apiKeyRejected,

  /// 429 — refusing for now, not forever. bambuddy answers it *before* checking
  /// the password, so a rate-limited user gets it even when they finally type
  /// the right one, and "wait 15 minutes" sends them somewhere else entirely.
  tooManyAttempts,
}

/// Carries the code the UI localizes, plus detail for the log.
sealed class AppApiException implements Exception {
  const AppApiException(
    this.code, {
    this.statusCode,
    this.detail,
    this.method,
    this.path,
  });

  final AppErrorCode code;

  /// Set for [AppErrorCode.badResponse], null for the rest.
  final int? statusCode;

  /// The call that failed, for the `action_failed` record: without it a reader
  /// guesses which request in flight the failure belongs to. [path] has been
  /// through [loggablePath] — no host, no query, no segment the user named — and
  /// both are null for an exception the app raised itself.
  final String? method;
  final String? path;

  /// What the server wrote: the `detail` of a FastAPI error, or
  /// `DioException.message` for a failure that never reached one. A 403's is
  /// framed (`errForbiddenDetail`) and a 400's is quoted bare, both in the
  /// server's own English; for any other status it is shown only where a
  /// feature opts in through `serverRefusal`.
  final String? detail;

  /// Whether this is the 403 that means the API key's owner account is gone,
  /// rather than a permission the key or the account is missing.
  ///
  /// The remedy is the opposite of a missing permission: no scope or group
  /// change fixes it, the account has to come back. It also arrives on *every*
  /// route at once, `/auth/me` included, so the app looks broken rather than
  /// restricted (`core/auth.py::resolve_apikey_owner`).
  ///
  /// Matched on the server's wording, so a reworded message degrades to the
  /// framed detail — still the truth, just less specific.
  bool get isApiKeyOwnerDisabled {
    final text = detail?.toLowerCase();
    if (text == null || !text.contains('api key owner')) return false;
    return text.contains('deactivated') || text.contains('no longer exists');
  }

  @override
  String toString() =>
      '$runtimeType($code${statusCode == null ? '' : ', status=$statusCode'}'
      '${detail == null ? '' : ', detail=$detail'})';
}

/// A request that was sent on to a login gateway (#72): [AppErrorCode.edgeAccessRequired]
/// or [AppErrorCode.edgeAccessRejected].
///
/// [host] is the one the gateway is in front of: the host that redirected the
/// request to its sign-in page, which is not always the one the address named
/// (an alias, or an address that moved to its canonical host first). It is what
/// a credential has to be bound to, and why it is a field of its own and not in
/// [detail], which goes to the log.
class EdgeAccessException extends AppApiException {
  const EdgeAccessException(
    super.code, {
    required this.host,
    this.httpsPort = 443,
    this.cloudflare = false,
    super.method,
    super.path,
  });

  final String host;

  /// The `https` port of [host]: the one of the hop that went to the gateway when
  /// that hop was `https`, 443 when it was plain http.
  final int httpsPort;

  /// Whether the gateway is known to be Cloudflare Access, whose kind the
  /// form then starts on.
  final bool cloudflare;
}

/// What the gateway probe found, as the exception the app shows.
EdgeAccessException edgeAccessError(GatewayRefusal refusal) =>
    EdgeAccessException(
      refusal.rejected
          ? AppErrorCode.edgeAccessRejected
          : AppErrorCode.edgeAccessRequired,
      host: refusal.host,
      httpsPort: refusal.httpsPort,
      cloudflare: refusal.cloudflare,
      method: refusal.request.method,
      path: loggablePath(refusal.request.uri.path),
    );

/// An answer that may be the gateway's, while the server could not be asked
/// whether it is: worth no more than no answer. No status on it, so nobody reads
/// a 401 that may not be the server's.
NetworkException gatewayNoAnswerError(RequestOptions request) =>
    NetworkException(
      AppErrorCode.serverUnreachable,
      method: request.method,
      path: loggablePath(request.uri.path),
    );

/// 4xx/5xx other than 401/403, or a response of unexpected shape.
class ApiException extends AppApiException {
  const ApiException(
    super.code, {
    super.statusCode,
    super.detail,
    super.method,
    super.path,
  });
}

/// Bad credentials, an expired token or key, or missing permissions.
class AuthException extends AppApiException {
  const AuthException(super.code, {super.detail, super.method, super.path});
}

/// Timeout, connection refused, or no network.
class NetworkException extends AppApiException {
  const NetworkException(
    super.code, {
    super.detail,
    super.method,
    super.path,
    this.tlsFailure,
  });

  /// Why the certificate was refused, set for [AppErrorCode.badCertificate].
  final TlsFailure? tlsFailure;
}

/// The `on DioException catch (e) { throw mapDioException(e); }` every
/// repository would otherwise repeat.
Future<T> guard<T>(Future<T> Function() body) async {
  try {
    return await body();
  } on DioException catch (e) {
    throw mapDioException(e);
  }
}

/// [guard] for a read where some statuses only mean "nothing here" and answer
/// [absent]: 404 by default (a route an older server lacks), and whatever else
/// the caller names in [statuses] — 403 for a session the server refuses. Any
/// other status, and a failure with no response at all, is mapped as [guard]
/// does: an unreachable server is not an empty feed.
Future<T> guardAbsent<T>(
  Future<T> Function() body,
  T absent, {
  Set<int> statuses = const {404},
}) async {
  try {
    return await body();
  } on DioException catch (e) {
    if (statuses.contains(e.response?.statusCode)) return absent;
    throw mapDioException(e);
  }
}

/// The [guardAbsent] statuses of a feed that has nothing to show for a server
/// without its route (404) and for a session the server refuses (403) alike.
/// Only for a handler that looks up no row by id, where a 404 can only be the
/// route.
const absentOrRefused = {404, 403};

/// [guard] for a route whose 422 (or, with [anyStatus], any status) carries the
/// sentence explaining the refusal — see
/// [mapDioExceptionKeepingDetail], and [anyStatus] there.
Future<T> guardKeepingDetail<T>(
  Future<T> Function() body, {
  bool anyStatus = false,
}) async {
  try {
    return await body();
  } on DioException catch (e) {
    throw mapDioExceptionKeepingDetail(e, anyStatus: anyStatus);
  }
}

/// [guard] for single-entity fetches inside a composite view: one unreachable
/// printer must not empty the whole dashboard, so non-auth failures degrade to
/// `null`. Auth errors still bubble up, or the UI could not redirect.
Future<T?> guardOrNull<T>(Future<T?> Function() body) async {
  try {
    return await body();
  } on DioException catch (e) {
    final mapped = mapDioException(e);
    if (mapped is AuthException) throw mapped;
    _logDegraded(mapped.code.name, mapped);
    return null;
  } on Object catch (error) {
    _logDegraded(error.runtimeType.toString(), null);
    return null;
  }
}

/// [guardOrNull] for a read that only decorates a screen — an optional badge, a
/// nudge, a picker that is hidden when there is nothing to pick.
///
/// Same as [guardOrNull] except that a **403 also degrades to `null`** — it is a
/// permanent per-permission answer about one route, not a session ending, and a
/// 401 still bubbles up so the app can redirect.
Future<T?> guardOrNullAllowingForbidden<T>(Future<T?> Function() body) async {
  try {
    return await body();
  } on DioException catch (e) {
    final mapped = mapDioException(e);
    if (mapped is AuthException && mapped.code != AppErrorCode.forbidden) {
      throw mapped;
    }
    _logDegraded(mapped.code.name, mapped);
    return null;
  } on Object catch (error) {
    _logDegraded(error.runtimeType.toString(), null);
    return null;
  }
}

/// The one failure this app makes invisible on purpose, so "the dashboard shows
/// no printer" reaches a report as a screenshot of a working app. The `http`
/// record shows the failed request but not the decision to carry on without it,
/// and a `TypeError` from an unreadable response never reaches the probe at all.
/// Field list: `docs/10-diagnostics-log.md`.
void _logDegraded(String cause, AppApiException? failure) =>
    DiagnosticRecorder.active?.add(
      LogSource.http,
      'degraded',
      lvl: LogLevel.warn,
      fields: {
        'cause': cause,
        'status': failure?.statusCode,
        // Which call the screen carried on without; with several in flight the
        // surrounding `http` records cannot say.
        'method': failure?.method,
        'path': failure?.path == null ? null : loggablePath(failure!.path!),
      },
    );

/// [mapDioException] keeping what the server wrote in a 422 too. A 400's and a
/// 403's detail are kept by the base mapper for every caller.
///
/// [anyStatus] keeps the sentence whatever the status, for the routes that
/// answer 409, 502, 503 and 504 with what is wrong at a device behind them.
AppApiException mapDioExceptionKeepingDetail(
  DioException e, {
  bool anyStatus = false,
}) {
  final mapped = mapDioException(e);
  final status = e.response?.statusCode;
  if (mapped is! ApiException ||
      (!anyStatus && status != 400 && status != 422)) {
    return mapped;
  }
  final detail = serverDetailOf(e.response?.data);
  if (detail == null) return mapped;
  return ApiException(
    mapped.code,
    statusCode: mapped.statusCode,
    detail: detail,
    method: mapped.method,
    path: mapped.path,
  );
}

/// What the server wrote, out of a FastAPI error body.
///
/// A rule violation arrives as `{"detail": "..."}` and a schema violation as
/// `{"detail": [{"msg": "..."}, ...]}` — the password validator produces the
/// second. Public because a route can answer one status for two unrelated
/// reasons, and then the text is all that tells them apart.
String? serverDetailOf(Object? data) {
  if (data is! Map) return null;
  final detail = data['detail'];
  if (detail is String) return detail.isEmpty ? null : detail;
  if (detail is List) {
    final messages = [
      for (final item in detail)
        if (item is Map && item['msg'] is String)
          // Pydantic prefixes its own "Value error, " — noise for a reader.
          (item['msg'] as String).replaceFirst('Value error, ', ''),
    ];
    if (messages.isNotEmpty) return messages.join('\n');
  }
  return null;
}

/// What a proxy says when it refuses the client certificate. In TLS, the alert
/// it sends, as BoringSSL names it on receipt — so it is about our certificate,
/// never the server's (recorded against `openssl s_server -Verify`: TLS 1.3
/// without one gives `CERTIFICATE_REQUIRED`, an untrusted one `UNKNOWN_CA`).
/// TLS 1.2 without one gives only `HANDSHAKE_FAILURE`, which a cipher mismatch
/// gives too, so it is left a connection error. Over HTTP, nginx's own 400
/// pages for `ssl_verify_client on`.
const _clientCertAlerts = [
  'ALERT_CERTIFICATE_REQUIRED',
  'ALERT_UNKNOWN_CA',
  'ALERT_BAD_CERTIFICATE',
  'ALERT_CERTIFICATE_EXPIRED',
  'ALERT_CERTIFICATE_REVOKED',
  'ALERT_CERTIFICATE_UNKNOWN',
  'ALERT_UNSUPPORTED_CERTIFICATE',
];
const _nginxClientCertPages = [
  'No required SSL certificate was sent',
  'The SSL certificate error',
];

bool _clientCertRefused(DioException e) {
  final error = '${e.error}';
  if (_clientCertAlerts.any(error.contains)) return true;
  return isClientCertPage(e.response?.statusCode, e.response?.data);
}

/// Whether an answer is nginx's own page about a client certificate.
bool isClientCertPage(int? status, Object? body) =>
    status == 400 && body is String && _nginxClientCertPages.any(body.contains);

/// Maps [DioException] to a typed application exception.
AppApiException mapDioException(DioException e) {
  if (e.error is AppApiException) {
    return e.error! as AppApiException;
  }
  final method = e.requestOptions.method;
  // The same reduction `HttpProbe` records with: no host, no query, and no
  // segment the user named.
  final path = loggablePath(e.requestOptions.uri.path);
  final error = e.error;
  if (_clientCertRefused(e)) {
    return NetworkException(
      AppErrorCode.clientCertRefused,
      method: method,
      path: path,
    );
  }
  return switch (classifyDioException(e)) {
    DioFailure.unreachable => NetworkException(
      AppErrorCode.serverUnreachable,
      detail: e.message,
      method: method,
      path: path,
    ),
    DioFailure.unauthorized => AuthException(
      AppErrorCode.unauthorized,
      method: method,
      path: path,
    ),
    // The only party that knows *which* permission is missing is the server,
    // and it always says: "Missing required permissions: x" for a login, "API
    // key does not have 'y' permission" for a key. Dropping that left every
    // refusal looking identical, which from 1.2.6 also covers the
    // owner-narrowing refusals that are new to existing keys.
    DioFailure.forbidden => AuthException(
      AppErrorCode.forbidden,
      detail: serverDetailOf(e.response?.data),
      method: method,
      path: path,
    ),
    DioFailure.tooManyRequests => ApiException(
      AppErrorCode.tooManyAttempts,
      statusCode: 429,
      method: method,
      path: path,
    ),
    DioFailure.badResponse => ApiException(
      AppErrorCode.badResponse,
      statusCode: e.response?.statusCode,
      // A 400 is the server refusing on a rule, and its sentence is the only
      // thing that says which one (`AppApiExceptionL10n.localized` quotes it).
      detail: e.response?.statusCode == 400
          ? serverDetailOf(e.response?.data)
          : null,
      method: method,
      path: path,
    ),
    DioFailure.badCertificate => NetworkException(
      AppErrorCode.badCertificate,
      method: method,
      path: path,
      tlsFailure: classifyTlsFailure(
        error is HandshakeException ? error.osError?.message : null,
      ),
    ),
    // A cancel maps as it always has. The one caller that cancels, the printer
    // download job, reports it as a cancellation itself.
    DioFailure.cancelled || DioFailure.unknown => NetworkException(
      AppErrorCode.connectionError,
      detail: e.message,
      method: method,
      path: path,
    ),
  };
}
