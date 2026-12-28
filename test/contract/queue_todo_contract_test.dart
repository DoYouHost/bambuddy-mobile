import 'dart:convert';
import 'dart:io';

import 'package:archive/archive.dart';
import 'package:bambuddy_mobile/core/api/endpoints.dart';
import 'package:bambuddy_mobile/core/models/queue_todo.dart';
import 'package:bambuddy_mobile/data/library_repository.dart';
import 'package:bambuddy_mobile/data/queue_repository.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import 'contract_harness.dart';

/// What the waiting queue needs a person for (server #3615, 1.3.3).
///
/// An older server reads `todo` as a job id and answers 422, which the app turns
/// into an empty list and "no such route": the same file proves both halves.
/// Checked are a staged job and a filament a stand-in H3C does not hold (#3883).
/// The plate and the changer entries need printer state the stand-in stack does
/// not have; their shape is read by the model tests from the schema.
void main() {
  group('the to-do list', skip: contractSkipReason, () {
    late Dio dio;
    late QueueRepository queue;
    late bool served;

    setUpAll(() async {
      dio = await authenticatedDio();
      queue = QueueRepository(dio);
      final res = await dio.get<dynamic>(
        Endpoints.queueTodo,
        options: Options(validateStatus: (_) => true),
      );
      served = res.statusCode == 200;
    });

    test(
      'is read where the server has it, and is nothing where it has not',
      () async {
        final todo = await queue.fetchTodo();

        expect(queue.todoCapability.observedAnswer, served);
        if (!served) expect(todo.count, 0);
      },
    );

    test(
      'an older server answers 422, the status the app reads as no route',
      () async {
        if (served) return markTestSkipped('the server has the route');
        final res = await dio.get<dynamic>(
          Endpoints.queueTodo,
          options: Options(validateStatus: (_) => true),
        );

        expect(res.statusCode, anyOf(404, 405, 422));
      },
    );

    test(
      'the count is the entries, and a group with none is not listed',
      () async {
        if (!served) return markTestSkipped('the server predates #3615');
        final todo = await queue.fetchTodo();

        expect(
          todo.count,
          todo.groups.fold<int>(0, (n, g) => n + g.entries.length),
        );
        expect(todo.groups.where((g) => g.entries.isEmpty), isEmpty);
      },
    );

    test(
      'a staged job is an entry the caller may start, until it goes',
      () async {
        if (!served) return markTestSkipped('the server predates #3615');
        final file = (await LibraryRepository(
          dio,
        ).listFiles()).firstWhere((f) => f.filename == 'contract-probe.3mf');
        final before = {for (final i in await queue.fetch()) i.id};
        await queue.addFromLibraryFile(
          file.id,
          options: const QueueCreateOptions(manualStart: true),
        );
        final created = (await queue.fetch())
            .where((i) => !before.contains(i.id))
            .toList();
        try {
          expect(created, hasLength(1));
          final todo = await queue.fetchTodo();
          final staged = [
            for (final g in todo.groups)
              for (final e in g.entries)
                if (e.kind == QueueTodoKind.startStaged) e,
          ].expand((e) => e.jobs).where((j) => j.id == created.single.id);

          expect(staged, hasLength(1));
          expect(staged.single.canStart, isTrue);
        } finally {
          for (final item in created) {
            await queue.delete(item.id);
          }
        }
        final after = await queue.fetchTodo();
        expect([
          for (final g in after.groups)
            for (final e in g.entries) ...e.jobs.map((j) => j.id),
        ], isNot(contains(created.single.id)));
      },
    );

    // Last: it makes a printer of its own, which the scheduler holds the job
    // on because it loads no PETG. The type is missing on purpose, so a server
    // that does not match hotends cannot dispatch the job either.
    test(
      'a filament to load names the rack hotend the file was sliced for',
      () async {
        if (!served) return markTestSkipped('the server predates #3615');
        if (brokerSkipReason case final reason?) return markTestSkipped(reason);
        const serial = '00M09A000000883';
        final printerId = await createBrokerPrinter(
          dio,
          name: 'Contract H3C hotend',
          serial: serial,
          model: 'H3C',
        );
        addTearDown(() => dio.delete<void>('${Endpoints.printers}$printerId'));
        await reportUntil(
          dio,
          printerId: printerId,
          serial: serial,
          report: {
            'command': 'push_status',
            'gcode_state': 'IDLE',
            'ams': {
              'ams_exist_bits': '1',
              'tray_exist_bits': '1',
              'ams': [
                {
                  'id': '0',
                  'tray': [
                    {
                      'id': '0',
                      'tray_type': 'PLA',
                      'tray_color': 'FFFFFFFF',
                      'tray_info_idx': 'GFL99',
                    },
                  ],
                },
              ],
            },
          },
          what: 'the loaded PLA',
          ready: (s) => s.ams?.firstOrNull?.trays?.isNotEmpty == true,
        );

        final name =
            'contract-hotend-${DateTime.now().microsecondsSinceEpoch}.gcode.3mf';
        final zip = Archive()
          ..addFile(
            ArchiveFile.string(
              'Metadata/slice_info.config',
              '<?xml version="1.0" encoding="UTF-8"?>\n'
                  '<config><plate><metadata key="index" value="1"/>'
                  '<filament id="1" type="PETG" color="#000000" used_g="5.0" '
                  'used_m="1.0" nozzle_diameter="0.40" volume_type="High Flow"/>'
                  '</plate></config>\n',
            ),
          )
          // One extruder taking several hotends: what makes a file a rack one.
          ..addFile(
            ArchiveFile.string(
              'Metadata/project_settings.config',
              jsonEncode({
                'physical_extruder_map': ['0'],
                'extruder_max_nozzle_count': ['9'],
              }),
            ),
          )
          ..addFile(ArchiveFile.string('Metadata/plate_1.gcode', '; $name\n'));
        final library = LibraryRepository(dio);
        final dir = await Directory.systemTemp.createTemp('todo-hotend');
        try {
          final file = File('${dir.path}/$name')
            ..writeAsBytesSync(ZipEncoder().encodeBytes(zip));
          await library.uploadFile(filePath: file.path, filename: name);
        } finally {
          await dir.delete(recursive: true);
        }
        final fileId = (await library.listFiles())
            .firstWhere((f) => f.filename == name)
            .id;
        addTearDown(() => library.deleteFile(fileId));
        final before = {for (final i in await queue.fetch()) i.id};
        await queue.addFromLibraryFile(fileId, printerId: printerId);
        final jobId = (await queue.fetch())
            .singleWhere((i) => !before.contains(i.id))
            .id;
        // Runs first: the job goes before its file and its printer.
        addTearDown(() => queue.delete(jobId));

        final raw = await pollUntil(
          'the scheduler to hold the job on its filament',
          () async {
            final res = await dio.get<Map<String, dynamic>>(
              Endpoints.queueTodo,
            );
            for (final g in res.data!['groups'] as List) {
              for (final e in (g as Map)['entries'] as List) {
                final entry = e as Map;
                if (entry['kind'] == 'load_filament' &&
                    (entry['jobs'] as List).any((j) => j['id'] == jobId)) {
                  return (entry['filaments'] as List).single as Map;
                }
              }
            }
            return null;
          },
          within: const Duration(seconds: 90),
          every: const Duration(seconds: 3),
        );
        if (!raw.containsKey('hotend_diameter')) {
          return markTestSkipped('the server predates #3883');
        }

        final f = TodoFilament.fromJson(raw.cast<String, dynamic>());
        expect((f.hotendDiameter, f.hotendVolumeType), ('0.4', 'High Flow'));
      },
      timeout: const Timeout(Duration(minutes: 3)),
    );
  });
}
