import 'dart:async';

import 'package:app_gateway/app_gateway.dart';
import 'package:app_server/app_server.dart' show TransportTable;
import 'package:collection/collection.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/action_failure.dart';
import '../../core/api/api_exceptions.dart';
import '../../core/api/tls_failure.dart';
import '../../core/auth/auth_service.dart';
import '../../core/auth/oidc.dart';
import '../../core/auth/two_factor.dart';
import '../../core/app_context.dart';
import '../../core/diagnostics/auth_probe.dart';
import '../../core/models/current_user.dart';
import '../../core/settings/server_profile.dart';
import '../../providers.dart';
import 'local_address_screen.dart' show LocalAddress;

/// Validation/configuration errors from setup screen itself (distinct from
/// [AppApiException] from network layer). Translated in UI.
enum SetupErrorCode {
  missingUrl,
  missingApiKey,
  missingCredentials,
  missingTwoFactorCode,
  requiresServerSetup,

  /// The identity provider let the person in, and the server knows no such
  /// account.
  oidcNoAccount,

  /// Any other way a sign-in through the identity provider can fail.
  oidcFailed,

  /// The server would send the person back to `localhost`.
  oidcNoExternalUrl,
}

class SetupState {
  const SetupState({
    this.busy = false,
    this.error,
    this.probe,
    this.baseUrl,
    this.twoFactor,
    this.emailCodeSent = false,
    this.attempted,
    this.oidcProviders = const [],
    this.usedProvider,
    this.savedServer,
  });

  final bool busy;

  /// [SetupErrorCode] or [AppApiException]; translated on display.
  final Object? error;

  /// Auth mode probe result; null = URL not yet verified.
  final AuthProbeResult? probe;

  /// Normalized URL, set on successful probe.
  final String? baseUrl;

  /// Set when the password went through but the account wants a second factor.
  /// Non-null = the screen shows the code step instead of the login form.
  final TwoFactorChallenge? twoFactor;

  /// A code has been mailed for the current challenge — turns the send button
  /// into a resend and tells the user where to look.
  final bool emailCodeSent;

  /// The address a failed probe last tried, which is not the one typed when a
  /// saved gateway credential moved it to its own host.
  final String? attempted;

  /// The identity providers the server offers to sign in with.
  final List<OidcProvider> oidcProviders;

  /// The one of them last signed in with, for the error that names it.
  final OidcProvider? usedProvider;

  /// The id of the saved server the address turned out to be of: nothing is asked
  /// of it here, it can only be opened.
  final String? savedServer;

  /// Probe passed and server requires authentication.
  bool get needsAuth => probe?.authEnabled == true;

  SetupState copyWith({
    bool? busy,
    Object? error,
    AuthProbeResult? probe,
    String? baseUrl,
    TwoFactorChallenge? twoFactor,
    bool? emailCodeSent,
    OidcProvider? usedProvider,
    bool clearTwoFactor = false,
  }) => SetupState(
    attempted: attempted,
    oidcProviders: oidcProviders,
    usedProvider: usedProvider ?? this.usedProvider,
    busy: busy ?? this.busy,
    error: error,
    probe: probe ?? this.probe,
    baseUrl: baseUrl ?? this.baseUrl,
    twoFactor: clearTwoFactor ? null : twoFactor ?? this.twoFactor,
    emailCodeSent: clearTwoFactor ? false : emailCodeSent ?? this.emailCodeSent,
  );
}

final setupControllerProvider =
    NotifierProvider.autoDispose<SetupController, SetupState>(
      SetupController.new,
    );

/// Reads the certificate a server presented, for the sheet that explains a
/// refusal. A provider so a test never opens a socket to a made-up host.
final serverCertificateReaderProvider =
    Provider<Future<ServerCertificate?> Function(String host, int port)>(
      (_) => fetchServerCertificate,
    );

/// How long the controller leaves the code step up before declaring the
/// challenge stale. Overridden in tests to keep them off the clock.
final twoFactorLifetimeProvider = Provider<Duration>(
  (ref) => TwoFactorChallenge.lifetime,
);

class SetupController extends Notifier<SetupState> {
  /// Counts down the pre-auth token so an untouched code step gives way to the
  /// password form on its own, instead of waiting for the user to type a
  /// perfectly good code into a challenge the server forgot minutes ago.
  Timer? _twoFactorExpiry;

