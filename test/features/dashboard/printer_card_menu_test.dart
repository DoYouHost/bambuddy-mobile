import 'package:bambuddy_mobile/core/models/current_user.dart';
import 'package:bambuddy_mobile/core/models/printer.dart';
import 'package:bambuddy_mobile/core/models/printer_status.dart';
import 'package:bambuddy_mobile/core/models/smart_plug.dart';
import 'package:bambuddy_mobile/core/settings/server_profile.dart';
import 'package:bambuddy_mobile/core/settings/printer_card_layout.dart';
import 'package:bambuddy_mobile/core/theme/dash_theme.dart';
import 'package:bambuddy_mobile/data/printers_repository.dart';
import 'package:bambuddy_mobile/features/camera/camera_access.dart';
import 'package:bambuddy_mobile/features/camera/plate_check_screen.dart';
import 'package:bambuddy_mobile/features/dashboard/add_printer_screen.dart';
import 'package:bambuddy_mobile/features/dashboard/smart_plugs_providers.dart';
import 'package:bambuddy_mobile/features/dashboard/widgets/printer_card.dart';
import 'package:bambuddy_mobile/features/files/printer_file_manager_screen.dart';
import 'package:bambuddy_mobile/providers.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers.dart';

PrinterWithStatus _item({
  bool connected = true,
  bool? checks = true,
  Map<String, Object?> row = const {},
}) => PrinterWithStatus(
  printer: Printer.fromJson({
    'id': 1,
    'name': 'H2D',
    'model': 'H2D',
    'plate_detection_enabled': ?checks,
    ...row,
  }),
  status: PrinterStatus(id: 1, connected: connected, state: 'IDLE'),
);

final _menu = byLogId('printer.menu');
final _plate = byLogId('printer.plate_check');
final _files = byLogId('printer.files');
final _edit = byLogId('printer.menu_edit');

class _Plug extends SmartPlugsNotifier {
  @override
  SmartPlugsState build() => const SmartPlugsState(
    plugs: [
      SmartPlug(
        id: 10,
        name: 'Szafa',
        printerId: 1,
        enabled: true,
        showOnPrinterCard: true,
      ),
    ],
  );
}

