import 'dart:async';

import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import '../../l10n/app_localizations.dart';
import '../app_context.dart';
import '../api/ws_messages.dart';
import '../diagnostics/notif_probe.dart';
import '../models/archive.dart';
import 'notification_service.dart';
import 'server_alerts.dart' show alertIdIn;
import 'finish_alert_memory.dart';
import 'notification_prefs.dart';
import 'background_api.dart';

/// The outcome question as a notification (#1898): what the foreground
/// service posts when the server's `print_confirm_request` arrives while the
/// app is in the background. The app on screen asks with a sheet instead
/// (`outcomePrompts`), so the two never ask at once.

/// Band 14 of the alert ids (bands 1–13 are `print_monitor.dart` and
/// `maintenance_monitor.dart`).
/// Per archive, not per printer: a reprint of one file on two printers is two
/// questions, and the id is also how an answer given in the app takes the
/// notification away.
int outcomeAlertId(int archiveId) =>
    14 * alertBandWidth + archiveId % alertBandWidth;

/// Action ids are `outcome:<verdict wire>`; the archive travels in the payload.
const String outcomeActionIdPrefix = 'outcome:';

/// `outcome:<archiveId>:<server>` — see [taggedPayload] for why the server.
String outcomePayload(int archiveId, String serverId) =>
    taggedPayload('outcome', [archiveId], serverId: serverId);

/// The archive and server an outcome notification is about, or null for any
/// other payload — including one written by a version that formatted it
/// differently.
({int archiveId, String server})? parseOutcomePayload(String? payload) {
  final tagged = parseTaggedPayload(payload, 'outcome', fieldCount: 1);
  if (tagged == null) return null;
  final id = int.tryParse(tagged.fields.single);
  return id != null && id > 0 ? (archiveId: id, server: tagged.server) : null;
}

/// The verdict an action id names, or null for any other action.
PrintVerdict? outcomeActionVerdict(String? actionId) =>
    actionId == null || !actionId.startsWith(outcomeActionIdPrefix)
    ? null
    : PrintVerdict.fromWire(actionId.substring(outcomeActionIdPrefix.length));

/// Puts the outcome buttons on a notification already asking, answering
/// whether it did; see `FinishPhotoNotifier.addOutcome`.
typedef AddOutcomeToFinished =
    Future<bool> Function({
      required int archiveId,
      required int printerId,
      required String payload,
      required List<NotificationAction> actions,
    });

/// Asks once per request the server sends: on the print-finished alert when
/// it is still on screen ([addToFinished]), otherwise with a notification of
/// its own — swiped away, switched off, or never posted. Good and Reject
/// answer from the notification itself; a tap on its body opens the sheet,
/// where a reject can be given a cause and a reprint.
StreamSubscription<WsPrintConfirmRequest> listenForOutcomeRequests(
  Stream<WsPrintConfirmRequest> requests, {
  required NotificationService notifications,
  required NotificationPrefs prefs,
  required String serverId,
  AddOutcomeToFinished? addToFinished,
  AppLocalizations Function() l10n = systemAppLocalizations,
}) => requests.listen((request) {
  if (!prefs.isOn(NotifEvent.outcomeRequest)) {
    NotifProbe.suppressed(
      prefs.alertsEnabled ? NotifSkip.typeOff : NotifSkip.alertsOff,
      printerId: request.printerId,
      event: NotifEvent.outcomeRequest,
    );
    return;
  }
  unawaited(_ask(request, notifications, serverId, addToFinished, l10n()));
});

Future<void> _ask(
  WsPrintConfirmRequest request,
  NotificationService notifications,
  String serverId,
  AddOutcomeToFinished? addToFinished,
  AppLocalizations l,
) async {
  final payload = outcomePayload(request.archiveId, serverId);
  final actions = [
    for (final verdict in PrintVerdict.values)
      NotificationAction(
        id: '$outcomeActionIdPrefix${verdict.wire}',
        title: switch (verdict) {
          PrintVerdict.good => l.outcomeGood,
          PrintVerdict.reject => l.outcomeReject,
        },
        // Kept until the answer has landed: the server asks once, so a tap
        // that failed must leave something to tap again.
        dismisses: false,
      ),
  ];
  final added =
      await addToFinished?.call(
        archiveId: request.archiveId,
        printerId: request.printerId,
        payload: payload,
        actions: actions,
      ) ??
      false;
  if (added) return;
  final name = request.printName;
  await notifications.showAlert(
    event: NotifEvent.outcomeRequest,
    printerId: request.printerId,
    id: outcomeAlertId(request.archiveId),
    title: name == null || name.isEmpty
        ? l.outcomeTitle
        : l.outcomeNotifTitle(name),
    body: l.outcomeNotifBody,
    payload: payload,
    actions: actions,
  );
}

/// Takes away whatever still asks about [archiveId] once it has been answered
/// in the app: the notification of its own, and the print-finished alert the
/// buttons were put on ([memory]). Best-effort: a platform without the plugin
/// (tests) or a notification long gone is nothing to report.
Future<void> cancelOutcomeAlert(
  int archiveId, {
  required FinishAlertMemory memory,
}) async {
  final plugin = FlutterLocalNotificationsPlugin();
  final slot = memory.alertSlot;
  try {
    await plugin.cancel(id: alertIdIn(slot, outcomeAlertId(archiveId)));
  } on Object {
    // Nothing on screen to take away.
  }
  try {
    for (final alert in await memory.entries()) {
      if (parseOutcomePayload(alert.payload)?.archiveId != archiveId) continue;
      // Forgotten before the cancel: a photo landing later must find no
      // entry to bring the answered notification back with.
      await memory.forget(alert.printerId);
      await plugin.cancel(id: alertIdIn(slot, alert.id));
    }
  } on Object {
    // Nothing on screen to take away.
  }
}