  /// What the optional step gave, saved with the server.
  LocalAddress? localAddress;

  /// Opened to add a server, as opposed to signing in again to the selected one.
  bool _adding = false;

  @override
  SetupState build() {
    _adding = ref.read(addingServerProvider);
    final adding = ref.read(addingServerProvider.notifier);
    ref.onDispose(() {
      _twoFactorExpiry?.cancel();
      // Nothing may be changed while this goes, and the app may be going with it.
      Future.microtask(
        () => adding.ref.mounted ? adding.cancel() : null,
      ).ignore();
    });
    return const SetupState();
  }

  /// Requests to [url] go with what its setup was given from here on. Another server
  /// than the selected one is one being added, whether or not it was said so.
  Future<void> _reach(String url) async {
    final tls = ref.read(tlsSlotsProvider.notifier);
    final selected = ref.read(serverProfileProvider);
    final adding = ref.read(addingServerProvider.notifier);
    if (selected != null &&
        ref.read(settingsRepositoryProvider).serverOn(url)?.server.id !=
            selected.id) {
      await adding.begin();
    } else if (!_adding && ref.read(addingServerProvider)) {
      // The address typed led to the selected server after all.
      await adding.cancel();
    }
    await tls.setUp(url);
  }

  /// The saved server at [url], unless it is the one being signed in to again.
  String? _savedAt(String url) {
    final selected = ref.read(serverProfileProvider)?.id;
    return ref
        .read(settingsRepositoryProvider)
        .loadServers()
        .firstWhereOrNull(
          (server) =>
              (_adding || server.id != selected) &&
              [server.baseUrl, ?server.localUrl].any((u) => _sameUrl(u, url)),
        )
        ?.id;
  }

  /// Two servers may share an origin, each under a path of its own.
  static bool _sameUrl(String a, String b) {
    final (one, other) = (Uri.parse(a), Uri.parse(b));
    String path(Uri url) => url.path.replaceFirst(RegExp(r'/+$'), '');
    return TransportTable.originOf(one) == TransportTable.originOf(other) &&
        path(one) == path(other);
  }

  GatewayCredential? get _gateway =>
      ref.read(addressTlsProvider(ref.read(setupTlsSlotProvider))).edge;

  /// (Re)starts the countdown — a fresh challenge, and every token the e-mail
  /// step swaps in, gets the full window.
  void _armTwoFactorExpiry() {
    _twoFactorExpiry?.cancel();
    _twoFactorExpiry = Timer(ref.read(twoFactorLifetimeProvider), () {
      if (state.twoFactor == null) return;
      AuthProbe.twoFactorLapsed();
      state = state.copyWith(
        clearTwoFactor: true,
        error: const AuthException(AppErrorCode.twoFactorChallengeExpired),
      );
    });
  }

  void _cancelTwoFactorExpiry() {
    _twoFactorExpiry?.cancel();
    _twoFactorExpiry = null;
  }

