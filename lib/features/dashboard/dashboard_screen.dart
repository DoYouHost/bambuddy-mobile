import 'dart:math' as math;
import '../../core/printers/printer_bucket.dart';
import '../announcements/announcements_widgets.dart';
import '../announcements/app_update.dart';
import 'package:app_util/app_util.dart';
import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/api/ws_client.dart';
import '../../core/auth/auth_headers.dart';
import 'package:app_diagnostics/app_diagnostics.dart';
import 'package:app_server_ui/app_server_ui.dart'
    show ServerLocalizations, ServerSwitcherList;
import 'package:app_report_ui/app_report_ui.dart' show bugReportRoute;
import 'package:app_usage_ui/app_usage_ui.dart' show askForUsageStats;
import '../../core/format/duration_format.dart';
import '../../core/models/current_user.dart' show Permissions;
import '../../core/models/external_link.dart' show externalLinksBadgeTotal;
import '../../core/models/printer_status.dart';
import '../../core/notifications/hms_catalog.dart';
import '../../core/notifications/battery_optimization.dart';
import '../../core/settings/sign_in_reason.dart';
import '../../data/printers_repository.dart';
import '../../l10n/app_localizations.dart';
import '../../l10n/error_messages.dart';
import '../links/external_links_providers.dart';
import '../links/external_links_screen.dart' show ExternalLinkBadge;
import '../pipelines/pipelines_providers.dart' show pipelinesSupportedProvider;
import '../servers/add_server.dart';
import '../servers/server_items.dart';
import '../setup/providers.dart' show setupControllerProvider;
import '../common/dash_async.dart';
import '../../providers.dart';
import '../../core/app_context.dart';
import 'card_collapse_providers.dart';
import 'dashboard_filters.dart';
import 'dashboard_sort.dart';
import 'dashboard_view_store.dart';
import 'providers.dart';
import 'ai_detection_providers.dart';
import 'scheduled_drying_providers.dart';
import 'smart_plugs_providers.dart';
import '../../core/theme/dash_theme.dart';
import 'widgets/connection_banner.dart';
import 'widgets/edge_session_banner.dart';
import 'widgets/connection_mode_chip.dart';
import 'widgets/dashboard_filter_sheet.dart';
import '../controller/controller_picker.dart';
import '../tour/tour_beacon.dart';
import '../tour/tour_screen.dart';
import 'widgets/power_breakdown_sheet.dart';
import 'widgets/printer_card.dart';
import 'background_handover.dart';
import 'ws_providers.dart';

class DashboardScreen extends ConsumerStatefulWidget {
  const DashboardScreen({super.key});

