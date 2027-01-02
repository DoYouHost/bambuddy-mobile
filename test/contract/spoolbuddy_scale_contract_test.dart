import 'package:bambuddy_mobile/core/api/api_exceptions.dart';
import 'package:bambuddy_mobile/core/api/endpoints.dart';
import 'package:bambuddy_mobile/core/models/api_key.dart';
import 'package:bambuddy_mobile/core/models/spoolbuddy_device.dart';
import 'package:bambuddy_mobile/data/spoolbuddy_repository.dart';
import 'package:bambuddy_mobile/features/settings/spoolbuddy_providers.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import 'contract_harness.dart';
import 'sent_writes.dart';

/// The SpoolBuddy list and the scan start weight (#4078). A server without the
/// setting sends no field and has no write route; there the app offers nothing.
void main() {
  // Printbuddy has no SpoolBuddy routes at all.
  group('spoolbuddy scale', skip: flavorSkipReason('bambuddy'), () {
    late Dio dio;
    late SpoolBuddyRepository repo;
    // A slash-free id with characters the path has to encode.
    final id = 'contract sb ${DateTime.now().microsecondsSinceEpoch}';
    const devices = '/api/v1/spoolbuddy/devices';

    Future<SpoolBuddyDevice> device() async =>
        (await repo.devices()).singleWhere((d) => d.deviceId == id);

    Future<int?> putStatus(String deviceId, int grams) async =>
        (await dio.put<dynamic>(
          Endpoints.spoolbuddyDeviceScale(deviceId),
          data: {'scan_start_weight': grams},
          options: Options(validateStatus: (_) => true),
        )).statusCode;

    setUpAll(() async {
      dio = await authenticatedDio();
      repo = SpoolBuddyRepository(dio);
      await dio.post<dynamic>(
        '$devices/register',
        data: {
          'device_id': id,
          'hostname': 'contract',
          'ip_address': '1.2.3.4',
        },
      );
    });

    tearDownAll(
      () => dio.delete<dynamic>('$devices/${Uri.encodeComponent(id)}'),
    );

    test('a registered device is listed, and the weight is stored where the '
        'server has one', () async {
      final listed = await device();
      expect(listed.lastSeen, isNotNull);
      final container = contractContainer(dio);
      final list = container.listen(spoolbuddyDevicesProvider, (_, _) {});
      await container.read(spoolbuddyDevicesProvider.future);

      if (listed.scanStartWeight == null) {
        expect(container.read(scanWeightDevicesProvider), isEmpty);
        expect(await putStatus(id, 35), anyOf(404, 405));
        return;
      }

      expect(
        container.read(scanWeightDevicesProvider).map((d) => d.deviceId),
        contains(id),
      );
      // What the screen's buttons send, to this device's own path.
      final [sent] = recordedWrites('spoolbuddy_weight');
      final [answer] = await replayWrites(dio, [
        (
          method: sent.method,
          path: sent.path.replaceFirst('sb-1', Uri.encodeComponent(id)),
          body: sent.body,
          query: sent.query,
        ),
      ]);
      expect(answer.statusCode, 200, reason: '${answer.data}');
      expect((await device()).scanStartWeight, 30);
      expect(await repo.setScanStartWeight(id, 35), 35);
      expect((await device()).scanStartWeight, 35);
      for (final grams in [4, 255, 7]) {
        expect(await putStatus(id, grams), 422, reason: '$grams');
      }
      expect(await putStatus(id, 5), 200);
      expect(await putStatus(id, 250), 200);
      expect(await putStatus('nobody-here', 20), 404);
      list.close();
    });

    test(
      'an API key without inventory rights reads but cannot write',
      () async {
        final listed = await device();
        final key = SpoolBuddyRepository(
          await contractApiKeyDio(dio, {ApiKeyScope.readStatus}),
        );
        expect((await key.devices()).map((d) => d.deviceId), contains(id));
        if (listed.scanStartWeight == null) return;
        await expectLater(
          key.setScanStartWeight(id, 40),
          throwsA(isA<AppApiException>()),
        );
        expect((await device()).scanStartWeight, listed.scanStartWeight);
      },
    );
  });
}
