import 'dart:async';

import 'package:bambuddy_mobile/core/app_context.dart';
import 'package:bambuddy_mobile/core/notifications/launch_relay.dart';
import 'package:bambuddy_mobile/core/settings/server_profile.dart';
import 'package:bambuddy_mobile/core/settings/settings_repository.dart';
import 'package:bambuddy_mobile/data/server_settings_repository.dart';
import 'package:bambuddy_mobile/features/dashboard/background_handover.dart';
import 'package:bambuddy_mobile/features/dashboard/dashboard_screen.dart';
import 'package:bambuddy_mobile/features/servers/add_server.dart';
import 'package:bambuddy_mobile/features/servers/servers_screen.dart';
import 'package:bambuddy_mobile/features/tour/tour_beacon.dart';
import 'package:bambuddy_mobile/features/settings/server_screen.dart';
import 'package:bambuddy_mobile/features/setup/setup_screen.dart';
import 'package:bambuddy_mobile/features/tour/tour_screen.dart';
import 'package:bambuddy_mobile/providers.dart';
import 'package:bambuddy_mobile/router.dart';
import 'package:dash_kit/dash_kit.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../helpers.dart';
import '../../helpers/server_page_rig.dart' show FakeCookieJar;
import '../../helpers/two_addresses.dart';

// Several saved servers as a person meets them, on the app's own router. The two
// demos answer; every other server is only saved.

const _home = ServerProfile(
  baseUrl: DemoConfig.baseUrl,
  authMode: AuthMode.none,
  label: 'Home',
);
const _work = ServerProfile(
  baseUrl: DemoConfig.printbuddyBaseUrl,
  authMode: AuthMode.none,
  label: 'Work',
);

ServerProfile _saved(int n, {String? label}) => ServerProfile(
  id: 's$n',
  baseUrl: 'https://printers$n.example.com',
  authMode: AuthMode.none,
  label: label,
);

/// The settings of one server; the other's stay out.
class _Settings extends ServerSettingsRepository {
  _Settings(this.answer) : super(Dio());

  final Future<Map<String, dynamic>> answer;

  @override
  Future<Map<String, dynamic>> fetch() => answer;
}

