import 'dart:io';

import 'package:material_ui/material_ui.dart';

import '../../core/theme/dash_theme.dart';
import '../../core/widget/widget_status.dart';
import '../../l10n/app_localizations.dart';
import '../dashboard/widgets/pause_marker.dart';

/// The home-screen widget as it will look, for its settings. The real one is
/// drawn by the launcher from `res/layout/widget_*.xml`; this follows those
/// layouts and reads the same snapshot, so a change there belongs here too.
class WidgetPreview extends StatelessWidget {
  const WidgetPreview.single({super.key, required this.printer})
    : fleet = null,
      printers = const [];

  const WidgetPreview.fleet({
    super.key,
    required this.fleet,
    required this.printers,
  }) : printer = null;

  final Map<String, dynamic>? printer;
  final Map<String, dynamic>? fleet;
  final List<Map<String, dynamic>> printers;

  /// As many as the list shows at its usual size.
  static const _rows = 3;

  @override
  Widget build(BuildContext context) {
    final t = DashTokens.of(context);
    final printer = this.printer;
    return Container(
      decoration: BoxDecoration(
        color: t.scaffold,
        borderRadius: BorderRadius.circular(DashRadius.xl),
      ),
      child: Container(
        padding: const EdgeInsets.all(DashSpace.md),
        decoration: t.cardBox,
        // The launcher's icons keep their size at any text size.
        child: IconTheme.merge(
          data: const IconThemeData(applyTextScaling: false),
          child: printer != null
              ? MergeSemantics(child: _Card(printer))
              : printers.isNotEmpty
              ? _list(t)
              : Text(
                  AppLocalizations.of(context).widgetNoPrinter,
                  style: t.titleSm,
                ),
        ),
      ),
    );
  }

  Widget _list(DashTokens t) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: DashSpace.sm,
    children: [
      Row(
        spacing: DashSpace.sm,
        children: [
          Expanded(child: _line(fleet?['title'], t.titleSm)),
          _line(fleet?['count'], t.microSoft),
        ],
      ),
      for (final p in printers.take(_rows))
        Container(
          padding: const EdgeInsets.all(DashSpace.sm),
          decoration: t.subCardBox(DashRadius.lg),
          child: MergeSemantics(child: _Row(p)),
        ),
    ],
  );
}

/// `WidgetPainter` drops the lesser texts from the same size on.
bool _big(BuildContext context) =>
    MediaQuery.textScalerOf(context).scale(1) > 1.5;

String _text(Object? value) => value is String ? value : '';

Text _line(Object? text, TextStyle style) => Text(
  _text(text),
  style: style,
  maxLines: 1,
  overflow: TextOverflow.ellipsis,
);

Color _ink(DashTokens t, Object? state) => switch (state) {
  WidgetStatus.paused => t.warningInk,
  WidgetStatus.error => t.dangerInk,
  WidgetStatus.offline => t.textTertiary,
  _ => t.accentInk,
};

Widget _glyph(DashTokens t, Object? state) {
  final ink = _ink(t, state);
  return DashIconTile(
    icon: switch (state) {
      WidgetStatus.paused => Icons.pause,
      WidgetStatus.error => Icons.warning_amber_rounded,
      WidgetStatus.offline => Icons.print_disabled_outlined,
      _ => Icons.print_outlined,
    },
    size: DashSize.d40,
    radius: DashRadius.md,
    iconSize: DashIcon.md,
    ink: ink,
    fill: ink.withValues(alpha: DashAlpha.wash),
  );
}

Widget _bar(DashTokens t, Map<String, dynamic> printer) => PauseTick(
  fraction: (printer['pauseAt'] as num?)?.toDouble(),
  barHeight: DashSize.d8,
  child: DashProgressBar(
    value: (printer['progress'] as num? ?? 0) / 100,
    height: DashSize.d8,
    color: _ink(t, printer['state']),
  ),
);

Widget _pause(DashTokens t, Map<String, dynamic> printer) => Row(
  mainAxisSize: MainAxisSize.min,
  spacing: DashSpace.xs,
  children: [
    Icon(Icons.pause_circle_outline, size: DashIcon.xs, color: t.accentBlueInk),
    _line(printer['pause'], t.microSoft.copyWith(color: t.accentBlueInk)),
  ],
);

// `COVER_GROUND` and `COVER_ZOOM` of `WidgetPainter`.
const _coverGround = Color(0xFFDDE3DE);
const _coverZoom = 1.2;

class _Card extends StatelessWidget {
  const _Card(this.printer);

