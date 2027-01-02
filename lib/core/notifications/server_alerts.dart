import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import '../settings/settings_repository.dart';
import 'alarm_ringer.dart';
import 'notification_prefs.dart';
import 'notification_service.dart';

/// The ids one server's alerts may use: room for every band, and some.
const int alertSlotWidth = 100 * alertBandWidth;

/// How many of those fit the 32 bits Android gives an id.
const int alertSlotCount = 21;

/// The id [id], a band and a row of one server, has on this phone. The same one
/// in slot 0, which the server from before slots holds: what it has on the screen
/// after the update is still found.
int alertIdIn(int slot, int id) => slot * alertSlotWidth + id % alertSlotWidth;

/// [title] with the [server] it came from, null while only one is saved. Behind
/// it, and in the title: the collapsed line, a paired watch and a screen reader all
/// have that, while Android leaves the sub-text out of some of them.
String titledFor(String title, String? server) =>
    server == null ? title : '$title · $server';

/// One server's alerts among those of several: the same printer or archive id on
/// two servers is two alerts. Everything that posts, cancels or looks for an alert
/// of a server goes through here; what is above knows the band ids alone.
class ServerAlerts implements NotificationService {
  const ServerAlerts(
    this._inner, {
    required this._slot,
    this._serverName = _unnamed,
  });

  /// As the preferences have it: the slot, and the name while there is another
  /// server to confuse it with.
  ServerAlerts.of(SettingsRepository settings, String serverId, this._inner)
    : _slot = settings.alertSlot(serverId),
      _serverName = (() => settings.alertServerName(serverId));

  final NotificationService _inner;
  final int _slot;

  /// Asked at each alert: another server may have been added or renamed.
  final String? Function() _serverName;

  static String? _unnamed() => null;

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
  }) => _inner.showAlert(
    event: event,
    printerId: printerId,
    id: alertIdIn(_slot, id),
    title: titledFor(title, _serverName()),
    body: body,
    payload: payload,
    actions: actions,
    picture: picture,
    quiet: quiet,
    silent: silent,
  );

  @override
  Future<void> cancelAlert(int id) => _inner.cancelAlert(alertIdIn(_slot, id));

  @override
  Future<bool> isAlertActive(int id) =>
      _inner.isAlertActive(alertIdIn(_slot, id));
}

/// Takes every alert of the server in [slot] off the screen, and stops its alarms.
/// For a server that is removed: nothing on them can be acted on any more.
/// Best-effort, as a platform without the plugin has none.
Future<void> takeAlertsDown(int slot) async {
  try {
    final plugin = FlutterLocalNotificationsPlugin();
    for (final shown in await plugin.getActiveNotifications()) {
      final id = shown.id;
      // Below the first band is the service's own.
      if (id == null || id < alertBandWidth || id ~/ alertSlotWidth != slot) {
        continue;
      }
      // Its sound is not the notification's: cancelling that would leave it ringing.
      if (id % alertSlotWidth ~/ alertBandWidth == alarmBand) {
        await AlarmRinger.stop(id);
      } else {
        await plugin.cancel(id: id);
      }
    }
  } on Object {
    // Nothing on screen to take away.
  }
}