  @override
  ConsumerState<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends ConsumerState<DashboardScreen>
    with DashEntrance<DashboardScreen> {
  String _query = '';
  AppLifecycleListener? _lifecycle;

  /// Whether the "sign in again" warning already ran in this launch.
  bool _signInWarned = false;

  /// Whether a check for it is in flight — a resume landing mid-check would
  /// otherwise walk past the guard and open a second dialog.
  bool _signInChecking = false;

  /// A resume asked for the check while one was running, which may have read
  /// the flag too early to see what that resume came back with.
  bool _signInRecheck = false;

  /// The generic session-expiry listener already sent the user to `/setup`.
  /// Set from the listener, read by the warning, so only one of the two speaks.
  bool _authExpiredHandled = false;

  /// Whether the tour and the notification onboarding of the first frame are
  /// over, so a resume may raise the sign-in warning without stacking it on
  /// them.
  bool _firstRunPromptsDone = false;

  static const _onboardingFlag = 'notif_onboarded';

  /// Rows past this place arrive together with the last staggered one, so a long
  /// list does not make the bottom of the screen wait.
  static const _entranceStaggered = 5;

  /// [row] as the list's [index]th, rising in while the entrance is open. The key
  /// is what the list finds a row by when a section folds, so it sits on the
  /// wrapper and the row keeps its own inside.
  Widget _entering(int index, Key key, Widget row) => DashRiseIn(
    key: key,
    play: entranceOpen,
    replay: entranceEpoch,
    delay: DashMotion.stagger * math.min(index, _entranceStaggered),
    child: row,
  );

  @override
  void initState() {
    super.initState();
    // The tour's dashboard runs over the demo next to the real one, which keeps
    // owning the first-run prompts and the sign-in warning.
    if (ref.read(tourBeaconProvider) != null) return;
    // Who watches the printers across pause and resume is the app's
    // [backgroundHandoverProvider]; this screen only owns the dialog below.
    _lifecycle = AppLifecycleListener(
      // The background isolate may have met the rejection while we were away.
      // Not while the first-run prompts are up: the system's own permission
      // dialog closing is a resume too, and [_onFirstFrame] asks for the
      // warning itself once they are done.
      onResume: () {
        // The background isolate may have found the gateway session ended.
        unawaited(ref.read(edgeSessionEndedProvider.notifier).refresh());
        if (_firstRunPromptsDone) unawaited(_maybeWarnSignInRequired());
      },
    );
    // After first render: one-time notification onboarding (permission +
    // request to allow "Unrestricted" battery usage), then the sign-in warning.
    // Sequential so the two never stack dialogs on a first run.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      unawaited(_onFirstFrame());
    });
  }

  Future<void> _onFirstFrame() async {
    if (!mounted) return;
    try {
      // Before the permission prompt: the tour explains the app the prompt is
      // asking about.
      await _maybeRunTour();
      if (mounted) await _maybeOnboardNotifications();
      // After the permission prompt, so the two never stack on a first run.
      // A rejected sign-in explains why nothing loads, so its warning does not
      // wait behind a question nobody needs answered first.
      if (mounted &&
          !ref.read(settingsRepositoryProvider).loadSignInRequired()) {
        await askForUsageStats(context, ref);
      }
    } catch (error, stack) {
      // Reported as an uncaught error at once, as the unawaited call would
      // have, rather than let out: the warning below is the one thing that
      // tells a user whose login was rejected why nothing loads, and it must
      // not wait behind a prompt that failed.
      Zone.current.handleUncaughtError(error, stack);
    }
    _firstRunPromptsDone = true;
    await _maybeWarnSignInRequired();
  }

  /// The guided tour, once, after the first sign-in on this install. Marked
  /// seen only when it ends, so a tour cut short by the app being killed runs
  /// again on the next start.
  Future<void> _maybeRunTour() async {
    final settings = ref.read(settingsRepositoryProvider);
    if (!settings.tourDue || !mounted) return;
    await TourHost.open(context);
    // Gone while it ran (the session ended under it): not seen to the end.
    if (!mounted) return;
    await settings.saveTourSeen();
  }

  /// Warns once per app open that the server rejected the remembered login.
  ///
  /// Both places that notice it are invisible to the user — the 401 interceptor
  /// and the background token refresh — and afterwards the app simply stops
  /// loading anything. The one message it would otherwise show is "session
  /// expired", which reads as "sign in with the same password again"; the point
  /// here is that the saved password is the thing that stopped working, and that
  /// the app has stopped replaying it rather than keep spending the server's
  /// failed-attempt budget. Cleared when a profile is saved again
  /// (`ServerProfileNotifier.save`), so it keeps reappearing until then.
  Future<void> _maybeWarnSignInRequired() async {
    // `_signInWarned` cannot stand in for `_signInChecking`: it is only set
    // once the flag turns out to be on, and a check that found it off has to
    // leave the door open for the next resume.
    if (_signInWarned || !mounted) return;
    if (_signInChecking) {
      // The check may have read the flag before the rejection was written, and
      // this resume may be what tells us so: asked again once it is over.
      _signInRecheck = true;
      return;
    }
    _signInChecking = true;
    // Held across the whole check, dialog included. Everything below awaits,
    // and `_signInWarned` only goes up at the very end of it: releasing the
    // latch earlier lets a resume that lands in between open a second copy of
    // a dialog that cannot be dismissed.
    try {
      do {
        _signInRecheck = false;
        await _checkSignInRequired();
      } while (_signInRecheck && !_signInWarned && mounted);
    } finally {
      _signInChecking = false;
    }
  }

  Future<void> _checkSignInRequired() async {
    // Both writers are other isolates, so the rejection this asks about is
    // only on disk.
    final settings = await ref.read(settingsRepositoryProvider).reloaded();
    if (!mounted) return;
    final reason = settings.loadSignInReason();

    if (!settings.loadSignInRequired()) {
      // Nobody rejected these credentials — they are not there at all, and the
      // two places that raise the flag only ever hear a rejection. Raised here
      // so that a session which ended without a word still ends visibly.
      if (!await _credentialMissing()) return;
      await settings.saveSignInRequired(
        true,
        reason: SignInReason.credentialsMissing,
      );
      return _showSignInRequired(SignInReason.credentialsMissing);
    }

    // The store answers again, so whatever ate the credential was passing: a
    // Keystore that was briefly unavailable rather than a key that is gone.
    // Nothing else lowers the flag but signing in, so without this the app
    // would keep asking for one it no longer needs.
    if (reason == SignInReason.credentialsMissing &&
        !await _credentialMissing()) {
      await settings.saveSignInRequired(false);
      return;
    }
    return _showSignInRequired(reason);
  }

  /// Asked only where the answer decides something. On a Keystore that is not
  /// answering this costs two reads, a 300 ms retry each, and a warning per key
  /// in the log — on every resume, for a question the branch above may not even
  /// be asking.
  Future<bool> _credentialMissing() async {
    final profile = ref.read(serverProfileProvider);
    if (profile == null) return false;
    return credentialMissing(
      profile.authMode,
      ref.read(credentialsStoreProvider).forServer(profile.id),
    );
  }

  Future<void> _showSignInRequired(SignInReason reason) async {
    // The generic expiry path got there first and is already on `/setup`;
    // opening a dialog over it would explain a screen the user has left.
    if (!mounted || _authExpiredHandled) return;
    // Once per launch: a resume must not re-open it, but the next open must.
    _signInWarned = true;
    final l10n = AppLocalizations.of(context);
    // One way out, and no "later": every screen behind this dialog is server
    // data the app can no longer fetch, so postponing buys a dashboard of empty
    // lists and 401s. The one thing worth doing without a session — filing a
    // report about it — is on the setup screen this leads to.
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => logSurface(
        'sign_in_required',
        PopScope(
          canPop: false,
          child: AlertDialog(
            // A large system font can make the text taller than the screen.
            scrollable: true,
            icon: const Icon(Icons.lock_outline),
            title: Text(l10n.signInRequiredTitle),
            // 2FA gets its own wording: the saved password is fine there, and
            // sending the user off to reset it would waste their time on the
            // wrong thing.
            content: Text(
              switch (reason) {
                SignInReason.credentialsRejected => l10n.signInRequiredBody,
                SignInReason.twoFactorRequired =>
                  l10n.signInRequiredTwoFactorBody,
                SignInReason.credentialsMissing =>
                  l10n.signInRequiredMissingBody,
              },
              // Centred like the icon and the title above it. Left-aligned text
              // under a centred heading reads as two dialogs stacked.
              textAlign: TextAlign.center,
            ),
            actions: [
              // Full width, the way `confirmDialog` lays its pair out: the
              // actions sit in an `OverflowBar`, which hands its widest child
              // the dialog's whole width. A lone button left at its content
              // width hugs the right edge and reads as a different app.
              SizedBox(
                width: double.maxFinite,
                child: FilledButton(
                  onPressed: () => Navigator.pop(dialogContext),
                  child: Text(l10n.signInRequiredAction),
                ).tagged('sign_in_required.confirm'),
              ),
            ],
          ),
        ),
      ),
    );
    if (mounted) await _toSignIn();
  }

  /// A further server being added is given up: the setup is one, and it would sign
  /// in to this one as if it were the other.
  Future<void> _toSignIn() async {
    final router = GoRouter.of(context);
    if (ref.read(addingServerProvider)) {
      final container = ProviderScope.containerOf(context, listen: false);
      await container.read(addingServerProvider.notifier).cancel();
      container.invalidate(setupControllerProvider);
      if (!mounted) return;
    }
    router.go('/setup');
  }

  Future<void> _maybeOnboardNotifications() async {
    final prefs = ref.read(sharedPreferencesProvider);
    if (prefs.getBool(_onboardingFlag) ?? false) return;
    final granted = await _runNotificationOnboarding();
    // Marked done only once it actually landed. Writing the flag before asking
    // spent the one automatic prompt on a run the user may have dismissed by
    // accident — and Android keeps showing its dialog until it is refused
    // twice, so a first "no" is worth another launch rather than permanent
    // silence.
    if (granted) await prefs.setBool(_onboardingFlag, true);
  }

  /// Requests notification permission, and if app is not exempt from battery
  /// optimization — shows a dialog with link to settings.
  ///
  /// `manual` = triggered by button (not auto-onboarding): then on "quiet"
  /// paths (permission denied / already set up) show SnackBar
  /// so button doesn't look dead.
  ///
  /// Answers whether the permission is in hand, which is what decides if the
  /// automatic run counts as done.
  Future<bool> _runNotificationOnboarding({bool manual = false}) async {
    final messenger = ScaffoldMessenger.of(context);
    final l10n = AppLocalizations.of(context);
    final granted = await ref
        .read(notificationServiceProvider)
        .requestPermission();
    if (!mounted) return granted;
    if (!granted) {
      if (manual) {
        messenger.snack(l10n.notificationsBlocked);
      }
      return false;
    }
    final battery = BatteryOptimization();
    if (await battery.isIgnoring()) {
      if (manual && mounted) {
        messenger.snack(l10n.notificationsReady);
      }
      return true;
    }
    if (!mounted) return true;
    final open = await confirmDialog(
      context,
      title: l10n.batteryOptTitle,
      message: l10n.batteryOptBody,
      confirmLabel: l10n.batteryOptAllow,
      cancelLabel: l10n.batteryOptLater,
      id: 'battery_opt',
    );
    if (open && mounted) await battery.openSettings();
    return true;
  }

  /// Notification menu: background monitoring toggle + re-onboard
  /// (permission/battery). Opened from bell icon.
  void _openNotificationMenu(BuildContext context, AppLocalizations l10n) {
    dashSheet<void>(
      context,
      scrollControlled: false,
      builder: (sheetCtx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Consumer(
              builder: (ctx, ref, _) {
                final enabled = ref.watch(bgMonitoringEnabledProvider);
                return logTag(
                  'notifications_menu.background',
                  SwitchListTile(
                    secondary: const Icon(Icons.sync),
                    title: Text(l10n.bgMonitoringToggle),
                    subtitle: Text(l10n.bgMonitoringSubtitle),
                    value: enabled,
                    onChanged: (v) => _setBgMonitoring(sheetCtx, ref, l10n, v),
                  ),
                );
              },
            ),
            logTag(
              'notifications_menu.events',
              ListTile(
                leading: const Icon(Icons.tune),
                title: Text(l10n.notifEventsMenu),
                onTap: () {
                  Navigator.pop(sheetCtx);
                  context.push('/settings/notifications');
                },
              ),
            ),
            logTag(
              'notifications_menu.battery',
              ListTile(
                leading: const Icon(Icons.battery_saver),
                title: Text(l10n.batteryOptMenu),
                onTap: () {
                  Navigator.pop(sheetCtx);
                  _runNotificationOnboarding(manual: true);
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _setBgMonitoring(
    BuildContext sheetCtx,
    WidgetRef ref,
    AppLocalizations l10n,
    bool enabled,
  ) async {
    final messenger = ScaffoldMessenger.of(context);
    // Read before the await: [ref] is the sheet's, gone once it is dismissed.
    final handover = ref.read(backgroundHandoverProvider);
    await ref.read(bgMonitoringEnabledProvider.notifier).set(enabled);
    // Enabling is the handover's to hear: in front only other servers need a service.
    if (!enabled) await handover.stopDisabledService();
    if (sheetCtx.mounted) closeOwnRoute(sheetCtx);
    messenger.snack(enabled ? l10n.bgMonitoringOn : l10n.bgMonitoringOff);
  }

  @override
  void dispose() {
    _lifecycle?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    // Session expiry → graceful return to setup, never crash or dead dashboard.
    //
    // Skipped once the sign-in warning has taken over: both end at `/setup`,
    // and a 401 answered by a missing credential raises them together — a
    // snack bar saying the session expired under a dialog saying the key is
    // unreadable, with a route change between them.
    ref.listen(dashboardProvider.select((s) => s.authExpired), (_, expired) {
      if (expired && !_signInWarned) {
        _authExpiredHandled = true;
        ScaffoldMessenger.of(context).snack(l10n.sessionExpired);
        unawaited(_toSignIn());
      }
    });

    final state = ref.watch(dashboardProvider);
    // With several servers the drawer says which one this is.
    final several = ref.watch(serversProvider.select((s) => s.length > 1));
    final demoLabel = ref.watch(
      serverProfileProvider.select(
        (p) => !several && (p?.isDemo ?? false) ? p!.label : null,
      ),
    );
    final statuses = ref.watch(printerStatusesProvider);
    ref.watch(dashboardViewPersistenceProvider);
    final filters = ref.watch(dashboardFiltersProvider);
    final sort = ref.watch(dashboardSortProvider);
    final collapsedGroups = ref.watch(dashboardCollapsedGroupsProvider);
    final collapse = ref.watch(printerCardCollapseProvider);
    final wsState = ref.watch(wsConnectionStateProvider).value;
    final t = DashTokens.of(context);

    // Keep proactive JWT + image-credential refresh alive while dashboard is on
    // screen, and start them (idempotently). Lifecycle pauses/resumes them.
    ref.watch(tokenRefresherProvider)?.start();
    ref.watch(cameraTokenRefresherProvider)?.start();
    ref.watch(mediaAuthRefresherProvider)?.start();

    // Full-screen dark/light gradient backdrop behind a transparent Scaffold —
    // gives the seamless "designed screen" look through the app bar.
    return Container(
      decoration: BoxDecoration(gradient: t.backgroundGradient),
      child: Scaffold(
        backgroundColor: Colors.transparent,
        drawer: _AppDrawer(profileLabel: demoLabel),
        onDrawerChanged: (open) {
          if (open) {
            ref.read(tourBeaconProvider)?.signal('dashboard.drawer');
            // A count moves while the app stays open; the tile should not
            // show the one from the last return to the foreground.
            ref.invalidate(externalLinksProvider);
          }
        },
        appBar: loggedAppBar(
          AppBar(
            elevation: 0,
            scrolledUnderElevation: 0,
            // Same button AppBar would build implicitly, but named for the log
            // — this screen always has a drawer, so there is no condition to
            // keep.
            leading: logTag(
              'chrome.drawer',
              const TourTarget(
                id: 'chrome.drawer',
                child: AnnouncementsDrawerButton(),
              ),
            ),
            title: Text(
              l10n.printersTitle,
              style: t.displayLg.copyWith(letterSpacing: DashTracking.tight),
            ),
            iconTheme: IconThemeData(color: t.textPrimary),
            actions: [
              const Center(child: ConnectionModeChip()),
              const SizedBox(width: DashSpace.xs),
              // One menu for the three actions: as separate icons they left
              // the title two letters wide next to the connection chip.
              PopupMenuButton<VoidCallback>(
                iconColor: t.textPrimary,
                onSelected: (action) => action(),
                itemBuilder: (_) => [
                  _menuItem(
                    'dashboard.add_printer',
                    Icons.add,
                    l10n.addPrinterTitle,
                    () => context.push('/printers/add'),
                  ),
                  _menuItem(
                    'dashboard.notifications_menu',
                    Icons.notifications_active_outlined,
                    l10n.batteryOptMenu,
                    () => _openNotificationMenu(context, l10n),
                  ),
                  _menuItem(
                    'dashboard.wall_mode',
                    Icons.view_quilt_outlined,
                    l10n.wallModeTitle,
                    // Push, never go: the wall runs on this screen's lifecycle.
                    () => context.push('/wall'),
                  ),
                  _menuItem(
                    'dashboard.controller',
                    Icons.touch_app_outlined,
                    l10n.controllerTitle,
                    () => openController(context, ref),
                  ),
                ],
              ).tagged('dashboard.menu').tourTarget('dashboard.menu'),
            ],
            bottom: demoLabel == null
                ? null
                : PreferredSize(
                    preferredSize: const Size.fromHeight(18),
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: DashSpace.xs),
                      child: Text(demoLabel, style: t.monoMicro),
                    ),
                  ),
          ),
        ),
        body: Column(
          children: [
            const EdgeSessionBanner(),
            const AppUpdateReadyBanner(),
            if (state.stale)
              ConnectionBanner(
                id: 'dashboard.stale_banner',
                message: l10n.serverUnreachableStale,
              )
            // WS resuming connection, but polling still provides fresh data —
            // informational banner, not alarming. Don't duplicate "stale"
            // banner.
            else if (_wsReconnecting(wsState))
              ConnectionBanner(
                id: 'dashboard.ws_reconnecting_banner',
                message: l10n.wsReconnecting,
                tone: BannerTone.info,
              ),
            Expanded(
              child: _body(
                context,
                state,
                statuses,
                filters,
                sort,
                collapsedGroups,
                collapse,
                l10n,
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Show WS banner when actively trying to restore connection —
  /// not on `connected` (silent) or `suspended` (app in background).
  bool _wsReconnecting(WsConnectionState? s) =>
      s == WsConnectionState.connecting || s == WsConnectionState.waitingRetry;

  Widget _body(
    BuildContext context,
    DashboardState state,
    Map<int, PrinterStatus> statuses,
    DashboardFilters savedFilters,
    DashboardSort sort,
    Set<String> collapsedGroups,
    PrinterCardCollapse collapse,
    AppLocalizations l10n,
  ) {
    // Nothing to show yet: the spinner only while the server might still
    // answer. Once a request has found it unreachable, every screen says so at
    // once — see [serverReachableProvider].
    if (state.printers == null) {
      return ValueListenableBuilder<bool?>(
        valueListenable: ServerReachability.instance.reachable,
        builder: (context, reachable, _) {
          if (state.loading && reachable != false) return const DashLoading();
          return AsyncErrorView(
            message: state.error?.localized(l10n) ?? l10n.connectFailed,
            retryLabel: l10n.retry,
            onRetry: () {
              // See [dashAsync]: the try gets its spinner back.
              ServerReachability.instance.forget();
              ref.read(dashboardProvider.notifier).refresh();
            },
          );
        },
      );
    }
    if (state.loading) {
      return const DashLoading();
    }

    // Roster from polling, statuses from the WS + poll lanes.
    final printers = withLiveStatuses(state.printers!, statuses);
    final locations = printerLocationsOf([
      for (final p in printers) p.printer.location,
    ]);
    // A saved location can outlive what it matched — renamed, cleared, or the
    // only printer that had it gone. Left in place it would hide every printer,
    // and with it the control to undo it (the web's #2833). This frame already
    // draws without it; the saved one is let go of right after.
    final stale =
        savedFilters.location != null &&
        !locations.contains(savedFilters.location);
    final filters = stale
        ? savedFilters.copyWith(location: null)
        : savedFilters;
    if (stale) {
      Future.microtask(() {
        if (mounted) {
          ref.read(dashboardFiltersProvider.notifier).state = filters;
        }
      });
    }
    final q = _query.trim().toLowerCase();
    final filtered = sortPrinters([
      for (final p in printers)
        if ((q.isEmpty || p.printer.name.toLowerCase().contains(q)) &&
            filters.matches(
              classifyPrinter(p.status, describe: HmsCatalog.instance.describe),
              p.printer.location,
            ))
          p,
    ], sort);
    final groups = groupPrinters(filtered, sort);
    // Headers and printers in one flat list, so a folded section simply has
    // none of its printers in it.
    final rows = <Object>[
      if (groups == null)
        ...filtered
      else
        for (final g in groups) ...[
          g,
          if (!collapsedGroups.contains(g.key)) ...g.printers,
        ],
    ];
    // A row that scrolls into view later, or a printer that shows up over the
    // socket, appears as it is: the window closes a second after the first rows.
    if (rows.isNotEmpty) armEntrance();

    // Show the search + filter row whenever there is more than one printer, or
    // filters are active (so the user can always clear a filter that hid them
    // all).
    final hasSearch = printers.length > 1 || filters.activeCount > 0;
    final filtersActive = filters.activeCount > 0;

    // The header is a pinned, scroll-linked sliver: as the list scrolls the
    // summary card compacts to a thin bar and the search field rolls away,
    // reclaiming space; scrolling back to the top restores both. Being driven
    // by the sliver's own shrinkOffset (not a scroll listener) keeps it smooth.
    return RefreshIndicator(
      onRefresh: () {
        // Also forget what the two history routes last answered. A 403 or 404
        // takes their chart shortcuts off the cards, and with the shortcut gone
        // nothing calls the route again — so a permission granted on the server
        // would otherwise need an app restart to show up. Recreating the
        // repositories drops the latch; the "supported" providers watch them.
        ref.invalidate(heaterHistoryRepositoryProvider);
        ref.invalidate(amsHistoryRepositoryProvider);
        // The same for every other capability a 403 hid (pipelines, archive
        // media, spool presets, tags…) — the refusal only, not the repository
        // and the data behind it.
        ref.read(refusalsForgottenProvider.notifier).bump();
        // Nothing polls the scheduled runs, so this is where a row someone
        // added from the web — or one the scheduler has since picked up —
        // reaches the card.
        ref.invalidate(scheduledDryingsProvider);
        // What was changed on the web: a setting decides which controls a
        // card has.
        refreshServerSettings(ref);
        // Detection that was off when the print started is asked about only
        // here and on regained contact. No print panel, no provider to ask.
        if (ref.exists(aiDetectionProvider)) {
          unawaited(ref.read(aiDetectionProvider.notifier).refresh());
        }
        return ref.read(dashboardProvider.notifier).refresh();
      },
      child: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          SliverPersistentHeader(
            pinned: true,
            delegate: _DashHeaderDelegate(
              printers: printers,
              hasSearch: hasSearch,
              hint: l10n.searchPrinters,
              filterCount: filters.activeCount,
              onQuery: (v) => setState(() => _query = v),
              onOpenFilters: () => showDashboardFilterSheet(context),
            ),
          ),
          if (filtered.isEmpty)
            SliverFillRemaining(
              hasScrollBody: false,
              child: Padding(
                padding: const EdgeInsets.all(DashSpace.xxl),
                child: Center(
                  child: Text(
                    printers.isEmpty
                        ? l10n.noPrinters
                        : filtersActive
                        ? l10n.noPrintersMatchFilters
                        : l10n.noSearchResults(_query),
                  ),
                ),
              ),
            )
          else
            SliverPadding(
              padding: const EdgeInsets.only(bottom: DashSpace.sm),
              sliver: SliverList.builder(
                itemCount: rows.length,
                // Cards and headers move when a section folds; finding them by
                // key keeps a card's state instead of building it again.
                findChildIndexCallback: (key) {
                  final i = rows.indexWhere(
                    (r) => switch (r) {
                      PrinterGroup g => ValueKey(g.key) == key,
                      PrinterWithStatus p => ValueKey(p.printer.id) == key,
                      _ => false,
                    },
                  );
                  return i < 0 ? null : i;
                },
                itemBuilder: (_, i) {
                  final row = rows[i];
                  if (row is PrinterGroup) {
                    return _entering(
                      i,
                      ValueKey(row.key),
                      _GroupHeader(
                        key: ValueKey(row.key),
                        group: row,
                        open: !collapsedGroups.contains(row.key),
                        onToggle: () {
                          // Read now, not the set this frame was built with.
                          final folded = ref.read(
                            dashboardCollapsedGroupsProvider,
                          );
                          ref
                              .read(dashboardCollapsedGroupsProvider.notifier)
                              .state = {
                            ...folded.difference({row.key}),
                            if (!folded.contains(row.key)) row.key,
                          };
                        },
                      ),
                    );
                  }
                  final item = row as PrinterWithStatus;
                  final id = item.printer.id;
                  return _entering(
                    i,
                    ValueKey(id),
                    PrinterCard(
                      key: ValueKey(id),
                      item: item,
                      inTouchSince: ref
                          .read(printerStatusesProvider.notifier)
                          .inTouchSince,
                      collapsed: collapse.isCollapsed(id),
                      onCollapsedChanged: (collapsed) => ref
                          .read(printerCardCollapseProvider.notifier)
                          .set(id, collapsed),
                    ),
                  );
                },
              ),
            ),
        ],
      ),
    );
  }
}

/// The heading of one section of the list — a location, a model or a status
/// — with its count; a tap folds the printers under it away.
class _GroupHeader extends StatelessWidget {
  const _GroupHeader({
    super.key,
    required this.group,
    required this.open,
    required this.onToggle,
  });

  final PrinterGroup group;
  final bool open;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final t = DashTokens.of(context);
    final l10n = AppLocalizations.of(context);
    final bucket = group.bucket;
    final label = bucket != null
        ? statusBucketLabel(l10n, bucket)
        : group.name ??
              (group.by == PrinterSort.location
                  ? l10n.dashboardGroupUngrouped
                  : l10n.dashboardGroupUnknownModel);
    final dot = switch (bucket) {
      null ||
      PrinterStatusBucket.idle ||
      PrinterStatusBucket.printing => t.accentGreen,
      PrinterStatusBucket.error => t.danger,
      PrinterStatusBucket.paused => t.warning,
      PrinterStatusBucket.finished => t.accentBlue,
      _ => t.textTertiary,
    };
    return logTag(
      'dashboard.group',
      expanded: open,
      InkWell(
        onTap: onToggle,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            DashSpace.gutter,
            DashSpace.md,
            DashSpace.gutter,
            DashSpace.xs,
          ),
          child: Row(
            children: [
              Icon(
                open ? Icons.expand_more : Icons.chevron_right,
                color: t.textSecondary,
              ),
              const SizedBox(width: DashSpace.sm),
              DecoratedBox(
                decoration: BoxDecoration(color: dot, shape: BoxShape.circle),
                child: const SizedBox.square(dimension: _groupDotSize),
              ),
              const SizedBox(width: DashSpace.sm),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: t.titleMd,
                ),
              ),
              const SizedBox(width: DashSpace.sm),
              Text('(${group.printers.length})', style: t.bodyPlain),
            ],
          ),
        ),
      ),
    );
  }
}

/// The coloured dot before a section's name.
const _groupDotSize = 8.0;

/// Navigation drawer with "app-level" screens (secondary to bottom bar tabs):
/// Statistics, settings, About. Hamburger auto-appears in
/// Dashboard AppBar because Scaffold has `drawer` set.
class _AppDrawer extends ConsumerStatefulWidget {
  const _AppDrawer({this.profileLabel});

  final String? profileLabel;

  /// Side of the app icon in the header.
  static const _iconSize = 52.0;

  /// Scale the icon grows from while the header settles.
  static const _logoFrom = 0.8;

  @override
  ConsumerState<_AppDrawer> createState() => _AppDrawerState();
}

class _AppDrawerState extends ConsumerState<_AppDrawer> {
  /// The saved servers in place of the screens.
  bool _switching = false;

  /// The drawer goes first, and the router opens the other server's dashboard and
  /// says which it is.
  void _select(String id) {
    final profiles = ref.read(serverProfileProvider.notifier);
    Scaffold.of(context).closeDrawer();
    unawaited(profiles.select(id));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final t = DashTokens.of(context);
    final inTour = ref.watch(tourBeaconProvider) != null;
    final servers = ref.watch(serverItemsProvider);
    final several = !inTour && servers.length > 1;
    // The asset is 512x512, so without this it decodes at full size for a
    // 52 dp tile. Width alone, as in `MediaImage`.
    final iconDecodeWidth =
        (_AppDrawer._iconSize * MediaQuery.devicePixelRatioOf(context)).round();
    return Drawer(
      backgroundColor: t.overlaySurface,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Branded header: app icon in raised tile + name + profile,
          // on a soft accent glow (instead of empty DrawerHeader rect).
          ClipRect(
            child: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    t.accentGreen.withValues(
                      alpha: t.isDark ? DashAlpha.wash : DashAlpha.wash,
                    ),
                    t.accentGreen.withValues(
                      alpha: t.isDark ? DashAlpha.faint : DashAlpha.faint,
                    ),
                  ],
                ),
              ),
              child: Stack(
                children: [
                  // Glow — accent circle blurred in top-right corner.
                  Positioned(
                    top: -48,
                    right: -36,
                    // The alpha moves, not an `Opacity` around the circle: that
                    // would take an offscreen layer on every frame of the slide.
                    child: _HeaderSettle(
                      builder: (context, settled, _) => Container(
                        width: DashSize.d160,
                        height: DashSize.d160,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: t.accentGreen.withValues(
                            alpha: DashAlpha.wash * settled,
                          ),
                        ),
                      ),
                    ),
                  ),
                  SafeArea(
                    bottom: false,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(
                        DashSpace.gutter,
                        DashSpace.xl,
                        DashSpace.gutter,
                        DashSpace.xl,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            children: [
                              _HeaderSettle(
                                builder: (context, settled, child) =>
                                    Transform.scale(
                                      scale:
                                          _AppDrawer._logoFrom +
                                          (1 - _AppDrawer._logoFrom) * settled,
                                      child: child,
                                    ),
                                child: Container(
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(
                                      DashRadius.lg,
                                    ),
                                    boxShadow: [
                                      BoxShadow(
                                        color: Colors.black.withValues(
                                          alpha: DashAlpha.wash,
                                        ),
                                        blurRadius: DashBlur.lg,
                                        offset: const Offset(0, 4),
                                      ),
                                    ],
                                    border: Border.all(color: t.subCardBorder),
                                  ),
                                  child: ClipRRect(
                                    borderRadius: BorderRadius.circular(
                                      DashRadius.lg,
                                    ),
                                    child: Image.asset(
                                      'assets/icon/app_logo.png',
                                      width: _AppDrawer._iconSize,
                                      height: _AppDrawer._iconSize,
                                      cacheWidth: iconDecodeWidth,
                                      fit: BoxFit.cover,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: DashSpace.lg),
                              Expanded(
                                child: several
                                    ? _HeaderName(
                                        server: servers
                                            .firstWhere((s) => s.selected)
                                            .name,
                                        expanded: _switching,
                                        onTap: () => setState(
                                          () => _switching = !_switching,
                                        ),
                                      )
                                    : _HeaderName(server: widget.profileLabel),
                              ),
                              const AnnouncementsHeaderButton(),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          Expanded(
            // No stretch: on Impeller every stretch start allocates an
            // offscreen copy of the list (a ~30 ms frame), and this list
            // overflows so little that nearly every swipe starts one.
            child: ScrollConfiguration(
              behavior: ScrollConfiguration.of(
                context,
              ).copyWith(overscroll: false),
              child: ListView(
                padding: const EdgeInsets.symmetric(vertical: DashSpace.sm),
                children: [
                  if (_switching && several)
                    ServerSwitcherList(
                      area: 'drawer',
                      servers: servers,
                      onSelect: _select,
                      onAdd: () {
                        Scaffold.of(context).closeDrawer();
                        unawaited(openAddServer(context));
                      },
                      onManage: () {
                        Scaffold.of(context).closeDrawer();
                        context.push('/settings/servers');
                      },
                    )
                  else ...[
                    _DrawerTile(
                      icon: Icons.folder_outlined,
                      label: l10n.fileManagerMenu,
                      onTap: () {
                        Navigator.pop(context);
                        context.push('/files');
                      },
                      id: 'drawer.files',
                    ),
                    _DrawerTile(
                      icon: Icons.travel_explore_rounded,
                      label: l10n.modelSourcesTitle,
                      onTap: () {
                        Navigator.pop(context);
                        context.push('/model-sources');
                      },
                      // Id kept from when the screen was MakerWorld-only: log
                      // ids are wire values.
                      id: 'drawer.makerworld',
                    ),
                    _DrawerTile(
                      icon: Icons.qr_code_2_rounded,
                      label: l10n.swatchCodesMenu,
                      onTap: () {
                        Navigator.pop(context);
                        context.push('/swatches');
                      },
                      id: 'drawer.swatches',
                    ),
                    _DrawerTile(
                      icon: Icons.folder_special_outlined,
                      label: l10n.projectsMenu,
                      onTap: () {
                        Navigator.pop(context);
                        context.push('/projects');
                      },
                      id: 'drawer.projects',
                    ),
                    // Absent for a session that may not read links, a server
                    // without any and one without the route — the list is empty
                    // in all three. The count is every link's together.
                    if (ref.watch(externalLinksProvider).value case final links?
                        when links.isNotEmpty)
                      _DrawerTile(
                        icon: Icons.link_rounded,
                        label: l10n.linkedAppsTitle,
                        onTap: () {
                          Navigator.pop(context);
                          context.push('/links');
                        },
                        id: 'drawer.linked_apps',
                        trailing: switch (externalLinksBadgeTotal(links)) {
                          0 => null,
                          final total => ExternalLinkBadge(count: total),
                        },
                      ),
                    _DrawerTile(
                      icon: Icons.bar_chart_rounded,
                      label: l10n.menuStatistics,
                      onTap: () {
                        Navigator.pop(context);
                        context.push('/stats');
                      },
                      id: 'drawer.stats',
                    ),
                    // Only where billing is on and this account has a ledger: no
                    // API key can read one, so a key session never sees the
                    // entry.
                    if (ref.watch(billingEnabledProvider) &&
                        ref.watch(
                          identifiedPermissionProvider(
                            Permissions.costCentersReadOwn,
                          ),
                        ))
                      _DrawerTile(
                        icon: Icons.account_balance_wallet_outlined,
                        label: l10n.financeMenu,
                        onTap: () {
                          Navigator.pop(context);
                          context.push('/finance');
                        },
                        id: 'drawer.finance',
                      ),
                    // Absent until a call has proved the routes are there and
                    // this session may read them: an older server 404s, and an
                    // API key was refused every pipeline permission before server
                    // 1.2.5.3. Probed rather than versioned — the routes predate
                    // the renumbering to 1.2.5, so no threshold reads both
                    // schemes.
                    if (ref.watch(pipelinesSupportedProvider).orFalse)
                      _DrawerTile(
                        icon: Icons.account_tree_outlined,
                        label: l10n.pipelinesMenu,
                        onTap: () {
                          Navigator.pop(context);
                          context.push('/pipelines');
                        },
                        id: 'drawer.pipelines',
                      ),
                    // Signing out there would end the tour's demo.
                    if (!inTour)
                      _DrawerTile(
                        icon: Icons.lan_outlined,
                        label: several
                            ? ServerLocalizations.of(context).serverServers
                            : l10n.serverPageTitle,
                        onTap: () {
                          Navigator.pop(context);
                          context.push('/settings/servers');
                        },
                        id: 'drawer.servers',
                      ),
                    _DrawerTile(
                      icon: Icons.settings_outlined,
                      label: l10n.appSettingsMenu,
                      onTap: () {
                        Navigator.pop(context);
                        context.push('/settings/app');
                      },
                      id: 'drawer.app_settings',
                    ),
                    // Everything this app changes on the server, behind one
                    // entry: the queue scheduler, maintenance, the Bambu Cloud
                    // account and administration. Ungated — an API key and an
                    // anonymous session both have something to do in there, and
                    // the gate that would have hidden it (`canOpenAdminProvider`)
                    // is about accounts, not about settings.
                    _DrawerTile(
                      icon: Icons.dns_outlined,
                      label: l10n.serverSettingsMenu,
                      onTap: () {
                        Navigator.pop(context);
                        context.push('/settings/server');
                      },
                      id: 'drawer.server_settings',
                    ),
                    const Divider(
                      indent: DashSpace.gutter,
                      endIndent: DashSpace.gutter,
                      height: DashSpace.lg,
                    ),
                    // The tour's demo is not what a report would be about.
                    if (!inTour)
                      _DrawerTile(
                        icon: Icons.bug_report_outlined,
                        label: l10n.bugReportMenu,
                        onTap: () {
                          Navigator.pop(context);
                          context.push(bugReportRoute);
                        },
                        id: 'drawer.bug_report',
                      ),
                    _DrawerTile(
                      icon: Icons.info_outline_rounded,
                      label: l10n.aboutMenu,
                      onTap: () {
                        Navigator.pop(context);
                        context.push('/about');
                      },
                      id: 'drawer.about',
                    ),
                  ],
                ],
              ),
            ),
          ),
          // Footer with both versions — this app's, read from package
          // metadata (like the About screen), and the server's.
          const Divider(height: 1),
          const SafeArea(
            top: false,
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                DashSpace.gutter,
                DashSpace.md,
                DashSpace.gutter,
                DashSpace.md,
              ),
              child: _DrawerVersions(),
            ),
          ),
        ],
      ),
    );
  }
}

/// Plays [builder] from 0 to 1 once each time the drawer is mounted: Flutter
/// drops a closed drawer's contents, so every opening is a fresh state, while a
/// rebuild of an open drawer leaves it alone. It starts a fifth of the way in,
/// so the header settles just after the slide.
class _HeaderSettle extends StatelessWidget {
  const _HeaderSettle({required this.builder, this.child});

  final ValueWidgetBuilder<double> builder;
  final Widget? child;

  static const _late = Interval(0.2, 1, curve: DashMotion.enterCurve);

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(begin: 0, end: 1),
    duration: DashMotion.of(context, DashMotion.enter),
    builder: (context, t, child) => builder(context, _late.transform(t), child),
    child: child,
  );
}

/// Drawer footer: this app's version over the connected server's.
///
/// Both lines are one phrasing (`App x` / `Server y`) rather than the
/// `Bambuddy v0.14.0` this used to carry over the unprefixed server line: two
/// lines answering the same question read as answering different ones when one
/// of them is spelled differently. The `v` is gone rather than copied onto the
/// server line — `ServerVersion` strips a leading `v` because the server
/// sometimes sends one itself, so that line would have read `Server v v1.2.6`.
/// The name is not repeated either; the drawer header carries it already.
class _DrawerVersions extends ConsumerWidget {
  const _DrawerVersions();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = DashTokens.of(context);
    final l10n = AppLocalizations.of(context);
    final app = ref.watch(appVersionProvider).value;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: DashSpace.xs),
          child: Icon(
            Icons.print_outlined,
            size: DashIcon.sm,
            color: t.textTertiary,
          ),
        ),
        const SizedBox(width: DashSpace.sm),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(l10n.appVersionLabel(app ?? '…'), style: t.labelSoft),
              Text(
                serverVersionText(l10n, ref.watch(serverVersionLabelProvider)),
                style: t.labelSoft,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// The application's name over the server's. With [onTap] the two together open
/// the switcher: a target tall enough without making the header any taller.
class _HeaderName extends StatelessWidget {
  const _HeaderName({required this.server, this.expanded = false, this.onTap});

  final String? server;
  final bool expanded;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final t = DashTokens.of(context);
    final name = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Bambuddy',
          style: t.display.copyWith(letterSpacing: DashTracking.label),
        ),
        const SizedBox(height: DashSpace.xs),
        _ProfileChip(
          label: server,
          arrow: onTap == null
              ? null
              : expanded
              ? Icons.expand_less_rounded
              : Icons.expand_more_rounded,
        ),
      ],
    );
    if (onTap == null) return name;
    return logTag(
      'drawer.switcher',
      expanded: expanded,
      MergeSemantics(
        child: Semantics(
          button: true,
          child: Material(
            color: Colors.transparent,
            borderRadius: BorderRadius.circular(DashRadius.md),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: onTap,
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  minWidth: double.infinity,
                  minHeight: DashSize.d48,
                ),
                child: name,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Profile label (server address) as gentle "chip" under app name.
/// When no profile — hide to not leave blank space.
class _ProfileChip extends StatelessWidget {
  const _ProfileChip({required this.label, this.arrow});

  final String? label;
  final IconData? arrow;

  @override
  Widget build(BuildContext context) {
    if (label == null) return const SizedBox.shrink();
    final t = DashTokens.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: DashSpace.md,
        vertical: DashSpace.xs,
      ),
      decoration: t.subCardBox(DashRadius.xl),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.dns_rounded, size: DashIcon.xs, color: t.textSecondary),
          const SizedBox(width: DashSpace.xs),
          Flexible(
            child: Text(
              label!,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: t.label.copyWith(color: t.textSecondary),
            ),
          ),
          if (arrow != null) ...[
            const SizedBox(width: DashSpace.xs),
            Icon(arrow, size: DashIcon.xs, color: t.textSecondary),
          ],
        ],
      ),
    );
  }
}

