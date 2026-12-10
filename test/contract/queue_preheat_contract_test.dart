import 'package:bambuddy_mobile/core/api/api_exceptions.dart';
import 'package:bambuddy_mobile/core/api/endpoints.dart';
import 'package:bambuddy_mobile/data/library_repository.dart';
import 'package:bambuddy_mobile/data/printers_repository.dart';
import 'package:bambuddy_mobile/data/queue_repository.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import 'contract_harness.dart';
import 'sent_writes.dart';

/// A queue job heating its printer (#3839) against a real server: the stage in
/// the printer's status, and Start now ending it. A server before it heats all
/// the same and says nothing.
void main() {
  group('queue preheat contract', skip: brokerSkipReason, () {
    const serial = 'CTPREHEAT0001';
    const cold = {
      'command': 'push_status',
      'gcode_state': 'IDLE',
      'bed_temper': 25,
      'chamber_temper': 22,
    };
    late Dio dio;
    late QueueRepository queue;
    late int printerId;
    int? jobId;

    setUpAll(() async {
      dio = await authenticatedDio();
      queue = QueueRepository(dio);
      printerId = await createBrokerPrinter(
        dio,
        name: 'preheat',
        serial: serial,
      );
    });

    tearDownAll(() async {
      for (final remove in [
        () async {
          if (jobId case final id?) await queue.delete(id);
        },
        () => dio.delete<dynamic>(Endpoints.printer(printerId)),
      ]) {
        try {
          await remove();
        } catch (_) {}
      }
    });

    test('shows while the job heats and Start now ends it', () async {
      await reportUntil(
        dio,
        printerId: printerId,
        serial: serial,
        report: cold,
        what: 'the stand-in printer to be idle',
        ready: (s) => s.connected == true && s.state == 'IDLE',
      );
      final file = (await LibraryRepository(
        dio,
      ).listFiles()).firstWhere((f) => f.filename == 'contract-probe.3mf');
      final before = {for (final i in await queue.fetch()) i.id};
      // A chamber target the cold printer will not reach on its own.
      await queue.addFromLibraryFile(
        file.id,
        printerId: printerId,
        options: const QueueCreateOptions(
          preheatOverride: 'on',
          preheatChamberTargetOverride: 45,
        ),
      );
      final id = jobId = (await queue.fetch())
          .map((i) => i.id)
          .firstWhere((i) => !before.contains(i));

      // Asked past the app's model, so a key it stops reading fails here
      // instead of reading as an older server.
      Future<Map<String, dynamic>> raw() async =>
          (await dio.get<Map<String, dynamic>>(
            Endpoints.printerStatus(printerId),
          )).data!;
      if (!(await raw()).containsKey('queue_preheat')) {
        return markTestSkipped('server says nothing about preheat (#3839)');
      }

      final heating = await reportUntil(
        dio,
        printerId: printerId,
        serial: serial,
        report: cold,
        what: 'the job to start heating',
        ready: (s) => s.queuePreheat != null,
        within: const Duration(seconds: 90),
      );
      final preheat = heating.queuePreheat!;
      expect(preheat.queueItemId, id);
      expect(preheat.soaking, isFalse);
      expect(preheat.bedTarget, greaterThan(0));
      expect(preheat.chamberTarget, 45);
      expect(preheat.chamberMeasured, isTrue);
      expect(preheat.createdById, isNotNull);

      // What the card's button sent, from `queue_preheat_ui_test.dart`.
      final taken = (await replayWrites(
        dio,
        recordedWrites('queue_preheat_start_now'),
        item: id,
      )).single;
      expect(taken.statusCode, 200, reason: '${taken.data}');

      await pollUntil('the stage to end', () async {
        final status = await PrintersRepository(dio).fetchStatus(printerId);
        return status?.queuePreheat == null ? status : null;
      }, within: const Duration(seconds: 30));
      await expectLater(
        queue.startNow(id),
        throwsA(
          isA<AppApiException>().having((e) => e.statusCode, 'status', 409),
        ),
      );
    }, timeout: const Timeout(Duration(minutes: 3)));
  });
}
