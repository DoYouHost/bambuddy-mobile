import 'dart:async';

import 'package:app_news_ui/app_news_ui.dart' show openNewsClient;
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart' show visibleForTesting;
import 'package:flutter/services.dart';
import 'package:flutter_foreground_task/flutter_foreground_task.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:watch_connectivity/watch_connectivity.dart';

import 'package:app_util/app_util.dart';
import '../../data/maintenance_repository.dart';
import '../../data/queue_repository.dart';
import '../../data/server_settings_repository.dart';
import '../../features/dashboard/ws_providers.dart' show wsUrlFor;
import '../../features/notifications/filament_wait_monitor.dart';
import '../../features/notifications/maintenance_monitor.dart';
import '../../features/notifications/print_monitor.dart';
import 'low_stock_feed.dart';
import 'alarm_ringer.dart';
import 'printer_locations.dart';
import '../../data/printers_repository.dart';
import 'background_api.dart';
import 'background_sync.dart';
import 'finish_alert_memory.dart';
import 'finish_photo_image.dart';
import 'finish_photo_notifier.dart';
import 'hms_catalog.dart';
import 'notification_prefs.dart';
import 'billing_alert.dart';
import 'outcome_alert.dart';
import '../../data/archive_repository.dart';
import '../app_context.dart';
import '../api/api_exceptions.dart';
import '../api/gateway_check.dart';
import '../models/printer.dart';
import '../models/printer_provider.dart';
import '../../l10n/app_localizations.dart';
import '../api/api_client.dart';
import '../api/media_auth.dart';
import '../api/ws_client.dart';
import '../api/ws_messages.dart';
import '../api/cached_token_service.dart';
import '../auth/auth_headers.dart';
import '../auth/auth_service.dart';
import '../auth/credentials_store.dart';
import '../auth/token_refresher.dart';
import 'package:app_diagnostics/app_diagnostics.dart';
import '../diagnostics/notif_probe.dart';
import '../diagnostics/session_facts.dart';
import '../demo/demo_ws.dart';
import '../format/datetime_format.dart';
import '../models/printer_status.dart';
import '../models/queue_settings.dart';
import '../settings/server_profile.dart';
import '../settings/appearance_prefs.dart';
import '../settings/settings_repository.dart';
import '../theme/app_brand.dart';
import '../theme/appearance_providers.dart' show readSystemSchemes;
import 'edge_session_alert.dart';
import '../watch/wear_relay_claim.dart';
import '../watch/wear_relay_handler.dart';
import '../widget/widget_cover_cache.dart';
import '../widget/widget_publisher.dart';
import 'notification_service.dart';
import '../demo/demo_backend.dart';
import '../news/news_background_refresh.dart';
import '../news/news_config.dart';
import '../diagnostics/diagnostics_wiring.dart';
import '../diagnostics/report_config.dart';

/// How often to poll REST for maintenance status. Operating hours only accumulate
/// during printing, so infrequent checks suffice and don't burden the server.
const Duration _maintenanceCheckInterval = Duration(minutes: 30);

/// The server announces no job that starts waiting, so the list is polled.
const Duration _filamentWaitCheckInterval = Duration(minutes: 5);

/// How often the pause warning lead time is read again, and the printer list
/// checked for deletions. An administrator can change the first on the server
/// while the service runs.
const Duration _pauseLeadRefreshInterval = Duration(minutes: 30);

/// The safety net under the inventory frames: a socket that was down for a while
/// missed them, and a spool used up by a print the server logged afterwards says
/// nothing until something asks.
const Duration _lowStockRefreshInterval = Duration(minutes: 5);

/// The printers in [known] that are not on [roster]. The socket never says a
/// printer was deleted, so the roster the server lists is the only thing that
/// can end one here (the UI isolate trims by the same list,
/// `PrinterStatusesNotifier.ingestPoll`).
Set<int> printersGone(Iterable<int> known, Set<int> roster) => {
  for (final id in known)
    if (!roster.contains(id)) id,
};

/// Entry point for the background isolate. Must be top-level and marked
/// with `@pragma('vm:entry-point')` — flutter_foreground_task launches it
/// in a separate Dart engine, so tree-shaking can't remove it.
@pragma('vm:entry-point')
void startCallback() {
  FlutterForegroundTask.setTaskHandler(PrintMonitorTaskHandler());
}

/// The brain of background monitoring: lives in the foreground service isolate,
/// independent from the UI (survives activity swiping from recents). Rebuilds
/// everything from scratch here: profile from SharedPreferences, secrets from Keystore,
/// own [WsClient] and [PrintMonitor]. Shares no memory or providers with the UI isolate.
class PrintMonitorTaskHandler extends TaskHandler {
  /// [serverRefreshEvery] is for tests: the real interval is half an hour.
  PrintMonitorTaskHandler({
    this.serverRefreshEvery = _pauseLeadRefreshInterval,
    this.lowStockRefreshEvery = _lowStockRefreshInterval,
  });

  /// How often the server's pause warning lead time and printer list are read.
  final Duration serverRefreshEvery;

  /// How often the spool inventory is read while a printer prints, on top of the
  /// socket frames that announce a change. [lowStockRefreshEvery] is for tests.
  final Duration lowStockRefreshEvery;

