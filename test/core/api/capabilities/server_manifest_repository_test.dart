import 'dart:convert';

import 'package:bambuddy_mobile/core/settings/server_profile.dart';
import 'package:bambuddy_mobile/core/api/capabilities/capability_specs.dart';
import 'package:bambuddy_mobile/core/api/capabilities/server_flavor.dart';
import 'package:bambuddy_mobile/core/api/capabilities/server_identity.dart';
import 'package:bambuddy_mobile/core/api/capabilities/server_manifest.dart';
import 'package:bambuddy_mobile/core/api/capabilities/server_manifest_repository.dart';
import 'package:bambuddy_mobile/core/api/server_version.dart';
import 'package:clock/clock.dart';
import 'package:bambuddy_mobile/core/demo/demo_openapi.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

class _MemoryStore implements ManifestStore {
  String? value;
  int writes = 0;

  @override
  String? read() => value;

  @override
  Future<void> write(String? v) async {
    writes++;
    value = v;
  }
}

/// A server that answers `/openapi.json` with [body] (or [status]) and counts how
/// often it was asked.
class _Server {
  _Server({this.body});

  String? body;
  int status = 200;
  bool dropped = false;
  int asked = 0;
  final seen = <RequestOptions>[];

  Dio dio() => Dio()
    ..interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          asked++;
          seen.add(options);
          if (dropped) {
            return handler.reject(
              DioException.connectionError(
                requestOptions: options,
                reason: 'down',
              ),
            );
          }
          if (status != 200) {
            return handler.reject(
              DioException.badResponse(
                statusCode: status,
                requestOptions: options,
                response: Response(requestOptions: options, statusCode: status),
              ),
            );
          }
          handler.resolve(
            Response(requestOptions: options, statusCode: 200, data: body),
          );
        },
      ),
    );
}

ServerIdentity identity({
  String version = '0.2.5.7b1',
  String? ref = '6df5941',
}) => ServerIdentity.tryParse({
  'version': version,
  'repo': 'vmhomelab/Printbuddy',
  'source_ref': ?ref,
})!;

