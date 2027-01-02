import 'dart:async';
import 'package:app_gateway/app_gateway.dart';
import 'package:app_server/app_server.dart';
import 'package:app_util/app_util.dart';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:app_report_client/app_report_client.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show ProviderListenable;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:watch_connectivity/watch_connectivity.dart';

import 'core/kept_for_server.dart';
import 'core/ams/filament_scope.dart';
import 'core/app_context.dart' show DemoConfig;
import 'core/demo/demo_nfc.dart';
import 'core/nfc/nfc_reader.dart';
import 'core/api/api_client.dart';
import 'core/api/api_exceptions.dart';
import 'core/api/capabilities/bed_jog_resolver.dart';
import 'core/api/capabilities/server_flavor.dart';
import 'core/api/capabilities/server_identity.dart';
import 'core/api/capabilities/server_manifest.dart';
import 'core/api/capabilities/server_manifest_repository.dart';
import 'core/api/camera_token.dart';
import 'core/api/client_cert.dart';
import 'core/api/edge_access.dart';
import 'core/api/edge_cookie.dart';
import 'core/notifications/edge_session_alert.dart';
import 'core/api/tls_overrides.dart';
import 'core/api/media_auth.dart';
import 'core/api/cached_token_service.dart';
import 'core/api/observed_capability.dart';
import 'core/api/server_identity_store.dart';
import 'core/api/server_version.dart';
import 'core/api/server_version_service.dart';
import 'core/auth/auth_service.dart';
import 'core/auth/credentials_store.dart';
import 'core/auth/token_refresher.dart';
import 'package:app_diagnostics/app_diagnostics.dart';
import 'core/diagnostics/diagnostics_wiring.dart';
import 'core/diagnostics/report_config.dart';
import 'core/diagnostics/session_facts.dart';
import 'core/network/server_address.dart';
import 'core/notifications/background_monitor.dart';
import 'core/notifications/background_sync.dart';
import 'core/notifications/notification_prefs.dart';
import 'core/notifications/notification_service.dart';
import 'core/notifications/server_alerts.dart' show takeAlertsDown;
import 'core/serial_queue.dart';
import 'core/settings/gcode_snippets.dart';
import 'core/printers/bed_jog.dart';
import 'core/settings/home_networks.dart';
import 'core/settings/server_keys.dart';
import 'core/settings/server_profile.dart';
import 'core/settings/server_settings.dart';
import 'core/settings/settings_repository.dart';
import 'core/watch/watch_config_sync.dart';
import 'core/watch/wear_relay_claim.dart';
import 'core/watch/wear_relay_handler.dart';
import 'core/models/cloud_auth.dart';
import 'core/models/cost_center.dart';
import 'core/models/current_user.dart';
import 'core/models/inventory.dart'
    show lowStockThresholdFrom, lowStockThresholdKey;
import 'core/models/printer.dart';
import 'core/models/label_template.dart';
import 'core/models/makerworld.dart';
import 'core/models/server_label_printer.dart';
import 'data/account_repository.dart';
import 'data/ai_detection_repository.dart';
import 'data/ams_history_repository.dart';
import 'data/api_keys_repository.dart';
import 'data/archive_repository.dart';
import 'data/cloud_repository.dart';
import 'data/threedfp_repository.dart';
import 'core/models/threedfp.dart';
import 'data/discovery_repository.dart';
import 'data/finance_repository.dart';
import 'data/external_links_repository.dart';
import 'data/firmware_repository.dart';
import 'data/groups_repository.dart';
import 'data/heater_history_repository.dart';
import 'data/location_sensors_repository.dart';
import 'data/printer_locations_repository.dart';
import 'data/profile_defaults_repository.dart';
import 'data/label_templates_repository.dart';
import 'data/suppliers_repository.dart';
import 'data/makerworld_repository.dart';
import 'data/announcements_repository.dart';
import 'data/manyfold_repository.dart';
import 'data/pipelines_repository.dart';
import 'data/inventory_repository.dart';
import 'data/inventory_source.dart';
import 'data/library_repository.dart';
import 'data/ams_slot_config_repository.dart';
import 'data/printer_commands_repository.dart';
import 'data/printer_files_repository.dart';
import 'data/maintenance_repository.dart';
import 'data/print_log_repository.dart';
import 'data/printers_repository.dart';
import 'data/projects_repository.dart';
import 'data/batch_repository.dart';
import 'data/queue_repository.dart';
import 'data/scheduled_drying_repository.dart';
import 'data/server_label_printer_repository.dart';
import 'data/server_settings_repository.dart';
import 'data/skip_objects_repository.dart';
import 'data/slicer_repository.dart';
import 'data/smart_plugs_repository.dart';
import 'data/spoolbuddy_repository.dart';
import 'data/stats_repository.dart';
import 'data/timelapse_repository.dart';
import 'data/users_repository.dart';

/// Riverpod 3 retries a provider that throws an `Exception` up to ten times with
/// a growing delay, and `ApiException` is one. Here a failed read is an answer to
/// show (an error view with a refresh button, a gate that stays closed), so it
/// would hold every screen on a spinner for ~13 s instead. Every root scope and
/// container passes this; nested ones inherit it.
Duration? neverRetry(int retryCount, Object error) => null;

/// Overridden in main() after SharedPreferences.getInstance().
final sharedPreferencesProvider = Provider<SharedPreferences>(
  (ref) => throw UnimplementedError('Override in ProviderScope'),
);

/// Overridden in main() with initialized instance (init requires plugin).
final notificationServiceProvider = Provider<NotificationService>(
  (ref) => throw UnimplementedError('Override in ProviderScope'),
);

final credentialsStoreProvider = Provider<CredentialsVault>((ref) {
  final container = ref.container;
  return SecureCredentialsVault(
    () => container.read(sharedPreferencesProvider),
  );
});

/// Wear OS Data Layer bridge. Cheap to construct on any platform; on the phone
/// with no paired watch its calls simply no-op.
final watchConnectivityProvider = Provider<WatchConnectivity>(
  (ref) => WatchConnectivity(),
);

/// Phone→watch config handoff. Phone pushes the active profile; the watch entry
/// point overrides this with a `settings`-backed instance to apply it.
final watchConfigSyncProvider = Provider<WatchConfigSync>(
  (ref) => WatchConfigSync(
    watch: ref.watch(watchConnectivityProvider),
    credentials: ref.watch(credentialsStoreProvider),
    settings: ref.watch(settingsRepositoryProvider),
  ),
);

/// PHONE side of the watch relay: answers watch RPCs (fleet/commands) over the
/// Data Layer using this phone's authenticated client. Started once from the
/// phone app root; never read by the wear entry point. Reads (not watches) the
/// profile/client so a server change doesn't tear the listener down.
final wearRelayHandlerProvider = Provider<WearRelayHandler>((ref) {
  final handler = WearRelayHandler(
    watch: ref.watch(watchConnectivityProvider),
    authMode: () => ref.read(serverProfileProvider)?.authMode,
    serverId: () => ref.read(serverProfileProvider)?.id,
    dio: () => ref.read(serverProfileProvider) == null
        ? null
        : ref.read(apiClientProvider).dio,
    claim: WearRelayClaim(ref.watch(settingsRepositoryProvider)),
  );
  ref.onDispose(handler.stop);
  return handler;
});

/// Background monitoring mechanism. Currently always foreground service; gate
/// for push = swap implementation here (see [BackgroundMonitor]).
final backgroundMonitorProvider = Provider<BackgroundMonitor>(
  (ref) => ForegroundServiceMonitor(),
);

/// Background monitoring enabled (user toggle, default true).
final bgMonitoringEnabledProvider =
    NotifierProvider<BgMonitoringNotifier, bool>(BgMonitoringNotifier.new);

class BgMonitoringNotifier extends Notifier<bool> {
  @override
  bool build() =>
      ref.watch(settingsRepositoryProvider).loadBgMonitoringEnabled();

  Future<void> set(bool enabled) async {
    await ref.read(settingsRepositoryProvider).saveBgMonitoringEnabled(enabled);
    if (!ref.mounted) return;
    state = enabled;
  }
}

/// Whether the alerts of a saved server are switched off. The background service then
/// does not watch it, and with every server off it does not run.
final alertsMutedProvider =
    NotifierProvider.family<AlertsMutedNotifier, bool, String>(
      AlertsMutedNotifier.new,
    );

class AlertsMutedNotifier extends Notifier<bool> {
  AlertsMutedNotifier(this.serverId);

  final String serverId;

  @override
  bool build() {
    // Forgotten with the server, which may be added again.
    ref.watch(serversProvider);
    return ref.watch(settingsRepositoryProvider).loadAlertsMuted(serverId);
  }

  Future<void> set(bool muted) async {
    final settings = ref.read(settingsRepositoryProvider);
    final container = ref.container;
    await settings.saveAlertsMuted(serverId, muted);
    // Heard here too, and by `BackgroundHandover`, which tells the service.
    container.invalidate(serversProvider);
  }
}

/// Notification preferences (which events, which thresholds). Persisted via
/// [SettingsRepository]; background isolate reads same prefs independently on
/// startup.
final notificationPrefsProvider =
    NotifierProvider<NotificationPrefsNotifier, NotificationPrefs>(
      NotificationPrefsNotifier.new,
    );

class NotificationPrefsNotifier extends Notifier<NotificationPrefs> {
  @override
  NotificationPrefs build() {
    // Read again on another server: the alarm's exclusions are each server's own.
    ref.watch(serverProfileProvider.select((p) => p?.id));
    return ref.watch(settingsRepositoryProvider).loadNotificationPrefs();
  }

  Future<void> _save(NotificationPrefs prefs) async {
    final ref = this.ref;
    await ref.read(settingsRepositoryProvider).saveNotificationPrefs(prefs);
    if (!ref.mounted) return;
    state = prefs;
  }

  Future<void> setAlertsEnabled(bool on) =>
      _save(state.copyWith(alertsEnabled: on));

  Future<void> setEvent(NotifEvent event, bool on) =>
      _save(state.withEvent(event, on));

  Future<void> setFinishPhoto(bool on) =>
      _save(state.copyWith(finishPhoto: on));

  Future<void> setFilamentWaitNoStockOnly(bool on) =>
      _save(state.copyWith(filamentWaitNoStockOnly: on));

  Future<void> setBedCooledTemp(int value) =>
      _save(state.copyWith(bedCooledTemp: value));

  Future<void> setAmsHumidityThreshold(int value) =>
      _save(state.copyWith(amsHumidityThreshold: value));

  Future<void> setLowFilamentThreshold(int value) =>
      _save(state.copyWith(lowFilamentThreshold: value));

  Future<void> setAlarm(AlarmPrefs alarm) =>
      _save(state.copyWith(alarm: alarm));
}

final settingsRepositoryProvider = Provider<SettingsRepository>(
  (ref) => SettingsRepository(ref.watch(sharedPreferencesProvider)),
);

/// Describes the session for a report: app and server version, the device, the
/// display settings.
///
/// A provider rather than a closure inside the recorder: a change or feature
/// request needs the same versions and has no recording to read them off.
final sessionFactsProvider = Provider<Future<SessionFacts> Function()>(
  (ref) =>
      () => loadSessionFacts(
        profile: ref.read(serverProfileProvider),
        otherServers: ref.read(serversProvider),
        credentials: ref.read(credentialsStoreProvider),
        // Read through the provider only when a profile exists: without one
        // [apiClientProvider] throws by design, and a recording started from
        // the setup screen has no server to ask anyway.
        readServerVersion: ref.read(serverProfileProvider) == null
            ? null
            : () => ref.read(serverVersionServiceProvider).reportedVersion(),
      ),
);

/// Bug-report log recorder. Holding it in a provider keeps one instance per
/// app, which matters: [DiagnosticRecorder.active] is process-wide state and
/// two recorders would fight over it.
final diagnosticRecorderProvider = Provider<DiagnosticRecorder>(
  (ref) => DiagnosticRecorder(
    sessions: ref.watch(settingsRepositoryProvider).diagnosticsSessions,
    redactor: bambuddyRedactor,
    loadFacts: ref.watch(sessionFactsProvider),
    sessionDuration: recordingLimit,
    sessionBytes: recordingSizeLimit,
    // bambuddy's own probes, which the recorder cannot know to open and flush;
    // they are handed over here instead.
    listeners: const [WsSessionListener(), PlayCheckProbe()],
  ),
);

/// Sends bug reports to the relay.
///
/// On the bare Dio on purpose: the relay is not the bambuddy server, so it must
/// see none of the auth interceptors, none of the credentials and none of the
/// base URL the user configured.
final relayClientProvider = Provider<RelayClient>(
  (ref) => RelayClient(ref.watch(bareDioProvider), baseUrl: relayBaseUrl),
);

final reportOutboxProvider = Provider<ReportOutbox>(
  (ref) => const ReportOutbox(),
);

/// One per app: it owns the single outbox slot and a timer, and two of them
/// would race each other over both.
final reportSenderProvider = Provider<ReportSender>((ref) {
  final sender = ReportSender(
    client: ref.watch(relayClientProvider),
    outbox: ref.watch(reportOutboxProvider),
    installId: () => installId(ref.read(sharedPreferencesProvider)),
    // Read, not watched: rebuilding this provider on a profile change would
    // hand out a second sender over the same outbox slot.
    demoMode: () => ref.read(serverProfileProvider)?.isDemo ?? false,
    formatVersion: reportLogSchema,
  );
  ref.onDispose(sender.dispose);
  return sender;
});

/// The client certificate `main` read from secure storage and already presents;
/// null in tests and on an install without one.
final initialClientCertProvider = Provider<ClientCert?>((_) => null);

/// The gateway credential `main` read from secure storage, as
/// [initialClientCertProvider].
final initialEdgeAccessProvider = Provider<GatewayCredential?>((_) => null);

/// The identity `main` read for the local address, as [initialClientCertProvider].
final initialLocalTlsProvider = Provider<TlsIdentity>((_) => noTlsIdentity);

/// The identity of the selected server's default address, or the draft while
/// there is no server. One state for its three parts: a change to several at once
/// — "Remove all", a watch adopting its config — is one rebuild of every client.
final tlsIdentityProvider = NotifierProvider<TlsIdentityNotifier, TlsIdentity>(
  TlsIdentityNotifier.new,
);