  WsClient? _ws;
  StreamSubscription<WsPrinterStatus>? _sub;
  StreamSubscription<WsPlateNotEmpty>? _plateSub;
  StreamSubscription<WsPlateCheckFailed>? _plateFailedSub;
  StreamSubscription<WsPrintConfirmRequest>? _outcomeSub;
  StreamSubscription<WsBillingAlert>? _billingSub;
  PrintMonitor? _monitor;
  FinishPhotoNotifier? _finishPhoto;
  FgsNotificationService? _fgs;
  MaintenanceMonitor? _maintenance;
  Timer? _maintenanceTimer;
  Timer? _filamentWaitTimer;
  FilamentWaitMonitor? _filamentWait;

  /// How many minutes before a slicer pause the monitor warns: the server's
  /// `pause_warning_minutes`, read at start and again every
  /// [_pauseLeadRefreshInterval], and the server's own default until it answers.
  var _pauseLeadMinutes = QueueSetting.pauseWarningMinutes.serverDefault;
  Timer? _pauseLeadTimer;
  Timer? _lowStockTimer;
  NewsBackgroundRefresh? _news;
  LowStockFeed? _lowStockFeed;

  /// The service's feed, for the teardown test.
  @visibleForTesting
  LowStockFeed? get lowStockFeed => _lowStockFeed;
  StreamSubscription<WsInventoryChanged>? _inventorySub;
  StreamSubscription<WsConnectionState>? _lowStockConnSub;

  /// Publishes the current statuses to the widgets. Set once the socket is
  /// wired and cleared in [onDestroy], which is also what tells a roster check
  /// still waiting on the server that the service is gone.
  void Function()? _publishWidgets;
  Timer? _coverRetryTimer;

  /// Set once the service is winding down.
  bool _ended = false;
  ProactiveTokenRefresher? _tokenRefresher;
  final Map<int, PrinterStatus> _statuses = {};

  /// Each listed printer's firmware, which its status frames do not say.
  final Map<int, PrinterProvider> _providers = {};

  @visibleForTesting
  Map<int, PrinterProvider> get providers => _providers;
  // Watch relay (plan 05 M-R4): while the app is backgrounded/swiped away this
  // isolate is the phone-side responder. Raw WS frames are cached so getFleet
  // answers from memory (server JSON pass-through) instead of a REST fan-out.
  WearRelayHandler? _wearRelay;
  StreamSubscription<WsConnectionState>? _connSub;
  final Map<int, Map<String, dynamic>> _rawStatuses = {};
  var _wsUp = false;
  // HMS catalog + cover fetch path for widget (separate from UI isolate).
  HmsCatalog? _hmsCatalog;
  MediaAuthService? _mediaAuth;
  Dio? _coverDio;
  // This isolate's diagnostic stream, when the user is recording a bug report.
  // Null the rest of the time, which is why every use of it is `?.`.
  BackgroundRecording? _recording;

  @override
  Future<void> onStart(DateTime timestamp, TaskStarter starter) async {
    final SharedPreferences prefs;
    final SettingsRepository settings;
    final ServerProfile? profile;
    try {
      prefs = await SharedPreferences.getInstance();
      settings = SettingsRepository(prefs);
      profile = settings.loadProfile();
    } on Object {
      // Was outside any guard: a throw from the preferences channel or from a
      // corrupt profile left the service running with nothing behind it, because
      // the plugin reports success even when the Dart side of `onStart` throws.
      await FlutterForegroundTask.stopService();
      return;
    }

    // This engine hosts no view, so nobody ever told it what the 12/24-hour
    // switch says and `DateTimeFormats.system()` would spell every ETA in AM/PM.
    // The UI writes the switch down for exactly this read.
    DateTimeFormats.rememberSystemClock(settings.loadUse24HourClock());

    // Same read, same reason: this isolate runs its own copy of the demo, and
    // starting it at the default would draw a notification for one printer
    // while the dashboard shows three.
    DemoBackend.printingPrinters = settings.loadDemoPrintingCount();

    // Before `_startMonitoring`, so the token mint and the WebSocket handshake —
    // the two things a report about background notifications most often turns out
    // to be — are inside the recording. Cannot throw and cannot block for long by
    // construction; null when no recording is running, which is the normal case.
    _recording = await DiagnosticRecorder.startBackground(
      sessions: settings.diagnosticsSessions,
      redactor: bambuddyRedactor,
      sessionLimit: recordingLimit,
      stream: LogStream.fgs,
      listeners: const [WsSessionListener()],
      // The header comes off disk, but the secrets cannot: an empty redactor would
      // let the user's own hostname through in the first socket error.
      loadSecrets: () => sessionSecrets(
        profile: profile,
        credentials: SecureCredentialsStore(),
      ),
    );
    _recording?.store.add(
      LogSource.fgs,
      'start',
      fields: {
        // `developer` = the app asked for it (going into the background);
        // `system` = Android restarted us after a swipe or a kill. Until now this
        // argument was unused, and it is the only thing that tells the two apart.
        'starter': starter.name,
        'bg_enabled': settings.loadBgMonitoringEnabled(),
        // Which clock the ETAs in this run are spelled on, resolved the same way
        // they are — a report about a time reading otherwise cannot say whether
        // the setting or the formatting was at fault.
        'clock_24h': DateTimeFormats.system().use24Hour,
      },
    );

    if (profile == null) {
      // Nothing to monitor (e.g. profile cleared while backgrounded) — don't
      // leave an idle FGS + "monitoring active" notification running.
      // Recorded before the stop, with nothing awaited in between: `onDestroy` is
      // delivered on the same channel without waiting for us to return, and a
      // closed sink drops whatever comes after it.
      _recording?.store.add(LogSource.fgs, 'no_profile', lvl: LogLevel.warn);
      await FlutterForegroundTask.stopService();
      return;
    }

    try {
      await _startMonitoring(prefs, profile);
    } catch (error) {
      // A failure anywhere here (keystore access on some OEMs, Dio/client
      // construction, HMS catalog load, ...) would otherwise abort startup
      // right before `ws.start()` while the FGS notification still claims
      // "monitoring active" — the worst failure mode for this feature: it
      // looks fine but nothing is actually watched. Stop the service instead
      // so the lie isn't left running silently. The exception used to be
      // discarded here, which made that failure unreportable.
      _recording?.store.add(
        LogSource.fgs,
        'start_failed',
        lvl: LogLevel.error,
        fields: {'type': error.runtimeType.toString()},
      );
      await FlutterForegroundTask.stopService();
    }
  }

