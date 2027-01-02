import 'package:bambuddy_mobile/core/models/drying_plan.dart';
import 'package:bambuddy_mobile/core/models/printer_status.dart';
import 'package:flutter_test/flutter_test.dart';

/// `DryingPlanResponse` (server #3892): every key optional on the wire but the
/// ids, tolerant of what an older or newer server leaves out.
void main() {
  Map<String, dynamic> tray(
    int slot, {
    Map<String, dynamic> extra = const {},
  }) => {
    'slot': slot,
    'material': 'PLA',
    'source': 'studio',
    'temp': 55,
    'hours': 8,
    ...extra,
  };

  test('reads a plan the way the server writes it', () {
    final plan = DryingPlan.fromJson({
      'printer_id': 1,
      'ams_id': 0,
      'dryer': 'n3f',
      'printing': false,
      'dryer_slots': null,
      'temp': 55,
      'hours': 8,
      'filament': 'PLA',
      'inlet_safe_temp': 55,
      'pull_out_slots': [2],
      'limiting_slots': [0, 2],
      'longest_slots': [1],
      'trays': [
        tray(0, extra: {'limiting': true, 'name': 'PLA Basic'}),
        tray(1, extra: {'longest': true, 'temp': 65, 'fully_dryable': false}),
        tray(2, extra: {'assigned_not_loaded': true, 'bypass': true}),
      ],
    });

    expect(plan.amsId, 0);
    expect(plan.dryer, 'n3f');
    expect(plan.dryerSlots, isNull);
    expect(plan.temp, 55);
    expect(plan.hours, 8);
    expect(plan.filament, 'PLA');
    expect(plan.inletSafeTemp, 55);
    expect(plan.pullOutSlots, [2]);
    expect(plan.limitingSlots, [0, 2]);
    expect(plan.longestSlots, [1]);
    expect(plan.hasSettings, isTrue);
    expect(plan.trays, hasLength(3));
    expect(plan.tray(0)!.limiting, isTrue);
    expect(plan.tray(0)!.name, 'PLA Basic');
    expect(plan.tray(1)!.longest, isTrue);
    expect(plan.tray(1)!.fullyDryable, isFalse);
    expect(plan.tray(2)!.assignedNotLoaded, isTrue);
    expect(plan.tray(2)!.bypass, isTrue);
    expect(plan.tray(9), isNull);
  });

  test('an empty dryer-slot list is not the same as none', () {
    // None: the dryer heats the whole unit. Empty: an AMS 3H that has not
    // reported its drying zone yet.
    DryingPlan of(Object? slots) => DryingPlan.fromJson({
      'ams_id': 0,
      'printing': false,
      'dryer_slots': ?slots,
    });
    expect(of(null).dryerSlots, isNull);
    expect(of(const <int>[]).dryerSlots, isEmpty);
    expect(of(const [3, 4]).dryerSlots, [3, 4]);
  });

  test('a plan with no settings says so', () {
    final plan = DryingPlan.fromJson({'ams_id': 0, 'printing': true});
    expect(plan.temp, isNull);
    expect(plan.hours, isNull);
    expect(plan.hasSettings, isFalse);
    expect(plan.trays, isEmpty);
    expect(plan.printing, isTrue);
  });

  test(
    'numbers sent as strings and rows that are not objects are tolerated',
    () {
      final plan = DryingPlan.fromJson({
        'ams_id': '1',
        'printing': false,
        'temp': '55',
        'hours': 8.0,
        'pull_out_slots': ['2', 'x', 3],
        'trays': [
          'junk',
          {'slot': '4', 'temp': '60', 'source': 'tag'},
          null,
        ],
      });
      expect(plan.amsId, 1);
      expect(plan.temp, 55);
      expect(plan.hours, 8);
      expect(plan.pullOutSlots, [2, 3]);
      expect(plan.trays, hasLength(1));
      expect(plan.trays.single.slot, 4);
      expect(plan.trays.single.temp, 60);
    },
  );

  test(
    'a tray counts toward the plan only with a source and a temperature',
    () {
      bool counts(Map<String, dynamic> extra) =>
          DryingPlanTray.fromJson({'slot': 0, ...extra}).counts;
      expect(counts({'source': 'studio', 'temp': 55}), isTrue);
      expect(counts({'source': 'studio'}), isFalse);
      expect(counts({'temp': 55}), isFalse);
      expect(counts({}), isFalse);
    },
  );

  test('fully_dryable keeps null apart from false', () {
    bool? dryable(Object? value) => DryingPlanTray.fromJson({
      'slot': 0,
      'fully_dryable': ?value,
    }).fullyDryable;
    expect(dryable(null), isNull);
    expect(dryable(true), isTrue);
    expect(dryable(false), isFalse);
    expect(dryable('no'), isNull);
  });

  group('what a running cycle was started with (AmsUnit)', () {
    test('is read when the server sends it', () {
      final unit = AmsUnit.fromJson({
        'id': 0,
        'dry_time': 300,
        'dry_target_temp': '55',
        'dry_filament': 'PLA',
        'dry_duration_hours': 8,
      });
      expect(unit.dryTargetTemp, 55);
      expect(unit.dryFilament, 'PLA');
      expect(unit.dryDurationHours, 8);
    });

    test(
      'is null for a cycle the server did not start, and before the field',
      () {
        final unit = AmsUnit.fromJson({
          'id': 0,
          'dry_time': 300,
          'dry_target_temp': null,
          'dry_duration_hours': null,
        });
        expect(unit.dryTargetTemp, isNull);
        expect(unit.dryDurationHours, isNull);
        expect(AmsUnit.fromJson({'id': 0}).dryFilament, isNull);
      },
    );
  });
}
