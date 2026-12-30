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

    Future<String?> header() => const WebViewEdgeCookieJar().header(
      Uri.parse('https://printers.example.com/'),
    );

    test('asks the CookieManager for the URL', () async {
      MethodCall? seen;
      answer((call) async {
        seen = call;
        return 'a=1; b=2';
      });
      expect(await header(), 'a=1; b=2');
      expect(seen!.method, 'cookies');
      expect(seen!.arguments, {'url': 'https://printers.example.com/'});
    });

    test('is nothing when the store holds none', () async {
      answer((_) async => null);
      expect(await header(), isNull);
    });

    test('is nothing where there is no such channel', () async {
      expect(await header(), isNull);
      await const WebViewEdgeCookieJar().flush();
      await const WebViewEdgeCookieJar().clear();
    });

    test('is nothing when the host refuses', () async {
      answer((_) async => throw PlatformException(code: 'refused'));
      expect(await header(), isNull);
    });

    test('flush and clear reach the CookieManager', () async {
      final methods = <String>[];
      answer((call) async {
        methods.add(call.method);
        return null;
      });
      await const WebViewEdgeCookieJar().flush();
      await const WebViewEdgeCookieJar().clear();
      expect(methods, ['flush', 'clear']);
    });
  });
}
