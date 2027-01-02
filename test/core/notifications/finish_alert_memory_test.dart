import 'dart:async';

import 'package:bambuddy_mobile/core/notifications/finish_alert_memory.dart';
import 'package:bambuddy_mobile/core/notifications/notification_prefs.dart';
import 'package:bambuddy_mobile/core/notifications/notification_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../helpers.dart';

final _now = DateTime(2026, 8, 15, 12);

PostedAlert _alert({
  NotifEvent event = NotifEvent.printFinished,
  int printerId = 3,
  DateTime? postedAt,
}) => PostedAlert(
  event: event,
  printerId: printerId,
  id: 1000 + printerId,
  title: 'Print finished',
  body: 'Benchy',
  payload: 'printer:$printerId',
  postedAt: postedAt ?? _now,
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late SharedPreferences prefs;
  late FinishAlertMemory memory;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
    memory = FinishAlertMemory(prefs, serverId: 'srv');
  });

  group('FinishAlertMemory', () {
    test(
      'remembers an alert and returns it with a full set of fields',
      () async {
        await memory.remember(_alert());

        final recalled = await memory.recall(3, _now);
        expect(recalled, isNotNull);
        expect(recalled!.id, 1003);
        expect(recalled.event, NotifEvent.printFinished);
        expect(recalled.title, 'Print finished');
        expect(recalled.body, 'Benchy');
        expect(recalled.payload, 'printer:3');
        expect(recalled.postedAt, _now);
      },
    );

    test('keeps a separate entry per printer', () async {
      await memory.remember(_alert(printerId: 1));
      await memory.remember(_alert(printerId: 2));

      expect((await memory.recall(1, _now))!.id, 1001);
      expect((await memory.recall(2, _now))!.id, 1002);
    });

    // A farm finishing a batch: each write is a read of the whole map, a change
    // and a write of the whole map, so two that overlap must not lose one.
    test('alerts landing together are all kept', () async {
      await Future.wait([
        for (var printer = 1; printer <= 8; printer++)
          memory.remember(_alert(printerId: printer)),
      ]);

      expect(
        {for (final a in await memory.recallAll(_now)) a.printerId},
        {1, 2, 3, 4, 5, 6, 7, 8},
      );
    });

    // The service wraps one instance and its photo notifier holds another.
    test('through separate instances as well', () async {
      await Future.wait([
        memory.remember(_alert(printerId: 1)),
        FinishAlertMemory(
          prefs,
          serverId: 'srv',
        ).remember(_alert(printerId: 2)),
        memory.forget(9),
      ]);

      expect(
        {for (final a in await memory.recallAll(_now)) a.printerId},
        {1, 2},
      );
    });

    // One platform call that never answers must not hold up every write
    // behind it for the life of the isolate.
    test('a write that never returns does not block the next one', () async {
      final normal = FinishAlertMemory.writeTimeout;
      FinishAlertMemory.writeTimeout = const Duration(milliseconds: 50);
      addTearDown(() => FinishAlertMemory.writeTimeout = normal);
      final stuck = _StuckOnce(prefs);

      FinishAlertMemory(
        stuck,
        serverId: 'srv',
      ).remember(_alert(printerId: 1)).ignore();
      await FinishAlertMemory(
        stuck,
        serverId: 'srv',
      ).remember(_alert(printerId: 2)).timeout(const Duration(seconds: 2));

      expect((await memory.recall(2, _now))?.printerId, 2);
    });

    // The clock on a write starts with its turn. Started when it was queued,
    // the second one's time is up the moment the stuck first one lets go, and
    // the third runs into it.
    test('the writes behind one that never returns still take turns', () async {
      final normal = FinishAlertMemory.writeTimeout;
      FinishAlertMemory.writeTimeout = const Duration(milliseconds: 50);
      addTearDown(() => FinishAlertMemory.writeTimeout = normal);
      final stuck = _StuckOnce(prefs);

      FinishAlertMemory(
        stuck,
        serverId: 'srv',
      ).remember(_alert(printerId: 1)).ignore();
      await Future.wait([
        FinishAlertMemory(
          stuck,
          serverId: 'srv',
        ).remember(_alert(printerId: 2)),
        FinishAlertMemory(
          stuck,
          serverId: 'srv',
        ).remember(_alert(printerId: 3)),
      ]).timeout(const Duration(seconds: 2));

      expect(
        {for (final a in await memory.recallAll(_now)) a.printerId},
        {2, 3},
      );
    });

    test('events other than print end are not remembered', () async {
      await memory.remember(_alert(event: NotifEvent.printStarted));
      await memory.remember(_alert(event: NotifEvent.maintenanceDue));

      expect(await memory.recall(3, _now), isNull);
    });

    test('an entry older than the window is not returned', () async {
      await memory.remember(_alert());

      expect(
        await memory.recall(3, _now.add(const Duration(minutes: 19))),
        isNotNull,
      );
      expect(
        await memory.recall(3, _now.add(const Duration(minutes: 21))),
        isNull,
      );
    });

    test(
      'a new alert sweeps out expired entries from other printers',
      () async {
        await memory.remember(_alert(printerId: 1));
        await memory.remember(
          _alert(printerId: 2, postedAt: _now.add(const Duration(hours: 1))),
        );

        // Printer 1's entry dropped out when the second one was saved, so it
        // won't come back even in a window counted from its own time.
        expect(await memory.recall(1, _now), isNull);
        expect(
          await memory.recall(2, _now.add(const Duration(hours: 1))),
          isNotNull,
        );
      },
    );

    test('forget removes only the named printer', () async {
      await memory.remember(_alert(printerId: 1));
      await memory.remember(_alert(printerId: 2));

      await memory.forget(1);

      expect(await memory.recall(1, _now), isNull);
      expect(await memory.recall(2, _now), isNotNull);
    });

    test('a corrupted entry in prefs does not crash the read', () async {
      SharedPreferences.setMockInitialValues({
        'finish_alert_last@srv': 'this is not JSON',
      });
      final broken = FinishAlertMemory(
        await SharedPreferences.getInstance(),
        serverId: 'srv',
      );

      expect(await broken.recall(3, _now), isNull);
    });

    test('an entry with an unknown event is skipped, the rest stays', () async {
      SharedPreferences.setMockInitialValues({
        'finish_alert_last@srv':
            '{"1":{"event":"newTypeFromTheFuture","printerId":1,"id":1,'
            '"postedAt":1},'
            '"3":{"event":"printFinished","printerId":3,"id":1003,'
            '"title":"t","body":"b","postedAt":${_now.millisecondsSinceEpoch}}}',
      });
      final mixed = FinishAlertMemory(
        await SharedPreferences.getInstance(),
        serverId: 'srv',
      );

      expect(await mixed.recall(1, _now), isNull);
      expect((await mixed.recall(3, _now))!.id, 1003);
    });
  });

  group('RememberingNotifications', () {
    testWithClock('saves the print-end alert and passes it through', _now, (
      _,
    ) async {
      final inner = RecordingNotifications();
      final service = RememberingNotifications(inner, memory);

      await service.showAlert(
        event: NotifEvent.printFinished,
        printerId: 3,
        id: 1003,
        title: 'Print finished',
        body: 'Benchy',
        payload: 'printer:3',
      );

      expect(inner.postedIds, [1003]);
      expect((await memory.recall(3, _now))!.id, 1003);
    });

    testWithClock(
      'an alert of another type passes through but is not remembered',
      _now,
      (_) async {
        final service = RememberingNotifications(
          RecordingNotifications(),
          memory,
        );

        await service.showAlert(
          event: NotifEvent.printStarted,
          printerId: 3,
          id: 7,
          title: 't',
          body: 'b',
        );

        expect(await memory.recall(3, _now), isNull);
      },
    );

    testWithClock(
      'a post with a photo is already an update — does not re-arm',
      _now,
      (_) async {
        final service = RememberingNotifications(
          RecordingNotifications(),
          memory,
        );

        await service.showAlert(
          event: NotifEvent.printFinished,
          printerId: 3,
          id: 1003,
          title: 't',
          body: 'b',
          picture: const AlertPicture(photoPath: '/tmp/x.png'),
        );

        expect(await memory.recall(3, _now), isNull);
      },
    );

    testWithClock('a quiet re-post is an update too', _now, (_) async {
      final service = RememberingNotifications(
        RecordingNotifications(),
        memory,
      );

      await service.showAlert(
        event: NotifEvent.printFinished,
        printerId: 3,
        id: 1003,
        title: 't',
        body: 'b',
        quiet: true,
      );

      expect(await memory.recall(3, _now), isNull);
    });
  });

  // Both updates re-post everything, so whatever one added has to come back
  // out of the memory for the other — in whichever isolate reads it.
  testWithClock('buttons and photo survive the round trip', _now, (_) async {
    await memory.remember(
      PostedAlert(
        event: NotifEvent.printFinished,
        printerId: 3,
        id: 1003,
        title: 't',
        body: 'b',
        payload: 'outcome:82:ab',
        postedAt: _now,
        actions: const [
          NotificationAction(
            id: 'outcome:good',
            title: 'Good',
            dismisses: false,
          ),
        ],
        picture: const AlertPicture(
          photoPath: '/tmp/p.png',
          thumbnailPath: '/tmp/t.png',
        ),
      ),
    );

    final back = (await memory.entries()).single;
    expect(back.payload, 'outcome:82:ab');
    expect(back.actions.single.id, 'outcome:good');
    expect(back.actions.single.dismisses, isFalse);
    expect(back.picture?.photoPath, '/tmp/p.png');
    expect(back.picture?.thumbnailPath, '/tmp/t.png');
    expect(
      await memory.recallAll(_now),
      isEmpty,
      reason: 'a photo already on it leaves nothing to look for',
    );
  });
}

/// Preferences whose first reload never answers, as a hung platform call.
class _StuckOnce implements SharedPreferences {
  _StuckOnce(this._real);

  final SharedPreferences _real;
  var _stuck = true;

  @override
  Future<void> reload() {
    if (!_stuck) return _real.reload();
    _stuck = false;
    return Completer<void>().future;
  }

  @override
  String? getString(String key) => _real.getString(key);

  @override
  Future<bool> setString(String key, String value) =>
      _real.setString(key, value);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
