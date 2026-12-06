import 'package:bambuddy_mobile/core/models/current_user.dart';
import 'package:bambuddy_mobile/core/models/queue_item.dart';
import 'package:bambuddy_mobile/features/queue/queue_edit_screen.dart';
import 'package:bambuddy_mobile/providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers.dart';
import 'queue_form_harness.dart';

/// "Clears its plate" on the print form (#3576): the last checkbox row of When to
/// print. An older server takes the flag and drops it, so the row is only there
/// where the server keeps it, and a job sends it only once the user has touched it,
/// so that the server takes the file's own flag for a job nobody decided about.
void main() {
  setUp(setUpQueueForm);

  const id = 'queue_edit.clears_plate';

  List<Override> served({bool yes = true, bool permitted = true}) => [
    queueClearsPlateProvider.overrideWithValue(AsyncData(yes)),
    if (!permitted)
      currentUserOverride(
        const CurrentUser(id: 7, username: 'op', isAdmin: false),
      ),
  ];

  QueueItem draft({required bool clears}) => QueueItem.draft(
    archiveId: 77,
    name: 'cube.3mf',
    printerId: 1,
    slicedForModel: 'X2D',
    clearsPlate: clears,
  );

  QueueItem stored({bool clears = false, bool crossModel = false}) =>
      QueueItem.fromJson({
        'id': 5,
        'position': 1,
        'status': 'pending',
        'archive_id': 77,
        'printer_id': 1,
        'clears_plate': clears,
        if (crossModel)
          'variants': [
            {
              'library_file_id': 1,
              'filename': 'a.3mf',
              'target_model': 'P1S',
              'position': 0,
              'clears_plate': true,
            },
            {
              'library_file_id': 2,
              'filename': 'b.3mf',
              'target_model': 'X1C',
              'position': 1,
              'clears_plate': false,
            },
          ],
      });

  Future<void> open(
    WidgetTester tester,
    QueueItem item, {
    bool edit = false,
    List<Override> extra = const [],
  }) async {
    // Tall, so the whole form is built: a list builds only what is near the screen.
    usePhoneWindow(tester, dp: 3000);
    await tester.pumpWidget(
      queueFormScreen(
        item,
        schedule: edit ? QueueScheduleType.queue : QueueScheduleType.asap,
        mode: edit ? QueueEditMode.edit : QueueEditMode.create,
        extra: extra,
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> tapRow(WidgetTester tester) async {
    await tester.ensureVisible(byLogId(id));
    await tester.tap(byLogId(id));
    await tester.pumpAndSettle();
  }

  Checkbox box(WidgetTester tester) => tester.widget<Checkbox>(
    find.descendant(of: byLogId(id), matching: find.byType(Checkbox)),
  );

  group('the row', () {
    testWidgets('a server that would drop the flag gets no row and no key', (
      tester,
    ) async {
      await open(tester, draft(clears: false), extra: served(yes: false));

      expect(byLogId(id), findsNothing);
      await submitQueueForm(tester);
      expect(capturedBody?.containsKey('clears_plate'), isFalse);
    });

    testWidgets('is the last row of When to print', (tester) async {
      await open(tester, draft(clears: false), extra: served());
      await tester.ensureVisible(byLogId(id));

      final last = tester.getTopLeft(byLogId(id)).dy;
      for (final other in [
        'queue_edit.require_previous',
        'queue_edit.power_off',
      ]) {
        expect(
          tester.getTopLeft(byLogId(other)).dy,
          lessThan(last),
          reason: other,
        );
      }
      expect(find.text(pl.queueOptClearsPlate), findsOneWidget);
    });

    testWidgets('starts from what the file or archive says', (tester) async {
      await open(tester, draft(clears: true), extra: served());

      expect(box(tester).value, isTrue);
    });
  });

  group('a new job', () {
    testWidgets('untouched sends nothing: the server takes the file\'s own', (
      tester,
    ) async {
      await open(tester, draft(clears: true), extra: served());

      await submitQueueForm(tester);

      expect(capturedBody?.containsKey('clears_plate'), isFalse);
    });

    testWidgets('a touched row is sent: on', (tester) async {
      await open(tester, draft(clears: false), extra: served());
      await tapRow(tester);

      await submitQueueForm(tester);

      expect(capturedBody?['clears_plate'], isTrue);
    });

    testWidgets('a touched row is sent: off, over a file that clears', (
      tester,
    ) async {
      await open(tester, draft(clears: true), extra: served());
      await tapRow(tester);

      await submitQueueForm(tester);

      expect(capturedBody?['clears_plate'], isFalse);
    });
  });

  group('an edit', () {
    testWidgets('that leaves the row alone does not send it', (tester) async {
      await open(tester, stored(clears: true), edit: true, extra: served());

      await submitQueueForm(tester, edit: true);

      expect(capturedBody?.containsKey('clears_plate'), isFalse);
    });

    testWidgets('sends it when it changed', (tester) async {
      await open(tester, stored(clears: true), edit: true, extra: served());
      await tapRow(tester);

      await submitQueueForm(tester, edit: true);

      expect(capturedBody?['clears_plate'], isFalse);
    });

    testWidgets('of a job with printer alternatives has no row: one switch '
        'cannot speak for files that differ', (tester) async {
      await open(tester, stored(crossModel: true), edit: true, extra: served());

      expect(byLogId(id), findsNothing);
      await submitQueueForm(tester, edit: true);
      expect(capturedBody?.containsKey('clears_plate'), isFalse);
    });
  });

  group('without printers:clear_plate', () {
    testWidgets('a file that does not clear cannot be switched on', (
      tester,
    ) async {
      await open(tester, draft(clears: false), extra: served(permitted: false));

      expect(box(tester).onChanged, isNull);
    });

    testWidgets('a file that does can be switched off and back on', (
      tester,
    ) async {
      await open(tester, draft(clears: true), extra: served(permitted: false));

      expect(box(tester).onChanged, isNotNull);
      await tapRow(tester);
      expect(box(tester).value, isFalse);
      await tapRow(tester);
      expect(box(tester).value, isTrue);
    });
  });
}
