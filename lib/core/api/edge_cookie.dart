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
  Future<String?> header(Uri url) => _query.ask<String?>(
    'cookies',
    fallback: null,
    arguments: {'url': url.toString()},
  );

  @override
  Future<void> flush() => _query.tell('flush');

  @override
  Future<void> clear() => _query.tell('clear');
}
