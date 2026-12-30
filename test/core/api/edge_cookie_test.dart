import 'package:bambuddy_mobile/core/api/edge_cookie.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

// The channel to Android's CookieManager (#72), played by a mock. What is made of
// the cookie is tested in app_gateway.

void main() {
  group('the channel', () {
    const channel = MethodChannel(
      'page.codeberg.morganmlgman.bambuddy/edge_cookie',
    );

    setUp(() => TestWidgetsFlutterBinding.ensureInitialized());
    tearDown(
      () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, null),
    );

    void answer(Future<Object?>? Function(MethodCall call) handler) =>
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(channel, handler);

    test(
      'asks the CookieManager for the URL and reads the cookie out',
      () async {
        MethodCall? seen;
        answer((call) async {
          seen = call;
          return 'a=1; CF_Authorization=tok';
        });
        final values = await const WebViewEdgeCookieJar().cookies(
          Uri.parse('https://printers.example.com'),
          'CF_Authorization',
        );
        expect(values, ['tok']);
        expect(seen!.method, 'cookies');
        expect(seen!.arguments, {'url': 'https://printers.example.com'});
      },
    );

    test('is nothing when the store holds none', () async {
      answer((_) async => null);
      expect(
        await const WebViewEdgeCookieJar().cookies(
          Uri.parse('https://h.example.com'),
          'k',
        ),
        isEmpty,
      );
    });

    test('is nothing where there is no such channel', () async {
      expect(
        await const WebViewEdgeCookieJar().cookies(
          Uri.parse('https://h.example.com'),
          'k',
        ),
        isEmpty,
      );
      await const WebViewEdgeCookieJar().clear();
    });

    test('is nothing when the host refuses', () async {
      answer((_) async => throw PlatformException(code: 'refused'));
      expect(
        await const WebViewEdgeCookieJar().cookies(
          Uri.parse('https://h.example.com'),
          'k',
        ),
        isEmpty,
      );
    });

    test('clear tells the CookieManager', () async {
      String? method;
      answer((call) async {
        method = call.method;
        return null;
      });
      await const WebViewEdgeCookieJar().clear();
      expect(method, 'clear');
    });
  });
}
