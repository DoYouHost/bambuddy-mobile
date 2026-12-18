import 'package:app_diagnostics/app_diagnostics.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/ams/filament_mapping.dart';
import '../../core/models/queue_item.dart';
import '../../core/theme/dash_theme.dart';
import '../../l10n/app_localizations.dart';
import '../common/color_catalog.dart';
import '../common/color_dot.dart';
import '../dashboard/external_slot_providers.dart';
import '../dashboard/ws_providers.dart';
import '../inventory/inventory_screen.dart' show parseSpoolColor;
import '../slicer/slice_providers.dart';
import 'color_substitution_chip.dart';
import 'queue_filaments.dart';

/// The most colour discs the capsule draws. Past it the discs stop growing and the
/// text still counts every tray.
const _maxDiscs = 6;

/// How much of a disc the next one covers.
const _discOverlap = 0.3;

/// The filaments a queued job uses as one capsule: the colours side by side, then
/// the materials counted (`PLA ×2 · PETG`) and the empty trays in the warning
/// colour. The web lists one chip per filament (`QueuePage.tsx`); on a phone that
/// made a row of six trays as tall as a card. The tray, the spool and the colour
/// name of each filament are in the spoken label, which keeps what the web's chip
/// writes (`A1 · PETG · Blue`).
class QueueFilamentRow extends ConsumerWidget {
  const QueueFilamentRow({
    super.key,
    required this.item,
    this.leading = const [],
    this.versions = const [],
  });

  final QueueItem item;

  /// The alternatives of a cross-model job ([variantPlans]): one capsule where
  /// they agree, else a line for each model.
  final List<VariantPlan> versions;

  /// Chips that open the row, in the same wrapping run as the capsule.
  final List<Widget> leading;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final source = queuePlateSource(item);
    final plates = source == null
        ? const <Never>[]
        : ref.watch(plateListProvider(source)).value?.plates ?? const [];
    final printerId = item.printerId;
    final status = printerId == null
        ? null
        : ref.watch(printerStatusesProvider)[printerId];
    // A job with versions has no filaments of its own until one is picked.
    final agreed = versions.isNotEmpty && variantPlansAgree(versions);
    final perModel = versions.isNotEmpty && !agreed;
    final filaments = agreed
        ? versions.first.filaments
        : perModel
        ? const <QueueFilament>[]
        : resolveQueueFilaments(
            item,
            plates,
            buildLoadedFilaments(status),
            status,
            names: printerId == null
                ? null
                : ref.watch(externalSlotsProvider(printerId)).orNone,
          );
    final models = [
      if (perModel)
        for (final v in versions)
          if (v.filaments.isNotEmpty || v.plate != null) v,
    ];
    // The colour swap is about the capsule's own colours, so the capsule carries
    // it (a badge, and a tap that opens the sheet): a chip of its own took a
    // line of the row at 133 % text. Where there is no capsule to carry it (no
    // filament resolved, or one line per model) the pill stays.
    final swapped = item.colorSubstitutions.isNotEmpty;
    final chips = [
      ...leading,
      if (swapped && filaments.isEmpty) ColorSubstitutionChip(item: item),
    ];
    if (filaments.isEmpty && chips.isEmpty && models.isEmpty) {
      return const SizedBox.shrink();
    }

    Widget capsule(List<QueueFilament> list) =>
        QueueFilamentCapsule(filaments: list, swappedOf: swapped ? item : null);

    final row = Wrap(
      spacing: DashSpace.xs,
      runSpacing: DashSpace.xs,
      // A leading chip may be a 48 dp tap target around a smaller pill;
      // top-aligned, its pill sat lower than the capsule.
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [...chips, if (filaments.isNotEmpty) capsule(filaments)],
    );
    return Padding(
      padding: const EdgeInsets.only(top: DashSpace.sm),
      child: models.isEmpty
          ? row
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (chips.isNotEmpty) row,
                for (final v in models)
                  Padding(
                    padding: const EdgeInsets.only(top: DashSpace.xs),
                    child: QueueVersionLine(plan: v),
                  ),
              ],
            ),
    );
  }
}

