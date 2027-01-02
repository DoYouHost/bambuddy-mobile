import 'package:bambuddy_mobile/core/settings/server_profile.dart';
import 'package:bambuddy_mobile/core/settings/server_names.dart';
import 'package:flutter_test/flutter_test.dart';

ServerProfile _server(String id, String url, {String? label, String? local}) =>
    ServerProfile(
      id: id,
      baseUrl: url,
      localUrl: local,
      label: label,
      authMode: AuthMode.none,
    );

void main() {
  Map<String, String> names(List<ServerProfile> servers) =>
      serverNames(servers);

  test('a server is called by its name, else by its host', () {
    expect(
      names([
        _server('a', 'https://one.example.com:8443', label: 'Garage'),
        _server('b', 'https://two.example.com:8443/print'),
      ]),
      {'a': 'Garage', 'b': 'two.example.com'},
    );
    expect(names(const []), isEmpty);
  });

  test('one host: the port tells them apart, and no name is taken for it', () {
    expect(
      names([
        _server('a', 'http://nas:8000'),
        _server('b', 'http://nas'),
        _server('c', 'http://nas:9000', label: 'Attic'),
        _server('d', 'http://other:8000'),
      ]),
      {'a': 'nas:8000', 'b': 'nas:80', 'c': 'Attic', 'd': 'other'},
    );
  });

  test('one host and port: the local address, then the whole one', () {
    expect(
      names([
        _server('a', 'https://p.example.com/a', local: 'http://10.0.0.1:8000'),
        _server('b', 'https://p.example.com/b'),
      ]),
      {'a': 'p.example.com:443 · 10.0.0.1:8000', 'b': 'p.example.com:443'},
    );
    expect(
      names([
        _server('a', 'https://p.example.com/a'),
        _server('b', 'https://p.example.com/b'),
      ]),
      {'a': 'https://p.example.com/a', 'b': 'https://p.example.com/b'},
    );
  });

  test('no name holds the password of an address', () {
    final told = names([
      _server('a', 'https://me:secret@p.example.com/a'),
      _server('b', 'https://me:secret@p.example.com/b'),
      _server('c', 'https://me:secret@p.example.com:8443'),
    ]);
    expect(told['a'], 'https://p.example.com/a');
    expect('$told', isNot(contains('secret')));
  });

  test('an address that is none is shown as it is stored', () {
    expect(names([_server('a', 'http://[bad'), _server('b', '')]), {
      'a': 'http://[bad',
      'b': '',
    });
  });
}
