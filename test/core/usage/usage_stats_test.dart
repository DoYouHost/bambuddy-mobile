import 'package:app_usage/app_usage.dart';
import 'package:bambuddy_mobile/core/settings/settings_repository.dart';
import 'package:bambuddy_mobile/core/usage/usage_stats.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  tearDown(() => UsageStats.reporter = null);

  test('a build with nowhere to send to ignores a stored "granted"', () async {
    // The test build has no USAGE_APP_KEY, which is the build this is about.
    expect(UsageConfig.isConfigured, isFalse);
    SharedPreferences.setMockInitialValues({
      'usage_stats': '{"consent":"granted","days":{"2026-12-07":["screen:/"]}}',
    });
    final prefs = await SharedPreferences.getInstance();

    final reporter = await UsageStats.open(
      PrefsUsageStorage(SettingsRepository(prefs)),
    );

    expect(reporter.consent.name, 'unknown', reason: 'the answer is not read');
    expect(
      UsageStats.reporter,
      isNull,
      reason: 'so the HTTP client adds no tracker either',
    );
    reporter.use('screen:/queue');
    await reporter.flush();
    expect(
      prefs.getString('usage_stats'),
      contains('"consent":"granted"'),
      reason: 'and what is stored is left as it was, not rewritten',
    );
    expect(prefs.getString('usage_stats'), isNot(contains('screen:/queue')));
  });
}
