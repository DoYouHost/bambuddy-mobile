import 'dart:async';

import 'package:app_diagnostics/app_diagnostics.dart';
import 'package:app_server/app_server.dart';
import 'package:app_util/app_util.dart';
import 'package:dio/dio.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../data/archive_repository.dart';
import '../../data/maintenance_repository.dart';
import '../../data/printers_repository.dart';
import '../../data/queue_repository.dart';
import '../../data/server_settings_repository.dart';
import '../../features/dashboard/ws_providers.dart' show wsUrlFor;
import '../../features/notifications/filament_wait_monitor.dart';
import '../../features/notifications/maintenance_monitor.dart';
import '../../features/notifications/print_monitor.dart';
import '../../l10n/app_localizations.dart';
import '../api/api_client.dart';
import '../api/api_exceptions.dart';
import '../api/cached_token_service.dart';
import '../api/gateway_check.dart';
import '../api/media_auth.dart';
import '../api/server_identity_store.dart';
import '../api/tls_overrides.dart';
import '../api/ws_client.dart';
import '../api/ws_messages.dart';
import '../auth/auth_headers.dart';
import '../auth/auth_service.dart';
import '../auth/credentials_store.dart';
import '../auth/token_refresher.dart';
import '../demo/demo_ws.dart';
import '../diagnostics/notif_probe.dart';
import '../diagnostics/ws_probe.dart';
import '../models/printer.dart';
import '../models/printer_provider.dart';
import '../models/printer_status.dart';
import '../models/queue_settings.dart';
import '../network/server_address.dart';
import '../settings/home_networks.dart';
import '../settings/server_profile.dart';
import '../settings/settings_repository.dart';
import '../widget/widget_cover_cache.dart';
import 'alarm_ringer.dart';
import 'background_api.dart';
import 'billing_alert.dart';
import 'finish_alert_memory.dart';
import 'finish_photo_image.dart';
import 'finish_photo_notifier.dart';
import 'hms_catalog.dart';
import 'low_stock_feed.dart';
import 'notification_prefs.dart';
import 'notification_service.dart';
import 'ongoing_prints.dart';
import 'outcome_alert.dart';
import 'printer_locations.dart';
import 'server_alerts.dart';
import 'shared_backoff.dart';

/// How often to poll REST for maintenance status. Operating hours only accumulate
/// during printing, so infrequent checks suffice and don't burden the server.
const Duration _maintenanceCheckInterval = Duration(minutes: 30);

/// The server announces no job that starts waiting, so the list is polled.
const Duration _filamentWaitCheckInterval = Duration(minutes: 5);

/// How often the pause warning lead time is read again, and the printer list
/// checked for deletions. An administrator can change the first on the server
/// while the service runs.
const Duration pauseLeadRefreshInterval = Duration(minutes: 30);

/// The safety net under the inventory frames: a socket that was down for a while
/// missed them, and a spool used up by a print the server logged afterwards says
/// nothing until something asks.
const Duration lowStockRefreshInterval = Duration(minutes: 5);

/// The printers in [known] that are not on [roster]. The socket never says a
/// printer was deleted, so the roster the server lists is the only thing that
/// can end one here (the UI isolate trims by the same list,
/// `PrinterStatusesNotifier.ingestPoll`).
Set<int> printersGone(Iterable<int> known, Set<int> roster) => {
  for (final id in known)
    if (!roster.contains(id)) id,
};

/// Everything the foreground service holds for one server: its addresses, client,
/// socket, monitors, caches and timers. What is the phone's (the service's own
/// notification, the widgets, the watch relay) is `PrintMonitorTaskHandler`'s.
class ServerWatch {
  ServerWatch({
    required this.profile,
    required this._prefs,
    required this._notifications,
    required this._l10n,
    required this._catalog,
    required this._homeNetworks,
    required this._network,
    required this._serverRefreshEvery,
    required this._lowStockRefreshEvery,
    required this._ongoing,
    required this._several,
    required this._onStatuses,
    required this._onRefresh,
  });

  final ServerProfile profile;
  final SharedPreferences _prefs;
  final NotificationService _notifications;
  final AppLocalizations _l10n;
  final HmsCatalog _catalog;
  final HomeNetworks _homeNetworks;
  final NetworkSource _network;
  final Duration _serverRefreshEvery;
  final Duration _lowStockRefreshEvery;

  final OngoingPrints _ongoing;

  /// Whether another server is watched next to this one.
  final bool Function() _several;

  /// [statuses] changed.
  final void Function(ServerWatch watch) _onStatuses;

  /// The half-hourly tick, for what the phone refreshes along with it.
  final void Function(ServerWatch watch) _onRefresh;

