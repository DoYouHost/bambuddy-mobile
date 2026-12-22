import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../core/theme/dash_theme.dart';

/// A tile's one-shot signal that something happened to it: a ring of light that
/// leaves the edge [pulses] times and fades, then stops.
///
/// It plays when [epoch] changes to a new non-zero value, so a tile that is
/// built already showing the event (a fault that was there before the wall
/// opened) stays quiet. It never loops: an always-on screen that redraws all
/// night for a glow nobody is watching is what docs/30-ui-primitives.md rules out.
class WallHalo extends StatefulWidget {
  const WallHalo({
    super.key,
    required this.epoch,
    required this.color,
    required this.child,
    this.pulses = 1,
    this.reach = DashSpace.md,
    this.blur = 0,
    this.pulse = DashMotion.enter,
    this.radius = DashRadius.xl,
  });

  final int epoch;
  final Color color;
  final int pulses;

  /// How far past the edge a pulse travels, in logical pixels.
  final double reach;
  final double blur;

  /// One pulse; the whole halo lasts [pulses] of them.
  final Duration pulse;
  final double radius;
  final Widget child;

  @override
  State<WallHalo> createState() => _WallHaloState();
}

class _WallHaloState extends State<WallHalo>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(vsync: this);

  @override
  void didUpdateWidget(WallHalo old) {
    super.didUpdateWidget(old);
    if (widget.epoch == old.epoch || widget.epoch == 0) return;
    if (DashMotion.reduced(context)) return;
    _controller.duration = widget.pulse * widget.pulses;
    _controller.forward(from: 0);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _controller,
    child: widget.child,
    // The same box whether or not a pulse is running: a tree that changed
    // shape when one started would build the tile again, camera stream and all.
    builder: (context, child) {
      final phase = (_controller.value * widget.pulses) % 1;
      final fade = 1 - Curves.easeOut.transform(phase);
      return DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(widget.radius),
          boxShadow: !_controller.isAnimating
              ? const []
              : [
                  BoxShadow(
                    color: widget.color.withValues(alpha: 0.6 * fade),
                    spreadRadius: widget.reach * math.min(1, phase * 1.2),
                    blurRadius: widget.blur,
                  ),
                ],
        ),
        child: child,
      );
    },
  );
}
