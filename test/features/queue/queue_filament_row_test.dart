import 'package:bambuddy_mobile/core/models/plate_list.dart';
import 'package:bambuddy_mobile/core/models/printer_status.dart';
import 'package:bambuddy_mobile/core/models/queue_item.dart';
import 'package:bambuddy_mobile/features/dashboard/ws_providers.dart';
import 'package:bambuddy_mobile/features/queue/queue_filament_row.dart';
import 'package:bambuddy_mobile/features/queue/queue_filaments.dart';
import 'package:bambuddy_mobile/features/queue/queue_providers.dart';
import 'package:bambuddy_mobile/features/queue/queue_screen.dart';
import 'package:bambuddy_mobile/features/slicer/slice_providers.dart';
import 'package:bambuddy_mobile/providers.dart';
import 'package:flutter/painting.dart' show Size;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers.dart';
import 'queue_fakes.dart';

class _Statuses extends PrinterStatusesNotifier {
  @override
  Map<int, PrinterStatus> build() => {
    1: const PrinterStatus(
      id: 1,
      connected: true,
      ams: [
        AmsUnit(
          id: 0,
          trays: [
            AmsTray(id: 0, state: 11, trayType: 'PETG', trayColor: '0000FFFF'),
            AmsTray(id: 1, state: 9),
          ],
        ),
      ],
    ),
  };
}

/// Slot 1 mapped to A1 (PETG), slot 2 to A2, which the printer reports empty.
final _item = QueueItem.fromJson({
  'id': 7,
  'position': 1,
  'status': 'pending',
  'printer_id': 1,
  'printer_name': 'X1 Carbon',
  'archive_id': 42,
  'archive_name': 'Headphone hanger',
  'ams_mapping': [0, 1],
});

const _plates = PlateList(
  plates: [
    PlateInfo(
      index: 1,
      filaments: [
        (
          type: 'PLA',
          color: '#FF0000',
          slotId: 1,
          usedGrams: 20,
          usedInPlate: true,
        ),
        (
          type: 'PLA',
          color: '#FFFFFF',
          slotId: 2,
          usedGrams: 5,
          usedInPlate: true,
        ),
      ],
    ),
  ],
);

