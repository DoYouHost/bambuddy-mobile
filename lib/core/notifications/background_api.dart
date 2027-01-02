import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:app_gateway/app_gateway.dart';
import 'package:app_server/app_server.dart' show NetworkSource;
import 'package:shared_preferences/shared_preferences.dart';

import '../../data/archive_repository.dart';
import '../../data/maintenance_repository.dart';
import '../../data/printer_commands_repository.dart';
import '../api/api_client.dart';
import '../api/server_identity_store.dart';
import '../api/tls_overrides.dart';
import '../api/api_exceptions.dart';
import 'package:app_diagnostics/app_diagnostics.dart';
import '../diagnostics/notif_probe.dart';
import '../auth/auth_service.dart';
import '../auth/credentials_store.dart';
import '../network/server_address.dart';
import '../settings/home_networks.dart';
import '../settings/server_profile.dart';
import '../settings/settings_repository.dart';
import 'edge_session_alert.dart';
import 'finish_alert_memory.dart';
import 'hms_actions.dart';
import 'hms_stop_request.dart';
import 'launch_relay.dart';
import 'outcome_alert.dart';
import '../diagnostics/diagnostics_wiring.dart';

/// A payload that names things on the server: `<kind>:<field>:…:<server id>`.
/// The server, because a notification outlives a switch to another one, where the
/// same row id is somebody else's. The one place the tag is appended, so a new kind of payload cannot forget it.
/// A field must not contain the separator; the ones in use are numbers, hex and a
/// bare `subtask_id`.
String taggedPayload(
  String kind,
  Iterable<Object> fields, {
  required String serverId,
}) => [kind, ...fields, serverId].join(':');

/// The fields and the server tag of a [kind] payload that has exactly
/// [fieldCount] fields and a tag, or null for anything else: another kind, a
/// shape an older build wrote, an empty tag. What a field means is for the
/// caller to check.
({List<String> fields, String server})? parseTaggedPayload(
  String? payload,
  String kind, {
  required int fieldCount,
}) {
  if (payload == null || !payload.startsWith('$kind:')) return null;
  final parts = payload.split(':');
  if (parts.length != fieldCount + 2 || parts.last.isEmpty) return null;
  return (fields: parts.sublist(1, parts.length - 1), server: parts.last);
}

/// Action ID for "Mark Done" in maintenance notifications; the items to reset
/// travel in the payload ([maintenancePayload]).
const String maintenancePerformActionId = 'maint_perform';

/// Action IDs on an HMS alert are `hms:<HMSAction>`; the fault they apply to
/// travels in the payload, since Android hands back only these two strings.
const String hmsActionIdPrefix = 'hms:';

/// Payload of an HMS alert: `hms:<printerId>:<full_code>:<job_id>:<server>`.
/// The job id is a bare `subtask_id`, the full code and the server id are
/// hex, so none can contain the separator.
String hmsPayload({
  required int printerId,
  required String fullCode,
  required String serverId,
  String? jobId,
}) => taggedPayload('hms', [
  printerId,
  fullCode,
  jobId ?? '',
], serverId: serverId);

/// The fault an HMS notification action refers to, or null when the payload is
/// not one — including the four-part form builds before the server tag wrote:
/// such a notification cannot say which server's printer it means, and a
/// resume sent to the wrong one is worse than a button that does nothing.
({int printerId, String fullCode, String? jobId, String server})?
parseHmsPayload(String? payload) {
  final tagged = parseTaggedPayload(payload, 'hms', fieldCount: 3);
  if (tagged == null) return null;
  final [id, fullCode, jobId] = tagged.fields;
  final printerId = int.tryParse(id);
  if (printerId == null || fullCode.isEmpty) return null;
  return (
    printerId: printerId,
    fullCode: fullCode,
    jobId: jobId.isEmpty ? null : jobId,
    server: tagged.server,
  );
}

/// Payload of a maintenance alert: `maint:<id,id,…>:<server>`. Item ids are
/// autoincrement rows, so the server id is what keeps "Mark Done" from
/// resetting another server's counter.
String maintenancePayload(Iterable<int> itemIds, {required String serverId}) =>
    taggedPayload('maint', [itemIds.join(',')], serverId: serverId);

/// The items a maintenance payload names. `server` is null for the bare id
/// list builds before the server tag wrote: such an alert is still on screen
/// after the update, and its button keeps working as it did.
({List<int> itemIds, String? server}) parseMaintenancePayload(String? payload) {
  const none = (itemIds: <int>[], server: null);
  if (payload == null || payload.isEmpty) return none;
  var list = payload;
  String? server;
  if (payload.startsWith('maint:')) {
    final tagged = parseTaggedPayload(payload, 'maint', fieldCount: 1);
    if (tagged == null) return none;
    list = tagged.fields.single;
    server = tagged.server;
  }
  final ids = <int>[];
  for (final part in list.split(',')) {
    final id = int.tryParse(part.trim());
    if (id != null) ids.add(id);
  }
  return (itemIds: ids, server: server);
}

