import 'dart:async';

import 'package:app_util/app_util.dart';
import 'package:dio/dio.dart';

import '../api/api_exceptions.dart';
import '../api/capabilities/server_flavor.dart';
import '../api/capabilities/server_identity.dart';
import '../api/endpoints.dart';
import '../api/gateway_check.dart';
import '../diagnostics/auth_probe.dart';
import '../models/current_user.dart';
import '../settings/sign_in_reason.dart';
import 'credentials_store.dart';
import 'oidc.dart';
import 'two_factor.dart';

/// [baseUrl] is the URL actually *reached*, which differs from what the user
/// typed when the probe was redirected (`http://host` → `https://host`). The
/// caller persists this one, keeping REST and WS on the same scheme.
///
/// [flavor] is what the server *identified* itself as, or `null` when it did not
/// say (a gated or failing version route): nothing is then written to the profile.
typedef AuthProbeResult = ({
  bool authEnabled,
  bool requiresSetup,
  String baseUrl,
  ServerFlavor? flavor,
});

/// What the version route told the probe: the flavor, when it said one, and
/// whether it *answered* (which is what makes a later 401 on `/printers`
/// believable).
class _Identified {
  const _Identified(this.flavor, {required this.confirmed});

  final ServerFlavor? flavor;
  final bool confirmed;
}

/// Outcome of the password step. Sealed on purpose: a server with 2FA on
/// answers 200 without a token, and every caller that signs in has to say what
/// it does about that — the compiler asks rather than the user finding out.
sealed class LoginResult {
  const LoginResult();
}

/// Signed in: the JWT is already in the credentials store.
class LoginCompleted extends LoginResult {
  const LoginCompleted(this.token, {this.user});

  final String token;

  /// From the `user` object the login answer embeds (`LoginResponse.user`,
  /// `backend/app/schemas/auth.py::LoginResponse`). Null when the server sent
  /// none — the identity then has to come from `GET /auth/me`.
  final CurrentUser? user;
}

/// Password accepted, second factor pending. Nothing stored yet — see
/// [AuthService.verifyTwoFactor].
class LoginNeedsTwoFactor extends LoginResult {
  const LoginNeedsTwoFactor(this.challenge);

  final TwoFactorChallenge challenge;
}

/// The answer to a silent re-login came after its server was removed.
class _ServerLeft implements Exception {
  const _ServerLeft();
}

/// JWT login and auth mode detection. Uses bare Dio: login by definition goes
/// without headers, which is also what breaks the AuthService ↔ ApiClient
/// cycle.
class AuthService {
  AuthService({
    required Dio bareDio,
    required CredentialsVault credentials,
    this.onSignInRequired,
    this.isSaved,
  }) : _dio = bareDio,
       _vault = credentials;

  final Dio _dio;
  final CredentialsVault _vault;

  /// Called once when the remembered login can no longer restore a session on
  /// its own, so the app can tell the user why. See [_doSilentReLogin].
  final Future<void> Function(String serverId, SignInReason reason)?
  onSignInRequired;

  /// Whether this server is still a saved one, selected or not. Asked around a
  /// silent re-login, which may outlive its removal, and this service too.
  final Future<bool> Function(String serverId)? isSaved;

  /// Counts the sign-ins the user made. One ends every silent re-login under
  /// way, from before its first write: a store holds the new token for a moment
  /// beside the old login.
  int _signIns = 0;

  void _signingIn() {
    _signIns++;
    _pendingSilentReLogins.clear();
  }

  /// Whether what a re-login to [serverId] with [sent] learnt may still be
  /// stored. The login is compared too: the user may have signed out, or in
  /// under another account through another instance of this service.
  Future<bool> _stillWanted(
    String serverId,
    ({String username, String password}) sent,
    int signIns,
  ) async =>
      (await isSaved?.call(serverId) ?? true) &&
      await _vault.forServer(serverId).readRememberedLogin() == sent &&
      signIns == _signIns;

