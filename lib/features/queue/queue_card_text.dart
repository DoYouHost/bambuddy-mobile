import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/format/duration_format.dart';
import '../../core/models/queue_item.dart';
import '../../core/theme/dash_theme.dart';
import '../../l10n/app_localizations.dart';
import '../slicer/slice_providers.dart';
import 'color_substitution_chip.dart';
import 'queue_filament_row.dart';
import 'queue_filaments.dart';
import 'queue_item_view.dart';
import 'queue_providers.dart';

/// The text block of a queue card, left-aligned in one column: the name, one grey
/// line of facts, the batch, and the filaments.
class QueueCardText extends ConsumerWidget {
  const QueueCardText({super.key, required this.item});

  final QueueItem item;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final t = DashTokens.of(context);
    // The plate a job prints, or each alternative's plate and filaments
    // (#3846).
    String plateNumber(int index) => l10n.queueEditPlateSelected(index);
    final versions = variantPlans(
      item,
      (id) => ref.watch(plateListProvider((false, id))).value,
      plateNumber,
    );
    final source = queuePlateSource(item);
    final plate = versions.isNotEmpty
        ? (variantPlansAgree(versions) ? versions.first.plate : null)
        // A waiting job with versions can carry the columns of one it was
        // offered as and held from: its plate is not the job's.
        : (item.isCrossModel && item.printerId == null) ||
              item.plateId == null ||
              source == null
        ? null
        : plateLabelOf(
            ref.watch(plateListProvider(source)).value,
            item.plateId,
            plateNumber,
          );
    final facts = queueFacts(
      l10n,
      t,
      item,
      plate: plate,
      awaitingReview: ref.watch(awaitingReviewProvider),
    );
    final batch = item.batchName;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        // One stop for a screen reader: the name and the status, which a waiting
        // job does not write but still has.
        Semantics(
          label: '${item.displayName}, ${facts.spoken}',
          excludeSemantics: true,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                item.displayName,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: t.titleMd,
              ),
              if (facts.span != null)
                Text.rich(
                  facts.span!,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: t.monoLabel,
                ),
            ],
          ),
        ),
        // Which order or grouping the run belongs to — the only link from a
        // queue row to its order's progress.
        if (batch != null)
          Padding(
            padding: const EdgeInsets.only(top: DashSpace.xs),
            child: Text(
              l10n.queueInBatch(batch),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: t.monoLabel,
            ),
          ),
        QueueFilamentRow(
          item: item,
          versions: versions,
          // Left out when there is nothing to show: a zero-size child that
          // lands on a new run still costs a `runSpacing`.
          leading: [
            if (item.label case final label? when label.isNotEmpty)
              // The user's own, such as an order number (#3847).
              Semantics(
                label: l10n.queueLabelSemantic(label),
                excludeSemantics: true,
                child: DashPill(
                  label: label,
                  icon: Icons.sell_outlined,
                  accent: t.warning,
                  accentInk: t.warningInk,
                  dense: true,
                ),
              ),
            if (item.colorSubstitutions.isNotEmpty)
              ColorSubstitutionChip(item: item),
          ],
        ),
      ],
    );
  }
}

/// The grey line: [span] is what is drawn (null when there is nothing to draw),
/// [spoken] what a screen reader says.
typedef QueueFacts = ({InlineSpan? span, String spoken});

/// The facts of one queue item, in order: its status when that is news, the
/// Staged badge, where it runs, how long it takes, and the slicer marker.
///
/// A waiting job (`pending`) writes no status, because "waiting" is what every
/// row in the queue is; only Printing, Paused, Scheduled and a status this app
/// does not know are written, in their colour. The spoken line always has it.
QueueFacts queueFacts(
  AppLocalizations l10n,
  DashTokens t,
  QueueItem item, {
  required bool awaitingReview,
  String? plate,
}) {
  final (statusLabel, accent) = queueStatusLabel(l10n, t, item);
  final routine = item.statusKind == QueueItemStatusKind.pending;
  // The plate-clear icon at the start of the line (#3576): a pending job whose
  // alternatives differ wears it dimmed, since only some printers clear.
  final some = routine && item.clearsPlatePartially;
  final clears = item.clearsPlate || some;
  final rest = <String>[
    if (item.manualStart)
      queueStagedLabel(l10n, awaitingReview: awaitingReview),
    if (item.printerName != null) item.printerName!,
    // A cross-model item (server #671) has no printer until dispatch picks one,
    // so without this the row would say nothing about where it can run. Naming
    // the candidates beats a bare "Any model": the whole point is that the user
    // chose this specific set. Once picked, the printer's name says it all.
    if (item.isCrossModel && item.printerId == null)
      queueTargetLabel(l10n, item),
    ?plate,
    if (item.printTimeSeconds != null)
      formatMinutes(l10n, item.printTimeSeconds! ~/ 60),
    // Says the print will land in the exact trays the slicer picked, rather
    // than trays the scheduler works out from the file's type and colour.
    // Server ≥ 1.2.5.2; false everywhere else, so the marker just never
    // appears.
    if (item.archiveHasSlicerAmsMapping) l10n.queueAmsFromSlicer,
  ];
  const separator = ' · ';
  return (
    span: routine && rest.isEmpty && !clears
        ? null
        : TextSpan(
            children: [
              if (clears)
                WidgetSpan(
                  alignment: PlaceholderAlignment.middle,
                  child: Padding(
                    padding: const EdgeInsets.only(right: DashSpace.xs),
                    child: Icon(
                      Icons.layers_clear_outlined,
                      size: DashFontSize.label,
                      color: some ? t.textTertiary : t.accentGreenInk,
                    ),
                  ),
                ),
              if (!routine)
                TextSpan(
                  text: statusLabel,
                  style: TextStyle(color: accent),
                ),
              if (!routine && rest.isNotEmpty) const TextSpan(text: separator),
              TextSpan(text: rest.join(separator)),
            ],
          ),
    spoken: [
      statusLabel,
      ...rest,
      if (some)
        l10n.queueClearsPlateSome
      else if (clears)
        l10n.queueOptClearsPlate,
    ].join(', '),
  );
}
