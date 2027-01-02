import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:app_diagnostics/app_diagnostics.dart';
import '../../core/format/datetime_format.dart';
import '../../core/models/archive_stats.dart';
import '../../core/theme/dash_theme.dart';
import '../../l10n/app_localizations.dart';
import '../common/dash_async.dart';
import '../common/pick_date_range.dart';
import '../common/section_card.dart';
import '../common/stat_row.dart';
import 'stats_common.dart';
import 'stats_motion.dart';
import 'stats_providers.dart';
import 'stats_sections.dart';

/// Archive statistics screen (full screen, pushed from Dashboard drawer).
///
/// Parity with web version: top cards (Quick Stats, success rate, time accuracy)
/// from `GET /archives/stats`; rich widgets (heatmap, records, trends, histograms)
/// computed client-side from `GET /archives/slim`; failure analysis from
/// `GET /archives/analysis/failures`.
class StatisticsScreen extends ConsumerStatefulWidget {
  const StatisticsScreen({super.key});

  @override
  ConsumerState<StatisticsScreen> createState() => _StatisticsScreenState();
}

class _StatisticsScreenState extends ConsumerState<StatisticsScreen> {
  final _motion = StatsMotion();

  /// A pull to refresh has its own indicator: the thin bar is for a new range
  /// or user, and for what is still loading when the pull has ended. (The
  /// pull's own load of the figures reads as a reload to Riverpod, so it needs
  /// telling apart.)
  bool _pulling = false;

