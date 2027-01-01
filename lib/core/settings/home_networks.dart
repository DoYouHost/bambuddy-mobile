import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_android/shared_preferences_android.dart';

/// The names of the home Wi-Fi networks a server's local address is used on.
/// They say where somebody lives: never logged, sent to the watch or backed up.
abstract interface class HomeNetworks {
  /// Empty also when they cannot be read: the default address is then used.
  Future<List<String>> read(String serverId);

  /// An empty list removes them.
  Future<void> write(String serverId, List<String> ssids);
}

/// In a preferences file of its own, because a backup rule names whole files.
class PrefsHomeNetworks implements HomeNetworks {
  const PrefsHomeNetworks();

  /// Named in `data_extraction_rules.xml` and `full_backup_content.xml`.
  static const fileName = 'home_networks';

  SharedPreferencesAsync get _prefs => SharedPreferencesAsync(
    options: const SharedPreferencesAsyncAndroidOptions(
      backend: SharedPreferencesAndroidBackendLibrary.SharedPreferences,
      originalSharedPreferencesOptions: AndroidSharedPreferencesStoreOptions(
        fileName: fileName,
      ),
    ),
  );

  @override
  Future<List<String>> read(String serverId) async {
    try {
      return await _prefs.getStringList(serverId) ?? const [];
    } on Object {
      return const [];
    }
  }

  @override
  Future<void> write(String serverId, List<String> ssids) => ssids.isEmpty
      ? _prefs.remove(serverId)
      : _prefs.setStringList(serverId, ssids);
}
