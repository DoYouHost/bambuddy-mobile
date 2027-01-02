import 'dart:io';

import 'package:archive/archive.dart';
import 'package:bambuddy_mobile/core/api/api_exceptions.dart';
import 'package:bambuddy_mobile/core/api/endpoints.dart';
import 'package:bambuddy_mobile/core/models/library_file.dart';
import 'package:bambuddy_mobile/core/models/queue_item.dart';
import 'package:bambuddy_mobile/core/printers/gcode_compat.dart';
import 'package:bambuddy_mobile/data/library_repository.dart';
import 'package:bambuddy_mobile/data/queue_repository.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import 'contract_harness.dart';

/// A printer only gets a file sliced for a model it can run (server #3843): the
/// app's pickers must turn off exactly what the server refuses, through every
/// write that names a printer.
///
/// Written to pass on the newest server and on the last release alike. An older
/// one refuses a mismatch only for "any model" jobs and takes it for a named
/// printer, which is why the app guards its pickers on every version.
void main() {
  group('the printer model gate', skip: brokerSkipReason, () {
    late Dio dio;
    late LibraryRepository library;
    late QueueRepository queue;

    /// An X1C of this file's own, switched off: nothing queued on it can start,
    /// the jobs the files route adds without a manual start included.
    late int printerId;
    const model = 'X1C';

    /// Whether this server checks a named printer. 1.3.3 on; no payload field
    /// says so.
    late bool gated;

    /// Sliced for an A1 mini and for a P1S.
    late LibraryFile other;
    late LibraryFile family;

    const prefix = 'contract-gate-';
    late Set<int> seededJobs;

    /// The smallest 3MF the server takes for a sliced file: the G-code makes it
    /// printable, `printer_model_id` says what it was sliced for.
    Future<LibraryFile> upload(String modelId) async {
      final name =
          '$prefix$modelId-${DateTime.now().millisecondsSinceEpoch}.gcode.3mf';
      final zip = Archive()
        ..addFile(
          ArchiveFile.string(
            'Metadata/slice_info.config',
            '<?xml version="1.0" encoding="UTF-8"?>\n'
                '<config><plate>'
                '<metadata key="index" value="1"/>'
                '<metadata key="printer_model_id" value="$modelId"/>'
                '</plate></config>\n',
          ),
        )
        ..addFile(ArchiveFile.string('Metadata/plate_1.gcode', '; $name\n'));
      final dir = await Directory.systemTemp.createTemp('model-gate');
      final file = File('${dir.path}/$name')
        ..writeAsBytesSync(ZipEncoder().encodeBytes(zip));
      try {
        await library.uploadFile(filePath: file.path, filename: name);
      } finally {
        await dir.delete(recursive: true);
      }
      return (await library.listFiles()).firstWhere((f) => f.filename == name);
    }

    Future<List<QueueItem>> added() async => [
      for (final i in await queue.fetch())
        if (!seededJobs.contains(i.id)) i,
    ];

    /// A Bambuddy's rule comes with its number (1.3.3). A server with no such
    /// number (a Printbuddy, which has none of it) is asked: a job for a model the
    /// file was not sliced for, and what it answers.
    Future<bool> serverGates() async {
      if (await contractHasBambuddyNumber()) return contractAtLeast(1, 3, 3);
      try {
        await queue.addFromLibraryFile(
          other.id,
          printerId: printerId,
          options: const QueueCreateOptions(manualStart: true),
        );
        for (final job in await added()) {
          await queue.delete(job.id);
        }
        return false;
      } on AppApiException catch (e) {
        return e.statusCode == 400;
      }
    }

    /// A refusal of the model, and no other 400.
    final refused = throwsA(
      isA<AppApiException>()
          .having((e) => e.statusCode, 'status', 400)
          .having((e) => e.detail, 'detail', contains('sliced for')),
    );

    setUpAll(() async {
      dio = await authenticatedDio();
      library = LibraryRepository(dio);
      queue = QueueRepository(dio);
      printerId = await createBrokerPrinter(
        dio,
        name: 'Contract model gate',
        serial: '00M09A000000384',
        model: model,
      );
      await dio.patch<dynamic>(
        Endpoints.printer(printerId),
        data: {'is_active': false},
      );
      seededJobs = {for (final i in await queue.fetch()) i.id};
      other = await upload('N1');
      family = await upload('C12');
      gated = await serverGates();
    });

    // The suite runs on one server: nothing of this file stays behind.
    tearDown(() async {
      for (final job in await added()) {
        await queue.delete(job.id);
      }
    });
    // The printer first: it is what the other files of the suite would see. The
    // files go by name, so one whose upload was never read back goes too.
    tearDownAll(() async {
      await dio.delete<dynamic>(Endpoints.printer(printerId));
      for (final file in await library.listFiles()) {
        if (file.filename.startsWith(prefix)) await library.deleteFile(file.id);
      }
    });

    test('the listing says what a file was sliced for, and the app judges it '
        'as the server does', () async {
      expect(other.slicedForModel, isNotNull);
      expect(family.slicedForModel, isNotNull);
      expect(isGcodeCompatible(other.slicedForModel, model), isFalse);
      expect(isGcodeCompatible(family.slicedForModel, model), isTrue);
    });

    test('a file of the printer\'s family goes to it, and the job says what it '
        'was sliced for', () async {
      await queue.addFromLibraryFile(
        family.id,
        printerId: printerId,
        options: const QueueCreateOptions(manualStart: true),
      );

      // The edit form and the watch judge printers by this field of the row.
      expect((await added()).single.slicedForModel, family.slicedForModel);
    });

    test('another model\'s file for a named printer', () async {
      Future<void> add() => queue.addFromLibraryFile(
        other.id,
        printerId: printerId,
        options: const QueueCreateOptions(manualStart: true),
      );

      if (gated) {
        await expectLater(add(), refused);
        expect(await added(), isEmpty);
      } else {
        await add();
        expect((await added()).single.printerId, printerId);
      }
    });

    test(
      'another model\'s file for "any X1C" is refused on every server',
      () async {
        await expectLater(
          queue.addFromLibraryFile(
            other.id,
            options: QueueCreateOptions(targetModel: model, manualStart: true),
          ),
          refused,
        );
      },
    );

    // The two writes that move an existing job: the start picker's and the edit
    // form's (one PATCH), and the bulk edit's.
    test('moving a waiting job onto the printer', () async {
      await queue.addFromLibraryFile(
        other.id,
        options: const QueueCreateOptions(manualStart: true),
      );
      final job = (await added()).single;

      if (gated) {
        await expectLater(queue.assignPrinter(job.id, printerId), refused);
        expect((await added()).single.printerId, isNull);
      } else {
        await queue.assignPrinter(job.id, printerId);
        expect((await added()).single.printerId, printerId);
      }
    });

    test(
      'a bulk move skips that job alone and counts it, with a 200',
      () async {
        for (final file in [other, family]) {
          await queue.addFromLibraryFile(
            file.id,
            options: const QueueCreateOptions(manualStart: true),
          );
        }
        final jobs = await added();

        final result = await queue.bulkUpdate([
          for (final job in jobs) job.id,
        ], QueueBulkChanges(printerId: printerId));

        expect((result.updated, result.skipped), gated ? (1, 1) : (2, 0));
        expect(
          {for (final job in await added()) job.libraryFileId: job.printerId},
          {other.id: gated ? null : printerId, family.id: printerId},
        );
      },
    );

    test('adding files to the queue leaves out the ones the printer cannot '
        'run', () async {
      final outcome = await library.addToQueue([
        other.id,
        family.id,
      ], printerId: printerId);

      expect(outcome.added, gated ? 1 : 2);
      expect(outcome.rejections, [if (gated) contains('sliced for')]);
      expect(
        {for (final job in await added()) job.libraryFileId},
        {if (!gated) other.id, family.id},
      );
    });

    // Nothing added is a 400 on that route, not an empty success.
    test('adding only such a file', () async {
      final add = library.addToQueue([other.id], printerId: printerId);

      if (gated) {
        await expectLater(add, refused);
        expect(await added(), isEmpty);
      } else {
        expect((await add).added, 1);
      }
    });
  });
}