  /// Forgets a login the server will not renew, and says so unless the user has
  /// signed in again or left meanwhile: the warning is not tied to a login.
  Future<void> _giveUpLogin(
    String serverId,
    ({String username, String password}) sent,
    int signIns,
    SignInReason reason,
  ) async {
    if (!await _stillWanted(serverId, sent, signIns)) return;
    await _vault.forServer(serverId).clearRememberedLogin();
    if (signIns != _signIns || !(await isSaved?.call(serverId) ?? true)) {
      return;
    }
    await onSignInRequired?.call(serverId, reason);
  }

  /// `GET /auth/status`, falling back for servers old enough to 404 it: an
  /// unauthenticated `GET /printers` answering 200 means auth is disabled.
  Future<AuthProbeResult> probeAuthStatus(String baseUrl) async {
    final identity = await _readIdentity(baseUrl);
    try {
      final res = await _dio.get<Object?>('$baseUrl${Endpoints.authStatus}');
      final body = res.data;
      // The key is what separates the contract's answer from any other JSON
      // object at this address.
      if (body is! Map || body['auth_enabled'] is! bool) {
        throw _notBambuddy(Endpoints.authStatus);
      }
      return (
        authEnabled: body['auth_enabled'] == true,
        requiresSetup: body['requires_setup'] == true,
        baseUrl: baseUrlFromReached(
          res.realUri,
          requested: baseUrl,
          endpointSuffix: Endpoints.authStatus,
        ),
        flavor: identity.flavor,
      );
    } on DioException catch (e) {
      if (e.response?.statusCode == 404) {
        return _probeViaPrinters(baseUrl, identity: identity);
      }
      throw mapDioException(e);
    }
  }

  /// A 401 here is only bambuddy's when the version route said so: a router
  /// behind Basic Auth 404s the other two and refuses this one the same way.
  Future<AuthProbeResult> _probeViaPrinters(
    String baseUrl, {
    required _Identified identity,
  }) async {
    try {
      final res = await _dio.get<dynamic>('$baseUrl${Endpoints.printers}');
      if (res.data is! List) throw _notBambuddy(Endpoints.printers);
      return (
        authEnabled: false,
        requiresSetup: false,
        baseUrl: baseUrlFromReached(
          res.realUri,
          requested: baseUrl,
          endpointSuffix: Endpoints.printers,
        ),
        flavor: identity.flavor,
      );
    } on DioException catch (e) {
      final code = e.response?.statusCode;
      if (code == 401 || code == 403) {
        if (!identity.confirmed) throw _notBambuddy(Endpoints.printers);
        return (
          authEnabled: true,
          requiresSetup: false,
          baseUrl: baseUrlFromReached(
            e.response?.realUri,
            requested: baseUrl,
            endpointSuffix: Endpoints.printers,
          ),
          flavor: identity.flavor,
        );
      }
      throw mapDioException(e);
    }
  }

  /// Anything else answering JSON at this address (another service, or the
  /// catch-all's `{"error": "Frontend not built"}` behind a pasted path) would
  /// otherwise read as a server without sign-in, so a 200 has to be shaped like
  /// the contract's answer ([ServerIdentity.tryParse]) — by structure, never by
  /// the name of the repo, which is whatever a fork's maintainer chose.
  ///
  /// Only a 200 is a verdict. A 404 is a build before 2025-12-01, which is a
  /// Bambuddy; any other status (a proxy gating the route) says nothing and
  /// leaves the decision to the probe, a gateway's refusal included: a proxy may
  /// guard this route alone, and one that guards them all refuses the probe too.
  /// No answer at all is thrown here, so an unreachable host does not time out
  /// twice.
  Future<_Identified> _readIdentity(String baseUrl) async {
    final Object? body;
    try {
      body = (await _dio.get<Object?>(
        '$baseUrl${Endpoints.updatesVersion}',
      )).data;
    } on DioException catch (e) {
      final status = e.response?.statusCode;
      if (status == 404) {
        return const _Identified(ServerFlavor.bambuddy, confirmed: false);
      }
      if (e.response != null || e.error is EdgeAccessException) {
        return const _Identified(null, confirmed: false);
      }
      throw mapDioException(e);
    }
    final identity = ServerIdentity.tryParse(body);
    if (identity == null) throw _notBambuddy(Endpoints.updatesVersion);
    return _Identified(identity.flavor, confirmed: true);
  }