/// The identity of any address: `profile.defaultSlot`, `profile.localSlot`. Empty
/// until a slot that is not in use has been read; a change waits for that.
final addressTlsProvider =
    NotifierProvider.family<TlsIdentityNotifier, TlsIdentity, TlsSlot>(
      TlsIdentityNotifier.new,
    );

/// The CA alone, for what reads it; written through [tlsIdentityProvider].
final customCaProvider = Provider<CustomCa?>(
  (ref) => ref.watch(tlsIdentityProvider).ca,
);

/// The client certificate alone, as [customCaProvider].
final clientCertProvider = Provider<ClientCert?>(
  (ref) => ref.watch(tlsIdentityProvider).cert,
);

/// The gateway credential alone, as [customCaProvider].
final edgeAccessProvider = Provider<GatewayCredential?>(
  (ref) => ref.watch(tlsIdentityProvider).edge,
);

/// The host of the selected server whose browser session ended, while that is not
/// yet answered (#72); null otherwise. Held in preferences because the isolate that
/// finds out is often not this one, and read again where the app comes back to the front.
final edgeSessionEndedProvider =
    NotifierProvider<EdgeSessionEndedNotifier, String?>(
      EdgeSessionEndedNotifier.new,
    );

class EdgeSessionEndedNotifier extends Notifier<String?> {
  @override
  String? build() {
    ref.watch(serverProfileProvider.select((p) => p?.id));
    final ended = edgeSessionEndings.listen((host) {
      // Every saved server may have a gateway of its own.
      if (ref.read(serverProfileProvider)?.isOn(host) ?? false) state = host;
    });
    final recovered = edgeSessionRecoveries.listen((host) {
      if (state == host) state = null;
    });
    ref.onDispose(() {
      ended.cancel();
      recovered.cancel();
    });
    return _ofSelected(ref.read(settingsRepositoryProvider));
  }

  String? _ofSelected(SettingsRepository settings) {
    final selected = ref.read(serverProfileProvider);
    return settings
        .loadEdgeSessionsEnded()
        .where((host) => selected?.isOn(host) ?? false)
        .firstOrNull;
  }

  /// What another isolate wrote since.
  Future<void> refresh() async {
    final ref = this.ref;
    if (!ref.mounted) return;
    final settings = await ref.read(settingsRepositoryProvider).reloaded();
    if (ref.mounted) state = _ofSelected(settings);
  }

  void clear() {
    if (ref.mounted) state = null;
  }
}

class TlsIdentityNotifier extends Notifier<TlsIdentity> {
  TlsIdentityNotifier([this._slot]);

  /// Null follows the selected server.
  final TlsSlot? _slot;

  @override
  TlsIdentity build() {
    final slot =
        _slot ??
        (
          serverId: ref.watch(serverProfileProvider.select((p) => p?.id)),
          local: false,
        );
    final known = ref.watch(tlsSlotsProvider.select((slots) => slots[slot]));
    if (known == null) ref.read(tlsSlotsProvider.notifier).load(slot).ignore();
    return known ?? noTlsIdentity;
  }

  Future<void> _change(TlsIdentity Function(TlsIdentity now) next) => ref
      .read(tlsSlotsProvider.notifier)
      .change(
        _slot ?? (serverId: ref.read(serverProfileProvider)?.id, local: false),
        next,
      );

  Future<void> setCa(CustomCa? ca) =>
      _change((now) => (ca: ca, cert: now.cert, edge: now.edge));

  Future<void> setCert(ClientCert? cert) =>
      _change((now) => (ca: now.ca, cert: cert, edge: now.edge));

  /// Also forgets that a session ended: any change of the credential is the
  /// answer to that, and an unchanged one (the same session saved again) is
  /// skipped by [_change], so the mark is cleared here and not there. A change for
  /// another address than the selected server's default one leaves a mark that names
  /// another host, and every change leaves the other servers' marks.
  Future<void> setEdge(GatewayCredential? edge) async {
    final replaced = state;
    // Before the change, which rebuilds this notifier.
    final settings = ref.read(settingsRepositoryProvider);
    final ended = ref.read(edgeSessionEndedProvider.notifier);
    final selected = ref.read(serverProfileProvider);
    await _change((now) => (ca: now.ca, cert: now.cert, edge: edge));
    final ours = _slot == null || _slot == selected?.defaultSlot;
    for (final host in settings.loadEdgeSessionsEnded()) {
      if (host == replaced.edge?.host ||
          host == edge?.host ||
          ours && (selected?.isOn(host) ?? false)) {
        await settings.clearEdgeSessionEnded(host);
      }
    }
    await ended.refresh();
  }

  /// The certificates together, for "Remove all"; the gateway credential
  /// stays, as it is not a certificate.
  Future<void> setBoth(CustomCa? ca, ClientCert? cert) =>
      _change((now) => (ca: ca, cert: cert, edge: now.edge));

  /// Everything at once: a watch adopting the whole config the phone sent.
  Future<void> setAll(
    CustomCa? ca,
    ClientCert? cert,
    GatewayCredential? edge,
  ) => _change((_) => (ca: ca, cert: cert, edge: edge));
}

/// The identities read so far, by address. The one place they are written, and
/// where this isolate's transport is told which are in force.
final tlsSlotsProvider =
    NotifierProvider<TlsSlotsNotifier, Map<TlsSlot, TlsIdentity>>(
      TlsSlotsNotifier.new,
    );

class TlsSlotsNotifier extends Notifier<Map<TlsSlot, TlsIdentity>> {
  @override
  Map<TlsSlot, TlsIdentity> build() {
    ref.onDispose(() => presentAlso(this, const {}));
    final profile = ref.read(serverProfileProvider);
    final slot = _slotOf(profile);
    return {
      slot: (
        ca: ref.read(settingsRepositoryProvider).loadCustomCa(slot),
        cert: ref.read(initialClientCertProvider),
        edge: ref.read(initialEdgeAccessProvider),
      ),
      if (profile?.localUrl != null)
        profile!.localSlot: ref.read(initialLocalTlsProvider),
    };
  }

  static TlsSlot _slotOf(ServerProfile? profile) =>
      profile?.defaultSlot ?? draftTlsSlot;

  /// The address being signed in to, while it may not be a saved server's.
  Uri? _setUp;

  final _writes = SerialQueue();

  Future<TlsIdentity> _read(TlsSlot slot) => loadTlsIdentity(
    ref.read(settingsRepositoryProvider),
    slot,
    certs: ref.read(clientCertStoreProvider),
    edges: ref.read(edgeAccessStoreProvider),
  );

  /// Reads [slot] if nobody has.
  Future<void> load(TlsSlot slot) => _writes.run(() async {
    if (!ref.mounted || state.containsKey(slot)) return;
    final read = await _read(slot);
    if (ref.mounted) state = {...state, slot: read};
  });

  /// Queued, so two calls cannot finish out of order, and [next] is computed
  /// from the state as it is when its turn comes. Unchanged is skipped: the
  /// invalidate rebuilds every API client and the watch's relay listener.
  ///
  /// A failed change is no change. Each stored part is a step that registers
  /// an undo for every operation that went through, run in this order: writes
  /// before deletes, so a secret that is being
  /// replaced is never deleted before its replacement is safely written (a
  /// Keystore that cannot encrypt can often still delete, and then the undo,
  /// which writes the old one back, would fail too). A step stores its secret
  /// first and sets its flag after, so a failure leaves no key behind a flag
  /// that says there is none. When one throws, what went through is undone in
  /// reverse, each best effort, and the original error is what the caller sees.
  Future<void> change(
    TlsSlot slot,
    TlsIdentity Function(TlsIdentity now) next,
  ) => _writes.run(() async {
    // A call queued behind one that outlived the container.
    if (!ref.mounted) return;
    final settings = ref.read(settingsRepositoryProvider);
    final certStore = ref.read(clientCertStoreProvider);
    final edgeStore = ref.read(edgeAccessStoreProvider);
    final now = state[slot] ?? await _read(slot);
    final target = next(now);
    if (target == now || !ref.mounted) return;
    final names = settings.tlsNames(slot);
    final certName = names(ClientCertStore.key);
    final edgeName = names(EdgeAccessStore.key);
    // Pushed after each operation that succeeded, never before: a write that
    // was refused changed nothing, and taking it "back" would delete a secret
    // that is still on disk (a Keystore that failed to read at start leaves the
    // entry there and this state empty). A secret and its flag are put back
    // together, the secret first: when the secret cannot be put back, the flag
    // is left alone and still matches the disk.
    final undos = <Future<void> Function()>[];
    final steps = <_Step>[
      if (target.cert != now.cert)
        (
          writes: target.cert != null,
          apply: () async {
            await certStore.write(target.cert, certName);
            undos.add(() async {
              await certStore.write(now.cert, certName);
              await settings.saveHasClientCert(now.cert != null, slot);
            });
            await settings.saveHasClientCert(target.cert != null, slot);
          },
        ),
      if (target.edge != now.edge)
        (
          writes: target.edge != null,
          apply: () async {
            await edgeStore.write(target.edge, edgeName);
            undos.add(() async {
              await edgeStore.write(now.edge, edgeName);
              await settings.saveHasEdgeAccess(now.edge != null, slot);
            });
            await settings.saveHasEdgeAccess(target.edge != null, slot);
          },
        ),
      if (target.ca != now.ca)
        (
          writes: target.ca != null,
          apply: () async {
            await settings.saveCustomCa(target.ca, slot);
            undos.add(() => settings.saveCustomCa(now.ca, slot));
          },
        ),
    ];
    try {
      for (final step in [
        ...steps.where((s) => s.writes),
        ...steps.where((s) => !s.writes),
      ]) {
        await step.apply();
      }
    } on Object {
      for (final undo in undos.reversed) {
        try {
          await undo();
        } on Object {
          // Best effort: the caller is told about the error that started it.
        }
      }
      rethrow;
    }
    if (!ref.mounted) return;
    _put({...state, slot: target}, changed: slot);
  });

  /// [slot] for an address that is now [url]: a gateway credential is one host's,
  /// and goes with it. The certificates stay, as the address's sheet shows them.
  Future<void> keepFor(TlsSlot slot, String url) async {
    await load(slot);
    await change(
      slot,
      (now) => now.edge == null || now.edge!.host == Uri.parse(url).host
          ? now
          : (ca: now.ca, cert: now.cert, edge: null),
    );
  }

  /// Before the state changes, so a listener that reads a client gets the new one.
  void _put(Map<TlsSlot, TlsIdentity> slots, {required TlsSlot changed}) {
    final profile = ref.read(serverProfileProvider);
    _install(slots, profile);
    final inForce =
        changed == _slotOf(profile) ||
        profile?.localUrl != null && changed == profile!.localSlot;
    // Starts every client afresh, latches and socket included: what it was
    // refused with has changed. The API client follows through
    // `authServiceProvider`. Invalidated rather than watched: watching would
    // make every Dio depend on preferences.
    if (inForce) ref.invalidate(bareDioProvider);
    state = slots;
  }

  /// Puts in force what [profile] is reached with. Called right before it
  /// becomes the selected server, so no request to it leaves without.
  void install(ServerProfile? profile) => _install(state, profile);

  void _install(Map<TlsSlot, TlsIdentity> slots, ServerProfile? profile) {
    useServerIdentity(
      slots[_slotOf(profile)] ?? noTlsIdentity,
      profile: profile,
      local: slots[profile?.localSlot] ?? noTlsIdentity,
    );
    presentAlso(this, {
      // First, as a saved server's own wins at its address.
      if (_setUp case final url? when profile != null)
        for (final url in _doorsOf(url))
          url: slots[draftTlsSlot] ?? noTlsIdentity,
      for (final server in ref.read(settingsRepositoryProvider).loadServers())
        if (server.id != profile?.id)
          ...addressIdentities(
            server,
            slots[server.defaultSlot],
            server.localUrl == null ? null : slots[server.localSlot],
          ),
    });
  }

  /// Where [url] may lead on its own host: a typed `http://` address redirects to
  /// its `https://` one, and a login gateway is asked there.
  static Iterable<Uri> _doorsOf(Uri url) => {
    url,
    url.replace(scheme: 'https'),
    Uri(scheme: 'https', host: url.host),
  };

  /// Reads what [server]'s addresses are reached with, before it is selected.
  Future<void> loadServer(ServerProfile server) async {
    await load(server.defaultSlot);
    if (server.localUrl != null) await load(server.localSlot);
  }

  /// From here requests to [url], a server being signed in to, go with the draft's
  /// identity while the selected server keeps its own; null ends that. At an
  /// address of a saved server that server's own is used.
  Future<void> setUp(String? url) async {
    final parsed = url == null ? null : Uri.tryParse(url);
    _setUp = parsed == null || parsed.host.isEmpty ? null : parsed;
    if (url != null) {
      await load(draftTlsSlot);
      if (!ref.mounted) return;
      final saved = ref.read(settingsRepositoryProvider).serverOn(url);
      if (saved != null) await loadServer(saved.server);
      if (!ref.mounted) return;
    }
    _install(state, ref.read(serverProfileProvider));
  }

  /// Gives a further server, about to be saved as [serverId], the identity [url]
  /// was just reached with: the draft's, or a copy of that of a saved server at the
  /// same origin, as [setUp] says. Written before the profile moves, like the
  /// secrets of the sign-in; [dropDraft] comes after.
  Future<void> takeOver(String serverId, {required String url}) async {
    final settings = ref.read(settingsRepositoryProvider);
    final TlsSlot target = (serverId: serverId, local: false);
    final source = settings.serverOn(url)?.slot ?? draftTlsSlot;
    await load(source);
    if (!ref.mounted) return;
    final reached = state[source] ?? noTlsIdentity;
    if (source == draftTlsSlot &&
        settings.tlsNames(source)(ClientCertStore.key) ==
            settings.tlsNames(target)(ClientCertStore.key)) {
      // The same entries on disk: only the name this state knows them by differs.
      state = {...state, target: reached};
    } else {
      await change(target, (_) => reached);
    }
    // What an earlier local address left.
    if (ref.mounted) {
      await change((serverId: serverId, local: true), (_) => noTlsIdentity);
    }
  }

