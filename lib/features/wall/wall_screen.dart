import 'dart:async';
import 'dart:math' as math;

import 'package:app_diagnostics/app_diagnostics.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../common/section_label.dart';
import '../../core/theme/dash_theme.dart';
import '../../l10n/app_localizations.dart';
import '../../providers.dart';
import '../../core/models/queue_item.dart';
import '../dashboard/ws_providers.dart';
import '../queue/queue_item_view.dart';
import '../queue/queue_providers.dart';
import 'wall_faults.dart';
import 'wall_layout.dart';
import 'wall_providers.dart';
import 'wall_rows.dart';
import 'wall_tile.dart';

const _landscape = [
  DeviceOrientation.landscapeLeft,
  DeviceOrientation.landscapeRight,
];

/// Always-on farm view for a phone or tablet on a stand (docs/40-tv-flavor.md
/// §13): landscape, no system bars, and the screen held on while the
/// "keep screen awake" setting says so.
///
/// Pushed over the dashboard, never swapped in for it: the dashboard owns the
/// foreground service and the token refreshers, which must keep running under
/// the wall.
class WallScreen extends ConsumerStatefulWidget {
  const WallScreen({super.key, this.preview = false});

  /// The guided tour's miniature: the wall as drawn, without anything it does
  /// to the phone — no landscape lock, no hidden bars, no screen kept awake.
  final bool preview;

  /// Below this width the side panel starts as a rail (D16). Provisional:
  /// set from the spike screenshots — phones in landscape stay under it, a
  /// 7-inch tablet reaches it.
  static const panelExpandedFromWidth = 960.0;

  static const panelWidth = 290.0;
  static const railWidth = 64.0;

  /// The server pushes no event for a queue add, delete or reorder (D18).
  static const queuePoll = Duration(seconds: 30);

  /// Burn-in guard for OLED panels: the whole wall steps round these offsets,
  /// one every [burnInStep]. Provisional values — two logical pixels is far
  /// below what reads as movement, a few minutes far below what burns in.
  static const burnInStep = Duration(minutes: 3);
  static const burnInRange = 2.0;
  static const burnInOffsets = [
    Offset.zero,
    Offset(burnInRange, 0),
    Offset(burnInRange, burnInRange),
    Offset(0, burnInRange),
  ];

  @override
  ConsumerState<WallScreen> createState() => _WallScreenState();
}

class _WallScreenState extends ConsumerState<WallScreen> {
  // Read once here: `dispose` must still reach it, and `ref` is gone by then.
  late final ScreenAwake _awake;
  AppLifecycleListener? _lifecycle;
  Timer? _burnIn;
  int _shift = 0;
  Timer? _queuePoll;
  bool _settings = false;

