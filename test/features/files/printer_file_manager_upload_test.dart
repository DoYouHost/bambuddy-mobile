import 'dart:async';

import 'package:bambuddy_mobile/core/api/api_exceptions.dart';
import 'package:bambuddy_mobile/core/models/printer.dart';
import 'package:bambuddy_mobile/core/models/printer_file.dart';
import 'package:bambuddy_mobile/core/printers/printer_traits.dart';
import 'package:bambuddy_mobile/core/theme/dash_theme.dart';
import 'package:bambuddy_mobile/data/printer_files_repository.dart';
import 'package:bambuddy_mobile/features/dashboard/controls_providers.dart';
import 'package:bambuddy_mobile/features/files/printer_file_manager_screen.dart';
import 'package:bambuddy_mobile/providers.dart';
import 'package:dio/dio.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../contract/sent_writes.dart';
import '../../helpers.dart';
import '../../helpers/fake_file_picker.dart';

/// A listing whose server may or may not speak Printbuddy (the key it carries is
/// what the app reads), and the writes the screen makes, recorded.
class _Repo extends PrinterFilesRepository {
  _Repo({this.printbuddy = true}) : super(Dio());

  final bool printbuddy;
  final uploads = <({String dir, String name, UploadConflict? conflict})>[];
  final starts = <String>[];

  /// What each upload attempt answers, in turn; an empty queue succeeds.
  final answers = <Object>[];

  /// Holds the next start / the next listing until completed.
  Completer<void>? uploadGate;
  Completer<void>? startGate;
  Completer<void>? listGate;
  int listings = 0;

  @override
  Future<PrinterFileListing> listFiles(int printerId, String path) async {
    listings++;
    if (listings > 1) await listGate?.future;
    uploadCapability.observe(present: printbuddy);
    return const PrinterFileListing(
      files: [
        PrinterFile(
          name: 'calibration',
          path: '/calibration',
          isDirectory: true,
          size: 0,
        ),
        PrinterFile(
          name: 'part.gcode',
          path: '/part.gcode',
          isDirectory: false,
          size: 29,
        ),
        PrinterFile(
          name: 'notes.txt',
          path: '/notes.txt',
          isDirectory: false,
          size: 3,
        ),
      ],
    );
  }

  @override
  Future<PrinterStorage> fetchStorage(int printerId) async =>
      const PrinterStorage();

  @override
  Future<UploadedPrinterFile> uploadFile(
    int printerId, {
    required String directory,
    required String filePath,
    required String filename,
    UploadConflict? onConflict,
    void Function(double? progress)? onProgress,
  }) async {
    uploads.add((dir: directory, name: filename, conflict: onConflict));
    final gate = uploadGate;
    uploadGate = null;
    await gate?.future;
    if (answers.isNotEmpty) {
      final next = answers.removeAt(0);
      if (next is Exception) throw next;
    }
    return UploadedPrinterFile(
      path: '$directory/$filename',
      renamed: onConflict == UploadConflict.keepBoth,
    );
  }

  @override
  Future<void> startPrint(int printerId, String path) async {
    starts.add(path);
    await startGate?.future;
    if (answers.isNotEmpty) {
      final next = answers.removeAt(0);
      if (next is Exception) throw next;
    }
  }
}

const _exists = ApiException(AppErrorCode.badResponse, statusCode: 409);

