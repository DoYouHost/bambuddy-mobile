import 'dart:async';

import 'package:bambuddy_mobile/core/api/capabilities/capability_specs.dart';
import 'package:bambuddy_mobile/core/api/capabilities/server_flavor.dart';
import 'package:bambuddy_mobile/core/api/capabilities/server_identity.dart';
import 'package:bambuddy_mobile/core/api/capabilities/server_manifest.dart';
import 'package:bambuddy_mobile/core/api/capabilities/server_manifest_repository.dart';
import 'package:bambuddy_mobile/core/api/observed_capability.dart';
import 'package:bambuddy_mobile/core/api/server_version.dart';
import 'package:bambuddy_mobile/core/api/server_version_service.dart';
import 'package:bambuddy_mobile/core/settings/server_profile.dart';
import 'package:bambuddy_mobile/data/queue_repository.dart';
import 'package:bambuddy_mobile/providers.dart';
import 'package:clock/clock.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers.dart';

/// The third rung of the ladder belongs to the flavor (docs/20-printbuddy-support.md
/// §4.2): the version table for a Bambuddy, the server's manifest for any other.
/// What it must never do is let the manifest reach a Bambuddy.

ServerManifest manifest(bool Function(ServerFeature f) says) => ServerManifest(
  declared: {for (final f in capabilitySpecs.keys) f.name: says(f)},
);

/// A server answering `/updates/version` with [version] under [repo].
ServerVersionService service({
  required String repo,
  required String version,
  Future<ServerManifest?> Function(ServerIdentity)? manifest,
  bool reachable = true,
}) {
  final dio = Dio()
    ..interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) => reachable
            ? handler.resolve(
                Response(
                  requestOptions: options,
                  statusCode: 200,
                  data: {'version': version, 'repo': repo},
                ),
              )
            : handler.reject(
                DioException.connectionError(
                  requestOptions: options,
                  reason: 'down',
                ),
              ),
      ),
    );
  return ServerVersionService(dio, manifest: manifest);
}