void main() {
  const url = 'http://printbuddy.lan:8000';
  final document = jsonEncode(documentSatisfying(capabilitySpecs.values));
  late _MemoryStore store;
  late _Server server;
  late ServerManifestRepository repository;
  var now = DateTime(2026, 12, 12, 9);

  Future<ServerManifest?> load({
    ServerIdentity? who,
    String base = url,
    ServerFlavor flavor = ServerFlavor.printbuddy,
  }) => withClock(
    Clock.fixed(now),
    () => repository.load(
      serverId: serverTag(base),
      flavor: flavor,
      identity: who,
    ),
  );

  setUp(() {
    now = DateTime(2026, 12, 12, 9);
    store = _MemoryStore();
    server = _Server(body: document);
    // The reduction runs in the caller here: an isolate has no place in a unit
    // test that moves the clock.
    repository = ServerManifestRepository(
      server.dio(),
      store,
      reduce: (text) async => reduceManifest(text),
    );
  });

  test(
    'reads the document once, answers from it and stores the answers',
    () async {
      final manifest = await load(who: identity());

      expect(manifest?.declares(ServerFeature.queueTodo), isTrue);
      expect(server.asked, 1);
      expect(store.writes, 1);
      expect(
        store.value!.length,
        lessThan(4000),
        reason: 'answers, not the document',
      );
    },
  );

  test('asks for plain text, so decoding happens in the isolate', () async {
    await load(who: identity());

    expect(server.seen.single.responseType, ResponseType.plain);
    expect(server.seen.single.path, '/openapi.json');
  });

  test('a matching cache is not asked again, within a day', () async {
    await load(who: identity());
    now = now.add(const Duration(hours: 23));

    final again = await load(who: identity());

    expect(again?.declares(ServerFeature.queueTodo), isTrue);
    expect(server.asked, 1);
    expect(store.writes, 1);
  });

  test('after a day it is read again, whatever the key says', () async {
    // A daily keeps its version string across builds.
    await load(who: identity());
    now = now.add(const Duration(hours: 25));

    await load(who: identity());

    expect(server.asked, 2);
  });

  test('one stored under the address, before ids, still answers', () async {
    await load(who: identity());
    final json = jsonDecode(store.value!) as Map<String, dynamic>;
    expect(json.remove('server'), serverTag(url));
    store.value = jsonEncode({...json, 'baseUrl': url});

    expect(await load(), isNotNull);
    store.value = jsonEncode({...json, 'baseUrl': 'http://other'});
    expect(await load(), isNull);
  });

  test('a new build id invalidates it', () async {
    await load(who: identity(ref: 'aaaaaaa'));

    await load(who: identity(ref: 'bbbbbbb'));
    await load(
      who: identity(version: '0.2.6', ref: 'bbbbbbb'),
    );

    expect(server.asked, 3);
  });

  test(
    'another address, another flavor and another spec set each invalidate it',
    () async {
      await load(who: identity());

      await load(who: identity(), base: 'http://elsewhere:8000');
      expect(server.asked, 2, reason: 'a different address');

      await load(
        who: identity(),
        base: 'http://elsewhere:8000',
        flavor: ServerFlavor.other,
      );
      expect(
        server.asked,
        3,
        reason: 'the same address, now a fork nobody measured',
      );

      final blob = jsonDecode(store.value!) as Map<String, Object?>;
      blob['spec'] = 'a-different-question';
      store.value = jsonEncode(blob);
      await load(
        who: identity(),
        base: 'http://elsewhere:8000',
        flavor: ServerFlavor.other,
      );
      expect(
        server.asked,
        4,
        reason: 'this build of the app asks something else',
      );
    },
  );

  test(
    'a server replaced behind the same address does not inherit the verdicts',
    () async {
      await load(who: identity());
      server.body = jsonEncode({
        'paths': {
          '/api/v1/printers/': {'get': <String, Object?>{}},
        },
      });

      final replaced = await load(
        who: identity(version: '9.9', ref: 'cccccc'),
      );

      expect(replaced?.declares(ServerFeature.queueTodo), isFalse);
    },
  );

  group('when the document cannot be had', () {
    test('disabled docs (404) are unknown, and nothing is stored', () async {
      server.status = 404;

      expect(await load(who: identity()), isNull);
      expect(store.writes, 0);
    });

    test('a proxy\'s page is unknown, and nothing is stored', () async {
      server.body = '<html>login</html>';

      expect(await load(who: identity()), isNull);
      expect(store.writes, 0);
    });

    test('an unreachable server is unknown too', () async {
      server.dropped = true;

      expect(await load(who: identity()), isNull);
    });

    test(
      'the cache of the same build still answers while it is unreachable',
      () async {
        await load(who: identity());
        now = now.add(const Duration(days: 3));
        server.dropped = true;

        final offline = await load(who: identity());

        expect(offline?.declares(ServerFeature.queueTodo), isTrue);
      },
    );

    test('but never the cache of another build', () async {
      await load(who: identity(ref: 'aaaaaaa'));
      server.dropped = true;

      expect(await load(who: identity(ref: 'bbbbbbb')), isNull);
    });
  });

  group('with no identity', () {
    test('nothing is fetched', () async {
      expect(await load(), isNull);
      expect(server.asked, 0);
    });

    test(
      'an offline start reads what the last session stored for this server',
      () async {
        await load(who: identity());
        server.asked = 0;

        final offline = await load();

        expect(offline?.declares(ServerFeature.queueTodo), isTrue);
        expect(server.asked, 0);
      },
    );

    test('but not what was stored for another address or flavor', () async {
      await load(who: identity());

      expect(await load(base: 'http://elsewhere:8000'), isNull);
      expect(await load(flavor: ServerFlavor.other), isNull);
    });
  });

  group('a damaged store', () {
    test('is read as empty and replaced', () async {
      for (final junk in [
        '',
        '{',
        'null',
        '[]',
        '{"v":2}',
        '{"v":1,"manifest":3}',
      ]) {
        store.value = junk;
        server.asked = 0;

        final manifest = await load(who: identity());

        expect(manifest, isNotNull, reason: junk);
        expect(server.asked, 1, reason: junk);
      }
    });
  });

  group('a read that must not do harm', () {
    test('a document with no routes does not replace a good cache', () async {
      await load(who: identity());
      final before = store.value;
      server.body = jsonEncode({
        'openapi': '3.1.0',
        'paths': <String, Object?>{},
      });
      now = now.add(const Duration(hours: 25));

      final again = await load(who: identity());

      expect(
        again?.declares(ServerFeature.queueTodo),
        isTrue,
        reason: 'the good one stands',
      );
      expect(store.value, before, reason: 'nothing was written over it');
    });

    test('two reads of one server at once fetch once', () async {
      // A regained contact rebuilds the provider while the first read is out.
      final both = await Future.wait([
        load(who: identity()),
        load(who: identity()),
      ]);

      expect(server.asked, 1);
      expect(store.writes, 1);
      expect(both.first?.declared, both.last?.declared);
    });

    test('a read of another key is not folded into it', () async {
      await Future.wait([
        load(who: identity(ref: 'aaaaaaa')),
        load(who: identity(ref: 'bbbbbbb')),
      ]);

      expect(server.asked, 2);
    });

    test(
      'a client that has been let go answers its caller and writes nothing',
      () async {
        // The user logged out or moved to another server while it was on the wire.
        final pending = load(who: identity());
        repository.dispose();
        final manifest = await pending;

        expect(manifest?.declares(ServerFeature.queueTodo), isTrue);
        expect(store.writes, 0);
        expect(store.value, isNull);
      },
    );
  });

  test(
    'goes through the client it was given, so its interceptors see the request',
    () async {
      // A server behind Cloudflare Access refuses a bare client: its cookie is
      // added by the app's own client, which is the one handed in.
      final dio = server.dio()
        ..interceptors.insert(
          0,
          InterceptorsWrapper(
            onRequest: (options, handler) {
              options.headers['Cookie'] = 'CF_Authorization=abc';
              handler.next(options);
            },
          ),
        );
      final viaApp = ServerManifestRepository(
        dio,
        store,
        reduce: (t) async => reduceManifest(t),
      );

      await viaApp.load(
        serverId: serverTag(url),
        flavor: ServerFlavor.printbuddy,
        identity: identity(),
      );

      expect(server.seen.single.headers['Cookie'], 'CF_Authorization=abc');
    },
  );

  test('the real isolate path agrees with the in-process one', () async {
    final real = ServerManifestRepository(server.dio(), _MemoryStore());

    final manifest = await real.load(
      serverId: serverTag(url),
      flavor: ServerFlavor.printbuddy,
      identity: identity(),
    );

    expect(manifest?.declared, reduceManifest(document)?.declared);
  });
}
