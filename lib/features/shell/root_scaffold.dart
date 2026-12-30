import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show ProviderListenable;
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';

import 'package:app_diagnostics/app_diagnostics.dart';
import '../../core/models/queue_item.dart';
import '../../core/theme/dash_theme.dart';
import '../../l10n/app_localizations.dart';
import '../../providers.dart';
import '../dashboard/providers.dart';
import '../maintenance/maintenance_providers.dart';
import '../links/external_links_providers.dart';
import '../pipelines/pipelines_providers.dart' show pipelinesSupportedProvider;
import '../queue/queue_providers.dart';
import '../tour/tour_beacon.dart';

/// Starts, once for the whole shell, every server answer a screen asks for the
/// moment it opens. Each fetch is lazy — so without this the first visit to
/// the file manager, an archive or the queue form spends its opening frames
/// unable to say whether a control exists. Warmed here, the answer is in
/// before any tab is reached.
///
/// Only answers something waits on: `/settings` behind every [serverGate], the
/// version behind every versioned [capabilityGate] (which then derives on the
/// frame it is read), a probe-backed gate that hides an entry point, and the
/// sidebar links, whose being empty is what hides the drawer's tile.
void warmServerAnswers(void Function(ProviderListenable<Object?>) keep) {
  keep(serverSettingsProvider);
  keep(serverVersionProvider);
  keep(pipelinesSupportedProvider);
  keep(externalLinksProvider);
}

/// The container of the five tabs: every one stays mounted, as in go_router's
/// own `IndexedStack`, and the screen changes by Material's fade through (the
/// pattern it names for a bottom navigation). `TickerMode` per branch is what
/// tells a screen it is out of sight.
Widget shellTabContainer(
  BuildContext context,
  StatefulNavigationShell shell,
  List<Widget> branches,
) => DashFadeThroughStack(index: shell.currentIndex, children: branches);

