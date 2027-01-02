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

/// What a card offers to do, by provider. The server answers a bare 500 to a
/// speed change or a skip-objects list on anything but a Bambu (the client has no
/// such method), so the card must not offer them; and a control the provider's
/// route does have must still be there. Statuses are the captured Klipper and
/// OctoPrint, made to print.
Map<String, dynamic> _row(String provider) =>
    (readFixture('printbuddy/printers_list.json') as List)
        .cast<Map<String, dynamic>>()
        .firstWhere((r) => r['provider'] == provider);

PrinterWithStatus _item(
  String rowProvider, {
  String? provider,
  String state = 'IDLE',
  int? fan,
  bool camera = false,
}) {
  final status = {
    ...readFixture('printbuddy/status_$rowProvider.json')
        as Map<String, dynamic>,
    'state': state,
    'connected': true,
    if (state == 'RUNNING') ...{
      'progress': 40.0,
      'subtask_name': 'part',
      'current_print': 'part.gcode',
      'layer_num': 10,
      'total_layers': 40,
      'remaining_time': 30,
    },
    'cooling_fan_speed': ?fan,
  };
  return PrinterWithStatus(
    printer: Printer.fromJson({
      ..._row(rowProvider),
      'provider': ?provider,
      if (camera) ...{
        'external_camera_enabled': true,
        'external_camera_url': 'http://cam.local/stream',
      },
    }),
    status: PrinterStatus.fromJson(status),
  );
}