  /// Forgets what was imported for a server not signed in to.
  Future<void> dropDraft() => _writes.run(() async {
    if (!ref.mounted) return;
    try {
      await forgetIdentity(
        ref.read(settingsRepositoryProvider),
        draftTlsSlot,
        certs: ref.read(clientCertStoreProvider),
        edges: ref.read(edgeAccessStoreProvider),
      );
    } finally {
      if (ref.mounted) {
        final profile = ref.read(serverProfileProvider);
        state = {...state, draftTlsSlot: noTlsIdentity};
        _install(state, profile);
        if (profile == null) ref.invalidate(bareDioProvider);
      }
    }
  });

  /// Runs [removal], `forgetServerAccess`, between two changes, and forgets
  /// [serverId] here whatever came of it.
  Future<void> forget(String serverId, Future<void> Function() removal) =>
      _writes.run(() async {
        try {
          await removal();
        } finally {
          if (ref.mounted) {
            state = {
              for (final MapEntry(key: slot, :value) in state.entries)
                if (slot.serverId != serverId) slot: value,
            };
          }
        }
      });
}

/// One stored part of a [TlsIdentity] change. `apply` registers its own undo
/// after each operation that went through.
typedef _Step = ({bool writes, Future<void> Function() apply});

final clientCertStoreProvider = Provider<ClientCertStore>(
  (_) => ClientCertStore(),
);

final edgeAccessStoreProvider = Provider<EdgeAccessStore>(
  (_) => EdgeAccessStore(),
);

/// The sign-in WebView's cookie store; replaced in tests, which have no
/// `CookieManager` to ask.
final edgeCookieJarProvider = Provider<GatewayCookieJar>(
  (_) => const WebViewEdgeCookieJar(),
);

/// Whether the server answers is heard from requests to its own addresses: a server
/// being added, or one the app has left, says nothing about it.
final bareDioProvider = Provider<Dio>(
  (ref) => createBareDio(
    counts: (request) {
      if (!ref.mounted) return false;
      final profile = ref.read(serverProfileProvider);
      final asked = TransportTable.originOf(request.uri);
      return profile == null ||
          [
            profile.baseUrl,
            ?profile.localUrl,
          ].any((url) => TransportTable.originOf(Uri.parse(url)) == asked);
    },
  ),
);

final authServiceProvider = Provider<AuthService>((ref) {
  // Through the container, not `ref`: a changed certificate rebuilds this
  // provider under a re-login still waiting for its answer. And the stored
  // profile, not the provider's: a sign-out and the watch's switch move the
  // store first.
  final container = ref.container;
  SettingsRepository settings() => container.read(settingsRepositoryProvider);
  return AuthService(
    bareDio: ref.watch(bareDioProvider),
    credentials: ref.watch(credentialsStoreProvider),
    // Nothing on screen otherwise says why the app went quiet: the rejection
    // happens in an interceptor or a background timer, and every request after
    // it just fails as unauthorized. The dashboard turns this flag into one
    // warning on the next app open.
    onSignInRequired: (serverId, reason) =>
        settings().saveSignInRequired(true, reason: reason, serverId: serverId),
    isSaved: (serverId) async => settings().loadServer(serverId) != null,
  );
});

/// Silent re-login just before the token expires, so REST and the WS handshake do
/// not hit a 401 we only retry reactively; `null` for the other two auth modes.
/// Does not run itself: the UI drives it per lifecycle (docs/20-providers.md, "Token refreshers").
final tokenRefresherProvider = Provider<ProactiveTokenRefresher?>((ref) {
  final profile = ref.watch(serverProfileProvider);
  if (profile == null || profile.authMode != AuthMode.jwt) return null;
  final creds = ref.watch(credentialsStoreProvider).forServer(profile.id);
  final auth = ref.watch(authServiceProvider);
  final refresher = jwtTokenRefresher(
    credentials: creds,
    auth: auth,
    profile: profile,
    selector: ref.watch(addressSelectorProvider)!,
  );
  ref.onDispose(refresher.stop);
  return refresher;
});

/// Proactive camera-token refresh: re-mints the camera stream token just before
/// its client TTL lapses, so the live view doesn't hit a 401 first. Reactive
/// re-mint on 401 stays the safety net ([CameraView]). Kept alive +
/// lifecycle-controlled by the dashboard, like [tokenRefresherProvider]. Demo
/// mode has no token to refresh.
final cameraTokenRefresherProvider = Provider<ProactiveTokenRefresher?>((ref) {
  final profile = ref.watch(serverProfileProvider);
  if (profile == null || profile.isDemo) return null;
  final service = ref.watch(cameraTokenServiceProvider);
  final refresher = imageTokenRefresher(
    readExpiry: () async => service.expiresAt,
    remint: () => service.token(forceRefresh: true),
    // Consumers read the token via cameraTokenProvider, so push the fresh one
    // to them.
    onRefreshed: () => ref.invalidate(cameraTokenProvider),
  );
  ref.onDispose(refresher.stop);
  return refresher;
});

/// The same for the media credential behind thumbnails, covers, photos and
/// timelapses. UI-only, and a no-op while the credential is a header, which does
/// not expire (docs/20-providers.md, "Token refreshers").
final mediaAuthRefresherProvider = Provider<ProactiveTokenRefresher?>((ref) {
  final profile = ref.watch(serverProfileProvider);
  if (profile == null || profile.isDemo) return null;
  final service = ref.watch(mediaAuthServiceProvider);
  final refresher = imageTokenRefresher(
    readExpiry: () async => service.expiresAt,
    remint: () => service.auth(forceRefresh: true),
    onRefreshed: () => ref.invalidate(mediaAuthProvider),
  );
  ref.onDispose(refresher.stop);
  return refresher;
});

/// Active server profile; `null` = unconfigured (router → /setup).
final serverProfileProvider =
    NotifierProvider<ServerProfileNotifier, ServerProfile?>(
      ServerProfileNotifier.new,
    );

class ServerProfileNotifier extends Notifier<ServerProfile?> {
  @override
  ServerProfile? build() => ref.watch(settingsRepositoryProvider).loadProfile();

  /// Saving, clearing and observing a flavor each await a store and then set
  /// state, so run unqueued a flavor report that was in flight when the user
  /// logged out would write the old profile back after the clear, or over the
  /// profile just saved.
  final _writes = SerialQueue();

  /// A sign-in: [given] becomes the selected server, added to the saved ones or the
  /// one of them it is. [user] is who signed in, when the answer said so.
  Future<void> save(
    ServerProfile given, {
    CurrentUser? user,
  }) => _writes.run(() async {
    final settings = ref.read(settingsRepositoryProvider);
    final vault = ref.read(credentialsStoreProvider);
    final id = given.assignedId ?? settings.serverIdFor(given.baseUrl);
    final known = settings.loadServer(id);
    // A sign-out cut short since the start; the rest waits for the next one.
    for (final left in settings.loadSignOutPending()) {
      if (left != id) await vault.forServer(left).clearAll();
    }
    final tls = ref.read(tlsSlotsProvider.notifier);
    final isDemo = DemoConfig.isDemoUrl(given.baseUrl);
    // The demo is reached with nothing.
    if (known == null && !isDemo) {
      // A server without a sign-in has no mark yet; until it is saved the next start
      // takes away what it is given here.
      await settings.saveSignInPending(id, true);
      await tls.takeOver(id, url: given.baseUrl);
    }
    final profile = await settings.saveProfile(
      given
          .withId(id)
          // A connect that could not observe the flavor (a gated version route)
          // does not forget what an earlier one saw on the same server: a known
          // flavor is replaced only by another observed one.
          .withFlavor(given.flavor ?? known?.flavor)
          .withLabel(given.label ?? known?.label)
          // A sign-in says nothing about the local address: that is
          // [setAddresses]'s.
          .withAddresses(baseUrl: given.baseUrl, localUrl: known?.localUrl),
    );
    // The demo alone leaves the draft for a real server.
    if (settings.hasRealServer) {
      try {
        await tls.dropDraft();
      } on Object {
        // Signed in all the same; the next start removes it.
      }
    }
    await vault.forServer(id).keepOnly(profile.authMode);
    // Signing in is what the warning asks for, so getting here answers it.
    await settings.saveSignInRequired(false);
    await settings.markTourDue();
    await _moveTo(profile, user: user);
  });

  /// Selects a saved server. False when it is not saved any more.
  ///
  /// What is out to the server left finishes there: its client keeps its own
  /// address, secrets and certificates, and every later one is another client.
  Future<bool> select(String id) => _writes.run(() async {
    if (!ref.mounted) return false;
    if (state?.id == id) return true;
    final settings = ref.read(settingsRepositoryProvider);
    final next = settings.loadServer(id);
    if (next == null) return false;
    await _endAdding();
    // Not after the profile moved: what the app writes meanwhile is the old one's.
    await ref.read(tlsSlotsProvider.notifier).loadServer(next);
    await settings.saveProfile(next);
    await _moveTo(next);
    return true;
  });

  /// Everything the app reaches [next] with, then the state. Storage has moved.
  Future<void> _moveTo(ServerProfile? next, {CurrentUser? user}) async {
    if (!ref.mounted) return;
    final tls = ref.read(tlsSlotsProvider.notifier);
    final another = state?.id != next?.id;
    var networks = const <String>[];
    if (next == null) {
      await tls.load(draftTlsSlot);
    } else {
      await tls.loadServer(next);
      if (another && next.localUrl != null) {
        networks = await ref.read(homeNetworksStoreProvider).read(next.id);
      }
    }
    if (!ref.mounted) return;
    // What the last server answered says nothing about this one. Here and not in
    // a provider's build: forgetting notifies the widgets that listen, and a
    // build is the one place they may not be told. The same server under
    // another login keeps what was learnt.
    if (another || state?.baseUrl != next?.baseUrl) {
      ServerReachability.instance.forget();
    }
    if (another) {
      ref.read(homeNetworksProvider.notifier).adopt(networks);
      tls._setUp = null;
    }
    tls.install(next);
    // Through the container, here and below: they are built on this very state.
    final container = ref.container;
    if (user != null) {
      container
          .read(currentUserProvider.notifier)
          .adopt(user, serverId: next?.id);
    } else if (another && container.exists(currentUserProvider)) {
      container.read(currentUserProvider.notifier).forget();
    }
    state = next;
    if (ref.exists(addingServerProvider)) {
      ref.read(addingServerProvider.notifier)._ended();
    }
    container.invalidate(serversProvider);
  }

  /// Queued here, so that it cannot take a draft [save] is in the middle of handing
  /// over.
  Future<void> _dropDraft() =>
      _writes.run(ref.read(tlsSlotsProvider.notifier).dropDraft);

  /// Gives up a server being added, as another one is about to be selected.
  Future<void> _endAdding() async {
    if (!ref.mounted || !ref.exists(addingServerProvider)) return;
    await ref.read(addingServerProvider.notifier)._end().catchError((_) {});
  }

  /// Around a sign-in at [url]: the id its secrets are stored under. They are
  /// stored before the server is saved, so until then the next start takes them
  /// away. [endSignIn] follows, whatever came of it.
  Future<String> beginSignIn(String url) => _writes.run(() async {
    final settings = ref.read(settingsRepositoryProvider);
    final id = settings.serverIdFor(url);
    if (settings.loadServer(id) == null) {
      await settings.saveSignInPending(id, true);
    }
    return id;
  });

  /// Takes away what a sign-in stored that ended without a saved server.
  Future<void> endSignIn(String id) async {
    // The next start does it.
    if (!ref.mounted) return;
    final settings = ref.read(settingsRepositoryProvider);
    final vault = ref.read(credentialsStoreProvider);
    return _writes.run(() async {
      if (!settings.loadSignInPending().contains(id)) return;
      if (settings.loadServer(id) == null) {
        await vault.forServer(id).clearAll();
        // [save] failed half-way: the next start takes the certificates as well.
        if (settings.hasOwnTls(id)) return;
      }
      await settings.saveSignInPending(id, false);
    });
  }

  /// What the server's page edits: the addresses of a saved server, the selected one
  /// without a [serverId], and the Wi-Fi networks its local one is used on. Without
  /// a [localUrl] that address goes with its networks, certificates and gateway
  /// credential.
  ///
  /// The local address alone moves no client: [addressSelectorProvider] is told,
  /// and the service.
  Future<void> setAddresses({
    String? serverId,
    required String baseUrl,
    String? localUrl,
    List<String> homeNetworks = const [],
  }) => _writes.run(() async {
    final settings = ref.read(settingsRepositoryProvider);
    final current = _saved(serverId ?? state?.id);
    if (current == null || current.isDemo) return;
    final tls = ref.read(tlsSlotsProvider.notifier);
    final networks = localUrl == null ? const <String>[] : homeNetworks;
    final next = current.withAddresses(baseUrl: baseUrl, localUrl: localUrl);
    // First: a keystore that refuses leaves everything as it was, to try again.
    if (localUrl == null) {
      await tls.change(next.localSlot, (_) => noTlsIdentity);
    } else {
      await tls.keepFor(next.localSlot, localUrl);
    }
    await tls.keepFor(next.defaultSlot, baseUrl);
    // Before the address that is used on them, as an address without any is not.
    await ref.read(homeNetworksStoreProvider).write(next.id, networks);
    await _write(settings, next);
    if (!ref.mounted) return;
    if (next.id != state?.id) {
      tls.install(state);
      ref.container.invalidate(serversProvider);
      unawaited(_tellService());
      return;
    }
    ref.read(homeNetworksProvider.notifier).adopt(networks);
    if (current.baseUrl != baseUrl) ServerReachability.instance.forget();
    tls.install(next);
    state = next;
    // Through the container: the selector is built on this very state.
    ref.container
        .read(addressSelectorProvider)
        ?.update(addressesOf(next, networks))
        .ignore();
    unawaited(_tellService());
  });

  Future<void> _tellService() async =>
      ref.read(backgroundMonitorProvider).sync(BackgroundSync.servers);

