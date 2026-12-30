import 'dart:typed_data';

import 'package:bambuddy_mobile/core/api/api_exceptions.dart';
import 'package:bambuddy_mobile/core/api/endpoints.dart';
import 'package:bambuddy_mobile/core/api/server_version.dart';
import 'package:bambuddy_mobile/core/models/inventory.dart';
import 'package:bambuddy_mobile/core/models/label_template.dart';
import 'package:bambuddy_mobile/core/models/server_label_printer.dart';
import 'package:bambuddy_mobile/core/models/spool_label.dart';
import 'package:bambuddy_mobile/data/inventory_source.dart';
import 'package:bambuddy_mobile/data/server_settings_repository.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import 'contract_harness.dart';

/// The label stocks of server 1.4.1 (`ServerFeature.labelStock141`): the DYMO
/// templates, the `62x29` tape, the QL-600 and the 4 x 6 inch page. A server
/// without them refuses each, which is why the app hides them.
void main() {
  group('label stocks of 1.4.1', skip: contractSkipReason, () {
    late Dio dio;
    late NativeInventorySource inventory;
    late ServerSettingsRepository settings;
    late bool stock;
    late int spoolId;

    setUpAll(() async {
      dio = await authenticatedDio();
      inventory = NativeInventorySource(dio);
      settings = ServerSettingsRepository(dio);
      stock = await contractServes(ServerFeature.labelStock141);
      spoolId = (await inventory.createSpool(
        SpoolDraft(
          material: 'PLA',
          brand: 'Stock ${DateTime.now().microsecondsSinceEpoch}',
          labelWeight: 1000,
        ),
      )).id;
    });

    tearDownAll(() async {
      await dio.delete<dynamic>(
        Endpoints.inventorySpool(spoolId),
        options: Options(validateStatus: (_) => true),
      );
    });

    Matcher refused() => throwsA(
      isA<AppApiException>().having((e) => e.statusCode, 'status', 422),
    );

    Future<Uint8List> render(
      SpoolLabelTemplate template, {
      SheetLayout? layout,
      RollSpec? roll,
    }) => inventory.renderLabels(
      SpoolLabelRequest(
        spoolIds: [spoolId],
        template: template,
        layout: layout,
        roll: roll,
      ),
    );

    for (final template in [
      SpoolLabelTemplate.dymo11352,
      SpoolLabelTemplate.dymo99012,
    ]) {
      test('${template.wire} renders, or is refused', () async {
        if (!stock) {
          await expectLater(render(template), refused());
          return;
        }
        expect(SpoolLabelFile.of(await render(template)), SpoolLabelFile.pdf);
      });
    }

    test('the 62 x 29 tape and the QL-600 save, or are refused', () async {
      final before = ServerLabelPrinterSettings.fromSettings(
        await settings.fetch(),
      );
      if (before == null) {
        markTestSkipped('server predates the label printer (#3612)');
        return;
      }
      Future<void> save() => settings.updateSaying({
        'label_printer_model': labelModelSince141,
        'label_printer_tape': labelTapeSince141,
      });
      if (!stock) {
        await expectLater(save(), refused());
        return;
      }
      addTearDown(
        () => settings.update({
          'label_printer_model': before.model,
          'label_printer_tape': before.tape,
        }),
      );
      await save();

      final saved = ServerLabelPrinterSettings.fromSettings(
        await settings.fetch(),
      )!;
      expect(saved.model, labelModelSince141);
      expect(saved.tape, labelTapeSince141);
      final file = await render(
        SpoolLabelTemplate.roll,
        roll: const RollSpec(labelTapeSince141, 29),
      );
      expect(SpoolLabelFile.of(file), SpoolLabelFile.pdf);
    });

    test('a 4 x 6 inch sheet renders, or is refused', () async {
      // Newer than the DYMO stocks under the same version number, so the
      // server's own document says whether it has it.
      final document = await dio.get<String>(
        Endpoints.openApi,
        options: Options(responseType: ResponseType.plain),
      );
      Future<Uint8List> sheet() => render(
        SpoolLabelTemplate.custom,
        layout: const SheetLayout(
          page: LabelPageSize.photo4x6,
          labelWidthMm: 101.6,
          labelHeightMm: 50,
          columns: 1,
          rows: 3,
          topMm: 0,
          leftMm: 0,
        ),
      );
      if (!document.data!.contains('"4x6"')) {
        await expectLater(sheet(), refused());
        return;
      }
      expect(SpoolLabelFile.of(await sheet()), SpoolLabelFile.pdf);
    });
  });
}
