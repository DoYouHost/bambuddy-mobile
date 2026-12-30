import 'dart:convert';

import 'package:app_diagnostics/app_diagnostics.dart';
import 'package:app_util/app_util.dart' show CustomCa;
import 'package:material_ui/material_ui.dart' show Color, DynamicSchemeVariant;
import 'package:shared_preferences/shared_preferences.dart';

import '../api/capabilities/server_manifest_repository.dart' show ManifestStore;
import '../demo/demo_backend.dart';
import '../models/swatch_code.dart';
import '../notifications/notification_prefs.dart';
import '../theme/app_brand.dart' show AccentPreset;
import 'appearance_prefs.dart';
import 'controller_prefs.dart';
import 'label_print_prefs.dart';
import 'print_options.dart';
import 'ams_view.dart';
import 'printer_card_layout.dart';
import 'server_profile.dart';
import 'sign_in_reason.dart';

/// Persistence of server profile in SharedPreferences.
/// URL and auth mode are not secrets — CredentialsStore holds those.
class SettingsRepository {
  SettingsRepository(this._prefs);

  static const _profileKey = 'server_profile';
  static const _signInRequiredKey = 'sign_in_required';
  static const _signInReasonKey = 'sign_in_reason';
  static const _bgMonitoringKey = 'bg_monitoring_enabled';
  static const _notifPrefsKey = 'notification_prefs';
  static const _maintNotifiedKey = 'maintenance_notified_due_ids';
  static const _filamentWaitNotifiedKey = 'filament_wait_notified';
  static const _maintDirtyKey = 'maintenance_dirty';
  static const _maintLogPrinterKey = 'maintenance_log_printer';
  static const _spoolScanNfcKey = 'spool_scan_nfc';

  /// `FinishAlertMemory`'s entry; named here because a server change clears it.
  static const finishAlertKey = 'finish_alert_last';
  static const _demoPrintingKey = 'demo_printing_count';
  static const _swatchCodesKey = 'swatch_codes';
  static const _printOptionsKey = 'print_options';
  static const _clock24hKey = 'clock_24h';
  static const _wearRelayClaimKey = 'wear_relay_claim';
  static const _wearFleetCacheKey = 'wear_fleet_cache';
  static const _no3mfDismissedKey = 'archive_no3mf_dismissed';
  static const _mergeDismissedAtKey = 'archive_merge_dismissed_at';
  static const _printerCardsCollapsedKey = 'printer_cards_collapsed';
  static const _amsViewKey = 'ams_view';

  /// Written by the versions that had only the compact switch; read only while
  /// [_amsViewKey] is absent, and removed with the first choice.
  static const _compactAmsLayoutKey = 'compact_ams_layout';
  static const _printerCardLayoutKey = 'printer_card_layout';
  static const _compactAmsPrintersKey = 'compact_ams_printers';
  static const _wallKeepAwakeKey = 'wall_keep_screen_awake';
  static const _newsEnabledKey = 'news_enabled';
  static const _usageStatsKey = 'usage_stats';
  static const _newsReadKey = 'news_read_ids';
  static const _wallPanelExpandedKey = 'wall_panel_expanded';
  static const _wallLiveCameraKey = 'wall_live_camera';
  static const _sliceOnlyOnlineKey = 'slice_only_online_printers';
  static const _sliceOnlyLoadedKey = 'slice_only_loaded_spools';
  static const _labelPrinterUrlKey = 'label_printer_url';
  static const _labelPrintPrefsKey = 'label_print_prefs';
  static const _dashboardViewKey = 'dashboard_view';
  static const _labelPrinterNameKey = 'label_printer_name';
  static const _wallHiddenPrintersKey = 'wall_hidden_printer_ids';