/// The file manager of a printer whose server takes uploads and prints from
/// storage (Printbuddy): Upload in the app bar, Print beside Download and Delete
/// for one printable file.
void main() {
  late _Repo repo;
  late FakeFilePicker picker;

  setUp(() {
    repo = _Repo();
    picker = FakeFilePicker();
    FilePicker.platform = picker;
  });

  Future<void> open(
    WidgetTester tester, {
    String? provider,
    double scale = 1,
    bool controlRefused = false,
    PrinterFilesRepository? with_,
  }) async {
    if (with_ is _Repo) repo = with_;
    await pumpPhone(
      tester,
      PrinterFileManagerScreen(
        printerId: 1,
        printerName: 'Voron',
        traits: provider == null
            ? null
            : traitsOf(
                Printer.fromJson({'id': 1, 'name': 'P', 'provider': provider}),
                null,
              ),
      ),
      overrides: [
        fakeServerProfileOverride(),
        ...inertPrinterCardOverrides,
        printerFilesRepositoryProvider.overrideWithValue(with_ ?? repo),
        if (controlRefused)
          controlRefusedProvider(
            ControlPermission.control,
          ).overrideWithValue(true),
      ],
      builder: textScaled(scale),
    );
    await tester.pumpAndSettle();
  }

  PlatformFile pick(String name) =>
      PlatformFile(name: name, size: 5, path: '/phone/$name');

  Future<void> select(WidgetTester tester, String name) async {
    await tester.tap(find.text(name));
    await tester.pumpAndSettle();
  }

  group('Upload', () {
    testWidgets('is in the app bar of a server that has it', (tester) async {
      await open(tester);
      expect(byLogId('printer_files.upload'), findsOneWidget);
    });

    testWidgets('is not there on a server that does not (a Bambuddy)', (
      tester,
    ) async {
      await open(tester, with_: _Repo(printbuddy: false));
      expect(byLogId('printer_files.upload'), findsNothing);
    });

    for (final provider in ['elegoo_sdcp', 'prusaconnect']) {
      testWidgets('is not offered for a $provider', (tester) async {
        await open(tester, provider: provider);
        expect(byLogId('printer_files.upload'), findsNothing);
      });
    }

    testWidgets('sends the chosen file into the folder being browsed', (
      tester,
    ) async {
      picker.answer = pick('cube.gcode');
      await open(tester);
      await tester.tap(byLogId('printer_files.upload'));
      await tester.pumpAndSettle();

      expect(repo.uploads.single.name, 'cube.gcode');
      expect(repo.uploads.single.dir, '/');
      expect(repo.uploads.single.conflict, isNull);
      expect(find.text(pl.pfmUploaded('cube.gcode')), findsOneWidget);
    });

    testWidgets('backing out of the picker sends nothing and says nothing', (
      tester,
    ) async {
      picker.answer = null;
      await open(tester);
      await tester.tap(byLogId('printer_files.upload'));
      await tester.pumpAndSettle();

      expect(repo.uploads, isEmpty);
      expect(find.byType(SnackBar), findsNothing);
    });

    testWidgets('a file the server would refuse is not sent', (tester) async {
      picker.answer = pick('photo.png');
      await open(tester);
      await tester.tap(byLogId('printer_files.upload'));
      await tester.pumpAndSettle();

      expect(repo.uploads, isEmpty);
      expect(find.text(pl.pfmUploadUnsupported), findsOneWidget);
    });

    testWidgets('a picker that fails says so', (tester) async {
      picker.fails = true;
      await open(tester);
      await tester.tap(byLogId('printer_files.upload'));
      await tester.pumpAndSettle();

      expect(repo.uploads, isEmpty);
      expect(find.text(pl.filePickerFailed), findsOneWidget);
    });

    testWidgets('a name that is there asks, and Keep both sends it again', (
      tester,
    ) async {
      picker.answer = pick('part.gcode');
      repo.answers.add(_exists);
      await open(tester);
      await tester.tap(byLogId('printer_files.upload'));
      await tester.pumpAndSettle();

      expect(find.text(pl.pfmUploadExistsTitle), findsOneWidget);
      await tester.tap(byLogId('printer_files_upload_conflict.keep_both'));
      await tester.pumpAndSettle();

      expect(repo.uploads.map((u) => u.conflict), [
        null,
        UploadConflict.keepBoth,
      ]);
      expect(find.text(pl.pfmUploaded('part.gcode')), findsOneWidget);
    });

    testWidgets('Replace is offered where the provider can delete', (
      tester,
    ) async {
      picker.answer = pick('part.gcode');
      repo.answers.add(_exists);
      await open(tester, provider: 'octoprint');
      await tester.tap(byLogId('printer_files.upload'));
      await tester.pumpAndSettle();
      await tester.tap(byLogId('printer_files_upload_conflict.replace'));
      await tester.pumpAndSettle();

      expect(repo.uploads.last.conflict, UploadConflict.replace);
    });

    testWidgets('Replace is not offered on a Klipper, which cannot delete', (
      tester,
    ) async {
      picker.answer = pick('part.gcode');
      repo.answers.add(_exists);
      await open(tester, provider: 'klipper');
      await tester.tap(byLogId('printer_files.upload'));
      await tester.pumpAndSettle();

      expect(byLogId('printer_files_upload_conflict.replace'), findsNothing);
      expect(
        byLogId('printer_files_upload_conflict.keep_both'),
        findsOneWidget,
      );
    });

    for (final scale in [1.0, 1.5, 2.0]) {
      testWidgets('the question and both answers fit at text $scale', (
        tester,
      ) async {
        picker.answer = pick('part.gcode');
        repo.answers.add(_exists);
        await open(tester, provider: 'octoprint', scale: scale);
        await tester.tap(byLogId('printer_files.upload'));
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(find.text(pl.pfmKeepBothDesc), findsOneWidget);
        expect(find.text(pl.pfmReplaceDesc), findsOneWidget);
        for (final answer in ['keep_both', 'replace', 'cancel']) {
          final size = tester.getSize(
            byLogId('printer_files_upload_conflict.$answer'),
          );
          expect(size.height, greaterThanOrEqualTo(48), reason: answer);
        }
      });
    }

    testWidgets('Cancel on the question sends nothing more', (tester) async {
      picker.answer = pick('part.gcode');
      repo.answers.add(_exists);
      await open(tester);
      await tester.tap(byLogId('printer_files.upload'));
      await tester.pumpAndSettle();
      await tester.tap(byLogId('printer_files_upload_conflict.cancel'));
      await tester.pumpAndSettle();

      expect(repo.uploads, hasLength(1));
      expect(find.byType(SnackBar), findsNothing);
    });

    testWidgets('a refusal is told, and the button works again', (
      tester,
    ) async {
      picker.answer = pick('cube.gcode');
      repo.answers.add(
        const ApiException(AppErrorCode.badResponse, statusCode: 502),
      );
      await open(tester);
      await tester.tap(byLogId('printer_files.upload'));
      await tester.pumpAndSettle();
      expect(find.byType(SnackBar), findsOneWidget);

      await tester.tap(byLogId('printer_files.upload'));
      await tester.pumpAndSettle();
      expect(repo.uploads, hasLength(2));
    });
  });

  group('Upload while the user keeps browsing', () {
    testWidgets('a retry after a 409 goes where the upload was started', (
      tester,
    ) async {
      picker.answer = pick('part.gcode');
      final held = Completer<void>();
      repo.answers.add(_exists);
      await open(tester);
      // Held on the first attempt, so the user can walk away from the folder.
      repo.uploadGate = held;
      await tester.tap(byLogId('printer_files.upload'));
      await tester.pump(const Duration(milliseconds: 100));
      await tester.tap(find.text('calibration'));
      await tester.pump(const Duration(milliseconds: 100));
      held.complete();
      await tester.pumpAndSettle();

      await tester.tap(byLogId('printer_files_upload_conflict.replace'));
      await tester.pumpAndSettle();

      expect(repo.uploads.map((u) => u.dir), ['/', '/']);
      expect(repo.uploads.last.conflict, UploadConflict.replace);
    });

    testWidgets('a second tap while the picker is open opens no second one', (
      tester,
    ) async {
      picker.gate = Completer<void>();
      picker.answer = pick('cube.gcode');
      await open(tester);
      await tester.tap(byLogId('printer_files.upload'));
      await tester.pump();
      await tester.tap(byLogId('printer_files.upload'), warnIfMissed: false);
      await tester.pump();

      expect(picker.opened, 1);
      picker.gate!.complete();
      await tester.pumpAndSettle();
      expect(repo.uploads, hasLength(1));
    });

    testWidgets('leaving while the list is read again raises nothing', (
      tester,
    ) async {
      picker.answer = pick('cube.gcode');
      await open(tester);
      repo.listGate = Completer<void>();
      await tester.tap(byLogId('printer_files.upload'));
      await tester.pump(const Duration(milliseconds: 100));
      // The upload is done and the listing is being read again: leave.
      await tester.pumpWidget(const SizedBox());
      repo.listGate!.complete();
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
    });
  });

  group('the bar while something else is busy', () {
    testWidgets('does not say Downloading while a print is being started', (
      tester,
    ) async {
      repo.startGate = Completer<void>();
      await open(tester);
      await select(tester, 'part.gcode');
      await tester.tap(byLogId('printer_files.print'));
      await tester.pumpAndSettle();
      await tester.tap(byLogId('printer_files_print.confirm'));
      await tester.pump(const Duration(milliseconds: 100));

      expect(find.text(pl.pfmDownloading), findsNothing);
      expect(find.text(pl.pfmSelected(1)), findsOneWidget);
      repo.startGate!.complete();
      await tester.pumpAndSettle();
    });

    testWidgets('says Uploading, not Downloading, with a file selected', (
      tester,
    ) async {
      picker.answer = pick('cube.gcode');
      final gate = Completer<void>();
      repo.uploadGate = gate;
      await open(tester);
      await select(tester, 'part.gcode');
      await tester.tap(byLogId('printer_files.upload'));
      await tester.pump(const Duration(milliseconds: 100));

      expect(find.text(pl.pfmDownloading), findsNothing);
      expect(find.text(pl.pfmUploading), findsWidgets);
      gate.complete();
      await tester.pumpAndSettle();
    });
  });

  group('Print', () {
    testWidgets('is beside Download and Delete for one printable file', (
      tester,
    ) async {
      await open(tester);
      await select(tester, 'part.gcode');
      expect(byLogId('printer_files.print'), findsOneWidget);
      expect(byLogId('printer_files.download'), findsOneWidget);
      expect(byLogId('printer_files.delete'), findsOneWidget);
    });

    testWidgets('asks first, then starts that file', (tester) async {
      await open(tester);
      await select(tester, 'part.gcode');
      await tester.tap(byLogId('printer_files.print'));
      await tester.pumpAndSettle();
      expect(
        find.text(pl.pfmPrintConfirmBody('part.gcode', 'Voron')),
        findsOneWidget,
      );
      expect(repo.starts, isEmpty);

      await tester.tap(byLogId('printer_files_print.confirm'));
      await tester.pumpAndSettle();
      expect(repo.starts, ['/part.gcode']);
      expect(find.text(pl.pfmPrintStarted('part.gcode')), findsOneWidget);
    });

    testWidgets('declining starts nothing', (tester) async {
      await open(tester);
      await select(tester, 'part.gcode');
      await tester.tap(byLogId('printer_files.print'));
      await tester.pumpAndSettle();
      await tester.tap(find.text(pl.cancel));
      await tester.pumpAndSettle();
      expect(repo.starts, isEmpty);
    });

    testWidgets('is not offered for a file that is not printable', (
      tester,
    ) async {
      await open(tester);
      await select(tester, 'notes.txt');
      expect(byLogId('printer_files.print'), findsNothing);
      expect(byLogId('printer_files.download'), findsOneWidget);
    });

    testWidgets('is not offered for a folder', (tester) async {
      await open(tester);
      await tester.tap(find.byType(Checkbox).first);
      await tester.pumpAndSettle();
      expect(byLogId('printer_files.print'), findsNothing);
    });

    testWidgets('is not offered for two files at once', (tester) async {
      await open(tester);
      await select(tester, 'part.gcode');
      await select(tester, 'notes.txt');
      expect(byLogId('printer_files.print'), findsNothing);
    });

    testWidgets('is not offered to an account that may not control', (
      tester,
    ) async {
      await open(tester, controlRefused: true);
      await select(tester, 'part.gcode');
      expect(byLogId('printer_files.print'), findsNothing);
    });

    testWidgets('is not offered on a Bambuddy, which has no such route', (
      tester,
    ) async {
      await open(tester, with_: _Repo(printbuddy: false));
      await select(tester, 'part.gcode');
      expect(byLogId('printer_files.print'), findsNothing);
    });

    testWidgets('is not offered for a Prusa Connect', (tester) async {
      await open(tester, provider: 'prusaconnect');
      await select(tester, 'part.gcode');
      expect(byLogId('printer_files.print'), findsNothing);
    });

    testWidgets('a refusal is told, and nothing stays locked', (tester) async {
      repo.answers.add(
        const ApiException(AppErrorCode.badResponse, statusCode: 400),
      );
      await open(tester);
      await select(tester, 'part.gcode');
      await tester.tap(byLogId('printer_files.print'));
      await tester.pumpAndSettle();
      await tester.tap(byLogId('printer_files_print.confirm'));
      await tester.pumpAndSettle();
      expect(find.byType(SnackBar), findsOneWidget);

      await tester.tap(byLogId('printer_files.print'));
      await tester.pumpAndSettle();
      await tester.tap(byLogId('printer_files_print.confirm'));
      await tester.pumpAndSettle();
      expect(repo.starts, hasLength(2));
    });
  });

  group('the bottom bar', () {
    for (final scale in [1.0, 1.5, 2.0]) {
      testWidgets('keeps its buttons on one edge at text $scale', (
        tester,
      ) async {
        useLogicalWindow(tester, const Size(360, 800));
        await open(tester, scale: scale);
        await select(tester, 'part.gcode');

        expect(tester.takeException(), isNull);
        final rights = [
          for (final id in [
            'printer_files.download',
            'printer_files.print',
            'printer_files.delete',
          ])
            tester.getRect(byLogId(id)).right,
        ];
        final screen =
            tester.view.physicalSize.width / tester.view.devicePixelRatio;
        for (final right in rights) {
          expect(right, lessThanOrEqualTo(screen), reason: 'inside the screen');
        }
        // Right-aligned as a block: the rightmost button ends at the bar's
        // padding, whether the three share a line or each has its own.
        final lastEdge = rights.reduce((a, b) => a > b ? a : b);
        expect(lastEdge, closeTo(screen - DashSpace.gutter, 1));
      });
    }
  });

  group('what Print sends to the server', () {
    testWidgets('is one POST with the path of the file, as recorded', (
      tester,
    ) async {
      final dio = Dio(BaseOptions(baseUrl: fakeServerBaseUrl));
      final log = captureRequests(dio);
      final server = mockServer(dio)
        ..onGet(
          '/api/v1/printers/1/files',
          (s) => s.reply(200, {
            'path': '/',
            'files': [
              {'name': 'part.gcode', 'path': '/part.gcode', 'size': 29},
            ],
            'supported_print_extensions': ['.gcode'],
          }),
          queryParameters: {'path': '/'},
        )
        ..onGet('/api/v1/printers/1/storage', (s) => s.reply(200, {}))
        ..onPost(
          '/api/v1/printers/1/files/start',
          (s) => s.reply(200, {'status': 'started', 'path': '/part.gcode'}),
          queryParameters: {'path': '/part.gcode'},
        );
      expect(server, isNotNull);

      await open(tester, with_: PrinterFilesRepository(dio));
      await select(tester, 'part.gcode');
      await tester.tap(byLogId('printer_files.print'));
      await tester.pumpAndSettle();
      await tester.tap(byLogId('printer_files_print.confirm'));
      await tester.pumpAndSettle();

      expectSentAsRecorded('start_print_from_storage', writesOf(log.requests));
    });
  });
}
