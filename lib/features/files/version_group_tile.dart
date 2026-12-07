import 'package:app_diagnostics/app_diagnostics.dart';
import 'package:app_util/app_util.dart';
import 'package:collection/collection.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/format/duration_format.dart';
import '../../core/models/library_file.dart';
import '../../core/theme/dash_theme.dart';
import '../../l10n/app_localizations.dart';
import '../stats/stats_common.dart' show fmtGrams;
import 'file_manager_providers.dart';
import 'library_thumbnail.dart';
import 'tag_sheets.dart';

/// The colours of a listing's card, ticked or not.
({Color fill, Color border}) fileCardColors(DashTokens t, bool selected) => (
  fill: selected ? t.accentGreen.withValues(alpha: DashAlpha.faint) : t.subCard,
  border: selected
      ? t.accentGreen.withValues(alpha: DashAlpha.outline)
      : t.subCardBorder,
);

/// The versions of one file, sliced for different printers, as one card that
/// opens in place (#3628). Content follows the web's `VariantGroupListRow`.
class VersionGroupTile extends StatelessWidget {
  const VersionGroupTile({
    super.key,
    required this.row,
    required this.selected,
    required this.selectionMode,
    required this.open,
    required this.onTap,
    required this.onLongPress,
    required this.onToggleOpen,
    required this.onVersionTap,
    required this.onVersionLongPress,
    this.folderLabel,
  });

  final LibraryRow row;
  final Set<int> selected;
  final bool selectionMode;
  final bool open;
  final VoidCallback onTap;
  final VoidCallback onLongPress;
  final VoidCallback onToggleOpen;
  final ValueChanged<LibraryFile> onVersionTap;
  final ValueChanged<LibraryFile> onVersionLongPress;

