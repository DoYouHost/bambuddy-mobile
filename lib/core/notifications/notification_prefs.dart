import 'dart:convert';

import 'alarm_prefs.dart';

export 'alarm_prefs.dart';

/// Local notification types that [PrintMonitor] can detect from WS `printer_status` frames.
/// Intentionally omits queue events and bambuddy server features (quiet hours, digests, providers) —
/// only includes what can be inferred locally from printer status.
enum NotifEvent {
  printStarted,
  printFinished,
  printFailed,
  firstLayer,
  milestones,
  plateNotEmpty,
  printerOffline,
  printerError,
  lowFilament,
  amsHumidity,
  bedCooled,

  /// Maintenance task became overdue (`is_due`). Source: REST `/maintenance/overview`
  /// (NOT WS frames) — checked periodically in background.
  maintenanceDue,

  /// A completed print asks how it came out (#1898). Source: the server's
  /// `print_confirm_request` frame, sent only for a print that opted in.
  outcomeRequest,

  /// The server stopped an unauthorised print or could not charge a finished
  /// one. Source: the `kill_switch_triggered` and `billing_charge_failed`
  /// frames, which only a server with billing on sends.
  billingAlert,

  /// A pause the slicer put into the print is as many minutes away as the server's `pause_warning_minutes`.
  /// Source: `next_pause` on the status frames (server #2984), so it needs
  /// no route and works with an API key.
  pauseUpcoming,

  /// The gateway stopped accepting the credential the app presents (#72), a
  /// browser session or a service token, so every request, alert and widget
  /// behind it stops until the user signs in again or replaces the token. Source:
  /// the probe on the app's own requests, not a server frame.
  edgeSessionEnded,

  /// A queued job waits for filament (#3590). Source: REST `/queue/todo`,
  /// checked periodically in the background. The server has only a narrower
  /// event of its own, for filament out of stock, sent through its providers.
  filamentWait,
}

/// User's notification preferences: which events trigger notifications and with what thresholds.
/// Serialized to a SINGLE JSON string in SharedPreferences so the background isolate
/// (which reads `SharedPreferences.getInstance()` from scratch) can parse it the same way as the UI.
/// Parsing is lenient — unknown event names are skipped (forward compatibility:
/// older app won't crash on new enum values).
class NotificationPrefs {
  const NotificationPrefs({
    required this.enabled,
    this.alertsEnabled = true,
    this.finishPhoto = true,
    this.filamentWaitNoStockOnly = false,
    this.bedCooledTemp = defaultBedCooledTemp,
    this.amsHumidityThreshold = defaultAmsHumidity,
    this.lowFilamentThreshold = defaultLowFilament,
    this.alarm = AlarmPrefs.defaults,
  });

  /// Master switch for all event alerts. When false, [isOn] returns false for
  /// every event, silencing all alerts (start/finish/error/maintenance/…) while
  /// leaving the ongoing print-progress notification untouched (it never calls
  /// [isOn]). Per-event choices below are preserved and restored when re-enabled.
  final bool alertsEnabled;

  /// Set of events for which we send notifications.
  final Set<NotifEvent> enabled;

  /// Whether the photo the server takes when a print ends is added to the
  /// finished/failed alert once it arrives. Not an event of its own — it only
  /// decorates an alert those two switches already allowed — so it lives here
  /// rather than in [enabled], and the download it costs is opt-out for anyone
  /// watching their data.
  final bool finishPhoto;

  /// Narrows [NotifEvent.filamentWait] to filament the inventory has none left
  /// of; off, every wait for filament alerts.
  final bool filamentWaitNoStockOnly;

  /// The alarm (#61). Independent of [alertsEnabled] and [enabled]: it is its
  /// own switch, and an alarm with its notification turned off is a choice.
  final AlarmPrefs alarm;

  /// Threshold for "bed cooled": alert when bed temperature falls below (°C).
  final int bedCooledTemp;

  /// Threshold for "high AMS humidity": alert when humidity exceeds (%).
  final int amsHumidityThreshold;

  /// Threshold for "low filament": alert when remaining amount falls below (%).
  final int lowFilamentThreshold;

  static const int defaultBedCooledTemp = 35;
  static const int defaultAmsHumidity = 60;
  static const int defaultLowFilament = 10;

  /// By default, only "actionable" events are enabled; the rest are silent (OFF)
  /// to avoid overwhelming the user — they can enable them in settings.
  static const Set<NotifEvent> _defaultEnabled = {
    NotifEvent.printFinished,
    NotifEvent.printFailed,
    NotifEvent.plateNotEmpty,
    NotifEvent.printerError,
    NotifEvent.maintenanceDue,
    // On: it only fires for a print somebody asked to be asked about.
    NotifEvent.outcomeRequest,
    // On: both mean money or a print went wrong without anybody asking.
    NotifEvent.billingAlert,
    // On: the print stands still and waits for somebody at the pause, and
    // missing it costs more than a warning nobody needed.
    NotifEvent.pauseUpcoming,
    // On: everything else on this list goes quiet with it, and nothing else
    // says why.
    NotifEvent.edgeSessionEnded,
  };