void main() {
  for (final layout in PrinterCardLayout.values) {
    group('the ${layout.name} card', () {
      Future<void> pump(
        WidgetTester tester,
        PrinterWithStatus item, {
        bool apiKey = false,
        double scale = 1,
        double width = 360,
        List<Override> extra = const [],
      }) async {
        useLogicalWindow(tester, Size(width, 1600));
        await tester.pumpWidget(
          ProviderScope(
            retry: neverRetry,
            overrides: layerOverrides(
              [
                fakeServerProfileOverride(
                  authMode: apiKey ? AuthMode.apiKey : AuthMode.none,
                ),
                inventoryBackendOverride(),
                mediaAuthOverride(),
                ...inertPrinterCardOverrides,
              ],
              [printerCardLayoutOverride(layout), ...extra],
            ),
            child: plApp(
              Scaffold(
                body: SingleChildScrollView(child: PrinterCard(item: item)),
              ),
              builder: textScaled(scale),
            ),
          ),
        );
        await tester.pump(const Duration(seconds: 1));
      }

      Future<void> open(WidgetTester tester) async {
        await tester.tap(_menu);
        await tester.pump();
        await tester.pump(const Duration(seconds: 1));
      }

      bool enabled(WidgetTester tester, Finder row) => tester
          .widget<PopupMenuItem<dynamic>>(
            find.ancestor(
              of: row,
              matching: find.byWidgetPredicate((w) => w is PopupMenuItem),
            ),
          )
          .enabled;

      Finder said(Finder row, String text) =>
          find.descendant(of: row, matching: find.text(text));

      for (final (label, row, screen) in [
        ('the plate check', _plate, PlateCheckScreen),
        ('the files', _files, PrinterFileManagerScreen),
        ('the edit form', _edit, AddPrinterScreen),
      ]) {
        testWidgets('opens $label', (tester) async {
          await pump(tester, _item());
          await open(tester);
          await tester.tap(row);
          await tester.pump();
          await tester.pump(const Duration(seconds: 1));

          expect(find.byType(screen), findsOneWidget);
          // Whatever the opened screen had scheduled.
          await tester.pumpWidget(const SizedBox.shrink());
          await tester.pump(const Duration(minutes: 1));
        });
      }

      testWidgets(
        'stays when the printer goes quiet, before the card says so',
        (tester) async {
          await pump(tester, _item());
          await pump(tester, _item(connected: false));
          expect(offlineGlyph, findsNothing);
          await open(tester);
          expect(enabled(tester, _edit), isTrue);
          expect(enabled(tester, _files), isFalse);
          await tester.pumpWidget(const SizedBox.shrink());
          await tester.pump(const Duration(minutes: 1));
        },
      );

      testWidgets('says whose it is', (tester) async {
        final item = _item();
        await pump(tester, item);
        expect(
          find.byTooltip('${pl.controllerPrintMore}, ${item.printer.name}'),
          findsOneWidget,
        );
      });

      testWidgets('says whether the plate is checked', (tester) async {
        for (final (checks, word) in [
          (true, pl.editPrinterPlateClearOn),
          (false, pl.editPrinterPlateClearOff),
        ]) {
          await pump(tester, _item(checks: checks));
          await open(tester);
          expect(said(_plate, word), findsOneWidget);
          await tester.pumpWidget(const SizedBox.shrink());
        }
      });

      testWidgets('has no plate check on a server that has none', (
        tester,
      ) async {
        await pump(tester, _item(checks: null));
        await open(tester);

        expect(_plate, findsNothing);
        expect(_files, findsOneWidget);
        expect(_edit, findsOneWidget);
      });

      testWidgets(
        'closes the plate check without the whole camera permission',
        (tester) async {
          await pump(
            tester,
            _item(),
            extra: [
              permissionProvider(
                Permissions.cameraView,
              ).overrideWithValue(false),
              // The live view of the account's own print is open all the same.
              cameraAccessProvider(1).overrideWithValue(CameraAccess.allowed),
            ],
          );
          await open(tester);

          expect(enabled(tester, _plate), isFalse);
          expect(said(_plate, pl.cameraNoPermission), findsOneWidget);
          expect(enabled(tester, _files), isTrue);
        },
      );

      testWidgets('leaves an offline printer its edit form', (tester) async {
        await pump(tester, _item(connected: false));
        await open(tester);

        for (final row in [_plate, _files]) {
          expect(enabled(tester, row), isFalse);
          expect(said(row, pl.notifOfflineTitle), findsOneWidget);
        }
        expect(enabled(tester, _edit), isTrue);
      });

      testWidgets('is the files button for a session that may not change '
          'printers', (tester) async {
        await pump(tester, _item(), apiKey: true);

        expect(_menu, findsNothing);
        await tester.tap(_files);
        await tester.pump();
        await tester.pump(const Duration(seconds: 1));
        expect(find.byType(PrinterFileManagerScreen), findsOneWidget);
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump(const Duration(minutes: 1));
      });

      testWidgets('fits a narrow pane beside a plug, offline', (tester) async {
        for (final width in [220.0, 260.0, 360.0]) {
          for (final scale in [1.0, ...testTextScales]) {
            await pump(
              tester,
              _item(connected: false),
              scale: scale,
              width: width,
              extra: [smartPlugsProvider.overrideWith(_Plug.new)],
            );
            expect(tester.takeException(), isNull, reason: '$width at $scale');
            expect(_menu.hitTestable(), findsOneWidget);
            final plug = byLogId('printer.smart_plug');
            expect(plug.hitTestable(), findsOneWidget);
            final (a, b) = (tester.getRect(plug), tester.getRect(_menu));
            if (width == 220) {
              expect(a.right, b.right, reason: 'one under the other');
            } else if (width == 360) {
              expect(b.left - a.right, DashSpace.sm);
            }
            await tester.pumpWidget(const SizedBox.shrink());
          }
        }
      });

      testWidgets('is not there for that session once the printer is offline', (
        tester,
      ) async {
        await pump(tester, _item(connected: false), apiKey: true);

        expect(_menu, findsNothing);
        expect(_files, findsNothing);
      });

      for (final scale in testTextScales) {
        testWidgets('fits a 360 dp phone at text $scale, open', (tester) async {
          for (final connected in [true, false]) {
            await pump(tester, _item(connected: connected), scale: scale);
            final button = tester.getSize(_menu);
            expect(button.width, greaterThanOrEqualTo(48));
            expect(button.height, greaterThanOrEqualTo(48));
            await open(tester);
            expect(_edit, findsOneWidget);
            await tester.pumpWidget(const SizedBox.shrink());
          }
        });
      }
    });
  }
}
