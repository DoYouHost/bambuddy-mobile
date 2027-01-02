import 'dart:convert';
import 'dart:io';

/// A bambuddy without a login on the device's own loopback, with one printer named
/// [printer]. Both the app and its foreground service reach it, as they run in this
/// very process.
class DeviceServer {
  DeviceServer._(this._server, this.printer);

  static Future<DeviceServer> start(String printer) async {
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    return DeviceServer._(server, printer).._serve();
  }

  final HttpServer _server;
  final String printer;
  final _sockets = <WebSocket>[];
  String _state = 'RUNNING';

  String get host => '127.0.0.1:${_server.port}';
  String get url => 'http://$host';

  /// Somebody listens for live updates here.
  bool get watched => _sockets.isNotEmpty;

  /// The running print ends.
  void finishPrint() {
    _state = 'FINISH';
    for (final socket in _sockets) {
      socket.add(_frame);
    }
  }

  Future<void> stop() async {
    for (final socket in [..._sockets]) {
      socket.close().ignore();
    }
    await _server.close(force: true);
  }

  Map<String, Object?> get _status => {
    'name': printer,
    'model': 'X1C',
    'state': _state,
    'connected': true,
    'awaiting_plate_clear': false,
    'progress': _state == 'FINISH' ? 100 : 40,
    'current_print': 'Benchy',
    'layer_num': _state == 'FINISH' ? 240 : 96,
    'total_layers': 240,
    'stg_cur': -1,
    'remaining_time': _state == 'FINISH' ? 0 : 60,
    'bed_temper': 60.0,
    'nozzle_temper': 220.0,
    'hms_errors': const <Object>[],
  };

  String get _frame =>
      jsonEncode({'type': 'printer_status', 'printer_id': 1, 'data': _status});

  void _serve() => _server.listen((request) async {
    final path = request.uri.path;
    if (WebSocketTransformer.isUpgradeRequest(request)) {
      final socket = await WebSocketTransformer.upgrade(request);
      _sockets.add(socket..add(_frame));
      socket.listen(
        (_) {},
        onError: (_) {},
        onDone: () => _sockets.remove(socket),
      );
      return;
    }
    final Object? body = switch (path) {
      '/api/v1/updates/version' => {
        'version': '1.3.0',
        'repo': 'maziggy/bambuddy',
      },
      '/api/v1/auth/status' => {'auth_enabled': false, 'requires_setup': false},
      '/api/v1/printers/' => [
        {'id': 1, 'name': printer, 'model': 'X1C', 'status': _status},
      ],
      '/api/v1/printers/1/status' => {'id': 1, ..._status},
      _ => null,
    };
    request.response
      ..statusCode = body == null ? HttpStatus.notFound : HttpStatus.ok
      ..headers.contentType = ContentType.json
      ..write(jsonEncode(body ?? {'detail': 'Not Found'}));
    try {
      await request.response.close();
    } on Object {
      // The client went away.
    }
  });
}