  /// The user's choices, read once: another one is another watch ([isStale]).
  late final String _choices;

  /// Set once the watch is winding down.
  bool _ended = false;
  ApiClient? _api;

  WsClient? _ws;
  StreamSubscription<WsPrinterStatus>? _sub;
  StreamSubscription<WsPlateNotEmpty>? _plateSub;
  StreamSubscription<WsPlateCheckFailed>? _plateFailedSub;
  StreamSubscription<WsPrintConfirmRequest>? _outcomeSub;
  StreamSubscription<WsBillingAlert>? _billingSub;
  PrintMonitor? _monitor;
  FinishPhotoNotifier? _finishPhoto;
  MaintenanceMonitor? _maintenance;
  Timer? _maintenanceTimer;
  Timer? _filamentWaitTimer;
  FilamentWaitMonitor? _filamentWait;

  /// How many minutes before a slicer pause the monitor warns: the server's
  /// `pause_warning_minutes`, read at start and again every
  /// [pauseLeadRefreshInterval], and the server's own default until it answers.
  var _pauseLeadMinutes = QueueSetting.pauseWarningMinutes.serverDefault;
  Timer? _pauseLeadTimer;
  Timer? _lowStockTimer;
  LowStockFeed? _lowStockFeed;

  StreamSubscription<WsInventoryChanged>? _inventorySub;
  StreamSubscription<WsConnectionState>? _lowStockConnSub;

  ProactiveTokenRefresher? _tokenRefresher;

  /// Chooses between the server's addresses here, on its own: the app's isolate
  /// may be gone, and may read the network's name when this one may not.
  AddressSelector? _selector;
  StreamSubscription<ServerAddress>? _addressSub;

  final Map<int, PrinterStatus> _statuses = {};

  /// Each listed printer's firmware, which its status frames do not say.
  final Map<int, PrinterProvider> _providers = {};

  StreamSubscription<WsConnectionState>? _connSub;
  final Map<int, Map<String, dynamic>> _rawStatuses = {};
  var _wsUp = false;
  MediaAuthService? _mediaAuth;
  Dio? _coverDio;

  Map<int, PrinterStatus> get statuses => _statuses;

  Map<int, PrinterProvider> get providers => _providers;

  LowStockFeed? get lowStockFeed => _lowStockFeed;

  Dio? get dio => _api?.dio;

  /// Whether [statuses] are current: the socket that brings them is up.
  bool get live => _wsUp;

  /// The raw last frame of a printer, null while the socket is down.
  Map<String, dynamic>? liveStatus(int printerId) =>
      _wsUp ? _rawStatuses[printerId] : null;

  void plateGateAcknowledged(int printerId) =>
      _rawStatuses[printerId]?['awaiting_plate_clear'] = false;