  /// Probe server auth mode. If auth disabled — immediately save profile
  /// (zero extra steps for simplest setup).
  Future<void> probe(String rawUrl) async {
    final url = ServerProfile.normalizeBaseUrl(rawUrl);
    if (url.isEmpty) {
      state = state.copyWith(error: SetupErrorCode.missingUrl);
      return;
    }
    if (_savedAt(DemoConfig.isDemoUrl(url) ? DemoConfig.canonical(url) : url)
        case final saved?) {
      state = SetupState(savedServer: saved);
      return;
    }
    // Demo mode (store review): recognized locally, no network probe.
    // Present the login form; credentials are validated in connectWith*.
    if (DemoConfig.isDemoUrl(url)) {
      final demo = DemoConfig.canonical(url);
      state = SetupState(
        probe: (
          authEnabled: true,
          requiresSetup: false,
          baseUrl: demo,
          flavor: null,
        ),
        baseUrl: demo,
      );
      return;
    }
    state = const SetupState(busy: true);
    try {
      await _reach(url);
      if (!ref.mounted) return;
      final probe = await ref.read(authServiceProvider).probeAuthStatus(url);
      AuthProbe.serverProbed(
        authEnabled: probe.authEnabled,
        requiresSetup: probe.requiresSetup,
      );
      if (!ref.mounted) return;
      // Only a server that has neither finished setup NOR got auth turned on is
      // genuinely unusable — that's also the sole case the web UI redirects to
      // /setup for. `requires_setup` alone stays true forever on installs whose
      // `setup_completed` row is missing (DB restored, pre-dates the key), and
      // there the wizard can't clear it: POST /auth/setup answers 403 once auth
      // is enabled. Blocking on it locked out working servers.
      if (probe.requiresSetup && !probe.authEnabled) {
        state = const SetupState(error: SetupErrorCode.requiresServerSetup);
        return;
      }
      // Adopt the URL actually reached (probe followed any http→https redirect),
      // so REST and WS share the same scheme — otherwise ws:// fails silently.
      final effectiveUrl = probe.baseUrl;
      if (effectiveUrl != url) {
        if (_savedAt(effectiveUrl) case final saved?) {
          state = SetupState(savedServer: saved);
          return;
        }
        await _reach(effectiveUrl);
      }
      if (!ref.mounted) return;
      if (!probe.authEnabled) {
        await _saveProfile(effectiveUrl, AuthMode.none, probed: probe);
        return;
      }
      final providers = await _offeredProviders(effectiveUrl);
      if (!ref.mounted) return;
      state = SetupState(
        probe: probe,
        baseUrl: effectiveUrl,
        oidcProviders: providers,
      );
    } on AppApiException catch (e) {
      final secured = _underCredential(url, e);
      if (secured != null && ref.mounted) return probe(secured);
      // A 200 the client could not parse (an HTML page) has no `http` error
      // record of its own; this is the only line that says the probe failed.
      recordActionFailure(
        e,
        action: 'setup.test_connection',
        shown: ref.mounted,
      );
      if (!ref.mounted) return;
      state = SetupState(error: e, attempted: url);
    } catch (_) {
      _release();
      rethrow;
    }
  }

  /// None when the gateway in front takes the header the session would go in, and
  /// none when they cannot be read: the other ways to sign in are still there.
  Future<List<OidcProvider>> _offeredProviders(String url) async {
    final gateway = _gateway;
    if (gateway != null &&
        gateway.takesAuthorization &&
        gateway.appliesTo(Uri.parse(url))) {
      return const [];
    }
    try {
      return await ref.read(authServiceProvider).oidcProviders(url);
    } on AppApiException {
      return const [];
    }
  }

  /// Where to sign in with [provider], or null when there is no such place; the
  /// screen then shows why.
  Future<Uri?> authorizeUrl(OidcProvider provider) async {
    final url = state.baseUrl;
    if (url == null || state.busy) return null;
    state = state.copyWith(busy: true, error: null, usedProvider: provider);
    try {
      final authorize = await ref
          .read(authServiceProvider)
          .oidcAuthorizeUrl(url, provider.id);
      if (!ref.mounted) return null;
      final lost = _leadsToLocalhost(authorize, url);
      state = state.copyWith(
        busy: false,
        error: lost ? SetupErrorCode.oidcNoExternalUrl : null,
      );
      return lost ? null : authorize;
    } on AppApiException catch (e) {
      _failed(e, action: 'setup.oidc_sign_in');
      return null;
    } catch (_) {
      _release();
      rethrow;
    }
  }

  /// What the server falls back to when nobody told it its own address: a page
  /// that is not on this phone.
  static bool _leadsToLocalhost(Uri authorize, String url) =>
      oidcReturnBase(authorize)?.host == 'localhost' &&
      Uri.parse(url).host != 'localhost';

  /// Where the window that passed the gateway in front of [rawUrl] goes on to
  /// sign in to the server itself: to its identity provider, when there is one to
  /// pick without asking. Null when that is left to the setup screen, a failure
  /// included. The session has to be kept first ([keepSession]).
  Future<Uri?> passedGateway(String rawUrl) async {
    final url = ServerProfile.normalizeBaseUrl(rawUrl);
    if (!ref.mounted) return null;
    final auth = ref.read(authServiceProvider);
    // The gateway may be at another address than the saved server whose sign-in is
    // renewed here, and that is no further server.
    if (ref.read(addingServerProvider) ||
        ref.read(serverProfileProvider) == null) {
      await _reach(url);
    }
    try {
      final probe = await auth.probeAuthStatus(url);
      if (!probe.authEnabled) return null;
      final providers = await auth.oidcProviders(probe.baseUrl);
      final provider =
          providers.firstWhereOrNull((p) => p.isAutologin) ??
          providers.singleOrNull;
      if (provider == null) return null;
      final authorize = await auth.oidcAuthorizeUrl(probe.baseUrl, provider.id);
      return _leadsToLocalhost(authorize, probe.baseUrl) ? null : authorize;
    } on AppApiException catch (e) {
      recordActionFailure(e, action: 'setup.oidc_sign_in', shown: false);
      return null;
    }
  }

