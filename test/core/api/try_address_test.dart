import 'dart:io';

import 'package:app_gateway/app_gateway.dart';
import 'package:app_util/app_util.dart' show CustomCa;
import 'package:bambuddy_mobile/core/api/gateway_check.dart';
import 'package:bambuddy_mobile/core/api/tls_overrides.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/two_addresses.dart';

/// Over real sockets, as what it sends and whom it trusts is the point.
void main() {
  final TlsIdentity withCa = (
    ca: CustomCa.parse('root.pem', tlsFixture('ca.pem')),
    cert: null,
    edge: null,
  );

  // The test binding's answers every request with a 400.
  setUp(() => HttpOverrides.global = null);
  tearDown(() => useTls(null, null));

  test(
    'a bambuddy is the server, and is told nothing of the sign-in',
    () async {
      final server = await HeardServer.start();
      final tried = await tryAddress(server.url, noTlsIdentity);
      expect(tried, (answer: AddressAnswer.server, url: server.url));
      expect(server.secrets, isEmpty);
    },
  );

  test('the address reached is the one to keep', () async {
    final server = await HeardServer.start();
    final alias = await HeardServer.start()
      ..redirect = server.url;
    final tried = await tryAddress(alias.url, noTlsIdentity);
    expect(tried, (answer: AddressAnswer.server, url: server.url));
  });

  test('nobody there', () async {
    final server = await HeardServer.start();
    final url = server.url;
    await server.stop();
    final tried = await tryAddress(url, noTlsIdentity);
    expect(tried, (answer: AddressAnswer.none, url: url));
  });

  test('a login gateway, and something that is no bambuddy', () async {
    final gateway = await HeardServer.start()
      ..refused = true;
    expect(
      (await tryAddress(gateway.url, noTlsIdentity)).answer,
      AddressAnswer.gateway,
    );
    final other = await HeardServer.start()
      ..version = null;
    expect(
      (await tryAddress(other.url, noTlsIdentity)).answer,
      AddressAnswer.somethingElse,
    );
  });

  // Port 443 of this machine, where nobody listens.
  test('a gateway with nothing over https is still the gateway', () async {
    final gateway = await HeardServer.start()
      ..refused = true;
    final tried = await tryAddress(gateway.url, (
      ca: null,
      cert: null,
      edge: ServiceToken(host: '127.0.0.1', clientId: 'id', clientSecret: 's'),
    ));
    expect(tried, (answer: AddressAnswer.gateway, url: gateway.url));
  });

  test('nginx that wants a client certificate says so in a page', () async {
    final proxy = await HeardServer.start()
      ..page = (
        400,
        '<html><title>400 No required SSL certificate was sent</title></html>',
      );
    expect(
      (await tryAddress(proxy.url, noTlsIdentity)).answer,
      AddressAnswer.certificate,
    );
  });

  test('a certificate counts only when it is the given one', () async {
    final server = await HeardServer.start(tls: true);
    expect(
      (await tryAddress(server.url, noTlsIdentity)).answer,
      AddressAnswer.certificate,
    );
    expect((await tryAddress(server.url, withCa)).answer, AddressAnswer.server);
    // What is in force for the saved server does not help an address without.
    useServerIdentity(withCa);
    expect(
      (await tryAddress(server.url, noTlsIdentity)).answer,
      AddressAnswer.certificate,
    );
  });

  test('the credential given is sent, and nothing is installed', () async {
    final server = await HeardServer.start(tls: true);
    final before = HttpOverrides.current;
    final tried = await tryAddress(server.url, (
      ca: withCa.ca,
      cert: null,
      edge: ServiceToken(host: '127.0.0.1', clientId: 'id', clientSecret: 's'),
    ));
    expect(tried.answer, AddressAnswer.server);
    expect(server.gateway, everyElement('id'));
    expect(HttpOverrides.current, same(before));
    expect(presentedEdgeAccess(Uri.parse(server.url)), isNull);
  });
}
