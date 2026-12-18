import 'package:app_diagnostics/app_diagnostics.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/models/queue_item.dart';
import '../../core/theme/dash_theme.dart';
import '../../l10n/app_localizations.dart';
import '../dashboard/ws_providers.dart';
import '../gcode/gcode_viewer_route.dart';
import 'queue_actions.dart';
import 'queue_edit_screen.dart';
import 'queue_mapping_sheet.dart';
import 'queue_providers.dart';
import 'queue_removal.dart';

/// The card's three-dot menu: Start, Edit, Duplicate, Preview, Filament mapping and
/// the removal that fits the job's state.
class QueueCardActions extends ConsumerWidget {
  const QueueCardActions({super.key, required this.item});

  final QueueItem item;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final t = DashTokens.of(context);
    // Printing item doesn't make sense to "start"; any active item can cancel.
    final canStart =
        item.statusKind == QueueItemStatusKind.pending ||
        item.statusKind == QueueItemStatusKind.scheduled;
    final mayStart =
        canStart &&
        ref.watch(
          mayStartQueueItemProvider((
            createdById: item.createdById,
            printerId: item.printerId,
          )),
        );
    // Which route takes this item out of the queue, and how to word it. The
    // printer's own state only separates "stop the print" from "remove the
    // leftover row": a printer that failed is not printing anything to abort,
    // which is exactly what the item that raised #35 looked like.
    final printerId = item.printerId;
    final removal = queueRemovalFor(
      item.statusKind,
      printerBusy:
          printerId != null &&
          ref.watch(
                printerStatusesProvider.select((m) => m[printerId]?.isPrinting),
              ) ==
              true,
    );
    final mayDuplicate =
        item.canDuplicate && ref.watch(mayDuplicateQueueProvider);
    final canPreview = item.archiveId != null || item.libraryFileId != null;
    // Filament mapping needs a printer (for its AMS), a source file, and a row
    // the server will save it on: a pending one a start would not claim.
    final canMap =
        canStart &&
        canPreview &&
        item.printerId != null &&
        !ref.watch(startClaimsJobProvider(item.createdById));

    return logTag(
      'queue.actions',
      PopupMenuButton<String>(
        icon: Icon(
          Icons.more_vert,
          // Grown with the text it took 64 dp of the card's width.
          applyTextScaling: false,
          color: t.textSecondary,
        ),
        onSelected: (value) async {
          if (value == 'preview') {
            _previewGcode(context);
            return;
          }
          if (value == 'edit') {
            await openQueueEdit(context, item);
            return;
          }
          if (value == 'duplicate') {
            await duplicateQueueItems(
              context,
              ref,
              [item],
              l10n,
              logId: 'queue.action.duplicate',
            );
            return;
          }
          // Start: shared flow (assign printer if none → mapping → start).
          if (value == 'start') {
            await startQueueItem(context, ref, item, l10n);
            return;
          }
          final messenger = ScaffoldMessenger.of(context);
          final notifier = ref.read(queueProvider.notifier);

          // Standalone mapping (save without starting) — needs a known printer.
          if (value == 'ams' && printerId != null) {
            final mapping = await showQueueMappingSheet(
              context,
              item: item,
              printerId: printerId,
              confirmLabel: l10n.fmSave,
            );
            // Empty: the printer reported nothing to map to, and the web sends
            // no mapping then — saving [] would clear the stored one.
            if (mapping == null || mapping.isEmpty) return;
            final r = await notifier.saveMapping(item.id, mapping);
            snackQueueOutcome(messenger, r, l10n, ok: l10n.mappingSaved);
            return;
          }

          if (value != 'remove') return;
          await removeFromQueue(
            context,
            notifier,
            messenger,
            l10n,
            item: item,
            removal: removal,
          );
        },
        itemBuilder: (_) => [
          if (mayStart)
            PopupMenuItem(
              value: 'start',
              child: logTag(
                'queue.action.start',
                ListTile(
                  leading: const Icon(Icons.play_arrow),
                  title: Text(l10n.queueStart),
                  contentPadding: EdgeInsets.zero,
                ),
              ),
            ),
          // Only pending/scheduled items are editable server-side.
          if (canStart)
            PopupMenuItem(
              value: 'edit',
              child: logTag(
                'queue.action.edit',
                ListTile(
                  leading: const Icon(Icons.edit_outlined),
                  title: Text(l10n.queueEdit),
                  contentPadding: EdgeInsets.zero,
                ),
              ),
            ),
          if (mayDuplicate)
            PopupMenuItem(
              value: 'duplicate',
              child: logTag(
                'queue.action.duplicate',
                ListTile(
                  leading: const Icon(Icons.content_copy_outlined),
                  title: Text(l10n.queueDuplicate),
                  contentPadding: EdgeInsets.zero,
                ),
              ),
            ),
          if (canPreview)
            PopupMenuItem(
              value: 'preview',
              child: logTag(
                'queue.action.preview',
                ListTile(
                  leading: const Icon(Icons.view_in_ar_outlined),
                  title: Text(l10n.gcodeViewerOpen),
                  contentPadding: EdgeInsets.zero,
                ),
              ),
            ),
          if (canMap)
            PopupMenuItem(
              value: 'ams',
              child: logTag(
                'queue.action.mapping',
                ListTile(
                  leading: const Icon(Icons.bento_outlined),
                  title: Text(l10n.queueFilamentMapping),
                  contentPadding: EdgeInsets.zero,
                ),
              ),
            ),
          PopupMenuItem(
            value: 'remove',
            // The id stays `queue.action.cancel` across all four removals: it
            // is a wire value, and renaming it would decorrelate every log
            // recorded before this screen learned the other three routes.
            child: logTag(
              'queue.action.cancel',
              ListTile(
                leading: Icon(switch (removal) {
                  QueueRemoval.cancel ||
                  QueueRemoval.stopPrint => Icons.stop_circle_outlined,
                  QueueRemoval.stopAbandoned ||
                  QueueRemoval.delete => Icons.delete_outline,
                }),
                title: Text(switch (removal) {
                  QueueRemoval.cancel => l10n.queueCancel,
                  QueueRemoval.stopPrint => l10n.queueStop,
                  QueueRemoval.stopAbandoned ||
                  QueueRemoval.delete => l10n.queueRemove,
                }),
                contentPadding: EdgeInsets.zero,
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Opens fullscreen G-code preview for item source (archive or library file).
  ///
  /// The item's plate goes with it, so a multi-plate job previews the plate it
  /// will actually print.
  void _previewGcode(BuildContext context) {
    context.push(
      gcodeViewerRoute(
        archiveId: item.archiveId,
        libraryFileId: item.libraryFileId,
        plate: item.plateId,
        title: item.archiveName ?? item.libraryFileName,
      ),
    );
  }
}
