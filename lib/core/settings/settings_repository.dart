import 'dart:convert';

import 'package:app_diagnostics/app_diagnostics.dart';
import 'package:app_server/app_server.dart' show TransportTable;
import 'package:app_util/app_util.dart' show CustomCa;
import 'package:collection/collection.dart';
import 'package:material_ui/material_ui.dart' show Color, DynamicSchemeVariant;
import 'package:shared_preferences/shared_preferences.dart';

import '../api/capabilities/server_manifest_repository.dart' show ManifestStore;
import '../auth/credentials_store.dart';
import '../demo/demo_backend.dart';
import '../models/swatch_code.dart';
import '../notifications/notification_prefs.dart';
import '../notifications/server_alerts.dart' show alertSlotCount;
import '../theme/app_brand.dart' show AccentPreset;
import 'appearance_prefs.dart';
import 'controller_prefs.dart';
import 'label_print_prefs.dart';
import 'print_options.dart';
import 'ams_view.dart';
import 'printer_card_layout.dart';
import 'server_keys.dart';
import 'server_names.dart';
import 'server_profile.dart';
import 'sign_in_reason.dart';

/// Persistence of server profile in SharedPreferences.
/// URL and auth mode are not secrets — CredentialsStore holds those.
class SettingsRepository {
  SettingsRepository(this._prefs);

  static const _profileKey = ServerKeys.profileKey;
  static const _signInRequiredKey = 'sign_in_required';
  static const _signInReasonKey = 'sign_in_reason';
  static const _bgMonitoringKey = 'bg_monitoring_enabled';
  static const _notifPrefsKey = 'notification_prefs';
  static const _maintNotifiedKey = 'maintenance_notified_due_ids';
  static const _filamentWaitNotifiedKey = 'filament_wait_notified';
  static const _maintDirtyKey = 'maintenance_dirty';
  static const _maintLogPrinterKey = 'maintenance_log_printer';
  static const _spoolScanNfcKey = 'spool_scan_nfc';

  /// The alarm's exclusions of a server that does not own the bare names; the
  /// owner's are where they always were, inside [_notifPrefsKey].
  static const _alarmExclusionsKey = 'alarm_exclusions';

  /// `FinishAlertMemory`'s entry; named here because a sign-out clears it.
  static const finishAlertKey = 'finish_alert_last';

  /// Which server has which slot of the alert ids (`alertIdIn`): the ids of the
  /// servers, each at its slot.
  static const _alertSlotsKey = 'alert_slots';
  static const _alertsMutedKey = 'alerts_muted';
  static const _appInFrontKey = 'app_in_front';

  /// What `FailureAnalysisCache`'s entries begin with; here for the same reason.
  static const failureCachePrefix = 'failure_analysis_cache_';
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
  static const _groupSpoolsKey = 'inventory_group_spools';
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

  /// The saved servers besides the selected one, as a JSON list in the order they
  /// were added. May hold an older copy of the selected one, which keeps its place.
  static const _othersKey = 'other_servers';

  /// The ids of the servers signed out of, for the watch to follow. Kept until the
  /// next sign-in there: the watch may be asleep for days, and is told the state,
  /// not the event.
  static const _signedOutIdsKey = 'signed_out_server_ids';

  /// The servers a sign-out has begun to forget and not finished with.
  static const _signOutPendingKey = 'sign_out_pending';

  /// The servers a sign-in may have stored secrets of and not saved yet.
  static const _signInPendingKey = 'sign_in_pending';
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

  /// The secure storage, for an isolate without Riverpod: which server owns its
  /// bare names is in these preferences.
  CredentialsVault get credentials => SecureCredentialsVault(() => _prefs);

  ServerProfile? loadProfile() => ServerKeys.savedProfile(_prefs);

  /// Every saved server: the selected one first, the others in the order they were
  /// added.
  List<ServerProfile> loadServers() {
    final selected = loadProfile();
    return [
      ?selected,
      for (final server in _loadOthers())
        if (server.id != selected?.id) server,
    ];
  }

  /// Whether any saved server is more than the demo.
  bool get hasRealServer => loadServers().any((server) => !server.isDemo);