/// Where [item]'s plate list comes from: its library file, or its archive; none
/// for an archive whose 3MF went with it (the web skips that request, which only
/// answers 404).
(bool, int)? queuePlateSource(QueueItem item) =>
    item.libraryFileId != null && item.archiveId == null
    ? (false, item.libraryFileId!)
    : item.archiveId != null && !item.archiveDeleted
    ? (true, item.archiveId!)
    : null;

/// One alternative of a cross-model job: its model and plate, then its capsule.
class QueueVersionLine extends StatelessWidget {
  const QueueVersionLine({super.key, required this.plan});

  final VariantPlan plan;

  @override
  Widget build(BuildContext context) {
    final t = DashTokens.of(context);
    return Wrap(
      spacing: DashSpace.sm,
      runSpacing: DashSpace.xs,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Text(
          [plan.model, ?plan.plate].join(' · '),
          style: t.micro.copyWith(color: t.textPrimary),
        ),
        if (plan.filaments.isNotEmpty)
          QueueFilamentCapsule(filaments: plan.filaments),
      ],
    );
  }
}

/// [filaments] as one capsule, spoken slot by slot.
class QueueFilamentCapsule extends ConsumerWidget {
  const QueueFilamentCapsule({
    super.key,
    required this.filaments,
    this.swappedOf,
  });

  final List<QueueFilament> filaments;

  /// The job whose spools printed in other colours than the file asked for: the
  /// capsule then wears a warning badge and opens the sheet that lists them.
  final QueueItem? swappedOf;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final catalog = ref.watchColorNames();
    String spoken(QueueFilament f) {
      // Trimmed like the summary's: a blank material is no material.
      final type = f.type.trim();
      final colour =
          f.colorName ??
          colorDisplayName(
            l10n,
            catalog,
            f.color,
            material: type.isEmpty ? null : type,
          );
      // Without a mapped tray there is no slot, but the capsule still draws the
      // material, so it is spoken too.
      return [
        ?f.slotLabel,
        if (f.emptySlot) l10n.traySlotEmpty else if (type.isNotEmpty) type,
        colour,
      ].join(' · ');
    }

    final words = filaments.map(spoken).join(', ');
    final swap = swappedOf;
    if (swap == null) {
      return Semantics(
        label: words,
        excludeSemantics: true,
        child: _Capsule(filaments: filaments, l10n: l10n),
      );
    }
    void open() => showColorSubstitutionSheet(context, swap);
    return logTag(
      'queue.color_substitution',
      Semantics(
        button: true,
        label:
            '$words. '
            '${colorSubstitutionSummary(l10n, catalog, swap.colorSubstitutions)}',
        // The tap is declared here: `excludeSemantics` drops the InkWell's own
        // action, and a button a screen reader cannot activate is worse than
        // none.
        onTap: open,
        excludeSemantics: true,
        child: InkWell(
          borderRadius: BorderRadius.circular(DashRadius.xl),
          onTap: open,
          // 48 dp tall to be tapped; the capsule inside is drawn smaller.
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: DashSize.d48),
            child: Center(
              widthFactor: 1,
              child: _Capsule(filaments: filaments, l10n: l10n, swapped: true),
            ),
          ),
        ),
      ),
    );
  }
}

/// What the capsule says in words: the materials in the order the job first uses
/// them, each with its count when more than one tray holds it, and how many trays
/// are empty. A filament with no material still has its disc.
({String materials, int empty}) queueFilamentSummary(
  List<QueueFilament> filaments,
) {
  final counts = <String, int>{};
  var empty = 0;
  for (final f in filaments) {
    if (f.emptySlot) {
      empty++;
      continue;
    }
    final type = f.type.trim();
    if (type.isNotEmpty) counts[type] = (counts[type] ?? 0) + 1;
  }
  return (
    materials: counts.entries
        .map((e) => e.value > 1 ? '${e.key} ×${e.value}' : e.key)
        .join(' · '),
    empty: empty,
  );
}

