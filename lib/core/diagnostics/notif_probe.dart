import '../notifications/notification_prefs.dart';
import '../notifications/notification_service.dart';
import 'package:app_diagnostics/app_diagnostics.dart';

/// Why an alert the user might have expected did not go out. The names are wire
/// values — the summarising Action groups by them, so renaming one breaks logs
/// already attached to an issue.
enum NotifSkip {
  /// The user turned this event type off.
  typeOff,

  /// The user turned every alert off, which is a different control from
  /// [typeOff] and a different answer to "why didn't I get one".
  alertsOff,

  /// The user turned the alerts of this one server off.
  serverOff,

  /// The printer was disconnected. Deliberate: an error on a printer we cannot
  /// reach is not news, and this is not the user having switched anything off.
  offline,

  /// An HMS code the app knows to be an echo of the user's own action, e.g. the
  /// pair a print cancel always emits.
  userAction,

  /// An HMS code with no catalogue description and no server message, or at a
  /// level that never alerts (`hmsIsNotifiable`). The firmware emits several such
  /// codes per physical fault; the largest silent drop on the error path.
  undocumented,

  /// The printer came back before the offline grace period expired, so the
  /// pending alert was cancelled rather than posted.
  reconnected,

  /// The server had nothing to say about the printer — either it is unknown or
  /// the call degraded to null. Named for what we know, not for a cause we
  /// cannot tell apart.
  noData,

  /// A maintenance poll failed outright, so no alert could be decided at all.
  fetchFailed,

  /// The printer was in a stage of its own — the pre-print sequence, a pause, a
  /// filament change — so its reading described that stage and not the job.
  /// Acting on it fires several milestones before the first layer is down.
  prepPhase,

  /// The frame still carried the job that had just finished: bambuddy's state is
  /// a rolling merge of partial MQTT reports, so the frame flipping a printer to
  /// RUNNING can still hold the previous print's name, layer and percentage.
  previousJob,

  /// The same reading already earned an alert recently. Not a decision about
  /// the condition — it still holds — only about saying so again.
  throttled,

  /// An HMS fault that stayed away for the clear grace before it had stood long
  /// enough to alert — an X2D reports its AC board as broken for a few seconds
  /// after every power-up.
  transient,
}

/// Records what the notification layer decided, and what it decided *not* to do —
/// the useful half is usually a decision not to post, which leaves no trace on the
/// device. `title` and `body` never enter a record, so [postError] logs the
/// exception's *class* (docs/20-logging-guide.md, "What the notification probe records").
class NotifProbe {
  const NotifProbe._();

  /// An alert was handed to the platform — not "shown": it may still be dropped
  /// on permission or a blocked channel, which [openSession] covers. Written
  /// *before* the call is awaited, so a plugin call that hangs still leaves a
  /// record of the attempt.
  static void posted({
    required NotifEvent event,
    required int printerId,
    required int nid,
    Map<String, Object?> fields = const {},
  }) => DiagnosticRecorder.active?.add(
    LogSource.notif,
    'posted',
    fields: {
      'event': event.name,
      'printer_id': printerId,
      'nid': nid,
      ...fields,
    },
  );

  /// An alert the app took back off the screen because it was no longer true.
  /// Written before the call, like [posted]: "my alert vanished" is otherwise
  /// indistinguishable from a swipe.
  static void withdrawn({required int nid}) => DiagnosticRecorder.active?.add(
    LogSource.notif,
    'withdrawn',
    fields: {'nid': nid},
  );

  /// The platform refused an alert we had already decided to post.
  static void postError({
    required NotifEvent event,
    required int printerId,
    required int nid,
    required Object error,
  }) => DiagnosticRecorder.active?.add(
    LogSource.notif,
    'post_error',
    lvl: LogLevel.error,
    fields: {
      'event': event.name,
      'printer_id': printerId,
      'nid': nid,
      'cause': error.runtimeType.toString(),
    },
  );

  /// What became of the finish photo the server attached to an archive. Its own record,
  /// not a [NotifSkip]: every way it fails looks identical from outside
  /// (docs/20-logging-guide.md, "What the notification probe records").
  static void finishPhoto({
    required int archiveId,
    required String state,
    int? printerId,
    int? nid,
  }) => DiagnosticRecorder.active?.add(
    LogSource.notif,
    'finish_photo',
    fields: {
      'archive_id': archiveId,
      'printer_id': printerId,
      'nid': nid,
      'state': state,
    },
  );

  /// An alert was not posted, and why.
  ///
  /// [printerId] is null where the decision was not about one printer — a
  /// maintenance poll covers the whole fleet and fails for all of it at once.
  /// [event] is null where no single event type was being decided.
  static void suppressed(
    NotifSkip reason, {
    int? printerId,
    NotifEvent? event,
    Map<String, Object?> fields = const {},
  }) => DiagnosticRecorder.active?.add(
    LogSource.notif,
    'suppressed',
    fields: {
      'event': event?.name,
      'printer_id': printerId,
      'reason': reason.name,
      ...fields,
    },
  );

