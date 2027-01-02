import 'dart:async';

import 'package:bambuddy_mobile/router.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// A tap on a home-screen widget lands on the printers screen, whatever the user
/// left open in the app.
void main() {
  late AppNavigatorKeys keys;

  Future<GoRouter> pump(WidgetTester tester) async {
    keys = newNavigatorKeys();
    final router = GoRouter(
      navigatorKey: keys.root,
      routes: [
        GoRoute(path: '/setup', builder: (_, _) => const Text('setup')),
        GoRoute(path: '/controller', builder: (_, _) => const Text('one')),
        StatefulShellRoute.indexedStack(
          builder: (_, _, shell) => shell,
          branches: [
            for (final (i, (path, name)) in const [
              ('/', 'printers'),
              ('/queue', 'queue'),
            ].indexed)
              StatefulShellBranch(
                navigatorKey: keys.branches[i],
                routes: [
                  GoRoute(
                    path: path,
                    builder: (_, _) => Scaffold(
                      drawer: const Drawer(child: Text('drawer')),
                      body: Text(name),
                    ),
                  ),
                ],
              ),
          ],
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pumpAndSettle();
    return router;
  }

  Future<void> cover(
    WidgetTester tester,
    GlobalKey<NavigatorState> navigator,
  ) async {
    unawaited(
      navigator.currentState!.push(
        MaterialPageRoute<void>(builder: (_) => const Text('cover')),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('cover'), findsOneWidget);
  }

  Future<void> tapTwice(WidgetTester tester, GoRouter router) async {
    // A cold start hears of the same tap twice.
    showPrinters(router, keys: keys);
    showPrinters(router, keys: keys);
    await tester.pumpAndSettle();
  }

  void expectOnlyPrinters(GoRouter router) {
    expect(find.text('printers'), findsOneWidget);
    for (final other in ['one', 'queue', 'cover']) {
      expect(find.text(other), findsNothing);
    }
    expect(router.canPop(), isFalse);
  }

  testWidgets('from the printers screen itself', (tester) async {
    final router = await pump(tester);
    await tapTwice(tester, router);
    expectOnlyPrinters(router);
  });

  testWidgets('from another tab', (tester) async {
    final router = await pump(tester);
    router.go('/queue');
    await tester.pumpAndSettle();
    await tapTwice(tester, router);
    expectOnlyPrinters(router);
  });

  testWidgets('from an open controller', (tester) async {
    final router = await pump(tester);
    unawaited(router.push('/controller'));
    await tester.pumpAndSettle();
    await tapTwice(tester, router);
    expectOnlyPrinters(router);
  });

  testWidgets('from a page pushed over the tabs', (tester) async {
    final router = await pump(tester);
    router.go('/queue');
    await tester.pumpAndSettle();
    await cover(tester, keys.root);
    await tapTwice(tester, router);
    expectOnlyPrinters(router);
  });

  testWidgets('from a page pushed on the printers tab', (tester) async {
    final router = await pump(tester);
    await cover(tester, keys.branches.first);
    await tapTwice(tester, router);
    expectOnlyPrinters(router);
  });

  for (final overTabs in [true, false]) {
    final where = overTabs ? 'over the tabs' : 'on the printers tab';
    testWidgets('from a dialog and a sheet $where', (tester) async {
      final router = await pump(tester);
      final navigator = overTabs ? keys.root : keys.branches.first;
      final context = navigator.currentContext!;
      unawaited(
        showDialog<void>(
          context: context,
          useRootNavigator: overTabs,
          builder: (_) => const Text('cover'),
        ),
      );
      unawaited(
        showModalBottomSheet<void>(
          context: context,
          useRootNavigator: overTabs,
          builder: (_) => const Text('cover'),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('cover'), findsNWidgets(2));
      await tapTwice(tester, router);
      expectOnlyPrinters(router);
    });
  }

  testWidgets('from its open drawer', (tester) async {
    final router = await pump(tester);
    tester.state<ScaffoldState>(find.byType(Scaffold)).openDrawer();
    await tester.pumpAndSettle();
    expect(find.text('drawer'), findsOneWidget);
    await tapTwice(tester, router);
    expect(find.text('drawer'), findsNothing);
    expectOnlyPrinters(router);
  });

  for (final (what, barrier, canPop) in const [
    ('with no way out but its button', false, true),
    ('that refuses to close while it works', true, false),
  ]) {
    testWidgets('but a window $what stays', (tester) async {
      final router = await pump(tester);
      router.go('/queue');
      await tester.pumpAndSettle();
      unawaited(
        showDialog<void>(
          context: keys.root.currentContext!,
          barrierDismissible: barrier,
          builder: (_) => PopScope(canPop: canPop, child: const Text('held')),
        ),
      );
      await tester.pumpAndSettle();
      await tapTwice(tester, router);
      expect(find.text('held'), findsOneWidget);
      expect(find.text('queue'), findsOneWidget);
    });
  }

  testWidgets('what lies over a window that stays is closed', (tester) async {
    final router = await pump(tester);
    unawaited(
      showDialog<void>(
        context: keys.root.currentContext!,
        barrierDismissible: false,
        builder: (_) => const Text('held'),
      ),
    );
    await tester.pumpAndSettle();
    await cover(tester, keys.root);
    await tapTwice(tester, router);
    expect(find.text('cover'), findsNothing);
    expect(find.text('held'), findsOneWidget);
  });

  testWidgets('a busy sheet on the printers tab does not hold another tab', (
    tester,
  ) async {
    final router = await pump(tester);
    unawaited(
      showDialog<void>(
        context: keys.branches.first.currentContext!,
        useRootNavigator: false,
        builder: (_) => const PopScope(canPop: false, child: Text('busy')),
      ),
    );
    await tester.pumpAndSettle();
    router.go('/queue');
    await tester.pumpAndSettle();
    await tapTwice(tester, router);
    expect(find.text('queue'), findsNothing);
    expect(find.text('busy'), findsOneWidget);
  });

  testWidgets('but not while the user signs in', (tester) async {
    final router = await pump(tester);
    router.go('/setup');
    await tester.pumpAndSettle();
    await tapTwice(tester, router);
    expect(find.text('setup'), findsOneWidget);
  });
}
