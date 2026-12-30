import 'package:bambuddy_mobile/core/models/project.dart';
import 'package:bambuddy_mobile/core/theme/dash_theme.dart';
import 'package:bambuddy_mobile/features/common/filter_fade.dart';
import 'package:bambuddy_mobile/features/projects/project_common.dart';
import 'package:bambuddy_mobile/features/projects/project_detail_screen.dart';
import 'package:bambuddy_mobile/features/projects/projects_providers.dart';
import 'package:bambuddy_mobile/features/projects/projects_screen.dart';
import 'package:bambuddy_mobile/providers.dart' show neverRetry;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers.dart';

/// What the projects screens do when something about them changes: the first
/// screenful rises in, bars glide, figures roll, the status chip changes colour
/// over a tint, a status filter dims the list, and none of it where the system
/// turned animations off.
class _Projects extends ProjectsListNotifier {
  _Projects(this._items);

  final List<ProjectListResponse> _items;

  @override
  Future<List<ProjectListResponse>> build() async => _items;

  void setAll(List<ProjectListResponse> items) => state = AsyncData(items);
}

ProjectListResponse _project(
  int id, {
  double progress = 40,
  int completed = 4,
  String status = 'active',
}) => ProjectListResponse(
  id: id,
  name: 'Project $id',
  status: status,
  progressPercent: progress,
  completedCount: completed,
);

Widget _wrap(Widget child, {bool reduceMotion = false}) => ProviderScope(
  retry: neverRetry,
  overrides: [noServerProfileOverride],
  child: plApp(
    child,
    builder: (context, c) => MediaQuery(
      data: MediaQuery.of(context).copyWith(disableAnimations: reduceMotion),
      child: c!,
    ),
  ),
);