  /// Names a saved server; null or blank goes back to its host.
  Future<void> rename(String id, String? label) => _writes.run(() async {
    final current = _saved(id);
    if (current == null) return;
    await _adopt(current.withLabel(label));
  });

  /// The selected server as the app has it, another one as it is stored.
  ServerProfile? _saved(String? id) => id != null && id == state?.id
      ? state
      : ref.read(settingsRepositoryProvider).loadServer(id);

  Future<void> _write(SettingsRepository settings, ServerProfile next) async =>
      next.id == state?.id
      ? await settings.saveProfile(next)
      : await settings.updateServer(next);

  /// A change of [next] that moves nothing.
  Future<void> _adopt(ServerProfile next) async {
    await _write(ref.read(settingsRepositoryProvider), next);
    if (!ref.mounted) return;
    if (next.id == state?.id) state = next;
    ref.container.invalidate(serversProvider);
  }

  /// Records the flavor the server identified itself as (`ServerVersionService`
  /// hears it on every read), because a server replaced behind the same URL must
  /// not keep the old profile. Not [save]: that one is "signed in".
  ///
  /// A flavor that really changes rebuilds [apiClientProvider], and with it every
  /// repository and its latches, exactly as a switch of server does. A `null` that
  /// becomes `bambuddy` (every install from before this field, on its first
  /// launch) is the same profile as far as [ServerProfile]'s equality goes, so it
  /// is written and nothing is told.
  ///
  /// The profile is read when this report's turn comes, not when it was heard: by
  /// then the user may have moved on or removed it. It is about [serverId], where it
  /// was heard, and changes that one alone.
  Future<void> observeFlavor(ServerFlavor flavor, {required String serverId}) =>
      _writes.run(() async {
        if (!ref.mounted) return;
        final current = _saved(serverId);
        if (current == null || current.isDemo || current.flavor == flavor) {
          return;
        }
        await _adopt(current.withFlavor(flavor));
      });

  /// "Sign out and remove" for the selected server, as [remove]. Without one, what
  /// the setup was given goes.
  Future<void> clear() => _remove(null);

  /// "Sign out and remove": the server goes with everything stored to reach it, at
  /// both its addresses: the secrets of the sign-in, the certificates, the login
  /// gateway's credentials and the home networks, and with what the app remembered
  /// about it. The next saved server is then selected, or none. One that is cut
  /// short is finished at the next start ([finishSignOut]).
  Future<void> remove(String id) => _remove(id);

  Future<void> _remove(String? given) {
    // Every store is read first: logging out clears the secrets even if this
    // provider is gone by the time its turn comes.
    final settings = ref.read(settingsRepositoryProvider);
    final credentials = ref.read(credentialsStoreProvider);
    final cookies = ref.read(edgeCookieJarProvider);
    final tls = ref.read(tlsSlotsProvider.notifier);
    final certs = ref.read(clientCertStoreProvider);
    final edges = ref.read(edgeAccessStoreProvider);
    final networks = ref.read(homeNetworksStoreProvider);
    final monitor = ref.read(backgroundMonitorProvider);
    return _writes.run(() async {
      final selected = settings.loadProfile();
      final id = given ?? selected?.id ?? (ref.mounted ? state?.id : null);
      if (id == null) {
        await dropSignInCookies(settings, cookies);
        await tls.dropDraft();
        await dropEdgeSessionEnded(settings);
        if (!ref.mounted) return;
        // Through the container: it is built on this very state.
        ref.container.invalidate(edgeSessionEndedProvider);
        return;
      }
      if (settings.loadServer(id) == null &&
          !(ref.mounted && id == state?.id)) {
        return;
      }
      // The draft's names may change with the servers that are saved.
      await _endAdding();
      await settings.removeServer(id);
      // A service still on it ends that watch first: it would ask with secrets that
      // are going, and raise an alert behind the ones taken down here.
      await monitor.sync(BackgroundSync.servers);
      await takeAlertsDown(settings.alertSlot(id));
      await credentials.forServer(id).clearAll();
      // Before the state, which may open the setup screen: a sign-in started there
      // would lose its own.
      await dropSignInCookies(settings, cookies);
      try {
        await tls.forget(
          id,
          () => forgetServerAccess(
            settings,
            id,
            certs: certs,
            edges: edges,
            networks: networks,
          ),
        );
        await settings.saveSignOutPending(id, false);
      } finally {
        // Everything else is gone by now, so a keystore that refuses must not
        // leave the app on a server it can no longer sign in to.
        await dropEdgeSessionEnded(settings);
        if (ref.mounted) {
          ref.container.invalidate(edgeSessionEndedProvider);
          if (id == state?.id) {
            await _moveTo(settings.loadProfile());
          } else {
            tls.install(state);
            ref.container.invalidate(serversProvider);
          }
        }
      }
    });
  }
}

/// Every saved server, the selected one first, the others in the order they were
/// added. [ServerProfileNotifier] changes them.
final serversProvider = Provider<List<ServerProfile>>((ref) {
  // What is on disk has moved by the time this has.
  ref.watch(serverProfileProvider);
  return ref.watch(settingsRepositoryProvider).loadServers();
});

/// Whether a further server is being added, next to the selected one. Its setup
/// reads and writes [setupTlsSlotProvider]'s identity, never the selected server's.
final addingServerProvider = NotifierProvider<AddingServer, bool>(
  AddingServer.new,
);

class AddingServer extends Notifier<bool> {
  @override
  bool build() => false;

  /// Before the setup opens. Signing in ends it.
  Future<void> begin() async {
    if (state || ref.read(serverProfileProvider) == null) return;
    state = true;
    // What an earlier one left that was not cancelled; next to the demo alone it is
    // what the first setup was given.
    final keep = !ref.read(settingsRepositoryProvider).hasRealServer;
    final tls = ref.read(tlsSlotsProvider.notifier);
    // Queued either way, behind the drop of a setup left a moment ago.
    await ref
        .read(serverProfileProvider.notifier)
        ._writes
        .run(() async => keep ? null : await tls.dropDraft());
  }

  /// Leaves the selected server as it was, and nothing of the other. Also what
  /// leaving the setup does.
  Future<void> cancel() async {
    final adding = state;
    state = false;
    // All begun before the first wait: a setup opened meanwhile starts its own after
    // it, and must not lose that to this one.
    await Future.wait([
      ref.read(tlsSlotsProvider.notifier).setUp(null),
      if (adding) ref.read(serverProfileProvider.notifier)._dropDraft(),
    ]);
  }

  void _ended() => state = false;

  Future<void> _end() async {
    if (!state) return;
    state = false;
    final tls = ref.read(tlsSlotsProvider.notifier);
    await tls.setUp(null);
    await tls.dropDraft();
  }
}

/// Whose certificates and gateway credential a setup screen shows and changes: the
/// draft's for a server being added and for the first one, the selected server's
/// where its own sign-in is renewed.
final setupTlsSlotProvider = Provider<TlsSlot>((ref) {
  final selected = ref.watch(serverProfileProvider.select((p) => p?.id));
  return ref.watch(addingServerProvider) || selected == null
      ? draftTlsSlot
      : (serverId: selected, local: false);
});

/// What the clients of a server are built from. Its local address is not in it:
/// a client moves between the two.
final clientKeyProvider = Provider(
  (ref) => ref.watch(
    serverProfileProvider.select(
      (p) => p == null
          ? null
          : (p.id, p.baseUrl, p.authMode, p.effectiveFlavor.id),
    ),
  ),
);

/// Where the home networks are kept; a fake in tests.
final homeNetworksStoreProvider = Provider<HomeNetworks>(
  (_) => const PrefsHomeNetworks(),
);

/// The ones `main` read for the selected server.
final initialHomeNetworksProvider = Provider<List<String>>((_) => const []);

/// The Wi-Fi networks the selected server's local address is used on. Written
/// through [ServerProfileNotifier.setAddresses].
final homeNetworksProvider =
    NotifierProvider<HomeNetworksNotifier, List<String>>(
      HomeNetworksNotifier.new,
    );

class HomeNetworksNotifier extends Notifier<List<String>> {
  @override
  List<String> build() => ref.read(initialHomeNetworksProvider);

  void adopt(List<String> ssids) => state = List.unmodifiable(ssids);
}

/// The phone's network; a fake in tests.
final networkSourceProvider = Provider<NetworkSource>(
  (_) => const PhoneNetwork(),
);

/// Chooses which of the selected server's addresses requests go to. The same one
/// for as long as the default address stays; null without a server.
final addressSelectorProvider = Provider<AddressSelector?>((ref) {
  ref.watch(serverProfileProvider.select((p) => (p?.id, p?.baseUrl)));
  final profile = ref.read(serverProfileProvider);
  if (profile == null) return null;
  final selector = startAddressSelector(
    profile,
    ref.read(homeNetworksProvider),
    network: ref.watch(networkSourceProvider),
    onChange: (address) => address.isConditional
        // It was chosen because it answered, which also has the screens that
        // failed on the other address ask again.
        ? ServerReachability.instance.sawAnswer()
        : ServerReachability.instance.forget(),
  );
  ref.onDispose(selector.dispose);
  return selector;
});

/// The base URL in use now, for a URL something else than the API client fetches:
/// an image, a stream, a page. Null without a server.
final serverUrlProvider = Provider<String?>((ref) {
  final selector = ref.watch(addressSelectorProvider);
  if (selector == null) return null;
  final sub = selector.changes.listen((_) => ref.invalidateSelf());
  ref.onDispose(sub.cancel);
  return selector.current.url;
});

/// The address in use, as what its certificates and credential are kept under.
final tlsSlotInUseProvider = Provider<TlsSlot>((ref) {
  final profile = ref.watch(serverProfileProvider);
  final url = ref.watch(serverUrlProvider);
  if (profile == null || url == null) return (serverId: null, local: false);
  final selector = ref.read(addressSelectorProvider);
  final shared =
      TransportTable.originOf(Uri.parse(url)) ==
      TransportTable.originOf(Uri.parse(profile.baseUrl));
  // On one origin the default address's are in force (`useServerIdentity`).
  return selector!.onLocal && !shared ? profile.localSlot : profile.defaultSlot;
});

/// Most recently built client, for the transient frame between "change server"
/// clearing the profile and the router redirecting to /setup. Never used for a
/// request (docs/20-providers.md, "The client and the teardown frame").
ApiClient? _lastApiClient;

/// API client for active profile. Requires configured profile — routes without
/// profile redirect to /setup, so UI should never touch this when null.
final apiClientProvider = Provider<ApiClient>((ref) {
  // Only what the client is built from. The whole profile would rebuild the
  // client, every repository and the socket for a label change or for a stored
  // `null` becoming `bambuddy` — and the flavor, which is in the key, is what
  // makes a server swapped behind the same URL drop its latches.
  ref.watch(clientKeyProvider);
  final profile = ref.read(serverProfileProvider);
  if (profile == null) {
    final cached = _lastApiClient;
    if (cached != null) {
      // Expected only during the teardown frame on "change server". If it fires
      // elsewhere, a consumer is reading the client without a null-profile
      // guard and would hit the previous server — surface it in debug.
      assert(() {
        debugPrint('apiClientProvider: reusing last client (profile is null)');
        return true;
      }());
      return cached;
    }
    throw StateError('apiClientProvider used without a server profile');
  }
  final auth = ref.watch(authServiceProvider);
  final selector = ref.watch(addressSelectorProvider)!;
  return _lastApiClient = ApiClient(
    profile: profile,
    credentials: ref.watch(credentialsStoreProvider),
    selector: selector,
    // It may still be answered after the app has moved to another server.
    inUse: () =>
        ref.mounted && ref.read(serverProfileProvider)?.id == profile.id,
    refreshAuth: profile.authMode == AuthMode.jwt
        ? () async => auth.silentReLogin(
            await selector.settledUrl(),
            serverId: profile.id,
          )
        : null,
  );
});

/// The signed-in account (`GET /auth/me`).
final accountRepositoryProvider = Provider<AccountRepository>(
  (ref) => AccountRepository(ref.watch(apiClientProvider).dio),
);

/// Who is signed in, and what they are allowed to do. `null` = nobody known: no
/// profile yet, auth switched off, or a `/auth/me` that didn't answer. Login hands
/// its `user` over through [CurrentUserNotifier.adopt] (docs/20-providers.md, "Identity and
/// permissions").
final currentUserProvider =
    AsyncNotifierProvider<CurrentUserNotifier, CurrentUser?>(
      CurrentUserNotifier.new,
    );

class CurrentUserNotifier extends AsyncNotifier<CurrentUser?> {
  /// Set by [adopt] and consumed by the very next [build]. Saving the profile
  /// is what rebuilds this notifier, and the login that just saved it already
  /// holds the answer — without this hand-off the rebuild would ask the server
  /// for what we were handed a moment ago.
  ({CurrentUser user, String? serverId})? _handedOver;

  @override
  Future<CurrentUser?> build() async {
    final profile = ref.watch(serverProfileProvider);
    final handed = _handedOver;
    _handedOver = null;
    if (profile == null) return null;
    if (handed != null && handed.serverId == profile.id) return handed.user;
    // A no-auth server answers 401 here (`auth.py::get_current_user_info`) —
    // there is no identity behind an anonymous session, and nothing it could be
    // restricted from. The demo backend does serve `/auth/me`, so it stays
    // included.
    if (profile.authMode == AuthMode.none && !profile.isDemo) return null;
    try {
      return await ref.read(accountRepositoryProvider).me();
    } on Object {
      // An identity we failed to read is an unknown one, not a restricted one
      // — see [permissionProvider]. The server keeps enforcing either way.
      return null;
    }
  }

  /// Takes the `user` object a fresh login already carries.
  void adopt(CurrentUser user, {required String? serverId}) {
    _handedOver = (user: user, serverId: serverId);
    state = AsyncData(user);
  }

  /// Before another server is selected: Riverpod shows the last answer until the
  /// next one is in, and that is another server's user with other permissions.
  void forget() => state = const AsyncData(null);

