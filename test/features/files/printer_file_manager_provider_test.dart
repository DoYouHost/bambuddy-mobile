import 'package:bambuddy_mobile/core/models/printer.dart';
import 'package:bambuddy_mobile/core/models/printer_file.dart';
import 'package:bambuddy_mobile/core/printers/printer_traits.dart';
import 'package:bambuddy_mobile/data/printer_files_repository.dart';
import 'package:bambuddy_mobile/features/files/printer_file_manager_screen.dart';
import 'package:bambuddy_mobile/providers.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers.dart';

class _Repo extends PrinterFilesRepository {
  _Repo() : super(Dio());

  @override
  Future<PrinterFileListing> listFiles(int printerId, String path) async =>
      const PrinterFileListing(
        files: [
          PrinterFile(
            name: 'part.gcode',
            path: '/part.gcode',
            isDirectory: false,
            size: 29,
          ),
        ],
      );

  @override
  Future<PrinterStorage> fetchStorage(int printerId) async =>
      const PrinterStorage();
}

/// What the file manager offers to do with a selected file, by provider: the
/// server's route has to have a method on the client behind it, or it answers a
/// bare 500 (delete on a Moonraker) or a 404 for a file that is there (download
/// on a Prusa Connect or an Elegoo).
void main() {
  Future<void> open(WidgetTester tester, String? provider) async {
    await pumpPhone(
      tester,
      PrinterFileManagerScreen(
        printerId: 1,
        printerName: 'P',
        traits: provider == null
            ? null
            : traitsOf(
                Printer.fromJson({'id': 1, 'name': 'P', 'provider': provider}),
                null,
              ),
      ),
      overrides: [printerFilesRepositoryProvider.overrideWithValue(_Repo())],
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('part.gcode'));
    await tester.pumpAndSettle();
  }

  for (final (provider, download, delete) in [
    (null, true, true),
    ('bambu', true, true),
    ('octoprint', true, true),
    ('prusalink', true, true),
    ('klipper', true, false),
    ('mainsail', true, false),
    ('fluidd', true, false),
    ('elegoo_sdcp', false, false),
    ('prusaconnect', false, false),
  ]) {
    testWidgets(
      '${provider ?? 'no traits'}: download $download, delete $delete',
      (tester) async {
        await open(tester, provider);
        expect(
          byLogId('printer_files.download'),
          download ? findsOneWidget : findsNothing,
        );
        expect(
          byLogId('printer_files.delete'),
          delete ? findsOneWidget : findsNothing,
        );
      },
    );
  }
}