  Future<void> keepSession(BrowserSession session) async {
    if (!ref.mounted) return;
    await ref
        .read(addressTlsProvider(ref.read(setupTlsSlotProvider)).notifier)
        .setEdge(session);
  }

  /// The end of a sign-in through the server's identity provider: what the
  /// server sent the window back with.
  Future<void> connectWithOidc(OidcReturn returned) async {
    final url = state.baseUrl;
    if (url == null || state.busy) return;
    state = state.copyWith(
      // The window that goes on by itself says not which provider it was.
      usedProvider:
          state.usedProvider ??
          state.oidcProviders.firstWhereOrNull((p) => p.isAutologin) ??
          state.oidcProviders.firstOrNull,
      error: null,
    );
    switch (returned) {
      case OidcReturnError(:final error):
        AuthProbe.oidcReturned(error: error);
        state = state.copyWith(
          error: error == 'no_linked_account'
              ? SetupErrorCode.oidcNoAccount
              : SetupErrorCode.oidcFailed,
        );
      case OidcReturnCode(:final code):
        AuthProbe.oidcReturned();
        state = state.copyWith(busy: true, error: null);
        try {
          final auth = ref.read(authServiceProvider);
          await _signIn(
            url,
            (id, left) async => _signedIn(
              url,
              await auth.exchangeOidcCode(url, code, serverId: id),
              left,
            ),
          );
        } on AppApiException catch (e) {
          recordActionFailure(
            e,
            action: 'setup.oidc_sign_in',
            shown: ref.mounted,
          );
          if (!ref.mounted) return;
          state = state.copyWith(
            busy: false,
            // A code that was used or has run out, not a password.
            error: e.code == AppErrorCode.unauthorized
                ? SetupErrorCode.oidcFailed
                : e,
          );
        } catch (_) {
          _release();
          rethrow;
        }
    }
  }

  /// [url] moved to `https` on the host the gateway guards, when the saved
  /// credential is for it and [url] did not carry it: a typed `http://` address
  /// (the default without a scheme) or an alias. Null otherwise, which includes
  /// the address this returned, so the probe is repeated once (#72).
  String? _underCredential(String url, AppApiException error) {
    if (!ref.mounted || error is! EdgeAccessException) return null;
    final typed = Uri.parse(url);
    final secured = typed.replace(
      scheme: 'https',
      host: error.host,
      port: error.httpsPort,
    );
    // A saved server is reached there with its own.
    if (ref.read(settingsRepositoryProvider).serverOn('$secured') != null) {
      return typed.isScheme('https') && typed.host == secured.host
          ? null
          : '$secured';
    }
    final access = _gateway;
    return access != null &&
            !access.appliesTo(typed) &&
            access.appliesTo(secured)
        ? '$secured'
        : null;
  }

  Future<void> connectWithApiKey(String apiKey) async {
    final url = state.baseUrl;
    if (url == null) return;
    if (apiKey.trim().isEmpty) {
      state = state.copyWith(error: SetupErrorCode.missingApiKey);
      return;
    }
    state = state.copyWith(busy: true, error: null);
    if (DemoConfig.isDemoUrl(url)) {
      // Demo accepts its password as an "API key" too, so the reviewer
      // succeeds regardless of which auth tab they pick.
      if (apiKey.trim() == DemoConfig.password) {
        await _saveDemoProfile(url);
        if (!ref.mounted) return;
      } else {
        _failed(
          const AuthException(AppErrorCode.apiKeyRejected),
          action: 'setup.connect_api_key',
        );
      }
      return;
    }
    try {
      final auth = ref.read(authServiceProvider);
      await _signIn(url, (id, left) async {
        await auth.verifyAndStoreApiKey(
          serverId: id,
          baseUrl: url,
          apiKey: apiKey.trim(),
        );
        if (!left()) await _saveProfile(url, AuthMode.apiKey);
      });
    } on AppApiException catch (e) {
      _failed(e, action: 'setup.connect_api_key');
    } catch (_) {
      _release();
      rethrow;
    }
  }

