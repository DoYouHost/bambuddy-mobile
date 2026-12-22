import 'package:app_util/app_util.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/models/queue_item.dart';
import '../../core/theme/dash_theme.dart';
import '../../core/watch/wear_queue_op.dart';
import '../../l10n/app_localizations.dart';
import '../wear_action.dart';
import '../wear_providers.dart';
import '../wear_queue.dart';
import '../wear_theme.dart';
import '../widgets/wear_center_message.dart';
import '../widgets/wear_confirm_dialog.dart';
import '../widgets/wear_header.dart';
import '../widgets/wear_row.dart';
import '../widgets/wear_screen.dart';
import '../widgets/wear_scroll_view.dart';
import '../widgets/wear_spinner.dart';
import '../widgets/wear_toast.dart';

/// A watch page of history: a relay message holds far more, a wrist does not.
const wearHistoryPage = 20;

typedef WearHistory = ({
  List<QueueItem> items,
  int total,
  Set<int> removable,
  bool mayClear,
});

/// The newest [limit] finished jobs.
final wearHistoryProvider = FutureProvider.autoDispose.family<WearHistory, int>(
  (ref, limit) async {
    final json = await ref.watch(wearTransportProvider).queueCall(
      WearQueueOp.history,
      {'limit': limit},
    );
    final removable = json['removable'];
    return (
      items: parseJsonList(json['items'], QueueItem.fromJson),
      total: toIntOrNull(json['total']) ?? 0,
      removable: {
        if (removable is List)
          for (final v in removable) ?toIntOrNull(v),
      },
      mayClear: json['mayClear'] == true,
    );
  },
);

/// The queue's history: read, remove one, clear all. Queueing a job again
/// opens the phone's print form and stays there.
class WearQueueHistoryScreen extends StatelessWidget {
  const WearQueueHistoryScreen({super.key});

  @override
  Widget build(BuildContext context) => const WearScreen(child: _HistoryBody());
}

class _HistoryBody extends ConsumerStatefulWidget {
  const _HistoryBody();

  @override
  ConsumerState<_HistoryBody> createState() => _HistoryBodyState();
}

class _HistoryBodyState extends ConsumerState<_HistoryBody> with WearAction {
  int _limit = wearHistoryPage;

