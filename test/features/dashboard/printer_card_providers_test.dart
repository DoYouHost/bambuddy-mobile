import 'package:bambuddy_mobile/providers.dart';
import 'package:bambuddy_mobile/core/models/printer.dart';
import 'package:bambuddy_mobile/core/models/printer_status.dart';
import 'package:bambuddy_mobile/core/settings/printer_card_layout.dart';
import 'package:bambuddy_mobile/data/printers_repository.dart';
import 'package:bambuddy_mobile/features/dashboard/widgets/printer_card.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers.dart';

/// The dashboard card of a printer that is not a Bambu, on what a Printbuddy really
/// sends (`test/fixtures/printbuddy/`, captured from a live server — and a
/// constructed Snapmaker U1, see the README there). A Bambu's card is the standard
/// everywhere else; what this guards is that nothing Bambu-shaped is claimed for a
/// machine that has none of it: a chamber light, a door, an AMS, a fault panel.
Map<String, dynamic> _status(String name) =>
    readFixture('printbuddy/status_$name.json') as Map<String, dynamic>;

Map<String, dynamic> _row(String provider) =>
    (readFixture('printbuddy/printers_list.json') as List)
        .cast<Map<String, dynamic>>()
        .firstWhere((r) => r['provider'] == provider);

PrinterWithStatus _klipper() => PrinterWithStatus(
  printer: Printer.fromJson(_row('klipper')),
  status: PrinterStatus.fromJson(_status('klipper')),
);

PrinterWithStatus _octoprint() => PrinterWithStatus(
  printer: Printer.fromJson(_row('octoprint')),
  status: PrinterStatus.fromJson(_status('octoprint')),
);

PrinterWithStatus _bambu() => PrinterWithStatus(
  printer: Printer.fromJson(_row('bambu')),
  status: PrinterStatus.fromJson(_status('bambu')),
);

PrinterWithStatus _u1() => PrinterWithStatus(
  printer: Printer.fromJson(
    readFixture('printbuddy/printer_snapmaker_u1.json') as Map<String, dynamic>,
  ),
  status: PrinterStatus.fromJson(_status('snapmaker_u1')),
);

/// A provider this build has never heard of, on the Klipper's payload.
PrinterWithStatus _unknown() => PrinterWithStatus(
  printer: Printer.fromJson({..._row('klipper'), 'provider': 'acme_3000'}),
  status: PrinterStatus.fromJson(_status('klipper')),
);

Widget _card(
  PrinterWithStatus item, {
  PrinterCardLayout layout = PrinterCardLayout.standard,
  double textScale = 1,
}) => ProviderScope(
  retry: neverRetry,
  overrides: layerOverrides(
    [
      fakeServerProfileOverride(),
      mediaAuthOverride(),
      ...inertPrinterCardOverrides,
    ],
    [printerCardLayoutOverride(layout)],
  ),
  child: plApp(
    Scaffold(
      body: SingleChildScrollView(child: PrinterCard(item: item)),
    ),
    builder: textScaled(textScale),
  ),
);

Future<void> _pump(
  WidgetTester tester,
  PrinterWithStatus item, {
  PrinterCardLayout layout = PrinterCardLayout.standard,
  double textScale = 1,
  bool expand = false,
}) async {
  usePhoneWindow(tester, dp: 2400);
  await tester.pumpWidget(_card(item, layout: layout, textScale: textScale));
  await tester.pump(const Duration(milliseconds: 300));
  if (expand) {
    final toggle = find.text(pl.detailsShow);
    if (toggle.evaluate().isNotEmpty) {
      await tester.ensureVisible(toggle);
      await tester.tap(toggle);
    }
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 200));
    }
  }
}

void main() {
  for (final scale in [1.0, 1.5, 2.0]) {
    for (final layout in PrinterCardLayout.values) {
      group('${layout.name} card at ${(scale * 100).round()} % text', () {
        testWidgets(
          'a Klipper shows its state and temperatures, and nothing of a Bambu',
          (tester) async {
            await _pump(
              tester,
              _klipper(),
              layout: layout,
              textScale: scale,
              expand: true,
            );

            expect(find.text('Contract Klipper'), findsOneWidget);
            if (layout == PrinterCardLayout.standard) {
              expect(find.text('IDLE'), findsOneWidget);
            }
            expect(
              find.text('103°'),
              findsNWidgets(2),
              reason: 'nozzle and bed',
            );
            expect(
              find.text(pl.ctrlLight),
              findsNothing,
              reason: 'chamber_light_supported: false',
            );
            expect(find.text(pl.doorClosed.toUpperCase()), findsNothing);
            expect(find.text(pl.doorOpen.toUpperCase()), findsNothing);
            expect(find.textContaining('AMS'), findsNothing);
            expect(find.textContaining('HMS'), findsNothing);
            expect(tester.takeException(), isNull);
          },
        );

        testWidgets(
          'an OctoPrint is the same: a light nobody said it has is not offered',
          (tester) async {
            // `chamber_light_supported` is null here — "the provider does not say" —
            // which is not a light.
            await _pump(
              tester,
              _octoprint(),
              layout: layout,
              textScale: scale,
              expand: true,
            );

            expect(find.text('Contract OctoPrint'), findsOneWidget);
            if (layout == PrinterCardLayout.standard) {
              expect(find.text('IDLE'), findsOneWidget);
            }
            expect(find.text('21°'), findsNWidgets(2));
            expect(byLogId('controls.light'), findsNothing);
            expect(find.text(pl.doorClosed.toUpperCase()), findsNothing);
            expect(tester.takeException(), isNull);
          },
        );

        testWidgets(
          'a provider this build does not know is shown as what it reports',
          (tester) async {
            await _pump(
              tester,
              _unknown(),
              layout: layout,
              textScale: scale,
              expand: true,
            );

            if (layout == PrinterCardLayout.standard) {
              expect(find.text('IDLE'), findsOneWidget);
            }
            expect(find.text('103°'), findsNWidgets(2));
            expect(byLogId('controls.light'), findsNothing);
            expect(find.text(pl.doorClosed.toUpperCase()), findsNothing);
            expect(tester.takeException(), isNull);
          },
        );

        testWidgets(
          'a Bambu behind a Printbuddy keeps its light, its door and its AMS',
          (tester) async {
            await _pump(
              tester,
              _bambu(),
              layout: layout,
              textScale: scale,
              expand: true,
            );

            if (layout == PrinterCardLayout.standard) {
              expect(find.text('RUNNING'), findsOneWidget);
            }
            expect(byLogId('controls.light'), findsOneWidget);
            expect(find.text(pl.doorClosed.toUpperCase()), findsOneWidget);
            expect(find.text('AMS-A'), findsOneWidget);
            expect(tester.takeException(), isNull);
          },
        );

        testWidgets(
          'a Snapmaker U1 shows its four feeders, named as the server names them',
          (tester) async {
            await _pump(
              tester,
              _u1(),
              layout: layout,
              textScale: scale,
              expand: true,
            );

            // A heading, so the card writes it in capitals.
            expect(find.text('SNAPMAKER U1 FEEDERS'), findsOneWidget);
            expect(find.text('AMS-A'), findsNothing, reason: 'not a Bambu AMS');
            expect(find.text('Snapmaker PLA'), findsOneWidget);
            expect(find.text('PETG'), findsOneWidget);
            expect(find.text('Silk'), findsOneWidget);
            expect(byLogId('controls.light'), findsNothing);
            expect(tester.takeException(), isNull);
          },
        );
      });
    }
  }
}
