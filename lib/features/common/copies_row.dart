import 'package:dash_kit/dash_kit.dart';
import 'package:flutter/widgets.dart';

import '../../core/theme/dash_theme.dart';
import '../../l10n/app_localizations.dart';

/// How many copies, from 1 to [max]: the label and its stepper on one line.
class CopiesRow extends StatelessWidget {
  const CopiesRow({
    super.key,
    required this.label,
    required this.value,
    required this.max,
    required this.onChanged,
    required this.lessId,
    required this.moreId,
  });

  final String label;
  final int value;
  final int max;
  final ValueChanged<int> onChanged;
  final String lessId;
  final String moreId;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Row(
      children: [
        Expanded(child: Text(label, style: DashTokens.of(context).body)),
        DashStepper(
          value: value,
          min: 1,
          max: max,
          onChanged: onChanged,
          lessTooltip: l10n.copiesLess,
          moreTooltip: l10n.copiesMore,
          lessId: lessId,
          moreId: moreId,
        ),
      ],
    );
  }
}
