import 'package:bambuddy_mobile/core/slicer/filament_settings.dart';
import 'package:flutter_test/flutter_test.dart';

FilamentSettingSpec spec(String key) =>
    filamentSettingSpecs.firstWhere((s) => s.key == key);

FilamentSettingProblem? problem(String key, String? raw) =>
    filamentSettingProblem(spec(key), raw);

void main() {
  group('filamentSettingProblem', () {
    test('accepts the values at both ends of each range', () {
      expect(problem(nozzleTemperatureKey, '165'), isNull);
      expect(problem(nozzleTemperatureKey, '360'), isNull);
      expect(problem(nozzleTemperatureFirstLayerKey, '165'), isNull);
      expect(problem(nozzleTemperatureFirstLayerKey, '360'), isNull);
      expect(problem(flowRatioKey, '2'), isNull);
      expect(problem(flowRatioKey, '0.001'), isNull);
      expect(problem(retractionLengthKey, '0'), isNull);
      expect(problem(retractionLengthKey, '20'), isNull);
      expect(problem(maxVolumetricSpeedKey, '200'), isNull);
      expect(problem(maxVolumetricSpeedKey, '0.1'), isNull);
    });

    test('refuses one step past each end', () {
      expect(
        problem(nozzleTemperatureKey, '164'),
        FilamentSettingProblem.outOfRange,
      );
      expect(
        problem(nozzleTemperatureKey, '361'),
        FilamentSettingProblem.outOfRange,
      );
      expect(problem(flowRatioKey, '2.01'), FilamentSettingProblem.outOfRange);
      expect(
        problem(retractionLengthKey, '-0.1'),
        FilamentSettingProblem.outOfRange,
      );
      expect(
        problem(retractionLengthKey, '20.1'),
        FilamentSettingProblem.outOfRange,
      );
      expect(
        problem(maxVolumetricSpeedKey, '200.5'),
        FilamentSettingProblem.outOfRange,
      );
    });

    test('a flow ratio or a speed of zero extrudes nothing and is refused', () {
      expect(problem(flowRatioKey, '0'), FilamentSettingProblem.outOfRange);
      expect(problem(flowRatioKey, '0.0'), FilamentSettingProblem.outOfRange);
      expect(
        problem(maxVolumetricSpeedKey, '0'),
        FilamentSettingProblem.outOfRange,
      );
      // Retraction of 0 is how it is switched off.
      expect(problem(retractionLengthKey, '0'), isNull);
    });

    test('a temperature is a whole number, however it is written', () {
      expect(
        problem(nozzleTemperatureKey, '250.5'),
        FilamentSettingProblem.notWhole,
      );
      expect(problem(nozzleTemperatureKey, '250.0'), isNull);
      expect(problem(nozzleTemperatureKey, '2.5e2'), isNull);
      expect(problem(nozzleTemperatureKey, '25e1'), isNull);
      expect(problem(flowRatioKey, '0.95'), isNull);
    });

    test('empty and blank input is no problem: the field is untouched', () {
      expect(problem(nozzleTemperatureKey, null), isNull);
      expect(problem(nozzleTemperatureKey, ''), isNull);
      expect(problem(nozzleTemperatureKey, '   '), isNull);
    });

    test('reads what the server reads and nothing else', () {
      for (final ok in ['245', ' 245 ', '+245', '245.', '2.45e2', '.5']) {
        // ".5" is a number; whether it is in range is the next question.
        expect(
          problem(flowRatioKey, ok) == FilamentSettingProblem.notNumber,
          isFalse,
          reason: ok,
        );
      }
      for (final bad in [
        'abc',
        '0x10',
        '1_000',
        'inf',
        'nan',
        '1e999',
        '--5',
        '2,5',
        '١٢٣',
        '245°C',
        '1 000',
        '.',
        'e5',
      ]) {
        expect(
          problem(nozzleTemperatureKey, bad),
          FilamentSettingProblem.notNumber,
          reason: bad,
        );
      }
    });
  });

  group('slotFilamentSettings', () {
    test('takes the file value of what is ticked, a typed value wins', () {
      final merged = slotFilamentSettings(
        {nozzleTemperatureKey: '245', flowRatioKey: '0.95'},
        const SlotFilamentSettings(
          typed: {flowRatioKey: ' 0.97 '},
          fromFile: {nozzleTemperatureKey, flowRatioKey},
        ),
      );
      expect(merged, {nozzleTemperatureKey: '245', flowRatioKey: '0.97'});
    });

    test('an unticked file value and a blank typed one count for nothing', () {
      expect(
        slotFilamentSettings({
          nozzleTemperatureKey: '245',
        }, const SlotFilamentSettings(typed: {flowRatioKey: '  '})),
        isEmpty,
      );
    });

    test('a tick the file no longer backs carries nothing', () {
      expect(
        slotFilamentSettings({
          nozzleTemperatureKey: '',
        }, const SlotFilamentSettings(fromFile: {nozzleTemperatureKey})),
        isEmpty,
      );
      expect(
        slotFilamentSettings(
          null,
          const SlotFilamentSettings(fromFile: {nozzleTemperatureKey}),
        ),
        isEmpty,
      );
    });
  });

  group('filamentSettingsBody', () {
    const hot = SlotFilamentSettings(typed: {nozzleTemperatureKey: '260'});
    const fromFile = SlotFilamentSettings(
      fromFile: {nozzleTemperatureKey, flowRatioKey},
    );

    test('sends nothing when nothing was set', () {
      final body = filamentSettingsBody(
        slots: const [null, null],
        fileValues: const [null, null],
        used: (_) => true,
      );
      expect(body.keys, isNull);
      expect(body.overrides, isNull);
    });

    test('a blank value in the file is no value: nothing carried by key', () {
      final body = filamentSettingsBody(
        slots: const [fromFile],
        fileValues: const [
          {nozzleTemperatureKey: '', flowRatioKey: '0.95'},
        ],
        used: (_) => true,
      );

      expect(body.keys, [
        [flowRatioKey],
      ]);
      expect(
        slotFilamentSettings(const {
          nozzleTemperatureKey: '',
          flowRatioKey: '0.95',
        }, fromFile),
        {flowRatioKey: '0.95'},
      );
    });

    test('fileValueOf reads nothing for a missing map, key or blank', () {
      expect(fileValueOf(null, nozzleTemperatureKey), isNull);
      expect(fileValueOf(const {}, nozzleTemperatureKey), isNull);
      expect(
        fileValueOf(const {nozzleTemperatureKey: ''}, nozzleTemperatureKey),
        isNull,
      );
      expect(
        fileValueOf(const {nozzleTemperatureKey: '245'}, nozzleTemperatureKey),
        '245',
      );
    });

    test('is positional, and stops after the last slot with something', () {
      final body = filamentSettingsBody(
        slots: const [null, hot, null, null],
        fileValues: const [null, null, null, null],
        used: (_) => true,
      );
      expect(body.overrides, [
        {},
        {nozzleTemperatureKey: '260'},
      ]);
      expect(body.keys, isNull);
    });

    test(
      'carries only the keys of file values that exist, never the values',
      () {
        final body = filamentSettingsBody(
          slots: const [fromFile],
          fileValues: const [
            {nozzleTemperatureKey: '245'},
          ],
          used: (_) => true,
        );
        // The flow ratio was ticked, but this file never changed it.
        expect(body.keys, [
          [nozzleTemperatureKey],
        ]);
        expect(body.overrides, isNull);
      },
    );

    test('a slot the plate does not print sends nothing', () {
      final body = filamentSettingsBody(
        slots: const [hot, fromFile],
        fileValues: const [
          null,
          {nozzleTemperatureKey: '245'},
        ],
        used: (i) => i == 0,
      );
      expect(body.overrides, [
        {nozzleTemperatureKey: '260'},
      ]);
      expect(body.keys, isNull);
    });

    test(
      'a ticked value and a typed one for the same setting go both ways',
      () {
        final body = filamentSettingsBody(
          slots: const [
            SlotFilamentSettings(
              typed: {flowRatioKey: '0.97'},
              fromFile: {flowRatioKey},
            ),
          ],
          fileValues: const [
            {flowRatioKey: '0.95'},
          ],
          used: (_) => true,
        );
        expect(body.keys, [
          [flowRatioKey],
        ]);
        expect(body.overrides, [
          {flowRatioKey: '0.97'},
        ]);
      },
    );
  });

  group('SlotFilamentSettings', () {
    test('compares by value', () {
      expect(
        const SlotFilamentSettings(typed: {flowRatioKey: '1'}),
        const SlotFilamentSettings(typed: {flowRatioKey: '1'}),
      );
      expect(
        const SlotFilamentSettings(typed: {flowRatioKey: '1'}),
        isNot(const SlotFilamentSettings(typed: {flowRatioKey: '1.1'})),
      );
      expect(const SlotFilamentSettings().isEmpty, isTrue);
      expect(
        const SlotFilamentSettings(
          typed: {nozzleTemperatureKey: '999'},
        ).hasProblem,
        isTrue,
      );
    });
  });
}
