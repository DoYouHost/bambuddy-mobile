import 'dart:async';
import 'dart:convert';

import 'package:bambuddy_mobile/core/api/api_exceptions.dart';
import 'package:bambuddy_mobile/core/models/spoolbuddy_device.dart';
import 'package:bambuddy_mobile/data/spoolbuddy_repository.dart';
import 'package:bambuddy_mobile/features/settings/spoolbuddy_providers.dart';
import 'package:bambuddy_mobile/providers.dart';
import 'package:dio/dio.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers.dart';

/// Records the writes and answers each only when the test says so.
class _Repo extends SpoolBuddyRepository {
  _Repo() : super(Dio());

  List<SpoolBuddyDevice> list = const [
    SpoolBuddyDevice(deviceId: 'a', scanStartWeight: 20),
    SpoolBuddyDevice(deviceId: 'b', scanStartWeight: 100),
    SpoolBuddyDevice(deviceId: 'old'),
  ];
  final writes = <(String, int)>[];
  final answers = <Completer<int>>[];
  var reads = 0;

  /// Holds every read open until completed.
  Completer<void>? gate;
  var unreadable = false;

  @override
  Future<List<SpoolBuddyDevice>> devices() async {
    reads++;
    await gate?.future;
    if (unreadable) {
      throw const NetworkException(AppErrorCode.serverUnreachable);
    }
    return list;
  }

  @override
  Future<int> setScanStartWeight(String deviceId, int grams) {
    writes.add((deviceId, grams));
    final answer = Completer<int>();
    answers.add(answer);
    return answer.future;
  }
}

const _debounce = ScanStartWeightNotifier.debounce;

