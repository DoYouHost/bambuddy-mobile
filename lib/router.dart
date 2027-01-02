import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:app_diagnostics/app_diagnostics.dart';
import 'package:app_usage/app_usage.dart' show UsageRouteTracker;
import 'package:app_report_ui/app_report_ui.dart';
import 'package:app_usage_ui/app_usage_ui.dart' show usageReporterProvider;
import 'core/app_context.dart' show isSigningIn, openPath;
import 'core/kept_for_server.dart';
import 'core/theme/dash_theme.dart';
import 'features/announcements/announcements_screen.dart';
import 'features/news/news_screens.dart';
import 'features/links/external_links_screen.dart';
import 'features/about/about_screen.dart';
import 'features/admin/admin_screen.dart';
import 'features/admin/api_keys_screen.dart';
import 'features/admin/group_detail_screen.dart';
import 'features/admin/groups_screen.dart';
import 'features/admin/users_screen.dart';
import 'features/archive/archive_photos_screen.dart';
import 'features/archive/archive_screen.dart';
import 'features/archive/timelapse_editor_screen.dart';
import 'features/archive/timelapse_screen.dart';
import 'features/dashboard/add_printer_screen.dart';
import 'features/dashboard/dashboard_screen.dart';
import 'features/files/file_details_screen.dart';
import 'features/files/file_manager_screen.dart';
import 'features/files/trash_screen.dart';
import 'features/gcode/gcode_viewer_route.dart';
import 'features/gcode/gcode_viewer_screen.dart';
import 'features/inventory/inventory_screen.dart';
import 'features/maintenance/maintenance_log_screen.dart';
import 'features/maintenance/maintenance_screen.dart';
import 'features/maintenance/maintenance_settings.dart';
import 'features/alarm/alarm_settings_screen.dart';
import 'features/notifications/notification_settings_screen.dart';
import 'features/inventory/profile_defaults_screen.dart';
import 'features/inventory/stock_by_colour_screen.dart';
import 'features/settings/archive_settings_screen.dart';
import 'features/settings/pause_warning_screen.dart';
import 'features/settings/queue_settings_screen.dart';
import 'features/settings/server_label_printer_screen.dart';
import 'features/label_printer/label_printer_screen.dart';
import 'features/servers/servers_screen.dart';
import 'features/settings/app_settings_screen.dart';
import 'features/settings/server_settings_screen.dart';
import 'features/settings/wled_settings_screen.dart';
import 'features/model_sources/model_sources_screen.dart';
import 'features/locations/printer_locations_screen.dart';
import 'features/orders/order_edit_screen.dart';
import 'features/orders/orders_screen.dart';
import 'features/print_log/print_log_screen.dart';
import 'features/projects/projects_screen.dart';
import 'features/projects/project_detail_screen.dart';
import 'features/settings/cloud_account_screen.dart';
import 'features/settings/spoolbuddy_screen.dart';
import 'features/settings/threedfp_screen.dart';
import 'features/queue/queue_screen.dart';
import 'features/setup/setup_screen.dart';
import 'features/shell/root_scaffold.dart';
import 'features/pipelines/pipelines_screen.dart';
import 'features/finance/finance_screen.dart';
import 'features/servers/server_items.dart';
import 'features/stats/statistics_screen.dart';
import 'features/swatches/swatches_screen.dart';
import 'features/tour/tips_screen.dart';
import 'features/controller/controller_screen.dart';
import 'features/wall/wall_screen.dart';
import 'l10n/app_localizations.dart';
import 'providers.dart';

/// Main navigator key — allows pushing screens (e.g. spool scanner triggered
/// from home widget) outside widget tree.
final rootNavigatorKey = GlobalKey<NavigatorState>(debugLabel: 'root');

/// One navigator key per shell branch, plus the root one.
///
/// A record per router rather than top-level keys: the guided tour mounts a
/// second router next to the app's, and a `GlobalKey` in two trees at once is
/// an error.
typedef AppNavigatorKeys = ({
  GlobalKey<NavigatorState> root,
  List<GlobalKey<NavigatorState>> branches,
});

