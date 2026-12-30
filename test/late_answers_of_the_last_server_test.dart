import 'dart:async';

import 'package:bambuddy_mobile/core/api/api_client.dart';
import 'package:bambuddy_mobile/core/api/capabilities/server_flavor.dart';
import 'package:bambuddy_mobile/core/models/inventory.dart';
import 'package:bambuddy_mobile/core/models/project.dart';
import 'package:bambuddy_mobile/core/models/queue_settings.dart';
import 'package:bambuddy_mobile/data/smart_plugs_repository.dart';
import 'package:bambuddy_mobile/features/admin/api_keys_providers.dart';
import 'package:bambuddy_mobile/features/admin/groups_providers.dart';
import 'package:bambuddy_mobile/features/admin/users_providers.dart';
import 'package:bambuddy_mobile/features/announcements/announcements_providers.dart';
import 'package:bambuddy_mobile/features/archive/archive_providers.dart';
import 'package:bambuddy_mobile/features/dashboard/firmware_providers.dart';
import 'package:bambuddy_mobile/features/dashboard/skip_objects_providers.dart';
import 'package:bambuddy_mobile/features/dashboard/smart_plugs_providers.dart';
import 'package:bambuddy_mobile/features/files/file_manager_providers.dart';
import 'package:bambuddy_mobile/features/inventory/inventory_providers.dart';
import 'package:bambuddy_mobile/features/maintenance/maintenance_providers.dart';
import 'package:bambuddy_mobile/features/pipelines/pipelines_providers.dart';
import 'package:bambuddy_mobile/features/projects/projects_providers.dart';
import 'package:bambuddy_mobile/features/queue/queue_history.dart';
import 'package:bambuddy_mobile/features/queue/queue_providers.dart';
import 'package:bambuddy_mobile/features/settings/queue_settings_providers.dart';
import 'package:bambuddy_mobile/features/stats/stats_providers.dart';
import 'package:bambuddy_mobile/providers.dart';
import 'package:clock/clock.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show ProviderListenable;
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'helpers.dart';

Map<String, Object?> _print(int id) => {
  'id': id,
  'filename': 'a.3mf',
  'file_path': 'a.3mf',
  'file_size': 1,
  'status': 'completed',
  'created_at': '2026-12-01T10:00:00',
};

/// Every row the lists below need; [first] is the id of the first one, so that
/// a row put back on the other server's list shows.
Object? _answer(String path, int first) {
  if (path.endsWith('/smart-plugs/')) {
    return [
      {'id': 1, 'name': 'Plug', 'enabled': true},
    ];
  }
  if (path.endsWith('/queue/duplicate')) {
    return const {'created_ids': <Object>[], 'skipped_count': 0};
  }
  if (path.endsWith('/projects/1')) return const {'id': 1, 'name': 'P'};
  if (path.endsWith('/queue/') || path.endsWith('/projects/')) {
    return [
      for (final id in [first, first + 1])
        {'id': id, 'name': 'Row $id', 'status': 'pending', 'position': id},
    ];
  }
  if (path.endsWith('/archives/')) {
    return [_print(first)];
  }
  if (path.endsWith('/favorite')) {
    return _print(2);
  }
  if (path.endsWith('/announcements')) {
    return {
      'visible': true,
      'announcements': [
        for (final id in ['x', 'y'])
          {'id': id, 'texts': const <String, Object>{}},
      ],
    };
  }
  if (path.endsWith('/settings') || path.endsWith('/settings/')) {
    return {QueueSetting.values.first.key: first == 1};
  }
  if (path.endsWith('/maintenance/printers/1/log')) {
    return {
      'items': [
        {'id': first, 'item_name': 'Row $first'},
      ],
      'total': 5,
    };
  }
  if (path.contains('/analysis/failures')) return {'total_prints': first * 10};
  if (path.endsWith('/pipeline-runs')) {
    return {'runs': const <Object>[], 'total': 5};
  }
  const lists = [
    '/users',
    '/groups',
    '/api-keys',
    '/folders',
    '/files',
    '/types',
    '/overview',
    '/spools',
  ];
  if (lists.any((l) => path.contains(l))) return const <Object>[];
  return const <String, Object?>{};
}

