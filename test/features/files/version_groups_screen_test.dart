import 'package:bambuddy_mobile/core/api/server_version_service.dart';
import 'package:bambuddy_mobile/core/models/current_user.dart';
import 'package:bambuddy_mobile/core/models/library_stats.dart';
import 'package:bambuddy_mobile/data/library_repository.dart';
import 'package:bambuddy_mobile/data/queue_repository.dart';
import 'package:bambuddy_mobile/features/files/file_manager_providers.dart';
import 'package:bambuddy_mobile/features/files/file_manager_screen.dart';
import 'package:bambuddy_mobile/features/pipelines/pipelines_providers.dart';
import 'package:bambuddy_mobile/features/slicer/slice_providers.dart';
import 'package:bambuddy_mobile/providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:http_mock_adapter/http_mock_adapter.dart';
import 'package:material_ui/material_ui.dart';

import '../../contract/sent_writes.dart';
import '../../helpers.dart';

Map<String, Object?> _row(
  int id,
  String model, {
  int? position,
  bool elsewhere = false,
  bool editable = true,
  bool external = false,
  int owner = 4,
}) => {
  'id': id,
  'filename': 'bracket-${model.toLowerCase()}.gcode.3mf',
  'file_type': 'gcode.3mf',
  'file_size': 1000,
  'print_count': 0,
  'sliced_for_model': model,
  'print_time_seconds': 1500,
  'filament_used_grams': 14.0,
  'created_by_id': owner,
  'is_external': external,
  'variant_group_id': 7,
  'variant_count': 3,
  if (position != null) ...{
    'variant_position': position,
    'variant_group_name': 'Shelf bracket',
    'variant_group_editable': editable,
    'variant_elsewhere': elsewhere,
    if (elsewhere) ...{'folder_id': 9, 'folder_name': 'Clients'},
  },
};

/// Three versions, the third kept in another folder.
List<Map<String, Object?>> _group({
  bool editable = true,
  bool external = false,
}) => [
  _row(1, 'X1C', position: 0, editable: editable, external: external),
  _row(2, 'P1S', position: 1, editable: editable),
  _row(3, 'H2D', position: 2, editable: editable, elsewhere: true),
];

CurrentUser _user(List<String> permissions) => CurrentUser.fromJson({
  'id': 4,
  'username': 'tester',
  'role': 'user',
  'is_active': true,
  'is_admin': false,
  'permissions': permissions,
});

/// The screen with its real notifier and repositories over a mock server.
Future<RequestLog> _pump(
  WidgetTester tester,
  List<Map<String, Object?>> files, {
  double textScale = 1,
  CurrentUser? me,
}) async {
  tester.view.physicalSize = const Size(411, 866);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

  final dio = testDio();
  final log = captureRequests(dio);
  mockServer(dio)
    ..onGet('/api/v1/library/folders', (s) => s.reply(200, <dynamic>[]))
    ..onGet(
      '/api/v1/library/files',
      (s) => s.reply(200, files),
      queryParameters: {'include_root': true, 'with_variant_members': true},
    )
    ..onGet(
      '/api/v1/updates/version',
      (s) => s.reply(200, {'version': '1.3.3', 'repo': 'maziggy/bambuddy'}),
    )
    ..onGet(
      '/api/v1/library/variant-groups/7',
      (s) => s.reply(200, {
        'id': 7,
        'name': 'Shelf bracket',
        'members': [
          for (final (i, model) in ['X1C', 'P1S', 'H2D'].indexed)
            {
              'library_file_id': i + 1,
              'target_model': model,
              'filename': 'bracket.gcode.3mf',
              'position': i,
            },
        ],
      }),
    )
    ..onPost('/api/v1/queue/', (s) => s.reply(200, null), data: Matchers.any)
    ..onPost(
      '/api/v1/library/files/add-to-queue',
      (s) => s.reply(200, {
        'added': [
          {'file_id': 2},
        ],
        'errors': <dynamic>[],
      }),
      data: Matchers.any,
    )
    ..onDelete(
      '/api/v1/library/variant-groups/7/members/2',
      (s) => s.reply(204, null),
    )
    ..onDelete('/api/v1/library/variant-groups/7', (s) => s.reply(204, null))
    ..onPost(
      '/api/v1/library/bulk-delete',
      (s) => s.reply(200, {'deleted_files': 3, 'deleted_folders': 0}),
      data: Matchers.any,
    );

  await pumpPhone(
    tester,
    const FileManagerScreen(),
    overrides: <Override>[
      noServerProfileOverride,
      libraryRepositoryProvider.overrideWithValue(LibraryRepository(dio)),
      queueRepositoryProvider.overrideWithValue(
        QueueRepository(dio, ServerVersionService(dio)),
      ),
      libraryQueueTargetProvider.overrideWithValue(const AsyncData(false)),
      libraryStatsProvider.overrideWith((ref) async => const LibraryStats()),
      libraryTagsProvider.overrideWith((ref) async => const []),
      libraryTagsSupportedProvider.overrideWithValue(const AsyncData(false)),
      libraryFileExtrasProvider.overrideWithValue(const AsyncData(false)),
      slicerEnabledProvider.overrideWithValue(const AsyncData(false)),
      canRunPipelinesProvider.overrideWithValue(const AsyncData(false)),
      crossModelVariantsProvider.overrideWithValue(const AsyncData(true)),
      currentUserOverride(me),
      serverUiFlagsProvider.overrideWith(
        (ref) async => {'billing_enabled': false},
      ),
      serverSettingsOverride(const {}),
    ],
  );
  await tester.pumpAndSettle();
  return log;
}

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Future<void> _longPress(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.longPress(finder);
  await tester.pumpAndSettle();
}

