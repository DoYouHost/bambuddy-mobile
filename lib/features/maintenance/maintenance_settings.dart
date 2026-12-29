import 'package:app_util/app_util.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/action_outcome.dart';
import 'package:app_diagnostics/app_diagnostics.dart';
import '../../core/models/maintenance.dart';
import '../../core/theme/dash_theme.dart';
import '../../l10n/app_localizations.dart';
import '../../l10n/error_messages.dart';
import '../../providers.dart';
import '../common/dash_async.dart';
import '../common/outcome_snack.dart';
import '../common/own_route.dart';
import 'maintenance_format.dart';
import 'maintenance_icons.dart';
import 'maintenance_providers.dart';

/// Shows a SnackBar for a maintenance action: the shared reason when it
/// failed, this screen's own confirmation when it did not.
void showMaintenanceResult(
  BuildContext context,
  AppLocalizations l10n,
  ActionOutcome result,
) {
  ScaffoldMessenger.of(
    context,
  ).snack(result.messageFor(l10n) ?? l10n.maintenanceSaved);
}

/// Maintenance settings screen (pushed from the Status screen's gear action).
/// Everything configurable lives here: manage maintenance types (create / edit
/// / delete / restore defaults) and, per printer, mute tasks and override their
/// intervals. The Status screen stays view-only (preview + mark done + history).
class MaintenanceSettingsScreen extends ConsumerWidget {
  const MaintenanceSettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final t = DashTokens.of(context);
    final typesAsync = ref.watch(maintenanceTypesProvider);
    final overview = ref.watch(maintenanceOverviewProvider).value ?? const [];

    return DashBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: dashAppBar(context, title: l10n.maintenanceSettingsTitle),
        body: RefreshIndicator(
          onRefresh: () async {
            await ref.read(maintenanceTypesProvider.notifier).refresh();
            await ref.read(maintenanceOverviewProvider.notifier).refresh();
          },
          child: ListView(
            padding: screenListPadding(context),
            children: [
              // --- Maintenance types ---
              _SectionHeader(
                title: l10n.maintenanceTypesTitle,
                subtitle: l10n.maintenanceTypesSubtitle,
                trailing: ButtonPair(
                  primaryLabel: l10n.maintenanceAddType,
                  secondaryLabel: l10n.maintenanceRestoreDefaults,
                  primaryStyle: dashPrimaryButtonStyle(t),
                  secondaryStyle: _restoreButtonStyle(t),
                  primary: FilledButton.icon(
                    style: dashPrimaryButtonStyle(t),
                    onPressed: () => openTypeForm(context),
                    icon: const Icon(Icons.add),
                    label: Text(l10n.maintenanceAddType),
                  ).tagged('maintenance_settings.add_type'),
                  secondary: OutlinedButton.icon(
                    style: _restoreButtonStyle(t),
                    onPressed: () => _restoreDefaults(context, ref, l10n),
                    icon: const Icon(Icons.restart_alt),
                    label: Text(l10n.maintenanceRestoreDefaults),
                  ).tagged('maintenance_settings.restore_defaults'),
                ),
              ),
              const SizedBox(height: DashSpace.sm),
              dashAsyncStrip(
                context,
                typesAsync,
                data: (types) => _DashCard(
                  children: [for (final ty in types) _TypeTile(type: ty)],
                ),
              ),

              // --- Per-printer interval overrides + mute ---
              if (overview.isNotEmpty) ...[
                const SizedBox(height: DashSpace.xl),
                _SectionHeader(
                  title: l10n.maintenanceOverridesTitle,
                  subtitle: l10n.maintenanceOverridesSubtitle,
                ),
                const SizedBox(height: DashSpace.sm),
                for (final printer in overview) ...[
                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                      DashSpace.xs,
                      DashSpace.md,
                      DashSpace.xs,
                      DashSpace.sm,
                    ),
                    child: Text(
                      printer.printerName,
                      style: t.bodyBold.copyWith(color: t.accentGreenInk),
                    ),
                  ),
                  _DashCard(
                    children: [
                      for (final item in printer.maintenanceItems)
                        _OverrideTile(item: item),
                    ],
                  ),
                ],
              ],
            ],
          ),
        ),
      ),
    );
  }

  /// Quiet chrome for the destructive-ish action beside the primary one. Named
  /// because [ButtonPair] measures the same style the button renders with.
  ButtonStyle _restoreButtonStyle(DashTokens t) => OutlinedButton.styleFrom(
    foregroundColor: t.textPrimary,
    side: BorderSide(color: t.cardBorder),
  );

  Future<void> _restoreDefaults(
    BuildContext context,
    WidgetRef ref,
    AppLocalizations l10n,
  ) async {
    final ok = await confirmDialog(
      context,
      id: 'maintenance.restore_defaults_confirm',
      title: l10n.maintenanceRestoreDefaults,
      message: l10n.maintenanceRestoreConfirm,
      confirmLabel: l10n.maintenanceRestoreDefaults,
    );
    if (!ok || !context.mounted) return;
    final result = await ref
        .read(maintenanceTypesProvider.notifier)
        .restoreDefaults();
    if (!context.mounted) return;
    showMaintenanceResult(context, l10n, result);
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({
    required this.title,
    required this.subtitle,
    this.trailing,
  });

  final String title;
  final String subtitle;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final t = DashTokens.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionHeading(title, style: t.titleMd),
        const SizedBox(height: DashSpace.xs),
        Text(subtitle, style: t.label),
        if (trailing != null) ...[
          const SizedBox(height: DashSpace.md),
          trailing!,
        ],
      ],
    );
  }
}

