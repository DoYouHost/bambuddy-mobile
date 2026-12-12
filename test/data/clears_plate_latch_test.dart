import 'package:bambuddy_mobile/core/api/api_client.dart';
import 'package:bambuddy_mobile/core/settings/server_profile.dart';
import 'package:bambuddy_mobile/providers.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers.dart';

/// An unanswered path gets `{}`, so without a version only a payload can open
/// the gate.
ProviderContainer _container(Map<String, Object> answers) {
  final dio = Dio(BaseOptions(baseUrl: fakeServerBaseUrl))
    ..interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) => handler.resolve(
          Response(
            requestOptions: options,
            statusCode: 200,
            data: answers[options.path] ?? <String, dynamic>{},
          ),
        ),
      ),
    );
  final container = ProviderContainer(
    retry: neverRetry,
    overrides: [
      fakeServerProfileOverride(),
      apiClientProvider.overrideWithValue(
        ApiClient(
          profile: const ServerProfile(
            baseUrl: fakeServerBaseUrl,
            authMode: AuthMode.none,
          ),
          credentials: InMemoryCredentialsStore(),
          dio: dio,
        ),
      ),
    ],
  );
  addTearDown(container.dispose);
  container.listen(clearsPlateProvider, (_, _) {});
  return container;
}

List<Object> _rows({required bool carries}) => <Object>[
  <String, dynamic>{'id': 1, if (carries) 'clears_plate': false},
];

void main() {
  const files = '/api/v1/library/files';
  const queue = '/api/v1/queue/';

  test('a file listing opens the gate the print form reads', () async {
    final c = _container({files: _rows(carries: true), queue: <Object>[]});

    await c.read(libraryRepositoryProvider).listFiles();
    await c.read(queueRepositoryProvider).fetch();

    expect(c.read(clearsPlateProvider).value ?? false, isTrue);
  });

  test('a queue listing opens the gate the file screens read', () async {
    final c = _container({files: <Object>[], queue: _rows(carries: true)});

    await c.read(queueRepositoryProvider).fetch();
    await c.read(libraryRepositoryProvider).listFiles();

    expect(c.read(clearsPlateProvider).value ?? false, isTrue);
  });

  // A version that has the feature, so only what the rows say can shut it.
  const version = '/api/v1/updates/version';
  const claiming = <String, Object>{
    'version': '1.3.3',
    'repo': 'maziggy/bambuddy',
  };

  test('a row without the key shuts it, whatever the version says', () async {
    final c = _container({version: claiming, files: _rows(carries: false)});

    await c.read(libraryRepositoryProvider).listFiles();
    await pumpEventQueue();

    expect(c.read(clearsPlateProvider).value, isFalse);
  });

  test('stays shut with neither a row nor a version', () async {
    final c = _container({files: <Object>[]});

    await c.read(libraryRepositoryProvider).listFiles();
    await pumpEventQueue();

    expect(c.read(clearsPlateProvider).value, isFalse);
  });

  test('stays shut on a version from before the feature', () async {
    final c = _container({
      version: <String, Object>{'version': '1.3.2', 'repo': 'maziggy/bambuddy'},
      files: <Object>[],
    });

    await c.read(libraryRepositoryProvider).listFiles();
    await pumpEventQueue();

    expect(c.read(clearsPlateProvider).value, isFalse);
  });

  test('another server starts with nothing heard', () async {
    final c = _container({files: _rows(carries: true)});
    await c.read(libraryRepositoryProvider).listFiles();
    expect(c.read(clearsPlateProvider).value, isTrue);

    // What a changed server profile rebuilds.
    c.invalidate(serverVersionServiceProvider);
    await pumpEventQueue();

    expect(c.read(clearsPlateProvider).value, isFalse);
  });

  test('with no row to read, the version decides', () async {
    final c = _container({version: claiming, files: <Object>[]});

    await c.read(libraryRepositoryProvider).listFiles();
    await pumpEventQueue();

    expect(c.read(clearsPlateProvider).value, isTrue);
  });
}