  @override
  void dispose() {
    _motion.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final stats = ref.watch(statsProvider);
    final filter = ref.watch(statsFilterProvider);
    // A new range or user keeps the figures of the old one on screen while the
    // new ones load, so they can move to them; the thin bar is the sign of it.
    // A failed load asked again shows the spinner, not a bar over the failure:
    // the retry button must look like it did something.
    // The list behind the computed cards is only asked for, and so only
    // watched here, once there is a body to show.
    final hasBody =
        !stats.hasError && stats.hasValue && !stats.requireValue.isEmpty;
    final slimReloading =
        hasBody &&
        ref.watch(
          // A new range reloads it; a refresh (the pull invalidates it) asks
          // again. After a failure the strip spinner shows instead.
          archiveSlimProvider.select(
            (s) => (s.isReloading || s.isRefreshing) && !s.hasError,
          ),
        );
    final reloading =
        !_pulling &&
        !stats.hasError &&
        (stats.isReloading || stats.isRefreshing || slimReloading);

    return DashBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: dashAppBar(
          context,
          title: l10n.statsTitle,
          actions: [
            _UserFilterMenu(filter: filter),
            _RangeMenu(filter: filter),
          ],
        ),
        body: StatsMotionScope(
          motion: _motion,
          child: Stack(
            children: [
              RefreshIndicator(
                onRefresh: () async {
                  setState(() => _pulling = true);
                  try {
                    ref.invalidate(archiveSlimProvider);
                    ref.invalidate(failureAnalysisProvider);
                    ref.invalidate(supplierStatsProvider);
                    ref.invalidate(materialNumberStatsProvider);
                    await ref.read(statsProvider.notifier).refresh();
                  } finally {
                    if (mounted) setState(() => _pulling = false);
                  }
                },
                child: dashAsync(
                  context,
                  stats,
                  onRetry: () => ref.read(statsProvider.notifier).refresh(),
                  fallbackMessage: l10n.statsLoadFailed,
                  scrollableError: true,
                  skipLoadingOnReload: _pulling || !stats.hasError,
                  skipLoadingOnRefresh: _pulling || !stats.hasError,
                  data: (data) => _StatsBody(data: data),
                ),
              ),
              if (reloading)
                const Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  child: LinearProgressIndicator(),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// "Filter by user" menu in AppBar. Hidden entirely when [statsUsersProvider]
/// comes back empty — either no users to pick from, or the server refused both
/// user listings to this identity (see [statsUsersProvider]).
class _UserFilterMenu extends ConsumerWidget {
  const _UserFilterMenu({required this.filter});

  final StatsFilter filter;

  /// Menu value for "All users", which the filter itself stores as `null`.
  ///
  /// It cannot be `null` here. `PopupMenuButton` resolves its menu route with
  /// `null` on dismissal and has no way to tell that apart from an item whose
  /// value *is* null, so it calls `onCanceled` for both — a `value: null` row
  /// is simply unpickable, which left "All users" unreachable once any user had
  /// been chosen. `-1` is taken: it is the server's own "no user" filter.
  static const _allUsers = -2;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final users = ref.watch(statsUsersProvider).value ?? const [];
    if (users.isEmpty) return const SizedBox.shrink();

    String labelFor(int? id) {
      if (id == null) return l10n.statsAllUsers;
      if (id == -1) return l10n.statsNoUser;
      for (final u in users) {
        if (u.id == id) return u.username;
      }
      return '?';
    }

    return logTag(
      'stats.user_filter',
      PopupMenuButton<int>(
        icon: Icon(
          Icons.people_outline,
          color: DashTokens.of(context).textSecondary,
        ),
        tooltip: labelFor(filter.createdById),
        initialValue: filter.createdById ?? _allUsers,
        onSelected: (id) => ref
            .read(statsFilterProvider.notifier)
            .setCreatedById(id == _allUsers ? null : id),
        // Tagging the item's child, not the item: a `PopupMenuItem` wrapped in
        // `Semantics` is no longer a `PopupMenuEntry`. Which user was picked is
        // not logged — that is the user's data, and one id per menu is enough.
        itemBuilder: (context) => [
          PopupMenuItem(
            value: _allUsers,
            child: logTag('stats.user_filter.all', Text(l10n.statsAllUsers)),
          ),
          PopupMenuItem(
            value: -1,
            child: logTag('stats.user_filter.none', Text(l10n.statsNoUser)),
          ),
          const PopupMenuDivider(),
          for (final u in users)
            PopupMenuItem(
              value: u.id,
              child: logTag('stats.user_filter.user', Text(u.username)),
            ),
        ],
      ),
    );
  }
}

/// Time range picker menu in AppBar. `custom` opens date range picker.
class _RangeMenu extends ConsumerWidget {
  const _RangeMenu({required this.filter});

  final StatsFilter filter;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    return logTag(
      'stats.range',
      PopupMenuButton<StatsRange>(
        icon: Icon(
          Icons.date_range,
          color: DashTokens.of(context).textSecondary,
        ),
        tooltip: statsRangeLabel(l10n, filter.range),
        initialValue: filter.range,
        onSelected: (range) async {
          if (range == StatsRange.custom) {
            final picked = await pickDateRange(
              context,
              initial: filter.from != null && filter.to != null
                  ? DateTimeRange(start: filter.from!, end: filter.to!)
                  : null,
            );
            if (picked != null) {
              ref
                  .read(statsFilterProvider.notifier)
                  .setCustom(picked.start, picked.end);
            }
            return;
          }
          ref.read(statsFilterProvider.notifier).setRange(range);
        },
        // The range is ours, not the user's, so the chosen one can be named.
        itemBuilder: (context) => [
          for (final r in StatsRange.values)
            PopupMenuItem(
              value: r,
              child: logTag(
                'stats.range.${r.name}',
                Text(statsRangeLabel(l10n, r)),
              ),
            ),
        ],
      ),
    );
  }
}

class _StatsBody extends ConsumerWidget {
  const _StatsBody({required this.data});

  final ArchiveStats data;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final t = DashTokens.of(context);

    if (data.isEmpty) {
      return ListView(
        children: [
          SizedBox(
            height: MediaQuery.sizeOf(context).height * 0.6,
            child: _Centered(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.bar_chart_outlined,
                    size: DashIcon.xxl,
                    color: t.textTertiary,
                  ),
                  const SizedBox(height: DashSpace.md),
                  Text(
                    l10n.statsEmpty,
                    style: TextStyle(
                      fontFamily: DashTokens.fontUi,
                      color: t.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      );
    }

    final fmt = DateTimeFormats.of(context);
    final computed = ref.watch(statsComputedProvider);
    final motion = StatsMotion.of(context)..openWindow(context);

    // The first cards rise one after another while the window is open; a card
    // built later is simply there. Keyed, so a refresh that changes what sits
    // above a card does not hand it another card's state.
    Widget rising(String id, int place, Widget card) => DashRiseIn(
      key: ValueKey('stats_card_$id'),
      play: motion.entranceOpen,
      delay: DashMotion.stagger * place,
      child: card,
    );

    return ListView(
      padding: screenListPadding(context),
      children: [
        rising('overview', 0, _OverviewCard(data: data)),
        const SizedBox(height: DashSpace.md),
        rising('rates', 1, _RateCards(data: data)),
        const SizedBox(height: DashSpace.md),
        rising('failures', 2, const FailureAnalysisCard()),
        // Its own data, not the slim list's, so it does not wait for that.
        const SupplierStatsCard(),
        const MaterialNumberStatsCard(),
        // Rich widgets computed from slim list — wait for it to load.
        ...computed.when(
          loading: () => const [
            SizedBox(height: DashSpace.md),
            SizedBox(height: DashSize.d80, child: DashLoading()),
          ],
          error: (_, _) => const [],
          data: (c) => c.isEmpty
              ? const <Widget>[]
              : [
                  const SizedBox(height: DashSpace.md),
                  PrintActivityCard(data: c, fmt: fmt),
                  const SizedBox(height: DashSpace.md),
                  RecordsCard(data: c, fmt: fmt),
                  const SizedBox(height: DashSpace.md),
                  PrinterStatsCard(data: c),
                  const SizedBox(height: DashSpace.md),
                  FilamentTrendsHeader(stats: data),
                  const SizedBox(height: DashSpace.md),
                  UsageOverTimeCard(data: c, fmt: fmt),
                  const SizedBox(height: DashSpace.md),
                  // Per-print energy only reaches us from a 1.2.5.2 server, and
                  // only once energy tracking has recorded something.
                  if (c.hasEnergyData) ...[
                    EnergyOverTimeCard(data: c, fmt: fmt),
                    const SizedBox(height: DashSpace.md),
                  ],
                  ByMaterialCard(data: c),
                  const SizedBox(height: DashSpace.md),
                  SuccessByMaterialCard(data: c),
                  const SizedBox(height: DashSpace.md),
                  ColorDistributionCard(data: c),
                  const SizedBox(height: DashSpace.md),
                  DurationHistogramCard(data: c),
                  const SizedBox(height: DashSpace.md),
                  HabitsCard(data: c, fmt: fmt),
                  const SizedBox(height: DashSpace.md),
                  TimeOfDayCard(data: c, fmt: fmt),
                ],
        ),
      ],
    );
  }
}

// ── Overview (Quick Stats) ──────────────────────────────────────────────────

class _OverviewCard extends StatelessWidget {
  const _OverviewCard({required this.data});

  final ArchiveStats data;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final t = DashTokens.of(context);
    return SectionCard(
      icon: Icons.insights_outlined,
      title: l10n.statsOverview,
      child: Column(
        children: [
          StatRow(
            icon: Icons.view_in_ar_outlined,
            label: l10n.statsTotalPrints,
            value: '${data.totalPrints}',
          ),
          StatRow(
            icon: Icons.schedule,
            label: l10n.statsPrintTime,
            value: l10n.statsHours(fmtNum(data.totalPrintTimeHours)),
          ),
          StatRow(
            icon: Icons.inventory_2_outlined,
            label: l10n.statsFilamentUsed,
            value: fmtGrams(data.totalFilamentGrams),
          ),
          StatRow(
            icon: Icons.payments_outlined,
            label: l10n.statsFilamentCost,
            value: fmtNum(data.totalCost),
          ),
          StatRow(
            icon: Icons.bolt_outlined,
            label: l10n.statsEnergyUsed,
            value: '${fmtNum(data.totalEnergyKwh)} kWh',
          ),
          StatRow(
            icon: Icons.electrical_services,
            label: l10n.statsEnergyCost,
            value: fmtNum(data.totalEnergyCost),
          ),
          // Only once a printer has a wear rate, as on the web: without one
          // the row would read zero on every install forever.
          if (data.totalWearCost > 0)
            StatRow(
              icon: Icons.build_outlined,
              label: l10n.statsWearCost,
              value: fmtNum(data.totalWearCost),
            ),
          if (data.energyDataWarmingUp) ...[
            const SizedBox(height: DashSpace.sm),
            Row(
              children: [
                Icon(
                  Icons.hourglass_empty,
                  size: DashIcon.sm,
                  color: t.textTertiary,
                ),
                const SizedBox(width: DashSpace.sm),
                Expanded(
                  child: Text(l10n.statsEnergyWarmingUp, style: t.microSoft),
                ),
              ],
            ),
          ],
          Divider(height: DashSize.d24, color: t.hairline),
          StatRow(
            icon: Icons.summarize_outlined,
            label: l10n.statsTotalCost,
            value: fmtNum(
              data.totalCost + data.totalEnergyCost + data.totalWearCost,
            ),
          ),
        ],
      ),
    );
  }
}

// ── Success rate / Time accuracy (ring gauges) ────────────────────────────

/// The two gauges side by side, or one under the other where half the screen
/// no longer holds their titles and legends (large text, narrow window).
class _RateCards extends StatefulWidget {
  const _RateCards({required this.data});

  final ArchiveStats data;

  @override
  State<_RateCards> createState() => _RateCardsState();
}

class _RateCardsState extends State<_RateCards> {
  // The cards change parents when the layout flips (rotation, split screen);
  // keyed, their gauges carry on instead of starting over.
  final _successKey = GlobalKey();
  final _accuracyKey = GlobalKey();

  /// The narrowest window, per unit of text scale, that fits two cards.
  static const _sideBySideWidth = 340.0;

  /// Whether the longest word of either title fits half the screen: which word
  /// that is depends on the language ("Zeitgenauigkeit").
  bool _titlesFit(BuildContext context, double width) {
    final l10n = AppLocalizations.of(context);
    // Measured as `Text` will draw it, the system's spacing overrides included.
    final style = DefaultTextStyle.of(context).style
        .merge(DashTokens.of(context).titleSm)
        .copyWith(
          letterSpacing: MediaQuery.maybeLetterSpacingOverrideOf(context),
          wordSpacing: MediaQuery.maybeWordSpacingOverrideOf(context),
        );
    final room =
        (width - screenListPadding(context).horizontal - DashSpace.md) / 2 -
        SectionCard.titleInsetOf(context);
    return [l10n.statsSuccessRate, l10n.statsTimeAccuracy].every((title) {
      final painter = TextPainter(
        text: TextSpan(text: title, style: style),
        textDirection: Directionality.of(context),
        locale: Localizations.maybeLocaleOf(context),
        textScaler: MediaQuery.textScalerOf(context),
      )..layout();
      final longestWord = painter.minIntrinsicWidth;
      painter.dispose();
      return longestWord <= room;
    });
  }

  @override
  Widget build(BuildContext context) {
    // Never below 1: the ring does not shrink with the text.
    final scale = math.max(1.0, MediaQuery.textScalerOf(context).scale(1));
    final success = _SuccessRateCard(key: _successKey, data: widget.data);
    final accuracy = _TimeAccuracyCard(key: _accuracyKey, data: widget.data);
    final width = MediaQuery.sizeOf(context).width;
    if (width < _sideBySideWidth * scale || !_titlesFit(context, width)) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          success,
          const SizedBox(height: DashSpace.md),
          accuracy,
        ],
      );
    }
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(child: success),
          const SizedBox(width: DashSpace.md),
          Expanded(child: accuracy),
        ],
      ),
    );
  }
}

