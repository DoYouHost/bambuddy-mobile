import 'package:app_diagnostics/app_diagnostics.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/dash_theme.dart';
import '../../l10n/app_localizations.dart';
import 'queue_order.dart';

/// The Queue tab's sort button, a menu as the History tab has one. A dot on the
/// icon says an order other than the server's is in force. With shortest-job-
/// first on the web ignores its sort and so does this, so the button stays but
/// answers with why instead of opening a menu that would change nothing.
class QueueSortMenu extends ConsumerWidget {
  const QueueSortMenu({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final t = DashTokens.of(context);
    final order = ref.watch(queuePendingOrderProvider);
    if (ref.watch(queueShortestFirstProvider)) {
      return logTag(
        'queue.sort',
        IconButton(
          icon: Icon(Icons.sort, color: t.textTertiary),
          tooltip: l10n.printLogSort,
          onPressed: () =>
              ScaffoldMessenger.of(context).snack(l10n.queueSortShortestFirst),
        ),
      );
    }
    final notifier = ref.read(queuePendingOrderProvider.notifier);
    PopupMenuEntry<String> caption(String text) => PopupMenuItem<String>(
      enabled: false,
      height: DashSize.d32,
      child: Text(text, style: t.micro.copyWith(color: t.textTertiary)),
    );
    return logTag(
      'queue.sort',
      PopupMenuButton<String>(
        icon: Badge(
          smallSize: DashSpace.sm,
          backgroundColor: t.accentGreen,
          isLabelVisible: order != queueManualOrder,
          child: Icon(Icons.sort, color: t.textSecondary),
        ),
        tooltip: l10n.printLogSort,
        onSelected: (value) {
          if (value == 'asc' || value == 'desc') {
            notifier.set((by: order.by, ascending: value == 'asc'));
            return;
          }
          notifier.set((
            by: QueuePendingSort.values.byName(value),
            ascending: order.ascending,
          ));
        },
        itemBuilder: (context) => [
          caption(l10n.printLogSort),
          for (final s in QueuePendingSort.values)
            CheckedPopupMenuItem(
              value: s.name,
              checked: order.by == s,
              child: logTag(
                'queue.sort.${s.name}',
                Text(switch (s) {
                  QueuePendingSort.position => l10n.queueSortPosition,
                  QueuePendingSort.name => l10n.printLogSortName,
                  QueuePendingSort.printer => l10n.printLogSortPrinter,
                  QueuePendingSort.schedule => l10n.queueSortSchedule,
                  QueuePendingSort.printTime => l10n.queueSortPrintTime,
                }),
              ),
            ),
          const PopupMenuDivider(),
          caption(l10n.printLogSortDirection),
          CheckedPopupMenuItem(
            value: 'asc',
            checked: order.ascending,
            child: logTag('queue.sort.asc', Text(l10n.printLogSortAscending)),
          ),
          CheckedPopupMenuItem(
            value: 'desc',
            checked: !order.ascending,
            child: logTag('queue.sort.desc', Text(l10n.printLogSortDescending)),
          ),
        ],
      ),
    );
  }
}
