// A Klipper restart in `setUp` counts against each test's time.
@Timeout(Duration(minutes: 3))
library;

import 'dart:convert';
import 'dart:io';

import 'package:bambuddy_mobile/core/api/api_exceptions.dart';
import 'package:bambuddy_mobile/core/api/endpoints.dart';
import 'package:bambuddy_mobile/core/models/printer.dart';
import 'package:bambuddy_mobile/core/models/printer_file.dart';
import 'package:bambuddy_mobile/core/printers/printer_traits.dart';
import 'package:bambuddy_mobile/data/printer_files_repository.dart';
import 'package:bambuddy_mobile/data/printers_repository.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import 'contract_harness.dart';
import 'sent_writes.dart';

/// The printer's own storage on the stand-ins of `tool/contract_stack.sh up
/// printbuddy`: what the listing carries (`PrinterFile`), and whether the routes
/// agree with `PrinterTraits.canDownloadFiles` / `canDeleteFiles`. A Klipper
/// cannot delete (Printbuddy posts to a Moonraker route that does not exist), so
/// its test files stay on the stand-in; the names carry the time to not collide.
void main() {
  group('printbuddy printer files', skip: flavorSkipReason('printbuddy'), () {
    late Dio dio;
    late List<Printer> printers;
    final stamp = DateTime.now().millisecondsSinceEpoch;

    setUpAll(() async {
      dio = await authenticatedDio();
      // The server drops a connection after a bare 500, and the next request on
      // it is never read.
      dio.options.persistentConnection = false;
      final res = await dio.get<List<dynamic>>(Endpoints.printers);
      printers = [
        for (final row in res.data!.cast<Map<String, dynamic>>())
          Printer.fromJson(row),
      ];
    });

    for (final provider in ['klipper', 'octoprint']) {
      group(provider, () {
        late Printer printer;
        late PrinterTraits traits;
        final name = 'contract-$provider-$stamp.gcode';

        setUpAll(() {
          printer = printers.singleWhere((p) => p.provider.id == provider);
          traits = traitsOf(printer, null);
        });

        setUp(() async {
          if (provider == 'klipper') await recoverKlipper(dio, printer.id);
        });

        Future<PrinterFileListing> list(String path) async {
          final res = await dio.get<Map<String, dynamic>>(
            Endpoints.printerFiles(printer.id),
            queryParameters: {'path': path},
          );
          return PrinterFileListing.fromJson(res.data!);
        }

        late File phone;
        setUpAll(() {
          final dir = Directory.systemTemp.createTempSync('contract-upload');
          addTearDown(() => dir.deleteSync(recursive: true));
          phone = File('${dir.path}/$name')
            ..writeAsStringSync('G28\nM104 S0\n');
        });

        /// Through the app's own repository: the request it really builds.
        Future<UploadedPrinterFile> upload(
          String path, {
          UploadConflict? onConflict,
        }) => PrinterFilesRepository(dio).uploadFile(
          printer.id,
          directory: path,
          filePath: phone.path,
          filename: name,
          onConflict: onConflict,
        );

        test('an upload is listed, with a size and a date', () async {
          expect((await upload('/')).path, '/$name');

          final file = (await list(
            '/',
          )).files.singleWhere((f) => f.name == name);
          expect(file.isDirectory, isFalse);
          expect(file.size, greaterThan(0));
          expect(file.path, '/$name');
          // An OctoPrint's `mtime` is epoch seconds, a Klipper's is ISO text.
          expect(file.modifiedAt, isNotNull);
          expect(
            file.modifiedAt!.difference(DateTime.now()).inMinutes.abs(),
            lessThan(10),
          );
        });

        test('uploading it again is a 409 unless told what to do', () async {
          await expectLater(
            upload('/'),
            throwsA(
              isA<ApiException>().having((e) => e.statusCode, 'status', 409),
            ),
          );
          final copy = await upload('/', onConflict: UploadConflict.keepBoth);
          expect(copy.renamed, isTrue);
          expect(copy.path, isNot('/$name'));
        });

        test('a folder is made by uploading into it, and listed', () async {
          await upload('/sub-$stamp');

          final dir = (await list(
            '/',
          )).files.singleWhere((f) => f.name == 'sub-$stamp');
          expect(dir.isDirectory, isTrue);
          expect((await list('/sub-$stamp')).files.single.name, name);
        });

        test('a print is started as the recorded button sent it', () async {
          final writes = recordedWrites('start_print_from_storage');
          final sent = Stopwatch()..start();
          final answers = await replayWrites(dio, [
            (
              method: writes.single.method,
              path: Endpoints.printerFileStart(printer.id),
              body: writes.single.body,
              query: {'path': '/$name'},
            ),
          ]);
          if (provider == 'klipper' &&
              moonrakerTimedOut(answers.single.statusCode, sent.elapsed)) {
            // No answer to read: the job showing up is what proves the start.
            await pollUntil('the job to start', () async {
              final status = await PrintersRepository(
                dio,
              ).fetchStatus(printer.id);
              return (status?.gcodeFile ?? '').endsWith(name) ? true : null;
            }, within: const Duration(seconds: 40));
          } else {
            expect(
              answers.single.statusCode,
              traits.canStartFromStorage ? 200 : 400,
              reason: '${answers.single.data}',
            );
            expect(answers.single.data, containsPair('status', 'started'));
          }
          // Best effort: sent before the server's poll sees the job, the stop
          // does nothing, so the print file frees the printer itself.
          addTearDown(
            () => dio.post<Object>(
              '${Endpoints.printer(printer.id)}/print/stop',
              options: Options(validateStatus: (_) => true),
            ),
          );
        });

        test('a file of another kind is refused', () async {
          final res = await dio.post<Object>(
            '${Endpoints.printerFiles(printer.id)}/upload',
            data: FormData.fromMap({
              'file': MultipartFile.fromBytes([1], filename: 'notes.txt'),
            }),
            options: Options(validateStatus: (_) => true),
          );
          expect(res.statusCode, 400);
        });

        test('download agrees with the trait', () async {
          final res = await dio.get<List<int>>(
            Endpoints.printerFileDownload(printer.id),
            queryParameters: {'path': '/$name'},
            options: Options(
              responseType: ResponseType.bytes,
              validateStatus: (_) => true,
            ),
          );
          expect(res.statusCode, traits.canDownloadFiles ? 200 : 404);
          if (traits.canDownloadFiles) {
            expect(utf8.decode(res.data!), contains('G28'));
          }
        });

        test('delete agrees with the trait', () async {
          final res = await dio.delete<Object>(
            Endpoints.printerFileDelete(printer.id),
            queryParameters: {'path': '/$name'},
            options: Options(validateStatus: (_) => true),
          );
          if (traits.canDeleteFiles) {
            expect(res.statusCode, 200);
          } else {
            expect(
              res.statusCode,
              greaterThanOrEqualTo(400),
              reason: 'delete is withheld, so the route must not take it',
            );
          }
        });
      });
    }
  });
}
