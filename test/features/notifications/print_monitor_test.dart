import 'dart:async';
import 'dart:convert';

import 'package:app_diagnostics/app_diagnostics.dart';
import 'package:bambuddy_mobile/core/settings/server_profile.dart';
import 'package:bambuddy_mobile/core/diagnostics/notif_probe.dart';
import 'package:bambuddy_mobile/core/format/datetime_format.dart';
import 'package:bambuddy_mobile/core/models/next_pause.dart';
import 'package:bambuddy_mobile/core/models/printer_provider.dart';
import 'package:bambuddy_mobile/core/models/plate_check.dart';
import 'package:bambuddy_mobile/core/models/printer_status.dart';
import 'package:bambuddy_mobile/core/notifications/hms_catalog.dart';
import 'package:bambuddy_mobile/core/notifications/notification_prefs.dart';
import 'package:bambuddy_mobile/core/notifications/notification_service.dart';
import 'package:bambuddy_mobile/features/notifications/low_stock.dart';
import 'package:bambuddy_mobile/features/notifications/print_monitor.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../helpers.dart';
import '../../hms_samples.dart';
import 'package:bambuddy_mobile/core/diagnostics/report_config.dart';

/// The instant every case here runs on: the ETAs in the assertions are spelled
/// from it, and the cases that care about elapsed time move on from it with
/// `time.tick`.
final _start = DateTime(2026, 6, 12, 20, 0);

PrinterStatus _status({
  int id = 1,
  String? state,
  double? progress,
  int? remaining,
  String? job,
  String? name,
  bool? connected,
  int? layerNum,
  int? totalLayers,
  int? stgCur,
  bool? awaitingPlateClear,
  List<HmsError>? hms,
  List<AmsUnit>? ams,
  List<AmsTray>? vtTray,
  Map<String, double>? temps,
  NextPause? pause,
}) => PrinterStatus(
  id: id,
  name: name,
  state: state,
  progress: progress,
  remainingTime: remaining,
  currentPrint: job,
  connected: connected,
  layerNum: layerNum,
  totalLayers: totalLayers,
  stgCur: stgCur,
  awaitingPlateClear: awaitingPlateClear,
  hmsErrors: hms,
  ams: ams,
  vtTray: vtTray,
  temperatures: temps,
  nextPause: pause,
);

/// An AMS tray with a remaining amount and a type (non-empty), for low-filament
/// tests.
AmsTray _tray({int id = 0, int? remain, String type = 'PLA'}) =>
    AmsTray(id: id, remain: remain, trayType: type, trayColor: 'FFFFFFFF');

/// The hold an HMS fault stands out before it alerts — the user's figure,
/// pinned here so a change to it is a change to a test as well.
const _hmsHold = Duration(seconds: 15);

/// Every timer the monitor starts, run by hand.
class _Timers {
  final List<FakeTimer> started = [];

  Timer call(Duration d, void Function() cb) {
    final t = FakeTimer(d, cb);
    started.add(t);
    return t;
  }

  /// The timers still running: the HMS holds, and the offline grace
  /// (`OfflineDebounce`) of a disconnect the printer has not answered yet. A
  /// resumed hold runs for what is left of it, so the duration cannot tell the
  /// two apart; the cases here keep an offline grace out of the count they
  /// assert on.
  Iterable<FakeTimer> get holds => started.where((t) => t.isActive);

  /// Lets every running timer run out — a held fault stands out its hold.
  void elapseHolds() {
    final due = holds.toList();
    started.removeWhere(due.contains);
    for (final t in due) {
      t.fire();
    }
  }
}

/// Every event on — for testing individual detections.
const _allOn = NotificationPrefs(
  enabled: {
    NotifEvent.printStarted,
    NotifEvent.printFinished,
    NotifEvent.printFailed,
    NotifEvent.firstLayer,
    NotifEvent.milestones,
    NotifEvent.plateNotEmpty,
    NotifEvent.printerOffline,
    NotifEvent.printerError,
    NotifEvent.lowFilament,
    NotifEvent.amsHumidity,
    NotifEvent.bedCooled,
  },
);

