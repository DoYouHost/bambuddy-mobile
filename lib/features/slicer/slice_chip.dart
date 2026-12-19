import 'package:material_ui/material_ui.dart';

import '../../core/theme/dash_theme.dart';

/// A small tinted label on a row of the Slice form: "Tuned", "2 changed".
class SliceChip extends StatelessWidget {
  const SliceChip(this.label, this.ink, {super.key});

  final String label;
  final Color ink;

  @override
  Widget build(BuildContext context) {
    final t = DashTokens.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: DashSpace.sm),
      decoration: BoxDecoration(
        color: ink.withValues(alpha: DashAlpha.faint),
        borderRadius: BorderRadius.circular(DashRadius.pill),
      ),
      child: Text(label, style: t.bodyPlain.copyWith(color: ink)),
    );
  }
}
