import 'package:app_diagnostics/app_diagnostics.dart';
import 'package:dash_kit/dash_kit.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/models/calibration_option.dart';
import '../../core/theme/dash_theme.dart';
import 'controller_controls.dart';
import 'scale_to_fit.dart';

/// A − / + row with the value between: plate, copies and the chamber target.
class PrintStepper extends StatelessWidget {
  const PrintStepper({
    super.key,
    required this.id,
    required this.label,
    required this.value,
    required this.onLess,
    required this.onMore,
    this.lessTooltip,
    this.moreTooltip,
  });

  final String id;
  final String label;
  final String value;
  final VoidCallback? onLess;
  final VoidCallback? onMore;
  final String? lessTooltip;
  final String? moreTooltip;

  @override
  Widget build(BuildContext context) {
    final t = DashTokens.of(context);
    Widget button(
      String suffix,
      IconData icon,
      VoidCallback? onTap,
      String? tip,
    ) {
      final b = logTag(
        '$id.$suffix',
        FilledButton(
          style: controllerButtonStyle(
            t,
            minimumSize: const Size.square(controllerButtonHeight),
            padding: EdgeInsets.zero,
          ),
          onPressed: onTap,
          child: Icon(icon, semanticLabel: tip),
        ),
      );
      return tip == null ? b : Tooltip(message: tip, child: b);
    }

    return Row(
      children: [
        button('less', Icons.remove_rounded, onLess, lessTooltip),
        Expanded(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(label, style: t.labelSoft, maxLines: 1),
              Text(
                value,
                style: t.titleSm,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
        button('more', Icons.add_rounded, onMore, moreTooltip),
      ],
    );
  }
}

/// A print option that changes by being tapped: its name, and its value at the
/// far end.
class PrintOptionRow extends StatelessWidget {
  const PrintOptionRow({
    super.key,
    required this.id,
    required this.label,
    required this.value,
    required this.onTap,
    this.on = false,
  });

  final String id;
  final String label;
  final String value;
  final bool on;

  /// Null disables the row.
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final t = DashTokens.of(context);
    final radius = BorderRadius.circular(DashSpace.md);
    return logTag(
      id,
      Material(
        color: on ? t.accent.withValues(alpha: DashAlpha.wash) : t.subCard,
        shape: RoundedRectangleBorder(
          borderRadius: radius,
          side: BorderSide(
            color: on
                ? t.accent.withValues(alpha: DashAlpha.outline)
                : t.subCardBorder,
          ),
        ),
        child: InkWell(
          borderRadius: radius,
          onTap: onTap,
          // A minimum: a language that names the option at length takes two lines.
          child: Container(
            constraints: const BoxConstraints(minHeight: printOptionHeight),
            alignment: Alignment.center,
            padding: const EdgeInsets.symmetric(horizontal: DashSpace.md),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    label,
                    style: t.bodyPlain,
                    // Three lines where a language names the option at length
                    // and the text is large (fr at 200 %); the row grows.
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: DashSpace.sm),
                Text(
                  value,
                  style: t.bodyBold.copyWith(color: on ? t.accentInk : null),
                  maxLines: 1,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Three of these and a fourth for the time fill the card on a phone.
const printOptionHeight = 48.0;

/// Auto, On, Off round again where the server can keep `auto`; On and Off where
/// it cannot, which is what the form's switch does too.
CalibrationOption nextCalibration(CalibrationOption now, bool triState) {
  if (!triState) {
    return now.asSwitch ? CalibrationOption.off : CalibrationOption.on;
  }
  return switch (now) {
    CalibrationOption.auto => CalibrationOption.on,
    CalibrationOption.on => CalibrationOption.off,
    CalibrationOption.off => CalibrationOption.auto,
  };
}

/// A [DashSegToggle] that stacks its choices from a large text size: a word
/// cannot wrap inside a segment, so a long one ("Übernehmen", "Desactivado")
/// would be cut. Same fill and tag as the toggle; each row is a 48 dp target.
class PrintSegments<T> extends StatelessWidget {
  const PrintSegments({
    super.key,
    required this.id,
    required this.selected,
    required this.segments,
    required this.onChanged,
  });

  final String id;
  final T selected;
  final List<DashSegment<T>> segments;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    if (!controllerLargeText(context)) {
      return DashSegToggle<T>(
        id: id,
        selected: selected,
        segments: segments,
        onChanged: onChanged,
      );
    }
    final t = DashTokens.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (i, seg) in segments.indexed) ...[
          if (i > 0) const SizedBox(height: DashSpace.sm),
          Material(
            color: seg.value == selected ? t.accent : t.groupCard,
            borderRadius: BorderRadius.circular(DashRadius.md),
            child: InkWell(
              borderRadius: BorderRadius.circular(DashRadius.md),
              onTap: () => onChanged(seg.value),
              child: Container(
                constraints: const BoxConstraints(minHeight: DashSize.d48),
                alignment: Alignment.center,
                padding: const EdgeInsets.symmetric(
                  horizontal: DashSpace.sm,
                  vertical: DashSpace.xs,
                ),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(DashRadius.md),
                  border: Border.all(
                    color: seg.value == selected
                        ? Colors.transparent
                        : t.groupCardBorder,
                  ),
                ),
                child: Text(
                  seg.label,
                  textAlign: TextAlign.center,
                  style: t.bodyBold.copyWith(
                    color: seg.value == selected ? t.onAccent : t.textPrimary,
                  ),
                ),
              ),
            ),
          ).tagged(id, selected: seg.value == selected),
        ],
      ],
    );
  }
}
