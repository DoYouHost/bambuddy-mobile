import 'package:app_util/app_util.dart';

/// Archive statistics from `GET /archives/stats` (aggregate of `PrintLogEntry` —
/// one row per print event, reprint adds new entry, #1378).
///
/// Manual and defensive parsing: API is young, so each field has sensible
/// defaults and unknown keys ignored. Numeric values accepted as both `int`
/// and `double` (server inconsistency).
class ArchiveStats {
  const ArchiveStats({
    this.totalPrints = 0,
    this.successfulPrints = 0,
    this.failedPrints = 0,
    this.cancelledPrints = 0,
    this.totalPrintTimeHours = 0,
    this.totalFilamentGrams = 0,
    this.totalCost = 0,
    this.printsByFilamentType = const {},
    this.printsByPrinter = const {},
    this.printerNames = const {},
    this.averageTimeAccuracy = 0,
    this.timeAccuracyByPrinter = const {},
    this.totalEnergyKwh = 0,
    this.totalEnergyCost = 0,
    this.totalWearCost = 0,
    this.energyDataWarmingUp = false,
  });

  factory ArchiveStats.fromJson(Map<String, dynamic> json) => ArchiveStats(
    totalPrints: toInt(json['total_prints']),
    successfulPrints: toInt(json['successful_prints']),
    failedPrints: toInt(json['failed_prints']),
    cancelledPrints: toInt(json['cancelled_prints']),
    totalPrintTimeHours: toDouble(json['total_print_time_hours']),
    totalFilamentGrams: toDouble(json['total_filament_grams']),
    totalCost: toDouble(json['total_cost']),
    printsByFilamentType: toIntMap(json['prints_by_filament_type']),
    printsByPrinter: toIntMap(json['prints_by_printer']),
    printerNames: toStringMap(json['printer_names']),
    averageTimeAccuracy: toDouble(json['average_time_accuracy']),
    timeAccuracyByPrinter: toDoubleMap(json['time_accuracy_by_printer']),
    totalEnergyKwh: toDouble(json['total_energy_kwh']),
    totalEnergyCost: toDouble(json['total_energy_cost']),
    totalWearCost: toDouble(json['total_wear_cost']),
    energyDataWarmingUp: json['energy_data_warming_up'] == true,
  );

  /// Total print count in the period.
  final int totalPrints;

  final int successfulPrints;

  final int failedPrints;

  /// User/system-cancelled prints (stopped/cancelled/skipped) — distinct from
  /// quality failures, excluded from [successRate]'s denominator.
  final int cancelledPrints;

  /// Total print time in hours.
  final double totalPrintTimeHours;

  /// Total filament used in grams.
  final double totalFilamentGrams;

  /// Total filament cost (server currency).
  final double totalCost;

  /// Print count per filament type (e.g. `{PETG: 68, PLA: 32}`).
  final Map<String, int> printsByFilamentType;

  /// Print count per printer (key = `printer_id` as string).
  final Map<String, int> printsByPrinter;

  /// Name each printer id was last recorded under in the print log (key =
  /// `printer_id` as string; server 1.2.5.4+, `#2873`). Empty on older servers.
  /// The only source of a name for a printer that has since been deleted — the
  /// live printer list, which the breakdowns label from first, has no row for
  /// it and leaves its history reading as a bare id.
  final Map<String, String> printerNames;

  /// Average time estimate accuracy in percent (100% = perfect).
  final double averageTimeAccuracy;

  /// Time accuracy per printer (key = `printer_id` as string).
  final Map<String, double> timeAccuracyByPrinter;

  /// Total energy in kWh.
  final double totalEnergyKwh;

  final double totalEnergyCost;

  /// Printer wear over the period (#694). 0 both when no printer has a rate
  /// and on a server older than 1.2.6 — either way there is nothing to show.
  final double totalWearCost;

  /// Energy data still "warming up" (server still collecting measurements) —
  /// UI can mark energy as incomplete.
  final bool energyDataWarmingUp;

  /// Success rate percent (0–100). Based on successful vs failed;
  /// in-progress/cancelled don't count in denominator.
  double get successRate {
    final decided = successfulPrints + failedPrints;
    if (decided <= 0) return 0;
    return successfulPrints / decided * 100;
  }

  /// Whether there is anything to display (empty period → empty cards).
  bool get isEmpty => totalPrints == 0;
}

/// Minimal user record — id + display name only, used by the Stats "filter by
/// user" picker.
///
/// Parses both listings the picker can be answered by: `GET /users/slim`,
/// whose whole shape this is (`UserSlim`, 1.2.5.3+), and the full `GET /users/`
/// (`UserResponse`), which carries the same two fields among many others. That
/// is what lets [StatsRepository.fetchUsers] fall back between them without
/// the picker knowing which one answered.
///
/// Both are permission-gated server-side; a 403 from both just means this
/// identity can't filter by user, not an error.
class UserSummary {
  const UserSummary({required this.id, required this.username});

  factory UserSummary.fromJson(Map<String, dynamic> json) => UserSummary(
    id: toInt(json['id']),
    username: toStringOrNull(json['username']) ?? '?',
  );

  final int id;
  final String username;
}
