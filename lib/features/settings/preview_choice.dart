import 'package:app_diagnostics/app_diagnostics.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/dash_theme.dart';

/// One choice of a few, drawn as a picture with its name and a line under it, so
/// the choice is made by looking. Checked and in a group for a reader: the
/// tile's own texts merge into its name (the picture excludes itself), and the
/// `InkWell` keeps the tap and the focus it brings, which a label of our own
/// would have replaced.
class PreviewChoiceTile extends StatelessWidget {
  const PreviewChoiceTile({
    super.key,
    required this.id,
    required this.preview,
    required this.title,
    required this.description,
    required this.selected,
    required this.onTap,
    this.maxPicture,
  });

  /// The diagnostic id of the control, see docs/20-logging-guide.md.
  final String id;
  final Widget preview;
  final String title;
  final String description;
  final bool selected;
  final VoidCallback onTap;

  /// The picture's widest: where the tile spans the settings column a picture
  /// of a whole phone would be a poster.
  final double? maxPicture;

  @override
  Widget build(BuildContext context) {
    final t = DashTokens.of(context);
    final radius = BorderRadius.circular(DashRadius.lg);
    final maxPicture = this.maxPicture;
    return logTag(
      id,
      MergeSemantics(
        child: Semantics(
          checked: selected,
          inMutuallyExclusiveGroup: true,
          child: Material(
            color: selected
                ? t.accent.withValues(alpha: DashAlpha.faint)
                : t.subCard,
            shape: RoundedRectangleBorder(
              borderRadius: radius,
              side: BorderSide(
                color: selected ? t.accent : t.subCardBorder,
                width: selected ? DashStroke.regular : DashStroke.hairline,
              ),
            ),
            child: InkWell(
              borderRadius: radius,
              onTap: onTap,
              child: Padding(
                padding: const EdgeInsets.all(DashSpace.md),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    maxPicture == null
                        ? preview
                        : ConstrainedBox(
                            constraints: BoxConstraints(maxWidth: maxPicture),
                            child: preview,
                          ),
                    const SizedBox(height: DashSpace.md),
                    Row(
                      children: [
                        Expanded(child: Text(title, style: t.titleSm)),
                        if (selected)
                          Icon(
                            Icons.check_circle,
                            size: DashIcon.md,
                            color: t.accentInk,
                          ),
                      ],
                    ),
                    const SizedBox(height: DashSpace.xs),
                    Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: Text(
                        description,
                        style: t.bodyPlain.copyWith(color: t.textSecondary),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The tiles of one choice: side by side while the descriptions fit under their
/// pictures, in a column at a large text size, where they would be a column of a
/// word a line.
class PreviewChoiceGroup extends StatelessWidget {
  const PreviewChoiceGroup({super.key, required this.tiles});

  final List<Widget> tiles;

  @override
  Widget build(BuildContext context) {
    if (dashLargeText(context)) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < tiles.length; i++) ...[
            if (i > 0) const SizedBox(height: DashSpace.md),
            tiles[i],
          ],
        ],
      );
    }
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < tiles.length; i++) ...[
            if (i > 0) const SizedBox(width: DashSpace.md),
            Expanded(child: tiles[i]),
          ],
        ],
      ),
    );
  }
}
