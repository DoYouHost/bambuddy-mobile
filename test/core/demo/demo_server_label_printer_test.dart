import 'package:app_util/app_util.dart';
import 'package:bambuddy_mobile/core/api/api_exceptions.dart';
import 'package:bambuddy_mobile/core/app_context.dart';
import 'package:bambuddy_mobile/core/demo/demo_backend.dart';
import 'package:bambuddy_mobile/core/models/server_label_printer.dart';
import 'package:bambuddy_mobile/core/models/spool_label.dart';
import 'package:bambuddy_mobile/data/inventory_source.dart';
import 'package:bambuddy_mobile/data/server_label_printer_repository.dart';
import 'package:bambuddy_mobile/data/server_settings_repository.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

/// The demo has the server's label printer (#3612), as the app asks for it.
void main() {
  late Dio dio;
  late ServerSettingsRepository settings;
  late ServerLabelPrinterRepository printer;

  setUp(() {
    dio = Dio(BaseOptions(baseUrl: DemoConfig.baseUrl))
      ..httpClientAdapter = DemoHttpClientAdapter(
        DemoBackend.fresh().handle,
        latency: Duration.zero,
      );
    settings = ServerSettingsRepository(dio);
    printer = ServerLabelPrinterRepository(dio);
  });

  SpoolLabelRequest roll(String tape) => SpoolLabelRequest(
    spoolIds: const [1, 2],
    template: SpoolLabelTemplate.roll,
    roll: RollSpec(tape, 40),
  );

  test(
    'a printer is set up, and its settings can be read and tested',
    () async {
      expect(serverLabelPrinterFrom(await settings.fetchUiFlags()), (
        configured: true,
        tape: '62',
      ));
      final saved = ServerLabelPrinterSettings.fromSettings(
        await settings.fetch(),
      )!;
      expect(saved.isOn, isTrue);
      expect((await printer.test(saved)).mediaWidthMm, 62);
    },
  );

  test('spools and projects print, and the job finishes', () async {
    final job = await NativeInventorySource(dio).printLabels(roll('62'));
    expect(job.total, 2);
    final outcome = await printer.follow(job.id);
    expect(outcome.problem, isNull);
    expect(outcome.printed, 2);

    final project = await printer.printProjectLabels({
      'template': 'roll',
      'roll': {'tape': '62', 'length_mm': 40},
      'items': [
        {'project_id': 1},
      ],
    });
    expect(project.total, 1);
  });

  test('another tape is refused, and so is a printer switched off', () async {
    await expectLater(
      NativeInventorySource(dio).printLabels(roll('50')),
      throwsA(isA<ApiException>()),
    );

    await settings.update({'label_printer_type': ''});

    expect(
      serverLabelPrinterFrom(await settings.fetchUiFlags())!.configured,
      isFalse,
    );
    await expectLater(
      NativeInventorySource(dio).printLabels(roll('62')),
      throwsA(isA<ApiException>()),
    );
  });

  test('a roll label also renders to a file', () async {
    final bytes = await NativeInventorySource(dio).renderLabels(roll('62'));

    expect(SpoolLabelFile.of(bytes), SpoolLabelFile.pdf);
  });
}
