part of 'inventory_screen.dart';

/// The line above the shelf: how many spools the filters let through, and how
/// much filament has been consumed since the counters were last reset.
///
/// The two numbers count different things on purpose. [visibleCount] is what
/// the user is looking at, filters and search included; [consumed] comes from
/// [inventoryConsumedTotalProvider] and covers the whole shelf, archived spools
/// included.
class _ListHeader extends StatelessWidget {
  const _ListHeader({required this.visibleCount, required this.consumed});

  final int visibleCount;
  final double consumed;

  @override
  Widget build(BuildContext context) {
    final t = DashTokens.of(context);
    final l10n = AppLocalizations.of(context);
    final counts = Wrap(
      spacing: DashSpace.md,
      runSpacing: DashSpace.xs,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        DashRollingText(
          l10n.inventorySpoolCount(visibleCount),
          style: t.monoLabel,
          maxLines: null,
        ),
        if (consumed > 0)
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.trending_down,
                size: DashIcon.xs,
                color: t.textTertiary,
              ),
              const SizedBox(width: DashSpace.xs),
              Flexible(
                child: DashRollingText(
                  l10n.inventoryTotalConsumed(fmtGrams(consumed)),
                  style: t.monoLabel,
                  maxLines: null,
                ),
              ),
            ],
          ),
      ],
    );
    final stock = TextButton(
      onPressed: () => context.push('/inventory/stock'),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(child: Text(l10n.inventoryStockByColour)),
          const Icon(Icons.chevron_right, size: DashIcon.sm),
        ],
      ),
    ).tagged('inventory.stock_by_colour');
    return Padding(
      padding: const EdgeInsetsDirectional.only(
        start: DashSpace.gutter,
        end: DashSpace.sm,
        bottom: DashSpace.xs,
      ),
      // The button goes under the counts where the two do not fit one line.
      child: SizedBox(
        width: double.infinity,
        child: Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: DashSpace.sm,
          runSpacing: DashSpace.xs,
          children: [counts, stock],
        ),
      ),
    );
  }
}

/// Several identical spools as one row: how many and what they hold together,
/// with each spool a line below once it is open.
class _SpoolGroupTile extends ConsumerWidget {
  const _SpoolGroupTile({
    required this.spools,
    required this.expanded,
    required this.selected,
    required this.selectionMode,
    required this.onToggleExpanded,
    required this.onSelectGroup,
    required this.onSelectSpool,
  });

  final List<Spool> spools;
  final bool expanded;

  /// The ids picked on the whole screen, this group's or not.
  final Set<int> selected;
  final bool selectionMode;
  final VoidCallback onToggleExpanded;
  final VoidCallback onSelectGroup;
  final ValueChanged<int> onSelectSpool;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = DashTokens.of(context);
    final l10n = AppLocalizations.of(context);
    final material = MaterialLocalizations.of(context);
    final first = spools.first;
    final picked = spools.where((s) => selected.contains(s.id)).length;
    final allPicked = picked == spools.length;
    final colour = spoolColorName(
      first,
      ref.watchColorNames(),
      clear: l10n.colorFamilyClear,
    );

    final tag = _MaterialTag(label: first.material, tokens: t);
    final name = Text(
      first.displayName,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: t.titleSm.copyWith(
        color: first.isArchived ? t.textTertiary : t.textPrimary,
      ),
    );