  /// Reads the signed-in user's filament rules again (#3522): a print form acts
  /// on them, and one set or lifted since the app started would mislead it. A
  /// read that fails keeps the answer already held.
  Future<void> rereadFilamentRules() async {
    if (state.value == null) return;
    final ref = this.ref;
    try {
      final me = await ref.read(accountRepositoryProvider).me();
      if (!ref.mounted) return;
      state = AsyncData(me);
    } on AppApiException catch (_) {}
  }

  /// Re-reads `GET /auth/me`. Group membership and permissions can change on
  /// the server while the app is open.
  Future<void> refresh() async {
    final ref = this.ref;
    state = const AsyncLoading<CurrentUser?>();
    final next = await AsyncValue.guard(() async {
      final profile = ref.read(serverProfileProvider);
      if (profile == null) return null;
      if (profile.authMode == AuthMode.none && !profile.isDemo) return null;
      return ref.read(accountRepositoryProvider).me();
    });
    if (!ref.mounted) return;
    state = next;
  }
}

/// The signed-in user's filament rules (#3522); null is "every filament", which
/// is also the answer for an unknown identity.
final filamentPoliciesProvider = Provider<List<FilamentPolicy>?>(
  (ref) => ref.watch(currentUserProvider).value?.filamentPolicies,
);

/// Whether the current user may do [permission] — see [Permissions] for the strings.
/// **Answers `true` whenever the identity is unknown**: the server is the only
/// enforcer, and an empty `permissions` list is *not* unknown. **Not the gate for
/// anything administrative**: use [identifiedPermissionProvider] (docs/20-providers.md, "Identity
/// and permissions").
final permissionProvider = Provider.family<bool, String>(
  (ref, permission) =>
      ref.watch(currentUserProvider).value?.can(permission) ?? true,
);

/// Whether the current user is an admin. Unknown identity answers `true`, as in
/// [permissionProvider], and an API-key session answers `true` here while being
/// refused every administrative route — pair it with
/// [identifiedPermissionProvider].
final isAdminProvider = Provider<bool>(
  (ref) => ref.watch(currentUserProvider).value?.isAdmin ?? true,
);

/// Whether a *known* identity holds [permission] — the gate on the entry points into
/// administration. The opposite of [permissionProvider] on an unknown identity, and
/// an API-key session is refused outright, [CurrentUser.isAdmin] or not
/// (docs/20-providers.md, "Identity and permissions").
final identifiedPermissionProvider = Provider.family<bool, String>((ref, p) {
  if (ref.watch(serverProfileProvider)?.authMode == AuthMode.apiKey) {
    return false;
  }
  final user = ref.watch(currentUserProvider).value;
  return user != null && user.can(p);
});

/// Whether this session may change a printer — its settings, or the location it
/// stands in. **An API-key session never may** (`printers:update` is outside the key
/// scope allowlist); an unknown identity answers yes, as in [permissionProvider]
/// (docs/20-providers.md, "Identity and permissions").
final canUpdatePrintersProvider = Provider<bool>((ref) {
  if (ref.watch(serverProfileProvider)?.authMode == AuthMode.apiKey) {
    return false;
  }
  return ref.watch(permissionProvider(Permissions.printersUpdate));
});

/// The accounts on the server (`GET /users/`).
final usersRepositoryProvider = Provider<UsersRepository>(
  (ref) => UsersRepository(ref.watch(apiClientProvider).dio),
);

/// The groups on the server (`GET /groups/`).
final groupsRepositoryProvider = Provider<GroupsRepository>(
  (ref) => GroupsRepository(
    ref.watch(apiClientProvider).dio,
    ref.watch(serverVersionServiceProvider),
  ),
);

/// Whether a group can be limited to some filaments (#3522). See
/// `GroupsRepository.filamentRulesCapability`.
final groupFilamentRulesProvider = capabilityGate(
  (ref) => ref.watch(groupsRepositoryProvider).filamentRulesCapability,
);

final apiKeysRepositoryProvider = Provider<ApiKeysRepository>(
  (ref) => ApiKeysRepository(
    ref.watch(apiClientProvider).dio,
    ref.watch(serverVersionServiceProvider),
  ),
);

/// Whether the key form may offer "Send notifications". See
/// `ApiKeysRepository.notificationScopeCapability`.
final apiKeyNotificationScopeProvider = capabilityGate(
  (ref) => ref.watch(apiKeysRepositoryProvider).notificationScopeCapability,
);

final printersRepositoryProvider = Provider<PrintersRepository>(
  (ref) => PrintersRepository(
    ref.watch(apiClientProvider).dio,
    ref.watch(serverVersionServiceProvider),
  ),
);

/// Whether the server maps printer states to WLED presets. The printer
/// listing settles it, so nothing probes.
final wledSupportedProvider = capabilityGate(
  (ref) => ref.watch(printersRepositoryProvider).wledCapability,
);

/// Whether the add form asks what kind of printer it is. See
/// `PrintersRepository.printerProvidersCapability`.
final printerProvidersProvider = capabilityGate(
  (ref) => ref.watch(printersRepositoryProvider).printerProvidersCapability,
);

/// Whether the server takes an upload to a printer's storage and prints from it.
/// See `PrinterFilesRepository.uploadCapability`.
final printerFileUploadProvider = capabilityGate(
  (ref) => ref.watch(printerFilesRepositoryProvider).uploadCapability,
);

/// Every printer's configuration, without statuses: the pickers and filters
/// that name printers. `autoDispose`, so each one that opens reads the fleet
/// afresh. A queue item's target picker keeps a busy printer listed, since
/// nothing here drops one (the web edit modal's `showInactive`).
final printerListProvider = FutureProvider.autoDispose<List<Printer>>(
  (ref) => ref.watch(printersRepositoryProvider).fetchPrinters(),
);

/// Whether the server can hold a user's jobs for review (#1620). See
/// `PrintersRepository.reviewGateCapability`; who is held is
/// `awaitingReviewProvider`.
final queueReviewGateProvider = capabilityGate(
  (ref) => ref.watch(printersRepositoryProvider).reviewGateCapability,
);

/// Network discovery (SSDP + subnet scan) for the Add-Printer flow.
final discoveryRepositoryProvider = Provider<DiscoveryRepository>(
  (ref) => DiscoveryRepository(ref.watch(apiClientProvider).dio),
);

final skipObjectsRepositoryProvider = Provider<SkipObjectsRepository>(
  (ref) => SkipObjectsRepository(ref.watch(apiClientProvider).dio),
);

final printerCommandsRepositoryProvider = Provider<PrinterCommandsRepository>(
  (ref) => PrinterCommandsRepository(
    ref.watch(apiClientProvider).dio,
    ref.watch(serverVersionServiceProvider),
  ),
);

/// Whether load and unload reach an AMS-HT slot. See
/// `PrinterCommandsRepository.amsHtLoadCapability`.
final amsHtLoadProvider = capabilityGate(
  (ref) => ref.watch(printerCommandsRepositoryProvider).amsHtLoadCapability,
);

/// Whether the server has Unload All for an AMS 3H. See
/// `PrinterCommandsRepository.ams3hUnloadAllCapability`.
final ams3hUnloadAllProvider = capabilityGate(
  (ref) =>
      ref.watch(printerCommandsRepositoryProvider).ams3hUnloadAllCapability,
);

/// Whether the server has the AMS drying plan. See
/// `PrinterCommandsRepository.dryingPlanCapability`.
final dryingPlanSupportedProvider = capabilityGate(
  (ref) => ref.watch(printerCommandsRepositoryProvider).dryingPlanCapability,
);

/// Whether the server has names and links for the external spool inputs. See
/// `PrinterCommandsRepository.externalSlotsCapability`.
final externalSlotsSupportedProvider = capabilityGate(
  (ref) => ref.watch(printerCommandsRepositoryProvider).externalSlotsCapability,
);

/// Filament presets and the two slot-configuration commands.
final amsSlotConfigRepositoryProvider = Provider<AmsSlotConfigRepository>(
  (ref) => AmsSlotConfigRepository(ref.watch(apiClientProvider).dio),
);

/// AMS sensor history (temperature + humidity charts).
final amsHistoryRepositoryProvider = Provider<AmsHistoryRepository>(
  (ref) => AmsHistoryRepository(ref.watch(apiClientProvider).dio),
);

/// Delayed AMS drying runs. The version service answers whether to offer
/// scheduling until the listing itself has.
final scheduledDryingRepositoryProvider = Provider<ScheduledDryingRepository>(
  (ref) => ScheduledDryingRepository(
    ref.watch(apiClientProvider).dio,
    ref.watch(serverVersionServiceProvider),
  ),
);

/// Filament suppliers — one route family for both inventory backends.
final suppliersRepositoryProvider = Provider<SuppliersRepository>(
  (ref) => SuppliersRepository(
    ref.watch(apiClientProvider).dio,
    ref.watch(serverVersionServiceProvider),
  ),
);

/// Whether this server has filament suppliers. Read by the Filaments tab and by
/// the statistics screen's supplier card.
final suppliersSupportedProvider = capabilityGate(
  (ref) => ref.watch(suppliersRepositoryProvider).capability,
);

/// Saved custom label sheets — one list for both inventory backends.
final labelTemplatesRepositoryProvider = Provider<LabelTemplatesRepository>(
  (ref) => LabelTemplatesRepository(
    ref.watch(apiClientProvider).dio,
    ref.watch(serverVersionServiceProvider),
  ),
);

/// The saved custom sheets, asked again each time the picker opens: someone
/// else may have saved or deleted one since. The request is also what settles
/// [labelTemplatesSupportedProvider], so a failure is the picker's to ignore.
final labelTemplatesProvider =
    FutureProvider.autoDispose<List<SavedLabelTemplate>>(
      (ref) => ref.watch(labelTemplatesRepositoryProvider).list(),
    );

/// Whether this server takes a custom label sheet, saved or one-off. The label
/// picker's own listing settles it, so nothing probes.
final labelTemplatesSupportedProvider = capabilityGate(
  (ref) => ref.watch(labelTemplatesRepositoryProvider).capability,
);

/// Whether this server stores a material number on a spool. Whether the
/// number can also be written is the backend's call: Spoolman's is read-only.
final materialNumberSupportedProvider = capabilityGate(
  (ref) => ref.watch(inventoryRepositoryProvider).materialNumberCapability,
);

/// Whether this server records when a spool was last dried. Every control that
/// *writes* the date rests on this: both update schemas drop `last_dried_at`
/// on an older server and answer 200.
final lastDriedSupportedProvider = capabilityGate(
  (ref) => ref.watch(inventoryRepositoryProvider).lastDriedCapability,
);

final printerLocationsRepositoryProvider = Provider<PrinterLocationsRepository>(
  (ref) => PrinterLocationsRepository(
    ref.watch(apiClientProvider).dio,
    ref.watch(serverVersionServiceProvider),
  ),
);

/// Whether this server has the managed Printer Locations. Read by the printer
/// form, which holds the way in and offers their names, and by the locations
/// screen. See `PrinterLocationsRepository.capability`.
final printerLocationsSupportedProvider = capabilityGate(
  (ref) => ref.watch(printerLocationsRepositoryProvider).capability,
);

/// Home Assistant sensors bound to a storage location — read-only. The version
/// service answers whether the route family is there until the listing itself
/// has.
final locationSensorsRepositoryProvider = Provider<LocationSensorsRepository>(
  (ref) => LocationSensorsRepository(
    ref.watch(apiClientProvider).dio,
    ref.watch(serverVersionServiceProvider),
  ),
);

/// Printer heater history (nozzle / bed / chamber charts). The version service
/// answers whether to offer the chart until the route itself has.
final heaterHistoryRepositoryProvider = Provider<HeaterHistoryRepository>(
  (ref) => HeaterHistoryRepository(
    ref.watch(apiClientProvider).dio,
    ref.watch(serverVersionServiceProvider),
  ),
);

/// Connected server's version, read once per profile. Rebuilt with
/// [apiClientProvider] so switching servers cannot carry the old answer over.
final Provider<ServerVersionService>
serverVersionServiceProvider = Provider<ServerVersionService>((ref) {
  var alive = true;
  ref.onDispose(() => alive = false);
  final heardAt = ref.read(serverProfileProvider)?.id;
  return ServerVersionService(
    ref.watch(apiClientProvider).dio,
    // A read in flight can outlive the client that asked for it.
    onFlavor: (flavor) {
      if (alive && heardAt != null) {
        unawaited(
          ref
              .read(serverProfileProvider.notifier)
              .observeFlavor(flavor, serverId: heardAt),
        );
      }
    },
    // Read when a gate asks, through the repository and not the provider: a
    // provider that is read and not watched is ended by a rebuild without ever
    // answering. The repository folds this read into the provider's own.
    manifest: (identity) async {
      if (!alive || heardAt == null) return null;
      // Taken when asked, and only a non-Bambuddy server ever asks: a Bambuddy
      // must not need the settings store to be built at all.
      return ref
          .read(serverManifestRepositoryProvider)
          .load(serverId: heardAt, flavor: identity.flavor, identity: identity);
    },
  );
});

/// The cached manifest store and the repository that fills it. The client is the
/// app's own, so a server behind a private CA, mutual TLS or a login gateway is
/// asked the way every other request is.
final serverManifestRepositoryProvider = Provider<ServerManifestRepository>((
  ref,
) {
  final repository = ServerManifestRepository(
    ref.watch(apiClientProvider).dio,
    ref
        .watch(settingsRepositoryProvider)
        .manifestStore(ref.read(serverProfileProvider)?.id),
  );
  ref.onDispose(repository.dispose);
  return repository;
});

