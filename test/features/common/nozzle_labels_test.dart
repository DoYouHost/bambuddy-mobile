import 'package:bambuddy_mobile/core/models/printer_status.dart';
import 'package:bambuddy_mobile/core/printers/nozzle_rack.dart';
import 'package:bambuddy_mobile/features/common/nozzle_labels.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers.dart';

void main() {
  String sliced(String diameter, String volumeType) =>
      slicedNozzleLabel(pl, diameter: diameter, volumeType: volumeType);

  String fitted(String diameter, String type) => fittedNozzleLabel(
    pl,
    NozzleRackSlot(id: 16, nozzleDiameter: diameter, nozzleType: type),
  );

  test('a sliced and a fitted nozzle of one flow read the same', () {
    for (final (name, code, flow) in [
      ('Standard', 'HS01', NozzleFlow.standard),
      ('High Flow', 'HH01', NozzleFlow.highFlow),
      ('TPU High Flow', 'HU01', NozzleFlow.tpuHighFlow),
      ('TPU285', 'HT01', NozzleFlow.tpu285),
      ('E3D High Flow', 'HB01', NozzleFlow.e3dHighFlow),
    ]) {
      final label = '0.4 ${nozzleFlowName(pl, flow)}';
      expect(sliced('0.40', name), label);
      expect(fitted('0.4', code), label);
    }
  });

  test('a flow the app does not know is shown as written', () {
    expect(sliced('0.6', ' Hybrid '), '0.6 Hybrid');
    expect(fitted('0.4', 'HE01'), '0.4 HE01');
    expect(fitted('', 'hardened_steel'), '? hardened_steel');
  });

  test('what nothing states is left out, not guessed', () {
    expect(sliced('0.6', ''), '0.6');
    expect(sliced('', 'High Flow'), pl.nozzleFlowHigh);
    expect(fitted('0.6', ''), '0.6');
  });
}
