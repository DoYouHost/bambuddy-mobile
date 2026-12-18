import 'package:bambuddy_mobile/core/demo/demo_backend.dart';
import 'package:bambuddy_mobile/core/app_context.dart';
import 'package:app_util/app_util.dart';
import 'package:bambuddy_mobile/core/api/api_exceptions.dart';
import 'package:bambuddy_mobile/core/models/queue_item.dart';
import 'package:bambuddy_mobile/data/queue_repository.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http_mock_adapter/http_mock_adapter.dart';

import '../helpers.dart';

/// The queue job's own label (server #3847): what is matched and what is sent.
void main() {
  test('a filter matches part of the label, whatever the case', () {
    expect(queueLabelMatches('Order #7652', 'order'), isTrue);
    expect(queueLabelMatches('Order #7652', ' #76 '), isTrue);
    expect(queueLabelMatches('Order #7652', '7700'), isFalse);
    expect(queueLabelMatches(null, 'order'), isFalse);
    expect(queueLabelMatches(null, '  '), isTrue);
  });

  group('what is sent', () {
    late Dio dio;
    late DioAdapter adapter;
    late QueueRepository repo;

    setUp(() {
      dio = testDio();
      adapter = mockServer(dio);
      repo = QueueRepository(dio);
    });

    test('a bulk change leaves, removes or sets the label', () {
      Map<String, dynamic> body(QueueBulkChanges c) => c.toJson(triState: true);
      expect(body(const QueueBulkChanges()), isNot(contains('label')));
      expect(const QueueBulkChanges().isEmpty, isTrue);
      expect(body(const QueueBulkChanges(label: null)), {'label': null});
      expect(const QueueBulkChanges(label: null).isEmpty, isFalse);
      expect(body(const QueueBulkChanges(label: 'A')), {'label': 'A'});
    });

    test('an edit that does not touch the label does not send it', () async {
      adapter.onPatch(
        '/api/v1/queue/5',
        (server) => server.reply(200, {}),
        data: Matchers.any,
      );
      final sent = captureRequests(dio);

      await repo.updateItem(5, manualStart: true);
      await repo.updateItem(5, label: null);

      expect(sent.requests.first.data, {'manual_start': true});
      expect(sent.requests.last.data, {'label': null});
    });

    const history = '/api/v1/queue/history';

    /// A repository that has read one filtered page holding [row].
    Future<void> readHistory(Map<String, dynamic> row) async {
      adapter
        ..onGet(
          history,
          (server) => server.reply(200, {
            'items': [row],
            'total': 1,
          }),
          queryParameters: {
            'sort_by': 'date',
            'reverse': false,
            'limit': 50,
            'label': 'order',
          },
        )
        ..onPost(
          '$history/clear',
          (server) => server.reply(200, {'cleared': 1, 'kept': 0}),
          queryParameters: {'label': 'order'},
        );
      await repo.fetchHistoryPage(
        sortBy: 'date',
        reverse: false,
        limit: 50,
        label: ' order ',
      );
    }

    test('a filtered history is cleared under the same filter', () async {
      await readHistory({'id': 1, 'position': 1, 'label': 'order'});
      final sent = captureRequests(dio);

      await repo.clearHistory(const [], label: ' order ');

      expect(sent.requests.single.queryParameters, {'label': 'order'});
    });

    test('a server that shows no labels is not asked to clear', () async {
      // It would ignore the filter and clear everything.
      await readHistory({'id': 1, 'position': 1});
      final sent = captureRequests(dio);

      expect(await repo.clearHistory(const [], label: 'order'), (
        cleared: 0,
        kept: 0,
      ));
      expect(sent.requests, isEmpty);
    });
  });

  test('the demo refuses what the server would not take', () async {
    final dio = Dio(BaseOptions(baseUrl: DemoConfig.baseUrl))
      ..httpClientAdapter = DemoHttpClientAdapter(
        DemoBackend.fresh().handle,
        latency: Duration.zero,
      );
    final repo = QueueRepository(dio);

    await repo.updateItem(102, label: 'x' * queueLabelMaxLength);
    await expectLater(
      repo.updateItem(102, label: 'x' * (queueLabelMaxLength + 1)),
      throwsA(isA<AppApiException>()),
    );
  });

  test('the demo narrows and clears its history by label', () async {
    final dio = Dio(BaseOptions(baseUrl: DemoConfig.baseUrl))
      ..httpClientAdapter = DemoHttpClientAdapter(
        DemoBackend.fresh().handle,
        latency: Duration.zero,
      );
    final repo = QueueRepository(dio);
    Future<QueueHistoryPage> page([String label = '']) => repo.fetchHistoryPage(
      sortBy: 'date',
      reverse: false,
      limit: 1000,
      label: label,
    );
    final all = await page();
    // The filter is offered once a row has shown the field, as here.
    final labelled = await page('7581');
    expect(labelled.items, isNotEmpty);
    expect(labelled.total, lessThan(all.total));

    await repo.clearHistory(const [], label: '7581');

    expect((await page()).total, all.total - labelled.total);
  });
}
