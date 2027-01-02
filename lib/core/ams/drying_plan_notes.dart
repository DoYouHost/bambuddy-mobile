import 'dart:math';

import '../models/drying_plan.dart';

/// The temperature range the sheet offers, per module: an AMS 2 Pro stops at
/// 65 °C, an AMS-HT and an AMS 3H at 85 °C. The server takes 45 to 85 whatever
/// the module is, so a plan above what the hardware reaches is clamped here.
const dryingMinTemp = 45;

int dryingMaxTemp({required bool ht}) => ht ? 85 : 65;

/// What the sheet's pickers start from, taken from the server's plan
/// (`PrintersPage.tsx`, the `dryingPlan` effect): the temperature is the
/// inlet-safe one, as auto-drying uses, because Studio's recommendation above it
/// needs a filament end pulled out of the AMS inlet first, which the sheet
/// offers as an opt-in. Null where the plan has nothing to say.
({int? temp, int? hours, String? filament}) dryingSeedOf(
  DryingPlan plan, {
  required int maxTemp,
}) {
  final temp = plan.inletSafeTemp ?? plan.temp;
  return (
    temp: temp?.clamp(dryingMinTemp, maxTemp),
    hours: plan.hours?.clamp(1, 24),
    filament: plan.filament == null || plan.filament!.isEmpty
        ? null
        : plan.filament,
  );
}

/// What the plan says under the slot rows, as the web's `DryingPlanSummary`
/// works it out. Data only: the sheet words it, with the spools' own names.
class DryingPlanNotes {
  const DryingPlanNotes({
    this.overSlots = const [],
    this.heldBack,
    this.timeBy,
    this.pullOut = false,
    this.notDryable = const [],
    this.noSettings = const [],
  });

  /// The slots whose spool takes less than the chosen temperature: the user
  /// went past the plan.
  final List<int> overSlots;

  /// While the plan's own limit holds, the spools held furthest below what they
  /// want: every slot that wants [temp], the most any held-back spool wants.
  final ({List<int> slots, int temp})? heldBack;

  /// The time, when a spool other than a limiting one needs the longest.
  final ({int count, int hours, List<int> slots})? timeBy;

  /// Studio recommends more than the inlet allows, with a filament end pulled out.
  final bool pullOut;

  /// Slots the AMS type cannot dry completely.
  final List<int> notDryable;

  /// Slots with a spool the plan has no settings for, so it counts for nothing.
  final List<int> noSettings;

  bool get isEmpty =>
      overSlots.isEmpty &&
      heldBack == null &&
      timeBy == null &&
      !pullOut &&
      notDryable.isEmpty &&
      noSettings.isEmpty;
}

/// [DryingPlanNotes] for [plan] at the temperature [currentTemp] the sheet is
/// set to. A plan without settings has none: the sheet says so itself.
DryingPlanNotes dryingPlanNotes(DryingPlan plan, int currentTemp) {
  final planTemp = plan.temp;
  final planHours = plan.hours;
  if (planTemp == null || planHours == null) return const DryingPlanNotes();

  final counted = [
    for (final t in plan.trays)
      if (t.counts) t,
  ];
  // A spool the plan gives less than the floor (a mid-print plan is cooler)
  // is held to the floor: nothing lower can be chosen, so it is not "over".
  final over = [
    for (final t in counted)
      if (max(t.temp!, dryingMinTemp) < currentTemp) t.slot,
  ];
  // Only worth naming when the dryer holds spools that want different things.
  final mixed = {for (final t in counted) '${t.temp}|${t.hours}'}.length > 1;
  // Named only when a spool other than the limiting one needs the longest time.
  final timeDiffers = !plan.longestSlots.any(plan.limitingSlots.contains);

  // The consequence of the limit: the spools held furthest below what they
  // want, every one of them, so a second spool at the same temperature is not
  // left out.
  final heldBackAll = [
    for (final t in counted)
      if (!plan.limitingSlots.contains(t.slot) && t.temp! > planTemp) t,
  ];
  int? heldBackTemp;
  for (final t in heldBackAll) {
    if (heldBackTemp == null || t.temp! > heldBackTemp) heldBackTemp = t.temp;
  }
  final group = [
    for (final t in heldBackAll)
      if (t.temp == heldBackTemp) t.slot,
  ];
  final consequence = mixed && plan.limitingSlots.isNotEmpty && over.isEmpty;

  return DryingPlanNotes(
    overSlots: over,
    heldBack: consequence && heldBackTemp != null
        ? (slots: group, temp: heldBackTemp)
        : null,
    timeBy: consequence && timeDiffers
        ? (
            count: plan.longestSlots.length,
            hours: planHours,
            slots: plan.longestSlots,
          )
        : null,
    pullOut: plan.pullOutSlots.isNotEmpty && plan.inletSafeTemp != null,
    notDryable: [
      for (final t in plan.trays)
        if (t.material != null && t.fullyDryable == false) t.slot,
    ],
    noSettings: [
      for (final t in plan.trays)
        if (t.material != null && t.source == null) t.slot,
    ],
  );
}