  ServerProfile? loadServer(String? id) =>
      loadServers().firstWhereOrNull((server) => server.id == id);

  /// An entry that cannot be read costs itself, not the others.
  List<ServerProfile> _loadOthers() {
    final List<Object?> stored;
    try {
      stored = jsonDecode(_prefs.getString(_othersKey) ?? '[]') as List;
    } on Object {
      return const [];
    }
    final servers = <String, ServerProfile>{};
    for (final entry in stored) {
      try {
        final server = ServerProfile.fromJson(entry! as Map<String, dynamic>);
        servers.putIfAbsent(server.id, () => server);
      } on Object {
        continue;
      }
    }
    return [...servers.values];
  }

  /// A write that did not land must stop what comes after it: the next one may
  /// overwrite the only other copy.
  Future<void> _saveOthers(List<ServerProfile> servers) async {
    final done = servers.isEmpty
        ? !_prefs.containsKey(_othersKey) || await _prefs.remove(_othersKey)
        : await _prefs.setString(
            _othersKey,
            jsonEncode([for (final server in servers) server.toJson()]),
          );
    if (!done) throw StateError('the saved servers were not written');
  }

  /// The server signed out of by a version that noted only its address; null once
  /// another sign-in was saved.
  ServerProfile? loadSignedOut() {
    final url = _prefs.getString(ServerKeys.signedOutUrlKey);
    return url == null
        ? null
        : ServerProfile(baseUrl: url, authMode: AuthMode.none);
  }

  /// The names of what belongs to [serverId], by default the selected server.
  ServerKeys _keys([String? serverId]) =>
      ServerKeys.of(_prefs, serverId ?? (loadProfile() ?? loadSignedOut())?.id);

  /// The saved server with an address at the origin of [url], and that address. TLS
  /// and a gateway see no more of an address than that.
  ({ServerProfile server, TlsSlot slot})? serverOn(String url) {
    bool same(String? saved) =>
        saved != null &&
        TransportTable.originOf(Uri.parse(saved)) ==
            TransportTable.originOf(Uri.parse(url));
    for (final server in loadServers()) {
      if (same(server.baseUrl)) {
        return (server: server, slot: server.defaultSlot);
      }
      if (same(server.localUrl)) {
        return (server: server, slot: server.localSlot);
      }
    }
    return null;
  }

  /// The id of the server at [baseUrl]: the one it is known by, or a new one.
  /// Asked before a sign-in, whose secrets are stored under it.
  String serverIdFor(String baseUrl) {
    final known = [...loadServers(), ?loadSignedOut()];
    for (final server in known) {
      if (server.baseUrl == baseUrl) return server.id;
    }
    final tag = serverTag(baseUrl);
    var id = tag;
    // A server that has moved keeps the digest of the address it began with.
    for (var n = 2; known.any((server) => server.id == id); n++) {
      id = '$tag-$n';
    }
    return id;
  }

  /// Writes down the id of a server saved before ids existed. Every reader
  /// derives the same one until then, so an update may be interrupted anywhere.
  Future<void> settleServerIds() async {
    await _settleOwner();
    final profile = loadProfile();
    if (profile == null) {
      // Lost or damaged, with other servers saved: the first of them, as after a
      // removal. The setup would otherwise be all there is, and no way to them.
      final next = _loadOthers().firstOrNull;
      if (next != null) await _writeProfile(next);
    } else if (profile.assignedId == null) {
      await _writeProfile(profile);
    }
    await _settleAlertSlots();
  }

  /// Before any profile with an id: one found without [ServerKeys.ownerKey] would
  /// be looked up under its own names, and its secrets are under the bare ones.
  Future<void> _settleOwner({String? firstServer}) async {
    if (_prefs.containsKey(ServerKeys.ownerKey)) return;
    var owner = ServerKeys.ownerBeforeIds(_prefs);
    if (owner == null) {
      if (firstServer == null) return;
      await _adoptLeftovers(firstServer);
      owner = '';
    }
    if (!await _prefs.setString(ServerKeys.ownerKey, owner)) {
      throw StateError('the owner of the unscoped names was not written');
    }
  }

