import 'package:bambuddy_mobile/core/ams/drying_plan_notes.dart';
import 'package:bambuddy_mobile/core/models/drying_plan.dart';
import 'package:flutter_test/flutter_test.dart';

/// What the sheet says under the dryer's slots, and what its pickers start from:
/// ported branch by branch from the web's `DryingPlanSummary` and the
/// `dryingPlan` effect in `PrintersPage.tsx`.
void main() {
  DryingPlanTray tray(
    int slot, {
    int? temp = 55,
    int? hours = 8,
    String? source = 'studio',
    String? material = 'PLA',
    bool? fullyDryable,
  }) => DryingPlanTray(
    slot: slot,
    material: material,
    source: source,
    temp: temp,
    hours: hours,
    fullyDryable: fullyDryable,
  );

  DryingPlan plan(
    List<DryingPlanTray> trays, {
    int? temp = 55,
    int? hours = 8,
    int? inletSafeTemp,
    List<int> pullOut = const [],
    List<int> limiting = const [0],
    List<int> longest = const [0],
  }) => DryingPlan(
    amsId: 0,
    printing: false,
    temp: temp,
    hours: hours,
    inletSafeTemp: inletSafeTemp,
    pullOutSlots: pullOut,
    limitingSlots: limiting,
    longestSlots: longest,
    trays: trays,
  );

  group('what the pickers start from', () {
    test('the inlet-safe temperature, not Studio\'s higher one', () {
      final seed = dryingSeedOf(
        plan([tray(0)], temp: 80, inletSafeTemp: 65),
        maxTemp: 85,
      );
      expect(seed.temp, 65);
    });

    test('the plan\'s temperature when there is no inlet limit', () {
      expect(dryingSeedOf(plan([tray(0)]), maxTemp: 65).temp, 55);
    });

    test('a temperature above the module is clamped, and below 45 raised', () {
      expect(dryingSeedOf(plan([], temp: 80), maxTemp: 65).temp, 65);
      expect(dryingSeedOf(plan([], temp: 30), maxTemp: 65).temp, 45);
    });

    test('hours are held between 1 and 24', () {
      expect(dryingSeedOf(plan([], hours: 0), maxTemp: 65).hours, 1);
      expect(dryingSeedOf(plan([], hours: 30), maxTemp: 65).hours, 24);
      expect(dryingSeedOf(plan([], hours: 8), maxTemp: 65).hours, 8);
    });

    test('a plan with nothing to say seeds nothing', () {
      final seed = dryingSeedOf(plan([], temp: null, hours: null), maxTemp: 65);
      expect(seed.temp, isNull);
      expect(seed.hours, isNull);
      expect(seed.filament, isNull);
    });

    test('an empty filament name is none', () {
      final p = DryingPlan(amsId: 0, printing: false, filament: '');
      expect(dryingSeedOf(p, maxTemp: 65).filament, isNull);
    });
  });

  group('the note under the rows', () {
    test('equal spools say nothing', () {
      final notes = dryingPlanNotes(plan([tray(0), tray(1)]), 55);
      expect(notes.isEmpty, isTrue);
    });

    test('a spool that wants more than the limit says what it costs', () {
      final notes = dryingPlanNotes(
        plan([tray(0), tray(1, temp: 65)], longest: [1]),
        55,
      );
      expect(notes.heldBack!.slots, [1]);
      expect(notes.heldBack!.temp, 65);
      expect(notes.timeBy!.count, 1);
      expect(notes.timeBy!.hours, 8);
      expect(notes.timeBy!.slots, [1]);
    });

    test('two held-back spools at the same temperature are named together', () {
      final notes = dryingPlanNotes(
        plan([tray(0), tray(1, temp: 65), tray(2, temp: 65)]),
        55,
      );
      expect(notes.heldBack!.slots, [1, 2]);
      expect(notes.heldBack!.temp, 65);
    });

    test('only the spool held furthest below is named', () {
      final notes = dryingPlanNotes(
        plan([tray(0), tray(1, temp: 60), tray(2, temp: 75)]),
        55,
      );
      expect(notes.heldBack!.slots, [2]);
      expect(notes.heldBack!.temp, 75);
    });

    test(
      'the time is named only when another spool than the limiting one sets it',
      () {
        final same = dryingPlanNotes(
          plan([tray(0), tray(1, temp: 65)], longest: [0]),
          55,
        );
        expect(same.timeBy, isNull);
        final other = dryingPlanNotes(
          plan([tray(0), tray(1, temp: 65)], longest: [1]),
          55,
        );
        expect(other.timeBy, isNotNull);
      },
    );

    test('a temperature past a spool replaces the consequence', () {
      final notes = dryingPlanNotes(
        plan([tray(0), tray(1, temp: 65)], longest: [1]),
        65,
      );
      expect(notes.overSlots, [0]);
      expect(notes.heldBack, isNull);
      expect(notes.timeBy, isNull);
    });

    test('a spool at exactly the chosen temperature is not over it', () {
      final notes = dryingPlanNotes(plan([tray(0)]), 55);
      expect(notes.overSlots, isEmpty);
    });

    test('a spool the plan holds below the dryer\'s floor is not over it', () {
      // A mid-print plan is cooler than the material table; nothing under 45 °C
      // can be chosen, so the sheet opens at the floor.
      final notes = dryingPlanNotes(
        plan([tray(0, temp: 40)], temp: 40),
        dryingMinTemp,
      );
      expect(notes.overSlots, isEmpty);
      // One above the floor still is.
      expect(
        dryingPlanNotes(plan([tray(0, temp: 50)], temp: 50), 55).overSlots,
        [0],
      );
    });

    test('a tray with no settings does not count toward the mix', () {
      final notes = dryingPlanNotes(
        plan([tray(0), tray(1, temp: null, source: null)]),
        55,
      );
      expect(notes.heldBack, isNull);
      expect(notes.noSettings, [1]);
    });

    test('an empty slot is not a spool without settings', () {
      final notes = dryingPlanNotes(
        plan([tray(0), tray(1, material: null, temp: null, source: null)]),
        55,
      );
      expect(notes.noSettings, isEmpty);
    });

    test(
      'a spool the AMS cannot dry completely is named, an unknown one is not',
      () {
        final notes = dryingPlanNotes(
          plan([
            tray(0, fullyDryable: false),
            tray(1, fullyDryable: true),
            tray(2),
          ]),
          55,
        );
        expect(notes.notDryable, [0]);
      },
    );

    test('the pull-out note needs both a slot and a safe temperature', () {
      expect(
        dryingPlanNotes(
          plan([tray(0)], temp: 80, inletSafeTemp: 65, pullOut: [0]),
          65,
        ).pullOut,
        isTrue,
      );
      expect(
        dryingPlanNotes(plan([tray(0)], pullOut: [0]), 55).pullOut,
        isFalse,
      );
      expect(
        dryingPlanNotes(plan([tray(0)], inletSafeTemp: 65), 55).pullOut,
        isFalse,
      );
    });

    test('a plan with no settings has no notes', () {
      expect(
        dryingPlanNotes(plan([tray(0)], temp: null, hours: null), 55).isEmpty,
        isTrue,
      );
    });
  });
}
