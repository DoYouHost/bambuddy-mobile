import 'package:bambuddy_mobile/core/api/api_exceptions.dart';
import 'package:bambuddy_mobile/core/api/endpoints.dart';
import 'package:bambuddy_mobile/core/models/api_key.dart';
import 'package:bambuddy_mobile/core/models/inventory.dart';
import 'package:bambuddy_mobile/data/inventory_source.dart';
import 'package:bambuddy_mobile/data/library_repository.dart';
import 'package:bambuddy_mobile/data/printers_repository.dart';
import 'package:bambuddy_mobile/data/queue_repository.dart';
import 'package:bambuddy_mobile/data/server_settings_repository.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import 'contract_harness.dart';
import 'sent_writes.dart';

/// Inventory colours in the filament override (server #3590): the switch, the
/// shelf the form lists and the override it sends.
void main() {
  group('inventory colours contract', skip: brokerSkipReason, () {
    const setting = 'filament_override_inventory';
    late Dio dio;
    late bool served;
    late NativeInventorySource inventory;
    late PrintersRepository printers;
    late ServerSettingsRepository settings;
    final spools = <int>[];
    int? printerId;
    int? jobId;

    setUpAll(() async {
      dio = await authenticatedDio();
      inventory = NativeInventorySource(dio);
      printers = PrintersRepository(dio);
      settings = ServerSettingsRepository(dio);
      served = (await settings.fetchUiFlags()).containsKey(setting);
    });

    tearDownAll(() async {
      for (final remove in <Future<void> Function()>[
        () async {
          if (jobId case final id?) await QueueRepository(dio).delete(id);
        },
        for (final id in spools) () => inventory.deleteSpool(id),
        () async {
          if (printerId case final id?) {
            await dio.delete<dynamic>(Endpoints.printer(id));
          }
        },
        () async {
          if (served) {
            await dio.put<dynamic>(
              Endpoints.appSettingsUpdate,
              data: {setting: false},
            );
          }
        },
      ]) {
        try {
          await remove();
        } on Object catch (_) {}
      }
    });

    test(
      'the switch is stored and read back where the form reads it',
      () async {
        if (!served) return markTestSkipped('no inventory colours here');

        // What the settings row sent, from `queue_settings_screen_test.dart`.
        final answer = (await replayWrites(
          dio,
          recordedWrites('queue_inventory_colours'),
        )).single;

        expect(answer.statusCode, 200, reason: '${answer.data}');
        expect((await settings.fetchUiFlags())[setting], isTrue);
      },
    );

    test('the shelf lists a spool with what is left of it', () async {
      if (!served) return markTestSkipped('no inventory colours here');
      final spool = await inventory.createSpool(
        const SpoolDraft(
          material: 'PLA',
          colorName: 'Contract Brown',
          rgba: '8B4513FF',
          labelWeight: 1000,
          weightUsed: 650,
        ),
      );
      spools.add(spool.id);

      final entry = (await printers.fetchInventoryFilaments()).singleWhere(
        (f) => f.colorName == 'Contract Brown',
      );

      expect(entry.type, 'PLA');
      expect(entry.color.toLowerCase(), contains('8b4513'));
      expect(entry.spoolCount, 1);
      expect(entry.remainingGrams, 350);
    });

    test('a key needs both Queue and Read Status', () async {
      if (!served) return markTestSkipped('no inventory colours here');
      final both = await contractApiKeyDio(dio, {
        ApiKeyScope.queue,
        ApiKeyScope.readStatus,
      });
      final readOnly = await contractApiKeyDio(dio, {ApiKeyScope.readStatus});

      await PrintersRepository(both).fetchInventoryFilaments();
      await expectLater(
        PrintersRepository(readOnly).fetchInventoryFilaments(),
        throwsA(
          isA<AuthException>().having(
            (e) => e.code,
            'code',
            AppErrorCode.forbidden,
          ),
        ),
      );
    });

    test('the override a stock pick sends is stored whole', () async {
      if (!served) return markTestSkipped('no inventory colours here');
      printerId = await createBrokerPrinter(
        dio,
        name: 'inventory-colours',
        serial: '00M00A3590000001',
      );
      final file = (await LibraryRepository(
        dio,
      ).listFiles()).firstWhere((f) => f.filename == 'contract-probe.3mf');
      // As `queue_inventory_override_test.dart` recorded it, for the seeded
      // file, this printer's model, and held so nothing dispatches it.
      final recorded = recordedWrites('queue_inventory_override').single;
      final body = {...recorded.body! as Map<String, dynamic>}
        ..remove('archive_id')
        ..addAll({
          'library_file_id': file.id,
          'target_model': 'X1C',
          'manual_start': true,
        });

      final answer = await dio.post<Map<String, dynamic>>(
        recorded.path,
        data: body,
        options: Options(validateStatus: (_) => true),
      );

      expect(answer.statusCode, 200, reason: '${answer.data}');
      jobId = answer.data!['id'] as int;
      final stored = (await QueueRepository(
        dio,
      ).fetch()).singleWhere((j) => j.id == jobId);
      expect(stored.filamentOverrides!.single, {
        'slot_id': 1,
        'type': 'PLA',
        'color': '#8B4513',
        'color_name': 'Earth Brown',
        'tray_info_idx': 'GFA00',
        'force_color_match': true,
      });
    });
  });
}
