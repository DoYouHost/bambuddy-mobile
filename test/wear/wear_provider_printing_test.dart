import 'package:bambuddy_mobile/core/models/printer.dart';
import 'package:bambuddy_mobile/core/models/printer_status.dart';
import 'package:bambuddy_mobile/data/printers_repository.dart';
import 'package:bambuddy_mobile/providers.dart';
import 'package:bambuddy_mobile/wear/screens/wear_printer_control_screen.dart';
import 'package:bambuddy_mobile/wear/wear_providers.dart';
import 'package:bambuddy_mobile/wear/wear_transport.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers.dart';

/// A Klipper and an OctoPrint mid-print on the watch, from the payloads the
/// stand-ins really sent (`test/fixtures/printbuddy/status_*_printing.json`,
/// untouched): no layers (`0/0`), no time left, and `awaiting_plate_clear: true`
/// left over from an earlier job. What the wrist shows, and what a tap sends.
void main() {
  for (final provider in ['klipper', 'octoprint']) {
    group('a printing $provider', () {
      late Printer printer;
      late FakeWearTransport transport;

      Future<void> open(WidgetTester tester, {bool plateGate = true}) async {
        printer = Printer.fromJson(
          (readFixture('printbuddy/printers_list.json') as List)
              .cast<Map<String, dynamic>>()
              .firstWhere((r) => r['provider'] == provider),
        );
        transport = FakeWearTransport(
          fleet: WearFleet(
            printers: [
              PrinterWithStatus(
                printer: printer,
                status: PrinterStatus.fromJson(
                  readFixture('printbuddy/status_${provider}_printing.json')
                      as Map<String, dynamic>,
                ),
              ),
            ],
            queuePending: 0,
          ),
        );
        await pumpWear(
          tester,
          WearPrinterControlScreen(printerId: printer.id),
          face: wearFaceSmall,
          overrides: [
            noServerProfileOverride,
            wearTransportProvider.overrideWith(
              (ref) => HybridWearTransport(relay: transport),
            ),
            requirePlateClearProvider.overrideWithValue(
              AsyncValue.data(plateGate),
            ),
          ],
        );
      }

      testWidgets('shows the percent and no layers it does not have', (
        tester,
      ) async {
        await open(tester);

        expect(find.textContaining('2%'), findsOneWidget);
        expect(find.textContaining('0/0'), findsNothing);
      });

      testWidgets('offers Pause and Stop, and no plate to clear', (
        tester,
      ) async {
        await open(tester);

        await revealOnWatch(tester, find.text(pl.ctrlPause));
        expect(find.text(pl.ctrlPause), findsOneWidget);
        await revealOnWatch(tester, find.text(pl.ctrlStop));
        expect(find.text(pl.ctrlStop), findsOneWidget);
        // The flag an earlier job left is not a plate waiting during this one.
        expect(find.text(pl.wearClearPlate), findsNothing);
      });

      testWidgets('Pause sends the pause of this printer, and only that', (
        tester,
      ) async {
        await open(tester);

        await tapOnWatch(tester, find.text(pl.ctrlPause));
        for (var i = 0; i < 10; i++) {
          await tester.pump(const Duration(milliseconds: 100));
        }

        expect(transport.commands, ['pause:${printer.id}']);
      });

      testWidgets('Stop asks first, and then sends the stop', (tester) async {
        await open(tester);

        await tapOnWatch(tester, find.text(pl.ctrlStop));
        for (var i = 0; i < 10; i++) {
          await tester.pump(const Duration(milliseconds: 100));
        }
        expect(transport.commands, isEmpty, reason: 'nothing before the OK');
        expect(find.text(pl.ctrlStopConfirmTitle), findsOneWidget);

        await tester.tap(find.byIcon(Icons.check_rounded));
        for (var i = 0; i < 10; i++) {
          await tester.pump(const Duration(milliseconds: 100));
        }
        expect(transport.commands, ['stop:${printer.id}']);
      });
    });
  }
}
