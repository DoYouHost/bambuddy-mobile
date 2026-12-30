import 'package:bambuddy_mobile/core/api/api_exceptions.dart';
import 'package:bambuddy_mobile/core/api/endpoints.dart';
import 'package:bambuddy_mobile/core/models/api_key.dart';
import 'package:bambuddy_mobile/core/models/current_user.dart';
import 'package:bambuddy_mobile/core/models/print_log_entry.dart';
import 'package:bambuddy_mobile/data/groups_repository.dart';
import 'package:bambuddy_mobile/data/library_repository.dart';
import 'package:bambuddy_mobile/data/printers_repository.dart';
import 'package:bambuddy_mobile/data/queue_repository.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import 'contract_harness.dart';

/// Camera access limited to one's own prints (#3854).
void main() {
  // Without a server, as in the app's own test run, the whole file is skipped.
  group('camera access contract', skip: brokerSkipReason, () {
    late Dio admin;
    late bool served;
    late int printerId;

    setUpAll(() async {
      admin = await authenticatedDio();
      final catalog = await GroupsRepository(admin).permissions();
      served = catalog.all.contains(Permissions.cameraViewOwn);
      printerId = await createBrokerPrinter(
        admin,
        name: 'camera-access',
        serial: '00M00A3854000001',
      );
    });

    tearDownAll(() => admin.delete<dynamic>(Endpoints.printer(printerId)));

    Future<Dio> userWith(String permission) async =>
        (await contractUser(admin, ['printers:read', permission])).dio;

    test('an own-prints user is closed out of an idle printer', () async {
      if (!served) return markTestSkipped('no camera:view_own here');
      final user = await contractUser(admin, [
        'printers:read',
        Permissions.cameraViewOwn,
      ]);

      // What the app reads its rule from.
      expect(user.me.can(Permissions.cameraViewOwn), isTrue);
      expect(user.me.can(Permissions.cameraView), isFalse);
      expect(
        await PrintersRepository(user.dio).cameraAccess(printerId),
        isFalse,
      );
    });

    test('camera:view is answered yes', () async {
      if (!served) return markTestSkipped('no camera:view_own here');
      final dio = await userWith(Permissions.cameraView);

      expect(await PrintersRepository(dio).cameraAccess(printerId), isTrue);
    });

    test('so is a key that may read status', () async {
      if (!served) return markTestSkipped('no camera:view_own here');
      final dio = await contractApiKeyDio(admin, {ApiKeyScope.readStatus});

      expect(await PrintersRepository(dio).cameraAccess(printerId), isTrue);
    });

    test('a stream on an own-prints token is a 403, not a 401', () async {
      if (!served) return markTestSkipped('no camera:view_own here');
      final dio = await userWith(Permissions.cameraViewOwn);
      final minted = await dio.post<Map<String, dynamic>>(
        Endpoints.cameraStreamToken,
      );

      // The token comes with no bearer, as the player sends it.
      final res = await Dio(BaseOptions(baseUrl: contractBaseUrl)).get<dynamic>(
        Endpoints.cameraStream(printerId),
        queryParameters: {'token': minted.data!['token']},
        options: Options(validateStatus: (_) => true),
      );

      expect(res.statusCode, 403);
      expect((res.data as Map)['detail'], contains('camera:view_own'));
    });

    test(
      'a print of one\'s own opens it, to that user and while it runs',
      skip: printerFtpSkipReason,
      // Longer than its waits together, so the one that hangs is the one named.
      timeout: const Timeout(Duration(minutes: 5)),
      () async {
        if (!served) return markTestSkipped('no camera:view_own here');
        const serial = '00M00A3854000002';
        final printer = await createBrokerPrinter(
          admin,
          name: 'camera-own',
          serial: serial,
        );
        final queue = QueueRepository(admin);
        addTearDown(() async {
          // Each on its own: a job already gone with its user, or one still
          // printing, must not leave the printer behind.
          try {
            for (final job in await queue.fetch(printerId: printer)) {
              await queue.delete(job.id);
            }
          } on AppApiException catch (_) {}
          await admin.delete<dynamic>(Endpoints.printer(printer));
        });
        const permissions = [
          'printers:read',
          Permissions.cameraViewOwn,
          'queue:read',
          'queue:create',
          // Without it the job waits for someone to approve it (#1620).
          'queue:start_unreviewed',
          // The seeded file is the admin's.
          'library:read_all',
        ];
        final anna = await contractUser(admin, permissions);
        final bartek = await contractUser(admin, permissions);
        Future<bool> mayWatch(Dio dio) =>
            PrintersRepository(dio).cameraAccess(printer);
        await reportUntil(
          admin,
          printerId: printer,
          serial: serial,
          report: const {'command': 'push_status', 'gcode_state': 'IDLE'},
          what: 'the stand-in printer to be idle',
          ready: (s) => s.connected == true && s.state == 'IDLE',
        );
        final file = (await LibraryRepository(
          admin,
        ).listFiles()).firstWhere((f) => f.filename == 'contract-probe.3mf');

        // Dispatched: uploaded to the stand-in's FTP, then told to start.
        final command = await firstRequest(
          serial,
          () => QueueRepository(
            anna.dio,
          ).addFromLibraryFile(file.id, printerId: printer),
          where: (print) => print['command'] == 'project_file',
          within: const Duration(seconds: 90),
        );
        Map<String, Object?> state(String gcodeState) => {
          'command': 'push_status',
          'gcode_state': gcodeState,
          'subtask_name': command['subtask_name'],
          'subtask_id': command['subtask_id'],
          'gcode_file': command['param'],
        };
        await pollUntil(
          'the run of the print to open',
          () async {
            await publishReport(serial, state('RUNNING'));
            return await mayWatch(anna.dio) ? true : null;
          },
          within: const Duration(seconds: 60),
          every: const Duration(seconds: 2),
        );

        expect(await mayWatch(bartek.dio), isFalse);
        // The stream's own check lets the token through; there is no camera
        // behind it, so what comes back is not a picture, nor a refusal.
        final minted = await anna.dio.post<Map<String, dynamic>>(
          Endpoints.cameraStreamToken,
        );
        final shot = await Dio(BaseOptions(baseUrl: contractBaseUrl))
            .get<dynamic>(
              Endpoints.cameraSnapshot(printer),
              queryParameters: {'token': minted.data!['token']},
              options: Options(validateStatus: (_) => true),
            );
        expect(shot.statusCode, isNot(anyOf(401, 403)));

        // The camera is shut while the server handles the end too, so the answer
        // that counts is the one after the job has left the printer.
        await pollUntil(
          'the job to finish',
          () async {
            await publishReport(serial, state('FINISH'));
            final jobs = await queue.fetch(printerId: printer);
            return jobs.any((j) => j.status == 'printing') ? null : true;
          },
          within: const Duration(seconds: 60),
          every: const Duration(seconds: 2),
        );
        await Future<void>.delayed(const Duration(seconds: 5));
        expect(await mayWatch(anna.dio), isFalse);

        // The one print here that a queue job started: its run names the job.
        final job = (await queue.fetch(printerId: printer)).single;
        final log = await admin.get<Map<String, dynamic>>(
          Endpoints.printLog,
          queryParameters: {'printer_id': printer},
        );
        final row = (log.data!['items'] as List)
            .cast<Map<String, dynamic>>()
            .single;
        expect(
          PrintLogEntry.fromJson(row).queueItemId,
          row.containsKey('queue_item_id') ? job.id : isNull,
        );
      },
    );
  });
}
