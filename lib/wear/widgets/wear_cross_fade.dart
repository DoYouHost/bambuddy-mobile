import 'package:material_ui/material_ui.dart';

import '../../core/theme/dash_theme.dart';

/// A label or an icon that changes in place — Pause becoming Resume once the
/// printer has paused — crossing over instead of being replaced in a frame.
///
/// [value] decides when it changes: an unchanged one does not move at all. The
/// size follows the new child over the same time, and the outgoing one is laid
/// out out of the way. Left in the same stack, the pair stays as wide as the
/// wider of the two until the fade ends and then snaps to the new width, which
/// moves everything centred beside it ("Pause" to "Fortsetzen" is five
/// characters).
class WearCrossFade extends StatelessWidget {
  const WearCrossFade({super.key, required this.value, required this.child});

  final Object value;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final duration = DashMotion.of(context, DashMotion.tint);
    return LayoutBuilder(
      builder: (context, constraints) {
        final swap = AnimatedSwitcher(
          duration: duration,
          layoutBuilder: (current, previous) => Stack(
            alignment: Alignment.center,
            clipBehavior: Clip.none,
            children: [
              for (final old in previous)
                Positioned.fill(
                  // The room the parent offers, not infinity: a label that was
                  // cut with an ellipsis is cut the same way on its way out.
                  child: OverflowBox(
                    maxWidth: constraints.maxWidth,
                    child: old,
                  ),
                ),
              ?current,
            ],
          ),
          child: KeyedSubtree(key: ValueKey(value), child: child),
        );
        // Not for a zero duration: `AnimatedSize` finishes inside its own
        // layout there, which Flutter asserts against, and with no time there
        // is nothing to animate.
        return duration == Duration.zero
            ? swap
            : AnimatedSize(
                duration: duration,
                curve: DashMotion.curve,
                child: swap,
              );
      },
    );
  }
}