Finder get _card => byLogId('files.version_group');
Finder get _toggle => byLogId('files.version_group_toggle');
Finder _version(String model) =>
    find.ancestor(of: find.text(model), matching: byLogId('files.version'));

ListTile _tile(WidgetTester tester, String id) => tester.widget<ListTile>(
  find.descendant(of: byLogId(id), matching: find.byType(ListTile)),
);

void main() {
  for (final scale in [1.0, 1.5, 2.0]) {
    testWidgets('one card for the versions, opening in place (×$scale)', (
      tester,
    ) async {
      await _pump(tester, _group(), textScale: scale);

      expect(_card, findsOneWidget);
      expect(find.text('Shelf bracket'), findsOneWidget);
      expect(find.text(pl.fmVariantsMemberCount(3)), findsOneWidget);
      expect(byLogId('files.version'), findsNothing);

      await _tap(tester, _toggle);

      expect(byLogId('files.version'), findsNWidgets(3));
      await tester.ensureVisible(_version('H2D'));
      await tester.pumpAndSettle();
      expect(find.text(pl.fmVersionsInFolder('Clients')), findsOneWidget);
      for (final target in [_toggle, _version('H2D')]) {
        expect(tester.getSize(target).height, greaterThanOrEqualTo(48));
      }
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('what the group and a version send', (tester) async {
    final log = await _pump(tester, _group());

    await _tap(tester, _card);
    await _tap(tester, byLogId('group_actions.queue'));

    await _tap(tester, _toggle);
    await _tap(tester, _version('P1S'));
    // The group's own actions are on the group.
    expect(byLogId('file_actions.queue_variants'), findsNothing);
    expect(byLogId('file_actions.ungroup_variants'), findsNothing);
    await _tap(tester, byLogId('file_actions.remove_version'));
    // The refresh after it left the group open.
    expect(byLogId('files.version'), findsNWidgets(3));

    await _tap(tester, _card);
    await _tap(tester, byLogId('group_actions.ungroup'));
    expect(
      find.text(pl.fmVersionsUngroupConfirm(3, 'Shelf bracket')),
      findsOneWidget,
    );
    await _tap(tester, find.widgetWithText(FilledButton, pl.fmUngroupVariants));

    await _tap(tester, _card);
    await _tap(tester, byLogId('group_actions.delete'));
    expect(
      find.text(
        '${pl.fmVersionsDeleteConfirm(3, 'Shelf bracket')} '
        '${pl.fmVersionsDeleteElsewhere(1)}',
      ),
      findsOneWidget,
    );
    await _tap(tester, find.widgetWithText(FilledButton, pl.fmDelete));

    expectSentAsRecorded('library_version_groups', writesOf(log.requests));
  });

  testWidgets('a group the server would not change offers no way to', (
    tester,
  ) async {
    await _pump(tester, _group(editable: false));

    await _tap(tester, _card);
    expect(_tile(tester, 'group_actions.ungroup').enabled, isFalse);
    expect(find.text(pl.fmVersionsLocked), findsOneWidget);
    await tester.tapAt(const Offset(5, 5));
    await tester.pumpAndSettle();

    await _tap(tester, _toggle);
    await _tap(tester, _version('X1C'));
    expect(_tile(tester, 'file_actions.remove_version').enabled, isFalse);
  });

  testWidgets('deleting all needs the right to delete every version', (
    tester,
  ) async {
    final files = _group()..[1] = _row(2, 'P1S', position: 1, owner: 5);
    await _pump(tester, files, me: _user(['library:delete_own']));

    await _tap(tester, _card);

    expect(_tile(tester, 'group_actions.delete').enabled, isFalse);
    expect(find.text(pl.fmVersionsDeleteDenied), findsOneWidget);
  });

  testWidgets('a version on a mount: no deleting the lot, as for one file', (
    tester,
  ) async {
    await _pump(tester, _group(external: true));

    await _tap(tester, _card);

    expect(byLogId('group_actions.delete'), findsNothing);
  });

  testWidgets('a ticked group goes in as one job', (tester) async {
    final log = await _pump(tester, _group());

    await _longPress(tester, _card);
    // The one kept elsewhere is not part of this folder's selection.
    expect(find.text(pl.fmSelectedCount(2)), findsOneWidget);
    // A grouped file cannot be grouped again.
    final regroup = tester.widget<IconButton>(
      find.descendant(
        of: byLogId('files.group_variants'),
        matching: find.byType(IconButton),
      ),
    );
    expect(regroup.onPressed, isNull);
    await _tap(tester, byLogId('files.add_to_queue'));

    final write = writesOf(log.requests).single;
    expect(write.path, '/api/v1/queue/');
    expect((write.body! as Map)['variants'], hasLength(3));
    expect(find.text(pl.fmSelectedCount(2)), findsNothing);
  });

  group('a group ticked in part is asked about', () {
    Future<RequestLog> ask(WidgetTester tester) async {
      final log = await _pump(tester, _group());
      await _tap(tester, _toggle);
      await _longPress(tester, _version('P1S'));
      await _tap(tester, byLogId('files.add_to_queue'));
      expect(
        find.text(pl.fmVersionsPartialMessage(1, 3, 'Shelf bracket')),
        findsOneWidget,
      );
      return log;
    }

    testWidgets('as one job', (tester) async {
      final log = await ask(tester);

      await _tap(tester, byLogId('files.partial_one_job'));

      final write = writesOf(log.requests).single;
      expect((write.body! as Map)['variants'], hasLength(3));
    });

    testWidgets('only what is ticked', (tester) async {
      final log = await ask(tester);

      await _tap(tester, byLogId('files.partial_selected'));

      final write = writesOf(log.requests).single;
      expect(write.path, '/api/v1/library/files/add-to-queue');
      expect((write.body! as Map)['file_ids'], [2]);
    });

    testWidgets('backing out queues nothing and keeps the ticks', (
      tester,
    ) async {
      final log = await ask(tester);

      await _tap(tester, byLogId('files.partial_cancel'));

      expect(writesOf(log.requests), isEmpty);
      expect(find.text(pl.fmSelectedCount(1)), findsOneWidget);
    });
  });

  testWidgets('a second tap while the first is on its way adds nothing', (
    tester,
  ) async {
    final log = await _pump(tester, _group());
    await _longPress(tester, _card);

    await tester.tap(byLogId('files.add_to_queue'));
    await tester.tap(byLogId('files.add_to_queue'));
    await tester.pumpAndSettle();

    expect(writesOf(log.requests), hasLength(1));
  });

  testWidgets('a server that folds nothing keeps the flat list', (
    tester,
  ) async {
    await _pump(tester, [_row(1, 'X1C'), _row(2, 'P1S')]);

    expect(_card, findsNothing);
    expect(byLogId('files.file'), findsNWidgets(2));
    await _tap(tester, find.text('bracket-x1c.gcode.3mf'));
    expect(byLogId('file_actions.queue_variants'), findsOneWidget);
    expect(byLogId('file_actions.remove_version'), findsNothing);
  });
}
