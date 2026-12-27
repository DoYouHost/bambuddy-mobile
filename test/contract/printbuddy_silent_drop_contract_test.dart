import 'dart:convert';

import 'package:archive/archive.dart';
import 'package:bambuddy_mobile/core/api/capabilities/server_manifest.dart';
import 'package:bambuddy_mobile/core/api/endpoints.dart';
import 'package:bambuddy_mobile/core/api/server_version.dart';
import 'package:bambuddy_mobile/core/api/server_version_service.dart';
import 'package:bambuddy_mobile/core/models/slice_job.dart';
import 'package:bambuddy_mobile/data/library_repository.dart';
import 'package:bambuddy_mobile/data/print_log_repository.dart';
import 'package:bambuddy_mobile/data/queue_repository.dart';
import 'package:bambuddy_mobile/data/slicer_repository.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import 'contract_harness.dart';
import 'sent_writes.dart';
import 'slice_models.dart';

/// The silent-drop specs of Printbuddy's document that no other file writes on
/// the fork (docs/20-printbuddy-support.md, "Still open"): a declared field the
/// handler ignores looks the same to the oracle, so each is read back here.
const _slow = Timeout(Duration(minutes: 5));
const _prefix = 'contract-drop-';

void main() {
  group('printbuddy silent drops', skip: flavorSkipReason('printbuddy'), () {
    late Dio dio;
    late LibraryRepository library;

    setUpAll(() async {
      dio = await authenticatedDio();
      library = LibraryRepository(dio);
      deleteUploadsAfter(library, _prefix);
    });

    test('files added for a model are queued for that model', () async {
      expect(await contractServes(ServerFeature.libraryQueueTarget), isTrue);
      final queue = QueueRepository(dio);
      final printer = await createBrokerPrinter(
        dio,
        name: 'Contract drop target',
        serial: '00M09A000000391',
      );
      addTearDown(() => dio.delete<dynamic>(Endpoints.printer(printer)));
      final zip = Archive()
        ..addFile(
          ArchiveFile.string(
            'Metadata/slice_info.config',
            '<?xml version="1.0" encoding="UTF-8"?><config><plate>'
                '<metadata key="index" value="1"/>'
                '<metadata key="printer_model_id" value="C11"/>'
                '</plate></config>',
          ),
        )
        ..addFile(ArchiveFile.string('Metadata/plate_1.gcode', '; target\n'));
      final file = await uploadModel(
        library,
        '${_prefix}target.gcode.3mf',
        ZipEncoder().encodeBytes(zip),
      );
      addTearDown(() async {
        for (final job in await queue.fetch()) {
          if (job.libraryFileId == file) await queue.delete(job.id);
        }
      });

      await library.addToQueue([file], targetModel: 'X1C');

      final job = (await queue.fetch()).singleWhere(
        (j) => j.libraryFileId == file,
      );
      expect(job.targetModel, 'X1C');
      expect(job.printerId, isNull);
    });

    test(
      'the print log is ordered as asked',
      skip: brokerSkipReason,
      timeout: _slow,
      () async {
        expect(await contractServes(ServerFeature.printLogCostEnergy), isTrue);
        const serial = '00M09A000000392';
        // With the server's document, as in the app: without it the repository
        // drops the sort itself.
        final log = PrintLogRepository(
          dio,
          ServerVersionService(
            dio,
            manifest: (_) async => reduceManifest(
              (await dio.get<String>(
                Endpoints.openApi,
                options: Options(responseType: ResponseType.plain),
              )).data!,
            ),
          ),
        );
        final printer = await createBrokerPrinter(
          dio,
          name: 'Contract drop log',
          serial: serial,
        );
        // The log outlives its printer, and the suite shares one server.
        addTearDown(() async {
          for (final run in (await log.list(printerId: printer)).items) {
            await log.deleteEntry(run.id);
          }
          await dio.delete<dynamic>(Endpoints.printer(printer));
        });

        // A print that is already running in the first report has no start.
        await reportUntil(
          dio,
          printerId: printer,
          serial: serial,
          report: {'gcode_state': 'IDLE'},
          what: 'the printer to be idle',
          ready: (s) => s.state == 'IDLE',
        );

        // Run in the order b, c, a: so the order by name is neither order by date.
        for (final (i, name) in const ['b', 'c', 'a'].indexed) {
          final file = {
            'subtask_name': '$_prefix$name',
            'gcode_file': '$_prefix$name.3mf',
          };
          await reportUntil(
            dio,
            printerId: printer,
            serial: serial,
            report: {'gcode_state': 'RUNNING', 'mc_percent': 5, ...file},
            what: 'the run "$name" to start',
            ready: (s) => s.state == 'RUNNING',
          );
          // A finish that beats the archive of its print leaves no row.
          await pollUntil('the archive of "$name"', () async {
            final rows = (await dio.get<List<dynamic>>(
              Endpoints.archives,
              queryParameters: {'printer_id': printer},
            )).data!;
            return rows.length > i ? true : null;
          }, within: const Duration(seconds: 60));
          await publishReport(serial, {
            'gcode_state': 'FINISH',
            'mc_percent': 100,
            ...file,
          });
          await pollUntil('the run "$name" in the log', () async {
            final rows = (await log.list(printerId: printer)).items;
            return rows.length > i ? true : null;
          }, within: const Duration(seconds: 90));
        }

        Future<List<String>> names(PrintLogSort sort, bool descending) async =>
            [
              for (final r in (await log.list(
                printerId: printer,
                sort: sort,
                descending: descending,
              )).items)
                '${r.printName}'.substring('${r.printName}'.length - 1),
            ];

        expect(await names(PrintLogSort.printName, false), ['a', 'b', 'c']);
        expect(await names(PrintLogSort.printName, true), ['c', 'b', 'a']);
      },
    );

    group('on a real slicer', skip: slicerSkipReason, () {
      late SlicerRepository slicer;

      /// What the slice form sends, with [change] on top, over.
      Future<SliceJob> slice(int file, Map<String, Object?> change) async {
        final body = Map<String, dynamic>.of(
          recordedWrites('slice_per_plate').single.body!
              as Map<String, dynamic>,
        )..remove('one_file_per_plate');
        return finishedSliceJob(
          slicer,
          await slicer.sliceLibraryFile(file, {...body, ...change}),
        );
      }

      Future<Archive> sliced(int file, Map<String, Object?> change) async {
        final job = await slice(file, change);
        expect(job.isCompleted, isTrue, reason: '${job.errorDetail}');
        final bytes = (await dio.get<List<int>>(
          '${Endpoints.libraryFile(job.result!.libraryFileId!)}/download',
          options: Options(responseType: ResponseType.bytes),
        )).data!;
        return ZipDecoder().decodeBytes(bytes);
      }

      String text(Archive zip, String name) =>
          utf8.decode(zip.findFile(name)!.content);

      setUpAll(() async {
        slicer = SlicerRepository(dio);
        await useSlicer(dio);
      });

      test('a process override reaches the G-code', timeout: _slow, () async {
        expect(await contractServes(ServerFeature.processOverrides), isTrue);
        final file = await uploadModel(
          library,
          '${_prefix}cube.stl',
          cubeStl(),
        );

        // Read off the toolpaths, not back from the settings: more walls in a
        // mostly hollow cube take more filament.
        Future<double> filament(Map<String, Object?> change) async =>
            double.parse(
              RegExp(r'total filament length \[mm\] : ([\d.]+)')
                  .firstMatch(
                    text(await sliced(file, change), 'Metadata/plate_1.gcode'),
                  )!
                  .group(1)!,
            );

        final asPreset = await filament({});
        expect(
          await filament({
            'process_overrides': {'wall_loops': '5'},
          }),
          greaterThan(asPreset * 1.1),
        );
      });

      // A bar standing on its end: oriented, it lies down and prints lower.
      test('auto orient lays a part down', timeout: _slow, () async {
        expect(await contractServes(ServerFeature.sliceLayoutOptions), isTrue);
        final file = await uploadModel(
          library,
          '${_prefix}tall.stl',
          tallStl(),
        );
        Future<double> height(Map<String, Object?> change) async =>
            double.parse(
              RegExp(r'max_z_height: ([\d.]+)')
                  .firstMatch(
                    text(await sliced(file, change), 'Metadata/plate_1.gcode'),
                  )!
                  .group(1)!,
            );

        expect(await height({}), 60);
        expect(await height({'auto_orient': true}), lessThan(60));
      });

      // The sidecar lays these cubes out by itself, so positions say nothing.
      // What does: an arrange of all plates reads the file's plate records, and
      // this file has none.
      test('the server acts on auto arrange', timeout: _slow, () async {
        final file = await uploadModel(
          library,
          '${_prefix}two.3mf',
          twoColourModel(),
        );

        expect((await slice(file, {})).isCompleted, isTrue);
        final arranged = await slice(file, {'auto_arrange': true});

        expect(arranged.isCompleted, isFalse);
        expect(arranged.errorDetail, contains('plate IDs'));
      });
    });
  });
}
