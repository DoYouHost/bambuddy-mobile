import 'dart:async';

import 'package:bambuddy_mobile/core/models/queue_item.dart';
import 'package:bambuddy_mobile/core/models/queue_todo.dart';
import 'package:bambuddy_mobile/data/queue_repository.dart';
import 'package:bambuddy_mobile/features/queue/queue_providers.dart';
import 'package:bambuddy_mobile/providers.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers.dart';

/// A repository whose to-do answers are the test's: the list, a failure, or
/// the route being absent.
class _Repo extends QueueRepository {
  _Repo() : super(Dio());

  final answers = <Object>[];
  int asked = 0;

  /// When set, an answer waits here for the test, in the order asked.
  final held = <Completer<QueueTodo>>[];
  bool hold = false;

  @override
  Future<QueueTodo> fetchTodo() async {
    asked++;
    if (hold) {
      final c = Completer<QueueTodo>();
      held.add(c);
      return c.future;
    }
    final next = answers.removeAt(0);
    if (next is Exception) throw next;
    return next as QueueTodo;
  }

  @override
  Future<List<QueueItem>> fetchActive() async => const [];
}

QueueTodo _todo(int n) => QueueTodo.fromJson({
  'count': n,
  'groups': [
    {
      'printer_id': 1,
      'printer_name': 'X1',
      'entries': [
        for (var i = 0; i < n; i++) {'kind': 'plate_clear', 'jobs': <Object>[]},
      ],
    },
  ],
});

