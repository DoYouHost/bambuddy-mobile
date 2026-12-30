import 'package:clock/clock.dart';
import 'dart:convert';
import 'package:app_usage/app_usage.dart';
import 'package:app_usage_ui/app_usage_ui.dart';
import 'package:app_util/app_util.dart';
import 'dart:async';

import 'package:bambuddy_mobile/core/api/api_exceptions.dart';
import 'package:bambuddy_mobile/core/settings/server_profile.dart';
import 'package:bambuddy_mobile/core/models/external_link.dart';
import 'package:bambuddy_mobile/core/models/printer.dart';
import 'package:bambuddy_mobile/core/models/smart_plug.dart';
import 'package:bambuddy_mobile/features/dashboard/smart_plugs_providers.dart';
import 'package:bambuddy_mobile/core/models/printer_status.dart';
import 'package:bambuddy_mobile/core/notifications/notification_prefs.dart';
import 'package:bambuddy_mobile/core/notifications/notification_service.dart';
import 'package:bambuddy_mobile/data/printers_repository.dart';
import 'package:bambuddy_mobile/data/server_settings_repository.dart';
import 'package:bambuddy_mobile/core/api/ws_client.dart';
import 'package:bambuddy_mobile/features/dashboard/dashboard_screen.dart';
import 'package:bambuddy_mobile/features/links/external_links_providers.dart';
import 'package:bambuddy_mobile/features/links/external_links_screen.dart'
    show ExternalLinkBadge;
import 'package:bambuddy_mobile/features/dashboard/providers.dart';
import 'package:bambuddy_mobile/features/dashboard/widgets/connection_banner.dart';
import 'package:bambuddy_mobile/features/dashboard/ws_providers.dart';
import 'package:bambuddy_mobile/data/pipelines_repository.dart';
import 'package:bambuddy_mobile/features/shell/root_scaffold.dart';
import 'package:bambuddy_mobile/providers.dart';
import 'package:bambuddy_mobile/features/usage/usage_wiring.dart';
import 'package:dash_kit/dash_kit.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/usage/usage_fakes.dart';
import '../../helpers.dart';

/// Notification onboarding in initState reads these providers; inert in tests.
class _NoopNotifications implements NotificationService {
  _NoopNotifications({
    this.permissionGranted = false,
    this.permissionGate,
    this.permissionFails = false,
  });

  /// The platform refusing to answer at all.
  final bool permissionFails;

  /// Holds the permission request open, as the system's own dialog does.
  final Completer<void>? permissionGate;

  /// What the system answers to the permission request — denial is the default,
  /// because that is what the test host looks like.
  final bool permissionGranted;

  @override
  Future<void> init() async {}
  @override
  Future<bool> requestPermission() async {
    await permissionGate?.future;
    if (permissionFails) throw StateError('platform gone');
    return permissionGranted;
  }

  @override
  Future<void> showOngoing({
    required String title,
    required String body,
    required int? progress,
  }) async {}
  @override
  Future<void> clearOngoing() async {}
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
  }) async {}
  @override
  Future<void> cancelAlert(int id) async {}

  @override
  Future<bool> isAlertActive(int id) async => true;
}

late SharedPreferences _prefs;

/// A store whose reads park until the test lets them through — a Keystore
/// taking its time, which is the window a resume can land in.
class _GatedCredentialsStore extends InMemoryCredentialsStore {
  final gate = Completer<void>();

  /// Counts the sign-in check and nothing else: the remembered login is the
  /// second half of `credentialMissing`, and no other caller in this screen
  /// asks for it.
  var checks = 0;

  @override
  Future<({String username, String password})?> readRememberedLogin() async {
    checks++;
    await gate.future;
    return super.readRememberedLogin();
  }
}

List<Override> _overrides(DashboardState state) => [
  fixedDashboardOverride(state),
  fakeServerProfileOverride(),
  inertStatusesOverride,
  ...inertDashboardPollOverrides,
  inertFirmwareOverride,
  inertAnnouncementsOverride,
  inertExternalLinksOverride,
  inertTotalPrintHoursOverride,
  sharedPreferencesProvider.overrideWithValue(_prefs),
  // The monitoring switch stops a running service through it.
  inertBackgroundMonitorOverride,
  notificationServiceProvider.overrideWithValue(_NoopNotifications()),
  wsConnectionStateProvider.overrideWith(
    (ref) => Stream.value(WsConnectionState.connected),
  ),
];

class _SettingsServer extends ServerSettingsRepository {
  _SettingsServer() : super(testDio());

  Map<String, dynamic> answer = const {'require_plate_clear': false};
  Map<String, dynamic> preferences = const {};

  @override
  Future<Map<String, dynamic>> fetch() async => answer;

  @override
  Future<Map<String, dynamic>> fetchUiPreferences() async => preferences;
}

class _PluggedIn extends SmartPlugsNotifier {
  @override
  SmartPlugsState build() => const SmartPlugsState(
    plugs: [SmartPlug(id: 1, name: 'Farm', printerId: 1)],
    statuses: {
      1: SmartPlugStatus(
        state: 'ON',
        reachable: true,
        energy: SmartPlugEnergy(power: 120),
      ),
    },
  );
}

Widget _app(
  DashboardState state, {
  List<Override> extra = const [],
  TextScaler textScaler = TextScaler.noScaling,
  bool reduceMotion = false,

  /// Puts the screen in a tab's `TickerMode`, on screen or not as this says.
  ValueNotifier<bool>? shown,
}) => ProviderScope(
  retry: neverRetry,
  overrides: layerOverrides([..._overrides(state)], extra),
  child: plApp(
    shown == null
        ? const DashboardScreen()
        : ValueListenableBuilder<bool>(
            valueListenable: shown,
            builder: (_, on, _) =>
                TickerMode(enabled: on, child: const DashboardScreen()),
          ),
    builder: (context, child) => MediaQuery(
      data: MediaQuery.of(
        context,
      ).copyWith(textScaler: textScaler, disableAnimations: reduceMotion),
      child: child!,
    ),
  ),
);

/// Same dashboard, but reachable through a router — for the paths that navigate
/// away (`context.go('/setup')`).
Widget _routedApp(DashboardState state) {
  final router = GoRouter(
    routes: [
      GoRoute(path: '/', builder: (_, _) => const DashboardScreen()),
      GoRoute(
        path: '/setup',
        builder: (_, _) => const Scaffold(body: Text('SETUP SCREEN')),
      ),
    ],
  );
  return ProviderScope(
    retry: neverRetry,
    overrides: _overrides(state),
    child: plRouterApp(router),
  );
}

