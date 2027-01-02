import 'package:bambuddy_mobile/core/models/maintenance.dart';
import 'package:bambuddy_mobile/data/maintenance_repository.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import 'contract_harness.dart';
import 'sent_writes.dart';

/// Maintenance counted in prints and grams (server #3086): the form's writes
/// replayed, and what the app reads back of a task.
void main() {
  group('counted maintenance contract', skip: contractSkipReason, () {
    late Dio dio;
    late MaintenanceRepository repo;
    late int printerId;
    // Read off the overview before anything is written, as the app does.
    late bool counted;
    final createdTypeIds = <int>[];

    setUpAll(() async {
      dio = await authenticatedDio();
      repo = MaintenanceRepository(dio);
      final printers = await dio.get<List<dynamic>>('/api/v1/printers/');
      printerId = (printers.data!.firstWhere(isSeededRow) as Map)['id'] as int;
      // The overview creates each printer's default tasks, so it has some.
      final overview = await repo.fetchOverview();
      expect(overview.expand((p) => p.maintenanceItems), isNotEmpty);
      counted = repo.countedCapability.observedAnswer!;
    });

    tearDownAll(() async {
      for (final id in createdTypeIds) {
        await dio.delete<void>('/api/v1/maintenance/types/$id');
      }
    });

    Future<MaintenanceStatus> taskOf(int typeId) async =>
        (await repo.fetchPrinter(
          printerId,
        ))!.maintenanceItems.singleWhere((i) => i.maintenanceTypeId == typeId);

    test('the form\'s prints type is stored, or refused by an older '
        'server', () async {
      // Recorded by `maintenance_units_test.dart`: the type, then the printer
      // it is assigned to.
      final [create, assign] = recordedWrites('maintenance_type_prints');
      final created = (await replayWrites(dio, [create])).single;
      if (!counted) {
        // Why the form hides the unit there: a refusal, not a silent drop.
        expect(created.statusCode, 422, reason: '${created.data}');
        return;
      }
      expect(created.statusCode, 200, reason: '${created.data}');
      final typeId = (created.data as Map)['id'] as int;
      createdTypeIds.add(typeId);
      final assigned = await replayWrites(dio, [
        (
          method: assign.method,
          path: '/api/v1/maintenance/printers/$printerId/assign/$typeId',
          body: assign.body,
          query: assign.query,
        ),
      ]);
      expect(assigned.single.statusCode, 200);

      final task = await taskOf(typeId);
      expect(task.interval, MaintenanceInterval.prints);
      expect(task.intervalHours, 50);
      // A new task counts from now on, so all of it is left.
      expect((task.countSinceMaintenance, task.remaining), (0, 50));
      expect(task.progress, 0);

      await repo.perform(task.id);
      expect((await taskOf(typeId)).remaining, 50);
    });

    test('a default type takes the form\'s edit, which leaves its name '
        'out (#4052)', () async {
      final types = await repo.fetchTypes();
      final system = types.firstWhere((t) => t.isSystem);
      // Recorded by `maintenance_units_test.dart`; its type id is the mock's.
      final answer = (await replayWrites(
        dio,
        recordedWrites('maintenance_system_type_edit'),
        item: system.id,
      )).single;
      addTearDown(
        () => repo.updateType(
          system.id,
          // The recorded edit also sets the icon and the unit.
          MaintenanceTypeDraft(
            defaultIntervalHours: system.defaultIntervalHours,
            intervalType: system.intervalType,
            icon: system.icon,
          ),
        ),
      );

      expect(answer.statusCode, 200, reason: '${answer.data}');
      final after = (await repo.fetchTypes()).firstWhere(
        (t) => t.id == system.id,
      );
      expect(after.name, system.name);
      expect(after.defaultIntervalHours, 250);
    });

    test('grams are kept per printer, and the reset write drops the unit '
        'again', () async {
      final item = (await repo.fetchPrinter(printerId))!.maintenanceItems
          .firstWhere((i) => i.interval == MaintenanceInterval.hours);
      if (counted) {
        await repo.updateItem(
          item.id,
          customIntervalHours: 750,
          customIntervalType: 'grams',
        );
        final changed = await taskOf(item.maintenanceTypeId);
        expect(changed.interval, MaintenanceInterval.grams);
        expect(changed.remaining, 750);
      } else {
        await repo.updateItem(item.id, customIntervalHours: 750);
      }

      // The settings screen's Reset, as `maintenance_units_test.dart` records
      // it: a server of either generation takes both nulls.
      final reset = (await replayWrites(
        dio,
        recordedWrites('maintenance_interval_reset'),
        item: item.id,
      )).single;

      expect(reset.statusCode, 200, reason: '${reset.data}');
      final back = await taskOf(item.maintenanceTypeId);
      expect(back.interval, MaintenanceInterval.hours);
      expect(back.intervalHours, item.intervalHours);
    });
  });
}