  static const NotificationPrefs defaults = NotificationPrefs(
    enabled: _defaultEnabled,
  );

  /// The events that existed before the saved payload started listing what the
  /// writing build knew.
  ///
  /// A payload without that list was written by a build with exactly these, so
  /// anything outside it never had a switch there to be turned off and takes
  /// [_defaultEnabled] instead. **Do not add to this list when adding an event** —
  /// it is a record of one past release, not of the enum.
  static const Set<NotifEvent> _knownBeforeManifest = {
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
    NotifEvent.maintenanceDue,
  };

  bool isOn(NotifEvent e) => alertsEnabled && enabled.contains(e);

  NotificationPrefs copyWith({
    bool? alertsEnabled,
    bool? finishPhoto,
    bool? filamentWaitNoStockOnly,
    Set<NotifEvent>? enabled,
    int? bedCooledTemp,
    int? amsHumidityThreshold,
    int? lowFilamentThreshold,
    AlarmPrefs? alarm,
  }) => NotificationPrefs(
    alertsEnabled: alertsEnabled ?? this.alertsEnabled,
    finishPhoto: finishPhoto ?? this.finishPhoto,
    filamentWaitNoStockOnly:
        filamentWaitNoStockOnly ?? this.filamentWaitNoStockOnly,
    enabled: enabled ?? this.enabled,
    bedCooledTemp: bedCooledTemp ?? this.bedCooledTemp,
    amsHumidityThreshold: amsHumidityThreshold ?? this.amsHumidityThreshold,
    lowFilamentThreshold: lowFilamentThreshold ?? this.lowFilamentThreshold,
    alarm: alarm ?? this.alarm,
  );

  /// Toggles a single event and returns a new object.
  NotificationPrefs withEvent(NotifEvent e, bool on) {
    final next = {...enabled};
    if (on) {
      next.add(e);
    } else {
      next.remove(e);
    }
    return copyWith(enabled: next);
  }

  Map<String, dynamic> toJson() => {
    'alertsEnabled': alertsEnabled,
    'finishPhoto': finishPhoto,
    'filamentWaitNoStockOnly': filamentWaitNoStockOnly,
    'enabled': [for (final e in enabled) e.name],
    // Which switches this build actually offered. `enabled` alone cannot say
    // whether a missing event was declined or simply did not exist yet.
    'known': [for (final e in NotifEvent.values) e.name],
    'bedCooledTemp': bedCooledTemp,
    'amsHumidityThreshold': amsHumidityThreshold,
    'lowFilamentThreshold': lowFilamentThreshold,
    'alarm': alarm.toJson(),
  };

  String encode() => jsonEncode(toJson());

  factory NotificationPrefs.fromJson(Map<String, dynamic> json) {
    final rawEnabled = json['enabled'];
    final names = rawEnabled is List
        ? rawEnabled.map((e) => e.toString()).toSet()
        : const <String>{};
    final rawKnown = json['known'];
    // Absent marker → written before it existed, by a build with exactly the
    // frozen list. Present → take it literally, which also covers a payload
    // written by an older build after a downgrade.
    final known = rawKnown is List
        ? {
            for (final e in NotifEvent.values)
              if (rawKnown.map((k) => k.toString()).contains(e.name)) e,
          }
        : _knownBeforeManifest;
    final enabled = {
      for (final e in NotifEvent.values)
        // An event the writing build never offered keeps the choice this build
        // ships it with — off stays off, on stays on — instead of reading as a
        // switch the user deliberately cleared.
        if (known.contains(e)
            ? names.contains(e.name)
            : _defaultEnabled.contains(e))
          e,
    };
    return NotificationPrefs(
      // Missing key (prefs saved before this flag existed) → alerts stay on.
      alertsEnabled: json['alertsEnabled'] is bool
          ? json['alertsEnabled'] as bool
          : true,
      // Same rule for the finish photo: an install that predates it gets the
      // feature rather than a silently disabled one.
      finishPhoto: json['finishPhoto'] is bool
          ? json['finishPhoto'] as bool
          : true,
      enabled: enabled,
      filamentWaitNoStockOnly: json['filamentWaitNoStockOnly'] == true,
      bedCooledTemp: _asInt(json['bedCooledTemp'], defaultBedCooledTemp),
      amsHumidityThreshold: _asInt(
        json['amsHumidityThreshold'],
        defaultAmsHumidity,
      ),
      lowFilamentThreshold: _asInt(
        json['lowFilamentThreshold'],
        defaultLowFilament,
      ),
      alarm: AlarmPrefs.fromJson(json['alarm']),
    );
  }

  /// Decodes from a raw SharedPreferences string; corrupted/empty → defaults.
  factory NotificationPrefs.decode(String? raw) {
    if (raw == null || raw.isEmpty) return defaults;
    try {
      return NotificationPrefs.fromJson(
        jsonDecode(raw) as Map<String, dynamic>,
      );
    } on Object {
      return defaults;
    }
  }

  static int _asInt(dynamic v, int fallback) => switch (v) {
    num n => n.toInt(),
    String s => int.tryParse(s) ?? fallback,
    _ => fallback,
  };
}