  /// What the alarm (#61) decided for an event while the alarm is on:
  /// `ringing` (asked to ring, written before the answer), then `rang` with its
  /// `sound` or `refused` (nothing could ring), `type_off` (this event cleared),
  /// `outside_window` or `ended_early` (a drying cycle stopped with time left).
  /// Nothing is recorded while the alarm itself is off — that is every install
  /// that never asked for one.
  static void alarm(
    int printerId, {
    required AlarmEvent event,
    required String outcome,
    Map<String, Object?> fields = const {},
  }) => DiagnosticRecorder.active?.add(
    LogSource.notif,
    'alarm',
    fields: {
      'event': event.name,
      'printer_id': printerId,
      'outcome': outcome,
      ...fields,
    },
  );

  /// A ringing alarm ended, as the native side reported it: [why] is `screen`,
  /// `notification`, `timeout`, `expired` (the screen came back after a sleep
  /// past the deadline) or `removed` (with the printer's server). [nid] is the alarm's notification id, as in `posted`.
  /// The length tells a tap from a sound that died early.
  static void alarmStopped(
    int nid, {
    required String why,
    required int rangSeconds,
    required String sound,
  }) => DiagnosticRecorder.active?.add(
    LogSource.notif,
    'alarm_stop',
    fields: {'nid': nid, 'why': why, 'rang_s': rangSeconds, 'sound': sound},
  );

  /// The alarm's player died mid-ring, and [sound] is what the alarm rings with
  /// now: a fresh player, or the system sound the next notification can cut.
  static void alarmRecovered(int nid, {required String sound}) =>
      DiagnosticRecorder.active?.add(
        LogSource.notif,
        'alarm_recover',
        lvl: LogLevel.warn,
        fields: {'nid': nid, 'sound': sound},
      );

  /// The baseline a fresh monitor latched from a printer's first frame: the silence of a
  /// new monitor is correct and invisible, so this one record answers "the app
  /// swallowed my notification". Not a [suppressed]: no event was evaluated
  /// (docs/20-logging-guide.md, "What the notification probe records").
  static void primed(int printerId, {Map<String, Object?> fields = const {}}) =>
      DiagnosticRecorder.active?.add(
        LogSource.notif,
        'primed',
        fields: {'printer_id': printerId, ...fields},
      );

  /// A print stopped, in whatever state the printer reported — including the
  /// states that produce no alert. `FINISH` and `FAILED` are the only two the
  /// monitor acts on, so everything else (a cancel landing as `IDLE`, an
  /// unknown state, a partial frame) silently drops both the alert *and* the
  /// maintenance reminder hanging off the same branch.
  static void printEnd(int printerId, {String? state, required bool handled}) =>
      DiagnosticRecorder.active?.add(
        LogSource.notif,
        'print_end',
        lvl: handled ? LogLevel.info : LogLevel.warn,
        fields: {'printer_id': printerId, 'state': state},
      );

  /// The ongoing progress notification changed content. One record per change,
  /// not per frame: the monitor already collapses frames whose printer, whole
  /// percent, ETA minute and print count all match, which is every field below
  /// except [overall] — that one rides along on whichever frame gets through.
  /// The notification's own text is the job name and stays out.
  static void ongoing({
    required int printerId,
    required int percent,
    int? etaMin,
    required int active,
    required int overall,
  }) => DiagnosticRecorder.active?.add(
    LogSource.notif,
    'ongoing',
    fields: {
      'printer_id': printerId,
      'pct': percent,
      'eta_min': etaMin,
      'active': active,
      // The mean over every printing machine. Nothing on screen shows it — the
      // notification is the lead's alone — so this is the only place it exists,
      // and it answers "how far along was the rest of the shelf" for a report
      // about a bar that looked wrong. Equals `pct` while only one is running.
      'overall_pct': overall,
    },
  );

  /// Which way the ongoing notification is being posted: our own builder (a
  /// progress bar, and on Android 16 a Live Update), or the plugin's, which has
  /// neither. Written only when the answer changes — a print posts hundreds of
  /// updates and the answer is the same every time — so a report about a
  /// missing bar can say whether this device ever took the native path.
  static void ongoingNative({required bool native}) => DiagnosticRecorder.active
      ?.add(LogSource.notif, 'ongoing_native', fields: {'native': native});

  /// Nothing is printing any more, so the progress notification went back to
  /// neutral. Named `reset` rather than `cleared` because in the foreground
  /// service nothing is removed — the service's own notification is rewritten.
  static void ongoingReset() =>
      DiagnosticRecorder.active?.add(LogSource.notif, 'ongoing_reset');

