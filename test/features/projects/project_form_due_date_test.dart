import 'package:bambuddy_mobile/features/projects/project_form_screen.dart';
import 'package:clock/clock.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers.dart';

void main() {
  testWidgets('the due date calendar opens on the clock\'s day, not the real '
      'one', (tester) async {
    await withClock(Clock.fixed(DateTime(2031, 6, 15, 9)), () async {
      await pumpPhone(
        tester,
        const ProjectFormScreen(),
        overrides: [noServerProfileOverride],
      );
      await tester.ensureVisible(byLogId('project_form.due_date'));
      await tester.tap(byLogId('project_form.due_date'));
      await tester.pumpAndSettle();
    });

    final dialog = tester.widget<DatePickerDialog>(
      find.byType(DatePickerDialog),
    );
    expect(dialog.initialDate, DateTime(2031, 6, 15));
    expect(dialog.firstDate, DateTime(2030));
    expect(dialog.lastDate, DateTime(2041));
  });
}
