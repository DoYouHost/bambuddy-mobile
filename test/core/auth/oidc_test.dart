import 'package:bambuddy_mobile/core/auth/oidc.dart';
import 'package:flutter_test/flutter_test.dart';

/// `code:<x>`, `error:<x>` or `null`, so one table covers every URL.
String? read(String url) => switch (oidcReturnOf(Uri.parse(url))) {
  null => null,
  OidcReturnCode(:final code) => 'code:$code',
  OidcReturnError(:final error) => 'error:$error',
};

void main() {
  group('oidcReturnOf', () {
    final cases = <String, String?>{
      // What the server redirects to.
      'http://h:8000/login#oidc_token=Ab-_9': 'code:Ab-_9',
      'https://h/bambuddy/login#oidc_token=abc': 'code:abc',
      'https://h/login/#oidc_token=abc': 'code:abc',
      'http://h/?oidc_error=no_linked_account': 'error:no_linked_account',
      'http://h?oidc_error=internal_error': 'error:internal_error',
      'https://h/bambuddy/?oidc_error=invalid_state': 'error:invalid_state',
      'http://h/login?oidc_error=x': 'error:x',
      // The web takes the rest of the fragment, pairs and escapes included.
      'http://h/login#oidc_token=abc&state=1': 'code:abc&state=1',
      'http://h/login#oidc_token=a%20b': 'code:a%20b',
      // ...and only a fragment that begins with the token.
      'http://h/login#state=1&oidc_token=abc': null,
      'http://h/login?oidc_token=abc': null,
      'http://h/other#oidc_token=abc': null,
      'http://h/#oidc_token=abc': null,
      'http://h/settings?oidc_error=x': null,
      // The error wins, the first one counts, the query is decoded.
      'http://h/login?oidc_error=e#oidc_token=abc': 'error:e',
      'http://h/?oidc_error=a&oidc_error=b': 'error:a',
      'http://h/?x=1&oidc_error=token_exchange_a%20b+c':
          'error:token_exchange_a b c',
      'http://h/?oidc_error=%FF': 'error:%FF',
      'http://h/login?oidc_error=#oidc_token=abc': 'code:abc',
      // Empty and unrelated.
      'http://h/login#oidc_token=': null,
      'http://h/?oidc_error=': null,
      'http://h/?oidc_error': null,
      'http://h/login': null,
      'bambuddy://h/login#oidc_token=abc': null,
      'about:blank': null,
      'data:text/html,x': null,
      '': null,
    };
    cases.forEach((url, expected) {
      test('"$url"', () => expect(read(url), expected));
    });
  });

  group('OidcProvider.tryParse', () {
    test('the public shape', () {
      final p = OidcProvider.tryParse({
        'id': 3,
        'name': 'Authentik',
        'has_icon': true,
        'is_autologin': true,
      })!;
      expect(
        (p.id, p.name, p.hasIcon, p.isAutologin),
        (3, 'Authentik', true, true),
      );
    });

    test('missing flags are off', () {
      final p = OidcProvider.tryParse({'id': 1, 'name': 'A', 'extra': 1})!;
      expect((p.hasIcon, p.isAutologin), (false, false));
    });

    test('nothing to make a button of → null', () {
      for (final json in [
        null,
        'x',
        <String, Object?>{},
        {'id': '1', 'name': 'A'},
        {'id': 1},
        {'id': 1, 'name': ''},
      ]) {
        expect(OidcProvider.tryParse(json), isNull, reason: '$json');
      }
    });
  });

  group('oidcReturnBase', () {
    Uri auth(String redirect) => Uri.https('idp.example', '/authorize', {
      'client_id': 'c',
      'redirect_uri': redirect,
    });

    test('the server address inside redirect_uri', () {
      expect(
        oidcReturnBase(
          auth('https://h.example/bb/api/v1/auth/oidc/callback'),
        ).toString(),
        'https://h.example/bb',
      );
      expect(
        oidcReturnBase(
          auth('http://localhost:5173/api/v1/auth/oidc/callback'),
        ).toString(),
        'http://localhost:5173',
      );
    });

    test('nothing to tell → null', () {
      expect(oidcReturnBase(Uri.parse('https://idp.example/a')), isNull);
      expect(oidcReturnBase(auth('not a url')), isNull);
      expect(oidcReturnBase(auth('https://h.example/elsewhere')), isNull);
    });
  });
}