  final Map<String, dynamic> printer;

  @override
  Widget build(BuildContext context) {
    final t = DashTokens.of(context);
    final big = _big(context);
    final state = printer['state'];
    final error = _text(printer['error']);
    // On the home screen an idle printer has a joke here instead of nothing.
    final rest = error.isNotEmpty
        ? error
        : _text(printer[big ? 'word' : 'file']);
    return Semantics(
      label: _text(printer['label']),
      child: ExcludeSemantics(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: DashSpace.sm,
          children: [
            Row(
              spacing: DashSpace.md,
              children: [
                _glyph(t, state),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _line(printer['name'], t.titleSm),
                      if (!big)
                        _line(
                          printer['word'],
                          t.microSoft.copyWith(
                            color: state == WidgetStatus.idle
                                ? null
                                : _ink(t, state),
                          ),
                        ),
                    ],
                  ),
                ),
                Container(
                  width: DashSize.d48,
                  height: DashSize.d48,
                  decoration: t.subCardBox(DashRadius.md),
                  child: Icon(Icons.qr_code_scanner, color: t.accentInk),
                ),
              ],
            ),
            if (printer['active'] == true)
              _withCover(
                big: big,
                child: _job(t, big: big, error: error),
              )
            else if (rest.isNotEmpty)
              _withCover(
                big: big,
                child: Text(
                  rest,
                  style: t.body,
                  maxLines: big ? 2 : 3,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _withCover({required bool big, required Widget child}) {
    final cover = _text(printer['cover']);
    return Row(
      children: [
        if (!big && cover.isNotEmpty)
          Image.file(
            File(cover),
            fit: BoxFit.cover,
            // The ground and the gap come with the picture: without one the
            // widget gives the words the whole row.
            errorBuilder: (_, _, _) => const SizedBox.shrink(),
            frameBuilder: (_, image, _, _) => Padding(
              padding: const EdgeInsetsDirectional.only(end: DashSpace.md),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(DashRadius.md),
                child: ColoredBox(
                  color: _coverGround,
                  child: SizedBox.square(
                    dimension: DashSize.d72,
                    child: Transform.scale(scale: _coverZoom, child: image),
                  ),
                ),
              ),
            ),
          ),
        Expanded(child: child),
      ],
    );
  }

  Widget _job(DashTokens t, {required bool big, required String error}) {
    final danger = t.microSoft.copyWith(color: t.dangerInk);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: DashSpace.xs,
      children: [
        if (!big)
          error.isEmpty
              ? _line(printer['file'], t.body)
              : _line(error, t.body.copyWith(color: t.dangerInk)),
        Row(
          spacing: DashSpace.sm,
          children: [
            Expanded(child: _bar(t, printer)),
            _line(printer['percent'], t.monoValue),
          ],
        ),
        Row(
          spacing: DashSpace.sm,
          children: [
            Expanded(
              child: big && error.isNotEmpty
                  ? _line(error, danger)
                  : _line(printer[big ? 'end' : 'time'], t.microSoft),
            ),
            if (_text(printer['pause']).isNotEmpty)
              _pause(t, printer)
            else if (!big)
              _line(printer['layers'], t.microSoft),
          ],
        ),
      ],
    );
  }
}

class _Row extends StatelessWidget {
  const _Row(this.printer);

  final Map<String, dynamic> printer;

  @override
  Widget build(BuildContext context) {
    final t = DashTokens.of(context);
    final big = _big(context);
    final active = printer['active'] == true;
    final error = _text(printer['error']);
    return Semantics(
      label: _text(printer['label']),
      child: ExcludeSemantics(
        child: Row(
          spacing: DashSpace.md,
          children: [
            _glyph(t, printer['state']),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: DashSpace.xs,
                children: [
                  Row(
                    spacing: DashSpace.sm,
                    children: [
                      Expanded(child: _line(printer['name'], t.titleSm)),
                      if (!big && _text(printer['pause']).isNotEmpty)
                        _pause(t, printer),
                    ],
                  ),
                  if (active)
                    _bar(t, printer)
                  else if (!big)
                    _line(
                      error.isEmpty ? printer['word'] : error,
                      t.microSoft.copyWith(
                        color: error.isEmpty ? null : t.dangerInk,
                      ),
                    ),
                ],
              ),
            ),
            if (active)
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  _line(printer['percent'], t.monoValue),
                  if (!big) _line(printer['end'], t.microSoft),
                ],
              ),
          ],
        ),
      ),
    );
  }
}