  /// The address signed out of, so the next save can tell a new server.
  static const _signedOutUrlKey = 'signed_out_server_url';
  static const _controllerPrefsKey = 'controller_prefs';
  static const _appearancePrefsKey = 'appearance_prefs';
  static const _watchAppearanceKey = 'watch_appearance';
  static const _wearFaceColoursKey = 'wear_face_colours';
  static const _wearPhoneAccentKey = 'wear_phone_accent';
  static const _tourSeenKey = 'tour_seen';
  static const _customCaKey = 'custom_ca';
  static const _hasClientCertKey = 'has_client_cert';
  static const _hasEdgeAccessKey = 'has_edge_access';
  static const _edgeSessionEndedKey = 'edge_session_ended';
  static const _edgeSessionNotifiedKey = 'edge_session_notified';
  static const _edgeSessionEndedAtKey = 'edge_session_ended_at';
  static const _signInCookieHostKey = 'sign_in_cookie_host';

  final SharedPreferences _prefs;

  /// This repository again, after re-reading what another isolate wrote.
  ///
  /// `SharedPreferences` gives every isolate its own in-memory copy of the file,
  /// so a handle keeps serving the snapshot it was opened with: the maintenance
  /// item the service marked done, the sign-in it saw rejected, the clock the
  /// app has just written down — none of it is visible on the other side until
  /// this. Every read of a value the *other* isolate writes goes through here,
  /// and the ones that forgot it each cost a debugging session.
  Future<SettingsRepository> reloaded() async {
    await _prefs.reload();
    return this;
  }

  /// The same thing where no handle is open yet — a background isolate that was
  /// woken by a notification action rather than started by the app.
  static Future<SettingsRepository> opened() async =>
      SettingsRepository(await SharedPreferences.getInstance()).reloaded();

  /// Absent, empty, unparsable or not an object all read as [fallback].
  T _loadJson<T>(
    String key,
    T fallback,
    T Function(Map<String, dynamic>) fromJson,
  ) {
    final raw = _prefs.getString(key);
    if (raw == null) return fallback;
    try {
      return fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } on Object {
      return fallback;
    }
  }

  Future<void> _saveJson(String key, Map<String, dynamic> json) =>
      _prefs.setString(key, jsonEncode(json));

  Future<void> _setOrRemove(String key, String? value) =>
      value == null ? _prefs.remove(key) : _prefs.setString(key, value);

  ServerProfile? loadProfile() {
    final raw = _prefs.getString(_profileKey);
    if (raw == null) return null;
    try {
      return ServerProfile.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } on Object {
      // Treat corrupted entry as no profile — user will go through
      // setup again instead of crashing.
      return null;
    }
  }

  /// Saving the server already saved (a sign-in after the session lapsed)
  /// keeps what is remembered about it; any other server starts clean.
  Future<void> saveProfile(ServerProfile profile) async {
    final current = loadProfile()?.baseUrl;
    if (current != profile.baseUrl) await _forgetServerState();
    // The wall's hidden printers outlive a sign-out, but not a move to another
    // server, where their ids name other printers.
    final previous = current ?? _prefs.getString(_signedOutUrlKey);
    if (previous != null && previous != profile.baseUrl) {
      await _prefs.remove(_wallHiddenPrintersKey);
      // Counts the duplicate groups of that server's archive.
      await _prefs.remove(_mergeDismissedAtKey);
    }
    await _prefs.remove(_signedOutUrlKey);
    await _prefs.setString(_profileKey, jsonEncode(profile.toJson()));
  }

  Future<void> clearProfile() async {
    final url = loadProfile()?.baseUrl;
    if (url != null) await _prefs.setString(_signedOutUrlKey, url);
    await _forgetServerState();
    await _prefs.remove(_profileKey);
  }

  /// Drops what was cached from the server, and the notification state that names
  /// rows by id: an item or printer id means something only on the server that
  /// issued it, and the next server reuses the numbers. Not the user's own choices keyed the same way (the
  /// wall's hidden printers), which a sign-out must not cost them; see
  /// [saveProfile].
  Future<void> _forgetServerState() async {
    await _prefs.remove(_manifestKey);
    await _prefs.remove(_maintNotifiedKey);
    await _prefs.remove(_filamentWaitNotifiedKey);
    await _prefs.remove(finishAlertKey);
    await _prefs.remove(_maintLogPrinterKey);
    await _prefs.remove(_wearFleetCacheKey);
  }

  static const _manifestKey = 'server_manifest_v1';

