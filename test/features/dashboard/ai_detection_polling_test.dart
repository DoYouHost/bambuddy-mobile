import 'dart:async';

import 'package:bambuddy_mobile/core/api/api_exceptions.dart';
import 'package:bambuddy_mobile/core/models/ai_detection.dart';
import 'package:bambuddy_mobile/core/models/liveview_camera.dart';
import 'package:bambuddy_mobile/core/models/printer.dart';
import 'package:bambuddy_mobile/core/models/printer_status.dart';
import 'package:bambuddy_mobile/data/ai_detection_repository.dart';
import 'package:bambuddy_mobile/data/printers_repository.dart';
import 'package:bambuddy_mobile/features/camera/detection_pause.dart';
import 'package:bambuddy_mobile/features/dashboard/ai_detection_providers.dart';
import 'package:bambuddy_mobile/features/dashboard/providers.dart';
import 'package:bambuddy_mobile/features/dashboard/ws_providers.dart';
import 'package:bambuddy_mobile/providers.dart';
import 'package:dio/dio.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers.dart';

const _safe = AiDetection(cls: AiDetectionClass.safe, frameCount: 1);

class _CountingRepo extends AiDetectionRepository {
  _CountingRepo() : super(Dio());

  int polls = 0;
  AiDetectionStatus? answer = const AiDetectionStatus(
    enabled: true,
    perPrinter: {1: _safe},
  );
  Object? error;

  /// Answers the test gives itself, in the order asked.
  List<Completer<AiDetectionStatus?>>? held;

  @override
  Future<AiDetectionStatus?> fetch() async {
    polls++;
    if (error != null) throw error!;
    if (held case final held?) {
      final answer = Completer<AiDetectionStatus?>();
      held.add(answer);
      return answer.future;
    }
    return answer;
  }
}

/// A roster whose re-read brings what the server holds by then.
class _Roster extends FixedDashboard {
  _Roster() : super(_reads(LiveviewCamera.chamber));

  DashboardState onServer = _reads(LiveviewCamera.chamber);
  int reads = 0;

  static DashboardState _reads(LiveviewCamera camera) => DashboardState(
    printers: [
      PrinterWithStatus(
        printer: Printer(id: 1, name: 'H2D', detectionCamera: camera),
      ),
    ],
  );

  void change(LiveviewCamera camera) => onServer = _reads(camera);

  @override
  Future<void> reread() async {
    reads++;
    state = onServer;
  }
}

PrinterStatus _live(LiveviewCamera camera) => PrinterStatus(
  id: 1,
  connected: true,
  cameras: LiveviewCamera.values,
  activeCamera: camera,
);