    // Not `logTag`: it has no way to say "partly checked".
    final header = Semantics(
      identifier: 'inventory.spool_group',
      checked: selectionMode ? allPicked : null,
      mixed: selectionMode ? picked > 0 && !allPicked : null,
      // While picking, a tap on the row does not open it.
      expanded: selectionMode ? null : expanded,
      child: InkWell(
        onTap: selectionMode ? onSelectGroup : onToggleExpanded,
        onLongPress: onSelectGroup,
        child: Padding(
          padding: const EdgeInsetsDirectional.only(
            start: DashSpace.lg,
            top: DashSpace.lg,
            bottom: DashSpace.lg,
            end: DashSpace.xs,
          ),
          child: Row(
            children: [
              if (selectionMode) ...[
                _PickBox(picked: allPicked, partly: picked > 0),
                const SizedBox(width: DashSpace.md),
              ],
              Opacity(
                opacity: first.isArchived ? 0.5 : 1,
                child: _StackedSwatch(rgba: first.rgba),
              ),
              const SizedBox(width: DashSpace.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Not a `Row`: the chevron and the checkbox leave a long
                    // material and a name no room beside each other.
                    Wrap(
                      spacing: DashSpace.sm,
                      runSpacing: DashSpace.xs,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [tag, name],
                    ),
                    const SizedBox(height: DashSpace.sm),
                    SizedBox(
                      width: double.infinity,
                      child: Wrap(
                        alignment: WrapAlignment.spaceBetween,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: DashSpace.sm,
                        runSpacing: DashSpace.xs,
                        children: [
                          Text(
                            [
                              l10n.inventorySpoolCount(spools.length),
                              ?colour,
                            ].join(' · '),
                            style: t.monoLabel,
                          ),
                          Text(
                            fmtGrams(remainingOf(spools)),
                            style: t.monoTitle,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                icon: Icon(expanded ? Icons.expand_less : Icons.expand_more),
                color: t.textSecondary,
                tooltip: expanded
                    ? material.expandedIconTapHint
                    : material.collapsedIconTapHint,
                onPressed: onToggleExpanded,
              ).tagged('inventory.group_expand', expanded: expanded),
            ],
          ),
        ),
      ),
    );

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        DashSpace.gutter,
        0,
        DashSpace.gutter,
        DashSpace.md,
      ),
      child: AnimatedContainer(
        duration: DashMotion.of(context, DashMotion.tint),
        curve: DashMotion.curve,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: allPicked
              ? t.accentGreen.withValues(alpha: DashAlpha.faint)
              : t.subCard,
          borderRadius: BorderRadius.circular(DashRadius.xl),
          border: Border.all(
            color: allPicked
                ? t.accentGreen.withValues(alpha: DashAlpha.strong)
                : t.subCardBorder,
          ),
        ),
        child: Material(
          color: Colors.transparent,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              header,
              DashSectionReveal(
                child: expanded
                    ? Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          for (final spool in spools)
                            _GroupedSpoolRow(
                              spool: spool,
                              picked: selectionMode
                                  ? selected.contains(spool.id)
                                  : null,
                              onSelect: () => onSelectSpool(spool.id),
                            ),
                        ],
                      )
                    : null,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// One spool of an open group: only what tells it from the others.
class _GroupedSpoolRow extends StatelessWidget {
  const _GroupedSpoolRow({
    required this.spool,
    required this.picked,
    required this.onSelect,
  });

  final Spool spool;

  /// Null outside multi-select mode.
  final bool? picked;
  final VoidCallback onSelect;

  @override
  Widget build(BuildContext context) {
    final t = DashTokens.of(context);
    final id = Text('#${spool.id}', style: t.monoValue);
    final weight = Text(fmtGrams(spool.remainingWeight), style: t.monoValue);
    final place = switch (spool.storageLocation) {
      final location? => Text(location, style: t.bodyPlain),
      null => null,
    };
    return logTag(
      'inventory.grouped_spool',
      InkWell(
        onTap: picked != null
            ? onSelect
            : () => dashSurfaceSheet<void>(
                context,
                builder: (_) => _SpoolDetailSheet(spool: spool),
              ),
        onLongPress: onSelect,
        child: Container(
          constraints: const BoxConstraints(
            minHeight: kMinInteractiveDimension,
          ),
          padding: const EdgeInsets.symmetric(
            horizontal: DashSpace.lg,
            vertical: DashSpace.sm,
          ),
          decoration: BoxDecoration(
            border: Border(top: BorderSide(color: t.hairline)),
          ),
          child: Row(
            children: [
              if (picked case final picked?) ...[
                _PickBox(picked: picked),
                const SizedBox(width: DashSpace.md),
              ],
              if (dashLargeText(context))
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: DashSpace.md,
                        runSpacing: DashSpace.xs,
                        children: [id, weight],
                      ),
                      ?place,
                    ],
                  ),
                )
              else ...[
                id,
                const SizedBox(width: DashSpace.md),
                Expanded(child: place ?? const SizedBox.shrink()),
                const SizedBox(width: DashSpace.md),
                weight,
              ],
            ],
          ),
        ),
      ),
      selected: picked,
    );
  }
}

/// The checkbox of a row in multi-select mode. The row is the control, so this
/// only draws its state.
class _PickBox extends StatelessWidget {
  const _PickBox({required this.picked, this.partly = false});

  final bool picked;

  /// Some of a group, where [picked] is all of it.
  final bool partly;

  @override
  Widget build(BuildContext context) {
    final t = DashTokens.of(context);
    return Icon(
      picked
          ? Icons.check_box
          : partly
          ? Icons.indeterminate_check_box
          : Icons.check_box_outline_blank,
      size: DashIcon.md,
      color: picked || partly ? t.accentGreenInk : t.textTertiary,
    );
  }
}

