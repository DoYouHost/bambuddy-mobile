import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/app_context.dart';
import '../common/own_route.dart';
import '../common/section_label.dart';
import '../../core/ams/filament_scope.dart';
import '../../core/api/action_outcome.dart';
import 'package:app_diagnostics/app_diagnostics.dart';
import '../../core/models/current_user.dart';
import '../../core/models/group_summary.dart';
import '../../core/models/group_write.dart';
import '../../core/models/permission_catalog.dart';
import '../../core/theme/dash_theme.dart';
import '../../l10n/app_localizations.dart';
import '../../providers.dart';
import '../common/dash_async.dart';
import 'group_filament_access_screen.dart';
import 'groups_providers.dart';
import 'user_messages.dart';
import 'users_providers.dart';

/// Create / edit a group — a name, what it is for, and the permissions it
/// grants. This is where "print, but do not delete archives" is written down.
///
/// A system group is opened read-only apart from its description: the server
/// refuses to rename one or to change what it grants
/// (`backend/app/api/routes/groups.py::update_group`, `:200`), so the fields
/// are shown disabled instead of accepting input that would come back a 400.
class GroupFormScreen extends ConsumerStatefulWidget {
  const GroupFormScreen({super.key, this.existing});

  final GroupSummary? existing;

  bool get isEdit => existing != null;

  @override
  ConsumerState<GroupFormScreen> createState() => _GroupFormScreenState();
}