void main() {
  // lookupAppLocalizations inside the monitor needs an initialised binding.
  TestWidgetsFlutterBinding.ensureInitialized();

  /// A case in this file, on the ambient clock pinned to [_start]. The monitor
  /// takes no clock of its own; a case that needs time to pass moves it with
  /// `time.tick`.
  void testAt(String description, dynamic Function(TestClock time) body) =>
      testWithClock(description, _start, body);

  // A pinned 24-hour formatter → a deterministic ETA time in the assertions,
  // independent of the host's own clock preference. The instant itself is
  // `_start`, installed as the ambient clock by `testWithClock`.
  PrintMonitor monitor(RecordingNotifications fake, {bool use24Hour = true}) =>
      PrintMonitor(
        fake,
        serverId: serverTag(_server),
        l10n: () => en,
        formats: () =>
            DateTimeFormats.forTest(locale: 'en_US', use24Hour: use24Hour),
      );

  testAt(
    'entering a print shows the ongoing notification once; a repeat throttles',
    (_) {
      final fake = RecordingNotifications();
      final m = monitor(fake);

      final frame = {
        1: _status(
          state: 'RUNNING',
          progress: 42,
          remaining: 80,
          job: 'cube.3mf',
        ),
      };
      m.update(frame);
      expect(fake.ongoingCount, 1);
      expect(fake.lastTitle, 'cube.3mf');
      expect(fake.lastProgress, 42);
      // 20:00 + 80 min → a finish time of 21:20 (not "in X").
      expect(fake.lastBody, contains('ETA 21:20'));

      // The same frame (no change in %/ETA) → no extra update.
      m.update(Map.of(frame));
      expect(fake.ongoingCount, 1);
    },
  );

  testAt('the ongoing ETA follows the system clock preference', (_) {
    final fake = RecordingNotifications();
    monitor(fake, use24Hour: false).update({
      1: _status(
        state: 'RUNNING',
        progress: 42,
        remaining: 80,
        job: 'cube.3mf',
      ),
    });
    // Same 21:20 finish, spelled the way a 12-hour device spells it.
    expect(fake.lastBody, contains('ETA 9:20 PM'));
  });

  testAt('the service isolate spells the ETA on the clock the app published', (
    _,
  ) {
    // The regression, on the path that had it: built without a formatter, the
    // way the foreground service builds it. That isolate's engine is never told
    // what the 12/24-hour switch says, so it used to fall back to a 12-hour
    // clock and put `ETA 8:29 PM` on a phone that is set to 24 hours.
    DateTimeFormats.rememberSystemClock(true);
    addTearDown(() => DateTimeFormats.rememberSystemClock(null));

    final fake = RecordingNotifications();
    PrintMonitor(fake, serverId: serverTag(_server), l10n: () => en).update({
      1: _status(
        state: 'RUNNING',
        progress: 42,
        remaining: 80,
        job: 'cube.3mf',
      ),
    });

    expect(fake.lastBody, contains('ETA 21:20'));
  });

  testAt('a progress change updates the notification', (_) {
    final fake = RecordingNotifications();
    final m = monitor(fake);
    m.update({1: _status(state: 'RUNNING', progress: 42, remaining: 80)});
    m.update({1: _status(state: 'RUNNING', progress: 43, remaining: 79)});
    expect(fake.ongoingCount, 2);
    expect(fake.lastProgress, 43);
  });

  group('several printers at once', () {
    // One notification, one print: the count is the headline, and the machine
    // that finishes first owns the bar, the line and the ETA. No second figure
    // for the shelf — the headline count already says there is more running.
    testAt('the headline counts, the bar and the line follow the lead', (_) {
      final fake = RecordingNotifications();
      final m = monitor(fake);
      m.update({
        1: _status(
          id: 1,
          state: 'RUNNING',
          progress: 40,
          remaining: 80,
          name: 'X1 Carbon',
        ),
        2: _status(
          id: 2,
          state: 'RUNNING',
          progress: 80,
          remaining: 12,
          name: 'P1S',
        ),
      });

      expect(fake.lastTitle, '2 printing');
      expect(fake.lastProgress, 80, reason: "the lead's own figure");
      // The lead is the one finishing first, and it is named by machine: with
      // two printers the job name no longer says which one this is.
      expect(fake.lastBody, contains('P1S (80%'));
      expect(fake.lastBody, contains('ETA'));
      // The same words the dashboard's chip uses, from the same string: under a
      // "2 printing" headline a bare machine name does not say why that one.
      expect(fake.lastBody, startsWith('Next available: '));
      // The other machine's 40% is nowhere in the notification, averaged or
      // otherwise: this notification is about one print.
      expect(fake.lastBody, isNot(contains('40')));
    });

    testAt('a printer that reports no progress does not draw a bar', (_) {
      final fake = RecordingNotifications();
      final m = monitor(fake);
      m.update({
        1: _status(id: 1, state: 'RUNNING', progress: 40, remaining: 80),
        2: _status(id: 2, state: 'RUNNING', remaining: 12, name: 'P1S'),
      });

      // The silent printer has the nearer ETA, so it leads — and a lead with no
      // measured position gets the indeterminate bar, not one pinned at zero.
      // The mean still exists for the log (`overall_pct`), where silence is left
      // out rather than counted as zero.
      expect(fake.lastProgress, isNull);
      expect(fake.lastIndeterminate, isTrue);
    });

    testAt('a printer reporting zero leads on its ETA, and its bar animates', (
      _,
    ) {
      final fake = RecordingNotifications();
      final m = monitor(fake);
      m.update({
        1: _status(id: 1, state: 'RUNNING', progress: 40, remaining: 80),
        2: _status(
          id: 2,
          state: 'RUNNING',
          progress: 0,
          remaining: 12,
          name: 'P1S',
        ),
      });

      // Twelve minutes against eighty, so P1S leads with its own zero. The text
      // still says 0% — that is where the print stands — but the bar has nothing
      // to draw, so it animates instead of sitting empty.
      expect(fake.lastBody, contains('P1S (0%'));
      expect(fake.lastProgress, isNull);
      expect(fake.lastIndeterminate, isTrue);
    });

    testAt('one machine out of range does not move the bar past 100', (_) {
      final fake = RecordingNotifications();
      final m = monitor(fake);
      m.update({
        1: _status(id: 1, state: 'RUNNING', progress: 40, remaining: 80),
        2: _status(
          id: 2,
          state: 'RUNNING',
          progress: 900,
          remaining: 12,
          name: 'P1S',
        ),
      });

      // A frame out of range is clamped, not passed through: the bar is a
      // fraction of 100 and 900 would leave it undrawable.
      expect(fake.lastProgress, 100);
    });

    testAt('a printer that is not the lead does not redraw the notification', (
      _,
    ) {
      final fake = RecordingNotifications();
      final m = monitor(fake);
      m.update({
        1: _status(id: 1, state: 'RUNNING', progress: 40, remaining: 80),
        2: _status(id: 2, state: 'RUNNING', progress: 80, remaining: 12),
      });
      expect(fake.ongoingCount, 1);

      // Printer 1 advanced twenty points, and not one of them is on screen: the
      // notification is the lead's, and the lead's frame is unchanged. Redrawing
      // here would re-post an identical notification on every WS frame.
      m.update({
        1: _status(id: 1, state: 'RUNNING', progress: 60, remaining: 70),
        2: _status(id: 2, state: 'RUNNING', progress: 80, remaining: 12),
      });
      expect(fake.ongoingCount, 1);
      expect(fake.lastProgress, 80);
    });

    testAt('dropping back to one printer restores the job as the headline', (
      _,
    ) {
      final fake = RecordingNotifications();
      final m = monitor(fake);
      m.update({
        1: _status(id: 1, state: 'RUNNING', progress: 40, remaining: 80),
        2: _status(id: 2, state: 'RUNNING', progress: 80, remaining: 12),
      });
      m.update({
        1: _status(
          id: 1,
          state: 'RUNNING',
          progress: 40,
          remaining: 80,
          job: 'cube.3mf',
        ),
        2: _status(id: 2, state: 'IDLE'),
      });

      expect(fake.lastTitle, 'cube.3mf');
      expect(fake.lastProgress, 40);
    });
  });

  // `remaining_time` is zero in several situations (heating, a provider that
  // never fills it, a Bambu's last minute) and the server never sends null for
  // a printing machine (`PrinterState` defaults it to 0). The app reads every
  // zero as "no estimate", whatever the progress or the layer counts, as the web
  // does; each test below pins one of those situations.
  group('a zero in remaining_time', () {
    testAt('heating does not take the lead from a print about to finish', (_) {
      final fake = RecordingNotifications();
      final m = monitor(fake);
      m.update({
        1: _status(
          id: 1,
          state: 'PREPARE',
          progress: 0,
          remaining: 0,
          name: 'X1 Carbon',
        ),
        2: _status(
          id: 2,
          state: 'RUNNING',
          progress: 87,
          remaining: 12,
          name: 'P1S',
        ),
      });

      // Sorted on the raw minutes, the heating machine's zero would put it in
      // front of the one twelve minutes from done.
      expect(fake.lastBody, contains('P1S (87%'));
      expect(fake.lastProgress, 87);
    });

    testAt('heating alone shows no ETA rather than the current time', (_) {
      final fake = RecordingNotifications();
      monitor(fake).update({
        1: _status(state: 'PREPARE', progress: 0, remaining: 0, job: 'cube'),
      });

      // The zero means "nothing estimated yet". Rendered as a clock it used to
      // put the current time on the notification as the finish time.
      expect(fake.lastBody, isNot(contains('ETA')));
      expect(fake.lastBody, isNot(contains('soon')));
    });

    testAt('a zero estimate does not take the lead from a real one', (_) {
      final fake = RecordingNotifications();
      final m = monitor(fake);
      m.update({
        1: _status(
          id: 1,
          state: 'RUNNING',
          progress: 40,
          remaining: 80,
          name: 'X1 Carbon',
        ),
        2: _status(
          id: 2,
          state: 'RUNNING',
          progress: 5,
          remaining: 0,
          layerNum: 5,
          totalLayers: 157,
          name: 'Centauri',
        ),
      });

      // Zero is "no estimate" whatever the percentage, as on the web; ranked as
      // "next to finish" it announced a 5 % print as imminent.
      expect(fake.lastBody, contains('X1 Carbon (40%'));
      expect(fake.lastProgress, 40);
    });

    testAt('a running print with a zero estimate shows no ETA (issue 89)', (_) {
      final fake = RecordingNotifications();
      monitor(fake).update({
        1: _status(
          state: 'RUNNING',
          progress: 5,
          remaining: 0,
          layerNum: 5,
          totalLayers: 157,
          job: 'cube',
        ),
      });

      expect(fake.lastBody, isNot(contains('ETA')));
      expect(fake.lastBody, isNot(contains('soon')));
      expect(fake.lastBody, contains('5%'));
    });

    testAt('one printer, still heating: the bar animates, the ETA stays', (_) {
      final fake = RecordingNotifications();
      // Straight off a real phone: a single machine at 0% with an estimate
      // already reported. The bar used to sit empty across the full width and
      // read as "nothing is happening" on a printer that is heating its bed.
      monitor(fake).update({
        1: _status(
          state: 'RUNNING',
          progress: 0,
          remaining: 29,
          job: 'gridfinitystoragebox_5xy_handle',
        ),
      });

      expect(fake.lastProgress, isNull);
      expect(fake.lastIndeterminate, isTrue);
      // The estimate is a separate fact from the position, and it survives.
      expect(fake.lastBody, contains('0%'));
      expect(fake.lastBody, contains('ETA'));
    });

    testAt('the bar stops animating on the first measured percent', (_) {
      final fake = RecordingNotifications();
      final m = monitor(fake);
      m.update({1: _status(state: 'RUNNING', progress: 0, remaining: 29)});
      expect(fake.lastIndeterminate, isTrue);

      m.update({1: _status(state: 'RUNNING', progress: 1, remaining: 28)});
      expect(fake.lastProgress, 1);
      expect(fake.lastIndeterminate, isFalse);
    });

    testAt('a first layer keeps the estimate it already reported', (_) {
      final fake = RecordingNotifications();
      final m = monitor(fake);
      m.update({
        1: _status(
          id: 1,
          state: 'RUNNING',
          progress: 40,
          remaining: 80,
          name: 'X1 Carbon',
        ),
        2: _status(
          id: 2,
          state: 'RUNNING',
          progress: 0,
          remaining: 12,
          name: 'P1S',
        ),
      });

      // The third reading of a zero, and the one a rule written on
      // `isPreparing` alone gets wrong: zero percent with a real estimate is a
      // first layer, not a machine that has said nothing. Twelve minutes beats
      // eighty and the ETA is a clock time.
      expect(fake.lastBody, contains('P1S (0%'));
      expect(fake.lastBody, isNot(contains('soon')));
      expect(fake.lastBody, contains('ETA'));
    });
  });

  testAt('RUNNING → FINISH: one "finished" alert and a clean-up', (_) {
    final fake = RecordingNotifications();
    final m = monitor(fake);
    m.update({
      1: _status(state: 'RUNNING', progress: 99, remaining: 1, job: 'x'),
    });
    m.update({
      1: _status(state: 'FINISH', progress: 100, remaining: 0, job: 'x'),
    });

    expect(fake.alerts.length, 1);
    expect(fake.alerts.single['title'], 'Print finished');
    expect(fake.alerts.single['body'], 'x is done');
    expect(fake.clearCount, greaterThanOrEqualTo(1));

    // Further FINISH frames do not fire the alert again.
    m.update({
      1: _status(state: 'FINISH', progress: 100, remaining: 0, job: 'x'),
    });
    expect(fake.alerts.length, 1);
  });

  testAt('RUNNING → FAILED: a "failed" alert', (_) {
    final fake = RecordingNotifications();
    final m = monitor(fake);
    m.update({
      1: _status(state: 'RUNNING', progress: 30, remaining: 50, job: 'y'),
    });
    m.update({
      1: _status(state: 'FAILED', progress: 30, remaining: 0, job: 'y'),
    });
    expect(fake.alerts.single['title'], 'Print failed');
    expect(fake.alerts.single['body'], 'y failed');
  });

  testAt('two printers: the line and the bar both follow the nearest ETA', (_) {
    final fake = RecordingNotifications();
    final m = monitor(fake);
    m.update({
      1: _status(
        id: 1,
        state: 'RUNNING',
        progress: 10,
        remaining: 200,
        job: 'long',
        name: 'X1C',
      ),
      2: _status(
        id: 2,
        state: 'RUNNING',
        progress: 80,
        remaining: 15,
        job: 'soon',
        name: 'P1S',
      ),
    });

    expect(fake.lastBody, contains('P1S (80%')); // finishes soonest
    // The bar belongs to the same print as the line and the ETA.
    expect(fake.lastProgress, 80);
    expect(fake.lastTitle, '2 printing');
  });

  testAt('the end of every print clears the ongoing notification', (_) {
    final fake = RecordingNotifications();
    final m = monitor(fake);
    m.update({1: _status(state: 'RUNNING', progress: 50, remaining: 30)});
    expect(fake.clearCount, 0);
    m.update({1: _status(state: 'IDLE', progress: 0, remaining: 0)});
    expect(fake.clearCount, 1);
  });

  // The socket never says a printer was deleted, so the service learns it from
  // the server's list and tells the monitor with `forget`.
  group('forget (printers deleted on the server)', () {
    testAt('the only printing printer going clears the ongoing notification', (
      _,
    ) {
      final fake = RecordingNotifications();
      final m = monitor(fake);
      m.update({1: _status(state: 'RUNNING', progress: 50, remaining: 30)});
      expect(fake.clearCount, 0);

      m.forget({1});

      expect(fake.clearCount, 1);
    });

    testAt('one of two printing machines going re-posts it for the other', (_) {
      final fake = RecordingNotifications();
      final m = monitor(fake);
      m.update({
        1: _status(state: 'RUNNING', progress: 50, remaining: 30, name: 'A'),
        2: _status(state: 'RUNNING', progress: 20, remaining: 90, name: 'B'),
      });
      expect(fake.lastTitle, '2 printing');

      m.forget({1});

      expect(fake.clearCount, 0);
      expect(fake.lastTitle, isNot('2 printing'));
      expect(fake.lastProgress, 20, reason: "the other printer's bar");
    });

    // Not an event: nothing about the printer's end was seen, so nothing is
    // announced as one.
    testAt('says nothing about the print it was in the middle of', (_) {
      final fake = RecordingNotifications();
      final m = monitor(fake);
      m.update({1: _status(state: 'RUNNING', progress: 50, remaining: 30)});

      m.forget({1});

      expect(fake.alerts, isEmpty);
    });

    // A printer the server lists again is a new one to the monitor, so its
    // first frame is a baseline: a print that ended while it was away is not
    // announced as ending now.
    testAt('a printer that comes back is primed, not alerted about', (_) {
      final fake = RecordingNotifications();
      final m = monitor(fake);
      m.update({1: _status(state: 'RUNNING', progress: 99, remaining: 1)});
      m.forget({1});

      m.update({1: _status(state: 'FINISH', progress: 100, remaining: 0)});

      expect(fake.alerts, isEmpty);
    });

    testAt('forgetting nothing, or what was never there, changes nothing', (_) {
      final fake = RecordingNotifications();
      final m = monitor(fake);
      m.update({1: _status(state: 'RUNNING', progress: 50, remaining: 30)});
      final posts = fake.ongoingCount;

      m
        ..forget({})
        ..forget({9});

      expect(fake.clearCount, 0);
      expect(fake.ongoingCount, posts);
    });
  });

  // --- New events (all enabled) ---

  PrintMonitor monitorAll(
    RecordingNotifications fake, {
    TimerFactory? timer,
    String? Function(HmsError)? hmsDescribe,
    PrinterProvider? Function(int)? providerOf,
  }) => PrintMonitor(
    fake,
    serverId: serverTag(_server),
    providerOf: providerOf,
    prefs: _allOn,
    l10n: () => en,
    timerFactory: timer,
    hmsDescribe: hmsDescribe,
  );

  // HMS notifications now require a known description (parity with bambuddy) —
  // treat every code as documented unless a test says otherwise.
  String? describeAll(HmsError e) => 'desc';

  // Alerts of one type share an id per printer; the band is computed the way
  // production does it, so the test does not pin itself to its width.
  int bandId(int band, [int printerId = 1]) =>
      band * alertBandWidth + printerId;

  // The last alert with a given id (alerts of the same type share an id per
  // printer — on the device a new one replaces the old; here the fake keeps all).
  Map<String, Object?>? alertById(RecordingNotifications fake, int id) {
    Map<String, Object?>? found;
    for (final a in fake.alerts) {
      if (a['id'] == id) found = a;
    }
    return found;
  }

  // HMS error alerts: the id is now unique per (printer, code), so we look them
  // up by title rather than by a fixed id. Each has its own id, so several
  // concurrent faults produce several separate notifications (different ids).
  final errorTitle = en.notifErrorTitle;
  List<Map<String, Object?>> errorAlerts(RecordingNotifications fake) => [
    for (final a in fake.alerts)
      if (a['title'] == errorTitle) a,
  ];

  testAt('starting a print fires the "started" alert (when enabled)', (_) {
    final fake = RecordingNotifications();
    final m = monitorAll(fake);
    m.update({1: _status(state: 'IDLE')});
    expect(alertById(fake, bandId(3)), isNull);
    m.update({1: _status(state: 'RUNNING', job: 'cube.3mf')});
    expect(alertById(fake, bandId(3))?['title'], 'Print started');
  });

  testAt('first layer DONE: alerts once, only when layer_num reaches 2', (_) {
    final fake = RecordingNotifications();
    final m = monitorAll(fake);
    m.update({1: _status(state: 'RUNNING', job: 'x', layerNum: 0)});
    expect(alertById(fake, bandId(4)), isNull);
    // Layer 1 only STARTED — not finished yet, no alert.
    m.update({1: _status(state: 'RUNNING', job: 'x', layerNum: 1)});
    expect(alertById(fake, bandId(4)), isNull);
    // Layer 2 → layer 1 is complete (parity with bambuddy's layer_num ≥ 2).
    m.update({1: _status(state: 'RUNNING', job: 'x', layerNum: 2)});
    expect(alertById(fake, bandId(4)), isNotNull);
    fake.alerts.clear();
    m.update({1: _status(state: 'RUNNING', job: 'x', layerNum: 3)});
    expect(alertById(fake, bandId(4)), isNull); // no repeat
  });

  group('a slicer pause coming up', () {
    /// Every event the cases above use, plus this one, with the lead time the
    /// server would give.
    PrintMonitor withPause(
      RecordingNotifications fake, {
      int Function()? lead,
      NotificationPrefs? prefs,
    }) => PrintMonitor(
      fake,
      serverId: serverTag(_server),
      prefs:
          prefs ??
          NotificationPrefs(
            enabled: {..._allOn.enabled, NotifEvent.pauseUpcoming},
          ),
      l10n: () => en,
      pauseLeadMinutes: lead,
    );

    /// The first frame a monitor sees is its baseline and warns of nothing, so
    /// every case opens with one that is still far from the pause.
    PrinterStatus frame(
      int? minutes, {
      int layer = 120,
      int id = 1,
      String job = 'bracket',
      int printing = 40,
    }) => _status(
      id: id,
      state: 'RUNNING',
      job: job,
      layerNum: printing,
      pause: NextPause(layer: layer, minutes: minutes),
    );

    Map<String, Object?>? warning(RecordingNotifications fake, [int id = 1]) =>
        alertById(fake, bandId(17, id));

    testAt('warns once when the pause is as close as the lead time, and says '
        'when and where', (_) {
      final fake = RecordingNotifications();
      final m = withPause(fake);
      m.update({1: frame(12)});
      m.update({1: frame(6)});
      expect(warning(fake), isNull);

      m.update({1: frame(5)});
      expect(warning(fake)?['title'], 'Pause coming up');
      expect(warning(fake)?['body'], contains('pause in 5 minutes'));
      expect(warning(fake)?['body'], contains('at layer 120'));

      fake.alerts.clear();
      m.update({1: frame(4)});
      m.update({1: frame(1)});
      expect(warning(fake), isNull, reason: 'one warning per pause');
    });

    testAt('the lead time is the server\'s, read on every frame', (_) {
      final fake = RecordingNotifications();
      var lead = 30;
      final m = withPause(fake, lead: () => lead);
      m.update({1: frame(40)});
      expect(warning(fake), isNull);

      lead = 10; // an administrator changed it on the server
      m.update({1: frame(25)});
      expect(warning(fake), isNull, reason: '25 is outside the new lead');
      m.update({1: frame(10)});
      expect(warning(fake), isNotNull);
    });

    testAt('the next pause is a warning of its own', (_) {
      final fake = RecordingNotifications();
      final m = withPause(fake);
      m.update({1: frame(40)});
      m.update({1: frame(5)});
      expect(fake.alerts, hasLength(1));

      m.update({1: frame(3, layer: 200)});
      expect(fake.alerts, hasLength(2));
      expect(warning(fake)?['body'], contains('at layer 200'));
    });

    testAt('no minutes, no warning: a layer alone is not a time', (_) {
      final fake = RecordingNotifications();
      final m = withPause(fake);
      m.update({1: frame(40)});
      m.update({1: frame(null)});
      m.update({1: frame(null, layer: 2)});
      expect(warning(fake), isNull);
    });

    testAt('a pause that is here says so', (_) {
      final fake = RecordingNotifications();
      final m = withPause(fake);
      m.update({1: frame(40)});
      m.update({1: frame(0)});
      // The one-letter word is glued to the next one (`just l10n-glue`).
      expect(warning(fake)?['body'], matches(RegExp(r'under a\s+minute')));
    });

    testAt('a pause already inside the lead when the monitor starts is '
        'recorded, not warned about', (_) {
      final fake = RecordingNotifications();
      final m = withPause(fake);
      m.update({1: frame(3)});
      m.update({1: frame(2)});
      expect(warning(fake), isNull);

      // Another pause is a new one.
      m.update({1: frame(3, layer: 200)});
      expect(warning(fake), isNotNull);
    });

    testAt('a pause already due is recorded even when the first frame is the '
        'printer in a stage of its own', (_) {
      final fake = RecordingNotifications();
      final m = withPause(fake);
      // Bed levelling on the first frame: not a job being laid down, but the
      // pause is ahead all the same.
      m.update({
        1: _status(
          state: 'RUNNING',
          job: 'bracket',
          layerNum: 3,
          stgCur: 1,
          pause: const NextPause(layer: 120, minutes: 3),
        ),
      });
      // The stage ends, with job numbers of their own.
      m.update({1: frame(2, printing: 4)});
      m.update({1: frame(1, printing: 5)});

      expect(warning(fake), isNull);
    });

    testAt('a new print is warned about again, even at the same layer', (_) {
      final fake = RecordingNotifications();
      final m = withPause(fake);
      m.update({1: frame(40)});
      m.update({1: frame(4)});
      expect(fake.alerts.where((a) => a['id'] == bandId(17)), hasLength(1));

      m.update({1: _status(state: 'FINISH')});
      m.update({1: _status(state: 'IDLE')});
      // The next job, with numbers of its own, and the same pause layer.
      m.update({1: frame(40, job: 'other', printing: 2)});
      m.update({1: frame(4, job: 'other', printing: 3)});
      expect(fake.alerts.where((a) => a['id'] == bandId(17)), hasLength(2));
    });

    testAt('each printer has its own', (_) {
      final fake = RecordingNotifications();
      final m = withPause(fake);
      m.update({1: frame(40), 2: frame(40, id: 2)});
      m.update({1: frame(4), 2: frame(40, id: 2)});
      expect(warning(fake, 1), isNotNull);
      expect(warning(fake, 2), isNull);

      m.update({1: frame(3), 2: frame(4, id: 2)});
      expect(warning(fake, 2), isNotNull);
    });

    testAt('switched off, it stays quiet', (_) {
      final fake = RecordingNotifications();
      final m = withPause(fake, prefs: _allOn);
      m.update({1: frame(40)});
      m.update({1: frame(4)});
      expect(warning(fake), isNull);
    });

    testAt('on by default', (_) {
      final fake = RecordingNotifications();
      final m = withPause(fake, prefs: NotificationPrefs.defaults);
      m.update({1: frame(40)});
      m.update({1: frame(4)});
      expect(warning(fake), isNotNull);
    });
  });

  group('a print sent while the previous one is still on the wire', () {
    // The report this group exists for: a print finished, the next was sent,
    // and seconds later the watch announced the FIRST one's first layer.
    //
    // bambuddy's state is a rolling merge of the printer's partial MQTT
    // reports, so the frame that flips the printer back to RUNNING still
    // carries the finished job's name, layer and percentage — the printer has
    // not published the new job's yet. On top of that the firmware ticks
    // `layer_num` through the pre-print sequence (server #1837), so the
    // counter reaches 2 while the bed is still being scanned.

    /// Print A running past its first layer, then finishing there.
    void finishPrintA(PrintMonitor m, {required int layer}) {
      m.update({
        1: _status(
          state: 'RUNNING',
          job: 'A.3mf',
          layerNum: layer,
          progress: 90,
        ),
      });
      m.update({
        1: _status(
          state: 'FINISH',
          job: 'A.3mf',
          layerNum: layer,
          progress: 100,
        ),
      });
    }

    testAt("the finished job's layer does not announce a first layer", (_) {
      final fake = RecordingNotifications();
      final m = monitorAll(fake);
      // A ends on layer 8 — inside the [2, 10] window, so the window alone
      // would not save this.
      finishPrintA(m, layer: 8);
      fake.alerts.clear();

      // B is dispatched: RUNNING again, every job number on the wire still A's.
      m.update({
        1: _status(state: 'RUNNING', job: 'A.3mf', layerNum: 8, progress: 100),
      });
      expect(
        alertById(fake, bandId(4)),
        isNull,
        reason: 'nothing about B has arrived yet',
      );
      m.update({
        1: _status(state: 'RUNNING', job: 'A.3mf', layerNum: 8, progress: 100),
      });
      expect(alertById(fake, bandId(4)), isNull);

      // The printer finally publishes B, from its layer 0.
      m.update({
        1: _status(state: 'RUNNING', job: 'B.3mf', layerNum: 0, progress: 0),
      });
      expect(alertById(fake, bandId(4)), isNull);
      m.update({
        1: _status(state: 'RUNNING', job: 'B.3mf', layerNum: 2, progress: 1),
      });
      expect(
        alertById(fake, bandId(4))?['body'],
        contains('B.3mf'),
        reason: "B's own first layer, under B's own name",
      );
    });

    testAt('a layer ticked by the pre-print sequence is not the first layer', (
      _,
    ) {
      final fake = RecordingNotifications();
      final m = monitorAll(fake);
      finishPrintA(m, layer: 8);
      fake.alerts.clear();

      // Dispatch, then the pre-print sequence ticking layers: bed scan (9) and
      // nozzle cleaning (14). The name on the wire is still A's, which is what
      // the reported notification showed.
      m.update({
        1: _status(state: 'RUNNING', job: 'A.3mf', layerNum: 8, progress: 100),
      });
      m.update({
        1: _status(state: 'RUNNING', job: 'A.3mf', layerNum: 2, stgCur: 9),
      });
      expect(alertById(fake, bandId(4)), isNull);
      m.update({
        1: _status(state: 'RUNNING', job: 'A.3mf', layerNum: 3, stgCur: 14),
      });
      expect(alertById(fake, bandId(4)), isNull);

      // Stage 0 is "Printing": the alert was owed, not lost, and it names B.
      m.update({
        1: _status(state: 'RUNNING', job: 'B.3mf', layerNum: 3, stgCur: 0),
      });
      expect(alertById(fake, bandId(4))?['body'], contains('B.3mf'));
    });

    testAt('a counter far past the first layer is not news', (_) {
      final fake = RecordingNotifications();
      final m = monitorAll(fake);
      // The same window bambuddy uses: [2, 10]. Above it the number belongs to
      // a print we joined halfway or to the one that just ended.
      finishPrintA(m, layer: 40);
      fake.alerts.clear();
      m.update({
        1: _status(state: 'RUNNING', job: 'A.3mf', layerNum: 40, progress: 100),
      });
      m.update({
        1: _status(state: 'RUNNING', job: 'B.3mf', layerNum: 40, stgCur: 0),
      });
      expect(alertById(fake, bandId(4)), isNull);
    });

    testAt('a server that reports no stage still gets the alert', (_) {
      final fake = RecordingNotifications();
      final m = monitorAll(fake);
      // `stg_cur` has been in every status the server sends since v0.1.6, older
      // than any version this app talks to — but a frame without it must keep
      // working: null is "no stage reported", not "preparing".
      m.update({1: _status(state: 'IDLE')});
      m.update({1: _status(state: 'RUNNING', job: 'x', layerNum: 0)});
      m.update({1: _status(state: 'RUNNING', job: 'x', layerNum: 2)});
      expect(alertById(fake, bandId(4)), isNotNull);
    });

    testAt("the finished job's percentage does not fire milestones", (_) {
      final fake = RecordingNotifications();
      final m = monitorAll(fake);
      // The other half of the same stale frame: 100% from the print that just
      // came off the plate would cross all three thresholds at once.
      finishPrintA(m, layer: 5);
      fake.alerts.clear();
      m.update({
        1: _status(state: 'RUNNING', job: 'A.3mf', layerNum: 5, progress: 100),
      });
      expect(fake.alerts.where((a) => a['id'] == bandId(5)), isEmpty);

      m.update({
        1: _status(state: 'RUNNING', job: 'B.3mf', layerNum: 1, progress: 0),
      });
      m.update({
        1: _status(state: 'RUNNING', job: 'B.3mf', layerNum: 9, progress: 30),
      });
      expect(
        alertById(fake, bandId(5))?['title'],
        '25% printed',
        reason: "B's own thresholds still work",
      );
    });

    // The same race seen by a monitor that is *born* into it. The background
    // isolate is rebuilt on every entry into the background, so the first frame
    // this monitor ever sees — the one it primes from, firing nothing — can be
    // the stale one. Priming records the printer as already printing, so no
    // print-start edge follows to clear a latch set from that frame.
    testAt(
      "a monitor primed mid-dispatch still announces the new print's first layer",
      (_) {
        final fake = RecordingNotifications();
        final m = monitorAll(fake);
        // Layer 3 with the bed being scanned (stage 9), under A's name: the
        // pre-print sequence of B, described with what is left of A.
        m.update({
          1: _status(state: 'RUNNING', job: 'A.3mf', layerNum: 3, stgCur: 9),
        });
        m.update({
          1: _status(state: 'RUNNING', job: 'B.3mf', layerNum: 2, stgCur: 0),
        });
        expect(
          alertById(fake, bandId(4))?['body'],
          contains('B.3mf'),
          reason: 'the baseline may not spend an alert this print is owed',
        );
      },
    );

    testAt('a monitor primed mid-dispatch keeps the new thresholds', (_) {
      final fake = RecordingNotifications();
      final m = monitorAll(fake);
      // A's 100% as a baseline would latch all three thresholds at once.
      m.update({
        1: _status(
          state: 'RUNNING',
          job: 'A.3mf',
          layerNum: 3,
          progress: 100,
          stgCur: 9,
        ),
      });
      m.update({
        1: _status(
          state: 'RUNNING',
          job: 'B.3mf',
          layerNum: 4,
          progress: 30,
          stgCur: 0,
        ),
      });
      expect(alertById(fake, bandId(5))?['title'], '25% printed');
    });

    testAt(
      'a stage entered mid-print holds a threshold back, it does not drop it',
      (_) {
        final fake = RecordingNotifications();
        final m = monitorAll(fake);
        m.update({1: _status(state: 'IDLE')});
        m.update({
          1: _status(
            state: 'RUNNING',
            job: 'B.3mf',
            layerNum: 5,
            progress: 10,
            stgCur: 0,
          ),
        });
        // 25% is crossed during a filament change (stage 4). The gate does not
        // distinguish this from the pre-print sequence, so the crossing waits —
        // the accepted price of the frame that fired three thresholds off a stale
        // 100%.
        m.update({
          1: _status(
            state: 'RUNNING',
            job: 'B.3mf',
            layerNum: 30,
            progress: 26,
            stgCur: 4,
          ),
        });
        expect(fake.alerts.where((a) => a['id'] == bandId(5)), isEmpty);
        // Nothing latched while it waited, so the alert is still owed once the
        // printer is laying plastic again.
        m.update({
          1: _status(
            state: 'RUNNING',
            job: 'B.3mf',
            layerNum: 31,
            progress: 27,
            stgCur: 0,
          ),
        });
        expect(alertById(fake, bandId(5))?['title'], '25% printed');
      },
    );
  });

  testAt('milestones: 25/50/75 once each', (_) {
    final fake = RecordingNotifications();
    final m = monitorAll(fake);
    m.update({1: _status(state: 'RUNNING', job: 'x', progress: 10)});
    expect(fake.alerts.where((a) => a['id'] == 5001), isEmpty);
    m.update({1: _status(state: 'RUNNING', job: 'x', progress: 30)});
    expect(alertById(fake, bandId(5))?['title'], '25% printed');
    m.update({1: _status(state: 'RUNNING', job: 'x', progress: 55)});
    expect(alertById(fake, bandId(5))?['title'], '50% printed');
    fake.alerts.clear();
    m.update({1: _status(state: 'RUNNING', job: 'x', progress: 60)});
    expect(fake.alerts, isEmpty); // nothing new was crossed
  });

  testAt('milestones: the prep-phase percentage does not fire the thresholds', (
    _,
  ) {
    final fake = RecordingNotifications();
    final m = monitorAll(fake);
    // Calibration reports its own percentage at layer_num == 0 — an observed jump
    // of 6 → 60 in 300 ms crossed 25 and 50 before the first layer.
    m.update({
      1: _status(state: 'RUNNING', job: 'x', progress: 6, layerNum: 0),
    });
    m.update({
      1: _status(state: 'RUNNING', job: 'x', progress: 60, layerNum: 0),
    });
    expect(fake.alerts.where((a) => a['id'] == 5001), isEmpty);
    // The print really starts: the percentage counts from zero and the thresholds
    // work normally.
    m.update({
      1: _status(state: 'RUNNING', job: 'x', progress: 5, layerNum: 1),
    });
    expect(fake.alerts.where((a) => a['id'] == 5001), isEmpty);
    m.update({
      1: _status(state: 'RUNNING', job: 'x', progress: 30, layerNum: 8),
    });
    expect(alertById(fake, bandId(5))?['title'], '25% printed');
  });

  testAt(
    'milestones: priming on a calibration frame does not eat the thresholds',
    (_) {
      final fake = RecordingNotifications();
      final m = monitorAll(fake);
      // The first frame is calibration at 60% — used as the baseline it would latch
      // 25 and 50 as sent and mute them for the whole real print.
      m.update({
        1: _status(state: 'RUNNING', job: 'x', progress: 60, layerNum: 0),
      });
      m.update({
        1: _status(state: 'RUNNING', job: 'x', progress: 30, layerNum: 8),
      });
      expect(alertById(fake, bandId(5))?['title'], '25% printed');
      m.update({
        1: _status(state: 'RUNNING', job: 'x', progress: 55, layerNum: 15),
      });
      expect(alertById(fake, bandId(5))?['title'], '50% printed');
    },
  );

  // What an OctoPrint, and a Klipper whose G-code names no layers, send for the
  // whole job.
  PrinterStatus layerless(double progress, {int stage = -1, int total = 0}) =>
      _status(
        state: 'RUNNING',
        job: 'x',
        progress: progress,
        layerNum: 0,
        totalLayers: total,
        stgCur: stage,
      );

  PrintMonitor monitorOf(RecordingNotifications fake, PrinterProvider p) =>
      monitorAll(fake, providerOf: (_) => p);

  testAt('milestones: a printer that is no Bambu is judged by its percent', (
    _,
  ) {
    final fake = RecordingNotifications();
    final m = monitorOf(fake, PrinterProvider.octoprint);
    m.update({1: layerless(2)});
    m.update({1: layerless(30)});
    expect(alertById(fake, bandId(5))?['title'], en.notifMilestoneTitle(25));
    // A Klipper that knows the total but never the current layer.
    m.update({1: layerless(55, total: 120)});
    expect(alertById(fake, bandId(5))?['title'], en.notifMilestoneTitle(50));
  });

  testAt('milestones: priming such a job mid-way latches what is past', (_) {
    final fake = RecordingNotifications();
    final m = monitorOf(fake, PrinterProvider.klipper);
    m.update({1: layerless(60)});
    m.update({1: layerless(61)});
    expect(fake.alerts, isEmpty);
    m.update({1: layerless(76)});
    expect(alertById(fake, bandId(5))?['title'], en.notifMilestoneTitle(75));
  });

  testAt('milestones: a named stage still holds it', (_) {
    final fake = RecordingNotifications();
    final m = monitorOf(fake, PrinterProvider.klipper);
    m.update({1: layerless(2)});
    m.update({1: layerless(30, stage: 2)});
    expect(fake.alerts, isEmpty);
  });

  testAt('milestones: a Bambu at layer 0 with no total yet stays held', (_) {
    final fake = RecordingNotifications();
    final m = monitorOf(fake, PrinterProvider.bambu);
    m.update({1: layerless(2)});
    m.update({1: layerless(85)});
    expect(fake.alerts, isEmpty);
  });

  testAt('milestones: a PrusaLink threshold waits for a second frame', (_) {
    final fake = RecordingNotifications();
    final m = monitorOf(fake, PrinterProvider.prusalink);
    m.update({1: layerless(2)});
    // One stray 75 %, then the real figure: nothing.
    m.update({1: layerless(76)});
    m.update({1: layerless(3)});
    expect(fake.alerts, isEmpty);
    m.update({1: layerless(26)});
    expect(fake.alerts, isEmpty);
    m.update({1: layerless(27)});
    expect(alertById(fake, bandId(5))?['title'], en.notifMilestoneTitle(25));
  });

  testAt('milestones: another printer\'s frame is no second sample', (_) {
    final fake = RecordingNotifications();
    final m = monitorOf(fake, PrinterProvider.prusalink);
    final stray = layerless(76);
    PrinterStatus other(double temp) =>
        _status(id: 2, state: 'IDLE', temps: {'bed': temp});
    m.update({1: layerless(2), 2: other(20)});
    m.update({1: stray, 2: other(20)});
    m.update({1: stray, 2: other(21)});
    m.update({1: stray, 2: other(22)});
    expect(fake.alerts, isEmpty);
  });

  testAt('milestones: a roster that comes late announces nothing past', (_) {
    final fake = RecordingNotifications();
    PrinterProvider? listed;
    final m = monitorAll(fake, providerOf: (_) => listed);
    m.update({1: layerless(60)});
    listed = PrinterProvider.klipper;
    m.update({1: layerless(61)});
    expect(fake.alerts.where((a) => a['id'] == bandId(5)), isEmpty);
    m.update({1: layerless(76)});
    expect(alertById(fake, bandId(5))?['title'], en.notifMilestoneTitle(75));
  });

  // The roster lands between the first frame and the second.
  (RecordingNotifications, PrintMonitor, void Function()) lateRoster(
    PrinterProvider provider,
  ) {
    final fake = RecordingNotifications();
    PrinterProvider? listed;
    final m = monitorAll(fake, providerOf: (_) => listed);
    return (fake, m, () => listed = provider);
  }

  Iterable<Object?> milestoneTitles(RecordingNotifications fake) =>
      fake.alerts.where((a) => a['id'] == bandId(5)).map((a) => a['title']);

  testAt('milestones: a crossing in the roster\'s own frame still fires', (_) {
    final (fake, m, list) = lateRoster(PrinterProvider.klipper);
    m.update({1: layerless(24)});
    list();
    m.update({1: layerless(25)});
    expect(milestoneTitles(fake), [en.notifMilestoneTitle(25)]);
  });

  testAt('milestones: a stray frame as the roster lands silences nothing', (_) {
    final (fake, m, list) = lateRoster(PrinterProvider.prusalink);
    m.update({1: layerless(3)});
    list();
    m.update({1: layerless(76)});
    m.update({1: layerless(26)});
    m.update({1: layerless(27)});
    expect(milestoneTitles(fake), [en.notifMilestoneTitle(25)]);
  });

  testAt('milestones: a percentage carried into a named stage is not past', (
    _,
  ) {
    final (fake, m, list) = lateRoster(PrinterProvider.klipper);
    m.update({1: layerless(85, stage: 2)});
    list();
    m.update({1: layerless(85, stage: 2)});
    m.update({1: layerless(1)});
    m.update({1: layerless(26)});
    expect(milestoneTitles(fake), [en.notifMilestoneTitle(25)]);
  });

  testAt('milestones: the last job\'s 100 % is not past for a new one', (_) {
    final (fake, m, list) = lateRoster(PrinterProvider.klipper);
    m.update({1: _status(state: 'IDLE')});
    final stale = layerless(100);
    m.update({1: stale});
    list();
    m.update({1: stale});
    m.update({1: layerless(1)});
    m.update({1: layerless(26)});
    expect(milestoneTitles(fake), [en.notifMilestoneTitle(25)]);
  });

  testAt('milestones: priming mid-print still latches the thresholds', (_) {
    final fake = RecordingNotifications();
    final m = monitorAll(fake);
    m.update({
      1: _status(state: 'RUNNING', job: 'x', progress: 60, layerNum: 40),
    });
    m.update({
      1: _status(state: 'RUNNING', job: 'x', progress: 62, layerNum: 41),
    });
    expect(fake.alerts.where((a) => a['id'] == 5001), isEmpty);
    m.update({
      1: _status(state: 'RUNNING', job: 'x', progress: 80, layerNum: 55),
    });
    expect(alertById(fake, bandId(5))?['title'], '75% printed');
  });

  testAt(
    'plate not empty: alerts from the WS plate_not_empty frame, not the status',
    (_) {
      final fake = RecordingNotifications();
      final m = monitorAll(fake);
      // The end of a print raises awaiting_plate_clear in the status — that must NOT
      // fire the alert (it is a queue gate, not object detection on the plate).
      m.update({1: _status(state: 'RUNNING', job: 'x')});
      m.update({1: _status(state: 'FINISH', awaitingPlateClear: true)});
      expect(alertById(fake, bandId(6)), isNull);
      // Only a separate WS frame fires the alert (with the printer name from it).
      m.onPlateNotEmpty(1, 'X1C');
      final alert = alertById(fake, bandId(6));
      expect(alert, isNotNull);
      expect(alert!['body'], contains('X1C'));
    },
  );

  testAt('plate check failed: says why, in the place of "not empty"', (_) {
    final fake = RecordingNotifications();
    final m = monitorAll(fake);
    m.onPlateCheckFailed(1, ' X1C ', PlateCheckFailure.noCameraFrame);
    final alert = alertById(fake, bandId(6))!;
    expect(alert['title'], en.plateCheckNotRun);
    expect(alert['body'], en.plateCheckFailedBody('X1C', en.plateCheckNoFrame));

    m.onPlateCheckFailed(2, null, PlateCheckFailure.error);
    expect(
      alertById(fake, bandId(6, 2))!['body'],
      contains(en.statsPrinterFallback('2')),
    );

    final quiet = RecordingNotifications();
    PrintMonitor(
      quiet,
      serverId: serverTag(_server),
      prefs: const NotificationPrefs(enabled: {}),
      l10n: () => en,
    ).onPlateCheckFailed(1, 'X1C', PlateCheckFailure.error);
    expect(alertById(quiet, bandId(6)), isNull);
  });

  testAt('plate not empty: respects the event being disabled in prefs', (_) {
    final fake = RecordingNotifications();
    final m = monitor(fake); // default prefs: plateNotEmpty on, but…
    final off = PrintMonitor(
      fake,
      serverId: serverTag(_server),
      prefs: const NotificationPrefs(enabled: {}),
      l10n: () => en,
    );
    off.onPlateNotEmpty(1, 'X1C');
    expect(alertById(fake, bandId(6)), isNull);
    // sanity: the default monitor (plate on) does fire
    m.onPlateNotEmpty(1, 'X1C');
    expect(alertById(fake, bandId(6)), isNotNull);
  });

  testAt(
    'offline: alerts only once the grace runs out; coming back online cancels it',
    (_) {
      final fake = RecordingNotifications();
      final timers = <FakeTimer>[];
      final m = monitorAll(
        fake,
        timer: (d, cb) {
          final t = FakeTimer(Duration.zero, cb);
          timers.add(t);
          return t;
        },
      );

      m.update({1: _status(state: 'IDLE', connected: true)});
      m.update({1: _status(state: 'IDLE', connected: false)});
      expect(
        alertById(fake, bandId(7)),
        isNull,
      ); // not yet — waiting on the grace
      expect(timers, hasLength(1));
      timers.single.fire();
      expect(alertById(fake, bandId(7))?['title'], 'Printer offline');

      // Second episode: offline, but back online before the grace runs out → no alert.
      final fake2 = RecordingNotifications();
      final timers2 = <FakeTimer>[];
      final m2 = monitorAll(
        fake2,
        timer: (d, cb) {
          final t = FakeTimer(Duration.zero, cb);
          timers2.add(t);
          return t;
        },
      );
      m2.update({1: _status(state: 'IDLE', connected: true)});
      m2.update({1: _status(state: 'IDLE', connected: false)});
      m2.update({1: _status(state: 'IDLE', connected: true)});
      timers2.single.fire(); // cancelled — no effect
      expect(alertById(fake2, 7001), isNull);
    },
  );

  testAt(
    'HMS fault: a new code alerts, a repeat does not; after the grace it alerts '
    'again',
    (time) {
      final fake = RecordingNotifications();
      final timers = _Timers();
      final m = monitorAll(fake, timer: timers.call, hmsDescribe: describeAll);
      const err = HmsError(code: 'A', severity: 2);
      m.update({1: _status(state: 'RUNNING')}); // priming — no faults
      m.update({
        1: _status(state: 'RUNNING', hms: [err]),
      });
      timers.elapseHolds();
      expect(errorAlerts(fake), hasLength(1));
      fake.alerts.clear();
      m.update({
        1: _status(state: 'RUNNING', hms: [err]),
      });
      timers.elapseHolds();
      expect(errorAlerts(fake), isEmpty); // the same code
      // A short gap (< grace) and back → still the same fault, no second alert.
      m.update({1: _status(state: 'RUNNING', hms: const [])});
      time.tick(const Duration(seconds: 5));
      m.update({
        1: _status(state: 'RUNNING', hms: [err]),
      });
      timers.elapseHolds();
      expect(errorAlerts(fake), isEmpty);
      // A longer absence (> grace) → the code is forgotten, a new occurrence alerts.
      // Frames keep arriving throughout — silence across the whole feed is a
      // different situation and has its own test below.
      for (var i = 0; i < 4; i++) {
        time.tick(const Duration(seconds: 10));
        m.update({1: _status(state: 'RUNNING', hms: const [])});
      }
      m.update({
        1: _status(state: 'RUNNING', hms: [err]),
      });
      timers.elapseHolds();
      expect(errorAlerts(fake), hasLength(1));
    },
  );

  testAt('HMS fault: alerts once it has stood for 15 s, not before', (_) {
    final fake = RecordingNotifications();
    final timers = _Timers();
    final m = monitorAll(fake, timer: timers.call, hmsDescribe: describeAll);
    const err = HmsError(code: 'A', severity: 2);
    m.update({1: _status(state: 'RUNNING')}); // priming
    m.update({
      1: _status(state: 'RUNNING', hms: [err]),
    });
    m.update({
      1: _status(state: 'RUNNING', hms: [err]),
    });

    expect(errorAlerts(fake), isEmpty);
    expect(timers.holds, hasLength(1), reason: 'one hold, not one per frame');
    timers.elapseHolds();
    expect(errorAlerts(fake), hasLength(1));
  });

  testAt(
    'HMS fault: the X2D power-up pair clears inside the hold (report #46)',
    (_) {
      // The frames of bug report #46: the plug switched on, the printer reports
      // its AC board broken for ~5 s — including a one-frame disconnect — and
      // then nothing.
      final fake = RecordingNotifications();
      final timers = _Timers();
      final m = monitorAll(fake, timer: timers.call, hmsDescribe: describeAll);
      const chamber = HmsError(
        code: '0x1000a',
        attr: 0x03009100,
        severity: 1,
        fullCode: '030091000001000A',
      );
      const bed = HmsError(
        code: '0x1000a',
        attr: 0x03000100,
        severity: 1,
        fullCode: '030001000001000A',
      );
      m.update({1: _status(state: 'FINISH', connected: false)}); // priming
      m.update({
        1: _status(state: 'FINISH', hms: [chamber, bed]),
      });
      m.update({
        1: _status(state: 'FINISH', connected: false, hms: [chamber, bed]),
      });
      m.update({
        1: _status(state: 'FINISH', hms: [chamber, bed]),
      });
      m.update({1: _status(state: 'IDLE', hms: const [])});

      expect(timers.holds, isEmpty);
      timers.elapseHolds();
      expect(errorAlerts(fake), isEmpty);
    },
  );

  testAt('HMS fault: a short gap pauses the hold, it does not restart it', (
    time,
  ) {
    final fake = RecordingNotifications();
    final timers = _Timers();
    final m = monitorAll(fake, timer: timers.call, hmsDescribe: describeAll);
    const err = HmsError(code: 'A', severity: 2);
    m.update({1: _status(state: 'RUNNING')}); // priming
    m.update({
      1: _status(state: 'RUNNING', hms: [err]),
    });
    time.tick(const Duration(seconds: 5));
    m.update({1: _status(state: 'RUNNING', hms: const [])});
    expect(timers.holds, isEmpty, reason: 'paused while the fault is gone');

    // Back inside the clear grace: ten of the fifteen seconds are left.
    time.tick(const Duration(seconds: 20));
    m.update({
      1: _status(state: 'RUNNING', hms: [err]),
    });
    expect(timers.holds.single.duration, const Duration(seconds: 10));
    timers.elapseHolds();
    expect(errorAlerts(fake), hasLength(1));
  });

  testAt('HMS fault: a gap past the clear grace starts the hold over', (time) {
    final fake = RecordingNotifications();
    final timers = _Timers();
    final m = monitorAll(fake, timer: timers.call, hmsDescribe: describeAll);
    const err = HmsError(code: 'A', severity: 2);
    m.update({1: _status(state: 'RUNNING')}); // priming
    m.update({
      1: _status(state: 'RUNNING', hms: [err]),
    });
    time.tick(const Duration(seconds: 10));
    for (var i = 0; i < 4; i++) {
      m.update({1: _status(state: 'RUNNING', hms: const [])});
      time.tick(const Duration(seconds: 10));
    }
    m.update({
      1: _status(state: 'RUNNING', hms: [err]),
    });

    expect(timers.holds.single.duration, _hmsHold);
    expect(errorAlerts(fake), isEmpty);
  });

  testAt('HMS fault: a hold that runs out while offline waits for the return', (
    _,
  ) {
    final fake = RecordingNotifications();
    final timers = _Timers();
    final m = monitorAll(fake, timer: timers.call, hmsDescribe: describeAll);
    const err = HmsError(code: 'A', severity: 2);
    m.update({1: _status(state: 'IDLE', connected: true)}); // priming
    m.update({
      1: _status(state: 'IDLE', connected: true, hms: [err]),
    });
    m.update({
      1: _status(state: 'IDLE', connected: false, hms: [err]),
    });
    timers.elapseHolds();
    expect(errorAlerts(fake), isEmpty);

    m.update({
      1: _status(state: 'IDLE', connected: true, hms: [err]),
    });
    expect(timers.holds, hasLength(1));
    timers.elapseHolds();
    expect(errorAlerts(fake), hasLength(1));
  });

  testAt('HMS fault: a hold dies with the monitor and with the printer', (_) {
    final fake = RecordingNotifications();
    final timers = _Timers();
    final m = monitorAll(fake, timer: timers.call, hmsDescribe: describeAll);
    const err = HmsError(code: 'A', severity: 2);
    m.update({1: _status(state: 'RUNNING'), 2: _status(id: 2)}); // priming
    m.update({
      1: _status(state: 'RUNNING', hms: [err]),
      2: _status(id: 2, hms: [err]),
    });
    expect(timers.holds, hasLength(2));

    m.update({
      1: _status(state: 'RUNNING', hms: [err]),
    }); // printer 2 removed
    expect(timers.holds, hasLength(1));
    m.dispose();
    expect(timers.holds, isEmpty);
    timers.elapseHolds();
    expect(errorAlerts(fake), isEmpty);
  });

  group('HMS hold', () {
    const a = HmsError(code: 'A', severity: 2);
    const b = HmsError(code: 'B', severity: 2);

    /// A monitor with every event on, its timers in [timers].
    PrintMonitor held(
      RecordingNotifications fake,
      _Timers timers, {
      NotificationPrefs prefs = _allOn,
      String? Function(HmsError)? describe,
    }) => PrintMonitor(
      fake,
      serverId: serverTag(_server),
      prefs: prefs,
      l10n: () => en,
      timerFactory: timers.call,
      hmsDescribe: describe ?? describeAll,
    );

    testAt('of two faults held together, only the one that stands alerts', (_) {
      final fake = RecordingNotifications();
      final timers = _Timers();
      final m = held(fake, timers, describe: (e) => 'fault ${e.code}');
      m.update({1: _status(state: 'RUNNING')}); // priming
      m.update({
        1: _status(state: 'RUNNING', hms: [a, b]),
      });
      m.update({
        1: _status(state: 'RUNNING', hms: [b]),
      });

      expect(timers.holds, hasLength(1));
      timers.elapseHolds();
      expect(errorAlerts(fake).single['body'], endsWith('fault B'));
    });

    testAt('a fault arriving mid-hold gets a hold of its own', (_) {
      final fake = RecordingNotifications();
      final timers = _Timers();
      final m = held(fake, timers);
      m.update({1: _status(state: 'RUNNING')}); // priming
      m.update({
        1: _status(state: 'RUNNING', hms: [a]),
      });
      m.update({
        1: _status(state: 'RUNNING', hms: [a, b]),
      });

      expect(timers.holds, hasLength(2));
      expect(timers.holds.map((t) => t.duration), everyElement(_hmsHold));
      timers.elapseHolds();
      expect(errorAlerts(fake), hasLength(2));
    });

    testAt('a frame without the hms field neither ends nor restarts a hold', (
      _,
    ) {
      final fake = RecordingNotifications();
      final timers = _Timers();
      final m = held(fake, timers);
      m.update({1: _status(state: 'RUNNING')}); // priming
      m.update({
        1: _status(state: 'RUNNING', hms: [a]),
      });
      m.update({1: _status(state: 'RUNNING')}); // hms: null — nothing changed
      m.update({1: _status(state: 'RUNNING')});

      expect(timers.holds, hasLength(1));
      timers.elapseHolds();
      expect(errorAlerts(fake), hasLength(1));
    });

    testAt('a frame that never states connected still ends a hold', (_) {
      // `connected: null` is not offline (OfflineDebounce); a frame that says
      // nothing about reachability and no longer carries the fault is evidence
      // that it cleared.
      final fake = RecordingNotifications();
      final timers = _Timers();
      final m = held(fake, timers);
      m.update({1: _status(state: 'RUNNING')}); // priming
      m.update({
        1: _status(state: 'RUNNING', hms: [a]),
      });
      m.update({1: _status(state: 'RUNNING', hms: const [])});

      expect(timers.holds, isEmpty);
      timers.elapseHolds();
      expect(errorAlerts(fake), isEmpty);
    });

    testAt('an offline frame without the fault does not end its hold', (_) {
      // mergedWith hands an offline printer its last-known codes, or none; a
      // frame from a printer nobody can reach says nothing about the fault.
      final fake = RecordingNotifications();
      final timers = _Timers();
      final m = held(fake, timers);
      m.update({1: _status(connected: true)}); // priming
      m.update({
        1: _status(connected: true, hms: [a]),
      });
      m.update({1: _status(connected: false, hms: const [])});
      m.update({
        1: _status(connected: true, hms: [a]),
      });

      expect(
        timers.holds,
        hasLength(1),
        reason: 'the first hold, not a new one',
      );
      timers.elapseHolds();
      expect(errorAlerts(fake), hasLength(1));
    });

    testAt('the alert at the end of a hold carries the latest job and buttons', (
      _,
    ) {
      // The job id is echoed back with a button; one frozen at first sight would
      // send the firmware a job it no longer runs.
      final fake = RecordingNotifications();
      final timers = _Timers();
      final m = held(fake, timers);
      const first = HmsError(
        code: '0x8004',
        attr: 0x03008004,
        fullCode: '03008004',
        jobId: '111',
      );
      const later = HmsError(
        code: '0x8004',
        attr: 0x03008004,
        fullCode: '03008004',
        jobId: '222',
        actions: ['RESUME_PRINTING'],
      );
      m.update({1: _status(state: 'RUNNING')}); // priming
      m.update({
        1: _status(state: 'RUNNING', name: 'Old name', hms: [first]),
      });
      m.update({
        1: _status(state: 'RUNNING', name: 'X2D-3DP', hms: [later]),
      });
      timers.elapseHolds();

      final alert = errorAlerts(fake).single;
      expect(alert['payload'], 'hms:1:03008004:222:${serverTag(_server)}');
      expect((alert['actions']! as List<NotificationAction>).map((x) => x.id), [
        'hms:RESUME_PRINTING',
      ]);
      expect(alert['body'], startsWith('X2D-3DP: '));
    });

    testAt('a feed that goes quiet mid-hold alerts on the last word', (time) {
      // No frame is not a frame without the fault: the last one still carried
      // it, and the socket watchdog is what reports a dead feed.
      final fake = RecordingNotifications();
      final timers = _Timers();
      final m = held(fake, timers);
      m.update({1: _status(state: 'RUNNING')}); // priming
      m.update({
        1: _status(state: 'RUNNING', hms: [a]),
      });
      time.tick(const Duration(minutes: 1));
      timers.elapseHolds();
      expect(errorAlerts(fake), hasLength(1));
    });

    testAt('a fault flickering through a print adds up to an alert', (time) {
      // Five seconds on, five off: each stretch spends a third of the hold, and
      // no gap is long enough to count as the fault clearing.
      final fake = RecordingNotifications();
      final timers = _Timers();
      final m = held(fake, timers);
      m.update({1: _status(state: 'RUNNING')}); // priming
      final left = <Duration>[];
      for (var i = 0; i < 3; i++) {
        m.update({
          1: _status(state: 'RUNNING', hms: [a]),
        });
        left.add(timers.holds.single.duration);
        if (i == 2) break;
        time.tick(const Duration(seconds: 5));
        m.update({1: _status(state: 'RUNNING', hms: const [])});
        time.tick(const Duration(seconds: 5));
      }

      expect(left, const [
        Duration(seconds: 15),
        Duration(seconds: 10),
        Duration(seconds: 5),
      ]);
      expect(errorAlerts(fake), isEmpty);
      timers.elapseHolds();
      expect(errorAlerts(fake), hasLength(1));
    });

    testAt('a fault that blinks once a minute never adds up', (time) {
      // Each one-second blip is separated by more than the clear grace, so each
      // is a fault that came and went, not one that stands.
      final fake = RecordingNotifications();
      final timers = _Timers();
      final m = held(fake, timers);
      m.update({1: _status(state: 'RUNNING')}); // priming
      for (var i = 0; i < 10; i++) {
        m.update({
          1: _status(state: 'RUNNING', hms: [a]),
        });
        time.tick(const Duration(seconds: 1));
        for (var j = 0; j < 6; j++) {
          m.update({1: _status(state: 'RUNNING', hms: const [])});
          time.tick(const Duration(seconds: 10));
        }
      }

      expect(timers.holds, isEmpty);
      timers.elapseHolds();
      expect(errorAlerts(fake), isEmpty);
    });

    testAt('a paused hold waits out an outage and resumes on the return', (
      time,
    ) {
      final fake = RecordingNotifications();
      final timers = _Timers();
      final m = held(fake, timers);
      m.update({1: _status(connected: true)}); // priming
      m.update({
        1: _status(connected: true, hms: [a]),
      });
      time.tick(const Duration(seconds: 5));
      m.update({1: _status(connected: true, hms: const [])});
      // Offline, with the code carried forward: no evidence it is back.
      m.update({
        1: _status(connected: false, hms: [a]),
      });
      m.update({
        1: _status(connected: true, hms: [a]),
      });

      final running = timers.started.where(
        (t) => t.isActive && t.duration != _hmsHold,
      );
      expect(running.single.duration, const Duration(seconds: 10));
      running.single.fire();
      expect(errorAlerts(fake), hasLength(1));
    });

    testAt(
      'a hold that runs out on a frame without the hms field still alerts',
      (_) {
        final fake = RecordingNotifications();
        final timers = _Timers();
        final m = held(fake, timers);
        m.update({1: _status(state: 'RUNNING')}); // priming
        m.update({
          1: _status(state: 'RUNNING', hms: [a]),
        });
        m.update({1: _status(state: 'RUNNING')});
        timers.elapseHolds();
        expect(errorAlerts(fake), hasLength(1));
      },
    );

    testAt('an alerted fault is not held again while it stands', (time) {
      final fake = RecordingNotifications();
      final timers = _Timers();
      final m = held(fake, timers);
      m.update({1: _status(state: 'RUNNING')}); // priming
      m.update({
        1: _status(state: 'RUNNING', hms: [a]),
      });
      timers.elapseHolds();
      expect(errorAlerts(fake), hasLength(1));

      for (var i = 0; i < 5; i++) {
        time.tick(const Duration(seconds: 20));
        m.update({
          1: _status(state: 'RUNNING', hms: [a]),
        });
      }
      expect(timers.holds, isEmpty);
    });

    testAt('an alerted fault that drops out briefly does not start over', (
      time,
    ) {
      final fake = RecordingNotifications();
      final timers = _Timers();
      final m = held(fake, timers);
      m.update({1: _status(state: 'RUNNING')}); // priming
      m.update({
        1: _status(state: 'RUNNING', hms: [a]),
      });
      timers.elapseHolds();
      m.update({1: _status(state: 'RUNNING', hms: const [])});
      time.tick(const Duration(seconds: 10));
      m.update({
        1: _status(state: 'RUNNING', hms: [a]),
      });

      expect(timers.holds, isEmpty, reason: 'inside the clear grace');
      expect(errorAlerts(fake), hasLength(1));
    });

    testAt('an alerted fault gone past the clear grace holds again', (time) {
      final fake = RecordingNotifications();
      final timers = _Timers();
      final m = held(fake, timers);
      m.update({1: _status(state: 'RUNNING')}); // priming
      m.update({
        1: _status(state: 'RUNNING', hms: [a]),
      });
      timers.elapseHolds();
      for (var i = 0; i < 4; i++) {
        time.tick(const Duration(seconds: 10));
        m.update({1: _status(state: 'RUNNING', hms: const [])});
      }
      m.update({
        1: _status(state: 'RUNNING', hms: [a]),
      });

      expect(errorAlerts(fake), hasLength(1), reason: 'not before the hold');
      expect(timers.holds, hasLength(1));
      timers.elapseHolds();
      expect(errorAlerts(fake), hasLength(2));
    });

    testAt('a fault standing when the monitor starts is never held', (time) {
      // The background isolate restarts on every trip there; a fault it finds
      // already standing is not news, however long it stands.
      final fake = RecordingNotifications();
      final timers = _Timers();
      final m = held(fake, timers);
      m.update({
        1: _status(state: 'RUNNING', hms: [a]),
      }); // priming
      for (var i = 0; i < 3; i++) {
        time.tick(const Duration(seconds: 20));
        m.update({
          1: _status(state: 'RUNNING', hms: [a]),
        });
      }

      expect(timers.holds, isEmpty);
      expect(errorAlerts(fake), isEmpty);
    });

    testAt('the same fault on two printers holds and alerts per printer', (_) {
      final fake = RecordingNotifications();
      final timers = _Timers();
      final m = held(fake, timers);
      m.update({1: _status(), 2: _status(id: 2)}); // priming
      m.update({
        1: _status(hms: [a]),
        2: _status(id: 2, hms: [a]),
      });
      m.update({
        1: _status(hms: const []),
        2: _status(id: 2, hms: [a]),
      });

      expect(timers.holds, hasLength(1));
      timers.elapseHolds();
      final alert = errorAlerts(fake).single;
      expect(alert['payload'], startsWith('printer:2:'));
    });

    testAt('a switched-off type or master switch starts no hold', (_) {
      for (final prefs in const [
        NotificationPrefs(enabled: {NotifEvent.printFinished}),
        NotificationPrefs(
          enabled: {NotifEvent.printerError},
          alertsEnabled: false,
        ),
      ]) {
        final fake = RecordingNotifications();
        final timers = _Timers();
        final m = held(fake, timers, prefs: prefs);
        m.update({1: _status(state: 'RUNNING')}); // priming
        m.update({
          1: _status(state: 'RUNNING', hms: [a]),
        });
        expect(timers.holds, isEmpty);
        timers.elapseHolds();
        expect(fake.alerts, isEmpty);
      }
    });

    testAt('a fault the filters drop starts no hold', (_) {
      final fake = RecordingNotifications();
      final timers = _Timers();
      final m = held(
        fake,
        timers,
        describe: (e) => e.code == 'U' ? null : 'described',
      );
      m.update({1: _status(state: 'RUNNING')}); // priming
      m.update({
        1: _status(
          state: 'RUNNING',
          hms: const [
            // Nothing names it.
            HmsError(code: 'U', severity: 2),
            // An hms[] notice without actions ("top cover open").
            HmsError(code: '0x30001', attr: 0x0C000100),
            // Bambu's invalid level.
            HmsError(code: '0x1', attr: 0x05000100),
            // The cancel echo.
            HmsError(code: '0x400E', attr: 0x05000000, severity: 2),
          ],
        ),
      });

      expect(timers.holds, isEmpty);
      timers.elapseHolds();
      expect(errorAlerts(fake), isEmpty);
    });

    testAt('an hms[] notice that offers actions is held and alerts', (_) {
      final fake = RecordingNotifications();
      final timers = _Timers();
      final m = held(fake, timers);
      const notice = HmsError(
        code: '0x30001',
        attr: 0x0C000100,
        fullCode: '0C00010000030001',
        actions: ['RESUME_PRINTING'],
      );
      m.update({1: _status(state: 'RUNNING')}); // priming
      m.update({
        1: _status(state: 'RUNNING', hms: [notice]),
      });
      expect(timers.holds, hasLength(1));
      timers.elapseHolds();
      expect(errorAlerts(fake), hasLength(1));
    });

    group('deduplication, after bambuddy\'s', () {
      // test_hms_severity_2728.py::TestNotificationDeduplication. The server
      // keyed faults by attr alone, which for an hms[] fault is only module and
      // part, so two faults on one part shared a key.
      HmsError onPart(int code, {bool fullCode = true}) => HmsError.fromJson({
        ...HmsSample.hms('H2C, #1840', 0x05000600, code, alerts: true).json,
        if (!fullCode) 'full_code': '',
        'description': 'Described.',
      });

      final first = onPart(0x00020005);
      final second = onPart(0x00020006);

      testAt('two faults on one part are both notified', (_) {
        final fake = RecordingNotifications();
        final timers = _Timers();
        final m = held(fake, timers);
        m.update({1: _status()}); // priming
        m.update({
          1: _status(hms: [first, second]),
        });
        timers.elapseHolds();

        final alerts = errorAlerts(fake);
        expect(alerts, hasLength(2));
        expect(alerts.map((a) => a['id']).toSet(), hasLength(2));
      });

      testAt('a fault replaced on the same part is notified', (_) {
        final fake = RecordingNotifications();
        final timers = _Timers();
        final m = held(fake, timers);
        m.update({1: _status()}); // priming
        m.update({
          1: _status(hms: [first]),
        });
        timers.elapseHolds();
        m.update({
          1: _status(hms: [second]),
        });
        timers.elapseHolds();

        expect(errorAlerts(fake), hasLength(2));
      });

      testAt('a standing fault is notified once, a new one beside it is too', (
        _,
      ) {
        final fake = RecordingNotifications();
        final timers = _Timers();
        final m = held(fake, timers, describe: (e) => 'fault ${e.fullCode}');
        m.update({1: _status()}); // priming
        m.update({
          1: _status(hms: [first]),
        });
        timers.elapseHolds();
        m.update({
          1: _status(hms: [first]),
        });
        timers.elapseHolds();
        m.update({
          1: _status(hms: [first, second]),
        });
        timers.elapseHolds();

        expect(errorAlerts(fake).map((a) => a['body']), [
          endsWith('fault 0500060000020005'),
          endsWith('fault 0500060000020006'),
        ]);
      });

      testAt('an entry without a full code still tells faults apart', (_) {
        final fake = RecordingNotifications();
        final timers = _Timers();
        final m = held(fake, timers);
        final a = onPart(0x00020005, fullCode: false);
        final b = onPart(0x00020006, fullCode: false);
        expect(a.fullCode, isNull);
        m.update({1: _status()}); // priming
        m.update({
          1: _status(hms: [a, b]),
        });
        timers.elapseHolds();

        expect(errorAlerts(fake), hasLength(2));
      });

      testAt('a print_error and an hms[] fault never share a key', (_) {
        // Both collapse to 0300_8004 in the short form; only the full code
        // keeps a runout apart from an hms[] fault with that error number.
        final fake = RecordingNotifications();
        final timers = _Timers();
        final m = held(fake, timers);
        final hmsTwin = HmsError.fromJson({
          ...HmsSample.hms(
            'synthetic',
            0x03000100,
            0x00028004,
            alerts: true,
          ).json,
          'description': 'Described.',
        });
        expect(hmsTwin.shortCode, hmsRunout.fault.shortCode);
        m.update({1: _status()}); // priming
        m.update({
          1: _status(hms: [hmsRunout.fault, hmsTwin]),
        });
        timers.elapseHolds();

        expect(errorAlerts(fake), hasLength(2));
      });
    });

    group('through the bundled catalog', () {
      late HmsCatalog en;
      late HmsCatalog pl;

      setUpAll(() async {
        en = HmsCatalog();
        await en.load(const Locale('en'));
        pl = HmsCatalog();
        await pl.load(const Locale('pl'));
      });

      /// The X2D power-up pair, as the WebSocket frame of report #46 carries it.
      List<HmsError> x2dPowerUp() => [
        for (final (attr, full, text) in const [
          (
            0x03009100,
            '030091000001000A',
            'The temperature of chamber heater 1 is abnormal. '
                'The AC board may be broken.',
          ),
          (
            0x03000100,
            '030001000001000A',
            'The heatbed temperature control is abnormal; '
                'the AC board may be broken.',
          ),
        ])
          HmsError.fromJson({
            'code': '0x1000a',
            'attr': attr,
            'module': 3,
            'severity': 1,
            'actions': const <String>[],
            'job_id': null,
            'full_code': full,
            'description': text,
          }),
      ];

      testAt('the X2D power-up pair is a real, notifiable fault on paper', (_) {
        // Premise of the hold: nothing but time tells these apart from a
        // heater that really failed.
        for (final e in x2dPowerUp()) {
          expect(e.level, 1);
          expect(e.isHmsChannel, isTrue);
          expect(hmsIsNotifiable(e, description: en.describe(e)), isTrue);
        }
      });

      testAt('the X2D power-up pair alerts if it stands, in the server words', (
        _,
      ) {
        final fake = RecordingNotifications();
        final timers = _Timers();
        final m = held(fake, timers, describe: pl.describe);
        m.update({1: _status(name: 'X2D-3DP', connected: false)}); // priming
        m.update({
          1: _status(name: 'X2D-3DP', connected: true, hms: x2dPowerUp()),
        });
        timers.elapseHolds();

        // The Polish table has no word for an hms[] code, so the server's
        // English sentence is what reaches the user.
        expect(errorAlerts(fake).map((x) => x['body']), [
          'X2D-3DP: The temperature of chamber heater 1 is abnormal. '
              'The AC board may be broken.',
          'X2D-3DP: The heatbed temperature control is abnormal; '
              'the AC board may be broken.',
        ]);
      });

      for (final sample in hmsSamples) {
        testAt('$sample ${sample.alerts ? 'alerts' : 'stays silent'}', (_) {
          final fake = RecordingNotifications();
          final timers = _Timers();
          final m = held(fake, timers, describe: en.describe);
          m.update({1: _status(name: 'X1C', state: 'RUNNING')}); // priming
          m.update({
            1: _status(name: 'X1C', state: 'RUNNING', hms: [sample.fault]),
          });
          timers.elapseHolds();

          if (!sample.alerts) {
            expect(errorAlerts(fake), isEmpty);
            return;
          }
          final e = sample.fault;
          expect(errorAlerts(fake).single['body'], 'X1C: ${en.describe(e)}');
        });
      }

      testAt('a runout is held and then alerts in Polish', (_) {
        final fake = RecordingNotifications();
        final timers = _Timers();
        final m = held(fake, timers, describe: pl.describe);
        final runout = HmsError.fromJson(const {
          'code': '0x8004',
          'attr': 0x03008004,
          'severity': 2,
          'full_code': '03008004',
          'description': 'Filament ran out. Please load new filament.',
        });
        m.update({1: _status(state: 'RUNNING')}); // priming
        m.update({
          1: _status(state: 'PAUSE', hms: [runout]),
        });
        expect(errorAlerts(fake), isEmpty);
        timers.elapseHolds();
        expect(
          errorAlerts(fake).single['body'],
          contains(pl.describe(runout)!),
        );
        expect(errorAlerts(fake).single['body'], isNot(contains('ran out')));
      });
    });
  });

  testAt('HMS fault: silence in the feed does not clear the memory — a reconnect '
      'does not alert again', (time) {
    final fake = RecordingNotifications();
    final timers = _Timers();
    final m = monitorAll(fake, timer: timers.call, hmsDescribe: describeAll);
    const err = HmsError(code: 'A', severity: 2);

    m.update({1: _status(state: 'RUNNING')}); // priming
    m.update({
      1: _status(state: 'RUNNING', hms: [err]),
    });
    timers.elapseHolds();
    expect(errorAlerts(fake), hasLength(1));
    fake.alerts.clear();

    // The socket dies and nothing arrives for two minutes. The socket watchdog is
    // longer than the grace, so every detected drop looks exactly like this — and
    // the fault still stands, because the first frame back still carries it.
    time.tick(const Duration(minutes: 2));
    m.update({
      1: _status(state: 'RUNNING', hms: [err]),
    });

    timers.elapseHolds();
    expect(errorAlerts(fake), isEmpty);
  });

  testAt(
    'HMS fault: an offline printer does not alert; a code known from before the '
    'disconnect does not alert on return, a fresh one does',
    (time) {
      final fake = RecordingNotifications();
      final timers = _Timers();
      final m = monitorAll(fake, timer: timers.call, hmsDescribe: describeAll);
      const err = HmsError(code: 'A', severity: 2);
      const other = HmsError(code: 'B', severity: 3);
      // Online with fault A → one alert (the edge). Remembered afterwards.
      m.update({1: _status(state: 'IDLE', connected: true)}); // priming
      m.update({
        1: _status(state: 'IDLE', connected: true, hms: [err]),
      });
      timers.elapseHolds();
      expect(errorAlerts(fake), hasLength(1));
      fake.alerts.clear();
      // Offline: mergedWith carries the old hms_errors forward — no alert even
      // though the code "vanished and came back", and even though the grace elapsed
      // (the memory is frozen).
      m.update({1: _status(state: 'IDLE', connected: false, hms: const [])});
      time.tick(const Duration(seconds: 60));
      m.update({
        1: _status(state: 'IDLE', connected: false, hms: [err]),
      });
      timers.elapseHolds();
      expect(errorAlerts(fake), isEmpty);
      // Back online: the same code A from before the disconnect does NOT alert again…
      m.update({
        1: _status(state: 'IDLE', connected: true, hms: [err]),
      });
      timers.elapseHolds();
      expect(errorAlerts(fake), isEmpty);
      // …but a genuinely new code B after the return does.
      m.update({
        1: _status(state: 'IDLE', connected: true, hms: [err, other]),
      });
      timers.elapseHolds();
      expect(errorAlerts(fake), hasLength(1));
    },
  );

  testAt('an HMS fault first seen after the disconnect alerts on return', (
    time,
  ) {
    final fake = RecordingNotifications();
    final timers = _Timers();
    final m = monitorAll(fake, timer: timers.call, hmsDescribe: describeAll);
    const err = HmsError(code: 'A', severity: 2);

    m.update({1: _status(state: 'RUNNING', connected: true)}); // priming
    // The fault appears in the very frame where the printer disappears — nobody has
    // reported it yet, so remembering it would mute it forever.
    m.update({
      1: _status(state: 'RUNNING', connected: false, hms: [err]),
    });
    timers.elapseHolds();
    expect(errorAlerts(fake), isEmpty);

    // A second printer keeps sending frames: each one also grinds through the
    // first printer's state, so the grace would never elapse if the code were
    // latched.
    for (var i = 0; i < 3; i++) {
      time.tick(const Duration(seconds: 45));
      m.update({
        1: _status(state: 'RUNNING', connected: false, hms: [err]),
      });
    }
    timers.elapseHolds();
    expect(errorAlerts(fake), isEmpty);

    // The printer comes back still carrying that fault — now the user must hear
    // about it.
    time.tick(const Duration(seconds: 45));
    m.update({
      1: _status(state: 'RUNNING', connected: true, hms: [err]),
    });

    timers.elapseHolds();
    expect(errorAlerts(fake), hasLength(1));
  });

  testAt('an HMS alert carries the fault it is about, and its buttons', (_) {
    final fake = RecordingNotifications();
    final timers = _Timers();
    final m = monitorAll(fake, timer: timers.call, hmsDescribe: describeAll);
    const err = HmsError(
      code: '0x8004',
      attr: 0x03008004,
      severity: 3,
      fullCode: '03008004',
      jobId: '746795586',
      actions: ['RESUME_PRINTING', 'STOP_PRINTING'],
    );
    m.update({1: _status(state: 'RUNNING')}); // priming
    m.update({
      1: _status(state: 'RUNNING', hms: [err]),
    });

    timers.elapseHolds();
    final alert = errorAlerts(fake).single;
    // The payload is what the background handler rebuilds the command from.
    expect(
      alert['payload'],
      'hms:1:03008004:746795586:${serverTag(_server)}',
      reason: 'tagged with its server, so a switch cannot redirect a button',
    );
    final actions = alert['actions']! as List<NotificationAction>;
    expect(actions.map((a) => a.id), [
      'hms:RESUME_PRINTING',
      'hms:STOP_PRINTING',
    ]);
    // Resuming runs on the tap; stopping a print opens the app to ask first.
    expect(actions.map((a) => a.opensApp), [false, true]);
  });

  testAt('an HMS alert lands on the same id in every isolate', (_) {
    // Pinned to literals on purpose: this isolate restarts on every trip to the
    // background, and an id derived from a per-run seed handed the same standing
    // fault a second notification each time instead of replacing the first. A
    // seeded id would not survive the constants below twice.
    final fake = RecordingNotifications();
    final timers = _Timers();
    final m = monitorAll(fake, timer: timers.call, hmsDescribe: describeAll);
    const err = HmsError(code: '0x8004', severity: 3, fullCode: '03008004');
    const other = HmsError(code: 'A', severity: 2);

    m.update({1: _status(state: 'RUNNING')}); // priming
    m.update({
      1: _status(state: 'RUNNING', hms: [err, other]),
    });

    timers.elapseHolds();
    expect(errorAlerts(fake).map((a) => a['id']), [8544723, 8921897]);
  });

  testAt('an HMS alert offers no buttons the app could not send', (_) {
    final fake = RecordingNotifications();
    final timers = _Timers();
    final m = monitorAll(fake, timer: timers.call, hmsDescribe: describeAll);
    // No full_code (server pre-0.2.4.8): nothing identifies the fault to the
    // firmware, so the alert stays a plain message.
    const legacy = HmsError(
      code: 'A',
      severity: 2,
      actions: ['RESUME_PRINTING'],
    );
    // A code whose only offer is handled by the printer's own screen.
    const screenOnly = HmsError(
      code: '0x8011',
      attr: 0x03008011,
      severity: 3,
      fullCode: '03008011',
      actions: ['CHECK_ASSISTANT'],
    );
    m.update({1: _status(state: 'RUNNING')}); // priming
    m.update({
      1: _status(state: 'RUNNING', hms: [legacy, screenOnly]),
    });

    timers.elapseHolds();
    final alerts = errorAlerts(fake);
    expect(alerts, hasLength(2));
    expect(alerts.map((a) => a['actions']), everyElement(isNull));
    expect(alerts.first['payload'], startsWith('printer:1:'));
  });

  testAt('an alert never grows more buttons than Android draws', (_) {
    final fake = RecordingNotifications();
    final timers = _Timers();
    final m = monitorAll(fake, timer: timers.call, hmsDescribe: describeAll);
    const err = HmsError(
      code: '0x801a',
      attr: 0x0300801A,
      severity: 3,
      fullCode: '0300801A',
      actions: [
        'RESUME_PRINTING',
        'IGNORE_RESUME',
        'NO_REMINDER_NEXT_TIME',
        'STOP_PRINTING',
      ],
    );
    m.update({1: _status(state: 'RUNNING')}); // priming
    m.update({
      1: _status(state: 'RUNNING', hms: [err]),
    });

    timers.elapseHolds();
    final actions =
        errorAlerts(fake).single['actions']! as List<NotificationAction>;
    expect(actions, hasLength(3));
  });

  testAt(
    'HMS fault: several new codes in one frame → separate alerts (different '
    'ids)',
    (_) {
      final fake = RecordingNotifications();
      final timers = _Timers();
      final m = monitorAll(fake, timer: timers.call, hmsDescribe: describeAll);
      const a = HmsError(code: 'A', severity: 2);
      const b = HmsError(code: 'B', severity: 3);
      m.update({1: _status(state: 'RUNNING')}); // priming
      m.update({
        1: _status(state: 'RUNNING', hms: [a, b]),
      });
      timers.elapseHolds();
      final alerts = errorAlerts(fake);
      expect(alerts, hasLength(2)); // both codes, none lost
      expect(alerts.map((e) => e['id']).toSet(), hasLength(2)); // different ids
    },
  );

  testAt(
    'HMS fault: a code with no known description is skipped (bambuddy parity)',
    (_) {
      final fake = RecordingNotifications();
      // No description resolver → an undocumented code; same for X2D sev 6 noise.
      final timers = _Timers();
      final m = monitorAll(fake, timer: timers.call);
      m.update({1: _status(state: 'RUNNING')});
      m.update({
        1: _status(
          state: 'RUNNING',
          hms: [
            const HmsError(
              code: 'A',
              severity: 2,
            ), // documented severity, no description
            const HmsError(
              code: '0x20070',
              attr: 83887616,
              module: 5,
              severity: 6,
            ),
          ],
        ),
      });
      expect(
        errorAlerts(fake),
        isEmpty,
      ); // nothing without a description alerts
    },
  );

  testAt(
    'HMS fault: a server-side description is enough even without the catalog',
    (_) {
      final fake = RecordingNotifications();
      final timers = _Timers();
      final m = monitorAll(fake, timer: timers.call); // no catalog resolver
      m.update({1: _status(state: 'RUNNING')});
      m.update({
        1: _status(
          state: 'RUNNING',
          hms: [
            const HmsError(code: 'A', severity: 2, message: 'Filament runout'),
          ],
        ),
      });
      timers.elapseHolds();
      expect(errorAlerts(fake), hasLength(1));
    },
  );

  testAt('HMS fault: a cancel echo (0500_400E) does not alert', (_) {
    final fake = RecordingNotifications();
    final timers = _Timers();
    final m = monitorAll(fake, timer: timers.call, hmsDescribe: describeAll);
    m.update({1: _status(state: 'RUNNING')});
    // ecode = attr(0x05000000) + code(0x400E) → short 0500_400E.
    m.update({
      1: _status(
        state: 'RUNNING',
        hms: [
          const HmsError(
            code: '0x400E',
            attr: 0x05000000,
            module: 5,
            severity: 2,
          ),
        ],
      ),
    });
    timers.elapseHolds();
    expect(errorAlerts(fake), isEmpty);
  });

  testAt('low filament: hysteresis per tray', (_) {
    final fake = RecordingNotifications();
    final m = monitorAll(fake);
    final unitFull = [
      AmsUnit(id: 0, trays: [_tray(remain: 50)]),
    ];
    final unitLow = [
      AmsUnit(id: 0, trays: [_tray(remain: 5)]),
    ];
    m.update({1: _status(state: 'RUNNING', ams: unitFull)});
    expect(alertById(fake, bandId(9)), isNull);
    m.update({1: _status(state: 'RUNNING', ams: unitLow)});
    expect(alertById(fake, bandId(9)), isNotNull);
    fake.alerts.clear();
    m.update({1: _status(state: 'RUNNING', ams: unitLow)});
    expect(alertById(fake, bandId(9)), isNull); // still low — no spam
    m.update({1: _status(state: 'RUNNING', ams: unitFull)}); // reset
    m.update({1: _status(state: 'RUNNING', ams: unitLow)});
    expect(alertById(fake, bandId(9)), isNotNull); // dropped again
  });

  group('low filament from the spool inventory', () {
    // One spool in slot 0 of printer 1, at [percent] of its label weight.
    Map<LowStockKey, LowStockSlot> slots(
      double percent, {
      int spoolId = 7,
      double threshold = 20,
      int printerId = 1,
      int trayId = 0,
    }) => {
      (printerId: printerId, amsId: 0, trayId: trayId, spoolId: spoolId):
          LowStockSlot(percent, threshold),
    };

    final lowTray = [
      AmsUnit(id: 0, trays: [_tray(remain: 5)]),
    ];

    PrintMonitor inventoryMonitor(RecordingNotifications fake) {
      final m = monitorAll(fake)..awaitLowStockInventory();
      m.update({1: _status(state: 'RUNNING')});
      return m;
    }

    testAt('the first look only records what is already low', (_) {
      final fake = RecordingNotifications();
      final m = inventoryMonitor(fake);
      m.updateLowStock(slots(12));
      expect(alertById(fake, bandId(9)), isNull);
      m.updateLowStock(slots(11));
      expect(alertById(fake, bandId(9)), isNull, reason: 'still low');
    });

    testAt('a spool that drops below its threshold alerts once', (_) {
      final fake = RecordingNotifications();
      final m = inventoryMonitor(fake);
      m.updateLowStock(slots(40));
      m.updateLowStock(slots(19.9));
      final alert = alertById(fake, bandId(9));
      expect(alert, isNotNull);
      expect(
        alert!['body'],
        contains('19%'),
        reason: 'truncated, like the server',
      );
      fake.alerts.clear();
      m.updateLowStock(slots(15));
      expect(alertById(fake, bandId(9)), isNull);
    });

    testAt('exactly the threshold is not low and re-arms with no margin', (_) {
      final fake = RecordingNotifications();
      final m = inventoryMonitor(fake);
      m.updateLowStock(slots(40));
      m.updateLowStock(slots(20));
      expect(alertById(fake, bandId(9)), isNull);
      m.updateLowStock(slots(19));
      expect(alertById(fake, bandId(9)), isNotNull);
      fake.alerts.clear();
      m.updateLowStock(slots(20));
      m.updateLowStock(slots(19));
      expect(alertById(fake, bandId(9)), isNotNull, reason: 're-armed at 20');
    });

    testAt('a low spool swapped for another low one alerts again', (_) {
      final fake = RecordingNotifications();
      final m = inventoryMonitor(fake);
      m.updateLowStock(slots(40, spoolId: 7));
      m.updateLowStock(slots(5, spoolId: 7));
      expect(alertById(fake, bandId(9)), isNotNull);
      fake.alerts.clear();
      // Slot emptied, then another spool that is already at 4%.
      m.updateLowStock(slots(4, spoolId: 8));
      expect(alertById(fake, bandId(9)), isNotNull);
    });

    testAt('an empty answer says nothing and forgets nothing', (_) {
      final fake = RecordingNotifications();
      final m = inventoryMonitor(fake);
      m.updateLowStock(slots(40));
      m.updateLowStock(slots(5));
      fake.alerts.clear();
      m.updateLowStock(const {});
      m.updateLowStock(slots(5));
      expect(alertById(fake, bandId(9)), isNull);
    });

    testAt('two slots of one printer give one alert, naming the emptier', (_) {
      final fake = RecordingNotifications();
      final m = inventoryMonitor(fake);
      Map<LowStockKey, LowStockSlot> two(double a, double b) => {
        ...slots(a, spoolId: 1, trayId: 0),
        ...slots(b, spoolId: 2, trayId: 1),
      };
      m.updateLowStock(two(50, 50));
      m.updateLowStock(two(15, 6));
      expect(fake.alerts.where((a) => a['id'] == bandId(9)), hasLength(1));
      expect(alertById(fake, bandId(9))!['body'], contains('6%'));
    });

    testAt('a printer with no frame yet is told about on a later look', (_) {
      final fake = RecordingNotifications();
      final m = monitorAll(fake)..awaitLowStockInventory();
      m.updateLowStock(slots(40, printerId: 2));
      m.updateLowStock(slots(5, printerId: 2));
      expect(
        alertById(fake, bandId(9, 2)),
        isNull,
        reason: 'nothing to name it',
      );
      m.update({2: _status(state: 'RUNNING', id: 2)});
      m.updateLowStock(slots(5, printerId: 2));
      expect(alertById(fake, bandId(9, 2)), isNotNull);
    });

    testAt('the event switched off records why and does not alert', (_) {
      final fake = RecordingNotifications();
      final m = PrintMonitor(
        fake,
        serverId: serverTag(_server),
        prefs: const NotificationPrefs(enabled: {}),
        l10n: () => en,
      )..awaitLowStockInventory();
      m.update({1: _status(state: 'RUNNING')});
      m.updateLowStock(slots(40));
      m.updateLowStock(slots(5));
      expect(alertById(fake, bandId(9)), isNull);
    });

    testAt('while the answer is awaited, the phone\'s own rule keeps quiet', (
      _,
    ) {
      final fake = RecordingNotifications();
      final m = monitorAll(fake)..awaitLowStockInventory();
      m.update({
        1: _status(
          state: 'RUNNING',
          ams: [
            AmsUnit(id: 0, trays: [_tray(remain: 50)]),
          ],
        ),
      });
      m.update({1: _status(state: 'RUNNING', ams: lowTray)});
      expect(alertById(fake, bandId(9)), isNull);
    });

    testAt(
      'once the inventory speaks, the AMS reading is no longer consulted',
      (_) {
        final fake = RecordingNotifications();
        final m = inventoryMonitor(fake);
        m.updateLowStock(slots(40));
        m.update({
          1: _status(
            state: 'RUNNING',
            ams: [
              AmsUnit(id: 0, trays: [_tray(remain: 50)]),
            ],
          ),
        });
        m.update({1: _status(state: 'RUNNING', ams: lowTray)});
        expect(
          alertById(fake, bandId(9)),
          isNull,
          reason: 'remain is 5, spool is 40',
        );
      },
    );

    testAt('an inventory that cannot be read gives the phone\'s rule back', (
      _,
    ) {
      final fake = RecordingNotifications();
      final m = monitorAll(fake)..awaitLowStockInventory();
      m.lowStockUnavailable();
      m.update({
        1: _status(
          state: 'RUNNING',
          ams: [
            AmsUnit(id: 0, trays: [_tray(remain: 50)]),
          ],
        ),
      });
      m.update({1: _status(state: 'RUNNING', ams: lowTray)});
      expect(alertById(fake, bandId(9)), isNotNull);
    });

    testAt('a printer that is forgotten takes what was said about it', (_) {
      final fake = RecordingNotifications();
      final m = inventoryMonitor(fake);
      m.updateLowStock(slots(40));
      m.updateLowStock(slots(5));
      fake.alerts.clear();
      m.forget({1});
      m.update({1: _status(state: 'RUNNING')});
      m.updateLowStock(slots(5));
      expect(alertById(fake, bandId(9)), isNotNull);
    });
  });

  group('low filament, the phone\'s own rule: a slot that is emptied', () {
    // A spool at 5% alerts; the slot is emptied; another spool, already at 4%,
    // goes in. The latch used to be released only by a reading at or above the
    // threshold, which an empty tray never gives, so the second spool said
    // nothing.
    List<AmsUnit> slot(AmsTray tray) => [
      AmsUnit(id: 0, trays: [tray]),
    ];
    final low = slot(_tray(remain: 5));
    final emptied = slot(const AmsTray(id: 0, remain: -1, trayType: ''));

    testAt('another low spool in it alerts', (_) {
      final fake = RecordingNotifications();
      final m = monitorAll(fake);
      m.update({1: _status(state: 'IDLE', ams: slot(_tray(remain: 50)))});
      m.update({1: _status(state: 'IDLE', ams: low)});
      expect(alertById(fake, bandId(9)), isNotNull);
      fake.alerts.clear();
      m.update({1: _status(state: 'IDLE', ams: emptied)});
      m.update({1: _status(state: 'IDLE', ams: slot(_tray(remain: 4)))});
      expect(alertById(fake, bandId(9)), isNotNull);
    });

    testAt('a reading that goes unknown with the spool still in is not it', (
      _,
    ) {
      final fake = RecordingNotifications();
      final m = monitorAll(fake);
      m.update({1: _status(state: 'IDLE', ams: slot(_tray(remain: 50)))});
      m.update({1: _status(state: 'IDLE', ams: low)});
      fake.alerts.clear();
      // `remain` -1 on a tray that still holds filament is a transient.
      m.update({1: _status(state: 'IDLE', ams: slot(_tray(remain: -1)))});
      m.update({1: _status(state: 'IDLE', ams: low)});
      expect(alertById(fake, bandId(9)), isNull);
    });

    testAt('a frame with no AMS in it is not it either', (_) {
      final fake = RecordingNotifications();
      final m = monitorAll(fake);
      m.update({1: _status(state: 'IDLE', ams: slot(_tray(remain: 50)))});
      m.update({1: _status(state: 'IDLE', ams: low)});
      fake.alerts.clear();
      m.update({1: _status(state: 'IDLE')});
      m.update({1: _status(state: 'IDLE', ams: low)});
      expect(alertById(fake, bandId(9)), isNull);
    });

    // Each of these is a slot that reads blank or odd for a moment with a spool
    // in it, and must not count as emptied: the same spool would alert again.
    for (final (name, tray) in <(String, AmsTray)>[
      (
        'the presence bit says it is occupied',
        const AmsTray(id: 0, remain: -1, trayType: '', exists: true),
      ),
      (
        'the firmware says it is loaded',
        const AmsTray(id: 0, remain: -1, trayType: '', state: 11),
      ),
      (
        'a transparent colour with its type still named',
        const AmsTray(id: 0, remain: 5, trayType: 'PLA', trayColor: 'FFFFFF00'),
      ),
      ('a blank tray with no id', const AmsTray(remain: -1, trayType: '')),
    ]) {
      testAt('not while $name', (_) {
        final fake = RecordingNotifications();
        final m = monitorAll(fake);
        m.update({1: _status(state: 'IDLE', ams: slot(_tray(remain: 50)))});
        m.update({1: _status(state: 'IDLE', ams: low)});
        fake.alerts.clear();
        m.update({1: _status(state: 'IDLE', ams: slot(tray))});
        m.update({1: _status(state: 'IDLE', ams: low)});
        expect(alertById(fake, bandId(9)), isNull);
      });
    }

    testAt('a blank tray with no id beside a latched slot 0 does not free it', (
      _,
    ) {
      final fake = RecordingNotifications();
      final m = monitorAll(fake);
      m.update({1: _status(state: 'IDLE', ams: slot(_tray(remain: 50)))});
      final both = [
        AmsUnit(
          id: 0,
          trays: [
            _tray(remain: 5),
            const AmsTray(remain: -1, trayType: ''),
          ],
        ),
      ];
      m.update({1: _status(state: 'IDLE', ams: both)});
      expect(alertById(fake, bandId(9)), isNotNull);
      fake.alerts.clear();
      m.update({1: _status(state: 'IDLE', ams: both)});
      m.update({1: _status(state: 'IDLE', ams: both)});
      expect(alertById(fake, bandId(9)), isNull, reason: 'no alert per frame');
    });

    testAt('but a slot the presence bit says is empty is', (_) {
      final fake = RecordingNotifications();
      final m = monitorAll(fake);
      m.update({1: _status(state: 'IDLE', ams: slot(_tray(remain: 50)))});
      m.update({1: _status(state: 'IDLE', ams: low)});
      fake.alerts.clear();
      m.update({
        1: _status(
          state: 'IDLE',
          ams: slot(
            const AmsTray(id: 0, remain: -1, trayType: '', exists: false),
          ),
        ),
      });
      m.update({1: _status(state: 'IDLE', ams: slot(_tray(remain: 4)))});
      expect(alertById(fake, bandId(9)), isNotNull);
    });

    testAt('and the external spool holder too', (_) {
      final fake = RecordingNotifications();
      final m = monitorAll(fake);
      m.update({
        1: _status(state: 'IDLE', vtTray: [_tray(id: 254, remain: 50)]),
      });
      m.update({
        1: _status(state: 'IDLE', vtTray: [_tray(id: 254, remain: 5)]),
      });
      expect(alertById(fake, bandId(9)), isNotNull);
      fake.alerts.clear();
      m.update({
        1: _status(
          state: 'IDLE',
          vtTray: [const AmsTray(id: 254, remain: -1, trayType: '')],
        ),
      });
      m.update({
        1: _status(state: 'IDLE', vtTray: [_tray(id: 254, remain: 4)]),
      });
      expect(alertById(fake, bandId(9)), isNotNull);
    });
  });

  testAt('high AMS humidity: the edge above the threshold', (_) {
    final fake = RecordingNotifications();
    final m = monitorAll(fake);
    m.update({
      1: _status(state: 'IDLE', ams: [const AmsUnit(id: 0, humidity: 40)]),
    });
    expect(alertById(fake, bandId(10)), isNull);
    m.update({
      1: _status(state: 'IDLE', ams: [const AmsUnit(id: 0, humidity: 70)]),
    });
    expect(alertById(fake, bandId(10)), isNotNull);
  });

  testAt('AMS humidity: two units crossing in one frame report the worse reading', (
    _,
  ) {
    // There is one humidity notification per printer, so the frame that latches
    // both units has to spend it on the wetter one — the other is latched too and
    // stays quiet for the whole cooldown, so an under-reported value is not
    // corrected later.
    final fake = RecordingNotifications();
    final m = monitorAll(fake);

    m.update({
      1: _status(
        state: 'IDLE',
        ams: [
          const AmsUnit(id: 0, humidity: 40),
          const AmsUnit(id: 1, humidity: 40),
        ],
      ),
    });
    m.update({
      1: _status(
        state: 'IDLE',
        ams: [
          const AmsUnit(id: 0, humidity: 88),
          const AmsUnit(id: 1, humidity: 65),
        ],
      ),
    });

    expect(alertById(fake, bandId(10))?['body'], contains('88'));
  });

  testAt(
    'AMS humidity: jitter around the threshold does not ring on every crossing',
    (time) {
      // The server looks every five minutes, we look at every frame — roughly once a
      // second. A reading sitting on the threshold crosses it endlessly.
      final fake = RecordingNotifications();
      final m = monitorAll(fake);
      AmsUnit at(int h) => AmsUnit(id: 0, humidity: h);

      m.update({
        1: _status(state: 'IDLE', ams: [at(50)]),
      }); // priming
      m.update({
        1: _status(state: 'IDLE', ams: [at(61)]),
      });
      expect(fake.alerts, hasLength(1));

      for (final h in [60, 61, 59, 61, 58, 61]) {
        time.tick(const Duration(seconds: 5));
        m.update({
          1: _status(state: 'IDLE', ams: [at(h)]),
        });
      }

      expect(fake.alerts, hasLength(1), reason: 'still the same damp spool');
    },
  );

  testAt('AMS humidity: a real drop re-arms it, but no more than once an hour', (
    time,
  ) {
    final fake = RecordingNotifications();
    final m = monitorAll(fake);
    AmsUnit at(int h) => AmsUnit(id: 0, humidity: h);

    m.update({
      1: _status(state: 'IDLE', ams: [at(50)]),
    }); // priming
    m.update({
      1: _status(state: 'IDLE', ams: [at(61)]),
    });
    expect(fake.alerts, hasLength(1));

    // It went under the band (60 − 3), so the latch releases — but the hour is not
    // up yet, so a fresh rise is only recorded.
    m.update({
      1: _status(state: 'IDLE', ams: [at(56)]),
    });
    time.tick(const Duration(minutes: 20));
    m.update({
      1: _status(state: 'IDLE', ams: [at(70)]),
    });
    expect(fake.alerts, hasLength(1), reason: 'cooldown');

    // An hour after the first alert the same situation is worth a word again.
    m.update({
      1: _status(state: 'IDLE', ams: [at(56)]),
    });
    time.tick(const Duration(minutes: 45));
    m.update({
      1: _status(state: 'IDLE', ams: [at(70)]),
    });
    expect(fake.alerts, hasLength(2));
  });

  testAt('AMS humidity: a rise muted by the cooldown is deferred, not lost', (
    time,
  ) {
    final fake = RecordingNotifications();
    final m = monitorAll(fake);
    AmsUnit at(int h) => AmsUnit(id: 0, humidity: h);

    m.update({
      1: _status(state: 'IDLE', ams: [at(50)]),
    }); // priming
    m.update({
      1: _status(state: 'IDLE', ams: [at(61)]),
    });
    expect(fake.alerts, hasLength(1));

    // A drop under the band, then a rise still inside the cooldown → silence, but
    // the latch is already set.
    m.update({
      1: _status(state: 'IDLE', ams: [at(56)]),
    });
    time.tick(const Duration(minutes: 10));
    m.update({
      1: _status(state: 'IDLE', ams: [at(70)]),
    });
    expect(fake.alerts, hasLength(1));

    // And it never comes down again. The latch must not eat an alert nobody ever
    // said out loud — once the hour is up, it is owed.
    for (var i = 0; i < 3; i++) {
      time.tick(const Duration(minutes: 20));
      m.update({
        1: _status(state: 'IDLE', ams: [at(70)]),
      });
    }

    expect(fake.alerts, hasLength(2));
  });

  testAt('AMS humidity: a steady high reading says it once, not every hour', (
    time,
  ) {
    // A deliberate difference from the server, which reminds every hour: here every
    // other event alerts on the edge, not off a clock.
    final fake = RecordingNotifications();
    final m = monitorAll(fake);
    AmsUnit at(int h) => AmsUnit(id: 0, humidity: h);

    m.update({
      1: _status(state: 'IDLE', ams: [at(50)]),
    }); // priming
    m.update({
      1: _status(state: 'IDLE', ams: [at(70)]),
    });
    expect(fake.alerts, hasLength(1));

    for (var i = 0; i < 5; i++) {
      time.tick(const Duration(minutes: 30));
      m.update({
        1: _status(state: 'IDLE', ams: [at(70)]),
      });
    }

    expect(fake.alerts, hasLength(1));
  });

  testAt('bed cooled: only after a finished print and below the threshold', (
    _,
  ) {
    final fake = RecordingNotifications();
    final m = monitorAll(fake);
    // A cold bed with no print before it → no alert.
    m.update({
      1: _status(state: 'IDLE', temps: {'bed': 25}),
    });
    expect(alertById(fake, bandId(11)), isNull);
    // A print and its end arm the wait for the cool-down.
    m.update({
      1: _status(state: 'RUNNING', job: 'x', temps: {'bed': 60}),
    });
    m.update({
      1: _status(state: 'FINISH', job: 'x', temps: {'bed': 60}),
    });
    expect(alertById(fake, bandId(11)), isNull); // still hot
    m.update({
      1: _status(state: 'FINISH', job: 'x', temps: {'bed': 30}),
    });
    expect(alertById(fake, bandId(11))?['title'], 'Bed cooled');
  });

  testAt('priming: the first frame mid-flight does NOT fire past events', (_) {
    final fake = RecordingNotifications();
    final m = monitorAll(fake);
    // A fresh monitor (as after the background isolate restarts) meets the printer
    // already 38% into a print, past the first layer, with a standing HMS fault and
    // low filament — none of those events should fire.
    m.update({
      1: _status(
        state: 'RUNNING',
        progress: 38,
        layerNum: 20,
        hms: [const HmsError(code: '0x20070')],
        ams: [
          AmsUnit(id: 0, humidity: 80, trays: [_tray(remain: 3)]),
        ],
      ),
    });
    expect(fake.alerts, isEmpty); // only the ongoing progress, no alerts
    expect(fake.ongoingCount, 1);

    // But a real edge after priming does work: 50% crossed.
    m.update({1: _status(state: 'RUNNING', progress: 55, layerNum: 30)});
    expect(alertById(fake, bandId(5))?['title'], '50% printed');
  });

  testAt('gating: default prefs let through neither "started" nor milestones', (
    _,
  ) {
    final fake = RecordingNotifications();
    final m = monitor(fake); // default prefs
    m.update({1: _status(state: 'RUNNING', job: 'x', progress: 30)});
    expect(alertById(fake, bandId(3)), isNull); // started OFF
    expect(alertById(fake, bandId(5)), isNull); // milestones OFF
  });

  // --- Diagnostic lane (src:notif) ---

  group('diagnostics', () {
    late DiagnosticRecorder recorder;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      recorder = DiagnosticRecorder(
        sessions: MemorySessionStore(),
        redactor: bambuddyRedactor,
        sessionDuration: recordingLimit,
        sessionBytes: recordingSizeLimit,
        loadFacts: () async =>
            const SessionFacts(app: '0.11.3+1103', extra: {'flavor': 'mobile'}),
        // Memory instead of disk: we check the records, not a mirror on a file.
        resolveDirectory: () async => null,
      );
    });

    // Resets the `DiagnosticRecorder.active` static between tests.
    tearDown(() => recorder.discard());

    /// Starts a recording, runs [body] and returns the session's raw JSONL.
    Future<String> raw(FutureOr<void> Function() body) async {
      await recorder.start();
      await body();
      return recorder.stop();
    }

    /// The notification-path records alone, in write order.
    Future<List<Map<String, Object?>>> rows(
      FutureOr<void> Function() body,
    ) async {
      final jsonl = await raw(body);
      return [
        for (final line in const LineSplitter().convert(jsonl))
          if (jsonDecode(line) case final Map<String, Object?> row
              when row['src'] == 'notif')
            row,
      ];
    }

    List<Map<String, Object?>> only(
      List<Map<String, Object?>> all,
      String evt,
    ) => [
      for (final r in all)
        if (r['evt'] == evt) r,
    ];

    /// A monitor that writes to the log: a decorator over the fake service.
    PrintMonitor logged(
      RecordingNotifications fake, {
      NotificationPrefs prefs = _allOn,
      TimerFactory? timer,
      String? Function(HmsError)? hmsDescribe,
      void Function(int)? onPrintEnded,
    }) => PrintMonitor(
      LoggingNotifications(fake),
      serverId: serverTag(_server),
      prefs: prefs,
      l10n: () => en,
      timerFactory: timer,
      hmsDescribe: hmsDescribe,
      onPrintEnded: onPrintEnded,
    );

    const firstLayerOff = NotificationPrefs(enabled: {NotifEvent.printStarted});

    testAt('first layer disabled: one record, not one per frame', (_) async {
      // The `_on` gate was evaluated per frame, so a record inside the condition
      // would give one entry per frame until the print ended.
      final fake = RecordingNotifications();
      final m = logged(fake, prefs: firstLayerOff);
      final all = await rows(() {
        m.update({1: _status(state: 'RUNNING', progress: 5)}); // priming
        for (var i = 0; i < 20; i++) {
          m.update({1: _status(state: 'RUNNING', progress: 10, layerNum: 3)});
        }
      });

      final skips = [
        for (final r in only(all, 'suppressed'))
          if (r['event'] == 'firstLayer') r,
      ];
      expect(skips, hasLength(1));
      expect(skips.single['reason'], 'typeOff');
      expect(skips.single['printer_id'], 1);
    });

    testAt('milestones disabled: one record per threshold', (_) async {
      final fake = RecordingNotifications();
      final m = logged(fake, prefs: firstLayerOff);
      final all = await rows(() {
        m.update({1: _status(state: 'RUNNING', progress: 5)}); // priming
        for (final pct in [30.0, 55.0, 80.0, 80.0, 80.0]) {
          m.update({1: _status(state: 'RUNNING', progress: pct)});
        }
      });

      final skips = [
        for (final r in only(all, 'suppressed'))
          if (r['event'] == 'milestones') r,
      ];
      expect([for (final r in skips) r['pct']], [25, 50, 75]);
    });

    testAt('prep phase: one record per print, not one per frame', (_) async {
      final fake = RecordingNotifications();
      final m = logged(fake, prefs: firstLayerOff);
      final all = await rows(() {
        m.update({1: _status(state: 'IDLE')}); // priming
        for (final pct in [6.0, 60.0, 66.0, 66.0]) {
          m.update({1: _status(state: 'RUNNING', progress: pct, layerNum: 0)});
        }
      });

      final skips = [
        for (final r in only(all, 'suppressed'))
          if (r['reason'] == 'prepPhase') r,
      ];
      expect(skips, hasLength(1));
      expect(skips.single['event'], 'milestones');
      // The 6% frame is the one that started the print, and it is turned down
      // one step earlier — by the reading that waits for the printer to publish
      // the new job (`previousJob`), which leaves its own record. 60% is the
      // first frame this gate was asked about.
      expect(skips.single['pct'], 60);
    });

    testAt('a new print arms the latches again', (_) async {
      final fake = RecordingNotifications();
      final m = logged(fake, prefs: firstLayerOff);
      final all = await rows(() {
        m.update({1: _status(state: 'RUNNING', progress: 5)}); // priming
        m.update({1: _status(state: 'RUNNING', progress: 10, layerNum: 3)});
        m.update({1: _status(state: 'FINISH', progress: 100)});
        m.update({1: _status(state: 'RUNNING', progress: 1)});
        m.update({1: _status(state: 'RUNNING', progress: 10, layerNum: 3)});
      });

      final skips = [
        for (final r in only(all, 'suppressed'))
          if (r['event'] == 'firstLayer') r,
      ];
      expect(skips, hasLength(2));
    });

    testAt('neither the file name nor the printer name reaches the log', (
      _,
    ) async {
      final fake = RecordingNotifications();
      final m = logged(fake, hmsDescribe: describeAll);
      final jsonl = await raw(() {
        m.update({
          1: _status(state: 'IDLE', name: 'Kitchen X1C', connected: true),
        });
        m.update({
          1: _status(
            state: 'RUNNING',
            job: 'secret-model.3mf',
            name: 'Kitchen X1C',
            progress: 30,
            layerNum: 3,
            connected: true,
            hms: [const HmsError(code: '0300_400C', severity: 2)],
          ),
        });
        m.update({
          1: _status(
            state: 'FINISH',
            job: 'secret-model.3mf',
            name: 'Kitchen X1C',
            progress: 100,
            connected: true,
          ),
        });
      });

      // Asserted on the raw text, not on parsed fields: a new nested field must not
      // slip past the test.
      expect(jsonl, isNot(contains('secret-model')));
      expect(jsonl, isNot(contains('Kitchen')));
      expect(only(await rows(() {}), 'posted'), isEmpty); // sanity
    });

    testAt('a posted alert carries the type, the printer and our id', (
      _,
    ) async {
      final fake = RecordingNotifications();
      final m = logged(fake);
      final all = await rows(() {
        m.update({1: _status(state: 'IDLE')});
        m.update({1: _status(state: 'RUNNING', job: 'x', progress: 1)});
      });

      final posted = only(all, 'posted').single;
      expect(posted['event'], 'printStarted');
      expect(posted['printer_id'], 1);
      expect(posted['nid'], bandId(3));
      expect(posted.containsKey('title'), isFalse);
      expect(posted.containsKey('body'), isFalse);
    });

    testAt('an HMS alert carries the printer, even though its id is a hash', (
      _,
    ) async {
      final fake = RecordingNotifications();
      final timers = _Timers();
      final m = logged(fake, timer: timers.call, hmsDescribe: describeAll);
      final all = await rows(() {
        m.update({7: _status(id: 7, connected: true)});
        m.update({
          7: _status(
            id: 7,
            connected: true,
            hms: [const HmsError(code: '0300_400C', severity: 2)],
          ),
        });
        timers.elapseHolds();
      });

      final posted = only(all, 'posted').single;
      expect(posted['event'], 'printerError');
      expect(posted['printer_id'], 7);
    });

    testAt('a platform rejection gives the exception class, not the message', (
      _,
    ) async {
      // The decorator is checked directly: the exception is **rethrown** so it does
      // not vanish from the isolate, so going through the monitor (which does not
      // await the future) it would surface as an unhandled error and fail the test.
      final decorated = LoggingNotifications(_ThrowingNotifications());
      final all = await rows(() async {
        await expectLater(
          decorated.showAlert(
            event: NotifEvent.printFinished,
            printerId: 4,
            id: 1004,
            title: 'secret-model.3mf',
            body: 'secret-model.3mf is done',
          ),
          throwsStateError,
        );
      });

      final error = only(all, 'post_error').single;
      expect(error['event'], 'printFinished');
      expect(error['printer_id'], 4);
      expect(error['cause'], 'StateError');
      expect(error['lvl'], 'error');
      // The platform exception's message is not under our control, and the only
      // strings in this method's reach are the title and the body.
      expect(error.containsKey('msg'), isFalse);
      expect(jsonEncode(error), isNot(contains('secret-model')));
    });

    testAt(
      'progress notification: a record per content change, not per frame',
      (_) async {
        final fake = RecordingNotifications();
        final m = logged(fake);
        final all = await rows(() {
          m.update({1: _status(state: 'RUNNING', progress: 40, remaining: 30)});
          m.update({1: _status(state: 'RUNNING', progress: 40, remaining: 30)});
          m.update({1: _status(state: 'RUNNING', progress: 41, remaining: 29)});
          m.update({1: _status(state: 'IDLE', progress: 0, remaining: 0)});
        });

        final ongoing = only(all, 'ongoing');
        expect(ongoing, hasLength(2));
        expect(ongoing.first['pct'], 40);
        expect(ongoing.first['eta_min'], 30);
        expect(ongoing.first['active'], 1);
        expect(only(all, 'ongoing_reset'), hasLength(1));
      },
    );

    testAt('print end in an unknown state: a warning record, no alert', (
      _,
    ) async {
      final fake = RecordingNotifications();
      final ended = <int>[];
      final m = logged(fake, onPrintEnded: ended.add);
      final all = await rows(() {
        m.update({1: _status(state: 'RUNNING', progress: 50)});
        m.update({1: _status(state: 'IDLE', progress: 50)});
      });

      final end = only(all, 'print_end').single;
      expect(end['state'], 'IDLE');
      expect(end['lvl'], 'warn');
      expect(only(all, 'posted'), isEmpty);
      // The same branch eats the maintenance reminder — that is what the record says.
      expect(ended, isEmpty);
    });

    testAt('print end in FINISH: an info record next to the alert', (_) async {
      final fake = RecordingNotifications();
      final ended = <int>[];
      final m = logged(fake, onPrintEnded: ended.add);
      final all = await rows(() {
        m.update({1: _status(state: 'RUNNING', progress: 50)});
        m.update({1: _status(state: 'FINISH', progress: 100)});
      });

      final end = only(all, 'print_end').single;
      expect(end['state'], 'FINISH');
      expect(end.containsKey('lvl'), isFalse); // info is not written out
      expect(ended, [1]);
    });

    testAt('priming records a baseline that implies nothing', (_) async {
      final fake = RecordingNotifications();
      final m = logged(fake);
      final all = await rows(() {
        m.update({
          1: _status(state: 'RUNNING', progress: 43, layerNum: 57, job: 'x'),
        });
      });

      final primed = only(all, 'primed').single;
      expect(primed['printer_id'], 1);
      expect(primed['layer'], 57);
      expect(primed['progress'], 43);
      expect(primed['printing'], true);
      // The first frame fires nothing — that is the whole content of this record.
      expect(only(all, 'posted'), isEmpty);
      expect(only(all, 'suppressed'), isEmpty);
    });

    testAt('HMS: the reasons are kept apart, and a known code stays silent', (
      _,
    ) async {
      final fake = RecordingNotifications();
      // No catalog description and severity 1 → an undocumented code.
      final m = logged(fake, hmsDescribe: (_) => null);
      final all = await rows(() {
        m.update({1: _status(connected: true)});
        for (var i = 0; i < 5; i++) {
          m.update({
            1: _status(
              connected: true,
              hms: [const HmsError(code: '0500_400E', severity: 1)],
            ),
          });
        }
      });

      final skips = only(all, 'suppressed');
      expect(skips, hasLength(1));
      expect(skips.single['reason'], 'undocumented');
      expect(skips.single['sev'], 1);
    });

    testAt('an HMS fault gone for good inside its hold leaves one record', (
      time,
    ) async {
      final fake = RecordingNotifications();
      final timers = _Timers();
      final m = logged(fake, timer: timers.call, hmsDescribe: describeAll);
      const err = HmsError(code: 'A', severity: 2);
      final all = await rows(() {
        m.update({1: _status(connected: true)});
        // Flickers a few times, then stays away.
        for (var i = 0; i < 3; i++) {
          m.update({
            1: _status(connected: true, hms: [err]),
          });
          time.tick(const Duration(seconds: 1));
          m.update({1: _status(connected: true, hms: const [])});
          time.tick(const Duration(seconds: 5));
        }
        for (var i = 0; i < 4; i++) {
          time.tick(const Duration(seconds: 10));
          m.update({1: _status(connected: true, hms: const [])});
        }
      });

      final skips = only(all, 'suppressed');
      // One record for the episode, not one per flicker.
      expect(skips.single['reason'], 'transient');
      expect(skips.single['code'], 'A');
      expect(only(all, 'posted'), isEmpty);
    });

    testAt('a hold that runs out offline says offline, and posts nothing', (
      _,
    ) async {
      final fake = RecordingNotifications();
      final timers = _Timers();
      final m = logged(fake, timer: timers.call, hmsDescribe: describeAll);
      const err = HmsError(code: 'A', severity: 2);
      final all = await rows(() {
        m.update({1: _status(connected: true)});
        m.update({
          1: _status(connected: true, hms: [err]),
        });
        m.update({
          1: _status(connected: false, hms: [err]),
        });
        timers.elapseHolds();
      });

      final skips = [
        for (final r in only(all, 'suppressed'))
          if (r['event'] == 'printerError') r,
      ];
      expect(skips.single['reason'], 'offline');
      // The offline alert itself is due: its window is 15 s as well.
      expect(only(all, 'posted').map((r) => r['event']), ['printerOffline']);
    });

    testAt('a fault that stands out its hold is one post and no skip', (
      _,
    ) async {
      final fake = RecordingNotifications();
      final timers = _Timers();
      final m = logged(fake, timer: timers.call, hmsDescribe: describeAll);
      const err = HmsError(code: 'A', severity: 2);
      final all = await rows(() {
        m.update({1: _status(connected: true)});
        for (var i = 0; i < 5; i++) {
          m.update({
            1: _status(connected: true, hms: [err]),
          });
        }
        timers.elapseHolds();
        m.update({
          1: _status(connected: true, hms: [err]),
        });
      });

      expect(only(all, 'posted').single['event'], 'printerError');
      expect(only(all, 'suppressed'), isEmpty);
    });

    testAt('HMS on a disconnected printer: reason offline, not typeOff', (
      _,
    ) async {
      final fake = RecordingNotifications();
      final m = logged(fake, hmsDescribe: describeAll);
      final all = await rows(() {
        m.update({1: _status(connected: true)});
        m.update({
          1: _status(
            connected: false,
            hms: [const HmsError(code: '0300_400C', severity: 2)],
          ),
        });
      });

      final skips = [
        for (final r in only(all, 'suppressed'))
          if (r['event'] == 'printerError') r,
      ];
      expect(skips.single['reason'], 'offline');
    });

    testAt('a printer returning before the grace runs out leaves a trace', (
      _,
    ) async {
      final fake = RecordingNotifications();
      final timers = <FakeTimer>[];
      final m = logged(
        fake,
        timer: (d, cb) {
          final t = FakeTimer(Duration.zero, cb);
          timers.add(t);
          return t;
        },
      );
      final all = await rows(() {
        m.update({1: _status(connected: true)});
        m.update({1: _status(connected: false)});
        m.update({1: _status(connected: true)}); // back before it fires
        m.update({1: _status(connected: true)}); // no timer → no record
      });

      final skips = only(all, 'suppressed');
      expect(skips, hasLength(1));
      expect(skips.single['reason'], 'reconnected');
      expect(timers.single.isActive, isFalse);
    });

    testAt('the prefs snapshot lists the disabled types and the system state', (
      _,
    ) async {
      final all = await rows(() async {
        await NotifProbe.openSession(
          const NotificationPrefs(
            enabled: {NotifEvent.printFinished},
            alertsEnabled: false,
          ),
          permission: () async => false,
          channelImportance: () async => 0,
        );
      });

      final prefs = only(all, 'prefs').single;
      expect(prefs['alerts'], false);
      expect(prefs['perm'], false);
      expect(prefs['chan_imp'], 0);
      expect(prefs['off'], isNot(contains('printFinished')));
      expect(prefs['off'], contains('milestones'));
    });

    testAt('an unresponsive platform does not break the snapshot', (_) async {
      final all = await rows(() async {
        await NotifProbe.openSession(
          NotificationPrefs.defaults,
          permission: () async => throw StateError('no channel'),
          channelImportance: () async => null,
        );
      });

      final prefs = only(all, 'prefs').single;
      // A missing field means "no answer", not "denied".
      expect(prefs.containsKey('perm'), isFalse);
      expect(prefs.containsKey('chan_imp'), isFalse);
    });
  });
}

/// A fake where the platform rejects every alert.
class _ThrowingNotifications extends RecordingNotifications {
  @override
  Future<void> showAlert({
    required NotifEvent event,
    required int printerId,
    required int id,
    required String title,
    required String body,
    String? payload,
    List<NotificationAction>? actions,
    AlertPicture? picture,
    bool quiet = false,
    bool silent = false,
  }) async => throw StateError('plugin not initialised');
}

const _server = 'http://printer-monitor.test';
