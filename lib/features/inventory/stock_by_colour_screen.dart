import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/dash_theme.dart';
import '../../l10n/app_localizations.dart';
import '../common/color_catalog.dart';
import '../common/dash_async.dart';
import '../stats/stats_common.dart';
import 'inventory_providers.dart';
import 'inventory_screen.dart' show SpoolSwatch;
import 'spool_grouping.dart';

/// Filaments → Stock by colour: what is left of each colour over every active
/// spool, whatever the list behind it is filtered to (the web's panel, #3284).
class StockByColourScreen extends ConsumerWidget {
  const StockByColourScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = DashTokens.of(context);
    final l10n = AppLocalizations.of(context);
    final names = ref.watchColorNames();

    return DashBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: dashAppBar(context, title: l10n.inventoryStockByColour),
        body: dashAsync(
          context,
          ref.watch(inventoryProvider),
          onRetry: () =>
              ref.read(inventoryProvider.notifier).refresh(askBackend: true),
          data: (inv) {
            final active = inv.spools.where((s) => !s.isArchived).toList();
            return RefreshIndicator(
              onRefresh: () => ref
                  .read(inventoryProvider.notifier)
                  .refresh(askBackend: true),
              child: active.isEmpty
                  ? EmptyStateView(
                      message: l10n.inventoryEmpty,
                      icon: Icons.inventory_2_outlined,
                    )
                  : ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: screenListPadding(context),
                      children: [
                        Text(
                          '${l10n.inventorySpoolCount(active.length)} · '
                          '${fmtGrams(remainingOf(active))}',
                          style: t.bodyPlain,
                        ),
                        for (final stock in stockByColour(
                          active,
                          names,
                          clear: l10n.colorFamilyClear,
                        )) ...[
                          const SizedBox(height: DashSpace.lg),
                          _MaterialCard(stock: stock),
                        ],
                      ],
                    ),
            );
          },
        ),
      ),
    );
  }
}

class _MaterialCard extends StatelessWidget {
  const _MaterialCard({required this.stock});

  final MaterialStock stock;

  @override
  Widget build(BuildContext context) {
    final t = DashTokens.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: t.subCard,
        borderRadius: BorderRadius.circular(DashRadius.xl),
        border: Border.all(color: t.subCardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: DashSpace.lg,
              vertical: DashSpace.md,
            ),
            child: Row(
              children: [
                Expanded(
                  child: Semantics(
                    header: true,
                    child: Text(stock.material, style: t.titleMd),
                  ),
                ),
                const SizedBox(width: DashSpace.md),
                Text(
                  fmtGrams(stock.remaining),
                  style: t.monoValue.copyWith(color: t.accentGreenInk),
                ),
              ],
            ),
          ),
          for (final row in stock.colours) _ColourRow(row: row),
        ],
      ),
    );
  }
}

class _ColourRow extends StatelessWidget {
  const _ColourRow({required this.row});

  final ColorStock row;

  @override
  Widget build(BuildContext context) {
    final t = DashTokens.of(context);
    final l10n = AppLocalizations.of(context);
    final weight = Text(fmtGrams(row.remaining), style: t.monoTitle);
    // Beside the weight the name would break inside its words.
    final largeText = dashLargeText(context);
    final name = [
      row.subtype,
      row.colorName,
    ].where((part) => part.isNotEmpty).join(' · ');
    return MergeSemantics(
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: DashSpace.lg,
          vertical: DashSpace.md,
        ),
        decoration: BoxDecoration(
          border: Border(top: BorderSide(color: t.hairline)),
        ),
        child: Row(
          children: [
            SpoolSwatch(
              rgba: row.sample.rgba,
              size: DashSize.d40,
              radius: DashRadius.md,
            ),
            const SizedBox(width: DashSpace.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(name.isEmpty ? '–' : name, style: t.titleSm),
                  const SizedBox(height: DashSpace.xs),
                  Text(
                    [
                      l10n.inventorySpoolCount(row.spoolCount),
                      if (row.brands.isNotEmpty) row.brands.join(', '),
                    ].join(' · '),
                    style: t.label.copyWith(color: t.textSecondary),
                  ),
                  if (largeText) ...[
                    const SizedBox(height: DashSpace.xs),
                    weight,
                  ],
                ],
              ),
            ),
            if (!largeText) ...[const SizedBox(width: DashSpace.md), weight],
          ],
        ),
      ),
    );
  }
}