/// The [AuthService] the isolates without Riverpod build; both leave the same mark in
/// prefs when a rejection is noticed (docs/10-notification-delivery.md, "Button taps").
AuthService backgroundAuthService(
  SharedPreferences prefs,
  CredentialsVault credentials,
) => AuthService(
  bareDio: createBareDio(),
  credentials: credentials,
  onSignInRequired: (serverId, reason) => SettingsRepository(
    prefs,
  ).saveSignInRequired(true, reason: reason, serverId: serverId),
  isSaved: (serverId) async =>
      (await SettingsRepository(prefs).reloaded()).loadServer(serverId) != null,
);

/// Builds an authenticated [ApiClient] without Riverpod, mirroring
/// `apiClientProvider`; `null` if no server profile is configured. A caller that also
/// opens a socket or a token refresher passes its own [credentials] and [auth]: silent
/// re-login is single-flight per [AuthService].
///
/// It chooses between the server's addresses as the app does, and the first request
/// waits for that choice. An isolate that outlives its one job disposes of the
/// client's `selector`.
///
/// For [visit], a saved server that need not be the selected one. What that is reached
/// with is in force until `presentAlso(visit.owner, const {})`; the selected server's
/// stays.
Future<ApiClient?> buildBackgroundApiClient(
  SharedPreferences prefs, {
  ({String serverId, Object owner})? visit,
  CredentialsVault? credentials,
  AuthService? auth,
  HomeNetworks networks = const PrefsHomeNetworks(),
  NetworkSource network = const PhoneNetwork(),
}) async {
  // Both or neither: an [auth] given without its store would re-login through
  // one store while the client read tokens from another.
  assert(
    (credentials == null) == (auth == null),
    'pass credentials and auth together',
  );
  final settings = SettingsRepository(prefs);
  // Every isolate without Riverpod builds its client here before its first
  // request, which is when Dio creates its `HttpClient`.
  final selected = settings.loadProfile();
  final away = visit != null && visit.serverId != selected?.id;
  final profile = away ? settings.loadServer(visit.serverId) : selected;
  // For a visit too: an isolate used again may hold the selected server's identity
  // at an address that is another one's by now.
  final access = await openServerAccess(settings, networks: networks);
  final homeNetworks = !away
      ? access.homeNetworks
      : profile == null
      ? const <String>[]
      : await openOtherServerAccess(
          settings,
          profile,
          owner: visit.owner,
          networks: networks,
        );
  // An isolate that cannot post still leaves the mark the banner reads; one
  // that can has set its own listener already.
  if (GatewaySessionSignal.listener == null) {
    EdgeSessionAlert(settings: SettingsRepository.opened).listen();
  }
  if (profile == null) return null;
  final creds = credentials ?? settings.credentials;
  final reLogin = auth ?? backgroundAuthService(prefs, creds);
  final selector = startAddressSelector(
    profile,
    homeNetworks,
    network: network,
  );
  return ApiClient(
    profile: profile,
    credentials: creds,
    selector: selector,
    inUse: () => !away,
    refreshAuth: profile.authMode == AuthMode.jwt
        ? () async => reLogin.silentReLogin(
            await selector.settledUrl(),
            serverId: profile.id,
          )
        : null,
  );
}

/// Entry point for the notification callback isolate (app may be closed).
/// Must be top-level and marked with `@pragma('vm:entry-point')` —
/// the plugin launches it in a separate Dart engine.
@pragma('vm:entry-point')
void maintenanceNotificationBackgroundHandler(NotificationResponse response) {
  handleNotificationAction(response);
}

/// The server of an alert whose tap opens the app and nothing in it. Null for one
/// an older build posted, which names none: the app then opens as it is.
String? _serverOf(String? payload) =>
    parseHmsPayload(payload)?.server ??
    parseMaintenancePayload(payload).server ??
    parseTaggedPayload(payload, 'printer', fieldCount: 1)?.server ??
    parseTaggedPayload(payload, 'edge_session', fieldCount: 0)?.server ??
    parseTaggedPayload(payload, 'filament_wait', fieldCount: 0)?.server;

