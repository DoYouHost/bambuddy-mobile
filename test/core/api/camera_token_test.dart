import 'dart:async';

import 'package:bambuddy_mobile/core/api/api_exceptions.dart';
import 'package:bambuddy_mobile/core/api/camera_token.dart';
import 'package:bambuddy_mobile/providers.dart';
import 'package:clock/clock.dart';
import 'package:dio/dio.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http_mock_adapter/http_mock_adapter.dart';

import '../../helpers.dart';

const _baseUrl = 'http://s.local:8000';
const _tokenPath = '/api/v1/printers/camera/stream-token';

void main() {
  late Dio dio;
  late DioAdapter adapter;
  late CameraTokenService service;

  setUp(() {
    dio = Dio(BaseOptions(baseUrl: _baseUrl));
    adapter = mockServer(dio);
    service = CameraTokenService(dio);
  });

  group('token()', () {
    test('mints and returns a token from the server', () async {
      adapter.onPost(
        _tokenPath,
        (server) => server.reply(200, {'token': 'abc'}),
      );

      final result = await service.token();
      expect(result, 'abc');
    });

    test('a second attempt uses the cache (the same token)', () async {
      adapter.onPost(
        _tokenPath,
        (server) => server.reply(200, {'token': 'abc'}),
      );

      final first = await service.token();
      // The second call makes no network request — the adapter has no
      // second entry for this path, but the token should come back from cache.
      final second = await service.token();
      expect(second, first);
      expect(second, 'abc');
    });

    test(
      'a token past its lifetime is minted again, not served from cache',
      () async {
        // The cache keeps a token for 55 minutes. Nothing used to exercise the
        // far side of that: the service read the wall clock, so the only way to
        // reach the lapse was to wait for it.
        // Answered from an interceptor rather than the mock adapter: the
        // adapter's route handler runs once, when the route is declared, so it
        // cannot hand out a different token to the second request.
        var minted = 0;
        dio.interceptors.add(
          InterceptorsWrapper(
            onRequest: (options, handler) {
              minted++;
              handler.resolve(
                Response(
                  requestOptions: options,
                  statusCode: 200,
                  data: {'token': 'abc$minted'},
                ),
              );
            },
          ),
        );

        final issued = DateTime(2026, 9, 3, 12);
        expect(await withClock(Clock.fixed(issued), service.token), 'abc1');
        expect(
          await withClock(
            Clock.fixed(issued.add(const Duration(minutes: 54))),
            service.token,
          ),
          'abc1',
          reason: 'still inside the lifetime',
        );
        expect(
          await withClock(
            Clock.fixed(issued.add(const Duration(minutes: 56))),
            service.token,
          ),
          'abc2',
        );
      },
    );

    test(
      'malformed (no token field) → ApiException malformedResponse',
      () async {
        adapter.onPost(_tokenPath, (server) => server.reply(200, {}));

        await expectLater(
          service.token(),
          throwsA(
            isA<ApiException>().having(
              (e) => e.code,
              'code',
              AppErrorCode.malformedResponse,
            ),
          ),
        );
      },
    );

    test(
      'malformed (token is not a string) → ApiException malformedResponse',
      () async {
        adapter.onPost(
          _tokenPath,
          (server) => server.reply(200, {'token': 123}),
        );

        await expectLater(
          service.token(),
          throwsA(
            isA<ApiException>().having(
              (e) => e.code,
              'code',
              AppErrorCode.malformedResponse,
            ),
          ),
        );
      },
    );

    test('a refused route surfaces with the status the server sent', () async {
      // A bambuddy without the route answers a POST with 405 (the SPA
      // catch-all is GET-only), so reporting a flat 404 here would put a
      // status the server never sent into the log the bug report carries.
      adapter.onPost(_tokenPath, (server) => server.reply(405, {}));

      await expectLater(
        service.token(),
        throwsA(isA<ApiException>().having((e) => e.statusCode, 'status', 405)),
      );
    });

    test('a network error → AppApiException', () async {
      adapter.onPost(
        _tokenPath,
        (server) => server.throws(
          500,
          DioException(
            requestOptions: RequestOptions(path: _tokenPath),
            type: DioExceptionType.connectionError,
          ),
        ),
      );

      await expectLater(service.token(), throwsA(isA<AppApiException>()));
    });
  });

  group('cameraTokenProvider after a mint that failed', () {
    /// How many mints were asked for: at once, just before the wait is over,
    /// and just after it.
    List<int> mintsOver(AppApiException error) {
      final counts = <int>[];
      fakeAsync((async) {
        final service = _FailingOnce(error);
        final container = ProviderContainer(
          retry: neverRetry,
          overrides: [cameraTokenServiceProvider.overrideWithValue(service)],
        );
        final heard = container.listen(cameraTokenProvider, (_, _) {});
        void step(Duration by) {
          async.elapse(by);
          counts.add(service.mints);
        }

        step(Duration.zero);
        expect(heard.read().hasError, isTrue);
        step(pictureTokenRetryAfter - const Duration(seconds: 1));
        step(const Duration(seconds: 2));
        expect(heard.read().value, counts.last == 2 ? 'abc' : null);
        step(pictureTokenRetryAfter * 3);
        container.dispose();
      });
      return counts;
    }

    test('asks again once the connection or the server may be back', () {
      const lost = NetworkException(AppErrorCode.serverUnreachable);
      const down = ApiException(AppErrorCode.badResponse, statusCode: 502);
      expect(mintsOver(lost), [1, 1, 2, 2]);
      expect(mintsOver(down), [1, 1, 2, 2]);
    });

    test('does not outlive its container', () {
      fakeAsync((async) {
        final container = ProviderContainer(
          retry: neverRetry,
          overrides: [
            cameraTokenServiceProvider.overrideWithValue(
              _FailingOnce(
                const NetworkException(AppErrorCode.serverUnreachable),
              ),
            ),
          ],
        )..listen(cameraTokenProvider, (_, _) {});
        async.flushMicrotasks();
        expect(async.pendingTimers, hasLength(1));
        container.dispose();
        expect(async.pendingTimers, isEmpty);
      });
    });

    test('a mint given up on asks for nothing when it fails', () {
      fakeAsync((async) {
        final gate = Completer<void>();
        final errors = <Object>[];
        final container = ProviderContainer(
          retry: neverRetry,
          overrides: [
            cameraTokenServiceProvider.overrideWithValue(
              _FailingOnce(
                const NetworkException(AppErrorCode.serverUnreachable),
                gate: gate,
              ),
            ),
          ],
        );
        runZonedGuarded(() {
          container.listen(cameraTokenProvider, (_, _) {});
          async.elapse(Duration.zero);
          container.invalidate(cameraTokenProvider);
          async.elapse(Duration.zero);
          gate.complete();
          async.elapse(Duration.zero);
        }, (e, _) => errors.add(e));
        expect(container.read(cameraTokenProvider).value, 'abc');
        expect(async.pendingTimers, isEmpty);
        expect(errors, isEmpty);
        container.dispose();
      });
    });

    test('leaves a refusal alone', () {
      const refused = AuthException(AppErrorCode.forbidden);
      const odd = ApiException(AppErrorCode.badResponse, statusCode: 422);
      expect(mintsOver(refused), [1, 1, 1, 1]);
      expect(mintsOver(odd), [1, 1, 1, 1]);
    });
  });
}

class _FailingOnce extends CameraTokenService {
  _FailingOnce(this.error, {this.gate}) : super(Dio());

  /// Holds the failure back.
  final Completer<void>? gate;

  final AppApiException error;
  int mints = 0;

  @override
  Future<String> token({bool forceRefresh = false}) async {
    if (++mints > 1) return 'abc';
    await gate?.future;
    throw error;
  }
}
