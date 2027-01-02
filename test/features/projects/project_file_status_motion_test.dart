import 'package:bambuddy_mobile/core/theme/dash_theme.dart';
import 'package:bambuddy_mobile/data/projects_repository.dart';
import 'package:bambuddy_mobile/features/projects/project_common.dart';
import 'package:bambuddy_mobile/features/projects/project_detail_sections.dart';
import 'package:bambuddy_mobile/features/projects/projects_providers.dart';
import 'package:bambuddy_mobile/providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers.dart';

/// What the status line under a project file does when the counts are read
/// again and a file has moved on: its colour changes over a tint, a count rolls,
/// a word slides in or out beside the others, and none of it where the system
/// turned animations off.
void main() {
  const progressPath = '/api/v1/projects/1/file-progress';

  Map<String, dynamic> row({
    int done = 0,
    int queued = 0,
    int printing = 0,
    int failed = 0,
    int id = 11,
  }) => {
    'file_id': id,
    'completed_count': done,
    'queued_count': queued,
    'printing_count': printing,
    'failed_count': failed,
    'rejected_count': 0,
  };

  var rows = <Map<String, dynamic>>[];

  /// What `MediaQuery.disableAnimations` says; a test may turn it on mid-run.
  late ValueNotifier<bool> reducedMotion;

  Future<void> open(
    WidgetTester tester,
    Map<String, dynamic> first, {
    bool reduced = false,
    double scale = 1,
    bool settleFolder = true,
    bool wide = false,
    List<Map<String, dynamic>> more = const [],
  }) async {
    rows = [first, ...more];
    reducedMotion = ValueNotifier(reduced);
    addTearDown(reducedMotion.dispose);
    final dio = testDio();
    mockServer(dio)
      ..onGet(
        '/api/v1/projects/1',
        (server) =>
            server.reply(200, {'id': 1, 'name': 'Rack', 'target_sets': 3}),
      )
      ..onGet(
        '/api/v1/library/folders/by-project/1',
        (server) => server.reply(200, [
          {'id': 5, 'name': 'Parts', 'file_count': 1 + more.length},
        ]),
      )
      ..onGet(
        '/api/v1/library/files',
        queryParameters: {'project_id': 1, 'include_root': false},
        (server) => server.reply(200, [
          for (final id in [11, for (final r in more) r['file_id'] as int])
            {
              'id': id,
              'folder_id': 5,
              'filename': id == 11 ? 'lid.gcode.3mf' : 'box-$id.gcode.3mf',
              'file_type': '3mf',
              'file_size': 1,
              'print_count': 0,
            },
        ]),
      )
      // A callback, not the list: the adapter reads the list when it is registered.
      ..onGet(progressPath, (server) => server.reply(200, (_) => rows));
    // Wide, the words of these tests fit on one line; the phone's width is for
    // the ones that must break.
    if (wide) {
      useLogicalWindow(tester, const Size(900, 2400));
    } else {
      usePhoneWindow(tester, dp: 2400);
    }
    await tester.pumpWidget(
      ProviderScope(
        retry: neverRetry,
        overrides: [
          projectsRepositoryProvider.overrideWithValue(ProjectsRepository(dio)),
          fakeServerProfileOverride(),
          currentUserOverride(null),
        ],
        child: plApp(
          const Scaffold(
            body: SingleChildScrollView(
              child: ProjectFilesSection(projectId: 1),
            ),
          ),
          builder: (context, child) => ValueListenableBuilder<bool>(
            valueListenable: reducedMotion,
            builder: (context, off, _) => MediaQuery(
              data: MediaQuery.of(context).copyWith(
                disableAnimations: off,
                textScaler: TextScaler.linear(scale),
              ),
              child: child!,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Parts'));
    if (settleFolder) {
      await tester.pumpAndSettle();
    } else {
      await tester.pump();
    }
  }

  /// The server now says [next]; the app reads it at its next poll. Stops at the
  /// first frame in which [arrived] holds, so the change is just beginning.
  Future<void> moveOn(
    WidgetTester tester,
    Map<String, dynamic> next,
    bool Function() arrived, {
    List<Map<String, dynamic>> more = const [],
  }) async {
    rows = [next, ...more];
    await tester.pump(projectProgressPoll);
    await tester.pump();
    for (var i = 0; i < 400 && !arrived(); i++) {
      await tester.pump(const Duration(milliseconds: 1));
    }
    expect(arrived(), isTrue, reason: 'the new counts reached the screen');
  }

  Future<void> after(WidgetTester tester, int ms) =>
      tester.pump(Duration(milliseconds: ms));

  DashTokens tokens(WidgetTester tester) =>
      DashTokens.of(tester.element(find.byType(ProjectFilesSection)));

  Color barColour(WidgetTester tester) =>
      tester.widget<ProjectProgressBar>(find.byType(ProjectProgressBar)).color;

  /// The colour the finished count is written in.
  Color doneInk(WidgetTester tester, String text) =>
      tester.widget<Text>(find.text(text)).style!.color!;

  /// The places of the characters a roll holds back to draw moving; the rest
  /// are the real text, standing still.
  List<int> held(WidgetTester tester, Finder rolling) {
    final span = tester
        .widget<Text>(find.descendant(of: rolling, matching: find.byType(Text)))
        .textSpan;
    // Between rolls it is a plain `Text`: nothing is held back.
    if (span == null) return const [];
    return [
      for (final (i, c)
          in (span as TextSpan).children!.cast<TextSpan>().indexed)
        if (c.style?.color == const Color(0x00000000)) i,
    ];
  }

  /// How much of a word is uncovered, 0 to 1. What is *painted* has to be the
  /// clip the clipper gives now: a clipper that is not listened to leaves the clip
  /// the render object cached on the first frame.
  double revealed(WidgetTester tester, String text) {
    final clip = find
        .ancestor(of: find.text(text), matching: find.byType(ClipRect))
        .first;
    final size = tester.getSize(clip);
    final now = tester.widget<ClipRect>(clip).clipper!.getClip(size);
    expect(
      tester.renderObject(clip),
      paints..clipRect(rect: now),
      reason: 'the painted clip is the current one',
    );
    return now.width / size.width;
  }

  FadeTransition fadeOf(WidgetTester tester, String text) =>
      tester.widget<FadeTransition>(
        find
            .ancestor(
              of: find.text(text),
              matching: find.byType(FadeTransition),
            )
            .first,
      );

  /// Where a word is, from the top left of the status line.
  Offset at(WidgetTester tester, String text) =>
      tester.getTopLeft(find.text(text)) -
      tester.getTopLeft(find.byType(WordFlow));

  double flowHeight(WidgetTester tester) =>
      tester.getSize(find.byType(WordFlow)).height;

  group('the colour', () {
    testWidgets('of the bar changes over a tint and lands on the new status', (
      tester,
    ) async {
      await open(tester, row(queued: 1));
      final t = tokens(tester);
      expect(barColour(tester), t.accentOrange);

      await moveOn(
        tester,
        row(printing: 1),
        () => find.text(pl.projectFilePrinting(1)).evaluate().isNotEmpty,
      );
      await after(tester, 100);

      final mid = barColour(tester);
      expect(mid, isNot(t.accentOrange));
      expect(mid, isNot(t.accentBlue));

      await tester.pumpAndSettle();
      expect(barColour(tester), t.accentBlue);
    });

    testWidgets('of the finished count goes with the bar, on the same tint', (
      tester,
    ) async {
      await open(tester, row(queued: 1));
      final t = tokens(tester);
      final first = pl.projectFileDoneOfTarget(0, 3);
      expect(doneInk(tester, first), t.accentOrangeInk);

      await moveOn(
        tester,
        row(printing: 1),
        () => find.text(pl.projectFilePrinting(1)).evaluate().isNotEmpty,
      );
      await after(tester, 100);

      final ink = tester
          .widgetList<DashRollingText>(find.byType(DashRollingText))
          .first
          .style!
          .color!;
      expect(ink, isNot(t.accentOrangeInk));
      expect(ink, isNot(t.accentBlueInk));

      await tester.pumpAndSettle();
      expect(doneInk(tester, first), t.accentBlueInk);
    });

    testWidgets('is a plain change where animations are off', (tester) async {
      await open(tester, row(queued: 1), reduced: true);
      final t = tokens(tester);

      await moveOn(
        tester,
        row(printing: 1),
        () => find.text(pl.projectFilePrinting(1)).evaluate().isNotEmpty,
      );

      expect(barColour(tester), t.accentBlue);
      expect(
        doneInk(tester, pl.projectFileDoneOfTarget(0, 3)),
        t.accentBlueInk,
      );
      await tester.pumpAndSettle();
    });
  });

  group('the rows', () {
    testWidgets('a file that drops out of a filtered list does not hand its '
        'status to the file below it', (tester) async {
      // Two printing files; the second also has a queued job, the first a
      // failed run. The first finishes, so the filter lets it go.
      await open(
        tester,
        row(printing: 1, failed: 1),
        more: [row(id: 12, printing: 1, queued: 1)],
      );
      await tester.tap(byLogId('project.file_filter'));
      await tester.pumpAndSettle();
      await tester.tap(
        find
            .text(pl.projectFileFilterOption(pl.projectFileFilterPrinting, 2))
            .last,
      );
      await tester.pumpAndSettle();
      expect(find.text('lid.gcode.3mf'), findsOneWidget);
      expect(find.text('box-12.gcode.3mf'), findsOneWidget);

      await moveOn(
        tester,
        row(done: 1),
        () => find.text('lid.gcode.3mf').evaluate().isEmpty,
        more: [row(id: 12, printing: 1, queued: 1)],
      );
      await after(tester, 100);

      expect(find.text('box-12.gcode.3mf'), findsOneWidget);
      expect(
        find.text(pl.projectFileFailed(1)),
        findsNothing,
        reason: 'the failed run belonged to the file that left',
      );
      expect(
        fadeOf(tester, pl.projectFileQueued(1)).opacity.value,
        1,
        reason: 'its queued job was there all along',
      );
      await tester.pumpAndSettle();
    });
  });

  group('the words', () {
    final printing = pl.projectFilePrinting(1);
    final queued = pl.projectFileQueued(1);
    final failed = pl.projectFileFailed(1);
    final done = pl.projectFileDoneOfTarget(0, 3);
    bool shown(String text) => find.text(text).evaluate().isNotEmpty;

    testWidgets('a word that is there when the file is first shown is simply '
        'there', (tester) async {
      await open(tester, row(queued: 1), settleFolder: false);
      final first = at(tester, queued);

      expect(fadeOf(tester, queued).opacity.value, 1);
      await tester.pumpAndSettle();
      expect(at(tester, queued), first);
    });

    testWidgets('a word that comes slides in, and the word after it slides '
        'over with it', (tester) async {
      await open(tester, row(queued: 1, failed: 1), wide: true);
      final before = at(tester, failed);

      await moveOn(
        tester,
        row(queued: 1, failed: 1, printing: 1),
        () => shown(printing),
      );
      await after(tester, 1);
      expect(
        at(tester, failed).dx - before.dx,
        lessThan(4),
        reason: 'the word after it has hardly moved yet: no gap appears whole',
      );
      await after(tester, 99);

      final opacity = fadeOf(tester, printing).opacity.value;
      expect(opacity, allOf(greaterThan(0), lessThan(1)));
      expect(
        revealed(tester, printing),
        allOf(greaterThan(0), lessThan(1)),
        reason: 'uncovered from the left as it grows',
      );
      final mid = at(tester, failed);
      expect(mid.dx, greaterThan(before.dx));
      expect(mid.dy, before.dy, reason: 'on its own line, it only slides over');
      expect(fadeOf(tester, failed).opacity.value, 1, reason: 'it stands');

      await tester.pumpAndSettle();
      expect(at(tester, failed).dx, greaterThan(mid.dx));
      expect(fadeOf(tester, printing).opacity.value, 1);
      expect(revealed(tester, printing), 1);
    });

    testWidgets('the gap between two words is exactly the spacing, in the '
        'end', (tester) async {
      await open(tester, row(queued: 1), wide: true);
      await moveOn(tester, row(queued: 1, printing: 1), () => shown(printing));
      await tester.pumpAndSettle();

      expect(
        at(tester, queued).dx - at(tester, printing).dx,
        tester.getSize(find.text(printing)).width + DashSpace.md,
      );
      expect(
        at(tester, printing).dx - at(tester, done).dx,
        tester.getSize(find.text(done)).width + DashSpace.md,
      );
    });

    testWidgets('a word that goes slides out, the word after it slides back, '
        'and it is gone afterwards', (tester) async {
      await open(tester, row(queued: 1, printing: 1), wide: true);
      final before = at(tester, queued);

      await moveOn(
        tester,
        row(queued: 1),
        () => fadeOf(tester, printing).opacity.value < 1,
      );
      await after(tester, 100);

      expect(shown(printing), isTrue, reason: 'still leaving');
      final mid = at(tester, queued);
      expect(mid.dx, lessThan(before.dx));
      expect(mid.dy, before.dy);

      await tester.pumpAndSettle();
      expect(shown(printing), isFalse);
      expect(at(tester, queued).dx, lessThan(mid.dx));
    });

    testWidgets('a word on its way out is out of semantics', (tester) async {
      await open(tester, row(queued: 1, printing: 1));
      bool excluded() => tester
          .widget<ExcludeSemantics>(
            find
                .ancestor(
                  of: find.text(printing),
                  matching: find.byType(ExcludeSemantics),
                )
                .first,
          )
          .excluding;
      expect(excluded(), isFalse);

      await moveOn(
        tester,
        row(queued: 1),
        () => fadeOf(tester, printing).opacity.value < 1,
      );

      expect(excluded(), isTrue);
      await tester.pumpAndSettle();
    });

    testWidgets('a count that changes rolls in its place and moves nothing', (
      tester,
    ) async {
      await open(tester, row(queued: 1, failed: 1), wide: true);
      final word = find.byWidgetPredicate(
        (w) => w is DashRollingText && w.data == pl.projectFileQueued(2),
      );
      final before = at(tester, failed);

      await moveOn(
        tester,
        row(queued: 2, failed: 1),
        () => word.evaluate().isNotEmpty,
      );
      await after(tester, 100);

      expect(held(tester, word), isNotEmpty, reason: 'the digit is rolling');
      // A "2" is not as wide as a "1": the word after moves by that, no more.
      expect(at(tester, failed).dy, before.dy);
      expect((at(tester, failed).dx - before.dx).abs(), lessThan(4));
      expect(fadeOf(tester, pl.projectFileQueued(2)).opacity.value, 1);

      await tester.pumpAndSettle();
      expect(find.text(pl.projectFileQueued(2)), findsOneWidget);
      expect(held(tester, word), isEmpty);
    });

    testWidgets('the finished count rolls too', (tester) async {
      await open(tester, row(queued: 1));
      final count = find.byWidgetPredicate(
        (w) =>
            w is DashRollingText && w.data == pl.projectFileDoneOfTarget(1, 3),
      );

      await moveOn(tester, row(done: 1), () => count.evaluate().isNotEmpty);
      await after(tester, 100);

      expect(held(tester, count), isNotEmpty);
      await tester.pumpAndSettle();
      expect(held(tester, count), isEmpty);
    });

    testWidgets('come and go at once where animations are off', (tester) async {
      await open(tester, row(queued: 1), reduced: true);

      await moveOn(tester, row(printing: 1), () => shown(printing));

      expect(fadeOf(tester, printing).opacity.value, 1);
      expect(shown(queued), isFalse);
      final first = at(tester, printing);
      await tester.pumpAndSettle();
      expect(at(tester, printing), first);
    });

    testWidgets('the system turning animations off mid-flight puts every word '
        'where it is going', (tester) async {
      await open(tester, row(queued: 1, failed: 1), wide: true);

      await moveOn(tester, row(queued: 1, printing: 1), () => shown(printing));
      await after(tester, 50);
      expect(fadeOf(tester, printing).opacity.value, lessThan(1));
      expect(fadeOf(tester, failed).opacity.value, lessThan(1));

      reducedMotion.value = true;
      await tester.pump();

      final tk = tokens(tester);
      expect(barColour(tester), tk.accentBlue, reason: 'the tint is over too');
      expect(
        doneInk(tester, pl.projectFileDoneOfTarget(0, 3)),
        tk.accentBlueInk,
      );
      expect(fadeOf(tester, printing).opacity.value, 1);
      expect(shown(failed), isFalse, reason: 'the word that left is gone');
      await tester.pumpAndSettle();
    });

    for (final scale in testTextScales) {
      testWidgets('lay out exactly like a Wrap at text $scale', (tester) async {
        await open(
          tester,
          row(queued: 1, printing: 1, failed: 1),
          scale: scale,
        );
        final texts = [done, printing, queued, failed];
        final width = tester.getSize(find.byType(WordFlow)).width;
        final styles = [
          for (final text in texts) tester.widget<Text>(find.text(text)).style,
        ];
        final base = DefaultTextStyle.of(
          tester.element(find.byType(WordFlow)),
        ).style;
        final mine = [for (final text in texts) at(tester, text)];

        await tester.pumpWidget(
          plApp(
            Scaffold(
              body: Align(
                alignment: Alignment.topLeft,
                child: SizedBox(
                  width: width,
                  child: DefaultTextStyle(
                    style: base,
                    child: Wrap(
                      spacing: DashSpace.md,
                      runSpacing: DashSpace.xs,
                      children: [
                        for (final (i, text) in texts.indexed)
                          Text(text, style: styles[i]),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            builder: textScaled(scale),
          ),
        );
        final wrapOrigin = tester.getTopLeft(find.byType(Wrap));
        final theirs = [
          for (final text in texts)
            tester.getTopLeft(find.text(text)) - wrapOrigin,
        ];

        expect(mine, theirs);
      });

      testWidgets('a word that belongs on the second line starts there, at '
          'text $scale', (tester) async {
        await open(tester, row(queued: 1), scale: scale);
        final before = flowHeight(tester);

        await moveOn(
          tester,
          row(queued: 1, printing: 1, failed: 1),
          () => shown(failed),
        );
        // Lines above it may still be growing, so it moves down with them; what
        // it must not do is jump a line.
        final line = tester.getSize(find.text(done)).height;
        await after(tester, 1);
        var last = at(tester, failed).dy;
        final firstHeight = flowHeight(tester);
        for (var i = 0; i < 30; i++) {
          await after(tester, 16);
          final now = at(tester, failed).dy;
          expect(now, greaterThanOrEqualTo(last));
          expect(now - last, lessThan(line / 2), reason: 'frame $i');
          last = now;
        }
        expect(tester.takeException(), isNull);

        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(
          at(tester, failed).dy,
          last,
          reason: 'it ended where it was going',
        );
        expect(firstHeight, lessThanOrEqualTo(flowHeight(tester)));
        expect(before, lessThanOrEqualTo(firstHeight));
        if (scale == testTextScales.last) {
          expect(
            at(tester, failed).dy,
            greaterThan(at(tester, done).dy),
            reason: 'at the widest text the words need a second line',
          );
          expect(
            firstHeight,
            lessThan(flowHeight(tester)),
            reason: 'the second line grows, it does not appear whole',
          );
        }
      });
    }
  });
}
