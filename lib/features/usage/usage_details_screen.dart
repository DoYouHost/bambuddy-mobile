import 'package:app_usage/app_usage.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/dash_theme.dart';
import '../../l10n/app_localizations.dart';

/// One day of statistics as it would leave the phone. Built from the same id
/// builders the trackers use, so the example cannot drift from what is sent; a
/// test holds every line to the ledger's alphabet. The system line is
/// illustrative: the real one carries the installed versions.
final List<String> usageExampleIds = [
  UsageRouteTracker.idOf('/queue'),
  UsageRouteTracker.idOf('/inventory'),
  UsageTapTracker.idOf('queue.add'),
  UsageActionTracker.idOf('POST', '/api/v1/queue'),
  UsageActionTracker.idOf('POST', '/api/v1/queue/:id/start'),
  UsageServerTracker.idOf('1.3.3'),
];

const _exampleDay = '2026-12-09';
const _exampleSystem = 'Android 15, 0.18.1, en_US';

/// What the usage statistics contain, in the order a reader asks: what is sent,
/// what is not, and last an example, so the list of what is *not* sent stays on
/// the first screen at a large text size.
class UsageDetailsScreen extends ConsumerWidget {
  const UsageDetailsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final t = DashTokens.of(context);
    return DashBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: dashAppBar(context, title: l10n.usageDetailsTitle),
        body: ListView(
          padding: screenListPadding(context),
          children: [
            SettingsSectionHeader(l10n.usageSentHeader),
            SettingsCard(
              rows: [
                _Item(l10n.usageSentScreens, example: l10n.usageSentScreensEx),
                _Item(l10n.usageSentTaps, example: l10n.usageSentTapsEx),
                _Item(l10n.usageSentWrites, example: l10n.usageSentWritesEx),
                _Item(l10n.usageSentServer),
                _Item(l10n.usageSentSystem),
              ],
            ),
            Padding(
              padding: const EdgeInsets.only(top: DashSpace.sm),
              child: Text(
                l10n.usageSentNote,
                style: t.labelSoft.copyWith(color: t.textSecondary),
              ),
            ),
            const SizedBox(height: DashSpace.xl),
            SettingsSectionHeader(l10n.usageNotSentHeader),
            SettingsCard(
              rows: [
                _Item(l10n.usageNotSentNames),
                _Item(l10n.usageNotSentSecrets),
                _Item(l10n.usageNotSentDevice),
              ],
            ),
            // Named outright, below the list of what is not sent, so a large
            // text size never pushes that list off the first screen.
            Padding(
              padding: const EdgeInsets.only(top: DashSpace.sm),
              child: Text(
                l10n.usageServerNote,
                style: t.labelSoft.copyWith(color: t.textSecondary),
              ),
            ),
            const SizedBox(height: DashSpace.xl),
            SettingsSectionHeader(l10n.usageExampleHeader),
            const _Example(),
          ],
        ),
      ),
    );
  }
}

class _Item extends StatelessWidget {
  const _Item(this.title, {this.example});

  final String title;
  final String? example;

  @override
  Widget build(BuildContext context) {
    final t = DashTokens.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: DashSpace.lg,
        vertical: DashSpace.md,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: t.titleSm),
          if (example != null)
            Text(example!, style: t.labelSoft.copyWith(color: t.textSecondary)),
        ],
      ),
    );
  }
}

class _Example extends StatelessWidget {
  const _Example();

  @override
  Widget build(BuildContext context) {
    final t = DashTokens.of(context);
    final mono = t.labelSoft.copyWith(fontFamily: 'monospace');
    return SettingsCard(
      rows: [
        Padding(
          padding: const EdgeInsets.all(DashSpace.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'day: $_exampleDay',
                style: mono.copyWith(color: t.textSecondary),
              ),
              const SizedBox(height: DashSpace.sm),
              for (final id in usageExampleIds) Text(id, style: mono),
              const SizedBox(height: DashSpace.sm),
              Text(
                _exampleSystem,
                style: mono.copyWith(color: t.textSecondary),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