  /// What 1.0.0 left behind on a sign-out, which did not say from which server:
  /// the next one signed in to gets it, as it did then.
  Future<void> _adoptLeftovers(String serverId) async {
    final keys = ServerKeys(serverId, owner: '');
    for (final key in const [
      _dashboardViewKey,
      _wallHiddenPrintersKey,
      _no3mfDismissedKey,
      _mergeDismissedAtKey,
    ]) {
      switch (_prefs.get(key)) {
        case final bool value:
          await _prefs.setBool(keys(key), value);
        case final int value:
          await _prefs.setInt(keys(key), value);
        case final String value:
          await _prefs.setString(keys(key), value);
        case List<Object?> _:
          await _prefs.setStringList(keys(key), _prefs.getStringList(key)!);
      }
    }
    await _saveAlarmExclusions(
      keys,
      NotificationPrefs.decode(_prefs.getString(_notifPrefsKey)).alarm,
    );
  }

  Future<void> _writeProfile(ServerProfile profile) async {
    if (!await _prefs.setString(_profileKey, jsonEncode(profile.toJson()))) {
      throw StateError('the selected server was not written');
    }
  }

  /// Makes [given] the selected server and answers it as stored, with its id. The
  /// one selected until now stays saved, with what is remembered about it.
  Future<ServerProfile> saveProfile(ServerProfile given) async {
    final profile = given.withId(
      given.assignedId ?? serverIdFor(given.baseUrl),
    );
    await _settleOwner(firstServer: profile.id);
    // Signed in to it again: what is stored for it now is the new sign-in's. Before
    // the profile, or the next start would take it for the one to forget.
    if (loadSignOutPending().contains(profile.id)) {
      await saveSignInPending(profile.id, true);
      await saveSignOutPending(profile.id, false);
    }
    final left = loadProfile();
    if (left != null && left.id != profile.id) {
      await _saveOthers(_put(_loadOthers(), left));
    }
    await _writeProfile(profile);
    await _settleAlertSlots();
    await saveSignInPending(profile.id, false);
    if (_prefs.containsKey(ServerKeys.signedOutUrlKey)) {
      await _prefs.remove(ServerKeys.signedOutUrlKey);
    }
    if (_storedSignedOutIds().contains(profile.id)) {
      await _saveSignedOutIds(_storedSignedOutIds()..remove(profile.id));
    }
    return profile;
  }

  /// [server] in the place of its older copy, or last.
  static List<ServerProfile> _put(
    List<ServerProfile> servers,
    ServerProfile server,
  ) {
    final at = servers.indexWhere((s) => s.id == server.id);
    return at < 0 ? [...servers, server] : ([...servers]..[at] = server);
  }

  /// Changes what is saved of a server, selected or not. Nothing for one that is
  /// not saved: a late change must not bring back what was removed.
  Future<void> updateServer(ServerProfile server) async {
    if (loadProfile()?.id == server.id) return _writeProfile(server);
    if (loadServer(server.id) == null) return;
    await _saveOthers(_put(_loadOthers(), server));
  }

  /// Takes the server out of the list with everything in these preferences that is
  /// its own, the user's choices included; the next saved one is then selected. Its
  /// secrets and certificates are `forgetServerAccess`'s, which [loadSignOutPending] asks
  /// for until they are gone.
  ///
  /// Killed anywhere, it does the rest when called again.
  Future<void> removeServer(String id) async {
    await _settleOwner();
    final left = loadServer(id);
    if (left != null) {
      await saveSignOutPending(id, true);
      // The demo is not the phone's to end: a watch starts its own.
      if (!left.isDemo) {
        await _saveSignedOutIds(_storedSignedOutIds()..add(id));
      }
      final others = _loadOthers();
      if (others.any((server) => server.id == id)) {
        await _saveOthers([
          for (final server in others)
            if (server.id != id) server,
        ]);
      }
      if (loadProfile()?.id == id) {
        final next = _loadOthers().firstOrNull;
        next == null
            ? await _prefs.remove(_profileKey)
            : await _writeProfile(next);
      }
    }
    await _forgetServerState(id);
  }