  /// The one cached manifest (the answers of the server's own OpenAPI document,
  /// no secret in them). Dropped with the rest of what belongs to a server when
  /// the address changes or the user signs out.
  ManifestStore get manifestStore => _PrefsManifestStore(_prefs);

  /// Not a secret: a CA certificate is public by design. Kept across "change
  /// server" — the setup screen shows it and offers to remove it.
  CustomCa? loadCustomCa() =>
      _loadJson<CustomCa?>(_customCaKey, null, CustomCa.fromJson);

  Future<void> saveCustomCa(CustomCa? ca) =>
      _setOrRemove(_customCaKey, ca == null ? null : jsonEncode(ca.toJson()));

  /// Whether `ClientCertStore` holds a certificate. The certificate itself is a
  /// secret and lives there; this flag spares an install without one the
  /// secure-storage read at start (`loadClientCert`).
  bool loadHasClientCert() => _prefs.getBool(_hasClientCertKey) ?? false;

  Future<void> saveHasClientCert(bool has) => has
      ? _prefs.setBool(_hasClientCertKey, true)
      : _prefs.remove(_hasClientCertKey);

  /// Whether `EdgeAccessStore` holds a gateway credential; the
  /// credential itself is a secret and is not here, as with the certificate.
  bool loadHasEdgeAccess() => _prefs.getBool(_hasEdgeAccessKey) ?? false;

  Future<void> saveHasEdgeAccess(bool has) => has
      ? _prefs.setBool(_hasEdgeAccessKey, true)
      : _prefs.remove(_hasEdgeAccessKey);

  /// The host whose gateway sign-in the gateway stopped
  /// accepting, or null while none has (#72). Written from whichever isolate
  /// noticed, so it lives here and is read through [reloaded]. Cleared by the
  /// next change of the credential: signing in again, or removing it.
  String? loadEdgeSessionEnded() => _prefs.getString(_edgeSessionEndedKey);

  /// Clearing it clears [loadEdgeSessionNotified] and [loadEdgeSessionEndedAt]
  /// with it. [at] is when it was found out, for whoever asks whether it is over.
  Future<void> saveEdgeSessionEnded(String? host, {DateTime? at}) async {
    if (host == null) {
      await _prefs.remove(_edgeSessionNotifiedKey);
      await _prefs.remove(_edgeSessionEndedAtKey);
      await _prefs.remove(_edgeSessionEndedKey);
      return;
    }
    if (at != null) {
      await _prefs.setInt(_edgeSessionEndedAtKey, at.millisecondsSinceEpoch);
    }
    await _prefs.setString(_edgeSessionEndedKey, host);
  }

  /// When the ending was recorded, null for one with no time (or none).
  DateTime? loadEdgeSessionEndedAt() {
    final ms = _prefs.getInt(_edgeSessionEndedAtKey);
    return ms == null
        ? null
        : DateTime.fromMillisecondsSinceEpoch(ms, isUtc: true);
  }

  /// The host the user was told about by a notification (or whose notification
  /// they had switched off). Separate from [loadEdgeSessionEnded] because an
  /// isolate that cannot post still records the ending, and the one that can
  /// must not take that record for "told".
  String? loadEdgeSessionNotified() =>
      _prefs.getString(_edgeSessionNotifiedKey);

  Future<void> saveEdgeSessionNotified(String? host) => host == null
      ? _prefs.remove(_edgeSessionNotifiedKey)
      : _prefs.setString(_edgeSessionNotifiedKey, host);

  /// The host the sign-in window was last opened for, whose cookies it holds. On
  /// disk because the cookies are: a sign-in given up and the app closed leave
  /// them there. Null on an install that has not opened one since.
  String? loadSignInCookieHost() => _prefs.getString(_signInCookieHostKey);

  Future<void> saveSignInCookieHost(String host) =>
      _prefs.setString(_signInCookieHostKey, host);

  /// Whether the guided tour still has to run on its own. Absent on an install
  /// that has not met it either way; see [markTourDue] and
  /// [settleTourForExistingInstall] for how it gets a value.
  bool get tourDue => _prefs.getBool(_tourSeenKey) == false;

