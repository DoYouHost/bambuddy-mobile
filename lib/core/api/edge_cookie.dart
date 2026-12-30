import 'package:app_gateway/app_gateway.dart';
import 'package:app_util/app_util.dart';
import 'package:flutter/services.dart';

/// The Android `CookieManager`, through the app's own channel.
class WebViewEdgeCookieJar implements GatewayCookieJar {
  const WebViewEdgeCookieJar([
    this._query = const PlatformQuery(
      MethodChannel('page.codeberg.morganmlgman.bambuddy/edge_cookie'),
    ),
  ]);

  final PlatformQuery _query;

  @override
  Future<List<String>> cookies(Uri url, String name) async {
    final header = await _query.ask<String>(
      'cookies',
      fallback: '',
      arguments: {'url': url.toString()},
    );
    return cookieValues(header, name);
  }

  @override
  Future<void> clear() => _query.tell('clear');
}
