import 'package:app_diagnostics/app_diagnostics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/ams/filament_scope.dart';
import '../../core/api/action_outcome.dart';
import '../../core/models/group_write.dart';
import '../../core/theme/dash_theme.dart';
import '../../l10n/app_localizations.dart';
import '../../providers.dart';
import 'groups_providers.dart';
import 'user_messages.dart';

/// `FilamentAccessCard.tsx`: suggestions only, any type a printer reports can
/// be typed in.
const _materials = [
  'PLA',
  'PETG',
  'PCTG',
  'ABS',
  'ASA',
  'TPU',
  'PC',
  'PA',
  'PA-CF',
  'PAHT-CF',
  'PET-CF',
  'PVA',
  'HIPS',
  'PP',
];

/// What the group's row says about its setting.
String groupFilamentsSummary(
  AppLocalizations l10n,
  GroupFilamentAccess access,
) {
  if (!access.limited) return l10n.groupFilamentsSummaryOpen;
  final allow = access.mode == 'allow';
  if (access.rules.isEmpty) {
    return allow ? l10n.groupFilamentsEmptyAllow : l10n.groupFilamentsNoRules;
  }
  final values = access.rules.map((r) => r.value).join(', ');
  return allow
      ? l10n.groupFilamentsSummaryAllow(values)
      : l10n.groupFilamentsSummaryBlock(values);
}

/// Which filaments a group's members may print with (#3522). Pops with the
/// setting as it was kept; null when left without saving.
class GroupFilamentAccessScreen extends ConsumerStatefulWidget {
  const GroupFilamentAccessScreen({
    super.key,
    required this.initial,
    this.groupId,
  });

  final GroupFilamentAccess initial;

  /// Null for a group still being created: the choice goes back to its form,
  /// which sends it with the group.
  final int? groupId;

  @override
  ConsumerState<GroupFilamentAccessScreen> createState() =>
      _GroupFilamentAccessScreenState();
}

