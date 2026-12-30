import 'package:bambuddy_mobile/core/models/printer.dart';
import 'package:bambuddy_mobile/core/models/queue_item.dart';
import 'package:bambuddy_mobile/core/theme/dash_theme.dart';
import 'package:bambuddy_mobile/features/queue/queue_providers.dart';
import 'package:bambuddy_mobile/features/shell/root_scaffold.dart';
import 'package:bambuddy_mobile/providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers.dart';
import '../queue/queue_fakes.dart';

/// What the bottom navigation does when something about it changes: the screen
/// changes by fade through, the tab tapped changes colour and glyph over a
/// tint, the count on a tab pops in and out, and none of it where the system
/// turned animations off.
class _Screen extends StatefulWidget {
  const _Screen(this.name);

  final String name;

  @override
  State<_Screen> createState() => _ScreenState();
}

class _ScreenState extends State<_Screen> {
  int taps = 0;

  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: () => setState(() => taps++),
    child: Center(child: Text('${widget.name} $taps')),
  );
}

QueueItem _item(int id) => QueueItem.fromJson({
  'id': id,
  'position': id,
  'status': 'pending',
  'archive_name': 'Part $id',
});

void main() {
  late GoRouter router;

  Future<FakeQueue> openShell(
    WidgetTester tester, {
    List<QueueItem> queued = const [],
    bool reduceMotion = false,
  }) async {
    usePhoneWindow(tester);
    final queue = FakeQueue(queued);
    router = GoRouter(
      routes: [
        StatefulShellRoute(
          navigatorContainerBuilder: shellTabContainer,
          builder: (_, _, shell) => RootScaffold(navigationShell: shell),
          branches: [
            for (final (i, path) in ['/', '/queue', '/archive'].indexed)
              StatefulShellBranch(
                routes: [
                  GoRoute(path: path, builder: (_, _) => _Screen('Tab $i')),
                ],
              ),
          ],
        ),
      ],
    );
    await tester.pumpWidget(
      ProviderScope(
        retry: neverRetry,
        overrides: layerOverrides([
          inertQueueOrder,
          queueProvider.overrideWith(() => queue),
          noServerProfileOverride,
          printerListProvider.overrideWith((ref) async => const <Printer>[]),
          inertStatusesOverride,
        ], const []),
        child: plRouterApp(
          router,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(disableAnimations: reduceMotion),
            child: child!,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return queue;
  }

  Finder label(String text) =>
      find.descendant(of: find.byType(RootScaffold), matching: find.text(text));

  Color labelColour(WidgetTester tester) =>
      tester.widget<Text>(label(pl.navQueue)).style!.color!;

  group('the screen', () {
    double opacityOf(WidgetTester tester, String text) => tester
        .widget<Opacity>(
          find
              .ancestor(of: find.text(text), matching: find.byType(Opacity))
              .first,
        )
        .opacity;

    testWidgets('fades through: the old one goes first, then the new one', (
      tester,
    ) async {
      await openShell(tester);
      expect(find.text('Tab 0 0'), findsOneWidget);

      await tester.tap(byLogId('nav.queue'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 45));
      expect(
        opacityOf(tester, 'Tab 0 0'),
        closeTo(0.5, 0.1),
        reason: 'going out',
      );
      expect(opacityOf(tester, 'Tab 1 0'), 0, reason: 'not yet in');

      await tester.pump(const Duration(milliseconds: 105));
      expect(find.text('Tab 0 0'), findsOneWidget);
      expect(opacityOf(tester, 'Tab 0 0'), 0, reason: 'gone before it arrives');
      expect(opacityOf(tester, 'Tab 1 0'), inExclusiveRange(0, 1));

      await tester.pumpAndSettle();
      expect(find.text('Tab 0 0'), findsNothing);
      expect(find.text('Tab 1 0'), findsOneWidget);
    });

    testWidgets('the tab left keeps what the user did on it', (tester) async {
      await openShell(tester);
      await tester.tap(find.text('Tab 0 0'));
      await tester.pump();
      expect(find.text('Tab 0 1'), findsOneWidget);

      await tester.tap(byLogId('nav.queue'));
      await tester.pumpAndSettle();
      await tester.tap(byLogId('nav.dashboard'));
      await tester.pumpAndSettle();

      expect(find.text('Tab 0 1'), findsOneWidget);
    });

    testWidgets('is at once where animations are off', (tester) async {
      await openShell(tester, reduceMotion: true);

      await tester.tap(byLogId('nav.queue'));
      await tester.pump();
      await tester.pump();

      expect(find.text('Tab 0 0'), findsNothing);
      expect(find.text('Tab 1 0'), findsOneWidget);
    });
  });

  group('the tab tapped', () {
    testWidgets('changes colour over a tint and lands on the green', (
      tester,
    ) async {
      await openShell(tester);
      final t = DashTokens.of(tester.element(find.byType(RootScaffold)));
      expect(labelColour(tester), t.textTertiary);

      await tester.tap(byLogId('nav.queue'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 150));
      final mid = labelColour(tester);
      expect(mid, isNot(t.textTertiary));
      expect(mid, isNot(t.accentGreenInk));

      await tester.pumpAndSettle();
      expect(labelColour(tester), t.accentGreenInk);
    });

    testWidgets('swaps the outlined glyph for the filled one by a fade', (
      tester,
    ) async {
      await openShell(tester);
      expect(find.byIcon(Icons.list_outlined), findsOneWidget);

      await tester.tap(byLogId('nav.queue'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.byIcon(Icons.list_outlined), findsOneWidget);
      expect(find.byIcon(Icons.list), findsOneWidget);

      await tester.pumpAndSettle();
      expect(find.byIcon(Icons.list_outlined), findsNothing);
      expect(find.byIcon(Icons.list), findsOneWidget);
    });

    testWidgets('a glyph with no filled twin is not faded against itself', (
      tester,
    ) async {
      await openShell(tester);
      await tester.tap(byLogId('nav.queue'));
      await tester.pumpAndSettle();

      await tester.tap(byLogId('nav.dashboard'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      expect(
        find.descendant(
          of: byLogId('nav.dashboard'),
          matching: find.byType(SvgPicture),
        ),
        findsOneWidget,
        reason: 'two copies at half strength would dim to 75 %',
      );
      await tester.pumpAndSettle();
    });

    testWidgets('changes at once where animations are off', (tester) async {
      await openShell(tester, reduceMotion: true);
      final t = DashTokens.of(tester.element(find.byType(RootScaffold)));

      await tester.tap(byLogId('nav.queue'));
      await tester.pump();
      await tester.pump();

      expect(labelColour(tester), t.accentGreenInk);
      expect(find.byIcon(Icons.list_outlined), findsNothing);
    });
  });

  group('the count on the Queue tab', () {
    Finder badge() => find.descendant(
      of: byLogId('nav.queue'),
      matching: find.byType(ScaleTransition),
    );

    double scale(WidgetTester tester) =>
        tester.widget<ScaleTransition>(badge()).scale.value;

    testWidgets('a count on the first frame is simply there', (tester) async {
      await openShell(tester, queued: [_item(1), _item(2)]);

      expect(badge(), findsOneWidget);
      expect(scale(tester), 1);
    });

    testWidgets('pops in when the first job is queued, and out with the last', (
      tester,
    ) async {
      final queue = await openShell(tester);
      expect(badge(), findsNothing);

      queue.replace([_item(1)]);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(scale(tester), inExclusiveRange(0, 1));
      await tester.pumpAndSettle();
      expect(scale(tester), 1);

      queue.replace(const []);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(scale(tester), inExclusiveRange(0, 1), reason: 'on its way out');
      expect(
        find.descendant(of: badge(), matching: find.textContaining('1')),
        findsOneWidget,
        reason: 'the last count stays while it leaves',
      );
      await tester.pumpAndSettle();
      expect(badge(), findsNothing);
    });

    testWidgets('a count on its way out is not read out', (tester) async {
      final queue = await openShell(tester, queued: [_item(1)]);
      ExcludeSemantics around() => tester.widget<ExcludeSemantics>(
        find
            .ancestor(of: badge(), matching: find.byType(ExcludeSemantics))
            .first,
      );
      expect(around().excluding, isFalse);

      queue.replace(const []);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      expect(badge(), findsOneWidget, reason: 'still on its way out');
      expect(around().excluding, isTrue);
      await tester.pumpAndSettle();
    });

    testWidgets('comes and goes at once where animations are off', (
      tester,
    ) async {
      final queue = await openShell(tester, reduceMotion: true);

      queue.replace([_item(1)]);
      await tester.pump();
      await tester.pump();
      expect(scale(tester), 1);

      queue.replace(const []);
      await tester.pump();
      await tester.pump();
      expect(badge(), findsNothing);
    });
  });
}