/// What the connected server's own OpenAPI document says it can do, for a flavor
/// whose capabilities are the document's (`CapabilityPolicy.manifest`); `null`
/// for a Bambuddy, which never consults it, and for a server that could not be
/// read. The gates watch this, so a synchronous screen rebuilds when it lands —
/// the manifest is a provider, not a latch, and pushes into none.
final FutureProvider<ServerManifest?>
serverManifestProvider = FutureProvider.autoDispose<ServerManifest?>((
  ref,
) async {
  ref.keepForServer();
  final profile = ref.watch(
    serverProfileProvider.select(
      (p) => p == null ? null : (p.id, p.effectiveFlavor.id),
    ),
  );
  if (profile == null) return null;
  // Both before the first await: a provider that was rebuilt while the identity
  // was being read may no longer be used.
  final repository = ref.watch(serverManifestRepositoryProvider);
  final identity = await ref.watch(serverIdentityProvider.future);
  // The user may have logged out or moved to another server during the read:
  // what was started for the one they left asks nothing of the next.
  if (!ref.mounted) return null;
  final current = ref.read(serverProfileProvider);
  if (current == null || current.id != profile.$1) return null;
  final flavor = identity?.flavor ?? current.effectiveFlavor;
  if (flavor.policy != CapabilityPolicy.manifest) return null;
  return repository.load(
    serverId: profile.$1,
    flavor: flavor,
    identity: identity,
  );
});

/// How many times contact with the server has been regained — the signal for
/// asking again what an unreachable server could not answer. Bumped by
/// `PrinterStatusesNotifier`, whose idea of "the line is up" (a WebSocket
/// frame or a poll after a gap, including every return from the background)
/// is the app's only one.
final serverContactEpochProvider = NotifierProvider<Epoch, int>(Epoch.new);

/// How many times the user has asked the dashboard to refresh — the signal for
/// every capability gate to drop the refusals its latch recorded before it. A
/// control a 403 hid never calls its route again, so a permission granted on
/// the server since would otherwise wait for a restart.
final refusalsForgottenProvider = NotifierProvider<Epoch, int>(Epoch.new);

/// A counter that only goes up. Never reset, not even for a new server: what
/// it paces lives in the repositories and the version service, which a new
/// server rebuilds anyway.
class Epoch extends Notifier<int> {
  @override
  int build() => 0;

  void bump() => state++;
}

/// Bumped whenever the server says an archived print changed — a timelapse
/// attached, a finish photo added, metadata edited elsewhere.
final archiveChangedProvider = NotifierProvider<Epoch, int>(Epoch.new);

/// Bumped whenever the server says the spool inventory changed — a spool
/// edited on the web, a scale reporting a weight, a tray loaded. The screen
/// reading it re-fetches when it is the tab being looked at.
final inventoryChangedProvider = NotifierProvider<Epoch, int>(Epoch.new);

/// Bumped when a printer's plate changer count moves; the dashboard re-reads its
/// roster, which is where the count lives.
final platesChangedProvider = NotifierProvider<Epoch, int>(Epoch.new);

/// Bumped when the server says its announcements changed.
final announcementsChangedProvider = NotifierProvider<Epoch, int>(Epoch.new);

/// The connected server's version, for a synchronous reader. Warmed by the shell at
/// start and asked again on every regained contact; `null` is "the server did not
/// say" (docs/20-providers.md, "Versions").
final serverVersionProvider = FutureProvider.autoDispose<ServerVersion?>((ref) {
  ref.keepForServer();
  final service = ref.watch(serverVersionServiceProvider);
  if (ref.watch(serverContactEpochProvider) > 0) service.forgetFailure();
  return service.current();
});

/// Which bed-jog sign the connected server expects. On a Bambuddy the version
/// settles it for every build but `1.2.6b1`; on any other server only that
/// server's own `/openapi.json` can, and only by saying so in words
/// (`resolveBedJogConvention`). `/openapi.json` is fetched only when a movement
/// sheet for an A1 / A1 Mini reads this.
///
/// Asked again after every regained contact, and the identity read fresh rather
/// than from [ServerVersionService]'s cache: a server upgraded in place from
/// 1.2.5.5 would otherwise still read as flipping, and a stale "flipped" sends
/// the nozzle into the plate. A failed read is unknown, never the old answer.
final bedJogConventionProvider = FutureProvider.autoDispose<BedJogConvention>((
  ref,
) async {
  ref.keepForServer();
  ref.watch(serverContactEpochProvider);
  // Taken before the first await: a provider read after one may already be
  // rebuilding (a flavor report rebuilds the client).
  final versions = ref.watch(serverVersionServiceProvider);
  final commands = ref.watch(printerCommandsRepositoryProvider);
  final identity = await versions.refreshIdentity();
  try {
    return await resolveBedJogConvention(
      identity: identity,
      fetchOpenApi: commands.fetchOpenApi,
    );
  } on AppApiException {
    return BedJogConvention.unknown;
  }
});

/// Who the connected server is, for the readers that need the flavor as well as
/// the number — today what is counted for the statistics. Warmed and re-asked as
/// [serverVersionProvider] is; both read the one cached answer of the service.
final FutureProvider<ServerIdentity?> serverIdentityProvider =
    FutureProvider<ServerIdentity?>((ref) {
      final service = ref.watch(serverVersionServiceProvider);
      if (ref.watch(serverContactEpochProvider) > 0) service.forgetFailure();
      return service.identity();
    });

/// This app's own build, as `version+buildNumber`. A provider rather than a future
/// in each widget's `State`, which re-enters `waiting` on every call
/// (docs/20-providers.md, "Versions").
final appVersionProvider = FutureProvider<String>((ref) => readAppVersion());

/// The connected server's version string, for the drawer footer. `null` is "nobody
/// knows". `autoDispose` **with a link kept on success** (docs/20-providers.md, "Versions").
final serverVersionLabelProvider = FutureProvider.autoDispose<String?>((ref) {
  // Synchronous on purpose: with no server configured there is nothing to wait
  // for, and handing back a future would put a loading frame in front of an
  // answer that is already known.
  if (ref.watch(serverProfileProvider) == null) return null;
  // Taken here rather than after the await: `keepAlive` belongs to the build,
  // and the provider may be disposed while the read is in flight — closing a
  // link afterwards is safe, taking one is not.
  final keep = ref.keepForServer();
  return ref.watch(serverVersionServiceProvider).reportedVersion().then((
    version,
  ) {
    if (version == null) keep.close();
    return version;
  });
});

/// One latch for the queue and the library (server #3576 added `clears_plate` to
/// both rows at once), so whichever payload is read first answers for both. A
/// test that overrides a repository does not feed this: override the gate too.
final clearsPlateCapabilityProvider = Provider<ObservedCapability>(
  (ref) => ObservedCapability(
    ServerFeature.clearsPlate,
    ref.watch(serverVersionServiceProvider),
  ),
);

final queueRepositoryProvider = Provider<QueueRepository>(
  (ref) => QueueRepository(
    ref.watch(apiClientProvider).dio,
    ref.watch(serverVersionServiceProvider),
    ref.watch(clearsPlateCapabilityProvider),
  ),
);

final batchRepositoryProvider = Provider<BatchRepository>(
  (ref) => BatchRepository(
    ref.watch(apiClientProvider).dio,
    ref.watch(serverVersionServiceProvider),
  ),
);

/// Whether the server stores the three calibration options as `off`/`on`/`auto`.
/// While loading or unknown the print form stays on two states, so no `auto` reaches
/// a server that would reject it (docs/20-providers.md, "Versions").
final triStateCalibrationProvider = capabilityGate(
  (ref) => ref.watch(queueRepositoryProvider).triStateCapability,
);

/// Whether the server has `POST /queue/duplicate`. See
/// `QueueRepository.duplicateCapability`.
final queueDuplicateProvider = capabilityGate(
  (ref) => ref.watch(queueRepositoryProvider).duplicateCapability,
);

/// Whether a queued job can ask for its outcome (#1898) — the print form's
/// "Ask for outcome" switch. See `QueueRepository.outcomeCapability`.
final queueOutcomeProvider = capabilityGate(
  (ref) => ref.watch(queueRepositoryProvider).outcomeCapability,
);

/// Whether a job or a library file can clear its own plate (#3576): the print
/// form's switch, the upload switch and the file's own flag.
final clearsPlateProvider = capabilityGate(
  (ref) => ref.watch(clearsPlateCapabilityProvider),
);

/// Whether a queued job can carry the user's own label (#3847): the label field,
/// the card's label and the filter. See `QueueRepository.labelCapability`.
final queueLabelProvider = capabilityGate(
  (ref) => ref.watch(queueRepositoryProvider).labelCapability,
);

/// Whether a model job may name more models (#2590).
final queueExtraModelsProvider = capabilityGate(
  (ref) => ref.watch(queueRepositoryProvider).extraModelsCapability,
);

/// What the server's own print dialog starts the switch at
/// (`default_confirm_outcome`, Settings → Workflow on the web). A new job here
/// starts from the same answer rather than from one this phone remembers.
final defaultConfirmOutcomeProvider = serverGate<bool>(
  (settings) => settings.settingBool('default_confirm_outcome'),
);

/// Highest chamber target the connected server accepts, in °C — 65 from 1.2.5.7, 60
/// before it and whenever the version is not known yet. A value, not a gate
/// (docs/20-providers.md, "Versions").
final chamberMaxTargetProvider = Provider.autoDispose<int>((ref) {
  // A value spec, not a flag: the `maximum` the server's own document puts on the
  // chamber `target`, capped at what any measured server accepts (decision 6) and
  // 60, today's value for an unknown server, where it says nothing. A Bambuddy
  // keeps its table and never reads the manifest.
  final flavor =
      ref.watch(serverProfileProvider.select((p) => p?.effectiveFlavor)) ??
      ServerFlavor.bambuddy;
  if (flavor.policy == CapabilityPolicy.manifest) {
    return ref.watch(serverManifestProvider).value?.chamberMaxTargetC ??
        ServerVersion.chamberMaxTargetLegacyC;
  }
  return ref.watch(serverVersionProvider).value?.chamberMaxTargetC ??
      ServerVersion.chamberMaxTargetLegacyC;
});

/// Whether library files can be grouped as cross-model alternatives and queued
/// as one job (server #671). Asks the library repository, which prefers what a
/// file listing actually contained over the version number.
final crossModelVariantsProvider = capabilityGate(
  (ref) => ref.watch(libraryRepositoryProvider).variantsCapability,
);

/// Whether the server has `GET /queue/todo` (#3615). See
/// `QueueRepository.todoCapability`.
final queueTodoSupportedProvider = capabilityGate(
  (ref) => ref.watch(queueRepositoryProvider).todoCapability,
);

/// Whether the slice sheet may offer `auto_orient` / `auto_arrange`.
final sliceLayoutOptionsProvider = capabilityGate(
  (ref) => ref.watch(slicerRepositoryProvider).layoutOptionsCapability,
);

/// Whether the slice sheet may offer the nozzle flow and side.
final sliceNozzlesProvider = capabilityGate(
  (ref) => ref.watch(slicerRepositoryProvider).nozzlesCapability,
);

/// Whether the slice sheet may offer one file per plate.
final sliceOnePerPlateProvider = capabilityGate(
  (ref) => ref.watch(slicerRepositoryProvider).onePerPlateCapability,
);

/// Whether the slice sheet may offer copies of the plate.
final sliceCopiesProvider = capabilityGate(
  (ref) => ref.watch(slicerRepositoryProvider).copiesCapability,
);

/// Whether the slice sheet may offer turning and moving objects.
final sliceObjectRotationsProvider = capabilityGate(
  (ref) => ref.watch(slicerRepositoryProvider).objectRotationsCapability,
);

/// Whether the slice form may offer filament settings per slot (#3878).
final sliceFilamentSettingsProvider = capabilityGate(
  (ref) => ref.watch(slicerRepositoryProvider).filamentSettingsCapability,
);

/// Whether the slice sheet may offer the process-override panel. Asks the
/// slicer repository, which prefers what `/slicer/preset-values` answered over
/// the version number.
final processOverridesProvider = capabilityGate(
  (ref) => ref.watch(slicerRepositoryProvider).processOverridesCapability,
);

/// Whether the label sheet may ask where on the sheet to start printing
/// (server #2879). Version-only: see [ServerFeature.labelStartingPosition] for
/// why a PDF response cannot answer it.
final labelStartingPositionProvider = capabilityGate(
  (ref) =>
      ref.watch(inventoryRepositoryProvider).labelStartingPositionCapability,
);

/// Whether moving a spool may be one request (`move` on the assignment, server
/// #1574) instead of an unassign and an assign. Version-only: an older server
/// ignores the field without a word.
final assignmentMoveProvider = capabilityGate(
  (ref) => ref.watch(inventoryRepositoryProvider).assignmentMoveCapability,
);

/// Whether the label sheet may choose the printed lines and a PNG output
/// (server #2981). Version-only, like the start position: an older server takes
/// the fields and answers a PDF with every default line on it.
final labelFieldsProvider = capabilityGate(
  (ref) => ref.watch(inventoryRepositoryProvider).labelFieldsCapability,
);

/// Whether the server takes the label stocks added in 1.4.1. Version-only.
final labelStock141Provider = capabilityGate(
  (ref) => ref.watch(inventoryRepositoryProvider).labelStockCapability,
);

/// Whether "Add to queue" in the file manager may ask which printer or model
/// the files are for (server #3112). Version-only, like the label sheet's.
final libraryQueueTargetProvider = capabilityGate(
  (ref) => ref.watch(libraryRepositoryProvider).queueTargetCapability,
);

final archiveRepositoryProvider = Provider<ArchiveRepository>(
  (ref) => ArchiveRepository(
    ref.watch(apiClientProvider).dio,
    ref.watch(serverVersionServiceProvider),
  ),
);

/// Timelapse metadata, filmstrip, server-side re-encode and download.
final timelapseRepositoryProvider = Provider<TimelapseRepository>(
  (ref) => TimelapseRepository(ref.watch(apiClientProvider).dio),
);

/// Projects (group prints toward a goal + BOM/stats/timeline).
final projectsRepositoryProvider = Provider<ProjectsRepository>(
  (ref) => ProjectsRepository(
    ref.watch(apiClientProvider).dio,
    ref.watch(serverVersionServiceProvider),
  ),
);

/// Whether a project's files carry queued, printing and failed counts (#3745):
/// the status filter, the planned sets and the counts beside the finished one.
final projectFileStatusProvider = capabilityGate(
  (ref) => ref.watch(projectsRepositoryProvider).fileStatusCapability,
);

final smartPlugsRepositoryProvider = Provider<SmartPlugsRepository>(
  (ref) => SmartPlugsRepository(ref.watch(apiClientProvider).dio),
);

