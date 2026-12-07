import 'dart:async';

import 'package:bambuddy_mobile/core/models/queue_item.dart';
import 'package:bambuddy_mobile/data/queue_repository.dart';
import 'package:bambuddy_mobile/features/queue/queue_bulk_edit_screen.dart';
import 'package:bambuddy_mobile/features/queue/queue_edit_screen.dart';
import 'package:bambuddy_mobile/features/queue/queue_form_parts.dart';
import 'package:bambuddy_mobile/features/queue/queue_history.dart';
import 'package:bambuddy_mobile/features/queue/queue_screen.dart';
import 'package:bambuddy_mobile/providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:http_mock_adapter/http_mock_adapter.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../contract/sent_writes.dart';
import '../../helpers.dart';
import 'queue_form_harness.dart';

/// The job's own label (server #3847): on the card, as a filter over the queue
/// and its history, in the print form and in the bulk edit. The real notifiers
/// and repository run over a mock server, and the writes are recorded for
/// `queue_label_contract_test.dart` to replay.
void main() {
  Map<String, dynamic> job(
    int id,
    String status, {
    String? label,
    bool served = true,
  }) => {
    ...readFixture('queue_item.json') as Map<String, dynamic>,
    'id': id,
    'position': id,
    'status': status,
    'archive_name': 'job $id',
    if (served) 'label': label,
  };

  const history = '/api/v1/queue/history';

  Future<RequestLog> openQueue(
    WidgetTester tester, {
    bool served = true,
    double scale = 1,
  }) async {
    final dio = testDio();
    final pending = [
      job(79, 'pending', label: '#7652', served: served),
      // A blank label is no label, as the web reads it.
      job(80, 'pending', label: '', served: served),
      job(81, 'pending', label: '#7652', served: served),
    ];
    final adapter = mockServer(dio)
      ..onGet(
        '/api/v1/queue/',
        (server) => server.reply(200, pending),
        queryParameters: {'status': 'pending'},
      )
      ..onGet(
        '/api/v1/queue/',
        (server) => server.reply(200, <Object>[]),
        queryParameters: {'status': 'printing'},
      )
      ..onPost(
        '/api/v1/queue/reorder',
        data: Matchers.any,
        (server) => server.reply(200, {'message': 'ok'}),
      )
      ..onPost(
        '$history/clear',
        queryParameters: {'label': '7652'},
        (server) => server.reply(200, {'cleared': 1, 'kept': 0}),
      );
    for (final label in [null, '7652']) {
      adapter.onGet(
        history,
        queryParameters: {
          'sort_by': 'date',
          'reverse': false,
          'limit': 50,
          'label': ?label,
        },
        (server) => server.reply(200, {
          'items': [
            job(70, 'completed', label: '#7652', served: served),
            if (label == null) job(71, 'completed', served: served),
          ],
          'total': label == null ? 2 : 1,
        }),
      );
    }
    final log = captureRequests(dio);
    usePhoneWindow(tester, dp: 1600);
    // The history's order is remembered across launches.
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    await tester.pumpWidget(
      ProviderScope(
        retry: neverRetry,
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          queueRepositoryProvider.overrideWithValue(QueueRepository(dio)),
          fakeServerProfileOverride(),
          currentUserOverride(null),
        ],
        child: plApp(const QueueScreen(), builder: textScaled(scale)),
      ),
    );
    await tester.pumpAndSettle();
    return log;
  }

  /// Types into the filter and waits out its pause.
  Future<void> filter(WidgetTester tester, String text) async {
    await tester.enterText(byLogId('queue.label_filter'), text);
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
  }

  for (final scale in [1.0, 1.5, 2.0]) {
    testWidgets('the card carries it and the filter narrows, at $scale', (
      tester,
    ) async {
      await openQueue(tester, scale: scale);
      expect(find.text('#7652'), findsNWidgets(2));
      expect(find.byIcon(Icons.sell_outlined), findsNWidgets(2));
      expect(find.text('job 80'), findsOneWidget);

      await filter(tester, '7652');

      expect(find.text('job 79'), findsOneWidget);
      expect(find.text('job 80'), findsNothing);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('a server without labels offers no filter', (tester) async {
    await openQueue(tester, served: false);

    expect(byLogId('queue.label_filter'), findsNothing);
    expect(find.text('job 80'), findsOneWidget);
  });

  testWidgets('a filter nothing matches says so, and clearing brings it back', (
    tester,
  ) async {
    await openQueue(tester);

    await filter(tester, 'nothing');
    expect(find.text(pl.noSearchResults('nothing')), findsOneWidget);

    await filter(tester, '');
    expect(find.text('job 80'), findsOneWidget);
  });

  testWidgets('the queue narrows at once, the history after a pause', (
    tester,
  ) async {
    final log = await openQueue(tester);
    await tester.enterText(byLogId('queue.label_filter'), '7652');
    await tester.pump();
    expect(find.text('job 80'), findsNothing);
    await tester.enterText(byLogId('queue.label_filter'), '');

    await tester.tap(byLogId('queue.tab_history'));
    await tester.pumpAndSettle();
    log.requests.clear();
    await tester.enterText(byLogId('queue.label_filter'), '76');
    await tester.pump(const Duration(milliseconds: 100));
    await filter(tester, '  7652 ');

    expect(log.requests.single.queryParameters['label'], '7652');

    // Typed and taken back within the pause: nothing to ask again.
    log.requests.clear();
    await tester.enterText(byLogId('queue.label_filter'), '76521');
    await tester.pump(const Duration(milliseconds: 100));
    await filter(tester, '7652');
    expect(log.requests, isEmpty);

    // A refresh within the pause still asks under the rows' own filter.
    await tester.enterText(byLogId('queue.label_filter'), '');
    await tester.pump(const Duration(milliseconds: 100));
    // Not awaited: the mock answers on the test's clock, which only pumps move.
    unawaited(
      ProviderScope.containerOf(
        tester.element(find.byType(QueueHistoryView)),
      ).read(queueHistoryProvider.notifier).refresh(),
    );
    await tester.pump(const Duration(milliseconds: 50));
    expect(log.requests.single.queryParameters['label'], '7652');
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
  });

  testWidgets('a picked job the filter hides leaves the selection', (
    tester,
  ) async {
    await openQueue(tester);
    await tester.longPress(find.text('job 79'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('job 80'));
    await tester.pumpAndSettle();
    expect(find.text(pl.queueSelectedCount(2)), findsOneWidget);

    await filter(tester, '7652');

    expect(find.text(pl.queueSelectedCount(1)), findsOneWidget);
  });

  testWidgets('dragging under a filter moves the shown jobs between their own '
      'places', (tester) async {
    final log = await openQueue(tester);
    await filter(tester, '7652');

    final handle = byLogId('queue.reorder').at(1);
    final drag = await tester.startGesture(tester.getCenter(handle));
    await tester.pump(const Duration(milliseconds: 100));
    for (var i = 0; i < 10; i++) {
      await drag.moveBy(const Offset(0, -30));
      await tester.pump(const Duration(milliseconds: 50));
    }
    await drag.up();
    await tester.pumpAndSettle();

    final sent = writesOf(log.requests);
    expect(sent.single.body, {
      'items': [
        {'id': 81, 'position': 79},
        {'id': 79, 'position': 81},
      ],
    }, reason: 'job 80 is hidden and keeps position 80');
    expectSentAsRecorded('queue_label_reorder', sent);
  });

  testWidgets('a filtered history is cleared under its filter', (tester) async {
    final log = await openQueue(tester);
    await tester.tap(byLogId('queue.tab_history'));
    await tester.pumpAndSettle();
    expect(find.text('job 71'), findsOneWidget);

    await filter(tester, '7652');
    expect(find.text('job 71'), findsNothing);
    await tester.tap(byLogId('queue_history.clear'));
    await tester.pumpAndSettle();
    expect(find.text(pl.queueHistoryClearLabelledMessage(1)), findsOneWidget);
    await tester.tap(byLogId('queue_history.clear_confirm.confirm'));
    await tester.pumpAndSettle();

    expectSentAsRecorded('queue_label_history_clear', writesOf(log.requests));
    expect(writesOf(log.requests).single.query, {'label': '7652'});
  });

  group('the print form', () {
    setUp(setUpQueueForm);

    List<Override> served(bool yes) => [
      queueLabelProvider.overrideWithValue(AsyncData(yes)),
    ];

    Future<void> open(
      WidgetTester tester,
      QueueItem item, {
      bool edit = false,
      bool kept = true,
    }) async {
      usePhoneWindow(tester, dp: 3000);
      await tester.pumpWidget(
        queueFormScreen(
          item,
          schedule: edit ? QueueScheduleType.queue : QueueScheduleType.asap,
          mode: edit ? QueueEditMode.edit : QueueEditMode.create,
          extra: served(kept),
        ),
      );
      await tester.pumpAndSettle();
    }

    final draft = QueueItem.draft(
      libraryFileId: 77,
      name: 'cube.3mf',
      printerId: 1,
      slicedForModel: 'X2D',
    );

    QueueItem stored(String? label) => QueueItem.fromJson({
      'id': 5,
      'position': 1,
      'status': 'pending',
      'archive_id': 77,
      'printer_id': 1,
      'label': label,
    });

    Future<void> save(WidgetTester tester) async {
      await tester.tap(find.byType(QueueSubmitAction));
      await tester.pumpAndSettle();
    }

    List<SentWrite> writes() => writesOf(sentRequests);

    testWidgets('a new job carries what was typed', (tester) async {
      await open(tester, draft);

      await tester.enterText(byLogId('queue_edit.label'), '  #7652  ');
      await save(tester);

      expect(capturedBody!['label'], '#7652');
      expectSentAsRecorded('queue_label_create', writes());
    });

    testWidgets('a new job with the field left empty says nothing', (
      tester,
    ) async {
      await open(tester, draft);
      await save(tester);

      expect(capturedBody, isNot(contains('label')));
    });

    testWidgets('an edit changes it', (tester) async {
      await open(tester, stored('#7652'), edit: true);
      expect(find.text('#7652'), findsOneWidget);

      await tester.enterText(byLogId('queue_edit.label'), '#7700');
      await save(tester);

      expect(capturedBody!['label'], '#7700');
      expectSentAsRecorded('queue_label_edit', writes());
    });

    testWidgets('an edit that leaves the label alone does not send it', (
      tester,
    ) async {
      await open(tester, stored('#7652'), edit: true);

      await save(tester);

      // Sent, it would undo a label changed elsewhere since the form opened.
      expect(capturedBody, isNot(contains('label')));
    });

    testWidgets('an emptied field takes the label off', (tester) async {
      await open(tester, stored('#7652'), edit: true);

      await tester.enterText(byLogId('queue_edit.label'), '   ');
      await save(tester);

      expect(capturedBody, containsPair('label', null));
    });

    testWidgets('a server without labels gets no field and no key', (
      tester,
    ) async {
      await open(tester, stored(null), edit: true, kept: false);
      expect(byLogId('queue_edit.label'), findsNothing);

      await save(tester);

      expect(capturedBody, isNot(contains('label')));
    });

    testWidgets('what is typed stops at what the server takes', (tester) async {
      await open(tester, draft);

      // Two code points each, one character to the eye.
      await tester.enterText(byLogId('queue_edit.label'), 'é' * 80);
      await save(tester);

      expect((capturedBody!['label'] as String).runes, hasLength(100));
    });
  });

  group('the bulk edit', () {
    Future<RequestLog> open(WidgetTester tester, {double scale = 1}) async {
      final dio = testDio();
      mockServer(dio)
        ..onPatch(
          '/api/v1/queue/bulk',
          data: Matchers.any,
          (server) =>
              server.reply(200, {'updated_count': 2, 'skipped_count': 0}),
        )
        ..onGet(
          '/api/v1/queue/',
          queryParameters: {'status': 'pending'},
          (server) => server.reply(200, <Object>[]),
        )
        ..onGet(
          '/api/v1/queue/',
          queryParameters: {'status': 'printing'},
          (server) => server.reply(200, <Object>[]),
        );
      final log = captureRequests(dio);
      usePhoneWindow(tester, dp: 3000);
      await tester.pumpWidget(
        ProviderScope(
          retry: neverRetry,
          overrides: [
            queueRepositoryProvider.overrideWithValue(QueueRepository(dio)),
            fakeServerProfileOverride(),
            currentUserOverride(null),
            queueLabelProvider.overrideWithValue(const AsyncData(true)),
            printerListProvider.overrideWith((ref) => const []),
          ],
          child: plApp(
            const QueueBulkEditScreen(itemIds: [79, 81]),
            builder: textScaled(scale),
          ),
        ),
      );
      await tester.pumpAndSettle();
      return log;
    }

    Future<void> pick(WidgetTester tester, String option) async {
      await tester.ensureVisible(byLogId('queue_bulk.label_change'));
      await tester.tap(byLogId('queue_bulk.label_change'));
      await tester.pumpAndSettle();
      await tester.tap(byLogId('queue_bulk.label_change.$option').last);
      await tester.pumpAndSettle();
    }

    FilledButton apply(WidgetTester tester) => tester.widget<FilledButton>(
      find.descendant(
        of: find.byType(QueueSubmitAction),
        matching: find.byType(FilledButton),
      ),
    );

    for (final scale in [1.0, 2.0]) {
      testWidgets('sets one label on the picked jobs, at $scale', (
        tester,
      ) async {
        final log = await open(tester, scale: scale);

        await pick(tester, 'set');
        expect(apply(tester).onPressed, isNull, reason: 'nothing typed yet');
        await tester.enterText(byLogId('queue_bulk.label'), '#7700');
        await tester.pump();
        await tester.tap(find.byType(QueueSubmitAction));
        await tester.pumpAndSettle();

        final sent = writesOf(log.requests);
        expect(sent.single.body, {
          'item_ids': [79, 81],
          'label': '#7700',
        });
        expectSentAsRecorded('queue_label_bulk_set', sent);
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('removes it', (tester) async {
      final log = await open(tester);

      await pick(tester, 'remove');
      expect(byLogId('queue_bulk.label'), findsNothing);
      await tester.tap(find.byType(QueueSubmitAction));
      await tester.pumpAndSettle();

      final sent = writesOf(log.requests);
      expect(sent.single.body, {
        'item_ids': [79, 81],
        'label': null,
      });
      expectSentAsRecorded('queue_label_bulk_remove', sent);
    });
  });
}
