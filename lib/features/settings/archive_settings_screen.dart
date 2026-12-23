import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/models/queue_settings.dart';
import '../../core/theme/dash_theme.dart';
import '../../l10n/app_localizations.dart';
import '../../l10n/error_messages.dart';
import '../../providers.dart';
import '../common/dash_async.dart';
import 'queue_settings_providers.dart';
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
    final lock = ref.watch(serverSettingsLockProvider).value;
    final reason = lock.reason(l10n);
    const setting = QueueSetting.deleteTimelapse;

    return DashBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: dashAppBar(context, title: l10n.archiveSettingsTitle),
        body: RefreshIndicator(
          onRefresh: () async {
            ref.invalidate(serverSettingsRepositoryProvider);
            await ref.read(serverSettingsProvider.notifier).refresh();
          },
          child: dashAsync(
            context,
            ref.watch(queueSettingsProvider),
            onRetry: () => ref.invalidate(serverSettingsProvider),
            data: (settings) => settings.known.contains(setting)
                ? ListView(
                    padding: screenListPadding(context),
                    children: [
                      if (reason != null) ...[
                        InlineNote(
                          reason,
                          icon: Icons.lock_outline,
                          padding: const EdgeInsets.symmetric(
                            horizontal: DashSpace.xs,
                          ),
                        ),
                        const SizedBox(height: DashSpace.md),
                      ],
                      SettingsCard(
                        rows: [
                          SettingsSwitchRow(
                            tag: 'archive_settings.delete_timelapse',
                            title: l10n.archiveDeleteTimelapseTitle,
                            subtitle: l10n.archiveDeleteTimelapseDesc,
                            value: settings.flag(setting),
                            // Unresolved is not writable, as on the queue screen.
                            onChanged: lock == ServerSettingsLock.none
                                ? (v) async {
                                    final messenger = ScaffoldMessenger.of(
                                      context,
                                    );
                                    final outcome = await ref
                                        .read(queueSettingsProvider.notifier)
                                        .set(setting, v);
                                    if (outcome.messageFor(l10n)
                                        case final message?) {
                                      messenger.snack(message);
                                    }
                                  }
                                : null,
                          ),
                        ],
                      ),
                    ],
                  )
                : EmptyStateView(
                    message: l10n.queueSettingsUnavailable,
                    icon: Icons.tune,
                  ),
          ),
        ),
      ),
    );
  }
}