/// A swatch with a second one behind it: more than one spool of this colour.
class _StackedSwatch extends StatelessWidget {
  const _StackedSwatch({required this.rgba});

  final String? rgba;

  @override
  Widget build(BuildContext context) {
    Widget swatch() =>
        SpoolSwatch(rgba: rgba, size: DashSize.d40, radius: DashRadius.md);
    return SizedBox.square(
      dimension: DashSize.d48,
      child: Stack(
        children: [
          Align(
            alignment: AlignmentDirectional.topEnd,
            child: Opacity(opacity: 0.5, child: swatch()),
          ),
          Align(alignment: AlignmentDirectional.bottomStart, child: swatch()),
        ],
      ),
    );
  }
}

class _SpoolTile extends ConsumerWidget {
  const _SpoolTile({
    required this.spool,
    this.assignment,
    this.selected = false,
    this.selectionMode = false,
    this.onTap,
    this.onLongPress,
  });

  final Spool spool;
  final SpoolAssignment? assignment;

  /// Whether this spool is picked in multi-select mode.
  final bool selected;

  /// Whether the screen is in multi-select mode at all — drives the checkbox
  /// slot, which stays visible (unchecked) on unselected rows so the whole
  /// list reads as selectable.
  final bool selectionMode;

  final VoidCallback? onTap;
  final VoidCallback? onLongPress;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = DashTokens.of(context);
    final l10n = AppLocalizations.of(context);
    final frac = spool.remainingFraction;
    final low =
        spool.isLowStock(ref.watch(lowStockThresholdProvider)) &&
        !spool.isArchived;
    final fillColor = low ? t.danger : t.accentGreen;