  /// The slots with every saved server in one. Worked out the same by every isolate
  /// until they are written down.
  ///
  /// A removed server keeps its slot until all are taken: an alert of it may still
  /// be on the screen, and the same server signed in to again finds its own.
  List<String> _alertSlots() {
    final slots = [...?_prefs.getStringList(_alertSlotsKey)];
    if (slots.isEmpty) {
      final owner = ServerKeys.of(_prefs, null).owner ?? '';
      if (owner.isNotEmpty) slots.add(owner);
    }
    final servers = loadServers();
    for (final server in servers) {
      if (slots.contains(server.id)) continue;
      if (slots.length < alertSlotCount) {
        slots.add(server.id);
        continue;
      }
      final free = slots.indexWhere(
        (id) => !servers.any((server) => server.id == id),
      );
      if (free >= 0) slots[free] = server.id;
    }
    return slots;
  }

  Future<void> _settleAlertSlots() async {
    final slots = _alertSlots();
    if (slots.length == _prefs.getStringList(_alertSlotsKey)?.length &&
        slots.equals(_prefs.getStringList(_alertSlotsKey)!)) {
      return;
    }
    await _prefs.setStringList(_alertSlotsKey, slots);
  }

  /// Which alert ids are [serverId]'s, selected or not. One that was removed still
  /// has an answer, for taking its alerts away.
  int alertSlot(String serverId) {
    final slot = _alertSlots().indexOf(serverId);
    // shortcut: servers past the 21st share the last slot, where one alert may
    // replace another's; narrow `alertSlotWidth` if anybody saves that many.
    return slot < 0 ? alertSlotCount - 1 : slot;
  }

  /// What an alert of [serverId] calls it, null while no other one is saved.
  String? alertServerName(String serverId) {
    final servers = loadServers();
    return servers.length < 2 ? null : serverNames(servers)[serverId];
  }

  /// Whether the user switched [serverId]'s alerts off: the service then does not
  /// watch it at all.
  bool loadAlertsMuted(String serverId) =>
      _prefs.getBool(_keys(serverId)(_alertsMutedKey)) ?? false;

  /// Nothing for a server that is not saved, or it would be left behind.
  Future<void> saveAlertsMuted(String serverId, bool muted) async {
    if (loadServer(serverId) == null) return;
    await _flag(_keys(serverId)(_alertsMutedKey), muted);
  }

  /// The servers the background service watches, the selected one first. The demo
  /// only while it is the one selected: its prints are not the user's.
  List<ServerProfile> loadWatchedServers() {
    final selected = loadProfile()?.id;
    return [
      for (final server in loadServers())
        if (!loadAlertsMuted(server.id) &&
            (!server.isDemo || server.id == selected))
          server,
    ];
  }

  /// Whether the app is on screen and sees to the selected server itself. Written by
  /// the app before it tells the service, which then leaves that one alone.
  bool loadAppInFront() => _prefs.getBool(_appInFrontKey) ?? false;

  Future<void> saveAppInFront(bool inFront) => _flag(_appInFrontKey, inFront);

  /// [loadWatchedServers] without the one the app in front sees to.
  List<ServerProfile> loadServiceServers() {
    final selected = loadAppInFront() ? loadProfile()?.id : null;
    return [
      for (final server in loadWatchedServers())
        if (server.id != selected) server,
    ];
  }

  /// Ids and host names never hold a comma; one alone is what was stored before
  /// there could be several.
  Set<String> _loadPending(String key) => {
    for (final id in (_prefs.getString(key) ?? '').split(','))
      if (id.isNotEmpty) id,
  };

  Future<void> _savePending(String key, String id, bool pending) async {
    final ids = _loadPending(key);
    if (pending ? !ids.add(id) : !ids.remove(id)) return;
    final done = ids.isEmpty
        ? await _prefs.remove(key)
        : await _prefs.setString(key, ids.join(','));
    // What it marks must not begin without it, and a server signed in to again must
    // not be forgotten at the next start.
    if (!done && (pending || key == _signOutPendingKey)) {
      throw StateError('$key was not written');
    }
  }

  Set<String> loadSignOutPending() => _loadPending(_signOutPendingKey);

  Future<void> saveSignOutPending(String serverId, bool pending) =>
      _savePending(_signOutPendingKey, serverId, pending);