  /// The first successful sign-in on this install owes the user the tour.
  /// Later sign-ins (change server) find the key already set and leave it.
  Future<void> markTourDue() async {
    if (!_prefs.containsKey(_tourSeenKey)) {
      await _prefs.setBool(_tourSeenKey, false);
    }
  }

  Future<void> saveTourSeen() => _prefs.setBool(_tourSeenKey, true);

  /// An install that was signed in before the tour existed: its user knows the
  /// app, so the tour waits in Tips instead of starting by itself. Runs on
  /// every start and only ever acts once — a tour cut short by the app being
  /// killed has its key set to `false` and is not mistaken for one of these.
  Future<void> settleTourForExistingInstall() async {
    if (loadProfile() != null && !_prefs.containsKey(_tourSeenKey)) {
      await saveTourSeen();
    }
  }

  /// Whether the remembered login can no longer restore a session on its own,
  /// so the user has to sign in by hand again. Set from wherever that is
  /// noticed — including the background isolate, which is why it lives in prefs
  /// rather than in memory — and read by the dashboard to warn on the next app
  /// open.
  bool loadSignInRequired() => _prefs.getBool(_signInRequiredKey) ?? false;

  /// Which of the two situations it was. Meaningless while
  /// [loadSignInRequired] is false; a missing or unknown value degrades to
  /// [SignInReason.credentialsRejected], the case that existed before the
  /// reason was recorded at all.
  SignInReason loadSignInReason() =>
      SignInReason.fromName(_prefs.getString(_signInReasonKey));

  Future<void> saveSignInRequired(
    bool required, {
    SignInReason reason = SignInReason.credentialsRejected,
  }) async {
    if (!required) {
      await _prefs.remove(_signInRequiredKey);
      await _prefs.remove(_signInReasonKey);
      return;
    }
    await _prefs.setBool(_signInRequiredKey, true);
    await _prefs.setString(_signInReasonKey, reason.name);
  }

  /// Whether to monitor prints in the background (foreground service). Enabled by default —
  /// notification reliability is the priority; user can disable to remove the persistent
  /// notification at the cost of potentially missing print start events in the background.
  bool loadBgMonitoringEnabled() => _prefs.getBool(_bgMonitoringKey) ?? true;

  Future<void> saveBgMonitoringEnabled(bool enabled) =>
      _prefs.setBool(_bgMonitoringKey, enabled);

  /// The platform's 12/24-hour switch, as the UI last saw it. It travels through
  /// preferences because the only isolate that can read the switch is the one
  /// with a view attached: the foreground service gets a bare engine, where the
  /// setting is not missing but *wrong* — a default `false` that spelled every
  /// notification ETA in AM/PM on a 24-hour phone.
  ///
  /// Null until an install has run a version that writes it, and null is not
  /// "12-hour": `DateTimeFormats` then follows the locale's own convention.
  bool? loadUse24HourClock() => _prefs.getBool(_clock24hKey);

  Future<void> saveUse24HourClock(bool use24Hour) =>
      _prefs.setBool(_clock24hKey, use24Hour);

  /// Whether the user has waved off the "archived without its 3MF" nudge.
  ///
  /// One-shot and permanent, like the web's own `localStorage` flag: fixing the
  /// cause stops new fallbacks anyway, so there is nothing to re-warn about.
  /// Absent — which is every install that upgrades into this — reads as not
  /// dismissed, so the banner appears once and only if the server says there is
  /// something to say.
  bool loadNo3mfDismissed() => _prefs.getBool(_no3mfDismissedKey) ?? false;

  Future<void> saveNo3mfDismissed() => _prefs.setBool(_no3mfDismissedKey, true);

  /// How many duplicate groups there were when the merge banner was dismissed;
  /// it comes back once there are more (as the web's `archiveMergeBannerDismissed`).
  int? loadMergeDismissedAt() => _prefs.getInt(_mergeDismissedAtKey);

  Future<void> saveMergeDismissedAt(int groups) =>
      _prefs.setInt(_mergeDismissedAtKey, groups);

