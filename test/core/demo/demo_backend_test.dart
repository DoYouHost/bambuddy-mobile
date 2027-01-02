import 'package:bambuddy_mobile/core/models/air_purifier.dart';
import 'package:bambuddy_mobile/core/models/liveview_camera.dart';
import 'package:bambuddy_mobile/core/models/plate_check.dart';
import 'package:bambuddy_mobile/core/models/slice_job.dart';
import 'package:bambuddy_mobile/core/models/plate_list.dart';
import 'package:bambuddy_mobile/core/models/mixed_filament.dart';
import 'package:bambuddy_mobile/core/api/endpoints.dart';
import 'package:bambuddy_mobile/core/models/printer_provider.dart';
import 'package:clock/clock.dart';
import 'package:bambuddy_mobile/core/models/discovery.dart';
import 'package:bambuddy_mobile/data/discovery_repository.dart';
import 'package:bambuddy_mobile/data/groups_repository.dart';
import 'package:bambuddy_mobile/core/models/group_write.dart';
import 'package:bambuddy_mobile/core/ams/filament_scope.dart';
import 'package:bambuddy_mobile/core/models/maintenance.dart';
import 'package:bambuddy_mobile/core/models/printer_capabilities.dart';
import 'package:bambuddy_mobile/core/printers/nozzle_rack.dart';
import 'package:bambuddy_mobile/core/ams/slot_addressing.dart';
import 'dart:convert';
import 'dart:io';

import 'package:app_util/app_util.dart';
import 'package:bambuddy_mobile/core/api/capabilities/server_flavor.dart';
import 'package:bambuddy_mobile/core/api/server_version.dart';
import 'package:bambuddy_mobile/core/api/server_version_service.dart';
import 'package:bambuddy_mobile/core/api/ws_messages.dart';
import 'package:collection/collection.dart';
import 'package:bambuddy_mobile/core/demo/demo_backend.dart';
import 'package:bambuddy_mobile/core/demo/demo_upload_adapter.dart';
import 'package:bambuddy_mobile/core/models/queue_settings.dart';
import 'package:bambuddy_mobile/core/models/wled_config.dart';
import 'package:bambuddy_mobile/data/server_settings_repository.dart';
import 'package:bambuddy_mobile/core/app_context.dart';
import 'package:bambuddy_mobile/core/demo/demo_ws.dart';
import 'package:bambuddy_mobile/core/ams/slot_configuration.dart';
import 'package:bambuddy_mobile/core/slicer/loaded_spool_match.dart';
import 'package:bambuddy_mobile/core/models/printer.dart';
import 'package:bambuddy_mobile/core/models/printer_create.dart';
import 'package:bambuddy_mobile/core/api/api_exceptions.dart';
import 'package:bambuddy_mobile/core/models/ams_filament_preset.dart';
import 'package:bambuddy_mobile/data/ams_history_repository.dart';
import 'package:bambuddy_mobile/data/ams_slot_config_repository.dart';
import 'package:bambuddy_mobile/core/models/archive.dart';
import 'package:bambuddy_mobile/core/models/archive_media.dart';
import 'package:bambuddy_mobile/data/archive_repository.dart';
import 'package:bambuddy_mobile/data/batch_repository.dart';
import 'package:bambuddy_mobile/data/cloud_repository.dart';
import 'package:bambuddy_mobile/core/models/print_batch.dart';
import 'package:bambuddy_mobile/core/models/cost_center.dart';
import 'package:bambuddy_mobile/core/models/ai_detection.dart';
import 'package:bambuddy_mobile/data/ai_detection_repository.dart';
import 'package:bambuddy_mobile/data/external_links_repository.dart';
import 'package:bambuddy_mobile/data/account_repository.dart';
import 'package:bambuddy_mobile/data/finance_repository.dart';
import 'package:bambuddy_mobile/data/firmware_repository.dart';
import 'package:bambuddy_mobile/data/inventory_source.dart';
import 'package:bambuddy_mobile/core/models/location_sensor.dart';
import 'package:bambuddy_mobile/data/library_repository.dart';
import 'package:bambuddy_mobile/data/threedfp_repository.dart';
import 'package:bambuddy_mobile/data/location_sensors_repository.dart';
import 'package:bambuddy_mobile/data/maintenance_repository.dart';
import 'package:bambuddy_mobile/data/makerworld_repository.dart';
import 'package:bambuddy_mobile/core/models/manyfold.dart';
import 'package:bambuddy_mobile/data/manyfold_repository.dart';
import 'package:bambuddy_mobile/data/printer_commands_repository.dart';
import 'package:bambuddy_mobile/core/models/printer_location.dart';
import 'package:bambuddy_mobile/data/printer_locations_repository.dart';
import 'package:bambuddy_mobile/core/models/printer_download_job.dart';
import 'package:bambuddy_mobile/core/models/printer_file.dart';
import 'package:bambuddy_mobile/data/printer_files_repository.dart';
import 'package:bambuddy_mobile/data/print_log_repository.dart';
import 'package:bambuddy_mobile/core/models/pipeline_run.dart';
import 'package:bambuddy_mobile/core/models/filament_requirement.dart';
import 'package:bambuddy_mobile/core/models/slicer_pipeline.dart';
import 'package:bambuddy_mobile/core/models/slicer_preset.dart';
import 'package:bambuddy_mobile/features/pipelines/pipeline_presets.dart';
import 'package:bambuddy_mobile/data/pipelines_repository.dart';
import 'package:bambuddy_mobile/data/printers_repository.dart';
import 'package:bambuddy_mobile/core/models/profile_default.dart';
import 'package:bambuddy_mobile/data/profile_defaults_repository.dart';
import 'package:bambuddy_mobile/core/models/spool_preset_override.dart';
import 'package:bambuddy_mobile/data/projects_repository.dart';
import 'package:bambuddy_mobile/data/queue_repository.dart';
import 'package:bambuddy_mobile/data/slicer_repository.dart';
import 'package:bambuddy_mobile/data/smart_plugs_repository.dart';
import 'package:bambuddy_mobile/data/stats_repository.dart';
import 'package:bambuddy_mobile/data/inventory_repository.dart';
import 'package:bambuddy_mobile/data/suppliers_repository.dart';
import 'package:bambuddy_mobile/core/models/supplier.dart';
import 'package:bambuddy_mobile/core/models/calibration_option.dart';
import 'package:bambuddy_mobile/core/models/inventory.dart';
import 'package:bambuddy_mobile/core/models/inventory_bulk.dart';
import 'package:bambuddy_mobile/core/models/queue_item.dart';
import 'package:bambuddy_mobile/core/models/queue_todo.dart';
import 'package:bambuddy_mobile/core/models/wallet.dart';
import 'package:dio/dio.dart';
import 'package:bambuddy_mobile/core/models/printer_status.dart';
import 'package:bambuddy_mobile/core/models/panda_breath.dart';
import 'package:bambuddy_mobile/features/queue/queue_filaments.dart';
import 'package:bambuddy_mobile/core/ams/filament_mapping.dart';
import 'package:bambuddy_mobile/core/settings/server_profile.dart';
import 'package:bambuddy_mobile/core/watch/wear_queue_op.dart';
import 'package:bambuddy_mobile/data/watch_queue_gateway.dart';
import 'package:bambuddy_mobile/wear/screens/wear_queue_mapping_screen.dart';
import 'package:bambuddy_mobile/wear/wear_queue.dart';
import 'package:flutter_test/flutter_test.dart';

/// Contract test: every repository the app uses must parse DemoBackend's
/// responses into non-empty, sensible models. Guards the fabricated dataset
/// against drifting away from the real parsers.
/// The shared demo as a Printbuddy for the rest of the running test.
void playPrintbuddy() {
  DemoBackend.instance.flavor = ServerFlavor.printbuddy;
  addTearDown(() => DemoBackend.instance.flavor = ServerFlavor.bambuddy);
}