/// Main shell scaffold with the modernized ("2a") bottom navigation bar.
/// Displayed for all routes inside [StatefulShellRoute].
class RootScaffold extends ConsumerStatefulWidget {
  const RootScaffold({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  /// Branch index of the dashboard, the only tab that shows smart plugs.
  static const dashboardTab = 0;

  @override
  ConsumerState<RootScaffold> createState() => _RootScaffoldState();
}

class _RootScaffoldState extends ConsumerState<RootScaffold> {
  StatefulNavigationShell get navigationShell => widget.navigationShell;

  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _reportVisibleTab();
    // A subscription rather than a `read`: "change server" rebuilds the client
    // these are fetched through, and an unlistened provider is only marked
    // stale by that — it refetches on the next read, which is the cold first
    // screen all over again. A listener makes the rebuild eager. It is
    // `listenManual` rather than `watch` so the whole tab shell does not
    // rebuild every time a settings write lands.
    warmServerAnswers((answer) => ref.listenManual(answer, (_, _) {}));
    // A setting changed on the web while the app was away has no other way in:
    // the settings are read once and no socket frame announces a change.
    _lifecycle = AppLifecycleListener(
      onResume: () => refreshServerSettings(ref),
    );
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(RootScaffold oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.navigationShell.currentIndex !=
        navigationShell.currentIndex) {
      _reportVisibleTab();
    }
  }

  /// The tabs stay mounted ([shellTabContainer]), so a screen the user left is still mounted
  /// and its providers keep running. Nothing tells them they are off screen —
  /// this does, for the ones that poll.
  void _reportVisibleTab() {
    final onDashboard =
        navigationShell.currentIndex == RootScaffold.dashboardTab;
    // Deferred: a notifier must not be poked while the tree is building.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ref.read(dashboardWatchedProvider.notifier).setOnScreen(onDashboard);
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final t = DashTokens.of(context);

    // Badge count on "Queue" tab: only PENDING prints (pending/scheduled).
    final queueCount =
        ref.watch(queueProvider).value?.where((i) {
          final k = i.statusKind;
          return k == QueueItemStatusKind.pending ||
              k == QueueItemStatusKind.scheduled;
        }).length ??
        0;

    // Badge count on "Maintenance" tab: sum of overdue tasks from all printers.
    final maintenanceCount =
        ref
            .watch(maintenanceOverviewProvider)
            .value
            ?.fold<int>(0, (sum, o) => sum + o.dueCount) ??
        0;

    final index = navigationShell.currentIndex;
    void go(int i) => navigationShell.goBranch(i, initialLocation: i == index);

    final items = [
      _NavItem(
        icon: _svgIcon('assets/icons/printer_3d.svg'),
        label: l10n.navDashboard,
        selected: index == 0,
        tokens: t,
        onTap: () => go(0),
        id: 'nav.dashboard',
      ),
      _NavItem(
        icon: const Icon(Icons.list_outlined, size: DashIcon.lg),
        selectedIcon: const Icon(Icons.list, size: DashIcon.lg),
        label: l10n.navQueue,
        selected: index == 1,
        badge: queueCount,
        tokens: t,
        onTap: () => go(1),
        id: 'nav.queue',
      ),
      _NavItem(
        icon: const Icon(Icons.inventory_2_outlined, size: DashIcon.lg),
        selectedIcon: const Icon(Icons.inventory_2, size: DashIcon.lg),
        label: l10n.navArchive,
        selected: index == 2,
        tokens: t,
        onTap: () => go(2),
        id: 'nav.archive',
      ),
      _NavItem(
        icon: const Icon(Icons.build_outlined, size: DashIcon.lg),
        selectedIcon: const Icon(Icons.build, size: DashIcon.lg),
        label: l10n.navMaintenance,
        selected: index == 3,
        badge: maintenanceCount,
        tokens: t,
        onTap: () => go(3),
        id: 'nav.maintenance',
      ),
      _NavItem(
        icon: _svgIcon('assets/icons/filament_spool.svg'),
        label: l10n.navFilaments,
        selected: index == 4,
        tokens: t,
        onTap: () => go(4),
        id: 'nav.filaments',
      ),
    ];

    return DashBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        // Each branch has its own Scaffold with AppBar — shell body is the branch
        // widget directly, no extra wrapper.
        body: navigationShell,
        bottomNavigationBar: TourTarget(
          id: 'shell.nav',
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: t.navBar,
              border: Border(top: BorderSide(color: t.hairline)),
            ),
            // Reserve the system nav bar inset via viewPadding (constant, unlike
            // padding, which the keyboard collapses to 0) so the tab bar never
            // overlaps the system nav buttons while a field is focused. SafeArea
            // still guards the left/right edges (landscape notch).
            child: SafeArea(
              top: false,
              bottom: false,
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  DashSpace.sm,
                  DashSpace.md,
                  DashSpace.sm,
                  DashSpace.md + MediaQuery.of(context).viewPadding.bottom,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [for (final it in items) Expanded(child: it)],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// Icon from own SVG asset (Material lacks 3D-printer / spool glyphs). Color is
  /// applied by [_NavItem] via a wrapping IconTheme, so pass a plain glyph here.
  Widget _svgIcon(String asset) => _SvgGlyph(asset: asset);
}

/// SVG glyph that tints itself from the ambient [IconTheme] color, so it behaves
/// like a Material [Icon] inside [_NavItem].
class _SvgGlyph extends StatelessWidget {
  const _SvgGlyph({required this.asset});

  final String asset;

  @override
  Widget build(BuildContext context) {
    final color = IconTheme.of(context).color ?? const Color(0xFFFFFFFF);
    return SvgPicture.asset(
      asset,
      width: DashSize.d24,
      height: DashSize.d24,
      colorFilter: ColorFilter.mode(color, BlendMode.srcIn),
    );
  }
}

/// Single bottom-nav item: icon + label, green when selected, dimmed otherwise.
/// A non-null [badge] draws a small count in the top-right corner of the icon:
/// it pops in at one and out at zero.
///
/// The colour follows a change of tab over a tint, and where there is a filled
/// glyph (a [selectedIcon]) the outlined one gives way to it by a cross-fade;
/// where animations are off, both are at once.
class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.icon,
    required this.label,
    required this.selected,
    required this.tokens,
    required this.onTap,
    required this.id,
    this.selectedIcon,
    this.badge,
  });

  final Widget icon;
  final Widget? selectedIcon;
  final String label;
  final bool selected;
  final DashTokens tokens;
  final VoidCallback onTap;
  final int? badge;

