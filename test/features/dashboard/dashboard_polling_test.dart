import 'dart:async';

import 'package:bambuddy_mobile/core/api/api_exceptions.dart';
import 'package:bambuddy_mobile/core/api/ws_client.dart';
import 'package:bambuddy_mobile/core/models/printer.dart';
import 'package:bambuddy_mobile/data/printers_repository.dart';
import 'package:bambuddy_mobile/features/dashboard/providers.dart';
import 'package:bambuddy_mobile/features/dashboard/ws_providers.dart';
import 'package:bambuddy_mobile/providers.dart';
import 'package:dio/dio.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers.dart';

class _CountingRepo extends PrintersRepository {
  _CountingRepo() : super(Dio());

  int polls = 0;

  /// Answers the test gives itself, in the order asked.
  List<Completer<List<PrinterWithStatus>>>? held;

  @override
  Future<List<PrinterWithStatus>> fetchAll() async {
    polls++;
    if (held case final held?) {
      final answer = Completer<List<PrinterWithStatus>>();
      held.add(answer);
      return answer.future;
    }
    return const [];
  }
}

void main() {
  late _CountingRepo repo;
  late StreamController<WsConnectionState> socket;

  setUp(() {
    repo = _CountingRepo();
    socket = StreamController<WsConnectionState>.broadcast();
  });

  ProviderContainer makeContainer() {
    final container = ProviderContainer(
      retry: neverRetry,
      overrides: [
        fakeServerProfileOverride(),
        inertStatusesOverride,
        printersRepositoryProvider.overrideWithValue(repo),
        wsConnectionStateProvider.overrideWith((ref) => socket.stream),
      ],
    );
    // Auto-dispose: something has to hold it the way the dashboard does.
    container.listen(dashboardProvider, (_, _) {});
    return container;
  }

  test('a plate changer frame re-reads the roster at once', () {
    // The count is a column of the printer row and the socket never carries
    // that row, so the frame can only say the roster is stale.
    fakeAsync((async) {
      final container = makeContainer();
      addTearDown(container.dispose);
      async.flushMicrotasks();
      final before = repo.polls;

      container.read(platesChangedProvider.notifier).bump();
      async.flushMicrotasks();

      expect(repo.polls, before + 1);
    });
  });

  test('a plate changer frame in the background leaves the roster alone', () {
    // A refill answered after the app went to the background: the service has
    // the feed then, and the UI isolate polling beside it feeds
    // `printerStatusesProvider` twice.
    fakeAsync((async) {
      final container = makeContainer();
      addTearDown(container.dispose);
      async.flushMicrotasks();
      final notifier = container.read(dashboardProvider.notifier)
        ..pausePolling();
      final before = repo.polls;

      container.read(platesChangedProvider.notifier).bump();
      async.flushMicrotasks();
      expect(repo.polls, before);

      notifier.resumePolling();
      async.flushMicrotasks();
      expect(repo.polls, before + 1);
    });
  });

  test('a re-read asked for in the background waits for the return', () {
    fakeAsync((async) {
      final container = makeContainer();
      addTearDown(container.dispose);
      async.flushMicrotasks();
      final notifier = container.read(dashboardProvider.notifier)
        ..pausePolling();
      final before = repo.polls;
      notifier.reread();
      async.flushMicrotasks();
      expect(repo.polls, before);

      notifier.resumePolling();
      async.flushMicrotasks();
      expect(repo.polls, before + 1);
      notifier.reread();
      async.flushMicrotasks();
      expect(repo.polls, before + 2);
    });
  });

  for (final (name, late) in [
    ('answer', (Completer<List<PrinterWithStatus>> c) => c.complete(const [])),
    (
      'failure',
      (Completer<List<PrinterWithStatus>> c) =>
          c.completeError(const NetworkException(AppErrorCode.connectionError)),
    ),
    (
      'expired session',
      (Completer<List<PrinterWithStatus>> c) =>
          c.completeError(const AuthException(AppErrorCode.unauthorized)),
    ),
  ]) {
    test('a late $name to an older poll does not undo a newer roster', () {
      fakeAsync((async) {
        final container = makeContainer();
        addTearDown(container.dispose);
        async.flushMicrotasks();
        final held = repo.held = [];
        container.read(dashboardProvider.notifier)
          ..reread()
          ..reread();
        async.flushMicrotasks();
        held[1].complete(const [
          PrinterWithStatus(printer: Printer(id: 1, name: 'new')),
        ]);
        async.flushMicrotasks();
        late(held[0]);
        async.flushMicrotasks();
        final state = container.read(dashboardProvider);
        expect(state.printers?.single.printer.name, 'new');
        expect(state.error, isNull);
        expect(state.authExpired, isFalse);
      });
    });
  }

  test('an expired session is not undone by an older roster', () {
    fakeAsync((async) {
      final container = makeContainer();
      addTearDown(container.dispose);
      async.flushMicrotasks();
      final held = repo.held = [];
      container.read(dashboardProvider.notifier)
        ..reread()
        ..reread();
      async.flushMicrotasks();
      held[1].completeError(const AuthException(AppErrorCode.unauthorized));
      async.flushMicrotasks();
      held[0].complete(const []);
      async.flushMicrotasks();
      expect(container.read(dashboardProvider).authExpired, isTrue);
    });
  });

  test('a roster that arrives after a newer failure is still shown', () {
    fakeAsync((async) {
      final container = makeContainer();
      addTearDown(container.dispose);
      async.flushMicrotasks();
      final first = container.read(dashboardProvider).poll;
      final held = repo.held = [];
      container.read(dashboardProvider.notifier)
        ..reread()
        ..reread();
      async.flushMicrotasks();
      held[1].completeError(
        const NetworkException(AppErrorCode.connectionError),
      );
      async.flushMicrotasks();
      expect(container.read(dashboardProvider).error, isNotNull);
      expect(container.read(dashboardProvider).poll, first);
      held[0].complete(const [
        PrinterWithStatus(printer: Printer(id: 1, name: 'late')),
      ]);
      async.flushMicrotasks();
      expect(container.read(dashboardProvider).error, isNull);
      expect(container.read(dashboardProvider).printers, hasLength(1));
      // By its number it is older than the newest one asked for.
      expect(container.read(dashboardProvider).poll, first + 1);
      expect(container.read(dashboardProvider.notifier).asked, first + 2);
    });
  });

  test('an answer that comes in the background is left to the return', () {
    fakeAsync((async) {
      final container = makeContainer();
      addTearDown(container.dispose);
      async.flushMicrotasks();
      final held = repo.held = [];
      final notifier = container.read(dashboardProvider.notifier)..reread();
      async.flushMicrotasks();
      notifier.pausePolling();
      held[0].complete(const [
        PrinterWithStatus(printer: Printer(id: 1, name: 'late')),
      ]);
      async.flushMicrotasks();
      expect(container.read(dashboardProvider).printers, isEmpty);

      notifier.resumePolling();
      async.flushMicrotasks();
      held[1].complete(const [
        PrinterWithStatus(printer: Printer(id: 1, name: 'fresh')),
      ]);
      async.flushMicrotasks();
      expect(
        container.read(dashboardProvider).printers?.single.printer.name,
        'fresh',
      );
    });
  });

  for (final (name, late) in [
    (
      'answer',
      (Completer<List<PrinterWithStatus>> c) => c.complete(const [
        PrinterWithStatus(printer: Printer(id: 1, name: 'old')),
      ]),
    ),
    (
      'failure',
      (Completer<List<PrinterWithStatus>> c) =>
          c.completeError(const NetworkException(AppErrorCode.connectionError)),
    ),
    (
      'expired session',
      (Completer<List<PrinterWithStatus>> c) =>
          c.completeError(const AuthException(AppErrorCode.unauthorized)),
    ),
  ]) {
    test('back from the background, an $name asked for before is dropped', () {
      fakeAsync((async) {
        final container = makeContainer();
        addTearDown(container.dispose);
        async.flushMicrotasks();
        final held = repo.held = [];
        final notifier = container.read(dashboardProvider.notifier)..reread();
        async.flushMicrotasks();
        notifier
          ..pausePolling()
          ..resumePolling();
        async.flushMicrotasks();
        late(held[0]);
        async.flushMicrotasks();
        final state = container.read(dashboardProvider);
        expect(state.printers, isEmpty);
        expect(state.error, isNull);
        expect(state.authExpired, isFalse);
        held[1].complete(const [
          PrinterWithStatus(printer: Printer(id: 1, name: 'fresh')),
        ]);
        async.flushMicrotasks();
        expect(
          container.read(dashboardProvider).printers?.single.printer.name,
          'fresh',
        );
      });
    });
  }

  test('gone before its first poll, the dashboard asks nothing', () {
    fakeAsync((async) {
      makeContainer().dispose();
      async.flushMicrotasks();
      expect(repo.polls, 0);
    });
  });

  for (final error in const <AppApiException>[
    NetworkException(AppErrorCode.connectionError),
    AuthException(AppErrorCode.unauthorized),
  ]) {
    test('${error.runtimeType} after the dashboard is gone is dropped', () {
      fakeAsync((async) {
        final container = makeContainer();
        async.flushMicrotasks();
        final held = repo.held = [];
        container.read(dashboardProvider.notifier).reread();
        async.flushMicrotasks();
        container.dispose();
        held.single.completeError(error);
        async.flushMicrotasks();
      });
    });
  }

  test('a dropped socket switches the polling to the fallback rate', () {
    // The behaviour the pause must not break: without a socket, REST is the
    // only source of truth, so it speeds up and pulls at once.
    fakeAsync((async) {
      final container = makeContainer();
      addTearDown(container.dispose);
      async.flushMicrotasks();
      // The retune reacts to a *change*, so the socket has to be up first.
      socket.add(WsConnectionState.connected);
      async.flushMicrotasks();
      final before = repo.polls;

      socket.add(WsConnectionState.disconnected);
      async.flushMicrotasks();

      expect(repo.polls, before + 1);
      async.elapse(pollInterval * 2);
      expect(repo.polls, before + 3);
    });
  });

  test('the socket closing on the way to the background does not restart the '
      'polling', () {
    // Backgrounding closes the socket, which to the retune looks exactly like
    // losing the network. Before the pause was a flag, that re-armed the timer
    // a millisecond after it had been cancelled — and the foreground service,
    // which had just taken over, ended up polling in parallel with the UI.
    fakeAsync((async) {
      final container = makeContainer();
      addTearDown(container.dispose);
      async.flushMicrotasks();
      socket.add(WsConnectionState.connected);
      async.flushMicrotasks();
      final notifier = container.read(dashboardProvider.notifier)
        ..pausePolling();
      final before = repo.polls;

      // What `suspend()` does to the socket on the way to the background.
      socket.add(WsConnectionState.disconnected);
      async.flushMicrotasks();
      async.elapse(pollInterval * 4);

      expect(repo.polls, before);

      // And coming back to the foreground brings it straight back.
      notifier.resumePolling();
      async.flushMicrotasks();
      expect(repo.polls, before + 1);
      async.elapse(pollInterval);
      expect(repo.polls, before + 2);
    });
  });
}
