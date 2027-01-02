import 'package:app_diagnostics/app_diagnostics.dart';
import 'package:app_gateway/app_gateway.dart';
import 'package:app_server/app_server.dart';
import 'package:app_usage/app_usage.dart' show UsageActionTracker, UsageStats;
import 'package:app_util/app_util.dart';
import 'package:dio/dio.dart';

import '../auth/auth_headers.dart';
import '../auth/credentials_store.dart';
import '../demo/demo_backend.dart';
import '../demo/demo_upload_adapter.dart';
import '../diagnostics/report_config.dart';
import '../network/server_address.dart';
import '../settings/server_profile.dart';
import '../usage/usage_stats.dart';
import 'api_exceptions.dart';
import 'gateway_check.dart';

/// Bare Dio for calls without auth (login, auth/status probe) and as the base
/// for [ApiClient]. Single place for timeouts.
///
/// [HttpProbe] goes on here rather than in [ApiClient] so the calls made before
/// there is a client — login, the auth/status probe — are logged too. First in
/// the chain, so its duration covers reading the credentials in
/// [AuthInterceptor] and it sees a 401 before the retry hides it.
///
/// [counts] says whether a request says anything about the address in use; null
/// is every one.
Dio createBareDio({
  GatewayCheck? check,
  bool Function(RequestOptions request)? counts,
}) {
  // Does not touch [ServerReachability]: a notification button tapped with the
  // app open builds clients here too, and that is no new server. The profile
  // notifier forgets it when the server changes.
  final dio =
      Dio(
          BaseOptions(
            connectTimeout: const Duration(seconds: 8),
            receiveTimeout: const Duration(seconds: 15),
            sendTimeout: const Duration(seconds: 15),
          ),
        )
        ..interceptors.add(HttpProbe(config: bambuddyHttpProbe))
        // After the probe, so the log keeps the whole exchange, and on the bare Dio
        // so the login and the auth probe answer for reachability too.
        ..interceptors.add(_AddressReachability(counts))
        // After the probes, so an answer that is a gateway's is still logged and
        // still counts as the server being reachable.
        ..interceptors.add(
          GatewayProbe(
            check: check ?? gatewayCheck,
            // By the request's own address, so a server being set up is not
            // judged by the saved one. The configured address only helps where
            // a path is outside the API's prefix.
            serverOf: (request) =>
                serverOf(request.uri) ?? _configuredServer(request),
            errorFor: edgeAccessError,
            noAnswerFor: gatewayNoAnswerError,
          ),
        );
  // Only where `main` ran: another isolate has no reporter and counts nothing.
  final usage = UsageStats.reporter;
  if (usage != null) {
    dio.interceptors.add(
      UsageActionTracker(
        usage,
        ignore: usageIgnoredPaths,
        valueAfter: usageValueWords,
      ),
    );
  }
  return dio;
}

/// [ReachabilityProbe] for the address in use alone: a request that left for the
/// other one before a switch ends long after it, and says nothing about this one.
class _AddressReachability extends ReachabilityProbe {
  _AddressReachability(this._counts) : super(ServerReachability.instance);

  final bool Function(RequestOptions request)? _counts;

  @override
  void onResponse(
    Response<dynamic> response,
    ResponseInterceptorHandler handler,
  ) => _counts?.call(response.requestOptions) ?? true
      ? super.onResponse(response, handler)
      : handler.next(response);

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) =>
      _counts?.call(err.requestOptions) ?? true
      ? super.onError(err, handler)
      : handler.next(err);
}

Uri? _configuredServer(RequestOptions request) {
  final base = Uri.tryParse(request.baseUrl);
  if (base == null || base.host.isEmpty) return null;
  return request.uri.host == base.host && request.uri.port == base.port
      ? base
      : null;
}

