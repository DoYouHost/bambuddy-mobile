import 'package:app_diagnostics/app_diagnostics.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/models/server_label_printer.dart';
import '../../core/theme/dash_theme.dart';
import '../../l10n/app_localizations.dart';
import '../../providers.dart';
import 'dash_async.dart';

/// [value] as a length field shows it: "40", "62.5".
String rollLengthText(double value) =>
    value == value.roundToDouble() ? '${value.round()}' : '$value';

/// The diagnostic ids of one sheet's [RollFields].
typedef RollFieldIds = ({
  String tape,
  String tapeOption,
  String length,
  String lengthFixed,
});

/// The tape of a roll label and how long each label is cut (server #3612);
/// die-cut labels have their own length.
class RollFields extends ConsumerWidget {
  const RollFields({
    super.key,
    required this.ids,
    required this.tape,
    required this.length,
    required this.onTape,
    required this.onLength,
  });

  final RollFieldIds ids;
  final String tape;

  /// What is typed; ignored for die-cut labels.
  final TextEditingController length;
  final ValueChanged<String> onTape;
  final ValueChanged<String> onLength;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = DashTokens.of(context);
    final l10n = AppLocalizations.of(context);
    final fixed = LabelTape.of(tape)?.lengthMm;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        dashCombo<String>(
          context,
          id: ids.tape,
          label: Text(l10n.labelRollMedia),
          textStyle: t.body,
          initialSelection: tape,
          onSelected: (v) {
            if (v != null && v != tape) onTape(v);
          },
          entries: [
            for (final item in labelTapes)
              if (item.id != labelTapeSince141 ||
                  item.id == tape ||
                  ref.watch(labelStock141Provider).orFalse)
                DropdownMenuEntry(
                  value: item.id,
                  label: item.label,
                  labelWidget: logTag(ids.tapeOption, Text(item.label)),
                ),
          ],
        ),
        const SizedBox(height: DashSpace.md),
        if (fixed != null)
          TextFormField(
            key: ValueKey(tape),
            initialValue: '$fixed',
            enabled: false,
            style: t.bodyStrong,
            decoration: dashFieldDecoration(t, labelText: l10n.labelRollLength),
          ).tagged(ids.lengthFixed)
        else
          TextField(
            controller: length,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            style: t.bodyStrong,
            decoration: dashFieldDecoration(t, labelText: l10n.labelRollLength)
                .copyWith(
                  errorMaxLines: 3,
                  errorText: parseRollLength(length.text) == null
                      ? l10n.labelRollLengthInvalid(
                          rollMinLengthMm.round(),
                          rollMaxLengthMm.round(),
                        )
                      : null,
                ),
            onChanged: onLength,
          ).tagged(ids.length),
      ],
    );
  }
}
