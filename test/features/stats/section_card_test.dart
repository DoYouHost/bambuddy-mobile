import 'package:bambuddy_mobile/features/common/section_card.dart';
import 'package:bambuddy_mobile/features/stats/stats_common.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers.dart';

void main() {
  for (final scale in testTextScales) {
    testWidgets('a section card holds its title and metric toggle at text '
        '$scale', (tester) async {
      tester.view.physicalSize = const Size(411, 1200);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        plApp(
          Scaffold(
            body: SectionCard(
              icon: Icons.error_outline,
              title: pl.statsFailureAnalysis,
              stackAction: true,
              action: MetricToggle(value: StatMetric.weight, onChanged: _no),
              child: SizedBox(height: 20),
            ),
          ),
          builder: textScaled(scale),
        ),
      );

      expect(tester.takeException(), isNull);
      final title = tester.getRect(find.text(pl.statsFailureAnalysis));
      final toggle = tester.getRect(byLogId('stats.metric'));
      expect(toggle.right, lessThanOrEqualTo(411));
      if (toggle.top >= title.bottom) {
        expect(
          toggle.width,
          greaterThan(411 - 2 * 32 - 2),
          reason: 'under the title it spans the card, not hugging the left',
        );
      } else {
        expect(title.right, lessThanOrEqualTo(toggle.left));
      }
      if (scale == testTextScales.last) {
        expect(toggle.top, greaterThanOrEqualTo(title.bottom));
      }
    });
  }

  for (final withAction in [true, false]) {
    testWidgets('a title that does not fit beside its action stays at the '
        'start, action $withAction', (tester) async {
      tester.view.physicalSize = const Size(320, 1200);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        plApp(
          Scaffold(
            body: SectionCard(
              icon: Icons.notes_outlined,
              title: pl.projectNotes,
              action: withAction
                  ? TextButton(
                      onPressed: () {},
                      child: Text(pl.projectLinkFolder),
                    )
                  : null,
              child: const SizedBox(height: 20),
            ),
          ),
          builder: textScaled(testTextScales.last),
        ),
      );

      final icon = tester.getRect(find.byIcon(Icons.notes_outlined));
      expect(icon.left, lessThan(32));
      if (withAction) {
        expect(
          tester.getRect(find.byType(TextButton)).top,
          greaterThanOrEqualTo(
            tester.getRect(find.text(pl.projectNotes)).bottom,
          ),
          reason: 'the case under test is the wrapped one',
        );
        expect(
          tester.getRect(find.byType(TextButton)).right,
          greaterThan(320 - 16),
          reason: 'it drops to the end of the card, not under the icon',
        );
      }
    });
  }

  testWidgets('an icon action stays beside a title that wraps', (tester) async {
    tester.view.physicalSize = const Size(320, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      plApp(
        Scaffold(
          body: SectionCard(
            icon: Icons.error_outline,
            iconAction: true,
            title: pl.statsFailureAnalysis,
            action: IconButton(
              onPressed: () {},
              icon: const Icon(Icons.receipt_long_outlined),
            ),
            child: const SizedBox(height: 20),
          ),
        ),
        builder: textScaled(testTextScales.last),
      ),
    );

    final title = tester.getRect(find.text(pl.statsFailureAnalysis));
    final button = tester.getRect(find.byType(IconButton));
    expect(button.left, greaterThanOrEqualTo(title.right));
    expect(button.top, lessThan(title.bottom));
  });
}

void _no(StatMetric _) {}