    // An icon stays with its text, and no part sets `maxLines`: one wider than
    // the whole line breaks inside itself rather than being cut.
    //
    // [rolls] is for the weight, which changes under the screen as a print
    // uses it: only the digits that changed roll (`DashRollingText`).
    Widget part(String text, [IconData? icon, bool rolls = false]) => Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (icon != null) ...[
          Icon(icon, size: DashIcon.xs, color: t.textTertiary),
          const SizedBox(width: DashSpace.xs),
        ],
        Flexible(
          child: rolls
              ? DashRollingText(text, style: t.monoLabel, maxLines: null)
              : Text(text, style: t.monoLabel),
        ),
      ],
    );
    // Fades and makes room for itself, in or out, together and over one tint,
    // when a spool crosses the line; a tile that is already low is drawn with it.
    // One driver for both: an `AnimatedSwitcher` would keep the outgoing badge's
    // full width until its fade ended, and a zero-length `AnimatedSize` (animations
    // off) re-dirties its own layout.
    //
    // [axis] is the way it opens: sideways in the title row, down into a line of
    // its own at large text.
    Widget lowBadge(
      Axis axis,
      EdgeInsetsGeometry padding,
    ) => TweenAnimationBuilder<double>(
      key: const ValueKey('low_badge_room'),
      tween: Tween(end: low ? 1 : 0),
      duration: DashMotion.of(context, DashMotion.tint),
      curve: DashMotion.curve,
      builder: (context, shown, _) => shown == 0
          ? const SizedBox.shrink()
          : ClipRect(
              child: Align(
                // Opens from the edge it grows away from: the start sideways,
                // the top downwards (centred, it would open from the middle).
                alignment: axis == Axis.vertical
                    ? AlignmentDirectional.topStart
                    : AlignmentDirectional.centerStart,
                widthFactor: axis == Axis.horizontal ? shown : null,
                heightFactor: axis == Axis.vertical ? shown : null,
                child: Opacity(
                  opacity: shown,
                  child: Padding(
                    padding: padding,
                    child: _LowBadge(tokens: t),
                  ),
                ),
              ),
            ),
    );
    // From the large-text scale the badge leaves the title row for a line of its
    // own under the title: beside the material tag it left the title no room, and
    // the row overflowed (14 dp at 320 dp and 2.0x, 1.3 dp at 1.33x while
    // picking). Not in the meta `Wrap`: an empty child there still takes a gap of
    // the line, and a growing one would push the weight between lines mid-fade.
    final largeText = dashLargeText(context);

    // One line while the parts fit it. They never share the width instead: the
    // weight was left reading "#1 · 6…" beside a number and a drying date.
    final metaLine = Wrap(
      spacing: DashSpace.sm,
      runSpacing: DashSpace.xs,
      children: [
        part(
          '#${spool.id} · ${l10n.inventoryRemaining(spool.remainingWeight.toStringAsFixed(0))}'
          '${spool.labelWeight > 0 ? ' / ${spool.labelWeight}g' : ''}',
          null,
          true,
        ),
        if (spool.materialNumber case final number?) part(number, Icons.tag),
        // A mark rather than a line of its own: the run's figures are in the
        // sheet.
        if (spool.lastDriedAt case final dried?)
          part(DateTimeFormats.of(context).dayNamedMonth(dried), Icons.air),
        if (assignment case final held?)
          part(
            assignmentSlotLabel(l10n, held, names: externalNamesFor(ref, held)),
            Icons.print_outlined,
          ),
      ],
    );

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        DashSpace.gutter,
        0,
        DashSpace.gutter,
        DashSpace.md,
      ),
      child: Material(
        color: Colors.transparent,
        child: logTagMaterial(
          'inventory.spool',
          spool.material,
          InkWell(
            borderRadius: BorderRadius.circular(DashRadius.xl),
            onLongPress: onLongPress,
            onTap:
                onTap ??
                () => dashSurfaceSheet<void>(
                  context,
                  builder: (_) =>
                      _SpoolDetailSheet(spool: spool, assignment: assignment),
                ),
            child: AnimatedContainer(
              // Going into stock trouble, or being picked, is a change of colour
              // that arrives over the length of a tint, not in one frame.
              duration: DashMotion.of(context, DashMotion.tint),
              curve: DashMotion.curve,
              padding: const EdgeInsets.all(DashSpace.lg),
              decoration: BoxDecoration(
                color: selected
                    ? t.accentGreen.withValues(alpha: DashAlpha.faint)
                    : low
                    ? t.danger.withValues(alpha: DashAlpha.faint)
                    : t.subCard,
                borderRadius: BorderRadius.circular(DashRadius.xl),
                border: Border.all(
                  color: selected
                      ? t.accentGreen.withValues(alpha: DashAlpha.strong)
                      : low
                      ? t.danger.withValues(alpha: DashAlpha.soft)
                      : t.subCardBorder,
                ),
              ),
              // Two nested rows so the checkbox can centre against the full row
              // height while the swatch stays top-aligned with the title: the
              // outer row centres, the inner one keeps the original `start`.
              child: Row(
                children: [
                  if (selectionMode) ...[
                    _PickBox(picked: selected),
                    const SizedBox(width: DashSpace.md),
                  ],
                  Expanded(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Opacity(
                          opacity: spool.isArchived ? 0.5 : 1,
                          child: SpoolSwatch(
                            animate: true,
                            rgba: spool.rgba,
                            size: DashSize.d48,
                            radius: DashRadius.md,
                          ),
                        ),
                        const SizedBox(width: DashSpace.md),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  _MaterialTag(
                                    label: spool.material,
                                    tokens: t,
                                  ),
                                  const SizedBox(width: DashSpace.sm),
                                  Expanded(
                                    child: Text(
                                      spool.displayName,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: t.titleSm.copyWith(
                                        color: spool.isArchived
                                            ? t.textTertiary
                                            : t.textPrimary,
                                      ),
                                    ),
                                  ),
                                  if (!largeText)
                                    lowBadge(
                                      Axis.horizontal,
                                      const EdgeInsetsDirectional.only(
                                        start: DashSpace.sm,
                                      ),
                                    ),
                                  if (spool.isArchived) ...[
                                    const SizedBox(width: DashSpace.sm),
                                    Icon(
                                      Icons.archive_outlined,
                                      size: DashIcon.sm,
                                      color: t.textTertiary,
                                    ),
                                  ],
                                ],
                              ),
                              if (largeText)
                                lowBadge(
                                  Axis.vertical,
                                  const EdgeInsets.only(top: DashSpace.xs),
                                ),
                              const SizedBox(height: DashSpace.sm),
                              // The bar glides on its own; its colour follows
                              // it over a tint when the spool crosses the line.
                              TweenAnimationBuilder<Color?>(
                                tween: ColorTween(end: fillColor),
                                duration: DashMotion.of(
                                  context,
                                  DashMotion.tint,
                                ),
                                curve: DashMotion.curve,
                                builder: (context, shown, _) => DashProgressBar(
                                  // An empty track for a spool with no label
                                  // weight, as the web draws it; a null value
                                  // would animate an indeterminate bar.
                                  value: frac ?? 0,
                                  height: DashSize.d4,
                                  radius: DashRadius.xs,
                                  color: shown,
                                ),
                              ),
                              const SizedBox(height: DashSpace.sm),
                              metaLine,
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Bordered material-code pill on a spool row (e.g. "PLA").
class _MaterialTag extends StatelessWidget {
  const _MaterialTag({required this.label, required this.tokens});

  final String label;
  final DashTokens tokens;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: DashSpace.sm,
        vertical: DashSpace.xs,
      ),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(DashRadius.sm),
        border: Border.all(
          color: tokens.textSecondary.withValues(alpha: DashAlpha.soft),
        ),
      ),
      child: Text(
        label.toUpperCase(),
        style: tokens.monoLabel.copyWith(color: tokens.textSecondary),
      ),
    );
  }
}

/// "LOW" stock badge on a spool row.
class _LowBadge extends StatelessWidget {
  const _LowBadge({required this.tokens});

  final DashTokens tokens;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: DashSpace.sm),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(DashRadius.sm),
        border: Border.all(
          color: tokens.danger.withValues(alpha: DashAlpha.scrim),
        ),
      ),
      child: Text(
        l10n.inventoryLowStock.toUpperCase(),
        style: tokens.micro.copyWith(color: tokens.dangerInk),
      ),
    );
  }
}