  /// One maintenance poll: how many items the server reports as due, and how
  /// many of those were new to us. Replaces a record per de-duplicated item,
  /// which would have said the same thing N times.
  static void maintenanceCheck({required int due, required int fresh}) =>
      DiagnosticRecorder.active?.add(
        LogSource.notif,
        'maintenance_check',
        fields: {'due': due, 'fresh': fresh},
      );

  /// The user pressed an action button on a notification. Runs in whichever
  /// isolate the plugin picked — the UI's, the foreground service's, or an
  /// engine spawned for this one callback — and each writes into the stream
  /// that belongs to it, which is why nothing here names an isolate.
  static void action({required String id, required int items}) =>
      DiagnosticRecorder.active?.add(
        LogSource.notif,
        'action',
        fields: {'id': id, 'items': items},
      );

  /// An action did not do what it said it would. `items` names how many of them
  /// were still pending when it broke; null when the whole handler failed.
  static void actionFailed(Object error, {int? items}) =>
      DiagnosticRecorder.active?.add(
        LogSource.notif,
        'action_failed',
        lvl: LogLevel.error,
        fields: {'items': items, 'cause': error.runtimeType.toString()},
      );

  /// There was no server to send the action to — no profile, or credentials the
  /// keystore would not give up. The simplest explanation for "I pressed Mark
  /// Done and the counter never reset".
  static void noClient() => DiagnosticRecorder.active?.add(
    LogSource.notif,
    'no_client',
    lvl: LogLevel.warn,
  );

  /// The notification plugin failed to initialise. Today that failure is an
  /// unobservable rejected future, and every later alert fails while the service
  /// keeps claiming it is monitoring.
  static void initFailed(Object error) => DiagnosticRecorder.active?.add(
    LogSource.notif,
    'init',
    lvl: LogLevel.error,
    fields: {'ok': false, 'cause': error.runtimeType.toString()},
  );

  /// Opens the lane with the state that decides everything else: disabled event types,
  /// alerts off wholesale, the OS permission and the alerts channel's importance. One
  /// line instead of a record per suppressed event. [permission] and
  /// [channelImportance] are injected for tests and may answer null, logged as an
  /// absent field (docs/20-logging-guide.md, "What the notification probe records").
  static Future<void> openSession(
    NotificationPrefs prefs, {
    Future<bool?> Function()? permission,
    Future<int?> Function()? channelImportance,
  }) async {
    if (DiagnosticRecorder.active == null) return;
    final granted = await _quietly(permission);
    final importance = await _quietly(channelImportance);
    DiagnosticRecorder.active?.add(
      LogSource.notif,
      'prefs',
      fields: {
        'off': [
          for (final event in NotifEvent.values)
            if (!prefs.enabled.contains(event)) event.name,
        ],
        'alerts': prefs.alertsEnabled,
        'perm': granted,
        'chan_imp': importance,
      },
    );
  }

  /// A platform read that must never be the reason a recording has no snapshot.
  static Future<T?> _quietly<T>(Future<T?> Function()? read) async {
    if (read == null) return null;
    try {
      return await read();
    } on Object {
      return null;
    }
  }
}

/// Records every alert the app hands to the platform. One decorator rather than a log
/// call at each site, wrapping the *outer* service in the foreground-service isolate;
/// unused in the UI isolate (docs/20-logging-guide.md, "What the notification probe records").
class LoggingNotifications implements NotificationService {
  const LoggingNotifications(this._inner);

  final NotificationService _inner;

  @override
  Future<void> init() => _inner.init();

  @override
  Future<bool> requestPermission() => _inner.requestPermission();

  @override
  Future<void> showOngoing({
    required String title,
    required String body,
    required int? progress,
  }) => _inner.showOngoing(title: title, body: body, progress: progress);

  @override
  Future<void> clearOngoing() => _inner.clearOngoing();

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
  }) {
    NotifProbe.posted(event: event, printerId: printerId, nid: id);
    return _inner
        .showAlert(
          event: event,
          printerId: printerId,
          id: id,
          title: title,
          body: body,
          payload: payload,
          actions: actions,
          picture: picture,
          quiet: quiet,
          silent: silent,
        )
        // Rethrown with its original stack: absorbing it would remove an error
        // that today reaches the isolate's uncaught handler and gets its own
        // record from `ErrorProbe`.
        .catchError((Object error, StackTrace stack) {
          NotifProbe.postError(
            event: event,
            printerId: printerId,
            nid: id,
            error: error,
          );
          Error.throwWithStackTrace(error, stack);
        });
  }

  @override
  Future<void> cancelAlert(int id) {
    NotifProbe.withdrawn(nid: id);
    return _inner.cancelAlert(id);
  }

  @override
  Future<bool> isAlertActive(int id) => _inner.isAlertActive(id);
}
