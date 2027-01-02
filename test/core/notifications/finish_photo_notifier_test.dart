import 'dart:async';
import 'dart:io';

import 'package:bambuddy_mobile/core/api/ws_messages.dart';
import 'package:bambuddy_mobile/core/models/archive.dart';
import 'package:bambuddy_mobile/core/notifications/finish_alert_memory.dart';
import 'package:bambuddy_mobile/core/notifications/finish_photo_notifier.dart';
import 'package:bambuddy_mobile/core/notifications/notification_prefs.dart';
import 'package:bambuddy_mobile/core/notifications/notification_service.dart';
import 'package:clock/clock.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../helpers.dart';

final _now = DateTime(2026, 8, 15, 12);

Archive _archive({
  int id = 82,
  int? printerId = 3,
  List<String> photos = const [],
  DateTime? completedAt,
  DateTime? createdAt,
}) => testArchive(
  id: id,
  filename: 'a.gcode',
  printName: null,
  printerId: printerId,
  photos: photos,
  // Same moment as the alert by default: this is the print that just finished.
  completedAt: completedAt ?? _now.subtract(const Duration(minutes: 1)),
  createdAt: createdAt,
);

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
  postedAt: postedAt ?? _now.subtract(const Duration(minutes: 1)),
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late SharedPreferences prefs;
  late FinishAlertMemory memory;
  late RecordingNotifications notifications;
  late StreamController<WsArchiveUpdated> frames;

  int archiveFetches = 0;
  int newestFetches = 0;
  int pictureFetches = 0;
  Archive? archive;
  Archive? newest;
  AlertPicture? picture;
  bool enabled = true;

  /// Runs during the picture fetch — where the test slips in whatever the user
  /// might do over those dozen-odd seconds. Awaited: the download takes long
  /// enough for it to have finished, and a write still in the air would only
  /// test which microtask runs first.
  FutureOr<void> Function()? duringPictureFetch;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
    memory = FinishAlertMemory(prefs, serverId: 'srv');
    notifications = RecordingNotifications();
    frames = StreamController<WsArchiveUpdated>.broadcast();
    archiveFetches = 0;
    newestFetches = 0;
    pictureFetches = 0;
    archive = _archive();
    newest = null;
    picture = const AlertPicture(
      photoPath: '/tmp/finish_photo.png',
      thumbnailPath: '/tmp/finish_photo_thumb.png',
    );
    enabled = true;
    duringPictureFetch = null;
  });

  tearDown(() => frames.close());

  /// Starts the notifier, sends a frame and waits for handling to finish.
  Future<FinishPhotoNotifier> send(WsArchiveUpdated frame) async {
    final notifier = FinishPhotoNotifier(
      updates: frames.stream,
      fetchArchive: (id) async {
        archiveFetches++;
        return archive;
      },
      recentArchives: (printerId) async {
        newestFetches++;
        return [if (newest != null) newest!];
      },
      fetchPicture: (_, id, filename) async {
        pictureFetches++;
        await duringPictureFetch?.call();
        return picture;
      },
      notifications: notifications,
      memory: memory,
      isEnabled: () => enabled,
    )..start();
    frames.add(frame);
    // Two turns of the event loop: one to deliver the frame, one for the chain of
    // async handling steps.
    await Future<void>.delayed(Duration.zero);
    await notifier.stop();
    return notifier;
  }

  const photoFrame = WsArchiveUpdated(82, photoAdded: 'finish_1.jpg');

  /// One archive polling pass — what the timer does in the background.
  Future<void> pollOnce({DateTime? at}) async {
    final notifier = FinishPhotoNotifier(
      updates: frames.stream,
      fetchArchive: (id) async {
        archiveFetches++;
        return archive;
      },
      recentArchives: (printerId) async {
        newestFetches++;
        return [if (newest != null) newest!];
      },
      fetchPicture: (_, id, filename) async {
        pictureFetches++;
        await duringPictureFetch?.call();
        return picture;
      },
      notifications: notifications,
      memory: memory,
      isEnabled: () => enabled,
    );
    // The pass reads the clock, so a test that wants it to run later says so
    // here rather than building a notifier with a clock of its own.
    await withClock(Clock.fixed(at ?? clock.now()), notifier.poll);
    await notifier.stop();
  }

  /// A case in this file, on the ambient clock pinned to [_now] — which is what
  /// the fixtures above are dated against.
  void testAt(String description, dynamic Function(TestClock time) body) =>
      testWithClock(description, _now, body);

  group('FinishPhotoNotifier.runForAlert', () {
    testAt('picks the print by completed_at, not by the server order', (_) {
      // The server sorts by created_at, and a reprint reuses the old entry without
      // touching that field — so a file uploaded after it ends up at the head of the
      // list. An uploaded file never printed yet: new entry, no completed_at.
      final justUploaded = Archive(
        id: 90,
        filename: 'new.gcode',
        status: 'uploaded',
        printerId: 3,
        createdAt: _now,
      );
      final reprint = _archive(
        id: 82,
        completedAt: _now.subtract(const Duration(seconds: 30)),
        createdAt: DateTime(2026, 1, 1),
      );

      expect(
        FinishPhotoNotifier.runForAlert([justUploaded, reprint], _alert())?.id,
        82,
      );
    });

    testAt('nothing matches in time → null instead of a random archive', (_) {
      final old = _archive(
        completedAt: _now.subtract(const Duration(hours: 3)),
      );

      expect(FinishPhotoNotifier.runForAlert([old], _alert()), isNull);
    });

    testAt('empty list and archives without completed_at → null', (_) {
      expect(FinishPhotoNotifier.runForAlert(const [], _alert()), isNull);
      const neverPrinted = Archive(
        id: 90,
        filename: 'new.gcode',
        status: 'uploaded',
        printerId: 3,
      );
      expect(
        FinishPhotoNotifier.runForAlert(const [neverPrinted], _alert()),
        isNull,
      );
    });
  });

  group('FinishPhotoNotifier.finishPhotoIn', () {
    testAt('takes the newest server shot, not whichever comes first', (_) {
      // An ordinary shot is appended, an enhanced one from the timelapse is
      // prepended, and a reprint leaves the photos of earlier runs behind.
      const photos = [
        'finish_20260814_101500_aaaa.jpg', // previous run
        'finish_20260815_115900_bbbb.jpg', // this run
      ];

      expect(
        FinishPhotoNotifier.finishPhotoIn(photos),
        'finish_20260815_115900_bbbb.jpg',
      );
    });

    testAt('the enhanced shot (prepended) beats the earlier one', (_) {
      const photos = [
        'finish_20260815_120200_cccc.jpg', // enhanced, put at the head
        'finish_20260815_115900_bbbb.jpg',
      ];

      expect(
        FinishPhotoNotifier.finishPhotoIn(photos),
        'finish_20260815_120200_cccc.jpg',
      );
    });

    testAt('user-uploaded photos do not pass as a printer shot', (_) {
      expect(FinishPhotoNotifier.finishPhotoIn(const ['ab12cd34.jpg']), isNull);
      expect(
        FinishPhotoNotifier.finishPhotoIn(const [
          'ab12cd34.jpg',
          'finish_20260815_115900_bbbb.jpg',
        ]),
        'finish_20260815_115900_bbbb.jpg',
      );
    });

    testAt('empty list → null', (_) {
      expect(FinishPhotoNotifier.finishPhotoIn(const []), isNull);
    });
  });

  // #1898: the outcome question goes onto the print-finished alert while it
  // is on screen. The photo re-posts the same notification, in whichever
  // order the two arrive, so each has to carry what the other added.
  group('outcome buttons on the finished alert', () {
    const buttons = [
      NotificationAction(id: 'outcome:good', title: 'Good', dismisses: false),
      NotificationAction(
        id: 'outcome:reject',
        title: 'Reject',
        dismisses: false,
      ),
    ];

    FinishPhotoNotifier notifier() => FinishPhotoNotifier(
      updates: frames.stream,
      fetchArchive: (id) async => archive,
      recentArchives: (printerId) async => [if (newest != null) newest!],
      fetchPicture: (_, id, filename) async {
        pictureFetches++;
        return picture;
      },
      notifications: notifications,
      memory: memory,
      isEnabled: () => enabled,
    );

    late FinishPhotoNotifier n;
    Future<bool>? outcome;

    Future<bool> addOutcome() async {
      final n = notifier();
      final added = await n.addOutcome(
        archiveId: 82,
        printerId: 3,
        payload: 'outcome:82:ab',
        actions: buttons,
      );
      await n.stop();
      return added;
    }

    testAt('go onto the alert still on screen, quietly', (_) async {
      await memory.remember(_alert());

      expect(await addOutcome(), isTrue);

      final repost = notifications.alerts.single;
      expect(repost['id'], 1003);
      expect(repost['title'], 'Print finished');
      expect(repost['payload'], 'outcome:82:ab');
      expect(repost['actionIds'], ['outcome:good', 'outcome:reject']);
      expect(repost['quiet'], isTrue, reason: 'it already rang once');
    });

    testAt('a dismissed alert leaves the question to its own', (_) async {
      await memory.remember(_alert());
      notifications.alertActive = false;

      expect(await addOutcome(), isFalse);
      expect(notifications.alerts, isEmpty);
    });

    testAt('no alert, or a failed print, asks on its own', (_) async {
      expect(await addOutcome(), isFalse);
      await memory.remember(_alert(event: NotifEvent.printFailed));
      expect(await addOutcome(), isFalse);
      expect(notifications.alerts, isEmpty);
    });

    testAt('an alert from an earlier print is not this one', (_) async {
      await memory.remember(
        _alert(postedAt: _now.subtract(const Duration(minutes: 16))),
      );

      expect(await addOutcome(), isFalse);
    });

    testAt('a photo landing after the buttons keeps them', (_) async {
      await memory.remember(_alert());
      await addOutcome();

      await send(photoFrame);

      final photoRepost = notifications.alerts.last;
      expect(photoRepost['photo'], '/tmp/finish_photo.png');
      expect(photoRepost['actionIds'], ['outcome:good', 'outcome:reject']);
      expect(photoRepost['payload'], 'outcome:82:ab');
    });

    testAt('buttons landing after the photo keep it', (_) async {
      final dir = Directory.systemTemp.createTempSync('finish_photo');
      addTearDown(() => dir.deleteSync(recursive: true));
      final photo = File('${dir.path}/finish.png')..writeAsBytesSync([0]);
      picture = AlertPicture(photoPath: photo.path);
      await memory.remember(_alert());
      await send(photoFrame);

      expect(await addOutcome(), isTrue);

      expect(notifications.alerts.last['photo'], photo.path);
      expect(notifications.alerts.last['actionIds'], hasLength(2));
    });

    // Both updaters are a read, a post and a write of one memory entry. The
    // post is a platform call, so the buttons can be asked for while the
    // photo's post is still in the air; each would then write back an entry
    // built from a read that predates the other's write.
    testAt('buttons asked for while the photo is being posted keep it', (
      _,
    ) async {
      final dir = Directory.systemTemp.createTempSync('finish_photo');
      addTearDown(() => dir.deleteSync(recursive: true));
      final photo = File('${dir.path}/finish.png')..writeAsBytesSync([0]);
      picture = AlertPicture(photoPath: photo.path);
      final slow = _SlowPost(() {
        outcome ??= n.addOutcome(
          archiveId: 82,
          printerId: 3,
          payload: 'outcome:82:ab',
          actions: buttons,
        );
      });
      n = FinishPhotoNotifier(
        updates: frames.stream,
        fetchArchive: (id) async => archive,
        recentArchives: (printerId) async => const [],
        fetchPicture: (_, id, filename) async => picture,
        notifications: slow,
        memory: memory,
        isEnabled: () => enabled,
      )..start();
      await memory.remember(_alert());

      frames.add(photoFrame);
      await Future<void>.delayed(const Duration(milliseconds: 150));
      await n.stop();

      expect(await outcome, isTrue);
      final kept = await memory.recall(3, _now);
      expect(kept?.picture?.photoPath, photo.path);
      expect(kept?.actions, hasLength(2));
      expect(kept?.payload, 'outcome:82:ab');
    });

    // The same race at every offset, with the download and the post both slow
    // enough to land the request inside either, before them and after them.
    testAt('buttons asked for at any moment keep the photo', (_) async {
      final dir = Directory.systemTemp.createTempSync('finish_photo');
      addTearDown(() => dir.deleteSync(recursive: true));
      final photo = File('${dir.path}/finish.png')..writeAsBytesSync([0]);
      final failures = <String>[];

      for (final offset in [
        0,
        1,
        2,
        4,
        8,
        12,
        16,
        19,
        20,
        21,
        24,
        30,
        38,
        41,
        60,
      ]) {
        notifications = _SlowPost(() {}, slowAll: true);
        await memory.forget(3);
        await memory.remember(_alert());
        final n = FinishPhotoNotifier(
          updates: frames.stream,
          fetchArchive: (id) async => archive,
          recentArchives: (printerId) async => const [],
          fetchPicture: (_, id, filename) async {
            await Future<void>.delayed(const Duration(milliseconds: 20));
            return AlertPicture(photoPath: photo.path);
          },
          notifications: notifications,
          memory: memory,
          isEnabled: () => enabled,
        )..start();

        frames.add(photoFrame);
        await Future<void>.delayed(Duration(milliseconds: offset));
        final asked = n.addOutcome(
          archiveId: 82,
          printerId: 3,
          payload: 'outcome:82:ab',
          actions: buttons,
        );
        await asked;
        await Future<void>.delayed(const Duration(milliseconds: 120));
        await n.stop();

        final kept = await memory.recall(3, _now);
        final last = notifications.alerts.isEmpty
            ? null
            : notifications.alerts.last;
        final ok =
            kept?.picture?.photoPath == photo.path &&
            (kept?.actions.length ?? 0) == 2 &&
            last?['photo'] == photo.path &&
            (last?['actionIds'] as List?)?.length == 2;
        if (!ok) {
          failures.add(
            'offset $offset: entry picture=${kept?.picture != null} '
            'actions=${kept?.actions.length}, last post photo=${last?['photo'] != null} '
            'actions=${(last?['actionIds'] as List?)?.length}',
          );
        }
      }

      expect(failures, isEmpty);
    });

    // The other isolate put the buttons on while this one downloaded the
    // photo; re-posting what it read before the download would take them off.
    testAt('buttons added during the photo download survive it', (_) async {
      await memory.remember(_alert());
      duringPictureFetch = () => memory.remember(
        _alert().copyWith(payload: 'outcome:82:ab', actions: buttons),
      );

      await send(photoFrame);

      expect(notifications.alerts.last['actionIds'], hasLength(2));
      expect(notifications.alerts.last['payload'], 'outcome:82:ab');
    });

    // The photo is the app's cache; a post naming a file that is gone is one
    // the platform refuses whole.
    testAt('a photo cleared from the cache is left off, not the buttons', (
      _,
    ) async {
      await memory.remember(_alert());
      await send(photoFrame);

      expect(await addOutcome(), isTrue);

      expect(notifications.alerts.last['photo'], isNull);
      expect(notifications.alerts.last['actionIds'], hasLength(2));
      expect(
        await memory.recallAll(_now),
        hasLength(1),
        reason: 'no photo on it any more, so the poll looks again',
      );
    });
  });

  group('archive polling (the server does not announce an ordinary photo)', () {
    testAt('a photo found by polling lands on the notification', (_) async {
      await memory.remember(_alert());
      newest = _archive(photos: const ['finish_20260815_115900_ab12.jpg']);

      await pollOnce();

      expect(notifications.alerts, hasLength(1));
      expect(notifications.alerts.single['id'], 1003);
      expect(notifications.alerts.single['photo'], '/tmp/finish_photo.png');
    });

    testAt(
      'an archive without a photo → nothing, the entry waits for the next pass',
      (_) async {
        await memory.remember(_alert());
        newest = _archive();

        await pollOnce();

        expect(notifications.alerts, isEmpty);
        expect(pictureFetches, 0);
        expect(await memory.recall(3, _now), isNotNull);
      },
    );

    testAt('once attached, the next pass does nothing', (_) async {
      await memory.remember(_alert());
      newest = _archive(photos: const ['finish_20260815_115900_ab12.jpg']);

      await pollOnce();
      await pollOnce();

      expect(notifications.alerts, hasLength(1));
    });

    testAt('after 15 minutes it stops looking', (_) async {
      await memory.remember(_alert(postedAt: _now));
      newest = _archive(photos: const ['finish_20260815_115900_ab12.jpg']);

      await pollOnce(at: _now.add(const Duration(minutes: 16)));

      expect(
        newestFetches,
        0,
        reason: 'the server will not send anything more for this print',
      );
      expect(notifications.alerts, isEmpty);
    });

    testAt('disabled in settings → no traffic at all', (_) async {
      await memory.remember(_alert());
      newest = _archive();
      enabled = false;

      await pollOnce();

      expect(newestFetches, 0);
      expect(notifications.alerts, isEmpty);
    });
  });

  testAt('attaches the photo to an alert that is still up', (_) async {
    await memory.remember(_alert());

    await send(photoFrame);

    expect(notifications.alerts, hasLength(1));
    final post = notifications.alerts.single;
    expect(post['id'], 1003, reason: 'same id → replacement, not a new one');
    expect(post['event'], NotifEvent.printFinished);
    expect(post['title'], 'Print finished');
    expect(post['body'], 'Benchy');
    expect(post['payload'], 'printer:3');
    expect(post['photo'], '/tmp/finish_photo.png');
    expect(post['thumb'], '/tmp/finish_photo_thumb.png');
  });

  testAt('a failed-print alert gets the photo too', (_) async {
    await memory.remember(_alert(event: NotifEvent.printFailed));

    await send(photoFrame);

    expect(notifications.alerts.single['event'], NotifEvent.printFailed);
  });

  testAt('a frame without photo_added does not even touch the archive', (
    _,
  ) async {
    await memory.remember(_alert());

    await send(const WsArchiveUpdated(82));

    expect(archiveFetches, 0);
    expect(notifications.alerts, isEmpty);
  });

  testAt('disabled in settings → nothing happens', (_) async {
    await memory.remember(_alert());
    enabled = false;

    await send(photoFrame);

    expect(archiveFetches, 0);
    expect(notifications.alerts, isEmpty);
  });

  testAt('no remembered alert → does not create a new notification', (_) async {
    await send(photoFrame);

    expect(notifications.alerts, isEmpty);
    expect(pictureFetches, 0, reason: 'no reason to fetch the picture');
  });

  testAt('an alert older than the window → treated as a different print', (
    _,
  ) async {
    await memory.remember(
      _alert(postedAt: _now.subtract(const Duration(minutes: 45))),
    );

    await send(photoFrame);

    expect(notifications.alerts, isEmpty);
  });

  // A server change drops the memory while the download is still running; the
  // copy the notifier read before it must not be written back for the next
  // server, where printer 3 is another machine.
  testAt('an entry forgotten DURING the fetch is not written back', (_) async {
    await memory.remember(_alert());
    duringPictureFetch = () => memory.forget(3);

    await send(photoFrame);

    expect(notifications.alerts, isEmpty);
    expect(await memory.entries(), isEmpty);
  });

  testAt('a notification dismissed DURING the fetch → also not resurrected', (
    _,
  ) async {
    // The fetch can take a dozen-odd seconds (Dio timeouts plus the retry after a
    // 401), and `onlyAlertOnce` only mutes an update to an existing entry — once
    // cancelled, Android counts the post as new, so it would ring a second time.
    await memory.remember(_alert());
    duringPictureFetch = () => notifications.alertActive = false;

    await send(photoFrame);

    expect(pictureFetches, 1, reason: 'it was still up when this started');
    expect(notifications.alerts, isEmpty);
    expect(await memory.recall(3, _now), isNull);
  });

  testAt('a notification the user dismissed → not resurrected', (_) async {
    await memory.remember(_alert());
    notifications.alertActive = false;

    await send(photoFrame);

    expect(notifications.alerts, isEmpty);
    expect(pictureFetches, 0);
    expect(
      await memory.recall(3, _now),
      isNull,
      reason: 'entry deleted, so the next frame will not resurrect it either',
    );
  });

  testAt(
    'a second frame (enhanced shot) does not post the notification twice',
    (_) async {
      await memory.remember(_alert());

      await send(photoFrame);
      await send(const WsArchiveUpdated(82, photoAdded: 'finish_2.jpg'));

      expect(notifications.alerts, hasLength(1));
    },
  );

  testAt('a failed picture fetch leaves the next frame a chance', (_) async {
    await memory.remember(_alert());
    picture = null;

    await send(photoFrame);
    expect(notifications.alerts, isEmpty);

    picture = const AlertPicture(photoPath: '/tmp/finish_photo.png');
    await send(const WsArchiveUpdated(82, photoAdded: 'finish_2.jpg'));

    expect(notifications.alerts, hasLength(1));
  });

  testAt('an exception on one frame does not kill handling of the rest', (
    _,
  ) async {
    await memory.remember(_alert());
    // Throws before `_handle` enters its own try — this is the case that left a
    // rejected future in the chain, so no later frame was handled at all and
    // `stop()` threw in `onDestroy` before the socket was closed.
    var explode = true;
    final notifier = FinishPhotoNotifier(
      updates: frames.stream,
      fetchArchive: (id) async => archive,
      recentArchives: (printerId) async => [if (newest != null) newest!],
      fetchPicture: (_, id, filename) async => picture,
      notifications: notifications,
      memory: memory,
      isEnabled: () {
        if (explode) throw StateError('prefs unavailable');
        return true;
      },
    )..start();

    frames.add(photoFrame);
    await Future<void>.delayed(Duration.zero);
    expect(notifications.alerts, isEmpty);

    explode = false;
    frames.add(photoFrame);
    await Future<void>.delayed(Duration.zero);

    expect(
      notifications.alerts,
      hasLength(1),
      reason: 'the chain is still alive',
    );
    await expectLater(notifier.stop(), completes);
  });

  testAt(
    'an archive without a printer → does not guess which alert it matches',
    (_) async {
      await memory.remember(_alert());
      archive = _archive(printerId: null);

      await send(photoFrame);

      expect(notifications.alerts, isEmpty);
    },
  );
}

/// A platform whose first post takes a moment, with something to do the moment
/// it begins.
class _SlowPost extends RecordingNotifications {
  _SlowPost(this._whileInTheAir, {this.slowAll = false});

  final void Function() _whileInTheAir;
  final bool slowAll;
  var _first = true;

  @override
  Future<void> showAlert({
    required NotifEvent event,
    required int printerId,
    required int id,
    required String title,
    required String body,
    String? payload,
    List<NotificationAction>? actions,
    AlertPicture? picture,
    bool quiet = false,
    bool silent = false,
  }) async {
    if (_first || slowAll) {
      _first = false;
      _whileInTheAir();
      await Future<void>.delayed(const Duration(milliseconds: 20));
    }
    return super.showAlert(
      event: event,
      printerId: printerId,
      id: id,
      title: title,
      body: body,
      payload: payload,
      actions: actions,
      picture: picture,
      quiet: quiet,
      silent: silent,
    );
  }
}
