import '../../core/ams/slot_addressing.dart';
import '../../core/models/inventory.dart';
import '../../core/models/queue_todo.dart';
import '../../l10n/app_localizations.dart';
import '../inventory/inventory_screen.dart' show assignmentSlotLabel;
import 'mapping_slot_options.dart' show rackNozzleLabel;

/// What a to-do entry asks for, in one line (the web's `KIND_TEXT_KEY`, and its
/// two "replace spool" and two "on a printer" variants).
///
/// A model group ([group] has no printer) names the printers where loading lets
/// its jobs start; a spool that is only short is one to replace, not to load. A
/// kind this app does not know says what the server said about it.
String todoEntryTitle(
  AppLocalizations l10n,
  TodoGroup group,
  TodoEntry entry,
) => switch (entry.kind) {
  QueueTodoKind.plateClear => l10n.queueTodoPlateClear,
  QueueTodoKind.plateChangerEmpty => l10n.queueTodoPlateChangerEmpty,
  QueueTodoKind.sensorInterlock => l10n.queueTodoSensor,
  QueueTodoKind.powerOnFailed => l10n.queueTodoPowerOnFailed,
  QueueTodoKind.startStaged => l10n.queueTodoStartStaged,
  QueueTodoKind.loadFilament => _loadTitle(l10n, group, entry),
  QueueTodoKind.unknown =>
    entry.detail?.isNotEmpty == true ? entry.detail! : l10n.queueTodoUnknown,
};

String _loadTitle(AppLocalizations l10n, TodoGroup group, TodoEntry entry) {
  final names = group.printerId == null
      ? entry.printers.map((p) => p.name).toList()
      : const <String>[];
  if (names.isEmpty) {
    return entry.shortOnly
        ? l10n.queueTodoReplaceSpool
        : l10n.queueTodoLoadFilament;
  }
  final joined = names.join(' ${l10n.queueTodoOr} ');
  return entry.shortOnly
      ? l10n.queueTodoReplaceSpoolOn(joined)
      : l10n.queueTodoLoadFilamentOn(joined);
}

/// The line under a filament's swatch: "PETG White", or for a spool that holds
/// too little "Not enough PLA Orange: A2 has 12 g, the job needs 30 g" (#3137),
/// with the tray and the amounts left out where the server does not know them.
String todoFilamentText(
  AppLocalizations l10n,
  TodoFilament f, {
  String? printerModel,
}) {
  if (!f.short) return f.label;
  final trays = f.shortTrays;
  if (trays.isEmpty) return l10n.queueTodoShortPlain(f.label);
  final slots = [
    for (final t in trays) _slotName(l10n, t, printerModel),
  ].join(' + ');
  final remaining = trays.first.remainingGrams;
  if (trays.length > 1 || remaining == null) {
    return l10n.queueTodoShortIn(f.label, slots);
  }
  final required = f.requiredGrams;
  return required == null
      ? l10n.queueTodoShortHas(f.label, slots, remaining.round())
      : l10n.queueTodoShortNeeds(
          f.label,
          slots,
          remaining.round(),
          required.round(),
        );
}

/// The rack hotend a filament was sliced for, "0.6 High flow", or empty when
/// its size is not known (the web's `formatRackHotend`).
String todoHotendLabel(AppLocalizations l10n, TodoFilament f) {
  if (f.hotendDiameter.isEmpty) return '';
  final name = f.hotendVolumeType.trim();
  // Exact names only (the web's `volumeTypeFlow`): `highFlowFromName` would
  // call "TPU High Flow" standard. A name not listed is shown as written.
  final (highFlow, other) = switch (name.toLowerCase()) {
    'standard' => (false, ''),
    'high flow' => (true, ''),
    'tpu high flow' => (null, l10n.nozzleFlowTpuHigh),
    'tpu285' => (null, l10n.nozzleFlowTpu285),
    'e3d high flow' => (null, l10n.nozzleFlowE3dHigh),
    _ => (null, name),
  };
  return [
    rackNozzleLabel(l10n, diameter: f.hotendDiameter, highFlow: highFlow),
    other,
  ].where((part) => part.isNotEmpty).join(' ');
}

/// A tray as the mapping dialog names it ("A2", "HT-A", "3H-7"), where the
/// external holder is named as the printer card names it (the side, or "Ext-n"
/// on a rack printer) — the web's `formatAssignmentSlotLabel`.
String _slotName(AppLocalizations l10n, TodoShortTray t, String? printerModel) {
  if (!isExternalHolder(t.amsId)) {
    return formatSlotLabel(t.amsId, t.trayId, isHt: isAmsHtId(t.amsId));
  }
  return assignmentSlotLabel(
    l10n,
    SpoolAssignment(
      spoolId: -1,
      printerId: -1,
      amsId: t.amsId,
      trayId: t.trayId,
      printerModel: printerModel,
    ),
  );
}

/// The jobs an entry is for: their names, or a count past two (the web's
/// `jobLabel`).
String todoJobsLabel(AppLocalizations l10n, List<TodoJob> jobs) =>
    jobs.length > 2
    ? l10n.queueTodoJobs(jobs.length)
    : jobs.map((j) => j.name).join(', ');

/// The group's heading: the printer, or "Any X1C" for a model's jobs, or "Any
/// printer" where the server named neither (a staged job with no printer and no
/// model).
String todoGroupTitle(AppLocalizations l10n, TodoGroup group) {
  if (group.printerId != null) return group.printerName;
  final model = group.targetModel?.isNotEmpty == true
      ? group.targetModel!
      : group.printerName;
  return model.isEmpty
      ? l10n.printLogAnyPrinter
      : l10n.queueEditAnyModel(model);
}
