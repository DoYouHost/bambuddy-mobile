import 'dart:async';

import 'package:app_news_ui/app_news_ui.dart' show openNewsClient;
import 'package:flutter/foundation.dart' show visibleForTesting;
import 'package:flutter/services.dart';
import 'package:flutter_foreground_task/flutter_foreground_task.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:watch_connectivity/watch_connectivity.dart';

import 'low_stock_feed.dart';
import 'alarm_ringer.dart';
import 'background_sync.dart';
import 'hms_catalog.dart';
import 'notification_prefs.dart';
import '../app_context.dart';
import '../network/server_address.dart';
import '../models/printer_provider.dart';
import '../../l10n/app_localizations.dart';
import 'package:app_diagnostics/app_diagnostics.dart';
import '../diagnostics/notif_probe.dart';
import '../diagnostics/session_facts.dart';
import '../format/datetime_format.dart';
import '../serial_queue.dart';
import '../settings/home_networks.dart';
import '../api/tls_overrides.dart';
import '../settings/server_profile.dart';
import '../settings/appearance_prefs.dart';
import '../settings/settings_repository.dart';
import '../theme/app_brand.dart';
import '../theme/appearance_providers.dart' show readSystemSchemes;
import 'edge_session_alert.dart';
import '../watch/wear_relay_claim.dart';
import '../watch/wear_relay_handler.dart';
import '../widget/widget_publisher.dart';
import 'notification_service.dart';
import 'ongoing_prints.dart';
import 'server_watch.dart';
import 'package:app_server/app_server.dart' show NetworkSource;
import '../demo/demo_backend.dart';
import '../news/news_background_refresh.dart';
import '../news/news_config.dart';
import '../diagnostics/diagnostics_wiring.dart';
import '../diagnostics/report_config.dart';

/// Entry point for the background isolate. Must be top-level and marked
/// with `@pragma('vm:entry-point')` — flutter_foreground_task launches it
/// in a separate Dart engine, so tree-shaking can't remove it.
@pragma('vm:entry-point')
void startCallback() {
  FlutterForegroundTask.setTaskHandler(PrintMonitorTaskHandler());
}

/// The brain of background monitoring: lives in the foreground service isolate,
/// independent from the UI (survives activity swiping from recents). Rebuilds
/// everything from scratch here: profiles from SharedPreferences, secrets from Keystore,
/// a [ServerWatch] for every saved server that is not muted. Shares no memory or
/// providers with the UI isolate.
///
/// The servers know nothing of each other. What the phone has one of is here: the
/// service's own notification, the widgets, the watch relay, the recording.
class PrintMonitorTaskHandler extends TaskHandler {
  /// [serverRefreshEvery] is for tests: the real interval is half an hour.
  PrintMonitorTaskHandler({
    this.serverRefreshEvery = pauseLeadRefreshInterval,
    this.lowStockRefreshEvery = lowStockRefreshInterval,
    this.homeNetworks = const PrefsHomeNetworks(),
    this.network = const PhoneNetwork(),
  });

  final HomeNetworks homeNetworks;
  final NetworkSource network;

  /// How often the server's pause warning lead time and printer list are read.
  final Duration serverRefreshEvery;

  /// How often the spool inventory is read while a printer prints, on top of the
  /// socket frames that announce a change. [lowStockRefreshEvery] is for tests.
  final Duration lowStockRefreshEvery;

  FgsNotificationService? _fgs;
  NewsBackgroundRefresh? _news;

  /// Every server watched, by id.
  final _watches = <String, ServerWatch>{};

  /// Makes the watch of a server. Set once the service's own half is up.
  late final ServerWatch Function(ServerProfile server) _watchFor;
  late final OngoingPrints _ongoing;
  late final void Function() _drawWidgets;
  String? _selected;

  /// The watch of the selected server, null while that one is muted or the app in
  /// front sees to it. What there is
  /// one of on the phone, the widgets and the watch relay, follows it.
  ServerWatch? get _front => _watches[_selected];

  /// One at a time: of two quick changes the older must not be applied last.
  final _changes = SerialQueue();

  /// Done once [_changes] has the first look at the saved servers in it. A change
  /// that comes earlier waits, so that the look with what was read before it is not
  /// the last one.
  final _ready = Completer<void>();

  /// A server could not be watched, which is tried again with the half-hourly tick.
  var _incomplete = false;

