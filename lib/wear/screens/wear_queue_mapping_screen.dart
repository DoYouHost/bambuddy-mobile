import 'dart:async';

import 'package:app_util/app_util.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/ams/filament_scope.dart';
import '../../core/ams/color_names.dart';
import '../../core/ams/filament_mapping.dart';
import '../../core/models/filament_requirement.dart';
import '../../core/models/printer_status.dart';
import '../../core/models/queue_item.dart';
import '../../core/printers/gcode_compat.dart';
import '../../core/printers/nozzle_rack.dart';
import '../../core/theme/dash_theme.dart';
import '../../core/watch/wear_queue_op.dart';
import '../../data/printers_repository.dart';
import '../../features/common/color_catalog.dart';
import '../../features/common/color_dot.dart';
import '../../features/queue/mapping_slot_options.dart';
import '../../l10n/app_localizations.dart';
import '../wear_providers.dart';
import '../wear_queue.dart';
import '../wear_status.dart';
import '../wear_theme.dart';
import '../widgets/wear_center_message.dart';
import '../widgets/wear_header.dart';
import '../widgets/wear_row.dart';
import '../widgets/wear_screen.dart';
import '../widgets/wear_scroll_view.dart';
import '../widgets/wear_toast.dart';

/// What the mapping is matched from, one [WearQueueOp.mapping] answer.
typedef WearMappingData = ({
  QueueItem item,
  List<FilamentRequirement> requirements,
  PrinterStatus? status,
  SlotInventory inventory,
  bool preferLowest,
  List<FilamentPolicy>? policies,
  List<int>? slicerMapping,
  Map<String, String> filamentNames,
  ColorCatalog colors,
});

WearMappingData wearMappingFromJson(Map<String, dynamic> json) {
  final item = json['item'];
  final requirements = json['requirements'];
  final status = json['status'];
  final remain = json['remain'];
  final slicer = json['slicerMapping'];
  final names = json['filamentNames'];
  final colors = json['colors'];
  return (
    item: QueueItem.fromJson(item is Map<String, dynamic> ? item : const {}),
    requirements: FilamentRequirement.parseList(
      requirements is Map<String, dynamic> ? requirements : const {},
    ),
    status: status is Map<String, dynamic>
        ? PrinterStatus.fromJson(status)
        : null,
    inventory: PrintersRepository.slotInventoryFrom(
      remain is Map<String, dynamic> ? remain : null,
    ),
    preferLowest: json['preferLowest'] == true,
    policies: FilamentPolicy.listFrom(json['filamentPolicies']),
    slicerMapping: slicer is List
        ? [for (final v in slicer) toIntOrNull(v) ?? -1]
        : null,
    filamentNames: {
      if (names is Map)
        for (final e in names.entries) '${e.key}': '${e.value}',
    },
    colors: colors is Map<String, dynamic>
        ? ColorCatalog.fromJson(colors)
        : ColorCatalog.empty,
  );
}

/// Read once per opening; "Read AMS again" is what reads it anew.
final wearMappingProvider = FutureProvider.autoDispose
    .family<WearMappingData, ({int itemId, int printerId})>(
      (ref, key) async => wearMappingFromJson(
        await ref.watch(wearTransportProvider).queueCall(WearQueueOp.mapping, {
          'itemId': key.itemId,
          'printerId': key.printerId,
        }),
      ),
    );

/// The phone's mapping sheet on one list: what each filament needs, the slot it
/// would print from, and the button. Pops with the `ams_mapping` the web would
/// send, an empty list when the printer reports nothing to map to, or null.
class WearQueueMappingScreen extends StatelessWidget {
  const WearQueueMappingScreen({
    super.key,
    required this.itemId,
    required this.printerId,
    required this.confirmLabel,
  });

  final int itemId;
  final int printerId;
  final String confirmLabel;