  Future<void> _startMonitoring(
    SharedPreferences prefs,
    ServerProfile profile,
  ) async {
    final l10n = systemAppLocalizations();
    final alerts = LocalNotificationService();
    // Awaited: the cascade that used to stand here dropped the future, so the
    // channel could still be uncreated when the first alert fired (the immediate
    // maintenance check is the shortest path to that), and a failed init was an
    // unobservable rejection — every alert would fail while the service kept
    // claiming it monitors. Both failure modes are silent, which is exactly what
    // the diagnostic log exists to remove.
    try {
      await alerts.init();
    } on Object catch (error) {
      NotifProbe.initFailed(error);
    }
    final fgs = FgsNotificationService(alerts, l10n);
    _fgs = fgs;
    // What the monitors talk to: the decorator records every alert handed to the
    // platform. Outside `FgsNotificationService`, not inside it — the ongoing
    // notification there does not delegate to [alerts], so a decorator underneath
    // would never see it. `_fgs` itself stays raw for [repost].
    // Wrapped so a print-ended alert leaves a record the finish photo can find
    // its way back to — including from the UI isolate, after this one is gone.
    final notify = RememberingNotifications(
      LoggingNotifications(fgs),
      FinishAlertMemory(prefs),
    );
    // The session can end while nobody has the app open: this is the isolate
    // that finds out, and the only one that can say so.
    EdgeSessionAlert(
      settings: SettingsRepository.opened,
      notifications: notify,
      l10n: () => l10n,
    ).listen();
    // Load HMS catalog once (assets work in background isolate too).
    final catalog = HmsCatalog();
    await catalog.load(systemLocale());
    _hmsCatalog = catalog;
    // One store for this isolate: the REST client, the media credential, the
    // socket and the proactive refresh all read the same keystore, and two
    // instances would be two independent reads of it.
    final creds = SecureCredentialsStore();
    // One re-login for all of them too. The REST client used to build its own,
    // so a 401 on a maintenance poll and the socket's rejected handshake could
    // each log in at once — against the server's failed-attempt budget.
    final auth = backgroundAuthService(prefs, creds);
    // Single authenticated client for this isolate's session — shared by the
    // cover-token mint, the maintenance repo, and the WS handshake token
    // below, instead of each independently rebuilding Dio + interceptors.
    final api = await buildBackgroundApiClient(
      prefs,
      credentials: creds,
      auth: auth,
    );
    // Print cover fetch for the widget: media credential resolved with the
    // authenticated Dio, image fetched with bare Dio carrying it explicitly.
    _mediaAuth = api == null
        ? null
        : MediaAuthService.forIsolate(
            dio: api.dio,
            authMode: profile.authMode,
            credentials: creds,
          );
    _coverDio = createBareDio();
    // Load notification preferences once at startup; UI changes take effect
    // on the next background entry (service restarts from scratch then).
    final notifPrefs = SettingsRepository(prefs).loadNotificationPrefs();

    // Maintenance: REST monitor (if enabled) + reminder after print.
    // Set up before [PrintMonitor] to wire the `onPrintEnded` callback.
    _setUpMaintenance(api, notify, prefs, notifPrefs, profile.baseUrl);
    _setUpPauseLead(api);
    _setUpFilamentWait(api, notify, prefs, notifPrefs, profile.baseUrl);
    if (!profile.isDemo) _setUpNews();

    // Fetched here only when a location is excluded; the 30-minute tick in
    // [_setUpPauseLead] fetches it as well, to find deleted printers.
    final alarm = notifPrefs.alarm;
    final locations =
        alarm.enabled && alarm.excludedLocations.isNotEmpty && api != null
        ? PrinterLocations(PrintersRepository(api.dio).fetchPrinters)
        : null;
    if (locations != null) unawaited(locations.load());

    // The alarm rings from this engine, so its stops are logged here while it lives.
    AlarmRinger.recordReports();
    _monitor = PrintMonitor(
      notify,
      serverUrl: profile.baseUrl,
      prefs: notifPrefs,
      hmsDescribe: catalog.describe,
      pauseLeadMinutes: () => _pauseLeadMinutes,
      alarm: const AlarmRinger(),
      alarmLocationOf: locations?.of,
      providerOf: (id) => _providers[id],
      // `catchError`, because a throw inside the reminder used to become an
      // uncaught error in this isolate with nothing to show for it: the repo lets
      // auth failures out on purpose and nobody is awaiting this.
      onPrintEnded: (printerId) => unawaited(
        _maintenance?.remindOnPrintEnd(printerId).catchError((Object error) {
              NotifProbe.suppressed(
                NotifSkip.fetchFailed,
                printerId: printerId,
                event: NotifEvent.maintenanceDue,
                fields: {'cause': error.runtimeType.toString()},
              );
            }) ??
            Future.value(),
      ),
    );

    // WS handshake token (new server, GHSA-r2qv) minted with authenticated Dio;
    // null when the server lacks the endpoint → header-only fallback.
    final wsToken = api != null ? WsTokenService(api.dio) : null;
    final ws = profile.isDemo
        // Demo: fake connection fed from DemoBackend (its time-based print
        // simulation keeps this isolate consistent with the UI isolate).
        ? WsClient(
            url: wsUrlFor(profile.baseUrl),
            authHeaders: () async => const {},
            connect: demoWsConnector,
          )
        : WsClient(
            url: wsUrlFor(profile.baseUrl),
            authHeaders: () => authHeaders(profile.authMode, creds),
            queryToken: wsToken?.token,
            invalidateQueryToken: wsToken?.invalidate,
            whoAnswered: (presented) => whoAnswered(profile.baseUrl, presented),
            // Without this a handshake rejected for a lapsed JWT has nothing to
            // recover with, and the socket retries the expired token for as long
            // as the service lives. Only JWT can re-mint: an API key is static
            // and a server without auth never rejects.
            refreshAuth: profile.authMode == AuthMode.jwt
                ? () async => await auth.silentReLogin(profile.baseUrl) != null
                : null,
          );
    _ws = ws;
    void publishWidgets() {
      // Frames still come while the service winds down, and the app has the
      // widgets by then.
      if (_ended) return;
      // Also feed the native home screen widget — background isolate may be the only
      // live source of status when the app is closed. Errors don't break the stream.
      unawaited(
        WidgetPublisher.publish(
          Map.of(_statuses),
          l10n,
          server: profile.baseUrl,
          describeHms: _hmsCatalog?.describe,
          fetchCover: (picked) => _fetchCover(profile.baseUrl, picked),
        ).catchError((_) {}).then((_) {
          // A paused print sends no frame that would ask for its cover again.
          _coverRetryTimer?.cancel();
          if (WidgetPublisher.coverMissing && !_ended) {
            _coverRetryTimer = Timer(
              WidgetPublisher.coverRetryEvery,
              publishWidgets,
            );
          }
        }),
      );
    }

    void feed() {
      // Guard against a throw inside update (l10n / plugin call) escaping the
      // stream callback as an uncaught zone error, which would otherwise drop
      // processing of this frame's downstream effects (widget publish below).
      try {
        _monitor?.update(Map.of(_statuses));
      } on Object catch (error) {
        // Swallow-and-continue, consistent with the publish guard below — but no
        // longer in silence: this frame produced no alerts at all, and from the
        // outside that is indistinguishable from a frame that warranted none.
        _recording?.store.add(
          LogSource.fgs,
          'frame_dropped',
          lvl: LogLevel.error,
          fields: {'type': error.runtimeType.toString()},
        );
      }
      publishWidgets();
    }

    _publishWidgets = publishWidgets;
    _sub = ws.statusFrames.listen((frame) {
      final status = frame.status;
      _statuses[status.id] = status;
      _rawStatuses[status.id] = frame.raw;
      feed();
    });
    // "Plate not empty" event arrives as a separate frame (not in status) —
    // a real trigger distinct from `awaiting_plate_clear` in status.
    _plateSub = ws.plateAlerts.listen((e) {
      _monitor?.onPlateNotEmpty(e.printerId, e.printerName);
    });
    _plateFailedSub = ws.plateCheckFailures.listen((e) {
      _monitor?.onPlateCheckFailed(e.printerId, e.printerName, e.reason);
    });
    _outcomeSub = listenForOutcomeRequests(
      ws.confirmRequests,
      notifications: notify,
      prefs: notifPrefs,
      serverUrl: profile.baseUrl,
      // Late-bound: the photo notifier is built below, and only with a client.
      addToFinished:
          ({
            required archiveId,
            required printerId,
            required payload,
            required actions,
          }) =>
              _finishPhoto?.addOutcome(
                archiveId: archiveId,
                printerId: printerId,
                payload: payload,
                actions: actions,
              ) ??
              Future.value(false),
      l10n: () => l10n,
    );
    _billingSub = listenForBillingAlerts(
      ws.billingAlerts,
      notifications: notify,
      prefs: notifPrefs,
      l10n: () => l10n,
    );
    // The finish photo turns up long after the print-ended alert went out, and
    // the server only announces some of them — hence both the socket and the
    // notifier's own poll. Needs the authenticated client either way: without it
    // there is no archive to read the photo from.
    if (api != null) {
      final archives = ArchiveRepository(api.dio);
      _finishPhoto = FinishPhotoNotifier(
        updates: ws.archiveUpdates,
        fetchArchive: archives.byId,
        recentArchives: (printerId) => archives.list(
          limit: FinishPhotoNotifier.archiveLookback,
          printerId: printerId,
        ),
        fetchPicture: (archiveId, filename) =>
            _fetchFinishPhoto(profile.baseUrl, archiveId, filename),
        notifications: notify,
        memory: FinishAlertMemory(prefs),
        isEnabled: () => notifPrefs.finishPhoto,
      )..start();
    }
    ws.start();
    // After `ws.start()` on purpose: two platform reads must never sit between
    // this isolate waking up and its socket dialling. It is a state snapshot, so
    // where it lands on the timeline does not matter — and it answers the whole
    // "I got no notification" class from configuration alone, which no per-event
    // record can do for a print that started before the recording did.
    unawaited(
      NotifProbe.openSession(
        notifPrefs,
        permission: alerts.notificationsEnabled,
        channelImportance: alerts.alertsChannelImportance,
      ),
    );

    // Watch relay: this isolate answers the watch while the app UI is gone
    // (backgrounded/swiped). The UI-engine handler is stopped on pause, so at
    // most one responder listens at a time (a command answered twice would
    // execute twice — e.g. a double startNext). Live frames are served only
    // while the socket is up; after a disconnect the cache may be stale, so
    // getFleet falls back to REST statuses.
    _connSub = ws.connectionStates.listen((s) {
      _wsUp = s == WsConnectionState.connected;
    });
    _setUpLowStock(api, ws);
    _wearRelay = WearRelayHandler(
      watch: WatchConnectivity(),
      authMode: () => profile.authMode,
      dio: () => api?.dio,
      liveStatus: (id) => _wsUp ? _rawStatuses[id] : null,
      claim: WearRelayClaim(SettingsRepository(prefs)),
      plateGateAcknowledged: (id) =>
          _rawStatuses[id]?['awaiting_plate_clear'] = false,
    );
    unawaited(_wearRelay!.start());

    // Foreground service may live longer than JWT validity (e.g., multi-hour print) —
    // proactively refresh the token so WS handshake doesn't fail with 401.
    _setUpTokenRefresh(profile, creds, auth);
  }