void main() {
  late SharedPreferences prefs;
  late SettingsRepository settings;
  late ProviderContainer container;

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  /// [servers] are saved in order, so the last is the selected one.
  Future<void> start(
    WidgetTester tester,
    List<ServerProfile> servers, {
    double scale = 1,
    List<Override> extra = const [],
  }) async {
    useLogicalWindow(tester, const Size(360, 2000));
    SharedPreferences.setMockInitialValues({
      'tour_seen': true,
      'notif_onboarded': true,
    });
    FlutterSecureStorage.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
    settings = SettingsRepository(prefs);
    for (final server in servers) {
      await settings.saveProfile(server);
    }
    container = ProviderContainer(
      retry: neverRetry,
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        credentialsStoreProvider.overrideWithValue(InMemoryCredentialsStore()),
        notificationServiceProvider.overrideWithValue(RecordingNotifications()),
        homeNetworksStoreProvider.overrideWithValue(FakeHomeNetworks()),
        networkSourceProvider.overrideWithValue(FakeNetwork()),
        edgeCookieJarProvider.overrideWithValue(FakeCookieJar()),
        inertBackgroundMonitorOverride,
        ...extra,
      ],
    );
    addTearDown(container.dispose);
    container.read(backgroundHandoverProvider).start();
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: Consumer(
          builder: (_, ref, _) => plRouterApp(
            ref.watch(routerProvider),
            builder: textScaled(scale),
          ),
        ),
      ),
    );
    await settle(tester);
  }

  /// The timers of the demo end with the container.
  Future<void> end(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    container.dispose();
    await tester.pump(const Duration(minutes: 2));
  }

  String? selected() => container.read(serverProfileProvider)?.label;
  String? path() => openPath(container.read(routerProvider));

  Future<void> tap(WidgetTester tester, Finder what) async {
    await tester.ensureVisible(what);
    await tester.pump();
    await tester.tap(what);
    await settle(tester);
  }

  Future<void> openDrawer(WidgetTester tester) =>
      tap(tester, byLogId('chrome.drawer'));

  Finder row(String id, String name) =>
      find.descendant(of: byLogId(id), matching: find.text(name));

  Future<void> openSwitcher(WidgetTester tester) async {
    await openDrawer(tester);
    await tap(tester, byLogId('drawer.switcher'));
  }

  final toast = find.byType(SnackBar);
  Finder said(String text) =>
      find.descendant(of: toast, matching: find.text(text));

  group('the switcher', () {
    testWidgets('is not there with one server', (tester) async {
      await start(tester, [_home]);
      await openDrawer(tester);
      expect(byLogId('drawer.switcher'), findsNothing);
      expect(byLogId('drawer.files'), findsOneWidget);
      await end(tester);
    });

    for (final scale in [1.0, ...testTextScales]) {
      testWidgets(
        'lists the servers and moves to the one picked, text $scale',
        (tester) async {
          await start(tester, [_work, _home], scale: scale);
          expect(
            find.text('Home'),
            findsNothing,
            reason: 'the title is as ever',
          );
          await openSwitcher(tester);
          expect(byLogId('drawer.files'), findsNothing);
          expect(row('drawer.server_select', 'Home'), findsOneWidget);

          await tap(tester, row('drawer.server_select', 'Work'));
          expect(selected(), 'Work');
          expect(path(), '/');
          expect(said(pl.serverNowOn('Work')), findsOneWidget);
          expect(byLogId('drawer.server_select'), findsNothing);
          expect(tester.takeException(), isNull);
          await end(tester);
        },
      );
    }

    testWidgets(
      'closes on a second tap of the chip, and the screens are back',
      (tester) async {
        await start(tester, [_work, _home]);
        await openSwitcher(tester);
        await tap(tester, byLogId('drawer.switcher'));
        expect(byLogId('drawer.files'), findsOneWidget);
        await end(tester);
      },
    );

    for (final scale in [1.0, ...testTextScales]) {
      testWidgets('takes the place and the room of the label of one server, '
          'text $scale', (tester) async {
        Future<(Rect, double)> measure(List<ServerProfile> servers) async {
          await start(tester, servers, scale: scale);
          await openDrawer(tester);
          final at = (
            tester.getRect(
              find.descendant(
                of: find.byType(Drawer),
                matching: find.text(servers.last.label!),
              ),
            ),
            tester.getTopLeft(byLogId('drawer.files')).dy,
          );
          await end(tester);
          return at;
        }

        final (label, list) = await measure([_home]);
        final (switcher, listUnder) = await measure([_work, _home]);
        expect(switcher.topLeft, label.topLeft);
        expect(listUnder, list);
      });
    }

    testWidgets('a long name is cut, not wrapped', (tester) async {
      await start(tester, [
        _home,
        _saved(1, label: 'Workshop on the other side of town'),
      ], scale: testTextScales.last);
      await openDrawer(tester);
      expect(tester.takeException(), isNull);
      expect(
        tester.getSize(byLogId('drawer.switcher')).height,
        greaterThanOrEqualTo(kMinInteractiveDimension),
      );
      await end(tester);
    });

    testWidgets('the one in use only closes the drawer', (tester) async {
      await start(tester, [_work, _home]);
      await openSwitcher(tester);
      final router = container.read(routerProvider);
      await tap(tester, row('drawer.server_select', 'Home'));
      expect(container.read(routerProvider), same(router));
      expect(toast, findsNothing);
      expect(byLogId('drawer.server_select'), findsNothing);
      await end(tester);
    });

    testWidgets('a double tap moves once, and there and back again is home', (
      tester,
    ) async {
      await start(tester, [_work, _home]);
      await openSwitcher(tester);
      final work = tester.getCenter(row('drawer.server_select', 'Work'));
      await tester.tapAt(work);
      await tester.tapAt(work);
      await settle(tester);
      expect(selected(), 'Work');
      expect(find.byType(DashboardScreen), findsOneWidget);

      await openSwitcher(tester);
      await tap(tester, row('drawer.server_select', 'Home'));
      expect(selected(), 'Home');
      expect(said(pl.serverNowOn('Home')), findsOneWidget);
      expect(said(pl.serverNowOn('Work')), findsNothing);
      await end(tester);
    });

    testWidgets('ten servers and a long name fit at the largest text', (
      tester,
    ) async {
      const long = 'The print farm in the basement of the old school building';
      await start(tester, [
        for (var n = 1; n < 10; n++) _saved(n),
        ServerProfile(
          baseUrl: _home.baseUrl,
          authMode: AuthMode.none,
          label: long,
        ),
      ], scale: testTextScales.last);
      await openSwitcher(tester);
      expect(byLogId('drawer.server_select'), findsNWidgets(10));
      await tester.scrollUntilVisible(
        byLogId('drawer.manage_servers'),
        300,
        scrollable: find
            .descendant(
              of: find.byType(Drawer),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      expect(tester.takeException(), isNull);
      await tap(tester, byLogId('drawer.manage_servers'));
      expect(path(), '/settings/servers');
      expect(byLogId('servers.server_open'), findsNWidgets(10));
      expect(tester.takeException(), isNull);
      await end(tester);
    });
  });

  group('after a switch', () {
    testWidgets('what was kept of the server left is asked anew, never shown', (
      tester,
    ) async {
      final silent = Completer<Map<String, dynamic>>();
      await start(
        tester,
        [_work, _home],
        extra: [
          serverSettingsRepositoryProvider.overrideWith(
            (ref) => _Settings(
              ref.watch(serverProfileProvider)?.label == 'Home'
                  ? Future.value({'currency': 'PLN'})
                  : silent.future,
            ),
          ),
        ],
      );
      expect(container.read(serverSettingsProvider).value, {'currency': 'PLN'});
      final seen = <Object?>[];
      var left = false;
      await openSwitcher(tester);
      await tester.tap(row('drawer.server_select', 'Work'));
      for (var i = 0; i < 40; i++) {
        await tester.pump(const Duration(milliseconds: 50));
        final now = find.byType(DashboardScreen).evaluate().isNotEmpty;
        if (path() == '/switching') left = true;
        if (left && now && path() == '/') {
          seen.add(container.read(serverSettingsProvider).value);
        }
      }
      expect(selected(), 'Work');
      expect(seen, isNotEmpty);
      expect(seen.toSet(), {null});

      silent.complete({'currency': 'EUR'});
      await settle(tester);
      expect(container.read(serverSettingsProvider).value, {'currency': 'EUR'});
      await end(tester);
    });

    testWidgets('a page and a sheet of the old server are gone, and so is a '
        'snack that could undo', (tester) async {
      await start(tester, [_work, _home]);
      await openDrawer(tester);
      await tap(tester, byLogId('drawer.servers'));
      await tap(tester, byLogId('servers.server_open').first);
      expect(find.byType(ServerScreen), findsOneWidget);
      await tap(tester, byLogId('server.address_default'));
      expect(byLogId('server.address_save'), findsOneWidget);
      var undone = false;
      ScaffoldMessenger.of(tester.element(find.byType(ServerScreen))).snack(
        'Deleted',
        duration: const Duration(minutes: 1),
        action: SnackBarAction(label: 'Undo', onPressed: () => undone = true),
      );
      await settle(tester);

      final work = container.read(serversProvider).last.id;
      unawaited(openServer!(work));
      await settle(tester);

      expect(selected(), 'Work');
      expect(byLogId('server.address_save'), findsNothing);
      expect(find.byType(ServerScreen), findsNothing);
      expect(find.byType(ServersScreen), findsNothing);
      expect(find.text('Undo'), findsNothing);
      expect(undone, isFalse);
      expect(said(pl.serverNowOn('Work')), findsOneWidget);
      await end(tester);
    });

    testWidgets('a tap on a home-screen widget reaches the printers of the '
        'server moved to', (tester) async {
      await start(tester, [_work, _home]);
      void tapWidget() => showPrinters(
        container.read(routerProvider),
        keys: container.read(appNavigatorKeysProvider),
      );
      unawaited(
        container
            .read(serverProfileProvider.notifier)
            .select(container.read(serversProvider).last.id),
      );
      // One more in the middle of the move.
      await tester.pump();
      await tester.pump();
      tapWidget();
      await settle(tester);
      expect(selected(), 'Work');
      expect(path(), '/');
      expect(said(pl.serverNowOn('Work')), findsOneWidget);

      final tab = container.read(appNavigatorKeysProvider).branches.first;
      unawaited(
        tab.currentState!.push(
          MaterialPageRoute<void>(builder: (_) => const Text('cover')),
        ),
      );
      await settle(tester);
      expect(find.text('cover'), findsOneWidget);
      tapWidget();
      await settle(tester);
      expect(find.text('cover'), findsNothing);
      expect(path(), '/');
      expect(tester.takeException(), isNull);
      await end(tester);
    });
  });

  group('the settings', () {
    for (final scale in [1.0, ...testTextScales]) {
      testWidgets('the drawer leads straight to the page of the one server, '
          'text $scale', (tester) async {
        await start(tester, [_home], scale: scale);
        await openDrawer(tester);
        expect(row('drawer.servers', pl.serverPageTitle), findsOneWidget);
        await tap(tester, byLogId('drawer.servers'));
        expect(byLogId('servers.server_open'), findsNothing);
        expect(byLogId('server.address_default'), findsOneWidget);
        expect(byLogId('server.sign_out_remove'), findsOneWidget);
        expect(byLogId('server.name'), findsNothing);
        expect(tester.takeException(), isNull);

        await tap(tester, byLogId('server.add_server'));
        expect(find.byType(SetupScreen), findsOneWidget);
        await end(tester);
      });

      testWidgets('with several it leads to the list, text $scale', (
        tester,
      ) async {
        await start(tester, [_work, _home], scale: scale);
        await openDrawer(tester);
        await tap(tester, byLogId('drawer.servers'));
        expect(byLogId('servers.server_open'), findsNWidgets(2));
        expect(byLogId('server.address_default'), findsNothing);
        expect(tester.takeException(), isNull);
        await end(tester);
      });
    }

    testWidgets(
      'with the other one removed, the page of the one left is there',
      (tester) async {
        await start(tester, [_work, _home]);
        unawaited(container.read(routerProvider).push('/settings/servers'));
        await settle(tester);
        await tap(tester, row('servers.server_open', 'Work'));
        await tap(tester, byLogId('server.sign_out_remove'));
        await tap(tester, byLogId('server.remove_confirm.confirm'));
        expect(selected(), 'Home');
        expect(byLogId('servers.server_open'), findsNothing);
        expect(find.text(_home.baseUrl), findsOneWidget);
        await end(tester);
      },
    );

    testWidgets('the tour shows no way to sign out of its demo', (
      tester,
    ) async {
      await start(
        tester,
        [_home],
        extra: [tourBeaconProvider.overrideWithValue(TourBeacon((_) {}))],
      );
      await openDrawer(tester);
      expect(byLogId('drawer.app_settings'), findsOneWidget);
      expect(byLogId('drawer.servers'), findsNothing);
      await end(tester);
    });

    for (final scale in testTextScales) {
      testWidgets('the alerts of one server are switched off alone, and the '
          'list shows it (text x$scale)', (tester) async {
        await start(tester, [_saved(1, label: 'Attic'), _home], scale: scale);
        final attic = settings.loadServers().last.id;
        unawaited(container.read(routerProvider).push('/settings/servers'));
        await settle(tester);
        expect(find.byIcon(Icons.notifications_off_outlined), findsNothing);

        await tap(tester, row('servers.server_open', 'Attic'));
        await tap(tester, byLogId('server.alerts'));
        expect(settings.loadAlertsMuted(attic), isTrue);
        expect(settings.loadAlertsMuted(settings.loadProfile()!.id), isFalse);
        expect(tester.takeException(), isNull);

        container.read(routerProvider).pop();
        await settle(tester);
        expect(find.byIcon(Icons.notifications_off_outlined), findsOneWidget);

        await tap(tester, row('servers.server_open', 'Attic'));
        await tap(tester, byLogId('server.alerts'));
        expect(settings.loadAlertsMuted(attic), isFalse);
        await end(tester);
      });
    }

    testWidgets('removing another server keeps the one in use', (tester) async {
      await start(tester, [_saved(1, label: 'Attic'), _work, _home]);
      unawaited(container.read(routerProvider).push('/settings/servers'));
      await settle(tester);
      await tap(tester, row('servers.server_open', 'Attic'));
      await tap(tester, byLogId('server.sign_out_remove'));
      await tap(tester, byLogId('server.remove_confirm.confirm'));
      expect(find.byType(ServerScreen), findsNothing);
      expect(find.byType(ServersScreen), findsOneWidget);
      expect(find.text('Attic'), findsNothing);
      expect(selected(), 'Home');
      expect(container.read(serversProvider), hasLength(2));
      await end(tester);
    });

    testWidgets('removing the one in use says which is next, and the last '
        'removal opens the setup', (tester) async {
      await start(tester, [_work, _home]);
      Future<void> remove() async {
        await tap(tester, byLogId('server.sign_out_remove'));
        await tap(tester, byLogId('server.remove_confirm.confirm'));
      }

      unawaited(container.read(routerProvider).push('/settings/servers'));
      await settle(tester);
      await tap(tester, row('servers.server_open', 'Home'));
      await remove();
      expect(selected(), 'Work');
      expect(path(), '/');
      // One is left: nothing to tell apart any more, but the move is told.
      expect(said(pl.serverNowOn('Work')), findsOneWidget);

      unawaited(container.read(routerProvider).push('/settings/servers'));
      await settle(tester);
      await remove();
      expect(container.read(serversProvider), isEmpty);
      expect(path(), '/setup');
      expect(find.text(pl.connectToServer), findsOneWidget);
      expect(byLogId('setup.server_select'), findsNothing);
      await end(tester);
    });
  });

  group('adding', () {
    Finder field() => find.descendant(
      of: byLogId('setup.server_url'),
      matching: find.byType(EditableText),
    );

    Future<void> openAdd(WidgetTester tester) async {
      await openSwitcher(tester);
      await tap(tester, byLogId('drawer.add_server'));
    }

    testWidgets(
      'opens an empty form with a way back that leaves all as it was',
      (tester) async {
        await start(tester, [_work, _home]);
        final before = prefs.getKeys();
        await openAdd(tester);
        expect(find.text(serverPl.serverAddServer), findsOneWidget);
        expect(tester.widget<EditableText>(field()).controller.text, '');
        expect(byLogId('setup.server_select'), findsNothing);
        expect(container.read(addingServerProvider), isTrue);
        await tester.enterText(field(), 'demo');
        await tester.pump();

        await tester.binding.handlePopRoute();
        await settle(tester);
        expect(find.byType(SetupScreen), findsNothing);
        expect(container.read(addingServerProvider), isFalse);
        expect(selected(), 'Home');
        expect(container.read(serversProvider), hasLength(2));
        expect(prefs.getKeys(), before);

        await openAdd(tester);
        expect(tester.widget<EditableText>(field()).controller.text, '');
        await end(tester);
      },
    );

    testWidgets('two taps open one form', (tester) async {
      await start(tester, [_work, _home]);
      // Both before the form is there, as when two taps come in one frame.
      final context = tester.element(find.byType(DashboardScreen));
      unawaited(openAddServer(context));
      unawaited(openAddServer(context));
      await settle(tester);
      expect(find.byType(SetupScreen), findsOneWidget);
      await tester.binding.handlePopRoute();
      await settle(tester);
      expect(find.byType(SetupScreen), findsNothing);
      await end(tester);
    });

    testWidgets('the server signed in to is the one in use, with no tour', (
      tester,
    ) async {
      await start(tester, [_home]);
      unawaited(container.read(routerProvider).push('/settings/servers'));
      await settle(tester);
      await tap(tester, byLogId('server.add_server'));
      await tap(tester, byLogId('setup.demo'));
      await tap(tester, byLogId('setup.demo_printbuddy'));
      await tap(tester, byLogId('setup.connect_login'));
      expect(find.byType(SetupScreen), findsNothing);
      expect(path(), '/');
      expect(container.read(serverProfileProvider)!.baseUrl, _work.baseUrl);
      expect(container.read(serversProvider), hasLength(2));
      expect(container.read(addingServerProvider), isFalse);
      expect(said(pl.serverNowOn('Demo (Printbuddy)')), findsOneWidget);
      expect(find.byType(TourScreen), findsNothing);
      await end(tester);
    });

    for (final (name, typed, now) in [
      ('another saved one', 'printers1.example.com', 'Attic'),
      ('the one in use', 'demo', 'Home'),
    ]) {
      testWidgets('the address of $name is recognised and only opened', (
        tester,
      ) async {
        await start(tester, [_saved(1, label: 'Attic'), _home]);
        await openAdd(tester);
        await tester.enterText(
          field(),
          typed == 'demo' ? typed : 'https://$typed/',
        );
        await tap(tester, byLogId('setup.test_connection'));
        expect(find.text(pl.serverAlreadyAdded), findsOneWidget);
        expect(byLogId('setup.connect_login'), findsNothing);

        await tap(tester, byLogId('setup.already_added'));
        expect(selected(), now);
        expect(find.byType(SetupScreen), findsNothing);
        expect(container.read(serversProvider), hasLength(2));
        expect(container.read(addingServerProvider), isFalse);
        await end(tester);
      });
    }

    testWidgets(
      'the one in use losing its sign-in gives it up, and the form is '
      'for that one',
      (tester) async {
        await start(tester, [_work, _home]);
        await openAdd(tester);
        await tester.enterText(field(), 'https://new.example.com');
        await settings.saveSignInRequired(true);
        for (final state in const [
          AppLifecycleState.inactive,
          AppLifecycleState.hidden,
          AppLifecycleState.paused,
          AppLifecycleState.hidden,
          AppLifecycleState.inactive,
          AppLifecycleState.resumed,
        ]) {
          tester.binding.handleAppLifecycleStateChanged(state);
        }
        await settle(tester);
        await tap(tester, byLogId('sign_in_required.confirm'));
        expect(path(), '/setup');
        expect(find.byType(SetupScreen), findsOneWidget);
        expect(find.text(pl.connectToServer), findsOneWidget);
        expect(
          tester.widget<EditableText>(field()).controller.text,
          _home.baseUrl,
        );
        expect(container.read(addingServerProvider), isFalse);
        await end(tester);
      },
    );

    testWidgets('a switch from outside gives it up', (tester) async {
      await start(tester, [_work, _home]);
      await openAdd(tester);
      unawaited(openServer!(container.read(serversProvider).last.id));
      await settle(tester);
      expect(selected(), 'Work');
      expect(find.byType(SetupScreen), findsNothing);
      expect(container.read(addingServerProvider), isFalse);
      await end(tester);
    });
  });

  testWidgets('a sign-in that ended is renewed in place, with a way to the '
      'others', (tester) async {
    await start(tester, [_work, _home]);
    container.read(routerProvider).go('/setup');
    await settle(tester);
    expect(find.text(pl.connectToServer), findsOneWidget);
    expect(container.read(addingServerProvider), isFalse);
    await tap(tester, byLogId('setup.test_connection'));
    expect(find.text(pl.serverAlreadyAdded), findsNothing);
    expect(byLogId('setup.auth_mode'), findsOneWidget);

    expect(row('setup.server_select', 'Home'), findsNothing);
    await tap(tester, row('setup.server_select', 'Work'));
    expect(selected(), 'Work');
    expect(path(), '/');
    await end(tester);
  });
}