  /// Whether the spool scanner last read NFC rather than the camera, so it opens
  /// on the one that was used. Absent reads as the camera, the only way it
  /// scanned before NFC. A choice of this device, kept across servers.
  bool loadSpoolScanNfc() => _prefs.getBool(_spoolScanNfcKey) ?? false;

  Future<void> saveSpoolScanNfc(bool nfc) =>
      _prefs.setBool(_spoolScanNfcKey, nfc);

  /// The printer whose maintenance log was open last, so the log opens on it
  /// again. Null until one was opened. A printer id means something only on the
  /// server that issued it, so a new server forgets it.
  int? loadMaintenanceLogPrinter() => _prefs.getInt(_maintLogPrinterKey);

  Future<void> saveMaintenanceLogPrinter(int printerId) =>
      _prefs.setInt(_maintLogPrinterKey, printerId);

  /// Whether dashboard printer cards open collapsed. Absent reads as expanded,
  /// the only look installs had before the setting existed.
  bool loadPrinterCardsCollapsed() =>
      _prefs.getBool(_printerCardsCollapsedKey) ?? false;

  Future<void> savePrinterCardsCollapsed(bool collapsed) =>
      _prefs.setBool(_printerCardsCollapsedKey, collapsed);

  /// How printer cards draw the AMS. Absent reads as what the older compact
  /// switch said (the list when it was never turned on), so an install that
  /// chose before the three views keeps its choice.
  AmsView loadAmsView() {
    final wire = _prefs.getString(_amsViewKey);
    return AmsView.fromStored(
      wire,
      legacyCompact:
          wire == null && (_prefs.getBool(_compactAmsLayoutKey) ?? false),
    );
  }

  /// Throws when the write does not land, like [savePrinterCardLayout]. The
  /// per-printer switches an earlier version kept, and its compact flag, are
  /// forgotten with it: the card has no switch of its own any more, and the
  /// choice made here is the one that counts. That clean-up is best effort, so
  /// a failure of it cannot undo a choice already written.
  Future<void> saveAmsView(AmsView view) async {
    if (!await _prefs.setString(_amsViewKey, view.wire)) {
      throw StateError('AMS view was not written');
    }
    for (final key in [_compactAmsPrintersKey, _compactAmsLayoutKey]) {
      try {
        await _prefs.remove(key);
      } catch (_) {
        // The old key is dead weight, not state.
      }
    }
  }

  /// How printer cards are laid out. Absent or unknown reads as the standard
  /// card, which is what every earlier version drew.
  PrinterCardLayout loadPrinterCardLayout() =>
      PrinterCardLayout.fromWire(_prefs.getString(_printerCardLayoutKey));

  /// Throws when the write does not land: on Android a failed write is a `false`,
  /// not an error, and the choice would look kept until the next start.
  Future<void> savePrinterCardLayout(PrinterCardLayout layout) async {
    if (!await _prefs.setString(_printerCardLayoutKey, layout.wire)) {
      throw StateError('printer card layout was not written');
    }
  }

  /// Whether wall mode holds the screen on. Absent reads as on: an always-on
  /// view is what the mode is for.
  /// Base URL of the label print server, or null while none is chosen. Not a
  /// secret: the server has no authentication.
  String? loadLabelPrinterUrl() => _prefs.getString(_labelPrinterUrlKey);

  Future<void> saveLabelPrinterUrl(String? url) =>
      _setOrRemove(_labelPrinterUrlKey, url);

  /// The mDNS instance name of the chosen label print server, kept so its
  /// address can be found again when the router hands it a new one. Null for an
  /// address typed by hand.
  String? loadLabelPrinterName() => _prefs.getString(_labelPrinterNameKey);

  Future<void> saveLabelPrinterName(String? name) =>
      _setOrRemove(_labelPrinterNameKey, name);

  LabelPrintPrefs loadLabelPrintPrefs() => _loadJson(
    _labelPrintPrefsKey,
    const LabelPrintPrefs(),
    LabelPrintPrefs.fromJson,
  );

  Future<void> saveLabelPrintPrefs(LabelPrintPrefs prefs) =>
      _saveJson(_labelPrintPrefsKey, prefs.toJson());

