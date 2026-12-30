import 'package:bambuddy_mobile/features/locations/printer_location_icons.dart';
import 'package:bambuddy_mobile/features/maintenance/maintenance_icons.dart';
import 'package:bambuddy_mobile/l10n/app_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

/// A choice the `pickerIconName` select misses is read as the bare "Icon".
void main() {
  test('every offered icon has a name of its own in every language', () {
    final names = [
      for (final name in maintenanceIconNames) name.toLowerCase(),
      for (final name in printerLocationIcons.keys) name.replaceAll('-', ''),
    ];
    for (final locale in AppLocalizations.supportedLocales) {
      final l10n = lookupAppLocalizations(locale);
      final fallback = l10n.pickerIconName('nothing');
      for (final name in names) {
        expect(
          l10n.pickerIconName(name),
          isNot(fallback),
          reason: '$locale $name',
        );
      }
    }
  });
}
