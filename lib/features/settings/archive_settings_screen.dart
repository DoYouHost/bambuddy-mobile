import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/models/queue_settings.dart';
import '../../core/theme/dash_theme.dart';
import '../../l10n/app_localizations.dart';
import 'server_setting_scaffold.dart';
import 'server_settings_lock.dart';

/// What the server does with a timelapse once it is archived
/// (`delete_timelapse_from_printer`, server #2842).
///
/// A server setting like [PauseWarningScreen]'s: the queue block's reader,
/// writer and lock, one key written at a time, and offered only when
/// `GET /settings` answers the key.
class ArchiveSettingsScreen extends ConsumerWidget {
  const ArchiveSettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    const setting = QueueSetting.deleteTimelapse;

    return serverSettingPage(
      context,
      ref,
      title: l10n.archiveSettingsTitle,
      available: (settings) => settings.known.contains(setting),
      rows: (settings, lock) => [
        SettingsCard(
          rows: [
            SettingsSwitchRow(
              tag: 'archive_settings.delete_timelapse',
              title: l10n.archiveDeleteTimelapseTitle,
              subtitle: l10n.archiveDeleteTimelapseDesc,
              value: settings.flag(setting),
              // Unresolved is not writable, as on the queue screen.
              onChanged: lock == ServerSettingsLock.none
                  ? (v) => writeServerSetting(context, ref, setting, v)
                  : null,
            ),
          ],
        ),
      ],
    );
  }
}
