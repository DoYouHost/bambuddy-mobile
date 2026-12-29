import 'dart:async';

import 'package:collection/collection.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/models/queue_item.dart';
import '../../core/theme/dash_theme.dart';
import '../../core/watch/wear_queue_op.dart';
import '../../features/common/own_route.dart';
import '../../features/common/plate_clear.dart';
import '../../features/queue/queue_item_view.dart';
import '../../features/queue/queue_removal.dart';
import '../../l10n/app_localizations.dart';
import '../wear_action.dart';
import '../wear_providers.dart';
import '../wear_queue.dart';
import '../wear_theme.dart';
import '../wear_transport.dart';
import '../widgets/wear_confirm_dialog.dart';
import '../widgets/wear_face.dart';
import '../widgets/wear_header.dart';
import '../widgets/wear_screen.dart';
import '../widgets/wear_spinner.dart';
import '../widgets/wear_scroll_view.dart';
import '../widgets/wear_toast.dart';
import 'wear_queue_mapping_screen.dart';
import 'wear_queue_screen.dart';

/// One queued job and what the phone's row menu offers for it, less the edit
/// form and the G-code preview. Pops with the sentence to say once it is gone.
class WearQueueJobScreen extends StatelessWidget {
  const WearQueueJobScreen({super.key, required this.itemId});

  final int itemId;

  @override
  Widget build(BuildContext context) =>
      WearScreen(child: _JobBody(itemId: itemId));
}

class _JobBody extends ConsumerStatefulWidget {
  const _JobBody({required this.itemId});

  final int itemId;

  @override
  ConsumerState<_JobBody> createState() => _JobBodyState();
}