void main() {
  late _Repo repo;
  late ProviderContainer container;

  setUp(() {
    repo = _Repo();
    container = ProviderContainer(
      retry: neverRetry,
      overrides: [
        fakeServerProfileOverride(),
        queueRepositoryProvider.overrideWithValue(repo),
      ],
    );
    addTearDown(container.dispose);
  });

  test('reads the list once for a screen that watches it', () async {
    repo.answers.add(_todo(2));

    final got = await container.read(queueTodoProvider.future);

    expect(got.count, 2);
    expect(repo.asked, 1);
  });

  test(
    'a refresh replaces the list, keeping the old one until it lands',
    () async {
      repo.answers.add(_todo(2));
      container.listen(queueTodoProvider, (_, _) {});
      await container.read(queueTodoProvider.future);
      repo.answers.add(_todo(1));

      final refreshing = container.read(queueTodoProvider.notifier).refresh();
      expect(container.read(queueTodoProvider).value?.count, 2);
      await refreshing;

      expect(container.read(queueTodoProvider).value?.count, 1);
    },
  );

  test('a failed refresh leaves the list as it was', () async {
    repo.answers.add(_todo(2));
    container.listen(queueTodoProvider, (_, _) {});
    await container.read(queueTodoProvider.future);
    repo.answers.add(Exception('network'));

    await container.read(queueTodoProvider.notifier).refresh();

    expect(container.read(queueTodoProvider).value?.count, 2);
    expect(container.read(queueTodoProvider).hasError, isFalse);
  });

  test('a server known to lack the route is not asked again', () async {
    repo.todoCapability.observe(present: false);
    container.listen(queueTodoProvider, (_, _) {});

    final got = await container.read(queueTodoProvider.future);
    await container.read(queueTodoProvider.notifier).refresh();

    expect(got.count, 0);
    expect(repo.asked, 0);
  });

  test('the queue\'s own refresh reloads it while a screen shows it', () async {
    repo.answers.addAll([_todo(1), _todo(3)]);
    container.listen(queueTodoProvider, (_, _) {});
    container.listen(queueProvider, (_, _) {});
    await container.read(queueTodoProvider.future);

    await container.read(queueProvider.notifier).refresh();

    expect(container.read(queueTodoProvider).value?.count, 3);
  });

  test('and does not build it when nobody shows it', () async {
    container.listen(queueProvider, (_, _) {});

    await container.read(queueProvider.notifier).refresh();

    expect(repo.asked, 0);
  });

  test('a plate changer moving is news to it', () async {
    repo.answers.addAll([_todo(1), _todo(0)]);
    container.listen(queueTodoProvider, (_, _) {});
    await container.read(queueTodoProvider.future);

    container.read(platesChangedProvider.notifier).bump();
    await container.read(queueTodoProvider.future);

    expect(container.read(queueTodoProvider).value?.count, 0);
  });

  group('answers that overlap', () {
    Future<void> settle() => Future<void>.delayed(Duration.zero);

    test('the build the screen opened with does not land over a newer '
        'refresh', () async {
      repo.hold = true;
      container.listen(queueTodoProvider, (_, _) {});
      await settle();
      final refreshing = container.read(queueTodoProvider.notifier).refresh();
      await settle();

      repo.held[1].complete(_todo(7));
      await refreshing;
      repo.held[0].complete(_todo(1));
      await settle();
      await settle();

      expect(container.read(queueTodoProvider).value?.count, 7);
    });

    test(
      'of two refreshes the newer one stands, whichever lands last',
      () async {
        repo.answers.add(_todo(1));
        container.listen(queueTodoProvider, (_, _) {});
        await container.read(queueTodoProvider.future);
        repo.hold = true;
        final older = container.read(queueTodoProvider.notifier).refresh();
        await settle();
        final newer = container.read(queueTodoProvider.notifier).refresh();
        await settle();

        repo.held[1].complete(_todo(9));
        await newer;
        repo.held[0].complete(_todo(2));
        await older;

        expect(container.read(queueTodoProvider).value?.count, 9);
      },
    );

    test(
      'a build that fails late does not replace what a refresh got',
      () async {
        repo.hold = true;
        container.listen(queueTodoProvider, (_, _) {});
        await settle();
        final refreshing = container.read(queueTodoProvider.notifier).refresh();
        await settle();

        repo.held[1].complete(_todo(7));
        await refreshing;
        repo.held[0].completeError(Exception('network'));
        await settle();
        await settle();

        expect(container.read(queueTodoProvider).value?.count, 7);
        expect(container.read(queueTodoProvider).hasError, isFalse);
      },
    );

    test('a refresh that fails after the build it overlapped answered keeps '
        'that list', () async {
      repo.hold = true;
      container.listen(queueTodoProvider, (_, _) {});
      await settle();
      final refreshing = container.read(queueTodoProvider.notifier).refresh();
      await settle();

      repo.held[0].complete(_todo(4));
      await settle();
      await settle();
      repo.held[1].completeError(Exception('network'));
      await refreshing;

      expect(container.read(queueTodoProvider).value?.count, 4);
      expect(container.read(queueTodoProvider).hasError, isFalse);
    });

    test('a build that fails while a refresh is out shows no error before the '
        'refresh answers', () async {
      repo.hold = true;
      container.listen(queueTodoProvider, (_, _) {});
      await settle();
      final refreshing = container.read(queueTodoProvider.notifier).refresh();
      await settle();

      repo.held[0].completeError(Exception('network'));
      await settle();
      await settle();
      expect(
        container.read(queueTodoProvider).hasError,
        isFalse,
        reason: 'the refresh is still on its way',
      );

      repo.held[1].complete(_todo(3));
      await refreshing;
      await settle();
      expect(container.read(queueTodoProvider).value?.count, 3);
    });

    test('a rebuild that answers first is not swapped for the list it kept '
        'while loading', () async {
      repo.hold = true;
      container.listen(queueTodoProvider, (_, _) {});
      await settle();
      repo.held[0].complete(_todo(1));
      await settle();
      await settle();

      // The count of a plate changer moved: a rebuild, with the old list still
      // in view while it loads, and a refresh from the poll beside it.
      container.read(platesChangedProvider.notifier).bump();
      await settle();
      final refreshing = container.read(queueTodoProvider.notifier).refresh();
      await settle();

      repo.held[1].complete(_todo(5));
      await settle();
      await settle();
      expect(container.read(queueTodoProvider).value?.count, 5);

      repo.held[2].complete(_todo(6));
      await refreshing;
      expect(container.read(queueTodoProvider).value?.count, 6);
    });

    test('a retry after a first load that failed shows it is trying', () async {
      repo.answers.add(Exception('network'));
      container.listen(queueTodoProvider, (_, _) {});
      await container
          .read(queueTodoProvider.future)
          .then((_) {}, onError: (_) {});
      expect(container.read(queueTodoProvider).hasError, isTrue);
      repo.hold = true;

      final retrying = container.read(queueTodoProvider.notifier).refresh();
      expect(container.read(queueTodoProvider).isLoading, isTrue);
      await settle();
      repo.held.single.complete(_todo(3));
      await retrying;

      expect(container.read(queueTodoProvider).value?.count, 3);
    });
  });
}
