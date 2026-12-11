import 'package:bambuddy_mobile/core/api/api_exceptions.dart';
import 'package:bambuddy_mobile/core/api/capabilities/server_identity.dart';
import 'package:bambuddy_mobile/core/api/server_version.dart';
import 'package:bambuddy_mobile/core/api/server_version_service.dart';
import 'package:bambuddy_mobile/core/printers/bed_jog.dart';
import 'package:bambuddy_mobile/data/printer_commands_repository.dart';
import 'package:bambuddy_mobile/providers.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _OpenApi implements PrinterCommandsRepository {
  _OpenApi(this.answer);

  /// The decoded document, or an exception to throw.
  Object? answer;
  int fetches = 0;

  @override
  Future<Object?> fetchOpenApi() async {
    fetches++;
    if (answer is Exception) throw answer!;
    return answer;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName}');
}

/// A server whose version can change under a running app; `null` is a read
/// that failed.
class _Version extends ServerVersionService {
  _Version(this.answer, this.repo) : super(Dio());

  String? answer;
  String repo;

  @override
  Future<ServerIdentity?> refreshIdentity() async => answer == null
      ? null
      : ServerIdentity.tryParse({'version': answer, 'repo': repo});

  @override
  Future<ServerVersion?> current() =>
      throw StateError('a cached read could be from before an upgrade');
}

const _fixedDoc = {
  'paths': {
    '/api/v1/printers/{printer_id}/bed-jog': {
      'post': {'summary': 'Bed Jog'},
    },
  },
};

({ProviderContainer container, _Version version, _OpenApi openApi}) setUpServer(
  String? version,
  Object? openApi, {
  String repo = 'maziggy/bambuddy',
}) {
  final v = _Version(version, repo);
  final o = _OpenApi(openApi);
  final container = ProviderContainer(
    retry: neverRetry,
    overrides: [
      serverVersionServiceProvider.overrideWithValue(v),
      printerCommandsRepositoryProvider.overrideWithValue(o),
    ],
  );
  addTearDown(container.dispose);
  return (container: container, version: v, openApi: o);
}

Future<(BedJogConvention, int)> resolve(String? version, Object? answer) async {
  final s = setUpServer(version, answer);
  final convention = await s.container.read(bedJogConventionProvider.future);
  return (convention, s.openApi.fetches);
}

void main() {
  test('a release number decides without fetching the schema', () async {
    expect(await resolve('1.2.5.5', _fixedDoc), (
      BedJogConvention.flippedOnA1,
      0,
    ));
    expect(await resolve('1.2.5.6', null), (BedJogConvention.direct, 0));
  });

  test('1.2.6b1 asks the schema', () async {
    expect(await resolve('1.2.6b1', _fixedDoc), (BedJogConvention.direct, 1));
  });

  test(
    'a failed version read asks the schema, and needs it to say so',
    () async {
      expect(await resolve(null, _fixedDoc), (BedJogConvention.unknown, 1));
    },
  );

  group('on a Printbuddy', () {
    // `0.2.5.7b1` read as a Bambuddy number is "before the flip" and would be
    // direct; the schema's own words are the only evidence that counts.
    const printbuddy = 'vmhomelab/Printbuddy';
    const positive = {
      'paths': {
        '/api/v1/printers/{printer_id}/bed-jog': {
          'post': {
            'description':
                'so no per-model sign translation exists or is needed.',
          },
        },
      },
    };

    test('the version number alone settles nothing', () async {
      final s = setUpServer('0.2.5.7b1', _fixedDoc, repo: printbuddy);
      expect(
        await s.container.read(bedJogConventionProvider.future),
        BedJogConvention.unknown,
      );
      expect(s.openApi.fetches, 1);
    });

    test('the positive sentence opens it', () async {
      final s = setUpServer('0.2.5.7b1', positive, repo: printbuddy);
      expect(
        await s.container.read(bedJogConventionProvider.future),
        BedJogConvention.direct,
      );
    });
  });

  test('a schema that cannot be read leaves the sign unknown', () async {
    expect(
      await resolve(
        '1.2.6b1',
        const NetworkException(AppErrorCode.serverUnreachable),
      ),
      (BedJogConvention.unknown, 1),
    );
    expect(await resolve('1.2.6b1', '<html></html>'), (
      BedJogConvention.unknown,
      1,
    ));
  });

  test(
    'a server upgraded in place is re-read after regained contact',
    () async {
      final s = setUpServer('1.2.5.5', null);
      expect(
        await s.container.read(bedJogConventionProvider.future),
        BedJogConvention.flippedOnA1,
      );

      s.version.answer = '1.2.5.6';
      s.container.read(serverContactEpochProvider.notifier).bump();

      expect(
        await s.container.read(bedJogConventionProvider.future),
        BedJogConvention.direct,
      );
    },
  );

  test('a failed re-read is unknown, never the answer from before', () async {
    final s = setUpServer('1.2.5.5', null);
    await s.container.read(bedJogConventionProvider.future);

    s.version.answer = null;
    s.openApi.answer = const NetworkException(AppErrorCode.serverUnreachable);
    s.container.read(serverContactEpochProvider.notifier).bump();

    expect(
      await s.container.read(bedJogConventionProvider.future),
      BedJogConvention.unknown,
    );
  });
}
