import 'package:app_diagnostics/app_diagnostics.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/models/spoolbuddy_device.dart';
import '../../core/theme/dash_theme.dart';
import '../../l10n/app_localizations.dart';
import '../common/dash_async.dart';
import 'spoolbuddy_providers.dart';

/// The scale setting of every SpoolBuddy that has it (#4078), as the web's
/// `ScanStartWeight` in the SpoolBuddy settings.
class SpoolBuddyScreen extends ConsumerWidget {
  const SpoolBuddyScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    return DashBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: dashAppBar(context, title: l10n.spoolbuddyTitle),
        body: RefreshIndicator(
          onRefresh: () => ref.refresh(spoolbuddyDevicesProvider.future),
          child: dashAsync(
            context,
            ref.watch(spoolbuddyDevicesProvider),
            onRetry: () => ref.invalidate(spoolbuddyDevicesProvider),
            data: (_) {
              final devices = ref.watch(scanWeightDevicesProvider);
              if (devices.isEmpty) {
                return EmptyStateView(
                  message: l10n.spoolbuddyNone,
                  icon: Icons.scale_outlined,
                );
              }
              return ListView.separated(
                padding: screenListPadding(context),
                itemCount: devices.length,
                separatorBuilder: (_, _) =>
                    const SizedBox(height: DashSpace.md),
                itemBuilder: (_, i) => _DeviceCard(device: devices[i]),
              );
            },
          ),
        ),
      ),
    );
  }
}

class _DeviceCard extends ConsumerWidget {
  const _DeviceCard({required this.device});

  final SpoolBuddyDevice device;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = DashTokens.of(context);
    final l10n = AppLocalizations.of(context);
    final edit = ref.watch(
      scanStartWeightProvider.select((m) => m[device.deviceId]),
    );
    final grams = edit?.draft ?? device.scanStartWeight!;
    void step({required bool up}) =>
        ref.read(scanStartWeightProvider.notifier).step(device, up: up);
    // The answer takes the hint's place, as on the web.
    final (hint, colour) = switch (edit?.result) {
      ScanWeightResult.saved => (l10n.maintenanceSaved, t.accentGreenInk),
      ScanWeightResult.failed => (l10n.scanStartWeightFailed, t.dangerInk),
      null => (l10n.scanStartWeightDesc, t.textSecondary),
    };
    return SettingsCard(
      rows: [
        Padding(
          padding: const EdgeInsets.all(DashSpace.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                device.hostname.isEmpty ? device.deviceId : device.hostname,
                style: t.titleSm,
              ),
              const SizedBox(height: DashSpace.md),
              Text(l10n.scanStartWeight, style: t.bodyStrong),
              Semantics(
                liveRegion: true,
                child: Text(hint, style: t.label.copyWith(color: colour)),
              ),
              const SizedBox(height: DashSpace.sm),
              Row(
                children: [
                  Expanded(
                    child: Semantics(
                      liveRegion: true,
                      child: Text('$grams\u00a0g', style: t.monoTitle),
                    ),
                  ),
                  IconButton(
                    tooltip: l10n.scanStartWeightLess,
                    onPressed: grams <= scanStartWeightMin
                        ? null
                        : () => step(up: false),
                    icon: const Icon(Icons.remove),
                  ).tagged('spoolbuddy.weight_less'),
                  IconButton(
                    tooltip: l10n.scanStartWeightMore,
                    onPressed: grams >= scanStartWeightMax
                        ? null
                        : () => step(up: true),
                    icon: const Icon(Icons.add),
                  ).tagged('spoolbuddy.weight_more'),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}