void main() {
  for (final scale in testTextScales) {
    testWidgets('a queue row lists its filaments as one capsule, an empty tray '
        'flagged, at text scale $scale', (tester) async {
      final semantics = tester.ensureSemantics();
      usePhoneWindow(tester);
      tester.platformDispatcher.textScaleFactorTestValue = scale;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await tester.pumpWidget(
        ProviderScope(
          retry: neverRetry,
          overrides: [
            inertQueueOrder,
            queueProvider.overrideWith(() => FakeQueue([_item])),
            noServerProfileOverride,
            printerStatusesProvider.overrideWith(_Statuses.new),
            plateListProvider.overrideWith((ref, key) async => _plates),
          ],
          child: plApp(const QueueScreen()),
        ),
      );
      await tester.pumpAndSettle();
      // An overflow is a FlutterError, which fails the test on its own.

      // Drawn: the materials and the count of empty trays, one capsule.
      expect(
        find.textContaining('PETG · ${pl.traySlotEmpty}', findRichText: true),
        findsOneWidget,
      );
      // Spoken: what the web's chips write, one filament each.
      expect(
        find.bySemanticsLabel(
          RegExp('A1 · PETG · .*, A2 · ${pl.traySlotEmpty} · '),
        ),
        findsOneWidget,
      );
      semantics.dispose();
    });
  }

  testWidgets(
    'six trays at 300% text on a 360 dp phone keep a material whole',
    (tester) async {
      useLogicalWindow(tester, const Size(360, 800));
      tester.platformDispatcher.textScaleFactorTestValue = extremeTextScale;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final unmapped = QueueItem.fromJson({
        'id': 8,
        'position': 1,
        'status': 'pending',
        'archive_id': 42,
        'archive_name': 'Hook',
      });
      final six = PlateList(
        plates: [
          PlateInfo(
            index: 1,
            filaments: [
              for (var i = 1; i <= 6; i++)
                (
                  type: 'PAHT-CF',
                  color: '#${(i * 40).toRadixString(16).padLeft(2, '0')}0000',
                  slotId: i,
                  usedGrams: 5.0,
                  usedInPlate: true,
                ),
            ],
          ),
        ],
      );
      await tester.pumpWidget(
        ProviderScope(
          retry: neverRetry,
          overrides: [
            inertQueueOrder,
            queueProvider.overrideWith(() => FakeQueue([unmapped])),
            noServerProfileOverride,
            plateListProvider.overrideWith((ref, key) async => six),
          ],
          child: plApp(const QueueScreen()),
        ),
      );
      await tester.pumpAndSettle();

      // The words wrap under the discs when they do not fit beside them: one
      // line, not a material broken across several beside a column of discs.
      final words = find.textContaining('PAHT-CF ×6', findRichText: true);
      expect(words, findsOneWidget);
      expect(tester.getSize(words).height, lessThan(60));
    },
  );

  testWidgets('a blank material is not spoken as an empty segment', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    usePhoneWindow(tester);
    final unmapped = QueueItem.fromJson({
      'id': 8,
      'position': 1,
      'status': 'pending',
      'archive_id': 42,
      'archive_name': 'Hook',
    });
    const blank = PlateList(
      plates: [
        PlateInfo(
          index: 1,
          filaments: [
            (
              type: ' ',
              color: '#FF0000',
              slotId: 1,
              usedGrams: 5.0,
              usedInPlate: true,
            ),
          ],
        ),
      ],
    );
    await tester.pumpWidget(
      ProviderScope(
        retry: neverRetry,
        overrides: [
          inertQueueOrder,
          queueProvider.overrideWith(() => FakeQueue([unmapped])),
          noServerProfileOverride,
          plateListProvider.overrideWith((ref, key) async => blank),
        ],
        child: plApp(const QueueScreen()),
      ),
    );
    await tester.pumpAndSettle();

    // The colour is spoken, so the check below is not passing on an empty label.
    expect(find.bySemanticsLabel(RegExp(pl.colorFamilyRed)), findsOneWidget);
    // One filament with a colour and no material has nothing to separate: a
    // blank type kept in the label leaves "  · Red", a segment dropped to an
    // empty string leaves " · Red". Either way there is a middot, and none
    // belongs here (no printer, no time, no slot).
    expect(find.bySemanticsLabel(RegExp('·')), findsNothing);
    semantics.dispose();
  });

  testWidgets('a job with no mapped tray speaks the material it draws', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    usePhoneWindow(tester);
    final unmapped = QueueItem.fromJson({
      'id': 8,
      'position': 1,
      'status': 'pending',
      'archive_id': 42,
      'archive_name': 'Headphone hanger',
    });
    await tester.pumpWidget(
      ProviderScope(
        retry: neverRetry,
        overrides: [
          inertQueueOrder,
          queueProvider.overrideWith(() => FakeQueue([unmapped])),
          noServerProfileOverride,
          plateListProvider.overrideWith((ref, key) async => _plates),
        ],
        child: plApp(const QueueScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.textContaining('PLA ×2', findRichText: true), findsOneWidget);
    expect(
      find.bySemanticsLabel(RegExp('PLA · [^,]+, PLA · ')),
      findsOneWidget,
    );
    semantics.dispose();
  });

  group('queueFilamentSummary', () {
    QueueFilament f(String type, {bool empty = false}) => (
      slotId: 1,
      type: type,
      color: '#FF0000',
      colorName: null,
      slotLabel: null,
      emptySlot: empty,
    );

    test('has nothing to say for no filaments', () {
      expect(queueFilamentSummary(const []), (materials: '', empty: 0));
    });

    test('counts a material that two trays hold, in order of first use', () {
      expect(
        queueFilamentSummary([
          f('PETG'),
          f('PLA'),
          f('PETG'),
          f('PLA'),
          f('PLA'),
        ]).materials,
        'PETG ×2 · PLA ×3',
      );
    });

    test('keeps an empty tray out of the materials and counts it', () {
      expect(
        queueFilamentSummary([
          f('PLA'),
          f('PLA', empty: true),
          f('ABS', empty: true),
        ]),
        (materials: 'PLA', empty: 2),
      );
    });

    test('passes over a filament with no material', () {
      expect(queueFilamentSummary([f(''), f(' '), f('TPU')]), (
        materials: 'TPU',
        empty: 0,
      ));
    });
  });
}
