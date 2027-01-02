import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:app_server/app_server.dart';
import 'package:bambuddy_mobile/core/settings/home_networks.dart';
import 'package:flutter_test/flutter_test.dart';

const homeWifi = OnWifi('Home');

/// The phone's network, moved by hand.
class FakeNetwork implements NetworkSource {
  FakeNetwork([this.reading = homeWifi]);

  WifiReading reading;
  int reads = 0;
  int listens = 0;

  /// Holds every read until it completes.
  Completer<void>? gate;

  late final _changes = StreamController<void>.broadcast(
    sync: true,
    onListen: () => listens++,
  );

  @override
  Stream<void> get changes => _changes.stream;

  @override
  Future<WifiReading> read() async {
    reads++;
    await gate?.future;
    return reading;
  }

  void move(WifiReading to) {
    reading = to;
    _changes.add(null);
  }
}

class FakeHomeNetworks implements HomeNetworks {
  FakeHomeNetworks([this.saved = const {}]);

  Map<String, List<String>> saved;
  int reads = 0;

  @override
  Future<List<String>> read(String serverId) async {
    reads++;
    return saved[serverId] ?? const [];
  }

  @override
  Future<void> write(String serverId, List<String> ssids) async => saved = {
    for (final MapEntry(:key, :value) in saved.entries)
      if (key != serverId) key: value,
    if (ssids.isNotEmpty) serverId: ssids,
  };
}

List<int> tlsFixture(String name) =>
    File('test/fixtures/tls/$name').readAsBytesSync();

/// A bambuddy on loopback that notes what it was asked and with which secrets.
class HeardServer {
  HeardServer._(this._server, this._tls);

  static Future<HeardServer> start({bool tls = false}) async {
    final server = tls
        ? await HttpServer.bindSecure(
            InternetAddress.loopbackIPv4,
            0,
            SecurityContext()
              ..useCertificateChainBytes(tlsFixture('server.pem'))
              ..usePrivateKeyBytes(tlsFixture('server.key')),
          )
        : await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    final heard = HeardServer._(server, tls);
    server.listen(heard._answer);
    addTearDown(heard.stop);
    return heard;
  }

  final HttpServer _server;
  final bool _tls;
  final _sockets = <WebSocket>[];

  /// `METHOD path`, in order.
  final asked = <String>[];

  /// The sign-in headers each request carried, and the gateway's.
  final secrets = <String>[];
  final gateway = <String?>[];

  /// What the version route answers; null is a 404 to everything.
  Map<String, Object>? version = {
    'version': '1.2.6',
    'repo': 'maziggy/bambuddy',
  };

  /// Whether a login gateway in front refuses everyone.
  bool refused = false;

  /// A page with a status that answers everything.
  (int, String)? page;

  /// Where everything is redirected.
  String? redirect;

  /// Called for a request to `/slow`, which is then never answered.
  void Function()? onSlow;

  int socketsOpened = 0;
  bool get hasSocket => _sockets.any((s) => s.readyState == WebSocket.open);

  String get url => '${_tls ? 'https' : 'http'}://127.0.0.1:${_server.port}';

  void push(Object frame) {
    for (final socket in _sockets) {
      socket.add(jsonEncode(frame));
    }
  }

  Future<void> stop() async {
    for (final socket in _sockets) {
      socket.close().ignore();
    }
    await _server.close(force: true);
  }

  Future<void> _answer(HttpRequest request) async {
    final path = request.uri.path;
    asked.add('${request.method} $path');
    gateway.add(request.headers.value('cf-access-client-id'));
    if (page case (final status, final body)) {
      request.response
        ..statusCode = status
        ..headers.contentType = ContentType.html
        ..write(body);
      return request.response.close();
    }
    for (final name in ['authorization', 'x-api-key']) {
      if (request.headers.value(name) case final value?) secrets.add(value);
    }
    if (path == '/api/v1/ws' &&
        WebSocketTransformer.isUpgradeRequest(request)) {
      final socket = await WebSocketTransformer.upgrade(request);
      socketsOpened++;
      _sockets.add(socket);
      // Its own `readyState` stays open when the connection is cut without a close.
      socket.listen(
        (_) {},
        onError: (_) {},
        onDone: () => _sockets.remove(socket),
      );
      return;
    }
    final response = request.response;
    if (path == '/slow') {
      onSlow?.call();
      return;
    }
    if (refused) {
      response.statusCode = 401;
      response.headers.contentType = ContentType.html;
      response.write('<html>sign in</html>');
    } else if (redirect case final to?) {
      response.statusCode = 302;
      response.headers.set('location', '$to$path');
    } else {
      final Object? body = switch (path) {
        _ when version == null => null,
        '/api/v1/updates/version' => version,
        '/api/v1/printers/' || '/api/v1/printers' => const <Object>[],
        '/echo' => {'ok': true},
        // Answers only the token a fresh login hands out.
        '/renewed' when secrets.lastOrNull != 'Bearer fresh' => {
          'detail': 'Could not validate credentials',
        },
        '/renewed' => {'ok': true},
        '/api/v1/auth/login' => {
          'access_token': 'fresh',
          'token_type': 'bearer',
        },
        _ => null,
      };
      response.statusCode = switch (body) {
        null => 404,
        {'detail': _} => 401,
        _ => 200,
      };
      response.headers.contentType = ContentType.json;
      response.write(jsonEncode(body ?? {'detail': 'Not Found'}));
    }
    try {
      await response.close();
    } on Object {
      // The client went away.
    }
  }
}

/// Polls in real time: what it waits for went over a real socket.
Future<void> until(bool Function() done, [String? what]) async {
  final end = Stopwatch()..start();
  while (!done()) {
    if (end.elapsed > const Duration(seconds: 8)) fail('timed out: $what');
    await Future<void>.delayed(const Duration(milliseconds: 10));
  }
}