class _GroupFormScreenState extends ConsumerState<GroupFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _description;

  /// Everything the group grants — including permissions in categories the
  /// editor keeps folded away. `PATCH` replaces the whole set, so what is not
  /// on screen still has to be in here or saving would revoke it.
  late Set<String> _permissions;

  bool _showAdvanced = false;
  bool _saving = false;

  /// The filament setting as the group has it, or as it will be created with.
  late GroupFilamentAccess _filaments =
      widget.existing?.filamentAccess ?? const GroupFilamentAccess();

  /// The one group the server never limits.
  bool get _administrators =>
      _locked && widget.existing?.name == 'Administrators';

  bool get _locked => widget.existing?.isSystem ?? false;

  @override
  void initState() {
    super.initState();
    final g = widget.existing;
    _name = TextEditingController(text: g?.name ?? '');
    _description = TextEditingController(text: g?.description ?? '');
    _permissions = {...?g?.permissions};
  }

  @override
  void dispose() {
    _name.dispose();
    _description.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final t = DashTokens.of(context);
    final catalog = ref.watch(permissionCatalogProvider);
    final fieldStyle = t.bodyStrong;

    return DashBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: dashAppBar(
          context,
          title: widget.isEdit ? l10n.groupsEditTitle : l10n.groupsCreateTitle,
          actions: [
            dashSaveAction(
              id: 'group_form.save',
              label: l10n.usersSave,
              busy: _saving,
              onPressed: _submit,
            ),
          ],
        ),
        body: AbsorbPointer(
          absorbing: _saving,
          child: Form(
            key: _formKey,
            child: ListView(
              padding: screenListPadding(context),
              children: [
                if (_locked) ...[
                  _LockedNotice(text: l10n.groupsSystemFormNote),
                  const SizedBox(height: DashSpace.md),
                ],
                TextFormField(
                  controller: _name,
                  style: fieldStyle,
                  enabled: !_locked,
                  decoration: dashFieldDecoration(
                    t,
                    labelText: l10n.groupsFieldName,
                  ),
                  textInputAction: TextInputAction.next,
                  validator: (v) => (v == null || v.trim().isEmpty)
                      ? l10n.usersFieldRequired
                      : null,
                ).tagged('group_form.name'),
                const SizedBox(height: DashSpace.md),
                TextFormField(
                  controller: _description,
                  style: fieldStyle,
                  decoration: dashFieldDecoration(
                    t,
                    labelText: l10n.groupsFieldDescription,
                  ),
                  maxLines: 2,
                ).tagged('group_form.description'),
                if (ref.watch(groupFilamentRulesProvider).orFalse) ...[
                  const SizedBox(height: DashSpace.md),
                  _filamentRow(l10n, t),
                ],
                const SizedBox(height: DashSpace.xl),
                dashAsync(
                  context,
                  catalog,
                  onRetry: () => ref.invalidate(permissionCatalogProvider),
                  errorIcon: null,
                  skipLoadingOnReload: false,
                  skipLoadingOnRefresh: false,
                  data: _permissionEditor,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// The way into the filament setting, with what it currently says.
  Widget _filamentRow(AppLocalizations l10n, DashTokens t) => Material(
    color: t.groupCard,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(DashRadius.lg),
      side: BorderSide(color: t.groupCardBorder),
    ),
    child: ListTile(
      title: Text(l10n.groupFilamentsTitle, style: t.bodyStrong),
      subtitle: Text(
        _administrators
            ? l10n.groupFilamentsAdmins
            : groupFilamentsSummary(l10n, _filaments),
        style: t.labelSoft,
      ),
      trailing: _administrators ? null : const Icon(Icons.chevron_right),
      onTap: _administrators ? null : _openFilaments,
    ),
  ).tagged('group_form.filaments');

  Future<void> _openFilaments() async {
    final next = await Navigator.of(context).push(
      MaterialPageRoute<GroupFilamentAccess>(
        builder: (_) => GroupFilamentAccessScreen(
          initial: _filaments,
          groupId: widget.existing?.id,
        ),
      ),
    );
    if (next != null && mounted) setState(() => _filaments = next);
  }

  Widget _permissionEditor(PermissionCatalog catalog) {
    final l10n = AppLocalizations.of(context);
    final t = DashTokens.of(context);
    final advanced = catalog.advanced;
    // Permissions this group holds inside the folded-away categories. Worth
    // stating: they are what saving would silently carry along, and someone
    // auditing a group needs to know they exist.
    final advancedSelected = advanced
        .expand((c) => c.permissions)
        .where((p) => _permissions.contains(p.value))
        .length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(child: SectionLabel(l10n.groupsPermissionsHeader)),
            Text(
              l10n.groupsPermissionsSelected(_permissions.length),
              style: t.monoLabel,
            ),
          ],
        ),
        const SizedBox(height: DashSpace.sm),
        for (final category in catalog.everyday)
          _CategoryTile(
            category: category,
            selected: _permissions,
            enabled: !_locked,
            onToggle: _toggle,
            onToggleAll: _toggleCategory,
          ),
        if (advanced.isNotEmpty) ...[
          const SizedBox(height: DashSpace.sm),
          logTag(
            'group_form.advanced',
            InkWell(
              borderRadius: BorderRadius.circular(DashRadius.lg),
              onTap: () => setState(() => _showAdvanced = !_showAdvanced),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: DashSpace.xs,
                  vertical: DashSpace.md,
                ),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    minHeight: kMinInteractiveDimension - 2 * DashSpace.md,
                  ),
                  child: Row(
                    children: [
                      Icon(
                        _showAdvanced ? Icons.expand_less : Icons.expand_more,
                        size: DashIcon.md,
                        color: t.textSecondary,
                      ),
                      const SizedBox(width: DashSpace.sm),
                      Expanded(
                        child: Text(
                          l10n.groupsAdvancedPermissions,
                          style: t.bodyBoldPrimary,
                        ),
                      ),
                      if (advancedSelected > 0)
                        DashPill(
                          label: '$advancedSelected',
                          accent: t.accentOrange,
                          accentInk: t.accentOrangeInk,
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(
              left: DashSpace.xs,
              bottom: DashSpace.sm,
            ),
            child: Text(l10n.groupsAdvancedHint, style: t.microSoft),
          ),
          if (_showAdvanced)
            for (final category in advanced)
              _CategoryTile(
                category: category,
                selected: _permissions,
                enabled: !_locked,
                onToggle: _toggle,
                onToggleAll: _toggleCategory,
              ),
        ],
      ],
    );
  }

  void _toggle(String permission, bool on) => setState(() {
    on ? _permissions.add(permission) : _permissions.remove(permission);
  });

  void _toggleCategory(PermissionCategory category, bool on) => setState(() {
    for (final p in category.permissions) {
      on ? _permissions.add(p.value) : _permissions.remove(p.value);
    }
  });

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final l10n = AppLocalizations.of(context);
    final (:providers, :messenger) = detachFrom(context);
    final repo = ref.read(groupsRepositoryProvider);
    final existing = widget.existing;
    final filaments = ref.read(groupFilamentRulesProvider).orFalse
        ? _filaments
        : null;
    setState(() => _saving = true);
    try {
      final name = _name.text.trim();
      final description = _description.text.trim();
      final permissions = _permissions.toList()..sort();

      final result = await runAction(() async {
        if (existing == null) {
          await repo.create(
            GroupCreateInput(
              name: name,
              description: description.isEmpty ? null : description,
              permissions: permissions,
              filamentAccess: filaments,
            ),
          );
          return;
        }
        final body = GroupUpdateInput(
          name: _locked || name == existing.name ? null : name,
          description: description == (existing.description ?? '')
              ? null
              : description,
          // Sending the set of a system group is refused outright, and it cannot
          // have changed anyway — the editor was disabled.
          permissions: _locked || _samePermissions(existing.permissions)
              ? null
              : permissions,
        );
        if (body.isEmpty) return;
        await repo.update(existing.id, body);
      }, logId: 'group_form.save');

      providers.invalidate(groupsListProvider);
      if (existing != null) {
        providers.invalidate(groupDetailProvider(existing.id));
      }
      // What a group grants is where a member's permissions come from — your own
      // included.
      if (result.isOk) {
        await providers.read(currentUserProvider.notifier).refresh();
      }
      providers.invalidate(usersListProvider);
      if (mounted) setState(() => _saving = false);

      if (messenger.mounted) {
        messenger.snack(userWriteText(l10n, result, l10n.groupsSaved));
      }
      if (mounted && result.isOk) closeOwnRoute(context);
    } catch (_) {
      if (mounted) setState(() => _saving = false);
      rethrow;
    }
  }

  bool _samePermissions(List<String> current) {
    if (current.length != _permissions.length) return false;
    return _permissions.containsAll(current);
  }
}

/// One category: a header that selects or clears the lot, and a row per
/// permission. Collapsed by default — sixty checkboxes at once is not a phone
/// screen.
class _CategoryTile extends StatelessWidget {
  const _CategoryTile({
    required this.category,
    required this.selected,
    required this.enabled,
    required this.onToggle,
    required this.onToggleAll,
  });

  final PermissionCategory category;
  final Set<String> selected;
  final bool enabled;
  final void Function(String permission, bool selected) onToggle;
  final void Function(PermissionCategory category, bool selected) onToggleAll;

  @override
  Widget build(BuildContext context) {
    final t = DashTokens.of(context);
    final count = category.permissions
        .where((p) => selected.contains(p.value))
        .length;
    final all = count == category.permissions.length;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: DashSpace.xs),
      // Material, not a decorated box: the tile's ripple paints on the nearest
      // Material ancestor, and a coloured box in between would hide it.
      child: Material(
        color: t.subCard,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(DashRadius.lg),
          side: BorderSide(
            color: count > 0
                ? t.accentGreen.withValues(alpha: DashAlpha.soft)
                : t.subCardBorder,
          ),
        ),
        child: Theme(
          // The stock divider on an ExpansionTile fights the card border.
          data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
          child: ExpansionTile(
            tilePadding: const EdgeInsets.symmetric(horizontal: DashSpace.md),
            childrenPadding: const EdgeInsets.fromLTRB(
              DashSpace.sm,
              0,
              DashSpace.sm,
              DashSpace.sm,
            ),
            title: Row(
              children: [
                Expanded(child: Text(category.name, style: t.titleSm)),
                Text(
                  '$count/${category.permissions.length}',
                  style: t.monoLabel.copyWith(
                    color: count > 0 ? t.accentGreenInk : t.textTertiary,
                  ),
                ),
                Semantics(
                  label: category.name,
                  child: Checkbox(
                    value: all,
                    // Neither fully on nor fully off: the header still selects
                    // everything, and shows that some of it already is.
                    tristate: false,
                    onChanged: enabled
                        ? (v) => onToggleAll(category, v ?? false)
                        : null,
                  ),
                ).tagged('group_form.category_all'),
              ],
            ),
            children: [
              for (final p in category.permissions)
                CheckboxListTile(
                  value: selected.contains(p.value),
                  onChanged: enabled
                      ? (v) => onToggle(p.value, v ?? false)
                      : null,
                  controlAffinity: ListTileControlAffinity.leading,
                  dense: true,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: DashSpace.xs,
                  ),
                  title: Text(p.label, style: t.body),
                  subtitle: p.value == Permissions.cameraViewOwn
                      ? Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(p.value, style: t.monoMicro),
                            Text(
                              AppLocalizations.of(
                                context,
                              ).groupCameraViewOwnHint,
                              style: t.microSoft,
                            ),
                          ],
                        )
                      : Text(p.value, style: t.monoMicro),
                ).tagged('group_form.permission'),
            ],
          ).tagged('group_form.category'),
        ),
      ),
    );
  }
}

class _LockedNotice extends StatelessWidget {
  const _LockedNotice({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final t = DashTokens.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: DashSpace.md,
        vertical: DashSpace.md,
      ),
      decoration: t.tintBox(t.accentOrange),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.lock_outline, size: DashIcon.md, color: t.accentOrangeInk),
          const SizedBox(width: DashSpace.md),
          Expanded(
            child: Text(text, style: t.label.copyWith(color: t.textPrimary)),
          ),
        ],
      ),
    );
  }
}

/// Imperative entry: create a group.
Future<void> openGroupCreate(BuildContext context) => Navigator.of(
  context,
).push(MaterialPageRoute<void>(builder: (_) => const GroupFormScreen()));

/// Imperative entry: edit [group].
Future<void> openGroupEdit(BuildContext context, GroupSummary group) =>
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => GroupFormScreen(existing: group)),
    );