/// Drawer item in M3 style — rounded "pill" shape with ripple,
/// tinted icon tile and chevron suggesting navigation. Optional `tint`
/// highlights item (e.g. change server). Extracted for list brevity.
class _DrawerTile extends StatelessWidget {
  const _DrawerTile({
    required this.icon,
    required this.label,
    required this.onTap,
    required this.id,
    this.trailing,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  /// Between the label and the chevron, e.g. a count.
  final Widget? trailing;

  /// Name for the diagnostic log; the visible label is localized and is not
  /// recorded.
  final String id;

  @override
  Widget build(BuildContext context) {
    final t = DashTokens.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: DashSpace.gutter,
        vertical: DashSpace.xs,
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(DashRadius.lg),
        clipBehavior: Clip.antiAlias,
        child: logTag(
          id,
          TourTarget(
            id: id,
            child: InkWell(
              onTap: onTap,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: DashSpace.md,
                  vertical: DashSpace.sm,
                ),
                child: Row(
                  children: [
                    DashIconTile(
                      icon: icon,
                      size: DashSize.d40,
                      radius: DashRadius.md,
                      iconSize: DashIcon.md,
                    ),
                    const SizedBox(width: DashSpace.lg),
                    Expanded(child: Text(label, style: t.bodyStrong)),
                    if (trailing != null) ...[
                      trailing!,
                      const SizedBox(width: DashSpace.sm),
                    ],
                    Icon(
                      Icons.chevron_right_rounded,
                      size: DashIcon.md,
                      color: t.textTertiary,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Pinned, scroll-linked dashboard header: the summary card compacts and the
/// search field rolls away as the list scrolls. All motion derives from the
/// sliver's [shrinkOffset], so it tracks the finger exactly (no jank/jumps).
class _DashHeaderDelegate extends SliverPersistentHeaderDelegate {
  _DashHeaderDelegate({
    required this.printers,
    required this.hasSearch,
    required this.hint,
    required this.filterCount,
    required this.onQuery,
    required this.onOpenFilters,
  });

  final List<PrinterWithStatus> printers;
  final bool hasSearch;
  final String hint;
  final int filterCount;
  final ValueChanged<String> onQuery;
  final VoidCallback onOpenFilters;

  // Heights carry generous slack; content is clipped, never overflowed.
  static const double _statusFull = 60;
  static const double _statusCompact = 56;
  static const double _searchH = DashSearchBarBody.height;

  @override
  double get maxExtent => _statusFull + (hasSearch ? _searchH : 0);

  @override
  double get minExtent => _statusCompact;

  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlaps) {
    final range = maxExtent - minExtent;
    final extent = (maxExtent - shrinkOffset).clamp(minExtent, maxExtent);
    final shrink = range <= 0
        ? 1.0
        : ((maxExtent - extent) / range).clamp(0.0, 1.0);
    final searchH = hasSearch ? _searchH * (1 - shrink) : 0.0;
    final statusH = extent - searchH;
    // Fades in as soon as the list starts sliding under the bar; at the very
    // top it stays clear so the background gradient shows through untouched.
    final bgAlpha = (shrink * 2).clamp(0.0, 1.0);
    final column = Column(
      children: [
        SizedBox(
          height: statusH,
          child: _SummaryHeader(printers: printers, shrink: shrink),
        ),
        if (hasSearch)
          SizedBox(
            height: searchH,
            // Render the field at full size and clip as the row shrinks, so
            // the field itself never reflows — only the reveal changes.
            child: ClipRect(
              child: OverflowBox(
                minHeight: _searchH,
                maxHeight: _searchH,
                alignment: Alignment.topCenter,
                child: Opacity(
                  opacity: (1 - shrink * 1.4).clamp(0.0, 1.0),
                  child: DashSearchBarBody(
                    child: DashSearchField(
                      id: 'dashboard.search',
                      hintText: hint,
                      onChanged: onQuery,
                      trailing: [
                        FilterButton(
                          count: filterCount,
                          tooltip: AppLocalizations.of(
                            context,
                          ).dashboardFilters,
                          id: 'dashboard.filters',
                          onTap: onOpenFilters,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
    if (bgAlpha < 0.01) return ClipRect(child: column);

    // Fully opaque fill spanning the whole bar, edge to edge — the card alone
    // can't hide the list, tiles would still slide through the gutters around
    // it. It paints the screen's own background gradient (a flat color can't
    // match it and shows as a patch against the transparent app bar above).
    return ClipRect(
      child: Stack(
        fit: StackFit.passthrough,
        children: [
          Positioned.fill(child: _HeaderBackdrop(opacity: bgAlpha)),
          column,
        ],
      ),
    );
  }

  @override
  bool shouldRebuild(covariant _DashHeaderDelegate old) =>
      old.printers != printers ||
      old.hasSearch != hasSearch ||
      old.hint != hint ||
      old.filterCount != filterCount;
}

/// Opaque backdrop for the pinned header. A flat color can't match the screen's
/// radial [DashTokens.backgroundGradient] — it reads as a patch against the
/// transparent app bar above it. So this paints that very gradient, shaded for
/// the whole screen, letting the bar continue the backdrop seamlessly while
/// still hiding the list scrolling behind it.
class _HeaderBackdrop extends LeafRenderObjectWidget {
  const _HeaderBackdrop({required this.opacity});

  /// Fades the fill in as the list starts sliding under; at 0 the bar is clear.
  final double opacity;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderHeaderBackdrop(
        gradient: DashTokens.of(context).backgroundGradient,
        screenSize: MediaQuery.sizeOf(context),
        opacity: opacity,
      );

  @override
  void updateRenderObject(BuildContext context, _RenderHeaderBackdrop r) {
    r
      ..gradient = DashTokens.of(context).backgroundGradient
      ..screenSize = MediaQuery.sizeOf(context)
      ..opacity = opacity;
  }
}

/// Aligning the gradient needs this box's position on screen, and that can't be
/// derived up front: the app bar above varies in height (status bar inset, and
/// the profile band that only some builds show). So measure it at paint time.
class _RenderHeaderBackdrop extends RenderBox {
  // Fields are private (they back repainting setters), so they take plain
  // params rather than initializing formals.
  // ignore_for_file: prefer_initializing_formals
  _RenderHeaderBackdrop({
    required Gradient gradient,
    required Size screenSize,
    required double opacity,
  }) : _gradient = gradient,
       _screenSize = screenSize,
       _opacity = opacity;

  Gradient _gradient;
  set gradient(Gradient v) {
    if (v == _gradient) return;
    _gradient = v;
    markNeedsPaint();
  }

  Size _screenSize;
  set screenSize(Size v) {
    if (v == _screenSize) return;
    _screenSize = v;
    markNeedsPaint();
  }

  double _opacity;
  set opacity(double v) {
    if (v == _opacity) return;
    _opacity = v;
    markNeedsPaint();
  }

  @override
  bool get sizedByParent => true;

  @override
  Size computeDryLayout(BoxConstraints constraints) => constraints.biggest;

  @override
  void paint(PaintingContext context, Offset offset) {
    // Screen origin in local paint coordinates: our own screen position maps
    // back to where we are being painted.
    final origin = offset - localToGlobal(Offset.zero);
    final screenRect = origin & _screenSize;
    final paint = Paint()..shader = _gradient.createShader(screenRect);
    // Paint alpha modulates the shader — no save-layer needed.
    if (_opacity < 1) paint.color = paint.color.withValues(alpha: _opacity);
    context.canvas.drawRect(offset & size, paint);
  }
}

/// Summary at top of list: how many printers are working and which
/// will be free soonest (least remaining time). A single card that morphs
/// continuously via [shrink] (0 = full, 1 = compact) — no cross-fade, so the
/// intermediate states stay clean (no doubled text).
class _SummaryHeader extends ConsumerWidget {
  const _SummaryHeader({required this.printers, this.shrink = 0});

  final List<PrinterWithStatus> printers;

  /// 0 = full card, 1 = compact. Drives the top margin and fades out the
  /// "next available" detail; the card height itself is set by the parent.
  final double shrink;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = DashTokens.of(context);
    final l10n = AppLocalizations.of(context);
    // Total power across farm from smart plugs (separate polling lane).
    final hasPlugs = ref.watch(smartPlugsProvider.select((s) => s.hasAnyPlug));
    final totalPowerW = ref.watch(
      smartPlugsProvider.select((s) => s.totalPowerW),
    );
    final active =
        printers
            .where(
              (p) =>
                  (p.status?.connected ?? false) &&
                  (p.status?.isPrinting ?? false),
            )
            .toList()
          // Through the model's rule, not on `remainingTime` alone: that field
          // is zero both for a machine still heating and for one a minute from
          // done, and sorted raw the heating one was announced as the next to
          // free up. The ongoing notification names this same printer.
          ..sort((a, b) => a.status!.etaRank.compareTo(b.status!.etaRank));

    final next = active.isEmpty ? null : active.first;
    final dotColor = active.isEmpty ? t.textTertiary : t.accentGreen;

    final nextOpacity = (1 - shrink * 1.8).clamp(0.0, 1.0);
    final countText = Text(
      active.isEmpty ? l10n.noActivePrints : l10n.printingCount(active.length),
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: t.body.copyWith(
        color: active.isEmpty ? t.textSecondary : t.textPrimary,
      ),
    );
    return Container(
      // The card fills the height its parent allots (which shrinks with the
      // scroll); the row stays vertically centred, so there is no vertical
      // padding to animate and never any overflow. The bottom margin grows as
      // it collapses, adding a gap between the pinned bar and the list (when
      // expanded the search field below provides that spacing instead).
      margin: EdgeInsets.fromLTRB(
        DashSpace.gutter,
        DashSpace.md - DashSpace.sm * shrink,
        DashSpace.gutter,
        DashSpace.xs * shrink,
      ),
      padding: const EdgeInsets.symmetric(horizontal: DashSpace.lg),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: t.subCard,
        borderRadius: BorderRadius.circular(DashRadius.xl),
      ),
      // Over the content rather than in the decoration, which would inset the
      // row by the border and leave the power chip 46 dp instead of 48.
      foregroundDecoration: BoxDecoration(
        borderRadius: BorderRadius.circular(DashRadius.xl),
        border: Border.all(color: t.subCardBorder),
      ),
      child: Row(
        children: [
          Container(
            width: DashSize.d8,
            height: DashSize.d8,
            decoration: BoxDecoration(shape: BoxShape.circle, color: dotColor),
          ),
          const SizedBox(width: DashSpace.sm),
          // Alone in the row it takes the width left of the chip and ellipsises
          // there. Beside the "next available" line that line gives way first
          // (a Flexible next to a Spacer would split the room in half and cut
          // the text at 100%), and the count only once it fills the row alone.
          if (next == null)
            Expanded(child: countText)
          else
            Flexible(
              child: LayoutBuilder(
                builder: (context, box) => Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    ConstrainedBox(
                      constraints: BoxConstraints(
                        maxWidth: math.max(0, box.maxWidth - DashSpace.md),
                      ),
                      child: countText,
                    ),
                    const SizedBox(width: DashSpace.md),
                    // Fades out as the card collapses (kept in the tree so its
                    // space stays reserved and the power chip doesn't jump).
                    Flexible(
                      child: Opacity(
                        opacity: nextOpacity,
                        child: Text.rich(
                          TextSpan(
                            children: [
                              TextSpan(text: l10n.nextAvailableLabel),
                              TextSpan(
                                text: next.printer.name,
                                style: const TextStyle(
                                  fontWeight: DashWeight.bold,
                                ),
                              ),
                              TextSpan(text: _nextSuffix(l10n, next)),
                            ],
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: t.labelSoft.copyWith(color: t.textSecondary),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          if (hasPlugs) ...[
            if (next != null) const SizedBox(width: DashSpace.md),
            Tooltip(
              message: l10n.totalPowerTooltip,
              child: InkWell(
                borderRadius: BorderRadius.circular(DashRadius.sm),
                onTap: () => showPowerBreakdownSheet(
                  context,
                  printers: [
                    for (final p in sortPrinters(
                      printers,
                      ref.read(dashboardSortProvider),
                    ))
                      p.printer,
                  ],
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: DashSpace.xs),
                  // The pill is 48 dp at every scroll position and this fills
                  // it, so the chip is a full touch target; widthFactor keeps
                  // it as wide as its text.
                  child: Center(
                    widthFactor: 1,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.bolt,
                          size: DashIcon.sm,
                          color: t.accentGreenInk,
                        ),
                        const SizedBox(width: DashSpace.xs),
                        DashRollingText(
                          l10n.powerWatts(totalPowerW.round()),
                          style: t.monoValue.copyWith(
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ).tagged('dashboard.power'),
          ],
        ],
      ),
    );
  }

  String _nextSuffix(AppLocalizations l10n, PrinterWithStatus next) {
    final p = next.status?.progress;
    final r = next.status?.remainingTime;
    final parts = [
      if (p != null) '${next.status!.progressPercent}%',
      // No "0 min": the cards and the web print no time at zero either.
      if (r != null && r > 0) formatMinutes(l10n, r),
    ];
    return parts.isEmpty ? '' : ' (${parts.join(' · ')})';
  }
}

PopupMenuItem<VoidCallback> _menuItem(
  String id,
  IconData icon,
  String label,
  VoidCallback action,
) => PopupMenuItem(
  value: action,
  child: logTag(
    id,
    Row(
      children: [
        Icon(icon, size: DashIcon.md),
        const SizedBox(width: DashSpace.md),
        // A popup menu is capped at 256 px, which a long label at a large
        // system text size runs past.
        Flexible(child: Text(label)),
      ],
    ).tourTarget(id),
  ),
);