/// Card grouping related rows — same container styling as the maintenance
/// screen's printer cards.
class _DashCard extends StatelessWidget {
  const _DashCard({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final t = DashTokens.of(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(DashSpace.sm),
      decoration: t.cardBox,
      child: Column(
        children: [
          for (var i = 0; i < children.length; i++) ...[
            if (i > 0)
              Divider(
                height: 1,
                indent: DashSpace.md,
                endIndent: DashSpace.md,
                color: t.hairline,
              ),
            children[i],
          ],
        ],
      ),
    );
  }
}

/// A maintenance type row (tap to edit, trash to delete).
class _TypeTile extends ConsumerWidget {
  const _TypeTile({required this.type});

  final MaintenanceType type;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final t = DashTokens.of(context);
    return ListTile(
      leading: DashIconTile(
        icon: maintenanceIcon(type.icon),
        size: DashSize.d40,
        radius: DashRadius.md,
        iconSize: DashIcon.md,
      ),
      title: Text(type.name, style: t.titleSm),
      subtitle: Text(
        [
          maintenanceEveryText(l10n, type.interval, type.defaultIntervalHours),
          if (type.isSystem) l10n.maintenanceSystemType,
        ].join(' · '),
        style: t.label,
      ),
      onTap: () => openTypeForm(context, existing: type),
      trailing: IconButton(
        icon: Icon(Icons.delete_outline, color: t.textSecondary),
        tooltip: l10n.inventoryDelete,
        onPressed: () => _delete(context, ref, l10n),
      ).tagged('maintenance_settings.delete_type'),
    ).tagged('maintenance_settings.type');
  }

  Future<void> _delete(
    BuildContext context,
    WidgetRef ref,
    AppLocalizations l10n,
  ) async {
    final ok = await confirmDialog(
      context,
      id: 'maintenance.delete_type_confirm',
      title: l10n.maintenanceDeleteTypeTitle,
      // System types are only hidden (restorable); custom ones are removed.
      message: type.isSystem
          ? l10n.maintenanceHideTypeConfirm(type.name)
          : l10n.maintenanceDeleteTypeConfirm(type.name),
      confirmLabel: l10n.inventoryDelete,
      destructive: true,
    );
    if (!ok || !context.mounted) return;
    final result = await ref
        .read(maintenanceTypesProvider.notifier)
        .delete(type.id);
    if (!context.mounted) return;
    showMaintenanceResult(context, l10n, result);
  }
}

/// Per-printer maintenance item row: mute toggle + interval override editor.
class _OverrideTile extends ConsumerWidget {
  const _OverrideTile({required this.item});

