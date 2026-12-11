import 'dart:typed_data';

import 'package:app_util/app_util.dart';
import 'package:dio/dio.dart';

import 'demo_backend.dart';

/// The demo's HTTP adapter, with one addition: a multipart upload reaches the
/// backend together with its URL.
///
/// The shared [DemoHttpClientAdapter] answers a `FormData` request either by a
/// callback that never sees the URL, or by [DemoBackend.handle] with the body
/// dropped. An upload to a printer needs both its query (`path`,
/// `conflict_strategy`) and the file's name, so the form is left where the backend
/// reads it for the one request and the rest goes through the shared adapter
/// unchanged.
class DemoUploadAdapter implements HttpClientAdapter {
  DemoUploadAdapter(this._backend, {Duration? latency})
    : _inner = DemoHttpClientAdapter(
        _backend.handle,
        latency: latency ?? const Duration(milliseconds: 120),
      );

  final DemoBackend _backend;
  final DemoHttpClientAdapter _inner;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) {
    final data = options.data;
    if (data is! FormData) {
      return _inner.fetch(options, requestStream, cancelFuture);
    }
    _backend.uploadInFlight = data;
    return _inner
        .fetch(options.copyWith(data: null), null, cancelFuture)
        .whenComplete(() => _backend.uploadInFlight = null);
  }

  @override
  void close({bool force = false}) => _inner.close(force: force);
}
