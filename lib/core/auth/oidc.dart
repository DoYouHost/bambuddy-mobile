/// Sign-in through bambuddy's own OIDC: the wire models and the pure reading of
/// the URLs involved. Server side is `backend/app/api/routes/mfa.py`.
library;

import '../api/endpoints.dart';

const oidcProvidersPath = '${Endpoints.apiPrefix}/auth/oidc/providers';
const oidcExchangePath = '${Endpoints.apiPrefix}/auth/oidc/exchange';
const _oidcCallbackPath = '${Endpoints.apiPrefix}/auth/oidc/callback';

String oidcAuthorizePath(int providerId) =>
    '${Endpoints.apiPrefix}/auth/oidc/authorize/$providerId';

/// One entry of the public provider list, which carries enabled ones only.
class OidcProvider {
  const OidcProvider({
    required this.id,
    required this.name,
    this.hasIcon = false,
    this.isAutologin = false,
  });

  /// `null` for an entry there is no button to make of.
  static OidcProvider? tryParse(Object? json) {
    if (json is! Map) return null;
    final id = json['id'];
    final name = json['name'];
    if (id is! int || name is! String || name.isEmpty) return null;
    return OidcProvider(
      id: id,
      name: name,
      hasIcon: json['has_icon'] == true,
      isAutologin: json['is_autologin'] == true,
    );
  }

  final int id;
  final String name;
  final bool hasIcon;
  final bool isAutologin;
}

/// What the server sent the browser back with.
sealed class OidcReturn {
  const OidcReturn();
}

/// Single use, two minutes; traded by `AuthService.exchangeOidcCode`.
class OidcReturnCode extends OidcReturn {
  const OidcReturnCode(this.code);

  final String code;
}

/// [error] is the server's error code (`no_linked_account`, …). Part of it can
/// come from the identity provider, so it is never shown as it stands.
class OidcReturnError extends OidcReturn {
  const OidcReturnError(this.error);

  final String error;
}

/// Reads a navigation the way the web's login page does (`LoginPage.tsx`):
/// `/login#oidc_token=…` or `?oidc_error=…`, the error winning. The server may
/// sit under a path of its own, so only the end of the path is compared.
///
/// Says nothing about *whose* URL this is: the caller checks the host.
OidcReturn? oidcReturnOf(Uri url) {
  if (!url.isScheme('http') && !url.isScheme('https')) return null;
  final path = url.path.toLowerCase();
  final atLogin = path.endsWith('/login') || path.endsWith('/login/');
  // The error is redirected to `/`, the code to `/login`.
  if (!atLogin && path.isNotEmpty && !path.endsWith('/')) return null;

  final error = _queryValue(url.query, 'oidc_error');
  if (error != null && error.isNotEmpty) return OidcReturnError(error);

  // The rest of the fragment as it stands, undecoded: what the web sends.
  const prefix = 'oidc_token=';
  if (!atLogin || !url.fragment.startsWith(prefix)) return null;
  final code = url.fragment.substring(prefix.length);
  return code.isEmpty ? null : OidcReturnCode(code);
}

/// The first value, as `URLSearchParams.get`. By hand because
/// `Uri.queryParameters` takes the last and throws on bytes that are not UTF-8.
String? _queryValue(String query, String name) {
  for (final pair in query.split('&')) {
    final eq = pair.indexOf('=');
    if ((eq < 0 ? pair : pair.substring(0, eq)) != name) continue;
    final raw = eq < 0 ? '' : pair.substring(eq + 1);
    try {
      return Uri.decodeQueryComponent(raw);
    } on Object {
      return raw;
    }
  }
  return null;
}

/// The address the server will send the browser back to, read from the
/// `redirect_uri` inside `auth_url`: its `external_url` setting, which may be
/// unset (`http://localhost:5173` then) or name another address than the app's.
/// `null` when `auth_url` does not tell.
Uri? oidcReturnBase(Uri authUrl) {
  final raw = _queryValue(authUrl.query, 'redirect_uri');
  final redirect = raw == null ? null : Uri.tryParse(raw);
  if (redirect == null ||
      redirect.host.isEmpty ||
      !redirect.path.endsWith(_oidcCallbackPath)) {
    return null;
  }
  return Uri(
    scheme: redirect.scheme,
    host: redirect.host,
    port: redirect.hasPort ? redirect.port : null,
    path: redirect.path.substring(
      0,
      redirect.path.length - _oidcCallbackPath.length,
    ),
  );
}
