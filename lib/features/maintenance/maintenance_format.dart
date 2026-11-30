/// How a maintenance interval reads in each unit: the task row's status, the
/// settings labels and the unit's glyph. Ports `getStatusText`,
/// `formatDuration`, `formatCount` and `IntervalIcon` of the web's
/// `MaintenancePage.tsx`.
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
  if (grams.abs() < 1000) return '${grams.round()}\u00a0g';
  final kg = grams / 1000;
  return '${kg.abs() < 10 ? kg.toStringAsFixed(1) : kg.round()}\u00a0kg';
}

/// Print hours still to run, as the web writes them: minutes under an hour,
/// hours under a day, then days, weeks and months of print time. The unit
/// letters are the web's, the same in every language.
String formatPrintHours(double hours) {
  // One decimal under [below], whole from there on.
  String short(double value, int below) =>
      value < below ? value.toStringAsFixed(1) : '${value.round()}';
  if (hours < 1) return '${(hours * 60).round()}m';
  if (hours < 24) return '${short(hours, 10)}h';
  final days = hours / 24;
  if (days < 7) return '${short(days, 2)}d';
  final weeks = days / 7;
  if (weeks < 12) return '${short(weeks, 2)}w';
  return '${(weeks / 4).round()}mo';
}

/// A day count the way the web rounds it: days under a week, weeks under six
/// months, then months. Null under one day, which has words of its own.
String? _days(AppLocalizations l10n, double days) {
  if (days < 1) return null;
  if (days < 7) return l10n.maintenanceDurationDays(days.round());
  if (days < 180) return l10n.maintenanceDurationWeeks((days / 7).round());
  return l10n.maintenanceDurationMonths((days / 30).round());
}

/// The task row's status line: "3 weeks left", "Due in 5.0h" once the server
/// warns, "Overdue by 1.2 kg" once it is due, and for a muted task only that it
/// is off.
String maintenanceStatusText(AppLocalizations l10n, MaintenanceStatus item) {
  if (!item.enabled) return l10n.maintenanceDisabled;
  final left = item.isDue ? item.remaining.abs() : item.remaining;
  final duration = switch (item.interval) {
    MaintenanceInterval.hours => formatPrintHours(left),
    MaintenanceInterval.days => _days(l10n, left),
    MaintenanceInterval.prints => l10n.maintenanceDurationPrints(left.round()),
    MaintenanceInterval.grams => formatMaintenanceGrams(left),
  };
  if (duration == null) {
    return item.isDue ? l10n.maintenanceOverdueNow : l10n.maintenanceDueToday;
  }
  if (item.isDue) return l10n.maintenanceOverdueBy(duration);
  return item.isWarning
      ? l10n.maintenanceDueIn(duration)
      : l10n.maintenanceTimeLeft(duration);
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