  Set<String> loadSignInPending() => _loadPending(_signInPendingKey);

  /// Whether certificates or a gateway credential are stored under names of
  /// [serverId]'s own, not the draft's.
  bool hasOwnTls(String serverId) {
    final TlsSlot slot = (serverId: serverId, local: false);
    return tlsNames(slot)('') != tlsNames(draftTlsSlot)('') &&
        (loadCustomCa(slot) != null ||
            loadHasClientCert(slot) ||
            loadHasEdgeAccess(slot));
  }

  Future<void> saveSignInPending(String serverId, bool pending) =>
      _savePending(_signInPendingKey, serverId, pending);

  Set<String> _storedSignedOutIds() => {
    ...?_prefs.getStringList(_signedOutIdsKey),
  };

  /// Never one that is saved, whichever write the process died between.
  Set<String> loadSignedOutIds() =>
      _storedSignedOutIds()
        ..removeAll([for (final server in loadServers()) server.id]);

  Future<void> _saveSignedOutIds(Set<String> ids) => ids.isEmpty
      ? _prefs.remove(_signedOutIdsKey)
      : _prefs.setStringList(_signedOutIdsKey, [...ids]);

  /// Everything stored through [_keys] for [serverId], but for what `tlsNames`
  /// names: that goes with the secrets it points at.
  Future<void> _forgetServerState(String serverId) async {
    final keys = _keys(serverId);
    for (final key in [
      for (final key in const [
        _manifestKey,
        _maintNotifiedKey,
        _filamentWaitNotifiedKey,
        finishAlertKey,
        _maintLogPrinterKey,
        _wearFleetCacheKey,
        _maintDirtyKey,
        _signInRequiredKey,
        _signInReasonKey,
        _no3mfDismissedKey,
        _mergeDismissedAtKey,
        _wallHiddenPrintersKey,
        _dashboardViewKey,
        _alarmExclusionsKey,
        _alertsMutedKey,
      ])
        keys(key),
      for (final stored in _prefs.getKeys())
        if (stored.startsWith(failureCachePrefix) && keys.owns(stored)) stored,
    ]) {
      if (_prefs.containsKey(key)) await _prefs.remove(key);
    }
    if (keys.bare && _prefs.containsKey(_notifPrefsKey)) {
      final prefs = NotificationPrefs.decode(_prefs.getString(_notifPrefsKey));
      if (prefs.alarm.excludedPrinters.isNotEmpty ||
          prefs.alarm.excludedLocations.isNotEmpty) {
        await _prefs.setString(
          _notifPrefsKey,
          _withExclusionsOf(prefs, const AlarmPrefs()).encode(),
        );
      }
    }
  }

  static const _manifestKey = 'server_manifest_v1';

  /// The cached manifest of [serverId] (the answers of its own OpenAPI document,
  /// no secret in them). Dropped when the user signs out of it.
  ManifestStore manifestStore(String? serverId) =>
      _PrefsManifestStore(_prefs, _keys(serverId)(_manifestKey));

  /// The slot of the selected server's default address, or the draft.
  TlsSlot get defaultTlsSlot => (serverId: loadProfile()?.id, local: false);

  /// How a stored value of [slot] is called, in the preferences and in the secure
  /// storage. The server from before ids keeps the bare names for its default
  /// address, as [ServerKeys] says. The draft has them where they are nobody's:
  /// what an earlier version left without a server is there.
  String Function(String key) tlsNames(TlsSlot slot) {
    final id = slot.serverId;
    if (id == null) {
      final owner = ServerKeys.of(_prefs, null).owner ?? '';
      // Nor while a removal still has the owner's to take away.
      final free =
          owner.isEmpty ||
          loadServer(owner) == null && !loadSignOutPending().contains(owner);
      return free ? (key) => key : (key) => '$key@draft';
    }
    return slot.local
        ? (key) => '$key@$id@local'
        : ServerKeys.of(_prefs, id).call;
  }

  String _tlsName(String key, TlsSlot? slot) =>
      tlsNames(slot ?? defaultTlsSlot)(key);

