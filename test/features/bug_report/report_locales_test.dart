import 'package:app_diagnostics/app_diagnostics.dart';
import 'package:app_report_ui/app_report_ui.dart';
import 'package:bambuddy_mobile/app.dart';
import 'package:bambuddy_mobile/core/diagnostics/report_config.dart';
import 'package:bambuddy_mobile/features/bug_report/report_wiring.dart';
import 'package:bambuddy_mobile/l10n/app_localizations.dart';
import 'package:bambuddy_mobile/providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../helpers.dart';

/// The report screen's words come from a shared package with translations of its
/// own. A language the app ships and the package does not left the screen
/// unbuildable (no `ReportLocalizations` loaded, so `ReportLocalizations.of`
/// throws).
void main() {
  late SharedPreferences prefs;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
  });

  final english = lookupReportLocalizations(const Locale('en'));

  for (final locale in AppLocalizations.supportedLocales) {
    for (final scale in [1.0, 1.5, 2.0]) {
      testWidgets('the report screen opens in $locale at text scale $scale', (
        tester,
      ) async {
        usePhoneWindow(tester);
        tester.platformDispatcher.textScaleFactorTestValue = scale;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        await tester.pumpWidget(
          ProviderScope(
            retry: neverRetry,
            overrides: [
              sharedPreferencesProvider.overrideWithValue(prefs),
              diagnosticRecorderProvider.overrideWith(
                (ref) => DiagnosticRecorder(
                  sessions: ref
                      .watch(settingsRepositoryProvider)
                      .diagnosticsSessions,
                  redactor: bambuddyRedactor,
                  sessionDuration: recordingLimit,
                  sessionBytes: recordingSizeLimit,
                  loadFacts: () async => const SessionFacts(app: '1.0.0+1'),
                  resolveDirectory: () async => null,
                ),
              ),
              reportBindingsOverride,
            ],
            child: MaterialApp(
              locale: locale,
              localizationsDelegates: appLocalizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: const BugReportScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // The package must carry the region too: its delegate matches on the
        // language alone, so a missing pt_BR would fall back to pt unnoticed.
        expect(ReportLocalizations.supportedLocales, contains(locale));
        final words = lookupReportLocalizations(locale);
        expect(find.text(words.bugReportTitle), findsOneWidget);
        if (locale.languageCode != 'en') {
          expect(words.bugReportTitle, isNot(english.bugReportTitle));
        }
        // The request forms carry other strings than the bug's.
        for (final (kind, header) in [
          (words.bugReportKindChange, words.bugReportChangeHeader),
          (words.bugReportKindFeature, words.bugReportFeatureHeader),
        ]) {
          await tester.tap(find.text(kind));
          await tester.pumpAndSettle();
          // A tap that misses only warns, so the form that opened is asserted.
          expect(find.text(header), findsOneWidget);
        }
        expect(tester.takeException(), isNull);
      });
    }
  }
}
