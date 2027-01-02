import 'dart:async';
import 'dart:convert';

import '../api/capabilities/server_flavor.dart';
import '../api/ws_client.dart';
import '../app_context.dart';
import 'demo_backend.dart';

/// [WsConnector] for demo mode — plug into `WsClient(connect: ...)`.
WsConnection demoWsConnector(Uri url, Map<String, String> headers) =>
    DemoWsConnection(
      flavor: DemoConfig.isPrintbuddyDemoUrl('$url')
          ? ServerFlavor.printbuddy
          : ServerFlavor.bambuddy,
    );

/// Fake WebSocket fed from [DemoBackend]: emits a `printer_status` frame per
/// printer every few seconds (the simulated print advances on the wall clock)
/// and answers pings, keeping `WsClient`'s idle watchdog happy.
class DemoWsConnection implements WsConnection {
  DemoWsConnection({this.flavor = ServerFlavor.bambuddy}) {
    _controller = StreamController<dynamic>(
      onListen: () {
        _emitAll();
        _timer = Timer.periodic(const Duration(seconds: 3), (_) => _emitAll());
        // A setting that changes the fleet does not wait for the next tick.
        _poke = DemoBackend.pokes.listen((_) => _emitAll());
      },
      onCancel: () {
        _timer?.cancel();
        _poke?.cancel();
      },
    );
  }

  late final StreamController<dynamic> _controller;

  /// The server this socket's demo plays: it decides which printers report.
  final ServerFlavor flavor;

  /// The backend at connect time, like the HTTP adapter's: the guided tour
  /// lends the process a fresh demo while the app's own socket stays open.
  final DemoBackend _demo = DemoBackend.instance;
  Timer? _timer;
  StreamSubscription<void>? _poke;

  void _emitAll() {
    if (_controller.isClosed) return;
    final frames = _demo.asFlavor(
      flavor,
      () => [
        for (final id in _demo.printerIds)
          jsonEncode({
            'type': 'printer_status',
            'printer_id': id,
            'data': _demo.statusData(id),
          }),
      ],
    );
    frames.forEach(_controller.add);
  }

  @override
  Future<void> get ready => Future.value();

  @override
  Stream<dynamic> get stream => _controller.stream;

  @override
  void send(String data) {
    if (_controller.isClosed) return;
    final Object? decoded;
    try {
      decoded = jsonDecode(data);
    } on FormatException {
      return;
    }
    if (decoded is Map && decoded['type'] == 'ping') {
      _controller.add(jsonEncode(const {'type': 'pong'}));
    }
    if (decoded is Map && decoded['type'] == 'get_status') {
      _emitAll();
    }
  }

  @override
  Future<void> close() async {
    _timer?.cancel();
    // Not only in `onCancel`: a controller closed from this side delivers done
    // first, and until the listener acts on it this connection would still be
    // registered on the backend's broadcast.
    await _poke?.cancel();
    await _controller.close();
  }

  /// Nothing on the other side to send one: the demo socket is a stream in this
  /// isolate, not a peer that can hang up with a code.
  @override
  int? get closeCode => null;

  @override
  String? get closeReason => null;
}