  /// Low filament from the spool inventory, the server's rule. The monitor stays
  /// silent about it until the first answer, and keeps the phone's own rule when
  /// there is no client or the answer is a refusal.
  void _setUpLowStock(ApiClient? api, WsClient ws) {
    final monitor = _monitor;
    if (api == null || monitor == null) return;
    monitor.awaitLowStockInventory();
    final feed = _lowStockFeed = LowStockFeed.overDio(
      api.dio,
      onSlots: monitor.updateLowStock,
      onUnavailable: monitor.lowStockUnavailable,
    );
    void look() => unawaited(
      feed.refresh().catchError((Object error) {
        // Like a dropped frame: no alert came of this look, and from outside that
        // reads the same as a look that found nothing.
        _recording?.store.add(
          LogSource.fgs,
          'low_stock_failed',
          lvl: LogLevel.error,
          fields: {'type': error.runtimeType.toString()},
        );
      }),
    );
    _inventorySub = ws.inventoryChanges.listen((_) => look());
    // Whatever changed while the socket was down was not announced.
    _lowStockConnSub = ws.connectionStates
        .where((s) => s == WsConnectionState.connected)
        .listen((_) => look());
    _lowStockTimer = Timer.periodic(lowStockRefreshEvery, (_) {
      if (_statuses.values.any((s) => s.isPrinting)) look();
    });
    look();
  }