  /// The selected server's feed, for the teardown test.
  @visibleForTesting
  LowStockFeed? get lowStockFeed => _front?.lowStockFeed;

  @visibleForTesting
  Map<int, PrinterProvider> get providers => _front?.providers ?? const {};

  Timer? _coverRetryTimer;

  /// Set once the service is winding down.
  bool _ended = false;
  // Watch relay (plan 05 M-R4): while the app is backgrounded/swiped away this
  // isolate is the phone-side responder. Raw WS frames are cached so getFleet
  // answers from memory (server JSON pass-through) instead of a REST fan-out.
  WearRelayHandler? _wearRelay;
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
        servers: settings.loadServers(),
        credentials: settings.credentials,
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

    // Android brought the service back, without the app.
    if (starter == TaskStarter.system) await settings.saveAppInFront(false);

    if (settings.loadServiceServers().isEmpty) {
      _recording?.store.add(LogSource.fgs, 'all_muted');
      await FlutterForegroundTask.stopService();
      return;
    }

    try {
      await _startMonitoring(prefs, settings);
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
    SettingsRepository settings,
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
    final notify = LoggingNotifications(fgs);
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
    // The alarm rings from this engine, so its stops are logged here while it lives.
    AlarmRinger.recordReports();
    _ongoing = OngoingPrints(notify, l10n: () => l10n);
    _wearRelay = _relay(prefs);
    _drawWidgets = () => _publishWidgets(l10n, catalog);
    _watchFor = (server) => ServerWatch(
      profile: server,
      prefs: prefs,
      notifications: notify,
      l10n: l10n,
      catalog: catalog,
      homeNetworks: homeNetworks,
      network: network,
      serverRefreshEvery: serverRefreshEvery,
      lowStockRefreshEvery: lowStockRefreshEvery,
      ongoing: _ongoing,
      several: () => _watches.length > 1,
      onStatuses: (watch) {
        if (identical(watch, _front)) _drawWidgets();
      },
      onRefresh: (watch) {
        // The phone's own, so once for all of them.
        if (!identical(watch, _watches.values.first)) return;
        unawaited(_publishWidgetPalette());
        if (_incomplete) unawaited(_syncServers());
      },
    );
    final followed = _changes.run(() => _follow(settings));
    _ready.complete();
    await followed;
    // After the socket dials on purpose: two platform reads must never sit between
    // this isolate waking up and its socket dialling. It is a state snapshot, so
    // where it lands on the timeline does not matter — and it answers the whole
    // "I got no notification" class from configuration alone, which no per-event
    // record can do for a print that started before the recording did.
    unawaited(
      NotifProbe.openSession(
        SettingsRepository(prefs).loadNotificationPrefs(),
        permission: alerts.notificationsEnabled,
        channelImportance: alerts.alertsChannelImportance,
      ),
    );
  }

  /// Watch relay: this isolate answers the watch while the app UI is gone
  /// (backgrounded/swiped), for the selected server. The UI-engine handler is
  /// stopped on pause, so at most one responder listens at a time (a command
  /// answered twice would execute twice — e.g. a double startNext). Live frames are
  /// served only while the socket is up; after a disconnect the cache may be stale,
  /// so getFleet falls back to REST statuses.
  WearRelayHandler _relay(SharedPreferences prefs) => WearRelayHandler(
    watch: WatchConnectivity(),
    authMode: () => _front?.profile.authMode,
    serverId: () => _front?.profile.id,
    dio: () => _front?.dio,
    liveStatus: (id) => _front?.liveStatus(id),
    claim: WearRelayClaim(SettingsRepository(prefs)),
    plateGateAcknowledged: (id) => _front?.plateGateAcknowledged(id),
  );

  /// The saved servers, the selection or what each is reached with changed.
  Future<void> _syncServers() async {
    await _ready.future;
    await _changes.run(() async {
      if (_ended) return;
      try {
        final settings = await SettingsRepository.opened();
        if (_recording?.store.redactor case final redactor?) {
          // One saved since the recording began, or one that moved.
          (await sessionSecrets(
            servers: settings.loadServers(),
            credentials: settings.credentials,
          )).forEach(redactor.remember);
        }
        await _follow(settings);
      } on Object catch (error) {
        _startFailed(error);
        if (_watches.isEmpty) await FlutterForegroundTask.stopService();
      }
    });
  }

