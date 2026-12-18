import 'package:bambuddy_mobile/core/models/printer_status.dart';
import 'package:bambuddy_mobile/core/models/queue_item.dart';
import 'package:bambuddy_mobile/core/models/queue_preheat.dart';
import 'package:flutter_test/flutter_test.dart';

Map<String, Object?> _wire({
  String stage = 'preheat',
  Object? soakEndsAt,
  bool timedOut = false,
  double? chamberReached,
  double? bedReached,
}) => {
  'queue_item_id': 7,
  'created_by_id': 1,
  'job_name': 'Bracket',
  'stage': stage,
  'bed_target': 90,
  'chamber_target': 45,
  'chamber_measured': true,
  'soak_seconds': 300,
  'soak_ends_at': soakEndsAt,
  'timed_out': timedOut,
  'chamber_reached': chamberReached,
  'bed_reached': bedReached,
};

PrinterStatus _status(Object? preheat) => PrinterStatus.fromJson({
  'id': 1,
  'connected': true,
  'state': 'FINISH',
  'queue_preheat': preheat,
});

void main() {
  final now = DateTime.utc(2026, 1, 1, 12);

  group('a status frame', () {
    test('carries the stage', () {
      final preheat = _status(_wire()).queuePreheat!;

      expect(preheat.queueItemId, 7);
      expect(preheat.soaking, isFalse);
      expect(preheat.chamberTarget, 45);
      expect(preheat.shortfall, isNull);
    });

    test('without the key, with null or with nonsense has none', () {
      for (final value in [
        null,
        'soon',
        <String, Object?>{},
        {'stage': 'soak'},
      ]) {
        expect(_status(value).queuePreheat, isNull, reason: '$value');
      }
    });

    test('that stops naming a stage ends it', () {
      final ended = _status(null).mergedWith(_status(_wire()));

      expect(ended.queuePreheat, isNull);
    });

    test('of a printer gone offline has no stage', () {
      final offline = PrinterStatus.fromJson({
        'id': 1,
        'connected': false,
        'queue_preheat': _wire(),
      }).mergedWith(_status(_wire()));

      expect(offline.queuePreheat, isNull);
    });

    test('of a printer that does not answer shows none, merged or not', () {
      final dropped = PrinterStatus.fromJson({
        'id': 1,
        'connected': false,
        'queue_preheat': _wire(),
      });

      expect(dropped.shownPreheat, isNull);
      expect(_status(_wire()).shownPreheat, isNotNull);
    });

    test('differs from one whose stage moved on', () {
      final soaking = _status(_wire(stage: 'soak'));

      expect(soaking, isNot(_status(_wire())));
      expect(soaking, _status(_wire(stage: 'soak')));
    });

    test('keeps what is never inherited when the plate is cleared', () {
      final cleared = PrinterStatus.fromJson({
        'id': 1,
        'connected': true,
        'awaiting_plate_clear': true,
        'next_pause': {'layer': 4},
        'queue_preheat': _wire(),
      }).plateGateCleared();

      expect(cleared.awaitingPlateClear, isFalse);
      expect(cleared.nextPause?.layer, 4);
      expect(cleared.queuePreheat?.queueItemId, 7);
    });
  });

  group('the soak', () {
    QueuePreheat soak(Duration left) => queuePreheatFromJson(
      _wire(stage: 'soak', soakEndsAt: now.add(left).toIso8601String()),
    )!;

    test('counts down to nothing and no further', () {
      expect(soak(const Duration(seconds: 90)).soakSecondsLeft(now), 90);
      expect(soak(const Duration(seconds: -5)).soakSecondsLeft(now), 0);
    });

    test('fills the bar by its time', () {
      expect(soak(const Duration(seconds: 75)).progress(null, now), 0.75);
    });

    test('has no countdown while heating', () {
      expect(queuePreheatFromJson(_wire())!.soakSecondsLeft(now), isNull);
    });
  });

  group('the heating', () {
    test('fills by the chamber where it is measured', () {
      final preheat = queuePreheatFromJson(_wire())!;

      expect(preheat.progress({'chamber': 27, 'bed': 90}, now), 0.6);
      expect(preheat.progress(null, now), 0);
      expect(preheat.progress({'chamber': 60}, now), 1);
    });

    test('fills by the bed where the chamber is not', () {
      final preheat = queuePreheatFromJson({
        ..._wire(),
        'chamber_measured': false,
      })!;

      expect(preheat.progress({'chamber': 45, 'bed': 45}, now), 0.5);
    });
  });

  group('a wait that ran out', () {
    PreheatShortfall? short({double? chamber, double? bed}) =>
        queuePreheatFromJson(
          _wire(timedOut: true, chamberReached: chamber, bedReached: bed),
        )!.shortfall;

    test('names the chamber when it missed by more than 2 degrees', () {
      expect(short(chamber: 41, bed: 90), (
        chamber: true,
        reached: 41,
        target: 45,
      ));
    });

    test('names the bed when the chamber was close or unread', () {
      for (final chamber in [43.0, null]) {
        expect(short(chamber: chamber, bed: 71.6), (
          chamber: false,
          reached: 72,
          target: 90,
        ), reason: '$chamber');
      }
    });
  });

  group('the note a job keeps', () {
    QueueItem item(Object? note) => QueueItem.fromJson({
      'id': 7,
      'position': 1,
      'status': 'printing',
      'preheat_note': note,
    });

    test('is read with its shortfall', () {
      final note = item({
        'kind': 'max_wait',
        'waited_seconds': 900,
        'bed': 90.0,
        'bed_target': 90,
        'chamber': 38.4,
        'chamber_target': 45,
      }).preheatNote!;

      expect(note.waitedMinutes, 15);
      expect(note.shortfall, (chamber: true, reached: 38, target: 45));
    });

    test('is none for another kind, a half note or nothing', () {
      for (final value in [
        null,
        {'kind': 'other', 'waited_seconds': 60, 'bed_target': 90},
        {'kind': 'max_wait'},
        'text',
      ]) {
        expect(item(value).preheatNote, isNull, reason: '$value');
      }
    });
  });
}
