import 'package:bambuddy_mobile/core/demo/demo_backend.dart';
import 'package:bambuddy_mobile/core/models/spoolbuddy_device.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final backend = DemoBackend.fresh();

  List<SpoolBuddyDevice> devices() => [
    for (final row
        in backend
                .handle('GET', Uri.parse('/api/v1/spoolbuddy/devices'), null)
                .body!
            as List)
      SpoolBuddyDevice.fromJson(row as Map<String, dynamic>),
  ];

  int put(String id, Object? grams) => backend.handle(
    'PUT',
    Uri.parse('/api/v1/spoolbuddy/devices/$id/scale'),
    {'scan_start_weight': grams},
  ).status;

  test('serves devices with a scale and keeps a written weight', () {
    final first = devices().first;
    expect(put(first.deviceId, 45), 200);
    expect(devices().first.scanStartWeight, 45);
  });

  test('refuses what the server refuses', () {
    final id = devices().first.deviceId;
    for (final grams in [4, 255, 7, 0, null, '20']) {
      expect(put(id, grams), 422, reason: '$grams');
    }
    expect(put(id, 5), 200);
    expect(put(id, 250), 200);
    expect(put('nobody', 20), 404);
  });
}
