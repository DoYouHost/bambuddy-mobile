import 'package:app_diagnostics/app_diagnostics.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/models/loaded_spools.dart';
import '../../core/slicer/slice_nozzles.dart';
import '../../core/theme/dash_theme.dart';
import '../../l10n/app_localizations.dart';

/// What the slice form knows about the nozzles for the picked printer profile:
/// what its card and sheet show, and what the request carries.
class SliceNozzles {
  const SliceNozzles._({
    required this.flows,
    required this.flowsPicked,
    required this.fromPrinter,
    required this.hasSides,
    required this.fitted,
    required this.diameter,
    required this.usedSlots,
    required this.sides,
  });

  /// Null where the profile's model has nothing to choose. [printers] are the
  /// online ones the slice may print on, [usedSlots] the filament rows the
  /// plate prints, [sides] and [pickedFlows] what the user chose so far.
  static SliceNozzles? of({
    required String? model,
    required String? diameter,
    required List<LoadedSpoolPrinter> printers,
    required List<int> usedSlots,
    required Map<int, int> sides,
    required List<String>? pickedFlows,
  }) {
    if (!hasNozzleFlowChoice(model)) return null;
    final extruders = extruderCount(model);
    final fitted = fittedSides(printers, model);
    final hasSides = hasNozzleSideChoice(model);
    final fromPrinter = defaultNozzleFlows(
      printers,
      model,
      diameter,
      // None used says nothing, so every nozzle is read: the web's `|| null`.
      usedSides: hasSides && usedSlots.isNotEmpty
          ? {
              for (final slot in usedSlots)
                resolvedSide(sides[slot] ?? autoSideChoice, fitted, diameter),
            }
          : null,
    );
    // A pick made for a printer with another number of nozzles does not carry.
    final picked = pickedFlows?.length == extruders ? pickedFlows : null;
    return SliceNozzles._(
      flows:
          picked ?? fromPrinter?.flows ?? List.filled(extruders, standardFlow),
      flowsPicked: picked != null,
      fromPrinter: fromPrinter?.printerName,
      hasSides: hasSides,
      fitted: fitted,
      diameter: diameter,
      usedSlots: usedSlots,
      sides: sides,
    );
  }

  /// One per slicer extruder, left first.
  final List<String> flows;
  final bool flowsPicked;

  /// The printer whose fitted nozzles gave the default; null when none could.
  final String? fromPrinter;
  final bool hasSides;
  final List<FittedSides> fitted;
  final String? diameter;
  final List<int> usedSlots;
  final Map<int, int> sides;

  bool get isDual => flows.length == 2;

  int choiceOf(int slot) => sides[slot] ?? autoSideChoice;

  /// The printer whose nozzle is not the profile's size on the side [slot]
  /// prints from, and that side.
  ({FittedSides printer, int side})? misfitOf(int slot) {
    if (!hasSides) return null;
    final side = resolvedSide(choiceOf(slot), fitted, diameter);
    final printer = sideMisfit(fitted, side, diameter);
    return printer == null ? null : (printer: printer, side: side);
  }

  /// `nozzle_volume_type`, or null to leave the flow to the server: a Standard
  /// nobody picked and no printer reported is only a guess.
  List<String>? get requestFlows =>
      flowsPicked || fromPrinter != null ? flows : null;

  /// `filament_map` for [count] filaments, null while every side is Auto.
  List<int>? requestMap(int count) {
    if (!hasSides) return null;
    final map = [for (var i = 0; i < count; i++) choiceOf(i)];
    return map.any((side) => side != autoSideChoice) ? map : null;
  }
}

String _sideName(AppLocalizations l10n, int side) =>
    side == leftSide ? l10n.sliceSideLeft : l10n.sliceSideRight;

/// The form's one row for the nozzles. It says what will be sliced, and a
/// nozzle of the wrong size without being opened.
class SliceNozzleCard extends StatelessWidget {
  const SliceNozzleCard({
    super.key,
    required this.nozzles,
    required this.onTap,
  });