Future<void> _pump(
  WidgetTester tester,
  PrinterWithStatus item, {
  required PrinterCardLayout layout,
  bool expand = false,
}) async {
  usePhoneWindow(tester, dp: 3000);
  await tester.pumpWidget(
    ProviderScope(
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
      ),
    ),
  );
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
  for (final layout in PrinterCardLayout.values) {
    group('${layout.name} card', () {
      group('while printing', () {
        for (final row in ['klipper', 'octoprint']) {
          testWidgets('a $row has pause and stop, no speed, no skip objects', (
            tester,
          ) async {
            await _pump(
              tester,
              _item(row, state: 'RUNNING'),
              layout: layout,
              expand: true,
            );
            expect(byLogId('controls.pause'), findsOneWidget);
            expect(byLogId('controls.stop'), findsOneWidget);
            expect(byLogId('controls.speed'), findsNothing);
            expect(byLogId('printer.skip_objects'), findsNothing);
          });
        }

        testWidgets('the card has no Details toggle with nothing under it', (
          tester,
        ) async {
          // A printing OctoPrint: no speed (Bambu only), nothing to move, no
          // fans, no AMS. An expander that opens on nothing is a dead button.
          if (layout != PrinterCardLayout.standard) return;
          await _pump(
            tester,
            _item('octoprint', state: 'RUNNING'),
            layout: layout,
          );
          expect(find.text(pl.detailsShow), findsNothing);
        });

        testWidgets('a Bambu keeps its speed and its skip objects', (
          tester,
        ) async {
          await _pump(
            tester,
            _item('bambu', state: 'RUNNING'),
            layout: layout,
            expand: true,
          );
          expect(byLogId('controls.speed'), findsOneWidget);
          expect(byLogId('printer.skip_objects'), findsOneWidget);
        });
      });

      group('a print in progress, as the stand-ins report it', () {
        // Captured from a Klipper and an OctoPrint mid-print, untouched: no
        // layers (`0/0`), no time left, a cover and an archive.
        for (final row in ['klipper', 'octoprint']) {
          testWidgets('$row: the file and the percent, no layers, no 0/0', (
            tester,
          ) async {
            final status = PrinterStatus.fromJson(
              readFixture('printbuddy/status_${row}_printing.json')
                  as Map<String, dynamic>,
            );
            await _pump(
              tester,
              PrinterWithStatus(
                printer: Printer.fromJson(_row(row)),
                status: status,
              ),
              layout: layout,
            );
            expect(find.textContaining('long4d.gcode'), findsWidgets);
            expect(find.text('0/0'), findsNothing);
            expect(find.textContaining('0 / 0'), findsNothing);
            expect(byLogId('controls.pause'), findsOneWidget);
            expect(byLogId('controls.stop'), findsOneWidget);
          });
        }
      });

      group('the files', () {
        for (final (provider, offered) in [
          ('klipper', true),
          ('octoprint', true),
          ('prusalink', true),
          ('elegoo_sdcp', true),
          ('prusaconnect', false),
        ]) {
          testWidgets(
            'of a $provider ${offered ? 'open' : 'have nothing behind them'}',
            (tester) async {
              await _pump(
                tester,
                _item('klipper', provider: provider),
                layout: layout,
                expand: true,
              );
              await tester.ensureVisible(byLogId('printer.menu'));
              await tester.tap(byLogId('printer.menu'));
              await tester.pumpAndSettle();
              expect(byLogId('printer.menu_edit'), findsOneWidget);
              expect(
                byLogId('printer.files'),
                offered ? findsOneWidget : findsNothing,
              );
            },
          );
        }
      });

      group('the camera', () {
        // The web's rule: a Klipper's or an OctoPrint's address is not a stream,
        // so the button is there only for a camera somebody set up.
        for (final row in ['klipper', 'octoprint']) {
          testWidgets('of a $row with none set up is closed, and says why', (
            tester,
          ) async {
            await _pump(tester, _item(row), layout: layout, expand: true);
            expect(find.byTooltip(pl.cameraNotSetUp), findsOneWidget);
            expect(find.byTooltip(pl.cameraTooltip), findsNothing);
          });

          testWidgets('of a $row with one set up opens', (tester) async {
            await _pump(
              tester,
              _item(row, camera: true),
              layout: layout,
              expand: true,
            );
            expect(find.byTooltip(pl.cameraTooltip), findsOneWidget);
            expect(find.byTooltip(pl.cameraNotSetUp), findsNothing);
          });
        }

        testWidgets('of a Bambu needs nothing set up', (tester) async {
          await _pump(tester, _item('bambu'), layout: layout, expand: true);
          expect(find.byTooltip(pl.cameraTooltip), findsOneWidget);
        });
      });

      group('while idle', () {
        testWidgets('a Klipper can be moved', (tester) async {
          await _pump(tester, _item('klipper'), layout: layout, expand: true);
          expect(byLogId('printer.move'), findsOneWidget);
        });

        testWidgets('its Z arrows are G-code\'s: Z+ and Z−, not up and down', (
          tester,
        ) async {
          await _pump(tester, _item('klipper'), layout: layout, expand: true);
          await tester.ensureVisible(byLogId('printer.move'));
          await tester.tap(byLogId('printer.move'));
          await tester.pumpAndSettle();
          expect(find.text('Z+'), findsOneWidget);
          expect(find.text('Z\u2212'), findsOneWidget);
          expect(find.text(pl.ctrlMoveZUp), findsNothing);
          expect(find.text(pl.ctrlMoveZNoModel), findsNothing);
        });

        testWidgets('a Bambu\'s say up and down', (tester) async {
          await _pump(tester, _item('bambu'), layout: layout, expand: true);
          await tester.ensureVisible(byLogId('printer.move'));
          await tester.tap(byLogId('printer.move'));
          await tester.pumpAndSettle();
          expect(find.text('Z+'), findsNothing);
        });

        testWidgets('an Elegoo, which takes no G-code, cannot', (tester) async {
          await _pump(
            tester,
            _item('klipper', provider: 'elegoo_sdcp'),
            layout: layout,
            expand: true,
          );
          expect(byLogId('printer.move'), findsNothing);
        });

        testWidgets('an unknown provider is offered no movement', (
          tester,
        ) async {
          await _pump(
            tester,
            _item('klipper', provider: 'acme_3000'),
            layout: layout,
            expand: true,
          );
          expect(byLogId('printer.move'), findsNothing);
        });

        Future<void> openNozzle(WidgetTester tester) async {
          // Where there is a history to show the tile opens a sheet whatever it
          // can do; what differs is whether the sheet can set anything.
          final tile = byLogId('printer.temperature_nozzle');
          await tester.ensureVisible(tile);
          await tester.tap(tile);
          await tester.pumpAndSettle();
        }

        testWidgets('the nozzle of a Klipper takes a target', (tester) async {
          await _pump(tester, _item('klipper'), layout: layout, expand: true);
          await openNozzle(tester);
          expect(byLogId('temperature.set'), findsOneWidget);
        });

        testWidgets(
          'an Elegoo\'s is a reading: its client has no route for it',
          (tester) async {
            await _pump(
              tester,
              _item('klipper', provider: 'elegoo_sdcp'),
              layout: layout,
              expand: true,
            );
            final tile = byLogId('printer.temperature_nozzle');
            if (tile.evaluate().isNotEmpty) {
              await openNozzle(tester);
            }
            expect(byLogId('temperature.set'), findsNothing);
          },
        );
      });
    });
  }

  group('the fans', () {
    testWidgets('a Klipper\'s part fan opens its sheet', (tester) async {
      await _pump(
        tester,
        _item('klipper', fan: 40),
        layout: PrinterCardLayout.standard,
        expand: true,
      );
      expect(find.text('40%'), findsOneWidget);
      expect(byLogId('printer.fan_part'), findsOneWidget);
    });

    testWidgets('a PrusaLink\'s is a reading: it has no fan route', (
      tester,
    ) async {
      await _pump(
        tester,
        _item('klipper', provider: 'prusalink', fan: 40),
        layout: PrinterCardLayout.standard,
        expand: true,
      );
      expect(find.text('40%'), findsOneWidget);
      expect(byLogId('printer.fan_part'), findsNothing);
    });

    testWidgets('a Bambu\'s fan opens its sheet as it always did', (
      tester,
    ) async {
      await _pump(
        tester,
        _item('bambu', fan: 40),
        layout: PrinterCardLayout.standard,
        expand: true,
      );
      expect(byLogId('printer.fan_part'), findsOneWidget);
    });
  });
}