  final MaintenanceStatus item;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final t = DashTokens.of(context);
    final every = maintenanceEveryText(l10n, item.interval, item.intervalHours);
    return Opacity(
      opacity: item.enabled ? 1 : 0.5,
      child: ListTile(
        dense: true,
        leading: Icon(
          maintenanceIcon(item.maintenanceTypeIcon),
          color: t.textSecondary,
        ),
        title: Text(item.maintenanceTypeName, style: t.titleSm),
        subtitle: Text(every, style: t.monoLabel),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              icon: Icon(
                item.enabled
                    ? Icons.notifications_active_outlined
                    : Icons.notifications_off_outlined,
                color: t.textSecondary,
              ),
              tooltip: item.enabled
                  ? l10n.maintenanceMute
                  : l10n.maintenanceUnmute,
              onPressed: () => _toggleMute(context, ref, l10n),
            ).tagged('maintenance_settings.mute'),
            IconButton(
              icon: Icon(Icons.edit_outlined, color: t.textSecondary),
              tooltip: l10n.maintenanceEditInterval,
              onPressed: () => _editInterval(context, ref, l10n),
            ).tagged('maintenance_settings.interval'),
          ],
        ),
      ).tagged('maintenance_settings.override'),
    );
  }

  Future<void> _toggleMute(
    BuildContext context,
    WidgetRef ref,
    AppLocalizations l10n,
  ) async {
    final messenger = ScaffoldMessenger.of(context);
    final result = await ref
        .read(maintenanceOverviewProvider.notifier)
        .setEnabled(item.id, !item.enabled);
    if (!context.mounted) return;
    messenger.snack(
      result.messageFor(l10n) ??
          (item.enabled ? l10n.maintenanceMuted : l10n.maintenanceUnmuted),
    );
  }

  Future<void> _editInterval(
    BuildContext context,
    WidgetRef ref,
    AppLocalizations l10n,
  ) async {
    final outcome = await showDialog<_IntervalOutcome>(
      context: context,
      builder: (_) => _IntervalEditDialog(item: item),
    );
    if (outcome == null || !context.mounted) return;
    final result = await ref
        .read(maintenanceOverviewProvider.notifier)
        .setInterval(item.id, outcome.reset ? null : outcome.hours);
    if (!context.mounted) return;
    showMaintenanceResult(context, l10n, result);
  }
}

/// Opens the create/edit type sheet. [existing] != null → edit mode.
void openTypeForm(BuildContext context, {MaintenanceType? existing}) {
  dashSheet<void>(context, builder: (_) => _TypeFormSheet(existing: existing));
}

class _TypeFormSheet extends ConsumerStatefulWidget {
  const _TypeFormSheet({this.existing});

  final MaintenanceType? existing;

  @override
  ConsumerState<_TypeFormSheet> createState() => _TypeFormSheetState();
}

