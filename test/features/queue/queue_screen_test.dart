import 'dart:async';

import 'package:bambuddy_mobile/core/api/api_exceptions.dart';
import 'package:bambuddy_mobile/core/models/current_user.dart';
import 'package:bambuddy_mobile/core/models/printer.dart';
import 'package:bambuddy_mobile/core/models/printer_status.dart';
import 'package:bambuddy_mobile/core/models/queue_item.dart';
import 'package:bambuddy_mobile/core/theme/dash_theme.dart';
import 'package:bambuddy_mobile/data/printer_commands_repository.dart';
import 'package:bambuddy_mobile/data/printers_repository.dart';
import 'package:bambuddy_mobile/features/dashboard/ws_providers.dart';
import 'package:bambuddy_mobile/features/orders/orders_providers.dart';
import 'package:bambuddy_mobile/features/queue/color_substitution_chip.dart';
import 'package:bambuddy_mobile/features/queue/queue_card.dart'
    show queueBarFromTextScale;
import 'package:bambuddy_mobile/features/queue/queue_filament_row.dart';
import 'package:bambuddy_mobile/features/queue/queue_item_view.dart';
import 'package:bambuddy_mobile/features/queue/queue_mapping_sheet.dart';
import 'package:bambuddy_mobile/features/queue/queue_providers.dart';
import 'package:bambuddy_mobile/features/queue/queue_screen.dart';
import 'package:bambuddy_mobile/features/slicer/slice_providers.dart';
import 'package:bambuddy_mobile/providers.dart';
import 'package:dio/dio.dart';
import 'package:flutter/rendering.dart' show RenderPointerListener;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers.dart';
import 'queue_fakes.dart';

Widget _screen(List<QueueItem> items) => ProviderScope(
  retry: neverRetry,
  overrides: [
    inertQueueOrder,
    queueProvider.overrideWith(() => FakeQueue(items)),
    noServerProfileOverride,
  ],
  child: plApp(const QueueScreen()),
);

