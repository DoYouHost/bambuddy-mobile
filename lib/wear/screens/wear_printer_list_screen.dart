import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/dash_theme.dart';
import '../../l10n/app_localizations.dart';
import '../wear_providers.dart';
import '../wear_status.dart';
import '../wear_theme.dart';
import '../widgets/wear_header.dart';
import '../widgets/wear_row.dart';
import '../widgets/wear_scroll_view.dart';
import '../widgets/wear_settings_entry.dart';
import '../widgets/wear_spinner.dart';
import 'wear_printer_control_screen.dart';
import 'wear_queue_screen.dart';

/// Printer picker (shown only when more than one printer). Tapping a row pushes
/// its control screen.
class WearPrinterListBody extends ConsumerStatefulWidget {
  const WearPrinterListBody({super.key});

  @override
  ConsumerState<WearPrinterListBody> createState() =>
      _WearPrinterListBodyState();
}

class _WearPrinterListBodyState extends ConsumerState<WearPrinterListBody> {
  /// How long a row built now still rises in: the first screenful only. A row
  /// that arrives with a later poll, or is built as the list scrolls, is simply
  /// there. Not `DashEntrance`: that replays when the app comes back after 30 s,
  /// which on a watch that sleeps between glances would be every look.
  static const _entranceWindow = Duration(seconds: 1);

  bool _entering = true;

  /// Rows that have had their turn. The cached frame of a cold start and the
  /// live answer that follows it build the list under different parents, so
  /// the rows are new elements: asking the row by id keeps the second build
  /// from playing the rise again.
  final _risen = <int>{};
  late final Timer _closing;

  @override
  void initState() {
    super.initState();
    _closing = Timer(_entranceWindow, () {
      if (mounted) setState(() => _entering = false);
    });
  }

  @override
  void dispose() {
    _closing.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final fleet = ref.watch(wearFleetProvider).drawable;
    final printers = fleet?.printers ?? const [];
    return wearDimIfStale(
      stale: fleet?.stale ?? false,
      child: WearScrollView(
        curved: true,
        onRefresh: () => ref.read(wearFleetProvider.notifier).refresh(),
        children: [
          WearHeader(AppLocalizations.of(context).printersTitle),
          const SizedBox(height: WearSpace.titleToContent),
          // Same sentence the control screen carries, for the same reason: a
          // dimmed list with nothing to explain it reads as a rendering fault.
          // Rows stay tappable — this screen only navigates, and the control
          // screen it opens does its own gating.
          if (fleet?.stale ?? false) ...[
            wearBodyLine(
              AppLocalizations.of(context).wearWaitingForState,
              color: wearInert,
            ),
            const SizedBox(height: DashSpace.sm),
          ],
          for (final (i, p) in printers.indexed) ...[
            if (i > 0) const SizedBox(height: WearSpace.inGroup),
            DashRiseIn(
              delay: DashMotion.stagger * i,
              play: _entering && _risen.add(p.printer.id),
              child: _PrinterRow(
                name: p.printer.name,
                stateLabel: wearStateOf(
                  p.status,
                ).label(AppLocalizations.of(context)),
                stateColor: wearStateOf(
                  p.status,
                ).colorIn(Theme.of(context).colorScheme),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) =>
                        WearPrinterControlScreen(printerId: p.printer.id),
                  ),
                ),
              ),
            ),
          ],
          const SizedBox(height: WearSpace.betweenGroups),
          WearQueueEntry(pending: fleet?.queuePending),
          const SizedBox(height: WearSpace.inGroup),
          const WearSettingsEntry(),
        ],
      ),
    );
  }
}

class _PrinterRow extends StatelessWidget {
  const _PrinterRow({
    required this.name,
    required this.stateLabel,
    required this.stateColor,
    required this.onTap,
  });

  final String name;
  final String stateLabel;
  final Color stateColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => WearRow(
    title: name,
    // One line: the longest state label is 20 characters in a ~100 dp column.
    lines: [wearRowLine(stateLabel, color: stateColor)],
    leading: Container(
      width: DashSize.d12,
      height: DashSize.d12,
      decoration: BoxDecoration(color: stateColor, shape: BoxShape.circle),
    ),
    trailing: const Icon(Icons.chevron_right, size: DashIcon.md),
    onTap: onTap,
  );
}
