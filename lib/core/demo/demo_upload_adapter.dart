import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:app_util/app_util.dart';
import 'package:dio/dio.dart';

import '../api/capabilities/server_flavor.dart';
import 'demo_backend.dart';

/// The demo's HTTP adapter, with one addition: a multipart upload reaches the
/// backend together with its URL.
///
/// The shared [DemoHttpClientAdapter] answers a `FormData` request either by a
/// callback that never sees the URL, or by [DemoBackend.handle] with the body
/// dropped. An upload to a printer needs both its query (`path`,
/// `conflict_strategy`) and the file's name, so an upload is answered here: after
/// the latency, in one synchronous step that leaves the form where the backend
/// reads it and takes it away again, so two uploads in flight never see each
/// other's. Every other request goes through the shared adapter unchanged.
class DemoUploadAdapter implements HttpClientAdapter {
  /// [flavor] is the server this client was built to talk to; it is put on the
  /// backend for the one request being answered, so two clients of one backend
  /// (the signed-in demo and a notification's, or the guided tour) are each
  /// answered as the server they asked.
  DemoUploadAdapter(this._backend, {this.flavor, Duration? latency})
    : _latency = latency ?? const Duration(milliseconds: 120),
      _inner = DemoHttpClientAdapter(
        (method, uri, body) => _dispatch(_backend, flavor, method, uri, body),
        latency: latency ?? const Duration(milliseconds: 120),
      );

  /// Answers one request as [flavor] and puts the backend's own back after it,
  /// so a caller with no flavor of its own (or a direct `handle`) never inherits
  /// the last client's.
  static DemoResult _dispatch(
    DemoBackend backend,
    ServerFlavor? flavor,
    String method,
    Uri uri,
    Object? body,
  ) {
    final previous = backend.flavor;
    if (flavor != null) backend.flavor = flavor;
    try {
      return backend.handle(method, uri, body);
    } finally {
      backend.flavor = previous;
    }
  }

  final ServerFlavor? flavor;
  final DemoBackend _backend;
  final Duration _latency;
  final DemoHttpClientAdapter _inner;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    final data = options.data;
    if (data is! FormData) {
      return _inner.fetch(options, requestStream, cancelFuture);
    }
    var cancelled = false;
    unawaited(cancelFuture?.whenComplete(() => cancelled = true));
    await Future<void>.delayed(_latency);
    if (cancelled) {
      throw DioException.requestCancelled(
        requestOptions: options,
        reason: 'cancelled before the demo backend answered',
      );
    }
    final DemoResult result;
    _backend.uploadInFlight = data;
    try {
      result = _dispatch(
        _backend,
        flavor,
        options.method.toUpperCase(),
        options.uri,
        null,
      );
    } finally {
      _backend.uploadInFlight = null;
    }
    return ResponseBody.fromString(
      jsonEncode(result.body),
      result.status,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) => _inner.close(force: force);
}