  Future<void> connectWithLogin({
    required String username,
    required String password,
    required bool remember,
  }) async {
    final url = state.baseUrl;
    if (url == null) return;
    if (username.isEmpty || password.isEmpty) {
      state = state.copyWith(error: SetupErrorCode.missingCredentials);
      return;
    }
    state = state.copyWith(busy: true, error: null);
    if (DemoConfig.isDemoUrl(url)) {
      if (username == DemoConfig.username && password == DemoConfig.password) {
        await _saveDemoProfile(url);
        if (!ref.mounted) return;
      } else {
        _failed(
          const AuthException(AppErrorCode.invalidCredentials),
          action: 'setup.connect_login',
        );
      }
      return;
    }
    try {
      final auth = ref.read(authServiceProvider);
      await _signIn(
        url,
        (id, left) async => _signedIn(
          url,
          await auth.login(
            serverId: id,
            baseUrl: url,
            username: username,
            password: password,
            remember: remember,
          ),
          left,
        ),
      );
    } on AppApiException catch (e) {
      _failed(e, action: 'setup.connect_login');
    } catch (_) {
      _release();
      rethrow;
    }
  }

  /// A sign-in the server accepted, by password or through its identity
  /// provider: done, or one more step.
  Future<void> _signedIn(
    String url,
    LoginResult result,
    bool Function() left,
  ) async {
    switch (result) {
      case LoginCompleted(:final user):
        if (!left()) await _saveProfile(url, AuthMode.jwt, user: user);
      case LoginNeedsTwoFactor(:final challenge):
        if (left()) return;
        state = state.copyWith(busy: false, twoFactor: challenge);
        _armTwoFactorExpiry();
        // An account whose only factor is e-mail has nothing to type until a
        // code has been mailed, so asking the user to press "send" first is a
        // step that can only go one way. With more than one method the choice
        // is theirs — mailing a code they weren't going to use would be spam
        // against a 3-per-15-minutes server limit.
        if (challenge.methods.singleOrNull == TwoFactorMethod.email) {
          await sendTwoFactorEmailCode();
        }
    }
  }

  /// Mails a fresh e-mail OTP for the pending challenge. Replaces the stored
  /// challenge: the server hands back a new pre-auth token and voids the old.
  Future<void> sendTwoFactorEmailCode() async {
    final url = state.baseUrl;
    final challenge = state.twoFactor;
    if (url == null || challenge == null) return;
    state = state.copyWith(busy: true, error: null);
    try {
      final refreshed = await ref
          .read(authServiceProvider)
          .sendEmailOtp(baseUrl: url, challenge: challenge);
      if (!ref.mounted) return;
      state = state.copyWith(
        busy: false,
        twoFactor: refreshed,
        emailCodeSent: true,
      );
      // The server issued a new token with it, so the clock starts over.
      _armTwoFactorExpiry();
    } on AppApiException catch (e) {
      _failed(e, action: 'setup.two_factor_send_email');
    } catch (_) {
      _release();
      rethrow;
    }
  }

  /// Second step: exchange the code for a session. A rejected code leaves the
  /// challenge in place (the server does not spend it), so the user just types
  /// the next one; an expired challenge drops back to the password form,
  /// because only a fresh login can mint another.
  Future<void> verifyTwoFactor({
    required TwoFactorMethod method,
    required String code,
  }) async {
    final url = state.baseUrl;
    final challenge = state.twoFactor;
    if (url == null || challenge == null) return;
    if (code.trim().isEmpty) {
      state = state.copyWith(error: SetupErrorCode.missingTwoFactorCode);
      return;
    }
    state = state.copyWith(busy: true, error: null);
    try {
      final auth = ref.read(authServiceProvider);
      await _signIn(url, (id, left) async {
        final completed = await auth.verifyTwoFactor(
          serverId: id,
          baseUrl: url,
          challenge: challenge,
          method: method,
          code: code,
        );
        if (left()) return;
        _cancelTwoFactorExpiry();
        await _saveProfile(url, AuthMode.jwt, user: completed.user);
      });
    } on AppApiException catch (e) {
      recordActionFailure(
        e,
        action: 'setup.two_factor_verify',
        shown: ref.mounted,
      );
      if (!ref.mounted) return;
      final expired = e.code == AppErrorCode.twoFactorChallengeExpired;
      if (expired) _cancelTwoFactorExpiry();
      state = state.copyWith(busy: false, error: e, clearTwoFactor: expired);
    } catch (_) {
      _release();
      rethrow;
    }
  }

