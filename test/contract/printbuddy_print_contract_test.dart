import 'dart:io';

import 'package:bambuddy_mobile/core/api/api_exceptions.dart';
import 'package:bambuddy_mobile/core/api/endpoints.dart';
import 'package:bambuddy_mobile/core/models/printer.dart';
import 'package:bambuddy_mobile/core/models/printer_file.dart';
import 'package:bambuddy_mobile/core/models/printer_status.dart';
import 'package:bambuddy_mobile/data/printer_files_repository.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import 'contract_harness.dart';

/// A print in progress on the Klipper and the OctoPrint stand-ins of
/// `tool/contract_stack.sh up printbuddy`: what the status says while it runs
/// (`test/fixtures/printbuddy/status_*_printing.json` were captured from it) and
/// what pause, resume and stop do. The stand-ins report no layers and no time
/// left, so the app must not draw `0/0`; and a state lags a command by one poll.
/// A stand-in can take a minute to finish the job an earlier file left on it.
/// Longer than the waits of the longest test added up (a restart, then 100 + 60 s and seven of 40 s).
const _slowStandIn = Timeout(Duration(minutes: 12));

void main() {
  group('printbuddy print in progress', skip: flavorSkipReason('printbuddy'), () {
    late Dio dio;
    late List<Printer> printers;
    late File longJob;

    setUpAll(() async {
      dio = await authenticatedDio();
      // A refused start is a bare 500, after which the server drops the
      // connection (see printbuddy_controls_contract_test.dart).
      dio.options.persistentConnection = false;
      final res = await dio.get<List<dynamic>>(Endpoints.printers);
      printers = [
        for (final row in res.data!.cast<Map<String, dynamic>>())
          Printer.fromJson(row),
      ];
      // Dwell commands, 600 s of them: a job that runs out by itself while a
      // stop that did nothing is being watched would read as stopped.
      final dir = Directory.systemTemp.createTempSync('contract-print');
      addTearDown(() => dir.deleteSync(recursive: true));
      longJob =
          File(
            '${dir.path}/contract-print-${DateTime.now().millisecondsSinceEpoch}.gcode',
          )..writeAsStringSync(
            '${['; long print', for (var i = 0; i < 1200; i++) 'G4 P500'].join('\n')}\n',
          );
    });

    for (final provider in ['klipper', 'octoprint']) {
      group(provider, () {
        late Printer printer;
        late String name;

        setUpAll(() {
          printer = printers.singleWhere((p) => p.provider.id == provider);
          name = longJob.uri.pathSegments.last;
        });

        setUp(() async {
          if (provider == 'klipper') await recoverKlipper(dio, printer.id);
        });

        Future<PrinterStatus> status() async {
          final res = await dio.get<Map<String, dynamic>>(
            '${Endpoints.printer(printer.id)}/status',
          );
          return PrinterStatus.fromJson(res.data!);
        }

        /// Polls until [done] holds or 40 s pass: a command shows in the next poll.
        Future<PrinterStatus> until(bool Function(PrinterStatus s) done) async {
          final deadline = DateTime.now().add(const Duration(seconds: 40));
          var last = await status();
          while (!done(last) && DateTime.now().isBefore(deadline)) {
            await Future<void>.delayed(const Duration(milliseconds: 500));
            last = await status();
          }
          return last;
        }

        /// Sends a print command and returns the status once [done] holds, or the
        /// last one polled after a 200 (the caller asserts it). After a
        /// [moonrakerTimedOut] it watches for the effect, then asks again.
        Future<PrinterStatus> command(
          String path,
          bool Function(PrinterStatus s) done,
        ) async {
          for (var attempt = 1; ; attempt++) {
            final sent = Stopwatch()..start();
            final res = await dio.post<Object>(
              '${Endpoints.printer(printer.id)}/print/$path',
              options: Options(validateStatus: (_) => true),
            );
            if (provider != 'klipper' ||
                !moonrakerTimedOut(res.statusCode, sent.elapsed)) {
              expect(res.statusCode, 200, reason: path);
            }
            final last = await until(done);
            if (res.statusCode == 200 || done(last)) return last;
            if (attempt == 3) {
              fail(
                '$path: three 500s and no effect, ${res.data}, state ${last.state}',
              );
            }
          }
        }

        /// Waits until the printer has read as free for longer than one poll,
        /// stopping whatever shows up. Printbuddy polls both stand-ins every 5 s
        /// (`printbuddy/services/printer_manager.py::DEFAULT_HTTP_POLL_INTERVAL_SECONDS`)
        /// and until
        /// then answers a stop with 200 without sending it, so the job the files
        /// test started a moment ago reads as no job and runs on.
        Future<void> freePrinter() async {
          final deadline = DateTime.now().add(const Duration(seconds: 100));
          DateTime? freeSince;
          while (DateTime.now().isBefore(deadline)) {
            if ((await status()).isPrinting) {
              await dio.post<Object>(
                '${Endpoints.printer(printer.id)}/print/stop',
                options: Options(validateStatus: (_) => true),
              );
              freeSince = null;
            } else {
              freeSince ??= DateTime.now();
              if (DateTime.now().difference(freeSince) >=
                  const Duration(seconds: 10)) {
                return;
              }
            }
            await Future<void>.delayed(const Duration(seconds: 1));
          }
          fail('$provider never came free');
        }

        Future<void> startJob() async {
          await freePrinter();
          await PrinterFilesRepository(dio).uploadFile(
            printer.id,
            directory: '/',
            filePath: longJob.path,
            filename: name,
            // Still there when a second start uploads it.
            onConflict: UploadConflict.replace,
          );
          // A state shows a poll late, so a start can still be refused (a bare
          // 500) for a moment: ask again for up to 60 s.
          final deadline = DateTime.now().add(const Duration(seconds: 60));
          for (;;) {
            try {
              await PrinterFilesRepository(
                dio,
              ).startPrint(printer.id, '/$name');
              break;
            } on AppApiException {
              // Started all the same: a slow Klipper, see [moonrakerTimedOut].
              final s = await status();
              if (s.isPrinting && (s.gcodeFile ?? '').endsWith(name)) break;
              if (DateTime.now().isAfter(deadline)) rethrow;
              await Future<void>.delayed(const Duration(seconds: 1));
            }
          }
        }

        /// Starts this file's job unless it is the one running: a restart of the
        /// stand-in loses it, and a paused or a foreign job proves nothing.
        Future<void> ensureJob() async {
          final now = await status();
          if (now.state == 'RUNNING' && (now.gcodeFile ?? '').endsWith(name)) {
            return;
          }
          await startJob();
          expect((await until((s) => s.state == 'RUNNING')).state, 'RUNNING');
        }

        test(
          "a job started from the printer's storage runs, with no layers",
          () async {
            await startJob();

            final s = await until((s) => s.isPrinting && (s.progress ?? 0) > 0);
            expect(s.state, 'RUNNING');
            expect(s.isPrinting, isTrue);
            expect(s.gcodeFile, endsWith(name));
            expect(s.progress, greaterThan(0));
            expect(
              s.reportsLayers,
              isFalse,
              reason: 'the stand-ins report 0/0',
            );
            expect(s.remainingTime ?? 0, 0);
          },
          timeout: _slowStandIn,
        );

        test('pause and resume show in the state', () async {
          await ensureJob();
          final paused = await command('pause', (s) => s.state == 'PAUSE');
          expect(paused.state, 'PAUSE');
          final resumed = await command('resume', (s) => s.state == 'RUNNING');
          expect(resumed.state, 'RUNNING');
        }, timeout: _slowStandIn);

        test('stop ends it', () async {
          await ensureJob();
          // An offline printer reads as not printing too.
          final s = await command(
            'stop',
            (s) => (s.connected ?? false) && !s.isPrinting,
          );
          expect(s.connected, isTrue);
          expect(s.isPrinting, isFalse);
        }, timeout: _slowStandIn);
      });
    }
  });
}
