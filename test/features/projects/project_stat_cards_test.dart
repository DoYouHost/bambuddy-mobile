import 'package:bambuddy_mobile/core/models/project.dart';
import 'package:bambuddy_mobile/features/common/stat_row.dart';
import 'package:bambuddy_mobile/features/projects/project_detail_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers.dart';

/// Every tile the card can show: the optional wear cost is on, seven in all.
const _stats = ProjectStats(
  totalArchives: 12,
  totalPrintTimeHours: 48.5,
  totalFilamentGrams: 1250,
  estimatedCost: 36.8,
  totalEnergyKwh: 7.25,
  totalWearCost: 1.5,
  bomTotalItems: 9,
  bomCompletedItems: 4,
);

void main() {
  for (final width in [411.0, 320.0]) {
    for (final scale in [1.0, ...testTextScales]) {
      testWidgets('stat rows at $width dp and text $scale: one per line, '
          'nothing overflows or is cut', (tester) async {
        tester.view.physicalSize = Size(width, 2400);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        await tester.pumpWidget(
          plApp(
            const Scaffold(
              body: SingleChildScrollView(
                child: ProjectStatCards(stats: _stats),
              ),
            ),
            builder: textScaled(scale),
          ),
        );
        await tester.pumpAndSettle();
        // An overflow is a FlutterError, which fails the test on its own.

        final rows = tester.widgetList<StatRow>(find.byType(StatRow));
        expect(rows, hasLength(7));
        final tops = [
          for (var i = 0; i < 7; i++)
            tester.getRect(find.byType(StatRow).at(i)).top,
        ];
        expect({...tops}, hasLength(7));
        for (final e
            in find
                .descendant(
                  of: find.byType(ProjectStatCards),
                  matching: find.byType(RichText),
                )
                .evaluate()) {
          final box = e.renderObject! as RenderBox;
          expect(
            box.getMinIntrinsicWidth(double.infinity),
            lessThanOrEqualTo(box.size.width + 0.5),
            reason: e.widget.toString(),
          );
        }
      });
    }
  }
}
