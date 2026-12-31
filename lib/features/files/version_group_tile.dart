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

/// The square a card starts with: [file]'s thumbnail, or while selecting
/// ([ticked] is not null) how many of its [tickable] files are picked.
class FileCardLead extends StatelessWidget {
  const FileCardLead(this.file, {super.key, this.ticked, this.tickable = 1});

  final LibraryFile file;
  final int? ticked;
  final int tickable;

  @override
  Widget build(BuildContext context) {
    final picked = ticked;
    if (picked == null) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(DashRadius.lg),
        child: LibraryThumbnail(
          fileId: file.id,
          hasThumbnail: file.thumbnailPath != null,
          size: DashSize.d56,
        ),
      );
    }
    final t = DashTokens.of(context);
    return SizedBox(
      width: DashSize.d56,
      height: DashSize.d56,
      child: Icon(
        picked == 0
            ? Icons.circle_outlined
            : picked == tickable
            ? Icons.check_circle
            : Icons.remove_circle,
        color: picked == 0 ? t.textTertiary : t.accentGreenInk,
      ),
    );
  }
}

/// [textWidth] with everything `Text` adds to [style] by itself; without it the
/// width measured is not the width drawn.
double drawnWidth(BuildContext context, String text, [TextStyle? style]) {
  final own = DefaultTextStyle.of(context).style.merge(style);
  return textWidth(
    context,
    text,
    own.copyWith(
      fontWeight: MediaQuery.boldTextOf(context) ? FontWeight.bold : null,
      letterSpacing: MediaQuery.maybeLetterSpacingOverrideOf(context),
      wordSpacing: MediaQuery.maybeWordSpacingOverrideOf(context),
      locale: own.locale ?? Localizations.maybeLocaleOf(context),
    ),
  );
}

/// A card's name over its line of facts.
class FileCardTitle extends StatelessWidget {
  const FileCardTitle(
    this.name, {
    required this.facts,
    this.factsIfNoCost,
    super.key,
  });

  final String name;
  final List<String> facts;

  /// Shown instead of [facts] as long as it cuts off nothing they would show.
  final List<String>? factsIfNoCost;

  @override
  Widget build(BuildContext context) {
    final t = DashTokens.of(context);
    Widget line(List<String> facts) => Text(
      facts.join(' · '),
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: t.monoLabel,
    );
    double widthOf(List<String> facts) =>
        drawnWidth(context, facts.join(' · '), t.monoLabel);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          name,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: t.titleSm,
        ),
        const SizedBox(height: DashSpace.xs),
        if (factsIfNoCost case final other?)
          LayoutBuilder(
            builder: (context, box) {
              final width = widthOf(other);
              return line(
                width <= box.maxWidth || width <= widthOf(facts)
                    ? other
                    : facts,
              );
            },
          )
        else
          line(facts),
      ],
    );
  }
}

/// A card's tags, capped so a file tagged a dozen times keeps the card's height;
/// the full set is in its action sheet.
class FileTagRow extends StatelessWidget {
  const FileTagRow(this.names, {super.key});

  final Iterable<String> names;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      for (final name in names.take(3)) ...[
        Flexible(child: TagChip(name)),
        const SizedBox(width: DashSpace.xs),
      ],
      if (names.length > 3) TagChip('+${names.length - 3}'),
    ],
  );
}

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
          FileCardLead(
            row.lead,
            ticked: selectionMode ? ticked : null,
            tickable: tickable,
          ),
          const SizedBox(width: DashSpace.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                FileCardTitle(
                  row.name,
                  facts: [
                    ?folderLabel,
                    types.length == 1 ? types.single : l10n.fmVersionsMixed,
                    formatBytes(row.members.map((f) => f.fileSize).sum),
                    if (owners.length == 1) owners.single,
                  ],
                ),
                if (tags.isNotEmpty) ...[
                  const SizedBox(height: DashSpace.xs),
                  FileTagRow(tags),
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
