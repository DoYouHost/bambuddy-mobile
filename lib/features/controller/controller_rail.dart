import 'dart:math' as math;

import 'package:app_diagnostics/app_diagnostics.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/dash_theme.dart';
import '../../data/printers_repository.dart';
import '../../l10n/app_localizations.dart';
import '../dashboard/widgets/printer_state_pill.dart';
import '../wall/wall_providers.dart';
import 'controller_picker.dart';
import 'controller_screen.dart';
import 'scale_to_fit.dart';

/// The width of the collapsed rail: a column of touch targets with a gap each side.
const controllerRailWidth = _item + 2 * DashSpace.xs;

/// Past this the tiles of the open panel only grow empty, and the screen beside
/// it is what a touch closes the panel with.
const _panelMaxWidth = 600.0;

const _tileIcon = 28.0;
const _tileHeight = 60.0;
const _stackedTileHeight = 84.0;

/// Tall enough for a finger at any text size: the rail is outside the scaled body.
const _item = kMinInteractiveDimension;

IconData controllerTabIcon(ControllerTab tab) => switch (tab) {
  ControllerTab.overview => Icons.dashboard_outlined,
  ControllerTab.heat => Icons.thermostat_outlined,
  ControllerTab.move => Icons.open_with_rounded,
  ControllerTab.filament => Icons.album_outlined,
  ControllerTab.prints => Icons.print_outlined,
  ControllerTab.settings => Icons.settings_outlined,
};

/// The collapsed rail: the way in to the panel and one icon per tab. The way out
/// is in the open panel, and the system Back.
class ControllerRail extends StatelessWidget {
  const ControllerRail({
    super.key,
    required this.tab,
    required this.onTab,
    required this.onOpen,
  });