  /// Not a secret: a CA certificate is public by design. Without a [slot] the
  /// one of [defaultTlsSlot], here and below.
  CustomCa? loadCustomCa([TlsSlot? slot]) => _loadJson<CustomCa?>(
    _tlsName(_customCaKey, slot),
    null,
    CustomCa.fromJson,
  );

  Future<void> saveCustomCa(CustomCa? ca, [TlsSlot? slot]) => _setOrRemove(
    _tlsName(_customCaKey, slot),
    ca == null ? null : jsonEncode(ca.toJson()),
  );

  /// Whether `ClientCertStore` holds a certificate. The certificate itself is a
  /// secret and lives there; this flag spares an install without one the
  /// secure-storage read at start (`loadClientCert`).
  bool loadHasClientCert([TlsSlot? slot]) =>
      _prefs.getBool(_tlsName(_hasClientCertKey, slot)) ?? false;

  Future<void> saveHasClientCert(bool has, [TlsSlot? slot]) =>
      _flag(_tlsName(_hasClientCertKey, slot), has);

  /// Whether `EdgeAccessStore` holds a gateway credential; the
  /// credential itself is a secret and is not here, as with the certificate.
  bool loadHasEdgeAccess([TlsSlot? slot]) =>
      _prefs.getBool(_tlsName(_hasEdgeAccessKey, slot)) ?? false;

  Future<void> saveHasEdgeAccess(bool has, [TlsSlot? slot]) =>
      _flag(_tlsName(_hasEdgeAccessKey, slot), has);

  /// The CA and both flags stored under [names].
  Future<void> removeTlsEntries(String Function(String key) names) async {
    for (final key in const [
      _customCaKey,
      _hasClientCertKey,
      _hasEdgeAccessKey,
    ]) {
      await _prefs.remove(names(key));
    }
  }

  Future<void> _flag(String name, bool on) =>
      on ? _prefs.setBool(name, true) : _prefs.remove(name);

  /// The hosts whose gateway stopped accepting the sign-in (#72): every server has a
  /// gateway of its own. Written from whichever isolate noticed, so it lives here and
  /// is read through [reloaded]. One is cleared by the next change of its
  /// credential: signing in again, or removing it.
  Set<String> loadEdgeSessionsEnded() => _loadPending(_edgeSessionEndedKey);

  /// [at] is when it was found out, for whoever asks whether it is over.
  Future<void> saveEdgeSessionEnded(String host, {DateTime? at}) async {
    if (at != null) {
      await _prefs.setInt(_endedAtKey(host), at.millisecondsSinceEpoch);
    }
    await _savePending(_edgeSessionEndedKey, host, true);
  }

  /// Everything remembered about an ending at [host].
  Future<void> clearEdgeSessionEnded(String host) async {
    await _savePending(_edgeSessionNotifiedKey, host, false);
    await _savePending(_edgeSessionEndedKey, host, false);
    for (final key in [_endedAtKey(host), _edgeSessionEndedAtKey]) {
      if (_prefs.containsKey(key)) await _prefs.remove(key);
    }
  }

  static String _endedAtKey(String host) => '${_edgeSessionEndedAtKey}_$host';

  /// When the ending at [host] was recorded, null for one with no time (or none).
  /// The name without a host is from a version that kept one ending.
  DateTime? loadEdgeSessionEndedAt(String host) {
    final ms =
        _prefs.getInt(_endedAtKey(host)) ??
        _prefs.getInt(_edgeSessionEndedAtKey);
    return ms == null
        ? null
        : DateTime.fromMillisecondsSinceEpoch(ms, isUtc: true);
  }

  /// The hosts the user was told about by a notification (or whose notification
  /// they had switched off). Separate from [loadEdgeSessionsEnded] because an
  /// isolate that cannot post still records the ending, and the one that can
  /// must not take that record for "told".
  Set<String> loadEdgeSessionsNotified() =>
      _loadPending(_edgeSessionNotifiedKey);

  Future<void> saveEdgeSessionNotified(String host, {bool told = true}) =>
      _savePending(_edgeSessionNotifiedKey, host, told);

  /// The host the sign-in window was last opened for, whose cookies it holds. On
  /// disk because the cookies are: a sign-in given up and the app closed leave
  /// them there. Null on an install that has not opened one since.
  String? loadSignInCookieHost() => _prefs.getString(_signInCookieHostKey);