  /// The hourly look at the DoYouHost news feed; the switch is read again on every
  /// tick, because the user turns it off from the UI isolate.
  void _setUpNews() {
    _news = NewsBackgroundRefresh(
      enabled: () async => (await SettingsRepository(
        await SharedPreferences.getInstance(),
      ).reloaded()).loadNewsEnabled(),
      openClient: () => openNewsClient(newsAppId),
      onFailure: (error) => _recording?.store.add(
        LogSource.fgs,
        'news_refresh_failed',
        lvl: LogLevel.error,
        fields: {'type': error.runtimeType.toString()},
      ),
    )..start();
  }

  /// Starts proactive JWT refresh in the background isolate (JWT mode only).
  void _setUpTokenRefresh(
    ServerProfile profile,
    CredentialsStore creds,
    AuthService auth,
  ) {
    if (profile.authMode != AuthMode.jwt) return;
    final refresher = jwtTokenRefresher(
      credentials: creds,
      auth: auth,
      baseUrl: profile.baseUrl,
    );
    _tokenRefresher = refresher;
    refresher.start();
  }

  /// Builds [MaintenanceMonitor] on the shared authenticated client (if
  /// `maintenanceDue` event is enabled) and starts periodic REST polling.
  /// Dedup set stored in SharedPreferences (re-armed after perform).
  /// Reads the server's pause warning lead time now and then. Best-effort like
  /// every read of `GET /settings`: a failed one keeps the last value, and a
  /// server that does not send the key keeps the default it would use itself.
  void _setUpPauseLead(ApiClient? api) {
    if (api == null) return;
    final settings = ServerSettingsRepository(api.dio);
    Future<void> refresh() async {
      final minutes = toIntOrNull(
        (await settings.fetch())['pause_warning_minutes'],
      );
      if (minutes != null) {
        _pauseLeadMinutes = minutes.clamp(
          QueueSetting.pauseWarningMinutes.min!,
          QueueSetting.pauseWarningMinutes.max!,
        );
      }
    }

    // The same tick drops printers deleted on the server: this timer exists
    // whenever there is a client, which the maintenance one does not.
    final printers = PrintersRepository(api.dio);
    Future<void> dropRemovedPrinters() async {
      // Taken before the request: a printer added on the server while it is in
      // flight sends its first frame into [_statuses], and the list the server
      // answered with may not have had it yet.
      final known = _statuses.keys.toSet();
      final Set<int> roster;
      try {
        final listed = await printers.fetchPrinters();
        _rememberProviders(listed);
        roster = {for (final p in listed) p.id};
      } on Object {
        // Unreachable or refused says nothing about the printers. Whatever it
        // wrongly dropped would return with its next frame anyway.
        return;
      }
      // The service ended while the server was answering.
      if (_publishWidgets == null) return;
      final gone = printersGone(known, roster);
      if (gone.isEmpty) return;
      _statuses.removeWhere((id, _) => gone.contains(id));
      _rawStatuses.removeWhere((id, _) => gone.contains(id));
      _monitor?.forget(gone);
      _publishWidgets?.call();
    }

    unawaited(refresh());
    unawaited(_loadProviders(printers));
    _pauseLeadTimer = Timer.periodic(serverRefreshEvery, (_) {
      unawaited(refresh());
      // Says that the server is still there, and draws what failed to land. The
      // statuses are current only while the socket that brings them is up.
      if (_wsUp && _statuses.isNotEmpty) _publishWidgets?.call();
      unawaited(dropRemovedPrinters());
      unawaited(_publishWidgetPalette());
    });
  }

