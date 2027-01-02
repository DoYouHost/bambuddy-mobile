import 'package:bambuddy_mobile/core/api/endpoints.dart';
import 'package:bambuddy_mobile/core/models/printer.dart';
import 'package:bambuddy_mobile/core/printers/printer_traits.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import 'contract_harness.dart';

/// The camera button follows `Printer.hasExternalCamera`, which is the web's rule
/// (`printerCamera.ts`): a Klipper or an OctoPrint has a camera only once one
/// was set up. Run against the stand-ins of `tool/contract_stack.sh up printbuddy`,
/// neither of which has a webcam.
void main() {
  group('printbuddy camera', skip: flavorSkipReason('printbuddy'), () {
    late Dio dio;

    Future<List<Printer>> listed() async {
      final res = await dio.get<List<dynamic>>(Endpoints.printers);
      return [
        for (final row in res.data!.cast<Map<String, dynamic>>())
          Printer.fromJson(row),
      ];
    }

    setUpAll(() async => dio = await authenticatedDio());

    test('a Bambu has its own, the stand-ins have none set up', () async {
      for (final printer in await listed()) {
        expect(
          traitsOf(printer, null).hasCamera,
          printer.provider.isBambu,
          reason: printer.provider.id,
        );
      }
    });

    test(
      'a camera set up on a Klipper is read back as one, and goes',
      () async {
        final klipper = (await listed()).singleWhere(
          (p) => p.provider.id == 'klipper',
        );
        addTearDown(
          () => dio.patch<Object>(
            Endpoints.printer(klipper.id),
            data: {'external_camera_url': ''},
          ),
        );

        await dio.patch<Object>(
          Endpoints.printer(klipper.id),
          data: {'external_camera_url': 'http://camera.invalid/stream'},
        );
        var now = (await listed()).singleWhere((p) => p.id == klipper.id);
        expect(now.hasExternalCamera, isTrue);
        expect(traitsOf(now, null).hasCamera, isTrue);

        await dio.patch<Object>(
          Endpoints.printer(klipper.id),
          data: {'external_camera_url': ''},
        );
        now = (await listed()).singleWhere((p) => p.id == klipper.id);
        expect(now.hasExternalCamera, isFalse);
        expect(traitsOf(now, null).hasCamera, isFalse);
      },
    );
  });
}