  static ApiException _notBambuddy(String path) =>
      ApiException(AppErrorCode.notBambuddy, method: 'GET', path: path);

  /// Stores the JWT on success, plus username and password when [remember] is
  /// set — that pair is what [silentReLogin] runs on. Without [remember] a pair
  /// saved by an earlier sign-in is dropped: it may belong to another account
  /// or another server, and silent re-login would replay it there. A
  /// `requires_2fa` answer stores nothing and comes back as
  /// [LoginNeedsTwoFactor].
  ///
  /// The secrets are stored under [serverId], here as in every other sign-in:
  /// the app may still be on another server, whose client must not read them.
  Future<LoginResult> login({
    required String serverId,
    required String baseUrl,
    required String username,
    required String password,
    bool remember = false,
  }) => _login(serverId, baseUrl, username, password, remember: remember);

  /// [remember] `null` leaves the saved pair as it is — the silent renewal,
  /// which runs on that very pair and would otherwise rewrite the keystore on
  /// every expiry.
  Future<LoginResult> _login(
    String serverId,
    String baseUrl,
    String username,
    String password, {
    required bool? remember,
  }) async {
    final signIns = _signIns;
    final Response<Object?> res;
    try {
      res = await _dio.post<Object?>(
        '$baseUrl${Endpoints.authLogin}',
        data: {'username': username, 'password': password},
      );
    } on DioException catch (e) {
      // Only in bambuddy's own words: this code wipes the saved password, and a
      // gateway that guards the login alone passes for the server elsewhere.
      // What it was judged to be outranks how it is worded.
      if (e.error is! AppApiException &&
          e.response?.statusCode == 401 &&
          isServerAnswer(e.response?.data)) {
        throw const AuthException(AppErrorCode.invalidCredentials);
      }
      throw mapDioException(e);
    }

    if (remember == null &&
        !await _stillWanted(serverId, (
          username: username,
          password: password,
        ), signIns)) {
      throw const _ServerLeft();
    }
    return _completeLogin(
      serverId,
      res,
      remember: remember,
      username: username,
      password: password,
    );
  }

  /// What `POST /auth/login` and `/auth/oidc/exchange` answer alike.
  Future<LoginResult> _completeLogin(
    String serverId,
    Response<Object?> res, {
    required bool? remember,
    String? username,
    String? password,
  }) async {
    final body = res.data;
    if (body is! Map<String, dynamic>) {
      throw const ApiException(AppErrorCode.malformedResponse);
    }
    if (body['requires_2fa'] == true) {
      // Checked before `access_token`: a server that sent both has not
      // completed a login, whatever the token looks like.
      final challenge = TwoFactorChallenge.tryParse(
        body,
        setCookie: res.headers.map['set-cookie'] ?? const [],
      );
      if (challenge == null) {
        // 2FA demanded with nothing to answer it with.
        throw const ApiException(AppErrorCode.malformedResponse);
      }
      AuthProbe.twoFactorRequired(challenge);
      return LoginNeedsTwoFactor(challenge);
    }
    final token = body['access_token'];
    if (token is! String || token.isEmpty) {
      throw const ApiException(AppErrorCode.malformedResponse);
    }

    if (remember != null) _signingIn();
    final credentials = _vault.forServer(serverId);
    await credentials.writeJwt(token);
    switch (remember) {
      case true:
        await credentials.writeRememberedLogin(username!, password!);
      case false:
        await credentials.clearRememberedLogin();
      case null:
        // Removed between the question and the write.
        if (!(await isSaved?.call(serverId) ?? true)) {
          await credentials.clearAll();
          throw const _ServerLeft();
        }
    }
    return LoginCompleted(token, user: _userOrNull(body['user']));
  }

  /// An answer without a user is still a completed login, so this never throws.
  static CurrentUser? _userOrNull(Object? value) =>
      value is Map<String, dynamic> ? CurrentUser.fromJson(value) : null;

