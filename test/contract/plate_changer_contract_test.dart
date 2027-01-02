import 'package:bambuddy_mobile/core/api/endpoints.dart';
import 'package:bambuddy_mobile/core/models/printer.dart';
import 'package:bambuddy_mobile/data/printer_commands_repository.dart';
import 'package:bambuddy_mobile/data/printers_repository.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import 'contract_harness.dart';
import 'sent_writes.dart';

/// A printer's own plate-clear policy (server #2860, 1.3.3) and its plate
/// changer (server #3575, 1.3.3): what the editor reads, what it sends, and what
/// the server keeps.
///
/// Both are silent drops below their release (`PrinterUpdate` takes an unknown
/// field and says nothing), so the same file proves the app offers neither where
/// it would vanish. Each half is checked on its own, since the two landed in
/// different releases.
void main() {
  group('plate policy and plate changer', skip: contractSkipReason, () {
    late Dio dio;
    late PrintersRepository printers;
    late PrinterCommandsRepository commands;
    late Printer printer;

    Future<Printer> row() async =>
        (await printers.fetchPrinters()).firstWhere((p) => p.id == printer.id);

    Future<Printer> save({
      Object? policy = 'same',
      Object? capacity = 'same',
      bool? showCount,
    }) async {
      final current = await row();
      return printers.updatePrinter(
        current.id,
        saveOf(
          current,
          requirePlateClear: policy == 'same'
              ? current.requirePlateClear
              : policy,
          plateCapacity: capacity == 'same' ? current.plateCapacity : capacity,
          plateChangerShowCount: showCount,
        ),
      );
    }

    /// A write the editor never makes — the web has no field for the count
    /// either — used to put the count where a test needs it.
    Future<void> setRemaining(int left) async {
      final res = await dio.patch<dynamic>(
        Endpoints.printer(printer.id),
        data: {'plates_remaining': left},
      );
      expect(res.statusCode, 200);
    }

    setUpAll(() async {
      dio = await authenticatedDio();
      printers = PrintersRepository(dio);
      commands = PrinterCommandsRepository(dio);
      printer = seededPrinterOf(await printers.fetchPrinters());
    });

    tearDownAll(() async {
      final now = await row();
      await printers.updatePrinter(
        now.id,
        saveOf(
          now,
          requirePlateClear: printer.requirePlateClear,
          plateCapacity: printer.plateCapacity,
          plateChangerShowCount: printer.plateChangerShowCount,
        ),
      );
    });

    group('policy', () {
      test('on, off and "follow" are kept and read back apart', () async {
        if (!printer.servesRequirePlateClear) {
          return markTestSkipped('the server predates #2860');
        }
        for (final policy in <bool?>[true, false, null]) {
          final saved = await save(policy: policy);
          expect(saved.requirePlateClear, policy);
          expect((await row()).requirePlateClear, policy);
          expect(
            (await row()).servesRequirePlateClear,
            isTrue,
            reason: 'a null policy is still a key the row carries',
          );
        }
      });

      test(
        'an older server sends no key, so the app offers no select',
        () async {
          if (printer.servesRequirePlateClear) {
            return markTestSkipped('the server knows #2860');
          }
          expect(printer.requirePlateClear, isNull);
        },
      );
    });

    group('plate changer', () {
      test('a capacity starts full, and an unchanged one repeated on every '
          'save does not reset the count', () async {
        if (!printer.servesPlateChanger) {
          return markTestSkipped('the server predates #3575');
        }
        final first = await save(capacity: 10);
        expect(first.plateCapacity, 10);
        expect(first.platesRemaining, 10, reason: 'it starts full');

        await setRemaining(3);
        // What every save of the edit form does: the capacity goes out again.
        final again = await save();
        expect(again.plateCapacity, 10);
        expect(
          again.platesRemaining,
          3,
          reason: 'a rename must not look like a refill',
        );
      });

      test(
        'a save that leaves the capacity out keeps both it and the count',
        () async {
          if (!printer.servesPlateChanger) {
            return markTestSkipped('the server predates #3575');
          }
          await save(capacity: 10);
          await setRemaining(4);

          // What the edit form sends when the changer was not touched.
          final current = await row();
          final saved = await printers.updatePrinter(
            current.id,
            saveOf(
              current,
              served: current.servedKeys.difference({
                PrinterKey.plateCapacity,
                PrinterKey.plateChangerShowCount,
              }),
            ),
          );

          expect(saved.plateCapacity, 10);
          expect(saved.platesRemaining, 4);
        },
      );

      test('a lowered capacity clamps the count, none clears it', () async {
        if (!printer.servesPlateChanger) {
          return markTestSkipped('the server predates #3575');
        }
        await save(capacity: 10);
        await setRemaining(8);

        expect((await save(capacity: 5)).platesRemaining, 5);

        final off = await save(capacity: null);
        expect(off.plateCapacity, isNull);
        expect(off.platesRemaining, isNull);
        expect(off.servesPlateChanger, isTrue);
      });

      test('refill puts the count back to the capacity', () async {
        if (!printer.servesPlateChanger) {
          return markTestSkipped('the server predates #3575');
        }
        await save(capacity: 10);
        await setRemaining(0);

        await commands.refillPlates(printer.id);

        expect((await row()).platesRemaining, 10);
      });

      test('refill with no capacity is refused, which is why the app offers '
          'it only for a saved one', () async {
        if (!printer.servesPlateChanger) {
          return markTestSkipped('the server predates #3575');
        }
        await save(capacity: null);

        final res = await dio.post<dynamic>(
          Endpoints.printerRefillPlates(printer.id),
          options: Options(validateStatus: (_) => true),
        );

        expect(res.statusCode, 400);
      });

      test('the bounds the form checks are the server\'s', () async {
        if (!printer.servesPlateChanger) {
          return markTestSkipped('the server predates #3575');
        }
        for (final bad in [0, 1000, -1]) {
          final res = await dio.patch<dynamic>(
            Endpoints.printer(printer.id),
            data: {'plate_capacity': bad},
            options: Options(validateStatus: (_) => true),
          );
          expect(res.statusCode, 422, reason: '$bad');
        }
      });

      test('the save the edit form sends is stored and read back', () async {
        if (!printer.servesPlateChanger) {
          return markTestSkipped('the server predates #3575');
        }
        await save(capacity: null, showCount: true);
        final current = await row();
        final [answer] = await replayWrites(
          dio,
          recordedWrites('printer_plate_changer_save'),
          item: current.id,
          // The recording is the demo's X1 Carbon; the rest of the body is this
          // server's own printer, so the replay changes only the plate fields.
          ids: {
            'name': current.name,
            'ip_address': current.ipAddress,
            'model': current.model,
            'location': current.location,
            'auto_archive': current.autoArchive,
            'is_active': current.isActive,
            'wear_cost_per_hour': current.wearCostPerHour,
          },
        );
        expect(answer.statusCode, 200, reason: '${answer.data}');

        final stored = await row();
        expect(stored.plateCapacity, 10);
        expect(stored.plateChangerShowCount, isFalse);
        expect(stored.requirePlateClear, isNull);
      });

      test(
        'an older server sends no key, so the app offers no changer',
        () async {
          if (printer.servesPlateChanger) {
            return markTestSkipped('the server knows #3575');
          }
          expect(printer.plateCapacity, isNull);
          expect(printer.platesLeft, isNull);
        },
      );
    });
  });
}