  /// The dashboard's filters, sort and folded sections as one JSON object —
  /// empty when nothing was saved or it cannot be read.
  Map<String, dynamic> loadDashboardView() =>
      _loadJson(_dashboardViewKey, const <String, dynamic>{}, (json) => json);

  Future<void> saveDashboardView(Map<String, dynamic> view) =>
      _saveJson(_dashboardViewKey, view);

  /// Whether the app reads the DoYouHost news feed. On until the user says
  /// otherwise: off means no request to that host at all.
  bool loadNewsEnabled() => _prefs.getBool(_newsEnabledKey) ?? true;

  Future<void> saveNewsEnabled(bool on) => _prefs.setBool(_newsEnabledKey, on);

  /// The usage-statistics consent and the days not yet sent, as the one JSON
  /// string `app_usage` keeps. Absent until the user is asked.
  String? loadUsageStats() => _prefs.getString(_usageStatsKey);

  Future<void> saveUsageStats(String json) =>
      _prefs.setString(_usageStatsKey, json);

  /// The ids of the news posts the user has opened. Kept here and not on a
  /// server: the feed is the same for everyone and knows nobody.
  Set<String> loadNewsRead() => {
    ..._prefs.getStringList(_newsReadKey) ?? const <String>[],
  };

  Future<void> saveNewsRead(Set<String> ids) =>
      _prefs.setStringList(_newsReadKey, ids.toList()..sort());

  bool loadWallKeepAwake() => _prefs.getBool(_wallKeepAwakeKey) ?? true;

  Future<void> saveWallKeepAwake(bool on) =>
      _prefs.setBool(_wallKeepAwakeKey, on);

  /// The wall panel's last expand/collapse choice on this device. Null until
  /// the user makes one, and then the screen width decides.
  bool? loadWallPanelExpanded() => _prefs.getBool(_wallPanelExpandedKey);

  Future<void> saveWallPanelExpanded(bool expanded) =>
      _prefs.setBool(_wallPanelExpandedKey, expanded);

  /// Whether wall tiles stream their cameras. Absent reads as on.
  bool loadWallLiveCamera() => _prefs.getBool(_wallLiveCameraKey) ?? true;

  Future<void> saveWallLiveCamera(bool on) =>
      _prefs.setBool(_wallLiveCameraKey, on);

  /// The single-printer controller's settings; absent or unreadable reads as
  /// the defaults.
  ControllerPrefs loadControllerPrefs() => _loadJson(
    _controllerPrefsKey,
    const ControllerPrefs(),
    ControllerPrefs.fromJson,
  );

  Future<void> saveControllerPrefs(ControllerPrefs prefs) =>
      _saveJson(_controllerPrefsKey, prefs.toJson());

  /// The accent and light/dark choice; absent or unreadable reads as the
  /// defaults, which are the look the app had before the choice existed.
  AppearancePrefs loadAppearancePrefs() => _loadJson(
    _appearancePrefsKey,
    const AppearancePrefs(),
    AppearancePrefs.fromJson,
  );

  Future<void> saveAppearancePrefs(AppearancePrefs prefs) =>
      _saveJson(_appearancePrefsKey, prefs.toJson());

  /// PHONE side: what a paired watch is told to colour itself with.
  WatchAppearance loadWatchAppearance() => _loadJson(
    _watchAppearanceKey,
    const WatchAppearance(),
    WatchAppearance.fromJson,
  );

  Future<void> saveWatchAppearance(WatchAppearance value) =>
      _saveJson(_watchAppearanceKey, value.toJson());

  /// WATCH side: whether the phone told the watch to take its colours from
  /// its face.
  bool loadWearFaceColours() => _prefs.getBool(_wearFaceColoursKey) ?? false;

  Future<void> saveWearFaceColours(bool value) =>
      _prefs.setBool(_wearFaceColoursKey, value);

