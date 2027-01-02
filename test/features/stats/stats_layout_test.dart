import 'package:bambuddy_mobile/core/demo/demo_backend.dart';
import 'package:bambuddy_mobile/core/settings/appearance_prefs.dart';
import 'package:bambuddy_mobile/features/common/section_card.dart';
import 'package:bambuddy_mobile/features/common/stat_row.dart';
import 'package:bambuddy_mobile/features/stats/statistics_screen.dart';
import 'package:bambuddy_mobile/features/stats/stats_common.dart';
import 'package:bambuddy_mobile/l10n/app_localizations.dart';
import 'package:dash_kit/dash_kit.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../a11y/a11y_harness.dart';
import '../../helpers.dart';

/// A paragraph narrower than its longest word has that word cut in two.
void expectNoBrokenWords(Finder texts) {
  expect(texts, findsWidgets);
  for (final e in texts.evaluate()) {
    final box = e.renderObject! as RenderBox;
    expect(
      box.getMinIntrinsicWidth(double.infinity),
      lessThanOrEqualTo(box.size.width + 0.5),
      reason: e.widget.toString(),
    );
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('page.codeberg.morganmlgman.bambuddy/clock'),
          (call) async => null,
        );
  });

  Future<void> open(
    WidgetTester tester,
    Size window,
    double scale, {
    String language = 'pl',
  }) async {
    DemoBackend.instance = DemoBackend.fresh();
    await a11yPump(
      tester,
      const StatisticsScreen(),
      AccentSource.bambuddy,
      Brightness.dark,
      overrides: [a11yDemoProfileOverride, ...a11yPlatformOverrides],
      window: window,
      textScale: scale,
      language: language,
    );
  }

  Future<void> close(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await a11ySettle(tester, const Duration(seconds: 1));
  }

  Rect card(WidgetTester tester, String title) => tester.getRect(
    find.ancestor(of: find.text(title), matching: find.byType(SectionCard)),
  );

  for (final scale in [1.0, ...testTextScales]) {
    testWidgets('the overview cuts nothing and the gauges stack at large text, '
        'text $scale', (tester) async {
      await open(tester, const Size(360, 1900), scale);

      final texts = find.descendant(
        of: find.byType(StatRow),
        matching: find.byType(RichText),
      );
      expect(texts, findsWidgets);
      expectNoBrokenWords(texts);
      final success = card(tester, pl.statsSuccessRate);
      final accuracy = card(tester, pl.statsTimeAccuracy);
      if (scale == 1.0) {
        expect(accuracy.top, success.top);
      } else {
        expect(accuracy.top, greaterThanOrEqualTo(success.bottom));
      }

      await close(tester);
    });
  }

  // `a11yPump` takes a bare language code, so no regional variant.
  for (final locale in AppLocalizations.supportedLocales.where(
    (l) => l.countryCode == null,
  )) {
    testWidgets('no gauge title breaks mid-word in $locale', (tester) async {
      final l10n = lookupAppLocalizations(locale);
      for (final width in [340.0, 360.0, 411.0]) {
        await open(tester, Size(width, 1900), 1, language: locale.languageCode);
        for (final title in [l10n.statsSuccessRate, l10n.statsTimeAccuracy]) {
          expectNoBrokenWords(find.text(title));
        }
        await close(tester);
      }
    });
  }

  // The narrowest windows the width alone allows side by side, so the measured
  // titles decide: none of them may break, whichever way the cards end up.
  for (final scale in testTextScales) {
    for (final language in ['de', 'pl', 'en']) {
      testWidgets('gauge titles stay whole at the edge width, $language, '
          'text $scale', (tester) async {
        final l10n = lookupAppLocalizations(Locale(language));
        for (
          var width = (340 * scale).ceilToDouble();
          width < 340 * scale + 80;
          width += 4
        ) {
          await open(tester, Size(width, 1900), scale, language: language);
          for (final title in [l10n.statsSuccessRate, l10n.statsTimeAccuracy]) {
            expectNoBrokenWords(find.text(title));
          }
          await close(tester);
        }
      });
    }
  }

  testWidgets('a long title stacks the gauges where a short one fits', (
    tester,
  ) async {
    for (final (language, stacked) in [('de', true), ('en', false)]) {
      final l10n = lookupAppLocalizations(Locale(language));
      await open(tester, const Size(360, 1900), 1, language: language);
      expect(
        card(tester, l10n.statsTimeAccuracy).top >=
            card(tester, l10n.statsSuccessRate).bottom,
        stacked,
        reason: language,
      );
      await close(tester);
    }
  });

  testWidgets('small text does not squeeze the gauges side by side', (
    tester,
  ) async {
    await open(tester, const Size(320, 1900), smallestTextScale);
    expect(
      card(tester, pl.statsTimeAccuracy).top,
      greaterThanOrEqualTo(card(tester, pl.statsSuccessRate).bottom),
    );
    await close(tester);
  });

  testWidgets('a gauge keeps its state when a resize restacks the cards', (
    tester,
  ) async {
    await open(tester, const Size(360, 1900), 1);
    // Each ring's rolling label: the same state means the gauge was not rebuilt.
    List<State> rings() => [
      for (final ring in find.byType(RingGauge).evaluate())
        tester.state(
          find.descendant(
            of: find.byWidget(ring.widget),
            matching: find.byType(DashRollingText),
          ),
        ),
    ];
    final before = rings();
    expect(before, hasLength(2));
    for (final (width, stacked) in [(330.0, true), (360.0, false)]) {
      tester.view.physicalSize =
          Size(width, 1900) * tester.view.devicePixelRatio;
      await tester.pump();
      final success = card(tester, pl.statsSuccessRate);
      final accuracy = card(tester, pl.statsTimeAccuracy);
      expect(accuracy.top >= success.bottom, stacked);
      expect(rings(), before);
    }
    await close(tester);
  });
}