/// What to say once the server accepts an assignment, in the web's three
/// answers (`AssignSpoolModal.tsx`).
String spoolAssignedMessage(AppLocalizations l10n, SlotConfigOutcome outcome) =>
    switch (outcome) {
      SlotConfigOutcome.configured => l10n.inventorySpoolAssigned,
      SlotConfigOutcome.waitsForSpool => l10n.inventorySpoolAssignedWaitsSpool,
      SlotConfigOutcome.waitsForPrinter =>
        l10n.inventorySpoolAssignedWaitsPrinter,
    };

/// Label of where a spool sits. Real AMS slot → "AMS-A · 2".
/// External spool (id 254/255) is NOT an AMS unit — show extruder (left/right),
/// consistent with dashboard; mapping from [SpoolAssignment.extruder].
String assignmentSlotLabel(
  AppLocalizations l10n,
  SpoolAssignment a, {
  ExternalSlotSettings? names,
}) {
  if (!a.isExternalSpool) return a.slotLabel;
  // The name the user gave the input (#3874) is what it is called everywhere.
  final given = names?.nameOf(externalTrayId(a.trayId));
  if (given != null) return given;
  if (a.isRackExternal) return rackExternalLabel(externalTrayId(a.trayId));
  return switch (a.extruder) {
    1 => l10n.extruderLeft,
    0 => l10n.extruderRight,
    _ => l10n.externalSpool,
  };
}

/// Square spool color swatch. `rgba` is typically hex `RRGGBBAA` (like AMS colors)
/// or `#RRGGBB`; if unknown, show neutral placeholder.
class SpoolSwatch extends StatelessWidget {
  const SpoolSwatch({
    super.key,
    this.rgba,
    this.size = 36,
    this.radius = 8,
    this.animate = false,
  });

  final String? rgba;
  final double size;
  final double radius;

  /// Moves from one colour to the next instead of switching. Only for a swatch
  /// that stays with one spool (its tile, the form's preview): in a list matched
  /// by place, a filter hands the same swatch to another spool, and it would
  /// cross-fade between two unrelated colours.
  final bool animate;

  @override
  Widget build(BuildContext context) {
    final color = parseSpoolColor(rgba);
    final t = DashTokens.of(context);
    return AnimatedContainer(
      // The first colour is shown as it is.
      duration: animate
          ? DashMotion.of(context, DashMotion.tint)
          : Duration.zero,
      curve: DashMotion.curve,
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color ?? t.subCard,
        borderRadius: BorderRadius.circular(radius),
        // Stronger than a card's hairline: a black spool on the dark theme,
        // or a white one on the light theme, is otherwise just a hole.
        border: Border.all(
          color: t.textTertiary.withValues(alpha: DashAlpha.outline),
        ),
      ),
      child: color == null
          ? Icon(Icons.question_mark, size: size * 0.5, color: t.textTertiary)
          : null,
    );
  }
}

