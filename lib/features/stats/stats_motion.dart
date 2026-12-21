import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../core/theme/dash_theme.dart';

/// What the statistics screen plays when a card is shown for the first time.
///
/// Two rules, both from the archive and the dashboard: the cards of the first
/// screenful rise while the entrance window is open, and a chart draws itself
/// once, the first time it is built. A card that comes back after the list
/// dropped it, or after a pull to refresh, is simply there — the screen is a
/// lazy list, so "built" is also "about to be seen".
class StatsMotion {
  StatsMotion() : _idle = false;

  /// What a widget outside the screen gets: nothing plays.
  StatsMotion._idle() : _idle = true;

  static final _none = StatsMotion._idle();

  static const entranceWindow = Duration(seconds: 1);

  final bool _idle;
  bool _entranceOpen = true;
  Timer? _closing;
  final _seen = <String>{};

  /// Whether a card built now rises with the first screenful.
  bool get entranceOpen => !_idle && _entranceOpen;

  /// Starts the entrance window, once, when the screen is the one on top.
  void openWindow(BuildContext context) {
    if (_idle || !TickerMode.valuesOf(context).enabled) return;
    _closing ??= Timer(entranceWindow, () => _entranceOpen = false);
  }

  /// True the first time [id] asks, false after: whether this card draws itself.
  bool claim(String id) => !_idle && _seen.add(id);

  void dispose() => _closing?.cancel();

  static StatsMotion of(BuildContext context) =>
      context.getInheritedWidgetOfExactType<StatsMotionScope>()?.motion ??
      _none;
}

class StatsMotionScope extends InheritedWidget {
  const StatsMotionScope({
    super.key,
    required this.motion,
    required super.child,
  });

  final StatsMotion motion;

  // The handle never changes and nothing rebuilds from it: a card reads it
  // once, when it is built.
  @override
  bool updateShouldNotify(StatsMotionScope oldWidget) => false;
}

/// How a first showing uncovers its child.
enum StatsReveal {
  /// Left to right, as a line is drawn.
  fromLeft,

  /// Clockwise from twelve o'clock, as a ring is drawn.
  clockwise,
}

/// Uncovers [child] once, the first time the card with this [id] is built, and
/// leaves it untouched afterwards: when it ends the clip is switched off, not
/// removed, so the chart inside keeps its state.
class StatsRevealIn extends StatefulWidget {
  const StatsRevealIn({
    super.key,
    required this.id,
    required this.reveal,
    required this.child,
  });

  final String id;
  final StatsReveal reveal;
  final Widget child;

  static const duration = Duration(milliseconds: 900);

  @override
  State<StatsRevealIn> createState() => _StatsRevealInState();
}

class _StatsRevealInState extends State<StatsRevealIn>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _eased;
  late final bool _play;
  bool _started = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: StatsRevealIn.duration,
    );
    _eased = _controller.drive(CurveTween(curve: DashMotion.curve));
    _play = StatsMotion.of(context).claim(widget.id);
  }

  // The system setting is read from the context, which `initState` may not do.
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) {
      if (DashMotion.reduced(context) && !_controller.isCompleted) {
        _controller.value = 1;
      }
      return;
    }
    _started = true;
    if (_play && !DashMotion.reduced(context)) {
      _controller.forward();
    } else {
      _controller.value = 1;
    }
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
    builder: (context, child) => ClipPath(
      clipper: _RevealClipper(widget.reveal, _eased),
      clipBehavior: _controller.isCompleted ? Clip.none : Clip.hardEdge,
      child: child,
    ),
  );
}

class _RevealClipper extends CustomClipper<Path> {
  _RevealClipper(this.reveal, this.progress) : super(reclip: progress);

  final StatsReveal reveal;
  final Animation<double> progress;

  @override
  Path getClip(Size size) {
    final p = progress.value.clamp(0.0, 1.0);
    switch (reveal) {
      case StatsReveal.fromLeft:
        return Path()
          ..addRect(Rect.fromLTWH(0, 0, size.width * p, size.height));
      case StatsReveal.clockwise:
        final centre = size.center(Offset.zero);
        // A wedge from the centre reaching past the corners.
        final reach = size.longestSide;
        return Path()
          ..moveTo(centre.dx, centre.dy)
          ..arcTo(
            Rect.fromCircle(center: centre, radius: reach),
            -math.pi / 2,
            2 * math.pi * p,
            false,
          )
          ..close();
    }
  }

  @override
  bool shouldReclip(_RevealClipper old) =>
      old.reveal != reveal || old.progress != progress;
}

/// A progress bar that grows from empty the first time it is built ([grow]),
/// after [delay], and moves to a new value on a change. `DashProgressBar` does
/// the second, and starts every bar at its value, so it cannot do the first.
class GrowingBar extends StatefulWidget {
  const GrowingBar({
    super.key,
    required this.value,
    required this.height,
    this.color,
    this.grow = false,
    this.delay = Duration.zero,
  });

  /// 0–1.
  final double value;
  final double height;
  final Color? color;

  /// Read once, when the bar is built: later changes of it do nothing.
  final bool grow;
  final Duration delay;

  @override
  State<GrowingBar> createState() => _GrowingBarState();
}

class _GrowingBarState extends State<GrowingBar>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late double _from;
  late double _to;
  Timer? _waiting;
  bool _started = false;

  double get _shown =>
      _from + (_to - _from) * DashMotion.curve.transform(_controller.value);

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this);
    _to = widget.value;
    _from = widget.grow ? 0 : widget.value;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _controller.duration = DashMotion.of(context, DashMotion.value);
    if (DashMotion.reduced(context) && _started) {
      // The system setting came on while the bar waited for its row or grew:
      // a new duration does not shorten a run that has begun.
      _waiting?.cancel();
      if (!_controller.isCompleted) _controller.value = 1;
    }
    if (_started) return;
    _started = true;
    if (_from == _to) {
      _controller.value = 1;
    } else if (widget.delay == Duration.zero || DashMotion.reduced(context)) {
      _controller.forward();
    } else {
      _waiting = Timer(widget.delay, _controller.forward);
    }
  }

  @override
  void didUpdateWidget(GrowingBar old) {
    super.didUpdateWidget(old);
    if (widget.value == _to) return;
    _waiting?.cancel();
    _from = _shown;
    _to = widget.value;
    _controller.forward(from: 0);
  }

  @override
  void dispose() {
    _waiting?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = DashTokens.of(context);
    return ClipRRect(
      borderRadius: BorderRadius.circular(DashRadius.xs),
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) => LinearProgressIndicator(
          value: _shown,
          minHeight: widget.height,
          backgroundColor: t.gaugeTrack,
          color: widget.color ?? t.accent,
          semanticsValue: '${(_to * 100).round()}%',
        ),
      ),
    );
  }
}
