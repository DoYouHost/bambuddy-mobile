import 'package:dash_kit/dash_kit.dart';
import 'package:material_ui/material_ui.dart';

import '../wear_theme.dart';

/// A row you tap, as a Wear Material 3 tonal button with a second line: its
/// height, inset and the two label styles. A row with no [onTap] is read, not
/// pressed.
class WearRow extends StatelessWidget {
  const WearRow({
    super.key,
    required this.title,
    required this.lines,
    this.onTap,
    this.leading,
    this.trailing,
    this.color = wearSurface,
    this.border,
  });

  final String title;

  /// Under the title.
  final List<Widget> lines;

  final VoidCallback? onTap;
  final Widget? leading;
  final Widget? trailing;
  final Color color;
  final Color? border;

  @override
  Widget build(BuildContext context) {
    // One radius for the fill and the splash: Material clips one and InkWell
    // the other.
    final radius = BorderRadius.circular(wearRadiusRow);
    return Material(
      color: color,
      shape: RoundedRectangleBorder(
        borderRadius: radius,
        side: border == null ? BorderSide.none : BorderSide(color: border!),
      ),
      child: InkWell(
        borderRadius: radius,
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: wearButtonHeight),
          child: Padding(
            padding: wearButtonPadding,
            child: Row(
              children: [
                if (leading != null) ...[
                  leading!,
                  const SizedBox(width: DashSpace.md),
                ],
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: wearButtonLabel,
                      ),
                      ...lines,
                    ],
                  ),
                ),
                ?trailing,
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// A row's second line, held to one line: wrapped, it costs a row of the face.
Widget wearRowLine(String text, {Color color = wearMuted}) => Text(
  text,
  maxLines: 1,
  overflow: TextOverflow.ellipsis,
  style: wearButtonSecondaryLabel.copyWith(color: color),
);