void main() {
  test('a tap steps by five within what the server takes', () {
    expect(stepScanStartWeight(20, up: true), 25);
    expect(stepScanStartWeight(20, up: false), 15);
    expect(stepScanStartWeight(5, up: false), 5);
    expect(stepScanStartWeight(250, up: true), 250);
    expect(stepScanStartWeight(22, up: true), 25);
    expect(stepScanStartWeight(22, up: false), 20);
    expect(stepScanStartWeight(0, up: false), 5);
    expect(stepScanStartWeight(-7, up: true), 5);
    expect(stepScanStartWeight(999, up: false), 250);
    expect(stepScanStartWeight(999, up: true), 250);
  });

  /// Runs [body] on fake time with the device list loaded and listened to.
  void run(
    void Function(
      FakeAsync time,
      ProviderContainer container,
      _Repo repo,
      List<SpoolBuddyDevice> Function() devices,
    )
    body, {
    bool listening = true,
  }) {
    fakeAsync((time) {
      final repo = _Repo();
      final container = ProviderContainer(
        retry: neverRetry,
        overrides: [
          serverProfileProvider.overrideWith(
            () => SwitchableProfile.at('http://a.lan'),
          ),
          spoolbuddyRepositoryProvider.overrideWithValue(repo),
        ],
      );
      final list = container.listen(spoolbuddyDevicesProvider, (_, _) {});
      final edits = listening
          ? container.listen(scanStartWeightProvider, (_, _) {})
          : null;
      time.flushMicrotasks();
      body(time, container, repo, () => list.read().requireValue);
      edits?.close();
      container.dispose();
    });
  }

  ScanStartWeightNotifier notifier(ProviderContainer c) =>
      c.read(scanStartWeightProvider.notifier);
  ScanWeightEdit? edit(ProviderContainer c, [String id = 'a']) =>
      c.read(scanStartWeightProvider)[id];

  test('only a device whose server has the setting is offered', () {
    run((time, container, repo, devices) {
      expect(container.read(scanWeightDevicesProvider).map((d) => d.deviceId), [
        'a',
        'b',
      ]);
    });
  });

  test('a device from an older server is never written to', () {
    run((time, container, repo, devices) {
      notifier(container).step(devices()[2], up: true);
      time.elapse(_debounce);
      expect(repo.writes, isEmpty);
      expect(edit(container, 'old'), isNull);
    });
  });

  test('taps are collected and only the last value is sent', () {
    run((time, container, repo, devices) {
      notifier(container).step(devices().first, up: true);
      time.elapse(const Duration(milliseconds: 200));
      notifier(container).step(devices().first, up: true);
      expect(edit(container)?.draft, 30);
      time.elapse(const Duration(milliseconds: 299));
      expect(repo.writes, isEmpty);
      time.elapse(const Duration(milliseconds: 1));
      expect(repo.writes, [('a', 30)]);
      // Shown until the server has confirmed it.
      expect(edit(container)?.draft, 30);

      repo.answers.single.complete(30);
      time.flushMicrotasks();
      expect(edit(container)?.draft, isNull);
      expect(edit(container)?.result, ScanWeightResult.saved);
      expect(devices().first.scanStartWeight, 30);
      time.elapse(ScanStartWeightNotifier.savedShownFor);
      expect(edit(container)?.result, isNull);
    });
  });

  test('a tap at the limit sends nothing', () {
    run((time, container, repo, devices) {
      notifier(container).step(
        const SpoolBuddyDevice(deviceId: 'a', scanStartWeight: 250),
        up: true,
      );
      notifier(container).step(
        const SpoolBuddyDevice(deviceId: 'b', scanStartWeight: 5),
        up: false,
      );
      time.elapse(_debounce);
      expect(repo.writes, isEmpty);
    });
  });

  test('a late answer of an older save leaves the newer draft alone', () {
    run((time, container, repo, devices) {
      notifier(container).step(devices().first, up: true);
      time.elapse(_debounce);
      notifier(container).step(devices().first, up: true);
      repo.answers.first.complete(25);
      time.flushMicrotasks();
      expect(edit(container)?.draft, 30);
      expect(edit(container)?.result, isNull);
      expect(devices().first.scanStartWeight, 20);
      time.elapse(_debounce);
      expect(repo.writes, [('a', 25), ('a', 30)]);
    });
  });

  test(
    'an older save that fails under a newer tap is logged as not shown',
    () async {
      final recorder = testRecorder();
      addTearDown(recorder.discard);
      await recorder.start();
      run((time, container, repo, devices) {
        notifier(container).step(devices().first, up: true);
        time.elapse(_debounce);
        notifier(container).step(devices().first, up: true);
        repo.answers.first.completeError(
          const ApiException(AppErrorCode.badResponse, statusCode: 500),
        );
        time.flushMicrotasks();
        expect(edit(container)?.draft, 30);
      });
      final failure = const LineSplitter()
          .convert(await recorder.stop())
          .map((line) => jsonDecode(line) as Map<String, dynamic>)
          .singleWhere((row) => row['evt'] == 'action_failed');
      expect(failure['action'], 'spoolbuddy.weight');
      expect(failure['shown'], isFalse);
    },
  );

  test('a save waits for the one before it', () {
    run((time, container, repo, devices) {
      notifier(container).step(devices().first, up: true);
      time.elapse(_debounce);
      notifier(container).step(devices().first, up: true);
      time.elapse(_debounce);
      expect(repo.writes, [('a', 25)]);
      repo.answers.first.completeError(
        const ApiException(AppErrorCode.forbidden),
      );
      time.flushMicrotasks();
      expect(repo.writes, [('a', 25), ('a', 30)]);
      expect(edit(container)?.draft, 30);
    });
  });

  test('a failed save rolls back and says so', () {
    run((time, container, repo, devices) {
      notifier(container).step(devices().first, up: true);
      time.elapse(_debounce);
      const failure = ApiException(AppErrorCode.forbidden);
      repo.answers.single.completeError(failure);
      time.flushMicrotasks();
      expect(edit(container)?.draft, isNull);
      expect(edit(container)?.result, ScanWeightResult.failed);
      expect(edit(container)?.error, failure);
      expect(devices().first.scanStartWeight, 20);
      expect(repo.reads, 2);
      time.elapse(ScanStartWeightNotifier.failureShownFor);
      expect(edit(container)?.result, isNull);
    });
  });

  test('a bug is rolled back and rethrown', () {
    final errors = <Object>[];
    runZonedGuarded(() {
      run((time, container, repo, devices) {
        notifier(container).step(devices().first, up: true);
        time.elapse(_debounce);
        repo.answers.single.completeError(StateError('boom'));
        time.flushMicrotasks();
        expect(edit(container)?.draft, isNull);
        expect(edit(container)?.error, isNull);
      });
    }, (e, _) => errors.add(e));
    expect(errors, [isA<StateError>()]);
  });

  test('a bug in a save that another one waits for is rethrown too', () {
    final errors = <Object>[];
    runZonedGuarded(() {
      run((time, container, repo, devices) {
        notifier(container).step(devices().first, up: true);
        time.elapse(_debounce);
        notifier(container).step(devices().first, up: true);
        time.elapse(_debounce);
        repo.answers.first.completeError(StateError('boom'));
        time.flushMicrotasks();
        expect(repo.writes, hasLength(2));
      });
    }, (e, _) => errors.add(e));
    expect(errors, [isA<StateError>()]);
  });

  test('leaving the screen right after a tap still saves', () {
    run(listening: false, (time, container, repo, devices) {
      final edits = container.listen(scanStartWeightProvider, (_, _) {});
      notifier(container).step(devices().first, up: true);
      edits.close();
      time.elapse(_debounce);
      expect(repo.writes, [('a', 25)]);
      repo.answers.single.complete(25);
      time.flushMicrotasks();
      expect(edit(container)?.draft, isNull);
    });
  });

  for (final listening in [true, false]) {
    test('a server change drops the pending save '
        '(${listening ? 'screen open' : 'screen left'})', () {
      run(listening: false, (time, container, repo, devices) {
        final edits = container.listen(scanStartWeightProvider, (_, _) {});
        notifier(container).step(devices().first, up: true);
        if (!listening) edits.close();
        (container.read(serverProfileProvider.notifier) as SwitchableProfile)
            .moveTo('http://b.lan');
        time.elapse(_debounce);
        expect(repo.writes, isEmpty);
        expect(edit(container)?.draft, isNull);
      });
    });
  }

  test('an answer from the server that was left changes nothing', () {
    run((time, container, repo, devices) {
      notifier(container).step(devices().first, up: true);
      time.elapse(_debounce);
      (container.read(serverProfileProvider.notifier) as SwitchableProfile)
          .moveTo('http://b.lan');
      time.flushMicrotasks();
      repo.answers.single.complete(25);
      time.flushMicrotasks();
      expect(edit(container), isNull);
      expect(devices().first.scanStartWeight, 20);
    });
  });

  test('a list that could not be read again is retried after a save', () {
    run((time, container, repo, devices) {
      repo.unreadable = true;
      container.invalidate(spoolbuddyDevicesProvider);
      time.elapse(Duration.zero);
      expect(container.read(spoolbuddyDevicesProvider).hasError, isTrue);

      repo.unreadable = false;
      notifier(container).step(devices().first, up: true);
      time.elapse(_debounce);
      repo.answers.single.complete(25);
      time.elapse(Duration.zero);
      expect(repo.reads, 3);
    });
  });

  test(
    'a list being read again is read once more, showing the saved value',
    () {
      run((time, container, repo, devices) {
        notifier(container).step(devices().first, up: true);
        time.elapse(_debounce);
        repo.gate = Completer();
        container.invalidate(spoolbuddyDevicesProvider);
        time.flushMicrotasks();
        repo.answers.single.complete(25);
        time.elapse(Duration.zero);
        // Asked again: the read under way may predate the write.
        expect(repo.reads, 3);
        // Meanwhile the saved weight is the one shown and stepped from.
        expect(edit(container)?.draft ?? devices().first.scanStartWeight, 25);
        notifier(container).step(devices().first, up: true);
        expect(edit(container)?.draft, 30);
      });
    },
  );

  test('a list nobody shows is not read for a late answer', () {
    fakeAsync((time) {
      final repo = _Repo();
      final container = ProviderContainer(
        overrides: [
          serverProfileProvider.overrideWith(
            () => SwitchableProfile.at('http://a.lan'),
          ),
          spoolbuddyRepositoryProvider.overrideWithValue(repo),
        ],
      );
      notifier(container).step(repo.list.first, up: true);
      time.elapse(_debounce);
      repo.answers.single.complete(25);
      time.flushMicrotasks();
      expect(repo.reads, 0);
      container.dispose();
    });
  });

  test('closing the app drops the pending save and leaves no timer', () {
    fakeAsync((time) {
      final repo = _Repo();
      final container = ProviderContainer(
        overrides: [
          serverProfileProvider.overrideWith(
            () => SwitchableProfile.at('http://a.lan'),
          ),
          spoolbuddyRepositoryProvider.overrideWithValue(repo),
        ],
      );
      notifier(container).step(repo.list.first, up: true);
      notifier(container).step(repo.list[1], up: true);
      notifier(container).step(repo.list.first, up: true);
      // One per device: a new tap replaces the pending one.
      expect(time.nonPeriodicTimerCount, 2);
      container.dispose();
      expect(time.nonPeriodicTimerCount, 0);
      time.elapse(_debounce);
      expect(repo.writes, isEmpty);
    });
  });

  test('two devices are saved apart', () {
    run((time, container, repo, devices) {
      notifier(container).step(devices()[0], up: true);
      notifier(container).step(devices()[1], up: false);
      time.elapse(_debounce);
      expect(repo.writes, [('a', 25), ('b', 95)]);
      repo.answers[1].complete(95);
      time.flushMicrotasks();
      expect(edit(container, 'a')?.draft, 25);
      expect(edit(container, 'b')?.result, ScanWeightResult.saved);
    });
  });
}