  /// WATCH side: the accent the phone last sent, kept so the first frame
  /// already wears it. Null, also for a damaged entry, is the green brand.
  AccentPreset? loadWearPhoneAccent() {
    final raw = _prefs.getString(_wearPhoneAccentKey);
    if (raw == null) return null;
    try {
      final json = jsonDecode(raw) as Map<String, dynamic>;
      return (
        seed: Color(json['seed'] as int),
        // As the codec reads it: an unknown variant still draws the seed.
        variant:
            DynamicSchemeVariant.values.asNameMap()[json['variant']] ??
            DynamicSchemeVariant.tonalSpot,
      );
    } on Object {
      return null;
    }
  }

  Future<void> saveWearPhoneAccent(AccentPreset? accent) => accent == null
      ? _prefs.remove(_wearPhoneAccentKey)
      : _prefs.setString(
          _wearPhoneAccentKey,
          jsonEncode({
            'seed': accent.seed.toARGB32(),
            'variant': accent.variant.name,
          }),
        );

  /// The slice form's two filters (#3172), remembered on this device as the
  /// web remembers them per browser. Absent reads as off, as there.
  bool loadSliceOnlyOnline() => _prefs.getBool(_sliceOnlyOnlineKey) ?? false;

  Future<void> saveSliceOnlyOnline(bool on) =>
      _prefs.setBool(_sliceOnlyOnlineKey, on);

  bool loadSliceOnlyLoaded() => _prefs.getBool(_sliceOnlyLoadedKey) ?? false;

  Future<void> saveSliceOnlyLoaded(bool on) =>
      _prefs.setBool(_sliceOnlyLoadedKey, on);

  /// Printers this device keeps off its wall. A local choice only: the server
  /// and the dashboard never see it. An id the server no longer has is simply
  /// never matched, so a deleted printer needs no cleanup.
  Set<int> loadWallHiddenPrinters() => {
    for (final id in _prefs.getStringList(_wallHiddenPrintersKey) ?? const [])
      ?int.tryParse(id),
  };

  Future<void> saveWallHiddenPrinters(Set<int> ids) => _prefs.setStringList(
    _wallHiddenPrintersKey,
    [for (final id in ids) '$id'],
  );

  /// How many printers the demo runs a print on. Read by both isolates: the UI
  /// sets it, the service re-reads it on [BackgroundSync.demoPrinters].
  int loadDemoPrintingCount() =>
      _prefs.getInt(_demoPrintingKey) ?? DemoBackend.defaultPrintingPrinters;

  Future<void> saveDemoPrintingCount(int count) =>
      _prefs.setInt(_demoPrintingKey, count);

  /// Notification preferences (which events, what thresholds). Stored as a single
  /// JSON string so the background isolate parses it the same way as the UI.
  /// Corrupted/missing → defaults.
  NotificationPrefs loadNotificationPrefs() =>
      NotificationPrefs.decode(_prefs.getString(_notifPrefsKey));

  Future<void> saveNotificationPrefs(NotificationPrefs prefs) =>
      _prefs.setString(_notifPrefsKey, prefs.encode());

  /// Set of maintenance task IDs for which we've already sent an "overdue" alert.
  /// Dedup for periodic background monitor: survives isolate restarts (no re-spam),
  /// and items stop being due after perform and are removed from here (re-arm).
  /// Corrupted entry → empty set.
  Set<int> loadNotifiedMaintenanceDueIds() {
    final raw = _prefs.getStringList(_maintNotifiedKey);
    if (raw == null) return <int>{};
    return {for (final s in raw) int.tryParse(s) ?? -1}..remove(-1);
  }

  /// Refused once [serverUrl] is not the saved server: the caller began on a
  /// server the app has since left, and its ids would silence the same numbers
  /// on the new one. Callers reload first; the profile is the other isolate's.
  Future<void> saveNotifiedMaintenanceDueIds(
    Set<int> ids, {
    required String serverUrl,
  }) async {
    if (loadProfile()?.baseUrl != serverUrl) return;
    await _prefs.setStringList(_maintNotifiedKey, [
      for (final id in ids) id.toString(),
    ]);
  }

  /// The queued jobs already alerted about waiting for filament, oldest first.
  Set<String> loadNotifiedFilamentWaits() => {
    ...?_prefs.getStringList(_filamentWaitNotifiedKey),
  };