/// Print log — one row per run, in a table that outlives the archives it
/// points at. The version service gates the cost/energy columns and the sort
/// control.
final printLogRepositoryProvider = Provider<PrintLogRepository>(
  (ref) => PrintLogRepository(
    ref.watch(apiClientProvider).dio,
    ref.watch(serverVersionServiceProvider),
  ),
);

/// Whether this server sends per-run cost and energy, and honours a sort order
/// (server #2636). Below it both are silent, so the columns and the sort
/// control stay off rather than showing blanks and an order nobody applied.
final printLogCostEnergyProvider = capabilityGate(
  (ref) => ref.watch(printLogRepositoryProvider).costEnergyCapability,
);

final statsRepositoryProvider = Provider<StatsRepository>(
  (ref) => StatsRepository(ref.watch(apiClientProvider).dio),
);

/// The phone's NFC reader; tests replace it with a fake. The demo has its own, so
/// that every feature shows on a device without NFC.
final nfcReaderProvider = Provider<NfcReader>(
  // Only whether it is the demo: a profile that changes otherwise must not make
  // a second reader, whose event channel would take the first one's handler.
  (ref) => ref.watch(serverProfileProvider.select((p) => p?.isDemo ?? false))
      ? const DemoNfcReader()
      : ChannelNfcReader(),
);

final maintenanceRepositoryProvider = Provider<MaintenanceRepository>(
  (ref) => MaintenanceRepository(
    ref.watch(apiClientProvider).dio,
    ref.watch(serverVersionServiceProvider),
  ),
);

/// Whether the server keeps the log of maintenance resets. See
/// `MaintenanceRepository.logCapability`.
final maintenanceLogSupportedProvider = capabilityGate(
  (ref) => ref.watch(maintenanceRepositoryProvider).logCapability,
);

/// Whether a maintenance interval can be counted in prints or grams. See
/// `MaintenanceRepository.countedCapability`.
final maintenanceCountedIntervalsProvider = capabilityGate(
  (ref) => ref.watch(maintenanceRepositoryProvider).countedCapability,
);

final firmwareRepositoryProvider = Provider<FirmwareRepository>(
  (ref) => FirmwareRepository(ref.watch(apiClientProvider).dio),
);

/// File manager / library.
final libraryRepositoryProvider = Provider<LibraryRepository>(
  (ref) => LibraryRepository(
    ref.watch(apiClientProvider).dio,
    ref.watch(serverVersionServiceProvider),
    ref.watch(clearsPlateCapabilityProvider),
  ),
);

/// Printer on-device storage (file manager).
final printerFilesRepositoryProvider = Provider<PrinterFilesRepository>(
  (ref) => PrinterFilesRepository(
    ref.watch(apiClientProvider).dio,
    ref.watch(serverVersionServiceProvider),
  ),
);

/// Server-side slicing (sidecar).
final slicerRepositoryProvider = Provider<SlicerRepository>(
  (ref) => SlicerRepository(
    ref.watch(apiClientProvider).dio,
    ref.watch(serverVersionServiceProvider),
  ),
);

/// Slicer pipelines — reusable preset bundles and their runs. Not `autoDispose`: it
/// caches whether the routes are there at all (docs/20-providers.md, "Repositories that must not
/// be autoDispose").
final pipelinesRepositoryProvider = Provider<PipelinesRepository>(
  (ref) => PipelinesRepository(ref.watch(apiClientProvider).dio),
);

/// The server's shared configuration (`AppSettings`). Not `autoDispose`: it carries
/// the 403 latch the queue settings screen reads (docs/20-providers.md, "Repositories that must not
/// be autoDispose").
final serverSettingsRepositoryProvider = Provider<ServerSettingsRepository>(
  (ref) => ServerSettingsRepository(ref.watch(apiClientProvider).dio),
);

/// Raw server `AppSettings` (best-effort, cached per session). Feature flags
/// derive from this so we fetch `/settings` once.
final serverSettingsProvider =
    AsyncNotifierProvider.autoDispose<
      ServerSettingsNotifier,
      Map<String, dynamic>
    >(ServerSettingsNotifier.new);

/// [Endpoints.uiFlags]. autoDispose, so each screen that asks reads it afresh: billing can be
/// switched on in the web while the app runs, and a read that failed must not
/// stand for the rest of the session.
final serverUiFlagsProvider = FutureProvider.autoDispose<Map<String, dynamic>>(
  (ref) => ref.watch(serverSettingsRepositoryProvider).fetchUiFlags(),
);

/// The UI flags as the label screens read them: a read of their own, because
/// [serverUiFlagsProvider] stays alive for a session without `settings:read`
/// (the low-stock threshold and the queue's shortest-first flag watch it), and a tape
/// changed on the server would
/// then never arrive.
final serverLabelFlagsProvider =
    FutureProvider.autoDispose<Map<String, dynamic>>(
      (ref) => ref.watch(serverSettingsRepositoryProvider).fetchUiFlags(),
    );

/// The server's own label printer (#3612), null on a server without it.
final serverLabelPrinterProvider = Provider.autoDispose<ServerLabelPrinter?>(
  (ref) => serverLabelPrinterFrom(ref.watch(serverLabelFlagsProvider).value),
);

final serverLabelPrinterRepositoryProvider =
    Provider<ServerLabelPrinterRepository>(
      (ref) => ServerLabelPrinterRepository(ref.watch(apiClientProvider).dio),
    );

/// Whether the server enforces cost-center billing, which makes every queue
/// create, edit and start need a `cost_center_id` (maziggy/bambuddy #3256),
/// chosen in the print form from [printableCostCentersProvider]. Read from the
/// UI flags any user may see, else from the full
/// settings on a server too old to have them — the flags win when present,
/// being the only source a non-admin can read; false until either answers.
final billingEnabledProvider = Provider.autoDispose<bool>(
  (ref) => _billingFrom(
    ref.watch(serverUiFlagsProvider).value,
    ref.watch(serverSettingsProvider).value,
  ),
);

/// [billingEnabledProvider] for an action outside a build, once the flags have
/// answered.
Future<bool> settledBillingEnabled(ProviderContainer container) async {
  final flags = container.listen(serverUiFlagsProvider.future, (_, _) {});
  try {
    return _billingFrom(
      await flags.read(),
      await container
          .read(serverSettingsProvider.future)
          .catchError((Object _) => const <String, dynamic>{}),
    );
  } finally {
    flags.close();
  }
}

bool _billingFrom(
  Map<String, dynamic>? flags,
  Map<String, dynamic>? settings,
) =>
    ((flags ?? const {})['billing_enabled'] ??
        (settings ?? const {})['billing_enabled']) ==
    true;

final financeRepositoryProvider = Provider<FinanceRepository>(
  (ref) => FinanceRepository(ref.watch(apiClientProvider).dio),
);

/// The cost centers the print form can book a job to, in the server's order. Empty
/// without billing, and **`null` when this session may not list them** — an API
/// key on a server before #3256 is answered 401, and so is a server with
/// authentication off — which is not the same thing as "none": the first is
/// solved in a browser, the second by an administrator. A password login's 401
/// is a lost session and stays an error.
/// autoDispose, so each form opens on the budget as it stands.
final printableCostCentersProvider =
    FutureProvider.autoDispose<List<CostCenter>?>((ref) async {
      if (!ref.watch(billingEnabledProvider)) return const [];
      try {
        return printableCostCenters(
          await ref.watch(financeRepositoryProvider).myCostCenters(),
        );
      } on AuthException {
        // Only a session with no signed-in user is refused for good. A JWT that
        // got a 401 has lost its session, which the form's retry — and every
        // other request — will say, not "use a browser".
        if (ref.watch(serverProfileProvider)?.authMode == AuthMode.jwt) rethrow;
        return null;
      }
    });

class ServerSettingsNotifier extends AsyncNotifier<Map<String, dynamic>> {
  /// The one request behind this map.
  Future<Map<String, dynamic>> _read(ServerSettingsRepository repository) =>
      repository.fetch();

  @override
  Future<Map<String, dynamic>> build() {
    ref.keepForServer();
    return _read(ref.watch(serverSettingsRepositoryProvider));
  }

  /// Takes the map a write answered with, instead of asking for it again: the reply
  /// to `PUT /settings/` is the whole of `AppSettings`, and a second `GET` could fail
  /// (docs/20-providers.md, "Server settings").
  /// Not when [from] is the server the app has left.
  void adopt(
    Map<String, dynamic> settings, {
    required ServerSettingsRepository from,
  }) {
    if (!ref.mounted) return;
    if (!from.sameServerAs(ref.read(serverSettingsRepositoryProvider))) return;
    state = AsyncValue.data(settings);
  }

  /// Re-reads the settings, keeping what is known if the read fails: an empty map can
  /// only mean the read did not land (docs/20-providers.md, "Server settings").
  Future<void> refresh() async {
    final ref = this.ref;
    final fresh = await _read(ref.read(serverSettingsRepositoryProvider));
    if (!ref.mounted) return;
    if (fresh.isNotEmpty || (state.value ?? const {}).isEmpty) {
      state = AsyncValue.data(fresh);
    }
  }
}

/// [Endpoints.uiPreferences], kept and re-read as [serverSettingsProvider] is.
final serverUiPreferencesProvider =
    AsyncNotifierProvider.autoDispose<
      ServerUiPreferencesNotifier,
      Map<String, dynamic>
    >(ServerUiPreferencesNotifier.new);

class ServerUiPreferencesNotifier extends ServerSettingsNotifier {
  @override
  Future<Map<String, dynamic>> _read(ServerSettingsRepository repository) =>
      repository.fetchUiPreferences();
}

/// Reads again what the web may have changed since the app last asked.
void refreshServerSettings(WidgetRef ref) {
  unawaited(ref.read(serverSettingsProvider.notifier).refresh());
  // Kept alive by a reader that fell back to it (the low-stock threshold, the
  // queue's shortest-first flag): without this it would never ask again.
  if (ref.exists(serverUiFlagsProvider)) ref.invalidate(serverUiFlagsProvider);
  // Only a session that has needed them: most never do.
  if (ref.exists(serverUiPreferencesProvider)) {
    unawaited(ref.read(serverUiPreferencesProvider.notifier).refresh());
  }
}

/// One value derived from the server's settings, for a caller that must tell "not
/// answered yet" from "answered, and the answer is no". For a **gate**: a flag that
/// decides whether a control exists. Derived synchronously; a caller outside a build
/// wants [settledGate] (docs/20-providers.md, "Server settings").
Provider<AsyncValue<T>> serverGate<T>(T Function(Map<String, dynamic>) read) =>
    Provider.autoDispose<AsyncValue<T>>(
      (ref) => ref.watch(serverSettingsProvider).whenData(read),
    );

/// A server capability as a gate a screen can read on its first frame — the
/// [serverGate] of an [ObservedCapability], decided in the latch's order: what
/// the server said, then the version row, then [ObservedCapability.whenUnknown].
/// The whole path, and how to read a gate, is in `docs/20-server-gates.md` ("From
/// latch to screen").
Provider<AsyncValue<bool>> capabilityGate(
  ObservedCapability Function(Ref ref) latchOf,
) => Provider.autoDispose<AsyncValue<bool>>((ref) {
  // A repository that cannot be built (no server profile yet) is an error the
  // reader folds into "no", as it was while every gate was a FutureProvider —
  // not an exception thrown into the widget's build.
  final ObservedCapability latch;
  try {
    latch = latchOf(ref);
  } on Object catch (error, stack) {
    return AsyncError(error, stack);
  }
  final epoch = ref.watch(serverContactEpochProvider);
  latch.forgetRefusalsBefore(ref.watch(refusalsForgottenProvider));
  void heard() => ref.invalidateSelf();
  latch.addListener(heard);
  ref.onDispose(() => latch.removeListener(heard));

  final inFlight = latch.whenUnknown
      ? const AsyncData(true)
      : const AsyncLoading<bool>();

  if (latch.observedAnswer case final answer?) return AsyncData(answer);
  if (latch.canProbe) {
    latch.probeIfUnknown(epoch: epoch);
    return latch.probeFailed ? AsyncData(latch.whenUnknown) : inFlight;
  }
  final feature = latch.feature;
  if (feature == null) return AsyncData(latch.whenUnknown);
  // The declared rung belongs to the flavor (`CapabilityPolicy`). A Bambuddy
  // reads the version table exactly as it always did and never the manifest; any
  // other flavor waits for its manifest, and a gate that is waiting rebuilds when
  // it lands, with no latch listening.
  final flavor =
      ref.watch(serverProfileProvider.select((p) => p?.effectiveFlavor)) ??
      ServerFlavor.bambuddy;
  if (flavor.policy == CapabilityPolicy.manifest) {
    final manifest = ref.watch(serverManifestProvider);
    if (!manifest.hasValue && !manifest.hasError) return inFlight;
    return AsyncData(manifest.value?.declares(feature) ?? latch.whenUnknown);
  }
  final version = ref.watch(serverVersionProvider);
  if (!version.hasValue && !version.hasError) return inFlight;
  return AsyncData(version.value?.supports(feature) ?? latch.whenUnknown);
});

extension AsyncGate on AsyncValue<bool> {
  /// Both must hold. A settled "no" on either side is final even while the
  /// other is unanswered, and an error is handed on rather than turned into
  /// loading — [settledGate] would wait on that forever. Both sides are
  /// evaluated (see "Combining" in `docs/20-server-gates.md`).
  AsyncValue<bool> and(AsyncValue<bool> other) {
    if (value == false || other.value == false) {
      return const AsyncData(false);
    }
    if (hasError) return this;
    if (other.hasError) return other;
    return hasValue && other.hasValue
        ? const AsyncData(true)
        : const AsyncLoading();
  }
}

/// The settled answer of [gate], for code running outside a build, which gets
/// no second look when the settings land. It waits on the gate rather than on
/// `/settings`, so overriding the gate decides the answer.
Future<T> settledGate<T>(
  ProviderContainer providers,
  ProviderListenable<AsyncValue<T>> gate,
) {
  final settled = Completer<T>();
  void offer(AsyncValue<T> answer) {
    if (settled.isCompleted) return;
    if (answer.hasError) {
      settled.completeError(answer.error!, answer.stackTrace);
    } else if (answer.hasValue) {
      settled.complete(answer.requireValue);
    }
  }

  final subscription = providers.listen<AsyncValue<T>>(
    gate,
    (_, answer) => offer(answer),
    fireImmediately: true,
  );
  return settled.future.whenComplete(subscription.close);
}

