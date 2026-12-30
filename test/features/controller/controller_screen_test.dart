import 'package:bambuddy_mobile/core/models/printer.dart';
import 'package:bambuddy_mobile/core/models/printer_status.dart';
import 'package:bambuddy_mobile/data/printers_repository.dart';
import 'package:bambuddy_mobile/features/controller/controller_heat.dart';
import 'package:bambuddy_mobile/features/controller/controller_overview.dart';
import 'package:bambuddy_mobile/features/controller/controller_picker.dart';
import 'package:bambuddy_mobile/features/controller/controller_settings.dart';
import 'package:bambuddy_mobile/features/controller/controller_rail.dart';
import 'package:bambuddy_mobile/features/controller/controller_screen.dart';
import 'package:bambuddy_mobile/features/dashboard/providers.dart';
import 'package:bambuddy_mobile/providers.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../helpers.dart';

/// A landscape phone.
const _phone = Size(844, 390);

PrinterWithStatus _printer(
  int id,
  String name, {
  String? model,
  bool connected = true,
  String state = 'IDLE',
}) => PrinterWithStatus(
  printer: Printer(id: id, name: name, model: model),
  status: PrinterStatus(id: id, connected: connected, state: state),
);

/// The panel itself: its widget also spans the clear room beside and under it.
final _panelSurface = find
    .descendant(
      of: find.byType(ControllerRailPanel),
      matching: find.byType(Material),
    )
    .first;

