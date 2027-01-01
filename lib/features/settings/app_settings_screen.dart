import 'dart:math' as math;

import 'package:app_diagnostics/app_diagnostics.dart';
import 'package:app_server_ui/app_server_ui.dart'
    show ServerItem, ServerListSection;
import 'package:app_usage/app_usage.dart' show UsageConsent;
import 'package:app_usage_ui/app_usage_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../news/news_providers.dart';
import '../../core/demo/demo_backend.dart';
import '../../core/settings/appearance_prefs.dart';
import '../../core/theme/app_brand.dart';
import '../../core/theme/appearance_providers.dart';
import '../../core/theme/dash_theme.dart';
import '../../l10n/app_localizations.dart';
import '../../providers.dart';
import '../dashboard/card_collapse_providers.dart';
import '../servers/add_server.dart';
import '../servers/server_items.dart';
import '../tour/tour_beacon.dart';
import '../wall/wall_providers.dart';
import '../label_printer/label_printer_screen.dart';
import 'ams_view_picker.dart';
import 'printer_card_layout_picker.dart';
import 'server_screen.dart';
import 'demo_printers_provider.dart';
import 'watch_settings.dart';

enum _Section { phone, watch, labelPrinter }

/// What this app does on this phone, as opposed to [ServerSettingsScreen],
/// whose settings every user of the server shares — split by the device each
/// part is about: the phone, a paired watch, the label printer.
class AppSettingsScreen extends ConsumerStatefulWidget {
  const AppSettingsScreen({super.key});

  @override
  ConsumerState<AppSettingsScreen> createState() => _AppSettingsScreenState();
}

class _AppSettingsScreenState extends ConsumerState<AppSettingsScreen> {
  var _section = _Section.phone;