  final SliceNozzles nozzles;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final t = DashTokens.of(context);
    final flows = nozzles.isDual
        ? '${l10n.extruderLeftShort}: ${nozzles.flows[0]} · '
              '${l10n.extruderRightShort}: ${nozzles.flows[1]}'
        : nozzles.flows.first;
    final misfit = _firstMisfit(l10n);
    final note =
        misfit ??
        (nozzles.flowsPicked
            ? null
            : switch (nozzles.fromPrinter) {
                final name? => l10n.sliceNozzleAsFitted(name),
                null => l10n.sliceNozzleFlowUnknown,
              });
    return Card(
      margin: const EdgeInsets.symmetric(vertical: DashSpace.xs),
      child: ListTile(
        leading: const Icon(Icons.adjust),
        title: Text(
          nozzles.isDual ? l10n.sliceNozzles : l10n.sliceNozzle,
          style: theme.textTheme.labelMedium,
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(flows, style: theme.textTheme.bodyMedium),
            if (note != null)
              Text(
                note,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: misfit != null
                      ? t.dangerInk
                      : theme.colorScheme.onSurfaceVariant,
                ),
              ),
          ],
        ),
        trailing: const Icon(Icons.chevron_right),
        onTap: onTap,
      ).tagged('slice.nozzles'),
    );
  }

  String? _firstMisfit(AppLocalizations l10n) {
    for (final slot in nozzles.usedSlots) {
      if (nozzles.misfitOf(slot) case final misfit?) {
        return l10n.sliceNozzleMisfitRow(
          '${slot + 1}',
          _sideName(l10n, misfit.side),
          misfitSize(misfit.printer, misfit.side),
          nozzles.diameter!,
        );
      }
    }
    return null;
  }
}

/// The flow of each nozzle and, on a dual-nozzle printer, the side of each
/// filament. [view] is asked again after every pick, so the sheet follows what
/// the form now holds.
Future<void> showSliceNozzleSheet(
  BuildContext context, {
  required SliceNozzles Function() view,
  required String Function(int slot) filamentName,
  required void Function(List<String> flows) onFlows,
  required void Function(int slot, int side) onSide,
}) => dashSheet<void>(
  context,
  builder: (_) => StatefulBuilder(
    builder: (context, redraw) {
      final l10n = AppLocalizations.of(context);
      final theme = Theme.of(context);
      final t = DashTokens.of(context);
      final nozzles = view();

      Widget heading(String text) => Padding(
        padding: const EdgeInsets.only(top: DashSpace.md, bottom: DashSpace.xs),
        child: Text(text, style: theme.textTheme.titleSmall),
      );
      Widget choices<T>(
        String id,
        List<(T, String)> options,
        T selected,
        void Function(T value) onPick,
      ) => Wrap(
        spacing: DashSpace.sm,
        runSpacing: DashSpace.xs,
        children: [
          for (final (value, label) in options)
            ChoiceChip(
              label: Text(label),
              selected: value == selected,
              onSelected: (selected) {
                // A tap on the one already on would turn a default into a pick.
                if (!selected) return;
                onPick(value);
                redraw(() {});
              },
            ).tagged(id, selected: value == selected),
        ],
      );

      return logTag(
        'sheet.slice_nozzles',
        SafeArea(
          child: ListView(
            shrinkWrap: true,
            padding: const EdgeInsets.fromLTRB(
              DashSpace.gutter,
              0,
              DashSpace.gutter,
              DashSpace.lg,
            ),
            children: [
              Text(
                nozzles.isDual ? l10n.sliceNozzles : l10n.sliceNozzle,
                style: theme.textTheme.titleMedium,
              ),
              heading(l10n.sliceNozzleFlowSection),
              for (final (i, flow) in nozzles.flows.indexed) ...[
                if (nozzles.isDual)
                  Text(_sideName(l10n, i == 0 ? leftSide : rightSide)),
                choices<String>(
                  'slice.nozzle_flow',
                  [for (final f in nozzleFlows) (f, f)],
                  flow,
                  (picked) => onFlows([...nozzles.flows]..[i] = picked),
                ),
              ],
              if (nozzles.hasSides) ...[
                heading(l10n.sliceNozzleSideSection),
                for (final slot in nozzles.usedSlots) ...[
                  Text('${slot + 1} · ${filamentName(slot)}'),
                  choices<int>(
                    'slice.nozzle_side',
                    [
                      (
                        autoSideChoice,
                        switch (autoSide(nozzles.fitted, nozzles.diameter)) {
                          final side? => l10n.sliceSideAutoTo(
                            _sideName(l10n, side),
                          ),
                          null => l10n.sliceSideAuto,
                        },
                      ),
                      (leftSide, l10n.sliceSideLeft),
                      (rightSide, l10n.sliceSideRight),
                    ],
                    nozzles.choiceOf(slot),
                    (side) => onSide(slot, side),
                  ),
                  if (nozzles.misfitOf(slot) case final misfit?)
                    Text(
                      // Named: under "Auto" nothing else says which side.
                      '${_sideName(l10n, misfit.side)}: '
                      '${l10n.sliceNozzleMisfit(misfit.printer.printerName, misfitSize(misfit.printer, misfit.side), nozzles.diameter!)}',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: t.dangerInk,
                      ),
                    ),
                ],
              ],
            ],
          ),
        ),
      );
    },
  ),
);
