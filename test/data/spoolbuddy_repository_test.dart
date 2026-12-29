import 'package:bambuddy_mobile/core/api/api_exceptions.dart';
import 'package:bambuddy_mobile/data/spoolbuddy_repository.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers.dart';

void main() {
  late Dio dio;
  late SpoolBuddyRepository repo;
  late List<RequestOptions> sent;
  late int status;
  late Object? reply;

  setUp(() {
    sent = [];
    status = 200;
    reply = null;
    dio = testDio()
      ..interceptors.add(
        InterceptorsWrapper(
          onRequest: (options, handler) {
            sent.add(options);
            final response = Response<dynamic>(
              requestOptions: options,
              statusCode: status,
              data: reply,
            );
            status < 300
                ? handler.resolve(response)
                : handler.reject(
                    DioException.badResponse(
                      statusCode: status,
                      requestOptions: options,
                      response: response,
                    ),
                  );
          },
        ),
      );
    repo = SpoolBuddyRepository(dio);
  });

  test('lists the devices, dropping rows that are none', () async {
    reply = <dynamic>[
      'junk',
      {'hostname': 'no id'},
      {'device_id': 'sb-1'},
    ];
    expect((await repo.devices()).map((d) => d.deviceId), ['sb-1']);
    expect(sent.single.path, '/api/v1/spoolbuddy/devices');
  });

  test('a server without the routes, or a refusal, has no devices', () async {
    for (final code in [404, 403]) {
      status = code;
      expect(await repo.devices(), isEmpty, reason: '$code');
    }
  });

  test('a server error is still an error', () async {
    status = 500;
    await expectLater(repo.devices(), throwsA(isA<AppApiException>()));
  });

  test('sends the weight to the encoded device', () async {
    reply = <String, dynamic>{'status': 'ok', 'scan_start_weight': 35};
    expect(await repo.setScanStartWeight('a b/c?d', 35), 35);
    expect(sent.single.method, 'PUT');
    expect(sent.single.path, '/api/v1/spoolbuddy/devices/a%20b%2Fc%3Fd/scale');
    expect(sent.single.data, {'scan_start_weight': 35});
  });

  test('a refused write is an error', () async {
    for (final code in [403, 404, 422]) {
      status = code;
      await expectLater(
        repo.setScanStartWeight('sb-1', 35),
        throwsA(isA<AppApiException>()),
        reason: '$code',
      );
    }
  });
}