class _GroupFilamentAccessScreenState
    extends ConsumerState<GroupFilamentAccessScreen> {
  late bool _limited = widget.initial.limited;
  late String _mode = widget.initial.mode;
  late List<FilamentRule> _rules = widget.initial.rules;
  String _match = 'material';
  final _value = TextEditingController();
  final _focus = FocusNode();
  bool _saving = false;

  @override
  void dispose() {
    _value.dispose();
    _focus.dispose();
    super.dispose();
  }

  /// The web keeps a value typed but never added: lost, an allow list would
  /// save empty and block every filament.
  GroupFilamentAccess get _result => GroupFilamentAccess(
    limited: _limited,
    mode: _mode,
    rules: _limited ? withFilamentRule(_rules, _match, _value.text) : _rules,
  );

  void _add() => setState(() {
    _rules = withFilamentRule(_rules, _match, _value.text);
    _value.clear();
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final t = DashTokens.of(context);
    // Left mid-write, the group form would keep the old rules and save them back.
    return PopScope(
      canPop: !_saving,
      child: DashBackground(
        child: Scaffold(
          backgroundColor: Colors.transparent,
          appBar: dashAppBar(
            context,
            title: l10n.groupFilamentsTitle,
            actions: [
              dashSaveAction(
                id: 'group_filaments.save',
                label: widget.groupId == null
                    ? l10n.groupFilamentsDone
                    : l10n.usersSave,
                busy: _saving,
                onPressed: _submit,
              ),
            ],
          ),
          body: AbsorbPointer(
            absorbing: _saving,
            child: ListView(
              padding: screenListPadding(context),
              children: [
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(l10n.groupFilamentsLimit, style: t.bodyStrong),
                  value: _limited,
                  onChanged: (on) => setState(() {
                    _limited = on;
                    // The input goes with the switch: nothing unseen is saved.
                    if (!on) _value.clear();
                  }),
                ).tagged('group_filaments.limit'),
                if (!_limited)
                  Text(l10n.groupFilamentsOpen, style: t.labelSoft)
                else
                  ..._editor(l10n, t),
              ],
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _editor(AppLocalizations l10n, DashTokens t) {
    final material = _match == 'material';
    String kindOf(String match) => match == 'material'
        ? l10n.groupFilamentsMaterial
        : l10n.groupFilamentsId;
    return [
      const SizedBox(height: DashSpace.sm),
      DashSegToggle<String>(
        id: 'group_filaments.mode',
        selected: _mode,
        segments: [
          (
            value: 'block',
            label: l10n.groupFilamentsBlockMode,
            icon: Icons.block,
          ),
          (
            value: 'allow',
            label: l10n.groupFilamentsAllowMode,
            icon: Icons.check_circle_outline,
          ),
        ],
        onChanged: (mode) => setState(() => _mode = mode),
      ),
      const SizedBox(height: DashSpace.md),
      if (_rules.isEmpty)
        Text(l10n.groupFilamentsNoRules, style: t.labelSoft)
      else
        Wrap(
          spacing: DashSpace.sm,
          runSpacing: DashSpace.sm,
          children: [
            for (final rule in _rules)
              Container(
                padding: const EdgeInsets.only(left: DashSpace.md),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(DashRadius.md),
                  border: Border.all(color: t.groupCardBorder),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Flexible(
                      child: Text(
                        '${kindOf(rule.match)}: ${rule.value}',
                        style: t.body,
                      ),
                    ),
                    IconButton(
                      tooltip: l10n.groupFilamentsRemoveRule(rule.value),
                      icon: const Icon(Icons.close, size: DashIcon.md),
                      onPressed: () => setState(
                        () => _rules = [
                          for (final r in _rules)
                            if (r != rule) r,
                        ],
                      ),
                    ).tagged('group_filaments.remove'),
                  ],
                ),
              ),
          ],
        ),
      if (_mode == 'allow' && _rules.isEmpty)
        InlineNote(l10n.groupFilamentsEmptyAllow, urgent: true, announce: true),
      const SizedBox(height: DashSpace.lg),
      LayoutBuilder(
        builder: (context, box) => dashCombo<String>(
          context,
          id: 'group_filaments.match',
          initialSelection: _match,
          entries: [
            for (final match in const ['material', 'filament_id'])
              DropdownMenuEntry(
                value: match,
                label: kindOf(match),
                labelWidget: logTag(
                  'group_filaments.match_option',
                  Text(kindOf(match)),
                ),
              ),
          ],
          onSelected: (match) => setState(() {
            if (match == null || match == _match) return;
            // A value typed for one kind of rule is not one of the other.
            _match = match;
            _value.clear();
          }),
        ),
      ),
      const SizedBox(height: DashSpace.md),
      Autocomplete<String>(
        textEditingController: _value,
        focusNode: _focus,
        optionsBuilder: (typed) {
          final text = typed.text.trim().toUpperCase();
          if (_match != 'material' || text.isEmpty) return const [];
          return _materials.where((m) => m.contains(text) && m != text);
        },
        fieldViewBuilder: (context, controller, focus, _) => TextField(
          controller: controller,
          focusNode: focus,
          style: t.bodyStrong,
          inputFormatters: [LengthLimitingTextInputFormatter(64)],
          decoration: dashFieldDecoration(
            t,
            labelText: l10n.groupFilamentsValue,
            hintText: material
                ? l10n.groupFilamentsMaterialExample
                : l10n.groupFilamentsIdExample,
          ),
          onSubmitted: (_) => _add(),
        ).tagged('group_filaments.value'),
      ),
      const SizedBox(height: DashSpace.md),
      ValueListenableBuilder(
        valueListenable: _value,
        builder: (context, value, _) => OutlinedButton.icon(
          icon: const Icon(Icons.add),
          label: Text(l10n.groupFilamentsAddRule),
          onPressed: value.text.trim().isEmpty ? null : _add,
        ).tagged('group_filaments.add'),
      ),
      const SizedBox(height: DashSpace.md),
      Text(l10n.groupFilamentsHint, style: t.microSoft),
    ];
  }

  Future<void> _submit() async {
    final id = widget.groupId;
    final navigator = Navigator.of(context);
    if (id == null) {
      navigator.pop(_result);
      return;
    }
    if (_saving) return;
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    // The container outlives the screen, which Back can close mid-write.
    final providers = ProviderScope.containerOf(context, listen: false);
    var kept = _result;
    setState(() => _saving = true);
    try {
      final result = await runAction(() async {
        final group = await providers
            .read(groupsRepositoryProvider)
            .update(id, GroupUpdateInput(filamentAccess: kept));
        kept = group.filamentAccess ?? kept;
      }, logId: 'group_filaments.save');
      providers
        ..invalidate(groupsListProvider)
        ..invalidate(groupDetailProvider(id));
      // The group may be one of the signed-in user's own.
      if (result.isOk) {
        await providers.read(currentUserProvider.notifier).refresh();
      }
      messenger.snack(userWriteText(l10n, result, l10n.groupsSaved));
      if (!mounted) return;
      setState(() => _saving = false);
      if (result.isOk) navigator.pop(kept);
    } catch (_) {
      if (mounted) setState(() => _saving = false);
      rethrow;
    }
  }
}