  /// The accent for the widgets, for a phone whose wallpaper changed while the
  /// app was closed. Without the system's palette the app would fall back to
  /// green; here the widgets keep the colours they have.
  Future<void> _publishWidgetPalette() async {
    try {
      final settings = await SettingsRepository.opened();
      final accent = settings.loadAppearancePrefs().accent;
      final system = await readSystemSchemes();
      if (accent == AccentSource.system && system == null) return;
      await WidgetPublisher.publishPalette(resolveBrand(accent, system));
    } on Object {
      // Colours are not worth the monitoring.
    }
  }

  void _rememberProviders(List<Printer> printers) {
    _providers
      ..clear()
      ..addAll({for (final p in printers) p.id: p.provider});
  }

  Future<void> _loadProviders(PrintersRepository repo) async {
    try {
      _rememberProviders(await repo.fetchPrinters());
    } on AppApiException {
      // Unknown reads as a Bambu until the next roster tick.
    }
  }

  void _setUpMaintenance(
    ApiClient? api,
    NotificationService notify,
    SharedPreferences prefs,
    NotificationPrefs notifPrefs,
    String serverUrl,
  ) {
    // The one place `maintenanceDue` being off is decided: the monitor is never
    // built, so its own gates can never report it. The session snapshot in
    // [NotifProbe.openSession] is what answers "why no maintenance alert".
    if (!notifPrefs.isOn(NotifEvent.maintenanceDue) || api == null) return;

    final settings = SettingsRepository(prefs);
    final maintenance = MaintenanceMonitor(
      notify,
      repo: MaintenanceRepository(api.dio),
      prefs: notifPrefs,
      serverUrl: serverUrl,
      initialNotified: settings.loadNotifiedMaintenanceDueIds(),
      persist: (ids) =>
          settings.saveNotifiedMaintenanceDueIds(ids, serverUrl: serverUrl),
      // The point of this callback: "Mark Done" runs in another isolate, so its
      // removal only exists on disk, and this handle would keep serving the set
      // this isolate started with — the re-arm would be invisible here.
      reload: () async =>
          (await settings.reloaded()).loadNotifiedMaintenanceDueIds(),
    );
    _maintenance = maintenance;
    // `check()` guards its own fetch, but the dedup-set persistence and the alert
    // it posts can still throw — and with nothing awaiting the future that lands
    // as an uncaught error in this isolate, which used to leave no trace.
    Future<void> checkQuietly() =>
        maintenance.check().catchError((Object error) {
          NotifProbe.suppressed(
            NotifSkip.fetchFailed,
            event: NotifEvent.maintenanceDue,
            fields: {'cause': error.runtimeType.toString()},
          );
        });
    unawaited(checkQuietly()); // First check immediately after startup
    _maintenanceTimer = Timer.periodic(
      _maintenanceCheckInterval,
      (_) => unawaited(checkQuietly()),
    );
  }

  void _setUpFilamentWait(
    ApiClient? api,
    NotificationService notify,
    SharedPreferences prefs,
    NotificationPrefs notifPrefs,
    String serverUrl,
  ) {
    if (!notifPrefs.isOn(NotifEvent.filamentWait) || api == null) return;

    final settings = SettingsRepository(prefs);
    final monitor = _filamentWait = FilamentWaitMonitor(
      notify,
      repo: QueueRepository(api.dio),
      prefs: notifPrefs,
      initialNotified: settings.loadNotifiedFilamentWaits(),
      // Reloaded first: the app may have changed server in its own isolate.
      persist: (keys) async => (await settings.reloaded())
          .saveNotifiedFilamentWaits(keys, serverUrl: serverUrl),
    );
    Future<void> checkQuietly() => monitor.check().catchError((Object error) {
      NotifProbe.suppressed(
        NotifSkip.fetchFailed,
        event: NotifEvent.filamentWait,
        fields: {'cause': error.runtimeType.toString()},
      );
    });
    unawaited(checkQuietly());
    _filamentWaitTimer = Timer.periodic(
      _filamentWaitCheckInterval,
      (_) => unawaited(checkQuietly()),
    );
  }