AppNavigatorKeys newNavigatorKeys({GlobalKey<NavigatorState>? root}) => (
  root: root ?? GlobalKey<NavigatorState>(debugLabel: 'root'),
  branches: [
    for (final label in const [
      'dashboard',
      'queue',
      'archive',
      'maintenance',
      'inventory',
    ])
      GlobalKey<NavigatorState>(debugLabel: label),
  ],
);

/// Where the router of a newly selected server starts, see [_BetweenServers].
const _switchingPath = '/switching';

/// Whether the screens of the server just left are still being taken down.
bool isSwitchingServer(GoRouter router) => openPath(router) == _switchingPath;

/// The server the last router was built for, and that router's navigators.
final _routedServerProvider = Provider((_) => _RoutedServer());

class _RoutedServer {
  bool any = false;
  String? id;
  AppNavigatorKeys? keys;
}

/// The navigators of the router in use.
final appNavigatorKeysProvider = Provider<AppNavigatorKeys>((ref) {
  ref.watch(routerProvider);
  return ref.read(_routedServerProvider).keys!;
});

/// Brings up the printers screen with nothing left open over it, for a tap from
/// outside the app. `go` alone keeps the dialogs, sheets and plain
/// `Navigator.push` screens: the router does not know them.
///
/// A window that cannot be dismissed stays, with what was over it closed: a new
/// API key is shown only there, and the slice screen leaves by itself once its
/// progress closes. Over the tabs it also keeps the user where they are, as `go`
/// would drop the page it belongs to.
void showPrinters(GoRouter router, {required AppNavigatorKeys keys}) {
  // A move to another server ends on the printers screen by itself.
  if (isSigningIn(router) || isSwitchingServer(router)) return;
  final (:root, :branches) = keys;
  if (!_closeWindows(root)) return;
  _closeWindows(branches.first);
  router.go('/');
}

/// Whether all of them closed.
bool _closeWindows(GlobalKey<NavigatorState> navigator) {
  var held = false;
  navigator.currentState?.popUntil((route) {
    held = route is PopupRoute && !_dismissible(route);
    // An open drawer is no route: it is popped inside the screen's own.
    return held || (route.isFirst && !route.willHandlePopInternally);
  });
  return !held;
}

bool _dismissible(PopupRoute<Object?> route) =>
    route.barrierDismissible &&
    route.popDisposition != RoutePopDisposition.doNotPop;

/// App router with bottom navigation bar shell (Material 3).
/// /setup route stays outside shell — shown without NavigationBar.
final routerProvider = Provider<GoRouter>((ref) {
  final server = ref.watch(serverProfileProvider.select((p) => p?.id));
  final hasProfile = server != null;
  // An open screen or dialog names rows of the server it was opened on, so another
  // server gets a router of its own.
  final routed = ref.read(_routedServerProvider);
  final switching = hasProfile && routed.any && routed.id != server;
  final left = routed.keys?.branches ?? const [];
  final moved = routed.id != null;
  // The shell's own each time: the old one may still be going when the new one
  // comes.
  final keys = newNavigatorKeys(root: rootNavigatorKey);
  routed
    ..any |= hasProfile
    ..id = server
    ..keys = keys;
  // Diagnostic log: the probe follows the location, and a `ModalObserver` per
  // navigator catches what is pushed over a screen (a sheet opened inside a tab
  // goes on that tab's navigator). Both must exist before the router —
  // observers cannot be added afterwards — and both log only while a recording
  // runs. One observer instance per navigator: Flutter asserts that.
  final probe = NavigationProbe();
  final router = buildAppRouter(
    keys: keys,
    leaving: left,
    moved: moved,
    initialLocation: switching
        ? _switchingPath
        : hasProfile
        ? '/'
        : '/setup',
    hasProfile: hasProfile,
  );
  probe.watch(router);
  // Which screens are used, once the user has agreed; a no-op until then.
  final usage = UsageRouteTracker(ref.watch(usageReporterProvider))
    ..watch(router);
  // "Change server" (profile set→null→set) rebuilds a new GoRouter — dispose
  // the old one so its listeners don't leak.
  ref.onDispose(() {
    probe.unwatch();
    usage.unwatch();
    router.dispose();
  });
  return router;
});

