import 'dart:async';

import 'package:app_util/app_util.dart';
import 'package:bambuddy_mobile/core/app_context.dart';
import 'package:bambuddy_mobile/core/demo/demo_backend.dart';
import 'package:bambuddy_mobile/core/models/project.dart';
import 'package:bambuddy_mobile/data/projects_repository.dart';
import 'package:bambuddy_mobile/features/projects/project_detail_screen.dart';
import 'package:bambuddy_mobile/features/projects/project_detail_sections.dart';
import 'package:bambuddy_mobile/features/projects/projects_providers.dart';
import 'package:bambuddy_mobile/providers.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers.dart';

/// Print status of a project's files (server #3745), with the real providers and
/// repository over a mock server.
void main() {
  const progressPath = '/api/v1/projects/1/file-progress';

  Map<String, dynamic> file(int id, String name) => {
    'id': id,
    'folder_id': 5,
    'filename': name,
    'file_type': name.endsWith('.stl') ? 'stl' : '3mf',
    'file_size': 1,
    'print_count': 0,
  };

  Map<String, dynamic> row(
    int id, {
    int done = 0,
    int queued = 0,
    int printing = 0,
    int failed = 0,
    bool served = true,
  }) => {
    'file_id': id,
    'completed_count': done,
    if (served) ...{
      'queued_count': queued,
      'printing_count': printing,
      'failed_count': failed,
      'rejected_count': 0,
    },
  };

  /// The files section of a project with three files, one of them unsliced.
  Future<RequestLog> open(
    WidgetTester tester, {
    List<Map<String, dynamic>>? rows,
    List<Map<String, dynamic>>? files,
    Future<void>? holdProgress,
    int? target = 4,
    double scale = 1,
  }) async {
    final dio = testDio();
    mockServer(dio)
      ..onGet(
        '/api/v1/projects/1',
        (server) =>
            server.reply(200, {'id': 1, 'name': 'Rack', 'target_sets': target}),
      )
      ..onGet(
        '/api/v1/library/folders/by-project/1',
        (server) => server.reply(200, [
          {'id': 5, 'name': 'Parts', 'file_count': 3},
        ]),
      )
      ..onGet(
        '/api/v1/library/files',
        queryParameters: {'project_id': 1, 'include_root': false},
        (server) => server.reply(
          200,
          files ??
              [
                file(11, 'a.gcode.3mf'),
                file(12, 'b.gcode.3mf'),
                file(13, 'c.stl'),
              ],
        ),
      )
      ..onGet(
        progressPath,
        (server) => server.reply(
          200,
          rows ?? [row(11, done: 1, queued: 2, printing: 1, failed: 1)],
        ),
      );
    if (holdProgress != null) {
      dio.interceptors.add(
        InterceptorsWrapper(
          onRequest: (options, handler) async {
            if (options.path == progressPath) await holdProgress;
            handler.next(options);
          },
        ),
      );
    }
    final log = captureRequests(dio);
    usePhoneWindow(tester, dp: 2400);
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
          builder: textScaled(scale),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return log;
  }

  Future<void> openFolder(WidgetTester tester) async {
    await tester.tap(find.text('Parts'));
    await tester.pumpAndSettle();
  }

  Future<void> pick(WidgetTester tester, String option) async {
    await tester.tap(byLogId('project.file_filter'));
    await tester.pumpAndSettle();
    await tester.tap(find.text(option).last);
    await tester.pumpAndSettle();
  }

  for (final scale in testTextScales) {
    testWidgets('a printable file says where it stands, at $scale', (
      tester,
    ) async {
      await open(tester, scale: scale);
      await openFolder(tester);

      expect(find.text(pl.projectFileDoneOfTarget(1, 4)), findsOneWidget);
      expect(find.text(pl.projectFileQueued(2)), findsOneWidget);
      expect(find.text(pl.projectFilePrinting(1)), findsOneWidget);
      expect(find.text(pl.projectFileFailed(1)), findsOneWidget);
      // A file with no row has done nothing; the STL can never print.
      expect(find.text(pl.projectFileDoneOfTarget(0, 4)), findsOneWidget);
      expect(find.byType(ListTile), findsNWidgets(3 + 1));
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('without a target, an untouched file says nothing', (
    tester,
  ) async {
    await open(tester, target: null);
    await openFolder(tester);

    expect(find.text(pl.projectFileDoneCount(1)), findsOneWidget);
    expect(find.text(pl.projectFileDoneCount(0)), findsNothing);
  });

  for (final scale in testTextScales) {
    testWidgets(
      'the filter counts the printable files and opens its matches, at $scale',
      (tester) async {
        await open(tester, scale: scale);
        expect(
          find.text(pl.projectFileFilterOption(pl.projectFileFilterAll, 2)),
          findsWidgets,
        );

        await pick(
          tester,
          pl.projectFileFilterOption(pl.projectFileFilterQueued, 1),
        );

        expect(find.text('a.gcode.3mf'), findsOneWidget);
        expect(find.text('b.gcode.3mf'), findsNothing);
        expect(find.text('c.stl'), findsNothing);
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets('a filter with no match says so', (tester) async {
    await open(tester);

    await pick(tester, pl.projectFileFilterOption(pl.projectFileFilterDone, 0));

    expect(find.text(pl.projectFileFilterNoMatch), findsOneWidget);
    expect(find.text('Parts'), findsNothing);
  });

  testWidgets('without a target there is nothing to be remaining from', (
    tester,
  ) async {
    await open(tester, target: null);
    await tester.tap(byLogId('project.file_filter'));
    await tester.pumpAndSettle();

    expect(find.textContaining(pl.projectFileFilterRemaining), findsNothing);
    expect(find.textContaining(pl.projectFileFilterQueued), findsWidgets);
  });

  testWidgets('a server that counts finished prints only shows no status', (
    tester,
  ) async {
    await open(tester, rows: [row(11, done: 1, served: false)]);
    await openFolder(tester);

    expect(byLogId('project.file_filter'), findsNothing);
    expect(find.text(pl.projectFileDoneOfTarget(1, 4)), findsNothing);
    expect(find.text('a.gcode.3mf'), findsOneWidget);
  });

  testWidgets('the counts are read again while something is on its way', (
    tester,
  ) async {
    final log = await open(tester);
    int reads() => log.paths.where((p) => p == progressPath).length;
    expect(reads(), 1);

    await tester.pump(projectProgressPoll);
    await tester.pumpAndSettle();

    expect(reads(), 2);
  });

  testWidgets('and left alone once nothing is', (tester) async {
    final log = await open(tester, rows: [row(11, done: 1)]);

    await tester.pump(projectProgressPoll * 3);
    await tester.pumpAndSettle();

    expect(log.paths.where((p) => p == progressPath), hasLength(1));
  });

  testWidgets('leaving while the counts are read leaves no timer', (
    tester,
  ) async {
    final held = Completer<void>();
    await open(tester, holdProgress: held.future);

    await tester.pumpWidget(const SizedBox());
    held.complete();
    await tester.pump(const Duration(seconds: 1));
    // The test binding fails this test on a timer still pending.
  });

  testWidgets('coming back reads the counts at once', (tester) async {
    final log = await open(tester);
    int reads() => log.paths.where((p) => p == progressPath).length;

    for (final state in [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
    await tester.pump(projectProgressPoll * 2);
    expect(reads(), 1, reason: 'nobody is looking');
    for (final state in [
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
    await tester.pumpAndSettle();

    expect(reads(), 2);
  });

  testWidgets('a filter whose select has gone no longer applies', (
    tester,
  ) async {
    await open(tester, files: [file(13, 'c.stl')]);
    ProviderScope.containerOf(
          tester.element(find.byType(ProjectFilesSection)),
        ).read(projectFileFilterProvider(1).notifier).state =
        ProjectFileFilter.queued;
    await tester.pumpAndSettle();

    expect(byLogId('project.file_filter'), findsNothing);
    expect(find.text(pl.projectFileFilterNoMatch), findsNothing);
    expect(find.text('Parts'), findsOneWidget);
  });

  testWidgets('another filter opens a folder closed under the last', (
    tester,
  ) async {
    await open(tester);
    await pick(
      tester,
      pl.projectFileFilterOption(pl.projectFileFilterQueued, 1),
    );
    await openFolder(tester);
    expect(find.text('a.gcode.3mf'), findsNothing);

    await pick(
      tester,
      pl.projectFileFilterOption(pl.projectFileFilterPrinting, 1),
    );

    expect(find.text('a.gcode.3mf'), findsOneWidget);
  });

  testWidgets('the sets bar adds what is on its way', (tester) async {
    final dio = Dio(BaseOptions(baseUrl: DemoConfig.baseUrl))
      ..httpClientAdapter = DemoHttpClientAdapter(
        DemoBackend.fresh().handle,
        latency: Duration.zero,
      );
    usePhoneWindow(tester, dp: 3000);
    await tester.pumpWidget(
      ProviderScope(
        retry: neverRetry,
        overrides: [
          projectsRepositoryProvider.overrideWithValue(ProjectsRepository(dio)),
          fakeServerProfileOverride(),
          currentUserOverride(null),
        ],
        child: plApp(
          const ProjectDetailScreen(projectId: 1),
          builder: textScaled(testTextScales.last),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.textContaining(pl.projectPlannedSets(2)), findsOneWidget);
    expect(tester.takeException(), isNull);
    // Leaves nothing polling behind.
    await tester.pumpWidget(const SizedBox());
  });
}
