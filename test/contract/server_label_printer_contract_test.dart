import 'package:bambuddy_mobile/core/api/api_exceptions.dart';
import 'package:bambuddy_mobile/core/api/endpoints.dart';
import 'package:bambuddy_mobile/core/models/inventory.dart';
import 'package:bambuddy_mobile/core/models/project.dart';
import 'package:bambuddy_mobile/core/models/server_label_printer.dart';
import 'package:bambuddy_mobile/core/models/spool_label.dart';
import 'package:bambuddy_mobile/data/inventory_source.dart';
import 'package:bambuddy_mobile/data/projects_repository.dart';
import 'package:bambuddy_mobile/data/server_label_printer_repository.dart';
import 'package:bambuddy_mobile/data/server_settings_repository.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import 'contract_harness.dart';
import 'sent_writes.dart';

/// The server's own label printer (#3612) against a stand-in Brother QL
/// (`tool/ci/fake_brother_ql.py`, 62 mm continuous): what the app's screens
/// send, replayed from their recordings, and what it reads back.
///
/// A server before #3612 has none of the settings, which is what the app goes
/// by; there only that is asserted.
void main() {
  group('server label printer', skip: contractSkipReason, () {
    late Dio dio;
    late ServerSettingsRepository settings;
    late ServerLabelPrinterRepository printer;
    late NativeInventorySource inventory;
    late bool has;
    final spools = <int>[];
    final brother = contractBrotherQlIp;
    final noPrinter = (brother ?? '').isEmpty
        ? 'BAMBUDDY_CONTRACT_BROTHER_QL is unset'
        : null;

    Future<void> setPrinter({String? host, String tape = '62'}) =>
        settings.update({
          'label_printer_type': brotherQlType,
          'label_printer_host': host ?? brother,
          'label_printer_tape': tape,
        });

    setUpAll(() async {
      dio = await authenticatedDio();
      settings = ServerSettingsRepository(dio);
      printer = ServerLabelPrinterRepository(dio);
      inventory = NativeInventorySource(dio);
      has =
          ServerLabelPrinterSettings.fromSettings(await settings.fetch()) !=
          null;
      for (var i = 0; i < 2; i++) {
        final spool = await inventory.createSpool(
          SpoolDraft(
            material: 'PLA',
            brand: 'Label ${DateTime.now().microsecondsSinceEpoch}',
            labelWeight: 1000,
          ),
        );
        spools.add(spool.id);
      }
    });

    tearDownAll(() async {
      final quiet = Options(validateStatus: (_) => true);
      for (final id in spools) {
        await dio.delete<dynamic>(Endpoints.inventorySpool(id), options: quiet);
      }
      if (has) {
        await settings.update({
          'label_printer_type': '',
          'label_printer_host': '',
          'label_printer_tape': '50',
        });
      }
    });

    /// Skips a test on a server without the feature.
    bool missing() {
      if (has) return false;
      markTestSkipped('server predates the label printer (#3612)');
      return true;
    }

    test('the flags say whether a printer is set up, or nothing', () async {
      final flags = serverLabelPrinterFrom(await settings.fetchUiFlags());
      if (!has) {
        expect(flags, isNull);
        return;
      }
      expect(flags, isNotNull);
    });

    test(
      'what the settings screen saves reads back, and the flags follow',
      () async {
        if (missing()) return;
        await replayWrites(dio, recordedWrites('server_label_printer_save'));

        final saved = ServerLabelPrinterSettings.fromSettings(
          await settings.fetch(),
        )!;
        expect(saved.type, brotherQlType);
        expect(saved.host, '10.0.0.9');
        expect(saved.tape, '29x90');
        expect(serverLabelPrinterFrom(await settings.fetchUiFlags()), (
          configured: true,
          tape: '29x90',
        ));
      },
    );

    test('an address the server will not call is refused with why', () async {
      if (missing()) return;
      await expectLater(
        settings.updateSaying({'label_printer_host': '169.254.169.254'}),
        throwsA(
          isA<ApiException>()
              .having((e) => e.statusCode, 'status', 422)
              .having((e) => e.detail, 'detail', contains('address')),
        ),
      );
    });

    test('the test print the screen sends reaches the printer', () async {
      if (missing()) return;
      final answers = await replayWrites(
        dio,
        recordedWrites('server_label_printer_test'),
        ids: {'host': brother},
      );

      final result = LabelPrinterTestResult.fromJson(answers.single.data);
      expect(result.errors, isEmpty);
      expect(result.mediaWidthMm, 62);
      expect(result.mediaType, 'continuous');
    }, skip: noPrinter);

    test('another tape than the printer holds is said in words', () async {
      if (missing()) return;
      await expectLater(
        printer.test(
          ServerLabelPrinterSettings(
            type: brotherQlType,
            host: brother!,
            tape: '50',
          ),
        ),
        throwsA(
          isA<ApiException>()
              .having((e) => e.statusCode, 'status', 409)
              .having((e) => e.detail, 'detail', contains('tape')),
        ),
      );
    }, skip: noPrinter);

    Future<void> replayPrint(
      String recording,
      Map<String, Object?> ids,
      int labels,
    ) async {
      final answer = (await replayWrites(
        dio,
        recordedWrites(recording),
        ids: ids,
      )).single;
      expect(answer.statusCode, 202, reason: '${answer.data}');
      final body = answer.data as Map<String, dynamic>;
      expect(body['total'], labels);

      final outcome = await printer.follow(body['job_id'] as String);
      expect(outcome.problem, isNull, reason: outcome.message);
      expect(outcome.printed, labels);
    }

    test('the labels sheet\'s print comes out', () async {
      if (missing()) return;
      await setPrinter();
      await replayPrint('server_label_print', {'spool_ids': spools}, 2);
    }, skip: noPrinter);

    test('the print after saving a spool comes out', () async {
      if (missing()) return;
      await setPrinter();
      await replayPrint('spool_print_after_save', {
        'spool_ids': [spools.first],
      }, 1);
    }, skip: noPrinter);

    test('a project\'s bag label comes out', () async {
      if (missing()) return;
      await setPrinter();
      final projects = ProjectsRepository(dio);
      final project = await projects.create(
        ProjectCreate(name: 'Label ${DateTime.now().microsecondsSinceEpoch}'),
      );
      addTearDown(() => projects.delete(project.id));
      await replayPrint('project_label_print', {
        'items': [
          for (var i = 0; i < 2; i++)
            {'project_id': project.id, 'quantity': 12, 'note': 'Order 1042'},
        ],
      }, 2);
    }, skip: noPrinter);

    test('a printer that is not there fails the job with why', () async {
      if (missing()) return;
      await setPrinter(host: '10.255.255.1');
      final job = await inventory.printLabels(
        SpoolLabelRequest(
          spoolIds: spools,
          template: SpoolLabelTemplate.roll,
          roll: const RollSpec('62', 40),
        ),
      );

      final outcome = await printer.follow(job.id);

      expect(outcome.problem, LabelJobProblem.failed);
      expect(outcome.message, isNotEmpty);
    });

    test('a roll label also downloads as a file', () async {
      if (missing()) return;
      final bytes = await inventory.renderLabels(
        SpoolLabelRequest(
          spoolIds: spools,
          template: SpoolLabelTemplate.roll,
          roll: const RollSpec('62', 40),
        ),
      );

      expect(SpoolLabelFile.of(bytes), SpoolLabelFile.pdf);
    });
  });
}
