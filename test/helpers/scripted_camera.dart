import 'dart:async';
import 'dart:io';

import '../fixtures/tiny_jpeg.dart';

/// A camera server scripted per route, installed as `HttpOverrides`: the live
/// stream and the snapshot each answer with their own status, and a snapshot
/// that succeeds carries a real JPEG. Only what the app touches is real; a
/// member it starts calling later lands in `noSuchMethod`, which throws rather
/// than answering null.
///
/// A stream attempt gets a body of its own, open and silent until the test adds
/// frames or closes it, so a test can end the second stream without touching
/// the first. A refused one (any status but 200) never reads its body.
class ScriptedCamera extends HttpOverrides {
  /// The status of every route that is not a snapshot.
  int stream = 200;

  /// The status of `…/snapshot`.
  int snapshot = 404;

  /// A camera that takes the connection and never answers the request.
  bool silent = false;

  /// Every URL a request was opened to, in order.
  final urls = <Uri>[];

  /// The body of each stream attempt, in order.
  final attempts = <StreamController<List<int>>>[];

  /// Clients created. An attempt that fails before `getUrl` (a URL that cannot
  /// be parsed) is still counted here, though it leaves `attempts` empty.
  int clients = 0;

  /// Clients the app closed. A stream is live while `clients - closed` is one.
  int closed = 0;

  @override
  HttpClient createHttpClient(SecurityContext? context) {
    clients++;
    return _Client(this);
  }
}

class _Client implements HttpClient {
  _Client(this._camera);

  final ScriptedCamera _camera;

  @override
  set connectionTimeout(Duration? value) {}

  @override
  set autoUncompress(bool value) {}

  @override
  Future<HttpClientRequest> getUrl(Uri url) async {
    _camera.urls.add(url);
    if (url.path.endsWith('/snapshot')) {
      final ok = _camera.snapshot == 200;
      return _Request(
        _Response(
          _camera.snapshot,
          ok ? Stream.value(tinyJpeg()) : const Stream.empty(),
          ok ? tinyJpeg().length : 0,
        ),
      );
    }
    final body = StreamController<List<int>>();
    _camera.attempts.add(body);
    return _Request(
      _Response(_camera.stream, body.stream),
      silent: _camera.silent,
    );
  }

  @override
  void close({bool force = false}) => _camera.closed++;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Request implements HttpClientRequest {
  _Request(this._response, {this.silent = false});

  final HttpClientResponse _response;
  final bool silent;

  @override
  Future<HttpClientResponse> close() =>
      silent ? Completer<HttpClientResponse>().future : Future.value(_response);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Response extends Stream<List<int>> implements HttpClientResponse {
  _Response(this.statusCode, this._body, [this._length = -1]);

  @override
  final int statusCode;

  final Stream<List<int>> _body;
  final int _length;

  @override
  int get contentLength => _length;

  @override
  HttpClientResponseCompressionState get compressionState =>
      HttpClientResponseCompressionState.notCompressed;

  @override
  StreamSubscription<List<int>> listen(
    void Function(List<int> event)? onData, {
    Function? onError,
    void Function()? onDone,
    bool? cancelOnError,
  }) => _body.listen(
    onData,
    onError: onError,
    onDone: onDone,
    cancelOnError: cancelOnError,
  );

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
