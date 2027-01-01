import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:home_widget/home_widget.dart';
import 'package:app_gateway_ui/app_gateway_ui.dart';
import 'package:app_report_ui/app_report_ui.dart';
import 'package:app_server_ui/app_server_ui.dart' show ServerLocalizations;
import 'package:app_usage_ui/app_usage_ui.dart';

import 'core/format/system_clock_sync.dart';
import 'core/notifications/background_api.dart';
import 'core/notifications/hms_actions.dart';
import 'core/notifications/hms_stop_request.dart';
import 'core/notifications/launch_relay.dart';
import 'core/app_context.dart';
import 'core/models/current_user.dart';
import 'core/same_server.dart';
import 'core/theme/appearance_providers.dart';
import 'core/watch/watch_push.dart';
import 'core/theme/dash_theme.dart';
import 'core/widget/widget_publisher.dart';
import 'features/archive/outcome_sheet.dart';
import 'features/controller/controller_picker.dart';
import 'features/dashboard/background_handover.dart';
import 'features/dashboard/controls_providers.dart';
import 'features/dashboard/providers.dart';
import 'features/inventory/inventory_screen.dart' show scanSpoolFlow;
import 'features/makerworld/makerworld_browser.dart';
import 'features/tour/tour_screen.dart';
import 'l10n/app_localizations.dart';
import 'l10n/error_messages.dart';
import 'providers.dart';
import 'router.dart';

/// What the phone app draws its own and the shared screens' words with.
/// Not AppLocalizations.localizationsDelegates: gen-l10n still fills it from
/// flutter_localizations, whose Material strings material_ui widgets do not find.
const appLocalizationsDelegates = <LocalizationsDelegate<dynamic>>[
  AppLocalizations.delegate,
  ReportLocalizations.delegate,
  UsageLocalizations.delegate,
  GatewayLocalizations.delegate,
  ServerLocalizations.delegate,
  ...GlobalMaterialLocalizations.delegates,
];

class BambuddyApp extends ConsumerStatefulWidget {
  const BambuddyApp({super.key});

  @override
  ConsumerState<BambuddyApp> createState() => _BambuddyAppState();
}

class _BambuddyAppState extends ConsumerState<BambuddyApp> {
  StreamSubscription<Uri?>? _widgetClickSub;
  late final MakerWorldBrowser _makerWorld;
  StreamSubscription<HmsStopRequest>? _hmsStopSub;
  StreamSubscription<int>? _outcomeSub;
  // Guard against multiple scanner triggers from one widget tap (cold start may
  // get URI from both initiallyLaunched and stream).
  bool _scanInFlight = false;
  bool _hmsStopInFlight = false;

  /// One outcome sheet at a time. A second print finishing while it is open
  /// keeps its badge in the archive rather than stacking a sheet on a sheet.
  bool _outcomeInFlight = false;

  @override
  void initState() {
    super.initState();
    // Home screen widget taps: cold start (initiallyLaunched) and when app alive
    // (stream). Both carry deep-link `bambuddy://widget?...`.
    _widgetClickSub = HomeWidget.widgetClicked.listen(_onWidgetUri);
    unawaited(HomeWidget.initiallyLaunchedFromHomeWidget().then(_onWidgetUri));
    ref.listenManual(
      appBrandProvider,
      (_, brand) =>
          unawaited(WidgetPublisher.publishPalette(brand).catchError((_) {})),
      fireImmediately: true,
    );
    // The widgets must not go on showing a server the app has left.
    ref.listenManual(serverProfileProvider.select((p) => p?.id), (left, _) {
      if (left != null) {
        unawaited(WidgetPublisher.clear().catchError((_) {}));
      }
    });
    // "Stop printing" tapped on an HMS notification. Same two entrances as the
    // widget above: the stream while the app runs, the launch intent when the
    // tap is what started it.
    _hmsStopSub = hmsStopRequests.stream.listen((request) {
      hmsStopRequests.take();
      _onHmsStopRequest(request);
    });
    _outcomeSub = outcomePrompts.stream.listen((archiveId) {
      outcomePrompts.take();
      _onOutcomePrompt(archiveId);
    });
    unawaited(_onNotificationLaunch());
    _makerWorld = ref.read(makerWorldBrowserProvider)
      ..listen(_onMakerWorldPage);
    // Hand the current profile to a paired Wear OS watch on launch so it can
    // configure itself without the user typing anything. No-ops without a watch.
    _pushToWatch();
    // Stops a service left over from the last launch, then takes the watch
    // relay and the finish-photo hunt, and follows pause and resume from here.
    ref.read(backgroundHandoverProvider).start();
    // Starts the tap probe and the day's flush if the user agreed to usage
    // statistics; does nothing otherwise.
    ref.read(usageControllerProvider);
  }