void main() {
  /// Every `keepScreenOn` the screen asked for, in order.
  late List<bool> awake;
  late List<Object?> orientations;
  late List<Object?> uiModes;
  late List<Object?> overlays;
  late GoRouter router;

  Future<void> pumpController(
    WidgetTester tester, {
    List<PrinterWithStatus>? printers,
    Map<String, Object> prefs = const {},
  }) async {
    useLogicalWindow(tester, _phone);
    awake = [];
    orientations = [];
    uiModes = [];
    overlays = [];
    mockImmersiveChannels(
      tester,
      onWindow: (call) => awake.add((call.arguments as Map)['on'] as bool),
      onPlatform: (call) {
        if (call.method == 'SystemChrome.setPreferredOrientations') {
          orientations.add(call.arguments);
        } else if (call.method == 'SystemChrome.setEnabledSystemUIMode') {
          uiModes.add(call.arguments);
        } else if (call.method == 'SystemChrome.setEnabledSystemUIOverlays') {
          overlays.add(call.arguments);
        }
      },
    );

    SharedPreferences.setMockInitialValues(prefs);
    final sp = await SharedPreferences.getInstance();
    router = GoRouter(
      routes: [
        GoRoute(
          path: '/',
          builder: (context, _) => Scaffold(
            body: Consumer(
              builder: (context, ref, _) => TextButton(
                onPressed: () => openController(context, ref),
                child: const Text('OPEN'),
              ),
            ),
          ),
        ),
        GoRoute(
          path: '/controller/:id',
          builder: (_, state) => ControllerScreen(
            printerId: int.tryParse(state.pathParameters['id']!) ?? -1,
          ),
        ),
      ],
    );
    await tester.pumpWidget(
      ProviderScope(
        retry: neverRetry,
        overrides: [
          sharedPreferencesProvider.overrideWithValue(sp),
          fixedDashboardOverride(
            DashboardState(
              printers: printers ?? [_printer(1, 'X1C Warsztat', model: 'X1C')],
            ),
          ),
          inertStatusesOverride,
          ...inertDashboardPollOverrides,
        ],
        child: plRouterApp(router),
      ),
    );
  }

  Future<void> open(WidgetTester tester) async {
    await tester.tap(find.text('OPEN'));
    await settle(tester);
  }

  /// The rail's arrow: the panel with the printer, its state and the way out.
  Future<void> openPanel(WidgetTester tester) async {
    await tester.tap(byLogId('controller.rail_open'));
    await settle(tester);
  }

  testWidgets('with one printer it opens at once, on that printer', (
    tester,
  ) async {
    await pumpController(tester);

    await open(tester);
    expect(find.byType(ControllerScreen), findsOneWidget);
    // The name is in the panel; the rail shows only the way to it.
    expect(find.text('X1C Warsztat'), findsNothing);

    await openPanel(tester);

    expect(find.text('X1C Warsztat'), findsOneWidget);
    expect(find.text('X1C'), findsOneWidget);
    expect(find.text(pl.controllerTabOverview), findsOneWidget);
  });

  group('changing the tab', () {
    /// The rail's panel, then a tab in it; the panel closes with the choice.
    Future<void> chooseTab(WidgetTester tester, String tab) async {
      await openPanel(tester);
      await tester.tap(byLogId('controller.panel_$tab'));
      await tester.pump();
    }

    testWidgets('the old tab fades out and goes, the new one is mounted at '
        'once and fades in', (tester) async {
      await pumpController(tester);
      await open(tester);
      expect(find.byType(ControllerOverview), findsOneWidget);

      await chooseTab(tester, 'heat');
      await tester.pump(const Duration(milliseconds: 20));

      expect(find.byType(ControllerHeat), findsOneWidget, reason: 'mounted');
      expect(find.byType(ControllerOverview), findsOneWidget, reason: 'going');

      await tester.pump(const Duration(milliseconds: 150));
      expect(find.byType(ControllerOverview), findsNothing, reason: 'gone');
      expect(find.byType(ControllerHeat), findsOneWidget);

      await tester.pumpAndSettle();
      expect(find.byType(ControllerHeat), findsOneWidget);
    });

    testWidgets('only the tab on view is mounted once the change is over', (
      tester,
    ) async {
      await pumpController(tester);
      await open(tester);

      await chooseTab(tester, 'heat');
      await tester.pumpAndSettle();
      await chooseTab(tester, 'settings');
      await tester.pumpAndSettle();

      expect(find.byType(ControllerSettings), findsOneWidget);
      expect(find.byType(ControllerHeat), findsNothing);
      expect(find.byType(ControllerOverview), findsNothing);
    });

    testWidgets('another choice in the middle of a change ends on that tab '
        'alone', (tester) async {
      await pumpController(tester);
      await open(tester);

      await chooseTab(tester, 'heat');
      await tester.pump(const Duration(milliseconds: 100));
      await chooseTab(tester, 'settings');
      await tester.pumpAndSettle();

      expect(find.byType(ControllerSettings), findsOneWidget);
      expect(find.byType(ControllerHeat), findsNothing);
      expect(find.byType(ControllerOverview), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('is at once where the system turned animations off', (
      tester,
    ) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      await pumpController(tester);
      await open(tester);

      await chooseTab(tester, 'heat');
      await tester.pump();

      expect(find.byType(ControllerHeat), findsOneWidget);
      expect(find.byType(ControllerOverview), findsNothing);
    });

    testWidgets('a tab that is chosen again is left as it is', (tester) async {
      await pumpController(tester);
      await open(tester);

      await chooseTab(tester, 'overview');

      expect(find.byType(ControllerOverview), findsOneWidget);
      expect(tester.hasRunningAnimations, isFalse);
    });
  });

  testWidgets('a camera cutout at the side does not push the content in', (
    tester,
  ) async {
    await pumpController(tester);
    // A punch-hole on the left of a landscape phone, reported as an inset
    // down the whole edge.
    tester.view.padding = FakeViewPadding(
      left: 64 * tester.view.devicePixelRatio,
    );
    tester.view.viewPadding = FakeViewPadding(
      left: 64 * tester.view.devicePixelRatio,
    );
    addTearDown(tester.view.resetPadding);
    addTearDown(tester.view.resetViewPadding);

    await open(tester);

    expect(tester.getRect(byLogId('controller.rail_open')).left, lessThan(64));
  });

  testWidgets('with one printer its name is not a switcher', (tester) async {
    await pumpController(tester);

    await open(tester);
    await openPanel(tester);

    expect(byLogId('controller.switch_printer'), findsNothing);
    expect(find.byIcon(Icons.expand_more_rounded), findsNothing);
    expect(find.text('X1C Warsztat'), findsOneWidget);
  });

  testWidgets('entering locks landscape, hides the bars, holds the screen on', (
    tester,
  ) async {
    await pumpController(tester);

    await open(tester);

    expect(orientations, [
      ['DeviceOrientation.landscapeLeft', 'DeviceOrientation.landscapeRight'],
    ]);
    expect(uiModes, ['SystemUiMode.immersiveSticky']);
    expect(awake, [true]);
  });

  testWidgets('with the setting off the screen is left to time out', (
    tester,
  ) async {
    await pumpController(
      tester,
      prefs: {'controller_prefs': '{"keep_awake":false}'},
    );

    await open(tester);

    expect(awake, [false]);
  });

  testWidgets(
    'every way out gives the rotation, the bars and the timeout back',
    (tester) async {
      await pumpController(tester);
      await open(tester);
      await openPanel(tester);

      await tester.tap(byLogId('controller.panel_exit'));
      await settle(tester);

      expect(find.text('OPEN'), findsOneWidget);
      expect(orientations.last, <Object?>[]);
      expect(overlays.last, [
        'SystemUiOverlay.top',
        'SystemUiOverlay.bottom',
      ], reason: 'both bars back, the flags the activity starts with');
      expect(awake.last, isFalse);
    },
  );

  testWidgets('shows the live state of its printer', (tester) async {
    await pumpController(
      tester,
      printers: [_printer(1, 'X1C Warsztat', state: 'RUNNING')],
    );

    await open(tester);
    await openPanel(tester);

    expect(find.text('RUNNING'), findsOneWidget);
  });

  testWidgets('the panel fits a long name, every tab and a long state', (
    tester,
  ) async {
    await pumpController(
      tester,
      printers: [
        _printer(
          1,
          'Pracownia X1C numer dwa',
          model: 'X1 Carbon',
          state: 'PREPARE',
        ),
      ],
    );
    tester.view.physicalSize = const Size(740, 320);

    await open(tester);
    await openPanel(tester);

    expect(tester.takeException(), isNull);
    final panel = tester.getRect(_panelSurface);
    final name = tester.getRect(find.textContaining('Pracownia'));
    final state = tester.getRect(find.text('PREPARE'));
    expect(name.right, lessThanOrEqualTo(panel.right));
    expect(state.right, lessThanOrEqualTo(panel.right));
    // Brought into view in case the panel has to scroll, the last tile lies
    // inside it.
    await tester.ensureVisible(byLogId('controller.panel_settings'));
    await tester.pump();
    for (final tab in ControllerTab.values) {
      expect(byLogId('controller.panel_${tab.name}'), findsOneWidget);
    }
    final last = tester.getRect(byLogId('controller.panel_settings'));
    expect(last.bottom, lessThanOrEqualTo(panel.bottom));
  });

  testWidgets('a short name does not narrow the panel', (tester) async {
    await pumpController(
      tester,
      printers: [_printer(1, 'X1C', model: 'X1C', state: 'RUNNING')],
    );

    await open(tester);
    await openPanel(tester);

    // The cap, in a window wider than it; not the width of what the panel says.
    expect(tester.getSize(_panelSurface).width, 600);
  });

  testWidgets('a printer the server no longer has says so, and can be left', (
    tester,
  ) async {
    await pumpController(tester);
    router.push('/controller/99');
    await settle(tester);

    expect(find.text(pl.controllerPrinterGone), findsOneWidget);
    expect(find.text('X1C Warsztat'), findsNothing);

    await tester.tap(byLogId('controller.exit'));
    await settle(tester);

    expect(find.text('OPEN'), findsOneWidget);
  });

  testWidgets('an id that is not a number opens no printer at all', (
    tester,
  ) async {
    await pumpController(tester);
    router.push('/controller/first');
    await settle(tester);

    expect(find.text(pl.controllerPrinterGone), findsOneWidget);
  });

  group('with several printers', () {
    final farm = [
      _printer(1, 'X1C Warsztat', model: 'X1C'),
      _printer(2, 'P1S Biuro', model: 'P1S', state: 'RUNNING'),
      _printer(3, 'A1 mini', connected: false),
    ];

    testWidgets('asks which one first, and lists them all', (tester) async {
      await pumpController(tester, printers: farm);

      await tester.tap(find.text('OPEN'));
      await settle(tester);

      expect(find.byType(ControllerScreen), findsNothing);
      expect(byLogId('controller.pick_printer'), findsNWidgets(3));
    });

    testWidgets('opens the one that was picked', (tester) async {
      await pumpController(tester, printers: farm);
      await tester.tap(find.text('OPEN'));
      await settle(tester);

      await tester.tap(find.text('P1S Biuro'));
      await settle(tester);
      await openPanel(tester);

      expect(find.byType(ControllerScreen), findsOneWidget);
      expect(find.text('P1S'), findsOneWidget, reason: 'its model');
      expect(find.text('X1C Warsztat'), findsNothing);
    });

    testWidgets('a printer that does not answer cannot be picked', (
      tester,
    ) async {
      await pumpController(tester, printers: farm);
      await tester.tap(find.text('OPEN'));
      await settle(tester);

      await tester.tap(find.text('A1 mini'));
      await settle(tester);

      expect(find.byType(ControllerScreen), findsNothing);
      expect(byLogId('controller.pick_printer'), findsNWidgets(3));
    });

    testWidgets('switching printers keeps the bars hidden and the screen on', (
      tester,
    ) async {
      await pumpController(tester, printers: farm);
      await tester.tap(find.text('OPEN'));
      await settle(tester);
      await tester.tap(find.text('X1C Warsztat'));
      await settle(tester);

      await openPanel(tester);
      await tester.tap(byLogId('controller.switch_printer'));
      await settle(tester);
      await tester.tap(find.text('P1S Biuro'));
      await settle(tester);

      expect(uiModes.last, 'SystemUiMode.immersiveSticky');
      expect(overlays, isEmpty, reason: 'the bars were never given back');
      expect(orientations.last, [
        'DeviceOrientation.landscapeLeft',
        'DeviceOrientation.landscapeRight',
      ]);
      expect(awake.last, isTrue);

      await openPanel(tester);
      await tester.tap(byLogId('controller.panel_exit'));
      await settle(tester);

      expect(overlays, hasLength(1), reason: 'leaving gives them back');
      expect(orientations.last, <Object?>[]);
      expect(awake.last, isFalse);
    });

    testWidgets('switching printers swaps the screen instead of stacking', (
      tester,
    ) async {
      await pumpController(tester, printers: farm);
      await tester.tap(find.text('OPEN'));
      await settle(tester);
      await tester.tap(find.text('X1C Warsztat'));
      await settle(tester);

      await openPanel(tester);
      await tester.tap(byLogId('controller.switch_printer'));
      await settle(tester);
      await tester.tap(find.text('P1S Biuro'));
      await settle(tester);
      await openPanel(tester);

      expect(find.text('P1S'), findsOneWidget);

      await tester.tap(byLogId('controller.panel_exit'));
      await settle(tester);

      expect(
        find.text('OPEN'),
        findsOneWidget,
        reason: 'one Back reaches home',
      );
    });
  });
}