/// Every notification-button tap arrives here, from whichever isolate the
/// plugin happens to deliver it in. Each handler recognises its own action ids
/// and ignores the rest.
Future<void> handleNotificationAction(NotificationResponse response) async {
  if (response.notificationResponseType ==
      NotificationResponseType.selectedNotification) {
    final server = _serverOf(response.payload);
    if (server != null) await _openServer(server);
  }
  await handleMaintenanceAction(response);
  await handleHmsAction(response);
  await handleOutcomeAction(response);
}

/// Good or Reject tapped on an outcome question, or the notification itself. The
/// body opens the app; the two buttons record the verdict from here (a reject without
/// a cause) and take the notification away once the answer landed or no retry can land
/// it (docs/10-notification-delivery.md, "Button taps").
Future<void> handleOutcomeAction(NotificationResponse response) async {
  final target = parseOutcomePayload(response.payload);
  if (target == null) return;
  final actionId = response.actionId;
  final verdict = outcomeActionVerdict(actionId);
  if (verdict == null || actionId == null) {
    if (response.notificationResponseType ==
            NotificationResponseType.selectedNotification &&
        await _openServer(target.server)) {
      outcomePrompts.post(target.archiveId);
    }
    return;
  }

  await _runAction(
    actionId,
    items: 1,
    failedItems: 1,
    server: target.server,
    onServerGone: () => _dismiss(response.id, target.archiveId, target.server),
    run: (prefs, api) async {
      final bool applied;
      try {
        applied = (await ArchiveRepository(
          api.dio,
        ).setVerdict(target.archiveId, verdict)).applied;
      } on AppApiException catch (error) {
        // On the record before the dismissal's awaits, which the engine may
        // not outlive. Only a refusal makes the button pointless.
        NotifProbe.actionFailed(error, items: 1);
        if (_isRefusal(error)) {
          await _dismiss(response.id, target.archiveId, target.server);
        }
        return;
      }
      // A server older than the feature answers 200 and keeps nothing; the
      // tap did not do what the button said, and no second tap will.
      if (!applied) {
        NotifProbe.actionFailed(const VerdictNotStored(), items: 1);
      }
      await _dismiss(response.id, target.archiveId, target.server);
    },
  );
}

/// One button tap, run in whichever isolate the plugin delivered it to: recording
/// first, client from preferences re-read off disk, every failure recorded rather than
/// thrown. [failedItems] is what the failure record says was still pending; null where
/// [run] records its items one by one (docs/10-notification-delivery.md, "Button taps").
///
/// It goes to [server], selected or not; null is an old payload that does not say, and
/// the selected one. [onServerGone] is for one that is no longer saved.
Future<void> _runAction(
  String actionId, {
  required int items,
  int? failedItems,
  required String? server,
  required Future<void> Function() onServerGone,
  required Future<void> Function(SharedPreferences prefs, ApiClient api) run,
}) async {
  BackgroundRecording? recording;
  ApiClient? api;
  final visit = Object();
  try {
    recording = await startActionRecording();
    NotifProbe.action(id: actionId, items: items);
    final prefs = await SharedPreferences.getInstance();
    await prefs.reload();
    if (server != null &&
        SettingsRepository(prefs).loadServer(server) == null) {
      NotifProbe.actionFailed(const ServerChanged(), items: items);
      await onServerGone();
      return;
    }
    api = await buildBackgroundApiClient(
      prefs,
      visit: server == null ? null : (serverId: server, owner: visit),
    );
    if (api == null) {
      NotifProbe.noClient();
      return;
    }
    await run(prefs, api);
  } on Object catch (error) {
    NotifProbe.actionFailed(error, items: failedItems);
  } finally {
    api?.selector?.dispose();
    presentAlso(visit, const {});
    // Best effort: the plugin's entry point cannot await this handler (its
    // signature returns void), so the engine may go away first. It costs at
    // most the last line — every one before it was flushed as it was written.
    await recording?.stop();
  }
}

/// A notification gone already is not a failed action: the command it
/// carried went out.
Future<void> _cancel(int? id) async {
  if (id == null) return;
  try {
    await FlutterLocalNotificationsPlugin().cancel(id: id);
  } on Object {
    // Gone already, or no plugin to ask.
  }
}

/// Whether the app now shows the server a payload's [tag] names: another saved one is
/// selected first, where there is an app to do that.
Future<bool> _openServer(String tag) async {
  try {
    final settings = await SettingsRepository.opened();
    if (settings.loadServer(tag) == null) return false;
    // Asked even when it is the selected one: storage moves before the screens do.
    final open = openServer;
    return open == null ? settings.loadProfile()?.id == tag : await open(tag);
  } on Object {
    return false;
  }
}

/// The server answered and said no; asking again would get the same answer.
/// A 5xx is not one — a proxy's 502 can arrive after the server stored it.
bool _isRefusal(AppApiException error) =>
    error.code == AppErrorCode.forbidden ||
    (error is ApiException && (error.statusCode ?? 500) < 500);

