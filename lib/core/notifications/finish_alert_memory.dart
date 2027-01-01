import 'dart:convert';

import 'package:clock/clock.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../settings/server_keys.dart';
import '../settings/settings_repository.dart';
import 'notification_prefs.dart';
import 'notification_service.dart';

/// What a print-ended alert was posted with, kept so the same notification can
/// be re-posted later with more on it: the finish photo, and the outcome
/// buttons (#1898). Each update re-posts everything the other one added, in
/// whichever order the two arrive, so both are kept here.
class PostedAlert {
  const PostedAlert({
    required this.event,
    required this.printerId,
    required this.id,
    required this.title,
    required this.body,
    required this.postedAt,
    this.payload,
    this.actions = const [],
    this.picture,
  });

  final NotifEvent event;
  final int printerId;
  final int id;
  final String title;
  final String body;
  final DateTime postedAt;
  final String? payload;
  final List<NotificationAction> actions;

  /// The finish photo once it is on the notification — which also means there
  /// is no photo left to look for.
  final AlertPicture? picture;

  /// [clearPicture] drops a photo whose file is gone, so the poll looks again.
  PostedAlert copyWith({
    String? payload,
    List<NotificationAction>? actions,
    AlertPicture? picture,
    bool clearPicture = false,
  }) => PostedAlert(
    event: event,
    printerId: printerId,
    id: id,
    title: title,
    body: body,
    postedAt: postedAt,
    payload: payload ?? this.payload,
    actions: actions ?? this.actions,
    picture: clearPicture ? null : picture ?? this.picture,
  );

  Map<String, dynamic> toJson() => {
    'event': event.name,
    'printerId': printerId,
    'id': id,
    'title': title,
    'body': body,
    'payload': payload,
    'postedAt': postedAt.millisecondsSinceEpoch,
    if (actions.isNotEmpty)
      'actions': [
        for (final a in actions)
          {'id': a.id, 'title': a.title, 'dismisses': a.dismisses},
      ],
    if (picture case final p?)
      'picture': {'photo': p.photoPath, 'thumb': p.thumbnailPath},
  };

  /// Null for anything this version cannot read — an entry written by a newer
  /// build, or one whose event name no longer exists.
  static PostedAlert? fromJson(Object? json) {
    if (json is! Map) return null;
    final eventName = json['event']?.toString();
    final event = NotifEvent.values
        .where((e) => e.name == eventName)
        .firstOrNull;
    final printerId = json['printerId'];
    final id = json['id'];
    final postedAt = json['postedAt'];
    if (event == null || printerId is! int || id is! int || postedAt is! int) {
      return null;
    }
    final picture = json['picture'];
    final photo = picture is Map ? picture['photo'] : null;
    return PostedAlert(
      event: event,
      printerId: printerId,
      id: id,
      title: json['title']?.toString() ?? '',
      body: json['body']?.toString() ?? '',
      payload: json['payload']?.toString(),
      postedAt: DateTime.fromMillisecondsSinceEpoch(postedAt),
      actions: [
        if (json['actions'] case final List<Object?> list)
          for (final a in list.whereType<Map<Object?, Object?>>())
            if (a['id'] is String && a['title'] is String)
              NotificationAction(
                id: a['id']! as String,
                title: a['title']! as String,
                dismisses: a['dismisses'] != false,
              ),
      ],
      picture: photo is String
          ? AlertPicture(
              photoPath: photo,
              thumbnailPath: (picture as Map)['thumb']?.toString(),
            )
          : null,
    );
  }
}

/// The last print-ended alert per printer, in `SharedPreferences`.
///
/// It has to survive an isolate, not just outlive a function: the alert is
/// posted by the foreground-service isolate, and by the time the finish photo
/// lands the user may have opened the app — which stops that service and leaves
/// the UI isolate, with no memory of what was posted, as the only one able to
/// update the notification. Prefs is the one thing both of them read.
///
/// Only print-ended events are kept, one entry per printer, and only for as long
/// as a photo could still arrive for them.
class FinishAlertMemory {
  const FinishAlertMemory(
    this._prefs, {
    required this.serverId,
    this.window = const Duration(minutes: 20),
  });

  final SharedPreferences _prefs;

  /// Whose prints: an entry is found by a printer id, which means nothing on
  /// another server.
  final String serverId;

  /// How long an entry stays useful. Beyond it the notification is stale enough
  /// that a photo arriving now belongs to a different print.
  final Duration window;

  /// The ids kept here are the ones before `ServerAlerts` moves them to this slot.
  int get alertSlot => SettingsRepository(_prefs).alertSlot(serverId);

  String get _key =>
      ServerKeys.of(_prefs, serverId)(SettingsRepository.finishAlertKey);