  /// Refused for a server the app has left, like [saveNotifiedMaintenanceDueIds].
  Future<void> saveNotifiedFilamentWaits(
    Set<String> keys, {
    required String serverUrl,
  }) async {
    if (loadProfile()?.baseUrl != serverUrl) return;
    await _prefs.setStringList(_filamentWaitNotifiedKey, keys.toList());
  }

  /// Whether maintenance state changed outside the UI (action "Mark Done" from notification,
  /// handled in background isolate) and needs screen refresh. Signal between callback isolate
  /// and UI — UI must call `reload()` on prefs before reading, as the write came from another isolate.
  bool maintenanceDirty() => _prefs.getBool(_maintDirtyKey) ?? false;

  Future<void> setMaintenanceDirty(bool dirty) => dirty
      ? _prefs.setBool(_maintDirtyKey, true)
      : _prefs.remove(_maintDirtyKey);

  /// Print toggles the user last sent with a new job — what the print form
  /// starts from, so a preference like "no flow calibration" survives instead of
  /// being re-clicked per print. Missing/corrupted → [PrintOptions.initial].
  PrintOptions loadPrintOptions() =>
      PrintOptions.decode(_prefs.getString(_printOptionsKey));

  Future<void> savePrintOptions(PrintOptions options) =>
      _prefs.setString(_printOptionsKey, options.encode());

  /// Swatch codes (filament definitions with assigned codes) — local data stored as a single
  /// JSON string (list of objects). Missing/corrupted → empty list. See [SwatchCode].
  List<SwatchCode> loadSwatchCodes() {
    final raw = _prefs.getString(_swatchCodesKey);
    if (raw == null || raw.isEmpty) return const [];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return const [];
      final out = <SwatchCode>[];
      for (final e in decoded) {
        if (e is Map<String, dynamic>) {
          try {
            out.add(SwatchCode.fromJson(e));
          } on Object {
            continue;
          }
        }
      }
      return out;
    } on Object {
      return const [];
    }
  }

  Future<void> saveSwatchCodes(List<SwatchCode> codes) => _prefs.setString(
    _swatchCodesKey,
    jsonEncode([for (final c in codes) c.toJson()]),
  );

  /// The bug-report recording in progress, over the preferences key this app
  /// already used. The id doubles as the on/off flag — the background isolate
  /// reads it to decide whether to write its own log stream, and a separate
  /// bool would be a second thing to keep in sync across isolates. Callers in
  /// another isolate must [reloaded] first: the write came from the UI one.
  DiagnosticsSessionStore get diagnosticsSessions =>
      SharedPreferencesSessionStore(_prefs);

  String? loadDiagnosticsSession() => diagnosticsSessions.loadSession();

  Future<void> saveDiagnosticsSession(String? session) =>
      diagnosticsSessions.saveSession(session);

  /// Which watch-relay responder is listening, as `<pid>:<nonce>` —
  /// `WearRelayClaim` has the why for both halves. Also read natively, as
  /// `flutter.wear_relay_claim` in `FlutterSharedPreferences`
  /// (`WearRelayListenerService.kt`, which only reads the pid): rename it here
  /// and the phone stops waking up for the watch, with nothing to show for it.
  /// `wear_relay_native_contract_test` is what notices.
  String? loadWearRelayClaim() => _prefs.getString(_wearRelayClaimKey);

  Future<void> saveWearRelayClaim(String? claim) =>
      _setOrRemove(_wearRelayClaimKey, claim);

  /// The watch's last fleet, so a cold start paints it instead of a spinner —
  /// see `WearFleetCache`, which owns the shape stored here.
  String? loadWearFleetCache() => _prefs.getString(_wearFleetCacheKey);

  Future<void> saveWearFleetCache(String value) =>
      _prefs.setString(_wearFleetCacheKey, value);
}

class _PrefsManifestStore implements ManifestStore {
  _PrefsManifestStore(this._prefs);

  final SharedPreferences _prefs;

  @override
  String? read() => _prefs.getString(SettingsRepository._manifestKey);

  @override
  Future<void> write(String? value) => value == null
      ? _prefs.remove(SettingsRepository._manifestKey)
      : _prefs.setString(SettingsRepository._manifestKey, value);
}
