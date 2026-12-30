import 'dart:async';

import 'package:bambuddy_mobile/features/controller/controller_picker.dart';
import 'package:bambuddy_mobile/features/makerworld/makerworld_browser.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

void main() {
  GoRouter router() => GoRouter(
    routes: [
      GoRoute(path: '/', builder: (_, _) => const Text('home')),
      GoRoute(path: '/setup', builder: (_, _) => const Text('setup')),
      GoRoute(path: '/model-sources', builder: (_, _) => const Text('sources')),
      GoRoute(
        path: controllerPath(0).replaceAll('0', ':id'),
        builder: (_, state) => Text('printer ${state.pathParameters['id']}'),
      ),
    ],
  );

  Future<GoRouter> pump(WidgetTester tester) async {
    final r = router();
    addTearDown(r.dispose);
    await tester.pumpWidget(
      WidgetsApp.router(routerConfig: r, color: const Color(0xFF000000)),
    );
    return r;
  }

  testWidgets('the same tap heard twice opens one, and Back leaves it', (
    tester,
  ) async {
    final r = await pump(tester);
    showController(r, 3);
    await tester.pumpAndSettle();
    showController(r, 3);
    await tester.pumpAndSettle();
    expect(find.text('printer 3'), findsOneWidget);
    r.pop();
    await tester.pumpAndSettle();
    expect(find.text('home'), findsOneWidget);
    expect(r.canPop(), isFalse);
  });

  testWidgets('a dialog over the open printer goes with it', (tester) async {
    final r = await pump(tester);
    showController(r, 3);
    await tester.pumpAndSettle();
    unawaited(
      r.routerDelegate.navigatorKey.currentState!.push(
        PageRouteBuilder<void>(
          opaque: false,
          pageBuilder: (_, _, _) => const Text('dialog of 3'),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('dialog of 3'), findsOneWidget);
    showController(r, 4);
    await tester.pumpAndSettle();
    expect(find.text('dialog of 3'), findsNothing);
    expect(find.text('printer 4'), findsOneWidget);
  });

  testWidgets('while the user signs in nothing opens over it', (tester) async {
    final r = await pump(tester);
    r.go('/setup');
    await tester.pumpAndSettle();
    showController(r, 3);
    showModelSources(r);
    await tester.pumpAndSettle();
    expect(find.text('setup'), findsOneWidget);
  });

  testWidgets('another printer takes the place of the open one', (
    tester,
  ) async {
    final r = await pump(tester);
    showController(r, 3);
    await tester.pumpAndSettle();
    showController(r, 4);
    await tester.pumpAndSettle();
    expect(find.text('printer 4'), findsOneWidget);
    r.pop();
    await tester.pumpAndSettle();
    expect(find.text('home'), findsOneWidget);
  });
}