/// Every route of the phone app. The app builds it once per profile state in
/// [routerProvider]; the guided tour builds its own over the demo.
GoRouter buildAppRouter({
  required AppNavigatorKeys keys,
  required String initialLocation,
  required bool hasProfile,
  List<GlobalKey<NavigatorState>> leaving = const [],
  bool moved = false,
}) {
  return GoRouter(
    navigatorKey: keys.root,
    observers: [ModalObserver()],
    initialLocation: initialLocation,
    redirect: (context, state) {
      // The bug report stays reachable without a profile: a setup that fails is
      // exactly what someone needs to report, and the recorder runs fine with no
      // server — the header simply carries no fingerprint.
      const openWithoutProfile = {'/setup', bugReportRoute};
      if (!hasProfile && !openWithoutProfile.contains(state.matchedLocation)) {
        return '/setup';
      }
      return null;
    },
    routes: [
      GoRoute(
        path: _switchingPath,
        pageBuilder: (_, _) =>
            NoTransitionPage(child: _BetweenServers(leaving, moved: moved)),
      ),

      // Server setup screen — outside shell, no navigation bar.
      GoRoute(path: '/setup', builder: (_, _) => const SetupScreen()),

      // Add printer — full screen outside shell (pushed from the dashboard).
      GoRoute(
        path: '/printers/add',
        builder: (_, _) => const AddPrinterScreen(),
      ),

      // App settings — this phone's own preferences, pushed from the drawer.
      GoRoute(
        path: '/settings/app',
        builder: (_, _) => const AppSettingsScreen(),
      ),

      GoRoute(
        path: '/settings/servers',
        builder: (_, _) => const ServersScreen(),
      ),

      GoRoute(path: '/settings/tips', builder: (_, _) => const TipsScreen()),

      GoRoute(
        path: '/settings/label-printer',
        builder: (_, _) => const LabelPrinterScreen(),
      ),

      // Notification settings — full screen outside shell (pushed from the
      // dashboard's bell and from app settings).
      GoRoute(
        path: '/settings/notifications',
        builder: (_, _) => const NotificationSettingsScreen(),
      ),
      GoRoute(
        path: '/settings/alarm',
        builder: (_, _) => const AlarmSettingsScreen(),
      ),

      // Server settings — the hub, and the one form it owns outright. Full
      // screens outside the shell (pushed from the drawer). The entries the hub
      // points at keep the routes they had, so the pushes from MakerWorld and
      // from the Maintenance gear go on working.
      GoRoute(
        path: '/settings/server',
        builder: (_, _) => const ServerSettingsScreen(),
      ),
      GoRoute(
        path: '/settings/queue',
        builder: (_, _) => const QueueSettingsScreen(),
      ),
      GoRoute(
        path: '/settings/pause-warning',
        builder: (_, _) => const PauseWarningScreen(),
      ),
      GoRoute(
        path: '/settings/archive',
        builder: (_, _) => const ArchiveSettingsScreen(),
      ),
      GoRoute(
        path: '/settings/profile-defaults',
        builder: (_, _) => const ProfileDefaultsScreen(),
      ),
      GoRoute(
        path: '/settings/server-label-printer',
        builder: (_, _) => const ServerLabelPrinterScreen(),
      ),
      GoRoute(
        path: '/settings/wled',
        builder: (_, _) => const WledSettingsScreen(),
      ),

      // Maintenance settings (types + per-printer overrides) — full screen
      // outside shell (pushed from the Maintenance status screen's gear, and
      // from the server settings hub).
      // The log of maintenance resets, pushed from the Maintenance app bar.
      GoRoute(
        path: '/maintenance/log',
        builder: (_, _) => const MaintenanceLogScreen(),
      ),
      GoRoute(
        path: '/settings/maintenance',
        builder: (_, _) => const MaintenanceSettingsScreen(),
      ),

      // Bug report — full screen outside shell (pushed from drawer, and from
      // the recording bar when a session is finished elsewhere).
      GoRoute(path: bugReportRoute, builder: (_, _) => const BugReportScreen()),

      // Wall mode — outside the shell, so it covers the navigation bar. Pushed
      // from the dashboard, which has to stay mounted under it (WallScreen).
      GoRoute(path: '/wall', builder: (_, _) => const WallScreen()),

      // Single-printer controller — outside the shell like the wall, and pushed
      // from the dashboard for the same reason. An id that is not a number
      // opens on "this printer is gone", never on another printer.
      GoRoute(
        path: '/controller/:id',
        builder: (_, state) => ControllerScreen(
          printerId: int.tryParse(state.pathParameters['id'] ?? '') ?? -1,
        ),
      ),

      GoRoute(
        path: '/announcements',
        builder: (_, _) => const AnnouncementsScreen(),
      ),
      // A post of the DoYouHost news channel, and a video of it.
      GoRoute(
        path: '$newsPostRoute/:id',
        builder: (_, state) =>
            NewsPostScreen(id: state.pathParameters['id'] ?? ''),
      ),
      GoRoute(
        path: '$newsPostRoute/:id/video',
        builder: (_, state) => NewsVideoScreen(
          id: state.pathParameters['id'] ?? '',
          path: state.uri.queryParameters['path'] ?? '',
        ),
      ),

      // The server's sidebar links — full screen outside shell (pushed from drawer).
      GoRoute(path: '/links', builder: (_, _) => const ExternalLinksScreen()),

      // Stock by colour — full screen outside shell (pushed from Filaments).
      GoRoute(
        path: '/inventory/stock',
        builder: (_, _) => const StockByColourScreen(),
      ),

      // Archive statistics — full screen outside shell (pushed from drawer).
      GoRoute(path: '/stats', builder: (_, _) => const StatisticsScreen()),
      GoRoute(path: '/finance', builder: (_, _) => const FinanceScreen()),

      // Slicer pipelines — full screen outside shell (pushed from drawer).
      // The runs dashboard is pushed from it rather than routed: it is only
      // ever reached through a pipeline, and a deep link to it on a server
      // without the routes would land on an error.
      GoRoute(path: '/pipelines', builder: (_, _) => const PipelinesScreen()),

      // Printer locations — full screen outside shell (pushed from drawer).
      GoRoute(
        path: '/locations',
        builder: (_, _) => const PrinterLocationsScreen(),
      ),

      // Print log — per-run history, full screen outside shell (opened from the
      // archive's menu and from the Stats failure card).
      GoRoute(path: '/print-log', builder: (_, _) => const PrintLogScreen()),

      // Batch orders — full screen outside shell, opened from the queue's bar.
      GoRoute(
        path: '/orders',
        builder: (_, _) => const OrdersScreen(),
        routes: [
          GoRoute(
            path: ':id/edit',
            // Nothing links here from outside; a hand-typed id that is not a
            // number goes back to the list rather than to a broken form.
            redirect: (_, state) =>
                int.tryParse(state.pathParameters['id'] ?? '') == null
                ? '/orders'
                : null,
            builder: (_, state) => OrderEditScreen(
              batchId: int.parse(state.pathParameters['id']!),
            ),
          ),
        ],
      ),

      // File manager (library) — full screen outside shell (pushed from drawer).
      // Trash as subroute.
      GoRoute(
        path: '/files',
        builder: (_, state) => FileManagerScreen(
          folderId: int.tryParse(state.uri.queryParameters['folder'] ?? ''),
        ),
        routes: [
          GoRoute(path: 'trash', builder: (_, _) => const TrashScreen()),
          // Photos, link and notes of one file (#3077). After `trash`, which
          // would otherwise read as an id.
          GoRoute(
            path: ':id',
            redirect: (_, state) =>
                int.tryParse(state.pathParameters['id'] ?? '') == null
                ? '/files'
                : null,
            builder: (_, state) => FileDetailsScreen(
              fileId: int.parse(state.pathParameters['id']!),
              title: state.uri.queryParameters['name'],
            ),
            routes: [
              GoRoute(
                path: 'photos',
                builder: (_, state) {
                  final q = state.uri.queryParameters;
                  return FilePhotosScreen(
                    fileId: int.parse(state.pathParameters['id']!),
                    start: int.tryParse(q['start'] ?? '') ?? 0,
                    title: q['name'],
                  );
                },
              ),
            ],
          ),
        ],
      ),

      // Model Sources (MakerWorld, Manyfold) — model import; full screen outside
      // shell (pushed from drawer).
      GoRoute(
        path: '/model-sources',
        builder: (_, _) => const ModelSourcesScreen(),
      ),
      // The screen was MakerWorld-only until Manyfold joined it, as on the web.
      GoRoute(path: '/makerworld', redirect: (_, _) => '/model-sources'),

      // Projects — group prints toward a goal; full screen outside shell
      // (pushed from drawer). Detail as subroute by id.
      GoRoute(
        path: '/projects',
        builder: (_, _) => const ProjectsScreen(),
        routes: [
          GoRoute(
            path: ':id',
            builder: (_, state) {
              // Malformed id (e.g. deep link /projects/abc) → don't crash the
              // route builder; bounce back to the list instead.
              final id = int.tryParse(state.pathParameters['id'] ?? '');
              if (id == null) return const ProjectsScreen();
              return ProjectDetailScreen(projectId: id);
            },
          ),
        ],
      ),

      // Filament swatch codes — full screen outside shell (pushed from drawer).
      GoRoute(path: '/swatches', builder: (_, _) => const SwatchesScreen()),

      // Bambu Cloud account (login for MakerWorld downloads) — in settings;
      // full screen outside shell (pushed from drawer or import).
      GoRoute(
        path: '/settings/cloud',
        builder: (_, _) => const CloudAccountScreen(),
      ),

      GoRoute(
        path: '/settings/threedfp',
        builder: (_, _) => const ThreeDfpScreen(),
      ),

      GoRoute(
        path: '/settings/spoolbuddy',
        builder: (_, _) => const SpoolBuddyScreen(),
      ),

      // Administration hub — full screen outside shell (pushed from the
      // drawer, shown there only to an identity holding one of the three read
      // permissions). Each screen below is reachable on its own, so a deep
      // link still works; the hub is what the drawer offers.
      GoRoute(path: '/admin', builder: (_, _) => const AdminScreen()),

      // Accounts on the server, gated on `users:read`.
      GoRoute(path: '/admin/users', builder: (_, _) => const UsersScreen()),

      // API keys — credentials for everything that is not this app.
      GoRoute(
        path: '/admin/api-keys',
        builder: (_, _) => const ApiKeysScreen(),
      ),

      // Groups (permission sets + who holds them), gated on `groups:read`.
      GoRoute(
        path: '/admin/groups',
        builder: (_, _) => const GroupsScreen(),
        routes: [
          GoRoute(
            path: ':id',
            builder: (_, state) {
              // A malformed id (a stale deep link) goes back to the list
              // rather than crashing the route builder.
              final id = int.tryParse(state.pathParameters['id'] ?? '');
              if (id == null) return const GroupsScreen();
              return GroupDetailScreen(groupId: id);
            },
          ),
        ],
      ),

      // About + licenses — full screen outside shell (pushed from drawer).
      GoRoute(path: '/about', builder: (_, _) => const AboutScreen()),

      // G-code viewer (WebView) — full screen outside shell. Source in query:
      // `archive` or `library_file` (+ optionally `plate`); `name` sets title.
      // Links to it are built by `gcodeViewerRoute`, which owns these names.
      GoRoute(
        path: gcodeViewerPath,
        builder: (_, state) {
          final q = state.uri.queryParameters;
          return GcodeViewerScreen(
            archiveId: int.tryParse(q['archive'] ?? ''),
            libraryFileId: int.tryParse(q['library_file'] ?? ''),
            plate: int.tryParse(q['plate'] ?? ''),
            title: q['name'],
          );
        },
      ),

      // Timelapse player — full screen outside shell. `archive` is required;
      // `name` sets the title. Malformed ids fall back to the archive list
      // rather than opening a player with nothing to play.
      GoRoute(
        path: '/timelapse',
        redirect: (_, state) => _archiveOrBack(state),
        builder: (_, state) {
          final q = state.uri.queryParameters;
          return TimelapseScreen(
            archiveId: int.parse(q['archive']!),
            runId: int.tryParse(q['run'] ?? ''),
            title: q['name'],
          );
        },
      ),

      // Photos of a finished print — same shape as the timelapse route above.
      GoRoute(
        path: '/archive/photos',
        redirect: (_, state) => _archiveOrBack(state),
        builder: (_, state) {
          final q = state.uri.queryParameters;
          return ArchivePhotosScreen(
            archiveId: int.parse(q['archive']!),
            // Repeated `photo=` keys, one per file of the print's own.
            only: state.uri.queryParametersAll['photo'],
            title: q['name'],
          );
        },
      ),

      // Trim/speed editor for a timelapse, pushed from the player. Pops `true`
      // when the server re-encoded, which is the player's cue to reload.
      GoRoute(
        path: '/timelapse/edit',
        redirect: (_, state) => _archiveOrBack(state),
        builder: (_, state) {
          final q = state.uri.queryParameters;
          return TimelapseEditorScreen(
            archiveId: int.parse(q['archive']!),
            title: q['name'],
          );
        },
      ),

      // Shell with bottom navigation bar — five tabs as branches.
      StatefulShellRoute(
        navigatorContainerBuilder: shellTabContainer,
        builder: (context, state, navigationShell) =>
            RootScaffold(navigationShell: navigationShell),
        branches: [
          // Tab 0: Dashboard
          StatefulShellBranch(
            navigatorKey: keys.branches[0],
            observers: [ModalObserver()],
            routes: [
              GoRoute(path: '/', builder: (_, _) => const DashboardScreen()),
            ],
          ),
          // Tab 1: Queue
          StatefulShellBranch(
            navigatorKey: keys.branches[1],
            observers: [ModalObserver()],
            routes: [
              GoRoute(path: '/queue', builder: (_, _) => const QueueScreen()),
            ],
          ),
          // Tab 2: Archive
          StatefulShellBranch(
            navigatorKey: keys.branches[2],
            observers: [ModalObserver()],
            routes: [
              GoRoute(
                path: '/archive',
                builder: (_, _) => const ArchiveScreen(),
              ),
            ],
          ),
          // Tab 3: Maintenance
          StatefulShellBranch(
            navigatorKey: keys.branches[3],
            observers: [ModalObserver()],
            routes: [
              GoRoute(
                path: '/maintenance',
                builder: (_, _) => const MaintenanceScreen(),
              ),
            ],
          ),
          // Tab 4: Filaments (spool inventory)
          StatefulShellBranch(
            navigatorKey: keys.branches[4],
            observers: [ModalObserver()],
            routes: [
              GoRoute(
                path: '/inventory',
                builder: (_, _) => const InventoryScreen(),
              ),
            ],
          ),
        ],
      ),
    ],
  );
}