/// Takes the tapped notification away, and with it the memory entry that
/// would let a photo landing later bring an answered alert back.
Future<void> _dismiss(int? id, int archiveId, String serverId) async {
  try {
    await cancelOutcomeAlert(
      archiveId,
      memory: FinishAlertMemory(
        await SharedPreferences.getInstance(),
        serverId: serverId,
      ),
    );
    if (id != null) await FlutterLocalNotificationsPlugin().cancel(id: id);
  } on Object {
    // Gone already, or no plugin to ask.
  }
}

/// The server answered a verdict with a row that does not carry it. Only its
/// class name reaches the log.
class VerdictNotStored implements Exception {
  const VerdictNotStored();
}

/// A notification button tapped after the server whose printer or print it names was
/// removed from the app.
class ServerChanged implements Exception {
  const ServerChanged();
}

/// Runs the remediation action the user tapped on an HMS alert. Stopping a print
/// never runs from here: it brings the app up to confirm, parked in
/// [hmsStopRequests] (docs/10-notification-delivery.md, "Button taps").
Future<void> handleHmsAction(NotificationResponse response) async {
  final actionId = response.actionId;
  if (actionId == null || !actionId.startsWith(hmsActionIdPrefix)) return;
  final action = actionId.substring(hmsActionIdPrefix.length);
  final fault = parseHmsPayload(response.payload);
  if (fault == null) return;
  if (action == hmsStopAction) {
    // The shell confirms and sends the stop to whichever server the app is on.
    if (!await _openServer(fault.server)) {
      NotifProbe.actionFailed(const ServerChanged(), items: 1);
      // The fault still stands on a server that is saved.
      final settings = await SettingsRepository.opened();
      if (settings.loadServer(fault.server) == null) await _cancel(response.id);
      return;
    }
    hmsStopRequests.post(
      HmsStopRequest(
        printerId: fault.printerId,
        fullCode: fault.fullCode,
        jobId: fault.jobId,
      ),
    );
    return;
  }

  // From the user's side a failure here is "I pressed Resume and the printer
  // stayed paused" — a 502 too: the command went out, the printer never
  // answered.
  await _runAction(
    actionId,
    items: 1,
    failedItems: 1,
    server: fault.server,
    onServerGone: () => _cancel(response.id),
    run: (prefs, api) async {
      await PrinterCommandsRepository(api.dio).executeHmsAction(
        fault.printerId,
        printError: fault.fullCode,
        action: action,
        jobId: fault.jobId,
      );
      await _cancel(response.id);
    },
  );
}

/// Handles tapping "Mark Done" on a maintenance notification, from the plugin's
/// callback isolate: rebuilds everything, resets the item counter, re-arms the dedup
/// set, dismisses. Errors are swallowed (docs/10-notification-delivery.md, "Button taps").
Future<void> handleMaintenanceAction(NotificationResponse response) async {
  if (response.actionId != maintenancePerformActionId) return;
  final (:itemIds, :server) = parseMaintenancePayload(response.payload);
  if (itemIds.isEmpty) return;

  await _runAction(
    maintenancePerformActionId,
    items: itemIds.length,
    server: server,
    onServerGone: () => _cancel(response.id),
    run: (prefs, api) async {
      // The server these resets go to; the profile can change while they run.
      final serverId =
          server ?? SettingsRepository(prefs).loadProfile()?.id ?? '';
      final repo = MaintenanceRepository(api.dio);
      var anyPerformed = false;
      for (final id in itemIds) {
        try {
          await repo.perform(id);
          anyPerformed = true;
        } on Object catch (error) {
          // The request itself is in the HTTP lane; this says the counter the
          // user tapped was not reset.
          NotifProbe.actionFailed(error, items: 1);
        }
      }
      // Read-modify-write on a set the service isolate also writes.
      final settings = await SettingsRepository(prefs).reloaded();
      // Failed resets are re-armed too: being *in* this set suppresses the
      // alert, and the button already took the notification away
      // (`cancelNotification: true`), so a re-alert is the only way the user
      // learns the counter never reset.
      final notified = settings.loadNotifiedMaintenanceDueIds(
        serverId: serverId,
      )..removeAll(itemIds);
      await settings.saveNotifiedMaintenanceDueIds(
        notified,
        serverId: serverId,
      );
      // Signal to UI: server state changed outside the app.
      // Maintenance screen will fetch fresh data on return instead of polling.
      if (anyPerformed) {
        await settings.setMaintenanceDirty(true, serverId: serverId);
      }
      await _cancel(response.id);
    },
  );
}