  /// Answers with the challenge to use from here on: the server consumes the
  /// token it was given and issues a fresh one, so keeping the old one
  /// guarantees a 401 at verification. A failed send rolls back, leaving the
  /// passed-in challenge good for a retry.
  Future<TwoFactorChallenge> sendEmailOtp({
    required String baseUrl,
    required TwoFactorChallenge challenge,
  }) async {
    final Response<Map<String, dynamic>> res;
    try {
      res = await _dio.post<Map<String, dynamic>>(
        '$baseUrl${Endpoints.authTwoFactorEmailSend}',
        data: {'pre_auth_token': challenge.preAuthToken},
        options: Options(headers: challenge.cookieHeader),
      );
    } on DioException catch (e) {
      final status = e.response?.statusCode;
      AuthProbe.emailCodeSent(ok: false, status: status);
      throw _twoFactorError(e, method: null);
    }
    AuthProbe.emailCodeSent(ok: true, status: res.statusCode);
    final fresh = res.data?['pre_auth_token'];
    // A 200 without a fresh token means the old one was never consumed — the
    // server only re-issues after consuming — so carrying it forward is the
    // recovery, not a guess.
    return fresh is String && fresh.isNotEmpty
        ? challenge.withToken(fresh)
        : challenge;
  }

  /// Exchanges the challenge plus a code for the JWT, stored as [login] would.
  ///
  /// Deliberately has no "remember me": a saved password cannot renew a 2FA
  /// session on its own, and a stored secret that buys nothing is pure
  /// liability.
  Future<LoginCompleted> verifyTwoFactor({
    required String serverId,
    required String baseUrl,
    required TwoFactorChallenge challenge,
    required TwoFactorMethod method,
    required String code,
  }) async {
    final Response<Map<String, dynamic>> res;
    try {
      res = await _dio.post<Map<String, dynamic>>(
        '$baseUrl${Endpoints.authTwoFactorVerify}',
        data: {
          'pre_auth_token': challenge.preAuthToken,
          // The server normalises to upper case and rejects surrounding space
          // with a 422; both are one keyboard slip away on a backup code.
          'code': code.trim().toUpperCase(),
          'method': method.name,
        },
        options: Options(headers: challenge.cookieHeader),
      );
    } on DioException catch (e) {
      throw _twoFactorError(e, method: method);
    }

    final token = res.data?['access_token'];
    if (token is! String || token.isEmpty) {
      AuthProbe.twoFactorVerified(
        method,
        failure: TwoFactorFailure.server,
        status: res.statusCode,
      );
      throw const ApiException(AppErrorCode.malformedResponse);
    }
    AuthProbe.twoFactorVerified(method);
    _signingIn();
    final credentials = _vault.forServer(serverId);
    await credentials.writeJwt(token);
    // Same reason as a login without "remember me": an older pair would be
    // replayed against this session.
    await credentials.clearRememberedLogin();
    // `TwoFAVerifyResponse` carries the same `user` as the one-step login
    // (`backend/app/schemas/auth.py::TwoFAVerifyRequest`), so this costs no
    // `GET /auth/me`.
    return LoginCompleted(token, user: _userOrNull(res.data?['user']));
  }

  /// Maps a failed `/2fa/*` call and records it. [method] is null for the
  /// e-mail send, which verifies nothing and so writes no verify record.
  AppApiException _twoFactorError(
    DioException e, {
    required TwoFactorMethod? method,
  }) {
    final status = e.response?.statusCode;
    final failure = switch (status) {
      401 =>
        _challengeGone(e.response?.data)
            ? TwoFactorFailure.challenge
            : TwoFactorFailure.code,
      429 => TwoFactorFailure.rateLimit,
      400 => TwoFactorFailure.method,
      _ => TwoFactorFailure.server,
    };
    if (method != null) {
      AuthProbe.twoFactorVerified(method, failure: failure, status: status);
    }
    return switch (failure) {
      TwoFactorFailure.code => const AuthException(
        AppErrorCode.twoFactorCodeRejected,
      ),
      TwoFactorFailure.challenge => const AuthException(
        AppErrorCode.twoFactorChallengeExpired,
      ),
      TwoFactorFailure.rateLimit => const ApiException(
        AppErrorCode.tooManyAttempts,
        statusCode: 429,
      ),
      TwoFactorFailure.method => AuthException(
        // The e-mail path's own 400 is "no address on the account"; either
        // way this method cannot be used and another one has to be picked.
        method == null
            ? AppErrorCode.twoFactorEmailUnavailable
            : AppErrorCode.twoFactorMethodUnavailable,
      ),
      TwoFactorFailure.server =>
        method == null && status != null && status >= 500
            // `email/send` answers 500 when the server has no SMTP configured —
            // a setup problem the user can only route around by using another
            // method, not a transient server fault.
            ? const ApiException(AppErrorCode.twoFactorEmailUnavailable)
            : mapDioException(e),
    };
  }

