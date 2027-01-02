import 'package:bambuddy_mobile/core/settings/settings_repository.dart';
import 'package:bambuddy_mobile/features/swatches/swatch_providers.dart';
import 'package:bambuddy_mobile/providers.dart';
import 'package:clock/clock.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('a new swatch definition is stamped by the clock, in UTC', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final container = ProviderContainer(
      overrides: [
        settingsRepositoryProvider.overrideWithValue(SettingsRepository(prefs)),
      ],
    );
    addTearDown(container.dispose);

    final entry = await withClock(
      Clock.fixed(DateTime.utc(2031, 4, 5, 6, 7, 8)),
      () => container
          .read(swatchCodesProvider.notifier)
          .add(material: 'PLA', colorName: 'Red'),
    );

    expect(entry.createdAt, '2031-04-05T06:07:08.000Z');
  });
}