  @override
  void initState() {
    super.initState();
    _awake = ref.read(screenAwakeProvider);
    if (widget.preview) return;
    unawaited(SystemChrome.setPreferredOrientations(_landscape));
    unawaited(
      SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky),
    );
    unawaited(_awake.set(ref.read(wallKeepAwakeProvider)));
    _startQueuePoll();
    _startBurnIn();
    // D18 polls while the wall is visible, not while the app sits behind
    // another one — the queue screen stops its timer the same way.
    _lifecycle = AppLifecycleListener(
      onShow: () {
        _startQueuePoll();
        _startBurnIn();
      },
      onHide: () {
        _stopQueuePoll();
        _stopBurnIn();
      },
    );
  }

  void _startQueuePoll() {
    _queuePoll?.cancel();
    _queuePoll = pollQueue(
      ProviderScope.containerOf(context, listen: false),
      WallScreen.queuePoll,
    );
  }

  // Nothing burns in on a screen that is not showing the wall.
  void _startBurnIn() {
    _burnIn?.cancel();
    _burnIn = Timer.periodic(
      WallScreen.burnInStep,
      (_) => setState(
        () => _shift = (_shift + 1) % WallScreen.burnInOffsets.length,
      ),
    );
  }

  void _stopBurnIn() {
    _burnIn?.cancel();
    _burnIn = null;
  }

  void _stopQueuePoll() {
    _queuePoll?.cancel();
    _queuePoll = null;
  }

  @override
  void dispose() {
    _lifecycle?.dispose();
    _stopQueuePoll();
    _stopBurnIn();
    if (widget.preview) {
      super.dispose();
      return;
    }
    // Every way out lands here — Back, the exit button, and `/setup` replacing
    // the whole stack when the session expires — so the rest of the app gets
    // its free rotation, its bars and its screen timeout back on each of them.
    // The app sets no orientation of its own, so "restore" is the empty list.
    unawaited(SystemChrome.setPreferredOrientations(const []));
    // Not `edgeToEdge`: the engine ignores that below API 29 and the bars would
    // stay hidden, and on 29–34 it would switch the app to a mode it never
    // runs in. Both overlays in manual mode are the flags the activity starts
    // with (PlatformPlugin.setSystemChromeEnabledSystemUIOverlays).
    unawaited(
      SystemChrome.setEnabledSystemUIMode(
        SystemUiMode.manual,
        overlays: SystemUiOverlay.values,
      ),
    );
    unawaited(_awake.set(false));
    super.dispose();
  }

  /// The shift as padding traded between opposite sides, so the content moves
  /// while its size — and so the grid's layout — stays the same.
  EdgeInsets get _burnInPadding {
    final o = WallScreen.burnInOffsets[_shift];
    const r = WallScreen.burnInRange;
    return EdgeInsets.fromLTRB(o.dx, o.dy, r - o.dx, r - o.dy);
  }

  void _setExpanded(bool expanded) {
    setState(() => _settings = false);
    unawaited(ref.read(wallPanelExpandedProvider.notifier).set(expanded));
  }

  /// From the rail this opens the panel straight on its settings (D19),
  /// without saving it as expanded: closing them brings the rail back.
  void _toggleSettings() => setState(() => _settings = !_settings);

  @override
  Widget build(BuildContext context) {
    if (!widget.preview) {
      ref.listen<bool>(wallKeepAwakeProvider, (_, on) => _awake.set(on));
    }
    final choice = ref.watch(wallPanelExpandedProvider);

    return DashBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(
          child: Padding(
            padding:
                EdgeInsets.symmetric(
                  horizontal: DashSpace.gutter,
                  vertical: DashSpace.md,
                ) +
                _burnInPadding,
            child: LayoutBuilder(
              builder: (context, box) {
                final expanded =
                    _settings ||
                    (choice ??
                        box.maxWidth >= WallScreen.panelExpandedFromWidth);
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Expanded(child: _WallGrid()),
                    const SizedBox(width: DashSpace.md),
                    _PanelSlot(
                      expanded: expanded,
                      panel: _WallPanel(
                        settings: _settings,
                        onSettings: _toggleSettings,
                        onCollapse: () => _setExpanded(false),
                      ),
                      rail: _WallRail(
                        onSettings: _toggleSettings,
                        onExpand: () => _setExpanded(true),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

/// The printers, from the same state the dashboard under the wall polls.
class _WallGrid extends ConsumerStatefulWidget {
  const _WallGrid();

  static const _gap = 10.0;

  /// A tile shorter than this no longer fits its text at 100 %; past it the
  /// grid scrolls instead of shrinking further. Scaled with the text, which at
  /// 150 % overflowed a seven-printer wall.
  static const _minTileHeight = 120.0;

  /// Tiles past this place arrive together with the last staggered one.
  static const _staggered = 5;

  @override
  ConsumerState<_WallGrid> createState() => _WallGridState();
}

class _WallGridState extends ConsumerState<_WallGrid>
    with DashEntrance<_WallGrid> {
  @override
  Widget build(BuildContext context) {
    final t = DashTokens.of(context);
    final l10n = AppLocalizations.of(context);
    final printers = ref.watch(wallPrintersProvider);
    if (printers == null) {
      return const Center(child: CircularProgressIndicator());
    }
    if (printers.isEmpty) {
      final anyOnServer = ref.watch(wallRosterProvider)?.isNotEmpty ?? false;
      return Center(
        child: Text(
          anyOnServer ? l10n.wallAllHidden : l10n.noPrinters,
          style: t.bodySoft,
          textAlign: TextAlign.center,
        ),
      );
    }
    armEntrance();
    final inTouchSince = ref
        .read(printerStatusesProvider.notifier)
        .inTouchSince;
    // No live tile count cap (D12).
    final camera =
        ref.watch(serverProfileProvider) != null &&
        ref.watch(wallLiveCameraProvider);
    final minTileHeight = MediaQuery.textScalerOf(
      context,
    ).scale(_WallGrid._minTileHeight);
    return LayoutBuilder(
      builder: (context, box) {
        final cols = wallColumns(
          printers.length,
          box.biggest,
          gap: _WallGrid._gap,
          minTileHeight: minTileHeight,
        );
        final rows = (printers.length / cols).ceil();
        final fitted = (box.maxHeight - _WallGrid._gap * (rows - 1)) / rows;
        return GridView.builder(
          padding: EdgeInsets.zero,
          itemCount: printers.length,
          // A tile hidden before this one moves it up a place; found by its key,
          // it keeps its state (and its camera stream) instead of being built
          // again at the new index.
          findChildIndexCallback: (key) {
            if (key is! ValueKey<int>) return null;
            final at = printers.indexWhere((p) => p.printer.id == key.value);
            return at < 0 ? null : at;
          },
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: cols,
            crossAxisSpacing: _WallGrid._gap,
            mainAxisSpacing: _WallGrid._gap,
            mainAxisExtent: fitted < minTileHeight ? minTileHeight : fitted,
          ),
          // The first screenful rises in one tile after another; a tile that
          // scrolls into view later, or a printer shown again, is just there.
          itemBuilder: (_, i) => DashRiseIn(
            key: ValueKey(printers[i].printer.id),
            play: entranceOpen,
            replay: entranceEpoch,
            delay: DashMotion.stagger * math.min(i, _WallGrid._staggered),
            child: WallTile(
              item: printers[i],
              inTouchSince: inTouchSince,
              camera: camera,
            ),
          ),
        );
      },
    );
  }
}

/// The side column between its two shapes: the width slides over
/// [DashMotion.value] while the old shape fades out and the new one in. Both
/// keep their own width inside the box, so neither is squeezed on the way.
///
/// The grid beside it takes the freed width frame by frame, which is why a
/// tile's picture is decoded at a stepped width ([decodeWidth]).
class _PanelSlot extends StatelessWidget {
  const _PanelSlot({
    required this.expanded,
    required this.panel,
    required this.rail,
  });

  final bool expanded;
  final Widget panel;
  final Widget rail;

  @override
  Widget build(BuildContext context) {
    final width = expanded ? WallScreen.panelWidth : WallScreen.railWidth;
    return ClipRect(
      child: AnimatedContainer(
        duration: DashMotion.of(context, DashMotion.value),
        curve: DashMotion.curve,
        width: width,
        child: DashFadeThroughSwitcher(
          child: KeyedSubtree(
            key: ValueKey(expanded),
            child: OverflowBox(
              // On the screen's edge, so the shape that is closing keeps its
              // outer side and the one opening grows from it.
              alignment: AlignmentDirectional.topEnd,
              minWidth: width,
              maxWidth: width,
              child: expanded ? panel : rail,
            ),
          ),
        ),
      ),
    );
  }
}

/// The two buttons that end both the panel header and the rail, in the same
/// order (D20): settings, then expand/collapse.
List<Widget> _panelButtons(
  BuildContext context, {
  required bool settingsOpen,
  required VoidCallback onSettings,
  required bool expanded,
  required VoidCallback onToggle,
}) {
  final l10n = AppLocalizations.of(context);
  final t = DashTokens.of(context);
  return [
    logTag(
      'wall.settings',
      IconButton(
        tooltip: l10n.wallPanelSettings,
        isSelected: settingsOpen,
        color: t.textSecondary,
        selectedIcon: Icon(Icons.tune_rounded, color: t.accentGreenInk),
        icon: const Icon(Icons.tune_rounded),
        onPressed: onSettings,
      ),
    ),
    logTag(
      expanded ? 'wall.panel_collapse' : 'wall.panel_expand',
      IconButton(
        tooltip: expanded ? l10n.wallPanelCollapse : l10n.wallPanelExpand,
        color: t.textSecondary,
        icon: Icon(
          expanded ? Icons.last_page_rounded : Icons.first_page_rounded,
        ),
        onPressed: onToggle,
      ),
    ),
  ];
}

class _WallPanel extends StatelessWidget {
  const _WallPanel({
    required this.settings,
    required this.onSettings,
    required this.onCollapse,
  });

  final bool settings;
  final VoidCallback onSettings;
  final VoidCallback onCollapse;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final t = DashTokens.of(context);
    return Container(
      width: WallScreen.panelWidth,
      decoration: t.cardBox,
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              DashSpace.lg,
              DashSpace.xs,
              DashSpace.xs,
              DashSpace.xs,
            ),
            child: Row(
              children: [
                Expanded(
                  child: SectionLabel(
                    settings ? l10n.wallPanelSettings : l10n.wallPanelFarm,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                ..._panelButtons(
                  context,
                  settingsOpen: settings,
                  onSettings: onSettings,
                  expanded: true,
                  onToggle: onCollapse,
                ),
              ],
            ),
          ),
          Divider(height: 1, color: t.hairline),
          // One scrolling list under the pinned header (D20). Its height is the
          // panel's, never its content's, so switching views cannot resize the
          // grid beside it.
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(DashSpace.md),
              children: [
                if (settings) const _WallSettings() else const _WallFarm(),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// The farm view of the panel: active faults, then the queue (D13, D20).
/// Read-only — nothing here acts on a printer.
class _WallFarm extends ConsumerWidget {
  const _WallFarm();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final faults = ref.watch(wallFaultsProvider);
    final queue = ref.watch(queueProvider).value ?? const <QueueItem>[];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _SectionHeader(title: l10n.wallErrorsTitle, count: faults.length),
        WallRows<WallFault>(
          empty: _Quiet(l10n.wallNoFaults),
          items: faults,
          idOf: (f) => (f.printer, f.error),
          builder: (f) => _FaultItem(fault: f),
        ),
        const SizedBox(height: DashSpace.lg),
        _SectionHeader(title: l10n.navQueue, count: queue.length),
        WallRows<QueueItem>(
          empty: _Quiet(l10n.queueEmpty),
          items: queue,
          idOf: (q) => q.id,
          builder: (q) => _QueueRow(item: q),
        ),
      ],
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.title, required this.count});

  final String title;
  final int count;

  @override
  Widget build(BuildContext context) {
    final t = DashTokens.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        DashSpace.xs,
        0,
        DashSpace.xs,
        DashSpace.sm,
      ),
      child: Row(
        children: [
          Expanded(child: SectionLabel(title)),
          DashRollingText('$count', style: t.monoLabel),
        ],
      ),
    );
  }
}

/// An empty section says so quietly instead of vanishing, so the layout does
/// not jump when the last fault clears.
class _Quiet extends StatelessWidget {
  const _Quiet(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(
      DashSpace.xs,
      0,
      DashSpace.xs,
      DashSpace.sm,
    ),
    child: Text(text, style: DashTokens.of(context).bodySoft),
  );
}

class _PanelItem extends StatelessWidget {
  const _PanelItem({required this.children, this.stripe});

  final List<Widget> children;

  /// A severity stripe down the leading edge, for faults.
  final Color? stripe;

  @override
  Widget build(BuildContext context) {
    final t = DashTokens.of(context);
    final stripe = this.stripe;
    return Container(
      margin: const EdgeInsets.only(bottom: DashSpace.sm),
      decoration: t.subCardBox(DashRadius.md),
      clipBehavior: Clip.antiAlias,
      child: Container(
        decoration: stripe == null
            ? null
            : BoxDecoration(
                border: BorderDirectional(
                  start: BorderSide(color: stripe, width: DashStroke.heavy),
                ),
              ),
        padding: const EdgeInsets.fromLTRB(
          DashSpace.md,
          DashSpace.sm,
          DashSpace.md,
          DashSpace.sm,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: children,
        ),
      ),
    );
  }
}

class _FaultItem extends StatelessWidget {
  const _FaultItem({required this.fault});

  final WallFault fault;

  @override
  Widget build(BuildContext context) {
    final t = DashTokens.of(context);
    final level = fault.error.level;
    final text = fault.text;
    // The same code the printer card prints under a fault.
    final code = fault.error.displayCode;
    return _PanelItem(
      // Fatal and serious in red; common, info and unknown in orange.
      stripe: level != null && level <= 2 ? t.danger : t.accentOrange,
      children: [
        Text(
          fault.printer,
          style: t.titleSm,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        if (text != null) Text(text, style: t.bodySoft),
        Text(code, style: t.monoMicro),
      ],
    );
  }
}

class _QueueRow extends StatelessWidget {
  const _QueueRow({required this.item});

  final QueueItem item;

  @override
  Widget build(BuildContext context) {
    final t = DashTokens.of(context);
    final l10n = AppLocalizations.of(context);
    final target = item.printerName ?? queueTargetLabel(l10n, item);
    final waiting = item.waitingReason;
    return _PanelItem(
      children: [
        Text(
          item.displayName,
          style: t.titleSm,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        Text(target, style: t.bodySoft),
        if (waiting != null && waiting.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: DashSpace.xs),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.schedule,
                  size: DashIcon.sm,
                  color: t.accentOrangeInk,
                ),
                const SizedBox(width: DashSpace.xs),
                // The server's own sentence; it is not localised.
                Expanded(
                  child: Text(
                    waiting,
                    style: t.body.copyWith(color: t.accentOrangeInk),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _WallSettings extends ConsumerWidget {
  const _WallSettings();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final roster = ref.watch(wallRosterProvider) ?? const [];
    final hidden = ref.watch(wallHiddenPrintersProvider);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SettingsSwitchRow(
          tag: 'wall.keep_awake',
          title: l10n.wallKeepAwakeTitle,
          subtitle: l10n.wallKeepAwakeDesc,
          value: ref.watch(wallKeepAwakeProvider),
          onChanged: ref.read(wallKeepAwakeProvider.notifier).set,
        ),
        SettingsSwitchRow(
          tag: 'wall.live_camera',
          title: l10n.wallLiveCameraTitle,
          subtitle: l10n.wallLiveCameraDesc,
          value: ref.watch(wallLiveCameraProvider),
          onChanged: ref.read(wallLiveCameraProvider.notifier).set,
        ),
        const SizedBox(height: DashSpace.md),
        logTag(
          'wall.exit',
          OutlinedButton.icon(
            icon: const Icon(Icons.logout_rounded),
            label: Text(l10n.wallModeExit),
            onPressed: () => Navigator.of(context).maybePop(),
          ),
        ),
        // Last: the list grows with the farm, and must not push the way out
        // below the fold.
        const SizedBox(height: DashSpace.md),
        Padding(
          padding: const EdgeInsets.fromLTRB(
            DashSpace.xs,
            0,
            DashSpace.xs,
            DashSpace.xs,
          ),
          child: Text(
            l10n.wallPrintersTitle,
            style: DashTokens.of(context).bodyBold,
          ),
        ),
        for (final p in roster)
          logTag(
            'wall.printer_visible',
            CheckboxListTile(
              dense: true,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: DashSpace.xs,
              ),
              title: Text(
                p.printer.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              value: !hidden.contains(p.printer.id),
              onChanged: (shown) => ref
                  .read(wallHiddenPrintersProvider.notifier)
                  .setShown(p.printer.id, shown ?? true),
            ),
          ),
      ],
    );
  }
}

class _WallRail extends ConsumerWidget {
  const _WallRail({required this.onSettings, required this.onExpand});

  final VoidCallback onSettings;
  final VoidCallback onExpand;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = DashTokens.of(context);
    final l10n = AppLocalizations.of(context);
    final faults = ref.watch(wallFaultsProvider).length;
    final queued = ref.watch(queueProvider).value?.length ?? 0;
    return Container(
      width: WallScreen.railWidth,
      decoration: t.cardBox,
      padding: const EdgeInsets.symmetric(vertical: DashSpace.sm),
      child: Column(
        children: [
          // Read-only counts (D20): a new fault still shows here, and on its
          // tile, while the panel is collapsed.
          Semantics(
            label:
                '${l10n.hmsErrorsCount(faults)}, ${l10n.wallQueueCount(queued)}',
            excludeSemantics: true,
            child: Column(
              children: [
                const SizedBox(height: DashSpace.sm),
                _RailCount(
                  icon: Icons.error_outline_rounded,
                  count: faults,
                  color: faults > 0 ? t.danger : t.textSecondary,
                ),
                const SizedBox(height: DashSpace.lg),
                _RailCount(
                  icon: Icons.format_list_numbered_rounded,
                  count: queued,
                  color: t.textSecondary,
                ),
              ],
            ),
          ),
          const Spacer(),
          Divider(
            height: DashSpace.md,
            indent: DashSpace.lg,
            endIndent: DashSpace.lg,
            color: t.hairline,
          ),
          ..._panelButtons(
            context,
            settingsOpen: false,
            onSettings: onSettings,
            expanded: false,
            onToggle: onExpand,
          ),
        ],
      ),
    );
  }
}

class _RailCount extends StatelessWidget {
  const _RailCount({
    required this.icon,
    required this.count,
    required this.color,
  });

  final IconData icon;
  final int count;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final t = DashTokens.of(context);
    return Column(
      children: [
        Icon(icon, size: DashIcon.lg, color: color),
        const SizedBox(height: DashSpace.xs),
        // The count rolls and its colour moves, so a fault arriving while the
        // panel is folded is seen on the rail.
        TweenAnimationBuilder<Color?>(
          tween: ColorTween(end: color),
          duration: DashMotion.of(context, DashMotion.tint),
          builder: (context, colour, _) => DashRollingText(
            '$count',
            style: t.monoValue.copyWith(color: colour),
          ),
        ),
      ],
    );
  }
}
