import 'package:clock/clock.dart';
import 'package:app_diagnostics/app_diagnostics.dart';
import 'package:app_usage/app_usage.dart';
import 'package:app_usage_ui/app_usage_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_foreground_task/flutter_foreground_task.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'core/api/server_identity_store.dart';
import 'core/api/tls_overrides.dart';
import 'core/demo/demo_backend.dart';
import 'core/theme/appearance_providers.dart';
import 'core/theme/dash_theme.dart';
import 'core/notifications/alarm_ringer.dart';
import 'core/notifications/hms_catalog.dart';
import 'core/notifications/notification_service.dart';
import 'core/settings/settings_repository.dart';
import 'core/usage/usage_stats.dart';
import 'core/watch/wear_relay_engine.dart';
import 'core/app_context.dart';
import 'core/notifications/edge_session_alert.dart';
import 'providers.dart';
import 'features/alarm/alarm_screen.dart';
import 'features/bug_report/report_wiring.dart';
import 'features/usage/usage_wiring.dart';
import 'features/widget_settings/widget_settings_screen.dart';

Future<void> main() async {
  AppStart.at = clock.now();
  WidgetsFlutterBinding.ensureInitialized();
  // The OFL texts of the bundled faces, which dash_ui carries: a font shipped
  // in the APK reaches the licence page no other way.
  registerDashFontLicenses();
  final prefs = await SharedPreferences.getInstance();
  await SettingsRepository(prefs).settleServerIds();
  await SettingsRepository(prefs).settleTourForExistingInstall();
  await finishSignOut(SettingsRepository(prefs));
  final access = await openServerAccess(SettingsRepository(prefs));
  providersKeepIdentity = true;
  // The demo's printer count, before anything can ask the demo for a status.
  // Read here rather than from the provider that owns the setting: nothing
  // watches that provider until the settings screen is opened, so on a cold
  // start the dashboard would show the default however the slider was left.
  // The service isolate makes the same read in its own `onStart`.
  DemoBackend.printingPrinters = SettingsRepository(
    prefs,
  ).loadDemoPrintingCount();
  // The consent as the user left it, before any screen or request can be counted.
  final usage = await UsageStats.open(
    PrefsUsageStorage(SettingsRepository(prefs)),
  );
  final notifications = LocalNotificationService();
  await notifications.init();
  // Told when the gateway stops accepting the browser session; the foreground
  // service and the isolates behind a notification button set their own.
  EdgeSessionAlert(
    settings: SettingsRepository.opened,
    notifications: notifications,
  ).listen();
  // The alarm outlives the service's engine when the app comes back while it
  // rings; then this engine is the one its stop is reported to.
  AlarmRinger.recordReports();
  // HMS description catalog for UI (printer card). Background isolate loads its own.
  await HmsCatalog.instance.load(systemLocale());

  // UI↔background isolate communication port + foreground service options.
  // Service starts only when app goes to background (see dashboard_screen).
  FlutterForegroundTask.initCommunicationPort();
  FlutterForegroundTask.init(
    androidNotificationOptions: AndroidNotificationOptions(
      channelId: 'bg_monitoring',
      channelName: 'Background monitoring',
      channelDescription: 'Keeps watching prints while the app is closed',
      channelImportance: NotificationChannelImportance.LOW,
      priority: NotificationPriority.LOW,
    ),
    iosNotificationOptions: const IOSNotificationOptions(),
    foregroundTaskOptions: ForegroundTaskOptions(
      // Events come from WS stream, not periodic tick.
      eventAction: ForegroundTaskEventAction.nothing(),
      autoRunOnBoot: false,
      // Held for the whole life of the service, which is the whole time the app
      // is backgrounded — and Android vitals counts a foreground service's lock
      // like any other (2 h a day flags the app; we sat at 6.38% of sessions
      // against a 5% bar). It bought nothing in exchange: Doze ignores wake
      // locks, so the only devices it held awake were those already exempt from
      // Doze. Listening on a socket needs no lock of ours — the radio raises a
      // kernel one to deliver the packet.
      allowWakeLock: false,
    ),
  );

  // Before runApp, so the first frame already wears the "System" accent; a
  // platform without a palette answers null.
  final systemSchemes = await readSystemSchemes();

  runApp(
    ProviderScope(
      retry: neverRetry,
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        initialSystemSchemesProvider.overrideWithValue(systemSchemes),
        initialClientCertProvider.overrideWithValue(access.identity.cert),
        initialEdgeAccessProvider.overrideWithValue(access.identity.edge),
        initialLocalTlsProvider.overrideWithValue(access.local),
        initialHomeNetworksProvider.overrideWithValue(access.homeNetworks),
        notificationServiceProvider.overrideWithValue(notifications),
        usageReporterProvider.overrideWithValue(usage),
        reportBindingsOverride,
        usageBindingsOverride,
      ],
      child: const BambuddyApp(),
    ),
  );
}

/// Entry point of the headless engine that answers the watch when this app's
/// process is dead — `WearRelayListenerService` (Kotlin) launches it by name.
///
/// **It has to live in this library, next to `main`.** The pragma keeps a
/// declaration the Dart program never calls, but it cannot keep a *library*
/// nothing imports: with this function in `wear_relay_engine.dart` alone, the
/// name was absent from the release AOT snapshot (verified by grepping
/// `libapp.so` — `startCallback` was there, this was not), so the engine
/// started and never installed its channel handler. A debug build hides it,
/// and CI only builds debug.
@pragma('vm:entry-point')
void wearRelayMain() => serveWearRelay();

/// Entry point of `AlarmActivity`'s engine: the alarm screen over the lock
/// screen (#61). Here for the same reason as [wearRelayMain].
@pragma('vm:entry-point')
void alarmMain() => runAlarmScreen();

/// Entry point of `WidgetSettingsActivity`'s engine: the settings of one
/// home-screen widget. Here for the same reason as [wearRelayMain].
@pragma('vm:entry-point')
void widgetSettingsMain() => runWidgetSettings();
