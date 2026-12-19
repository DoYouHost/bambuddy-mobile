import 'package:bambuddy_mobile/core/models/process_option.dart';
import 'package:bambuddy_mobile/core/slicer/filament_slot_options.dart';
import 'package:flutter_test/flutter_test.dart';

ProcessOption _option(String key, {OptionType type = OptionType.coInt}) =>
    ProcessOption(key: key, type: type, mode: OptionMode.simple, label: key);

void main() {
  group('namesFilamentSlot', () {
    test('is true for every key the server panel treats the same way', () {
      // The set is copied from `SlicerSettingsPanel.tsx`; if it drifts, one of
      // the two front ends offers a slot picker the other does not.
      for (final key in filamentSlotOptionKeys) {
        expect(namesFilamentSlot(_option(key)), isTrue, reason: key);
      }
      expect(filamentSlotOptionKeys, hasLength(8));
    });

    test('is false for the wipe tower, whose 0 means something else', () {
      // "Whichever is available, preferring non-soluble" is not "the region's own
      // filament", so it must not be offered as "Default".
      expect(namesFilamentSlot(_option('wipe_tower_filament')), isFalse);
    });

    test('is false for an ordinary integer option', () {
      expect(namesFilamentSlot(_option('wall_loops')), isFalse);
    });

    test('is false when one of the keys stops being a plain int', () {
      // A re-vendor can change a type. The generic control for whatever it became
      // is a safer answer than a slot dropdown over a value that is no longer a
      // slot index.
      expect(
        namesFilamentSlot(_option('support_filament', type: OptionType.coEnum)),
        isFalse,
      );
    });
  });

  group('FilamentSlotChoice', () {
    test('is used by the plate unless told otherwise', () {
      // Marking is only ever honest when the server discriminated, so the
      // no-argument reading has to be the unmarked one.
      expect(const FilamentSlotChoice(slot: 1, label: 'PLA').unused, isFalse);
    });
  });

  group('processFilamentSlots', () {
    test('names every slot a region picker names', () {
      expect(
        processFilamentSlots({
          'outer_wall_filament_id': 2,
          'inner_wall_filament_id': '3',
          'top_surface_filament_id': 0,
          'sparse_infill_filament_id': ['4'],
        }),
        {2, 3, 4},
      );
    });

    test('a value that is not a finite whole number names no slot', () {
      // `Number.isInteger` is false for these on the web; `truncate` would throw.
      for (final odd in [
        'Infinity',
        '-Infinity',
        'NaN',
        '1e999',
        double.infinity,
        double.nan,
        2.5,
        -1,
        'x',
      ]) {
        expect(
          processFilamentSlots({'outer_wall_filament_id': odd}),
          isEmpty,
          reason: '$odd',
        );
      }
    });

    test('the support slots count only while supports are on', () {
      const picked = {'support_filament': 3, 'support_interface_filament': 4};
      expect(processFilamentSlots(picked), isEmpty);
      for (final off in [false, 0, '0', 'false', 'False', '']) {
        expect(
          processFilamentSlots({...picked, 'enable_support': off}),
          isEmpty,
          reason: '$off',
        );
      }
      for (final on in [
        true,
        1,
        '1',
        'true',
        ['1'],
      ]) {
        expect(processFilamentSlots({...picked, 'enable_support': on}), {
          3,
          4,
        }, reason: '$on');
      }
    });

    test('nothing that is not a positive whole number names a slot', () {
      expect(
        processFilamentSlots({
          'outer_wall_filament_id': -1,
          'inner_wall_filament_id': 1.5,
          'top_surface_filament_id': 'x',
          'bottom_surface_filament_id': null,
          'internal_solid_filament_id': ['1', '2'],
          'sparse_infill_filament_id': true,
        }),
        {1},
        reason: 'only the bool, which the web reads as 1 as well',
      );
    });
  });
}