  @override
  void dispose() {
    _makerWorld.stopListening();
    _widgetClickSub?.cancel();
    _hmsStopSub?.cancel();
    _outcomeSub?.cancel();
    super.dispose();
  }

  /// A notification button that started the app. Its tap never reaches
  /// `onDidReceiveNotificationResponse` — there was no engine to receive it —
  /// so the plugin keeps it on the launch intent and hands it over here. Only
  /// an action with `opensApp` can be in there: every other one is delivered to
  /// the background isolate and never launches anything.
  Future<void> _onNotificationLaunch() async {
    try {
      final launch = await FlutterLocalNotificationsPlugin()
          .getNotificationAppLaunchDetails();
      final response = launch?.notificationResponse;
      if (response != null) await handleNotificationAction(response);
    } on Object {
      // A platform without the plugin (tests, desktop) has no launch details
      // and nothing to recover — the live paths above are unaffected.
    }
    _onHmsStopRequest(hmsStopRequests.take());
    _onOutcomePrompt(outcomePrompts.take());
  }

  /// Asks how a print came out — for a session that may record the answer.
  /// The route checks update-own or update-all against the print's owner, so
  /// for anyone holding neither the sheet could only end in a refusal.
  ///
  /// Waits for `/auth/me` first: while it is out, every permission reads as
  /// held, which would open the sheet for exactly the user this spares. A read
  /// that fails is presumed, like every permission here.
  void _onOutcomePrompt(int? archiveId) {
    if (archiveId == null || _outcomeInFlight) return;
    if (ref.read(serverProfileProvider) == null) return;
    _outcomeInFlight = true;
    final sameServer = ProviderScope.containerOf(
      context,
      listen: false,
    ).sameServer();
    unawaited(() async {
      try {
        try {
          await ref.read(currentUserProvider.future);
        } on Object {
          // Presumed, as above.
        }
        if (!mounted || !sameServer() || !_mayRecordVerdict()) return;
        // Post-frame for the same reason as the stop request: a cold start
        // gets here before there is a navigator to put a sheet on.
        final shown = Completer<void>();
        WidgetsBinding.instance.addPostFrameCallback((_) async {
          final context = rootNavigatorKey.currentContext;
          try {
            if (context != null && sameServer()) {
              await showOutcomeSheet(context, archiveId);
            }
          } finally {
            shown.complete();
          }
        });
        await shown.future;
      } finally {
        _outcomeInFlight = false;
      }
    }());
  }

  bool _mayRecordVerdict() =>
      ref.read(permissionProvider(Permissions.archivesUpdateAll)) ||
      ref.read(permissionProvider(Permissions.archivesUpdateOwn));

