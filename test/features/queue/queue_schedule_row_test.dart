import 'package:bambuddy_mobile/core/format/datetime_format.dart';
import 'package:bambuddy_mobile/features/queue/queue_edit_screen.dart';
import 'package:clock/clock.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers.dart';
import 'queue_form_harness.dart';

/// The row under "When to print" that holds the chosen time.
void main() {
  setUp(setUpQueueForm);

  Future<void> choose(WidgetTester tester, String segment) async {
    final target = find.descendant(
      of: byLogId('queue_edit.schedule_type'),
      matching: find.text(segment),
    );
    await tester.ensureVisible(target);
    await tester.tap(target);
    await tester.pumpAndSettle();
  }

  Future<void> openPicker(WidgetTester tester) async {
    await tester.ensureVisible(byLogId('queue_edit.pick_time'));
    await tester.tap(byLogId('queue_edit.pick_time'));
    await tester.pumpAndSettle();
  }

  Future<void> confirm(WidgetTester tester) async {
    final ok = MaterialLocalizations.of(
      tester.element(find.byType(Dialog).last),
    ).okButtonLabel;
    await tester.tap(find.text(ok));
    await tester.pumpAndSettle();
  }

  for (final scale in testTextScales) {
    testWidgets('a time picked for Schedule is shown, and kept while another '
        'mode is chosen, at text scale $scale', (tester) async {
      await withClock(Clock.fixed(DateTime(2031, 6, 15, 9)), () async {
        usePhoneWindow(tester, dp: 3000);
        await tester.pumpWidget(
          queueFormScreen(
            archiveDraft(),
            mode: QueueEditMode.create,
            textScale: scale,
          ),
        );
        await tester.pumpAndSettle();
        expect(byLogId('queue_edit.pick_time'), findsNothing);

        await choose(tester, pl.queueScheduleSchedule);
        // The row's label and its button say the same until a time is picked.
        expect(find.text(pl.queueEditPickTime), findsNWidgets(2));

        // Backing out of the calendar picks nothing.
        await openPicker(tester);
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        expect(find.text(pl.queueEditPickTime), findsNWidgets(2));

        await openPicker(tester);
        await confirm(tester); // date
        await confirm(tester); // time
        expect(find.text(pl.queueEditPickTime), findsOneWidget);
        // The calendar proposes an hour from now; both pickers kept it.
        final shown = DateTimeFormats.of(
          tester.element(byLogId('queue_edit.pick_time')),
        ).dateTime(DateTime(2031, 6, 15, 10));
        expect(find.text(shown), findsOneWidget);

        await choose(tester, pl.queueScheduleAsap);
        expect(byLogId('queue_edit.pick_time'), findsNothing);
        await choose(tester, pl.queueScheduleSchedule);
        expect(find.text(shown), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    });
  }
}