void main() {
  late _Projects list;

  Future<void> pump(
    WidgetTester tester,
    List<ProjectListResponse> items, {
    bool reduceMotion = false,
  }) async {
    usePhoneWindow(tester);
    list = _Projects(items);
    await tester.pumpWidget(
      ProviderScope(
        retry: neverRetry,
        overrides: [
          noServerProfileOverride,
          projectsListProvider.overrideWith(() => list),
        ],
        child: plApp(
          const ProjectsScreen(),
          builder: (context, c) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(disableAnimations: reduceMotion),
            child: c!,
          ),
        ),
      ),
    );
  }

  int fading(WidgetTester tester) => find
      .descendant(of: find.byType(DashRiseIn), matching: find.byType(Opacity))
      .evaluate()
      .length;

  ProviderContainer container(WidgetTester tester) =>
      ProviderScope.containerOf(tester.element(find.byType(ProjectsScreen)));

  group('the list', () {
    testWidgets('rises in once and then leaves nothing around the cards', (
      tester,
    ) async {
      await pump(tester, [for (var i = 1; i <= 3; i++) _project(i)]);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(fading(tester), greaterThan(0));

      await tester.pumpAndSettle();
      expect(fading(tester), 0);
      expect(find.text('Project 3'), findsOneWidget);
    });

    testWidgets('is not played where animations are off', (tester) async {
      await pump(tester, [_project(1), _project(2)], reduceMotion: true);
      await tester.pump();
      await tester.pump();

      expect(find.text('Project 2'), findsOneWidget);
      expect(fading(tester), 0);
    });

    testWidgets('a project that arrives after the window is simply there', (
      tester,
    ) async {
      await pump(tester, [_project(1)]);
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 2));

      list.setAll([_project(1), _project(2)]);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      expect(find.text('Project 2'), findsOneWidget);
      expect(fading(tester), 0);
    });

    testWidgets('the counts are the new ones once the roll is over', (
      tester,
    ) async {
      await pump(tester, [_project(1, completed: 4)]);
      await tester.pumpAndSettle();
      expect(find.textContaining('${pl.projectStatCompleted} 4'), findsOne);

      list.setAll([_project(1, completed: 5)]);
      await tester.pumpAndSettle();

      expect(find.textContaining('${pl.projectStatCompleted} 5'), findsOne);
      expect(find.textContaining('${pl.projectStatCompleted} 4'), findsNothing);
    });

    testWidgets('the bar glides to the new progress', (tester) async {
      await pump(tester, [_project(1, progress: 40)]);
      await tester.pumpAndSettle();

      list.setAll([_project(1, progress: 80)]);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 150));
      final mid = tester
          .widget<LinearProgressIndicator>(find.byType(LinearProgressIndicator))
          .value!;
      expect(mid, allOf(greaterThan(0.4), lessThan(0.8)));

      await tester.pumpAndSettle();
      expect(
        tester
            .widget<LinearProgressIndicator>(
              find.byType(LinearProgressIndicator),
            )
            .value,
        closeTo(0.8, 1e-9),
      );
    });

    testWidgets('a status filter dims the list and brings it back', (
      tester,
    ) async {
      await pump(tester, [_project(1), _project(2)]);
      await tester.pumpAndSettle();
      double opacity() => tester
          .widget<FadeTransition>(
            find
                .descendant(
                  of: find.byType(FilterFade),
                  matching: find.byType(FadeTransition),
                )
                .first,
          )
          .opacity
          .value;
      expect(opacity(), 1);

      container(tester).read(projectStatusFilterProvider.notifier).state =
          'completed';
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      expect(opacity(), lessThan(1));

      await tester.pumpAndSettle();
      expect(opacity(), 1);
    });

    testWidgets('a status filter does not dim where animations are off', (
      tester,
    ) async {
      await pump(tester, [_project(1)], reduceMotion: true);
      await tester.pumpAndSettle();

      container(tester).read(projectStatusFilterProvider.notifier).state =
          'completed';
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      expect(
        tester
            .widget<FadeTransition>(
              find
                  .descendant(
                    of: find.byType(FilterFade),
                    matching: find.byType(FadeTransition),
                  )
                  .first,
            )
            .opacity
            .value,
        1,
      );
    });
  });

  group('the status chip', () {
    Color? fill(WidgetTester tester) =>
        (tester
                    .widget<Container>(
                      find.descendant(
                        of: find.byType(ProjectStatusChip),
                        matching: find.byType(Container),
                      ),
                    )
                    .decoration!
                as BoxDecoration)
            .color;

    testWidgets('changes colour over a tint and lands on the new one', (
      tester,
    ) async {
      Widget chip(String status) =>
          _wrap(Scaffold(body: ProjectStatusChip(status: status)));
      await tester.pumpWidget(chip('active'));
      await tester.pumpAndSettle();
      final before = fill(tester);

      await tester.pumpWidget(chip('completed'));
      await tester.pump(const Duration(milliseconds: 100));
      final mid = fill(tester);
      await tester.pumpAndSettle();
      final after = fill(tester);

      expect(before, isNot(after));
      expect(mid, isNot(before));
      expect(mid, isNot(after));
    });

    testWidgets('changes at once where animations are off', (tester) async {
      Widget chip(String status) => _wrap(
        Scaffold(body: ProjectStatusChip(status: status)),
        reduceMotion: true,
      );
      await tester.pumpWidget(chip('active'));
      await tester.pumpAndSettle();
      final before = fill(tester);

      await tester.pumpWidget(chip('completed'));
      await tester.pump();

      expect(fill(tester), isNot(before));
      final landed = fill(tester);
      await tester.pumpAndSettle();
      expect(fill(tester), landed);
    });
  });

  group('the done and planned bar', () {
    FractionallySizedBox done(WidgetTester tester) => tester
        .widgetList<FractionallySizedBox>(find.byType(FractionallySizedBox))
        .last;

    Widget bar(double d, double p, {bool reduceMotion = false}) => _wrap(
      Scaffold(
        body: ProjectProgressBar(
          done: d,
          planned: p,
          height: 8,
          color: Colors.green,
        ),
      ),
      reduceMotion: reduceMotion,
    );

    testWidgets('both segments glide to the new values', (tester) async {
      await tester.pumpWidget(bar(0.3, 0.5));
      await tester.pumpAndSettle();
      expect(done(tester).widthFactor, closeTo(0.3, 1e-9));

      await tester.pumpWidget(bar(0.6, 0.9));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 150));
      final mid = tester
          .widgetList<FractionallySizedBox>(find.byType(FractionallySizedBox))
          .map((f) => f.widthFactor!)
          .toList();
      expect(mid[0], allOf(greaterThan(0.5), lessThan(0.9)), reason: 'planned');
      expect(mid[1], allOf(greaterThan(0.3), lessThan(0.6)), reason: 'done');

      await tester.pumpAndSettle();
      expect(done(tester).widthFactor, closeTo(0.6, 1e-9));
    });

    testWidgets('jump where animations are off', (tester) async {
      await tester.pumpWidget(bar(0.3, 0.5, reduceMotion: true));
      await tester.pumpAndSettle();

      await tester.pumpWidget(bar(0.6, 0.9, reduceMotion: true));
      await tester.pump();

      expect(done(tester).widthFactor, closeTo(0.6, 1e-9));
    });
  });

  group('the stat tiles', () {
    testWidgets('show the new figure once the roll is over', (tester) async {
      ProjectStats stats(int archives) => ProjectStats(
        totalArchives: archives,
        totalPrintTimeHours: 1,
        totalFilamentGrams: 1,
        estimatedCost: 1,
        totalEnergyKwh: 1,
      );
      Widget cards(int archives) => _wrap(
        Scaffold(
          body: SingleChildScrollView(
            child: ProjectStatCards(stats: stats(archives)),
          ),
        ),
      );
      usePhoneWindow(tester);
      await tester.pumpWidget(cards(12));
      await tester.pumpAndSettle();

      await tester.pumpWidget(cards(13));
      await tester.pumpAndSettle();

      expect(find.text('13'), findsOneWidget);
      expect(find.text('12'), findsNothing);
    });
  });
}