  /// Name for the diagnostic log — the visible label is localized and is not
  /// recorded.
  final String id;

  @override
  Widget build(BuildContext context) {
    final tint = DashMotion.of(context, DashMotion.tint);
    final glyph = selected ? (selectedIcon ?? icon) : icon;
    return logTag(
      id,
      InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(DashRadius.lg),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: DashSpace.xs),
          child: TweenAnimationBuilder<Color?>(
            tween: ColorTween(
              end: selected ? tokens.accentGreenInk : tokens.textTertiary,
            ),
            duration: tint,
            curve: DashMotion.curve,
            builder: (context, shown, _) => Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox(
                  height: DashSize.d24,
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      IconTheme.merge(
                        // The 24 dp slot is fixed: a glyph that grew with the text
                        // would paint over the label under it.
                        data: IconThemeData(
                          color: shown,
                          size: DashIcon.lg,
                          applyTextScaling: false,
                        ),
                        // Only where there are two glyphs: a cross-fade of one glyph
                        // with itself dips to 75 % half way.
                        child: selectedIcon == null
                            ? glyph
                            : AnimatedSwitcher(
                                duration: tint,
                                child: KeyedSubtree(
                                  key: ValueKey(selected),
                                  child: glyph,
                                ),
                              ),
                      ),
                      if (badge != null)
                        Positioned(
                          top: -5,
                          right: -8,
                          child: _NavBadge(count: badge!, tokens: tokens),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: DashSpace.xs),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: DashTokens.fontUi,
                    fontSize: DashFontSize.micro,
                    fontWeight: selected
                        ? DashWeight.bold
                        : DashWeight.semibold,
                    color: shown,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The count on a tab: absent at zero, and popping in and out (scale and fade)
/// as it crosses it. The last count stays on screen while it leaves, since the
/// number that took it to zero is gone by then. A tab that has a count on its
/// first frame is drawn with it.
class _NavBadge extends StatefulWidget {
  const _NavBadge({required this.count, required this.tokens});

  final int count;
  final DashTokens tokens;

  @override
  State<_NavBadge> createState() => _NavBadgeState();
}

class _NavBadgeState extends State<_NavBadge>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: DashMotion.tint,
    value: widget.count > 0 ? 1 : 0,
  );
  late final Animation<double> _eased = _controller.drive(
    CurveTween(curve: DashMotion.enterCurve),
  );

  /// The count to draw: the last one above zero.
  late int _shown = widget.count;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _controller.duration = DashMotion.of(context, DashMotion.tint);
  }

  @override
  void didUpdateWidget(_NavBadge old) {
    super.didUpdateWidget(old);
    // The tab's colour tween builds this again every frame: only a new count
    // moves the badge.
    if (widget.count == old.count) return;
    if (widget.count > 0) {
      _shown = widget.count;
      _controller.forward();
    } else {
      _controller.reverse();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = widget.tokens;
    // Built once per count; only the fade and the scale follow the controller.
    final pill = Container(
      padding: const EdgeInsets.symmetric(horizontal: DashSpace.xs),
      constraints: const BoxConstraints(
        minWidth: DashSize.d16,
        minHeight: DashSize.d16,
      ),
      decoration: BoxDecoration(
        color: t.dangerInk,
        borderRadius: BorderRadius.circular(DashRadius.sm),
      ),
      child: Center(
        child: DashRollingText(
          '$_shown',
          style: TextStyle(
            fontFamily: DashTokens.fontUi,
            fontSize: DashFontSize.micro,
            fontWeight: DashWeight.bold,
            color: t.onDanger,
            height: DashLeading.snug,
          ),
        ),
      ),
    );
    return AnimatedBuilder(
      animation: _controller,
      child: pill,
      builder: (context, pill) {
        if (_controller.isDismissed) return const SizedBox.shrink();
        // A count on its way out is already out of semantics: the number that
        // took it to zero is no longer true.
        return ExcludeSemantics(
          excluding: widget.count == 0,
          child: FadeTransition(
            opacity: _eased,
            child: ScaleTransition(scale: _eased, child: pill),
          ),
        );
      },
    );
  }
}