/// One value derived from the server's settings, resolved immediately against the
/// fallback the server itself would have used. For a **value**, not a gate: nothing
/// is hidden while the settings are in flight (docs/20-providers.md, "Server settings").
Provider<T> serverValue<T>(T Function(Map<String, dynamic>) read) =>
    Provider.autoDispose<T>(
      (ref) => read(ref.watch(serverSettingsProvider).value ?? const {}),
    );

/// Highest `copies` a pipeline run accepts (`pipeline_max_copies`). The server
/// answers **422** above it rather than clamping, so the stepper has to know.
/// 50 is the server's own fallback for an unset or unparseable value
/// (`routes/pipeline_runs.py::run_pipeline`).
final pipelineMaxCopiesProvider = serverValue<int>((settings) {
  final parsed = settings.settingDouble('pipeline_max_copies', 50).toInt();
  return parsed > 0 ? parsed : 50;
});

/// The map to read [key] from: `GET /settings`, or for a session that may not
/// read that (`settings:read` is more than one value is worth, and a 403 there
/// left it at the default) the flags every signed-in user can see
/// (`GET /settings/ui-flags`, which carries the keys pages read for everyone, on
/// a server that has the route). Asked only when the first has no answer.
Map<String, dynamic> settingsOrUiFlags(Ref ref, String key) {
  final asked = ref.watch(serverSettingsProvider);
  final settings = asked.value ?? const {};
  if (settings.containsKey(key)) return settings;
  // Still on its way: the flags are for an answer without the key, not for the
  // wait, or every session would make both requests on a cold start.
  if (asked.isLoading && !asked.hasValue) return const {};
  return ref.watch(serverUiFlagsProvider).value ?? const {};
}

/// Where the low-stock threshold is read from, see [settingsOrUiFlags].
final _lowStockSourceProvider = Provider.autoDispose<Map<String, dynamic>>(
  (ref) => settingsOrUiFlags(ref, lowStockThresholdKey),
);

/// The server-wide low-stock percentage (`low_stock_threshold`, 20 unless set):
/// what a spool without a threshold of its own is measured against, in the
/// list and in the background alert alike.
final lowStockThresholdProvider = Provider.autoDispose<double>(
  (ref) => lowStockThresholdFrom(ref.watch(_lowStockSourceProvider)),
);

/// Whether the server states a low-stock threshold at all. An older one does
/// not, and the alert is then the phone's own.
final serverHasLowStockProvider = Provider.autoDispose<bool>(
  (ref) => ref.watch(_lowStockSourceProvider).containsKey(lowStockThresholdKey),
);

/// The symbol for the currency the server keeps prices in, or `''` when it has
/// not said. Reads the settings the app already fetches once per session.
final currencySymbolProvider = serverValue<String>((settings) {
  final code = settings.settingString('currency');
  return currencySymbol(code is String ? code : null);
});

/// What a kilogram of filament costs where no spool says otherwise
/// (`default_filament_cost`, 25 on a fresh server), which prices a job's preview.
final defaultFilamentCostProvider = serverValue<double>(
  (settings) => settings.settingDouble('default_filament_cost', 25),
);

/// Where the plate-clear setting is read from: `GET /settings`, or for a session
/// that may not read that (no `settings:read`, while still allowed to clear a
/// plate) the UI preferences. Asked only when the first has no answer.
final _plateClearSourceProvider =
    Provider.autoDispose<AsyncValue<Map<String, dynamic>>>((ref) {
      final asked = ref.watch(serverSettingsProvider);
      if (asked.value?.containsKey('require_plate_clear') ?? false) {
        return asked;
      }
      if (asked.isLoading && !asked.hasValue) return const AsyncLoading();
      return ref.watch(serverUiPreferencesProvider);
    });

/// Whether the scheduler requires per-printer plate-clear confirmation before
/// starting queued prints. Gates the plate badge / "clear plate" button and the
/// pre-start confirmation.
final requirePlateClearProvider = Provider.autoDispose<AsyncValue<bool>>(
  (ref) => ref
      .watch(_plateClearSourceProvider)
      .whenData((settings) => settings.settingBool('require_plate_clear')),
);

/// "Prefer lowest remaining filament": among equal matches the mapping picks
/// the emptiest spool, as the web's (`effectivePreferLowest`).
final preferLowestFilamentProvider = serverGate<bool>(
  (settings) => settings.settingBool('prefer_lowest_filament'),
);

/// Printer models with an auto-print G-code snippet configured on the server.
/// Gates the print form's `gcode_injection` checkbox (see
/// [gcodeSnippetModels]): without snippets the flag does nothing, so the web
/// hides it too.
final gcodeSnippetModelsProvider = serverGate<Set<String>>(
  (settings) => gcodeSnippetModels(settings['gcode_snippets']),
);

/// MakerWorld integration (model import).
final makerworldRepositoryProvider = Provider<MakerWorldRepository>(
  (ref) => MakerWorldRepository(ref.watch(apiClientProvider).dio),
);

final threedfpRepositoryProvider = Provider<ThreeDfpRepository>(
  (ref) => ThreeDfpRepository(ref.watch(apiClientProvider).dio),
);

/// Whether this session may connect and use a 3D Filament Profiles account.
final threedfpProvider = capabilityGate(
  (ref) => ref.watch(threedfpRepositoryProvider).capability,
);

/// What the server holds of the user's account; null where it holds none to
/// speak of (see [ThreeDfpRepository.capability]).
final threedfpStatusProvider = FutureProvider.autoDispose<ThreeDfpStatus?>(
  (ref) => ref.watch(threedfpRepositoryProvider).status(),
);

final threedfpFilamentProvider = FutureProvider.autoDispose
    .family<ThreeDfpFilament, int>(
      (ref, id) => ref.watch(threedfpRepositoryProvider).filament(id),
    );

/// Bambu Cloud login (prerequisite for downloads).
final cloudRepositoryProvider = Provider<CloudRepository>(
  (ref) => CloudRepository(ref.watch(apiClientProvider).dio),
);

/// Bambu Cloud login status. Invalidated on login/logout.
final cloudAuthStatusProvider = FutureProvider.autoDispose<CloudAuthStatus>(
  (ref) => ref.watch(cloudRepositoryProvider).status(),
);

/// MakerWorld integration status (can download). Gates import buttons;
/// invalidated on cloud login change.
final makerworldStatusProvider = FutureProvider.autoDispose<MakerWorldStatus>(
  (ref) => ref.watch(makerworldRepositoryProvider).status(),
);

/// Recent MakerWorld imports. Invalidated on successful import.
final makerworldRecentImportsProvider =
    FutureProvider.autoDispose<List<MakerWorldRecentImport>>(
      (ref) => ref.watch(makerworldRepositoryProvider).recentImports(),
    );

/// The server's AI failure detection as the printer cards read it.
final aiDetectionRepositoryProvider = Provider<AiDetectionRepository>(
  (ref) => AiDetectionRepository(ref.watch(apiClientProvider).dio),
);

final spoolbuddyRepositoryProvider = Provider<SpoolBuddyRepository>(
  (ref) => SpoolBuddyRepository(ref.watch(apiClientProvider).dio),
);

/// The server's sidebar links and their counts, read only.
final externalLinksRepositoryProvider = Provider<ExternalLinksRepository>(
  (ref) => ExternalLinksRepository(ref.watch(apiClientProvider).dio),
);

/// Announcements from the Bambuddy maintainers.
final announcementsRepositoryProvider = Provider<AnnouncementsRepository>(
  (ref) => AnnouncementsRepository(ref.watch(apiClientProvider).dio),
);

/// Manyfold library (#1471).
final manyfoldRepositoryProvider = Provider<ManyfoldRepository>(
  (ref) => ManyfoldRepository(ref.watch(apiClientProvider).dio),
);

/// Whether this session may connect Manyfold — `settings:update`, which an API
/// key never holds; a server without auth refuses nobody.
final canConfigureManyfoldProvider = Provider<bool>((ref) {
  if (ref.watch(serverProfileProvider)?.authMode == AuthMode.apiKey) {
    return false;
  }
  return ref.watch(permissionProvider(Permissions.settingsUpdate));
});

/// The filament inventory the server runs — asked once per server, the server
/// being where the choice is made. A failed ask is an error rather than a
/// guess; [inventoryRepositoryProvider] asks again on its next call.
final inventoryBackendProvider = FutureProvider.autoDispose<InventoryBackend>((
  ref,
) {
  ref.keepForServer();
  return detectInventoryBackend(ref.watch(apiClientProvider).dio);
});

/// Inventory data source for the backend the server runs; rebuilt on profile or
/// backend change.
final inventorySourceProvider =
    FutureProvider.autoDispose<SpoolInventorySource>((ref) async {
      ref.keepForServer();
      final dio = ref.watch(apiClientProvider).dio;
      return switch (await ref.watch(inventoryBackendProvider.future)) {
        InventoryBackend.native => NativeInventorySource(dio),
        InventoryBackend.spoolman => SpoolmanInventorySource(dio),
      };
    });

/// Filament inventory. Facade over the chosen source, usable before the server has
/// said which one: its calls wait for the answer. A settled failure is not kept;
/// read [InventoryRepository.backend], never [inventoryBackendProvider]'s future
/// (docs/20-providers.md, "Repositories that must not be autoDispose").
final inventoryRepositoryProvider = Provider<InventoryRepository>((ref) {
  void askAgainIfFailed() {
    final asked = ref.read(inventoryBackendProvider);
    if (asked.hasError && !asked.isLoading) {
      ref.invalidate(inventoryBackendProvider);
    }
  }

  // What was last answered here, for a write of several steps that is half-way
  // when the app moves to another server: this `ref` is gone by then, and a spool
  // taken out of its old slot still has to go into the new one.
  SpoolInventorySource? lastSource;
  InventoryBackend? lastBackend;

  return InventoryRepository.resolving(
    () async {
      if (!ref.mounted && lastSource != null) return lastSource!;
      askAgainIfFailed();
      final source = await ref.read(inventorySourceProvider.future);
      return lastSource = source;
    },
    () async {
      if (!ref.mounted && lastBackend != null) return lastBackend!;
      askAgainIfFailed();
      final backend = await ref.read(inventoryBackendProvider.future);
      return lastBackend = backend;
    },
    ref.watch(serverVersionServiceProvider),
  );
});

/// Profile defaults: what a new spool of a product starts with. Not
/// `autoDispose`, like [inventoryRepositoryProvider]: its latch has to outlive
/// the form that first asked.
final profileDefaultsRepositoryProvider = Provider<ProfileDefaultsRepository>(
  (ref) => ProfileDefaultsRepository(
    ref.watch(apiClientProvider).dio,
    ref.watch(inventoryRepositoryProvider).backend,
    ref.watch(serverVersionServiceProvider),
  ),
);

/// Whether this server has profile defaults. Read by the spool form, which
/// fills itself from one and offers to save one, and by the settings hub.
final profileDefaultsSupportedProvider = capabilityGate(
  (ref) => ref.watch(profileDefaultsRepositoryProvider).capability,
);

/// Service minting the camera stream token (the live view; on servers older
/// than #3025 also every other `?token=` image). Rebuilt with client on profile
/// change.
final cameraTokenServiceProvider = Provider<CameraTokenService>(
  (ref) => CameraTokenService(ref.watch(apiClientProvider).dio),
);

/// Camera token for the live view. Service holds cache; this future provides
/// current token for building the stream URL. Invalidate:
/// `ref.invalidate(cameraTokenProvider)` after 401 from protected resource.
///
/// A lost mint is asked for again ([_askingAgain]).
final cameraTokenProvider = FutureProvider.autoDispose<String>((ref) {
  ref.keepForServer();
  return _askingAgain(ref, ref.watch(cameraTokenServiceProvider).token());
});

/// How long a picture credential waits after a mint that did not get through.
const pictureTokenRetryAfter = Duration(minutes: 1);

/// [mint], asked for again by [ref]'s provider when the connection or the server
/// lost it. Nothing else would: a picture without its credential sends no
/// request, so no 401 ever asks for a new one, and a wall display has nobody to
/// tap Retry.
Future<T> _askingAgain<T>(Ref ref, Future<T> mint) async {
  try {
    return await mint;
  } on AppApiException catch (e) {
    // Answered after it was asked again or its server left: nothing to repeat.
    if (ref.mounted && (e is NetworkException || (e.statusCode ?? 0) >= 500)) {
      final again = Timer(pictureTokenRetryAfter, ref.invalidateSelf);
      ref.onDispose(again.cancel);
    }
    rethrow;
  }
}

/// Service minting the media token (#3025). Rebuilt with client on profile
/// change, like [cameraTokenServiceProvider].
final mediaTokenServiceProvider = Provider<MediaTokenService>(
  (ref) => MediaTokenService(ref.watch(apiClientProvider).dio),
);

/// Picks the credential this server accepts on the media routes — see
/// [MediaAuthService] for the three answers.
final mediaAuthServiceProvider = Provider<MediaAuthService>((ref) {
  final profile = ref.watch(serverProfileProvider);
  return MediaAuthService(
    media: ref.watch(mediaTokenServiceProvider),
    camera: ref.watch(cameraTokenServiceProvider),
    authMode: profile?.authMode ?? AuthMode.none,
    credentials: ref
        .watch(credentialsStoreProvider)
        .forServer(profile?.id ?? ''),
  );
});

/// The credential every media URL is built with. Invalidate together with
/// `ref.read(mediaAuthServiceProvider).invalidate()` after a 401 — see
/// [MediaAuthImageRecovery]. A lost mint is asked for again ([_askingAgain]).
final mediaAuthProvider = FutureProvider.autoDispose<MediaAuth>((ref) {
  ref.keepForServer();
  return _askingAgain(ref, ref.watch(mediaAuthServiceProvider).auth());
});