  /// Whether a 401 blames the pre-auth token rather than the code — opposite
  /// next steps, start over from the password or just retype. The server says
  /// "Invalid or expired pre-auth token" for the first and names the factor
  /// ("Invalid TOTP code", "Invalid backup code") for the second.
  static bool _challengeGone(Object? body) {
    final detail = body is Map ? body['detail'] : null;
    return detail is String && detail.toLowerCase().contains('pre-auth');
  }

  /// Proves the key on a `GET /printers` before storing it, so a typo surfaces
  /// in the form rather than as a dead app.
  Future<void> verifyAndStoreApiKey({
    required String serverId,
    required String baseUrl,
    required String apiKey,
  }) async {
    try {
      await _dio.get<dynamic>(
        '$baseUrl${Endpoints.printers}',
        options: Options(headers: {'X-API-Key': apiKey}),
      );
    } on DioException catch (e) {
      // Only a 401 means the key itself is not accepted. A 403 is a key the
      // server recognises and then refuses this route to — too few scopes,
      // an owner without `printers:read` (1.2.6+), an owner whose account is
      // gone — and "API key rejected" would send the user hunting for a typo
      // that isn't there. The mapped error carries the server's reason.
      if (e.response?.statusCode == 401) {
        throw const AuthException(AppErrorCode.apiKeyRejected);
      }
      throw mapDioException(e);
    }
    _signingIn();
    final credentials = _vault.forServer(serverId);
    await credentials.writeApiKey(apiKey);
    await credentials.clearRememberedLogin();
  }

  /// The providers to offer. Empty for a server without OIDC: the route is
  /// public, so there a 404, or bambuddy's own 401 from the auth middleware,
  /// means it does not exist.
  Future<List<OidcProvider>> oidcProviders(String baseUrl) async {
    final Object? body;
    try {
      body = (await _dio.get<Object?>('$baseUrl$oidcProvidersPath')).data;
    } on DioException catch (e) {
      final status = e.response?.statusCode;
      if (e.error is! AppApiException &&
          (status == 404 ||
              status == 401 && isServerAnswer(e.response?.data))) {
        return const [];
      }
      throw mapDioException(e);
    }
    return [
      if (body is List)
        for (final entry in body) ?OidcProvider.tryParse(entry),
    ];
  }

  /// Where to send the browser to sign in with [providerId]. A server on https
  /// has its provider there too: the password is typed at that address.
  Future<Uri> oidcAuthorizeUrl(String baseUrl, int providerId) async {
    final path = oidcAuthorizePath(providerId);
    final Object? body;
    try {
      body = (await _dio.get<Object?>('$baseUrl$path')).data;
    } on DioException catch (e) {
      throw mapDioException(e);
    }
    final raw = body is Map ? body['auth_url'] : null;
    final url = raw is String ? Uri.tryParse(raw) : null;
    if (url == null ||
        !(url.isScheme('https') ||
            url.isScheme('http') && Uri.parse(baseUrl).isScheme('http')) ||
        url.host.isEmpty) {
      throw ApiException(
        AppErrorCode.malformedResponse,
        method: 'GET',
        path: path,
      );
    }
    return url;
  }