  /// Sections opened so far. Each is built the first time it is chosen, so the
  /// screen does not ask the label printer anything until that tab is open,
  /// and kept alive after, so switching away loses no half-typed address.
  final _opened = {_Section.phone};

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return DashBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: dashAppBar(context, title: l10n.appSettingsTitle),
        body: ListView(
          padding: screenListPadding(context),
          children: [
            SizedBox(
              width: double.infinity,
              child: SegmentedButton<_Section>(
                segments: [
                  ButtonSegment(
                    value: _Section.phone,
                    icon: const Icon(
                      Icons.smartphone_outlined,
                      size: DashIcon.sm,
                    ),
                    label: Text(l10n.appSettingsPhone),
                  ),
                  ButtonSegment(
                    value: _Section.watch,
                    icon: const Icon(Icons.watch_outlined, size: DashIcon.sm),
                    label: Text(l10n.watchSettingsTitle),
                  ),
                  ButtonSegment(
                    value: _Section.labelPrinter,
                    icon: const Icon(Icons.label_outline, size: DashIcon.sm),
                    label: Text(l10n.appSettingsLabelPrinter),
                  ),
                ],
                selected: {_section},
                showSelectedIcon: false,
                onSelectionChanged: (picked) =>
                    setState(() => _opened.add(_section = picked.first)),
              ),
            ).tagged('app_settings.section'),
            const SizedBox(height: DashSpace.xl),
            for (final section in _opened)
              Visibility(
                visible: section == _section,
                maintainState: true,
                child: switch (section) {
                  _Section.phone => Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: _phone(context),
                  ),
                  _Section.watch => const WatchSettings(),
                  _Section.labelPrinter => const LabelPrinterSettings(),
                },
              ),
          ],
        ),
      ),
    );
  }

  void _openServer(String id) {
    // The second of two taps.
    if (ModalRoute.of(context)?.isCurrent == false) return;
    Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => ServerScreen(serverId: id)));
  }

  List<Widget> _phone(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    // Not in the tour: signing out there would end the tour's demo.
    final servers = ref.watch(tourBeaconProvider) == null
        ? ref.watch(serverItemsProvider)
        : const <ServerItem>[];
    return [
      if (servers.length > 1) ...[
        ServerListSection(
          area: 'app_settings',
          servers: servers,
          onOpen: _openServer,
          onAdd: () => openAddServer(context),
        ),
        const SizedBox(height: DashSpace.xl),
      ],
      SettingsSectionHeader(l10n.appearanceTitle),
      const _AppearanceCard(),
      const SizedBox(height: DashSpace.xl),
      SettingsSectionHeader(l10n.navDashboard),
      SettingsCard(
        rows: [
          const PrinterCardLayoutPicker(),
          SettingsSwitchRow(
            tag: 'app_settings.collapse_printer_cards',
            title: l10n.collapsePrinterCardsTitle,
            subtitle: l10n.collapsePrinterCardsDesc,
            value: ref.watch(printerCardsCollapsedByDefaultProvider),
            onChanged: ref
                .read(printerCardsCollapsedByDefaultProvider.notifier)
                .set,
          ),
          const AmsViewPicker(),
        ],
      ),
      const SizedBox(height: DashSpace.xl),
      SettingsSectionHeader(l10n.wallModeTitle),
      SettingsCard(
        rows: [
          SettingsSwitchRow(
            tag: 'app_settings.wall_keep_awake',
            title: l10n.wallKeepAwakeTitle,
            subtitle: l10n.wallKeepAwakeDesc,
            value: ref.watch(wallKeepAwakeProvider),
            onChanged: ref.read(wallKeepAwakeProvider.notifier).set,
          ),
        ],
      ),
      // Demo only: on a real server the number of printing machines is
      // the server's business, and this row would be a lie.
      if (ref.watch(serverProfileProvider) case final profile?
          when profile.isDemo) ...[
        const SizedBox(height: DashSpace.xl),
        SettingsSectionHeader(l10n.demoSettingsSection),
        SettingsCard(
          rows: [
            SettingsSlider(
              tag: 'app_settings.demo_printing_count',
              label: (_) => l10n.demoPrintingCountTitle,
              subtitle: l10n.demoPrintingCountDesc,
              // A count picked in the other demo may be past this one's end.
              value: math.min(
                ref.watch(demoPrintingCountProvider),
                DemoBackend.instance.maxPrintingFor(profile.baseUrl),
              ),
              min: 0,
              max: DemoBackend.instance.maxPrintingFor(profile.baseUrl),
              enabled: true,
              onChanged: (v) =>
                  ref.read(demoPrintingCountProvider.notifier).preview(v),
              onChangeEnd: (v) =>
                  ref.read(demoPrintingCountProvider.notifier).set(v),
            ),
          ],
        ),
      ],
      if (servers case [final server]) ...[
        const SizedBox(height: DashSpace.xl),
        SettingsEntryTile(
          icon: Icons.dns_outlined,
          title: l10n.serverPageTitle,
          subtitle: l10n.serverPageSubtitle,
          onTap: () => _openServer(server.id),
          id: 'app_settings.server',
        ),
      ],
      const SizedBox(height: DashSpace.xl),
      SettingsSectionHeader(l10n.notifSettingsTitle),
      SettingsEntryTile(
        icon: Icons.tune_rounded,
        title: l10n.notifEventsMenu,
        subtitle: l10n.appSettingsNotificationsSubtitle,
        onTap: () => context.push('/settings/notifications'),
        id: 'app_settings.notifications',
      ),
      const SizedBox(height: DashSpace.xl),
      SettingsSectionHeader(l10n.announcementsTitle),
      SettingsCard(
        rows: [
          SettingsSwitchRow(
            tag: 'app_settings.news',
            title: l10n.newsTitle,
            subtitle: l10n.newsDesc,
            value: ref.watch(newsEnabledProvider),
            onChanged: ref.read(newsEnabledProvider.notifier).set,
          ),
        ],
      ),
      // Only a build that has somewhere to send to; see docs/30-usage-stats.md.
      if (ref.watch(usageAvailableProvider)) ...[
        const SizedBox(height: DashSpace.xl),
        SettingsSectionHeader(UsageLocalizations.of(context).usageSectionTitle),
        SettingsCard(
          rows: [
            SettingsSwitchRow(
              tag: 'app_settings.usage_stats',
              title: UsageLocalizations.of(context).usageSwitchTitle,
              subtitle: l10n.usageSwitchDesc,
              value: ref.watch(usageControllerProvider) == UsageConsent.granted,
              onChanged: (on) => ref
                  .read(usageControllerProvider.notifier)
                  .setConsent(on ? UsageConsent.granted : UsageConsent.denied),
            ),
          ],
        ),
        const SizedBox(height: DashSpace.sm),
        SettingsEntryTile(
          icon: Icons.list_alt_rounded,
          title: UsageLocalizations.of(context).usageDetailsTitle,
          subtitle: UsageLocalizations.of(context).usageDetailsSubtitle,
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute<void>(builder: (_) => const UsageDetailsScreen()),
          ),
          id: 'app_settings.usage_details',
        ),
      ],
      const SizedBox(height: DashSpace.xl),
      SettingsSectionHeader(l10n.alarmHeader),
      SettingsEntryTile(
        icon: Icons.alarm_rounded,
        title: l10n.alarmTitle,
        subtitle: l10n.alarmSettingsSubtitle,
        onTap: () => context.push('/settings/alarm'),
        id: 'app_settings.alarm',
      ),
      // The tour's own copy of this screen would start a tour in a tour.
      if (ref.watch(tourBeaconProvider) == null) ...[
        const SizedBox(height: DashSpace.xl),
        SettingsEntryTile(
          icon: Icons.lightbulb_outline_rounded,
          title: l10n.tipsTitle,
          subtitle: l10n.tipsSubtitle,
          onTap: () => context.push('/settings/tips'),
          id: 'app_settings.tips',
        ),
      ],
    ];
  }
}

