import 'package:material_ui/material_ui.dart';

import '../../core/theme/dash_theme.dart';

/// Fades [sliver] back in from a dim when [viewKey] changes, so a filter does
/// not swap the rows in a single frame. The rows do not move and the ones that
/// leave are simply gone: animating their exit would hold the list at the old
/// height at large text sizes. Nothing plays on the first build or where the
/// system turned animations off.
///
/// [FilterFade.box] is the same dim over an ordinary widget, for a list that is
/// not a sliver (or that may be a spinner when the new view has not loaded yet).
class FilterFade extends StatefulWidget {
  const FilterFade({
    super.key,
    required this.viewKey,
    required Widget this.sliver,
  }) : child = null;

  const FilterFade.box({
    super.key,
    required this.viewKey,
    required Widget this.child,
  }) : sliver = null;

  final String viewKey;
  final Widget? sliver;
  final Widget? child;

  @override
  State<FilterFade> createState() => _FilterFadeState();
}

class _FilterFadeState extends State<FilterFade>
    with SingleTickerProviderStateMixin {
  /// Where the fade starts: dim enough to read as a change, not so dim that the
  /// text underneath looks like it is disappearing.
  static const _dimmed = 0.25;

  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: DashMotion.value,
    value: 1,
  );
  late final Animation<double> _opacity = _controller
      .drive(CurveTween(curve: DashMotion.curve))
      .drive(Tween<double>(begin: _dimmed, end: 1));

  // The system turning animations off under a dim that is running: let go of
  // it, or the list stays dim until the animation would have ended.
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (DashMotion.reduced(context) && _controller.value != 1) {
      _controller.value = 1;
    }
  }

  @override
  void didUpdateWidget(FilterFade old) {
    super.didUpdateWidget(old);
    if (old.viewKey != widget.viewKey && !DashMotion.reduced(context)) {
      _controller.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.sliver != null
      ? SliverFadeTransition(opacity: _opacity, sliver: widget.sliver)
      : FadeTransition(opacity: _opacity, child: widget.child);
}