void main() {
  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    _prefs = await SharedPreferences.getInstance();
  });

  setUp(() async {
    // Notification onboarding also runs after the first frame; mark it done so
    // no test depends on another having run first.
    await _prefs.setBool('notif_onboarded', true);
    await _prefs.remove('sign_in_required');
    // The reason outlives the flag in SharedPreferences, and since the screen
    // reads it to decide whether a credential coming back should lower the
    // flag, a leftover from the test before changes what this one does.
    await _prefs.remove('sign_in_reason');
    await _prefs.remove('dashboard_view');
  });

  for (final scale in testTextScales) {
    testWidgets(
      'the power chip is a 48 dp target on the full and the collapsed bar at '
      'text scale $scale',
      (tester) async {
        tester.view.physicalSize = const Size(411, 800);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        await tester.pumpWidget(
          _app(
            DashboardState(
              printers: [
                for (var i = 1; i <= 8; i++)
                  PrinterWithStatus(
                    printer: Printer(id: i, name: 'P$i'),
                  ),
              ],
            ),
            extra: [smartPlugsProvider.overrideWith(_PluggedIn.new)],
            textScaler: TextScaler.linear(scale),
          ),
        );
        await tester.pumpAndSettle();

        void expectTarget(String bar) {
          final size = tester.getSize(byLogId('dashboard.power'));
          expect(size.height, greaterThanOrEqualTo(48), reason: bar);
          expect(size.width, greaterThanOrEqualTo(48), reason: bar);
        }

        // Beside the chip the line keeps its room: a Flexible next to a Spacer
        // halved it and cut the text at 100%. Larger text may ellipsise it, but
        // never overflow (a RenderFlex error fails the test on its own).
        if (scale < testTextScales.last) {
          final line = tester.renderObject<RenderParagraph>(
            find.descendant(
              of: find.text(pl.noActivePrints),
              matching: find.byType(RichText),
            ),
          );
          expect(line.didExceedMaxLines, isFalse);
        }
        expectTarget('full bar');
        await tester.drag(
          find.byType(CustomScrollView).first,
          const Offset(0, -2000),
        );
        await tester.pumpAndSettle();
        expectTarget('collapsed bar');
      },
    );
  }

  testWidgets(
    'a failed poll shows the banner above the last data, not instead of it',
    (tester) async {
      await tester.pumpWidget(
        _app(
          const DashboardState(
            printers: [
              PrinterWithStatus(printer: Printer(id: 1, name: 'X1C Warsztat')),
            ],
            error: NetworkException(AppErrorCode.serverUnreachable),
          ),
        ),
      );

      expect(find.byType(ConnectionBanner), findsOneWidget);
      expect(find.text('X1C Warsztat'), findsOneWidget);
    },
  );

  testWidgets('a cold start with the server out of reach says so at once', (
    tester,
  ) async {
    // Before, this screen sat on its spinner until its own request timed out —
    // and so did every tab the user opened next.
    addTearDown(ServerReachability.instance.forget);

    await tester.pumpWidget(_app(const DashboardState()));
    await tester.pump();
    expect(find.byType(DashLoading), findsOneWidget, reason: 'nothing tried');
    // The harness theme is light: white icons would not be seen on it.
    expect(statusIconsOf(tester), Brightness.dark);

    // What the first failed request records, wherever in the app it was made.
    ServerReachability.instance.reachable.value = false;
    await tester.pump();

    expect(find.byType(DashLoading), findsNothing);
    expect(find.text(pl.connectFailed), findsOneWidget);
    expect(find.text(pl.retry), findsOneWidget);
  });

  testWidgets('while the server may still answer, the spinner stays', (
    tester,
  ) async {
    await tester.pumpWidget(_app(const DashboardState()));
    await tester.pump();

    expect(find.byType(DashLoading), findsOneWidget);
  });

  testWidgets('a first-load failure shows the error and a retry button', (
    tester,
  ) async {
    await tester.pumpWidget(
      _app(
        const DashboardState(
          error: NetworkException(AppErrorCode.serverUnreachable),
        ),
      ),
    );

    expect(find.textContaining(pl.errServerUnreachable), findsOneWidget);
    expect(find.text(pl.retry), findsOneWidget);
    expect(find.byType(ConnectionBanner), findsNothing);
  });

  /// Opens the drawer of a dashboard whose server version read answers
  /// [version] — `null` being "the server never told us".
  Future<void> openDrawer(
    WidgetTester tester, {
    DashboardState state = const DashboardState(),
    String? version,
    List<Override> extra = const [],
    TextScaler textScaler = TextScaler.noScaling,
  }) async {
    await tester.pumpWidget(
      _app(
        state,
        extra: layerOverrides([
          serverVersionLabelProvider.overrideWith((ref) => version),
        ], extra),
        textScaler: textScaler,
      ),
    );
    tester.state<ScaffoldState>(find.byType(Scaffold).first).openDrawer();
    // `settle`, not `pumpAndSettle`: the dashboard keeps an animation
    // running, so waiting for a still frame never returns.
    await settle(tester);
  }

  group('drawer: linked apps', () {
    ExternalLink link(int id, int? badge) => ExternalLink(
      id: id,
      name: 'App $id',
      url: 'http://app$id.lan',
      badgeCount: badge,
    );

    Future<void> openWith(
      WidgetTester tester,
      List<ExternalLink> links, {
      TextScaler textScaler = TextScaler.noScaling,
    }) async {
      // Tall, so the drawer builds every tile: at 200% text the new one sits
      // below the fold of the default window, and a lazy list does not build it.
      useLogicalWindow(tester, const Size(360, 3000));
      await openDrawer(
        tester,
        extra: [externalLinksProvider.overrideWith((ref) async => links)],
        textScaler: textScaler,
      );
    }

    testWidgets('shows one tile with the sum of every count', (tester) async {
      await openWith(tester, [link(1, 3), link(2, null), link(3, 12)]);

      expect(find.text(pl.linkedAppsTitle), findsOneWidget);
      expect(find.text('15'), findsOneWidget);
      // One tile however many links: the links themselves are not in the drawer.
      expect(find.text('App 1'), findsNothing);
    });

    testWidgets('shows the tile without a count when none is reported', (
      tester,
    ) async {
      await openWith(tester, [link(1, 0), link(2, null)]);

      expect(find.text(pl.linkedAppsTitle), findsOneWidget);
      expect(find.byType(ExternalLinkBadge), findsNothing);
    });

    testWidgets('has no tile when there is nothing to open', (tester) async {
      await openWith(tester, const []);

      expect(find.text(pl.linkedAppsTitle), findsNothing);
    });

    for (final scale in testTextScales) {
      testWidgets('fits at ${scale * 100}% text', (tester) async {
        await openWith(tester, [
          link(1, 1234),
        ], textScaler: TextScaler.linear(scale));

        expect(find.text(pl.linkedAppsTitle), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }
  });

  testWidgets(
    'the drawer list does not stretch, the printer list still does',
    (tester) async {
      await openDrawer(
        tester,
        state: const DashboardState(
          printers: [PrinterWithStatus(printer: Printer(id: 1, name: 'X1C'))],
        ),
      );

      expect(
        find.descendant(
          of: find.byType(Drawer),
          matching: find.byType(StretchingOverscrollIndicator),
        ),
        findsNothing,
      );
      // Proves the lookup above can find one at all: the switch is the drawer's
      // alone, not an app-wide change of overscroll look.
      expect(
        find.descendant(
          of: find.byType(RefreshIndicator),
          matching: find.byType(StretchingOverscrollIndicator),
        ),
        findsOneWidget,
      );
    },
    // Stretch is Android's overscroll look; on any other platform neither
    // assertion would say anything about it.
    variant: TargetPlatformVariant.only(TargetPlatform.android),
  );

  testWidgets('pull-to-refresh tells every gate to forget its refusals', (
    tester,
  ) async {
    await tester.pumpWidget(
      _app(
        const DashboardState(
          printers: [PrinterWithStatus(printer: Printer(id: 1, name: 'X1C'))],
        ),
      ),
    );
    await settle(tester);
    final container = ProviderScope.containerOf(
      tester.element(find.byType(DashboardScreen)),
    );

    await tester.fling(find.text('X1C'), const Offset(0, 400), 1000);
    await settle(tester);

    expect(container.read(refusalsForgottenProvider), 1);
  });

  group('a setting switched on in the web while the app runs', () {
    const awaiting = DashboardState(
      printers: [
        PrinterWithStatus(
          printer: Printer(id: 1, name: 'X1C'),
          status: PrinterStatus(
            id: 1,
            connected: true,
            state: 'FINISH',
            awaitingPlateClear: true,
          ),
        ),
      ],
    );

    testWidgets('shows the plate button after a pull-to-refresh', (
      tester,
    ) async {
      final server = _SettingsServer();
      await tester.pumpWidget(
        _app(
          awaiting,
          extra: [serverSettingsRepositoryProvider.overrideWithValue(server)],
        ),
      );
      await settle(tester);
      expect(byLogId('printer.plate_clear'), findsNothing);

      server.answer = {'require_plate_clear': true};
      await tester.fling(find.text('X1C'), const Offset(0, 400), 1000);
      await settle(tester);

      expect(byLogId('printer.plate_clear'), findsOneWidget);
    });

    testWidgets('shows the plate button to a session that may not read the '
        'settings, and keeps up with the web', (tester) async {
      // `GET /settings` answers it 403, which `fetch` reads as empty.
      final server = _SettingsServer()
        ..answer = const {}
        ..preferences = {'require_plate_clear': true};
      await tester.pumpWidget(
        _app(
          awaiting,
          extra: [serverSettingsRepositoryProvider.overrideWithValue(server)],
        ),
      );
      await settle(tester);
      expect(byLogId('printer.plate_clear'), findsOneWidget);

      Future<void> pull() async {
        await tester.fling(find.text('X1C'), const Offset(0, 400), 1000);
        await settle(tester);
      }

      // A read that fails keeps what is known.
      server.preferences = const {};
      await pull();
      expect(byLogId('printer.plate_clear'), findsOneWidget);

      server.preferences = {'require_plate_clear': false};
      await pull();
      expect(byLogId('printer.plate_clear'), findsNothing);
    });

    testWidgets('shows the plate button after a return to the app, and a '
        'later lost connection does not take it away', (tester) async {
      final server = _SettingsServer();
      final router = GoRouter(
        routes: [
          StatefulShellRoute(
            navigatorContainerBuilder: shellTabContainer,
            builder: (_, _, shell) => RootScaffold(navigationShell: shell),
            branches: [
              StatefulShellBranch(
                routes: [
                  GoRoute(
                    path: '/',
                    builder: (_, _) => const DashboardScreen(),
                  ),
                ],
              ),
            ],
          ),
        ],
      );
      await tester.pumpWidget(
        ProviderScope(
          retry: neverRetry,
          overrides: layerOverrides(
            [..._overrides(awaiting)],
            [serverSettingsRepositoryProvider.overrideWithValue(server)],
          ),
          child: plRouterApp(router),
        ),
      );
      await settle(tester);
      expect(byLogId('printer.plate_clear'), findsNothing);

      Future<void> leaveAndReturn() async {
        tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.inactive,
        );
        tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.resumed,
        );
        await settle(tester);
      }

      server.answer = {'require_plate_clear': true};
      await leaveAndReturn();
      expect(byLogId('printer.plate_clear'), findsOneWidget);

      // What `fetch` answers when the request fails.
      server.answer = const {};
      await leaveAndReturn();
      expect(byLogId('printer.plate_clear'), findsOneWidget);
    });
  });

  testWidgets('the drawer icon decodes to its tile, not to 1024 px', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.resetDevicePixelRatio);

    await openDrawer(tester);

    // `.first` outside the descendant finder: inside `matching` it would pick
    // the first Image of the whole tree and only then ask whether it is in the
    // drawer — a cover thumbnail on a card behind it would fail the lookup.
    final icon = tester.widget<Image>(
      find
          .descendant(of: find.byType(Drawer), matching: find.byType(Image))
          .first,
    );
    // 52 dp of tile at this ratio. The asset behind it is the 1024x1024
    // launcher source, which is what used to be decoded and held in the cache.
    expect((icon.image as ResizeImage).width, 156);
  });

  group('the drawer footer names both versions', () {
    testWidgets('the server version the app is talking to', (tester) async {
      PackageInfo.setMockInitialValues(
        appName: 'bambuddy',
        packageName: 'page.codeberg.morganmlgman.bambuddy_mobile',
        version: '0.14.0',
        buildNumber: '2028000',
        buildSignature: '',
      );
      await openDrawer(tester, version: '1.2.6b1');

      // One phrasing for the pair. The app line used to read `Bambuddy
      // v0.14.0+2028000` over an unprefixed `Serwer 1.2.6`, which read as two
      // answers to two different questions.
      expect(find.text(pl.appVersionLabel('0.14.0+2028000')), findsOneWidget);
      expect(find.text(pl.serverVersionLabel('1.2.6b1')), findsOneWidget);
    });

    testWidgets('a daily build at double text size still fits', (tester) async {
      // Deliberately no `maxLines`/`overflow` on the phone, unlike the watch:
      // the footer sits above an `Expanded` list, so a wrapped line takes its
      // room from the list rather than overflowing — and truncating would cost
      // the build number, which is the half a report is filed with. This is
      // what makes "it wraps, it does not overflow" a checked claim: the test
      // framework turns any RenderFlex overflow into a failure.
      await openDrawer(
        tester,
        version: '1.2.6b1-daily.20260729',
        textScaler: TextScaler.linear(testTextScales.last),
      );

      expect(
        find.text(pl.serverVersionLabel('1.2.6b1-daily.20260729')),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('an older server that has no version route', (tester) async {
      // `/updates/version` answering 404 is not an error worth a red line —
      // the footer says the number is unknown and the drawer is otherwise the
      // drawer.
      await openDrawer(tester);

      expect(find.text(pl.serverVersionUnknown), findsOneWidget);
      expect(find.textContaining('Serwer '), findsNothing);
    });
  });

  testWidgets(
    'the Pipelines tile is in the first frame of a drawer the shell warmed',
    (tester) async {
      // The report: on a cold start the drawer opened without the tile, which
      // then appeared and pushed the five tiles under it down. The drawer is
      // not built while closed, so it was the first thing to ask.
      final dio = testDio();
      mockServer(dio).onGet(
        '/api/v1/slicer-pipelines/',
        (s) => s.reply(200, {'pipelines': []}),
      );
      await tester.pumpWidget(
        _app(
          const DashboardState(),
          extra: [
            pipelinesRepositoryProvider.overrideWithValue(
              PipelinesRepository(dio),
            ),
            serverSettingsOverride(const {}),
            // The drawer reads the billing flag for its Finance entry.
            serverUiFlagsProvider.overrideWith((ref) async => const {}),
            serverVersionProvider.overrideWith((ref) => null),
            serverVersionLabelProvider.overrideWith((ref) => null),
            // Warmed with the rest, and not what this test is about.
            externalLinksProvider.overrideWith((ref) async => const []),
          ],
        ),
      );
      final shell = ProviderScope.containerOf(
        tester.element(find.byType(DashboardScreen)),
      );
      warmServerAnswers((answer) => shell.listen(answer, (_, _) {}));
      await settle(tester);

      tester.state<ScaffoldState>(find.byType(Scaffold).first).openDrawer();
      await tester.pump();

      expect(byLogId('drawer.pipelines'), findsOneWidget);
    },
  );

  group('the drawer\'s Finance entry', () {
    Future<void> open(
      WidgetTester tester, {
      required bool billing,
      required bool mayRead,
    }) async {
      await tester.pumpWidget(
        _app(
          const DashboardState(),
          extra: [
            serverVersionLabelProvider.overrideWith((ref) => null),
            billingEnabledProvider.overrideWithValue(billing),
            identifiedPermissionProvider.overrideWith(
              (ref, p) => mayRead && p == 'cost_centers:read_own',
            ),
          ],
        ),
      );
      tester.state<ScaffoldState>(find.byType(Scaffold).first).openDrawer();
      await settle(tester);
    }

    testWidgets('is there where billing is on and the account has a ledger', (
      tester,
    ) async {
      await open(tester, billing: true, mayRead: true);

      expect(byLogId('drawer.finance'), findsOneWidget);
    });

    testWidgets('is absent without billing', (tester) async {
      await open(tester, billing: false, mayRead: true);

      expect(byLogId('drawer.finance'), findsNothing);
    });

    testWidgets('is absent for an account that cannot read a ledger', (
      tester,
    ) async {
      // Every API key, and any user without `cost_centers:read_own`.
      await open(tester, billing: true, mayRead: false);

      expect(byLogId('drawer.finance'), findsNothing);
    });
  });

  testWidgets('the drawer leads to app settings, not to notifications', (
    tester,
  ) async {
    await openDrawer(tester);

    expect(find.text(pl.appSettingsMenu), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(Drawer),
        matching: find.text(pl.notifEventsMenu),
      ),
      findsNothing,
      reason: 'the entry moved into app settings',
    );
  });

  testWidgets('the app bar menu holds add printer, notifications and wall', (
    tester,
  ) async {
    await tester.pumpWidget(_app(const DashboardState()));
    await settle(tester);

    await tester.tap(byLogId('dashboard.menu'));
    await settle(tester);

    for (final id in [
      'dashboard.add_printer',
      'dashboard.notifications_menu',
      'dashboard.wall_mode',
    ]) {
      expect(byLogId(id), findsOneWidget, reason: id);
    }
  });

  testWidgets('a card toggled by hand keeps it after leaving the list', (
    tester,
  ) async {
    // The list builds lazily, so a card that leaves it is disposed — here by
    // the search, on a phone by scrolling — and has to come back as it was.
    await _prefs.setBool('printer_cards_collapsed', true);
    addTearDown(() => _prefs.remove('printer_cards_collapsed'));
    await tester.pumpWidget(
      _app(
        const DashboardState(
          printers: [
            PrinterWithStatus(
              printer: Printer(id: 1, name: 'X1C Warsztat'),
              status: PrinterStatus(id: 1, connected: true, state: 'IDLE'),
            ),
            PrinterWithStatus(
              printer: Printer(id: 2, name: 'A1 mini'),
              status: PrinterStatus(id: 2, connected: true, state: 'IDLE'),
            ),
          ],
        ),
      ),
    );

    expect(find.byTooltip(pl.printerCardExpand), findsNWidgets(2));

    await tester.tap(find.byTooltip(pl.printerCardExpand).first);
    await tester.pump();
    expect(find.byTooltip(pl.printerCardCollapse), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'mini');
    await tester.pumpAndSettle();
    expect(find.text('X1C Warsztat'), findsNothing);

    await tester.enterText(find.byType(TextField), '');
    await tester.pumpAndSettle();
    expect(find.byTooltip(pl.printerCardCollapse), findsOneWidget);
    expect(find.byTooltip(pl.printerCardExpand), findsOneWidget);
  });

  group('the first screenful', () {
    final farm = DashboardState(
      printers: [
        for (var id = 1; id <= 12; id++)
          PrinterWithStatus(
            printer: Printer(id: id, name: 'Printer $id'),
          ),
      ],
    );

    /// How many rows are fading in at this moment.
    int fading(WidgetTester tester) => find
        .descendant(of: find.byType(DashRiseIn), matching: find.byType(Opacity))
        .evaluate()
        .length;

    testWidgets('rises in, then leaves nothing around the cards', (
      tester,
    ) async {
      await tester.pumpWidget(_app(farm));

      expect(fading(tester), greaterThan(0));
      await tester.pumpAndSettle();

      expect(fading(tester), 0);
      expect(find.text('Printer 1'), findsOneWidget);
    });

    for (final (away, replays) in [
      (const Duration(seconds: 10), false),
      (const Duration(seconds: 30), true),
    ]) {
      testWidgets('a tab left for ${away.inSeconds} s '
          '${replays ? 'rises again' : 'stays as it was'} when it returns', (
        tester,
      ) async {
        var now = DateTime(2026, 12, 21, 12);
        final shown = ValueNotifier(true);
        addTearDown(shown.dispose);
        Future<void> switchTo(bool on) => withClock(Clock(() => now), () async {
          shown.value = on;
          await tester.pump();
        });

        await withClock(
          Clock(() => now),
          () => tester.pumpWidget(_app(farm, shown: shown)),
        );
        await tester.pumpAndSettle();
        await tester.pump(const Duration(seconds: 2));
        expect(fading(tester), 0);

        await switchTo(false);
        now = now.add(away);
        await switchTo(true);
        await tester.pump(const Duration(milliseconds: 100));

        expect(fading(tester), replays ? greaterThan(0) : 0);
        await tester.pumpAndSettle();
        expect(fading(tester), 0);
      });
    }

    testWidgets('staggers: a later row has not started when the first has', (
      tester,
    ) async {
      await tester.pumpWidget(_app(farm));
      await tester.pump(const Duration(milliseconds: 300));

      final opacities = [
        for (final e
            in find
                .descendant(
                  of: find.byType(DashRiseIn),
                  matching: find.byType(Opacity),
                )
                .evaluate())
          (e.widget as Opacity).opacity,
      ];
      expect(opacities.first, greaterThan(opacities.last));
    });

    testWidgets('a row that scrolls into view later appears as it is', (
      tester,
    ) async {
      await tester.pumpWidget(_app(farm));
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 2));

      await tester.drag(find.byType(CustomScrollView), const Offset(0, -2500));
      await tester.pump();

      expect(find.text('Printer 12'), findsOneWidget);
      expect(fading(tester), 0);
    });

    testWidgets('does not fade again when a card is folded and opened', (
      tester,
    ) async {
      final online = DashboardState(
        printers: [
          for (final item in farm.printers!)
            PrinterWithStatus(
              printer: item.printer,
              status: PrinterStatus(
                id: item.printer.id,
                connected: true,
                state: 'IDLE',
              ),
            ),
        ],
      );
      await tester.pumpWidget(_app(online));
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip(pl.printerCardCollapse).first);
      await tester.pump();

      expect(fading(tester), 0);
    });

    testWidgets('is not played where the system turned animations off', (
      tester,
    ) async {
      await tester.pumpWidget(_app(farm, reduceMotion: true));

      expect(fading(tester), 0);
      expect(find.text('Printer 1'), findsOneWidget);
    });
  });

  group('sort, sections and the location filter', () {
    const farm = DashboardState(
      printers: [
        PrinterWithStatus(
          printer: Printer(id: 1, name: 'Bench', location: 'Workshop'),
        ),
        PrinterWithStatus(printer: Printer(id: 2, name: 'Spare')),
        PrinterWithStatus(
          printer: Printer(id: 3, name: 'Desk', location: 'Office'),
        ),
        PrinterWithStatus(
          printer: Printer(id: 4, name: 'Lathe', location: 'Workshop'),
        ),
      ],
    );

    Future<void> remember(Map<String, Object?> view) =>
        _prefs.setString('dashboard_view', jsonEncode(view));

    Future<void> pumpFarm(WidgetTester tester) => tester.pumpWidget(_app(farm));

    testWidgets('a fresh install starts sorted by status, in sections', (
      tester,
    ) async {
      await pumpFarm(tester);

      // The four have no status yet, so they are one section, headed and
      // counted.
      expect(byLogId('dashboard.group'), findsOneWidget);
      expect(find.text('(4)'), findsOneWidget);
    });

    testWidgets('sorted by name there are no headings', (tester) async {
      await remember({'sort': 'name'});
      await pumpFarm(tester);

      expect(byLogId('dashboard.group'), findsNothing);
    });

    testWidgets('sorted by location the list is cut into counted sections, '
        'and a tap folds one away', (tester) async {
      await remember({'sort': 'location'});
      await pumpFarm(tester);

      expect(byLogId('dashboard.group'), findsNWidgets(3));
      expect(find.text('Workshop'), findsOneWidget);
      expect(find.text('(2)'), findsOneWidget);
      expect(find.text(pl.dashboardGroupUngrouped), findsOneWidget);
      expect(find.text('Lathe'), findsOneWidget);

      await tester.tap(find.text('Workshop'));
      await tester.pumpAndSettle();

      expect(find.text('Lathe'), findsNothing);
      expect(find.text('Bench'), findsNothing);
      expect(find.text('Desk'), findsOneWidget);
      // Remembered, so the next visit finds it folded.
      expect(jsonDecode(_prefs.getString('dashboard_view')!)['collapsed'], [
        'location:Workshop',
      ]);
    });

    testWidgets('a folded section is still folded after a restart', (
      tester,
    ) async {
      await remember({'sort': 'location'});
      await pumpFarm(tester);
      await tester.tap(find.text('Workshop'));
      await tester.pumpAndSettle();
      expect(find.text('Lathe'), findsNothing);

      // A new scope is a new start: nothing is kept but what was written down.
      await tester.pumpWidget(const SizedBox());
      await pumpFarm(tester);
      await tester.pumpAndSettle();

      expect(find.text('Lathe'), findsNothing);
      expect(find.text('Desk'), findsOneWidget);
    });

    testWidgets('a remembered location filters the list', (tester) async {
      await remember({'location': 'Office'});
      await pumpFarm(tester);

      expect(find.text('Desk'), findsOneWidget);
      expect(find.text('Bench'), findsNothing);
      expect(find.text('Spare'), findsNothing);
    });

    testWidgets('a remembered location nothing has any more is let go of, '
        'not left hiding the list', (tester) async {
      await remember({'location': 'Gone'});
      await pumpFarm(tester);

      // Already drawn without it, not an empty list for one frame.
      expect(find.text('Bench'), findsOneWidget);
      expect(find.text(pl.noPrintersMatchFilters), findsNothing);
      await tester.pumpAndSettle();

      expect(find.text('Bench'), findsOneWidget);
      expect(find.text('Spare'), findsOneWidget);
      expect(
        jsonDecode(_prefs.getString('dashboard_view')!)['location'],
        isNull,
      );
    });

    for (final scale in testTextScales) {
      testWidgets('the filter sheet header holds title and Clear at text '
          '$scale', (tester) async {
        await tester.pumpWidget(
          _app(farm, textScaler: TextScaler.linear(scale)),
        );
        await tester.tap(byLogId('dashboard.filters'));
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        final title = tester.getRect(find.text(pl.dashboardFilters));
        final clear = tester.getRect(find.text(pl.filtersClear));
        expect(
          title.right <= clear.left || clear.top >= title.bottom,
          isTrue,
          reason: 'Clear beside the title or under it, never over it',
        );
      });
    }

    testWidgets('the sheet picks a location and a sort', (tester) async {
      await pumpFarm(tester);

      await tester.tap(byLogId('dashboard.filters'));
      await tester.pumpAndSettle();

      await tester.tap(byLogId('dashboard_filters.location'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Office').last);
      await tester.pumpAndSettle();
      await tester.tap(byLogId('dashboard_filters.direction').last);
      await tester.pumpAndSettle();

      final saved = jsonDecode(_prefs.getString('dashboard_view')!);
      expect(saved['location'], 'Office');
      expect(saved['ascending'], isFalse);
    });

    testWidgets('no location to pick leaves the section out', (tester) async {
      await tester.pumpWidget(
        _app(
          const DashboardState(
            printers: [
              PrinterWithStatus(printer: Printer(id: 1, name: 'A')),
              PrinterWithStatus(printer: Printer(id: 2, name: 'B')),
            ],
          ),
        ),
      );

      await tester.tap(byLogId('dashboard.filters'));
      await tester.pumpAndSettle();

      expect(byLogId('dashboard_filters.location'), findsNothing);
    });
  });

  testWidgets('the search box filters the list by name', (tester) async {
    await tester.pumpWidget(
      _app(
        const DashboardState(
          printers: [
            PrinterWithStatus(printer: Printer(id: 1, name: 'X1C Warsztat')),
            PrinterWithStatus(printer: Printer(id: 2, name: 'A1 mini')),
          ],
        ),
      ),
    );

    expect(find.text('X1C Warsztat'), findsOneWidget);
    expect(find.text('A1 mini'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'mini');
    await tester.pumpAndSettle();

    expect(find.text('A1 mini'), findsOneWidget);
    expect(find.text('X1C Warsztat'), findsNothing);
  });

  testWidgets('the header shows how many are printing and the next one free', (
    tester,
  ) async {
    await tester.pumpWidget(
      _app(
        const DashboardState(
          printers: [
            PrinterWithStatus(
              printer: Printer(id: 1, name: 'X1C Warsztat'),
              status: PrinterStatus(
                id: 1,
                connected: true,
                progress: 80,
                remainingTime: 57,
              ),
            ),
            PrinterWithStatus(printer: Printer(id: 2, name: 'A1 mini')),
          ],
        ),
      ),
    );

    expect(find.text(pl.printingCount(1)), findsOneWidget);
    expect(find.textContaining(pl.nextAvailableLabel), findsOneWidget);
  });

  testWidgets('a printer still heating is not the next one free', (
    tester,
  ) async {
    // The server's `remaining_time` defaults to zero and stays there until the
    // firmware sends its first estimate, so a machine that has just started
    // reports the same zero as one a minute from done. Ordered on that number
    // alone, the one that had barely begun was announced as the next to free
    // up — ahead of a print with twelve minutes left.
    await tester.pumpWidget(
      _app(
        const DashboardState(
          printers: [
            PrinterWithStatus(
              printer: Printer(id: 1, name: 'X1C Warsztat'),
              status: PrinterStatus(
                id: 1,
                connected: true,
                state: 'PREPARE',
                progress: 0,
                remainingTime: 0,
              ),
            ),
            PrinterWithStatus(
              printer: Printer(id: 2, name: 'A1 mini'),
              status: PrinterStatus(
                id: 2,
                connected: true,
                state: 'RUNNING',
                progress: 87,
                remainingTime: 12,
              ),
            ),
          ],
        ),
      ),
    );

    expect(find.textContaining('A1 mini'), findsWidgets);
    expect(
      find.textContaining('${pl.nextAvailableLabel}X1C Warsztat'),
      findsNothing,
      reason: 'heating, so nothing is known about when it frees up',
    );
  });

  testWidgets('a job with no estimate is not next free and shows no 0 min', (
    tester,
  ) async {
    PrinterWithStatus printing(int id, String name, int minutes, int layers) =>
        PrinterWithStatus(
          printer: Printer(id: id, name: name),
          status: PrinterStatus(
            id: id,
            connected: true,
            state: 'RUNNING',
            progress: 40,
            remainingTime: minutes,
            totalLayers: layers,
          ),
        );
    Finder header(String text) => find.textContaining(
      '${pl.nextAvailableLabel}$text',
      findRichText: true,
    );

    await tester.pumpWidget(
      _app(
        DashboardState(
          printers: [
            printing(1, 'Voron', 0, 0),
            printing(2, 'A1 mini', 12, 100),
          ],
        ),
      ),
    );
    expect(header('A1 mini'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(
      _app(DashboardState(printers: [printing(1, 'Voron', 0, 0)])),
    );
    expect(header('Voron (40%)'), findsOneWidget);

    // A Bambu in its last minute: same zero, layers counted, still no figure.
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(
      _app(DashboardState(printers: [printing(2, 'A1 mini', 0, 100)])),
    );
    expect(header('A1 mini (40%)'), findsOneWidget);
  });

  testWidgets('a refused permission does not spend the one-time onboarding', (
    tester,
  ) async {
    // Writing the flag before asking burned the one automatic prompt on a run the
    // user may have dismissed by accident — and Android keeps showing its dialog
    // until it is refused twice.
    await _prefs.setBool('notif_onboarded', false);

    await tester.pumpWidget(
      _app(
        const DashboardState(
          printers: [PrinterWithStatus(printer: Printer(id: 1, name: 'X1C'))],
        ),
        extra: [
          notificationServiceProvider.overrideWithValue(_NoopNotifications()),
        ],
      ),
    );
    await tester.pumpAndSettle();

    expect(
      _prefs.getBool('notif_onboarded'),
      isNot(isTrue),
      reason: 'refused → we ask again on the next launch',
    );
  });

  testWidgets('a granted permission closes onboarding for good', (
    tester,
  ) async {
    await _prefs.setBool('notif_onboarded', false);

    await tester.pumpWidget(
      _app(
        const DashboardState(
          printers: [PrinterWithStatus(printer: Printer(id: 1, name: 'X1C'))],
        ),
        extra: [
          notificationServiceProvider.overrideWithValue(
            _NoopNotifications(permissionGranted: true),
          ),
        ],
      ),
    );
    await tester.pumpAndSettle();

    expect(_prefs.getBool('notif_onboarded'), isTrue);
  });

  group('rejected-password warning', () {
    const state = DashboardState(
      printers: [PrinterWithStatus(printer: Printer(id: 1, name: 'X1C'))],
    );

    testWidgets('flag set → dialog after the first frame', (tester) async {
      // The flag is set from an interceptor or the background isolate, both
      // invisible; without this dialog the app just stops loading anything.
      await _prefs.setBool('sign_in_required', true);

      await tester.pumpWidget(_app(state));
      await tester.pumpAndSettle();

      expect(find.text(pl.signInRequiredTitle), findsOneWidget);
      expect(find.textContaining(pl.signInRequiredBody), findsOneWidget);
    });

    testWidgets('a flag written by another isolate opens the dialog too', (
      tester,
    ) async {
      // Both writers (background service, action callback) run in their own
      // isolate, so the flag reaches this one only on disk. Reading the cache
      // this handle started with would leave the app silently unable to load.
      SharedPreferences.setMockInitialValues({
        'notif_onboarded': true,
        'sign_in_required': true,
      });
      expect(
        _prefs.getBool('sign_in_required'),
        isNot(isTrue),
        reason: "this isolate's cache cannot know the other one's write",
      );

      await tester.pumpWidget(_app(state));
      await tester.pumpAndSettle();

      expect(find.text(pl.signInRequiredTitle), findsOneWidget);
    });

    // The prompts of a first run come one after another so they never stack
    // (tour, notification permission, battery question, then this warning), but
    // the system's own permission dialog closing is a resume, and a resume
    // asks for the warning on its own.
    testWidgets('a resume during the first-run prompts waits for them', (
      tester,
    ) async {
      await _prefs.remove('notif_onboarded');
      await _prefs.setBool('sign_in_required', true);
      final permission = Completer<void>();

      await tester.pumpWidget(
        _app(
          state,
          extra: [
            notificationServiceProvider.overrideWithValue(
              _NoopNotifications(permissionGate: permission),
            ),
          ],
        ),
      );
      // Far enough for the permission request to park on the gate.
      await tester.pump();
      await tester.pump();

      for (final lifecycle in const [
        AppLifecycleState.inactive,
        AppLifecycleState.resumed,
      ]) {
        tester.binding.handleAppLifecycleStateChanged(lifecycle);
      }
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      expect(
        find.text(pl.signInRequiredTitle),
        findsNothing,
        reason: 'the permission prompt is still the one being answered',
      );

      permission.complete();
      await tester.pumpAndSettle();

      expect(
        find.text(pl.signInRequiredTitle),
        findsOneWidget,
        reason: 'and once they are done it is not lost',
      );

      for (final lifecycle in const [
        AppLifecycleState.inactive,
        AppLifecycleState.hidden,
        AppLifecycleState.paused,
      ]) {
        tester.binding.handleAppLifecycleStateChanged(lifecycle);
      }
      await tester.pump();
    });

    // A first-run prompt that throws is reported, and does not hold the warning
    // back: it is what tells a user whose login was rejected why nothing loads.
    testWidgets('a first-run prompt that fails does not hold back the warning', (
      tester,
    ) async {
      await _prefs.remove('notif_onboarded');
      await _prefs.setBool('sign_in_required', true);

      // The failure goes on to the uncaught handler, as a bug in the app does.
      final uncaught = <Object>[];
      await runZonedGuarded(() async {
        await tester.pumpWidget(
          _app(
            state,
            extra: [
              notificationServiceProvider.overrideWithValue(
                _NoopNotifications(permissionFails: true),
              ),
            ],
          ),
        );
        await tester.pumpAndSettle();
      }, (error, _) => uncaught.add(error));

      expect(uncaught, [isA<StateError>()]);
      expect(find.text(pl.signInRequiredTitle), findsOneWidget);

      // And a resume with the dialog up does not open a second one.
      for (final lifecycle in const [
        AppLifecycleState.inactive,
        AppLifecycleState.resumed,
      ]) {
        tester.binding.handleAppLifecycleStateChanged(lifecycle);
      }
      await tester.pumpAndSettle();
      expect(find.text(pl.signInRequiredTitle), findsOneWidget);

      for (final lifecycle in const [
        AppLifecycleState.inactive,
        AppLifecycleState.hidden,
        AppLifecycleState.paused,
      ]) {
        tester.binding.handleAppLifecycleStateChanged(lifecycle);
      }
      await tester.pump();
    });

    // The flag has to be up after a prompt failed too, or the resume that
    // follows would never raise a warning that was not yet due at launch.
    testWidgets('after a failed first-run prompt a later resume still warns', (
      tester,
    ) async {
      await _prefs.remove('notif_onboarded');

      final uncaught = <Object>[];
      await runZonedGuarded(() async {
        await tester.pumpWidget(
          _app(
            state,
            extra: [
              notificationServiceProvider.overrideWithValue(
                _NoopNotifications(permissionFails: true),
              ),
            ],
          ),
        );
        await tester.pumpAndSettle();
      }, (error, _) => uncaught.add(error));
      expect(uncaught, [isA<StateError>()]);
      expect(find.text(pl.signInRequiredTitle), findsNothing);

      await _prefs.setBool('sign_in_required', true);
      for (final lifecycle in const [
        AppLifecycleState.inactive,
        AppLifecycleState.resumed,
      ]) {
        tester.binding.handleAppLifecycleStateChanged(lifecycle);
      }
      await tester.pumpAndSettle();

      expect(find.text(pl.signInRequiredTitle), findsOneWidget);

      for (final lifecycle in const [
        AppLifecycleState.inactive,
        AppLifecycleState.hidden,
        AppLifecycleState.paused,
      ]) {
        tester.binding.handleAppLifecycleStateChanged(lifecycle);
      }
      await tester.pump();
    });

    // The check reads the flag, then asks the store, which can take a while. A
    // background isolate that raises the flag in that gap, and a resume that
    // arrives with it, must not be answered with "already checking" and then
    // forgotten once the check decides there was nothing to warn about.
    testWidgets('a resume that lands mid-check is not forgotten', (
      tester,
    ) async {
      final store = _GatedCredentialsStore()
        ..username = 'tester'
        ..password = 'sekret';
      await tester.pumpWidget(
        _app(
          state,
          extra: [
            fakeServerProfileOverride(authMode: AuthMode.jwt),
            credentialsStoreProvider.overrideWithValue(store),
          ],
        ),
      );
      await tester.pump();
      await tester.pump();
      expect(store.checks, 1, reason: 'the first check is parked on the store');

      // The other isolate has just heard the rejection, and the user is back.
      await _prefs.setBool('sign_in_required', true);
      for (final lifecycle in const [
        AppLifecycleState.inactive,
        AppLifecycleState.resumed,
      ]) {
        tester.binding.handleAppLifecycleStateChanged(lifecycle);
      }
      await tester.pump();

      store.gate.complete();
      await tester.pumpAndSettle();

      expect(find.text(pl.signInRequiredTitle), findsOneWidget);

      for (final lifecycle in const [
        AppLifecycleState.inactive,
        AppLifecycleState.hidden,
        AppLifecycleState.paused,
      ]) {
        tester.binding.handleAppLifecycleStateChanged(lifecycle);
      }
      await tester.pump();
    });

    testWidgets('no flag, no dialog', (tester) async {
      await tester.pumpWidget(_app(state));
      await tester.pumpAndSettle();

      expect(find.text(pl.signInRequiredTitle), findsNothing);
    });

    testWidgets('an empty store raises the warning with nobody to raise it', (
      tester,
    ) async {
      // Nothing rejected these credentials — they are gone, which is what a
      // secure store that cannot read its own older format leaves behind. The
      // two writers of the flag only ever hear a rejection, so without this the
      // app keeps sending bare requests and shows their 401s as an empty
      // dashboard.
      await tester.pumpWidget(
        _app(
          state,
          extra: [
            fakeServerProfileOverride(authMode: AuthMode.jwt),
            credentialsStoreProvider.overrideWithValue(
              InMemoryCredentialsStore(),
            ),
          ],
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text(pl.signInRequiredTitle), findsOneWidget);
      expect(
        find.textContaining(pl.signInRequiredMissingBody),
        findsOneWidget,
        reason:
            'the wording names the cause; blaming a password nobody '
            'rejected sends the user to reset a working one',
      );
      expect(_prefs.getBool('sign_in_required'), isTrue);
    });

    testWidgets('a credential that comes back lowers the flag again', (
      tester,
    ) async {
      // What a Keystore that was briefly unavailable looks like afterwards: the
      // flag is up from the last launch, and the store answers again. Signing
      // in is the only other thing that lowers it, so without this the app
      // would keep asking for a session it already has.
      await _prefs.setBool('sign_in_required', true);
      await _prefs.setString('sign_in_reason', 'credentialsMissing');

      await tester.pumpWidget(
        _app(
          state,
          extra: [
            fakeServerProfileOverride(authMode: AuthMode.jwt),
            credentialsStoreProvider.overrideWithValue(
              InMemoryCredentialsStore()..jwt = 'back-again',
            ),
          ],
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text(pl.signInRequiredTitle), findsNothing);
      expect(_prefs.getBool('sign_in_required'), isNot(isTrue));
    });

    testWidgets('a rejection is not lowered by a readable credential', (
      tester,
    ) async {
      // The other half: the server said no to this password. The credential
      // reads fine — that was never the problem — so the warning stays.
      await _prefs.setBool('sign_in_required', true);
      await _prefs.setString('sign_in_reason', 'credentialsRejected');

      await tester.pumpWidget(
        _app(
          state,
          extra: [
            fakeServerProfileOverride(authMode: AuthMode.jwt),
            credentialsStoreProvider.overrideWithValue(
              InMemoryCredentialsStore()..jwt = 'still-here',
            ),
          ],
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text(pl.signInRequiredTitle), findsOneWidget);
      expect(_prefs.getBool('sign_in_required'), isTrue);
    });

    testWidgets('a credential that is there raises nothing', (tester) async {
      await tester.pumpWidget(
        _app(
          state,
          extra: [
            fakeServerProfileOverride(authMode: AuthMode.jwt),
            credentialsStoreProvider.overrideWithValue(
              InMemoryCredentialsStore()..jwt = 'still-here',
            ),
          ],
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text(pl.signInRequiredTitle), findsNothing);
      expect(_prefs.getBool('sign_in_required'), isNot(isTrue));
    });

    testWidgets('a session that expires on screen goes to setup', (
      tester,
    ) async {
      // Also what takes a wall pushed over the dashboard down with it.
      await tester.pumpWidget(_routedApp(state));
      await tester.pumpAndSettle();

      final notifier =
          ProviderScope.containerOf(
                tester.element(find.byType(DashboardScreen)),
              ).read(dashboardProvider.notifier)
              as FixedDashboard;
      notifier.expire();
      await tester.pumpAndSettle();

      expect(find.text('SETUP SCREEN'), findsOneWidget);
    });

    testWidgets('"Sign in" leads to the setup screen', (tester) async {
      await _prefs.setBool('sign_in_required', true);

      await tester.pumpWidget(_routedApp(state));
      await tester.pumpAndSettle();
      await tester.tap(
        find.widgetWithText(FilledButton, pl.signInRequiredAction),
      );
      await tester.pumpAndSettle();

      expect(find.text('SETUP SCREEN'), findsOneWidget);
    });

    testWidgets(
      'a resume in the middle of the check opens one dialog, not two',
      (tester) async {
        // The dialog cannot be dismissed, so a second one on top of it is an app
        // the user cannot leave: the button under the top copy leads to /setup,
        // and the one below is still there afterwards.
        final store = _GatedCredentialsStore();
        await tester.pumpWidget(
          _app(
            state,
            extra: [
              fakeServerProfileOverride(authMode: AuthMode.jwt),
              credentialsStoreProvider.overrideWithValue(store),
            ],
          ),
        );
        // Far enough for the check after the first frame to reach the store and
        // park there, and no further.
        await tester.pump();
        await tester.pump();
        expect(
          store.checks,
          1,
          reason: 'the first check is waiting on the store',
        );

        // AppLifecycleListener recognises transitions, not states.
        for (final lifecycle in const [
          AppLifecycleState.inactive,
          AppLifecycleState.resumed,
        ]) {
          tester.binding.handleAppLifecycleStateChanged(lifecycle);
        }
        await tester.pump();

        store.gate.complete();
        await tester.pumpAndSettle();

        expect(find.text(pl.signInRequiredTitle), findsOneWidget);
        expect(
          store.checks,
          1,
          reason: 'the resume found a check already running and left it to it',
        );

        // The resume restarted polling; parked again so its timers do not
        // outlive the widget tree.
        for (final lifecycle in const [
          AppLifecycleState.inactive,
          AppLifecycleState.hidden,
          AppLifecycleState.paused,
        ]) {
          tester.binding.handleAppLifecycleStateChanged(lifecycle);
        }
        await tester.pumpAndSettle();
      },
    );

    testWidgets('the warning cannot be waved away', (tester) async {
      // There is no "later" any more: every screen behind this dialog needs a
      // session, so dismissing it would buy a dashboard of empty lists. Back
      // and the barrier are shut for the same reason.
      await _prefs.setBool('sign_in_required', true);

      await tester.pumpWidget(_routedApp(state));
      await tester.pumpAndSettle();

      expect(
        find.widgetWithText(FilledButton, pl.batteryOptLater),
        findsNothing,
      );
      expect(
        find.widgetWithText(FilledButton, pl.signInRequiredAction),
        findsOneWidget,
      );

      // The barrier is not a way out.
      await tester.tapAt(const Offset(10, 10));
      await tester.pumpAndSettle();
      expect(find.text(pl.signInRequiredTitle), findsOneWidget);
    });
  });

  group('the usage statistics question', () {
    late UsageReporter reporter;

    setUp(() async {
      reporter = UsageReporter(
        storage: FakeUsageStorage(),
        transport: FakeUsageTransport(),
      );
      await reporter.load();
    });

    const state = DashboardState(
      printers: [PrinterWithStatus(printer: Printer(id: 1, name: 'X1C'))],
    );

    Widget app({bool available = true}) => _app(
      state,
      extra: [
        usageReporterProvider.overrideWithValue(reporter),
        usageAvailableProvider.overrideWithValue(available),
        usageBindingsOverride,
      ],
    );

    testWidgets('is put once the first-run prompts are done, and is final', (
      tester,
    ) async {
      await tester.pumpWidget(app());
      await tester.pumpAndSettle();

      expect(find.text(usagePl.usagePromptTitle), findsOneWidget);
      await tester.tap(find.text(usagePl.usagePromptDecline));
      await tester.pumpAndSettle();

      expect(find.text(usagePl.usagePromptTitle), findsNothing);
      expect(reporter.consent, UsageConsent.denied);
    });

    testWidgets('is not put by a build with nowhere to send to', (
      tester,
    ) async {
      await tester.pumpWidget(app(available: false));
      await tester.pumpAndSettle();

      expect(find.text(usagePl.usagePromptTitle), findsNothing);
    });

    testWidgets('is not put again once it has been answered', (tester) async {
      await reporter.setConsent(UsageConsent.denied);

      await tester.pumpWidget(app());
      await tester.pumpAndSettle();

      expect(find.text(usagePl.usagePromptTitle), findsNothing);
    });

    testWidgets('does not stand in front of the sign-in warning', (
      tester,
    ) async {
      await _prefs.setBool('sign_in_required', true);

      await tester.pumpWidget(app());
      await tester.pumpAndSettle();

      expect(find.text(pl.signInRequiredTitle), findsOneWidget);
      expect(find.text(usagePl.usagePromptTitle), findsNothing);
    });
  });
  group('the drawer header settles in', () {
    // The header icon's width on screen: its layout size times the scale the
    // settle puts on it, which is what `getTopRight - getTopLeft` measures.
    Finder icon() =>
        find.descendant(of: find.byType(Drawer), matching: find.byType(Image));
    double iconWidth(WidgetTester tester) =>
        (tester.getTopRight(icon()) - tester.getTopLeft(icon())).dx;
    // How far the glow has come, from 0 to 1: its circle's alpha over the
    // alpha it rests at.
    double glow(WidgetTester tester) {
      final circle = tester.widget<DecoratedBox>(
        find.descendant(
          of: find.byType(Drawer),
          matching: find.byWidgetPredicate(
            (w) =>
                w is DecoratedBox &&
                w.decoration is BoxDecoration &&
                (w.decoration as BoxDecoration).shape == BoxShape.circle &&
                (w.decoration as BoxDecoration).color != null,
          ),
        ),
      );
      return (circle.decoration as BoxDecoration).color!.a / DashAlpha.wash;
    }

    Future<void> open(WidgetTester tester, {bool reduceMotion = false}) async {
      await tester.pumpWidget(
        _app(const DashboardState(), reduceMotion: reduceMotion),
      );
      tester.state<ScaffoldState>(find.byType(Scaffold).first).openDrawer();
      await tester.pump();
    }

    testWidgets('the icon grows and the glow lights up, then both rest', (
      tester,
    ) async {
      await open(tester);
      // Inside the head start: nothing has moved yet.
      await tester.pump(DashMotion.enter * 0.2);
      final full = (tester.widget<Image>(icon()).width)!;
      expect(iconWidth(tester), closeTo(full * 0.8, 0.01));
      expect(glow(tester), 0);

      await tester.pump(DashMotion.enter * 0.2);
      expect(iconWidth(tester), inExclusiveRange(full * 0.8, full));
      expect(glow(tester), inExclusiveRange(0, 1));

      await settle(tester);
      expect(iconWidth(tester), closeTo(full, 0.01));
      expect(glow(tester), 1);
    });

    testWidgets('it plays again at every opening', (tester) async {
      await open(tester);
      await settle(tester);
      final scaffold = tester.state<ScaffoldState>(find.byType(Scaffold).first);
      scaffold.closeDrawer();
      await settle(tester);
      expect(find.byType(Drawer), findsNothing);

      scaffold.openDrawer();
      await tester.pump();
      await tester.pump(DashMotion.enter * 0.2);
      final full = (tester.widget<Image>(icon()).width)!;
      expect(iconWidth(tester), lessThan(full));
      expect(glow(tester), 0);
    });

    testWidgets('with animations off it is there at once', (tester) async {
      await open(tester, reduceMotion: true);
      final full = (tester.widget<Image>(icon()).width)!;
      expect(iconWidth(tester), closeTo(full, 0.01));
      expect(glow(tester), 1);
      // Lets the dashboard's own timers run out before the test ends.
      await settle(tester);
    });
  });

  group('a sheet and a dialog open with the app\'s own motion', () {
    Future<void> pumpApp(WidgetTester tester, {bool reduceMotion = false}) {
      // Tall, so the drawer builds the tile this group taps.
      useLogicalWindow(tester, const Size(360, 3000));
      return tester.pumpWidget(
        _app(const DashboardState(), reduceMotion: reduceMotion),
      );
    }

    Finder question() => find.byType(AlertDialog);
    double width(WidgetTester tester, Finder f) =>
        (tester.getTopRight(f) - tester.getTopLeft(f)).dx;

    testWidgets('"Change server" asks in a dialog that grows in', (
      tester,
    ) async {
      await pumpApp(tester);
      tester.state<ScaffoldState>(find.byType(Scaffold).first).openDrawer();
      await settle(tester);
      await tester.tap(byLogId('drawer.change_server'));
      await tester.pump();
      await tester.pump();
      await tester.pump(DashMotion.dialog ~/ 2);
      final halfway = width(tester, question());

      await settle(tester);
      expect(find.text(pl.changeServerQuestion), findsOneWidget);
      expect(halfway, lessThan(width(tester, question())));
    });

    testWidgets('with animations off the question is full size at once', (
      tester,
    ) async {
      await pumpApp(tester, reduceMotion: true);
      tester.state<ScaffoldState>(find.byType(Scaffold).first).openDrawer();
      await settle(tester);
      await tester.tap(byLogId('drawer.change_server'));
      await tester.pump();
      await tester.pump();
      final first = width(tester, question());

      await settle(tester);
      expect(first, closeTo(width(tester, question()), 0.01));
    });

    group('a sheet', () {
      final content = GlobalKey();

      Future<void> open(
        WidgetTester tester, {
        bool reduceMotion = false,
      }) async {
        await pumpApp(tester, reduceMotion: reduceMotion);
        dashSheet<void>(
          tester.element(find.byType(Scaffold).first),
          builder: (_) => SizedBox(key: content, height: 200),
        );
        await tester.pump();
        await tester.pump();
      }

      double bottom(WidgetTester tester) =>
          tester.getRect(find.byKey(content)).bottom;
      double screen(WidgetTester tester) =>
          tester.view.physicalSize.height / tester.view.devicePixelRatio;

      testWidgets('rises over the screen duration', (tester) async {
        await open(tester);
        await tester.pump(DashMotion.screen ~/ 2);
        expect(bottom(tester), greaterThan(screen(tester)));

        await tester.pump(DashMotion.screen);
        expect(bottom(tester), lessThanOrEqualTo(screen(tester)));
      });

      testWidgets('is in place at once with animations off', (tester) async {
        await open(tester, reduceMotion: true);
        expect(bottom(tester), lessThanOrEqualTo(screen(tester)));
      });
    });
  });
}