/// Normalizes color hex to server format: `RRGGBBAA` (8 chars, no `#`).
/// Accepts input with `#`, 6-digit (adds `FF` alpha), and 8-digit.
/// Returns null for empty/invalid — skip field to avoid 422
/// (`SpoolCreate.rgba` pattern is `^[0-9A-Fa-f]{8}$`).
String? normalizeRgba(String? raw) {
  if (raw == null) return null;
  var h = raw.trim();
  if (h.startsWith('#')) h = h.substring(1);
  if (h.isEmpty) return null;
  if (RegExp(r'^[0-9A-Fa-f]{6}$').hasMatch(h)) return '${h.toUpperCase()}FF';
  if (RegExp(r'^[0-9A-Fa-f]{8}$').hasMatch(h)) return h.toUpperCase();
  return null;
}

/// Parses spool color from `RRGGBBAA` / `RRGGBB` (optional `#`).
Color? parseSpoolColor(String? raw) {
  if (raw == null) return null;
  var hex = raw.trim();
  if (hex.startsWith('#')) hex = hex.substring(1);
  if (hex.length == 8) {
    final rgb = int.tryParse(hex.substring(0, 6), radix: 16);
    final a = int.tryParse(hex.substring(6, 8), radix: 16);
    if (rgb == null || a == null) return null;
    return Color((a << 24) | rgb);
  }
  if (hex.length == 6) {
    final rgb = int.tryParse(hex, radix: 16);
    if (rgb == null) return null;
    return Color(0xFF000000 | rgb);
  }
  return null;
}

class _SpoolDetailSheet extends ConsumerWidget {
  const _SpoolDetailSheet({required this.spool, this.assignment});

  final Spool spool;
  final SpoolAssignment? assignment;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = DashTokens.of(context);
    final l10n = AppLocalizations.of(context);
    final usage = ref.watch(spoolUsageProvider(spool.id));
    final climate = climateOfSpool(
      ref.watch(locationClimateProvider).value ?? const {},
      spool,
    );

