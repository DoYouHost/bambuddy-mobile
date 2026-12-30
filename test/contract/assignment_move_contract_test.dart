import 'package:bambuddy_mobile/core/api/server_version.dart';
import 'package:bambuddy_mobile/core/api/endpoints.dart';
import 'package:bambuddy_mobile/core/models/json_utils.dart';
import 'package:bambuddy_mobile/core/models/inventory.dart';
import 'package:bambuddy_mobile/data/inventory_source.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import 'contract_harness.dart';

/// `move` on an assignment (server #1574): the spool leaves its old slot in the
/// same commit as it enters the new one. A server without the field takes it,
/// says nothing and leaves the spool in both slots — which is why the app asks
/// for it only from `ServerFeature.assignmentMove` on and clears the old slot
/// itself before that.
void main() {
  group('assignment move contract', skip: contractSkipReason, () {
    late Dio dio;
    late NativeInventorySource source;
    late int printerId;
    late int spoolId;
    late bool hasMove;

    SpoolAssignmentDraft draft(int trayId, {bool move = false}) =>
        SpoolAssignmentDraft(
          spoolId: spoolId,
          printerId: printerId,
          amsId: 0,
          trayId: trayId,
          move: move,
        );

    test('an assignment says when it was made', () async {
      final row = (await dio.get<List<dynamic>>(Endpoints.inventoryAssignments))
          .data!
          .cast<Map<String, dynamic>>()
          .singleWhere((r) => r['spool_id'] == spoolId);

      expect(row['created_at'], isNotNull);
      expect(
        SpoolAssignment.fromNative(row).assignedAt,
        dateTimeFromJson(row['created_at']),
      );
    });

    Future<Set<int>> heldTrays() async => {
      for (final a in await source.fetchAssignments(printerId: printerId))
        if (a.spoolId == spoolId) a.trayId,
    };

    setUpAll(() async {
      dio = await authenticatedDio();
      source = NativeInventorySource(dio);
      final printers = (await dio.get<List<dynamic>>(
        '/api/v1/printers/',
      )).data!;
      printerId =
          (printers.firstWhere(isSeededRow) as Map<String, dynamic>)['id']
              as int;
      hasMove = await contractServes(ServerFeature.assignmentMove);
    });

    setUp(() async {
      final spool = await source.createSpool(
        SpoolDraft(
          material: 'PLA',
          brand: 'Move ${DateTime.now().millisecondsSinceEpoch}',
          labelWeight: 1000,
        ),
      );
      spoolId = spool.id;
      await source.assignSpool(draft(2));
    });

    tearDown(() async {
      final quiet = Options(validateStatus: (_) => true);
      for (final tray in [2, 3]) {
        await dio.delete<dynamic>(
          Endpoints.inventoryAssignment(printerId, 0, tray),
          options: quiet,
        );
      }
      await dio.delete<dynamic>(
        Endpoints.inventorySpool(spoolId),
        options: quiet,
      );
    });

    test('a move leaves the spool in exactly the new slot', () async {
      if (!hasMove) {
        markTestSkipped('server has no `move`; the two-request path is used');
        return;
      }
      await source.assignSpool(draft(3, move: true));

      expect(await heldTrays(), {3});
    });

    test(
      'an unassign then an assign leaves it in exactly the new slot',
      () async {
        await source.unassignSpool(printerId, 0, 2);
        await source.assignSpool(draft(3));

        expect(await heldTrays(), {3});
      },
    );

    // From server #3771 the answer names the offline printer; before it only
    // `pending_config` says nothing reached the slot.
    test('an assignment to an offline printer is not read as done', () async {
      if (brokerSkipReason case final reason?) return markTestSkipped(reason);
      // The server saves only a printer it can reach, so one is added on the
      // stand-in broker and then switched off, which drops its connection.
      final offlineId = await createBrokerPrinter(
        dio,
        name: 'Unplugged',
        serial: '01P00A000000404',
        model: 'P1S',
      );
      addTearDown(() => dio.delete<dynamic>(Endpoints.printer(offlineId)));
      await dio.patch<dynamic>(
        Endpoints.printer(offlineId),
        data: {'is_active': false},
      );

      final res = await dio.post<Map<String, dynamic>>(
        Endpoints.inventoryAssignments,
        data: SpoolAssignmentDraft(
          spoolId: spoolId,
          printerId: offlineId,
          amsId: 0,
          trayId: 0,
        ).toNativeJson(),
      );

      expect(
        SlotConfigOutcome.fromAssignResponse(res.data),
        res.data!.containsKey('printer_offline')
            ? SlotConfigOutcome.waitsForPrinter
            : SlotConfigOutcome.waitsForSpool,
        reason: '${res.data}',
      );
    });
  });
}