  /// Ask before abandoning the print, then send the action the notification
  /// carried. Runs on a post-frame callback for the same reason the scanner
  /// does: a cold start reaches here before there is a navigator to show a
  /// dialog on.
  void _onHmsStopRequest(HmsStopRequest? request) {
    if (request == null || _hmsStopInFlight) return;
    if (ref.read(serverProfileProvider) == null) return;
    _hmsStopInFlight = true;
    final sameServer = ProviderScope.containerOf(
      context,
      listen: false,
    ).sameServer();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final context = rootNavigatorKey.currentContext;
      if (context == null || !sameServer()) {
        _hmsStopInFlight = false;
        return;
      }
      try {
        final l10n = AppLocalizations.of(context);
        final confirmed = await confirmDialog(
          context,
          title: l10n.hmsStopConfirmTitle,
          message: l10n.hmsStopConfirmBody(_printerName(request.printerId)),
          confirmLabel: l10n.hmsStopConfirmAction,
          destructive: true,
          id: 'notif.hms_stop_confirm',
        );
        if (!confirmed || !context.mounted || !sameServer()) return;
        final messenger = ScaffoldMessenger.of(context);
        final result = await ref
            .read(controlsProvider.notifier)
            .executeHmsAction(
              request.printerId,
              printError: request.fullCode,
              action: hmsStopAction,
              jobId: request.jobId,
            );
        messenger.snack(
          result.messageFor(l10n) ?? l10n.hmsActionSent,
          clearQueue: true,
        );
      } finally {
        _hmsStopInFlight = false;
      }
    });
  }

  /// The dialog names the printer the fault belongs to. The roster is whatever
  /// the dashboard last loaded; on a cold start it may not be there yet, and an
  /// id is a poorer name but an honest one.
  String _printerName(int printerId) {
    final printers = ref.read(dashboardProvider).printers;
    final match = printers
        ?.where((p) => p.printer.id == printerId)
        .map((p) => p.printer.name)
        .firstOrNull;
    return match ?? '#$printerId';
  }

  /// "Import to Bambuddy" in the MakerWorld browser tab.
  void _onMakerWorldPage(String address) {
    if (!mounted || ref.read(serverProfileProvider) == null) return;
    ref.read(makerWorldPickedProvider.notifier).picked(address);
    // Post-frame, as a tap that restarted the app gets here before the router.
    WidgetsBinding.instance
      ..addPostFrameCallback((_) {
        if (mounted) showModelSources(ref.read(routerProvider));
      })
      // The tap arrives with no frame scheduled to run the callback after.
      ..ensureVisualUpdate();
  }

  void _onWidgetUri(Uri? uri) {
    if (uri == null) return;
    if (uri.queryParameters['action'] == 'scan') {
      _triggerSpoolScan();
    }
    final printer = int.tryParse(uri.queryParameters['printer'] ?? '');
    if (printer != null) _showPrinter(printer);
  }

  /// Opens the printer tapped on a widget.
  void _showPrinter(int id) {
    if (ref.read(serverProfileProvider) == null) return;
    WidgetsBinding.instance
      ..addPostFrameCallback((_) {
        if (!mounted) return;
        showController(ref.read(routerProvider), id);
      })
      ..ensureVisualUpdate();
  }

  /// Open spool scanner triggered from widget. Requires a signed-in user. Wait for ready navigator — on cold
  /// start first frame may not exist yet.
  void _triggerSpoolScan() {
    if (_scanInFlight) return;
    if (ref.read(serverProfileProvider) == null) return;
    _scanInFlight = true;
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final context = rootNavigatorKey.currentContext;
      if (context == null || isSigningIn(ref.read(routerProvider))) {
        _scanInFlight = false;
        return;
      }
      // Land on Filaments tab, then open scanner.
      context.go('/inventory');
      try {
        await scanSpoolFlow(context, ref);
      } finally {
        _scanInFlight = false;
      }
    });
  }

  void _pushToWatch() => pushConfigToWatch(ref.read);

  /// Kept on disk for the foreground service isolate, which formats the ETA in
  /// its notifications and has no way to read the 24-hour switch itself.
  Future<void> _rememberClockFormat(bool use24Hour) => publishSystemClock(
    use24Hour,
    settings: ref.read(settingsRepositoryProvider),
    monitor: ref.read(backgroundMonitorProvider),
  );

  @override
  Widget build(BuildContext context) {
    // Re-push to the watch whenever the profile (new server, login, "change
    // server") or the accent changes. Best-effort; silently no-ops when no
    // watch is paired.
    ref.listen(serverProfileProvider, (_, _) => _pushToWatch());
    ref.listen(watchThemeProvider, (_, _) => _pushToWatch());
    ref.listen(tlsIdentityProvider, (_, _) => _pushToWatch());
    // Notifications handled ONLY by background isolate (foreground service);
    // foreground status shown by UI itself, so no monitor here.
    final router = ref.watch(routerProvider);
    final brand = ref.watch(appBrandProvider);
    return MaterialApp.router(
      title: 'Bambuddy',
      theme: buildDashThemeData(Brightness.light, brand: brand),
      darkTheme: buildDashThemeData(Brightness.dark, brand: brand),
      themeMode: ref.watch(appearanceProvider.select((p) => p.mode)),
      // Locale auto-detected from system; en = fallback.
      localizationsDelegates: appLocalizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      routerConfig: router,
      // Recording controls have to outlive the report screen — the bug gets
      // reproduced on the dashboard, not there. Wrapping here puts the bar
      // above every route, pushed ones included.
      builder: (context, child) => SystemClockSync(
        onChanged: (use24Hour) => unawaited(_rememberClockFormat(use24Hour)),
        child: RecordingBannerScaffold(
          child: TourHost(
            backButtonDispatcher: router.backButtonDispatcher,
            child: child ?? const SizedBox.shrink(),
          ),
        ),
      ),
    );
  }
}