void main() {
  late _CountingRepo repo;

  ProviderContainer makeContainer() {
    final container = ProviderContainer(
      retry: neverRetry,
      overrides: [
        aiDetectionRepositoryProvider.overrideWithValue(repo),
        fakeServerProfileOverride(),
      ],
    );
    // Auto-dispose: something has to hold the provider the way a print panel
    // does.
    container.listen(aiDetectionProvider, (_, _) {});
    return container;
  }

  setUp(() => repo = _CountingRepo());

  void run(void Function(FakeAsync async, ProviderContainer container) body) {
    fakeAsync((async) {
      final container = makeContainer();
      addTearDown(container.dispose);
      async.flushMicrotasks();
      body(async, container);
    });
  }

  test('detection that is on is polled', () {
    run((async, container) {
      expect(repo.polls, 1);
      expect(container.read(aiDetectionForProvider(1)), _safe);

      async.elapse(aiDetectionPollInterval * 2);
      expect(repo.polls, 3);
    });
  });

  test('detection that is off is asked about once', () {
    repo.answer = const AiDetectionStatus(enabled: false);
    run((async, container) {
      async.elapse(aiDetectionPollInterval * 4);
      expect(repo.polls, 1);
    });
  });

  test('a server without the routes is asked once', () {
    repo.answer = null;
    run((async, container) {
      async.elapse(aiDetectionPollInterval * 4);
      expect(repo.polls, 1);
      expect(container.read(aiDetectionForProvider(1)), isNull);
    });
  });

  test('regained contact asks again, and starts the polling once it is on', () {
    repo.answer = const AiDetectionStatus(enabled: false);
    run((async, container) {
      repo.answer = const AiDetectionStatus(enabled: true);
      container.read(serverContactEpochProvider.notifier).bump();
      async.flushMicrotasks();
      expect(repo.polls, 2);

      async.elapse(aiDetectionPollInterval);
      expect(repo.polls, 3);
    });
  });

  test('switched off on the server, the polling stops', () {
    run((async, container) {
      repo.answer = const AiDetectionStatus(enabled: false);
      async.elapse(aiDetectionPollInterval);
      final after = repo.polls;

      async.elapse(aiDetectionPollInterval * 4);
      expect(repo.polls, after);
      expect(container.read(aiDetectionForProvider(1)), isNull);
    });
  });

  group('the camera detection reads, changed by somebody else', () {
    const chamber = LiveviewCamera.chamber;
    const birdseye = LiveviewCamera.birdseye;
    AiDetectionStatus says(AiDetectionClass cls) => AiDetectionStatus(
      enabled: true,
      perPrinter: {1: AiDetection(cls: cls)},
    );

    void withRoster(
      void Function(
        FakeAsync async,
        ProviderContainer container,
        _Roster roster,
        FixedStatuses statuses,
      )
      body,
    ) => fakeAsync((async) {
      final roster = _Roster();
      final statuses = FixedStatuses({1: _live(chamber)});
      final container = ProviderContainer(
        retry: neverRetry,
        overrides: [
          aiDetectionRepositoryProvider.overrideWithValue(repo),
          fakeServerProfileOverride(),
          dashboardProvider.overrideWith(() => roster),
          printerStatusesProvider.overrideWith(() => statuses),
        ],
      );
      addTearDown(container.dispose);
      container
        ..listen(dashboardProvider, (_, _) {})
        ..listen(printerStatusesProvider, (_, _) {})
        ..listen(aiDetectionProvider, (_, _) {})
        ..listen(detectionPauseProvider(1), (_, _) {});
      async.elapse(aiDetectionPollInterval * 2);
      expect(roster.reads, 0);
      body(async, container, roster, statuses);
    });

    test('the server pauses first: read once, then both agree', () {
      withRoster((async, container, roster, _) {
        roster.change(birdseye);
        repo.answer = says(AiDetectionClass.paused);
        async.elapse(aiDetectionPollInterval * 3);
        expect(roster.reads, 1);
        expect(container.read(detectionPauseProvider(1))?.wanted, birdseye);
      });
    });

    test('changed along with the live view, it is no pause for long', () {
      withRoster((async, container, roster, statuses) {
        statuses.report({1: _live(birdseye)});
        async.flushMicrotasks();
        expect(container.read(detectionPauseProvider(1)), isNotNull);
        roster.change(birdseye);
        async.elapse(aiDetectionPollInterval * 3);
        expect(container.read(detectionPauseProvider(1)), isNull);
        expect(roster.reads, 1);
      });
    });

    test('a detection still starting is no disagreement', () {
      withRoster((async, _, roster, statuses) {
        repo.answer = says(AiDetectionClass.unknown);
        statuses.report({1: _live(birdseye)});
        async.elapse(aiDetectionPollInterval * 3);
        expect(roster.reads, 0);
      });
    });
  });

  test('a late answer to an older poll is dropped', () {
    run((async, container) {
      final held = repo.held = [];
      container.read(aiDetectionProvider.notifier)
        ..refresh()
        ..refresh();
      async.flushMicrotasks();
      held[1].complete(
        const AiDetectionStatus(enabled: true, perPrinter: {1: _safe}),
      );
      async.flushMicrotasks();
      held[0].complete(
        const AiDetectionStatus(
          enabled: true,
          perPrinter: {1: AiDetection(cls: AiDetectionClass.paused)},
        ),
      );
      async.flushMicrotasks();
      expect(container.read(aiDetectionForProvider(1)), _safe);
    });
  });

  test('pull-to-refresh asks now', () {
    repo.answer = const AiDetectionStatus(enabled: false);
    run((async, container) {
      container.read(aiDetectionProvider.notifier).refresh();
      async.flushMicrotasks();
      expect(repo.polls, 2);
    });
  });

  for (final (name, hide, show) in [
    (
      'another tab',
      (DashboardWatched w) => w.setOnScreen(false),
      (DashboardWatched w) => w.setOnScreen(true),
    ),
    (
      'the background',
      (DashboardWatched w) => w.setForeground(false),
      (DashboardWatched w) => w.setForeground(true),
    ),
  ]) {
    test('$name stops the polling, coming back catches up at once', () {
      run((async, container) {
        final watched = container.read(dashboardWatchedProvider.notifier);
        hide(watched);
        final before = repo.polls;
        async.elapse(aiDetectionPollInterval * 4);
        expect(repo.polls, before);

        show(watched);
        async.flushMicrotasks();
        expect(repo.polls, before + 1);
        async.elapse(aiDetectionPollInterval);
        expect(repo.polls, before + 2);
      });
    });
  }

  test('in the background, coming back to another tab stays silent', () {
    run((async, container) {
      final watched = container.read(dashboardWatchedProvider.notifier);
      watched.setOnScreen(false);
      watched.setForeground(false);
      final before = repo.polls;

      watched.setForeground(true);
      async.elapse(aiDetectionPollInterval * 2);
      expect(repo.polls, before);
    });
  });

  test('born while nobody watches the dashboard, it asks nothing', () {
    fakeAsync((async) {
      final container = ProviderContainer(
        retry: neverRetry,
        overrides: [
          aiDetectionRepositoryProvider.overrideWithValue(repo),
          fakeServerProfileOverride(),
        ],
      );
      addTearDown(container.dispose);
      container.read(dashboardWatchedProvider.notifier).setOnScreen(false);
      container.listen(aiDetectionProvider, (_, _) {});
      async.elapse(aiDetectionPollInterval * 2);
      expect(repo.polls, 0);

      container.read(dashboardWatchedProvider.notifier).setOnScreen(true);
      async.flushMicrotasks();
      expect(repo.polls, 1);
    });
  });

  test('a failed poll keeps the last answer and the polling', () {
    run((async, container) {
      repo.error = const NetworkException(AppErrorCode.serverUnreachable);
      async.elapse(aiDetectionPollInterval);
      expect(container.read(aiDetectionForProvider(1)), _safe);

      repo.error = null;
      final before = repo.polls;
      async.elapse(aiDetectionPollInterval);
      expect(repo.polls, before + 1);
    });
  });
}