  /// Every refusal after the probe: recorded with the control that met it,
  /// then shown — unless the screen is already gone.
  void _failed(AppApiException e, {required String action}) {
    recordActionFailure(e, action: action, shown: ref.mounted);
    if (!ref.mounted) return;
    state = state.copyWith(busy: false, error: e);
  }

  /// Lets go of the form after a fault that is not the server's refusal; the
  /// caller rethrows it into the report.
  void _release() {
    if (ref.mounted) state = state.copyWith(busy: false);
  }

  /// Back to the password form — "wrong account", or the authenticator is on
  /// the other phone.
  void cancelTwoFactor() {
    _cancelTwoFactorExpiry();
    state = state.copyWith(error: null, clearTwoFactor: true);
  }

  /// Runs a sign-in to the server at [url], whose secrets are stored under the id
  /// given to [run] before the profile moves. The person may leave meanwhile, which
  /// its second argument tells: nothing is saved then, and what was stored goes.
  Future<void> _signIn(
    String url,
    Future<void> Function(String id, bool Function() left) run,
  ) async {
    final profiles = ref.read(serverProfileProvider.notifier);
    final adding = ref.read(addingServerProvider);
    final id = await profiles.beginSignIn(url);
    try {
      await run(
        id,
        () => !ref.mounted || adding && !ref.read(addingServerProvider),
      );
    } finally {
      await profiles.endSignIn(id);
    }
  }

  /// Profile save switches router to dashboard (see routerProvider). The [user] the
  /// login answer already carried goes with it, so a sign-in needs no `GET /auth/me`
  /// of its own; a server that sent none leaves it to be fetched.
  /// The flavor the probe observed travels with the profile, so the first frame
  /// after sign-in already knows which capability profile applies. [probed] is
  /// passed where [state] has not yet been given the result.
  Future<void> _saveProfile(
    String url,
    AuthMode mode, {
    AuthProbeResult? probed,
    CurrentUser? user,
  }) async {
    // Read now: saving opens the dashboard, and this controller goes with the
    // setup screen.
    final profiles = ref.read(serverProfileProvider.notifier);
    final settings = ref.read(settingsRepositoryProvider);
    final local = localAddress;
    await profiles.save(
      ServerProfile(
        baseUrl: url,
        authMode: mode,
        flavor: (probed ?? state.probe)?.flavor,
      ),
      user: user,
    );
    if (local == null) return;
    await profiles.setAddresses(
      serverId: settings.serverIdFor(url),
      baseUrl: url,
      localUrl: local.url,
      homeNetworks: local.networks,
    );
  }

  /// Demo profile uses [AuthMode.none]: the fake backend needs no credentials,
  /// and this keeps token refresh / silent re-login machinery fully off.
  /// Demo mode in one call: the magic address, then its credentials.
  ///
  /// Here rather than in a screen because two of them want it and they want
  /// different amounts: the watch goes all the way, since nothing is typed
  /// there (Play's WO-P6), while the phone fills its fields first and leaves
  /// the last tap to a reviewer who is following written steps — so what the
  /// phone shows on screen still matches what Play Console told them to type.
  ///
  /// Failures land in [state] like any other sign-in; nothing here can reach
  /// the network, since [DemoConfig] is recognized before any request is made.
  Future<void> enterDemo() async {
    await probe(DemoConfig.baseUrl);
    await connectWithLogin(
      username: DemoConfig.username,
      password: DemoConfig.password,
      remember: true,
    );
  }

  /// The demo that [url] names: a Bambuddy, or a Printbuddy by its own address.
  Future<void> _saveDemoProfile(String url) => ref
      .read(serverProfileProvider.notifier)
      .save(
        ServerProfile(
          baseUrl: DemoConfig.canonical(url),
          authMode: AuthMode.none,
          label: DemoConfig.isPrintbuddyDemoUrl(url)
              ? 'Demo (Printbuddy)'
              : 'Demo',
        ),
      );
}
