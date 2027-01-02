import 'dart:convert';
import 'dart:io';

import 'package:bambuddy_mobile/core/api/api_client.dart';
import 'package:bambuddy_mobile/core/api/capabilities/capability_specs.dart';
import 'package:bambuddy_mobile/core/api/capabilities/server_flavor.dart';
import 'package:bambuddy_mobile/core/api/capabilities/server_identity.dart';
import 'package:bambuddy_mobile/core/api/capabilities/server_manifest.dart';
import 'package:bambuddy_mobile/core/api/server_version.dart';
import 'package:bambuddy_mobile/core/app_context.dart';
import 'package:bambuddy_mobile/core/demo/demo_backend.dart';
import 'package:bambuddy_mobile/core/demo/demo_openapi.dart';
import 'package:bambuddy_mobile/core/demo/demo_upload_adapter.dart';
import 'package:bambuddy_mobile/core/models/queue_settings.dart';
import 'package:bambuddy_mobile/core/settings/server_profile.dart';
import 'package:dio/dio.dart';
import 'package:bambuddy_mobile/core/api/capabilities/bed_jog_resolver.dart';
import 'package:bambuddy_mobile/core/printers/bed_jog.dart';
import 'package:bambuddy_mobile/core/api/server_version_service.dart';
import 'package:bambuddy_mobile/core/api/api_exceptions.dart';
import 'package:bambuddy_mobile/data/groups_repository.dart';
import 'package:bambuddy_mobile/data/library_repository.dart';
import 'package:bambuddy_mobile/data/printers_repository.dart';
import 'package:bambuddy_mobile/data/maintenance_repository.dart';
import 'package:bambuddy_mobile/data/projects_repository.dart';
import 'package:bambuddy_mobile/data/queue_repository.dart';
import 'package:bambuddy_mobile/data/slicer_repository.dart';
import 'package:bambuddy_mobile/providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../helpers.dart';
import 'package:flutter_test/flutter_test.dart';