    return logTag(
      'sheet.spool_detail',
      DraggableSheetSurface(
        builder: (context, controller) => ListView(
          controller: controller,
          padding: const EdgeInsets.fromLTRB(
            DashSpace.gutter,
            0,
            DashSpace.gutter,
            DashSpace.xl,
          ),
          children: [
            Row(
              children: [
                SpoolSwatch(
                  rgba: spool.rgba,
                  size: DashSize.d56,
                  radius: DashRadius.lg,
                ),
                const SizedBox(width: DashSpace.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.baseline,
                        textBaseline: TextBaseline.alphabetic,
                        children: [
                          Expanded(
                            child: Text(
                              spool.displayName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: t.display,
                            ),
                          ),
                          const SizedBox(width: DashSpace.sm),
                          Text(
                            '#${spool.id}',
                            style: t.monoHeadline.copyWith(
                              color: t.accentGreenInk,
                            ),
                          ),
                        ],
                      ),
                      if (spool.colorName != null)
                        Text(spool.colorName!, style: t.bodyPlain),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: DashSpace.lg),

            _SpoolActions(spool: spool, assignment: assignment),
            const SizedBox(height: DashSpace.lg),

            DashProgressBar(
              value: spool.remainingFraction ?? 0,
              height: DashSize.d8,
              // The tile and this sheet say the same thing: an archived
              // spool is not stock, so it is never marked low.
              color:
                  !spool.isArchived &&
                      spool.isLowStock(ref.watch(lowStockThresholdProvider))
                  ? t.danger
                  : null,
            ),
            // No weight line without a label weight: "0 g of 0 g" says nothing.
            if (spool.remainingFraction != null) ...[
              const SizedBox(height: DashSpace.sm),
              Text(
                '${l10n.inventoryRemaining(spool.remainingWeight.toStringAsFixed(0))}'
                ' ${l10n.inventoryOfTotal(spool.labelWeight)}',
                style: t.label.copyWith(color: t.textSecondary),
              ),
            ],
            const SizedBox(height: DashSpace.lg),

            _DetailCard(
              children: [
                FactRow(
                  icon: Icons.print_outlined,
                  label: l10n.inventoryDetailSlot,
                  value: assignment != null
                      ? [
                          if (assignment!.printerName != null)
                            assignment!.printerName!,
                          assignmentSlotLabel(
                            l10n,
                            assignment!,
                            names: externalNamesFor(ref, assignment),
                          ),
                        ].join(' · ')
                      : l10n.inventoryDetailNotLoaded,
                ),
                if (spool.storageLocation != null)
                  FactRow(
                    icon: Icons.place_outlined,
                    label: l10n.inventoryLocation,
                    value: spool.storageLocation!,
                    // What the location's own thermometer or hygrometer
                    // reads, where one is bound to it — the answer to "is
                    // this spool sitting somewhere dry", asked at the one
                    // place the spool and its shelf are both on screen.
                    below: climate == null
                        ? null
                        : _ClimatePills(readings: climate.readings),
                  ),
                // The counter the reset action resets. Without it on screen
                // that action had nothing to show for itself: it moves the
                // baseline, never the remaining weight above.
                if (spool.consumedWeight > 0)
                  FactRow(
                    icon: Icons.trending_down,
                    label: l10n.inventoryDetailConsumedSinceReset,
                    value: fmtGrams(spool.consumedWeight),
                  ),
                if (spool.materialNumber case final number?)
                  FactRow(
                    icon: Icons.tag,
                    label: l10n.inventoryFieldMaterialNumber,
                    value: number,
                  ),
                if (spool.lastDriedAt case final dried?)
                  FactRow(
                    icon: Icons.air,
                    label: l10n.inventoryLastDried,
                    value: [
                      DateTimeFormats.of(context).date(dried),
                      ?lastDriedRun(spool),
                    ].join(' · '),
                  ),
                if (spool.costPerKg != null)
                  FactRow(
                    icon: Icons.payments_outlined,
                    label: l10n.inventoryFieldCostPerKg,
                    value: spool.costPerKg!.toStringAsFixed(2),
                  ),
                if (spool.slicerFilamentName ?? spool.slicerFilament
                    case final preset?)
                  FactRow(
                    icon: Icons.tune,
                    label: l10n.inventoryFieldSlicerPreset,
                    value: preset,
                  ),
                if (spool.nozzleTempMin != null || spool.nozzleTempMax != null)
                  FactRow(
                    icon: Icons.thermostat_outlined,
                    label: l10n.inventoryNozzleTemp,
                    value:
                        '${spool.nozzleTempMin ?? '?'}–${spool.nozzleTempMax ?? '?'} °C',
                  ),
                if (spool.tagUid != null)
                  FactRow(
                    icon: Icons.nfc_outlined,
                    label: l10n.inventoryTag,
                    value: spool.tagUid!,
                  ),
                if (spool.note != null)
                  FactRow(
                    icon: Icons.sticky_note_2_outlined,
                    label: l10n.inventoryNote,
                    value: spool.note!,
                    stacked: true,
                  ),
              ],
            ),

            if (spool.kProfiles.isNotEmpty) ...[
              const SizedBox(height: DashSpace.lg),
              _SheetSectionTitle(label: l10n.inventoryKProfiles),
              const SizedBox(height: DashSpace.sm),
              _DetailCard(
                children: [
                  for (final k in spool.kProfiles)
                    FactRow(
                      icon: Icons.tune,
                      label: k.name ?? '—',
                      value: [
                        l10n.inventoryKProfileLine(
                          k.nozzleDiameter ?? '?',
                          k.kValue?.toStringAsFixed(3) ?? '?',
                        ),
                        if (rackHotendNumber(k.nozzlePos) case final n?)
                          l10n.tempNozzleNumbered('$n'),
                      ].join(' · '),
                    ),
                ],
              ),
            ],

            if (spool.suppliers case final links? when links.isNotEmpty) ...[
              const SizedBox(height: DashSpace.lg),
              _SheetSectionTitle(label: l10n.inventorySuppliersTitle),
              const SizedBox(height: DashSpace.sm),
              _DetailCard(
                children: [
                  for (final link in purchaseSourceFirst(links))
                    _SupplierLinkRow(link: link),
                ],
              ),
            ],

            const SizedBox(height: DashSpace.lg),
            _SheetSectionTitle(label: l10n.inventoryUsageHistory),
            const SizedBox(height: DashSpace.xs),
            usage.when(
              loading: () => const Padding(
                padding: EdgeInsets.all(DashSpace.lg),
                child: DashLoading(),
              ),
              error: (_, _) => Padding(
                padding: const EdgeInsets.symmetric(vertical: DashSpace.sm),
                child: Text(l10n.inventoryUsageEmpty, style: t.labelSoft),
              ),
              data: (entries) => entries.isEmpty
                  ? Padding(
                      padding: const EdgeInsets.symmetric(
                        vertical: DashSpace.sm,
                      ),
                      child: Text(l10n.inventoryUsageEmpty, style: t.labelSoft),
                    )
                  : Column(
                      children: [
                        for (var i = 0; i < entries.length; i++)
                          _UsageRow(
                            entry: entries[i],
                            last: i == entries.length - 1,
                          ),
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Small uppercase section title inside the detail sheet (e.g. above usage
/// history / K profiles) — mirrors the AMS section labels on the dashboard.
class _SheetSectionTitle extends StatelessWidget {
  const _SheetSectionTitle({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final t = DashTokens.of(context);
    return Text(label, style: t.bodyBoldPrimary);
  }
}

/// One usage-history entry: print name + date on the left, weight used on the
/// right, separated from the next entry by a dotted rule (as on the dashboard's
/// filament rows).
class _UsageRow extends StatelessWidget {
  const _UsageRow({required this.entry, required this.last});

  final SpoolUsageEntry entry;
  final bool last;

  @override
  Widget build(BuildContext context) {
    final t = DashTokens.of(context);
    final l10n = AppLocalizations.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: DashSpace.sm),
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.history, size: DashIcon.sm, color: t.textTertiary),
              const SizedBox(width: DashSpace.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      entry.printName ?? '—',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: t.body,
                    ),
                    if (entry.createdAt != null)
                      Text(
                        DateTimeFormats.of(context).date(entry.createdAt!),
                        style: t.monoMicro,
                      ),
                  ],
                ),
              ),
              Text(
                l10n.inventoryUsageWeight(entry.weightUsed.toStringAsFixed(0)),
                // Not the mono face: its space is as wide as a digit, which
                // read as "96  g".
                style: t.body.copyWith(
                  color: t.textSecondary,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
          if (!last) ...[
            const SizedBox(height: DashSpace.sm),
            DashedLine(color: t.dottedRule),
          ],
        ],
      ),
    );
  }
}

/// The sub-card the detail sheet's rows sit on.
class _DetailCard extends StatelessWidget {
  const _DetailCard({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final t = DashTokens.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: DashSpace.lg,
        vertical: DashSpace.xs,
      ),
      decoration: t.subCardBox(DashRadius.lg),
      child: Column(mainAxisSize: MainAxisSize.min, children: children),
    );
  }
}

/// The run as `55 °C · 7.5 h`, null when neither figure is known (the web's
/// `formatLastDriedDetails`); whole hours drop their `.0`.
@visibleForTesting
String? lastDriedRun(Spool spool) {
  String hoursText(double hours) {
    final rounded = double.parse(hours.toStringAsFixed(1));
    return rounded == rounded.roundToDouble()
        ? '${rounded.round()}'
        : '$rounded';
  }

  final parts = [
    if (spool.lastDriedTemp case final temp?) '$temp °C',
    if (spool.lastDriedHours case final hours?) '${hoursText(hours)} h',
  ];
  return parts.isEmpty ? null : parts.join(' · ');
}

/// Puts a 16 dp icon on the first line of body text next to it.
const _detailIconNudge = 2.0;

/// A supplier the spool can be bought from: the name reads as the row's title,
/// with the purchase source marked beside it, and what the user noted about
/// buying there underneath.
class _SupplierLinkRow extends StatelessWidget {
  const _SupplierLinkRow({required this.link});

  final SpoolSupplierLink link;

  @override
  Widget build(BuildContext context) {
    final t = DashTokens.of(context);
    final l10n = AppLocalizations.of(context);
    final details = supplierLinkDetails(l10n, link);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: DashSpace.sm),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: _detailIconNudge),
            child: Icon(
              link.isPurchaseSource
                  ? Icons.shopping_bag_outlined
                  : Icons.storefront_outlined,
              size: DashIcon.sm,
              color: link.isPurchaseSource ? t.accentGreenInk : t.textSecondary,
            ),
          ),
          const SizedBox(width: DashSpace.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        link.supplierName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: t.bodyBoldPrimary,
                      ),
                    ),
                    if (link.isPurchaseSource) ...[
                      const SizedBox(width: DashSpace.sm),
                      DashPill(
                        dense: true,
                        label: l10n.inventorySupplierBoughtHere,
                        accent: t.accentGreen,
                        accentInk: t.accentGreenInk,
                      ),
                    ],
                  ],
                ),
                if (details.isNotEmpty) ...[
                  const SizedBox(height: DashSpace.xs),
                  Text(
                    details,
                    style: t.label.copyWith(color: t.textSecondary),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// What the user noted about buying at a supplier — its article number and
/// the price quoted there — or an empty string when nothing was.
String supplierLinkDetails(AppLocalizations l10n, SpoolSupplierLink link) => [
  if (link.articleNumber case final number?)
    l10n.inventorySupplierArticleValue(number),
  if (link.quotedPricePerKg case final price?)
    l10n.inventorySupplierQuotedPrice(price.toStringAsFixed(2)),
].join(' · ');