class _JobBodyState extends ConsumerState<_JobBody> with WearAction {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final queue = ref.watch(wearQueueProvider).value;
    // Held for the removal wording and the printer picker, which read it.
    final fleet = ref.watch(wearFleetProvider).value;
    final item = queue?.byId(widget.itemId);
    if (queue == null || item == null) {
      return WearFace(
        child: Center(child: wearBodyLine(l10n.queueRemovalStatusChanged)),
      );
    }
    return Stack(
      children: [
        WearScrollView(
          curved: true,
          children: [
            WearHeader(item.displayName),
            const SizedBox(height: DashSpace.xs),
            wearBodyLine(_statusLine(l10n, queue, item), color: wearInert),
            const SizedBox(height: WearSpace.titleToContent),
            for (final button in _buttons(context, l10n, queue, item, fleet))
              Padding(
                padding: const EdgeInsets.only(bottom: WearSpace.inGroup),
                child: button,
              ),
          ],
        ),
        WearBusyVeil(busy: busy),
      ],
    );
  }

  String _statusLine(AppLocalizations l10n, WearQueue queue, QueueItem item) =>
      [
        switch (item.statusKind) {
          QueueItemStatusKind.printing => l10n.queueStatusPrinting,
          QueueItemStatusKind.paused => l10n.queueStatusPaused,
          QueueItemStatusKind.scheduled => l10n.queueStatusScheduled,
          _ => l10n.queueStatusPending,
        },
        if (item.manualStart)
          queueStagedLabel(l10n, awaitingReview: queue.awaitingReview),
        wearQueueJobLine(l10n, item),
      ].join(' · ');

  List<Widget> _buttons(
    BuildContext context,
    AppLocalizations l10n,
    WearQueue queue,
    QueueItem item,
    WearFleet? fleet,
  ) {
    final waiting =
        item.statusKind == QueueItemStatusKind.pending ||
        item.statusKind == QueueItemStatusKind.scheduled;
    final printerId = item.printerId;
    final removal = queueRemovalFor(
      item.statusKind,
      printerBusy:
          fleet?.printers
              .firstWhereOrNull((p) => p.printer.id == printerId)
              ?.status
              ?.isPrinting ??
          false,
    );
    final hasSource = item.archiveId != null || item.libraryFileId != null;
    return [
      if (waiting && queue.startable.contains(item.id))
        _button(
          context,
          l10n.queueStart,
          Icons.play_arrow,
          () => _start(context, queue, item),
        ),
      // The phone's rule: a source to read the filaments from, a printer whose
      // AMS to match them to, and a row the server will save the mapping on.
      if (waiting &&
          hasSource &&
          printerId != null &&
          !queue.claims.contains(item.id))
        _button(
          context,
          l10n.queueFilamentMapping,
          Icons.bento_outlined,
          () => _saveMapping(context, item, printerId),
          tonal: true,
        ),
      if (queue.mayDuplicate && item.canDuplicate)
        _button(
          context,
          l10n.queueDuplicate,
          Icons.content_copy_outlined,
          () => _duplicate(context, item),
          tonal: true,
        ),
      _button(
        context,
        switch (removal) {
          QueueRemoval.cancel => l10n.queueCancel,
          QueueRemoval.stopPrint => l10n.queueStop,
          QueueRemoval.stopAbandoned || QueueRemoval.delete => l10n.queueRemove,
        },
        switch (removal) {
          QueueRemoval.cancel || QueueRemoval.stopPrint => Icons.stop,
          QueueRemoval.stopAbandoned ||
          QueueRemoval.delete => Icons.delete_outline,
        },
        () => _remove(context, item, removal),
        color: wearDestructive,
      ),
    ];
  }

  Widget _button(
    BuildContext context,
    String label,
    IconData icon,
    VoidCallback onPressed, {
    bool tonal = false,
    Color? color,
  }) => FilledButton.icon(
    onPressed: busy ? null : onPressed,
    icon: Icon(icon),
    label: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis),
    style: tonal
        ? FilledButton.styleFrom(
            backgroundColor: wearSurfaceHigh,
            foregroundColor: Theme.of(context).colorScheme.onSurface,
          )
        : color == null
        ? null
        : FilledButton.styleFrom(
            backgroundColor: color,
            foregroundColor: Colors.white,
          ),
  );

  /// One command, then [done]. A refusal is said here and the screen stays.
  Future<void> _command(
    BuildContext context,
    Future<void> Function(WearQueueActions actions) send, {
    required VoidCallback done,
  }) => run(
    () => send(ref.read(wearQueueActionsProvider)),
    onDone: done,
    onError: (error) => wearToast(
      context,
      wearQueueError(AppLocalizations.of(context), error),
      tone: WearToastTone.failure,
    ),
  );

  /// The phone's `startQueueItem`: a printer when the job has none, the
  /// mapping, the plate question, then the start.
  Future<void> _start(
    BuildContext context,
    WearQueue queue,
    QueueItem item,
  ) async {
    final l10n = AppLocalizations.of(context);
    void started() => closeOwnRoute(this.context, l10n.queuePrintStarted);
    // A job with alternatives picks its printer at dispatch: it is released as
    // it stands.
    if (item.isCrossModel) {
      return _command(
        context,
        (a) => a.run(WearQueueOp.start, {'itemId': item.id}),
        done: started,
      );
    }
    var printerId = item.printerId;
    printerId ??= await Navigator.of(context).push<int>(
      MaterialPageRoute<int>(
        builder: (_) => WearQueuePrinterPicker(slicedFor: item.slicedForModel),
      ),
    );
    if (printerId == null || !context.mounted) return;
    // A start that claims the job takes no change before it, so no mapping;
    // the plate is still asked about.
    final mapping = queue.claims.contains(item.id)
        ? const <int>[]
        : await Navigator.of(context).push<List<int>>(
            MaterialPageRoute<List<int>>(
              builder: (_) => WearQueueMappingScreen(
                itemId: item.id,
                printerId: printerId!,
                confirmLabel: l10n.queueStart,
              ),
            ),
          );
    if (mapping == null || !context.mounted) return;

    final fleet = ref.read(wearFleetProvider).value;
    final target = fleet?.printers.firstWhereOrNull(
      (p) => p.printer.id == printerId,
    );
    final clearFirst = plateClearPending(
      target?.status,
      // The printer's own policy (#2860) first; else the value the printer
      // screen's button reads, unless it is a cached frame's; the queue's own
      // where the fleet came without it.
      gateEnabled: () =>
          target?.printer.requirePlateClear ??
          ((fleet?.stale ?? true) ? null : fleet?.plateGate) ??
          queue.plateGate,
    );
    if (clearFirst) {
      final confirmed = await wearConfirm(
        context,
        icon: Icons.cleaning_services,
        title: l10n.plateClearTitle,
        subtitle: l10n.plateClearBody,
        confirmColor: Theme.of(context).colorScheme.primary,
        onConfirmColor: Theme.of(context).colorScheme.onPrimary,
      );
      if (!confirmed || !context.mounted) return;
    }
    await _command(context, (a) async {
      if (clearFirst) {
        await ref.read(wearActionsProvider).clearPlate(printerId!);
        ref.read(wearFleetProvider.notifier).plateGateAcknowledged(printerId!);
      }
      await a.run(WearQueueOp.start, {
        'itemId': item.id,
        'printerId': printerId,
        // Empty: the printer reported nothing to map to, and the web sends
        // no mapping then.
        if (mapping.isNotEmpty) 'mapping': mapping,
      });
    }, done: started);
  }

  Future<void> _saveMapping(
    BuildContext context,
    QueueItem item,
    int printerId,
  ) async {
    final l10n = AppLocalizations.of(context);
    final mapping = await Navigator.of(context).push<List<int>>(
      MaterialPageRoute<List<int>>(
        builder: (_) => WearQueueMappingScreen(
          itemId: item.id,
          printerId: printerId,
          confirmLabel: l10n.fmSave,
        ),
      ),
    );
    // Empty: saving [] would clear the stored mapping.
    if (mapping == null || mapping.isEmpty || !context.mounted) return;
    await _command(
      context,
      (a) => a.run(WearQueueOp.saveMapping, {
        'itemId': item.id,
        'mapping': mapping,
      }),
      done: () =>
          wearToast(context, l10n.mappingSaved, tone: WearToastTone.success),
    );
  }

  Future<void> _duplicate(BuildContext context, QueueItem item) async {
    final l10n = AppLocalizations.of(context);
    var added = 0;
    var skipped = 0;
    await _command(
      context,
      (a) async {
        final answer = await a.run(WearQueueOp.duplicate, {'itemId': item.id});
        added = answer['created'] is int ? answer['created'] as int : 0;
        skipped = answer['skipped'] is int ? answer['skipped'] as int : 0;
        await ref.read(wearQueueProvider.notifier).refresh();
      },
      done: () => wearToast(
        context,
        added == 0
            ? l10n.queueDuplicateNone
            : skipped > 0
            ? l10n.queueDuplicateSkipped(added, skipped)
            : l10n.queueDuplicateAdded(added),
        tone: added == 0 ? WearToastTone.failure : WearToastTone.success,
      ),
    );
  }

  /// The phone's `removeFromQueue`: cancelling a waiting job asks nothing, the
  /// other two ask.
  Future<void> _remove(
    BuildContext context,
    QueueItem item,
    QueueRemoval removal,
  ) async {
    final l10n = AppLocalizations.of(context);
    if (removal != QueueRemoval.cancel) {
      final stopping = removal == QueueRemoval.stopPrint;
      final confirmed = await wearConfirm(
        context,
        icon: stopping ? Icons.stop : Icons.delete_outline,
        title: stopping ? l10n.queueStopTitle : l10n.queueRemoveStoppedTitle,
        subtitle: stopping ? l10n.queueStopBody : l10n.queueRemoveStoppedBody,
      );
      if (!confirmed || !context.mounted) return;
    }
    await _command(
      context,
      (a) => a.run(
        switch (removal) {
          QueueRemoval.cancel => WearQueueOp.cancel,
          QueueRemoval.stopPrint ||
          QueueRemoval.stopAbandoned => WearQueueOp.stop,
          QueueRemoval.delete => WearQueueOp.delete,
        },
        {'itemId': item.id},
      ),
      done: () => closeOwnRoute(this.context, switch (removal) {
        QueueRemoval.stopPrint => l10n.queueStopped,
        QueueRemoval.stopAbandoned || QueueRemoval.delete => l10n.queueRemoved,
        // Quiet, as on the phone: the row leaving is the confirmation.
        QueueRemoval.cancel => '',
      }),
    );
  }
}