/// The demo can play a Printbuddy. What that has to mean: the app, asking the
/// demo what it asks a server, gets the answers a measured Printbuddy gives
/// (`test/contract/expected_capabilities.json`), and a Bambuddy demo is as it was.
void main() {
  Dio demo(ServerFlavor flavor) {
    final backend = DemoBackend.fresh()..flavor = flavor;
    return Dio(BaseOptions(baseUrl: DemoConfig.baseUrl))
      ..httpClientAdapter = DemoUploadAdapter(backend, latency: Duration.zero);
  }

  group('the addresses', () {
    test('three of them are the demo, and only one is the Printbuddy', () {
      for (final url in [
        'http://demo',
        'http://demo.bambuddy.app',
        'http://demo-printbuddy',
        'http://DEMO-PRINTBUDDY:8000',
      ]) {
        expect(DemoConfig.isDemoUrl(url), isTrue, reason: url);
      }
      expect(
        DemoConfig.isDemoUrl('http://demo-printbuddy.example.com'),
        isFalse,
      );
      expect(DemoConfig.isDemoUrl('http://demos'), isFalse);

      expect(DemoConfig.isPrintbuddyDemoUrl('http://demo'), isFalse);
      expect(
        DemoConfig.isPrintbuddyDemoUrl('http://demo.bambuddy.app'),
        isFalse,
      );
      expect(DemoConfig.isPrintbuddyDemoUrl('http://demo-printbuddy'), isTrue);
    });

    test('each names its canonical address', () {
      expect(
        DemoConfig.canonical('http://demo.bambuddy.app'),
        DemoConfig.baseUrl,
      );
      expect(
        DemoConfig.canonical('http://DEMO-PRINTBUDDY'),
        DemoConfig.printbuddyBaseUrl,
      );
    });
  });

  group('the identity it answers with', () {
    Future<ServerIdentity> identityOf(Dio dio) async {
      final res = await dio.get<Object>('/api/v1/updates/version');
      return ServerIdentity.tryParse(res.data)!;
    }

    test('a Bambuddy demo is the Bambuddy it was', () async {
      final id = await identityOf(demo(ServerFlavor.bambuddy));
      expect(id.flavor, ServerFlavor.bambuddy);
      expect(id.version, isNotNull);
    });

    test(
      'a Printbuddy demo is a Printbuddy, with no Bambuddy number',
      () async {
        final id = await identityOf(demo(ServerFlavor.printbuddy));
        expect(id.flavor, ServerFlavor.printbuddy);
        expect(id.version, isNull);
        expect(id.rawVersion, '0.2.5.7b1');
      },
    );
  });

  group('what the app reads off its document', () {
    late Map<String, dynamic> printbuddy;

    setUpAll(() {
      final recorded =
          (jsonDecode(
                    File(
                      'test/contract/expected_capabilities.json',
                    ).readAsStringSync(),
                  )
                  as Map<String, dynamic>)['servers']
              as Map<String, dynamic>;
      printbuddy =
          (recorded.values.firstWhere(
                    (v) => (v as Map)['flavor'] == 'printbuddy',
                  )
                  as Map)['declared']
              as Map<String, dynamic>;
    });

    Future<ServerManifest> manifestOf(Dio dio) async {
      final res = await dio.get<Object>('/openapi.json');
      return reduceManifest(jsonEncode(res.data))!;
    }

    test('it answers every question as the measured Printbuddy does', () async {
      final manifest = await manifestOf(demo(ServerFlavor.printbuddy));

      final differ = [
        for (final f in ServerFeature.values)
          if (printbuddy.containsKey(f.name) &&
              manifest.declares(f) != printbuddy[f.name])
            '${f.name}: demo ${manifest.declares(f)}, measured ${printbuddy[f.name]}',
      ];
      expect(differ, isEmpty);
    });

    test('what the demo lacks is what the recorded Printbuddy lacks', () {
      final recordedLacks = {
        for (final e in printbuddy.entries)
          if (e.value == false) e.key,
      };
      expect(
        {for (final f in demoPrintbuddyLacks) f.name},
        recordedLacks,
        reason: 'update demoPrintbuddyLacks with expected_capabilities.json',
      );
    });

    test('every question the catalogue holds has an answer', () async {
      final manifest = await manifestOf(demo(ServerFlavor.printbuddy));
      final unknown = [
        for (final f in capabilitySpecs.keys)
          if (manifest.declares(f) == null) f.name,
      ];
      expect(unknown, isEmpty);
    });
  });

  group('its printers', () {
    Future<List<Map<String, dynamic>>> rows(Dio dio) async =>
        ((await dio.get<List<dynamic>>(
          '/api/v1/printers/',
        )).data!).cast<Map<String, dynamic>>();

    test(
      'carry none of what a Bambuddy added, as a Printbuddy\'s do not',
      () async {
        for (final row in await rows(demo(ServerFlavor.printbuddy))) {
          for (final key in [
            'wear_cost_per_hour',
            'dispatch_priority',
            'require_plate_clear',
            'plate_capacity',
            'plates_remaining',
            'plate_changer_show_count',
            'wled_config',
          ]) {
            expect(
              row.containsKey(key),
              isFalse,
              reason: '${row['name']} $key',
            );
          }
        }
      },
    );

    test('a Bambuddy demo still carries them', () async {
      final all = await rows(demo(ServerFlavor.bambuddy));
      expect(all.any((r) => r.containsKey('plate_capacity')), isTrue);
      expect(all.any((r) => r.containsKey('wear_cost_per_hour')), isTrue);
    });
  });

  group('the client', () {
    tearDown(() => DemoBackend.instance.flavor = ServerFlavor.bambuddy);

    Future<ServerIdentity> askedThrough(String baseUrl) async {
      final client = ApiClient(
        profile: ServerProfile(baseUrl: baseUrl, authMode: AuthMode.none),
        credentials: InMemoryCredentialsStore(),
      );
      final res = await client.dio.get<Object>('/api/v1/updates/version');
      return ServerIdentity.tryParse(res.data)!;
    }

    test('built for the Printbuddy demo, talks to a Printbuddy', () async {
      expect(
        (await askedThrough(DemoConfig.printbuddyBaseUrl)).flavor,
        ServerFlavor.printbuddy,
      );
    });

    test(
      'built for the Bambuddy demo after it, talks to a Bambuddy again',
      () async {
        await askedThrough(DemoConfig.printbuddyBaseUrl);
        expect(
          (await askedThrough(DemoConfig.baseUrl)).flavor,
          ServerFlavor.bambuddy,
        );
      },
    );
  });

  group('the profile of the Printbuddy demo', () {
    test('is a Printbuddy to the app, with no flavor stored on it', () {
      const profile = ServerProfile(
        baseUrl: DemoConfig.printbuddyBaseUrl,
        authMode: AuthMode.none,
      );
      expect(profile.flavor, isNull);
      expect(profile.effectiveFlavor, ServerFlavor.printbuddy);
      expect(profile.isDemo, isTrue);
    });

    test('the Bambuddy demo and a saved flavor are read as they were', () {
      expect(
        const ServerProfile(
          baseUrl: DemoConfig.baseUrl,
          authMode: AuthMode.none,
        ).effectiveFlavor,
        ServerFlavor.bambuddy,
      );
      expect(
        const ServerProfile(
          baseUrl: 'http://printers.lan',
          authMode: AuthMode.none,
          flavor: ServerFlavor.printbuddy,
        ).effectiveFlavor,
        ServerFlavor.printbuddy,
      );
    });
  });

  group('the app asking the Printbuddy demo, with its own code', () {
    late Dio dio;
    late ServerVersionService service;
    late ProviderContainer container;

    setUp(() async {
      dio = demo(ServerFlavor.printbuddy);
      service = ServerVersionService(dio);
      final doc = (await dio.get<Object>('/openapi.json')).data;
      final manifest = reduceManifest(jsonEncode(doc));
      container = ProviderContainer(
        retry: neverRetry,
        overrides: [
          serverProfileOverride(
            const ServerProfile(
              baseUrl: DemoConfig.printbuddyBaseUrl,
              authMode: AuthMode.none,
            ),
          ),
          serverVersionProvider.overrideWith((ref) async => null),
          serverManifestProvider.overrideWith((ref) async => manifest),
          queueRepositoryProvider.overrideWithValue(
            QueueRepository(dio, service),
          ),
        ],
      );
      addTearDown(container.dispose);
    });

    Future<bool?> gate(dynamic p) async {
      container.listen(p as dynamic, (_, _) {});
      await pumpEventQueue();
      return (container.read(p) as AsyncValue<bool>).value;
    }

    test('the gates answer as the measured Printbuddy: yes and no', () async {
      expect(await gate(triStateCalibrationProvider), isTrue);
      expect(await gate(queueTodoSupportedProvider), isFalse);
      expect(await gate(queueDuplicateProvider), isFalse);
    });

    test('the chamber ceiling is the document\'s', () async {
      container.listen(chamberMaxTargetProvider, (_, _) {});
      await pumpEventQueue();
      expect(container.read(chamberMaxTargetProvider), 65);
    });

    test(
      'the Z jog of a fork is on the direct sign, its own sentence says so',
      () async {
        final doc = (await dio.get<Map<String, dynamic>>(
          '/openapi.json',
        )).data!;
        expect(
          bedJogConventionFromOpenApi(doc, flavor: ServerFlavor.printbuddy),
          BedJogConvention.direct,
        );
      },
    );
  });

  group('what a repository sees in the Printbuddy demo', () {
    // A key a repository reads to learn a Bambuddy feature is there outranks the
    // document; the demo must not send one the fork does not.
    late Dio dio;
    late ServerVersionService service;

    setUp(() {
      dio = demo(ServerFlavor.printbuddy);
      service = ServerVersionService(dio);
    });

    test('the queue carries no label and no clears_plate', () async {
      final queue = QueueRepository(dio, service);
      expect(await queue.fetch(), isNotEmpty);
      expect(queue.labelCapability.observedAnswer, isFalse);
      expect(queue.clearsPlateCapability.observedAnswer, isNot(isTrue));
    });

    test('a group has no filament rules', () async {
      final groups = GroupsRepository(dio, service);
      expect(await groups.list(), isNotEmpty);
      expect(groups.filamentRulesCapability.observedAnswer, isFalse);
    });

    test('a maintenance item counts nothing', () async {
      final maintenance = MaintenanceRepository(dio, service);
      expect(await maintenance.fetchOverview(), isNotEmpty);
      expect(maintenance.countedCapability.observedAnswer, isFalse);
    });

    test('the loaded spools report no rack', () async {
      final slicer = SlicerRepository(dio, service);
      await slicer.loadedSpools();
      expect(slicer.nozzlesCapability.observedAnswer, isNot(isTrue));
    });

    test('a project\'s files carry no counts', () async {
      final projects = ProjectsRepository(dio, service);
      await projects.fileProgress(1);
      expect(projects.fileStatusCapability.observedAnswer, isNot(isTrue));
    });

    test('and a Bambuddy demo still sends them all', () async {
      final bambuddy = demo(ServerFlavor.bambuddy);
      final queue = QueueRepository(bambuddy, ServerVersionService(bambuddy));
      await queue.fetch();
      expect(queue.labelCapability.observedAnswer, isTrue);
    });
  });

  group('what a fork has no part of', () {
    Future<int?> status(Dio dio, String path) async => (await dio.get<Object>(
      path,
      options: Options(validateStatus: (_) => true),
    )).statusCode;

    test(
      'announcements and 3DFP are a 404, in a Bambuddy demo a 200',
      () async {
        final fork = demo(ServerFlavor.printbuddy);
        final bambuddy = demo(ServerFlavor.bambuddy);
        for (final path in [
          '/api/v1/announcements',
          '/api/v1/threedfp/status',
        ]) {
          expect(await status(fork, path), 404, reason: path);
          expect(await status(bambuddy, path), 200, reason: path);
        }
      },
    );

    test('its settings carry neither billing nor a label printer', () async {
      Future<Map<String, dynamic>> settings(Dio dio) async =>
          (await dio.get<Map<String, dynamic>>('/api/v1/settings')).data!;

      final fork = await settings(demo(ServerFlavor.printbuddy));
      expect(fork.containsKey('billing_enabled'), isFalse);
      expect(
        [
          for (final key in fork.keys)
            if (key.startsWith('label_printer')) key,
        ],
        isEmpty,
        reason:
            'the settings screen asks for the type to show the label printer',
      );

      final bambuddy = await settings(demo(ServerFlavor.bambuddy));
      expect(bambuddy['billing_enabled'], isTrue);
      expect(bambuddy.containsKey('label_printer_configured'), isTrue);
    });

    test(
      'the Bambuddy demo answers every queue setting, so none is hidden',
      () async {
        final settings = (await demo(
          ServerFlavor.bambuddy,
        ).get<Map<String, dynamic>>('/api/v1/settings')).data!;

        expect([
          for (final setting in QueueSetting.values)
            if (!settings.containsKey(setting.key)) setting.key,
        ], isEmpty);
      },
    );
  });

  group('a print form in the Printbuddy demo', () {
    // The demo's own billing is on; a fork has none, so a job sent with no cost
    // center must go through.
    Future<void> queueOne(Dio dio) async {
      final file = (await LibraryRepository(dio).listFiles()).first;
      final printer = (await PrintersRepository(dio).fetchPrinters()).first;
      await QueueRepository(
        dio,
        ServerVersionService(dio),
      ).addFromLibraryFile(file.id, printerId: printer.id);
    }

    test('is not refused for want of a cost center', () async {
      await queueOne(demo(ServerFlavor.printbuddy));
    });

    test('and in a Bambuddy demo still is', () async {
      await expectLater(
        queueOne(demo(ServerFlavor.bambuddy)),
        throwsA(isA<ApiException>().having((e) => e.statusCode, 'status', 400)),
      );
    });
  });

  group('two clients of one backend', () {
    test('a request leaves the backend as it found it', () async {
      final backend = DemoBackend.fresh();
      final fork = Dio(BaseOptions(baseUrl: DemoConfig.baseUrl))
        ..httpClientAdapter = DemoUploadAdapter(
          backend,
          flavor: ServerFlavor.printbuddy,
          latency: Duration.zero,
        );

      await fork.get<Object>('/api/v1/updates/version');

      expect(backend.flavor, ServerFlavor.bambuddy);
    });

    test('are each answered as the server they were built for', () async {
      final backend = DemoBackend.fresh();
      Dio client(ServerFlavor flavor) =>
          Dio(BaseOptions(baseUrl: DemoConfig.baseUrl))
            ..httpClientAdapter = DemoUploadAdapter(
              backend,
              flavor: flavor,
              latency: Duration.zero,
            );
      final printbuddy = client(ServerFlavor.printbuddy);
      final bambuddy = client(ServerFlavor.bambuddy);

      Future<String> repoOf(Dio dio) async =>
          ((await dio.get<Map<String, dynamic>>(
                '/api/v1/updates/version',
              )).data!['repo']!
              as String);

      // Interleaved, the way a notification's client and the screen's are.
      final answers = [
        await repoOf(printbuddy),
        await repoOf(bambuddy),
        await repoOf(printbuddy),
      ];
      expect(answers, [
        'vmhomelab/Printbuddy',
        'maziggy/bambuddy',
        'vmhomelab/Printbuddy',
      ]);
    });
  });
}