void main() {
  group('a Bambuddy answers from the table, bit for bit', () {
    // With the manifest present and saying yes to everything, saying no to
    // everything, and saying yes to every other row: no answer may change, and
    // the manifest is not even asked.
    final manifests = <String, ServerManifest?>{
      'every row yes': manifest((_) => true),
      'every row no': manifest((_) => false),
      'every other row yes': manifest((f) => f.index.isEven),
      'none': null,
    };

    for (final version in [
      '1.2.5',
      '1.2.5.7',
      '1.2.6b1',
      '1.3.0',
      '1.3.3b1',
      '0.2.4.9',
    ]) {
      for (final entry in manifests.entries) {
        test('$version with a manifest of ${entry.key}', () async {
          var asked = 0;
          final s = service(
            repo: 'maziggy/bambuddy',
            version: version,
            manifest: (_) async {
              asked++;
              return entry.value;
            },
          );
          final parsed = ServerVersion.tryParse(version)!;

          for (final f in ServerFeature.values) {
            expect(
              await s.declares(f),
              parsed.supports(f),
              reason: '$version ${f.name}',
            );
          }
          expect(asked, 0, reason: 'a Bambuddy never reads the manifest');
        });
      }
    }

    test('a version nothing parses is unknown, as before', () async {
      final s = service(
        repo: 'maziggy/bambuddy',
        version: 'nightly',
        manifest: (_) async => manifest((_) => true),
      );

      expect(await s.declares(ServerFeature.queueTodo), isNull);
    });
  });

  group('any other flavor answers from its manifest', () {
    for (final repo in ['vmhomelab/Printbuddy', 'acme/farmhand']) {
      test(
        '$repo: the document decides, the version number does not',
        () async {
          // `1.3.3` is a Bambuddy release that has queueTodo; this server's
          // document says it has not, and the document is the authority.
          final s = service(
            repo: repo,
            version: '1.3.3',
            manifest: (_) async =>
                manifest((f) => f != ServerFeature.queueTodo),
          );

          expect(await s.declares(ServerFeature.queueTodo), isFalse);
          expect(await s.declares(ServerFeature.usersSlimListing), isTrue);
        },
      );

      test(
        '$repo: the old Bambuddy number does not hide what the document has',
        () async {
          final s = service(
            repo: repo,
            version: '0.2.5.7b1',
            manifest: (_) async => manifest((_) => true),
          );

          expect(await s.declares(ServerFeature.queueTodo), isTrue);
        },
      );
    }

    test('no manifest is unknown, not no', () async {
      final s = service(
        repo: 'vmhomelab/Printbuddy',
        version: '0.2.5.7b1',
        manifest: (_) async => null,
      );

      expect(await s.declares(ServerFeature.usersSlimListing), isNull);
    });

    test(
      'no handle at all is unknown too (the watch\'s own service)',
      () async {
        final s = service(repo: 'vmhomelab/Printbuddy', version: '0.2.5.7b1');

        expect(await s.declares(ServerFeature.usersSlimListing), isNull);
      },
    );

    test('a manifest that does not know a row leaves it unknown', () async {
      final s = service(
        repo: 'vmhomelab/Printbuddy',
        version: '0.2.5.7b1',
        manifest: (_) async => const ServerManifest(declared: {}),
      );

      expect(await s.declares(ServerFeature.queueTodo), isNull);
    });

    test('no identity is unknown, and the manifest is not asked', () async {
      var asked = 0;
      final s = service(
        repo: 'vmhomelab/Printbuddy',
        version: '0.2.5.7b1',
        reachable: false,
        manifest: (_) async {
          asked++;
          return manifest((_) => true);
        },
      );

      expect(await s.declares(ServerFeature.queueTodo), isNull);
      expect(asked, 0);
    });
  });

  group('the latch takes its third rung from the flavor', () {
    test('an observation still outranks the manifest', () async {
      final s = service(
        repo: 'vmhomelab/Printbuddy',
        version: '0.2.5.7b1',
        manifest: (_) async => manifest((_) => true),
      );
      final latch = ObservedCapability(ServerFeature.queueTodo, s);

      expect(await latch.supported, isTrue);
      latch.observe(present: false);
      expect(await latch.supported, isFalse);
    });

    test(
      'and an unknown manifest falls to the latch\'s own whenUnknown',
      () async {
        for (final whenUnknown in [true, false]) {
          final s = service(
            repo: 'vmhomelab/Printbuddy',
            version: '0.2.5.7b1',
            manifest: (_) async => null,
          );
          final latch = ObservedCapability(
            ServerFeature.queueTodo,
            s,
            whenUnknown: whenUnknown,
          );

          expect(await latch.supported, whenUnknown);
        }
      },
    );
  });

  group('a screen watching the gate', () {
    late Completer<ServerManifest?> landing;
    late ProviderContainer container;

    ProviderContainer build(ServerFlavor flavor) {
      landing = Completer();
      final dio = Dio();
      final s = ServerVersionService(dio);
      container = ProviderContainer(
        retry: neverRetry,
        overrides: [
          serverProfileOverride(
            ServerProfile(
              baseUrl: 'http://s',
              authMode: AuthMode.none,
              flavor: flavor,
            ),
          ),
          // A Printbuddy has no `ServerVersion`; the table is not asked.
          serverVersionProvider.overrideWith((ref) async => null),
          serverManifestProvider.overrideWith((ref) => landing.future),
          queueRepositoryProvider.overrideWithValue(QueueRepository(dio, s)),
        ],
      );
      addTearDown(container.dispose);
      return container;
    }

    AsyncValue<bool> read() {
      container.listen(queueTodoSupportedProvider, (_, _) {});
      return container.read(queueTodoSupportedProvider);
    }

    test('rebuilds when the manifest lands, with no latch listening', () async {
      build(ServerFlavor.printbuddy);
      expect(read().isLoading, isTrue, reason: 'waiting for the document');

      landing.complete(manifest((_) => true));
      await pumpEventQueue();

      expect(read(), const AsyncData(true));
    });

    test('a manifest that says no is no', () async {
      build(ServerFlavor.printbuddy);
      read();

      landing.complete(manifest((f) => f != ServerFeature.queueTodo));
      await pumpEventQueue();

      expect(read(), const AsyncData(false));
    });

    test('a manifest that never comes is the latch\'s whenUnknown', () async {
      build(ServerFlavor.printbuddy);
      read();

      landing.complete(null);
      await pumpEventQueue();

      // `queueTodo` hides until something says otherwise.
      expect(read(), const AsyncData(false));
    });

    test(
      'a Bambuddy waits for its version only, and never reads the manifest',
      () async {
        build(ServerFlavor.bambuddy);
        read();
        await pumpEventQueue();

        // No version, so `queueTodo`'s own whenUnknown: hidden. The manifest is
        // still pending and nothing waited for it.
        expect(read(), const AsyncData(false));
        expect(landing.isCompleted, isFalse);
      },
    );
  });

  group('the manifest handle of a service', () {
    test('is read once for every capability that asks', () async {
      var reads = 0;
      final s = service(
        repo: 'vmhomelab/Printbuddy',
        version: '0.2.5.7b1',
        manifest: (_) async {
          reads++;
          return manifest((_) => true);
        },
      );

      for (final f in ServerFeature.values) {
        await s.declares(f);
      }
      await Future.wait([for (final f in ServerFeature.values) s.declares(f)]);

      expect(reads, 1, reason: 'dozens of latches ask, on every call');
    });

    test('and is not read at all by a Bambuddy', () async {
      var reads = 0;
      final s = service(
        repo: 'maziggy/bambuddy',
        version: '1.3.3',
        manifest: (_) async {
          reads++;
          return null;
        },
      );

      await s.declares(ServerFeature.queueTodo);

      expect(reads, 0);
    });

    test(
      'keeps an answer, and asks again for none only after the retry window',
      () async {
        var reads = 0;
        var answer = false;
        final s = service(
          repo: 'vmhomelab/Printbuddy',
          version: '0.2.5.7b1',
          manifest: (_) async {
            reads++;
            return answer ? manifest((_) => true) : null;
          },
        );
        final start = DateTime(2026, 12, 12, 9);

        Future<bool?> at(Duration after) => withClock(
          Clock.fixed(start.add(after)),
          () => s.declares(ServerFeature.queueTodo),
        );

        expect(await at(Duration.zero), isNull);
        expect(await at(const Duration(minutes: 4)), isNull);
        expect(reads, 1, reason: 'inside the window it does not ask again');

        answer = true;
        expect(await at(const Duration(minutes: 6)), isTrue);
        expect(reads, 2);

        expect(await at(const Duration(days: 2)), isTrue);
        expect(
          reads,
          2,
          reason: 'an answer is kept for the life of the service',
        );
      },
    );

    test('a read that is slow does not make a second one', () async {
      final landing = Completer<ServerManifest?>();
      var reads = 0;
      final s = service(
        repo: 'vmhomelab/Printbuddy',
        version: '0.2.5.7b1',
        manifest: (_) {
          reads++;
          return landing.future;
        },
      );

      final asks = [
        s.declares(ServerFeature.queueTodo),
        s.declares(ServerFeature.wled),
      ];
      await pumpEventQueue();
      landing.complete(manifest((_) => true));

      expect(await Future.wait(asks), [true, true]);
      expect(reads, 1);
    });
  });

  group('the provider while the user moves on', () {
    ProviderContainer watched(
      Completer<ServerIdentity?> identity,
      _CountingRepository repository,
    ) {
      final container = ProviderContainer(
        retry: neverRetry,
        overrides: [
          serverProfileProvider.overrideWith(_SwitchableProfile.new),
          serverIdentityProvider.overrideWith((ref) => identity.future),
          serverManifestRepositoryProvider.overrideWithValue(repository),
        ],
      );
      addTearDown(container.dispose);
      // Watched, as a gate on screen does: a rebuild is then run, not dropped.
      container.listen(serverManifestProvider, (_, _) {});
      return container;
    }

    const printbuddyA = ServerProfile(
      baseUrl: 'http://a',
      authMode: AuthMode.none,
      flavor: ServerFlavor.printbuddy,
    );
    const printbuddyB = ServerProfile(
      baseUrl: 'http://b',
      authMode: AuthMode.none,
      flavor: ServerFlavor.printbuddy,
    );
    ServerIdentity? whoever() => ServerIdentity.tryParse({
      'version': '1',
      'repo': 'vmhomelab/Printbuddy',
    });

    test('asks nothing for a profile that is gone', () async {
      final identity = Completer<ServerIdentity?>();
      final repository = _CountingRepository();
      final container = watched(identity, repository);
      final profile =
          container.read(serverProfileProvider.notifier) as _SwitchableProfile;
      profile.swap(printbuddyA);
      await pumpEventQueue();

      profile.swap(null);
      identity.complete(whoever());
      await pumpEventQueue();

      expect(
        repository.loads,
        0,
        reason: 'the server it was started for is not the one now',
      );
      expect(container.read(serverManifestProvider).value, isNull);
    });

    test(
      'asks nothing of the server it moved to for the one it left',
      () async {
        final identity = Completer<ServerIdentity?>();
        final repository = _CountingRepository();
        final container = watched(identity, repository);
        final profile =
            container.read(serverProfileProvider.notifier)
                as _SwitchableProfile;
        profile.swap(printbuddyA);
        await pumpEventQueue();

        profile.swap(printbuddyB);
        identity.complete(whoever());
        await pumpEventQueue();

        expect(repository.addresses, [
          'http://b',
        ], reason: 'never the address it began with');
      },
    );
  });
}

class _SwitchableProfile extends ServerProfileNotifier {
  @override
  ServerProfile? build() => null;

  void swap(ServerProfile? next) => state = next;
}

class _CountingRepository implements ServerManifestRepository {
  int loads = 0;
  final addresses = <String>[];

  @override
  Future<ServerManifest?> load({
    required String baseUrl,
    required ServerFlavor flavor,
    ServerIdentity? identity,
  }) async {
    loads++;
    addresses.add(baseUrl);
    return null;
  }

  @override
  void dispose() {}

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName}');
}
