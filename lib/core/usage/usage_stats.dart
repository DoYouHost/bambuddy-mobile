import 'package:app_usage/app_usage.dart';

import '../settings/settings_repository.dart';

/// Keeps the consent and the ledger where this app has always kept them.
class PrefsUsageStorage implements UsageStorage {
  PrefsUsageStorage(this._settings);

  final SettingsRepository _settings;

  @override
  Future<String?> read() async => _settings.loadUsageStats();

  @override
  Future<void> write(String value) => _settings.saveUsageStats(value);
}

/// Route words after which the next path segment is a value. The project
/// attachment route puts a file name in the path, and one with no dot and no
/// capital has the shape of a route word.
const Set<String> usageValueWords = {'attachments'};

/// Writes that are not the user's doing: signing in, the stream and API tokens,
/// key management.
final RegExp usageIgnoredPaths = RegExp(r'/(auth|token|api-keys|login)(/|$)');
