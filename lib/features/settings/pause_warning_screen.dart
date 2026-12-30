import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/format/duration_format.dart';
import '../../core/models/queue_settings.dart';
import '../../core/theme/dash_theme.dart';
import '../../l10n/app_localizations.dart';
import 'queue_settings_providers.dart';
import 'server_setting_scaffold.dart';
import 'server_settings_lock.dart';

/// How long before a slicer pause the server — and this app — warn (server
/// #2984, `pause_warning_minutes`).
///
/// A **server** setting, so it lives in the settings hub and says so. Who may
/// change it is the queue settings' own answer ([serverSettingsLockProvider]):
/// an account with `settings:update`, or a server with authentication off. For
/// everyone else the slider stays on screen with the server's value and a line
/// saying why it cannot move — reading it is a smaller function, not a blocked
/// one, and the app warns by it all the same.
class PauseWarningScreen extends ConsumerWidget {
  const PauseWarningScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    return serverSettingPage(
      context,
      ref,
      title: l10n.pauseWarningTitle,
      available: (settings) =>
          settings.known.contains(QueueSetting.pauseWarningMinutes),
      rows: (settings, lock) => [_slider(context, ref, settings, lock, l10n)],
    );
  }

  Widget _slider(
    BuildContext context,
    WidgetRef ref,
    QueueSettings settings,
    ServerSettingsLock? lock,
    AppLocalizations l10n,
  ) {
    const setting = QueueSetting.pauseWarningMinutes;
    final minutes = settings.number(setting);
    return SettingsCard(
      rows: [
        SettingsSlider(
          tag: 'queue_settings.pause_warning_minutes',
          label: (v) => l10n.pauseWarningLabel(formatMinutes(l10n, v)),
          subtitle: l10n.pauseWarningDesc,
          bubble: (v) => formatMinutes(l10n, v),
          value: minutes,
          min: setting.min!,
          max: setting.max!,
          // Unresolved is not writable, as on the queue screen.
          enabled: lock == ServerSettingsLock.none,
          onChanged: (v) =>
              ref.read(queueSettingsProvider.notifier).preview(setting, v),
          onChangeEnd: (v) => writeServerSetting(context, ref, setting, v),
        ),
      ],
    );
  }
}
