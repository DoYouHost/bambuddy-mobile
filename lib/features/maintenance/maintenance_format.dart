/// How a maintenance interval reads in each unit: the task row's status, the
/// settings labels and the unit's glyph. Ports `formatDuration`, `formatCount`
/// and `IntervalIcon` of the web's `MaintenancePage.tsx`; print hours stay in
/// whole hours, as the app has always written them.
library;

import 'package:material_ui/material_ui.dart';

import '../../core/models/maintenance.dart';
import '../../l10n/app_localizations.dart';

IconData maintenanceIntervalIcon(MaintenanceInterval interval) =>
    switch (interval) {
      MaintenanceInterval.hours => Icons.timer_outlined,
      MaintenanceInterval.days => Icons.calendar_today_outlined,
      MaintenanceInterval.prints => Icons.tag,
      MaintenanceInterval.grams => Icons.scale_outlined,
    };

/// The unit's name, as the type form lists it.
String maintenanceIntervalName(
  AppLocalizations l10n,
  MaintenanceInterval interval,
) => switch (interval) {
  MaintenanceInterval.hours => l10n.maintenanceIntervalHours,
  MaintenanceInterval.days => l10n.maintenanceIntervalDays,
  MaintenanceInterval.prints => l10n.maintenanceIntervalPrints,
  MaintenanceInterval.grams => l10n.maintenanceIntervalGrams,
};

/// "850 g", "1.2 kg", "12 kg".
String formatMaintenanceGrams(double grams) {
  if (grams.abs() < 1000) return '${grams.round()} g';
  final kg = grams / 1000;
  return '${kg.abs() < 10 ? kg.toStringAsFixed(1) : kg.round()} kg';
}

/// A day count the way the web rounds it: days under a week, weeks under six
/// months, then months. Null under one day, which has words of its own.
String? _days(AppLocalizations l10n, double days) {
  if (days < 1) return null;
  if (days < 7) return l10n.maintenanceDurationDays(days.round());
  if (days < 180) return l10n.maintenanceDurationWeeks((days / 7).round());
  return l10n.maintenanceDurationMonths((days / 30).round());
}

/// The task row's status line: "Due in 3 weeks", "Overdue by 1.2 kg".
String maintenanceStatusText(AppLocalizations l10n, MaintenanceStatus item) {
  final left = item.isDue ? item.remaining.abs() : item.remaining;
  final duration = switch (item.interval) {
    MaintenanceInterval.hours => l10n.maintenanceDurationHours(left.round()),
    MaintenanceInterval.days => _days(l10n, left),
    MaintenanceInterval.prints => l10n.maintenanceDurationPrints(left.round()),
    MaintenanceInterval.grams => formatMaintenanceGrams(left),
  };
  if (duration == null) {
    return item.isDue ? l10n.maintenanceOverdueNow : l10n.maintenanceDueToday;
  }
  return item.isDue
      ? l10n.maintenanceOverdueBy(duration)
      : l10n.maintenanceDueIn(duration);
}

/// How often a task comes round: "Every 50 prints".
String maintenanceEveryText(
  AppLocalizations l10n,
  MaintenanceInterval interval,
  double every,
) => switch (interval) {
  MaintenanceInterval.hours => l10n.maintenanceEveryHours(every.round()),
  MaintenanceInterval.days => l10n.maintenanceEveryDays(every.round()),
  MaintenanceInterval.prints => l10n.maintenanceEveryPrints(every.round()),
  MaintenanceInterval.grams => l10n.maintenanceEveryWeight(
    formatMaintenanceGrams(every),
  ),
};