  /// The rows on screen while a longer page is on its way.
  WearHistory? _last;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final async = ref.watch(wearHistoryProvider(_limit));
    // With rows on screen a failed read has no face of its own to say so.
    ref.listen(wearHistoryProvider(_limit), (_, next) {
      if (_last != null && next.hasError && !next.isLoading) {
        wearToast(
          context,
          wearQueueError(l10n, next.error!),
          tone: WearToastTone.failure,
        );
      }
    });
    final history = async.value ?? _last;
    _last = history;
    if (history == null) {
      return async.hasError
          ? WearCenterMessage(
              text: wearQueueError(l10n, async.error!),
              onRetry: () => ref.invalidate(wearHistoryProvider(_limit)),
            )
          : const Center(child: CircularProgressIndicator());
    }
    return Stack(
      children: [
        _list(context, l10n, history),
        WearBusyVeil(busy: busy),
      ],
    );
  }

  Widget _list(
    BuildContext context,
    AppLocalizations l10n,
    WearHistory history,
  ) => WearScrollView(
    curved: true,
    onRefresh: _reread,
    children: [
      WearHeader(l10n.queueHistory),
      const SizedBox(height: WearSpace.titleToContent),
      if (history.items.isEmpty) wearBodyLine(l10n.queueHistoryEmpty),
      for (final item in history.items)
        Padding(
          padding: const EdgeInsets.only(bottom: WearSpace.inGroup),
          child: WearRow(
            title: item.displayName,
            lines: [_statusLine(context, l10n, item)],
            // A row with nothing to offer is not a button.
            onTap: history.removable.contains(item.id)
                ? () => _remove(context, item)
                : null,
            trailing: history.removable.contains(item.id)
                ? const Icon(Icons.delete_outline, size: DashIcon.md)
                : null,
          ),
        ),
      if (history.items.length < history.total)
        OutlinedButton(
          // A page that failed is asked for again, not skipped.
          onPressed: () => ref.read(wearHistoryProvider(_limit)).hasError
              ? ref.invalidate(wearHistoryProvider(_limit))
              : setState(() => _limit += wearHistoryPage),
          child: Text(
            l10n.queueHistoryShowMore,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      if (history.mayClear && history.items.isNotEmpty) ...[
        const SizedBox(height: WearSpace.betweenGroups),
        FilledButton(
          onPressed: busy ? null : () => _clear(context, history.total),
          style: FilledButton.styleFrom(
            backgroundColor: wearDestructive,
            foregroundColor: Colors.white,
          ),
          child: Text(
            l10n.queueHistoryClear,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    ],
  );

  /// False when the page could not be read; the listener has said so.
  Future<bool> _reread() async {
    try {
      final _ = await ref.refresh(wearHistoryProvider(_limit).future);
      return true;
    } on Exception {
      return false;
    }
  }

  Widget _statusLine(
    BuildContext context,
    AppLocalizations l10n,
    QueueItem item,
  ) {
    final (label, color) = switch (item.statusKind) {
      QueueItemStatusKind.completed => (
        l10n.printLogStatusCompleted,
        Theme.of(context).colorScheme.primary,
      ),
      QueueItemStatusKind.failed => (l10n.printLogStatusFailed, wearFaultText),
      QueueItemStatusKind.skipped => (l10n.printLogStatusSkipped, Colors.amber),
      QueueItemStatusKind.cancelled => (
        l10n.printLogStatusCancelled,
        wearMuted,
      ),
      _ => (item.status, wearMuted),
    };
    return wearRowLine([label, ?item.printerName].join(' · '), color: color);
  }

  Future<void> _command(BuildContext context, Future<String> Function() send) {
    var said = '';
    var shown = true;
    return run(
      () async {
        said = await send();
        // Read again before the veil lifts, so a removed row cannot be tapped
        // twice.
        shown = await _reread();
      },
      // Over a list that could not be read again, the failure stays up.
      onDone: () {
        if (shown) wearToast(context, said, tone: WearToastTone.success);
      },
      onError: (error) => wearToast(
        context,
        wearQueueError(AppLocalizations.of(context), error),
        tone: WearToastTone.failure,
      ),
    );
  }

  Future<void> _remove(BuildContext context, QueueItem item) async {
    if (busy) return;
    final l10n = AppLocalizations.of(context);
    final ok = await wearConfirm(
      context,
      icon: Icons.delete_outline,
      title: l10n.queueHistoryRemoveTitle,
      subtitle: l10n.queueHistoryRemoveMessage(item.displayName),
    );
    if (!ok || !context.mounted) return;
    await _command(context, () async {
      final answer = await ref.read(wearQueueActionsProvider).run(
        WearQueueOp.delete,
        {'itemId': item.id},
      );
      // A row a batch order still needs stays, cancelled.
      return answer['deleted'] == false
          ? l10n.queueHistoryKeptForOrder
          : l10n.queueHistoryRemoved;
    });
  }

  Future<void> _clear(BuildContext context, int total) async {
    final l10n = AppLocalizations.of(context);
    final ok = await wearConfirm(
      context,
      icon: Icons.delete_outline,
      title: l10n.queueHistoryClearTitle,
      subtitle: l10n.queueHistoryClearMessage(total),
    );
    if (!ok || !context.mounted) return;
    await _command(context, () async {
      final answer = await ref
          .read(wearQueueActionsProvider)
          .run(WearQueueOp.clearHistory);
      final cleared = toIntOrNull(answer['cleared']) ?? 0;
      final kept = toIntOrNull(answer['kept']) ?? 0;
      return kept > 0
          ? '${l10n.queueHistoryCleared(cleared)} '
                '${l10n.queueHistoryKeptForOrders(kept)}'
          : l10n.queueHistoryCleared(cleared);
    });
  }
}