  final ControllerTab tab;
  final ValueChanged<ControllerTab> onTab;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final t = DashTokens.of(context);
    final l10n = AppLocalizations.of(context);
    final material = MaterialLocalizations.of(context);
    return Container(
      width: controllerRailWidth,
      decoration: t.subCardBox(DashSpace.md + DashSpace.xs),
      child: Column(
        children: [
          logTag(
            'controller.rail_open',
            Tooltip(
              message: material.openAppDrawerTooltip,
              child: Semantics(
                button: true,
                child: InkWell(
                  borderRadius: BorderRadius.circular(DashSpace.md),
                  onTap: onOpen,
                  child: SizedBox.square(
                    dimension: _item,
                    child: Icon(
                      Icons.chevron_right_rounded,
                      color: t.textPrimary,
                    ),
                  ),
                ),
              ),
            ),
          ),
          Expanded(
            child: SingleChildScrollView(
              child: Column(
                children: [
                  for (final candidate in ControllerTab.values)
                    logTag(
                      candidate.logId,
                      Tooltip(
                        message: candidate.label(l10n),
                        child: _RailIcon(
                          icon: controllerTabIcon(candidate),
                          selected: candidate == tab,
                          onTap: () => onTab(candidate),
                        ),
                      ),
                      selected: candidate == tab,
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _RailIcon extends StatelessWidget {
  const _RailIcon({
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = DashTokens.of(context);
    final radius = BorderRadius.circular(DashSpace.md);
    return Material(
      color: selected
          ? t.accent.withValues(alpha: DashAlpha.wash)
          : Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: radius,
        side: selected
            ? BorderSide(color: t.accent.withValues(alpha: DashAlpha.outline))
            : BorderSide.none,
      ),
      child: Semantics(
        button: true,
        child: InkWell(
          borderRadius: radius,
          onTap: onTap,
          child: SizedBox.square(
            dimension: _item,
            child: Icon(icon, color: selected ? t.accentInk : t.textSecondary),
          ),
        ),
      ),
    );
  }
}

/// The open rail: the printer with its state and the way out in a header, the
/// tabs as tiles under it. A panel over the screen, as tall as its content,
/// closed by its cross or by a touch outside it.
class ControllerRailPanel extends ConsumerWidget {
  const ControllerRailPanel({
    super.key,
    required this.item,
    required this.offline,
    required this.tab,
    required this.onTab,
    required this.onClose,
    required this.onExit,
  });

  final PrinterWithStatus item;
  final bool offline;
  final ControllerTab tab;
  final ValueChanged<ControllerTab> onTab;
  final VoidCallback onClose;
  final VoidCallback onExit;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = DashTokens.of(context);
    final l10n = AppLocalizations.of(context);
    final material = MaterialLocalizations.of(context);
    final printer = item.printer;
    final several = ref.watch(
      wallRosterProvider.select((r) => (r?.length ?? 0) > 1),
    );
    final name = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          printer.name,
          style: t.titleMd,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          // Keeps the switch arrow beside a name that wrapped.
          textWidthBasis: TextWidthBasis.longestLine,
        ),
        if (printer.model != null && !controllerLargeText(context))
          Text(
            printer.model!,
            style: t.labelSoft,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
      ],
    );
    final header = Row(
      children: [
        logTag(
          'controller.rail_close',
          Tooltip(
            message: material.closeButtonTooltip,
            child: Semantics(
              button: true,
              child: InkWell(
                borderRadius: BorderRadius.circular(DashSpace.md),
                onTap: onClose,
                child: SizedBox.square(
                  dimension: _item,
                  child: Icon(Icons.close_rounded, color: t.textPrimary),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: DashSpace.xs),
        Expanded(
          // The pill drops under the name when one line holds only one of them.
          child: Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: DashSpace.sm,
            runSpacing: DashSpace.xs,
            children: [
              several
                  ? logTag(
                      'controller.switch_printer',
                      Tooltip(
                        message: l10n.controllerSwitchPrinter,
                        child: Semantics(
                          button: true,
                          child: InkWell(
                            borderRadius: BorderRadius.circular(DashSpace.md),
                            onTap: () =>
                                openController(context, ref, replace: true),
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(
                                minWidth: _item,
                                minHeight: _item,
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Flexible(child: name),
                                  Icon(
                                    Icons.expand_more_rounded,
                                    size: controllerIconSize(
                                      context,
                                      DashSpace.lg,
                                    ),
                                    color: t.textTertiary,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    )
                  : ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: _item),
                      child: Align(
                        alignment: Alignment.centerLeft,
                        widthFactor: 1,
                        child: name,
                      ),
                    ),
              printerStatePill(t, l10n, item.status, offline: offline),
            ],
          ),
        ),
        const SizedBox(width: DashSpace.sm),
        logTag(
          'controller.panel_exit',
          Tooltip(
            message: l10n.controllerExit,
            child: Semantics(
              button: true,
              child: InkWell(
                borderRadius: BorderRadius.circular(DashSpace.md),
                onTap: onExit,
                child: SizedBox.square(
                  dimension: _item,
                  child: Icon(Icons.logout_rounded, color: t.textPrimary),
                ),
              ),
            ),
          ),
        ),
      ],
    );
    return Align(
      alignment: Alignment.topLeft,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: _panelMaxWidth),
        child: Material(
          color: t.overlaySurface,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(DashSpace.md + DashSpace.xs),
            side: BorderSide(color: t.subCardBorder),
          ),
          clipBehavior: Clip.antiAlias,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.all(DashSpace.xs),
                  child: header,
                ),
                Divider(height: 1, color: t.subCardBorder),
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: DashSpace.md,
                    vertical: DashSpace.sm,
                  ),
                  child: _PanelTiles(tab: tab, onTab: onTab),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Every tab as a tile, as many in a row (three, two, one) as the longest name
/// fits.
class _PanelTiles extends StatelessWidget {
  const _PanelTiles({required this.tab, required this.onTab});

  final ControllerTab tab;
  final ValueChanged<ControllerTab> onTab;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final style = DefaultTextStyle.of(
      context,
    ).style.merge(DashTokens.of(context).bodyBold);
    final widest = ControllerTab.values
        .map((candidate) {
          final painter = TextPainter(
            text: TextSpan(
              text: candidate.label(l10n),
              style: style,
              locale: Localizations.maybeLocaleOf(context),
            ),
            textDirection: Directionality.of(context),
            textScaler: MediaQuery.textScalerOf(context),
          )..layout();
          final width = painter.width;
          painter.dispose();
          return width;
        })
        .reduce(math.max);
    return LayoutBuilder(
      builder: (context, box) {
        final third = (box.maxWidth - 2 * DashSpace.sm) / 3;
        final half = (box.maxWidth - DashSpace.sm) / 2;
        // Two gaps of padding inside a tile and the slack of measuring; in a
        // row of two the icon stands beside the name. One column is for a
        // split screen.
        final text = widest + 2 * DashSpace.sm + controllerFitSlack;
        final columns = text <= third
            ? 3
            : text + _tileIcon + DashSpace.md <= half
            ? 2
            : 1;
        return Column(
          spacing: DashSpace.sm,
          children: [
            for (var i = 0; i < ControllerTab.values.length; i += columns)
              Row(
                spacing: DashSpace.sm,
                children: [
                  for (final candidate
                      in ControllerTab.values.skip(i).take(columns))
                    Expanded(
                      child: logTag(
                        'controller.panel_${candidate.name}',
                        _PanelTile(
                          icon: controllerTabIcon(candidate),
                          label: candidate.label(l10n),
                          selected: candidate == tab,
                          stacked: columns == 3,
                          onTap: () => onTab(candidate),
                        ),
                        selected: candidate == tab,
                      ),
                    ),
                ],
              ),
          ],
        );
      },
    );
  }
}

class _PanelTile extends StatelessWidget {
  const _PanelTile({
    required this.icon,
    required this.label,
    required this.selected,
    required this.stacked,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;

  /// Icon over the name, in a row of three; beside it otherwise.
  final bool stacked;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = DashTokens.of(context);
    final radius = BorderRadius.circular(DashSpace.md);
    final glyph = Icon(
      icon,
      size: _tileIcon,
      color: selected ? t.accentInk : t.textSecondary,
    );
    final name = Text(
      label,
      style: t.bodyBold.copyWith(color: selected ? t.accentInk : t.textPrimary),
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
    );
    return Material(
      color: selected
          ? t.accent.withValues(alpha: DashAlpha.wash)
          : t.textPrimary.withValues(alpha: DashAlpha.faint),
      shape: RoundedRectangleBorder(
        borderRadius: radius,
        side: selected
            ? BorderSide(color: t.accent.withValues(alpha: DashAlpha.outline))
            : BorderSide.none,
      ),
      child: Semantics(
        button: true,
        child: InkWell(
          borderRadius: radius,
          onTap: onTap,
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minHeight: stacked ? _stackedTileHeight : _tileHeight,
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: DashSpace.sm,
                vertical: DashSpace.xs,
              ),
              child: stacked
                  ? Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        glyph,
                        const SizedBox(height: DashSpace.xs),
                        name,
                      ],
                    )
                  : Row(
                      spacing: DashSpace.md,
                      children: [
                        glyph,
                        Flexible(child: name),
                      ],
                    ),
            ),
          ),
        ),
      ),
    );
  }
}
