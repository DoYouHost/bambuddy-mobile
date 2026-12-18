import 'package:app_util/app_util.dart';

import 'json_utils.dart';
import 'value_equality.dart';

/// What a preheat that ran out of time stopped short of: the chamber, or the
/// bed.
typedef PreheatShortfall = ({bool chamber, int reached, int target});

/// The scheduler counts a heater as there within 2 °C of its target.
PreheatShortfall _shortfall({
  required double? chamber,
  required int chamberTarget,
  required double? bed,
  required int bedTarget,
}) => chamber != null && chamberTarget > 0 && chamber < chamberTarget - 2
    ? (chamber: true, reached: chamber.round(), target: chamberTarget)
    : (chamber: false, reached: (bed ?? 0).round(), target: bedTarget);

/// A queue job heating its printer before it is sent (`queue_preheat` of a
/// printer status, server #3839).
class QueuePreheat with ValueEquality {
  const QueuePreheat({
    required this.queueItemId,
    required this.bedTarget,
    this.soaking = false,
    this.createdById,
    this.jobName,
    this.chamberTarget = 0,
    this.chamberMeasured = false,
    this.soakSeconds = 0,
    this.soakEndsAt,
    this.timedOut = false,
    this.bedReached,
    this.chamberReached,
  });

  final int queueItemId;

  /// Whose job, which decides who may start it now.
  final int? createdById;
  final String? jobName;

  /// Holding the temperatures, no longer heating to them.
  final bool soaking;
  final int bedTarget;

  /// 0 when the job wants no chamber temperature.
  final int chamberTarget;

  /// The printer has a chamber sensor, so the chamber target is waited for.
  final bool chamberMeasured;
  final int soakSeconds;
  final DateTime? soakEndsAt;

  /// The wait ended at its limit with the targets not reached.
  final bool timedOut;
  final double? bedReached;
  final double? chamberReached;

  /// Heat soak left at [now]; null while heating.
  int? soakSecondsLeft(DateTime now) {
    final ends = soakEndsAt;
    if (!soaking || ends == null) return null;
    final left = (ends.difference(now).inMilliseconds / 1000).round();
    return left < 0 ? 0 : left;
  }

  /// How far the stage has come, 0 to 1, as the web's `preheatProgress`: the
  /// soak by its time, the heating by the temperature it waits for.
  double progress(Map<String, double>? temperatures, DateTime now) {
    if (soaking) {
      final left = soakSecondsLeft(now);
      if (left == null || soakSeconds <= 0) return 1;
      return (1 - left / soakSeconds).clamp(0, 1);
    }
    final byChamber = chamberMeasured && chamberTarget > 0;
    final reading = temperatures?[byChamber ? 'chamber' : 'bed'];
    final target = byChamber ? chamberTarget : bedTarget;
    if (reading == null || target <= 0) return 0;
    return (reading / target).clamp(0, 1);
  }

  PreheatShortfall? get shortfall => timedOut
      ? _shortfall(
          chamber: chamberReached,
          chamberTarget: chamberTarget,
          bed: bedReached,
          bedTarget: bedTarget,
        )
      : null;

  @override
  List<Object?> get props => [
    queueItemId,
    createdById,
    jobName,
    soaking,
    bedTarget,
    chamberTarget,
    chamberMeasured,
    soakSeconds,
    soakEndsAt,
    timedOut,
    bedReached,
    chamberReached,
  ];
}

/// `queue_preheat` out of a status: null for the key's absence (an older
/// server), for the JSON null of a printer not heating, and for an object that
/// names no job or no bed target.
QueuePreheat? queuePreheatFromJson(Object? value) {
  if (value is! Map) return null;
  final item = toIntOrNull(value['queue_item_id']);
  final bed = toIntOrNull(value['bed_target']);
  if (item == null || bed == null) return null;
  return QueuePreheat(
    queueItemId: item,
    bedTarget: bed,
    soaking: value['stage'] == 'soak',
    createdById: toIntOrNull(value['created_by_id']),
    jobName: value['job_name'] is String ? value['job_name'] as String : null,
    chamberTarget: toIntOrNull(value['chamber_target']) ?? 0,
    chamberMeasured: value['chamber_measured'] == true,
    soakSeconds: toIntOrNull(value['soak_seconds']) ?? 0,
    soakEndsAt: dateTimeFromJson(value['soak_ends_at']),
    timedOut: value['timed_out'] == true,
    bedReached: toDoubleOrNull(value['bed_reached']),
    chamberReached: toDoubleOrNull(value['chamber_reached']),
  );
}

/// What a job keeps when its preheat ran out of time and it was sent anyway
/// (`preheat_note` of a queue item).
class PreheatNote with ValueEquality {
  const PreheatNote({required this.waitedMinutes, required this.shortfall});

  final int waitedMinutes;
  final PreheatShortfall shortfall;

  @override
  List<Object?> get props => [waitedMinutes, shortfall];
}

/// Null for no note and for a kind this app has no words for.
PreheatNote? preheatNoteFromJson(Object? value) {
  if (value is! Map || value['kind'] != 'max_wait') return null;
  final waited = toIntOrNull(value['waited_seconds']);
  final bedTarget = toIntOrNull(value['bed_target']);
  if (waited == null || bedTarget == null) return null;
  return PreheatNote(
    waitedMinutes: (waited / 60).round(),
    shortfall: _shortfall(
      chamber: toDoubleOrNull(value['chamber']),
      chamberTarget: toIntOrNull(value['chamber_target']) ?? 0,
      bed: toDoubleOrNull(value['bed']),
      bedTarget: bedTarget,
    ),
  );
}