  /// Trades the code of an [OidcReturnCode] for a session, as [login] does but
  /// with no password to keep: a saved one belongs to an earlier sign-in, and
  /// silent re-login would replay it under this identity. A 401 (code used or
  /// expired) is [AppErrorCode.unauthorized].
  Future<LoginResult> exchangeOidcCode(
    String baseUrl,
    String code, {
    required String serverId,
  }) async {
    final Response<Object?> res;
    try {
      res = await _dio.post<Object?>(
        '$baseUrl$oidcExchangePath',
        data: {'oidc_token': code},
      );
    } on DioException catch (e) {
      throw mapDioException(e);
    }
    return _completeLogin(serverId, res, remember: false);
  }

  /// The attempt in flight, by server: a token is good on the one it came from.
  final _pendingSilentReLogins = <String, Future<String?>>{};

  /// `null` when nothing was saved or the login failed; the UI then routes to
  /// settings rather than crashing.
  ///
  /// Memoized because `AuthInterceptor`, `WsClient` and
  /// `ProactiveTokenRefresher` all reach for this in the same window when a JWT
  /// expires. Uncoordinated that is N parallel logins, and a server which
  /// invalidates the previous JWT on each one turns the retried request's
  /// second 401 into a spurious logout. Cleared once the attempt settles, so
  /// the next expiry still gets a fresh login.
  Future<String?> silentReLogin(String baseUrl, {required String serverId}) {
    final pending = _pendingSilentReLogins[serverId];
    if (pending != null) return pending;
    late final Future<String?> attempt;
    // The latch is cleared inside the attempt, in a `finally`, rather than by a
    // listener on its future: a listener (`whenComplete`, or `then` with an
    // `onError`) either passes the error on to a future nobody holds, reporting
    // a failed keystore write twice, or marks the attempt as handled, so a
    // caller that never awaits it would no longer see the error at all.
    Future<String?> run() async {
      try {
        return await _doSilentReLogin(serverId, baseUrl);
      } finally {
        if (identical(_pendingSilentReLogins[serverId], attempt)) {
          unawaited(_pendingSilentReLogins.remove(serverId));
        }
      }
    }

    attempt = run();
    _pendingSilentReLogins[serverId] = attempt;
    return attempt;
  }

  Future<String?> _doSilentReLogin(String serverId, String baseUrl) async {
    final signIns = _signIns;
    final saved = await _vault.forServer(serverId).readRememberedLogin();
    if (saved == null || !await _stillWanted(serverId, saved, signIns)) {
      return null;
    }
    try {
      final result = await _login(
        serverId,
        baseUrl,
        saved.username,
        saved.password,
        remember: null,
      );
      switch (result) {
        case LoginCompleted(:final token):
          return token;
        case LoginNeedsTwoFactor():
          // The password is still right, but this runs in an interceptor or a
          // background timer and there is nobody to type a code. Handled like a
          // rejected password for the same reason: every later 401 would repeat
          // a login that cannot finish, against the budget quoted below.
          AuthProbe.twoFactorBlockedSilentLogin();
          await _giveUpLogin(
            serverId,
            saved,
            signIns,
            SignInReason.twoFactorRequired,
          );
          return null;
      }
    } on _ServerLeft {
      return null;
    } on EdgeAccessException {
      // The login gateway answered, not bambuddy: it says nothing about the password,
      // and a caller that is told "no token" without why reports the server as
      // unreachable. Let out; every caller already treats a throw here as "no
      // token, nothing learned about the credentials".
      rethrow;
    } on AppApiException catch (e) {
      // A 401 is the server's final word, and keeping the credentials would
      // replay the rejected password on every 401 the app meets. The server
      // counts those: 10 per username, 20 per IP in 15 minutes — and behind a
      // reverse proxy that IP bucket is the proxy's, shared with the web UI, so
      // one phone with a stale password can lock the whole install out.
      // Anything else (429, 5xx, no network) says nothing about the password.
      if (e.code == AppErrorCode.invalidCredentials) {
        await _giveUpLogin(
          serverId,
          saved,
          signIns,
          SignInReason.credentialsRejected,
        );
      }
      return null;
    }
  }
}
