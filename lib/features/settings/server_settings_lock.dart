import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/models/current_user.dart';
import '../../core/settings/server_profile.dart';
import '../../l10n/app_localizations.dart';
import '../../providers.dart';

/// Why the server settings are on screen but cannot be changed. The rows stay
/// visible either way — reading the configuration is a smaller function, not a
/// blocked one — so each answer is a sentence the user can act on.
enum ServerSettingsLock {
  none,

  /// `SETTINGS_UPDATE` is outside the API-key scope allowlist and on the
  /// explicit denylist (`core/auth.py`): a 403 on every server version.
  apiKey,

  /// A named account without `settings:update`, or one refused by the route.
  permission,
}

/// Whether this session may write `PUT /settings/`, and why not when it may
/// not. Cannot reuse [identifiedPermissionProvider]: that answers `false` for
/// an unknown identity, and with authentication off server-side the route is
/// **open** — the one session with full rights would be the one locked out.
final serverSettingsLockProvider = Provider<AsyncValue<ServerSettingsLock>>((
  ref,
) {
  switch (ref.watch(serverProfileProvider)?.authMode) {
    case AuthMode.apiKey:
      return const AsyncData(ServerSettingsLock.apiKey);
    case AuthMode.none:
      return const AsyncData(ServerSettingsLock.none);
    case AuthMode.jwt:
    case null:
      // Unresolved while `/auth/me` is out: the presumed "yes" would light the
      // form for a moment on a session that turns out to be refused. One that
      // failed is not waited on — presumed like every permission here, and the
      // first write's 403 closes the form.
      final user = ref.watch(currentUserProvider);
      if (!user.hasValue && !user.hasError) return const AsyncLoading();
      final granted = ref.watch(permissionProvider(Permissions.settingsUpdate));
      // The route outranks `/auth/me`, which has been wrong about this before.
      return ref
          .watch(_settingsWritableGate)
          .whenData(
            (writable) => writable && granted
                ? ServerSettingsLock.none
                : ServerSettingsLock.permission,
          );
  }
});

/// What a `PUT /settings/` has answered; unknown reads as writable.
final _settingsWritableGate = capabilityGate(
  (ref) => ref.watch(serverSettingsRepositoryProvider).writableCapability,
);

extension ServerSettingsLockText on ServerSettingsLock? {
  /// The sentence a read-only screen shows, or null when the rows can be
  /// touched, and null too while the verdict is pending, so a banner does not
  /// flash up and disappear on a session that turns out to be allowed.
  String? reason(AppLocalizations l10n) => switch (this) {
    null || ServerSettingsLock.none => null,
    ServerSettingsLock.apiKey => l10n.queueSettingsReadOnlyApiKey,
    ServerSettingsLock.permission => l10n.queueSettingsReadOnlyPermission,
  };
}