  /// Fetches the current print cover image to a file for the widget
  /// (authenticated with the media credential, cached by its address in
  /// [WidgetCoverCache]). Returns null if unavailable.
  Future<String?> _fetchCover(String baseUrl, PrinterStatus picked) {
    final cover = picked.coverPath();
    final media = _mediaAuth;
    final dio = _coverDio;
    if (cover == null || media == null || dio == null) {
      return Future.value(null);
    }
    return WidgetCoverCache.fetch(
      printerId: picked.id,
      baseUrl: baseUrl,
      coverPath: cover,
      dio: dio,
      auth: media.auth,
    );
  }

  /// Downloads a finished print's photo to files the notification can carry.
  /// Same auth shape as the cover above: media credential, bare Dio.
  Future<AlertPicture?> _fetchFinishPhoto(
    String baseUrl,
    int archiveId,
    String filename,
  ) {
    final media = _mediaAuth;
    final dio = _coverDio;
    if (media == null || dio == null) return Future.value(null);
    return FinishPhotoImage.store(
      baseUrl: baseUrl,
      archiveId: archiveId,
      filename: filename,
      dio: dio,
      auth: media.auth,
    );
  }

  // Events are driven by the WS stream, not by periodic ticking — but
  // the method is required by the TaskHandler contract.
  @override
  void onRepeatEvent(DateTime timestamp) {}

  /// The app asking this isolate to re-read which bug report it should log into.
  ///
  /// [onStart] reads that once, which covers the case where the service starts
  /// *because* the app went to the background. It does not cover the opposite
  /// order: a service Android restarted after the app was swiped away keeps
  /// running across the next launch, so `startService` is a no-op and this isolate
  /// would never hear that a recording began. Measured on device — the background
  /// half of the log was simply missing, which reads as "the service did nothing".
  @override
  void onReceiveData(Object data) {
    switch (BackgroundSync.parse(data)) {
      case BackgroundSync.diagnostics:
        unawaited(_syncDiagnostics());
      case BackgroundSync.clock:
        unawaited(_syncClockFormat());
      case BackgroundSync.demoPrinters:
        unawaited(_syncDemoPrinters());
      case null:
        break;
    }
  }

  /// The 24-hour switch as the app last saw it. Same reason as above: a service
  /// that was already running when the setting changed read the old value at its
  /// own start-up and would keep spelling ETAs that way for as long as it lives —
  /// which, after a swipe, is across every later launch.
  Future<void> _syncClockFormat() async {
    try {
      final settings = await SettingsRepository.opened();
      DateTimeFormats.rememberSystemClock(settings.loadUse24HourClock());
    } on Object {
      // Keep whatever this isolate started with; a stale clock is not worth
      // taking the service down for.
    }
  }

  /// The demo's printer count as the app last saw it. Without this the service
  /// keeps simulating the number it started with, so the notification would
  /// disagree with the dashboard the setting had just changed.
  Future<void> _syncDemoPrinters() async {
    try {
      final settings = await SettingsRepository.opened();
      DemoBackend.printingPrinters = settings.loadDemoPrintingCount();
      // Statics do not cross an isolate, so the poke the UI sent its own
      // sockets never reached these. Without this the notification waits for
      // the fake socket's next tick while the dashboard has already moved.
      DemoBackend.pokeSockets();
    } on Object {
      // A demo knob is never worth taking the service down for.
    }
  }

  Future<void> _syncDiagnostics() async {
    try {
      final settings = await SettingsRepository.opened();
      final wanted = settings.loadDiagnosticsSession();
      if (wanted == _recording?.store.header.session) return;

      // A recording that ended, or was replaced by a newer one: close the old
      // stream first so two of them can never share this heap's one static.
      final previous = _recording;
      _recording = null;
      await previous?.stop();
      if (wanted == null) return;

      _recording = await DiagnosticRecorder.startBackground(
        sessions: settings.diagnosticsSessions,
        redactor: bambuddyRedactor,
        sessionLimit: recordingLimit,
        stream: LogStream.fgs,
        listeners: const [WsSessionListener()],
        loadSecrets: () => sessionSecrets(
          profile: settings.loadProfile(),
          credentials: SecureCredentialsStore(),
        ),
      );
      // `attach`, not `start`: this service was already up, so it did not prime
      // itself for this recording — its monitor still holds edges it latched
      // earlier, and nothing here reconnected. A reader has to know that.
      _recording?.store.add(LogSource.fgs, 'attach');
    } on Object {
      // Monitoring goes on regardless; a recorder is never worth a service.
    }
  }

  /// Android 14+ allows swiping the foreground service notification ("Clear All"),
  /// which does NOT stop the service — it keeps running but becomes invisible.
  /// We re-post it with the last content to maintain the invariant:
  /// "service alive ⇔ notification visible".
  @override
  void onNotificationDismissed() {
    _recording?.store.add(LogSource.fgs, 'notification_dismissed');
    final fgs = _fgs;
    if (fgs != null) unawaited(fgs.repost());
  }

