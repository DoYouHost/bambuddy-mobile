// A Klipper restart in `setUp` and up to three slow answers a movement.
@Timeout(Duration(minutes: 5))
library;

import 'package:bambuddy_mobile/core/api/endpoints.dart';
import 'package:bambuddy_mobile/core/models/printer.dart';
import 'package:bambuddy_mobile/core/models/printer_provider.dart';
import 'package:bambuddy_mobile/core/printers/printer_traits.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import 'contract_harness.dart';

/// `PrinterTraits` says what a provider's route can do; this asks the routes. A
/// control the traits offer must be answered 200 by an idle printer, and one they
/// withhold must be refused or crash (4xx/5xx): if the server grows a method the
/// app has to read its row again before it offers the control. Run against the
/// simulated Klipper and the OctoPrint of `tool/contract_stack.sh up printbuddy`.
/// docs/10-server-contract-traps.md has the table this keeps true.
void main() {
  group('printbuddy controls', skip: flavorSkipReason('printbuddy'), () {
    late Dio dio;
    late List<Printer> printers;

    setUpAll(() async {
      dio = await authenticatedDio();
      // No connection is used twice: the server drops a keep-alive connection
      // after one of its bare 500s, and the next request on it (the nozzle and
      // the bed, after the speed) is never read. A zero idle timeout was not
      // enough, the pool hands it out before the timer runs.
      dio.options.persistentConnection = false;
      final res = await dio.get<List<dynamic>>(Endpoints.printers);
      printers = [
        for (final row in res.data!.cast<Map<String, dynamic>>())
          Printer.fromJson(row),
      ];
    });

    // The server resets the keep-alive connection after one of its bare 500s
    // (an unhandled `AttributeError`), so the request that follows one is asked
    // again on a new connection.
    Future<int?> send(int id, String method, String path) async {
      Future<int?> once() async => (await dio.request<Object>(
        '${Endpoints.printer(id)}/$path',
        options: Options(method: method, validateStatus: (_) => true),
      )).statusCode;
      try {
        return await once();
      } on DioException catch (e) {
        if (e.type != DioExceptionType.unknown) rethrow;
        return once();
      }
    }

    /// Asks again while Klipper is too slow to answer: a repeated jog moves a
    /// simulated axis twice, and only the status is asserted.
    Future<int?> call(Printer printer, String method, String path) async {
      for (var attempt = 1; ; attempt++) {
        final sent = Stopwatch()..start();
        final status = await send(printer.id, method, path);
        if (attempt == 3 ||
            printer.provider != PrinterProvider.klipper ||
            !moonrakerTimedOut(status, sent.elapsed)) {
          return status;
        }
      }
    }

    for (final provider in ['klipper', 'octoprint']) {
      group(provider, () {
        late Printer printer;
        late PrinterTraits traits;

        setUpAll(() {
          printer = printers.singleWhere((p) => p.provider.id == provider);
          traits = traitsOf(printer, null);
        });

        setUp(() async {
          if (provider == 'klipper') await recoverKlipper(dio, printer.id);
        });

        void agrees(String what, bool offered, int? status) {
          if (offered) {
            expect(
              status,
              200,
              reason: '$what is offered, so the route must take it',
            );
          } else {
            expect(
              status,
              greaterThanOrEqualTo(400),
              reason: '$what is withheld, so the route must not take it',
            );
          }
        }

        test('the speed', () async {
          agrees(
            'print-speed',
            traits.canSetSpeed,
            await call(printer, 'POST', 'print-speed?mode=2'),
          );
        });

        test('the list of objects', () async {
          agrees(
            'print/objects',
            traits.canSkipObjects,
            await call(printer, 'GET', 'print/objects'),
          );
        });

        test('the nozzle and the bed', () async {
          agrees(
            'temperature/nozzle',
            traits.canSetNozzleTemp,
            await call(printer, 'POST', 'temperature/nozzle?target=0'),
          );
          agrees(
            'temperature/bed',
            traits.canSetBedTemp,
            await call(printer, 'POST', 'temperature/bed?target=0'),
          );
        });

        test('the fans: the part fan, and no second auxiliary fan', () async {
          agrees(
            'fan part',
            traits.canSetFanOf('part'),
            await call(printer, 'POST', 'fan-speed?fan=part&speed=0'),
          );
          agrees(
            'fan aux2',
            traits.canSetFanOf('aux2'),
            await call(printer, 'POST', 'fan-speed?fan=aux2&speed=0'),
          );
        });

        test('the movement, once the axes are homed', () async {
          expect(traits.canSendGcode, isTrue);
          agrees(
            'home-axes',
            traits.canSendGcode,
            await call(printer, 'POST', 'home-axes?axes=all'),
          );
          for (final path in [
            'xy-jog?x=1&y=0',
            // Z+ and Z−, the sign sent as it is.
            'bed-jog?distance=1',
            'bed-jog?distance=-1',
            'extruder-jog?distance=1',
            'extrude?length=1',
            'disable-steppers',
          ]) {
            agrees(
              path,
              traits.canSendGcode,
              await call(printer, 'POST', path),
            );
          }
        });
      });
    }
  });
}
