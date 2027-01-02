import 'package:bambuddy_mobile/core/api/api_exceptions.dart';
import 'package:bambuddy_mobile/core/models/printer.dart';
import 'package:bambuddy_mobile/data/printers_repository.dart';
import 'package:flutter_test/flutter_test.dart';

import 'contract_harness.dart';

/// The printer's second wear rate for abrasive filament (server #3911) against a
/// real server: that the row serves the key, how a write is stored, and that the
/// normal rate beside it is left alone.
///
/// Written to pass on the newest server and on the last release alike: one
/// before #3911 sends no key, and the app then shows no field and sends none.
void main() {
  group('printer abrasive wear rate', skip: contractSkipReason, () {
    late PrintersRepository printers;
    late Printer printer;

    Future<Printer> save(Object? abrasive) async {
      await printers.updatePrinter(
        printer.id,
        saveOf(printer, abrasiveWearCostPerHour: abrasive),
      );
      return (await printers.fetchPrinters()).firstWhere(
        (p) => p.id == printer.id,
      );
    }

    setUpAll(() async {
      printers = PrintersRepository(await authenticatedDio());
      printer = seededPrinterOf(await printers.fetchPrinters());
    });

    tearDownAll(() async {
      if (printer.servesAbrasiveWearCost) {
        await save(printer.abrasiveWearCostPerHour);
      }
    });

    test(
      'a rate is kept, zero and empty clear it, the normal rate stays',
      () async {
        if (!printer.servesAbrasiveWearCost) {
          return markTestSkipped('the server predates #3911');
        }

        final set = await save(3.5);
        expect(set.abrasiveWearCostPerHour, 3.5);
        expect(set.wearCostPerHour, printer.wearCostPerHour);

        expect((await save(0)).abrasiveWearCostPerHour, isNull);
        expect((await save(3.5)).abrasiveWearCostPerHour, 3.5);
        final cleared = await save(null);
        expect(cleared.abrasiveWearCostPerHour, isNull);
        expect(
          cleared.servesAbrasiveWearCost,
          isTrue,
          reason: 'a cleared rate is still a null the key carries',
        );
      },
    );

    test('a rate above 100000 is refused, the ceiling is taken', () async {
      if (!printer.servesAbrasiveWearCost) {
        return markTestSkipped('the server predates #3911');
      }

      expect((await save(100000)).abrasiveWearCostPerHour, 100000);
      await expectLater(
        save(100001),
        throwsA(
          isA<AppApiException>().having((e) => e.statusCode, 'status', 422),
        ),
      );
    });

    test('an older server sends no key and the app sends none', () async {
      if (printer.servesAbrasiveWearCost) {
        return markTestSkipped('the server has #3911');
      }
      final json = saveOf(printer).toJson();
      expect(json.containsKey('abrasive_wear_cost_per_hour'), isFalse);
    });
  });
}
