import 'package:bambuddy_mobile/core/ams/color_names.dart';
import 'package:bambuddy_mobile/core/format/duration_format.dart';
import 'package:bambuddy_mobile/core/models/plate_list.dart';
import 'package:bambuddy_mobile/core/models/queue_item.dart';
import 'package:bambuddy_mobile/features/common/color_catalog.dart';
import 'package:bambuddy_mobile/features/queue/queue_card.dart';
import 'package:bambuddy_mobile/features/queue/queue_item_view.dart';
import 'package:bambuddy_mobile/features/slicer/slice_providers.dart';
import 'package:bambuddy_mobile/providers.dart';
import 'package:bambuddy_mobile/wear/screens/wear_queue_screen.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers.dart';

/// A job offered in several versions shows the longest version's time until a
/// printer takes one (server #3823), and says "up to" when the versions differ.
void main() {
  Map<String, dynamic> version(
    String model,
    int file, {
    Object? seconds = 1500,
    bool? available,
  }) => {
    'library_file_id': file,
    'filename': '$model.gcode.3mf',
    'target_model': model,
    'position': file,
    if (seconds != 'absent') 'print_time_seconds': seconds,
    'file_available': ?available,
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

  group('printTimeIsUpTo', () {
    test('versions of different lengths make the time a maximum', () {
      expect(
        job([
          version('P1S', 1),
          version('X1C', 2, seconds: 2700),
        ]).printTimeIsUpTo,
        isTrue,
      );
    });

    test('versions of the same length make it exact', () {
      expect(
        job([version('P1S', 1), version('X1C', 2)]).printTimeIsUpTo,
        isFalse,
      );
    });

    test('a version with no known time may run longer, so it is a maximum', () {
      for (final unknown in [null, 0]) {
        expect(
          job([
            version('P1S', 1),
            version('X1C', 2, seconds: unknown),
          ]).printTimeIsUpTo,
          isTrue,
          reason: '$unknown',
        );
      }
    });

    test('a version whose file cannot print counts for nothing', () {
      expect(
        job([
          version('P1S', 1),
          version('X1C', 2, seconds: 9000, available: false),
        ]).printTimeIsUpTo,
        isFalse,
      );
    });

    test('no version has a time: nothing to say "up to" about', () {
      expect(
        job([
          version('P1S', 1, seconds: null),
          version('X1C', 2, seconds: null),
        ]).printTimeIsUpTo,
        isFalse,
      );
    });

    test('a server before #3823 sends no times: the job reads as exact', () {
      expect(
        job([
          version('P1S', 1, seconds: 'absent'),
          version('X1C', 2, seconds: 'absent'),
        ]).printTimeIsUpTo,
        isFalse,
      );
    });

    test('a printer that took one version ends the maximum', () {
      expect(
        job([
          version('P1S', 1),
          version('X1C', 2, seconds: 2700),
        ], printerId: 3).printTimeIsUpTo,
        isFalse,
      );
    });

    test('an ordinary job and an empty list are never "up to"', () {
      expect(job(const []).printTimeIsUpTo, isFalse);
    });
  });

  group('the words', () {
    final differing = job([
      version('P1S', 1),
      version('X1C', 2, seconds: 2700),
    ]);

    test('the watch line and the phone label say it the same way', () {
      final up = pl.queueTimeUpTo(formatMinutes(pl, 45));
      expect(queueTimeLabel(pl, differing), up);
      expect(wearQueueJobLine(pl, differing), endsWith(up));
    });

    test('a job with no time has no label', () {
      final none = QueueItem.fromJson({
        'id': 1,
        'position': 1,
        'status': 'pending',
      });
      expect(queueTimeLabel(pl, none), isNull);
    });

    test('a zero time is unknown, not "0 min"', () {
      final zero = QueueItem.fromJson({
        'id': 1,
        'position': 1,
        'status': 'pending',
        'print_time_seconds': 0,
      });
      expect(queueTimeLabel(pl, zero), isNull);
    });

    test('an exact time carries no "up to"', () {
      final exact = job([version('P1S', 1), version('X1C', 2)]);
      expect(queueTimeLabel(pl, exact), formatMinutes(pl, 45));
    });
  });

  for (final scale in [1.0, 1.5, 2.0]) {
    testWidgets('the card says "up to" for differing versions, at $scale', (
      tester,
    ) async {
      usePhoneWindow(tester, dp: 1200);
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
              body: SingleChildScrollView(
                child: QueueCard(
                  item: job([
                    version('P1S', 1),
                    version('X1C', 2, seconds: 2700),
                  ]),
                ),
              ),
            ),
            builder: textScaled(scale),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.textContaining(
          pl.queueTimeUpTo(formatMinutes(pl, 45)),
          findRichText: true,
        ),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    });
  }
}
