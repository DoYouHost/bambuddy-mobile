import 'package:app_diagnostics/app_diagnostics.dart';
import 'package:dash_kit/dash_kit.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/dash_theme.dart';
import '../../l10n/app_localizations.dart';

/// One answer of a [choiceDialog]: its name in the diagnostic log, what picking
/// it returns, and what it says it does.
typedef DialogChoice<T> = ({
  String id,
  T value,
  String title,
  String description,
});

/// Asks which of several things to do: a card for each, none of them put forward,
/// and Cancel. `null` on Cancel, the barrier and back. A yes/no question is
/// `confirmDialog`.
///
/// Cards rather than dialog actions: three buttons do not fit one row, and the
/// column the dialog makes of them reads as one answer and two afterthoughts.
Future<T?> choiceDialog<T>(
  BuildContext context, {
  required String title,
  required String message,
  required String cancelId,
  required List<DialogChoice<T>> choices,
}) => showDialog<T>(
  context: context,
  builder: (context) {
    final t = DashTokens.of(context);
    return AlertDialog(
      // Two cards at a large system font are taller than a small screen.
      scrollable: true,
      title: Text(title),
      content: SizedBox(
        width: double.maxFinite,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(message),
            const SizedBox(height: DashSpace.md),
            for (final choice in choices)
              TappableCard(
                id: choice.id,
                onTap: () => Navigator.of(context).pop(choice.value),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(choice.title, style: t.titleMd),
                          const SizedBox(height: DashSpace.xs),
                          Text(
                            choice.description,
                            style: t.labelSoft.copyWith(color: t.textSecondary),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: DashSpace.sm),
                    Icon(Icons.chevron_right, color: t.textTertiary),
                  ],
                ),
              ),
          ],
        ),
      ),
      actions: [
        logTag(
          cancelId,
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(AppLocalizations.of(context).cancel),
          ),
        ),
      ],
    );
  },
);
