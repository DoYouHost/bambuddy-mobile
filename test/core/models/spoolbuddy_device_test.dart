import 'package:bambuddy_mobile/core/models/spoolbuddy_device.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('reads the fields a settings screen needs, dates as UTC', () {
    final d = SpoolBuddyDevice.fromJson({
      'device_id': 'sb-1',
      'hostname': 'bench',
      'online': true,
      'last_seen': '2026-12-29T10:00:00',
      'scan_start_weight': 35,
    });
    expect(d.deviceId, 'sb-1');
    expect(d.hostname, 'bench');
    expect(d.online, isTrue);
    expect(d.lastSeen?.toUtc(), DateTime.utc(2026, 12, 29, 10));
    expect(d.scanStartWeight, 35);
  });

  test('an older server sends no weight', () {
    final d = SpoolBuddyDevice.fromJson({'device_id': 'sb-1'});
    expect(d.scanStartWeight, isNull);
    expect(d.online, isFalse);
    expect(d.lastSeen, isNull);
  });

  test('odd types are tolerated', () {
    final d = SpoolBuddyDevice.fromJson({
      'device_id': ' sb-7 ',
      'hostname': null,
      'last_seen': 'yesterday',
      'scan_start_weight': '45',
    });
    expect(d.deviceId, 'sb-7');
    expect(d.hostname, '');
    expect(d.lastSeen, isNull);
    expect(d.scanStartWeight, 45);
    expect(
      SpoolBuddyDevice.fromJson({'scan_start_weight': []}).scanStartWeight,
      isNull,
    );
  });
}