/// Accent and light/dark, the two choices of how the app looks on this phone.
class _AppearanceCard extends ConsumerWidget {
  const _AppearanceCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final t = DashTokens.of(context);
    final prefs = ref.watch(appearanceProvider);
    final notifier = ref.read(appearanceProvider.notifier);
    final system = ref.watch(systemSchemesProvider);
    // A stored "System" stays listed on a phone without a palette, or the field
    // would show no choice at all.
    final accents = [
      for (final a in AccentSource.values)
        if (a != AccentSource.system ||
            system != null ||
            prefs.accent == AccentSource.system)
          a,
    ];

    return SettingsCard(
      rows: [
        Padding(
          padding: const EdgeInsets.all(DashSpace.sm),
          child: dashCombo<AccentSource>(
            context,
            id: 'app_settings.accent',
            label: Text(l10n.appearanceAccent),
            initialSelection: prefs.accent,
            onSelected: (a) {
              if (a != null) {
                notifier.set(ref.read(appearanceProvider).copyWith(accent: a));
              }
            },
            entries: [
              for (final a in accents)
                DropdownMenuEntry(
                  value: a,
                  label: accentLabel(l10n, a),
                  leadingIcon: AccentDot(
                    resolveBrand(a, system).of(t.brightness).fill,
                  ),
                  labelWidget: logTag(
                    _accentIds[a]!,
                    Text(accentLabel(l10n, a)),
                  ),
                ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(DashSpace.sm),
          child: dashCombo<ThemeMode>(
            context,
            id: 'app_settings.theme_mode',
            label: Text(l10n.appearanceMode),
            initialSelection: prefs.mode,
            onSelected: (m) {
              if (m != null) {
                notifier.set(ref.read(appearanceProvider).copyWith(mode: m));
              }
            },
            entries: [
              for (final m in ThemeMode.values)
                DropdownMenuEntry(
                  value: m,
                  label: _modeLabel(l10n, m),
                  labelWidget: logTag(_modeIds[m]!, Text(_modeLabel(l10n, m))),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

/// An accent's colour beside its name in a select.
class AccentDot extends StatelessWidget {
  const AccentDot(this.color, {super.key});

  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    width: DashSize.d16,
    height: DashSize.d16,
    decoration: BoxDecoration(color: color, shape: BoxShape.circle),
  );
}

String accentLabel(AppLocalizations l10n, AccentSource a) => switch (a) {
  AccentSource.bambuddy => l10n.appearanceAccentBambuddy,
  AccentSource.system => l10n.appearanceAccentSystem,
  AccentSource.blue => l10n.appearanceAccentBlue,
  AccentSource.purple => l10n.appearanceAccentPurple,
  AccentSource.orange => l10n.appearanceAccentOrange,
  AccentSource.pink => l10n.appearanceAccentPink,
  AccentSource.graphite => l10n.appearanceAccentGraphite,
};

String _modeLabel(AppLocalizations l10n, ThemeMode m) => switch (m) {
  ThemeMode.system => l10n.appearanceModeSystem,
  ThemeMode.light => l10n.appearanceModeLight,
  ThemeMode.dark => l10n.appearanceModeDark,
};

// Literal ids: an interpolated one would slip past the redactor's shape check.
const _accentIds = {
  AccentSource.bambuddy: 'app_settings.accent.bambuddy',
  AccentSource.system: 'app_settings.accent.system',
  AccentSource.blue: 'app_settings.accent.blue',
  AccentSource.purple: 'app_settings.accent.purple',
  AccentSource.orange: 'app_settings.accent.orange',
  AccentSource.pink: 'app_settings.accent.pink',
  AccentSource.graphite: 'app_settings.accent.graphite',
};

const _modeIds = {
  ThemeMode.system: 'app_settings.theme_mode.system',
  ThemeMode.light: 'app_settings.theme_mode.light',
  ThemeMode.dark: 'app_settings.theme_mode.dark',
};