/// Authenticated HTTP client for a single [ServerProfile]. With a [selector] every
/// request goes to the address in use as it leaves, so one client serves both
/// addresses. [inUse] says whether the app is on this server, as only then its
/// answers say whether the app's server can be reached.
class ApiClient {
  ApiClient({
    required ServerProfile profile,
    required CredentialsVault credentials,
    Future<String?> Function()? refreshAuth,
    this.selector,
    bool Function()? inUse,
    Dio? dio,
  }) : dio =
           dio ??
           (selector == null
               ? createBareDio()
               : createBareDio(
                   check: gatewayCheckAt(() => selector.url),
                   counts: (request) =>
                       request.baseUrl == selector.current.url &&
                       (inUse?.call() ?? true),
                 )) {
    this.dio.options.baseUrl = profile.baseUrl;
    final selector = this.selector;
    if (selector != null) {
      this.dio.interceptors.insert(0, _AddressFirst(selector));
    }
    // Demo profile: serve everything from the in-process fake server. Doing it
    // here covers every ApiClient construction site (providers, background
    // isolate, wear transport) with a single branch.
    if (profile.isDemo) {
      this.dio.httpClientAdapter = DemoUploadAdapter(
        DemoBackend.instance,
        flavor: profile.effectiveFlavor,
      );
    }
    this.dio.interceptors.add(
      AuthInterceptor(
        authMode: profile.authMode,
        credentials: credentials.forServer(profile.id),
        refreshAuth: refreshAuth,
        retryDio: this.dio,
      ),
    );
    // Last: reading the credentials takes time, and the phone may have left the
    // network meanwhile.
    if (selector != null) {
      this.dio.interceptors.add(AddressInterceptor(this.dio, selector));
    }
  }

  final Dio dio;

  /// Whoever made it disposes of it.
  final AddressSelector? selector;
}

/// The address before every other interceptor, which [AddressInterceptor] then
/// confirms as the request leaves: [GatewayProbe] notes here which credential the
/// request goes with, and by the address it reads.
class _AddressFirst extends Interceptor {
  _AddressFirst(this._selector);

  final AddressSelector _selector;

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    options.baseUrl = await _selector.settledUrl();
    handler.next(options);
  }
}

/// Adds auth headers per [AuthMode] and handles 401 for JWT
/// (silent re-login → single retry).
class AuthInterceptor extends Interceptor {
  AuthInterceptor({
    required this.authMode,
    required this.credentials,
    required this.retryDio,
    this.refreshAuth,
  });

  static const _retriedFlag = 'authRetried';

  final AuthMode authMode;
  final CredentialsStore credentials;

  /// Attempt to recover a valid JWT (silent re-login). `null` = not possible.
  final Future<String?> Function()? refreshAuth;

  /// Dio used to retry request after token refresh.
  final Dio retryDio;

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    // A retry already carries the token [refreshAuth] returned; reading the
    // store again would put back whatever it holds, which is the same token
    // only when the refresh stored it before answering.
    if (options.extra[_retriedFlag] != true) {
      options.headers.addAll(await authHeaders(authMode, credentials));
    }
    handler.next(options);
  }

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    final is401 = err.response?.statusCode == 401;
    final alreadyRetried = err.requestOptions.extra[_retriedFlag] == true;

    if (is401 &&
        authMode == AuthMode.jwt &&
        refreshAuth != null &&
        !alreadyRetried) {
      // A throw here is the re-login meeting the gateway, not a wrong password
      // (`AuthService.silentReLogin` lets that one out); Dio passes it on as the
      // request's error, which is what the saved login below must not hide.
      final newToken = await refreshAuth!();
      if (newToken != null) {
        final opts = err.requestOptions
          ..headers['Authorization'] = 'Bearer $newToken'
          ..extra[_retriedFlag] = true;
        // Dio sends a FormData once and the first attempt already did; without
        // a copy the retry of an upload dies on "already been finalized" after
        // the re-login has succeeded.
        final body = opts.data;
        if (body is FormData) opts.data = body.clone();
        try {
          handler.resolve(await retryDio.fetch<dynamic>(opts));
        } on DioException catch (retryErr) {
          handler.next(retryErr);
        }
        return;
      }
      // `silentReLogin` forgets the saved login only on a refused password or
      // a 2FA demand, so a login still saved means the attempt failed for
      // another reason (429, 5xx, no network). Passing the 401 on would end a
      // session that has not ended: the dashboard sends a 401 to /setup.
      if (await credentials.readRememberedLogin() != null) {
        final refused = mapDioException(err);
        handler.next(
          err.copyWith(
            error: NetworkException(
              AppErrorCode.serverUnreachable,
              method: refused.method,
              path: refused.path,
            ),
          ),
        );
        return;
      }
    }
    handler.next(err);
  }
}
