import 'package:material_ui/material_ui.dart';

import '../../core/theme/dash_theme.dart';

/// The app's section card: a header (icon, title, optional control) over its
/// body.
class SectionCard extends StatelessWidget {
  const SectionCard({
    super.key,
    required this.icon,
    required this.title,
    required this.child,
    this.action,
    this.stackAction = false,
    this.iconAction = false,
    this.margin,
  });

  final IconData icon;
  final String title;
  final Widget child;
  final Widget? action;

  /// For an [action] that fills the width it is given (a `SegmentedButton`): at
  /// large text it goes under the title, spanning the card, instead of squeezing
  /// the title to nothing beside it.
  final bool stackAction;

  /// For an [action] that is a bare icon button: it is small enough to stay
  /// beside a title that wraps.
  final bool iconAction;

  /// For a list that does not space or inset its cards itself.
  final EdgeInsetsGeometry? margin;

  /// What a card's width loses before the title gets any: the padding, the icon
  /// and its gap, and the hairline on each side, which `Container` pads by too.
  static double titleInsetOf(BuildContext context) {
    // The theme grows icons with the text.
    final icon = IconTheme.of(context).applyTextScaling ?? false
        ? MediaQuery.textScalerOf(context).scale(DashIcon.md)
        : DashIcon.md;
    return DashSpace.lg + DashSpace.md + icon + DashSpace.sm + 2;
  }

  @override
  Widget build(BuildContext context) {
    final t = DashTokens.of(context);
    final heading = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: DashIcon.md, color: t.accentGreenInk),
        const SizedBox(width: DashSpace.sm),
        Flexible(child: Text(title, style: t.titleSm)),
      ],
    );
    return Container(
      margin: margin,
      padding: const EdgeInsets.fromLTRB(
        DashSpace.lg,
        DashSpace.md,
        DashSpace.md,
        DashSpace.md,
      ),
      decoration: t.cardBox,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (action case final action? when iconAction)
            Row(
              children: [
                Expanded(child: heading),
                const SizedBox(width: DashSpace.sm),
                action,
              ],
            )
          else if (action case final action?)
            // A button that no longer fits drops under the title, to the end.
            BesideOrBelow(
              label: heading,
              control: stackAction
                  ? action
                  : Align(
                      alignment: AlignmentDirectional.centerEnd,
                      child: action,
                    ),
            )
          else
            heading,
          const SizedBox(height: DashSpace.sm),
          child,
        ],
      ),
    );
  }
}