void main() {
  final dio = Dio(BaseOptions(baseUrl: DemoConfig.baseUrl))
    ..httpClientAdapter = DemoHttpClientAdapter(
      DemoBackend.instance.handle,
      latency: Duration.zero,
    );

  test('the watch\'s queue screens have a list, a history and a mapping '
      'with filaments to match', () async {
    final gateway = WatchQueueGateway(
      dio,
      authMode: () => AuthMode.none,
      // As the watch builds it.
      serverVersion: ServerVersionService(dio),
      demo: true,
    );

    final queue = WearQueue.fromJson(
      await gateway.run(WearQueueOp.list, const {}),
    );
    final history = await gateway.run(WearQueueOp.history, {'limit': 20});
    final job = queue.waiting.firstWhere(
      (i) => i.archiveId != null || i.libraryFileId != null,
    );
    final mapping = wearMappingFromJson(
      await gateway.run(WearQueueOp.mapping, {
        'itemId': job.id,
        'printerId': job.printerId ?? 1,
      }),
    );

    expect(queue.waiting.length, greaterThan(1), reason: 'room to reorder');
    expect(queue.startable, isNotEmpty);
    expect(queue.mayDuplicate, isTrue);
    expect(history['items'], isNotEmpty);
    expect(mapping.requirements, isNotEmpty);
    expect(buildLoadedFilaments(mapping.status), isNotEmpty);
  });

  test(
    'the override has a shelf: colours with stock and one run out',
    () async {
      final flags = await ServerSettingsRepository(dio).fetchUiFlags();
      final shelf = await PrintersRepository(dio).fetchInventoryFilaments();

      expect(flags['filament_override_inventory'], isTrue);
      expect(
        shelf.where((f) => f.spoolCount > 0 && f.remainingGrams > 0),
        isNotEmpty,
      );
      expect(shelf.where((f) => f.spoolCount == 0), isNotEmpty);
      expect(shelf.every((f) => f.type.isNotEmpty), isTrue);
    },
  );

  group('printers', () {
    test(
      'the printers that heat their chamber say so, and the rest say no',
      () async {
        final all = await PrintersRepository(dio).fetchAll();

        expect(
          {for (final p in all) p.printer.id: p.status!.supportsChamberHeater},
          {
            // The X1C, P1S, P2S, X1C and P3C have no heater; the offline A1 mini
            // reports nothing. The H2D (6) and the H3C (7) heat.
            1: false, 2: false, 3: null, 4: false, //
            5: false, 6: true, 7: true, 8: false,
          },
        );
      },
    );

    group('plate changer and plate-clear policy', () {
      Future<Map<String, Printer>> rows() async => {
        for (final p in await PrintersRepository(dio).fetchPrinters())
          p.name: p,
      };

      test(
        'every printer serves the keys, so the editor offers the fields',
        () async {
          for (final p in (await rows()).values.where(
            (p) => p.provider.isBambu,
          )) {
            expect(p.servesPlateChanger, isTrue, reason: p.name);
            expect(p.servesRequirePlateClear, isTrue, reason: p.name);
          }
        },
      );

      test(
        'a Printbuddy\'s machines serve none of it, as it does not',
        () async {
          playPrintbuddy();
          final others = (await rows()).values.where(
            (p) => !p.provider.isBambu,
          );

          expect(others, hasLength(3));
          for (final p in others) {
            expect(p.servesPlateChanger, isFalse, reason: p.name);
            expect(p.servesRequirePlateClear, isFalse, reason: p.name);
            expect(p.servesDispatchPriority, isFalse, reason: p.name);
          }
        },
      );

      test(
        'three changers show seven of ten, the last plate and empty',
        () async {
          final all = await rows();

          expect(all['A1 mini']!.platesLeft, 7);
          expect(all['P1S']!.platesLeft, 1);
          expect(all['P2S']!.platesLeft, 0);
          expect(all['P2S']!.requirePlateClear, isFalse);
          expect(all['X1 Carbon']!.plateCapacity, isNull);
        },
      );

      test('a PATCH keeps the count as the server does', () async {
        final repo = PrintersRepository(dio);
        PrinterUpdate update(Printer p, {int? capacity}) => PrinterUpdate(
          name: p.name,
          ipAddress: p.ipAddress!,
          autoArchive: true,
          isActive: true,
          location: p.location,
          plateCapacity: capacity,
          served: {PrinterKey.plateCapacity},
        );
        final mini = (await rows())['A1 mini']!;

        // The same capacity again is not a refill.
        expect(
          (await repo.updatePrinter(
            mini.id,
            update(mini, capacity: 10),
          )).platesRemaining,
          7,
        );
        // Lowered, the count clamps; none clears it; a new one starts full.
        expect(
          (await repo.updatePrinter(
            mini.id,
            update(mini, capacity: 5),
          )).platesRemaining,
          5,
        );
        expect(
          (await repo.updatePrinter(mini.id, update(mini))).platesRemaining,
          isNull,
        );
        expect(
          (await repo.updatePrinter(
            mini.id,
            update(mini, capacity: 10),
          )).platesRemaining,
          10,
        );
      });

      test(
        'refill resets to the capacity and refuses where there is none',
        () async {
          final commands = PrinterCommandsRepository(dio);
          final all = await rows();

          await commands.refillPlates(all['P2S']!.id);
          expect((await rows())['P2S']!.platesLeft, 6);

          await expectLater(
            commands.refillPlates(all['X1 Carbon']!.id),
            throwsA(isA<ApiException>()),
          );
        },
      );
    });

    test('the H3C shows the rack printer features', () async {
      final h3c = (await PrintersRepository(
        dio,
      ).fetchAll()).firstWhere((p) => p.printer.id == 7).status!;
      final unit = h3c.ams!.single;
      expect(unit.isAms3h, isTrue);
      expect(unit.hasDryer, isTrue);
      expect(unit.trays, hasLength(maxRackSlotCount));
      expect(h3c.trayLayout.rack, isTrue);
      expect(h3c.activeTray?.trayColor, 'F7D959FF');
      expect(h3c.vtTray, hasLength(9));
      final rack = rackCardPositions(h3c.nozzleRack, rackPrinter: true)!;
      expect(
        [
          for (final p in rack)
            if (p.mounted) p.position,
        ],
        [7],
      );
    });

    test('the P3C shows its AMS 3P: seven slots, one in its hotend', () async {
      final p3c = (await PrintersRepository(dio).fetchStatus(8))!;
      final unit = p3c.ams!.single;
      expect(unit.isAms3p, isTrue);
      expect(unit.trays, hasLength(7));
      expect(unit.takesSlotCommands, isTrue);
      expect(unit.hasRackSlotInHotend, isTrue);
      expect(p3c.activeTray?.trayColor, 'BB3D43FF');
      expect(p3c.vtTray, hasLength(7));
      expect(p3c.trayLayout.rackSlots, 7);
      expect(
        rackCardPositions(
          p3c.nozzleRack,
          rackPrinter: true,
          rackSize: p3c.trayLayout.rackSlots,
        )!.where((p) => p.mounted).single.position,
        5,
      );
      expect(supportsAirduct(p3c.model), isTrue);
    });

    test('the H3C rack nozzles report their own figures, one without a print '
        'time', () async {
      final h3c = (await PrintersRepository(
        dio,
      ).fetchAll()).firstWhere((p) => p.printer.id == 7).status!;
      final rack = h3c.nozzleRack!;

      expect(rack, hasLength(maxRackSlotCount));
      expect(rack.every((n) => n.wear != null && n.stat != null), isTrue);
      expect(rack.every((n) => (n.serialNumber ?? '').isNotEmpty), isTrue);
      expect(rack.singleWhere((n) => n.stat == 1).id, 0);
      expect(
        rack.where((n) => n.printTimeS == null),
        hasLength(1),
        reason: 'the card must show it with no print time row',
      );
      expect(rack.map((n) => n.printTimeS).whereType<int>().toSet(), {
        14400,
        90061,
        7320,
        600,
        28800,
        3600,
        172800,
        0,
      });
    });

    test(
      'every printer serves a dispatch priority, and the order is set',
      () async {
        final printers = await PrintersRepository(dio).fetchPrinters();

        final bambus = printers.where((p) => p.provider.isBambu).toList();
        expect(bambus.every((p) => p.servesDispatchPriority), isTrue);
        expect(
          {for (final p in bambus) p.id: p.dispatchPriority},
          {1: 2, 2: null, 3: null, 4: null, 5: 1, 6: null, 7: null, 8: null},
        );
        expect(
          QueueSettings.fromSettings(
            await ServerSettingsRepository(dio).fetch(),
          ).dispatchOrder,
          ModelDispatchOrder.priority,
        );
      },
    );

    test('the P1S has a Panda Breath, and a command reaches it', () async {
      final repo = PrintersRepository(dio);
      final commands = PrinterCommandsRepository(dio);
      Future<PandaBreathState?> panda(int id) async => (await repo.fetchAll())
          .firstWhere((p) => p.printer.id == id)
          .status
          ?.pandaBreath;

      expect(await panda(1), isNull);
      final before = (await panda(2))!;
      expect(before.knownMode, isNotNull);
      addTearDown(() async {
        await commands.setPandaBreathOn(2, on: before.workOn!);
        await commands.setPandaBreathMode(2, before.knownMode!);
        await commands.setPandaBreathTarget(2, before.targetTemp!.round());
      });

      await commands.setPandaBreathMode(2, PandaBreathMode.drying);
      await commands.setPandaBreathTarget(2, 55);
      final drying = (await panda(2))!;
      expect(drying.knownMode, PandaBreathMode.drying);
      expect(drying.targetTemp, 55);
      expect(drying.dryingRunning, isTrue);

      await commands.setPandaBreathOn(2, on: false);
      expect((await panda(2))!.workOn, isFalse);

      // A printer without one answers as the server does.
      await expectLater(
        commands.setPandaBreathOn(1, on: true),
        throwsA(isA<ApiException>()),
      );
    });

    test('the P3C has an air purifier, and its mode can be set', () async {
      final repo = PrintersRepository(dio);
      final commands = PrinterCommandsRepository(dio);
      Future<AirPurifierState?> purifier(int id) async =>
          (await repo.fetchAll())
              .firstWhere((p) => p.printer.id == id)
              .status
              ?.airPurifier;

      expect(await purifier(1), isNull);
      final before = (await purifier(8))!.knownMode!;
      addTearDown(() => commands.setAirPurifierMode(8, before));

      await commands.setAirPurifierMode(8, AirPurifierMode.off);
      final off = (await purifier(8))!;
      expect(off.knownMode, AirPurifierMode.off);
      expect(off.fanRpm, 0);
      expect(off.tone, AirPurifierTone.off);

      // The route's refusals: no purifier, then a mode it does not know.
      await expectLater(
        commands.setAirPurifierMode(1, AirPurifierMode.max),
        throwsA(isA<ApiException>()),
      );
      for (final (query, status) in [
        ({'mode': 'turbo'}, 400),
        (<String, String>{}, 422),
      ]) {
        final answer = await dio.post<dynamic>(
          Endpoints.airPurifier(8),
          queryParameters: query,
          options: Options(validateStatus: (_) => true),
        );
        expect(answer.statusCode, status, reason: '$query');
      }
    });

    test('list + statuses parse; simulated print is running', () async {
      final all = await PrintersRepository(dio).fetchAll();
      // Five, not four: the second X1C exists so a pipeline can target the X1C
      // *class* and have more than one candidate — see `_statusSecondX1c`.
      // And a sixth, the H2D, for the one thing none of them has: two nozzles.
      // The seventh and eighth are the rack printers: the H3C (AMS 3H, nine
      // inputs) and the P3C (AMS 3P, seven). No Klipper or OctoPrint: a
      // Bambuddy has none.
      expect(all, hasLength(8));
      expect(all.every((p) => p.printer.provider.isBambu), isTrue);
      final dual = all.firstWhere((p) => p.printer.id == 6);
      expect(dual.printer.nozzleCount, 2);
      expect(dual.status!.temperatures, contains('nozzle_2'));
      final printing = all.firstWhere((p) => p.printer.id == 1).status;
      expect(printing, isNotNull);
      expect(printing!.isPrinting, isTrue);
      expect(printing.progress, greaterThan(0));
      expect(printing.ams, isNotEmpty);
      final idle = all.firstWhere((p) => p.printer.id == 2).status;
      expect(idle!.state, 'IDLE');
      final offline = all.firstWhere((p) => p.printer.id == 3).status;
      expect(offline!.connected, isFalse);
      // The P2S carries both accessory fan kits — the four-tile layout.
      final p2s = all.firstWhere((p) => p.printer.id == 4).status;
      expect(p2s!.leftAuxFanSpeed, isNotNull);
      expect(p2s.usesExhaustFanLabel, isTrue);
      expect(p2s.chamberFanAvailable, isTrue);
    });
  });

  group('the plate check of the demo', () {
    late DemoBackend backend;
    setUp(() => backend = DemoBackend.fresh());

    Map<String, dynamic> call(String method, int printer, String route) {
      final answer = backend.handle(
        method,
        Uri.parse('/api/v1/printers/$printer/camera/$route'),
        null,
      );
      expect(answer.status, 200, reason: '$method $route');
      return answer.body as Map<String, dynamic>;
    }

    PlateCheck check(int printer) =>
        PlateCheck.fromJson(call('GET', printer, 'check-plate'));
    List<PlateReference> photos(int printer) => PlateReferences.fromJson(
      call('GET', printer, 'plate-detection/references'),
    ).items;

    test('shows each of its states', () {
      expect(check(1).needsCalibration, isFalse);
      expect(check(1).isEmpty, isFalse, reason: 'it prints');
      expect(photos(1), hasLength(2));
      expect(check(2).needsCalibration, isTrue);
      expect(check(3).failure, PlateCheckFailure.noCameraFrame);
    });

    test('takes photos up to five, then in the place of the oldest', () {
      for (var i = 0; i < 6; i++) {
        expect(
          call('POST', 2, 'plate-detection/calibrate?label=p$i')['success'],
          isTrue,
        );
      }
      expect(photos(2).map((p) => p.index), [0, 1, 2, 3, 4]);
      expect(photos(2).map((p) => p.label), ['p1', 'p2', 'p3', 'p4', 'p5']);
      expect(check(2).isEmpty, isTrue);
      expect(call('POST', 3, 'plate-detection/calibrate')['success'], isFalse);
    });

    test('names and deletes one', () {
      call('PUT', 1, 'plate-detection/references/1?label=PEI%20%26%201');
      expect(photos(1).last.label, 'PEI & 1');
      call('DELETE', 1, 'plate-detection/references/0');
      expect(photos(1).single.label, 'PEI & 1');
      expect(photos(1).single.index, 0, reason: 'renumbered');
      expect(
        backend
            .handle(
              'DELETE',
              Uri.parse(
                '/api/v1/printers/1/camera/plate-detection/references/1',
              ),
              null,
            )
            .status,
        404,
      );
    });

    test('keeps the photos of the two cameras apart', () {
      call('POST', 6, 'plate-detection/calibrate');
      expect(check(6).camera, LiveviewCamera.chamber);
      call('POST', 6, 'liveview?camera=birdseye');
      expect(check(6).camera, LiveviewCamera.birdseye);
      expect(check(6).needsCalibration, isTrue);
      call('POST', 6, 'plate-detection/calibrate');
      expect(photos(6).map((p) => p.camera), LiveviewCamera.values);
      expect(check(6).needsCalibration, isFalse);
    });
  });

  group('the two cameras of the demo\'s H2D (#3870)', () {
    DemoResult switchTo(DemoBackend backend, int printer, String camera) =>
        backend.handle(
          'POST',
          Uri.parse('/api/v1/printers/$printer/camera/liveview?camera=$camera'),
          null,
        );

    Object? live(DemoBackend backend, int printer) =>
        backend.statusData(printer)['active_camera'];

    test('switches, and refuses as the server does', () {
      final backend = DemoBackend.fresh();
      expect(backend.statusData(6)['cameras'], ['chamber', 'birdseye']);
      expect(live(backend, 6), 'chamber');
      expect(switchTo(backend, 6, 'birdseye').status, 200);
      expect(live(backend, 6), 'birdseye');
      expect(switchTo(backend, 6, 'nozzle').status, 422);
      // One camera, offline, external.
      expect(switchTo(backend, 1, 'birdseye').status, 400);
      expect(switchTo(backend, 3, 'birdseye').status, 400);
      backend.flavor = ServerFlavor.printbuddy;
      expect(switchTo(backend, 9, 'birdseye').status, 409);
    });

    test('keeps the detection settings a save sends', () async {
      final repo = PrintersRepository(dio);
      final before = (await repo.fetchPrinters()).firstWhere((p) => p.id == 6);
      expect(before.servesDetectionCamera, isTrue);
      addTearDown(
        () => repo.saveDetectionCamera(
          6,
          camera: LiveviewCamera.chamber,
          atPrintStart: false,
        ),
      );
      await repo.saveDetectionCamera(6, camera: LiveviewCamera.birdseye);
      final saved = await repo.saveDetectionCamera(6, atPrintStart: true);
      expect(saved.detectionCamera, LiveviewCamera.birdseye);
      expect(saved.detectionCameraAtPrintStart, isTrue);
    });

    test('detection waits while the other camera is live', () {
      final previous = DemoBackend.printingPrinters;
      addTearDown(() => DemoBackend.printingPrinters = previous);
      DemoBackend.printingPrinters = DemoBackend.maxPrintingPrinters;
      final backend = DemoBackend.fresh();
      AiDetection detection() {
        final answer = backend.handle(
          'GET',
          Uri.parse('/api/v1/octoeverywhere/printer-status'),
          null,
        );
        final all = (answer.body! as Map)['per_printer'] as Map;
        return AiDetection.fromJson((all['6'] as Map).cast<String, dynamic>());
      }

      expect(detection().cls, isNot(AiDetectionClass.paused));
      switchTo(backend, 6, 'birdseye');
      expect(detection().cls, AiDetectionClass.paused);
      // Enabled without a URL it is no external camera.
      backend.handle('PATCH', Uri.parse('/api/v1/printers/6'), {
        'external_camera_enabled': true,
      });
      expect(detection().cls, AiDetectionClass.paused);
      backend.handle('PATCH', Uri.parse('/api/v1/printers/6'), {
        'detection_camera': 'birdseye',
      });
      expect(detection().cls, isNot(AiDetectionClass.paused));
    });

    test('a Printbuddy serves none of it', () async {
      playPrintbuddy();
      final all = await PrintersRepository(dio).fetchAll();
      for (final p in all) {
        expect(p.printer.servesDetectionCamera, isFalse);
        expect(p.status?.cameras, isNull);
      }
    });
  });

  group('the external slot names the demo serves (#3874)', () {
    DemoResult call(
      DemoBackend backend,
      String method,
      int printer, {
      int? tray,
      Object? body,
    }) => backend.handle(
      method,
      Uri.parse(
        '/api/v1/printers/$printer/external-slots'
        '${tray == null ? '' : '/$tray'}',
      ),
      body,
    );

    Map<String, dynamic> names(DemoBackend backend, int printer) =>
        call(backend, 'GET', printer).body! as Map<String, dynamic>;

    test('the dual-nozzle machine starts with a feeder and a dryer, the '
        'others with none', () {
      final backend = DemoBackend.fresh();

      expect(names(backend, 6), {
        '254': {'name': 'Feeder', 'link': 'http://feeder.local/'},
        '255': {'name': 'Dryer', 'link': 'http://192.168.1.40:8080/'},
      });
      expect(names(backend, 1), isEmpty);
    });

    test('a save is kept, trimmed, and read back', () {
      final backend = DemoBackend.fresh();

      final saved = call(
        backend,
        'PUT',
        1,
        tray: 254,
        body: {'name': '  Spool box ', 'link': 'http://box.lan/'},
      );
      expect(saved.status, 200);
      expect(saved.body, {'name': 'Spool box', 'link': 'http://box.lan/'});
      expect(names(backend, 1), {
        '254': {'name': 'Spool box', 'link': 'http://box.lan/'},
      });
    });

    test('both empty clears the input, and one empty keeps the other', () {
      final backend = DemoBackend.fresh();

      call(backend, 'PUT', 6, tray: 254, body: {'name': 'Feeder', 'link': ''});
      expect(names(backend, 6)['254'], {'name': 'Feeder', 'link': null});
      call(backend, 'PUT', 6, tray: 254, body: {'name': null, 'link': null});
      expect(names(backend, 6).containsKey('254'), isFalse);
      expect(names(backend, 6).containsKey('255'), isTrue);
    });

    test('what the server refuses, the demo refuses', () {
      final backend = DemoBackend.fresh();
      DemoResult put(int tray, Object body) =>
          call(backend, 'PUT', 1, tray: tray, body: body);

      // A tray that is no external input, a link that is not an address, a
      // name past the limit.
      expect(put(3, {'name': 'x'}).status, 422);
      expect(put(246, {'name': 'x'}).status, 422);
      expect(put(254, {'link': 'javascript:alert(1)'}).status, 422);
      expect(put(254, {'link': 'feeder.local'}).status, 422);
      expect(put(254, {'name': 'x' * 51}).status, 422);
      expect(put(254, {'name': 'x' * 50}).status, 200);
      // A refused save changed nothing.
      expect(names(backend, 1).keys, ['254']);
      expect(call(backend, 'PUT', 99, tray: 254, body: {}).status, 404);
    });
  });

  group('the drying plan the demo serves (#3892)', () {
    Map<String, dynamic> plan(
      DemoBackend backend,
      int printer,
      int ams, {
      bool? printing,
    }) =>
        backend
                .handle(
                  'GET',
                  Uri.parse(
                    '/api/v1/printers/$printer/ams/$ams/drying-plan'
                    '${printing == null ? '' : '?printing=$printing'}',
                  ),
                  null,
                )
                .body!
            as Map<String, dynamic>;

    test('a mixed dryer: the lowest temperature, the longest time, who sets '
        'them, and a spool put in but not loaded', () {
      final p = plan(DemoBackend.fresh(), 1, 0, printing: false);

      // PLA 45 °C / 12 h twice, a PETG that takes 65 °C, and a PA-CF
      // assigned to the blank fourth slot.
      expect(p['dryer'], 'n3f');
      expect(p['temp'], 45);
      expect(p['hours'], 12);
      expect(p['limiting_slots'], [0, 1]);
      final trays = (p['trays'] as List).cast<Map<String, dynamic>>();
      expect(trays, hasLength(4));
      expect(trays[2]['temp'], 65);
      expect(trays[0]['limiting'], isTrue);
      expect(trays[2]['limiting'], isFalse);
      expect(trays[3]['assigned_not_loaded'], isTrue);
      expect(trays[3]['material'], 'PA');
      expect(trays[0]['assigned_not_loaded'], isFalse);
      // Nothing to pull out of the inlet: the plan's own temperature is safe.
      expect(p['inlet_safe_temp'], 45);
      expect(p['pull_out_slots'], isEmpty);
    });

    test('while it prints the plan is cooler, never under 40 °C, as the '
        'server holds it', () {
      final backend = DemoBackend.fresh();
      // The X1 Carbon is the demo's printing machine: asked with no `printing`
      // it follows that.
      for (final p in [
        plan(backend, 1, 0),
        plan(backend, 1, 0, printing: true),
      ]) {
        expect(p['printing'], isTrue);
        expect(p['temp'], 40, reason: 'PLA 45 less 5, held at the floor');
        final trays = (p['trays'] as List).cast<Map<String, dynamic>>();
        expect(trays[2]['temp'], 60, reason: 'PETG 65 less 5');
      }
      expect(plan(backend, 1, 0, printing: false)['temp'], 45);
    });

    test('an archived spool put in a slot is not planned', () {
      final backend = DemoBackend.fresh();
      // Spool 8 is the archived ABS.
      backend.handle('POST', Uri.parse('/api/v1/inventory/assignments'), {
        'spool_id': 8,
        'printer_id': 1,
        'ams_id': 0,
        'tray_id': 3,
        'move': true,
      });
      final trays = (plan(backend, 1, 0, printing: false)['trays'] as List)
          .cast<Map<String, dynamic>>();
      expect(trays[3].containsKey('source'), isFalse);
    });

    test('an AMS 3H plans only the slots its dryer heats', () {
      final p = plan(DemoBackend.fresh(), 7, 32, printing: false);

      expect(p['dryer'], 'n10a');
      expect(p['dryer_slots'], [5, 7]);
      final trays = (p['trays'] as List).cast<Map<String, dynamic>>();
      expect(trays.map((t) => t['slot']), [5, 7]);
      expect(
        trays[1].containsKey('source'),
        isFalse,
        reason: 'empty adds nothing',
      );
    });

    test('a unit it does not know, and one that cannot dry, are refused', () {
      final backend = DemoBackend.fresh();
      int status(int printer, int ams) => backend
          .handle(
            'GET',
            Uri.parse('/api/v1/printers/$printer/ams/$ams/drying-plan'),
            null,
          )
          .status;
      expect(status(1, 9), 404);
      expect(status(3, 0), anyOf(400, 404));
    });

    test('a started cycle reports what it was started with, a stopped one '
        'nothing', () {
      final backend = DemoBackend.fresh();
      Map<String, dynamic> unit() =>
          ((backend.statusData(1)['ams'] as List).first
              as Map<String, dynamic>);

      backend.handle(
        'POST',
        Uri.parse(
          '/api/v1/printers/1/drying/start?ams_id=0&temp=55&duration=8&filament=PLA',
        ),
        null,
      );
      expect(unit()['dry_target_temp'], 55);
      expect(unit()['dry_duration_hours'], 8);
      expect(unit()['dry_filament'], 'PLA');

      backend.handle(
        'POST',
        Uri.parse('/api/v1/printers/1/drying/stop?ams_id=0'),
        null,
      );
      expect(unit().containsKey('dry_target_temp'), isFalse);
    });
  });

  test('the simulated print runs on the ambient clock', () {
    final t0 = DateTime.utc(2024, 2, 29, 23, 59);
    final backend = withClock(Clock.fixed(t0), DemoBackend.fresh);
    num at(Duration later) => withClock(
      Clock.fixed(t0.add(later)),
      () => backend.statusData(1)['progress'] as num,
    );

    // A tenth of the cycle apart, from the 42 % the demo starts on.
    expect(at(const Duration(minutes: 10)), greaterThan(at(Duration.zero)));
    expect(at(Duration.zero), closeTo(42, 1));
  });

  group('a demo drying cycle counts down', () {
    test('from its start, and ends at its length', () {
      final backend = DemoBackend.fresh();
      final t0 = DateTime.utc(2026, 12, 17, 8);
      Map<String, dynamic> unit() =>
          ((backend.statusData(1)['ams'] as List).first
              as Map<String, dynamic>);

      withClock(Clock.fixed(t0), () {
        backend.handle(
          'POST',
          Uri.parse(
            '/api/v1/printers/1/drying/start?ams_id=0&temp=55&duration=8&filament=PLA',
          ),
          null,
        );
        expect(unit()['dry_time'], 480);
      });
      withClock(Clock.fixed(t0.add(const Duration(minutes: 90))), () {
        expect(unit()['dry_time'], 390);
        expect(unit()['dry_status'], 2);
        expect(unit()['dry_duration_hours'], 8);
      });
      // A clock that stepped back is no time elapsed, not a longer cycle.
      withClock(Clock.fixed(t0.subtract(const Duration(minutes: 30))), () {
        expect(unit()['dry_time'], 480);
      });
      withClock(Clock.fixed(t0.add(const Duration(hours: 8, minutes: 1))), () {
        expect(unit()['dry_time'], 0);
        expect(unit()['dry_status'], 0);
        expect(unit().containsKey('dry_target_temp'), isFalse);
      });
    });
  });

  group('the fleet each demo plays', () {
    List<String> names(DemoBackend backend, ServerFlavor flavor) =>
        backend.asFlavor(flavor, () {
          final rows =
              backend.handle('GET', Uri.parse('/api/v1/printers/'), null).body!
                  as List<dynamic>;
          return [
            for (final row in rows) (row as Map<dynamic, dynamic>)['name']!,
          ].cast<String>();
        });

    const others = ['Voron 2.4', 'Ender 3 (OctoPrint)', 'Snapmaker U1'];

    test('every Bambu serves both wear rates, so Edit printer offers them', () {
      final backend = DemoBackend.fresh();
      List<Map<dynamic, dynamic>> rows(ServerFlavor flavor) => backend.asFlavor(
        flavor,
        () {
          final all =
              backend.handle('GET', Uri.parse('/api/v1/printers/'), null).body!
                  as List<dynamic>;
          return [for (final row in all) row as Map<dynamic, dynamic>];
        },
      );

      for (final row in rows(ServerFlavor.bambuddy)) {
        expect(row.containsKey('wear_cost_per_hour'), isTrue, reason: '$row');
        expect(
          row.containsKey('abrasive_wear_cost_per_hour'),
          isTrue,
          reason: '${row['name']}',
        );
      }
      // A Printbuddy has neither feature, so neither key.
      for (final row in rows(ServerFlavor.printbuddy)) {
        expect(row.containsKey('wear_cost_per_hour'), isFalse);
        expect(row.containsKey('abrasive_wear_cost_per_hour'), isFalse);
      }
    });

    test('only a Printbuddy has what is not a Bambu', () {
      final backend = DemoBackend.fresh();
      final bambuddy = names(backend, ServerFlavor.bambuddy);
      final printbuddy = names(backend, ServerFlavor.printbuddy);

      expect(bambuddy, hasLength(8));
      expect(printbuddy, [...bambuddy, ...others]);
      expect(backend.flavor, ServerFlavor.bambuddy, reason: 'put back');
    });

    test('a Bambuddy does not answer for one of them by id', () {
      final backend = DemoBackend.fresh();

      for (final route in [
        'printers/9',
        'printers/9/status',
        'printers/10/files',
        'maintenance/printers/9',
      ]) {
        final answer = backend.handle('GET', Uri.parse('/api/v1/$route'), null);
        expect(answer.status, 404, reason: route);
      }
    });

    test('a Bambuddy names none of them among the watched prints', () {
      final previous = DemoBackend.printingPrinters;
      addTearDown(() => DemoBackend.printingPrinters = previous);
      DemoBackend.printingPrinters = DemoBackend.maxPrintingPrinters;
      final backend = DemoBackend.fresh();

      final answer = backend.handle(
        'GET',
        Uri.parse('/api/v1/octoeverywhere/printer-status'),
        null,
      );

      final watched = (answer.body! as Map)['per_printer'] as Map;
      expect(watched.keys, ['1', '6', '2', '5', '4']);
    });

    test('the printing setting goes as far as the demo has machines', () {
      final backend = DemoBackend.fresh();

      expect(backend.maxPrintingFor(DemoConfig.baseUrl), 5);
      expect(backend.maxPrintingFor(DemoConfig.printbuddyBaseUrl), 7);
    });

    test('a Bambuddy adds a Bambu whatever provider it is sent', () {
      final backend = DemoBackend.fresh();

      final answer = backend.handle('POST', Uri.parse('/api/v1/printers/'), {
        'name': 'Added',
        'serial_number': 'NEW-SERIAL',
        'ip_address': '192.168.1.99',
        'provider': 'klipper',
      });

      expect(answer.status, 200);
      expect((answer.body! as Map)['provider'], anyOf(isNull, 'bambu'));
    });

    test('renaming a location in one demo renames it in the other', () {
      final backend = DemoBackend.fresh();

      final answer = backend.handle(
        'PATCH',
        Uri.parse('/api/v1/printer-locations/'),
        {'name': 'Workshop', 'new_name': 'Garage'},
      );
      expect(answer.status, 200);

      final places = backend.asFlavor(ServerFlavor.printbuddy, () {
        final rows =
            backend.handle('GET', Uri.parse('/api/v1/printers/'), null).body!
                as List<dynamic>;
        return {for (final row in rows) (row as Map)['location']};
      });
      expect(places, isNot(contains('Workshop')));
    });

    for (final (flavor, count) in [
      (ServerFlavor.bambuddy, 8),
      (ServerFlavor.printbuddy, 11),
    ]) {
      test('the socket of a ${flavor.name} reports its own $count', () async {
        final conn = DemoWsConnection(flavor: flavor);
        final ids = <Object?>{};
        final sub = conn.stream.listen((frame) {
          final decoded = jsonDecode(frame as String) as Map<String, dynamic>;
          if (decoded['type'] == 'printer_status') {
            ids.add(decoded['printer_id']);
          }
        });
        await pumpEventQueue();

        expect(ids, hasLength(count));
        await sub.cancel();
        await conn.close();
      });
    }

    test('the connector reads the server off the address', () {
      DemoWsConnection connect(String url) =>
          demoWsConnector(Uri.parse(url), const {}) as DemoWsConnection;

      expect(
        connect('ws://demo-printbuddy/api/v1/ws').flavor,
        ServerFlavor.printbuddy,
      );
      expect(connect('ws://demo/api/v1/ws').flavor, ServerFlavor.bambuddy);
    });
  });

  group('adding and editing a printer of another provider', () {
    // Its own demo: what is added here must not show in the shared one.
    late Dio own;
    setUp(() {
      own = Dio(BaseOptions(baseUrl: DemoConfig.printbuddyBaseUrl))
        ..httpClientAdapter = DemoHttpClientAdapter(
          (DemoBackend.fresh()..flavor = ServerFlavor.printbuddy).handle,
          latency: Duration.zero,
        );
    });

    PrintersRepository repo() => PrintersRepository(own);

    Future<Printer> add(PrinterCreate c) => repo().createPrinter(c);

    test(
      'the printer rows open the provider form, whatever the version',
      () async {
        final printers = repo();
        await printers.fetchPrinters();
        expect(printers.printerProvidersCapability.observedAnswer, isTrue);
      },
    );

    test(
      'each kind has a scan, and finds one machine to fill the form with',
      () async {
        final discovery = DiscoveryRepository(own);
        expect((await discovery.info()).subnets, isNotEmpty);
        for (final kind in DiscoveryKind.values) {
          await discovery.startScan('192.168.4.0/24', kind: kind);
          expect((await discovery.scanStatus(kind: kind)).running, isFalse);
          final found = await discovery.discoveredPrinters(kind: kind);
          expect(found, hasLength(1), reason: '$kind');
          expect(
            found.single.apiUrl,
            kind == DiscoveryKind.bambu
                ? isNull
                : startsWith('http://192.168.4.'),
          );
        }
      },
    );

    test(
      'a Klipper is added, listed and reports idle under its name',
      () async {
        final p = await add(
          const PrinterCreate(
            name: 'Blue Voron',
            ipAddress: '192.168.4.80',
            provider: PrinterProvider.klipper,
            authToken: 'secret-token',
            powerWatts: 140,
          ),
        );

        expect(p.provider, PrinterProvider.klipper);
        expect(p.serialNumber, 'KLIPPER-192-168-4-80');
        expect(p.powerWatts, 140);
        final listed = (await repo().fetchAll()).singleWhere(
          (r) => r.printer.id == p.id,
        );
        expect(listed.status!.state, 'IDLE');
        expect(listed.status!.name, 'Blue Voron');
        expect(listed.status!.chamberLightSupported, isFalse);
      },
    );

    test('an OctoPrint takes its address from its URL', () async {
      final p = await add(
        const PrinterCreate(
          name: 'Ender 5',
          ipAddress: '',
          provider: PrinterProvider.octoprint,
          apiUrl: 'http://octopi5.local:5000',
          authToken: 'key',
        ),
      );
      expect(p.ipAddress, 'octopi5.local');
      expect(p.serialNumber, 'OCTOPRINT-OCTOPI5-LOCAL');
      final listed = (await repo().fetchAll()).singleWhere(
        (r) => r.printer.id == p.id,
      );
      expect(listed.status!.connected, isTrue);
    });

    test('the same address twice is the server\'s duplicate refusal', () async {
      const klipper = PrinterCreate(
        name: 'Voron',
        ipAddress: '192.168.4.81',
        provider: PrinterProvider.klipper,
      );
      await add(klipper);
      await expectLater(
        add(klipper),
        throwsA(
          isA<CreatePrinterException>().having(
            (e) => e.reason,
            'reason',
            CreatePrinterFailure.duplicateSerial,
          ),
        ),
      );
    });

    test(
      'a Bambu is added as it always was, with no provider on the row',
      () async {
        final p = await add(
          const PrinterCreate(
            name: 'Spare X1',
            serialNumber: '01s00c000000001',
            ipAddress: '192.168.4.82',
            accessCode: '12345678',
            model: 'X1C',
          ),
        );
        expect(p.provider, PrinterProvider.bambu);
        expect(p.serialNumber, '01S00C000000001');
      },
    );

    test('no secret is ever listed back', () async {
      await add(
        const PrinterCreate(
          name: 'Voron',
          ipAddress: '192.168.4.83',
          provider: PrinterProvider.klipper,
          authToken: 'secret-token',
        ),
      );
      final res = await own.get<List<dynamic>>('/api/v1/printers/');
      expect(jsonEncode(res.data), isNot(contains('secret-token')));
      expect(jsonEncode(res.data), isNot(contains('auth_token')));
    });

    test(
      'an edit with a token stores no token, and keeps the options',
      () async {
        final voron = (await repo().fetchPrinters()).singleWhere(
          (p) => p.id == 9,
        );
        final saved = await repo().updatePrinter(
          9,
          PrinterUpdate(
            name: voron.name,
            ipAddress: voron.ipAddress,
            autoArchive: true,
            isActive: true,
            location: voron.location,
            authToken: 'new-token',
            providerOptions: '{"username":"op"}',
            apiUrl: 'http://192.168.4.31:7126',
          ),
        );
        expect(saved.providerOptions, '{"username":"op"}');
        expect(saved.apiUrl, 'http://192.168.4.31:7126');
        final res = await own.get<List<dynamic>>('/api/v1/printers/');
        expect(jsonEncode(res.data), isNot(contains('new-token')));
      },
    );
  });

  group('the machines a Printbuddy adds', () {
    setUp(playPrintbuddy);

    // A Klipper, an OctoPrint and a Snapmaker U1, so the card has something that is
    // not a Bambu to show: no chamber light, no door, no fault panel, and no AMS
    // but the U1's feeders.
    Future<Map<int, PrinterWithStatus>> machines() async => {
      for (final p in await PrintersRepository(dio).fetchAll())
        if (!p.printer.provider.isBambu) p.printer.id: p,
    };

    test('three of them, each with the provider it is', () async {
      final all = await machines();

      expect(all.keys, [9, 10, 11]);
      expect(all[9]!.printer.provider, PrinterProvider.klipper);
      expect(all[10]!.printer.provider, PrinterProvider.octoprint);
      expect(all[11]!.printer.provider, PrinterProvider.klipper);
      expect(all[9]!.printer.apiUrl, 'http://192.168.4.31:7125');
    });

    test(
      'they sit idle by default: the demo\'s print cycle is untouched',
      () async {
        for (final p in (await machines()).values) {
          expect(p.status!.state, 'IDLE', reason: p.printer.name);
          expect(p.status!.connected, isTrue);
          expect(p.status!.temperatures, contains('nozzle'));
        }
      },
    );

    test(
      'the Voron has a camera set up, the OctoPrint and the U1 none',
      () async {
        final all = await machines();

        expect(all[9]!.printer.hasExternalCamera, isTrue);
        expect(all[10]!.printer.hasExternalCamera, isFalse);
        expect(all[11]!.printer.hasExternalCamera, isFalse);
        expect(DemoBackend.instance.cameraFrames(9), isNotEmpty);
        expect(DemoBackend.instance.cameraFrames(10), isEmpty);
      },
    );

    group('when the demo is asked to print on them', () {
      setUp(() {
        DemoBackend.printingPrinters = DemoBackend.maxPrintingPrinters;
        addTearDown(
          () => DemoBackend.printingPrinters =
              DemoBackend.defaultPrintingPrinters,
        );
      });

      test('they print as the stand-ins report a print', () async {
        final all = await machines();

        for (final id in [9, 10]) {
          final status = all[id]!.status!;
          expect(status.state, 'RUNNING', reason: '$id');
          expect(status.isPrinting, isTrue);
          expect(status.gcodeFile, endsWith('.gcode'));
          expect(status.currentPrint, status.gcodeFile);
          expect(status.progress, greaterThan(0));
          expect(status.reportsLayers, isFalse, reason: 'no layers: 0/0');
          expect(status.remainingTime ?? 0, 0);
        }
      });

      test('each is at a point of its own in the cycle', () async {
        final byId = {
          for (final p in (await PrintersRepository(dio).fetchAll()))
            if (p.status?.isPrinting ?? false) p.printer.id: p.status!.progress,
        };
        expect(byId.keys, containsAll([1, 2, 4, 5, 6, 9, 10]));
        // Two of the older machines already share a point (ids 1 and 6); the new
        // ones must not add to that.
        for (final id in [9, 10]) {
          final others = [
            for (final e in byId.entries)
              if (e.key != id) e.value,
          ];
          expect(others, isNot(contains(byId[id])), reason: 'printer $id');
        }
      });

      test('the default asks for none of them', () async {
        DemoBackend.printingPrinters = DemoBackend.defaultPrintingPrinters;
        for (final p in (await machines()).values) {
          expect(p.status!.state, 'IDLE', reason: p.printer.name);
        }
      });
    });

    test('a Klipper says where it is and that it has no light', () async {
      final s = (await machines())[9]!.status!;

      expect(s.position, const ToolheadPosition(x: 175, y: 175, z: 20));
      expect(s.zOffset, 0.0);
      expect(s.chamberLightSupported, isFalse);
    });

    test('an OctoPrint does not say, which is not a light', () async {
      final s = (await machines())[10]!.status!;

      expect(s.chamberLightSupported, isNull);
      expect(s.position, isNull);
    });

    test('a Snapmaker U1 reports four feeders as one named unit', () async {
      final s = (await machines())[11]!.status!;
      final unit = s.ams!.single;

      expect(unit.nameAt(0), 'Snapmaker U1 Feeders');
      expect(unit.moduleType, 'snapmaker_u1');
      expect(unit.trays, hasLength(4));
      expect(
        unit.trays!.where((t) => t.state == 9),
        hasLength(1),
        reason: 'one empty feeder',
      );
      expect(s.nozzles, hasLength(4));
    });

    test('none carries what only a Bambu has', () async {
      for (final p in (await machines()).values) {
        expect(p.status!.hmsErrors, isEmpty, reason: p.printer.name);
        expect(p.status!.supportsChamberHeater, isFalse);
        expect(p.status!.supportsDrying, isFalse);
        expect(p.printer.platesLeft, isNull);
        expect(p.printer.wledConfig, isNull);
      }
    });
  });

  group('queue + archives + stats', () {
    // Every part of the archive detail has a print to stand on.
    test('archives carry what the detail sheet shows', () async {
      final list = await ArchiveRepository(dio).list();
      final drawer = list.firstWhere((a) => a.printName == 'Bag dispenser');
      expect(drawer.filamentSlots.map((s) => s.slot), [1, 2]);
      expect(drawer.filamentSlots.first.grams, closeTo(81.7, 1e-9));
      expect(drawer.projectName, isNotNull);
      expect(drawer.tagList, isNotEmpty);
      expect(drawer.notes, isNotNull);
      expect(drawer.runCount, greaterThan(1));
      expect(list.where((a) => a.link != null), isNotEmpty);
      expect(list.where((a) => a.timeAccuracy != null), isNotEmpty);
      expect(list.where((a) => a.wearCost != null), isNotEmpty);
      expect(list.every((a) => a.createdByUsername != null), isTrue);
    });

    test('a print run more than once totals what its runs cost', () async {
      final repo = ArchiveRepository(dio);
      final drawer = (await repo.list()).firstWhere(
        (a) => a.printName == 'Bag dispenser',
      );
      final runs = await repo.runs(drawer.id);

      expect(runs.length, drawer.runCount);
      expect(drawer.showsRunTotals, isTrue);
      expect(
        drawer.totalFilamentCost,
        closeTo(runs.fold<double>(0, (sum, r) => sum + (r.cost ?? 0)), 0.005),
      );
      expect(drawer.totalFilamentCost, isNot(drawer.cost));
    });

    test(
      'deleting prints of an archive brings its counts and totals along',
      () async {
        // Own backend: the deletion must not leak into the shared one.
        final own = Dio(BaseOptions(baseUrl: DemoConfig.baseUrl))
          ..httpClientAdapter = DemoHttpClientAdapter(
            DemoBackend.fresh().handle,
            latency: Duration.zero,
          );
        final repo = ArchiveRepository(own);
        final log = PrintLogRepository(own);
        Future<Archive> drawer() async => (await repo.list()).firstWhere(
          (a) => a.printName == 'Bag dispenser',
        );
        final before = await drawer();
        final runs = await repo.runs(before.id);

        await log.deleteEntry(runs.first.id);
        final two = await drawer();
        expect(two.runCount, before.runCount - 1);
        expect(two.showsRunTotals, isTrue);
        expect(two.totalFilamentCost, lessThan(before.totalFilamentCost!));

        for (final run in runs.skip(1)) {
          await log.deleteEntry(run.id);
        }
        final none = await drawer();
        expect(none.runCount, 0);
        expect(none.showsRunTotals, isFalse);
        expect(none.totalFilamentCost, isNull);
        expect(none.totalCost, isNotNull, reason: 'its own figures come back');
      },
    );

    test(
      'Unload All is answered for the rack printers and refused for the rest',
      () async {
        final repo = PrinterCommandsRepository(dio);
        final h3c = (await PrintersRepository(dio).fetchStatus(7))!;

        expect(h3c.ams!.single.hasRackSlotInHotend, isTrue);
        await repo.amsUnloadAll(7);
        await repo.amsUnloadAll(8);
        await expectLater(
          repo.amsUnloadAll(1),
          throwsA(
            isA<ApiException>().having((e) => e.statusCode, 'status', 400),
          ),
        );
      },
    );

    test('duplicating queue jobs copies the queued and the printing, and '
        'counts the rest', () async {
      // Own backend: the copies must not leak into the shared one.
      final own = Dio(BaseOptions(baseUrl: DemoConfig.baseUrl))
        ..httpClientAdapter = DemoHttpClientAdapter(
          DemoBackend.fresh().handle,
          latency: Duration.zero,
        );
      final queue = QueueRepository(own);
      final pending = await queue.fetch(status: 'pending');
      final printing = await queue.fetch(status: 'printing');
      final done = await queue.fetchHistory();
      expect(pending, isNotEmpty);
      expect(printing, isNotEmpty);
      expect(done, isNotEmpty);

      final result = await queue.duplicate([
        pending.first.id,
        printing.first.id,
        done.first.id,
        999999,
      ]);

      expect(result.created, hasLength(2));
      expect(result.skipped, 2);
      final after = await queue.fetch(status: 'pending');
      expect(after.length, pending.length + 2);
      expect(
        after.map((i) => i.id),
        containsAll(result.created),
        reason: 'the copies are queued, not running',
      );
      expect(
        after
            .where((i) => result.created.contains(i.id))
            .every((i) => i.position > pending.first.position),
        isTrue,
        reason: 'at the end of the queue',
      );
    });

    test('queue has pending items', () async {
      final items = await QueueRepository(dio).fetch(status: 'pending');
      expect(items.length, greaterThanOrEqualTo(2));
    });

    test(
      'the failed rack job shows a colour substitution, no other does',
      () async {
        final items = await QueueRepository(dio).fetchHistory();
        final withSub = items.where((i) => i.colorSubstitutions.isNotEmpty);
        expect(withSub.map((i) => i.id), [104]);
        expect(withSub.single.colorSubstitutions.single.slotId, 1);
      },
    );

    test('the print on the X1 is the printing row of the queue', () async {
      // The Printers tab and the queue describe one demo, so the job the
      // simulation runs is the one the queue pins on top.
      final own = Dio(BaseOptions(baseUrl: DemoConfig.baseUrl))
        ..httpClientAdapter = DemoHttpClientAdapter(
          DemoBackend.fresh().handle,
          latency: Duration.zero,
        );
      final queue = QueueRepository(own);
      final status = await PrintersRepository(own).fetchStatus(1);

      final printing = await queue.fetch(status: 'printing');
      expect(status!.isPrinting, isTrue);
      expect(printing.single.printerId, 1);
      expect(printing.single.displayName, 'Bag dispenser');

      await queue.stop(printing.single.id);
      expect(
        await queue.fetch(status: 'printing'),
        isEmpty,
        reason: 'stopping it from the queue stops the simulated print',
      );
      expect(
        (await PrintersRepository(own).fetchStatus(1))!.isPrinting,
        isFalse,
      );
    });

    test('the queue filters by status, as the server does', () async {
      final repo = QueueRepository(dio);
      final pending = await repo.fetch(status: 'pending');
      final skipped = await repo.fetch(status: 'skipped');

      expect(pending.map((i) => i.statusKind).toSet(), {
        QueueItemStatusKind.pending,
      });
      expect(skipped, hasLength(2));
      expect(skipped.map((i) => i.errorMessage).toSet(), {
        kPreviousFailureGate,
      });
    });

    test('a bulk edit changes the pending items and counts the rest', () async {
      final own = Dio(BaseOptions(baseUrl: DemoConfig.baseUrl))
        ..httpClientAdapter = DemoHttpClientAdapter(
          DemoBackend.fresh().handle,
          latency: Duration.zero,
        );
      final repo = QueueRepository(own);

      // 101 and 102 wait; 105 was skipped and is not the route's to change.
      final result = await repo.bulkUpdate(
        [101, 102, 105],
        const QueueBulkChanges(
          printerId: null,
          timelapse: true,
          bedLevelling: CalibrationOption.on,
        ),
      );

      expect(result, (updated: 2, skipped: 1));
      final items = {for (final i in await repo.fetch()) i.id: i};
      expect(items[101]!.printerId, isNull);
      expect(items[102]!.timelapse, isTrue);
      expect(
        items[101]!.bedLevelling,
        CalibrationOption.on,
        reason: 'a boolean is stored as the tri-state the server keeps',
      );
      expect(items[105]!.timelapse, isFalse);
      expect(items[103]!.timelapse, isFalse, reason: 'not named, not touched');
    });

    test(
      'a bulk edit with nothing in it is refused, as on the server',
      () async {
        final repo = QueueRepository(dio);

        await expectLater(
          repo.bulkUpdate([101], const QueueBulkChanges()),
          throwsA(
            isA<ApiException>().having(
              (e) => e.detail,
              'detail',
              'No fields to update',
            ),
          ),
        );
      },
    );

    test('a failed print holds a printer, and resume releases it', () async {
      // A demo of its own: resuming moves the skipped jobs back to pending.
      final own = Dio(BaseOptions(baseUrl: DemoConfig.baseUrl))
        ..httpClientAdapter = DemoHttpClientAdapter(
          DemoBackend.fresh().handle,
          latency: Duration.zero,
        );
      final repo = QueueRepository(own);
      final held = gateBlockedPrinters(
        await repo.fetch(status: 'skipped'),
        fallbackName: (id) => '$id',
      );
      expect(held.map((p) => (p.name, p.skipped)), [('P1S', 2)]);

      final first = await repo.resumeAfterFailure(held.single.printerId);
      expect(first, (acknowledged: 1, restored: 2));
      expect(
        gateBlockedPrinters(
          await repo.fetch(status: 'skipped'),
          fallbackName: (id) => '$id',
        ),
        isEmpty,
      );
      expect(
        (await repo.fetch(
          status: 'pending',
        )).where((i) => i.printerId == held.single.printerId),
        hasLength(2),
      );
      expect(await repo.resumeAfterFailure(held.single.printerId), (
        acknowledged: 0,
        restored: 0,
      ), reason: 'a second resume has nothing left to clear');
    });

    test('the history is paged and cleared as the newer server does', () async {
      final own = Dio(BaseOptions(baseUrl: DemoConfig.baseUrl))
        ..httpClientAdapter = DemoHttpClientAdapter(
          DemoBackend.fresh().handle,
          latency: Duration.zero,
        );
      final repo = QueueRepository(own);
      final all = await repo.fetchHistoryPage(
        sortBy: 'date',
        reverse: false,
        limit: 1000,
      );
      expect(all.serverOrdered, isTrue);
      expect(all.total, greaterThan(1));

      final one = await repo.fetchHistoryPage(
        sortBy: 'date',
        reverse: false,
        limit: 1,
      );
      expect(one.total, all.total);
      expect(one.items.first.id, all.items.first.id);

      final cleared = await repo.clearHistory(const []);
      expect(cleared.cleared, all.total);
      expect(
        (await repo.fetchHistoryPage(
          sortBy: 'date',
          reverse: false,
          limit: 50,
        )).items,
        isEmpty,
      );
    });

    test(
      'an any-model job waits behind the gate, and resume clears it',
      () async {
        final own = Dio(BaseOptions(baseUrl: DemoConfig.baseUrl))
          ..httpClientAdapter = DemoHttpClientAdapter(
            DemoBackend.fresh().handle,
            latency: Duration.zero,
          );
        final repo = QueueRepository(own);
        expect(gateBlockedModels(await repo.fetch(status: 'pending')), [
          (model: 'P1S', waiting: 1),
        ]);

        expect(await repo.resumeModelAfterFailure('P1S'), 1);
        expect(gateBlockedModels(await repo.fetch(status: 'pending')), isEmpty);
        expect(
          await repo.resumeModelAfterFailure('P1S'),
          0,
          reason: 'a second resume has nothing left to clear',
        );
      },
    );

    test(
      'batches: an order, a shop order with a stranded plate, a grouping',
      () async {
        final repo = BatchRepository(dio);
        final batches = await repo.list();

        expect(batches, hasLength(3));
        expect(repo.ordersCapability.observedAnswer, isTrue);
        final shop = batches.firstWhere((b) => b.externalSource != null);
        expect(shop.stranded, 2);
        expect(shop.plates.last.dispatchable, isFalse);
        expect(batches.where((b) => !b.hasTargets), hasLength(1));
        expect(
          (await repo.list(
            status: PrintBatchStatus.completed,
          )).single.hasTargets,
          isFalse,
        );

        // Refused, so the shared dataset is left as it was.
        await expectLater(
          repo.dispatch(shop.id, plate: shop.plates.last),
          throwsA(
            isA<ApiException>().having(
              (e) => e.detail,
              'detail',
              contains('Charms'),
            ),
          ),
        );
      },
    );

    test('copies go into the named order, or into a new grouping', () async {
      final batches = BatchRepository(dio);
      final queue = QueueRepository(dio);
      final order = await batches.create(
        name: 'Stand ×2',
        archiveId: 1,
        plates: const [(plateId: null, plateName: null, quantity: 2)],
      );

      await queue.addFromArchive(
        1,
        quantity: 2,
        options: QueueCreateOptions(batchId: order.id, costCenterId: 1),
      );
      await queue.addFromArchive(
        1,
        quantity: 3,
        options: const QueueCreateOptions(costCenterId: 1),
      );

      final after = await batches.list();
      final filled = after.firstWhere((b) => b.id == order.id);
      expect(filled.pendingCount, 2);
      expect(filled.remainingCount, 0);
      expect(
        after.where((b) => !b.hasTargets && b.pendingCount == 3),
        hasLength(1),
      );
    });

    test('billing: the queue refuses a job as a billing server does', () async {
      final queue = QueueRepository(dio);
      Future<void> add(int? costCenter, {int quantity = 1}) =>
          queue.addFromArchive(
            1,
            quantity: quantity,
            options: QueueCreateOptions(costCenterId: costCenter),
          );
      // A 403 is an `AuthException` and a 400 an `ApiException`; the sentence is
      // what tells the two refusals apart.
      Matcher refusedWith(String text) => throwsA(
        isA<AppApiException>().having(
          (e) => e.detail,
          'detail',
          contains(text),
        ),
      );

      // The flag the app reads, and the centers it lists.
      expect(
        (await ServerSettingsRepository(dio).fetchUiFlags())['billing_enabled'],
        isTrue,
      );
      final mine = await FinanceRepository(dio).myCostCenters();
      expect(mine.where((c) => c.isPrivate), hasLength(1));
      expect(mine.where((c) => !c.canPrint), isNotEmpty);

      await expectLater(add(null), refusedWith('Cost center is required'));
      await expectLater(add(4), refusedWith('cannot print'));
      // `Maker club` has 0.40 left; the archive's filament costs more.
      await expectLater(add(3), refusedWith('exceeds available'));
      await add(1);
      await add(2, quantity: 2);

      final added = (await queue.fetch()).where((i) => i.costCenterId != null);
      expect(added.map((i) => i.costCenterId), containsAll([1, 2]));
    });

    test('billing: a job stays editable on a center since lost', () async {
      final queue = QueueRepository(dio);
      final known = {for (final i in await queue.fetch()) i.id};
      await queue.addFromArchive(
        1,
        options: const QueueCreateOptions(costCenterId: 2),
      );
      final added = (await queue.fetch()).firstWhere(
        (i) => !known.contains(i.id),
      );
      expect(added.costCenterName, isNotNull);

      final me = await AccountRepository(dio).me();
      await FinanceRepository(dio).removeMember(2, me.id);

      // Only the right to bill it is skipped, and only while it stays put.
      await queue.updateItem(added.id, manualStart: true);
      final after = (await queue.fetch()).firstWhere((i) => i.id == added.id);
      expect(after.costCenterId, 2);
      expect(after.costCenterName, added.costCenterName);
    });

    test(
      'finance: the ledger pages, and the balance is where it ends',
      () async {
        final finance = FinanceRepository(dio);
        final first = await finance.myTransactions(limit: 50, offset: 0);
        final rest = await finance.myTransactions(limit: 50, offset: 50);

        expect(first.total, 60);
        expect(first.items, hasLength(50));
        expect(rest.items, hasLength(10));
        // Newest first, and the ids do not repeat across the page edge.
        expect({
          for (final t in [...first.items, ...rest.items]) t.id,
        }, hasLength(60));
        // The personal wallet is where the newest row on no center, or on the
        // user's own, left it; a row on a shared center moves that center's.
        final personal = first.items.firstWhere(
          (t) => t.costCenterId == null || t.costCenterId == 1,
        );
        expect(
          (await finance.balance()).balance,
          closeTo(personal.balanceAfter!, 1e-9),
        );
        expect(
          first.items.any((t) => t.costCenterId == 2),
          isTrue,
          reason: 'the ledger holds charges to a shared center too',
        );
        expect(
          [...first.items, ...rest.items].map((t) => t.type).toSet(),
          containsAll([
            WalletTransactionType.printCharge,
            WalletTransactionType.deposit,
          ]),
        );
        expect(
          [
            for (final t in first.items)
              parsePrintCharge(t.description).partial,
          ].nonNulls,
          isNotEmpty,
          reason: 'the demo shows a partial charge',
        );
      },
    );

    test(
      'finance: an administrator\'s changes are what the next listing shows',
      () async {
        final finance = FinanceRepository(dio);
        Future<AppApiException> refusal(Future<void> Function() write) async {
          try {
            await write();
          } on AppApiException catch (e) {
            return e;
          }
          fail('the demo should have refused');
        }

        // Every center, the private ones of other users and a closed one included.
        final all = await finance.allCostCenters();
        expect(all.where((c) => c.isPrivate), hasLength(3));
        expect(all.where((c) => !c.isActive), isNotEmpty);

        // A new shared center, with a budget that can be replaced and removed.
        final made = await finance.createCostCenter(
          name: 'Demo lab',
          budget: const BudgetInput(CostCenterBudget.monthly, 50),
        );
        // The demo is one backend for the whole file: a failure half-way must not
        // leave the center behind. Deleted already, on a pass.
        addTearDown(() async {
          try {
            await finance.deleteCostCenter(made.id);
          } on AppApiException {
            // Gone, or still named by a row the test did not get to remove.
          }
        });
        await finance.setBudget(
          made.id,
          const BudgetInput(CostCenterBudget.total, 9),
        );
        var detail = await finance.costCenter(made.id);
        expect(detail.center.budget, CostCenterBudget.total);
        expect(detail.center.budgetLimit, 9);
        await finance.setBudget(made.id, BudgetInput.none);
        expect(
          (await finance.costCenter(made.id)).center.budget,
          CostCenterBudget.none,
        );

        // Members come and go, and a personal center takes none.
        await finance.setMember(made.id, 2, canPrint: false);
        await finance.setMember(made.id, 2, canPrint: true);
        detail = await finance.costCenter(made.id);
        expect(detail.members.single.canPrint, isTrue);
        await finance.removeMember(made.id, 2);
        expect((await finance.costCenter(made.id)).members, isEmpty);
        final private = all.firstWhere((c) => c.isPrivate);
        expect(
          (await refusal(
            () => finance.setMember(private.id, 2, canPrint: true),
          )).detail,
          contains('Private cost center memberships'),
        );
        expect(
          (await refusal(
            () => finance.updateCostCenter(private.id, name: 'x'),
          )).detail,
          contains('cannot be deactivated or renamed'),
        );

        // A rebuild repairs nothing here, but it answers with the rows it went over
        // and leaves the balance where it was.
        final settled = (await finance.balance()).balance;
        expect(await finance.rebuildLedger(), greaterThan(0));
        expect((await finance.balance()).balance, closeTo(settled, 1e-9));

        // The ledger. A deposit to the user's wallet raises the balance; one booked
        // to a shared center raises the center's own, and leaves the wallet alone.
        final before = (await finance.balance()).balance;
        await finance.adjustWallet(
          1,
          amount: 10,
          deposit: true,
          costCenterId: made.id,
        );
        expect((await finance.balance()).balance, closeTo(before, 1e-9));
        expect(
          (await refusal(() => finance.deleteCostCenter(made.id))).detail,
          contains('while transactions reference'),
        );
        final onCenter = (await finance.myTransactions(
          limit: 1,
          offset: 0,
        )).items.single;
        expect(onCenter.costCenterId, made.id);
        expect(onCenter.balanceAfter, closeTo(10, 1e-9));
        await finance.deleteTransaction(onCenter.id);

        await finance.adjustWallet(1, amount: 10, deposit: true);
        expect((await finance.balance()).balance, closeTo(before + 10, 0.11));
        final top = (await finance.myTransactions(
          limit: 1,
          offset: 0,
        )).items.single;
        expect(top.type, WalletTransactionType.deposit);
        expect(
          top.balanceAfter,
          closeTo((await finance.balance()).balance, 1e-9),
        );

        // Editing and deleting a row rebuild every balance after it.
        await finance.editTransaction(top.id, amount: 20);
        expect((await finance.balance()).balance, closeTo(before + 20, 0.11));
        await finance.deleteTransaction(top.id);
        expect((await finance.balance()).balance, closeTo(before, 0.11));
        expect(
          (await refusal(
            () => finance.addManualPrint(
              userId: 2,
              costCenterId: made.id,
              amount: 0,
            ),
          )).detail,
          contains('greater than zero'),
        );
        // A charge counts against the center's budget.
        await finance.setBudget(
          made.id,
          const BudgetInput(CostCenterBudget.total, 9),
        );
        await finance.addManualPrint(
          userId: 2,
          costCenterId: made.id,
          amount: 4,
        );
        final spent = (await finance.allCostCenters()).firstWhere(
          (c) => c.id == made.id,
        );
        expect(spent.budgetUsed, closeTo(4, 1e-9));
        expect(spent.budgetAvailable, closeTo(5, 1e-9));
        final others = await finance.transactions(
          limit: 50,
          offset: 0,
          userId: 2,
        );
        expect(others.items.first.amount, -4);
        expect(others.items.every((t) => t.userId == 2), isTrue);
        await finance.deleteTransaction(others.items.first.id);
        await finance.deleteCostCenter(made.id);
      },
    );

    test('the queue speaks the 1.2.5 contract, including auto', () async {
      // The demo is the only place tri-state calibrations can be exercised
      // without a 1.2.5 server — ours runs on 0.2.5b2 and sends booleans.
      // If this payload ever reverted to booleans, the demo would stop
      // catching the regression it was changed for, silently.
      final items = await QueueRepository(dio).fetch();

      expect(
        items.map((i) => i.bedLevelling),
        everyElement(CalibrationOption.auto),
      );
      expect(items.first.flowCali, CalibrationOption.off);
      expect(items.first.nozzleOffsetCali, CalibrationOption.auto);
      expect(
        items.first.vibrationCali,
        isTrue,
        reason: 'these three did not migrate and stay boolean',
      );
    });

    test('the demo reports a version that supports tri-state', () async {
      // Without this the print form would show two states in the demo over
      // tri-state data — the payload and the probe have to agree.
      final version = ServerVersionService(dio);

      expect(await version.reportedVersion(), isNotNull);
      expect(
        (await version.current())?.supports(ServerFeature.triStateCalibration),
        isTrue,
      );
    });

    test(
      'the reported version matches what this backend actually serves',
      () async {
        // A version claiming less than the payload hides a control over data that
        // is there; claiming more shows one over data that is not. Both read as
        // "the app is broken", so the two are pinned together here.
        final version = ServerVersionService(dio);

        expect(
          (await version.current())?.supports(ServerFeature.printLogCostEnergy),
          isTrue,
          reason: 'the print log serves cost, energy and sorting',
        );
        expect(
          (await version.current())?.supports(ServerFeature.crossModelVariants),
          isTrue,
          reason: 'library variant groups are served below',
        );
      },
    );

    test('archive list, search and purge preview', () async {
      final repo = ArchiveRepository(dio);
      final list = await repo.list();
      expect(list.length, greaterThanOrEqualTo(10));
      expect(list.first.printName, isNotNull);
      final found = await repo.search('mikrus');
      expect(found, isNotEmpty);
      final preview = await repo.purgePreview(olderThanDays: 5);
      expect(preview.count, greaterThan(0));
      expect(preview.favoritesKept, 1);
    });

    test('plates: one demo print is multi-plate, the rest are not', () async {
      final repo = ArchiveRepository(dio);
      final list = await repo.list();
      final multi = list.where((a) => a.plateId != null).toList();
      final single = list.where((a) => a.plateId == null).first;

      expect(
        multi,
        hasLength(1),
        reason: 'the demo needs one, to have a plate picker to show',
      );
      final plates = await repo.plates(multi.single.id);
      expect(plates.isMultiPlate, isTrue);
      expect(plates.plates.map((p) => p.index), [1, 2, 3]);
      expect(
        plates.byIndex(multi.single.plateId),
        isNotNull,
        reason: 'the plate the print ran on has to be one of the choices',
      );

      expect((await repo.plates(single.id)).isMultiPlate, isFalse);
    });

    test('printer media: the three outcomes the sheet has to render', () async {
      final repo = ArchiveRepository(dio);
      final printed = (await repo.list())
          .where((a) => a.printerId != null)
          .toList();
      final media = [for (final a in printed) (await repo.printerMedia(a.id))!];

      // Nothing the demo server keeps: a viewer row would open onto
      // `http://demo`, which resolves nowhere.
      expect(media.every((m) => m.localTimelapse == null), isTrue);

      // All three faces of the printer section, so browsing the archive list
      // shows each of them rather than the same answer every time.
      expect(
        media.where((m) => m.remoteFiles.isEmpty && m.warnings.isEmpty),
        isNotEmpty,
        reason: 'a print whose card has been cleared since',
      );
      expect(
        media.where(
          (m) => m.remoteFiles.any((f) => f.kind == ArchiveMediaKind.ipcam),
        ),
        isNotEmpty,
        reason: 'a print with the camera chunks still there',
      );
      expect(
        media.where(
          (m) => m.warnings.contains(ArchiveMediaWarning.ipcamUnavailable),
        ),
        isNotEmpty,
        reason: 'a printer with camera recording turned off',
      );

      expect(
        media.expand((m) => m.remoteFiles).every((f) => f.size > 0),
        isTrue,
        reason: 'sizes are all-or-nothing on the way to the download job',
      );
    });

    test(
      'a video the sheet offers is the one the file manager lists',
      () async {
        // The two views are generated from the same prints, so a file named in
        // one has to be findable in the other — otherwise the demo teaches a
        // relationship the real server does not have.
        final archives = ArchiveRepository(dio);
        final files = PrinterFilesRepository(dio);
        final print = (await archives.list()).firstWhere(
          (a) => a.printerId != null && a.id % 3 == 1,
        );
        final offered = (await archives.printerMedia(print.id))!.remoteFiles;
        expect(offered, isNotEmpty);

        for (final file in offered) {
          final dir = file.path.substring(0, file.path.lastIndexOf('/'));
          final listed = await files.listFiles(print.printerId!, dir);
          final match = listed.files
              .where((f) => f.path == file.path)
              .singleOrNull;
          expect(match, isNotNull, reason: '${file.path} is not in $dir');
          expect(match!.size, file.size);
        }
      },
    );

    test('no-3mf nudge: the demo has nothing to complain about', () async {
      // Unrouted in the demo backend, which answers 404 — the same answer an
      // older server gives, and the same "no banner" for both.
      expect(
        (await ArchiveRepository(dio).no3mfWarning()).hasFallback,
        isFalse,
      );
    });

    test('stats, slim, failures, users', () async {
      final repo = StatsRepository(dio);
      final stats = await repo.fetch();
      expect(stats.totalPrints, greaterThanOrEqualTo(10));
      expect(stats.printsByFilamentType, isNotEmpty);
      expect(stats.printsByPrinter, isNotEmpty);
      final slim = await repo.fetchSlim();
      expect(slim.length, stats.totalPrints);
      final failures = await repo.fetchFailures(days: 30);
      expect(failures.failedPrints, greaterThan(0));
      expect(failures.failuresByReason, isNotEmpty);
      final users = await repo.fetchUsers();
      // The signed-in user, and two more for an administrator's pickers.
      expect(users, hasLength(3));
      expect(users.map((u) => u.username), contains(DemoConfig.username));
    });

    test('the multi-plate print has every print of its own', () async {
      final repo = ArchiveRepository(dio);
      final multi = (await repo.list()).firstWhere((a) => a.plateId != null);

      final runs = await repo.runs(multi.id);

      expect(runs, hasLength(multi.runCount));
      expect(runs.map((r) => r.plateId).toSet(), {1, 2});
      expect(
        runs.where((r) => r.status == 'completed'),
        hasLength(multi.successfulRunCount),
      );
      expect(
        runs.where((r) => r.status == 'failed'),
        hasLength(multi.failedRunCount),
      );
      expect(
        runs.first.photos,
        multi.photos,
        reason: 'the latest print holds them',
      );
      expect(runs.every((r) => r.estimateSeconds != null), isTrue);
      expect(runs.any((r) => r.notes != null), isTrue);
      expect(await repo.runsCapability.supported, isTrue);
    });

    test('the duplicate demo archive merges into the oldest', () async {
      final repo = ArchiveRepository(dio);
      expect(await repo.mergeCount(), 1);
      final group = (await repo.mergePreview()).single;
      expect(group.mergeable, isTrue);
      expect(group.survivor.name, 'Handle');
      final before = (await repo.list()).length;

      final result = await repo.merge([group.survivor.id, 12345]);

      expect(result.merged, [group.survivor.id]);
      expect(result.skipped.single.reason, 'not_a_group');
      expect((await repo.list()).length, before - 1);
      final runs = await repo.runs(group.survivor.id);
      expect(runs, hasLength(2));
      // The merged archive's totals are those of both prints, not the one the
      // survivor had before.
      final merged = (await repo.list()).firstWhere(
        (a) => a.id == group.survivor.id,
      );
      expect(
        merged.totalFilamentCost,
        closeTo(runs.fold<double>(0, (sum, r) => sum + (r.cost ?? 0)), 0.005),
      );
      expect(await repo.mergeCount(), 0);
    });

    test('the calendar reads this month\'s prints', () async {
      // A demo of its own, asked under the fixed clock: the shared one has
      // already dated its prints by the real day.
      // The 1st of a year: "last month" is in another one.
      final now = DateTime(2031, 1, 1, 0, 30);
      final repo = ArchiveRepository(
        Dio(BaseOptions(baseUrl: DemoConfig.baseUrl))
          ..httpClientAdapter = DemoHttpClientAdapter(
            withClock(Clock.fixed(now), DemoBackend.fresh).handle,
            latency: Duration.zero,
          ),
      );
      final rows = await withClock(
        Clock.fixed(now),
        () => repo.printsBetween(
          DateTime(now.year, now.month - 1),
          DateTime(now.year, now.month + 1, 0),
        ),
      );

      expect(rows, isNotEmpty);
      expect(rows!.every((r) => r.archiveId != null), isTrue);
      expect(await repo.printsCapability.supported, isTrue);
    });

    test('a verdict for one print leaves the others alone', () async {
      final repo = ArchiveRepository(dio);
      final multi = (await repo.list()).firstWhere((a) => a.plateId != null);
      final failed = (await repo.runs(
        multi.id,
      )).firstWhere((r) => r.status == 'failed');

      final result = await repo.setVerdict(
        multi.id,
        PrintVerdict.reject,
        runId: failed.id,
      );

      expect(result.applied, isTrue);
      final after = await repo.runs(multi.id);
      expect(
        after.firstWhere((r) => r.id == failed.id).userVerdict,
        PrintVerdict.reject,
      );
      expect(after.first.userVerdict, isNot(PrintVerdict.reject));
    });
  });

  group('print log', () {
    final repo = PrintLogRepository(dio);

    test('the page carries the runs, the orphans among them', () async {
      final page = await repo.list();
      expect(page.items, isNotEmpty);
      expect(page.total, greaterThanOrEqualTo(page.items.length));
      // The runs whose archive is gone are the half of this table nothing else
      // in the app can reach — a demo without them misrepresents the screen.
      expect(page.items.where((e) => e.isOrphan), isNotEmpty);
      expect(page.items.first.printerName, isNotNull);
    });

    test('filters narrow it the way the server does', () async {
      final failed = await repo.list(status: 'failed');
      expect(failed.items, isNotEmpty);
      expect(failed.items.every((e) => e.status == 'failed'), isTrue);

      final searched = await repo.list(search: 'mikrus');
      expect(searched.items, hasLength(1));
      expect(searched.total, 1);
    });

    test(
      'cost and energy come through, and a plugless run stays null',
      () async {
        final page = await repo.list();
        final withPlug = page.items.firstWhere((e) => e.energyKwh != null);

        expect(withPlug.cost, isNotNull);
        expect(withPlug.energyCost, isNotNull);
        // Null, not zero: "no smart plug behind this printer" has to read
        // differently from a run that drew nothing.
        expect(page.items.any((e) => e.energyKwh == null), isTrue);
      },
    );

    test('sorting is applied, not accepted and ignored', () async {
      final cheapest = await repo.list(
        sort: PrintLogSort.filamentUsed,
        descending: false,
      );
      final heaviest = await repo.list(sort: PrintLogSort.filamentUsed);

      final light = cheapest.items.map((e) => e.filamentUsedGrams).nonNulls;
      final heavy = heaviest.items.map((e) => e.filamentUsedGrams).nonNulls;
      expect(light.first, lessThanOrEqualTo(light.last));
      expect(heavy.first, greaterThanOrEqualTo(heavy.last));
    });

    test('paging walks the log without repeating a row', () async {
      final first = await repo.list(limit: 3, offset: 0);
      final second = await repo.list(limit: 3, offset: 3);
      expect(first.items, hasLength(3));
      expect(first.total, second.total);
      expect(
        first.items
            .map((e) => e.id)
            .toSet()
            .intersection(second.items.map((e) => e.id).toSet()),
        isEmpty,
      );
    });
  });

  group('smart plugs', () {
    test('list + status + control round-trip', () async {
      final repo = SmartPlugsRepository(dio);
      final plugs = await repo.fetchPlugs();
      expect(plugs, hasLength(3));
      expect(plugs.first.printerId, 1);
      // The dual-nozzle H2D has one, so its controller overview is the fullest.
      expect(plugs.last.printerId, 6);
      final status = await repo.fetchStatus(1);
      expect(status!.isOn, isTrue);
      expect(status.powerW, greaterThan(0));
      await repo.control(1, SmartPlugAction.off);
      final off = await repo.fetchStatus(1);
      expect(off!.isOn, isFalse);
      await repo.control(1, SmartPlugAction.on);
    });
  });

  group('slicer pipelines', () {
    test('two bundles, one targeted at a class and one not yet', () async {
      final list = await PipelinesRepository(dio).list();

      expect(list, hasLength(2));
      final targeted = list.firstWhere((p) => p.name == 'Gridfinity PETG');
      expect(targeted.targetKind, PipelineTargetKind.printerClass);
      expect(targeted.targetModelClass, 'X1C');
      expect(targeted.isRunnable, isTrue);

      // What every bundle saved from the slice form looks like — the create
      // schema carries no target — and the only way to reach the amber
      // "set a target" line and the edit screen behind it.
      final fresh = list.firstWhere((p) => p.name == 'Nightly ASA brackets');
      expect(fresh.isRunnable, isFalse);
    });

    test(
      'the online printers\' spools map to slice profiles (#3172)',
      () async {
        // The slice form offers its filters and the Pick button only once this
        // answers, and a spool the catalogue cannot name is greyed out.
        final repo = SlicerRepository(dio);
        final printers = (await repo.loadedSpools())!;
        final filaments = (await repo.presets()).filaments;

        expect(printers, isNotEmpty);
        expect(
          printers.any((p) => p.name == 'A1 mini'),
          isFalse,
          reason: 'offline printers are left out, as on the server',
        );
        final matched = matchedFilamentKeys(
          printers,
          filaments: filaments,
          index: buildFilamentNameIndex(filaments),
          selectedPrinterName: null,
          registry: const {},
        );
        expect(matched, contains('standard:Bambu PLA Basic @BBL X1C'));
      },
    );

    test(
      "the H3C's loaded inputs come back as trays 0-8 of unit 255",
      () async {
        final printers = (await SlicerRepository(dio).loadedSpools())!;
        final h3c = printers.singleWhere((p) => p.model == 'H3C');
        expect(h3c.external, isNotEmpty);
        for (final tray in h3c.external) {
          expect(tray.amsId, 255);
          expect(tray.trayId, inInclusiveRange(0, 8));
        }
      },
    );

    test('the stored preset refs resolve against /slicer/presets', () async {
      // The same catalogue the slice form's pickers read, or every row of the card would
      // read "No longer in the catalog".
      final presets = await SlicerRepository(dio).presets();
      final pipeline = (await PipelinesRepository(dio).list()).first;

      for (final ref in [
        pipeline.printerPreset,
        pipeline.processPreset,
        ...pipeline.filamentPresets,
      ]) {
        final slot = ref == pipeline.printerPreset
            ? PresetSlot.printer
            : ref == pipeline.processPreset
            ? PresetSlot.process
            : PresetSlot.filament;
        expect(
          isUnresolved(resolvePresetRef(presets, ref, slot)),
          isFalse,
          reason: '${ref.source}/${ref.id} is missing from the catalogue',
        );
      }
    });

    test(
      'a class pre-flight reports every candidate, and why each fails',
      () async {
        // The reason the fleet carries two X1Cs. Printer 1 holds PETG and
        // printer 5 holds PLA only, so the mismatch is computed off the fixture
        // rather than fabricated.
        final report = await PipelinesRepository(
          dio,
        ).checkEligibility(1, source: const PipelineSource.libraryFile(6));

        expect(report.ok, isTrue, reason: 'one candidate passing is enough');
        expect(report.printerReports, hasLength(2));
        expect(report.eligibleCount, 1);
        expect(
          report.issues,
          isEmpty,
          reason: 'on the class path every problem belongs to a printer',
        );

        final bad = report.printerReports.firstWhere((r) => !r.ok);
        expect(bad.printerName, 'X1 Carbon #2');
        expect(
          bad.issues.single.kind,
          EligibilityIssueKind.filamentTypeMismatch,
        );
        expect(bad.issues.single.expected, 'PETG');
        expect(bad.issues.single.actual, 'PLA');
      },
    );

    test(
      'an untargeted pipeline is refused before it can spend anything',
      () async {
        final report = await PipelinesRepository(
          dio,
        ).checkEligibility(2, source: const PipelineSource.libraryFile(6));

        expect(report.ok, isFalse);
        expect(report.issues.single.kind, EligibilityIssueKind.classNotSet);
      },
    );

    test('running it unforced is refused with the report itself', () async {
      // The 409 whose body *is* the pre-flight, which is what lets one widget
      // render both answers.
      await expectLater(
        PipelinesRepository(
          dio,
        ).run(2, source: const PipelineSource.libraryFile(6)),
        throwsA(isA<PipelineNotEligible>()),
      );
    });

    test('a forced run dispatches, and records that it was forced', () async {
      final run = await PipelinesRepository(
        dio,
      ).run(2, source: const PipelineSource.libraryFile(6), force: true);

      expect(run.status, PipelineRunStatus.dispatching);
      expect(run.eligibilityOverridden, isTrue);
      expect(run.jobs, hasLength(1));
    });

    test('copies spread over the class per the fanout strategy', () async {
      final run = await PipelinesRepository(
        dio,
      ).run(1, source: const PipelineSource.libraryFile(6), copies: 3);

      expect(run.copies, 3);
      // `max_parallel` pins nothing: the scheduler hands each copy to whichever
      // matching printer frees up first, so no copy carries a printer yet.
      expect(run.jobs.every((j) => j.assignedPrinterName == null), isTrue);
    });

    test('the copies ceiling comes from the server, not a built-in', () async {
      final settings = await ServerSettingsRepository(dio).fetch();

      expect(
        settings['pipeline_max_copies'],
        12,
        reason: 'deliberately not the server default of 50',
      );
    });
  });

  group('pipeline runs', () {
    test('the list pages, and says how many the filter matched', () async {
      final repo = PipelinesRepository(dio);
      final first = await repo.runs();

      expect(first.runs, hasLength(25), reason: 'one page');
      expect(first.total, greaterThan(25), reason: 'so "load more" appears');

      final second = await repo.runs(offset: 25);
      expect(second.runs, isNotEmpty);
      expect(
        {
          ...first.runs.map((r) => r.id),
        }.intersection({...second.runs.map((r) => r.id)}),
        isEmpty,
        reason: 'the second page does not repeat the first',
      );
    });

    test('every state the card renders differently is present', () async {
      final runs = (await PipelinesRepository(dio).runs()).runs;
      final byStatus = {for (final r in runs) r.status};

      expect(
        byStatus,
        containsAll([
          PipelineRunStatus.inProgress,
          PipelineRunStatus.partialFailure,
          PipelineRunStatus.failed,
          PipelineRunStatus.completed,
        ]),
      );
    });

    test('a run whose source was deleted offers no retry', () async {
      // `ondelete="SET NULL"` empties both source columns while the run stays,
      // and `retry-failed` then answers 400 — so the button has to be absent.
      // Selected by the state, not by a null name: this file's backend is one
      // shared instance, so the runs the tests above dispatched are in the list
      // too and a looser finder would pick one of those.
      final runs = (await PipelinesRepository(dio).runs()).runs;
      final orphan = runs.firstWhere(
        (r) => r.hasRetryableCopies && r.sourceLibraryFileId == null,
      );

      expect(
        orphan.hasRetryableCopies,
        isTrue,
        reason: 'it did fail — this is not the "nothing to retry" case',
      );
      expect(orphan.canRetry, isFalse);
      await expectLater(
        PipelinesRepository(dio).retryFailed(orphan.id),
        throwsA(isA<AppApiException>()),
        reason: 'and the server agrees, with a 400',
      );
    });

    test(
      'retry-failed opens a new run linked to the one it re-attempts',
      () async {
        final repo = PipelinesRepository(dio);
        final parent = (await repo.runs()).runs.firstWhere(
          (r) => r.canRetry && r.copiesFailed == 1,
        );

        final retry = await repo.retryFailed(parent.id);

        expect(retry.id, isNot(parent.id));
        expect(retry.parentRunId, parent.id);
        expect(retry.copies, 1, reason: 'one copy failed, one is re-attempted');
      },
    );

    test('cancelling is idempotent, and stops the copies not yet sent', () async {
      final repo = PipelinesRepository(dio);
      final live = (await repo.runs()).runs.firstWhere(
        (r) => r.status == PipelineRunStatus.inProgress,
      );

      final cancelled = await repo.cancel(live.id);
      expect(cancelled.status, PipelineRunStatus.cancelled);

      // Pressed twice: a terminal run comes back untouched rather than refused.
      final again = await repo.cancel(live.id);
      expect(again.status, PipelineRunStatus.cancelled);
    });

    test('clearing drops the finished runs and keeps the live ones', () async {
      final repo = PipelinesRepository(dio);
      final before = await repo.runs();
      final live = before.runs
          .where((r) => !r.status.isTerminal)
          .map((r) => r.id)
          .toSet();

      final deleted = await repo.clearTerminalRuns();
      expect(deleted, greaterThan(0));

      final after = await repo.runs();
      expect(after.runs.every((r) => !r.status.isTerminal), isTrue);
      expect(after.runs.map((r) => r.id).toSet(), live);
    });
  });

  group('maintenance log', () {
    // Own backend: the resets and deletions must not leak into the shared one.
    MaintenanceRepository fresh() => MaintenanceRepository(
      Dio(BaseOptions(baseUrl: DemoConfig.baseUrl))
        ..httpClientAdapter = DemoHttpClientAdapter(
          DemoBackend.fresh().handle,
          latency: Duration.zero,
        ),
    );

    test(
      'a printer\'s log is its resets, newest first, with who and when',
      () async {
        final repo = fresh();

        final page = await repo.fetchLog(1);

        expect(page.total, 3);
        expect(page.items.map((e) => e.id), [4, 2, 1]);
        expect(page.items.first.performedByUsername, DemoConfig.username);
        expect(page.items.any((e) => e.notes != null), isTrue);
      },
    );

    test(
      'a reset enters the log with its comment and the printer\'s hours',
      () async {
        final repo = fresh();
        final overview = await repo.fetchOverview();
        final item = overview
            .firstWhere((o) => o.printerId == 1)
            .maintenanceItems
            .first;
        final before = (await repo.fetchLog(1)).total;

        await repo.perform(item.id, notes: 'Done in the demo');

        final page = await repo.fetchLog(1);
        expect(page.total, before + 1);
        expect(page.items.first.notes, 'Done in the demo');
        expect(page.items.first.maintenanceTypeName, item.maintenanceTypeName);
        expect(page.items.first.hoursAtMaintenance, greaterThan(0));
      },
    );

    test('paging and an unknown printer', () async {
      final repo = fresh();

      expect((await repo.fetchLog(1, limit: 2)).items, hasLength(2));
      expect((await repo.fetchLog(1, offset: 2)).items, hasLength(1));
      final beyond = await repo.fetchLog(1, offset: 100);
      expect(beyond.items, isEmpty);
      expect(beyond.total, 3);
      await expectLater(
        repo.fetchLog(999),
        throwsA(
          isA<AppApiException>().having((e) => e.statusCode, 'status', 404),
        ),
      );
    });

    test('an entry goes, and the task\'s state stays', () async {
      final repo = fresh();
      final first = (await repo.fetchLog(1)).items.first;

      await repo.deleteLogEntry(first.id);

      expect(
        (await repo.fetchLog(1)).items.map((e) => e.id),
        isNot(contains(first.id)),
      );
      await expectLater(
        repo.deleteLogEntry(first.id),
        throwsA(
          isA<AppApiException>().having((e) => e.statusCode, 'status', 404),
        ),
      );
    });

    test('a cleanup takes the older entries, of a printer or of all', () async {
      final repo = fresh();

      // Printer 1 has entries 20, 60 and 120 days old; 30 days keeps one.
      expect(await repo.cleanUpLog(olderThanDays: 30, printerId: 1), 2);
      expect((await repo.fetchLog(1)).total, 1);
      // Printer 2 had 45 and 10 days: a fleet cleanup at 30 takes one more.
      expect(await repo.cleanUpLog(olderThanDays: 30), 1);
      expect((await repo.fetchLog(2)).total, 1);
      expect(await repo.cleanUpLog(olderThanDays: 36500), 0);
    });

    test('the export is CSV with a byte order mark and a header', () async {
      final file = await fresh().exportLog(printerId: 1);

      expect(file.bytes.take(3), [0xEF, 0xBB, 0xBF]);
      expect(
        utf8.decode(file.bytes.skip(3).toList()),
        startsWith('Performed at (UTC),Printer,Task,'),
      );
    });
  });

  group('maintenance', () {
    // `_get_printer_maintenance_internal` counts a task only `if enabled`.
    test('a muted task counts neither as due nor as a warning', () async {
      // Own backend: the mute must not leak into the shared one.
      final own = Dio(BaseOptions(baseUrl: DemoConfig.baseUrl))
        ..httpClientAdapter = DemoHttpClientAdapter(DemoBackend.fresh().handle);
      final repo = MaintenanceRepository(own);
      Future<PrinterMaintenanceOverview> x1c() async =>
          (await repo.fetchOverview()).firstWhere((o) => o.printerId == 1);
      final before = await x1c();
      final due = before.maintenanceItems.firstWhere((i) => i.isDue);

      await repo.updateItem(due.id, enabled: false);

      final after = await x1c();
      expect(after.dueCount, before.dueCount - 1);
      expect(after.warningCount, before.warningCount);
      expect(
        after.maintenanceItems.firstWhere((i) => i.id == due.id).enabled,
        isFalse,
      );

      final warned = after.maintenanceItems.firstWhere(
        (i) => i.isWarning && !i.isDue,
      );
      await repo.updateItem(warned.id, enabled: false);
      expect((await x1c()).warningCount, after.warningCount - 1);
    });

    test('overview, types, perform resets counters', () async {
      final repo = MaintenanceRepository(dio);
      final overview = await repo.fetchOverview();
      expect(
        overview,
        hasLength(8),
        reason: 'one row per printer in the fleet',
      );
      final x1c = overview.firstWhere((o) => o.printerId == 1);
      expect(x1c.dueCount, greaterThan(0));
      final dueItem = x1c.maintenanceItems.firstWhere((i) => i.isDue);

      final types = await repo.fetchTypes();
      expect(types.length, greaterThanOrEqualTo(4));

      await repo.perform(dueItem.id);
      final after = await repo.fetchPrinter(1);
      expect(
        after!.maintenanceItems.firstWhere((i) => i.id == dueItem.id).isDue,
        isFalse,
      );
      final history = await repo.fetchHistory(dueItem.id);
      expect(history, isNotEmpty);
    });
  });

  group('inventory (native)', () {
    test('the demo says it runs the built-in inventory', () async {
      expect(await detectInventoryBackend(dio), InventoryBackend.native);
    });

    final source = NativeInventorySource(dio);

    test('assigning a spool answers all three ways the server does', () async {
      final loaded = (await PrintersRepository(
        dio,
      ).fetchStatus(5))!.ams!.first.trays!.first;
      expect(loaded.trayType, isNotNull, reason: 'the configured case');
      // A4 on the X1 Carbon is the demo's empty slot, and a PA-CF spool is put in
      // it without its filament fed (what the drying plan counts as "not
      // loaded"): it is taken off for the case below and given back after.
      await source.unassignSpool(1, 0, 3);
      addTearDown(
        () => source.assignSpool(
          const SpoolAssignmentDraft(
            spoolId: 9,
            printerId: 1,
            amsId: 0,
            trayId: 3,
          ),
        ),
      );
      final held = {
        for (final a in await source.fetchAssignments())
          (a.printerId, a.amsId, a.trayId),
      };

      // A4 on the X1 Carbon is the demo's empty slot; the A1 mini is offline.
      for (final (printerId, trayId, outcome) in [
        (5, 0, SlotConfigOutcome.configured),
        (1, 3, SlotConfigOutcome.waitsForSpool),
        (3, 3, SlotConfigOutcome.waitsForPrinter),
      ]) {
        // The demo is one instance across this file, so only a free slot is
        // taken, and given back.
        expect(held, isNot(contains((printerId, 0, trayId))));
        final draft = SpoolAssignmentDraft(
          spoolId: 7,
          printerId: printerId,
          amsId: 0,
          trayId: trayId,
        );
        expect(await source.assignSpool(draft), outcome, reason: '$printerId');
        await source.unassignSpool(printerId, 0, trayId);
      }
    });

    test('the spool re-read before a job is on offer', () async {
      final settings = QueueSettings.fromSettings(
        await ServerSettingsRepository(dio).fetch(),
      );
      expect(settings.flag(QueueSetting.rereadSpools), isTrue);
    });

    test('the printing job follows its backup spool', () async {
      final item = (await QueueRepository(
        dio,
      ).fetch()).firstWhere((i) => i.status == 'printing');
      final status = (await PrintersRepository(dio).fetchStatus(1))!;
      final chip = resolveQueueFilaments(
        item,
        const [],
        buildLoadedFilaments(status),
        status,
      ).single;
      expect((chip.slotLabel, chip.emptySlot), ('A2', false));
    });

    test(
      'a queued job mapped to an empty tray shows the warning chip',
      () async {
        final item = (await QueueRepository(
          dio,
        ).fetch()).firstWhere((i) => i.id == 101);
        final status = (await PrintersRepository(dio).fetchStatus(1))!;
        final chips = resolveQueueFilaments(
          item,
          const [],
          buildLoadedFilaments(status),
          status,
        );
        expect(chips.single.emptySlot, isTrue);
        expect(chips.single.slotLabel, 'A4');
      },
    );

    test('the second X1C shows unconfigured slots, one with a spool', () async {
      final status = (await PrintersRepository(dio).fetchStatus(5))!;
      final trays = status.ams!.single.trays!;
      expect(trays[2].emptyKind, EmptySlotKind.unconfigured);
      expect(trays[3].emptyKind, EmptySlotKind.unconfigured);
      final assignments = await source.fetchAssignments(printerId: 5);
      expect(assignments.any((a) => a.amsId == 0 && a.trayId == 2), isTrue);
      expect(assignments.any((a) => a.amsId == 0 && a.trayId == 3), isFalse);
    });

    test('spools, assignments, reference data', () async {
      final spools = await source.fetchSpools();
      expect(spools.length, greaterThanOrEqualTo(7));
      expect(spools.every((s) => !s.isArchived), isTrue);
      final withArchived = await source.fetchSpools(includeArchived: true);
      expect(withArchived.length, spools.length + 1);

      final assignments = await source.fetchAssignments();
      expect(assignments, isNotEmpty);

      final usage = await source.fetchUsage(spools.first.id);
      expect(usage, isNotEmpty);

      expect(await source.fetchCoreWeights(), isNotEmpty);
      expect(await source.fetchColors(), isNotEmpty);
      expect(await source.fetchFilamentPresets(), isNotEmpty);
      final locations = await source.fetchLocations();
      expect(locations.map((l) => l.name), contains('Dry box'));
      // The id is what the location's sensors are keyed by, so a catalog row
      // that arrives without one takes the storage-conditions pills with it.
      expect(locations.every((l) => l.id > 0), isTrue);
    });

    test('the consumed counter is a separate number from remaining', () async {
      final spools = await source.fetchSpools();
      // One demo spool has had its counter reset before, so the two numbers
      // must not be reconstructible from each other.
      final reset = spools.firstWhere((s) => s.weightUsedBaseline > 0);
      expect(reset.consumedWeight, lessThan(reset.weightUsed));
      expect(
        spools.map((s) => s.consumedWeight).reduce((a, b) => a + b),
        greaterThan(0),
        reason: 'the shelf total the list header shows',
      );

      // Resetting zeroes the counter and leaves the spool as empty as it was.
      final target = spools.firstWhere((s) => s.consumedWeight > 0);
      await source.resetUsage(target.id);
      final after = (await source.fetchSpools()).firstWhere(
        (s) => s.id == target.id,
      );
      expect(after.consumedWeight, 0);
      expect(after.remainingWeight, target.remainingWeight);
    });

    test('spool CRUD round-trip', () async {
      const draft = SpoolDraft(
        material: 'PLA',
        brand: 'Test',
        colorName: 'Cyan',
        rgba: '00FFFFFF',
        labelWeight: 1000,
      );
      final created = await source.createSpool(draft);
      expect(created.material, 'PLA');
      expect(created.rgba, '00FFFFFF');

      final updated = await source.updateSpool(
        created.id,
        const SpoolDraft(material: 'PLA', note: 'edited'),
      );
      expect(updated.note, 'edited');

      await source.archiveSpool(created.id);
      await source.restoreSpool(created.id);
      await source.resetUsage(created.id);
      await source.deleteSpool(created.id);
      final after = await source.fetchSpools(includeArchived: true);
      expect(after.any((s) => s.id == created.id), isFalse);
    });

    test('bulk operations on a selection round-trip', () async {
      // Spools of its own, deleted at the end, so the counts the first test
      // asserts stay true whatever order the group runs in.
      final ids = <int>[
        for (var i = 0; i < 3; i++)
          (await source.createSpool(
            SpoolDraft(material: 'PLA', colorName: 'Bulk $i'),
          )).id,
      ];
      const unknown = 999999;

      final updated = await source.bulkUpdate([
        ...ids,
        unknown,
      ], const SpoolBulkPatch(brand: 'Bulked', note: 'mass edit'));
      expect((updated.ok, updated.failed), (3, 1));
      expect(updated.notFound, [unknown]);
      final shelf = await source.fetchSpools(includeArchived: true);
      final touched = shelf.where((s) => ids.contains(s.id));
      expect(touched.every((s) => s.brand == 'Bulked'), isTrue);
      expect(touched.every((s) => s.note == 'mass edit'), isTrue);

      final archived = await source.bulkArchive(ids);
      expect((archived.ok, archived.skipped), (3, 0));
      // Asking twice is not a failure — the shelf already reads as intended.
      final again = await source.bulkArchive(ids);
      expect((again.ok, again.skipped, again.failed), (0, 3, 0));

      final restored = await source.bulkRestore(ids);
      expect((restored.ok, restored.skipped), (3, 0));

      final reset = await source.bulkResetUsage([...ids, unknown]);
      // The route answers with a count and nothing else, so the unknown id
      // shows up only as the gap against what was asked for.
      expect((reset.ok, reset.failed), (3, 1));

      final deleted = await source.bulkDelete(ids);
      expect((deleted.ok, deleted.failed), (3, 0));
      final after = await source.fetchSpools(includeArchived: true);
      expect(after.any((s) => ids.contains(s.id)), isFalse);
    });

    test('an empty selection and an empty edit are refused', () async {
      // Posted raw: the source short-circuits both before they leave the
      // phone, so going through it would assert the client guard and never
      // reach the refusal these routes actually answer with.
      Matcher rejects(int status) => throwsA(
        isA<DioException>().having(
          (e) => e.response?.statusCode,
          'status',
          status,
        ),
      );

      await expectLater(
        dio.post<dynamic>(
          '/api/v1/inventory/spools/bulk-archive',
          data: {'ids': <int>[]},
        ),
        rejects(400),
      );
      await expectLater(
        dio.post<dynamic>(
          '/api/v1/inventory/spools/bulk-update',
          data: {
            'ids': [1],
            'update': <String, dynamic>{},
          },
        ),
        rejects(400),
      );
    });

    // Last in the group on purpose: it registers a spool and pins it to a
    // slot, and the counts asserted above are taken before that.
    test(
      'registering an AMS slot creates the spool and pins it there',
      () async {
        // P1S slot 3 holds a tagged Bambu spool the shelf has never seen — the
        // state the affordance exists for.
        final id = await source.createSpoolFromSlot(
          printerId: 2,
          amsId: 0,
          trayId: 2,
        );
        expect(id, isNotNull);

        final spools = await source.fetchSpools();
        final created = spools.firstWhere((s) => s.id == id);
        expect(created.material, 'PLA');
        expect(created.subtype, 'Basic');
        expect(created.rgba, '00AE42FF');
        expect(normalizeTagUid(created.tagUid), 'B7A21C0439E5D168');

        final assignments = await source.fetchAssignments();
        final pinned = assignments.firstWhere((a) => a.spoolId == id);
        expect(pinned.printerId, 2);
        expect(pinned.amsId, 0);
        expect(pinned.trayId, 2);
      },
    );

    test('a slot without a tag is refused, not silently duplicated', () async {
      // X1C slot 3 runs a third-party PETG: filament, but no identity.
      await expectLater(
        () => source.createSpoolFromSlot(printerId: 1, amsId: 0, trayId: 2),
        throwsA(isA<ApiException>().having((e) => e.statusCode, 'status', 400)),
      );
    });

    test('an empty slot is refused too', () async {
      await expectLater(
        () => source.createSpoolFromSlot(printerId: 2, amsId: 0, trayId: 3),
        throwsA(isA<ApiException>().having((e) => e.statusCode, 'status', 400)),
      );
    });
  });

  group('storage-location sensors', () {
    test('bindings and readings parse, with all three pill states', () async {
      final repo = LocationSensorsRepository(dio, ServerVersionService(dio));
      expect(await repo.sensorsCapability.supported, isTrue);

      final bindings = await repo.listBindings();
      expect(bindings, hasLength(3));
      // All on "Dry box", the one demo location the reading is about.
      expect(bindings.every((b) => b.locationId == 3), isTrue);
      expect(bindings.every((b) => b.showOnCard), isTrue);

      final readings = await repo.readings(3);
      expect(readings.map((r) => r.category), [
        LocationSensorCategory.temperature,
        LocationSensorCategory.humidity,
        LocationSensorCategory.battery,
      ]);
      expect(readings.map((r) => r.formattedValue), ['24.4°C', '47.2%', '78%']);
      // The three states the pills draw differently: plain, over threshold,
      // and last-known because the poller could not reach it.
      expect(readings.map((r) => r.alerting), [false, true, false]);
      expect(readings.map((r) => r.reachable), [true, true, false]);

      // A location nobody measures answers with nothing, not a 404.
      expect(await repo.readings(1), isEmpty);
    });
  });

  group('AI failure detection', () {
    test('every running print has an entry, the idle machines none', () async {
      final status = (await AiDetectionRepository(dio).fetch())!;

      expect(status.enabled, isTrue);
      expect(status.monitoredPrinters, isNull);
      // The default: printers 1 and 6 print.
      expect(status.perPrinter.keys, unorderedEquals([1, 6]));
      expect(status.detectionFor(1)!.cls, AiDetectionClass.safe);
      expect(status.detectionFor(1)!.printQuality, 9);
      expect(status.detectionFor(6)!.cls, AiDetectionClass.warning);
      expect(status.detectionFor(2), isNull);
    });

    test('with nobody printing there is nothing to rate', () async {
      DemoBackend.printingPrinters = 0;
      addTearDown(
        () =>
            DemoBackend.printingPrinters = DemoBackend.defaultPrintingPrinters,
      );
      final status = (await AiDetectionRepository(dio).fetch())!;
      expect(status.enabled, isTrue);
      expect(status.perPrinter, isEmpty);
    });
  });

  group('external links', () {
    test(
      'parse, with a count, none, a count past 99 and no field at all',
      () async {
        final links = await ExternalLinksRepository(dio).fetch();

        expect(links.map((l) => l.name), [
          'Bambuddy Orders',
          'Spoolman',
          'Home Assistant',
          'Print farm wiki',
        ]);
        expect(links.map((l) => l.badge), [3, 0, 128, 0]);
        expect(links.map((l) => l.badgeCount), [3, 0, 128, null]);
        expect(links.every((l) => l.address.isNotEmpty), isTrue);
      },
    );
  });

  group('projects', () {
    test('list, detail, bom, timeline', () async {
      final repo = ProjectsRepository(dio);
      final list = await repo.list();
      expect(list, hasLength(2));
      expect(list.first.archives, isNotEmpty);
      final detail = await repo.get(1);
      expect(detail.stats, isNotNull);
      expect(detail.stats!.totalArchives, greaterThan(0));
      final bom = await repo.bom(1);
      expect(bom, hasLength(2));
      expect(await repo.timeline(1), isEmpty);
    });

    test('uploads are refused the way the screens expect', () async {
      // Each route used to fall through to a 200 with an empty body. The import
      // screen's parse threw a TypeError past its AppApiException catch; the
      // attachment and cover screens announced a file saved that went nowhere.
      final dir = await Directory.systemTemp.createTemp('demo_upload');
      addTearDown(() => dir.delete(recursive: true));
      final file = File('${dir.path}/upload.zip')..writeAsBytesSync([0]);
      final repo = ProjectsRepository(dio);

      final uploads = <String, Future<void> Function()>{
        'import': () =>
            repo.importFile(filePath: file.path, filename: 'upload.zip'),
        'attachment': () => repo.uploadAttachment(
          1,
          filePath: file.path,
          filename: 'upload.zip',
        ),
        'cover': () => repo.uploadCoverImage(
          1,
          filePath: file.path,
          filename: 'cover.png',
        ),
      };
      for (final MapEntry(:key, :value) in uploads.entries) {
        await expectLater(
          value(),
          throwsA(isA<AppApiException>()),
          reason: key,
        );
      }
    });
  });

  group('library', () {
    test('files, folders, stats, trash', () async {
      final repo = LibraryRepository(dio);
      final rootFiles = await repo.listFiles();
      // The four un-sliced sources, the one sliced file at the root, and its
      // version listed from a folder.
      expect(rootFiles, hasLength(6));
      expect(rootFiles.where((f) => !f.variantElsewhere), hasLength(5));
      final all = await repo.listAllFiles();
      expect(all.length, greaterThanOrEqualTo(6));
      final folderFiles = await repo.listFiles(folderId: 1);
      expect(folderFiles, hasLength(3));
      expect(await repo.listFolders(), hasLength(2));
      final stats = await repo.stats();
      expect(stats.totalFiles, all.length);
      expect(await repo.listTrash(), isEmpty);
    });

    test(
      'queueing a file that clears its plate carries the flag over',
      () async {
        // The real route copies `clears_plate` off each file (library.py).
        final flagged = (await LibraryRepository(
          dio,
        ).listAllFiles()).firstWhere((f) => f.clearsPlate);

        await dio.post<dynamic>(
          '/api/v1/library/files/add-to-queue',
          data: {
            'file_ids': [flagged.id],
          },
        );

        final queue = await QueueRepository(dio).fetch();
        expect(queue.last.clearsPlate, isTrue);
      },
    );

    test('a folder moves into another one and back to the root', () async {
      final repo = LibraryRepository(dio);

      await repo.moveFolder(2, parentId: 1);
      expect(
        (await repo.listFolders()).firstWhere((f) => f.id == 2).parentId,
        1,
      );

      await repo.moveFolder(2);
      expect(
        (await repo.listFolders()).firstWhere((f) => f.id == 2).parentId,
        isNull,
      );
    });
  });

  group('misc endpoints', () {
    test('firmware, makerworld, cloud, settings', () async {
      final fw = await FirmwareRepository(dio).fetchUpdates();
      expect(fw.updates, hasLength(3));
      expect(fw.updatesAvailable, 1);

      final mw = await MakerWorldRepository(dio).status();
      expect(mw.canDownload, isFalse);

      final cloud = await CloudRepository(dio).status();
      expect(cloud.isAuthenticated, isFalse);

      final settings = await ServerSettingsRepository(dio).fetch();
      expect(settings['require_plate_clear'], isFalse);
      expect(
        settings['use_slicer_api'],
        isTrue,
        reason: 'the flag that gates every Slice button in the app',
      );
    });

    test('printer files + storage + AMS history', () async {
      final listing = await PrinterFilesRepository(dio).listFiles(1, '/');
      expect(listing.files, isNotEmpty);
      expect(listing.files.any((f) => f.isDirectory), isTrue);
      expect(listing.printerUnavailable, isFalse);
      final storage = await PrinterFilesRepository(dio).fetchStorage(1);
      expect(storage.hasData, isTrue);

      // Downloading is served, not faked with a fallback: a single file comes
      // back as bytes, capped at 2 MB so a demo download stays a download rather
      // than a memory test, and the bundle as a ZIP a tool can open.
      final dir = Directory.systemTemp.createTempSync('demo-printer-files');
      addTearDown(() => dir.deleteSync(recursive: true));
      final one = '${dir.path}/one.3mf';
      await PrinterFilesRepository(
        dio,
      ).downloadFileTo(1, '/cache/Mikrus slot.gcode.3mf', one);
      // The listing claims 2 108 509 bytes for this one; the cap is what lands.
      expect(File(one).lengthSync(), 2 * 1024 * 1024);

      final small = '${dir.path}/small.3mf';
      await PrinterFilesRepository(
        dio,
      ).downloadFileTo(1, '/cache/Gridfinity bin 2×1×9.gcode.3mf', small);
      expect(File(small).lengthSync(), 1524736);

      final zip = '${dir.path}/bundle.zip';
      await PrinterFilesRepository(dio).downloadZipTo(1, const [
        '/cache/Mikrus slot.gcode.3mf',
        '/cache/Gridfinity bin 2×1×9.gcode.3mf',
      ], zip);
      // The 22 bytes of an empty archive, starting with the ZIP signature.
      expect(File(zip).readAsBytesSync().take(4), [0x50, 0x4B, 0x05, 0x06]);

      final history = await AmsHistoryRepository(dio).fetch(1, 0, hours: 6);
      expect(history.points, isNotEmpty);
    });

    group('sending a file to a printer and printing it', () {
      late PrinterFilesRepository repo;
      late String phoneFile;

      setUp(() {
        // Its own demo: what is sent here must not show in the shared one.
        repo = PrinterFilesRepository(
          Dio(BaseOptions(baseUrl: DemoConfig.printbuddyBaseUrl))
            ..httpClientAdapter = DemoUploadAdapter(
              DemoBackend.fresh()..flavor = ServerFlavor.printbuddy,
              latency: Duration.zero,
            ),
        );
        final dir = Directory.systemTemp.createTempSync('demo-upload');
        addTearDown(() => dir.deleteSync(recursive: true));
        phoneFile = '${dir.path}/Benchy.gcode';
        File(phoneFile).writeAsStringSync('G28\n' * 100);
      });

      Future<UploadedPrinterFile> send({
        int printer = 9,
        String dir = '/',
        UploadConflict? onConflict,
        String name = 'Benchy.gcode',
      }) => repo.uploadFile(
        printer,
        directory: dir,
        filePath: phoneFile,
        filename: name,
        onConflict: onConflict,
      );

      Future<List<String>> names(int printer, [String dir = '/']) async => [
        for (final f in (await repo.listFiles(printer, dir)).files) f.name,
      ];

      test('the listing says the server has it', () async {
        await repo.listFiles(9, '/');
        expect(repo.uploadCapability.observedAnswer, isTrue);
      });

      test('what is sent is listed, with its size', () async {
        final sent = await send();
        expect(sent.path, '/Benchy.gcode');

        final listing = await repo.listFiles(9, '/');
        final file = listing.files.singleWhere((f) => f.name == 'Benchy.gcode');
        expect(file.size, 400);
        expect(file.modifiedAt, isNotNull);
      });

      test('a folder is listed where it was sent, and not elsewhere', () async {
        await send(dir: '/calibration');
        expect(await names(9, '/calibration'), contains('Benchy.gcode'));
        expect(await names(9, '/'), isNot(contains('Benchy.gcode')));
        expect(
          await names(10, '/calibration'),
          isNot(contains('Benchy.gcode')),
        );
      });

      test('a Bambu\'s storage takes one too', () async {
        await send(printer: 1);
        expect(await names(1, '/'), contains('Benchy.gcode'));
      });

      test('a name that is there is a 409 until told what to do', () async {
        await send();
        await expectLater(
          send(),
          throwsA(
            isA<ApiException>().having((e) => e.statusCode, 'status', 409),
          ),
        );

        final copy = await send(onConflict: UploadConflict.keepBoth);
        expect(copy.path, '/Benchy(1).gcode');
        expect(copy.renamed, isTrue);
        expect((await names(9)).where((n) => n.startsWith('Benchy')), [
          'Benchy.gcode',
          'Benchy(1).gcode',
        ]);

        await send(onConflict: UploadConflict.replace);
        expect(
          (await names(9)).where((n) => n == 'Benchy.gcode'),
          hasLength(1),
        );
      });

      test('two uploads at once each land where they were sent', () async {
        final other = File('${File(phoneFile).parent.path}/Other.gcode')
          ..writeAsStringSync('G28\n');
        await Future.wait([
          send(printer: 9),
          repo.uploadFile(
            10,
            directory: '/',
            filePath: other.path,
            filename: 'Other.gcode',
          ),
        ]);

        expect(await names(9), contains('Benchy.gcode'));
        expect(await names(9), isNot(contains('Other.gcode')));
        expect(await names(10), contains('Other.gcode'));
        expect(await names(10), isNot(contains('Benchy.gcode')));
      });

      test(
        'replacing a file leaves the same name in another folder alone',
        () async {
          await send();
          await send(dir: '/calibration');
          await send(dir: '/calibration', onConflict: UploadConflict.replace);

          expect(await names(9, '/'), contains('Benchy.gcode'));
          expect(
            (await names(9, '/calibration')).where((n) => n == 'Benchy.gcode'),
            hasLength(1),
          );
        },
      );

      test(
        'replacing a file that was there already leaves one, not two',
        () async {
          await send(
            name: 'Voron cube.gcode',
            onConflict: UploadConflict.replace,
          );

          final files = (await repo.listFiles(9, '/')).files;
          expect(
            files.where((f) => f.name == 'Voron cube.gcode'),
            hasLength(1),
          );
          // The new one, with the size of what was sent.
          expect(
            files.singleWhere((f) => f.name == 'Voron cube.gcode').size,
            400,
          );
        },
      );

      test(
        'a folder asked for with a stray slash lists what is in it',
        () async {
          await send(dir: '/calibration');
          for (final path in ['/calibration/', 'calibration']) {
            final listed = await names(9, path);
            expect(
              listed,
              containsAll(['Temp tower.gcode', 'Benchy.gcode']),
              reason: path,
            );
          }
        },
      );

      test('a file that is not printable is a 400', () async {
        await expectLater(
          send(name: 'photo.png'),
          throwsA(
            isA<ApiException>().having((e) => e.statusCode, 'status', 400),
          ),
        );
      });

      test(
        'a print is started by the path of what is on the printer',
        () async {
          await repo.startPrint(9, '/Voron cube.gcode');
          await expectLater(
            repo.startPrint(9, ''),
            throwsA(isA<ApiException>()),
          );
        },
      );
    });

    test('a download the server prepares first runs end to end', () async {
      final repo = PrinterFilesRepository(dio);
      final paths = const [
        '/cache/Mikrus slot.gcode.3mf',
        '/cache/Gridfinity bin 2×1×9.gcode.3mf',
      ];

      final started = await repo.startDownloadJob(
        1,
        paths: paths,
        sizes: const {},
        filename: 'X1-files.zip',
      );
      expect(started, isNotNull);
      expect(started!.state, PrinterDownloadJobState.preparing);
      expect(started.requested, 2);

      // Polling is the demo's clock: one file is staged per poll, so the
      // counter on screen moves and the bundle is ready on the second.
      final half = await repo.downloadJob(1, started.jobId);
      expect(half!.successful, 1);
      expect(half.state, PrinterDownloadJobState.preparing);
      final ready = await repo.downloadJob(1, started.jobId);
      expect(ready!.state, PrinterDownloadJobState.ready);
      expect(ready.token, isNotNull);

      final dir = Directory.systemTemp.createTempSync('demo-prepared');
      addTearDown(() => dir.deleteSync(recursive: true));
      final zip = '${dir.path}/bundle.zip';
      await repo.downloadPreparedTo(
        1,
        token: ready.token!,
        filename: ready.filename ?? 'X1-files.zip',
        savePath: zip,
      );
      expect(File(zip).readAsBytesSync().take(4), [0x50, 0x4B, 0x05, 0x06]);

      // Single-use, as on the real server: the token is spent and the job is
      // gone with it.
      await expectLater(
        repo.downloadPreparedTo(
          1,
          token: ready.token!,
          filename: 'X1-files.zip',
          savePath: '${dir.path}/again.zip',
        ),
        throwsA(isA<AppApiException>()),
      );
      expect(await repo.downloadJob(1, started.jobId), isNull);
    });

    test('a prepared download can be called off', () async {
      final repo = PrinterFilesRepository(dio);
      final started = await repo.startDownloadJob(
        1,
        paths: const ['/cache/Mikrus slot.gcode.3mf'],
        sizes: const {},
        filename: 'Mikrus slot.gcode.3mf',
        asZip: false,
      );

      await repo.cancelDownloadJob(1, started!.jobId);

      expect(await repo.downloadJob(1, started.jobId), isNull);
    });
  });

  group('websocket', () {
    test('demo connection emits parseable printer_status frames', () async {
      final conn = DemoWsConnection();
      final frames = await conn.stream.take(2).toList();
      await conn.close();
      final messages = [for (final f in frames) parseWsMessage(f as String)];
      expect(messages.whereType<WsPrinterStatus>(), hasLength(2));
      final status = messages.whereType<WsPrinterStatus>().first.status;
      expect(status.id, isPositive);
    });

    test('every printer in the fleet gets a frame, not just the first two', () {
      // A real server broadcasts per printer. Naming two of them here meant a
      // change on any other machine reached the dashboard only with the next
      // REST poll, and the service isolate — which polls no statuses of its
      // own — never: the notification said "2 printing" while the dashboard
      // said three.
      expect(DemoBackend.instance.printerIds, hasLength(8));
      expect(
        DemoBackend.instance.printerIds,
        containsAll([1, 2, 3, 4, 5, 6, 7, 8]),
      );
    });

    test('a poke broadcasts now, instead of at the next tick', () async {
      // Three seconds between ticks is long enough that a settings knob looks
      // broken while you wait for one.
      final conn = DemoWsConnection();
      final seen = <Object?>[];
      final sub = conn.stream.listen(seen.add);
      await Future<void>.delayed(Duration.zero);
      final afterOpen = seen.length;
      expect(afterOpen, greaterThan(0), reason: 'the burst on listen');

      DemoBackend.pokeSockets();
      await Future<void>.delayed(Duration.zero);

      expect(seen.length, greaterThan(afterOpen));
      await sub.cancel();
      await conn.close();
    });

    test(
      'a socket keeps the demo it opened on when the tour lends a fresh one',
      () async {
        // The app's own socket stays open, offstage, while the guided tour runs
        // on a demo of its own; its frames must not start describing the tour.
        final previous = DemoBackend.instance;
        addTearDown(() => DemoBackend.instance = previous);
        final own = DemoBackend.instance = DemoBackend.fresh();
        own.handle('POST', Uri.parse('/api/v1/printers/1/print/pause'), null);
        final conn = DemoWsConnection();

        DemoBackend.instance = DemoBackend.fresh();
        final frames = await conn.stream.take(5).toList();
        await conn.close();

        final first = [
          for (final f in frames)
            (parseWsMessage(f as String) as WsPrinterStatus).status,
        ].firstWhere((s) => s.id == 1);
        expect(first.state, 'PAUSE');
      },
    );

    test('the fleet frames cover the machines the count can pick', () async {
      DemoBackend.printingPrinters = DemoBackend.maxPrintingPrinters;
      addTearDown(
        () =>
            DemoBackend.printingPrinters = DemoBackend.defaultPrintingPrinters,
      );

      final conn = DemoWsConnection();
      final frames = await conn.stream
          .take(DemoBackend.instance.printerIds.length)
          .toList();
      await conn.close();

      final ids = [
        for (final f in frames)
          (parseWsMessage(f as String) as WsPrinterStatus).status.id,
      ];
      expect(ids, containsAll([1, 2, 4, 5]));
    });
  });

  group('AMS slot configuration', () {
    final repo = AmsSlotConfigRepository(dio);

    test('the picker has a built-in tier and imported presets', () async {
      // No cloud login in the demo, which the sheet is built to survive: the
      // other two tiers are what it falls back to.
      expect(
        repo.cloudFilaments(),
        throwsA(
          isA<AuthException>().having(
            (e) => e.code,
            'code',
            AppErrorCode.unauthorized,
          ),
        ),
      );

      final builtin = await repo.builtinFilaments();
      expect(builtin, isNotEmpty);
      expect(
        builtin.map((p) => p.id),
        contains('GFA00'),
        reason: 'the id the demo trays report, so a slot can be named',
      );

      final local = await repo.localFilaments();
      expect(local, isNotEmpty);
      expect(local.first.filamentType, isNotNull);
      expect(
        local.first.compatiblePrinters,
        isNotNull,
        reason: 'the printer filter needs something to filter on',
      );
    });

    test('the printer-model registry resolves the demo printers', () async {
      final models = await repo.printerModels();
      expect(models['Bambu Lab X1 Carbon'], 'X1C');
    });

    test('K profiles come back filtered by nozzle', () async {
      final fine = await repo.kProfiles(1, nozzleDiameter: '0.4');
      expect(fine, isNotEmpty);
      expect(fine.every((p) => p.nozzleDiameter == '0.4'), isTrue);

      final coarse = await repo.kProfiles(1, nozzleDiameter: '0.6');
      expect(
        coarse.map((p) => p.slotId),
        isNot(anyElement(isIn(fine.map((p) => p.slotId)))),
      );
    });

    test(
      'configuring a slot shows on the card, and clearing it undoes that',
      () async {
        const preset = AmsFilamentPreset(
          source: AmsPresetSource.builtin,
          id: 'GFB99',
          name: 'Generic ABS',
        );
        await repo.configureSlot(
          1,
          amsId: 0,
          trayId: 3,
          configuration: SlotConfiguration.forPreset(
            preset: preset,
            colourHex: '1A1A1A',
            nozzleDiameter: '0.4',
          ),
        );
        await repo.saveSlotPreset(
          1,
          amsId: 0,
          trayId: 3,
          preset: preset,
          presetName: preset.name,
        );

        var tray = (await PrintersRepository(
          dio,
        ).fetchStatus(1))!.ams!.first.trays!.firstWhere((t) => t.id == 3);
        expect(
          tray.trayType,
          'ABS',
          reason: 'the empty slot now holds something',
        );
        expect(tray.trayColor, '1A1A1AFF');
        expect(tray.trayInfoIdx, 'GFB99');
        expect(
          (await repo.slotPreset(1, amsId: 0, trayId: 3))?.presetName,
          'Generic ABS',
        );

        await repo.resetSlot(1, amsId: 0, trayId: 3);

        tray = (await PrintersRepository(
          dio,
        ).fetchStatus(1))!.ams!.first.trays!.firstWhere((t) => t.id == 3);
        expect(tray.trayType, isNull);
        expect(
          await repo.slotPreset(1, amsId: 0, trayId: 3),
          isNull,
          reason: 'the reset drops the mapping too',
        );
      },
    );

    test('a printer lists its saved presets, and the card can trust the '
        'seeded one', () async {
      // The X1C's white PETG slot shows a preset name with its Bambu spool
      // under it; the mapping has to describe what the slot reports.
      final presets = await repo.slotPresets(1);
      final seeded = presets[(0, 2)]!;
      expect(seeded.presetName, 'Generic PETG');
      final tray = (await PrintersRepository(
        dio,
      ).fetchStatus(1))!.ams!.first.trays!.firstWhere((t) => t.id == 2);
      expect(
        slotPresetDescribesTray(
          seeded.presetId,
          tray.trayInfoIdx,
          seeded.trayInfoIdx,
        ),
        isTrue,
      );

      await repo.saveSlotPreset(
        2,
        amsId: 255,
        trayId: 0,
        preset: const AmsFilamentPreset(
          source: AmsPresetSource.local,
          id: '7',
          name: 'eSUN PETG',
        ),
        presetName: 'eSUN PETG',
        trayInfoIdx: 'P4d5e6f7',
      );
      final external = (await repo.slotPresets(2))[(255, 0)]!;
      expect(external.presetName, 'eSUN PETG');
      expect(external.trayInfoIdx, 'P4d5e6f7');
      expect((await repo.slotPresets(2)).containsKey((0, 2)), isFalse);
    });
  });

  group('manyfold', () {
    test('browses, previews and imports into a "Manyfold" folder', () async {
      final repo = ManyfoldRepository(dio);
      expect((await repo.status())?.configured, isTrue);

      final first = await repo.models();
      expect(first.models, hasLength(4));
      expect(first.hasNext, isTrue);
      final second = await repo.models(page: 2);
      expect(second.hasPrevious, isTrue);
      expect((await repo.models(query: 'gear')).models.single.id, 'r2t6yb8s');

      final dragon = await repo.model('k3x9pq2a');
      expect(dragon.files.map((f) => f.importable), [true, true, false]);
      expect(await repo.preview('k3x9pq2a'), isNotEmpty);
      // The model with neither, for both empty states.
      expect((await repo.model('z9c1fk5u')).files, isEmpty);
      expect(await repo.preview('z9c1fk5u'), isNull);

      final imported = await repo.import(
        modelId: 'k3x9pq2a',
        fileId: 'f1dragon',
      );
      expect(imported.wasExisting, isFalse);
      final again = await repo.import(modelId: 'k3x9pq2a', fileId: 'f1dragon');
      expect(again.wasExisting, isTrue);
      expect(again.libraryFileId, imported.libraryFileId);
      expect(
        (await repo.model('k3x9pq2a')).files.first.libraryFile?.id,
        imported.libraryFileId,
      );
      final folders = await LibraryRepository(dio).listFolders();
      expect(
        folders.where((f) => f.id == imported.folderId).single.name,
        'Manyfold',
      );

      await expectLater(
        repo.import(modelId: 'k3x9pq2a', fileId: 'f3readme'),
        throwsA(
          isA<ManyfoldFailure>().having(
            (f) => f.code,
            'code',
            'manyfold_not_importable',
          ),
        ),
      );
    });

    test('the connection tests, disconnects and reconnects', () async {
      final repo = ManyfoldRepository(dio);
      expect((await repo.config()).hasClientSecret, isTrue);
      expect(
        await repo.testConfig(url: 'http://mf:3214', clientId: 'x'),
        greaterThan(0),
      );
      await expectLater(
        repo.testConfig(url: 'mf:3214', clientId: 'x'),
        throwsA(isA<ManyfoldFailure>()),
      );

      await repo.deleteConfig();
      expect((await repo.status())?.configured, isFalse);
      await expectLater(repo.models(), throwsA(isA<ManyfoldFailure>()));
      // With nothing stored, the secret has to be typed.
      await expectLater(
        repo.saveConfig(url: 'http://mf:3214', clientId: 'x'),
        throwsA(isA<ManyfoldFailure>()),
      );

      await repo.saveConfig(
        url: 'http://mf:3214',
        clientId: 'x',
        clientSecret: 'secret',
      );
      expect((await repo.status())?.configured, isTrue);
    });
  });

  group('the to-do list (#3615)', () {
    Future<QueueTodo> read() => QueueRepository(dio).fetchTodo();

    Iterable<TodoEntry> entries(QueueTodo t) =>
        t.groups.expand((g) => g.entries);

    test('shows the kinds a person has to deal with', () async {
      final todo = await read();
      final kinds = entries(todo).map((e) => e.kind).toSet();

      expect(
        kinds,
        containsAll([
          QueueTodoKind.plateClear,
          QueueTodoKind.sensorInterlock,
          QueueTodoKind.loadFilament,
          QueueTodoKind.startStaged,
        ]),
      );
      expect(todo.count, entries(todo).length);
      expect(todo.groups.any((g) => g.printerId == null), isTrue);
    });

    test('has a spool that is short and one that is out of stock', () async {
      final filaments = entries(await read()).expand((e) => e.filaments);

      expect(
        filaments.where((f) => f.short && f.shortTrays.isNotEmpty),
        isNotEmpty,
      );
      expect(filaments.where((f) => f.noStock), isNotEmpty);
    });

    test('names the rack hotend of the H3C job', () async {
      final filament = (await read()).groups
          .singleWhere((g) => g.printerId == 7)
          .entries
          .single
          .filaments
          .single;

      expect(
        (filament.hotendDiameter, filament.hotendVolumeType),
        ('0.6', 'High Flow'),
      );
    });

    test('a plate confirmed takes its entry away', () async {
      final commands = PrinterCommandsRepository(dio);
      expect(
        entries(await read()).where((e) => e.kind == QueueTodoKind.plateClear),
        isNotEmpty,
      );

      await commands.clearPlate(3);

      expect(
        entries(await read()).where((e) => e.kind == QueueTodoKind.plateClear),
        isEmpty,
      );
    });

    test('an empty plate changer with a job waiting is an entry, and a refill '
        'takes it away', () async {
      final repo = PrintersRepository(dio);
      final commands = PrinterCommandsRepository(dio);
      // Printer 3 has a job waiting; empty its changer by lowering the count.
      final mini = (await repo.fetchPrinters()).firstWhere((p) => p.id == 3);
      await dio.patch<dynamic>(
        '/api/v1/printers/3',
        data: {'plates_remaining': 0},
      );
      final empty = entries(
        await read(),
      ).where((e) => e.kind == QueueTodoKind.plateChangerEmpty).single;
      expect(empty.plateCapacity, mini.plateCapacity);

      await commands.refillPlates(3);

      expect(
        entries(
          await read(),
        ).where((e) => e.kind == QueueTodoKind.plateChangerEmpty),
        isEmpty,
      );
    });
  });

  group('clears its own plate (#3576)', () {
    test('the library, the queue and the archives carry the flag', () async {
      final files = await LibraryRepository(dio).listFiles(folderId: 1);
      final jobs = await QueueRepository(dio).fetch();

      expect(files.where((f) => f.clearsPlate), isNotEmpty);
      expect(files.where((f) => !f.clearsPlate), isNotEmpty);
      expect(jobs.where((j) => j.clearsPlate), isNotEmpty);
      expect(
        (await ArchiveRepository(dio).list()).where((a) => a.clearsPlate),
        isNotEmpty,
      );
    });

    test('a file flag is written and read back', () async {
      final library = LibraryRepository(dio);
      final file = (await library.listFiles()).firstWhere(
        (f) => !f.clearsPlate,
      );

      await library.setFileClearsPlate(file.id, clearsPlate: true);

      expect(
        (await library.listFiles())
            .firstWhere((f) => f.id == file.id)
            .clearsPlate,
        isTrue,
      );
    });

    test(
      'an update and a bulk update change the job and its alternatives',
      () async {
        final queue = QueueRepository(dio);
        final job = (await queue.fetch(
          status: 'pending',
        )).firstWhere((j) => !j.clearsPlate);

        await queue.updateItem(job.id, clearsPlate: true);
        expect(
          (await queue.fetch()).firstWhere((j) => j.id == job.id).clearsPlate,
          isTrue,
        );

        final result = await queue.bulkUpdate([
          job.id,
        ], const QueueBulkChanges(clearsPlate: false));
        expect(result.updated, 1);
        expect(
          (await queue.fetch()).firstWhere((j) => j.id == job.id).clearsPlate,
          isFalse,
        );
      },
    );
  });

  group('printer commands (mutate simulation — keep last)', () {
    final commands = PrinterCommandsRepository(dio);
    final printers = PrintersRepository(dio);

    test('light, speed, pause/resume, stop', () async {
      await commands.setChamberLight(1, on: false);
      await commands.setPrintSpeed(1, 3);
      var status = await printers.fetchStatus(1);
      expect(status!.chamberLight, isFalse);
      expect(status.speedLevel, 3);

      await commands.pause(1);
      status = await printers.fetchStatus(1);
      expect(status!.state, 'PAUSE');

      await commands.resume(1);
      status = await printers.fetchStatus(1);
      expect(status!.state, 'RUNNING');

      await commands.stop(1);
      status = await printers.fetchStatus(1);
      expect(status!.state, 'IDLE');
    });
  });

  test('the second X1C heats a queue job until Start now', () async {
    final printers = PrintersRepository(dio);
    final queue = QueueRepository(dio);
    final preheat = (await printers.fetchStatus(5))!.queuePreheat!;
    expect(preheat.soaking, isTrue);
    expect(
      (await queue.fetch(status: 'pending')).map((i) => i.id),
      contains(preheat.queueItemId),
    );

    await queue.startNow(preheat.queueItemId);

    expect((await printers.fetchStatus(5))!.queuePreheat, isNull);
    await expectLater(
      queue.startNow(preheat.queueItemId),
      throwsA(isA<AppApiException>()),
    );
  });

  test('3D Filament Profiles: a barcode, a pick and a link', () async {
    final threedfp = ThreeDfpRepository(dio);
    expect((await threedfp.status())!.connected, isTrue);
    final found = await threedfp.lookup('4012345678901');
    expect(found.map((f) => f.isSummary), [true, true]);
    expect((await threedfp.filament(found.last.id)).stores, hasLength(2));
    expect((await threedfp.lookup('101')).single.id, 101);

    await threedfp.setSpoolLink(spoolman: false, spoolId: 2, filamentId: 102);
    expect(
      (await threedfp.spoolLink(spoolman: false, spoolId: 2))!.filamentId,
      102,
    );
  });

  group('library variant groups', () {
    final library = LibraryRepository(dio);

    test('a group across two models, then dissolved again', () async {
      final files = await library.listAllFiles();
      final x1c = files.firstWhere((f) => f.slicedForModel == 'X1C');
      final p1s = files.firstWhere((f) => f.slicedForModel == 'P1S');

      final group = await library.createVariantGroup([x1c.id, p1s.id]);
      expect(group.targetModels, [
        'X1C',
        'P1S',
      ], reason: 'selection order is the priority order');

      // The listing has to show it too, or the file rows would not know they
      // are grouped.
      final grouped = (await library.listAllFiles()).firstWhere(
        (f) => f.id == x1c.id,
      );
      expect(grouped.variantGroupId, group.id);
      expect(grouped.hasVariants, isTrue);

      expect((await library.variantGroup(group.id))?.id, group.id);

      await library.deleteVariantGroup(group.id);
      final ungrouped = (await library.listAllFiles()).firstWhere(
        (f) => f.id == x1c.id,
      );
      expect(ungrouped.variantGroupId, isNull);
      expect(await library.variantGroup(group.id), isNull);
    });

    test('the seeded group folds, with a version from a folder', () async {
      final root = await library.listFiles();
      final versions = root.where((f) => f.variantGroupId == 1).toList();

      expect(versions.map((f) => f.variantElsewhere), [false, true]);
      expect(versions.map((f) => f.variantPosition), [0, 1]);
      expect(versions.last.folderName, 'Household');

      // Not a file of this group.
      await expectLater(
        library.removeVariantGroupMember(1, 1),
        throwsA(isA<AppApiException>()),
      );
      await library.removeVariantGroupMember(1, versions.last.id);
      // One version is no choice, so the group goes with it.
      expect(await library.variantGroup(1), isNull);
    });

    test('two files sliced for the same printer are refused', () async {
      // The refusal is the point of the feature: a group is a choice between
      // printers, and two X1C files express none.
      final files = await library.listAllFiles();
      final sameModel = files
          .where((f) => f.slicedForModel == 'X1C')
          .take(2)
          .toList();

      await expectLater(
        library.createVariantGroup([for (final f in sameModel) f.id]),
        throwsA(isA<AppApiException>()),
      );
    });
  });

  group('print log edits (empties the fake log — keep last)', () {
    final repo = PrintLogRepository(dio);

    test('classify, refuse a value off the list, delete, clear', () async {
      final target = (await repo.list(status: 'failed')).items.first;

      final classified = await repo.updateEntry(
        target.id,
        failureReason: 'layerShift',
      );
      expect(classified.failureReason, 'layerShift');

      final cleared = await repo.updateEntry(
        target.id,
        clearFailureReason: true,
      );
      expect(cleared.failureReason, isNull);

      // The demo refuses what the real server refuses; an editor that looked
      // like it accepted anything would hide the 400 until a real server.
      await expectLater(
        repo.updateEntry(target.id, failureReason: 'nonsense'),
        throwsA(isA<ApiException>()),
      );

      final before = await repo.list();
      await repo.deleteEntry(target.id);
      final after = await repo.list();
      expect(after.total, before.total - 1);
      expect(after.items.map((e) => e.id), isNot(contains(target.id)));

      expect(await repo.clearAll(), after.total);
      expect((await repo.list()).items, isEmpty);
    });
  });

  test(
    'more models on a queue job are kept and refused as the server does',
    () async {
      final queue = QueueRepository(dio);
      Future<List<String>> extras() async => (await queue.fetch())
          .firstWhere((i) => i.id == 107)
          .extraTargetModels;

      await queue.updateItem(107, extraTargetModels: ['p1s']);
      expect(await extras(), ['P1S']);
      // The same target in another case keeps them.
      await queue.updateItem(107, targetModel: 'x1c');
      expect(await extras(), ['P1S']);

      await queue.updateItem(107, extraTargetModels: null);
      expect(await extras(), isEmpty);
      await queue.updateItem(107, extraTargetModels: ['P1S', 'p1s', 'X1C']);
      expect(await extras(), ['P1S']);

      await expectLater(
        queue.updateItem(107, extraTargetModels: ['A1 mini']),
        throwsA(isA<AppApiException>()),
      );
      // A refused edit leaves the rest of the job as it was.
      Future<int?> center() async =>
          (await queue.fetch()).firstWhere((i) => i.id == 107).costCenterId;
      final before = await center();
      await expectLater(
        queue.updateItem(107, costCenterId: 2, extraTargetModels: ['A1 mini']),
        throwsA(isA<AppApiException>()),
      );
      expect(await center(), before);
      // Blanks and the target itself are skipped, not refused.
      await queue.updateItem(107, extraTargetModels: ['', 'x1c']);
      expect(await extras(), isEmpty);
      await expectLater(
        queue.addFromLibraryFile(
          5,
          options: const QueueCreateOptions(
            targetModel: 'X1C',
            extraTargetModels: ['A1 mini'],
          ),
        ),
        throwsA(isA<AppApiException>()),
      );

      await queue.updateItem(107, targetModel: 'P1S');
      expect(await extras(), isEmpty);
    },
  );

  group('server-side slicing (files the slice in — keep last)', () {
    late SlicerRepository slicer;
    setUp(() => slicer = SlicerRepository(dio));

    // Ids from the fixture: the plain un-sliced 3MF, the two-tone one, the
    // STL and the CAD export no slicer can load.
    const plain = 6, twoTone = 7, stl = 8, step = 9;

    Future<Map<String, dynamic>> slice(
      int fileId, {
      String process = 'q-020-std',
    }) => Future.value({
      'printer_preset': {'source': 'local', 'id': 'p-x1c-04'},
      'process_preset': {'source': 'local', 'id': process},
      'filament_preset': {'source': 'local', 'id': 'f-petg-white'},
    });

    test(
      'a 3MF names the presets it was designed with; an STL names none',
      () async {
        final designed = await LibraryRepository(
          dio,
        ).plates(plain).then((p) => p.embedded);
        expect(designed.isAvailable, isTrue);
        expect(
          designed.matchesPrinter('X1C 0.4 nozzle'),
          isTrue,
          reason:
              'spelled as /slicer/presets spells it, or the switch never '
              'appears',
        );

        final none = await LibraryRepository(
          dio,
        ).plates(stl).then((p) => p.embedded);
        expect(none.isAvailable, isFalse);
        expect(
          none.serverSupportsAsDesigned,
          isFalse,
          reason: 'no design_overrides key at all on a non-3MF',
        );
      },
    );

    test(
      'full_slots offers every project slot, flagging the spare ones',
      () async {
        final slots = await slicer.filamentRequirements(
          id: twoTone,
          isArchive: false,
          plateId: 1,
        );
        expect(slots, hasLength(4));
        expect(
          anyUnused(slots),
          isTrue,
          reason: 'the form can only mark spare slots when some are spare',
        );
        expect(slots.where((s) => s.usedInPlate).map((s) => s.slotId), [1, 2]);
      },
    );

    test('which slots are spare depends on the plate asked about', () async {
      final second = await slicer.filamentRequirements(
        id: twoTone,
        isArchive: false,
        plateId: 2,
      );
      expect(second.where((s) => s.usedInPlate).map((s) => s.slotId), [3, 4]);
    });

    test('one file per plate makes a file for each plate', () async {
      final sliceSeconds = DemoBackend.sliceSeconds;
      DemoBackend.sliceSeconds = 0;
      addTearDown(() => DemoBackend.sliceSeconds = sliceSeconds);

      final jobId = await slicer.sliceLibraryFile(twoTone, {
        ...await slice(twoTone),
        'plate': 0,
        'one_file_per_plate': true,
      });
      final perPlate = (await slicer.job(jobId)).result!;
      expect(perPlate.fileCount, 2);

      // Each plate carries its share of the file's estimate.
      final whole = await slicer.sliceLibraryFile(
        twoTone,
        await slice(twoTone),
      );
      final both = (await slicer.job(whole)).result!;
      expect(perPlate.printTimeSeconds, closeTo(both.printTimeSeconds! / 2, 1));
      expect(perPlate.filamentUsedG, closeTo(both.filamentUsedG! / 2, 0.1));

      // An STL has no plates, and the flag changes nothing.
      final single = await slicer.sliceLibraryFile(stl, {
        ...await slice(stl),
        'plate': 0,
        'one_file_per_plate': true,
      });
      final job = await slicer.job(single);
      expect(job.isCompleted, isTrue);
      expect(job.result!.fileCount, 1);
    });

    test('sliced output reports its grams, an un-sliced source none', () async {
      final sliced = await slicer.filamentRequirements(id: 5, isArchive: false);
      expect(sliced.single.usedGrams, closeTo(42.3, 1e-9));

      final source = await slicer.filamentRequirements(
        id: twoTone,
        isArchive: false,
        plateId: 1,
      );
      expect(source.map((s) => s.usedGrams), everyElement(0));
    });

    test(
      'a source with no filament table falls back to one generic slot',
      () async {
        expect(
          await slicer.filamentRequirements(id: stl, isArchive: false),
          isEmpty,
        );
      },
    );

    test(
      'a local process preset resolves; the standard tier says why not',
      () async {
        final local = await slicer.presetValues(
          const SlicerPreset(source: 'local', id: 'q-028-draft', name: ''),
        );
        expect(local?.resolved, isTrue);
        expect(
          local?.values['layer_height'],
          '0.28',
          reason:
              'a string, as a process JSON spells it — a number would read '
              'as user-modified the moment the panel opened',
        );

        final standard = await slicer.presetValues(
          const SlicerPreset(
            source: 'standard',
            id: '0.20mm Standard @BBL X1C',
            name: '',
          ),
        );
        expect(standard?.resolved, isFalse);
        expect(standard?.cause, PresetValuesCause.sidecarOutdated);
      },
    );

    test('STEP is refused before anything is read, in its own words', () async {
      await expectLater(
        slicer.sliceLibraryFile(step, await slice(step)),
        throwsA(
          isA<AppApiException>()
              .having((e) => e.statusCode, 'status', 400)
              .having((e) => e.detail, 'detail', contains('STEP')),
        ),
        reason:
            'the detail has to survive the repository, or the sentence the '
            'server wrote is replaced by "error 400"',
      );
    });

    test('only the archive that kept its source can be re-sliced', () async {
      final archives = await ArchiveRepository(dio).list();
      final sliceable = archives.firstWhere(
        (a) => a.printName == 'Mikrus slot',
      );
      final other = archives.firstWhere((a) => a.printName != 'Mikrus slot');
      expect(
        (await slicer.archiveCapabilities(sliceable.id)).sliceable,
        isTrue,
      );
      expect((await slicer.archiveCapabilities(other.id)).sliceable, isFalse);
    });

    test('a job runs through its stages and then stops moving', () async {
      DemoBackend.sliceSeconds = 1;
      addTearDown(() => DemoBackend.sliceSeconds = 9);

      final jobId = await slicer.sliceLibraryFile(plain, await slice(plain));
      expect(
        (await slicer.job(jobId)).status,
        'pending',
        reason:
            'the sidecar publishes nothing for the first moment, which '
            'is what puts the dialog on an indeterminate bar',
      );

      await Future<void>.delayed(const Duration(milliseconds: 1300));
      final done = await slicer.job(jobId);
      expect(done.isCompleted, isTrue);
      expect(done.result?.libraryFileId, isNotNull);

      await Future<void>.delayed(const Duration(milliseconds: 300));
      final again = await slicer.job(jobId);
      expect(
        again.result?.libraryFileId,
        done.result!.libraryFileId,
        reason: 'the output is filed once, not once per poll',
      );
    });

    test('a running job reports a stage and a percentage', () async {
      DemoBackend.sliceSeconds = 4;
      addTearDown(() => DemoBackend.sliceSeconds = 9);

      final jobId = await slicer.sliceLibraryFile(
        twoTone,
        await slice(twoTone),
      );
      await Future<void>.delayed(const Duration(milliseconds: 1500));
      final running = await slicer.job(jobId);
      expect(running.status, 'running');
      expect(running.progress?.stage, isNotEmpty);
      expect(running.progress?.fraction, inExclusiveRange(0, 1));
    });

    test(
      'the two-tone source lists its mixes by plate, a plain one none',
      () async {
        Future<MixedPlan> mixes(int file, int plate) async =>
            MixedPlan.fromJson(
              await slicer.filamentRequirementsBody(
                id: file,
                isArchive: false,
                plateId: plate,
              ),
            );

        expect((await mixes(twoTone, 1)).mixes.map((m) => m.slotId), [5]);
        final fade = (await mixes(twoTone, 2)).mixes.single;
        expect(fade.slotId, 6);
        expect(fade.gradient, (start: 0.9, end: 0.1));
        expect(fade.ratios, isEmpty);
        expect((await mixes(plain, 1)).mixes, isEmpty);

        final plates = PlateList.fromJson(
          (await dio.get<Map<String, dynamic>>(
            Endpoints.libraryFilePlates(twoTone),
          )).data!,
        );
        expect(plates.hasMixedFilaments, isTrue);
        expect(
          plates.plates.map((p) => p.mixedFilaments.map((m) => m.slotId)),
          [
            [5],
            [6],
          ],
        );
        expect(
          PlateList.fromJson(
            (await dio.get<Map<String, dynamic>>(
              Endpoints.libraryFilePlates(plain),
            )).data!,
          ).hasMixedFilaments,
          isFalse,
        );
      },
    );

    test(
      'the two-tone source says what its orange filament changed, a plain '
      'one sends an empty list, which is how a server that has it says so',
      () async {
        Future<PlateList> plates(int file) async => PlateList.fromJson(
          (await dio.get<Map<String, dynamic>>(
            Endpoints.libraryFilePlates(file),
          )).data!,
        );

        final tuned = await plates(twoTone);
        expect(tuned.designSettingsOf(2), {
          'nozzle_temperature': '245',
          'nozzle_temperature_initial_layer': '250',
          'filament_flow_ratio': '0.95',
        });
        expect(tuned.designSettingsOf(0), isNull);
        final untouched = await plates(plain);
        expect(untouched.designFilamentSettings, isNotNull);
        expect(untouched.designFilamentSettings, isEmpty);
      },
    );

    test('a tuned mix slices, and one the project cannot take fails the job '
        'with the server\'s reason', () async {
      DemoBackend.sliceSeconds = 1;
      addTearDown(() => DemoBackend.sliceSeconds = 9);

      Future<SliceJob> run(List<Map<String, Object>> edits) async {
        final id = await slicer.sliceLibraryFile(twoTone, {
          ...await slice(twoTone),
          'mixed_edits': edits,
        });
        await Future<void>.delayed(const Duration(milliseconds: 1300));
        return slicer.job(id);
      }

      expect(
        (await run([
          {
            'slot_id': 5,
            'ratios': [0.5, 0.5],
            'color': '#7A5FB5',
          },
          {
            'slot_id': 6,
            'gradient_range': [0.8, 0.2],
            'color': '#7F9F8C',
          },
        ])).isCompleted,
        isTrue,
      );

      for (final (edit, reason) in <(Map<String, Object>, String)>[
        (
          {
            'slot_id': 1,
            'ratios': [0.5, 0.5],
            'color': '#112233',
          },
          'not a mixed filament',
        ),
        (
          {
            'slot_id': 5,
            'ratios': [0.5, 0.4],
            'color': '#112233',
          },
          'add up to 1',
        ),
        (
          {
            'slot_id': 5,
            'ratios': [1.0, 0.0],
            'color': '#112233',
          },
          'above 0',
        ),
        (
          {
            'slot_id': 5,
            'ratios': [1.0],
            'color': '#112233',
          },
          'components',
        ),
        (
          {
            'slot_id': 6,
            'ratios': [0.5, 0.5],
            'color': '#112233',
          },
          'gradient',
        ),
        (
          {
            'slot_id': 5,
            'gradient_range': [0.8, 0.2],
            'color': '#112233',
          },
          'not a gradient',
        ),
        (
          {
            'slot_id': 6,
            'gradient_range': [1.0, 0.2],
            'color': '#112233',
          },
          'between 0 and 1',
        ),
        (
          {
            'slot_id': 5,
            'ratios': [0.5, 0.5],
            'color': 'blue',
          },
          'color must be',
        ),
      ]) {
        final job = await run([edit]);
        expect(job.isCompleted, isFalse, reason: '$edit');
        expect(job.errorDetail, contains(reason), reason: '$edit');
      }
    });

    test('the output lands in the library beside its source', () async {
      DemoBackend.sliceSeconds = 1;
      addTearDown(() => DemoBackend.sliceSeconds = 9);
      final library = LibraryRepository(dio);
      final before = (await library.listAllFiles()).length;

      final jobId = await slicer.sliceLibraryFile(
        twoTone,
        await slice(twoTone),
      );
      await Future<void>.delayed(const Duration(milliseconds: 1300));
      final result = (await slicer.job(jobId)).result!;

      final after = await library.listAllFiles();
      expect(after, hasLength(before + 1));
      final output = after.firstWhere((f) => f.id == result.libraryFileId);
      expect(output.filename, result.name);
      expect(
        output.isPrintable,
        isTrue,
        reason: 'the whole point of slicing it',
      );
      expect(
        output.slicedForModel,
        'X1C',
        reason: 'the printer that was picked, not the source it came from',
      );
    });

    test(
      'a re-sliced archive keeps the source estimate and the picked printer',
      () async {
        DemoBackend.sliceSeconds = 1;
        addTearDown(() => DemoBackend.sliceSeconds = 9);
        final archives = ArchiveRepository(dio);
        final sliceable = (await archives.list()).firstWhere(
          (a) => a.printName == 'Mikrus slot',
        );

        final jobId = await slicer.sliceArchive(sliceable.id, {
          'printer_preset': {'source': 'local', 'id': 'p-p1s-04'},
          'process_preset': {'source': 'local', 'id': 'q-020-std'},
          'filament_preset': {'source': 'local', 'id': 'f-petg-white'},
        });
        await Future<void>.delayed(const Duration(milliseconds: 1300));
        final result = (await slicer.job(jobId)).result!;

        expect(
          result.printTimeSeconds,
          sliceable.printTimeSeconds,
          reason:
              'same layer height as the source, so the same estimate — an '
              'archive knows what it costs and need not be guessed at',
        );
        final resliced = (await archives.list()).firstWhere(
          (a) => a.printName == 'Mikrus slot (re-sliced)',
        );
        expect(resliced.slicedForModel, 'P1S');
        expect(resliced.completedAt, isNull, reason: 'sliced, never printed');
        expect(resliced.runCount, 0);
      },
    );
  });

  group('how many printers print at once', () {
    // A demo-only knob (app settings), so the screens that behave differently
    // with several machines running can be looked at at all.
    tearDown(
      () => DemoBackend.printingPrinters = DemoBackend.defaultPrintingPrinters,
    );

    String? stateOf(int id) =>
        DemoBackend.instance.statusJson(id)['state'] as String?;

    test('two by default, the X1C and the dual-nozzle H2D', () {
      expect(DemoBackend.printingPrinters, 2);
      // Printer 1 carries the demo's own print, which another case in this
      // file may have stopped, so the H2D beside it is what is asserted.
      expect(stateOf(6), 'RUNNING');
      // The head that is marked active is the one the print heats.
      final h2d = DemoBackend.instance.statusJson(6);
      final temps = h2d['temperatures'] as Map;
      expect(h2d['active_extruder'], 1, reason: 'left head, the plain key');
      expect(temps['nozzle_target'], greaterThan(0));
      expect(temps['nozzle_2_target'], 0);
      for (final idle in [2, 4, 5]) {
        expect(stateOf(idle), 'IDLE', reason: 'printer $idle');
      }
      expect(
        DemoBackend.instance.statusJson(6)['temperatures'],
        containsPair('nozzle_2', isA<num>()),
      );
    });

    test('raising it takes machines in order, and never the offline one', () {
      DemoBackend.printingPrinters = 4;

      // Printer 1 is left out of this one on purpose: it carries the demo's
      // own print, which another case in this file may have stopped, and the
      // order is what is being checked here.
      expect([stateOf(6), stateOf(2), stateOf(5)], everyElement('RUNNING'));
      expect(stateOf(4), 'IDLE', reason: 'fifth in line, not asked for yet');
      // Printer 3 is the fixture that must stay unreachable: the offline card
      // and its grace window have nothing to show without it.
      expect(stateOf(3), isNull);
      expect(DemoBackend.instance.statusJson(3)['connected'], isFalse);
    });

    test('zero stands the simulation down too', () {
      DemoBackend.printingPrinters = 0;

      expect(stateOf(1), 'IDLE');
      expect(DemoBackend.instance.statusJson(1)['current_print'], isNull);
    });

    test('each machine sits at its own point in the cycle', () {
      DemoBackend.printingPrinters = DemoBackend.maxPrintingPrinters;

      final percents = [
        for (final id in [6, 2, 4, 5])
          DemoBackend.instance.statusJson(id)['progress'] as num,
      ];
      // Identical numbers would hide what several printers are here to show:
      // a different ETA on each, and an average that is none of them.
      expect(percents.toSet(), hasLength(percents.length));
      for (final p in percents) {
        expect(p, inInclusiveRange(0, 100));
      }
    });

    test('a machine put to work reports a print, not just a state', () {
      DemoBackend.printingPrinters = 3;
      final status = DemoBackend.instance.statusJson(2);

      expect(status['current_print'], 'Mop station.3mf');
      expect(status['subtask_name'], 'Mop station');
      expect(status['total_layers'], greaterThan(0));
      expect(status['remaining_time'], greaterThan(0));
      // The card reads a target to call it heating rather than cooling.
      final temps = status['temperatures'] as Map;
      expect(temps['nozzle_target'], greaterThan(0));
      expect(temps['bed_target'], greaterThan(0));
    });
  });

  test('the demo reports a version every gate says yes to', () async {
    // The demo presents every feature; its version is invented, so it must
    // never be the thing that hides one. A new gate above it fails here.
    final version = await ServerVersionService(dio).current();
    expect(version, isNotNull);
    expect([
      for (final f in ServerFeature.values)
        // No number can say yes to these; the demo's printer rows say it (below).
        if (!ServerVersion.flavorOnly.contains(f) && !version!.supports(f))
          f.name,
    ], isEmpty);
  });

  group('WLED', () {
    final repo = PrintersRepository(dio);

    test('every printer row carries the key, so the gate opens off the '
        'listing', () async {
      await repo.fetchPrinters();
      expect(repo.wledCapability.observedAnswer, isTrue);
    });

    test('the mapped preset WLED no longer has is missing from its list, '
        'so the screen shows a saved id', () async {
      final printer = (await repo.fetchPrinters()).first;
      final config = printer.wledConfig!;
      final presets = await repo.fetchWledPresets(printer.id, config.baseUrl!);
      expect(config.enabled, isTrue);
      expect(
        config.presets.values.where((id) => presets.none((p) => p.id == id)),
        [4],
      );
    });

    test('a save is kept and read back', () async {
      const next = WledConfig(
        enabled: true,
        baseUrl: 'http://192.168.4.41',
        presets: {WledState.paused: 5},
      );
      final saved = await repo.saveWledConfig(2, next);
      expect(saved.wledConfig?.baseUrl, 'http://192.168.4.41');
      final row = (await repo.fetchPrinters()).firstWhere((p) => p.id == 2);
      expect(row.wledConfig?.presets, {WledState.paused: 5});
    });

    test('both tests answer', () async {
      expect(
        (await repo.testWledConnection(1, 'http://192.168.4.40')).name,
        isNotNull,
      );
      await repo.testWledPreset(1, 'http://192.168.4.40', 1);
    });
  });

  group('material numbers', () {
    final source = NativeInventorySource(dio);

    test('every row carries the key, so the gate opens off the rows', () async {
      final spools = await source.fetchSpools();
      expect(spools.every((s) => s.materialNumberReported), isTrue);
      expect(spools.any((s) => s.materialNumber == null), isTrue);
      expect(spools.any((s) => s.materialNumber == '15'), isTrue);
    });

    test('stats group by number and the range narrows usage only', () async {
      final repo = InventoryRepository(source);
      final all = await repo.fetchMaterialNumberStats();
      expect(all.map((r) => r.materialNumber), contains('15'));
      expect(all.first.consumedGrams, greaterThan(0));

      final far = DateTime(2000);
      final none = await repo.fetchMaterialNumberStats(from: far, to: far);
      expect(none.every((r) => r.consumedGrams == 0), isTrue);
      expect(
        none.map((r) => r.remainingGrams),
        all.map((r) => r.remainingGrams),
        reason: 'stock is point-in-time',
      );
    });

    test('a new spool of a numbered product inherits the number', () async {
      final numbered = (await source.fetchSpools()).firstWhere(
        (s) => s.materialNumber != null,
      );
      final created = await source.createSpool(
        SpoolDraft(
          material: numbered.material,
          subtype: numbered.subtype,
          brand: numbered.brand,
          colorName: numbered.colorName,
        ),
      );
      expect(created.materialNumber, numbered.materialNumber);

      final own = await source.createSpool(
        SpoolDraft(
          material: numbered.material,
          subtype: numbered.subtype,
          brand: numbered.brand,
          colorName: numbered.colorName,
          materialNumber: ' X-1 ',
        ),
      );
      expect(own.materialNumber, 'X-1');
      await source.deleteSpool(created.id);
      await source.deleteSpool(own.id);
    });

    test('a blank number clears it, like the schema validator', () async {
      final created = await source.createSpool(
        const SpoolDraft(material: 'PCTG', materialNumber: '77'),
      );
      expect(created.materialNumber, '77');
      final cleared = await source.updateSpool(
        created.id,
        const SpoolDraft(material: 'PCTG', materialNumber: ' '),
      );
      expect(cleared.materialNumber, isNull);
      await source.deleteSpool(created.id);
    });

    test('a bulk edit sets it on every selected spool', () async {
      final created = [
        await source.createSpool(const SpoolDraft(material: 'PVA')),
        await source.createSpool(const SpoolDraft(material: 'HIPS')),
      ];
      final ids = [for (final s in created) s.id];
      await source.bulkUpdate(ids, const SpoolBulkPatch(materialNumber: '9'));
      final after = await source.fetchSpools();
      expect(
        after.where((s) => ids.contains(s.id)).map((s) => s.materialNumber),
        ['9', '9'],
      );
      for (final id in ids) {
        await source.deleteSpool(id);
      }
    });
  });

  group('printer locations', () {
    final repo = PrinterLocationsRepository(dio);

    test('the list counts the printers, styled or not, and keeps an empty '
        'location', () async {
      final rows = await repo.list();
      final byName = {for (final l in rows) l.name: l};

      expect(byName['Workshop']!.printerCount, 5);
      expect(byName['Workshop']!.icon, 'wrench');
      expect(byName['Office']!.printerCount, 3);
      expect(byName['Storage']!.printerCount, 0);
      expect(rows.map((l) => l.name), orderedEquals([...byName.keys]..sort()));
    });

    test(
      'a rename moves the printers with it and a case variant is a 409',
      () async {
        await expectLater(
          repo.create(const PrinterLocationDraft(name: 'WORKSHOP')),
          throwsA(
            isA<AppApiException>().having((e) => e.statusCode, 'status', 409),
          ),
        );

        final renamed = await repo.update(
          const PrinterLocationDraft(
            name: 'Office',
            newName: 'Front office',
            icon: 'home',
          ),
        );
        expect(renamed.printerCount, 3);
        expect(
          (await PrintersRepository(
            dio,
          ).fetchAll()).where((p) => p.printer.location == 'Front office'),
          hasLength(3),
        );

        await repo.update(
          const PrinterLocationDraft(
            name: 'Front office',
            newName: 'Office',
            icon: 'home',
          ),
        );
      },
    );

    test('assign moves the ids named, null takes them out, an unknown id '
        'is a 404', () async {
      expect(await repo.assign([2], 'Storage'), 1);
      expect(
        (await repo.list()).firstWhere((l) => l.name == 'Storage').printerCount,
        1,
      );
      await expectLater(
        repo.assign([2, 999], 'Storage'),
        throwsA(
          isA<AppApiException>().having((e) => e.statusCode, 'status', 404),
        ),
      );
      expect(await repo.assign([2], 'Office'), 1);
    });

    test('delete ungroups the printers and counts the locations', () async {
      final home = (await PrintersRepository(
        dio,
      ).fetchAll()).firstWhere((p) => p.printer.id == 5).printer.location;
      await repo.create(const PrinterLocationDraft(name: 'Scratch'));
      await repo.assign([5], 'Scratch');

      expect(await repo.delete(['Scratch']), 1);
      expect(
        (await PrintersRepository(
          dio,
        ).fetchAll()).firstWhere((p) => p.printer.id == 5).printer.location,
        isNull,
      );
      await repo.assign([5], home);
    });
  });

  group('suppliers', () {
    final suppliers = SuppliersRepository(dio);

    test('the gate opens off the spool rows alone', () async {
      final spools = await NativeInventorySource(dio).fetchSpools();
      final repo = SuppliersRepository(dio);
      repo.observeSpools(spools);
      expect(repo.capability.observedAnswer, isTrue);
      final linked = spools.where((s) => s.suppliers!.isNotEmpty).toList();
      expect(linked, isNotEmpty);
      expect(
        linked.any((s) => s.suppliers!.any((l) => l.isPurchaseSource)),
        isTrue,
      );
      // A spool with none, so the filter and the card's absence show too.
      expect(spools.any((s) => s.suppliers!.isEmpty), isTrue);
    });

    test('the list has one deletable row and refuses the others', () async {
      final rows = await suppliers.listSuppliers();
      expect(rows.length, greaterThanOrEqualTo(3));
      expect(rows.where((r) => r.spoolCount == 0), isNotEmpty);
      final used = rows.firstWhere((r) => r.spoolCount > 0);
      await expectLater(
        suppliers.deleteSupplier(used.id),
        throwsA(
          isA<AppApiException>().having((e) => e.statusCode, 'status', 409),
        ),
      );
      await expectLater(
        suppliers.createSupplier(SupplierDraft(name: used.name.toUpperCase())),
        throwsA(
          isA<AppApiException>().having((e) => e.statusCode, 'status', 409),
        ),
      );
    });

    test('create, rename onto the links, delete', () async {
      final created = await suppliers.createSupplier(
        const SupplierDraft(name: 'Demo test shop'),
      );
      final source = NativeInventorySource(dio);
      final spool = (await source.fetchSpools()).last;
      final before = spool.suppliers!;
      await suppliers.saveSpoolLinks(spool.id, [
        ...before,
        SpoolSupplierLink(supplierId: created.id),
      ], backend: InventoryBackend.native);

      await suppliers.updateSupplier(
        created.id,
        const SupplierDraft(name: 'Demo test shop 2'),
      );
      final reread = (await source.fetchSpools()).firstWhere(
        (s) => s.id == spool.id,
      );
      expect(reread.suppliers!.last.supplierName, 'Demo test shop 2');

      await suppliers.saveSpoolLinks(
        spool.id,
        before,
        backend: InventoryBackend.native,
      );
      await suppliers.deleteSupplier(created.id);
      expect(
        (await suppliers.listSuppliers()).any((r) => r.id == created.id),
        isFalse,
      );
    });

    test('two purchase sources are refused like the route does', () async {
      final spool = (await NativeInventorySource(dio).fetchSpools()).first;
      await expectLater(
        suppliers.saveSpoolLinks(spool.id, const [
          SpoolSupplierLink(supplierId: 1, isPurchaseSource: true),
          SpoolSupplierLink(supplierId: 2, isPurchaseSource: true),
        ], backend: InventoryBackend.native),
        throwsA(
          isA<AppApiException>().having((e) => e.statusCode, 'status', 400),
        ),
      );
    });

    test('stats: purchase sources only, and the range narrows usage', () async {
      final all = await suppliers.fetchStats();
      expect(all, isNotEmpty);
      expect(all.first.consumedGrams, greaterThan(0));
      expect(all.any((r) => r.supplierName == 'Printed Solid'), isFalse);

      final far = DateTime(2000);
      final none = await suppliers.fetchStats(from: far, to: far);
      expect(none.every((r) => r.consumedGrams == 0), isTrue);
      // Stock is point-in-time and ignores the range.
      expect(
        none.map((r) => r.remainingGrams),
        all.map((r) => r.remainingGrams),
      );
    });

    test('a spool with no sources is never the donor', () async {
      final source = NativeInventorySource(dio);
      final linked = (await source.fetchSpools()).firstWhere(
        (s) => s.suppliers!.isNotEmpty,
      );
      final draft = SpoolDraft(
        material: linked.material,
        subtype: linked.subtype,
        brand: linked.brand,
        colorName: linked.colorName,
      );
      final bare = await source.createSpool(draft);
      await suppliers.saveSpoolLinks(
        bare.id,
        const [],
        backend: InventoryBackend.native,
      );
      final next = await source.createSpool(draft);

      expect(
        next.suppliers!.map((l) => l.supplierId),
        linked.suppliers!.map((l) => l.supplierId),
      );
      await source.deleteSpool(next.id);
      await source.deleteSpool(bare.id);
    });

    test('a rename is trimmed like the create', () async {
      final created = await suppliers.createSupplier(
        const SupplierDraft(name: 'Trim test'),
      );
      // Raw, because the model's parser trims on its own and would hide it.
      final res = await dio.patch<Map<String, dynamic>>(
        '/api/v1/inventory/suppliers/${created.id}',
        data: const SupplierDraft(name: '  Trim test 2  ').toJson(),
      );
      expect(res.data!['name'], 'Trim test 2');
      await suppliers.deleteSupplier(created.id);
    });

    test('a new spool inherits the sources, not the purchase', () async {
      final source = NativeInventorySource(dio);
      final linked = (await source.fetchSpools()).firstWhere(
        (s) => s.suppliers!.any((l) => l.isPurchaseSource),
      );
      final created = await source.createSpool(
        SpoolDraft(
          material: linked.material,
          subtype: linked.subtype,
          brand: linked.brand,
          colorName: linked.colorName,
        ),
      );
      expect(
        created.suppliers!.map((l) => l.supplierId),
        linked.suppliers!.map((l) => l.supplierId),
      );
      expect(created.suppliers!.every((l) => !l.isPurchaseSource), isTrue);
      await source.deleteSpool(created.id);
    });
  });

  group('profile defaults', () {
    final defaults = ProfileDefaultsRepository(
      dio,
      () async => InventoryBackend.native,
    );
    final source = NativeInventorySource(dio);

    test('lists an all-colours default with a K profile and a colour-only '
        'one', () async {
      final rows = await defaults.list();

      final all = rows.firstWhere((r) => r.id == 1);
      expect(all.product.colorName, isEmpty);
      expect(all.slicerFilament, 'GFA00');
      expect(all.presets.single.printerModel, 'X1C');
      expect(all.kProfiles, hasLength(1));
      expect(rows.firstWhere((r) => r.id == 2).product.colorName, 'Red');
      // Ordered by product, the all-colours row before its colours.
      expect(
        rows.indexWhere((r) => r.id == 1) < rows.indexWhere((r) => r.id == 2),
        isTrue,
      );
    });

    test('resolves a product, a colour of it, and nothing for another', () async {
      final blue = await defaults.resolve(
        const ProfileProduct(
          brand: 'bambu lab',
          material: 'pla',
          subtype: 'BASIC',
          colorName: 'Blue',
        ),
      );
      expect(blue!.slicerFilament, 'GFA00');
      expect(blue.presets.single.printerModel, 'X1C');

      // The colour row has no preset of its own, so it lays nothing over the base.
      final red = await defaults.resolve(
        const ProfileProduct(
          brand: 'Bambu Lab',
          material: 'PLA',
          subtype: 'Basic',
          colorName: 'Red',
        ),
      );
      expect(red!.slicerFilament, 'GFA00');

      expect(
        await defaults.resolve(const ProfileProduct(material: 'ASA')),
        isNull,
      );
      await expectLater(
        defaults.resolve(const ProfileProduct(material: '')),
        throwsA(
          isA<AppApiException>().having((e) => e.statusCode, 'status', 422),
        ),
      );
    });

    test('a save replaces the product it names, whatever its case', () async {
      const product = ProfileProduct(material: 'Demo-Save', brand: 'Acme');
      final first = await defaults.save(
        const ProfileDefaultDraft(
          product: product,
          slicerFilament: 'A',
          kProfiles: [
            {'printer_id': 1, 'k_value': 0.04},
          ],
        ),
      );
      addTearDown(() => defaults.delete(first.id));

      final second = await defaults.save(
        const ProfileDefaultDraft(
          product: ProfileProduct(material: 'demo-save', brand: ' ACME '),
          slicerFilament: 'B',
        ),
      );

      expect(second.id, first.id);
      expect(second.slicerFilament, 'B');
      // A replacement: the K profile the second body left out is gone.
      expect(second.kProfiles, isEmpty);
      final rows = await defaults.list();
      expect(
        rows.where((r) => r.product.matchKey == product.matchKey),
        hasLength(1),
      );
    });

    test('a save with the same model twice is refused', () async {
      await expectLater(
        defaults.save(
          const ProfileDefaultDraft(
            product: ProfileProduct(material: 'Demo-Dup'),
            presets: [
              SpoolPresetOverride(printerModel: 'X1C'),
              SpoolPresetOverride(printerModel: 'X1C'),
            ],
          ),
        ),
        throwsA(
          isA<AppApiException>().having((e) => e.statusCode, 'status', 422),
        ),
      );
    });

    test('a new spool of the product starts with the default and a spool '
        'with its own preset keeps it', () async {
      final plain = await source.createSpool(
        const SpoolDraft(material: 'PLA', brand: 'Bambu Lab', subtype: 'Basic'),
      );
      final own = await source.createSpool(
        const SpoolDraft(
          material: 'PLA',
          brand: 'Bambu Lab',
          subtype: 'Basic',
          slicerFilament: 'GFA05',
        ),
      );
      final other = await source.createSpool(const SpoolDraft(material: 'ASA'));
      addTearDown(() async {
        for (final s in [plain, own, other]) {
          await source.deleteSpool(s.id);
        }
      });

      final spools = {for (final s in await source.fetchSpools()) s.id: s};
      expect(spools[plain.id]!.slicerFilament, 'GFA00');
      expect(
        (await source.fetchPresetOverrides(plain.id)).single.printerModel,
        'X1C',
      );
      expect(spools[own.id]!.slicerFilament, 'GFA05');
      expect(spools[other.id]!.slicerFilament, isNull);
      expect(await source.fetchPresetOverrides(other.id), isEmpty);
    });

    test(
      'apply fills what active spools lack, once, and counts them',
      () async {
        const product = ProfileProduct(material: 'Demo-Apply');
        final a = await source.createSpool(
          const SpoolDraft(material: 'Demo-Apply'),
        );
        final b = await source.createSpool(
          const SpoolDraft(material: 'demo-apply'),
        );
        final archived = await source.createSpool(
          const SpoolDraft(material: 'Demo-Apply'),
        );
        await source.archiveSpool(archived.id);
        addTearDown(() async {
          for (final s in [a, b, archived]) {
            await source.deleteSpool(s.id);
          }
        });
        final saved = await defaults.save(
          const ProfileDefaultDraft(
            product: product,
            slicerFilament: 'GFA00',
            presets: [SpoolPresetOverride(printerModel: 'H2D')],
          ),
        );
        addTearDown(() => defaults.delete(saved.id));

        expect(await defaults.apply(saved.id), 2);
        expect(await defaults.apply(saved.id), 0);

        expect(
          (await source.fetchPresetOverrides(a.id)).single.printerModel,
          'H2D',
        );
        expect(await source.fetchPresetOverrides(archived.id), isEmpty);
      },
    );

    test('delete removes the default, and a second one is a 404', () async {
      final saved = await defaults.save(
        const ProfileDefaultDraft(
          product: ProfileProduct(material: 'Demo-Del'),
        ),
      );

      await defaults.delete(saved.id);

      expect((await defaults.list()).where((r) => r.id == saved.id), isEmpty);
      await expectLater(
        defaults.delete(saved.id),
        throwsA(
          isA<AppApiException>().having((e) => e.statusCode, 'status', 404),
        ),
      );
    });
  });

  test('the demo shows a group limited to some filaments (#3522)', () async {
    final own = Dio(BaseOptions(baseUrl: DemoConfig.baseUrl))
      ..httpClientAdapter = DemoHttpClientAdapter(
        DemoBackend.fresh().handle,
        latency: Duration.zero,
      );
    final repo = GroupsRepository(own);

    final students = (await repo.list()).firstWhere(
      (g) => g.name == 'Students',
    );
    expect(repo.filamentRulesCapability.observedAnswer, isTrue);
    expect(students.filamentAccess!.limited, isTrue);
    expect((await repo.permissions()).all, isNotEmpty);

    await repo.update(
      students.id,
      const GroupUpdateInput(filamentAccess: GroupFilamentAccess()),
    );
    expect((await repo.get(students.id)).filamentAccess!.limited, isFalse);
  });
}