  @override
  Future<void> onDestroy(DateTime timestamp, bool isTimeout) async {
    _ended = true;
    _publishWidgets = null;
    _coverRetryTimer?.cancel();
    // What is still being written must not land over the app's.
    WidgetPublisher.forget();
    _maintenanceTimer?.cancel();
    _filamentWaitTimer?.cancel();
    _filamentWait?.stop();
    _pauseLeadTimer?.cancel();
    _lowStockTimer?.cancel();
    _news?.stop();
    _lowStockFeed?.stop();
    _tokenRefresher?.stop();
    _monitor?.dispose();
    // Awaited like the rest: the claim release is a prefs write, and this
    // isolate is about to be torn down — an unawaited one may never land, and
    // a claim left behind is a request nobody answers.
    await _wearRelay?.stop();
    await _connSub?.cancel();
    await _inventorySub?.cancel();
    await _lowStockConnSub?.cancel();
    await _sub?.cancel();
    await _plateSub?.cancel();
    await _plateFailedSub?.cancel();
    await _outcomeSub?.cancel();
    await _billingSub?.cancel();
    // Before the socket goes: a photo update already in flight still gets to
    // finish, and what it was doing is on the record below rather than cut off.
    await _finishPhoto?.stop();
    await _ws?.dispose();
    // Last, and after `_ws.dispose()` on purpose: that call writes the socket's
    // final records (why it disconnected, and any frames still being counted)
    // through the same static this stream owns. `isTimeout` says whether Android
    // took the service away rather than the app releasing it.
    final recording = _recording;
    if (recording != null) {
      _recording = null;
      recording.store.add(
        LogSource.fgs,
        'destroy',
        fields: {'timeout': isTimeout},
      );
      await recording.stop();
    }
  }
}

/// Native side of the ongoing notification — `OngoingNotificationHost`, served
/// on the foreground service's own engine. Absent in the watch flavor and in
/// tests that install no handler, which is what the fallback below is for.
const _ongoingChannel = MethodChannel(
  'page.codeberg.morganmlgman.bambuddy/ongoing',
);

/// [NotificationService] for the background isolate: ongoing progress updates
/// are sent to the foreground service's notification itself (there's only one and it's
/// mandatory, so we don't multiply notifications). Loud alerts (finished/failed) are
/// sent via the regular channel through [LocalNotificationService].
///
/// Public for its tests only — nothing outside this library builds one. Reaching
/// it through [PrintMonitorTaskHandler] would mean standing up a whole profile
/// and an API client to exercise three notification calls.
class FgsNotificationService implements NotificationService {
  FgsNotificationService(this._alerts, AppLocalizations l10n)
    : _l10n = l10n,
      _title = l10n.bgServiceTitle,
      _text = l10n.bgServiceText;

  final NotificationService _alerts;
  final AppLocalizations _l10n;

  // Last shown content of the ongoing notification — to recreate it exactly
  // after the user swipes it ([repost]).
  String _title;
  String _text;
  int? _progress;

  /// Whether a print is running at all. Kept apart from [_progress] because a
  /// null there means "running, position unknown" — the indeterminate bar — and
  /// that is a different picture from the idle "monitoring" notification, which
  /// has no bar.
  bool _printing = false;

  /// Which way the last post went, so [NotifProbe.ongoingNative] records a
  /// change of path rather than one line per update.
  bool? _lastNative;

  @override
  Future<void> init() => _alerts.init();

  @override
  Future<bool> requestPermission() => _alerts.requestPermission();

  @override
  Future<void> showOngoing({
    required String title,
    required String body,
    required int? progress,
  }) async {
    _title = title;
    _text = body;
    _progress = progress;
    _printing = true;
    await _post();
  }

  @override
  Future<void> clearOngoing() async {
    // Nothing printing → FGS notification returns to neutral "monitoring".
    _title = _l10n.bgServiceTitle;
    _text = _l10n.bgServiceText;
    _progress = null;
    _printing = false;
    await _post();
  }

  /// Re-posts the ongoing notification with the last content — after the user
  /// swipes it (FGS on Android 14+ is dismissible, but the service keeps running).
  Future<void> repost() => _post();

  /// Posts through [OngoingNotificationHost], which is what puts a progress bar
  /// on the notification at all, and falls back to the plugin when it cannot.
  ///
  /// The fallback is not decoration: it is the only thing between a channel that
  /// refused and a foreground service with no visible notification. It reads the
  /// fields rather than arguments captured before the await on purpose — if
  /// another update overtook this one, the newer content is the one that should
  /// land, and both calls then finish on the same text.
  Future<void> _post() async {
    try {
      final native = await _ongoingChannel.invokeMethod<bool>('show', {
        'title': _title,
        'body': _text,
        'progress': _progress,
        'printing': _printing,
      });
      if (native == true) {
        _noteNative(true);
        return;
      }
    } on MissingPluginException {
      // No native side on this build: the watch flavor, and every test that
      // installs no handler.
    } on PlatformException {
      // Never worth losing the notification over.
    }
    _noteNative(false);
    await FlutterForegroundTask.updateService(
      notificationTitle: _title,
      notificationText: _text,
    );
  }

  void _noteNative(bool native) {
    if (_lastNative == native) return;
    _lastNative = native;
    NotifProbe.ongoingNative(native: native);
  }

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
  }) => _alerts.showAlert(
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

  @override
  Future<bool> isAlertActive(int id) => _alerts.isAlertActive(id);

  @override
  Future<void> cancelAlert(int id) => _alerts.cancelAlert(id);
}