  /// The events a finish photo can be attached to. A failed print is the one
  /// where the photo is worth the most — it shows what went wrong.
  static const events = {NotifEvent.printFinished, NotifEvent.printFailed};

  /// Every write in this isolate, in turn. A write is a read of the whole map,
  /// a change and a write of the whole map, and two that interleave drop one
  /// entry — measured: eight prints ending together kept one. Static because
  /// one isolate holds several instances over the same key.
  static Future<void> _writes = Future.value();

  /// How long the queue waits on one write. Far above a preferences round
  /// trip, which is milliseconds; short enough to still catch the photo.
  @visibleForTesting
  static Duration writeTimeout = const Duration(seconds: 10);

  /// A write that failed or never answered must not hold up the ones behind
  /// it: the queue is the isolate's, and one hung platform call would end
  /// every later write for as long as it lives. The clock starts with the
  /// write's turn, not when it was queued, or the ones waiting behind a slow
  /// write would all time out together and run into each other.
  Future<void> _inTurn(Future<void> Function() write) {
    final done = _writes.then((_) => write().timeout(writeTimeout));
    _writes = done.catchError((Object _) {});
    return done;
  }

  Future<void> _write(Map<String, PostedAlert> all) => _prefs.setString(
    _key,
    jsonEncode({for (final e in all.entries) e.key: e.value.toJson()}),
  );

  Future<void> remember(PostedAlert alert) async {
    if (!events.contains(alert.event)) return;
    await _inTurn(() async {
      final all = await _read();
      all.removeWhere((_, a) => _expired(a, alert.postedAt));
      all['${alert.printerId}'] = alert;
      await _write(all);
    });
  }

  /// The alert still worth updating for [printerId] at [now], or null.
  Future<PostedAlert?> recall(int printerId, DateTime now) async {
    final alert = (await _read())['$printerId'];
    if (alert == null || _expired(alert, now)) return null;
    return alert;
  }

  /// Every alert still inside the window that has no photo yet, in no
  /// particular order — the work list for the poll that goes looking for
  /// photos the server never announces.
  Future<List<PostedAlert>> recallAll(DateTime now) async => [
    for (final alert in (await _read()).values)
      if (!_expired(alert, now) && alert.picture == null) alert,
  ];

  /// Every alert still inside the window, photo or not.
  Future<List<PostedAlert>> entries() async => [
    for (final alert in (await _read()).values)
      if (!_expired(alert, clock.now())) alert,
  ];

  /// Drops the entry once its notification is gone — swiped away or answered.
  Future<void> forget(int printerId) => _inTurn(() async {
    final all = await _read();
    if (all.remove('$printerId') == null) return;
    await _write(all);
  });

  bool _expired(PostedAlert alert, DateTime now) =>
      now.difference(alert.postedAt) > window;

  /// Re-reads the platform before every access. The two isolates that use this
  /// hold separate in-memory copies of `SharedPreferences`, so the entry the
  /// service just wrote is invisible to the app's copy — the same trap the
  /// maintenance "dirty" flag documents.
  Future<Map<String, PostedAlert>> _read() async {
    await _prefs.reload();
    final raw = _prefs.getString(_key);
    if (raw == null || raw.isEmpty) return {};
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return {};
      final out = <String, PostedAlert>{};
      decoded.forEach((key, value) {
        final alert = PostedAlert.fromJson(value);
        if (alert != null) out['$key'] = alert;
      });
      return out;
    } on Object {
      return {};
    }
  }
}

/// Wraps a [NotificationService] so every print-ended alert it posts is written
/// to [FinishAlertMemory] on the way through.
///
/// A decorator rather than a call inside `PrintMonitor`: the monitor has ten
/// alert methods and no reason to know that two of them are photo-worthy, and
/// this way the record is written from the one place the alert actually goes
/// out — including the paths (a re-post, a probe) that never touch the monitor.
class RememberingNotifications implements NotificationService {
  const RememberingNotifications(this._inner, this._memory);

  final NotificationService _inner;
  final FinishAlertMemory _memory;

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
  Future<bool> isAlertActive(int id) => _inner.isAlertActive(id);

  @override
  Future<void> cancelAlert(int id) => _inner.cancelAlert(id);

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
  }) async {
    await _inner.showAlert(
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
    );
    // An update (the photo, the outcome buttons) is re-posted from an entry
    // this memory already holds, and the updater writes that entry itself;
    // remembering it here would reset `postedAt` and drop what the other
    // update added.
    if (picture != null || quiet) return;
    await _memory.remember(
      PostedAlert(
        event: event,
        printerId: printerId,
        id: id,
        title: title,
        body: body,
        payload: payload,
        postedAt: clock.now(),
      ),
    );
  }
}
