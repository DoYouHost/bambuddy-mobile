import 'package:bambuddy_mobile/core/ams/color_names.dart';
import 'package:bambuddy_mobile/core/format/duration_format.dart';
import 'package:bambuddy_mobile/core/models/plate_list.dart';
import 'package:bambuddy_mobile/core/models/queue_item.dart';
import 'package:bambuddy_mobile/features/common/color_catalog.dart';
import 'package:bambuddy_mobile/features/queue/queue_card.dart';
import 'package:bambuddy_mobile/features/queue/queue_providers.dart';
import 'package:bambuddy_mobile/features/queue/queue_screen.dart';
import 'package:bambuddy_mobile/features/slicer/slice_providers.dart';
import 'package:bambuddy_mobile/providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers.dart';
import 'queue_fakes.dart';

/// The web lists each model's time in a tooltip of a job's time (#3823); the
/// phone opens the same list from the time, which is a button.
void main() {
  Map<String, dynamic> version(
    String model,
    int file, {
    Object? seconds = 1500,
    bool available = true,
  }) => {
    'library_file_id': file,
    'filename': '$model.gcode.3mf',
    'target_model': model,
    'position': file,
    'print_time_seconds': seconds,
    'file_available': available,
  };

  QueueItem job(List<Map<String, dynamic>> variants, {int? printerId}) =>
      QueueItem.fromJson({
        'id': 5,
        'position': 1,
        'status': 'pending',
        'printer_id': printerId,
        'print_time_seconds': 2700,
        'library_file_name': 'clip',
        'variants': variants,
      });

  Future<void> open(
    WidgetTester tester,
    QueueItem item, {
    double scale = 1,
    double dp = 1200,
  }) async {
    usePhoneWindow(tester, dp: dp);
    await tester.pumpWidget(
      ProviderScope(
        retry: neverRetry,
        overrides: [
          fakeServerProfileOverride(),
          currentUserOverride(null),
          plateListProvider.overrideWith(
            (ref, source) async => PlateList.fromJson({
              'is_multi_plate': false,
              'plates': const [],
            }),
          ),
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

  final differing = job([version('P1S', 1), version('X1C', 2, seconds: 2700)]);

  for (final scale in testTextScales) {
    testWidgets('tapping the time lists each model\'s time, at $scale text', (
      tester,
    ) async {
      await open(tester, differing, scale: scale);

      await tester.tap(byLogId('queue.times'));
      await tester.pumpAndSettle();

      expect(find.text(pl.queueTimesTitle), findsOneWidget);
      expect(find.text('P1S'), findsOneWidget);
      expect(find.text('X1C'), findsOneWidget);
      expect(find.text(formatMinutes(pl, 25)), findsOneWidget);
      // The card behind says "up to" the longest, the sheet each one's.
      expect(find.text(formatMinutes(pl, 45)), findsOneWidget);
    });

    testWidgets('the time is a 48 dp target, at $scale text', (tester) async {
      await open(tester, differing, scale: scale);

      final size = tester.getSize(byLogId('queue.times'));
      expect(size.height, greaterThanOrEqualTo(48));
      expect(size.width, greaterThanOrEqualTo(48));
    });
  }

  testWidgets('a screen reader meets it as a button named by the time', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await open(tester, differing);

    expect(
      tester.getSemantics(byLogId('queue.times')),
      matchesSemantics(
        label: pl.queueTimeUpTo(formatMinutes(pl, 45)),
        hint: pl.queueTimesTitle,
        isButton: true,
        hasTapAction: true,
        hasEnabledState: false,
      ),
    );
    handle.dispose();
  });

  testWidgets('a time under a minute is read in seconds, not as 0 minutes', (
    tester,
  ) async {
    await open(
      tester,
      QueueItem.fromJson({
        'id': 5,
        'position': 1,
        'status': 'pending',
        'print_time_seconds': 45,
        'library_file_name': 'clip',
        'variants': [
          version('P1S', 1, seconds: 30),
          version('X1C', 2, seconds: 45),
        ],
      }),
    );

    expect(find.textContaining(pl.durationSeconds(45)), findsOneWidget);
    await tester.tap(byLogId('queue.times'));
    await tester.pumpAndSettle();
    expect(find.text(pl.durationSeconds(30)), findsOneWidget);
    expect(find.textContaining(formatMinutes(pl, 0)), findsNothing);
  });

  testWidgets('read aloud, the facts do not dangle a dot beside the button', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await open(
      tester,
      QueueItem.fromJson({
        'id': 5,
        'position': 1,
        'status': 'pending',
        'print_time_seconds': 2700,
        'library_file_name': 'clip',
        'variants': [version('P1S', 1), version('X1C', 2, seconds: 2700)],
        'archive_has_slicer_ams_mapping': true,
      }),
    );

    final facts = find.byWidgetPredicate(
      (w) => w is Text && w.textSpan != null && w.style?.fontFamily != null,
    );
    for (final node
        in tester
            .getSemantics(facts.first)
            .getSemanticsData()
            .label
            .split('\n')) {
      expect(node, isNot(contains('·')));
    }
    handle.dispose();
  });

  testWidgets('a version with no time says so with a dash', (tester) async {
    await open(
      tester,
      job([version('P1S', 1), version('X1C', 2, seconds: null)]),
    );

    await tester.tap(byLogId('queue.times'));
    await tester.pumpAndSettle();

    expect(find.text('—'), findsOneWidget);
  });

  testWidgets('a version whose file is gone is not listed', (tester) async {
    await open(
      tester,
      job([
        version('P1S', 1),
        version('X1C', 2, seconds: 2700),
        version('A1', 3, seconds: 60, available: false),
      ]),
    );

    await tester.tap(byLogId('queue.times'));
    await tester.pumpAndSettle();

    expect(find.text('A1'), findsNothing);
  });

  testWidgets('versions of one length still list them, as the web does', (
    tester,
  ) async {
    await open(tester, job([version('P1S', 1), version('X1C', 2)]));

    await tester.tap(byLogId('queue.times'));
    await tester.pumpAndSettle();

    expect(find.text(formatMinutes(pl, 25)), findsNWidgets(2));
  });

  testWidgets('a double tap opens one sheet', (tester) async {
    await open(tester, differing);

    await tester.tap(byLogId('queue.times'));
    await tester.pump(const Duration(milliseconds: 30));
    await tester.tap(byLogId('queue.times'), warnIfMissed: false);
    await tester.pumpAndSettle();

    // The second tap lands on the scrim and closes it, as on every sheet; what
    // must never happen is two sheets stacked.
    expect(
      find.text(pl.queueTimesTitle).evaluate().length,
      lessThanOrEqualTo(1),
    );
  });

  group('a job that has nothing to list', () {
    testWidgets('an ordinary job has a plain time', (tester) async {
      await open(tester, job(const []));

      expect(byLogId('queue.times'), findsNothing);
    });

    testWidgets('a job a printer has taken has its own time', (tester) async {
      await open(tester, job([version('P1S', 1)], printerId: 3));

      expect(byLogId('queue.times'), findsNothing);
    });

    testWidgets('versions with no time at all leave nothing to open', (
      tester,
    ) async {
      await open(
        tester,
        job([version('P1S', 1, seconds: null), version('X1C', 2, seconds: 0)]),
      );

      expect(byLogId('queue.times'), findsNothing);
    });
  });

  group('on a crowded card', () {
    // A staged job offered in four models: the facts alone fill two lines
    // before the time.
    final crowded = QueueItem.fromJson({
      'id': 5,
      'position': 1,
      'status': 'pending',
      'manual_start': true,
      'clears_plate': true,
      'print_time_seconds': 2700,
      'library_file_name': 'clip',
      'variants': [
        version('X1C', 1),
        version('P1S', 2, seconds: 2700),
        version('H2D', 3, seconds: 900),
        version('A1', 4, seconds: 600),
      ],
    });

    for (final scale in testTextScales) {
      testWidgets('the time is still there to tap, at $scale text', (
        tester,
      ) async {
        await open(tester, crowded, scale: scale, dp: 411);

        // A cut-off inline child is never laid out: its rect is NaN.
        final rect = tester.getRect(byLogId('queue.times'));
        expect(rect.isFinite, isTrue);
        expect(rect.height, greaterThanOrEqualTo(48));
        await tester.tap(byLogId('queue.times'));
        await tester.pumpAndSettle();
        expect(find.text(pl.queueTimesTitle), findsOneWidget);
      });
    }

    testWidgets('a screen reader still hears the status and the plate clear', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await open(tester, crowded, dp: 411);

      final labels = [
        for (final node in [
          tester.getSemantics(find.text('clip')),
          tester.getSemantics(find.byIcon(Icons.layers_clear_outlined)),
        ])
          node.label,
      ].join(' | ');
      expect(labels, contains(pl.queueStatusPending));
      expect(labels, contains(pl.queueOptClearsPlate));
      handle.dispose();
    });
  });

  testWidgets('while picking, a tap on the time ticks the card', (
    tester,
  ) async {
    final other = QueueItem.fromJson({
      'id': 6,
      'position': 2,
      'status': 'pending',
      'library_file_name': 'other',
    });
    usePhoneWindow(tester);
    await tester.pumpWidget(
      ProviderScope(
        retry: neverRetry,
        overrides: [
          inertQueueOrder,
          queueProvider.overrideWith(() => FakeQueue([differing, other])),
          noServerProfileOverride,
        ],
        child: plApp(const QueueScreen()),
      ),
    );
    await tester.pumpAndSettle();
    await tester.longPress(find.text('other'));
    await tester.pumpAndSettle();
    expect(find.text(pl.queueSelectedCount(1)), findsOneWidget);

    await tester.tap(byLogId('queue.times'));
    await tester.pumpAndSettle();

    expect(find.text(pl.queueTimesTitle), findsNothing);
    expect(find.text(pl.queueSelectedCount(2)), findsOneWidget);
  });

  testWidgets('while picking, a screen reader does not meet a button there', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    final other = QueueItem.fromJson({
      'id': 6,
      'position': 2,
      'status': 'pending',
      'library_file_name': 'other',
    });
    usePhoneWindow(tester);
    await tester.pumpWidget(
      ProviderScope(
        retry: neverRetry,
        overrides: [
          inertQueueOrder,
          queueProvider.overrideWith(() => FakeQueue([differing, other])),
          noServerProfileOverride,
        ],
        child: plApp(const QueueScreen()),
      ),
    );
    await tester.pumpAndSettle();
    expect(
      tester.getSemantics(byLogId('queue.times')).flagsCollection.isButton,
      isTrue,
    );

    await tester.longPress(find.text('other'));
    await tester.pumpAndSettle();

    // The card is one stop that the selection ticks, as every other card is:
    // the time is read inside it, and is not a node of its own.
    expect(byLogId('queue.times'), findsOneWidget);
    expect(
      find.bySemanticsLabel(
        RegExp('^clip, .*${RegExp.escape(formatMinutes(pl, 45))}'),
      ),
      findsOneWidget,
    );
    handle.dispose();
  });
}