class _SuccessRateCard extends StatelessWidget {
  const _SuccessRateCard({super.key, required this.data});

  final ArchiveStats data;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final t = DashTokens.of(context);
    final rate = data.successRate;
    return SectionCard(
      icon: Icons.check_circle_outline,
      title: l10n.statsSuccessRate,
      child: SizedBox(
        width: double.infinity,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            RingGauge(
              percent: rate,
              color: _rateColor(t, rate),
              label: '${rate.round()}%',
            ),
            const SizedBox(height: DashSpace.md),
            LegendDot(
              rolling: true,
              color: t.accentGreen,
              text: l10n.statsSuccessful(data.successfulPrints),
            ),
            const SizedBox(height: DashSpace.xs),
            LegendDot(
              rolling: true,
              color: t.danger,
              text: l10n.statsFailed(data.failedPrints),
            ),
            const SizedBox(height: DashSpace.xs),
            LegendDot(
              rolling: true,
              color: t.accentOrange,
              text: l10n.statsCancelled(data.cancelledPrints),
            ),
          ],
        ),
      ),
    );
  }

  Color _rateColor(DashTokens t, double rate) {
    if (rate >= 90) return t.accentGreen;
    if (rate >= 70) return t.accentOrange;
    return t.danger;
  }
}

class _TimeAccuracyCard extends StatelessWidget {
  const _TimeAccuracyCard({super.key, required this.data});

  final ArchiveStats data;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final t = DashTokens.of(context);
    final acc = data.averageTimeAccuracy;
    return SectionCard(
      icon: Icons.speed,
      title: l10n.statsTimeAccuracy,
      child: SizedBox(
        width: double.infinity,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            RingGauge(
              percent: acc.clamp(0, 100).toDouble(),
              color: t.accentOrange,
              label: '${acc.round()}%',
            ),
            const SizedBox(height: DashSpace.md),
            Text(
              l10n.statsTimeAccuracyHint,
              textAlign: TextAlign.center,
              style: t.label,
            ),
          ],
        ),
      ),
    );
  }
}

// ── Shared ─────────────────────────────────────────────────────────────────

class _Centered extends StatelessWidget {
  const _Centered({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Center(child: child);
}