class _TypeFormSheetState extends ConsumerState<_TypeFormSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _interval;
  late final TextEditingController _wiki;
  late String _intervalType;
  String? _icon;
  final _printers = <int>{};
  bool _saving = false;

  bool get _isEdit => widget.existing != null;

  /// A default type keeps its name: tracking is keyed on it (#4052).
  bool get _nameLocked => widget.existing?.isSystem ?? false;

  @override
  void initState() {
    super.initState();
    final t = widget.existing;
    _name = TextEditingController(text: t?.name ?? '');
    _interval = TextEditingController(
      text: (t?.defaultIntervalHours ?? 100).round().toString(),
    );
    _wiki = TextEditingController(text: t?.wikiUrl ?? '');
    _intervalType = t?.intervalType ?? 'hours';
    _icon = t?.icon ?? maintenanceIconNames.first;
  }

  @override
  void dispose() {
    _name.dispose();
    _interval.dispose();
    _wiki.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    // Custom types only appear on printers they're assigned to (create only).
    if (!_isEdit && _availablePrinters().isNotEmpty && _printers.isEmpty) {
      ScaffoldMessenger.of(context).snack(l10n.maintenanceSelectPrinter);
      return;
    }
    final draft = MaintenanceTypeDraft(
      name: _nameLocked ? null : _name.text.trim(),
      defaultIntervalHours: parseUserDecimal(_interval.text),
      intervalType: _intervalType,
      icon: _icon,
      wikiUrl: _wiki.text.trim().isEmpty ? null : _wiki.text.trim(),
    );
    setState(() => _saving = true);
    try {
      final notifier = ref.read(maintenanceTypesProvider.notifier);
      final result = _isEdit
          ? await notifier.editType(widget.existing!.id, draft)
          : await notifier.create(draft, _printers.toList());
      snackOutcome(messenger, result, l10n, fallback: l10n.maintenanceSaved);
      if (!mounted) return;
      if (result.isOk) {
        closeOwnRoute(context);
      } else {
        setState(() => _saving = false);
      }
    } catch (_) {
      if (mounted) setState(() => _saving = false);
      rethrow;
    }
  }

  /// Printers available as assignment targets, from the loaded status overview.
  List<({int id, String name})> _availablePrinters() {
    final overview = ref.read(maintenanceOverviewProvider).value ?? const [];
    return [for (final p in overview) (id: p.printerId, name: p.printerName)];
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final t = DashTokens.of(context);
    final theme = Theme.of(context);
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final printers = _availablePrinters();
    final counted = ref.watch(maintenanceCountedIntervalsProvider).orFalse;
    final units = [
      for (final unit in MaintenanceInterval.values)
        // An older server refuses the counted units. A type already in one
        // keeps its own listed, or the field would open empty.
        if (counted || !unit.isCounted || unit.name == _intervalType) unit,
    ];

    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.85,
      maxChildSize: 0.95,
      minChildSize: 0.5,
      builder: (context, controller) => Form(
        key: _formKey,
        child: ListView(
          controller: controller,
          padding: EdgeInsets.fromLTRB(
            DashSpace.gutter,
            0,
            DashSpace.gutter,
            DashSpace.xl + bottomInset,
          ),
          children: [
            Text(
              _isEdit ? l10n.maintenanceEditType : l10n.maintenanceAddType,
              style: theme.textTheme.titleLarge,
            ),
            const SizedBox(height: DashSpace.lg),
            TextFormField(
              controller: _name,
              enabled: !_nameLocked,
              textCapitalization: TextCapitalization.sentences,
              decoration: dashDecoration(
                t,
                labelText: l10n.maintenanceFieldName,
                hintText: l10n.maintenanceFieldNameHint,
              ),
              validator: (v) => _nameLocked || (v ?? '').trim().isNotEmpty
                  ? null
                  : l10n.inventoryFieldRequired,
            ).tagged('maintenance_type_form.name'),
            const SizedBox(height: DashSpace.md),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: dashCombo<String>(
                    context,
                    id: 'maintenance_type_form.interval_type',
                    label: Text(l10n.maintenanceFieldIntervalType),
                    initialSelection: _intervalType,
                    onSelected: (v) => setState(() {
                      _intervalType = v ?? MaintenanceInterval.hours.name;
                      // A new type starts from a sensible number for its unit,
                      // as on the web: 100 hours is not 100 prints.
                      if (!_isEdit) {
                        _interval.text =
                            '${MaintenanceInterval.of(_intervalType).suggested}';
                      }
                    }),
                    entries: [
                      for (final unit in units)
                        DropdownMenuEntry(
                          value: unit.name,
                          label: maintenanceIntervalName(l10n, unit),
                          labelWidget: logTag(
                            'maintenance_type_form.interval_type.${unit.name}',
                            Text(maintenanceIntervalName(l10n, unit)),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(width: DashSpace.md),
                SizedBox(
                  width: DashSize.d112,
                  child: TextFormField(
                    controller: _interval,
                    keyboardType: TextInputType.number,
                    decoration: dashDecoration(
                      t,
                      labelText: l10n.maintenanceFieldInterval,
                    ),
                    validator: (v) {
                      final n = parseUserDecimal(v);
                      if (n == null || n < 1) {
                        return l10n.maintenanceIntervalInvalid;
                      }
                      return null;
                    },
                  ).tagged('maintenance_type_form.interval'),
                ),
              ],
            ),
            const SizedBox(height: DashSpace.lg),
            Text(l10n.maintenanceFieldIcon, style: theme.textTheme.labelLarge),
            const SizedBox(height: DashSpace.sm),
            Wrap(
              spacing: PickerTile.gap(_IconChoice.drawing, DashSpace.sm),
              runSpacing: PickerTile.gap(_IconChoice.drawing, DashSpace.sm),
              children: [
                for (final name in maintenanceIconNames)
                  _IconChoice(
                    name: name,
                    selected: _icon == name,
                    onTap: () => setState(() => _icon = name),
                  ),
              ],
            ),
            const SizedBox(height: DashSpace.lg),
            TextFormField(
              controller: _wiki,
              keyboardType: TextInputType.url,
              decoration: dashDecoration(
                t,
                labelText: l10n.maintenanceFieldDocLink,
                hintText: 'https://…',
              ),
            ).tagged('maintenance_type_form.description'),
            if (!_isEdit && printers.isNotEmpty) ...[
              const SizedBox(height: DashSpace.lg),
              Text(
                l10n.maintenanceAssignPrinters,
                style: theme.textTheme.labelLarge,
              ),
              const SizedBox(height: DashSpace.sm),
              Wrap(
                spacing: DashSpace.sm,
                runSpacing: DashSpace.sm,
                children: [
                  for (final p in printers)
                    FilterChip(
                      label: Text(p.name),
                      selected: _printers.contains(p.id),
                      onSelected: (sel) => setState(() {
                        if (sel) {
                          _printers.add(p.id);
                        } else {
                          _printers.remove(p.id);
                        }
                      }),
                    ).tagged('maintenance_type_form.printer'),
                ],
              ),
            ],
            const SizedBox(height: DashSpace.xl),
            FilledButton(
              onPressed: _saving ? null : _save,
              child: _saving
                  ? const DashSpinner(size: DashSize.d20)
                  : Text(l10n.inventorySave),
            ).tagged('maintenance_type_form.save'),
          ],
        ),
      ),
    );
  }
}

