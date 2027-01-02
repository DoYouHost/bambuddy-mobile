import 'dart:ui' show lerpDouble;

import 'package:flutter/foundation.dart' show listEquals, visibleForTesting;
import 'package:material_ui/material_ui.dart';

import '../../core/theme/dash_theme.dart';
import 'stats_motion.dart';

/// The cells of the activity heatmap, painted by one painter: [colors] runs
/// week by week, seven days to a week.
///
/// One painter rather than a widget per cell because the grid has up to 371
/// cells and the first showing animates all of them. The first time the card
/// with [id] is built its cells pop in along a diagonal from the top left; a
/// new set of colours of the same shape (a refresh with one more print) fades
/// each cell to its new colour. Another shape is a different grid and just
/// replaces it.
class HeatGrid extends StatefulWidget {
  const HeatGrid({
    super.key,
    required this.id,
    required this.weeks,
    required this.cell,
    required this.pitch,
    required this.colors,
  });

  final String id;
  final int weeks;

  /// Side of a cell, and the distance from one cell to the next.
  final double cell;
  final double pitch;
  final List<Color> colors;

  /// The whole wave, and the share of it one cell takes to pop.
  static const waveDuration = Duration(milliseconds: 1100);
  static const _popShare = 0.35;

  @override
  State<HeatGrid> createState() => _HeatGridState();
}

class _HeatGridState extends State<HeatGrid> with TickerProviderStateMixin {
  late final AnimationController _wave;
  late final AnimationController _tint;
  late final bool _play;
  bool _started = false;
  late List<Color> _from;
  late List<Color> _to;

  @override
  void initState() {
    super.initState();
    _wave = AnimationController(vsync: this, duration: HeatGrid.waveDuration);
    _tint = AnimationController(vsync: this, value: 1);
    _from = _to = widget.colors;
    _play = StatsMotion.of(context).claim(widget.id);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _tint.duration = DashMotion.of(context, DashMotion.tint);
    if (_started) {
      // The system setting came on mid-run: a new duration does not shorten it.
      if (DashMotion.reduced(context)) {
        if (!_wave.isCompleted) _wave.value = 1;
        if (!_tint.isCompleted) _tint.value = 1;
      }
      return;
    }
    _started = true;
    if (_play && !DashMotion.reduced(context)) {
      _wave.forward();
    } else {
      _wave.value = 1;
    }
  }

  @override
  void didUpdateWidget(HeatGrid old) {
    super.didUpdateWidget(old);
    if (listEquals(widget.colors, _to)) return;
    if (widget.weeks == old.weeks && widget.colors.length == _to.length) {
      _from = _shown();
      _to = widget.colors;
      _tint.forward(from: 0);
    } else {
      _from = _to = widget.colors;
      _tint.value = 1;
    }
  }

  List<Color> _shown() {
    final t = DashMotion.curve.transform(_tint.value);
    return [
      for (var i = 0; i < _to.length; i++) Color.lerp(_from[i], _to[i], t)!,
    ];
  }

  @override
  void dispose() {
    _wave.dispose();
    _tint.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => RepaintBoundary(
    child: CustomPaint(
      size: Size(widget.weeks * widget.pitch, 7 * widget.pitch),
      painter: HeatPainter(
        weeks: widget.weeks,
        cell: widget.cell,
        pitch: widget.pitch,
        radius: DashRadius.xs,
        from: _from,
        to: _to,
        wave: _wave,
        tint: _tint,
      ),
    ),
  );
}

@visibleForTesting
class HeatPainter extends CustomPainter {
  HeatPainter({
    required this.weeks,
    required this.cell,
    required this.pitch,
    required this.radius,
    required this.from,
    required this.to,
    required this.wave,
    required this.tint,
  }) : super(repaint: Listenable.merge([wave, tint]));

  final int weeks;
  final double cell;
  final double pitch;
  final double radius;
  final List<Color> from;
  final List<Color> to;
  final Animation<double> wave;
  final Animation<double> tint;

  @override
  void paint(Canvas canvas, Size size) {
    final p = wave.value;
    final mix = DashMotion.curve.transform(tint.value);
    final inset = (pitch - cell) / 2;
    final paint = Paint();
    for (var w = 0; w < weeks; w++) {
      for (var d = 0; d < 7; d++) {
        final i = w * 7 + d;
        if (i >= to.length) return;
        // Where the cell sits along the diagonal, 0 at the top left.
        final place = (w + d / 7) / weeks;
        final pop = p >= 1
            ? 1.0
            : DashMotion.enterCurve.transform(
                ((p - place * (1 - HeatGrid._popShare)) / HeatGrid._popShare)
                    .clamp(0.0, 1.0),
              );
        if (pop <= 0) continue;
        final colour = mix >= 1 ? to[i] : Color.lerp(from[i], to[i], mix)!;
        paint.color = colour.withValues(alpha: colour.a * pop);
        final scale = lerpDouble(0.4, 1, pop)!;
        final side = cell * scale;
        final centre = Offset(
          w * pitch + inset + cell / 2,
          d * pitch + inset + cell / 2,
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(center: centre, width: side, height: side),
            Radius.circular(radius),
          ),
          paint,
        );
      }
    }
  }

  @override
  bool shouldRepaint(HeatPainter old) =>
      old.weeks != weeks ||
      old.radius != radius ||
      old.cell != cell ||
      old.pitch != pitch ||
      !listEquals(old.from, from) ||
      !listEquals(old.to, to);
}
