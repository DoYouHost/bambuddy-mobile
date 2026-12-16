import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:ui' show CheckedState;

import 'package:dash_kit/dash_kit.dart';
import 'package:app_diagnostics/app_diagnostics.dart';
import 'package:bambuddy_mobile/core/models/printer_download_job.dart';
import 'package:bambuddy_mobile/core/models/printer_file.dart';
import 'package:bambuddy_mobile/data/printer_files_repository.dart';
import 'package:bambuddy_mobile/features/files/printer_file_manager_screen.dart';
import 'package:bambuddy_mobile/l10n/app_localizations.dart';
import 'package:bambuddy_mobile/providers.dart';
import 'package:dio/dio.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../helpers.dart';

/// A listing this test decides, and a storage read that answers nothing — the
/// screen fires it on init and a real one would leave a hanging Dio timer.
class _FakeRepo extends PrinterFilesRepository {
  _FakeRepo(this.listing) : super(Dio());

  final PrinterFileListing listing;

  @override
  Future<PrinterFileListing> listFiles(int printerId, String path) async =>
      listing;

  @override
  Future<PrinterStorage> fetchStorage(int printerId) async =>
      const PrinterStorage();

  /// Writes something where the real one streams the printer's bytes — the
  /// point of these tests is the file that lands, not how it got there.
  @override
  Future<void> downloadFileTo(
    int printerId,
    String path,
    String savePath, {
    void Function(int received, int total)? onProgress,
  }) async {
    await File(savePath).writeAsString('a printed thing');
  }
}

/// A job that is accepted and then gone: the download ends as lost, leaving the
/// job it last saw (`preparing`) behind. A delete is then held until released.
class _LostJobRepo extends _JobRepo {
  _LostJobRepo(super.listing, {required super.started, required super.poll});

  final deleteGate = Completer<void>();

  @override
  Future<PrinterDownloadJob?> downloadJob(int printerId, String jobId) async =>
      null;

  @override
  Future<void> deleteFile(int printerId, String path) => deleteGate.future;
}

/// The printer answers with something the app cannot read: a delete fails with
/// something that is not an `AppApiException`.
class _UnreadableRepo extends _FakeRepo {
  _UnreadableRepo(super.listing);

  @override
  Future<bool> supportsDownloadJobs() async => false;

  @override
  Future<void> deleteFile(int printerId, String path) async =>
      throw StateError('unreadable answer');
}

/// A server that prepares downloads (server #2850). [poll] decides what each
/// poll reports, so a test can hold the job in `preparing` for as long as it
/// needs to look at the screen.
class _JobRepo extends _FakeRepo {
  _JobRepo(super.listing, {required this.started, required this.poll});

  final PrinterDownloadJob started;
  final PrinterDownloadJob Function() poll;

  bool cancelled = false;
  bool fetched = false;

  @override
  Future<bool> supportsDownloadJobs() async => true;

  @override
  Future<PrinterDownloadJob?> startDownloadJob(
    int printerId, {
    required List<String> paths,
    required Map<String, int> sizes,
    required String filename,
    bool asZip = true,
  }) async => started;

  @override
  Future<PrinterDownloadJob?> downloadJob(int printerId, String jobId) async =>
      poll();

  @override
  Future<void> cancelDownloadJob(int printerId, String jobId) async {
    cancelled = true;
  }

  @override
  Future<void> downloadPreparedTo(
    int printerId, {
    required String token,
    required String filename,
    required String savePath,
    void Function(int received, int total)? onProgress,
    CancelToken? cancelToken,
  }) async {
    fetched = true;
    await File(savePath).writeAsString('a prepared bundle');
  }
}

PrinterDownloadJob _job(
  PrinterDownloadJobState state, {
  int requested = 1,
  int successful = 0,
  int failed = 0,
  String? token,
}) => PrinterDownloadJob(
  jobId: 'j1',
  printerId: 1,
  state: state,
  requested: requested,
  successful: successful,
  failed: failed,
  token: token,
);