  Future<void> saveSignInCookieHost(String? host) =>
      _setOrRemove(_signInCookieHostKey, host);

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
  bool loadSignInRequired() =>
      _prefs.getBool(_keys()(_signInRequiredKey)) ?? false;

  /// Which of the two situations it was. Meaningless while
  /// [loadSignInRequired] is false; a missing or unknown value degrades to
  /// [SignInReason.credentialsRejected], the case that existed before the
  /// reason was recorded at all.
  SignInReason loadSignInReason() =>
      SignInReason.fromName(_prefs.getString(_keys()(_signInReasonKey)));

  Future<void> saveSignInRequired(
    bool required, {
    SignInReason reason = SignInReason.credentialsRejected,
    String? serverId,
  }) async {
    final keys = _keys(serverId);
    if (!required) {
      await _prefs.remove(keys(_signInRequiredKey));
      await _prefs.remove(keys(_signInReasonKey));
      return;
    }
    await _prefs.setBool(keys(_signInRequiredKey), true);
    await _prefs.setString(keys(_signInReasonKey), reason.name);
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
  bool loadNo3mfDismissed() =>
      _prefs.getBool(_keys()(_no3mfDismissedKey)) ?? false;

  Future<void> saveNo3mfDismissed() =>
      _prefs.setBool(_keys()(_no3mfDismissedKey), true);

  /// How many duplicate groups there were when the merge banner was dismissed;
  /// it comes back once there are more (as the web's `archiveMergeBannerDismissed`).
  int? loadMergeDismissedAt() => _prefs.getInt(_keys()(_mergeDismissedAtKey));

  Future<void> saveMergeDismissedAt(int groups) =>
      _prefs.setInt(_keys()(_mergeDismissedAtKey), groups);

  /// Whether the spool scanner last read NFC rather than the camera, so it opens
  /// on the one that was used. Absent reads as the camera, the only way it
  /// scanned before NFC. A choice of this device, kept across servers.
  bool loadSpoolScanNfc() => _prefs.getBool(_spoolScanNfcKey) ?? false;

  Future<void> saveSpoolScanNfc(bool nfc) =>
      _prefs.setBool(_spoolScanNfcKey, nfc);

  /// The printer whose maintenance log was open last, so the log opens on it
  /// again. Null until one was opened. A printer id means something only on the
  /// server that issued it, so each server has its own.
  int? loadMaintenanceLogPrinter() =>
      _prefs.getInt(_keys()(_maintLogPrinterKey));

  Future<void> saveMaintenanceLogPrinter(int printerId) =>
      _prefs.setInt(_keys()(_maintLogPrinterKey), printerId);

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
  Map<String, dynamic> loadDashboardView() => _loadJson(
    _keys()(_dashboardViewKey),
    const <String, dynamic>{},
    (json) => json,
  );

  Future<void> saveDashboardView(Map<String, dynamic> view) =>
      _saveJson(_keys()(_dashboardViewKey), view);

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

  /// Whether the Filaments list folds identical spools; off as on the web.
  bool loadGroupSpools() => _prefs.getBool(_groupSpoolsKey) ?? false;

  Future<void> saveGroupSpools(bool on) => _prefs.setBool(_groupSpoolsKey, on);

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
    for (final id
        in _prefs.getStringList(_keys()(_wallHiddenPrintersKey)) ?? const [])
      ?int.tryParse(id),
  };

