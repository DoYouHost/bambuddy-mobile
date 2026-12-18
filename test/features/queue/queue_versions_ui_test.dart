import 'package:bambuddy_mobile/core/ams/color_names.dart';
import 'package:bambuddy_mobile/core/models/plate_list.dart';
import 'package:bambuddy_mobile/features/common/color_catalog.dart';
import 'package:bambuddy_mobile/core/models/queue_item.dart';
import 'package:bambuddy_mobile/features/queue/queue_card.dart';
import 'package:bambuddy_mobile/features/queue/queue_edit_screen.dart';
import 'package:bambuddy_mobile/features/queue/queue_form_parts.dart';
import 'package:bambuddy_mobile/features/slicer/slice_providers.dart';
import 'package:bambuddy_mobile/providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../contract/sent_writes.dart';
import '../../helpers.dart';
import 'queue_form_harness.dart';

/// A job queued as several versions (server #3846), and the plate of an
/// ordinary job, on the card and on the edit screen.
void main() {
  PlateList plates(int count) => PlateList.fromJson({
    'is_multi_plate': count > 1,
    'plates': [
      for (var i = 1; i <= count; i++)
        {
          'index': i,
          'filaments': [
            {
              'slot_id': 1,
              'type': 'PLA',
              'color': '#FF0000',
              'used_grams': 5,
              'used_in_plate': true,
            },
          ],
        },
    ],
  });

  Map<String, dynamic> version(
    String model,
    int file,
    String colour, {
    int? plate,
    bool served = true,
  }) => {
    'library_file_id': file,
    'filename': '$model.gcode.3mf',
    'target_model': model,
    'position': file,
    if (served) ...{
      'plate_id': plate,
      'filament_overrides': [
        {
          'slot_id': 1,
          'type': model == 'P1S' ? 'PLA' : 'PETG',
          'color': colour,
        },
      ],
    },
  };

  QueueItem versions(
    String first,
    String second, {
    int? plate,
    bool served = true,
  }) => QueueItem.fromJson({
    'id': 5,
    'position': 1,
    'status': 'pending',
    'target_model': 'P1S',
    'library_file_name': 'clip',
    'variants': [
      version('P1S', 1, first, plate: plate, served: served),
      version('X1C', 2, second, plate: plate, served: served),
    ],
  });

  Future<void> openCard(
    WidgetTester tester,
    QueueItem item, {
    double scale = 1,
  }) async {
    usePhoneWindow(tester, dp: 1200);
    await tester.pumpWidget(
      ProviderScope(
        retry: neverRetry,
        overrides: [
          fakeServerProfileOverride(),
          currentUserOverride(null),
          plateListProvider.overrideWith((ref, source) async => plates(2)),
          colorNameCatalogProvider.overrideWith(
            (ref) async => ColorCatalog.empty,
          ),
        ],
        child: plApp(
          Scaffold(
            body: SingleChildScrollView(child: QueueCard(item: item)),
          ),
          builder: textScaled(scale),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  for (final scale in [1.0, 1.5, 2.0]) {
    testWidgets('versions that differ have a line each, at $scale', (
      tester,
    ) async {
      await openCard(
        tester,
        versions('#E8B923', '#2D7FF9', plate: 2),
        scale: scale,
      );

      final plate = pl.queueEditPlateSelected(2);
      expect(find.text('P1S · $plate'), findsOneWidget);
      expect(find.text('X1C · $plate'), findsOneWidget);
      expect(find.text('PLA'), findsOneWidget);
      expect(find.text('PETG'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('versions that agree look like one job', (tester) async {
    final item = QueueItem.fromJson({
      'id': 5,
      'position': 1,
      'status': 'pending',
      'variants': [
        version('P1S', 1, '#E8B923'),
        {...version('P1S', 2, '#e8b923'), 'target_model': 'X1C'},
      ],
    });
    await openCard(tester, item);

    expect(find.text('PLA'), findsOneWidget);
    expect(find.textContaining('X1C ·'), findsNothing);
  });

  testWidgets('a server that names no plate keeps the card as it was', (
    tester,
  ) async {
    await openCard(tester, versions('#E8B923', '#2D7FF9', served: false));

    expect(find.text('PLA'), findsNothing);
    expect(find.text('PETG'), findsNothing);
  });

  testWidgets("an ordinary job names its file's plate", (tester) async {
    QueueItem job(int? plate) => QueueItem.fromJson({
      'id': 5,
      'position': 1,
      'status': 'pending',
      'library_file_id': 9,
      'library_file_name': 'rack',
      'plate_id': plate,
    });
    await openCard(tester, job(2));
    expect(
      find.textContaining(pl.queueEditPlateSelected(2), findRichText: true),
      findsOneWidget,
    );

    await openCard(tester, job(null));
    expect(
      find.textContaining(pl.queueEditPlateSelected(2), findRichText: true),
      findsNothing,
    );
  });

  // Dispatch copies the picked version onto the row and keeps the list.
  testWidgets('a job already on a printer reads as that print', (tester) async {
    final item = QueueItem.fromJson({
      ...{
        'id': 5,
        'position': 1,
        'status': 'printing',
        'printer_id': 3,
        'printer_name': 'Garage',
        'library_file_id': 1,
        'plate_id': 2,
      },
      'variants': [
        version('P1S', 1, '#E8B923', plate: 2),
        version('X1C', 2, '#2D7FF9'),
      ],
    });
    await openCard(tester, item);

    expect(
      find.textContaining(
        'Garage · ${pl.queueEditPlateSelected(2)}',
        findRichText: true,
      ),
      findsOneWidget,
    );
    expect(
      find.textContaining(pl.queueAnyOfModels('P1S, X1C'), findRichText: true),
      findsNothing,
    );
    expect(find.textContaining('X1C'), findsNothing);
  });

  group('the edit screen', () {
    setUp(setUpQueueForm);

    Future<void> openEdit(
      WidgetTester tester,
      QueueItem item, {
      Set<String> snippets = const {},
    }) async {
      usePhoneWindow(tester, dp: 3000);
      await tester.pumpWidget(
        queueFormScreen(
          item,
          schedule: QueueScheduleType.queue,
          mode: QueueEditMode.edit,
          snippets: snippets,
          extra: [
            plateListProvider.overrideWith((ref, source) async => plates(2)),
            colorNameCatalogProvider.overrideWith(
              (ref) async => ColorCatalog.empty,
            ),
          ],
        ),
      );
      await tester.pumpAndSettle();
      // The save button waits for the server's settings, which no frame drives.
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();
    }

    testWidgets('lists the versions and offers no other target', (
      tester,
    ) async {
      await openEdit(tester, versions('#E8B923', '#2D7FF9', plate: 2));

      expect(find.text(pl.queueVersionsNote), findsOneWidget);
      expect(find.text('P1S.gcode.3mf'), findsOneWidget);
      expect(find.text('X1C.gcode.3mf'), findsOneWidget);
      expect(byLogId('queue_edit.target_mode'), findsNothing);
    });

    testWidgets('warns of a version with no G-code to inject', (tester) async {
      final item = QueueItem.fromJson({
        'id': 5,
        'position': 1,
        'status': 'pending',
        'target_model': 'P1S',
        'gcode_injection': true,
        'variants': [
          version('P1S', 1, '#E8B923'),
          version('X1C', 2, '#2D7FF9'),
        ],
      });
      await openEdit(tester, item, snippets: {'P1S'});

      expect(
        find.text(pl.queueEditGcodeInjectionNoSnippet('X1C')),
        findsWidgets,
      );
    });

    testWidgets("leaves the row's rack pick alone", (tester) async {
      final item = QueueItem.fromJson({
        'id': 5,
        'position': 1,
        'status': 'pending',
        'target_model': 'P1S',
        // Left by a version it was offered as and held from.
        'nozzle_rack_choice': {'1': 2},
        'variants': [
          version('P1S', 1, '#E8B923'),
          version('X1C', 2, '#2D7FF9'),
        ],
      });
      await openEdit(tester, item);

      await tester.tap(find.byType(QueueSubmitAction));
      await tester.pumpAndSettle();

      expect(capturedBody, isNot(contains('nozzle_rack_choice')));
    });

    testWidgets('saves without touching what the versions fix', (tester) async {
      await openEdit(tester, versions('#E8B923', '#2D7FF9'));

      await tester.tap(find.byType(QueueSubmitAction));
      await tester.pumpAndSettle();

      final body = capturedBody!;
      for (final key in [
        'printer_id',
        'target_model',
        'target_location',
        'filament_overrides',
        'ams_mapping',
        'plate_id',
      ]) {
        expect(body, isNot(contains(key)), reason: key);
      }
      expectSentAsRecorded('queue_versions_edit', writesOf(sentRequests));
    });
  });
}