void main() {
  Future<void> pumpWith(
    WidgetTester tester,
    PrinterFileListing listing, {
    PrinterFilesRepository? repo,
  }) async {
    await pumpPhone(
      tester,
      const PrinterFileManagerScreen(printerId: 1, printerName: 'Ultron'),
      overrides: [
        printerFilesRepositoryProvider.overrideWithValue(
          repo ?? _FakeRepo(listing),
        ),
      ],
    );
    await tester.pumpAndSettle();
  }

  group('an action that fails with an unexpected error', () {
    const listing = PrinterFileListing(
      files: [
        PrinterFile(
          name: 'Benchy.gcode.3mf',
          path: '/Benchy.gcode.3mf',
          isDirectory: false,
          size: 2048,
        ),
      ],
    );

    Future<void> select(WidgetTester tester) async {
      await pumpWith(tester, listing, repo: _UnreadableRepo(listing));
      await tester.tap(find.text('Benchy.gcode.3mf'));
      await tester.pumpAndSettle();
    }

    testWidgets('a delete leaves the screen free, and is reported', (
      tester,
    ) async {
      await select(tester);

      // The whole flow in one zone: the delete carries on after the dialog
      // closes, in the zone of the tap that opened it.
      final errors = <Object>[];
      await runZonedGuarded(() async {
        await tester.tap(find.text(pl.pfmDelete));
        await tester.pumpAndSettle();
        await tester.tap(byLogId('printer_files_delete.confirm'));
        await settle(tester);
      }, (e, _) => errors.add(e));

      expect(errors.single, isA<StateError>());
      expect(find.text(pl.pfmDownloading), findsNothing);
      expect(find.text(pl.pfmSelected(1)), findsOneWidget);
    });
  });

  testWidgets('an empty folder still reads as an empty folder', (tester) async {
    await pumpWith(tester, const PrinterFileListing());

    expect(find.text(pl.pfmEmpty), findsOneWidget);
    expect(find.text(pl.pfmPrinterUnavailable), findsNothing);
  });

  testWidgets('the unavailable warning says so, and offers a retry', (
    tester,
  ) async {
    await pumpWith(tester, const PrinterFileListing(printerUnavailable: true));

    expect(find.text(pl.pfmPrinterUnavailable), findsOneWidget);
    expect(find.text(pl.pfmEmpty), findsNothing);
    expect(find.widgetWithText(FilledButton, pl.retry), findsOneWidget);
  });

  group('what a screen reader is handed', () {
    const listing = PrinterFileListing(
      files: [
        PrinterFile(
          name: 'Benchy.gcode.3mf',
          path: '/Benchy.gcode.3mf',
          isDirectory: false,
          size: 2048,
        ),
      ],
    );

    testWidgets('a file row is one item, and it says whether it is ticked', (
      tester,
    ) async {
      // The Checkbox left to itself is a second interactive node with no name:
      // "tick box, not ticked" arrives first, with nothing to say which file it
      // belongs to, and the name follows as its own swipe. Read through the
      // row's own text, which after the merge has no node of its own — that is
      // the merge, asserted.
      await pumpWith(tester, listing);
      final handle = tester.ensureSemantics();

      SemanticsData row() =>
          tester.getSemantics(find.text('Benchy.gcode.3mf')).getSemanticsData();

      expect(
        row().flagsCollection.isChecked,
        CheckedState.isFalse,
        reason: 'the row carries the tick state, so it has one to report',
      );
      expect(row().label, contains('Benchy.gcode.3mf'));
      expect(row().hasAction(SemanticsAction.tap), isTrue);

      await tester.tap(find.text('Benchy.gcode.3mf'));
      await tester.pumpAndSettle();
      expect(row().flagsCollection.isChecked, CheckedState.isTrue);

      handle.dispose();
    });

    testWidgets('the path bar arrow is named for what it does', (tester) async {
      // An icon on its own reads as "unlabelled button", and this one climbs a
      // directory rather than going back through the app. The name rides as a
      // tooltip, which is what an IconButton hands the platform.
      await pumpWith(tester, listing);
      final handle = tester.ensureSemantics();

      final button = tester.getSemantics(
        find.descendant(
          of: find.bySemanticsIdentifier('printer_files.up'),
          matching: find.byType(IconButton),
        ),
      );

      expect(button.getSemanticsData().tooltip, pl.pfmUp);
      // 48x48 dp: `VisualDensity.compact` had taken it under the floor.
      expect(button.rect.width, greaterThanOrEqualTo(48));
      expect(button.rect.height, greaterThanOrEqualTo(48));

      handle.dispose();
    });
  });

  testWidgets('files render whatever the warnings say', (tester) async {
    await pumpWith(
      tester,
      const PrinterFileListing(
        files: [
          PrinterFile(
            name: 'a.3mf',
            path: '/a.3mf',
            isDirectory: false,
            size: 1024,
          ),
        ],
        printerUnavailable: true,
      ),
    );

    expect(find.text('a.3mf'), findsOneWidget);
  });

  /// A download lands in the app's private cache only so the save dialog has a
  /// path to copy from. `flutter_file_dialog` finishes that copy before it
  /// returns, so the copy is dead the moment it does — and left behind, it was
  /// one duplicate per distinct file name until Android ran short of storage.
  ///
  /// Nothing here goes near the printer: `deleteFile` is a separate, confirmed
  /// action, and a download never removed the original.
  /// The screen's own answer to "am I done": the ring is on screen exactly
  /// while the download and the dialog are.
  bool stillWorking(WidgetTester tester) =>
      find.byType(DashSpinner).evaluate().isNotEmpty;

  group('the cache copy does not outlive the save dialog', () {
    const channel = MethodChannel('flutter_file_dialog');
    late Directory cache;
    String? savedTo;

    setUp(() async {
      cache = await Directory.systemTemp.createTemp('pfm-cache');
      PathProviderPlatform.instance = TempDirProvider(cache.path);
      TestWidgetsFlutterBinding.ensureInitialized();
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (call) async => savedTo);
    });

    tearDown(() async {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, null);
      if (cache.existsSync()) await cache.delete(recursive: true);
    });

    /// Selects the one file on screen and downloads it.
    Future<void> downloadTheFile(WidgetTester tester) async {
      await pumpWith(
        tester,
        const PrinterFileListing(
          files: [
            PrinterFile(
              name: 'benchy.3mf',
              path: '/benchy.3mf',
              isDirectory: false,
              size: 15,
            ),
          ],
        ),
      );
      await tester.tap(find.text('benchy.3mf'));
      await tester.pumpAndSettle();
      // Real disk writes and a real platform reply, neither of which the test
      // framework's clock drives — and the progress ring keeps scheduling
      // frames meanwhile, so `pumpAndSettle` alone would only ever time out.
      await tester.runAsync(() async {
        await tester.tap(find.text(pl.pfmDownload));
        // One frame first, or the ring the loop waits on is not in the tree yet
        // and the wait ends before the download has begun.
        await tester.pump();
        for (var i = 0; i < 50 && stillWorking(tester); i++) {
          await tester.pump(const Duration(milliseconds: 20));
          await Future<void>.delayed(const Duration(milliseconds: 20));
        }
      });
      await tester.pumpAndSettle();
    }

    testWidgets('a saved file leaves nothing behind', (tester) async {
      savedTo = '/storage/emulated/0/Download/benchy.3mf';

      await downloadTheFile(tester);

      expect(find.text(pl.pfmDownloadSaved), findsOneWidget);
      expect(
        cache.listSync(),
        isEmpty,
        reason: 'the copy the dialog already took stayed in the cache',
      );
    });

    testWidgets('backing out of the dialog leaves nothing behind either', (
      tester,
    ) async {
      // A cancel is where this leaked worst: nothing was saved, so nothing told
      // the user a full-size copy had been kept.
      savedTo = null;

      await downloadTheFile(tester);

      expect(cache.listSync(), isEmpty);
    });

    testWidgets('a dialog that throws leaves nothing behind either', (
      tester,
    ) async {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(
            channel,
            (call) async => throw PlatformException(code: 'no_room'),
          );

      await downloadTheFile(tester);

      expect(find.text(pl.pfmDownloadNotSaved), findsOneWidget);
      expect(cache.listSync(), isEmpty);
    });
  });

  group('a download the server prepares first', () {
    const channel = MethodChannel('flutter_file_dialog');
    late Directory cache;
    String? savedTo;

    const oneFile = PrinterFileListing(
      files: [
        PrinterFile(
          name: 'benchy.3mf',
          path: '/benchy.3mf',
          isDirectory: false,
          size: 15,
        ),
      ],
    );

    setUp(() async {
      cache = await Directory.systemTemp.createTemp('pfm-job-cache');
      PathProviderPlatform.instance = TempDirProvider(cache.path);
      TestWidgetsFlutterBinding.ensureInitialized();
      savedTo = '/storage/emulated/0/Download/benchy.3mf';
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (call) async => savedTo);
    });

    tearDown(() async {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, null);
      if (cache.existsSync()) await cache.delete(recursive: true);
    });

    /// Selects the file and presses Download, then lets real asynchronous work
    /// run for up to [budget] — the transfer, the platform reply and the poll
    /// delays are all real time, which the test clock does not drive.
    Future<void> startDownload(
      WidgetTester tester,
      AppLocalizations pl, {
      Duration budget = const Duration(milliseconds: 400),
      bool Function()? until,
      String file = 'benchy.3mf',
    }) async {
      await tester.tap(find.text(file));
      await tester.pumpAndSettle();
      await tester.runAsync(() async {
        await tester.tap(find.text(pl.pfmDownload));
        await tester.pump();
        final deadline = DateTime.now().add(budget);
        while (DateTime.now().isBefore(deadline)) {
          if (until != null && until()) return;
          await tester.pump(const Duration(milliseconds: 20));
          await Future<void>.delayed(const Duration(milliseconds: 20));
        }
      });
    }

    /// Pops the screen and waits for the run it leaves behind to unwind.
    ///
    /// A test that ends with a download still polling does not stop it: the
    /// work carries on over the shared event loop and lands its diagnostic
    /// record in whatever the *next* test is recording. `dispose` cancels the
    /// run, and this waits for that to reach the fake server.
    Future<void> abandonScreen(WidgetTester tester, _JobRepo repo) async {
      await tester.pumpWidget(plApp(const SizedBox.shrink()));
      await tester.runAsync(() async {
        final deadline = DateTime.now().add(const Duration(seconds: 2));
        while (DateTime.now().isBefore(deadline) && !repo.cancelled) {
          await tester.pump(const Duration(milliseconds: 20));
          await Future<void>.delayed(const Duration(milliseconds: 20));
        }
        // The DELETE landing is not the end of it: the run is asleep on its
        // one-second poll and only notices the cancellation when it wakes, and
        // the screen records it after that. Drained past both here, so the
        // record belongs to this test rather than to the next one.
        for (var i = 0; i < 80; i++) {
          await tester.pump(const Duration(milliseconds: 20));
          await Future<void>.delayed(const Duration(milliseconds: 20));
        }
      });
    }

    testWidgets('a bundle that is ready at once is fetched by its token', (
      tester,
    ) async {
      final repo = _JobRepo(
        oneFile,
        started: _job(PrinterDownloadJobState.ready, token: 'tok'),
        poll: () => _job(PrinterDownloadJobState.ready, token: 'tok'),
      );
      await pumpWith(tester, oneFile, repo: repo);

      await startDownload(tester, pl);
      await tester.pumpAndSettle();

      expect(repo.fetched, isTrue);
      expect(find.text(pl.pfmDownloadSaved), findsOneWidget);
      expect(cache.listSync(), isEmpty);
    });

    testWidgets(
      'the wait says the server is preparing, and can be called off',
      (tester) async {
        // Held in `preparing`: the legacy route would be a silent socket here,
        // which is the whole reason this path exists.
        final repo = _JobRepo(
          oneFile,
          started: _job(PrinterDownloadJobState.preparing, requested: 3),
          poll: () => _job(PrinterDownloadJobState.preparing, requested: 3),
        );
        await pumpWith(tester, oneFile, repo: repo);

        await startDownload(tester, pl);

        expect(find.text(pl.pfmPreparingOnServer), findsOneWidget);
        expect(find.text(pl.pfmSelected(1)), findsNothing);

        final cancel = find.byIcon(Icons.close);
        expect(cancel, findsOneWidget);
        await tester.runAsync(() async {
          await tester.tap(cancel);
          await tester.pump();
          // Long enough for the poll the run is sleeping on to come round and
          // notice the cancellation.
          final deadline = DateTime.now().add(const Duration(seconds: 3));
          while (DateTime.now().isBefore(deadline)) {
            if (find.text(pl.pfmDownloadCancelled).evaluate().isNotEmpty) {
              break;
            }
            await tester.pump(const Duration(milliseconds: 50));
            await Future<void>.delayed(const Duration(milliseconds: 50));
          }
        });
        await tester.pump();

        expect(repo.cancelled, isTrue);
        expect(repo.fetched, isFalse);
        expect(find.text(pl.pfmDownloadCancelled), findsOneWidget);
        expect(cache.listSync(), isEmpty);
      },
    );

    // Guards the touch target without asserting `meetsGuideline` over the whole
    // screen: the quick-navigation chips above the listing are 36 dp tall and
    // predate this change, so a screen-wide assertion would fail on them and
    // say nothing about this button.
    testWidgets('the Cancel button is a legal tap target', (tester) async {
      final repo = _JobRepo(
        oneFile,
        started: _job(PrinterDownloadJobState.preparing, requested: 3),
        poll: () => _job(PrinterDownloadJobState.preparing, requested: 3),
      );
      await pumpWith(tester, oneFile, repo: repo);

      await startDownload(
        tester,
        pl,
        until: () => find.byIcon(Icons.close).evaluate().isNotEmpty,
      );

      expect(
        tester.getSize(find.widgetWithIcon(IconButton, Icons.close)),
        const Size(48, 48),
      );
      await abandonScreen(tester, repo);
    });

    testWidgets('a delete after a lost job shows no Cancel of that download', (
      tester,
    ) async {
      final repo = _LostJobRepo(
        oneFile,
        started: _job(PrinterDownloadJobState.preparing, requested: 3),
        poll: () => _job(PrinterDownloadJobState.preparing, requested: 3),
      );
      await pumpWith(tester, oneFile, repo: repo);
      await startDownload(
        tester,
        pl,
        budget: const Duration(seconds: 3),
        until: () => find.byType(SnackBar).evaluate().isNotEmpty,
      );
      await tester.pumpAndSettle();

      // The selection is still there; delete it and stay in the middle of that.
      await tester.tap(find.text(pl.pfmDelete));
      await tester.pumpAndSettle();
      await tester.tap(byLogId('printer_files_delete.confirm'));
      await tester.pump(const Duration(milliseconds: 100));

      expect(find.byIcon(Icons.close), findsNothing);
      repo.deleteGate.complete();
      await tester.pumpAndSettle();
    });

    testWidgets('a bundle short of the selection says what was left out', (
      tester,
    ) async {
      final repo = _JobRepo(
        oneFile,
        started: _job(
          PrinterDownloadJobState.ready,
          requested: 3,
          successful: 1,
          failed: 2,
          token: 'tok',
        ),
        poll: () => _job(PrinterDownloadJobState.ready, token: 'tok'),
      );
      await pumpWith(tester, oneFile, repo: repo);

      await startDownload(tester, pl);
      await tester.pumpAndSettle();

      expect(
        find.textContaining(pl.pfmDownloadPartial(2)),
        findsOneWidget,
        reason: 'a ZIP two files short must not read as a clean save',
      );
    });

    testWidgets('a preparation the server gives up on says why', (
      tester,
    ) async {
      final repo = _JobRepo(
        oneFile,
        started: _job(PrinterDownloadJobState.preparing),
        poll: () => PrinterDownloadJob.fromJson(const {
          'job_id': 'j1',
          'printer_id': 1,
          'state': 'failed',
          'requested': 1,
          'message': 'The server has no room to prepare this download',
        }),
      );
      await pumpWith(tester, oneFile, repo: repo);

      await startDownload(
        tester,
        pl,
        budget: const Duration(seconds: 3),
        until: () => find.textContaining('no room').evaluate().isNotEmpty,
      );
      await tester.pump();

      expect(find.textContaining('no room'), findsOneWidget);
      expect(repo.fetched, isFalse);
    });

    testWidgets('leaving the screen tells the server to stop preparing', (
      tester,
    ) async {
      // Otherwise the server goes on pulling gigabytes off the printer for a
      // bundle nobody will save: the screen's own guards skip the save dialog
      // and bin the cache copy, but neither of them reaches the server.
      final repo = _JobRepo(
        oneFile,
        started: _job(PrinterDownloadJobState.preparing, requested: 3),
        poll: () => _job(PrinterDownloadJobState.preparing, requested: 3),
      );
      await pumpWith(tester, oneFile, repo: repo);

      await startDownload(
        tester,
        pl,
        until: () => find.byIcon(Icons.close).evaluate().isNotEmpty,
      );
      expect(repo.cancelled, isFalse);

      // Replaces the route the way popping it does, and disposes the state.
      await abandonScreen(tester, repo);

      expect(repo.cancelled, isTrue);
      expect(repo.fetched, isFalse);
    });

    testWidgets('the Cancel button stays put while the cancellation lands', (
      tester,
    ) async {
      // Disabled, not removed: a control that vanishes under the finger takes
      // screen-reader focus with it, back to the top of the route.
      final repo = _JobRepo(
        oneFile,
        started: _job(PrinterDownloadJobState.preparing, requested: 3),
        poll: () => _job(PrinterDownloadJobState.preparing, requested: 3),
      );
      await pumpWith(tester, oneFile, repo: repo);

      await startDownload(
        tester,
        pl,
        until: () => find.byIcon(Icons.close).evaluate().isNotEmpty,
      );
      await tester.tap(find.byIcon(Icons.close));
      await tester.pump();

      final button = tester.widget<IconButton>(
        find.widgetWithIcon(IconButton, Icons.close),
      );
      expect(button.onPressed, isNull, reason: 'must stop being pressable');
      await abandonScreen(tester, repo);
    });

    testWidgets('a cancelled preparation is recorded, without the file names', (
      tester,
    ) async {
      // The report this exists for says "I pressed Download and nothing came".
      // What settles it is the state and the counts — and what must never be in
      // there is what the user called their models.
      SharedPreferences.setMockInitialValues({});
      final recorder = testRecorder(
        facts: const SessionFacts(
          app: '0.12.1+1201000',
          extra: {'flavor': 'mobile'},
        ),
      );
      addTearDown(recorder.discard);
      await recorder.start();

      const named = PrinterFileListing(
        files: [
          PrinterFile(
            name: 'Mum birthday present.3mf',
            path: '/model/Mum birthday present.3mf',
            isDirectory: false,
            size: 15,
          ),
        ],
      );
      final repo = _JobRepo(
        named,
        started: _job(PrinterDownloadJobState.preparing, requested: 4),
        poll: () => _job(PrinterDownloadJobState.preparing, requested: 4),
      );
      await pumpWith(tester, named, repo: repo);

      await startDownload(
        tester,
        pl,
        file: 'Mum birthday present.3mf',
        until: () => find.byIcon(Icons.close).evaluate().isNotEmpty,
      );
      await tester.runAsync(() async {
        await tester.tap(find.byIcon(Icons.close));
        await tester.pump();
        final deadline = DateTime.now().add(const Duration(seconds: 3));
        while (DateTime.now().isBefore(deadline)) {
          if (find.text(pl.pfmDownloadCancelled).evaluate().isNotEmpty) break;
          await tester.pump(const Duration(milliseconds: 50));
          await Future<void>.delayed(const Duration(milliseconds: 50));
        }
      });
      await tester.pump();

      final jsonl = await recorder.stop();
      final records = [
        for (final line in const LineSplitter().convert(jsonl))
          if (jsonDecode(line) case final Map<String, dynamic> row
              when row['evt'] == 'printer_download')
            row,
      ];

      expect(records, hasLength(1));
      expect(records.single['state'], 'cancelled');
      expect(records.single['requested'], 4);
      expect(records.single['printer'], 1);
      expect(jsonl, isNot(contains('Mum birthday present')));
    });

    testWidgets('a server without the route still downloads the file', (
      tester,
    ) async {
      // The legacy path, which every server generation serves: no phase to
      // report and no Cancel, but the same bytes on disk at the end.
      await pumpWith(tester, oneFile);

      await startDownload(tester, pl);
      await tester.pumpAndSettle();

      expect(find.text(pl.pfmDownloadSaved), findsOneWidget);
      expect(find.byIcon(Icons.close), findsNothing);
    });
  });
}