  Future<void> saveWallHiddenPrinters(Set<int> ids) => _prefs.setStringList(
    _keys()(_wallHiddenPrintersKey),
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
  ///
  /// App-wide, but for the alarm's exclusions: they name a server's printers.
  NotificationPrefs loadNotificationPrefs({String? serverId}) {
    final prefs = NotificationPrefs.decode(_prefs.getString(_notifPrefsKey));
    final keys = _keys(serverId);
    return keys.bare
        ? prefs
        : _withExclusionsOf(
            prefs,
            _loadJson(
              keys(_alarmExclusionsKey),
              const AlarmPrefs(),
              AlarmPrefs.fromJson,
            ),
          );
  }

  Future<void> saveNotificationPrefs(NotificationPrefs prefs) async {
    final keys = _keys();
    var shared = prefs;
    if (!keys.bare) {
      await _saveAlarmExclusions(keys, prefs.alarm);
      // The ones in there are the owner's of the bare names.
      shared = _withExclusionsOf(
        prefs,
        NotificationPrefs.decode(_prefs.getString(_notifPrefsKey)).alarm,
      );
    }
    await _prefs.setString(_notifPrefsKey, shared.encode());
  }

  static NotificationPrefs _withExclusionsOf(
    NotificationPrefs prefs,
    AlarmPrefs alarm,
  ) => prefs.copyWith(
    alarm: prefs.alarm.copyWith(
      excludedPrinters: alarm.excludedPrinters,
      excludedLocations: alarm.excludedLocations,
    ),
  );

  Future<void> _saveAlarmExclusions(ServerKeys keys, AlarmPrefs alarm) =>
      _saveJson(keys(_alarmExclusionsKey), {
        'excludedPrinters': [...alarm.excludedPrinters],
        'excludedLocations': [...alarm.excludedLocations],
      });

  /// Set of maintenance task IDs for which we've already sent an "overdue" alert.
  /// Dedup for periodic background monitor: survives isolate restarts (no re-spam),
  /// and items stop being due after perform and are removed from here (re-arm).
  /// Corrupted entry → empty set.
  Set<int> loadNotifiedMaintenanceDueIds({String? serverId}) {
    final raw = _prefs.getStringList(_keys(serverId)(_maintNotifiedKey));
    if (raw == null) return <int>{};
    return {for (final s in raw) int.tryParse(s) ?? -1}..remove(-1);
  }

  /// Refused once [serverId] is not saved any more: the caller began before it was
  /// removed, which forgot these.
  /// Callers reload first; the profile is the other isolate's.
  Future<void> saveNotifiedMaintenanceDueIds(
    Set<int> ids, {
    required String serverId,
  }) async {
    if (loadServer(serverId) == null) return;
    await _prefs.setStringList(_keys(serverId)(_maintNotifiedKey), [
      for (final id in ids) id.toString(),
    ]);
  }

  /// The queued jobs already alerted about waiting for filament, oldest first.
  Set<String> loadNotifiedFilamentWaits({String? serverId}) => {
    ...?_prefs.getStringList(_keys(serverId)(_filamentWaitNotifiedKey)),
  };

  /// Refused for a server that was removed, like [saveNotifiedMaintenanceDueIds].
  Future<void> saveNotifiedFilamentWaits(
    Set<String> keys, {
    required String serverId,
  }) async {
    if (loadServer(serverId) == null) return;
    await _prefs.setStringList(
      _keys(serverId)(_filamentWaitNotifiedKey),
      keys.toList(),
    );
  }

  /// Whether maintenance state changed outside the UI (action "Mark Done" from notification,
  /// handled in background isolate) and needs screen refresh. Signal between callback isolate
  /// and UI — UI must call `reload()` on prefs before reading, as the write came from another isolate.
  bool maintenanceDirty() => _prefs.getBool(_keys()(_maintDirtyKey)) ?? false;

  /// Not set for a server that was removed, like [saveNotifiedMaintenanceDueIds].
  Future<void> setMaintenanceDirty(bool dirty, {String? serverId}) async {
    if (dirty && serverId != null && loadServer(serverId) == null) return;
    final key = _keys(serverId)(_maintDirtyKey);
    dirty ? await _prefs.setBool(key, true) : await _prefs.remove(key);
  }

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
  String? loadWearFleetCache(String serverId) =>
      _prefs.getString(_keys(serverId)(_wearFleetCacheKey));

  Future<void> saveWearFleetCache(String value, {required String serverId}) =>
      _prefs.setString(_keys(serverId)(_wearFleetCacheKey), value);
}

class _PrefsManifestStore implements ManifestStore {
  _PrefsManifestStore(this._prefs, this._key);

  final SharedPreferences _prefs;
  final String _key;

  @override
  String? read() => _prefs.getString(_key);

  @override
  Future<void> write(String? value) =>
      value == null ? _prefs.remove(_key) : _prefs.setString(_key, value);
}
