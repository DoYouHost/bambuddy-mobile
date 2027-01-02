import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Answers every picture with [status], and keeps the tokens it was asked with.
class PictureServer extends Fake implements HttpClient {
  int Function(String token) status = (_) => 500;
  final tokens = <String>[];
  final hosts = <String>[];

  @override
  bool autoUncompress = true;

  @override
  Future<HttpClientRequest> getUrl(Uri url) async {
    final token = url.queryParameters['token']!;
    tokens.add(token);
    hosts.add(url.host);
    return _Request(status(token));
  }
}

class _Request extends Fake implements HttpClientRequest {
  _Request(this.status);
  final int status;

  @override
  Future<HttpClientResponse> close() async => _Response(status);
}

class _Response extends Fake implements HttpClientResponse {
  _Response(this.statusCode);

  @override
  final int statusCode;

  @override
  Future<E> drain<E>([E? futureValue]) async => futureValue as E;
}
