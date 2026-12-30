import 'dart:async';

import 'package:bambuddy_mobile/core/api/api_exceptions.dart';
import 'package:bambuddy_mobile/core/models/project.dart';
import 'package:bambuddy_mobile/data/projects_repository.dart';
import 'package:bambuddy_mobile/features/projects/project_form_screen.dart';
import 'package:bambuddy_mobile/features/projects/projects_providers.dart';
import 'package:bambuddy_mobile/providers.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers.dart';

class _Projects extends ProjectsRepository {
  _Projects() : super(Dio());

  final sent = <Map<String, dynamic>>[];
  AppApiException? refusal;
  Error? bug;

  int listed = 0;

  /// While set, a create waits for it.
  Completer<void>? held;

  @override
  Future<List<ProjectListResponse>> list({String? status}) async {
    listed++;
    return const [];
  }

  @override
  Future<ProjectResponse> create(ProjectCreate body) async {
    sent.add(body.toMap());
    await held?.future;
    if (refusal case final error?) throw error;
    if (bug case final error?) throw error;
    return ProjectResponse(id: 1, name: body.name);
  }
}

/// Opens the form over a screen showing the projects list, saves, and goes back
/// while [repo] still holds the answer.
Future<void> _saveAndLeave(
  WidgetTester tester,
  _Projects repo, {
  required bool gone,
}) async {
  await pumpPhone(
    tester,
    Scaffold(
      body: Consumer(
        builder: (context, ref, _) {
          ref.watch(projectsListProvider);
          return TextButton(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => const ProjectFormScreen(),
              ),
            ),
            child: const Text('OPEN'),
          );
        },
      ),
    ),
    overrides: [
      noServerProfileOverride,
      projectsRepositoryProvider.overrideWithValue(repo),
    ],
  );
  await tester.pumpAndSettle();
  await tester.tap(find.text('OPEN'));
  await tester.pumpAndSettle();
  await tester.enterText(byLogId('project_form.name'), 'Shelf brackets');
  await tester.tap(byLogId('project_form.save'));
  await tester.pump();

  await tester.binding.handlePopRoute();
  if (gone) {
    await tester.pumpAndSettle();
    expect(find.byType(ProjectFormScreen), findsNothing);
  } else {
    await tester.pump();
  }
}

void main() {
  // Settled or not: the form is still mounted while its exit is animating.
  for (final gone in [true, false]) {
    testWidgets('leaving while the save is out refreshes the list, says it was '
        'saved and closes nothing else, form gone: $gone', (tester) async {
      final repo = _Projects()..held = Completer<void>();
      await _saveAndLeave(tester, repo, gone: gone);
      final before = repo.listed;

      repo.held!.complete();
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(repo.listed, before + 1);
      expect(find.text('OPEN'), findsOneWidget);
      expect(find.text(pl.projectSaved), findsOneWidget);
    });

    testWidgets('a refusal that arrives after leaving is still said, form '
        'gone: $gone', (tester) async {
      final repo = _Projects()
        ..held = Completer<void>()
        ..refusal = const ApiException(
          AppErrorCode.badResponse,
          statusCode: 400,
        );
      await _saveAndLeave(tester, repo, gone: gone);

      repo.held!.complete();
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text(pl.errBadResponse(400)), findsOneWidget);
    });
  }

  for (final scale in testTextScales) {
    testWidgets('save asks for a name, keeps the form on a refusal, then '
        'sends and closes, at text scale $scale', (tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = scale;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final repo = _Projects();
      usePhoneWindow(tester);
      await pumpPhone(
        tester,
        Builder(
          builder: (context) => TextButton(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => const ProjectFormScreen(),
              ),
            ),
            child: const Text('OPEN'),
          ),
        ),
        overrides: [
          noServerProfileOverride,
          projectsRepositoryProvider.overrideWithValue(repo),
        ],
      );
      await tester.tap(find.text('OPEN'));
      await tester.pumpAndSettle();

      Future<void> save() async {
        await tester.tap(byLogId('project_form.save'));
        await tester.pumpAndSettle();
      }

      await save();
      expect(find.text(pl.projectNameRequired), findsOneWidget);
      expect(repo.sent, isEmpty);

      await tester.enterText(byLogId('project_form.name'), 'Shelf brackets');
      repo.refusal = const ApiException(
        AppErrorCode.badResponse,
        statusCode: 400,
      );
      await save();
      expect(find.byType(ProjectFormScreen), findsOneWidget);
      expect(find.text('Shelf brackets'), findsOneWidget);
      // What the server answered, not a stand-in message.
      expect(find.text(pl.errBadResponse(400)), findsOneWidget);
      repo.refusal = null;

      // An app bug is not caught, and leaves the form usable.
      repo.bug = StateError('boom');
      final errors = await tapCapturingErrors(
        tester,
        byLogId('project_form.save'),
      );
      await tester.pumpAndSettle();
      expect(errors.single, isStateError);
      repo.bug = null;
      await save();
      expect(repo.sent.last['name'], 'Shelf brackets');
      expect(repo.sent, hasLength(3));
      expect(find.byType(ProjectFormScreen), findsNothing);
      expect(tester.takeException(), isNull);
    });
  }
}
