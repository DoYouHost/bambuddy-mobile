import 'package:bambuddy_mobile/core/models/liveview_camera.dart';
import 'package:bambuddy_mobile/core/models/printer.dart';
import 'package:bambuddy_mobile/core/models/printer_status.dart';
import 'package:flutter_test/flutter_test.dart';

const _both = [LiveviewCamera.chamber, LiveviewCamera.birdseye];

PrinterStatus _status([Map<String, dynamic> extra = const {}]) =>
    PrinterStatus.fromJson({'id': 1, 'connected': true, ...extra});

PrinterStatus _live() => _status({
  'cameras': ['chamber', 'birdseye'],
  'active_camera': 'birdseye',
});

void main() {
  group('the status', () {
    test('a camera listed twice is one camera', () {
      expect(LiveviewCamera.listFromWire(['chamber', 'chamber']), [
        LiveviewCamera.chamber,
      ]);
      expect(LiveviewCamera.listFromWire(['birdseye', 'chamber', 'birdseye']), [
        LiveviewCamera.birdseye,
        LiveviewCamera.chamber,
      ]);
    });

    test('parses, drops unknown names, tolerates junk', () {
      expect(_live().cameras, _both);
      expect(_live().activeCamera, LiveviewCamera.birdseye);
      expect(_status().cameras, isNull);
      expect(_status().activeCamera, isNull);
      expect(_status({'cameras': <Object>[]}).cameras, isEmpty);
      expect(_status({'cameras': 'chamber'}).cameras, isNull);
      final odd = _status({
        'cameras': ['chamber', 'nozzle', 7, null],
        'active_camera': 'nozzle',
      });
      expect(odd.cameras, [LiveviewCamera.chamber]);
      expect(odd.activeCamera, isNull);
    });

    test('a frame\'s own answer wins, null and empty included', () {
      final merged = _status({'cameras': <Object>[]}).mergedWith(_live());
      expect(merged.cameras, isEmpty);
      expect(merged.activeCamera, isNull);
    });

    test('equality sees both fields', () {
      expect(_live(), _live());
      expect(_live(), isNot(_live().withActiveCamera(LiveviewCamera.chamber)));
      expect(_live().withActiveCamera(null).activeCamera, isNull);
      expect(_status(), isNot(_status({'cameras': <Object>[]})));
    });

    test('a released plate gate keeps the cameras', () {
      final cleared = _live().plateGateCleared();
      expect(cleared.cameras, _both);
      expect(cleared.activeCamera, LiveviewCamera.birdseye);
    });

    test('offline keeps the hardware, not which one is live', () {
      final offline = _status({
        'connected': false,
        'cameras': ['chamber', 'birdseye'],
        'active_camera': 'birdseye',
      }).mergedWith(_live());
      expect(offline.cameras, _both);
      expect(offline.activeCamera, isNull);
    });
  });

  test('a camera switch keeps the air purifier on the status', () {
    final status = PrinterStatus.fromJson({
      'id': 1,
      'connected': true,
      'cameras': ['chamber', 'birdseye'],
      'active_camera': 'chamber',
      'air_purifier': {'mode': 'auto', 'pm25': 12},
    }).withActiveCamera(LiveviewCamera.birdseye);
    expect(status.activeCamera, LiveviewCamera.birdseye);
    expect(status.airPurifier?.pm25, 12);
  });

  test('a printer row says whether its server has the detection camera', () {
    Printer row([Map<String, dynamic> extra = const {}]) =>
        Printer.fromJson({'id': 1, 'name': 'H2D', ...extra});

    expect(row().servesDetectionCamera, isFalse);
    final chamber = row({
      'detection_camera': null,
      'detection_camera_at_print_start': false,
    });
    expect(chamber.servesDetectionCamera, isTrue);
    expect(chamber.detectionCamera, isNull);
    final p = row({
      'detection_camera': 'birdseye',
      'detection_camera_at_print_start': true,
    });
    expect(p.detectionCamera, LiveviewCamera.birdseye);
    expect(p.detectionCameraAtPrintStart, isTrue);
  });
}
