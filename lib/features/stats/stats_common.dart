import 'package:material_ui/material_ui.dart';

import 'package:app_diagnostics/app_diagnostics.dart';
import 'package:dash_kit/dash_kit.dart';
import '../../core/format/duration_format.dart';
import '../../core/theme/dash_theme.dart';
import '../../l10n/app_localizations.dart';
import '../common/progress_ring.dart';
import 'stats_computed.dart';

/// Metric chosen in "Weight / Prints / Time" toggles.
enum StatMetric { weight, prints, time }

extension StatMetricValue on StatMetric {
  /// Extract metric value from bucket [b].
  num of(StatBucket b) => switch (this) {
    StatMetric.weight => b.grams,
    StatMetric.prints => b.prints,
    StatMetric.time => b.seconds,
  };

  String label(AppLocalizations l) => switch (this) {
    StatMetric.weight => l.statsMetricWeight,
    StatMetric.prints => l.statsMetricPrints,
    StatMetric.time => l.statsMetricTime,
  };

  /// Formatted metric value for row label.
  String format(AppLocalizations l, num v) => switch (this) {
    StatMetric.weight => fmtGrams(v.toDouble()),
    StatMetric.prints => '${v.round()}',
    StatMetric.time => formatSeconds(l, v.round()),
  };
}

/// Section card with fixed header — common wrapper for all widgets.
class SectionCard extends StatelessWidget {
  const SectionCard({
    super.key,
    required this.title,
    required this.child,
    this.trailing,
    this.stackTrailing = false,
  });

  final String title;
  final Widget child;
  final Widget? trailing;

  /// For a [trailing] control that fills the width it is given (a
  /// `SegmentedButton`): at large text it goes under the title, spanning the
  /// card, instead of squeezing the title to nothing beside it.
  final bool stackTrailing;

  @override
  Widget build(BuildContext context) {
    final t = DashTokens.of(context);
    return Container(
      padding: const EdgeInsets.all(DashSpace.lg),
      decoration: t.cardBox,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (stackTrailing && trailing != null)
            BesideOrBelow(
              label: Text(title, style: t.titleSm),
              control: trailing!,
            )
          else
            Row(
              children: [
                Expanded(child: Text(title, style: t.titleSm)),
                ?trailing,
              ],
            ),
          const SizedBox(height: DashSpace.lg),
          child,
        ],
      ),
    );
  }
}

/// Metric toggle (Weight / Prints / Time) as compact SegmentedButton.
class MetricToggle extends StatelessWidget {
  const MetricToggle({super.key, required this.value, required this.onChanged});

  final StatMetric value;
  final ValueChanged<StatMetric> onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return SegmentedButton<StatMetric>(
      showSelectedIcon: false,
      style: const ButtonStyle(
        minimumSize: WidgetStatePropertyAll(Size(0, kMinInteractiveDimension)),
      ),
      segments: [
        for (final m in StatMetric.values)
          ButtonSegment(value: m, label: Text(m.label(l10n))),
      ],
      selected: {value},
      onSelectionChanged: (s) => onChanged(s.first),
    ).tagged('stats.metric');
  }
}

/// Ring gauge (0–100 percent) with label in center.
///
/// The first time it is built it stands at its value; a new value or colour
/// (another range) moves the arc there, and the label rolls its digits.
class RingGauge extends StatelessWidget {
  const RingGauge({
    super.key,
    required this.percent,
    required this.color,
    required this.label,
  });

  final double percent;
  final Color color;
  final String label;

  static const _ringStroke = 10.0;

  @override
  Widget build(BuildContext context) {
    final t = DashTokens.of(context);
    return SizedBox(
      width: DashSize.d112,
      height: DashSize.d112,
      child: TweenAnimationBuilder<double>(
        tween: Tween(end: percent.clamp(0, 100) / 100),
        duration: DashMotion.of(context, DashMotion.value),
        curve: DashMotion.curve,
        child: Center(child: DashRollingText(label, style: t.display)),
        builder: (context, shown, text) => TweenAnimationBuilder<Color?>(
          tween: ColorTween(end: color),
          duration: DashMotion.of(context, DashMotion.tint),
          child: text,
          builder: (context, tint, text) => CustomPaint(
            painter: ProgressRingPainter(
              value: shown,
              color: tint ?? color,
              track: t.gaugeTrack,
              stroke: _ringStroke,
            ),
            child: text,
          ),
        ),
      ),
    );
  }
}

/// Horizontal color-text legend (dot + label).
class LegendDot extends StatelessWidget {
  const LegendDot({
    super.key,
    required this.color,
    required this.text,
    this.rolling = false,
  });

  final Color color;
  final String text;

  /// For a count that changes with the range: its changed digits roll. A name
  /// stays plain, or two materials swapping places would roll their letters.
  final bool rolling;

  @override
  Widget build(BuildContext context) {
    final t = DashTokens.of(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: DashSize.d12,
          height: DashSize.d12,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: DashSpace.sm),
        Flexible(
          child: rolling
              ? DashRollingText(
                  text,
                  overflow: TextOverflow.ellipsis,
                  style: t.label.copyWith(color: t.textSecondary),
                )
              : Text(
                  text,
                  overflow: TextOverflow.ellipsis,
                  style: t.label.copyWith(color: t.textSecondary),
                ),
        ),
      ],
    );
  }
}

/// Duration histogram bucket labels (upper bounds — common PL/EN).
const durationBucketLabels = <String>[
  '<30min',
  '<1h',
  '<2h',
  '<4h',
  '<8h',
  '<12h',
  '<24h',
  '24h+',
];

/// Number to max 2 decimal places, no trailing zeros.
String fmtNum(num v) {
  final d = v.toDouble();
  if (d == d.roundToDouble()) return d.toStringAsFixed(0);
  return d.toStringAsFixed(2);
}

/// Filament: grams below 1 kg, otherwise kilograms.
String fmtGrams(double g) => g >= 1000
    ? '${(g / 1000).toStringAsFixed(2)} kg'
    : '${g.toStringAsFixed(0)} g';