class _Capsule extends StatelessWidget {
  const _Capsule({
    required this.filaments,
    required this.l10n,
    this.swapped = false,
  });

  final List<QueueFilament> filaments;
  final AppLocalizations l10n;

  /// Outlined in the warning colour, with a badge on the corner.
  final bool swapped;

  @override
  Widget build(BuildContext context) {
    final t = DashTokens.of(context);
    final summary = queueFilamentSummary(filaments);
    final empty = summary.empty == 0
        ? null
        : summary.empty == 1
        ? l10n.traySlotEmpty
        : '${l10n.traySlotEmpty} ×${summary.empty}';
    final words = [if (summary.materials.isNotEmpty) summary.materials, ?empty];
    final body = Container(
      padding: const EdgeInsets.fromLTRB(
        DashSpace.xs,
        DashSpace.xs,
        DashSpace.md,
        DashSpace.xs,
      ),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(DashRadius.xl),
        border: Border.all(
          color: swapped
              ? t.warning.withValues(alpha: DashAlpha.outline)
              : t.cardBorder,
          width: DashStroke.hairline,
        ),
      ),
      // A wrap, not a row: where the discs and the words do not fit side by side
      // (six trays at 300% text on a 360 dp phone) the words take a run of their
      // own instead of breaking in the middle of a material.
      child: Wrap(
        spacing: DashSpace.sm,
        runSpacing: DashSpace.xs,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          _Discs(filaments: filaments, t: t),
          if (words.isNotEmpty)
            Text.rich(
              TextSpan(
                children: [
                  if (summary.materials.isNotEmpty)
                    TextSpan(text: summary.materials),
                  if (summary.materials.isNotEmpty && empty != null)
                    const TextSpan(text: ' · '),
                  if (empty != null)
                    TextSpan(
                      text: empty,
                      style: TextStyle(color: t.warningInk),
                    ),
                ],
              ),
              style: t.microSoft.copyWith(color: t.textSecondary),
            ),
        ],
      ),
    );
    if (!swapped) return body;
    // On the corner, over the border: the badge is the cue, so it sits where a
    // notification badge does and takes no room of the row.
    return Stack(
      clipBehavior: Clip.none,
      children: [
        body,
        PositionedDirectional(
          top: -DashSpace.xs,
          end: -DashSpace.xs,
          child: Container(
            width: DashSize.d16,
            height: DashSize.d16,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: t.warning,
              border: Border.all(
                color: t.cardBorder,
                width: DashStroke.hairline,
              ),
            ),
            child: Icon(
              Icons.priority_high_rounded,
              size: DashIcon.xs,
              color: t.warningInk,
            ),
          ),
        ),
      ],
    );
  }
}

/// The colour discs, each covering part of the one before. An empty tray is a
/// ring in the warning colour.
class _Discs extends StatelessWidget {
  const _Discs({required this.filaments, required this.t});

  final List<QueueFilament> filaments;
  final DashTokens t;

  @override
  Widget build(BuildContext context) {
    // Grown with the text, but not past a 24 dp disc: at 300% text six discs
    // of a scaled size would be the whole width of the card.
    final size = MediaQuery.textScalerOf(
      context,
    ).scale(DashIcon.sm).clamp(DashIcon.sm, DashIcon.lg);
    final step = size * (1 - _discOverlap);
    final shown = filaments.take(_maxDiscs).toList();
    return SizedBox(
      width: size + step * (shown.length - 1),
      height: size,
      child: Stack(
        children: [
          for (var i = 0; i < shown.length; i++)
            Positioned(
              left: i * step,
              child: shown[i].emptySlot
                  ? ColorDot(color: null, size: size, ring: t.warning)
                  : ColorDot(
                      color: parseSpoolColor(shown[i].color),
                      size: size,
                    ),
            ),
        ],
      ),
    );
  }
}