  /// Watches what [settings] say, and leaves alone what has not changed. Throws when
  /// nothing could be watched at all.
  Future<void> _follow(SettingsRepository settings) async {
    final before = _front;
    final wanted = settings.loadServiceServers();
    final selected = settings.loadProfile()?.id;
    for (final watch in [..._watches.values]) {
      final saved = wanted.where((s) => s.id == watch.profile.id).firstOrNull;
      if (saved != null && !watch.isStale(settings, saved)) continue;
      _watches.remove(watch.profile.id);
      await watch.stop();
      _ongoing.update(watch.profile.id, const []);
    }
    if (_ended) return;
    if (wanted.isEmpty) {
      _recording?.store.add(LogSource.fgs, 'all_muted');
      await FlutterForegroundTask.stopService();
      return;
    }

    _selected = selected;
    Object? failed;
    // The one selected until now first: its addresses need an entry of their own
    // before another server's certificate is the one for everything else.
    for (final server in [
      for (final s in wanted)
        if (s.id != selected && _watches.containsKey(s.id)) s,
      for (final s in wanted)
        if (s.id == selected) s,
      for (final s in wanted)
        if (s.id != selected && !_watches.containsKey(s.id)) s,
    ]) {
      if (_ended) return;
      final watch = _watches[server.id];
      if (watch != null) {
        await watch.sync(settings, server, selected: server.id == selected);
        continue;
      }
      final begun = _watches[server.id] = _watchFor(server);
      try {
        await begun.start();
      } on Object catch (error) {
        // Its own trouble: the others go on.
        _startFailed(error);
        failed = error;
        _watches.remove(server.id);
        await begun.stop();
      }
    }
    _incomplete = failed != null;
    if (_watches.isEmpty && failed != null) throw failed;
    if (_front == null) useServerIdentity(noTlsIdentity);

    if (_ended) return;
    if (_watches.values.every((watch) => watch.profile.isDemo)) {
      _news?.stop();
      _news = null;
    } else if (_news == null) {
      _setUpNews();
    }
    if (identical(before, _front)) return;
    if (before != null) {
      // What is on the widgets is the last server's.
      WidgetPublisher.forget();
      if (_front case final front? when front.statuses.isNotEmpty) {
        _drawWidgets();
      }
    }
    unawaited(_front == null ? _wearRelay?.stop() : _wearRelay?.start());
  }

  void _startFailed(Object error) => _recording?.store.add(
    LogSource.fgs,
    'start_failed',
    lvl: LogLevel.error,
    fields: {'type': error.runtimeType.toString()},
  );

  void _publishWidgets(AppLocalizations l10n, HmsCatalog catalog) {
    final watch = _front;
    // Frames still come while the service winds down, and the app has the
    // widgets by then.
    if (_ended || watch == null) return;
    // Also feed the native home screen widget — background isolate may be the only
    // live source of status when the app is closed. Errors don't break the stream.
    unawaited(
      WidgetPublisher.publish(
        Map.of(watch.statuses),
        l10n,
        server: watch.profile.id,
        describeHms: catalog.describe,
        fetchCover: watch.fetchCover,
      ).catchError((_) {}).then((_) {
        // A paused print sends no frame that would ask for its cover again.
        _coverRetryTimer?.cancel();
        if (WidgetPublisher.coverMissing && !_ended) {
          _coverRetryTimer = Timer(
            WidgetPublisher.coverRetryEvery,
            _drawWidgets,
          );
        }
      }),
    );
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
      case BackgroundSync.servers:
        unawaited(
          _syncServers().then((_) {
            if (data case {BackgroundSync.ackKey: final Object asked}) {
              FlutterForegroundTask.sendDataToMain({
                BackgroundSync.ackKey: asked,
              });
            }
          }),
        );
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
          servers: settings.loadServers(),
          credentials: settings.credentials,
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
    _coverRetryTimer?.cancel();
    // What is still being written must not land over the app's.
    WidgetPublisher.forget();
    _news?.stop();
    final stopped = [for (final watch in _watches.values) watch.stop()];
    // Awaited like the rest: the claim release is a prefs write, and this
    // isolate is about to be torn down — an unawaited one may never land, and
    // a claim left behind is a request nobody answers.
    await _wearRelay?.stop();
    await Future.wait(stopped);
    // Last, and after the socket's dispose on purpose: that call writes the socket's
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