class _Server implements HttpClientAdapter {
  _Server(this.answer);

  final Future<ResponseBody> Function(RequestOptions r) answer;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<List<int>>? requestStream,
    Future<void>? cancelFuture,
  ) => answer(options);

  @override
  void close({bool force = false}) {}
}

void main() {
  late SwitchableProfile profile;
  late ProviderContainer c;

  /// Set to hold what server A is asked from then on.
  Completer<void>? held;
  late int heldRequests;
  late int writesToB;

  /// What each server was asked, in order.
  late Map<String, List<String>> asked;
  late bool refusesWritesOnB;

  /// Whether the late answer is a failure.
  late bool fails;

  Dio serverOf(String host) =>
      Dio(BaseOptions(baseUrl: host))
        ..httpClientAdapter = _Server((r) async {
          asked[host]!.add('${r.method} ${r.path.split('/v1').last}');
          if (host == 'http://b.lan' && r.method != 'GET') {
            writesToB++;
            if (refusesWritesOnB) return jsonReply(const {'detail': 'no'}, 500);
          }
          final gate = held;
          if (host == 'http://a.lan' && gate != null) {
            heldRequests++;
            await gate.future;
            if (fails) return jsonReply(const {'detail': 'late'}, 500);
          }
          if (r.method == 'PUT' && r.path.contains('/settings')) {
            return jsonReply({QueueSetting.values.first.key: false});
          }
          return jsonReply(_answer(r.path, host == 'http://a.lan' ? 1 : 2));
        });

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    held = null;
    heldRequests = 0;
    writesToB = 0;
    asked = {'http://a.lan': [], 'http://b.lan': []};
    refusesWritesOnB = false;
    fails = true;
    profile = SwitchableProfile.at('http://a.lan');
    c = ProviderContainer(
      retry: neverRetry,
      overrides: [
        sharedPreferencesProvider.overrideWithValue(
          await SharedPreferences.getInstance(),
        ),
        serverProfileProvider.overrideWith(() => profile),
        inventoryBackendOverride(),
        apiClientProvider.overrideWith((ref) {
          final now = ref.watch(serverProfileProvider)!;
          return ApiClient(
            profile: now,
            credentials: InMemoryCredentialsStore(),
            dio: serverOf(now.baseUrl),
          );
        }),
      ],
    );
    addTearDown(c.dispose);
  });

  final cases =
      <String, (ProviderListenable<Object?>, Future<void> Function())>{
        'the settings': (
          serverSettingsProvider,
          () => c.read(serverSettingsProvider.notifier).refresh(),
        ),
        'the queue': (
          queueProvider,
          () => c.read(queueProvider.notifier).refresh(),
        ),
        'a job deleted from the queue': (
          queueProvider,
          () => c.read(queueProvider.notifier).delete(1),
        ),
        'a queue put in order': (
          queueProvider,
          () => c.read(queueProvider.notifier).reorder(1, 0),
        ),
        'the skipped jobs': (
          queueSkippedProvider,
          () => c.read(queueSkippedProvider.notifier).refresh(),
        ),
        'the queue history': (
          queueHistoryProvider,
          () => c.read(queueHistoryProvider.notifier).refresh(),
        ),
        'the maintenance': (
          maintenanceOverviewProvider,
          () => c.read(maintenanceOverviewProvider.notifier).refresh(),
        ),
        'the maintenance types': (
          maintenanceTypesProvider,
          () => c.read(maintenanceTypesProvider.notifier).refresh(),
        ),
        'the maintenance log': (
          maintenanceLogProvider(1),
          () => c.read(maintenanceLogProvider(1).notifier).refresh(),
        ),
        'the files': (
          fileManagerProvider,
          () => c.read(fileManagerProvider.notifier).refresh(),
        ),
        'an opened folder': (
          fileManagerProvider,
          () => c.read(fileManagerProvider.notifier).openFolder(3),
        ),
        'a file search': (
          fileManagerProvider,
          () => c.read(fileManagerProvider.notifier).setQuery('cube'),
        ),
        'the projects': (
          projectsListProvider,
          () => c.read(projectsListProvider.notifier).refresh(),
        ),
        'a deleted project': (
          projectsListProvider,
          () => c.read(projectsListProvider.notifier).delete(1),
        ),
        'a saved project': (
          projectDetailProvider(1),
          () => c
              .read(projectDetailProvider(1).notifier)
              .save(const ProjectUpdate(name: 'P')),
        ),
        'a smart plug': (
          smartPlugsProvider,
          () => c
              .read(smartPlugsProvider.notifier)
              .control(1, SmartPlugAction.on),
        ),
        'the objects to skip': (
          skipObjectsProvider(1),
          () => c.read(skipObjectsProvider(1).notifier).refresh(),
        ),
        'the firmware': (
          firmwareProvider,
          () => c.read(firmwareProvider.notifier).refresh(),
        ),
        'the inventory': (
          inventoryProvider,
          () => c.read(inventoryProvider.notifier).refresh(),
        ),
        'the announcements': (
          announcementsProvider,
          () => c.read(announcementsProvider.notifier).refresh(),
        ),
        'the users': (
          usersListProvider,
          () => c.read(usersListProvider.notifier).refresh(),
        ),
        'the groups': (
          groupsListProvider,
          () => c.read(groupsListProvider.notifier).refresh(),
        ),
        'the API keys': (
          apiKeysListProvider,
          () => c.read(apiKeysListProvider.notifier).refresh(),
        ),
        'the statistics': (
          statsProvider,
          () => c.read(statsProvider.notifier).refresh(),
        ),
        'a favourite print': (
          archiveProvider,
          () => c.read(archiveProvider.notifier).toggleFavorite(1),
        ),
        'a deleted print': (
          archiveProvider,
          () => c.read(archiveProvider.notifier).delete(1, purgeStats: false),
        ),
      };

  const rowsNeeded = {
    'a job deleted from the queue',
    'a queue put in order',
    'a deleted project',
    'a favourite print',
    'a deleted print',
  };
  for (final MapEntry(key: what, value: (provider, act)) in cases.entries) {
    for (final late in ['a failure', 'an answer']) {
      test('$what: $late that comes late changes nothing on the new '
          'server', () async {
        fails = late == 'a failure';
        c.listen(provider, (_, _) {});
        await pumpEventQueue(times: 50);
        if (c.read(provider) case final AsyncValue<Object?> before) {
          expect(before.hasError, isFalse, reason: '${before.error}');
          expect(before.hasValue, isTrue);
          if (rowsNeeded.contains(what)) {
            expect(before.value, isNotEmpty, reason: 'rows were not read');
          }
        }

        held = Completer<void>();
        final acting = act();
        await pumpEventQueue(times: 50);
        expect(heldRequests, greaterThan(0), reason: 'nothing was asked');

        profile.moveTo('http://b.lan');
        c.read(provider);
        await pumpEventQueue(times: 50);
        final shown = c.read(provider);
        held!.complete();
        await acting;
        await pumpEventQueue(times: 50);
        expect(c.read(provider), same(shown));
      });
    }
  }

  test(
    'settings saved on the server the app has left are not adopted',
    () async {
      c.listen(serverSettingsProvider, (_, _) {});
      await c.read(serverSettingsProvider.future);
      final last = c.read(serverSettingsRepositoryProvider);
      final settings = c.read(serverSettingsProvider.notifier);
      settings.adopt(const {'flag': 'a'}, from: last);
      expect(c.read(serverSettingsProvider).value, {'flag': 'a'});

      profile.moveTo('http://b.lan');
      await c.read(serverSettingsProvider.future);
      final shown = c.read(serverSettingsProvider);
      settings.adopt(const {'flag': 'late'}, from: last);
      expect(c.read(serverSettingsProvider), same(shown));
    },
  );

  for (final refused in [false, true]) {
    test('a queue setting ${refused ? 'refused' : 'saved'} on the server the '
        'app has left leaves the new one alone', () async {
      final setting = QueueSetting.values.first;
      Object? shown() => c.read(queueSettingsProvider).value?.values[setting];
      c.listen(queueSettingsProvider, (_, _) {});
      await c.read(queueSettingsProvider.future);
      expect(shown(), isTrue);

      fails = refused;
      held = Completer<void>();
      final saving = c.read(queueSettingsProvider.notifier).set(setting, false);
      await pumpEventQueue(times: 50);
      expect(heldRequests, greaterThan(0));
      profile.moveTo('http://b.lan');
      c.read(queueSettingsProvider);
      await pumpEventQueue(times: 50);
      final before = c.read(queueSettingsProvider);
      expect(shown(), isFalse);
      held!.complete();
      await saving;
      await pumpEventQueue(times: 50);
      expect(c.read(queueSettingsProvider), same(before));

      // A refusal here goes back to what this server said.
      refusesWritesOnB = true;
      await c.read(queueSettingsProvider.notifier).set(setting, true);
      expect(shown(), isFalse);
    });
  }

  for (final refused in [false, true]) {
    test('a queue setting ${refused ? 'refused' : 'saved'} while the same '
        'server was pulled again is still what the row shows', () async {
      final setting = QueueSetting.values.first;
      Object? shown() => c.read(queueSettingsProvider).value?.values[setting];
      c.listen(queueSettingsProvider, (_, _) {});
      await c.read(queueSettingsProvider.future);

      fails = refused;
      final write = held = Completer<void>();
      final saving = c.read(queueSettingsProvider.notifier).set(setting, false);
      await pumpEventQueue(times: 50);
      expect(heldRequests, 1);
      held = null;
      c.invalidate(serverSettingsRepositoryProvider);
      await c.read(serverSettingsProvider.notifier).refresh();
      await pumpEventQueue(times: 50);
      expect(shown(), isTrue, reason: 'the pull read the value of before');

      write.complete();
      await saving;
      await pumpEventQueue(times: 50);
      expect(shown(), refused);
      expect(c.read(serverSettingsProvider).value?[setting.key], refused);
    });
  }

  group('a write answered after the app has left asks nothing of the new '
      'server', () {
    const draft = SpoolAssignmentDraft(
      spoolId: 1,
      printerId: 1,
      amsId: 0,
      trayId: 0,
    );
    final writes =
        <String, (ProviderListenable<Object?>, Future<void> Function())>{
          'a spool put in a slot': (
            inventoryProvider,
            () => c.read(inventoryProvider.notifier).assignSpool(draft),
          ),
          'a spool taken out': (
            inventoryProvider,
            () => c.read(inventoryProvider.notifier).unassignSpool(1, 0, 0),
          ),
          'spools archived': (
            inventoryProvider,
            () => c.read(inventoryProvider.notifier).archiveSpools([1]),
          ),
          'a job started': (
            queueProvider,
            () => c.read(queueProvider.notifier).start(1),
          ),
          'a copied job': (
            queueProvider,
            () => c
                .read(queueProvider.notifier)
                .duplicate(c.read(queueProvider).value!, logId: 'queue.test'),
          ),
          'a task done': (
            maintenanceOverviewProvider,
            () => c.read(maintenanceOverviewProvider.notifier).perform(1),
          ),
          'a task type deleted': (
            maintenanceTypesProvider,
            () => c.read(maintenanceTypesProvider.notifier).delete(1),
          ),
          'a log entry deleted': (
            maintenanceLogProvider(1),
            () => c
                .read(maintenanceLogProvider(1).notifier)
                .deleteEntry(1, logId: 'maintenance.test'),
          ),
          'an object skipped': (
            skipObjectsProvider(1),
            () => c.read(skipObjectsProvider(1).notifier).skip([1]),
          ),
        };
    for (final MapEntry(key: what, value: (provider, act)) in writes.entries) {
      test(what, () async {
        fails = false;
        c.listen(provider, (_, _) {});
        await pumpEventQueue(times: 50);
        // The same screen on the same server does read again.
        asked['http://a.lan']!.clear();
        await act();
        await pumpEventQueue(times: 50);
        expect(asked['http://a.lan'], contains(startsWith('GET')));

        held = Completer<void>();
        final acting = act();
        await pumpEventQueue(times: 50);
        expect(heldRequests, 1);
        profile.moveTo('http://b.lan');
        c.read(provider);
        await pumpEventQueue(times: 50);
        final before = [...asked['http://b.lan']!];
        held!.complete();
        await acting;
        await pumpEventQueue(times: 50);
        expect(asked['http://b.lan'], before);
      });
    }

    test('a spool moved between two slots, in two steps', () async {
      fails = false;
      c.listen(inventoryProvider, (_, _) {});
      await pumpEventQueue(times: 50);
      asked['http://a.lan']!.clear();
      held = Completer<void>();
      final moving = c
          .read(inventoryProvider.notifier)
          .assignSpool(
            draft,
            from: const SpoolAssignment(
              spoolId: 1,
              printerId: 1,
              amsId: 0,
              trayId: 1,
            ),
          );
      await pumpEventQueue(times: 50);
      profile.moveTo('http://b.lan');
      held!.complete();
      await moving;
      await pumpEventQueue(times: 50);
      expect(writesToB, 0);
      expect(
        asked['http://a.lan']!.where((r) => !r.startsWith('GET')),
        containsAllInOrder([startsWith('DELETE'), startsWith('POST')]),
      );
    });
  });

  test('a write answered after a rebuild on the same server still reads '
      'again', () async {
    c.listen(queueProvider, (_, _) {});
    await pumpEventQueue(times: 50);
    fails = false;
    final write = held = Completer<void>();
    final starting = c.read(queueProvider.notifier).start(1);
    await pumpEventQueue(times: 50);
    held = null;
    c.invalidate(queueProvider);
    c.read(queueProvider);
    await pumpEventQueue(times: 50);
    asked['http://a.lan']!.clear();
    write.complete();
    await starting;
    expect(asked['http://a.lan'], contains(startsWith('GET')));
  });

  group('failure analysis of all time', () {
    const filter = StatsFilter(range: StatsRange.allTime);
    int? shown() => c.read(failureAnalysisProvider).value?.totalPrints;
    int? stored() =>
        c.read(failureAnalysisCacheProvider).load(filter)?.analysis.totalPrints;

    Future<void> openOnA() async {
      c.read(statsFilterProvider.notifier).setRange(StatsRange.allTime);
      c.listen(failureAnalysisProvider, (_, _) {});
      await withClock(
        Clock.fixed(DateTime(2031, 3, 14, 12)),
        () => c.read(failureAnalysisProvider.future),
      );
      // The complete days and today, 10 each.
      expect((stored(), shown()), (10, 20));
    }

    test('starts from nothing on another server', () async {
      await openOnA();
      profile.moveTo('http://b.lan');
      await withClock(Clock.fixed(DateTime(2031, 3, 15, 12)), () async {
        await c.read(failureAnalysisProvider.future);
        await pumpEventQueue(times: 50);
      });
      expect((stored(), shown()), (20, 40));
    });

    test('of the last server is not added up behind the new one', () async {
      await openOnA();
      await withClock(Clock.fixed(DateTime(2031, 3, 15, 12)), () async {
        // Shows what is stored and reads the missing day a moment later.
        c.invalidate(failureAnalysisProvider);
        c.read(failureAnalysisProvider);
        profile.moveTo('http://b.lan');
        await c.read(failureAnalysisProvider.future);
        await pumpEventQueue(times: 50);
      });
      expect((stored(), shown()), (20, 40));
    });
  });

  group('something still out to the last server does not hold up', () {
    /// Leaves [act] hanging on A and moves to B.
    Future<void> hangOnA(
      ProviderListenable<Object?> provider,
      Future<void> Function() act,
    ) async {
      c.listen(provider, (_, _) {});
      await pumpEventQueue(times: 50);
      held = Completer<void>();
      unawaited(act());
      await pumpEventQueue(times: 50);
      expect(heldRequests, greaterThan(0), reason: 'nothing was asked');
      profile.moveTo('http://b.lan');
      c.read(provider);
      await pumpEventQueue(times: 50);
    }

    Future<void> finish() async {
      held!.complete();
      await pumpEventQueue(times: 50);
    }

    test('a file search', () async {
      final files = c.read(fileManagerProvider.notifier);
      await hangOnA(fileManagerProvider, () => files.setQuery('cube'));
      expect(c.read(fileManagerProvider).value?.allFiles, isNull);
      await files.setQuery('cube');
      expect(c.read(fileManagerProvider).value?.allFiles, isNotNull);
      await finish();
    });

    test('a favourite print with the same id', () async {
      final archives = c.read(archiveProvider.notifier);
      await hangOnA(archiveProvider, () => archives.toggleFavorite(2));
      await archives.toggleFavorite(2);
      expect(writesToB, 1);
      await finish();
    });

    test('a drag in the queue', () async {
      final queue = c.read(queueProvider.notifier);
      await hangOnA(queueProvider, () => queue.reorder(1, 0));
      await queue.reorder(1, 0);
      expect(writesToB, 1);
      await finish();
    });

    test('a copied job', () async {
      final queue = c.read(queueProvider.notifier);
      await hangOnA(queueProvider, () {
        final copying = queue.duplicate(
          c.read(queueProvider).value!,
          logId: 'queue.test',
        );
        expect(queue.duplicating, isTrue);
        return copying;
      });
      expect(queue.duplicating, isFalse);
      await finish();
    });

    test('the next page of the maintenance log', () async {
      final log = c.read(maintenanceLogProvider(1).notifier);
      Future<void> more() => log.loadMore(logId: 'maintenance.test');
      await hangOnA(maintenanceLogProvider(1), more);
      final before = asked['http://b.lan']!.length;
      await more();
      expect(asked['http://b.lan']!.length, before + 1);
      await finish();
    });

    test('the announcements', () async {
      final feed = c.read(announcementsProvider.notifier);
      await hangOnA(announcementsProvider, feed.markAllRead);
      final before = c.read(announcementsProvider);
      await feed.refresh();
      expect(c.read(announcementsProvider), isNot(same(before)));
      await finish();
    });
  });

  test('failure analysis: another flavor at the same address is another '
      'server', () {
    final before = c.read(failureAnalysisCacheProvider).server;
    profile.set(profile.state!.withFlavor(ServerFlavor.printbuddy));
    expect(c.read(failureAnalysisCacheProvider).server, isNot(before));
  });

  test('announcements: the rest is not marked on the server the app moved to, '
      'which can still be read again', () async {
    c.listen(announcementsProvider, (_, _) {});
    await c.read(announcementsProvider.future);
    fails = false;
    held = Completer<void>();
    final marking = c.read(announcementsProvider.notifier).markAllRead();
    await pumpEventQueue(times: 50);
    expect(heldRequests, 1);
    profile.moveTo('http://b.lan');
    await c.read(announcementsProvider.future);
    held!.complete();
    await marking;
    await pumpEventQueue(times: 50);
    expect(writesToB, 0);
    final before = c.read(announcementsProvider);
    await c.read(announcementsProvider.notifier).refresh();
    expect(c.read(announcementsProvider), isNot(same(before)));
  });

  test('pipeline runs: a page asked for with another filter is not added to '
      'the runs of this one', () async {
    c.listen(pipelineRunsProvider, (_, _) {});
    await pumpEventQueue(times: 50);
    fails = false;
    held = Completer<void>();
    final more = c.read(pipelineRunsProvider.notifier).refreshLoaded();
    await pumpEventQueue(times: 50);
    profile.moveTo('http://b.lan');
    c.invalidate(pipelineRunsProvider);
    await pumpEventQueue(times: 50);
    final shown = c.read(pipelineRunsProvider);
    held!.complete();
    expect(await more, isFalse);
    expect(c.read(pipelineRunsProvider), same(shown));
  });
}