  /// Folder label, shown in global search results.
  final String? folderLabel;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final t = DashTokens.of(context);
    final here = row.members.where((f) => !f.variantElsewhere);
    final ticked = here.where((f) => selected.contains(f.id)).length;
    final colors = fileCardColors(t, ticked > 0);
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        DashSpace.gutter,
        0,
        DashSpace.gutter,
        DashSpace.sm,
      ),
      child: Material(
        color: colors.fill,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(DashRadius.xl),
          side: BorderSide(color: colors.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            logTag(
              'files.version_group',
              InkWell(
                onTap: onTap,
                onLongPress: onLongPress,
                child: _header(context, ticked, here.length),
              ),
            ),
            const Divider(height: 1),
            logTag(
              'files.version_group_toggle',
              Semantics(
                expanded: open,
                child: InkWell(
                  onTap: onToggleOpen,
                  child: _line(
                    Row(
                      children: [
                        Icon(
                          Icons.alt_route,
                          size: DashIcon.sm,
                          color: t.accentGreenInk,
                        ),
                        const SizedBox(width: DashSpace.sm),
                        Expanded(
                          child: Text(
                            l10n.fmVariantsMemberCount(row.members.length),
                            style: t.titleSm.copyWith(color: t.accentGreenInk),
                          ),
                        ),
                        Icon(
                          open ? Icons.expand_less : Icons.expand_more,
                          color: t.textSecondary,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            if (open)
              for (final file in row.members) ...[
                const Divider(height: 1),
                _version(context, file),
              ],
          ],
        ),
      ),
    );
  }

  /// A row of the card that is a tap target of its own.
  Widget _line(Widget child) => ConstrainedBox(
    constraints: const BoxConstraints(minHeight: DashSize.d48),
    child: Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: DashSpace.md,
        vertical: DashSpace.sm,
      ),
      child: child,
    ),
  );

  Widget _header(BuildContext context, int ticked, int tickable) {
    final l10n = AppLocalizations.of(context);
    final t = DashTokens.of(context);
    final types = {for (final f in row.members) f.fileType.toUpperCase()};
    final owners = {for (final f in row.members) ?f.createdByUsername};
    final tags = {
      for (final f in row.members)
        for (final tag in f.tags) tag.id: tag.name,
    }.values;
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: DashSpace.md,
        vertical: DashSpace.sm,
      ),
      child: Row(
        children: [
          selectionMode
              ? SizedBox(
                  width: DashSize.d56,
                  height: DashSize.d56,
                  child: Icon(
                    ticked == 0
                        ? Icons.circle_outlined
                        : ticked == tickable
                        ? Icons.check_circle
                        : Icons.remove_circle,
                    color: ticked == 0 ? t.textTertiary : t.accentGreenInk,
                  ),
                )
              : ClipRRect(
                  borderRadius: BorderRadius.circular(DashRadius.lg),
                  child: LibraryThumbnail(
                    fileId: row.lead.id,
                    hasThumbnail: row.lead.thumbnailPath != null,
                    size: DashSize.d56,
                  ),
                ),
          const SizedBox(width: DashSpace.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  row.name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: t.titleSm,
                ),
                const SizedBox(height: DashSpace.xs),
                Text(
                  [
                    ?folderLabel,
                    types.length == 1 ? types.single : l10n.fmVersionsMixed,
                    formatBytes(row.members.map((f) => f.fileSize).sum),
                    if (owners.length == 1) owners.single,
                  ].join(' · '),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: t.monoLabel,
                ),
                if (tags.isNotEmpty) ...[
                  const SizedBox(height: DashSpace.xs),
                  Row(
                    children: [
                      for (final tag in tags.take(3)) ...[
                        Flexible(child: TagChip(tag)),
                        const SizedBox(width: DashSpace.xs),
                      ],
                      if (tags.length > 3) TagChip('+${tags.length - 3}'),
                    ],
                  ),
                ],
              ],
            ),
          ),
          if (!selectionMode)
            Icon(Icons.more_vert, size: DashIcon.md, color: t.textSecondary),
        ],
      ),
    );
  }

  Widget _version(BuildContext context, LibraryFile file) {
    final l10n = AppLocalizations.of(context);
    final t = DashTokens.of(context);
    // A version kept elsewhere is not part of this folder's selection.
    final locked = selectionMode && file.variantElsewhere;
    final ticked = selected.contains(file.id);
    final facts = [
      if ((file.printTimeSeconds ?? 0) > 0)
        formatSeconds(l10n, file.printTimeSeconds!),
      if ((file.filamentUsedGrams ?? 0) > 0) fmtGrams(file.filamentUsedGrams!),
    ].join(' · ');
    final where = !file.variantElsewhere
        ? null
        : file.folderId == null
        ? l10n.fmVersionsInRoot
        : file.folderName == null
        ? l10n.fmVersionsElsewhere
        : l10n.fmVersionsInFolder(file.folderName!);
    return logTag(
      'files.version',
      InkWell(
        onTap: locked ? null : () => onVersionTap(file),
        onLongPress: file.variantElsewhere
            ? null
            : () => onVersionLongPress(file),
        child: _line(
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Wrap(
                      spacing: DashSpace.sm,
                      runSpacing: DashSpace.xs,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(file.slicedForModel ?? '—', style: t.titleSm),
                        if (facts.isNotEmpty) Text(facts, style: t.monoLabel),
                      ],
                    ),
                    Text(
                      file.displayName,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: t.label,
                    ),
                    if (where != null)
                      Text(where, style: t.label.copyWith(color: t.warningInk)),
                  ],
                ),
              ),
              if (!selectionMode)
                Icon(Icons.more_vert, size: DashIcon.md, color: t.textSecondary)
              else if (!file.variantElsewhere)
                Icon(
                  ticked ? Icons.check_circle : Icons.circle_outlined,
                  color: ticked ? t.accentGreenInk : t.textTertiary,
                ),
            ],
          ),
        ),
      ),
    );
  }
}