  Future<void> start() async {
    final prefs = _prefs;
    final l10n = _l10n;
    final settings = SettingsRepository(prefs);
    _rememberUrls(profile);
    // Wrapped so a print-ended alert leaves a record the finish photo can find
    // its way back to — including from the UI isolate, after this one is gone.
    // Under it the ids become this server's own, so that what is remembered holds
    // wherever it is posted from.
    final notify = RememberingNotifications(
      ServerAlerts.of(settings, profile.id, _notifications),
      FinishAlertMemory(prefs, serverId: profile.id),
    );
    // One store for this isolate: the REST client, the media credential, the
    // socket and the proactive refresh all read the same keystore, and two
    // instances would be two independent reads of it.
    final vault = settings.credentials;
    final creds = vault.forServer(profile.id);
    // One re-login for all of them too. The REST client used to build its own,
    // so a 401 on a maintenance poll and the socket's rejected handshake could
    // each log in at once — against the server's failed-attempt budget.
    final auth = backgroundAuthService(prefs, vault);
    // Single authenticated client for this isolate's session — shared by the
    // cover-token mint, the maintenance repo, and the WS handshake token
    // below, instead of each independently rebuilding Dio + interceptors.
    final api = _api = await buildBackgroundApiClient(
      prefs,
      visit: (serverId: profile.id, owner: _tlsOwner),
      credentials: vault,
      auth: auth,
      networks: _homeNetworks,
      network: _network,
    );
    if (_ended) {
      // Stopped while that was read: nothing else may start.
      api?.selector?.dispose();
      presentAlso(_tlsOwner, const {});
      return;
    }
    final selector = _selector =
        api?.selector ?? startAddressSelector(profile, const []);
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
    final notifPrefs = settings.loadNotificationPrefs(serverId: profile.id);
    _choices = notifPrefs.encode();

    // Maintenance: REST monitor (if enabled) + reminder after print.
    // Set up before [PrintMonitor] to wire the `onPrintEnded` callback.
    _setUpMaintenance(api, notify, prefs, notifPrefs, profile.id);
    _setUpPauseLead(api);
    _setUpFilamentWait(api, notify, prefs, notifPrefs, profile.id);

    // Fetched here only when a location is excluded; the 30-minute tick in
    // [_setUpPauseLead] fetches it as well, to find deleted printers.
    final alarm = notifPrefs.alarm;
    final locations =
        alarm.enabled && alarm.excludedLocations.isNotEmpty && api != null
        ? PrinterLocations(PrintersRepository(api.dio).fetchPrinters)
        : null;
    if (locations != null) unawaited(locations.load());

    _monitor = PrintMonitor(
      notify,
      serverId: profile.id,
      prefs: notifPrefs,
      hmsDescribe: _catalog.describe,
      pauseLeadMinutes: () => _pauseLeadMinutes,
      sharedOngoing: _ongoing,
      alarm: AlarmRinger(
        slot: settings.alertSlot(profile.id),
        serverName: () => settings.alertServerName(profile.id),
      ),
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
            url: wsUrlFor(selector.current.url),
            authHeaders: () => authHeaders(profile.authMode, creds),
            backoff: SharedBackoff(several: _several),
            probe: WsProbe(
              server: () => _several() ? settings.alertSlot(profile.id) : null,
            ),
            queryToken: wsToken?.token,
            invalidateQueryToken: wsToken?.invalidate,
            whoAnswered: (presented) =>
                whoAnswered(selector.current.url, presented),
            onUnreachable: (url) => selector.reportSocketFailure(url, wsUrlFor),
            // Without this a handshake rejected for a lapsed JWT has nothing to
            // recover with, and the socket retries the expired token for as long
            // as the service lives. Only JWT can re-mint: an API key is static
            // and a server without auth never rejects.
            refreshAuth: profile.authMode == AuthMode.jwt
                ? () async =>
                      await auth.silentReLogin(
                        await selector.settledUrl(),
                        serverId: profile.id,
                      ) !=
                      null
                : null,
          );
    _ws = ws;
    _addressSub = selector.changes.listen(
      (address) => ws.moveTo(wsUrlFor(address.url)),
    );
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
        DiagnosticRecorder.active?.add(
          LogSource.fgs,
          'frame_dropped',
          lvl: LogLevel.error,
          fields: {'type': error.runtimeType.toString()},
        );
      }
      _onStatuses(this);
    }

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
      serverId: profile.id,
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
      serverId: profile.id,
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
        fetchPicture: (printerId, archiveId, filename) =>
            _fetchFinishPhoto(printerId, archiveId, filename),
        notifications: notify,
        memory: FinishAlertMemory(prefs, serverId: profile.id),
        isEnabled: () => notifPrefs.finishPhoto,
      )..start();
    }
    ws.start();
    _connSub = ws.connectionStates.listen((s) {
      _wsUp = s == WsConnectionState.connected;
    });
    _setUpLowStock(api, ws);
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
        DiagnosticRecorder.active?.add(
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
    _lowStockTimer = Timer.periodic(_lowStockRefreshEvery, (_) {
      if (_statuses.values.any((s) => s.isPrinting)) look();
    });
    look();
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
      profile: profile,
      selector: _selector!,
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
      if (_ended) return;
      final gone = printersGone(known, roster);
      if (gone.isEmpty) return;
      _statuses.removeWhere((id, _) => gone.contains(id));
      _rawStatuses.removeWhere((id, _) => gone.contains(id));
      _monitor?.forget(gone);
      _onStatuses(this);
    }

    unawaited(refresh());
    unawaited(_loadProviders(printers));
    _pauseLeadTimer = Timer.periodic(_serverRefreshEvery, (_) {
      unawaited(refresh());
      // Says that the server is still there, and draws what failed to land. The
      // statuses are current only while the socket that brings them is up.
      if (_wsUp && _statuses.isNotEmpty) _onStatuses(this);
      unawaited(dropRemovedPrinters());
      _onRefresh(this);
    });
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
    String serverId,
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
      serverId: serverId,
      initialNotified: settings.loadNotifiedMaintenanceDueIds(
        serverId: serverId,
      ),
      persist: (ids) =>
          settings.saveNotifiedMaintenanceDueIds(ids, serverId: serverId),
      // The point of this callback: "Mark Done" runs in another isolate, so its
      // removal only exists on disk, and this handle would keep serving the set
      // this isolate started with — the re-arm would be invisible here.
      reload: () async => (await settings.reloaded())
          .loadNotifiedMaintenanceDueIds(serverId: serverId),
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
    String serverId,
  ) {
    if (!notifPrefs.isOn(NotifEvent.filamentWait) || api == null) return;

    final settings = SettingsRepository(prefs);
    final monitor = _filamentWait = FilamentWaitMonitor(
      notify,
      repo: QueueRepository(api.dio),
      prefs: notifPrefs,
      serverId: serverId,
      initialNotified: settings.loadNotifiedFilamentWaits(serverId: serverId),
      // Reloaded first: the app may have changed server in its own isolate.
      persist: (keys) async => (await settings.reloaded())
          .saveNotifiedFilamentWaits(keys, serverId: serverId),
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
  Future<String?> fetchCover(PrinterStatus picked) {
    final cover = picked.coverPath();
    final media = _mediaAuth;
    final dio = _coverDio;
    if (cover == null || media == null || dio == null) {
      return Future.value(null);
    }
    return WidgetCoverCache.fetch(
      serverId: profile.id,
      printerId: picked.id,
      baseUrl: _selector?.current.url ?? profile.baseUrl,
      coverPath: cover,
      dio: dio,
      auth: media.auth,
    );
  }

  /// Downloads a finished print's photo to files the notification can carry.
  /// Same auth shape as the cover above: media credential, bare Dio.
  Future<AlertPicture?> _fetchFinishPhoto(
    int printerId,
    int archiveId,
    String filename,
  ) {
    final media = _mediaAuth;
    final dio = _coverDio;
    if (media == null || dio == null) return Future.value(null);
    return FinishPhotoImage.store(
      serverId: profile.id,
      baseUrl: _selector?.current.url ?? profile.baseUrl,
      printerId: printerId,
      archiveId: archiveId,
      filename: filename,
      dio: dio,
      auth: media.auth,
    );
  }

  /// What this server's addresses are reached with, while it is not the selected
  /// one. One per server, so that a watch started again replaces what the last left.
  Object get _tlsOwner => (ServerWatch, profile.id);

  final _urls = <Uri>{};

  /// Every address this server has had here goes with nothing unless an identity of
  /// its own says otherwise, for as long as the service lives: a request that
  /// outlasts an edit or the watch would otherwise be shown the selected server's.
  void _rememberUrls(ServerProfile saved) {
    for (final address in [saved.baseUrl, ?saved.localUrl]) {
      final url = Uri.tryParse(address);
      if (url != null && url.host.isNotEmpty) _urls.add(url);
    }
    presentAlso(
      (_tlsOwner, 'had'),
      {for (final url in _urls) url: noTlsIdentity},
    );
  }

  /// Whether another way to sign in, or other notification choices, ask for a new
  /// client and socket.
  bool isStale(SettingsRepository settings, ServerProfile saved) =>
      saved.authMode != profile.authMode ||
      settings.loadNotificationPrefs(serverId: profile.id).encode() != _choices;

  /// What is saved of the server now: other addresses, its local one on other
  /// networks, other certificates, or [selected] or not. Its socket stays as it is
  /// unless the address in use changes.
  Future<void> sync(
    SettingsRepository settings,
    ServerProfile saved, {
    required bool selected,
  }) async {
    try {
      _rememberUrls(saved);
      // In force before the selector asks the new address who is there.
      final networks = selected
          ? (await openServerAccess(
              settings,
              networks: _homeNetworks,
            )).homeNetworks
          : await openOtherServerAccess(
              settings,
              saved,
              owner: _tlsOwner,
              networks: _homeNetworks,
            );
      // From here the selected one's says it all: what this gave before would
      // outlive an address or a certificate taken away.
      if (selected || _ended) presentAlso(_tlsOwner, const {});
      if (_ended) return;
      await _selector?.update(addressesOf(saved, networks));
    } on Object catch (error) {
      // Goes on at the addresses it has.
      DiagnosticRecorder.active?.add(
        LogSource.fgs,
        'addresses_unread',
        lvl: LogLevel.warn,
        fields: {'type': error.runtimeType.toString()},
      );
    }
  }

  /// Nothing runs on by the time the first await is reached; what is left is
  /// waited for.
  Future<void> stop() async {
    _ended = true;
    _maintenanceTimer?.cancel();
    _maintenance?.stop();
    _filamentWaitTimer?.cancel();
    _filamentWait?.stop();
    _pauseLeadTimer?.cancel();
    _lowStockTimer?.cancel();
    _lowStockFeed?.stop();
    _tokenRefresher?.stop();
    _selector?.dispose();
    _monitor?.dispose();
    await _addressSub?.cancel();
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
    presentAlso(_tlsOwner, const {});
  }
}