/// On screen from one server to the next until the old one's screens are gone, and
/// with them the lists they kept: Riverpod goes on showing those while the new
/// server is asked, and a tap on a row would send its id there.
class _BetweenServers extends ConsumerStatefulWidget {
  const _BetweenServers(this.leaving, {required this.moved});

  /// The tabs of the server left.
  final List<GlobalKey<NavigatorState>> leaving;

  /// From one server to another, which is told, and not from the setup.
  final bool moved;

  @override
  ConsumerState<_BetweenServers> createState() => _BetweenServersState();
}

class _BetweenServersState extends ConsumerState<_BetweenServers> {
  @override
  void initState() {
    super.initState();
    unawaited(_goOn());
  }

  Future<void> _goOn() async {
    // A dialog on its way out keeps the screen below it for its animation. Bounded,
    // as a blank screen for good would be worse than an old row.
    for (var frame = 0; frame < 120; frame++) {
      await WidgetsBinding.instance.endOfFrame;
      if (widget.leaving.every((tab) => tab.currentContext == null)) break;
    }
    if (!mounted) return;
    ref.read(keptForServerProvider).drop();
    // Riverpod disposes of what nobody watches on a later turn.
    await Future<void>.delayed(Duration.zero);
    if (!mounted) return;
    // An "undo" in one would act on the server left.
    final messenger = ScaffoldMessenger.of(context)..clearSnackBars();
    final now = ref.read(serverItemsProvider).firstOrNull;
    if (widget.moved && now != null) {
      messenger.snack(AppLocalizations.of(context).serverNowOn(now.name));
    }
    context.go('/');
  }

  @override
  Widget build(BuildContext context) => const Scaffold();
}

/// The archive-id routes read `archive` with `int.parse`, so a missing or
/// malformed id is sent back to the list instead of reaching the builder.
String? _archiveOrBack(GoRouterState state) =>
    int.tryParse(state.uri.queryParameters['archive'] ?? '') == null
    ? '/archive'
    : null;
