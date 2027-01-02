import 'dart:io';

import 'package:bambuddy_mobile/core/api/api_exceptions.dart';
import 'package:bambuddy_mobile/core/api/server_version_service.dart';
import 'package:bambuddy_mobile/core/models/printer_file.dart';
import 'package:bambuddy_mobile/data/printer_files_repository.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http_mock_adapter/http_mock_adapter.dart';

import '../helpers.dart';

void main() {
  late Dio dio;
  late DioAdapter adapter;
  late PrinterFilesRepository repo;
  late RequestLog sent;
  late Directory scratch;

  setUp(() {
    scratch = Directory.systemTemp.createTempSync('printer-files-test');
    addTearDown(() => scratch.deleteSync(recursive: true));
    dio = Dio(
      BaseOptions(
        baseUrl: 'http://s.local:8000',
        receiveTimeout: const Duration(seconds: 15),
        sendTimeout: const Duration(seconds: 15),
      ),
    );
    sent = captureRequests(dio);
    adapter = mockServer(dio);
    repo = PrinterFilesRepository(dio);
  });

  group('listFiles', () {
    void replyWith(Map<String, dynamic> body) => adapter.onGet(
      '/api/v1/printers/1/files',
      (s) => s.reply(200, body),
      queryParameters: {'path': '/'},
    );

    test('parses entries and reports the printer as reachable', () async {
      replyWith(const {
        'path': '/',
        'files': [
          {'name': 'model', 'path': '/model', 'is_directory': true, 'size': 0},
          {'name': 'a.3mf', 'path': '/a.3mf', 'size': 1024},
        ],
      });

      final listing = await repo.listFiles(1, '/');

      expect(listing.files, hasLength(2));
      expect(listing.files.first.isDirectory, isTrue);
      expect(listing.files.last.size, 1024);
      expect(listing.printerUnavailable, isFalse);
    });

    test(
      'an empty listing with the warning means the printer did not answer',
      () async {
        replyWith(const {
          'path': '/',
          'files': [],
          'warnings': ['printer_unavailable'],
        });

        final listing = await repo.listFiles(1, '/');

        expect(listing.files, isEmpty);
        expect(listing.printerUnavailable, isTrue);
      },
    );

    test(
      'a server that sends no warnings keeps reading as an empty folder',
      () async {
        replyWith(const {'path': '/', 'files': []});

        final listing = await repo.listFiles(1, '/');

        expect(listing.files, isEmpty);
        expect(listing.printerUnavailable, isFalse);
      },
    );

    test('an unrelated warning is not the unavailable one', () async {
      replyWith(const {
        'path': '/',
        'files': [],
        'warnings': ['something_else'],
      });

      expect((await repo.listFiles(1, '/')).printerUnavailable, isFalse);
    });

    test('a body without a files key degrades to an empty listing', () async {
      replyWith(const {});

      final listing = await repo.listFiles(1, '/');

      expect(listing.files, isEmpty);
      expect(listing.printerUnavailable, isFalse);
    });
  });

  group('downloads', () {
    test(
      'a single file lands on disk, never in memory, and cannot time out',
      () async {
        adapter.onGet(
          '/api/v1/printers/1/files/download',
          (s) => s.reply(200, 'model bytes'),
          queryParameters: {'path': '/a.3mf'},
        );
        final target = '${scratch.path}/a.3mf';

        await repo.downloadFileTo(1, '/a.3mf', target);

        // The adapter serves the reply JSON-encoded, so the quotes are the
        // mock's, not the route's: what matters is that the body reached the file.
        expect(File(target).readAsStringSync(), contains('model bytes'));
        expect(sent.requests.single.receiveTimeout, Duration.zero);
        expect(sent.requests.single.responseType, ResponseType.stream);
      },
    );

    test(
      'the ZIP is asked for with a POST and the body stays {paths}',
      () async {
        adapter.onPost(
          '/api/v1/printers/1/files/download-zip',
          (s) => s.reply(200, 'zip bytes'),
          data: {
            'paths': ['/a.3mf', '/b.3mf'],
          },
        );
        final target = '${scratch.path}/files.zip';

        await repo.downloadZipTo(1, const ['/a.3mf', '/b.3mf'], target);

        expect(File(target).readAsStringSync(), contains('zip bytes'));
        expect(sent.requests.single.method, 'POST');
        expect(sent.requests.single.data, {
          'paths': ['/a.3mf', '/b.3mf'],
        });
        expect(sent.requests.single.receiveTimeout, Duration.zero);
      },
    );

    test('progress is reported as it arrives', () async {
      adapter.onGet(
        '/api/v1/printers/1/files/download',
        (s) => s.reply(200, 'model bytes'),
        queryParameters: {'path': '/a.3mf'},
      );
      final seen = <int>[];

      await repo.downloadFileTo(
        1,
        '/a.3mf',
        '${scratch.path}/a.3mf',
        onProgress: (received, _) => seen.add(received),
      );

      expect(seen, isNotEmpty);
    });

    test(
      'the refusals the file manager words itself keep their status',
      () async {
        for (final status in const [413, 504, 507]) {
          adapter.onGet(
            '/api/v1/printers/1/files/download',
            (s) => s.reply(status, {'detail': 'no'}),
            queryParameters: {'path': '/big.3mf'},
          );

          await expectLater(
            repo.downloadFileTo(1, '/big.3mf', '${scratch.path}/big.3mf'),
            throwsA(
              isA<ApiException>().having(
                (e) => e.statusCode,
                'statusCode',
                status,
              ),
            ),
          );
        }
      },
    );
  });

  group('download jobs', () {
    test(
      'start sends the selection, its sizes and how to present it',
      () async {
        adapter.onPost(
          '/api/v1/printers/1/files/download-job',
          (s) => s.reply(200, const {
            'job_id': 'job-1',
            'printer_id': 1,
            'state': 'queued',
            'requested': 2,
            'filename': 'X1-files.zip',
          }),
          data: Matchers.any,
        );

        final job = await repo.startDownloadJob(
          1,
          paths: const ['/a.3mf', '/b.3mf'],
          sizes: const {'/a.3mf': 10, '/b.3mf': 20},
          filename: 'X1-files.zip',
        );

        expect(job?.jobId, 'job-1');
        expect(sent.requests.single.data, {
          'paths': ['/a.3mf', '/b.3mf'],
          'sizes': {'/a.3mf': 10, '/b.3mf': 20},
          'filename': 'X1-files.zip',
          'as_zip': true,
        });
      },
    );

    test('an incomplete map of sizes is left out entirely', () async {
      // The schema wants one per path or none at all.
      adapter.onPost(
        '/api/v1/printers/1/files/download-job',
        (s) => s.reply(200, const {'job_id': 'job-1', 'state': 'queued'}),
        data: Matchers.any,
      );

      await repo.startDownloadJob(
        1,
        paths: const ['/a.3mf', '/b.3mf'],
        sizes: const {},
        filename: 'X1-files.zip',
      );

      expect(sent.requests.single.data, isNot(contains('sizes')));
    });

    test(
      'one size the listing could not read disqualifies the whole set',
      () async {
        // A `0` is a size the FTP listing failed to parse, not an empty file.
        // Sending it would pass the server's free-space check on a lie and the
        // transfer would fail halfway through instead — so the complete-looking
        // map goes in the bin with the partial one. The rule lives in the
        // repository because it is about what this route may be told, not about
        // whichever screen is asking.
        adapter.onPost(
          '/api/v1/printers/1/files/download-job',
          (s) => s.reply(200, const {'job_id': 'job-1', 'state': 'queued'}),
          data: Matchers.any,
        );

        await repo.startDownloadJob(
          1,
          paths: const ['/a.3mf', '/b.3mf'],
          sizes: const {'/a.3mf': 4096, '/b.3mf': 0},
          filename: 'X1-files.zip',
        );

        expect(sent.requests.single.data, isNot(contains('sizes')));
      },
    );

    test('a server without the route answers null, and says so once', () async {
      // Against a version that claims the route, so the latch is what the
      // second assertion measures: with no version service `supported` is
      // false from the start and the 404 would prove nothing.
      adapter.onGet(
        '/api/v1/updates/version',
        (s) => s.reply(200, {'version': '1.2.6b1', 'repo': 'maziggy/bambuddy'}),
      );
      adapter.onPost(
        '/api/v1/printers/1/files/download-job',
        (s) => s.reply(404, {'detail': 'Not Found'}),
        data: Matchers.any,
      );
      final versioned = PrinterFilesRepository(dio, ServerVersionService(dio));
      expect(await versioned.supportsDownloadJobs(), isTrue);

      final job = await versioned.startDownloadJob(
        1,
        paths: const ['/a.3mf'],
        sizes: const {},
        filename: 'a.3mf',
        asZip: false,
      );

      expect(job, isNull);
      // Latched, so the next download goes straight down the legacy path
      // instead of paying for the same 404 again. This route keeps
      // `treat404AsAbsent` for exactly that — see the call site.
      expect(await versioned.supportsDownloadJobs(), isFalse);
    });

    test('a refusal is not the route being absent', () async {
      adapter.onPost(
        '/api/v1/printers/1/files/download-job',
        (s) => s.reply(403, {'detail': 'nope'}),
        data: Matchers.any,
      );

      // A 403 goes out as the app's refusal type, the same as everywhere else,
      // rather than being recorded as the route not existing.
      await expectLater(
        repo.startDownloadJob(
          1,
          paths: const ['/a.3mf'],
          sizes: const {},
          filename: 'a.3mf',
        ),
        throwsA(
          isA<AuthException>().having(
            (e) => e.code,
            'code',
            AppErrorCode.forbidden,
          ),
        ),
      );
      expect(await repo.supportsDownloadJobs(), isFalse);
    });

    test('polling a job the server no longer holds answers null', () async {
      adapter.onGet(
        '/api/v1/printers/1/files/download-jobs/gone',
        (s) => s.reply(404, {'detail': 'Printer download job not found'}),
      );

      expect(await repo.downloadJob(1, 'gone'), isNull);
    });

    test('a vanished job says nothing about the route family', () async {
      // The two 404s mean different things: one is "no such job", the other
      // "no such route", and recording the first as the second would send the
      // next download down the legacy path over an expired staging folder.
      adapter.onPost(
        '/api/v1/printers/1/files/download-job',
        (s) => s.reply(200, const {'job_id': 'job-1', 'state': 'preparing'}),
        data: Matchers.any,
      );
      adapter.onGet(
        '/api/v1/printers/1/files/download-jobs/job-1',
        (s) => s.reply(404, {'detail': 'Printer download job not found'}),
      );

      await repo.startDownloadJob(
        1,
        paths: const ['/a.3mf'],
        sizes: const {},
        filename: 'a.3mf',
      );
      await repo.downloadJob(1, 'job-1');

      expect(await repo.supportsDownloadJobs(), isTrue);
    });

    test(
      'cancelling something already gone is the state that was asked for',
      () async {
        adapter.onDelete(
          '/api/v1/printers/1/files/download-jobs/job-1',
          (s) => s.reply(404, {'detail': 'Printer download job not found'}),
        );

        await expectLater(repo.cancelDownloadJob(1, 'job-1'), completes);
      },
    );

    test(
      'the prepared bundle is fetched by its token, without a deadline',
      () async {
        adapter.onGet(
          '/api/v1/printers/1/files/dl/tok%2F1/X1%20files.zip',
          (s) => s.reply(200, 'zip bytes'),
        );
        final target = '${scratch.path}/files.zip';

        await repo.downloadPreparedTo(
          1,
          token: 'tok/1',
          filename: 'X1 files.zip',
          savePath: target,
        );

        expect(File(target).readAsStringSync(), contains('zip bytes'));
        // Both are user data in a URL path: a token with a slash in it must not
        // address a different route, and a space must not break the request.
        expect(sent.requests.single.path, contains('tok%2F1'));
        expect(sent.requests.single.path, contains('X1%20files.zip'));
        expect(sent.requests.single.receiveTimeout, Duration.zero);
      },
    );

    test('nothing seen and no version known keeps the legacy path', () async {
      // `whenUnknown: false`: the fallback downloads the same bytes, so the
      // cost of guessing wrong is the progress bar, not the file.
      expect(await repo.supportsDownloadJobs(), isFalse);
    });
  });

  group('uploadFile', () {
    late File local;

    setUp(() {
      local = File('${scratch.path}/part.gcode')..writeAsStringSync('G28\n');
    });

    void accept(Map<String, dynamic> query, {Map<String, dynamic>? answer}) =>
        adapter.onPost(
          '/api/v1/printers/1/files/upload',
          (s) => s.reply(
            200,
            answer ?? {'status': 'uploaded', 'path': '/part.gcode'},
          ),
          data: Matchers.any,
          queryParameters: query,
        );

    test(
      'sends the file into the folder, with no conflict rule asked',
      () async {
        accept({'path': '/'});

        final result = await repo.uploadFile(
          1,
          directory: '/',
          filePath: local.path,
          filename: 'part.gcode',
        );

        expect(result.path, '/part.gcode');
        expect(result.renamed, isFalse);
        final request = sent.last;
        expect(request.queryParameters, {'path': '/'});
        final form = request.data as FormData;
        expect(form.files.single.key, 'file');
        expect(form.files.single.value.filename, 'part.gcode');
      },
    );

    test(
      'says what to do with a name that is there, and what came of it',
      () async {
        accept(
          {'path': '/sub', 'conflict_strategy': 'rename'},
          answer: {
            'status': 'uploaded',
            'path': '/sub/part(1).gcode',
            'renamed': true,
          },
        );

        final result = await repo.uploadFile(
          1,
          directory: '/sub',
          filePath: local.path,
          filename: 'part.gcode',
          onConflict: UploadConflict.keepBoth,
        );

        expect(result.path, '/sub/part(1).gcode');
        expect(result.renamed, isTrue);
      },
    );

    test('replace is the server\'s delete_replace', () async {
      accept({'path': '/', 'conflict_strategy': 'delete_replace'});

      await repo.uploadFile(
        1,
        directory: '/',
        filePath: local.path,
        filename: 'part.gcode',
        onConflict: UploadConflict.replace,
      );

      expect(sent.last.queryParameters['conflict_strategy'], 'delete_replace');
    });

    test('a name that is there is a 409 the caller can read', () async {
      adapter.onPost(
        '/api/v1/printers/1/files/upload',
        (s) => s.reply(409, {'detail': 'File already exists'}),
        data: Matchers.any,
        queryParameters: {'path': '/'},
      );

      await expectLater(
        repo.uploadFile(
          1,
          directory: '/',
          filePath: local.path,
          filename: 'part.gcode',
        ),
        throwsA(isA<ApiException>().having((e) => e.statusCode, 'status', 409)),
      );
    });
  });

  group('startPrint', () {
    test('posts the path of a file on the printer', () async {
      adapter.onPost(
        '/api/v1/printers/1/files/start',
        (s) => s.reply(200, {'status': 'started', 'path': '/a b.gcode'}),
        queryParameters: {'path': '/a b.gcode'},
      );

      await repo.startPrint(1, '/a b.gcode');

      expect(sent.last.method, 'POST');
      expect(sent.last.queryParameters, {'path': '/a b.gcode'});
    });

    test('a refusal is an exception, not a silent success', () async {
      adapter.onPost(
        '/api/v1/printers/1/files/start',
        (s) => s.reply(400, {'detail': 'Failed to start print'}),
        queryParameters: {'path': '/a.gcode'},
      );

      await expectLater(
        repo.startPrint(1, '/a.gcode'),
        throwsA(isA<ApiException>()),
      );
    });
  });

  group('the upload gate', () {
    void listing(Map<String, dynamic> body) => adapter.onGet(
      '/api/v1/printers/1/files',
      (s) => s.reply(200, body),
      queryParameters: {'path': '/'},
    );

    test(
      'a listing that carries the extensions says the server has it',
      () async {
        listing({
          'path': '/',
          'files': [],
          'supported_print_extensions': ['.gcode'],
        });
        await repo.listFiles(1, '/');
        expect(repo.uploadCapability.observedAnswer, isTrue);
      },
    );

    test('a listing without them says it has not (a Bambuddy)', () async {
      listing({'path': '/', 'files': []});
      await repo.listFiles(1, '/');
      expect(repo.uploadCapability.observedAnswer, isFalse);
    });
  });
}