void main() {
  testWidgets(
    'renders the queue card: name, status and printer from the fixture',
    (tester) async {
      final item = QueueItem.fromJson(
        readFixture('queue_item.json') as Map<String, dynamic>,
      );

      await tester.pumpWidget(_screen([item]));
      await tester.pumpAndSettle();

      expect(
        find.text('Multi-material drawer fronts - Plate 4'),
        findsOneWidget,
      );
      // The grey line is one rich text: the status in its colour, then the facts.
      expect(
        find.textContaining(pl.queueStatusPrinting, findRichText: true),
        findsOneWidget,
        reason: 'status printing → pl',
      );
      expect(
        find.textContaining('X2D-3DP', findRichText: true),
        findsOneWidget,
      );
    },
  );

  testWidgets('a run in a batch names it, and the bar opens the orders', (
    tester,
  ) async {
    final json = readFixture('queue_item.json') as Map<String, dynamic>;
    final item = QueueItem.fromJson({
      ...json,
      'batch_id': 4,
      'batch_name': 'Keychains ×6',
    });

    await tester.pumpWidget(
      ProviderScope(
        retry: neverRetry,
        overrides: [
          inertQueueOrder,
          queueProvider.overrideWith(() => FakeQueue([item])),
          noServerProfileOverride,
          batchListingProvider.overrideWithValue(const AsyncData(true)),
        ],
        child: plApp(const QueueScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.textContaining(pl.queueInBatch('Keychains ×6')),
      findsOneWidget,
    );
    expect(byLogId('queue.orders'), findsOneWidget);
  });

  testWidgets('no orders entry once the server has no batch list', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        retry: neverRetry,
        overrides: [
          inertQueueOrder,
          queueProvider.overrideWith(() => FakeQueue(const [])),
          noServerProfileOverride,
          batchListingProvider.overrideWithValue(const AsyncData(false)),
        ],
        child: plApp(const QueueScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(byLogId('queue.orders'), findsNothing);
  });

  testWidgets(
    'a queued card badges its filament capsule for a slot printed in another '
    'colour',
    (tester) async {
      final item = QueueItem.fromJson({
        ...(readFixture('queue_item.json') as Map<String, dynamic>),
        'color_substitutions': [
          {
            'slot_id': 1,
            'type': 'PLA',
            'wanted': '#FF0000',
            'got': '#0000FF',
            'tray': 0,
          },
        ],
      });

      await tester.pumpWidget(_screen([item]));
      await tester.pumpAndSettle();

      final chip = byLogId('queue.color_substitution');
      expect(chip, findsOneWidget);
      await tester.tap(chip);
      await tester.pumpAndSettle();
      expect(find.text(pl.colorFamilyBlue), findsOneWidget);
      expect(find.text(pl.colorFamilyRed), findsOneWidget);
    },
  );

  QueueItem substituted({int slots = 1, String status = 'printing'}) =>
      QueueItem.fromJson({
        ...(readFixture('queue_item.json') as Map<String, dynamic>),
        'status': status,
        'color_substitutions': [
          for (var i = 1; i <= slots; i++)
            {
              'slot_id': i,
              'type': 'PLA',
              'wanted': '#FF0000',
              'got': '#0000FF',
              'tray': 0,
            },
        ],
      });

  /// The queue at [scale]x text on a 360 dp phone, the width the layout is
  /// tuned for; the default test surface is wide enough to hide a cramped card.
  Future<void> pumpPhone(
    WidgetTester tester,
    QueueItem item, {
    required double scale,
  }) async {
    useLogicalWindow(tester, const Size(360, 800));
    await tester.pumpWidget(
      ProviderScope(
        retry: neverRetry,
        overrides: [
          inertQueueOrder,
          queueProvider.overrideWith(() => FakeQueue([item])),
          noServerProfileOverride,
        ],
        child: plApp(const QueueScreen(), builder: textScaled(scale)),
      ),
    );
    await tester.pumpAndSettle();
  }

  for (final scale in testTextScales) {
    testWidgets('the colour swap rides on the filament capsule, in one line, '
        'at ${scale}x text', (tester) async {
      await pumpPhone(tester, substituted(), scale: scale);

      // One slot: the capsule's own words are the only text in the row.
      final target = byLogId('queue.color_substitution');
      expect(
        find.descendant(
          of: target,
          matching: find.textContaining('PLA', findRichText: true),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: target,
          matching: find.byIcon(Icons.priority_high_rounded),
        ),
        findsOneWidget,
      );
      // No chip of its own to wrap onto a second line.
      expect(find.byType(ColorSubstitutionChip), findsNothing);
      final row = tester.getRect(find.byType(QueueFilamentRow));
      final box = tester.getRect(target);
      expect(row.height, lessThanOrEqualTo(box.height + DashSpace.sm + 1));
    });

    testWidgets('a tap on the capsule opens the swap sheet at ${scale}x text', (
      tester,
    ) async {
      await pumpPhone(tester, substituted(), scale: scale);
      await tester.tap(byLogId('queue.color_substitution'));
      await tester.pumpAndSettle();
      expect(find.text(pl.queueColorSubstitutionTitle), findsOneWidget);
    });

    testWidgets('a waiting job with three swapped colours fits at ${scale}x '
        'text and the name keeps its width', (tester) async {
      final item = substituted(slots: 3, status: 'pending');
      await pumpPhone(tester, item, scale: scale);

      // An overflow is an exception in a widget test; it must not be there.
      expect(tester.takeException(), isNull);
      // The name shares no column with the capsule, so the text size does not
      // narrow it. Beside the handle, the picture and the menu it has 170 dp on
      // a 360 dp phone; from 150% text it has the card's width under the bar,
      // 266 dp.
      expect(
        tester.getSize(find.text(item.displayName)).width,
        greaterThanOrEqualTo(scale >= queueBarFromTextScale ? 260 : 160),
      );
      // Handle and menu keep their 24 dp: the theme scales icons with the
      // text, and a 48 dp menu glyph is what narrowed the name to 102 dp.
      for (final icon in [Icons.drag_indicator, Icons.more_vert]) {
        final glyph = tester.widget<RichText>(
          find.descendant(
            of: find.byIcon(icon),
            matching: find.byType(RichText),
          ),
        );
        expect(glyph.text.style?.fontSize, 24, reason: '$icon');
      }
    });
  }

  testWidgets('the whole box of the drag handle takes the finger, not only '
      'the glyph in it', (tester) async {
    await pumpPhone(tester, substituted(slots: 0, status: 'pending'), scale: 1);

    final box = tester.getRect(
      find
          .ancestor(
            of: find.byIcon(Icons.drag_indicator),
            matching: find.byType(SizedBox),
          )
          .first,
    );
    expect(box.size, const Size(48, 48));
    Set<RenderPointerListener> listenersAt(Offset at) => tester
        .hitTestOnBinding(at)
        .path
        .map((entry) => entry.target)
        .whereType<RenderPointerListener>()
        .toSet();
    final centre = listenersAt(box.center);
    expect(centre, isNotEmpty);
    // A drag that starts in the gap around the glyph must reach the same
    // listeners, or it scrolls the list or swipes the card instead.
    expect(listenersAt(box.topLeft + const Offset(3, 3)), containsAll(centre));
  });

  for (final scale in testTextScales) {
    testWidgets(
      'the name sits ${scale >= queueBarFromTextScale ? 'under the bar' : 'beside the picture'} '
      'at ${scale}x text',
      (tester) async {
        final item = substituted(slots: 0, status: 'pending');
        await pumpPhone(tester, item, scale: scale);

        final name = tester.getRect(find.text(item.displayName));
        final picture = tester.getRect(find.byType(QueueThumbnail));
        if (scale >= queueBarFromTextScale) {
          // From 150% text the handle, the picture and the menu are a bar of
          // their own and the name starts under it, on the picture's left edge.
          expect(name.top, greaterThanOrEqualTo(picture.bottom));
          expect(name.left, picture.left);
        } else {
          // Below it the name is on the picture's row, to its right.
          expect(name.left, greaterThanOrEqualTo(picture.right));
          expect(name.top, lessThan(picture.bottom));
          expect(name.bottom, greaterThan(picture.top));
        }
      },
    );
  }

  group('where the handle, the picture and the menu stand', () {
    QueueItem pending(int id, {String? name, String? batch, String? printer}) =>
        QueueItem.fromJson({
          'id': id,
          'position': id,
          'status': 'pending',
          'archive_name': name ?? 'Hook $id',
          'batch_name': ?batch,
          'printer_name': ?printer,
        });

    Future<void> pumpList(
      WidgetTester tester,
      List<QueueItem> items, {
      double scale = 1,
    }) async {
      useLogicalWindow(tester, const Size(360, 1600));
      await tester.pumpWidget(
        ProviderScope(
          retry: neverRetry,
          overrides: [
            inertQueueOrder,
            queueProvider.overrideWith(() => FakeQueue(items)),
            noServerProfileOverride,
          ],
          child: plApp(const QueueScreen(), builder: textScaled(scale)),
        ),
      );
      await tester.pumpAndSettle();
    }

    // A card of one line, a card of a two-line name with a batch and a printer,
    // and one in between: the three heights the position must not depend on.
    final cards = [
      pending(1),
      pending(
        2,
        name: 'Gridfinity baseplate 6x6 with magnets and label slot',
        batch: 'Gridfinity bins ×8',
        printer: 'X1 Carbon',
      ),
      pending(3, batch: 'Keychains ×6', printer: 'A1 mini'),
    ];

    testWidgets('are centred on the height of the card, whatever it holds', (
      tester,
    ) async {
      await pumpList(tester, cards);

      for (final item in cards) {
        final card = tester.getRect(
          find.ancestor(
            of: find.text(item.displayName),
            matching: byLogId('queue.card'),
          ),
        );
        double centreOf(Finder f) =>
            tester.getCenter(f.at(cards.indexOf(item))).dy;
        for (final part in [
          find.byIcon(Icons.drag_indicator),
          find.byType(QueueThumbnail),
          find.byIcon(Icons.more_vert),
        ]) {
          expect(
            centreOf(part),
            closeTo(card.center.dy, 0.5),
            reason: '${item.displayName}: $part',
          );
        }
      }
      // The three cards really differ in height, or the check proves nothing.
      final heights = {
        for (final item in cards)
          tester
              .getSize(
                find.ancestor(
                  of: find.text(item.displayName),
                  matching: byLogId('queue.card'),
                ),
              )
              .height,
      };
      expect(heights.length, 3);
    });

    testWidgets('keep one column on a printing card, which has no handle', (
      tester,
    ) async {
      final printing = QueueItem.fromJson({
        'id': 9,
        'position': 0,
        'status': 'printing',
        'archive_name': 'Bag dispenser',
      });
      await pumpList(tester, [printing, pending(1)]);

      final pictures = find.byType(QueueThumbnail);
      expect(pictures, findsNWidgets(2));
      // Only the waiting card has a handle; the printing one keeps its slot.
      expect(find.byIcon(Icons.drag_indicator), findsOneWidget);
      expect(
        tester.getTopLeft(pictures.at(0)).dx,
        tester.getTopLeft(pictures.at(1)).dx,
      );
    });

    testWidgets('are a bar on top from 150% text, the same 48 dp on every '
        'card', (tester) async {
      await pumpList(tester, cards, scale: testTextScales.last);

      for (final item in cards) {
        final card = tester.getRect(
          find.ancestor(
            of: find.text(item.displayName),
            matching: byLogId('queue.card'),
          ),
        );
        final i = cards.indexOf(item);
        // The picture sits at the same distance from the card's top on all of
        // them: a bar, not a position that follows the card's height.
        expect(tester.getSize(find.byType(QueueThumbnail).at(i)).height, 48);
        expect(
          tester.getCenter(find.byIcon(Icons.drag_indicator).at(i)).dy,
          closeTo(tester.getCenter(find.byType(QueueThumbnail).at(i)).dy, 0.5),
        );
        expect(
          tester.getTopLeft(find.byType(QueueThumbnail).at(i)).dy - card.top,
          closeTo(DashSpace.xs + DashStroke.hairline + DashSpace.md, 0.5),
        );
        expect(
          tester.getCenter(find.byIcon(Icons.more_vert).at(i)).dy,
          closeTo(tester.getCenter(find.byType(QueueThumbnail).at(i)).dy, 0.5),
        );
      }
    });
  });

  group('the status', () {
    testWidgets('of a waiting job is not written but is spoken', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      final item = QueueItem.fromJson({
        'id': 1,
        'position': 1,
        'status': 'pending',
        'archive_name': 'Hook',
        'printer_name': 'A1 mini',
      });
      await tester.pumpWidget(_screen([item]));
      await tester.pumpAndSettle();

      expect(
        find.textContaining(pl.queueStatusPending, findRichText: true),
        findsNothing,
      );
      // What is drawn is the facts alone, with no stray separator in front.
      expect(find.text('A1 mini', findRichText: true), findsOneWidget);
      expect(
        find.bySemanticsLabel(
          RegExp('Hook, ${pl.queueStatusPending}, A1 mini'),
        ),
        findsOneWidget,
      );
      handle.dispose();
    });

    testWidgets('of a waiting job with nothing else to say is still spoken', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      final item = QueueItem.fromJson({
        'id': 1,
        'position': 1,
        'status': 'pending',
        'archive_name': 'Hook',
      });
      await tester.pumpWidget(_screen([item]));
      await tester.pumpAndSettle();

      expect(
        find.bySemanticsLabel(RegExp('Hook, ${pl.queueStatusPending}\$')),
        findsOneWidget,
      );
      handle.dispose();
    });

    testWidgets('of a job that is scheduled leads the grey line', (
      tester,
    ) async {
      final item = QueueItem.fromJson({
        'id': 1,
        'position': 1,
        'status': 'scheduled',
        'archive_name': 'Hook',
        'printer_name': 'A1 mini',
      });
      await tester.pumpWidget(_screen([item]));
      await tester.pumpAndSettle();

      expect(
        find.textContaining(
          '${pl.queueStatusScheduled} · A1 mini',
          findRichText: true,
        ),
        findsOneWidget,
      );
    });
  });

  for (final scale in testTextScales) {
    testWidgets('a long name is cut after two lines at ${scale}x text', (
      tester,
    ) async {
      useLogicalWindow(tester, const Size(360, 1600));
      QueueItem named(int id, String name) => QueueItem.fromJson({
        ...(readFixture('queue_item.json') as Map<String, dynamic>),
        'id': id,
        'position': id,
        'status': 'pending',
        'archive_name': name,
      });
      const long =
          'Gridfinity baseplate 6x6 with magnets and label slot - final v3';
      await tester.pumpWidget(
        ProviderScope(
          retry: neverRetry,
          overrides: [
            inertQueueOrder,
            queueProvider.overrideWith(
              () => FakeQueue([named(1, 'Hook'), named(2, long)]),
            ),
            noServerProfileOverride,
          ],
          child: plApp(const QueueScreen(), builder: textScaled(scale)),
        ),
      );
      await tester.pumpAndSettle();

      final oneLine = tester.getSize(find.text('Hook')).height;
      final cut = tester.getSize(find.text(long)).height;
      // Two lines, not three: the end of a long name is dropped, not the card
      // grown without limit.
      expect(cut, closeTo(2 * oneLine, 1));
    });
  }

  testWidgets('a job with no filament to badge keeps the swap pill', (
    tester,
  ) async {
    final item = QueueItem.fromJson({
      'id': 31,
      'position': 1,
      'status': 'pending',
      'archive_name': 'Bare job',
      'color_substitutions': [
        {
          'slot_id': 1,
          'type': 'PLA',
          'wanted': '#FF0000',
          'got': '#0000FF',
          'tray': 0,
        },
      ],
    });

    await tester.pumpWidget(_screen([item]));
    await tester.pumpAndSettle();

    // Without a capsule the information would vanish: the pill carries it.
    expect(find.byType(ColorSubstitutionChip), findsOneWidget);
    await tester.tap(byLogId('queue.color_substitution'));
    await tester.pumpAndSettle();
    expect(find.text(pl.queueColorSubstitutionTitle), findsOneWidget);
  });

  testWidgets('a card of a server without the field has no such chip', (
    tester,
  ) async {
    final item = QueueItem.fromJson(
      readFixture('queue_item.json') as Map<String, dynamic>,
    );

    await tester.pumpWidget(_screen([item]));
    await tester.pumpAndSettle();

    expect(byLogId('queue.color_substitution'), findsNothing);
    // Not in the tree at all, not merely drawn empty: a zero-size child that
    // lands on a new run still adds a run spacing.
    expect(find.byType(ColorSubstitutionChip), findsNothing);
  });

  testWidgets('an empty queue shows a message', (tester) async {
    await tester.pumpWidget(_screen(const []));
    await tester.pumpAndSettle();

    expect(find.text(pl.queueEmpty), findsOneWidget);
  });

  testWidgets('no FAB when the queue only has printing items', (tester) async {
    final json = readFixture('queue_item.json') as Map<String, dynamic>;
    final printing = QueueItem.fromJson({...json, 'status': 'printing'});

    await tester.pumpWidget(_screen([printing]));
    await tester.pumpAndSettle();

    expect(find.text(pl.queueStartNext), findsNothing);
  });

  testWidgets('the "Start next" FAB is visible when there are pending prints', (
    tester,
  ) async {
    final json = readFixture('queue_item.json') as Map<String, dynamic>;
    final pending = QueueItem.fromJson({...json, 'status': 'pending'});

    await tester.pumpWidget(_screen([pending]));
    await tester.pumpAndSettle();

    expect(find.text(pl.queueStartNext), findsOneWidget);
  });

  group('a user held for review (#1620)', () {
    final json = readFixture('queue_item.json') as Map<String, dynamic>;
    final waiting = QueueItem.fromJson({
      ...json,
      'status': 'pending',
      'manual_start': true,
    });

    Widget screen({required bool held}) => ProviderScope(
      retry: neverRetry,
      overrides: [
        inertQueueOrder,
        queueProvider.overrideWith(() => FakeQueue([waiting])),
        noServerProfileOverride,
        awaitingReviewProvider.overrideWithValue(held),
      ],
      child: plApp(const QueueScreen()),
    );

    testWidgets('is told who starts the job and offered no start', (
      tester,
    ) async {
      await tester.pumpWidget(screen(held: true));
      await tester.pumpAndSettle();

      expect(
        find.textContaining(pl.queueBadgeAwaitingReview, findRichText: true),
        findsOneWidget,
      );
      expect(find.text(pl.queueStartNext), findsNothing);
      await tester.tap(byLogId('queue.actions'));
      await tester.pumpAndSettle();
      expect(byLogId('queue.action.start'), findsNothing);
      expect(byLogId('queue.action.edit'), findsOneWidget);
    });

    testWidgets('anyone else sees the job staged and may start it', (
      tester,
    ) async {
      await tester.pumpWidget(screen(held: false));
      await tester.pumpAndSettle();

      expect(
        find.textContaining(pl.queueBadgeStaged, findRichText: true),
        findsOneWidget,
      );
      expect(find.text(pl.queueStartNext), findsOneWidget);
      await tester.tap(byLogId('queue.actions'));
      await tester.pumpAndSettle();
      expect(byLogId('queue.action.start'), findsOneWidget);
    });
  });

  testWidgets('offers no mapping on a job the server would not save one for', (
    tester,
  ) async {
    // The fixture is printing; the route changes pending rows only.
    final printing = QueueItem.fromJson({
      ...readFixture('queue_item.json') as Map<String, dynamic>,
      'printer_id': 1,
    });

    await tester.pumpWidget(_screen([printing]));
    await tester.pumpAndSettle();
    await tester.tap(byLogId('queue.actions'));
    await tester.pumpAndSettle();

    expect(byLogId('queue.action.preview'), findsOneWidget);
    expect(byLogId('queue.action.mapping'), findsNothing);
  });

  group('the plate-clear icon on a row (#3576)', () {
    QueueItem job({
      bool clears = false,
      List<bool> alternatives = const [],
      String status = 'pending',
    }) => QueueItem.fromJson({
      ...readFixture('queue_item.json') as Map<String, dynamic>,
      'status': status,
      'clears_plate': clears,
      if (alternatives.isNotEmpty)
        'variants': [
          for (final (i, f) in alternatives.indexed)
            {
              'library_file_id': i + 1,
              'filename': 'f$i.3mf',
              'target_model': i == 0 ? 'P1S' : 'X1C',
              'position': i,
              'clears_plate': f,
            },
        ],
    });

    final icon = find.byIcon(Icons.layers_clear_outlined);

    /// The queue with [item] on it, from a bare tree: a scope that is still
    /// there keeps the queue it was built with.
    Future<void> show(WidgetTester tester, QueueItem item) async {
      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(_screen([item]));
      await tester.pumpAndSettle();
    }

    testWidgets('a job that clears its plate wears it, one that does not '
        'does not', (tester) async {
      await show(tester, job(clears: true));
      expect(icon, findsOneWidget);

      await show(tester, job());
      expect(icon, findsNothing);
    });

    testWidgets('alternatives that differ wear it dimmed, all or none do not '
        'differ', (tester) async {
      await show(tester, job(alternatives: [true, false]));
      final some = tester.widget<Icon>(icon).color;

      await show(tester, job(clears: true, alternatives: [true, true]));
      final all = tester.widget<Icon>(icon).color;

      expect(icon, findsOneWidget);
      expect(some, isNot(all), reason: 'some is not the colour of all');

      await show(tester, job(alternatives: [false, false]));
      expect(icon, findsNothing);
    });

    testWidgets('the screen reader hears it, and hears "some printers" for '
        'alternatives that differ', (tester) async {
      final handle = tester.ensureSemantics();
      await show(tester, job(clears: true));
      expect(
        find.bySemanticsLabel(RegExp(pl.queueOptClearsPlate)),
        findsOneWidget,
      );
      expect(
        find.bySemanticsLabel(RegExp(pl.queueClearsPlateSome)),
        findsNothing,
      );

      await show(tester, job(alternatives: [true, false]));
      expect(
        find.bySemanticsLabel(RegExp(pl.queueClearsPlateSome)),
        findsOneWidget,
      );
      handle.dispose();
    });
  });

  testWidgets('a job with no owner is claimed by a bare start (#1670)', (
    tester,
  ) async {
    // Every PATCH on it is refused to an update-own user until /start has made
    // it theirs, so the flow must neither assign a printer nor save a mapping.
    final ownerless = QueueItem.fromJson({
      ...readFixture('queue_item.json') as Map<String, dynamic>,
      'status': 'pending',
      'printer_id': 1,
      'created_by_id': null,
    });
    final queue = FakeQueue([ownerless]);
    await tester.pumpWidget(
      ProviderScope(
        retry: neverRetry,
        overrides: [
          inertQueueOrder,
          queueProvider.overrideWith(() => queue),
          noServerProfileOverride,
          currentUserOverride(
            const CurrentUser(
              id: 7,
              username: 'op',
              isAdmin: false,
              permissions: {
                Permissions.queueUpdateOwn,
                Permissions.queueStartUnreviewed,
              },
            ),
          ),
          requirePlateClearProvider.overrideWithValue(const AsyncData(false)),
          printerStatusesProvider.overrideWith(
            () =>
                FixedStatuses.of(const [PrinterStatus(id: 1, connected: true)]),
          ),
        ],
        child: plApp(const QueueScreen()),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(byLogId('queue.actions'));
    await tester.pumpAndSettle();
    await tester.tap(byLogId('queue.action.start'));
    await tester.pumpAndSettle();

    expect(queue.startedAsIs, [ownerless.id]);
    expect(queue.started, isEmpty);
  });

  testWidgets('a job with alternatives is released by a bare start (#671)', (
    tester,
  ) async {
    // The server answers 400 to a printer put on a job with alternatives, so
    // the flow must neither pick a printer nor assign one.
    final crossModel = QueueItem.fromJson({
      ...readFixture('queue_item.json') as Map<String, dynamic>,
      'status': 'pending',
      'printer_id': null,
      'target_model': 'X1C',
      'variants': [
        {
          'library_file_id': 1,
          'filename': 'a.3mf',
          'target_model': 'X1C',
          'position': 0,
        },
        {
          'library_file_id': 2,
          'filename': 'b.3mf',
          'target_model': 'P1S',
          'position': 1,
        },
      ],
    });
    final queue = FakeQueue([crossModel]);
    await tester.pumpWidget(
      ProviderScope(
        retry: neverRetry,
        overrides: [
          inertQueueOrder,
          queueProvider.overrideWith(() => queue),
          noServerProfileOverride,
        ],
        child: plApp(const QueueScreen()),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(byLogId('queue.actions'));
    await tester.pumpAndSettle();
    await tester.tap(byLogId('queue.action.start'));
    await tester.pumpAndSettle();

    expect(queue.startedAsIs, [crossModel.id]);
    expect(queue.started, isEmpty);
  });

  testWidgets('swiping a pending item reveals the delete confirmation', (
    tester,
  ) async {
    // A printing item is pinned (no Dismissible) — swiping needs a
    // reorderable item, so we overwrite the status to "pending".
    final json = readFixture('queue_item.json') as Map<String, dynamic>;
    final item = QueueItem.fromJson({...json, 'status': 'pending'});

    await tester.pumpWidget(_screen([item]));
    await tester.pumpAndSettle();

    await tester.drag(find.byType(Dismissible), const Offset(-500, 0));
    await tester.pumpAndSettle();

    expect(find.text(pl.queueDeleteTitle), findsOneWidget);
  });

  group('start flow outliving the row that began it', () {
    // The row is keyed by item id, so an item leaving the list disposes exactly
    // this card — and the list is rebuilt on every WS-driven refresh. Anything
    // the flow still needs from `ref` after an await would throw there ("Cannot
    // use ref after the widget was disposed"), which is why it reads through the
    // provider container instead.
    final pending = QueueItem.fromJson({
      ...readFixture('queue_item.json') as Map<String, dynamic>,
      'status': 'pending',
      'started_at': null,
    });

    late FakeQueue queue;
    late _HeldCommands commands;

    Widget screen({
      AsyncValue<bool> gate = const AsyncValue.data(true),
      bool? policy,
      Future<List<Printer>> Function()? printers,
      PrinterStatusesNotifier Function()? statuses,
      PrintersRepository? printersRepository,
      SwitchableProfile? server,
    }) {
      queue = FakeQueue([pending]);
      commands = _HeldCommands();
      return ProviderScope(
        retry: neverRetry,
        overrides: [
          inertQueueOrder,
          queueProvider.overrideWith(() => queue),
          server == null
              ? noServerProfileOverride
              : serverProfileProvider.overrideWith(() => server),
          printerCommandsRepositoryProvider.overrideWithValue(commands),
          // The scheduler gates on the plate, and this printer's is dirty —
          // the branch that sends a request before the start does.
          requirePlateClearProvider.overrideWithValue(gate),
          printerStatusesProvider.overrideWith(
            statuses ??
                () => FixedStatuses.of(const [
                  PrinterStatus(
                    id: 1,
                    connected: false,
                    awaitingPlateClear: true,
                  ),
                ]),
          ),
          if (printersRepository != null)
            printersRepositoryProvider.overrideWithValue(printersRepository),
          printerListProvider.overrideWith(
            (ref) =>
                printers?.call() ??
                Future.value([
                  Printer(id: 1, name: 'X1C', requirePlateClear: policy),
                ]),
          ),
          // The mapping sheet with nothing to map: one confirm button.
          printRequirementsProvider.overrideWith((ref, key) async => const []),
          mappingStatusProvider.overrideWith((ref, printerId) async => null),
        ],
        child: plApp(const QueueScreen()),
      );
    }

    /// Menu → Start → mapping sheet → the plate confirmation, stopping with the
    /// acknowledgement in flight.
    Future<void> startUntilRequestInFlight(WidgetTester tester) async {
      await tester.pumpWidget(screen());
      await tester.pumpAndSettle();

      await tester.tap(find.byIcon(Icons.more_vert));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(ListTile, pl.queueStart));
      await tester.pumpAndSettle();

      await tester.tap(find.widgetWithText(FilledButton, pl.queueStart));
      await tester.pumpAndSettle();

      await tester.tap(find.text(pl.plateClearConfirm));
      await tester.pumpAndSettle();
      expect(commands.acks, 1, reason: 'the acknowledgement is on the wire');
    }

    // The printer's own policy (#2860) decides before the app setting does, as
    // the server applies it: the prompt must follow it in both directions.
    for (final (setting, policy, asks) in [
      (false, true, true),
      (true, false, false),
    ]) {
      testWidgets(
        'setting $setting with the printer saying $policy asks: $asks',
        (tester) async {
          await tester.pumpWidget(
            screen(gate: AsyncValue.data(setting), policy: policy),
          );
          await tester.pumpAndSettle();

          await tester.tap(find.byIcon(Icons.more_vert));
          await tester.pumpAndSettle();
          await tester.tap(find.widgetWithText(ListTile, pl.queueStart));
          await tester.pumpAndSettle();
          await tester.tap(find.widgetWithText(FilledButton, pl.queueStart));
          await tester.pumpAndSettle();

          expect(
            find.text(pl.plateClearConfirm),
            asks ? findsOneWidget : findsNothing,
          );
          if (!asks) {
            expect(queue.started, [(item: 78, printer: 1)]);
          }
        },
      );
    }

    /// Menu, Start, then the mapping sheet's confirm: the flow is now reading
    /// the printer's policy.
    Future<void> startThroughMapping(WidgetTester tester) async {
      await tester.tap(find.byIcon(Icons.more_vert));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(ListTile, pl.queueStart));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, pl.queueStart));
      await tester.pump();
    }

    testWidgets('a plate cleared while the policy is read is not asked about', (
      tester,
    ) async {
      // The reads after the first look are awaited, and the plate can be
      // cleared on the dashboard or the web meanwhile: the prompt would end in
      // the server's 400 and the start would be abandoned.
      final held = Completer<List<Printer>>();
      await tester.pumpWidget(
        screen(gate: const AsyncValue.data(true), printers: () => held.future),
      );
      await tester.pumpAndSettle();

      await startThroughMapping(tester);
      ProviderScope.containerOf(
        tester.element(find.byType(QueueScreen)),
      ).read(printerStatusesProvider.notifier).plateGateAcknowledged(1);
      held.complete([const Printer(id: 1, name: 'X1C')]);
      await tester.pumpAndSettle();

      expect(find.text(pl.plateClearConfirm), findsNothing);
      expect(commands.acks, 0);
      expect(queue.started, [(item: 78, printer: 1)]);
    });

    // The printer and the job are numbers of the server the flow began on.
    for (final atAck in [false, true]) {
      testWidgets(
        'another server selected while the '
        '${atAck ? 'acknowledgement' : 'policy'} is out: nothing is sent to it',
        (tester) async {
          final held = Completer<List<Printer>>();
          final server = SwitchableProfile.at('http://a');
          await tester.pumpWidget(
            screen(
              gate: const AsyncValue.data(true),
              printers: () => held.future,
              server: server,
            ),
          );
          await tester.pumpAndSettle();
          await startThroughMapping(tester);
          if (atAck) {
            held.complete([const Printer(id: 1, name: 'X1C')]);
            await tester.pumpAndSettle();
            await tester.tap(find.text(pl.plateClearConfirm));
            await tester.pump();
            expect(commands.acks, 1);
          }

          server.moveTo('http://b');
          atAck
              ? commands.release()
              : held.complete([const Printer(id: 1, name: 'X1C')]);
          await tester.pumpAndSettle();

          expect(find.text(pl.plateClearConfirm), findsNothing);
          expect(commands.acks, atAck ? 1 : 0);
          expect(queue.started, isEmpty);
        },
      );
    }

    testWidgets('a status fetched for want of a cached one is read again', (
      tester,
    ) async {
      // Nothing keeps a fetched status fresh, so the plate cleared while the
      // policy is read would otherwise still be asked about, ending in a 400.
      final held = Completer<List<Printer>>();
      final repo = _ScriptedStatuses([true, false]);
      await tester.pumpWidget(
        screen(
          gate: const AsyncValue.data(true),
          printers: () => held.future,
          statuses: FixedStatuses.new,
          printersRepository: repo,
        ),
      );
      await tester.pumpAndSettle();

      await startThroughMapping(tester);
      held.complete([const Printer(id: 1, name: 'X1C')]);
      await tester.pumpAndSettle();

      expect(repo.asked, 2);
      expect(find.text(pl.plateClearConfirm), findsNothing);
      expect(queue.started, [(item: 78, printer: 1)]);
    });

    testWidgets('a printer that does not gate on the plate is not asked about '
        'its status twice', (tester) async {
      final repo = _ScriptedStatuses([true]);
      await tester.pumpWidget(
        screen(
          policy: false,
          statuses: FixedStatuses.new,
          printersRepository: repo,
        ),
      );
      await tester.pumpAndSettle();

      await startThroughMapping(tester);
      await tester.pumpAndSettle();

      expect(repo.asked, 1);
      expect(queue.started, [(item: 78, printer: 1)]);
    });

    testWidgets(
      'a policy edited since the list was last read is the one used',
      (tester) async {
        // A screen keeping the autoDispose list alive hands back what it read
        // before the printer was edited, so the flow asks the server again.
        bool? policy;
        await tester.pumpWidget(
          screen(
            gate: const AsyncValue.data(false),
            printers: () => Future.value([
              Printer(id: 1, name: 'X1C', requirePlateClear: policy),
            ]),
          ),
        );
        await tester.pumpAndSettle();
        final container = ProviderScope.containerOf(
          tester.element(find.byType(QueueScreen)),
        );
        final keepAlive = container.listen(printerListProvider, (_, _) {});
        addTearDown(keepAlive.close);
        await container.read(printerListProvider.future);

        policy = true; // edited in Edit printer after the list was read
        await startThroughMapping(tester);
        await tester.pumpAndSettle();

        expect(find.text(pl.plateClearConfirm), findsOneWidget);
      },
    );

    testWidgets('a failure nobody predicted still reaches the user', (
      tester,
    ) async {
      // A settings read that broke outright: no step in the flow words this
      // one, so without the net the user picks a printer, maps the AMS, and
      // then nothing happens at all — no print and no explanation.
      await tester.pumpWidget(
        screen(
          gate: AsyncValue.error(StateError('unreadable'), StackTrace.empty),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byIcon(Icons.more_vert));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(ListTile, pl.queueStart));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, pl.queueStart));
      await tester.pumpAndSettle();

      expect(find.text(pl.connectFailed), findsOneWidget);
      expect(queue.started, isEmpty, reason: 'nothing reached the server');
      expect(
        tester.takeException(),
        isStateError,
        reason: 'still reported, so a bug report keeps what actually broke',
      );
    });

    testWidgets('the print still starts when the row goes mid-request', (
      tester,
    ) async {
      await startUntilRequestInFlight(tester);

      // The queue refreshes and this item is gone — the card is disposed while
      // the acknowledgement is still in flight.
      queue.replace(const []);
      await tester.pump();
      expect(find.byIcon(Icons.more_vert), findsNothing);

      commands.release();
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(queue.started, [
        (item: 78, printer: 1),
      ], reason: 'the start the user asked for is not dropped');
    });

    testWidgets('a refusal after the row is gone is still explained', (
      tester,
    ) async {
      await startUntilRequestInFlight(tester);

      queue.replace(const []);
      await tester.pump();
      commands.release(
        const ApiException(
          AppErrorCode.badResponse,
          statusCode: 400,
          detail: 'Printer not connected',
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.textContaining(pl.plateClearNeedsOnline), findsOneWidget);
      expect(queue.started, isEmpty, reason: 'a held gate starts nothing');
    });
  });
}

/// Answers each status fetch with the next flag of the script, then the last.
class _ScriptedStatuses extends PrintersRepository {
  _ScriptedStatuses(this._script) : super(Dio());

  final List<bool> _script;
  int asked = 0;

  @override
  Future<PrinterStatus?> fetchStatus(int printerId) async {
    final awaiting =
        _script[asked < _script.length ? asked : _script.length - 1];
    asked++;
    return PrinterStatus(
      id: printerId,
      connected: true,
      awaitingPlateClear: awaiting,
    );
  }
}

/// Holds the plate-clear acknowledgement open until a test answers it.
class _HeldCommands implements PrinterCommandsRepository {
  final _held = Completer<void>();
  int acks = 0;
  Object? _error;

  /// Answers the request in flight: successfully, or with [error].
  void release([Object? error]) {
    _error = error;
    _held.complete();
  }

  @override
  Future<void> clearPlate(int printerId) async {
    acks++;
    await _held.future;
    if (_error != null) throw _error!;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName} is not this test\'s');
}