  @override
  Widget build(BuildContext context) => WearScreen(
    child: _MappingBody(
      itemId: itemId,
      printerId: printerId,
      confirmLabel: confirmLabel,
    ),
  );
}

class _MappingBody extends ConsumerStatefulWidget {
  const _MappingBody({
    required this.itemId,
    required this.printerId,
    required this.confirmLabel,
  });

  final int itemId;
  final int printerId;
  final String confirmLabel;

  @override
  ConsumerState<_MappingBody> createState() => _MappingBodyState();
}

class _MappingBodyState extends ConsumerState<_MappingBody> {
  /// `slot_id` → global tray id, seeded from the stored mapping once it is in.
  Map<int, int>? _manual;

  /// The slots the slicer toggle wrote into [_manual], to take back.
  List<int> _fromSlicer = const [];
  bool _rereading = false;

  ({int itemId, int printerId}) get _key =>
      (itemId: widget.itemId, printerId: widget.printerId);

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final async = ref.watch(wearMappingProvider(_key));
    return switch (async) {
      AsyncValue(:final value?) => _content(context, l10n, value),
      AsyncValue(hasError: true, :final error?) => WearCenterMessage(
        text: wearQueueError(l10n, error),
        onRetry: () => ref.invalidate(wearMappingProvider(_key)),
      ),
      _ => const Center(child: CircularProgressIndicator()),
    };
  }

  Widget _content(
    BuildContext context,
    AppLocalizations l10n,
    WearMappingData data,
  ) {
    final manual = _manual ??= manualPicksFrom(data.item.amsMapping);
    final status = data.status;
    final loaded = buildLoadedFilaments(status, policies: data.policies);
    final comparison = compareForPrinter(
      data.requirements,
      status,
      loaded,
      manual,
      data.inventory.grams,
      data.preferLowest,
    );
    final options = SlotOptions(
      l10n: l10n,
      catalog: data.colors,
      spools: data.inventory.spools,
      status: status,
      inletOf: mappingInletOf(status),
    );
    final picks = data.item.nozzleRackChoice ?? const <int, int>{};
    final rack = mappingRackOf(status, comparison, picks);
    final dualNozzle = comparison.any((c) => c.requirement.nozzleId != null);
    final blocked = blockedFilaments(
      data.requirements,
      data.item.filamentOverrides,
      data.policies,
    );
    final (summary, ink) =
        blocked.isNotEmpty ||
            // "Type not found" over a row that says blocked would be untrue.
            comparison.any(
              (c) =>
                  c.loaded == null && blockedTrayFor(c, loaded, status) != null,
            )
        ? (l10n.mappingStatusBlocked, wearFaultText)
        : comparison.any((c) => c.status == FilamentMatch.mismatch)
        ? (l10n.mappingStatusTypeNotFound, wearFaultText)
        : comparison.any((c) => c.status == FilamentMatch.typeOnly)
        ? (l10n.mappingStatusColorMismatch, Colors.amber)
        : (l10n.mappingStatusReady, Theme.of(context).colorScheme.primary);
    final inlet = sameSwitchInlet(comparison, options.inletOf);
    final printerName = ref
        .read(wearFleetProvider)
        .value
        ?.printers
        .where((p) => p.printer.id == widget.printerId)
        .map((p) => p.printer.name)
        .firstOrNull;
    // The web sends no mapping when the printer reports no slot, which leaves
    // the stored one alone and the start to the server.
    final result = loaded.isEmpty
        ? const <int>[]
        : buildAmsMapping(comparison) ?? const <int>[];

    return WearScrollView(
      curved: true,
      children: [
        WearHeader(l10n.queueFilamentMapping),
        const SizedBox(height: WearSpace.titleToContent),
        if (comparison.isEmpty)
          wearBodyLine(l10n.mappingNoSlots)
        else ...[
          wearBodyLine(summary, color: ink),
          const SizedBox(height: WearSpace.inGroup),
          if (blocked.isNotEmpty) ...[
            wearBodyLine(
              l10n.filamentBlockedFile(blocked.join(', ')),
              color: wearFaultText,
            ),
            const SizedBox(height: WearSpace.inGroup),
          ],
          if (inlet != null) ...[
            wearBodyLine(l10n.mappingFtsSameInlet(inlet), color: Colors.amber),
            const SizedBox(height: WearSpace.inGroup),
          ],
          if (loaded.isEmpty) ...[
            wearBodyLine(
              l10n.mappingNoAms(printerName ?? ''),
              color: wearInert,
            ),
            const SizedBox(height: WearSpace.inGroup),
          ],
          for (final c in comparison) ...[
            _card(context, l10n, data, c, loaded, options, rack, dualNozzle),
            const SizedBox(height: WearSpace.inGroup),
          ],
          if (data.slicerMapping case final slicer?) ...[
            _secondary(
              l10n.mappingUseSlicer,
              _fromSlicer.isEmpty ? Icons.auto_fix_high : Icons.check,
              () => _toggleSlicer(slicer, comparison),
            ),
            const SizedBox(height: WearSpace.inGroup),
          ],
          _secondary(
            l10n.mappingReRead,
            Icons.refresh,
            _rereading ? null : _reread,
          ),
          const SizedBox(height: WearSpace.inGroup),
        ],
        FilledButton.icon(
          onPressed: () => Navigator.of(context).pop(result),
          icon: const Icon(Icons.check),
          label: Text(
            widget.confirmLabel,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }

  Widget _secondary(String label, IconData icon, VoidCallback? onPressed) =>
      OutlinedButton.icon(
        onPressed: onPressed,
        icon: Icon(icon),
        label: Text(label, maxLines: 2, overflow: TextOverflow.ellipsis),
      );

  /// One filament: what the job needs, and the slot it would print from.
  Widget _card(
    BuildContext context,
    AppLocalizations l10n,
    WearMappingData data,
    FilamentComparison c,
    List<LoadedFilament> loaded,
    SlotOptions options,
    MappingRack? rack,
    bool dualNozzle,
  ) {
    final req = c.requirement;
    final pick = c.loaded;
    final name = data.filamentNames[req.trayInfoIdx] ?? req.type ?? '';
    final (needs, uses) = disambiguateColorNames(
      (
        name: colorDisplayName(l10n, data.colors, req.color ?? ''),
        hex: req.color ?? '',
      ),
      (name: pick == null ? null : options.colorOf(pick), hex: pick?.color),
    );
    final refused = blockedTrayFor(c, loaded, data.status);
    final warning = refused != null
        ? (blockedSlotText(l10n, refused), wearFaultText)
        : switch (c.status) {
            FilamentMatch.match => null,
            FilamentMatch.typeOnly => (
              l10n.mappingSameTypeOtherColor(needs, uses),
              Colors.amber,
            ),
            FilamentMatch.mismatch => (
              l10n.mappingTypeNotLoaded,
              wearFaultText,
            ),
          };
    final group = req.groupId == null ? null : rack?.groups[req.groupId];
    final nozzle = switch (group) {
      RackGroup(onRack: true) => null,
      RackGroup() => l10n.extruderLeftShort,
      null when dualNozzle => switch (req.nozzleId) {
        1 => l10n.extruderLeftShort,
        0 => l10n.extruderRightShort,
        _ => null,
      },
      null => null,
    };
    final grams = req.usedGrams;
    final rackLines = <Widget>[];
    if (group != null && group.onRack) {
      final position = rack!.positions[req.groupId];
      final diameter = nozzleDiameterLabel(
        position == null ? null : rack.byPosition[position]?.nozzleDiameter,
      );
      rackLines.add(
        _line(
          '${l10n.mappingRackPosition} '
          '${[position == null ? '–' : l10n.mappingRackSlot(position), if (diameter.isNotEmpty) diameter].join(' · ')}',
        ),
      );
      if (mappingRackWarning(
            l10n,
            rack,
            req.groupId!,
            group,
            data.item.nozzleRackChoice ?? const {},
          )
          case final w?) {
        rackLines.add(
          _line(w.text, color: w.blocking ? wearFaultText : Colors.amber),
        );
      }
    }
    final changeable = loaded.isNotEmpty && req.slotId > 0;
    return WearRow(
      title: [
        ?nozzle,
        name,
        if (grams != null) l10n.inventoryUsageWeight(grams.toStringAsFixed(0)),
      ].join(' · '),
      // Every line wraps: a cut colour name or warning would hide the one
      // thing this screen is checked for.
      lines: [
        _colourLine(req.color, '${l10n.mappingNeedsShort} $needs'),
        _colourLine(
          pick?.color,
          pick == null ? l10n.mappingPickTray : options.labelOf(pick),
        ),
        if (c.isManual) _line(l10n.mappingManual),
        if (warning != null) _line(warning.$1, color: warning.$2),
        ...rackLines,
      ],
      border: warning?.$2,
      onTap: changeable
          ? () => _pickSlot(context, req, pick, loaded, options, data)
          : null,
    );
  }

  Widget _line(String text, {Color color = wearMuted}) =>
      Text(text, style: wearButtonSecondaryLabel.copyWith(color: color));

  Widget _colourLine(String? hex, String text) => Row(
    children: [
      if (hex != null && hex.isNotEmpty) ...[
        ColorDot(color: colorFromHex(hex), size: DashIcon.xs),
        const SizedBox(width: DashSpace.xs),
      ],
      Expanded(child: _line(text)),
    ],
  );

  Future<void> _pickSlot(
    BuildContext context,
    FilamentRequirement req,
    LoadedFilament? current,
    List<LoadedFilament> loaded,
    SlotOptions options,
    WearMappingData data,
  ) async {
    const auto = -1;
    final picked = await Navigator.of(context).push<int>(
      MaterialPageRoute<int>(
        builder: (_) => _SlotPicker(
          wanted: normalizeColorForCompare(req.color),
          current: current?.globalTrayId,
          loaded: loaded,
          options: options,
          grams: data.inventory.grams,
          auto: auto,
        ),
      ),
    );
    if (picked == null || !mounted) return;
    setState(() {
      if (picked == auto) {
        _manual!.remove(req.slotId);
      } else {
        _manual![req.slotId] = picked;
      }
    });
  }

  void _toggleSlicer(List<int> slicer, List<FilamentComparison> comparison) {
    setState(() {
      if (_fromSlicer.isNotEmpty) {
        _fromSlicer.forEach(_manual!.remove);
        _fromSlicer = const [];
        return;
      }
      final applied = slicerPicks(slicer, comparison);
      _manual!.addAll(applied);
      _fromSlicer = [...applied.keys];
    });
  }

  /// As the phone: ask the printer to report everything again, give it a
  /// moment, read anew. A refused request still leaves the read to try.
  Future<void> _reread() async {
    setState(() => _rereading = true);
    try {
      await ref.read(wearTransportProvider).queueCall(WearQueueOp.rereadAms, {
        'printerId': widget.printerId,
      });
    } on Exception {
      // A hint, as everywhere else it is sent.
    }
    await Future<void>.delayed(const Duration(milliseconds: 500));
    if (!mounted) return;
    try {
      final _ = await ref.refresh(wearMappingProvider(_key).future);
    } on Exception catch (e) {
      // The slots read before stay on screen.
      if (mounted) {
        wearToast(
          context,
          wearQueueError(AppLocalizations.of(context), e),
          tone: WearToastTone.failure,
        );
      }
    }
    if (mounted) setState(() => _rereading = false);
  }
}

/// "Auto" and every loaded slot, with the grams the inventory knows of.
class _SlotPicker extends StatelessWidget {
  const _SlotPicker({
    required this.wanted,
    required this.current,
    required this.loaded,
    required this.options,
    required this.grams,
    required this.auto,
  });

  final String wanted;
  final int? current;
  final List<LoadedFilament> loaded;
  final SlotOptions options;
  final Map<int, double> grams;

  /// What the "Auto" row pops with.
  final int auto;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    return WearScreen(
      child: WearScrollView(
        curved: true,
        children: [
          WearHeader(l10n.mappingPickTray),
          const SizedBox(height: WearSpace.titleToContent),
          OutlinedButton(
            onPressed: () => Navigator.of(context).pop(auto),
            child: Text(l10n.mappingAuto),
          ),
          for (final f in loaded) ...[
            const SizedBox(height: WearSpace.inGroup),
            WearRow(
              title: '${options.slotOf(f)} · ${options.filamentOf(f)}',
              leading: ColorDot(
                color: colorFromHex(f.color),
                size: DashIcon.sm,
              ),
              lines: [
                Text(
                  [
                    options.colorOf(f),
                    if (grams[f.globalTrayId] case final g?)
                      l10n.inventoryRemaining(g.toStringAsFixed(0)),
                    ?options.inletBadge(f),
                  ].join(' · '),
                  style: wearButtonSecondaryLabel.copyWith(color: wearMuted),
                ),
                if (f.blocked)
                  Text(
                    blockedSlotText(l10n, f),
                    style: wearButtonSecondaryLabel.copyWith(
                      color: wearFaultText,
                    ),
                  ),
                if (wanted.isNotEmpty &&
                    normalizeColorForCompare(f.color) == wanted)
                  Text(
                    l10n.mappingExactColor,
                    style: wearButtonSecondaryLabel.copyWith(
                      color: scheme.primary,
                    ),
                  ),
              ],
              border: f.globalTrayId == current ? scheme.primary : null,
              onTap: f.blocked
                  ? null
                  : () => Navigator.of(context).pop(f.globalTrayId),
            ),
          ],
        ],
      ),
    );
  }
}

/// The printers a job without one can start on, the phone's picker: every one
/// that is not printing, an offline one included — the server wakes it.
class WearQueuePrinterPicker extends ConsumerWidget {
  const WearQueuePrinterPicker({super.key, this.slicedFor});

  /// The model the job's file was sliced for: a printer that cannot run it is
  /// listed off (#3843).
  final String? slicedFor;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final fleet = ref.watch(wearFleetProvider).drawable;
    final free = [
      for (final p in fleet?.printers ?? const <PrinterWithStatus>[])
        if (!(p.status?.isPrinting ?? false) && !(p.status?.isPaused ?? false))
          p,
    ];
    return WearScreen(
      child: WearScrollView(
        curved: true,
        children: [
          WearHeader(l10n.pickPrinterTitle),
          const SizedBox(height: WearSpace.titleToContent),
          if (fleet == null || fleet.stale)
            wearBodyLine(l10n.wearWaitingForState, color: wearInert)
          else if (free.isEmpty)
            wearBodyLine(l10n.queueNoFreePrinters),
          if (fleet != null && !fleet.stale)
            for (final p in free) ...[
              _row(context, l10n, p),
              const SizedBox(height: WearSpace.inGroup),
            ],
        ],
      ),
    );
  }

  Widget _row(
    BuildContext context,
    AppLocalizations l10n,
    PrinterWithStatus p,
  ) {
    final ok = isGcodeCompatible(slicedFor, p.printer.model);
    final state = wearStateOf(p.status);
    return WearRow(
      title: p.printer.name,
      lines: [
        wearRowLine(
          ok ? state.label(l10n) : l10n.wearPrinterOtherModel,
          color: ok
              ? state.colorIn(Theme.of(context).colorScheme)
              : Theme.of(context).colorScheme.error,
        ),
      ],
      onTap: ok ? () => Navigator.of(context).pop(p.printer.id) : null,
    );
  }
}