class _IconChoice extends StatelessWidget {
  const _IconChoice({
    required this.name,
    required this.selected,
    required this.onTap,
  });

  final String name;
  final bool selected;
  final VoidCallback onTap;

  static const drawing = 44.0;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Tooltip(
      message: AppLocalizations.of(context).pickerIconName(name.toLowerCase()),
      child: PickerTile(
        drawing: drawing,
        onTap: onTap,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: selected
                ? scheme.primaryContainer
                : scheme.surfaceContainerHighest,
            borderRadius: BorderRadius.circular(DashRadius.sm),
            border: Border.all(
              color: selected ? scheme.primary : scheme.outlineVariant,
              width: selected ? DashStroke.regular : DashStroke.hairline,
            ),
          ),
          child: Icon(
            maintenanceIcon(name),
            size: DashIcon.lg,
            applyTextScaling: false,
            color: selected
                ? scheme.onPrimaryContainer
                : scheme.onSurfaceVariant,
          ),
        ),
      ),
    ).tagged('maintenance_type_form.icon');
  }
}

/// Outcome of the interval-edit dialog: a new [hours] override, or [reset] to
/// clear the override back to the type default. Null (dismissed) = no-op.
class _IntervalOutcome {
  const _IntervalOutcome({this.hours, this.reset = false});

  final double? hours;
  final bool reset;
}

/// Per-printer interval override editor. Prefilled with the current effective
/// interval; "Reset" clears the override (back to the type default).
class _IntervalEditDialog extends StatefulWidget {
  const _IntervalEditDialog({required this.item});

  final MaintenanceStatus item;

  @override
  State<_IntervalEditDialog> createState() => _IntervalEditDialogState();
}

class _IntervalEditDialogState extends State<_IntervalEditDialog> {
  late final TextEditingController _controller = TextEditingController(
    text: widget.item.intervalHours.round().toString(),
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final unit = maintenanceIntervalName(l10n, widget.item.interval);
    return AlertDialog(
      title: Text(l10n.maintenanceEditInterval),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(widget.item.maintenanceTypeName),
          const SizedBox(height: DashSpace.md),
          TextField(
            controller: _controller,
            autofocus: true,
            keyboardType: TextInputType.number,
            decoration: InputDecoration(labelText: unit),
          ).tagged('interval_edit.value'),
        ],
      ),
      actions: [
        logTag(
          'interval_edit.reset',
          TextButton(
            onPressed: () =>
                Navigator.pop(context, const _IntervalOutcome(reset: true)),
            child: Text(l10n.maintenanceResetInterval),
          ),
        ),
        logTag(
          'interval_edit.cancel',
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(l10n.cancel),
          ),
        ),
        logTag(
          'interval_edit.save',
          FilledButton(
            onPressed: () {
              final v = parseUserDecimal(_controller.text);
              if (v == null || v < 1) return;
              Navigator.pop(context, _IntervalOutcome(hours: v));
            },
            child: Text(l10n.inventorySave),
          ),
        ),
      ],
    );
  }
}
