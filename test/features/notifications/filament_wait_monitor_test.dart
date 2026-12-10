import 'package:bambuddy_mobile/core/notifications/notification_prefs.dart';
import 'package:bambuddy_mobile/core/settings/server_profile.dart';
import 'package:bambuddy_mobile/core/settings/settings_repository.dart';
import 'package:bambuddy_mobile/data/queue_repository.dart';
import 'package:bambuddy_mobile/features/notifications/filament_wait_monitor.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../helpers.dart';

/// The alert for a queued job waiting for filament (#3590), on the real
/// repository over a server answering `GET /queue/todo`.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Map<String, Object?> filament({
    String color = 'Brown',
    bool noStock = false,
    bool short = false,
  }) => {
    'type': 'PLA',
    'color': '#8B4513',
    'color_name': color,
    'no_stock': noStock,
    'short': short,
    'short_trays': <Object>[],
  };

  Map<String, Object?> todo(
    List<Map<String, Object?>> filaments, {
    List<int> jobs = const [5],
    String kind = 'load_filament',
  }) => {
    'count': 1,
    'groups': [
      {
        'printer_id': null,
        'printer_name': 'X1C',
        'target_model': 'X1C',
        'entries': [
          {
            'kind': kind,
            'jobs': [
              for (final id in jobs) {'id': id, 'name': 'Benchy $id'},
            ],
            'filaments': filaments,
          },
        ],
      },
    ],
  };

  late RecordingNotifications notifications;
  late Object? answer;
  late int status;
  late ScriptedAdapter server;
  late Set<String> persisted;

  setUp(() {
    notifications = RecordingNotifications();
    answer = todo([filament()]);
    status = 200;
    server = ScriptedAdapter((_) => jsonReply(answer, status));
    persisted = {};
  });

  FilamentWaitMonitor monitor({
    bool noStockOnly = false,
    bool on = true,
    Future<void> Function(Set<String>)? save,
  }) {
    return FilamentWaitMonitor(
      notifications,
      repo: QueueRepository(testDio()..httpClientAdapter = server),
      prefs: NotificationPrefs(
        enabled: {if (on) NotifEvent.filamentWait},
        filamentWaitNoStockOnly: noStockOnly,
      ),
      initialNotified: persisted,
      persist: save ?? (keys) async => persisted = {...keys},
      l10n: () => en,
    );
  }

  List<(Object?, Object?)> said() => [
    for (final a in notifications.alerts) (a['title'], a['body']),
  ];

  test('a job waiting for a spool says to load it, once', () async {
    final m = monitor();
    await m.check();
    await m.check();

    expect(said(), [
      (
        en.notifEvtFilamentWait,
        en.notifFilamentWaitLoadBody('Benchy 5', 'X1C', 'PLA Brown'),
      ),
    ]);
    expect(persisted, contains('5:load'));
  });

  test('none left in the inventory says so', () async {
    answer = todo([filament(noStock: true)]);

    await monitor().check();

    expect(said(), [
      (
        en.notifFilamentOutOfStockTitle,
        en.notifFilamentWaitNoStockBody('Benchy 5', 'X1C', 'PLA Brown'),
      ),
    ]);
  });

  test('narrowed to none in stock, a spool on the shelf is silent', () async {
    final m = monitor(noStockOnly: true);
    await m.check();
    expect(said(), isEmpty);

    answer = todo([filament(noStock: true)]);
    await m.check();
    expect(said(), hasLength(1));
  });

  test('running out after "load it" is said, restocking is not', () async {
    final m = monitor();
    await m.check();
    answer = todo([filament(noStock: true)]);
    await m.check();
    answer = todo([filament()]);
    await m.check();

    expect(
      [for (final (title, _) in said()) title],
      [en.notifEvtFilamentWait, en.notifFilamentOutOfStockTitle],
    );
  });

  // The server drops a hold while its printers are busy.
  test('a job that left the list and came back is not news', () async {
    final m = monitor();
    await m.check();
    answer = {'count': 0, 'groups': <Object>[]};
    await m.check();
    answer = todo([filament()]);
    await m.check();

    expect(said(), hasLength(1));
  });

  test('a batch waiting together is one alert', () async {
    answer = todo([filament()], jobs: [5, 6, 7]);

    await monitor().check();

    expect(
      said().single.$2,
      en.notifFilamentWaitLoadBody('Benchy 5 +2', 'X1C', 'PLA Brown'),
    );
  });

  test('a spool that is too short is named as short, not missing', () async {
    answer = todo([filament(short: true)]);

    await monitor().check();

    expect(
      said().single.$2,
      en.notifFilamentWaitShortBody(
        'Benchy 5',
        'X1C',
        en.queueTodoShortPlain('PLA Brown'),
      ),
    );
  });

  /// One model job with a separate way for each of [ways], as the server lists
  /// printers that miss equally few filaments.
  Map<String, Object?> either(List<List<Map<String, Object?>>> ways) => {
    'count': ways.length,
    'groups': [
      {
        'printer_id': null,
        'printer_name': 'X1C',
        'entries': [
          for (final filaments in ways)
            {
              'kind': 'load_filament',
              'jobs': [
                {'id': 5, 'name': 'Benchy 5'},
              ],
              'filaments': filaments,
            },
        ],
      },
    ],
  };

  test('two ways to go ahead are one alert naming both', () async {
    answer = either([
      [filament(color: 'Red')],
      [filament(color: 'Blue')],
    ]);

    await monitor().check();

    expect(
      said().single.$2,
      en.notifFilamentWaitLoadBody(
        'Benchy 5',
        'X1C',
        'PLA Red ${en.queueTodoOr} PLA Blue',
      ),
    );
  });

  test('a way the shelf opens is not "out of stock"', () async {
    answer = either([
      [filament(color: 'Red', noStock: true)],
      [filament(color: 'Blue')],
    ]);

    await monitor(noStockOnly: true).check();
    expect(said(), isEmpty);

    await monitor().check();
    expect(said().single, (
      en.notifEvtFilamentWait,
      en.notifFilamentWaitLoadBody('Benchy 5', 'X1C', 'PLA Blue'),
    ));
  });

  test('every way out of stock is, and names them all', () async {
    answer = either([
      [filament(color: 'Red', noStock: true)],
      [filament(color: 'Blue', noStock: true)],
    ]);

    await monitor(noStockOnly: true).check();

    expect(said().single, (
      en.notifFilamentOutOfStockTitle,
      en.notifFilamentWaitNoStockBody(
        'Benchy 5',
        'X1C',
        'PLA Red ${en.queueTodoOr} PLA Blue',
      ),
    ));
  });

  test('one to buy beside one to load names both, marking which', () async {
    answer = todo([
      filament(color: 'Red', noStock: true),
      filament(color: 'Blue'),
    ]);

    await monitor().check();

    expect(
      said().single.$2,
      en.notifFilamentWaitNoStockBody(
        'Benchy 5',
        'X1C',
        'PLA Red (${en.queueTodoNoStock}), PLA Blue',
      ),
    );
  });

  test('one to load beside a short spool names both', () async {
    answer = todo([
      filament(color: 'Red'),
      filament(color: 'Blue', short: true),
    ]);

    await monitor().check();

    expect(
      said().single.$2,
      en.notifFilamentWaitLoadBody('Benchy 5', 'X1C', 'PLA Red, PLA Blue'),
    );
  });

  test('what waits for something else is not about filament', () async {
    for (final kind in ['plate_clear', 'start_staged', 'something_new']) {
      answer = todo([filament()], kind: kind);
      await monitor().check();
    }

    expect(said(), isEmpty);
  });

  test('switched off, nothing is asked', () async {
    await monitor(on: false).check();

    expect(server.requests, isEmpty);
  });

  // An older server reads `todo` as a job id (422) or has no route (404); a 403
  // is the session's refusal, a 500 a bad moment. None of them alerts or throws.
  for (final refusal in [403, 404, 422, 500]) {
    test('a $refusal answer is silent and forgets nothing', () async {
      persisted = {'9:load'};
      answer = {'detail': 'no'};
      status = refusal;

      await monitor().check();

      expect(said(), isEmpty);
      expect(persisted, {'9:load'});
    });
  }

  test('a job is remembered even if posting it fails', () async {
    notifications.failWith = StateError('no channel');

    await expectLater(monitor().check(), throwsStateError);

    expect(persisted, contains('5:load'));
  });

  test('stopped while the server answers, it says and saves nothing', () async {
    final m = monitor();

    final look = m.check();
    m.stop();
    await look;

    expect(said(), isEmpty);
    expect(persisted, isEmpty);
  });

  test('a save that fails is tried again at the next look', () async {
    var failing = true;
    final m = monitor(
      save: (keys) async {
        if (failing) throw StateError('disk');
        persisted = {...keys};
      },
    );
    await expectLater(m.check(), throwsStateError);
    failing = false;

    await m.check();

    expect(said(), hasLength(1));
    expect(persisted, {'5:load'});
  });

  test('a job out of stock takes one place, and stays quiet after', () async {
    final m = monitor();
    await m.check();
    answer = todo([filament(noStock: true)]);
    await m.check();

    expect(persisted, {'5:stock'});
  });

  test('a job still waiting is not pushed out by newer ones', () async {
    persisted = {'1:stock', for (var i = 100; i < 299; i++) '$i:load'};
    answer = todo([filament()], jobs: [1, 5]);

    await monitor().check();

    expect(persisted, hasLength(200));
    expect(persisted, containsAll(['1:stock', '5:load']));
    expect(persisted, isNot(contains('100:load')));
    expect(
      said().single.$2,
      en.notifFilamentWaitLoadBody('Benchy 5', 'X1C', 'PLA Brown'),
    );
  });

  test('a job seen on a quiet look is not pushed out on a later one', () async {
    persisted = {'1:load', for (var i = 100; i < 299; i++) '$i:load'};
    final m = monitor();
    answer = todo([filament()], jobs: [1]);
    await m.check();
    // Its printer is busy, so the list leaves it out while another job alerts.
    answer = todo([filament()]);
    await m.check();

    expect(persisted, contains('1:load'));
    expect(persisted, isNot(contains('100:load')));
  });

  test('the order a quiet look sets survives a restart', () async {
    persisted = {'1:load', for (var i = 100; i < 299; i++) '$i:load'};
    answer = todo([filament()], jobs: [1]);
    await monitor().check();
    // A new service, with job 1's printer now busy.
    answer = todo([filament()]);
    await monitor().check();

    expect(persisted, contains('1:load'));
  });

  test('a look that changes nothing saves nothing', () async {
    persisted = {'5:load'};
    var saves = 0;

    await monitor(save: (_) async => saves++).check();

    expect(saves, 0);
  });

  test('a look still out is not joined by a second', () async {
    final m = monitor();

    await Future.wait([m.check(), m.check()]);

    expect(server.requests, hasLength(1));
    expect(said(), hasLength(1));
  });

  test('running out replaces the alert, another job gets its own', () async {
    final m = monitor();
    await m.check();
    answer = todo([filament(noStock: true)]);
    await m.check();
    answer = todo([filament(noStock: true)], jobs: [6]);
    await m.check();

    final ids = notifications.postedIds;
    expect(ids[1], ids[0]);
    expect(ids[2], isNot(ids[0]));
  });

  test('among alternatives, everything to buy is marked or none is', () async {
    answer = either([
      [filament(color: 'Red', noStock: true), filament(color: 'Blue')],
      [filament(color: 'Green', noStock: true)],
    ]);

    await monitor().check();

    final none = en.queueTodoNoStock;
    expect(
      said().single.$2,
      en.notifFilamentWaitNoStockBody(
        'Benchy 5',
        'X1C',
        'PLA Red ($none), PLA Blue ${en.queueTodoOr} PLA Green ($none)',
      ),
    );
  });

  test('only so many jobs are remembered, the oldest first to go', () async {
    persisted = {for (var i = 100; i < 300; i++) '$i:load'};

    await monitor().check();

    expect(persisted, hasLength(200));
    expect(persisted, contains('5:load'));
    expect(persisted, isNot(contains('100:load')));
  });

  group('what is remembered', () {
    const server = ServerProfile(
      baseUrl: 'http://nas',
      authMode: AuthMode.none,
    );
    late SettingsRepository settings;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      settings = SettingsRepository(await SharedPreferences.getInstance());
      await settings.saveProfile(server);
      await settings.saveNotifiedFilamentWaits({
        '5:load',
      }, serverUrl: server.baseUrl);
    });

    test('survives signing in to the same server again', () async {
      await settings.saveProfile(server);

      expect(settings.loadNotifiedFilamentWaits(), {'5:load'});
    });

    test('goes with the server, whose job ids the next one reuses', () async {
      await settings.saveProfile(
        const ServerProfile(baseUrl: 'http://other', authMode: AuthMode.none),
      );

      expect(settings.loadNotifiedFilamentWaits(), isEmpty);
      // And a late write from the server left behind is refused.
      await settings.saveNotifiedFilamentWaits({
        '6:load',
      }, serverUrl: server.baseUrl);
      expect(settings.loadNotifiedFilamentWaits(), isEmpty);
    });
  });

  group('the preference', () {
    test('is off, and covers every wait, until chosen otherwise', () {
      expect(NotificationPrefs.defaults.isOn(NotifEvent.filamentWait), isFalse);
      expect(NotificationPrefs.defaults.filamentWaitNoStockOnly, isFalse);
      expect(
        NotificationPrefs.decode('{"enabled":[]}').filamentWaitNoStockOnly,
        isFalse,
      );
      expect(
        NotificationPrefs.decode(
          '{"filamentWaitNoStockOnly":"yes"}',
        ).filamentWaitNoStockOnly,
        isFalse,
      );
    });

    test('survives a save', () {
      final saved = NotificationPrefs.defaults.copyWith(
        filamentWaitNoStockOnly: true,
      );

      expect(
        NotificationPrefs.decode(saved.encode()).filamentWaitNoStockOnly,
        isTrue,
      );
    });
  });
}
