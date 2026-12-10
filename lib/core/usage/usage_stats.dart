import 'package:app_usage/app_usage.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../settings/settings_repository.dart';

/// Where usage statistics go, taken from the build. A build without both has
/// nowhere to send to: the switch is not offered and nothing is ever recorded.
class UsageConfig {
  static const appKey = String.fromEnvironment('USAGE_APP_KEY');
  static const host = String.fromEnvironment('USAGE_HOST');

  static bool get isConfigured => appKey.isNotEmpty && host.isNotEmpty;
}

class _PrefsUsageStorage implements UsageStorage {
  _PrefsUsageStorage(this._settings);

  final SettingsRepository _settings;

  @override
  Future<String?> read() async => _settings.loadUsageStats();

  @override
  Future<void> write(String value) => _settings.saveUsageStats(value);
}

class _NoTransport implements UsageTransport {
  const _NoTransport();

  @override
  Future<void> send(String id, {required String day}) async {}

  @override
  Future<void> discardQueued() async {}
}

/// The reporter of the UI isolate.
///
/// A static as well as a provider because [createBareDio] builds clients where
/// there is no `ref`. Another isolate (the print monitor, a notification button)
/// never runs `main`, so it sees null here and counts nothing: a write made from
/// a notification is the one action these statistics do not see.
class UsageStats {
  static UsageReporter? reporter;

  /// Reads the stored consent, so the very first frame already knows it.
  ///
  /// A build with nowhere to send to reads nothing and records nothing: handing
  /// back the stored "granted" would have the router and the HTTP client keep
  /// filling the ledger for a switch that is not even shown.
  static Future<UsageReporter> open(SharedPreferences prefs) async {
    if (!UsageConfig.isConfigured) return inert();
    final opened = UsageReporter(
      storage: _PrefsUsageStorage(SettingsRepository(prefs)),
      transport: UsageConfig.isConfigured
          ? AptabaseTransport(
              appKey: UsageConfig.appKey,
              host: UsageConfig.host,
            )
          : const _NoTransport(),
    );
    await opened.load();
    return reporter = opened;
  }

  /// A reporter that never records: the default of the provider, so a test that
  /// builds the router or an HTTP client needs no setup for it.
  static UsageReporter inert() =>
      UsageReporter(storage: _InertStorage(), transport: const _NoTransport());
}

class _InertStorage implements UsageStorage {
  @override
  Future<String?> read() async => null;

  @override
  Future<void> write(String value) async {}
}

/// Route words after which the next path segment is a value. The project
/// attachment route puts a file name in the path, and one with no dot and no
/// capital has the shape of a route word.
const Set<String> usageValueWords = {'attachments'};

/// Writes that are not the user's doing: signing in, the stream and API tokens,
/// key management.
final RegExp usageIgnoredPaths = RegExp(r'/(auth|token|api-keys|login)(/|$)');
