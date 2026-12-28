import 'package:material_ui/material_ui.dart';

import '../../core/theme/dash_theme.dart';

/// One figure of a summary card: icon and name, the value at the end of the
/// line, or under the name when the two do not fit (large text).
class StatRow extends StatelessWidget {
  const StatRow({
    super.key,
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final t = DashTokens.of(context);
    return MergeSemantics(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: DashSpace.sm),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, size: DashIcon.md, color: t.accentGreenInk),
            const SizedBox(width: DashSpace.md),
            Expanded(
              child: SizedBox(
                width: double.infinity,
                child: Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: DashSpace.md,
                  runSpacing: DashSpace.xs,
                  children: [
                    Text(label, style: t.body),
                    DashRollingText(value, style: t.monoTitle, maxLines: null),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
