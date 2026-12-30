import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/dash_theme.dart';
import '../../core/models/current_user.dart';
import '../../core/models/queue_settings.dart';
import '../../core/models/server_label_printer.dart';
import '../../l10n/app_localizations.dart';
import '../../providers.dart';
import '../common/dash_async.dart';
import '../admin/admin_screen.dart';
import 'queue_settings_providers.dart';
import 'spoolbuddy_providers.dart';

/// One entry for everything this app can change **on the server** — the
/// configuration every user of that server shares.
///
/// The drawer used to carry these one by one, and the list was only going to
/// grow. Grouping them also draws the line that matters: what is here changes
/// the server for everybody, while Notifications changes this phone.
///
/// Nothing here is gated on [canOpenAdminProvider]. That gate answers `false`
/// for an anonymous session, which is right for accounts and API keys and wrong
/// for settings: with authentication switched off server-side the settings
/// routes are wide open, so the one session with full rights would have been
/// the one that could not find them.
class ServerSettingsScreen extends ConsumerWidget {
  const ServerSettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);

    return DashBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: dashAppBar(context, title: l10n.serverSettingsTitle),
        body: ListView(
          padding: screenListPadding(context),
          children: [
            SettingsEntryTile(
              icon: Icons.local_fire_department_outlined,
              title: l10n.queueSettingsTitle,
              subtitle: l10n.serverSettingsQueueSubtitle,
              onTap: () => context.push('/settings/queue'),
              id: 'server_settings.queue',
            ),
            // Only for a server that answers the key: a write to one that does
            // not is dropped in silence, so it is not offered.
            if (ref
                    .watch(queueSettingsProvider)
                    .value
                    ?.known
                    .contains(QueueSetting.pauseWarningMinutes) ??
                false)
              SettingsEntryTile(
                icon: Icons.pause_circle_outline,
                title: l10n.pauseWarningTitle,
                subtitle: l10n.serverSettingsPauseWarningSubtitle,
                onTap: () => context.push('/settings/pause-warning'),
                id: 'server_settings.pause_warning',
              ),
            if (ref
                    .watch(queueSettingsProvider)
                    .value
                    ?.known
                    .contains(QueueSetting.deleteTimelapse) ??
                false)
              SettingsEntryTile(
                icon: Icons.archive_outlined,
                title: l10n.archiveSettingsTitle,
                subtitle: l10n.serverSettingsArchiveSubtitle,
                onTap: () => context.push('/settings/archive'),
                id: 'server_settings.archive',
              ),
            SettingsEntryTile(
              icon: Icons.build_outlined,
              title: l10n.maintenanceSettingsTitle,
              subtitle: l10n.serverSettingsMaintenanceSubtitle,
              onTap: () => context.push('/settings/maintenance'),
              id: 'server_settings.maintenance',
            ),
            if (ref.watch(profileDefaultsSupportedProvider).orFalse)
              SettingsEntryTile(
                icon: Icons.auto_awesome_outlined,
                title: l10n.profileDefaultsTitle,
                subtitle: l10n.serverSettingsProfileDefaultsSubtitle,
                onTap: () => context.push('/settings/profile-defaults'),
                id: 'server_settings.profile_defaults',
              ),
            // The keys are the capability: a server before #3612 has none.
            if (ServerLabelPrinterSettings.fromSettings(
                  ref.watch(serverSettingsProvider).value ?? const {},
                ) !=
                null)
              SettingsEntryTile(
                icon: Icons.label_outline,
                title: l10n.labelPrinterTitle,
                subtitle: l10n.serverLabelPrinterSubtitle,
                onTap: () => context.push('/settings/server-label-printer'),
                id: 'server_settings.label_printer',
              ),
            // `printers:update`, which no API key holds; a server that would
            // drop the mapping is never offered it.
            if (ref.watch(wledSupportedProvider).orFalse &&
                ref.watch(canUpdatePrintersProvider))
              SettingsEntryTile(
                icon: Icons.lightbulb_outline,
                title: l10n.wledTitle,
                subtitle: l10n.serverSettingsWledSubtitle,
                onTap: () => context.push('/settings/wled'),
                id: 'server_settings.wled',
              ),
            if (ref.watch(threedfpProvider).orFalse)
              SettingsEntryTile(
                icon: Icons.manage_search,
                title: l10n.threedfpTitle,
                subtitle: l10n.serverSettingsThreedfpSubtitle,
                onTap: () => context.push('/settings/threedfp'),
                id: 'server_settings.threedfp',
              ),
            // `inventory:update` is what the write asks for (#4078); without a
            // device that has the setting there is nothing to set.
            if (ref.watch(permissionProvider(Permissions.inventoryUpdate)) &&
                ref.watch(scanWeightDevicesProvider).isNotEmpty)
              SettingsEntryTile(
                icon: Icons.scale_outlined,
                title: l10n.spoolbuddyTitle,
                subtitle: l10n.serverSettingsSpoolbuddySubtitle,
                onTap: () => context.push('/settings/spoolbuddy'),
                id: 'server_settings.spoolbuddy',
              ),
            SettingsEntryTile(
              icon: Icons.cloud_outlined,
              title: l10n.cloudAccountMenu,
              subtitle: l10n.serverSettingsCloudSubtitle,
              onTap: () => context.push('/settings/cloud'),
              id: 'server_settings.cloud',
            ),
            if (ref.watch(canOpenAdminProvider))
              SettingsEntryTile(
                icon: Icons.admin_panel_settings_outlined,
                title: l10n.adminTitle,
                subtitle: l10n.serverSettingsAdminSubtitle,
                onTap: () => context.push('/admin'),
                id: 'server_settings.admin',
              ),
          ],
        ),
      ),
    );
  }
}
