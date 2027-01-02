/// Turning and moving the objects of a model before a slice (server #3971): the
/// web's orientation panel (`SliceObjectOrientation.tsx`) on a screen of its own.
library;

import 'package:app_diagnostics/app_diagnostics.dart';
import 'package:app_util/app_util.dart';
import 'package:dash_kit/dash_kit.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/slicer/object_transform.dart';
import '../../core/theme/dash_theme.dart';
import '../../l10n/app_localizations.dart';
import '../../l10n/error_messages.dart';
import 'object_preview.dart';

/// The preview's share of the screen, and the bounds that keep it usable on a
/// short and on a tall one.
const _previewShare = 0.4;
const _previewMin = 160.0, _previewMax = 420.0;

/// Opens the editor. [onChanged] is told of every edit as it is made, so
/// leaving by any way keeps them.
Future<void> openObjectEditor(
  BuildContext context, {
  required ModelSource source,
  required int? plate,
  required Map<int, ObjectTransform> edits,
  required ValueChanged<Map<int, ObjectTransform>> onChanged,
  bool lockRotate = false,
  bool lockMove = false,
  bool copiesPlacement = false,
}) => Navigator.of(context).push<void>(
  MaterialPageRoute(
    builder: (_) => ObjectEditorScreen(
      source: source,
      plate: plate,
      edits: edits,
      onChanged: onChanged,
      lockRotate: lockRotate,
      lockMove: lockMove,
      copiesPlacement: copiesPlacement,
    ),
  ),
);

class ObjectEditorScreen extends ConsumerStatefulWidget {
  const ObjectEditorScreen({
    super.key,
    required this.source,
    required this.plate,
    required this.edits,
    required this.onChanged,
    this.lockRotate = false,
    this.lockMove = false,
    this.copiesPlacement = false,
  });

  final ModelSource source;

  /// The plate being sliced; null for all of them.
  final int? plate;
  final Map<int, ObjectTransform> edits;
  final ValueChanged<Map<int, ObjectTransform>> onChanged;

  /// Auto-orient owns the angles, auto-arrange the places.
  final bool lockRotate, lockMove;

  /// The places are locked because of the copies, not by auto-arrange.
  final bool copiesPlacement;

  @override
  ConsumerState<ObjectEditorScreen> createState() => _ObjectEditorScreenState();
}

class _ObjectEditorScreenState extends ConsumerState<ObjectEditorScreen> {
  late final Map<int, ObjectTransform> _edits = {...widget.edits};
  List<ModelObject>? _objects;
  int? _selected;
  bool _moving = false;
  PreviewFailed? _failure;

  /// A retry builds the preview anew.
  int _attempt = 0;

  /// The objects of the plate being sliced, or all of them when the file does
  /// not say which are (web `activeObjects`).
  List<ModelObject> get _shown {
    final all = _objects ?? const <ModelObject>[];
    final plate = widget.plate;
    if (plate == null) return all;
    final filtered = [
      for (final o in all)
        if (o.plate == plate) o,
    ];
    return filtered.isEmpty ? all : filtered;
  }

  ObjectTransform get _current => _edits[_selected] ?? const ObjectTransform();

  void _set(int index, ObjectTransform value) {
    setState(() {
      if (value.isIdentity) {
        _edits.remove(index);
      } else {
        _edits[index] = value;
      }
    });
    widget.onChanged({..._edits});
  }

  void _onEvent(PreviewEvent event) {
    if (!mounted) return;
    final current = switch (event) {
      ObjectRotated(:final index) ||
      ObjectMoved(:final index) => _edits[index] ?? const ObjectTransform(),
      _ => const ObjectTransform(),
    };
    switch (event) {
      case ObjectsLoaded(:final objects):
        setState(() {
          _objects = objects;
          _selected = _shown.firstOrNull?.index;
        });
      case ObjectTapped(:final index):
        if (_shown.any((o) => o.index == index)) {
          setState(() => _selected = index);
        }
      case ObjectRotated(:final index, :final x, :final y, :final z):
        _set(index, current.copyWith(x: x, y: y, z: z));
      case ObjectMoved(:final index, :final x, :final y):
        _set(index, current.copyWith(moveX: x, moveY: y));
      case PreviewFailed():
        setState(() => _failure = event);
    }
  }

  String _name(AppLocalizations l10n, ModelObject o) =>
      o.name ?? l10n.sliceObjectFallback(o.index + 1);

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final failure = _failure;
    return Scaffold(
      appBar: loggedAppBar(AppBar(title: Text(l10n.sliceObjects))),
      body: failure != null
          ? AsyncErrorView(
              message:
                  failure.refused?.localized(l10n) ??
                  (failure.status == null
                      ? l10n.sliceModelError
                      : l10n.sliceModelHttpError(failure.status!)),
              onRetry: () => setState(() {
                _failure = null;
                _objects = null;
                _attempt++;
              }),
              retryLabel: l10n.retry,
              icon: Icons.broken_image_outlined,
            )
          : SafeArea(
              top: false,
              child: LayoutBuilder(
                builder: (context, constraints) => Column(
                  children: [
                    SizedBox(
                      height: (constraints.maxHeight * _previewShare).clamp(
                        _previewMin,
                        _previewMax,
                      ),
                      child: KeyedSubtree(
                        key: ValueKey(_attempt),
                        child: ref.watch(objectPreviewProvider)(
                          source: widget.source,
                          state: (
                            plate: widget.plate,
                            selected: _selected,
                            moving: _moving,
                            lockRotate: widget.lockRotate,
                            lockMove: widget.lockMove,
                            edits: {..._edits},
                          ),
                          onEvent: _onEvent,
                        ),
                      ),
                    ),
                    Expanded(child: _controls(l10n)),
                    Padding(
                      padding: const EdgeInsets.all(DashSpace.md),
                      child: SizedBox(
                        width: double.infinity,
                        child: FilledButton(
                          onPressed: () => Navigator.pop(context),
                          child: Text(l10n.sliceObjectsDone),
                        ).tagged('objects.done'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _controls(AppLocalizations l10n) {
    final t = DashTokens.of(context);
    if (_objects == null) return const SizedBox.shrink();
    final selected = _shown.where((o) => o.index == _selected).firstOrNull;
    Widget note(String text) => Padding(
      padding: const EdgeInsets.only(top: DashSpace.sm),
      child: Text(text, style: t.bodyPlain.copyWith(color: t.textSecondary)),
    );
    // Built whole, not lazily: a screen reader walks every row.
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(
        horizontal: DashSpace.md,
        vertical: DashSpace.sm,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (_shown.isEmpty) note(l10n.sliceObjectsEmpty),
          Wrap(
            spacing: DashSpace.sm,
            runSpacing: DashSpace.sm,
            children: [
              for (final o in _shown)
                ChoiceChip(
                  label: Text('${_name(l10n, o)} #${o.index + 1}'),
                  selected: o.index == _selected,
                  // Said by a mark as well as the label's colour.
                  avatar: _edits.containsKey(o.index) && o.index != _selected
                      ? const Icon(Icons.edit_outlined)
                      : null,
                  onSelected: (_) => setState(() => _selected = o.index),
                ).tagged('objects.object'),
            ],
          ),
          if (selected != null) ...[
            const SizedBox(height: DashSpace.md),
            DashSegToggle<bool>(
              id: 'objects.mode',
              selected: _moving,
              segments: [
                (
                  value: false,
                  label: l10n.sliceObjectRotate,
                  icon: Icons.threed_rotation,
                ),
                (
                  value: true,
                  label: l10n.sliceObjectMove,
                  icon: Icons.open_with,
                ),
              ],
              onChanged: (v) => setState(() => _moving = v),
            ),
            if (widget.lockRotate) note(l10n.sliceObjectOrientLocked),
            for (final axis in _Axis.values) _rotationRow(l10n, axis),
            if (_moving) ...[
              if (widget.lockMove)
                note(
                  widget.copiesPlacement
                      ? l10n.sliceObjectCopiesLocked
                      : l10n.sliceObjectArrangeLocked,
                )
              else ...[
                _positionRow(
                  l10n,
                  'X',
                  _current.moveX,
                  (v) => _current.copyWith(moveX: v),
                ),
                _positionRow(
                  l10n,
                  'Y',
                  _current.moveY,
                  (v) => _current.copyWith(moveY: v),
                ),
              ],
            ],
            note(l10n.sliceObjectDegreesHint),
            Wrap(
              spacing: DashSpace.sm,
              runSpacing: DashSpace.sm,
              children: [
                TextButton(
                  onPressed: _edits.containsKey(_selected)
                      ? () => _set(_selected!, const ObjectTransform())
                      : null,
                  child: Text(l10n.sliceObjectReset),
                ).tagged('objects.reset'),
                TextButton(
                  onPressed: _edits.isEmpty
                      ? null
                      : () {
                          setState(_edits.clear);
                          widget.onChanged({});
                        },
                  child: Text(l10n.sliceObjectResetAll),
                ).tagged('objects.reset_all'),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _rotationRow(AppLocalizations l10n, _Axis axis) {
    final value = axis.of(_current);
    void turn(double degrees) =>
        _set(_selected!, axis.set(_current, normalizeAngle(degrees)));
    Widget step(int degrees, String label) => Padding(
      padding: const EdgeInsets.only(left: DashSpace.sm),
      child: Semantics(
        label: label,
        button: true,
        excludeSemantics: true,
        onTap: widget.lockRotate ? null : () => turn(value + degrees),
        child: OutlinedButton(
          onPressed: widget.lockRotate ? null : () => turn(value + degrees),
          child: Text(degrees > 0 ? '+$degrees°' : '−${-degrees}°'),
        ).tagged('objects.turn'),
      ),
    );
    final name = axis.name.toUpperCase();
    return Padding(
      padding: const EdgeInsets.only(top: DashSpace.sm),
      child: Row(
        children: [
          Expanded(
            child: _NumberField(
              // Another object or axis is another field.
              key: ValueKey('r-$_selected-$name'),
              id: 'objects.angle',
              isAngle: true,
              prefix: name,
              label: l10n.sliceObjectRotationAxis(name),
              value: value,
              enabled: !widget.lockRotate,
              onChanged: turn,
            ),
          ),
          step(-90, l10n.sliceObjectRotateMinus(name, 90)),
          step(90, l10n.sliceObjectRotatePlus(name, 90)),
        ],
      ),
    );
  }

  Widget _positionRow(
    AppLocalizations l10n,
    String axis,
    double value,
    ObjectTransform Function(double) set,
  ) => Padding(
    padding: const EdgeInsets.only(top: DashSpace.sm),
    child: _NumberField(
      key: ValueKey('p-$_selected-$axis'),
      id: 'objects.position',
      prefix: '$axis mm',
      label: l10n.sliceObjectPositionAxis(axis),
      value: value,
      enabled: true,
      onChanged: (v) => _set(_selected!, set(v)),
    ),
  );
}

enum _Axis {
  x,
  y,
  z;

  double of(ObjectTransform t) => switch (this) {
    x => t.x,
    y => t.y,
    z => t.z,
  };

  ObjectTransform set(ObjectTransform t, double v) => switch (this) {
    x => t.copyWith(x: v),
    y => t.copyWith(y: v),
    z => t.copyWith(z: v),
  };
}

/// `90`, `-12.5`: no trailing `.0`.
String formatTransformValue(double v) =>
    v == v.roundToDouble() ? '${v.round()}' : '$v';

/// A signed number typed by hand. It follows [value] when that changes from
/// outside (a button, a drag), and leaves the text alone while it already says
/// the same number, so `-` or `1.` can be typed on the way to one.
class _NumberField extends StatefulWidget {
  const _NumberField({
    super.key,
    required this.id,
    required this.prefix,
    required this.label,
    required this.value,
    required this.enabled,
    required this.onChanged,
    this.isAngle = false,
  });

  final bool isAngle;
  final String id;
  final String prefix;
  final String label;
  final double value;
  final bool enabled;
  final ValueChanged<double> onChanged;

  @override
  State<_NumberField> createState() => _NumberFieldState();
}

class _NumberFieldState extends State<_NumberField> {
  late final _text = TextEditingController(
    text: formatTransformValue(widget.value),
  );
  final _focus = FocusNode();

  @override
  void initState() {
    super.initState();
    _focus.addListener(() {
      if (!_focus.hasFocus) _text.text = formatTransformValue(widget.value);
    });
  }

  @override
  void didUpdateWidget(_NumberField old) {
    super.didUpdateWidget(old);
    if (widget.value == old.value) return;
    // A field emptied to type a new number reads as 0, and stays empty.
    if (_focus.hasFocus && _text.text.trim().isEmpty && widget.value == 0) {
      return;
    }
    // Half-typed (`-`) is no number, and gives way to the new value.
    final typed = parseUserDecimal(_text.text);
    // A typed 270 stays as typed until the field is left, then reads -90.
    if (widget.isAngle &&
        _focus.hasFocus &&
        typed != null &&
        normalizeAngle(typed) == widget.value) {
      return;
    }
    if (typed != widget.value) {
      _text.text = formatTransformValue(widget.value);
    }
  }

  @override
  void dispose() {
    _text.dispose();
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Semantics(
    label: widget.label,
    child: TextField(
      controller: _text,
      focusNode: _focus,
      enabled: widget.enabled,
      keyboardType: const TextInputType.numberWithOptions(
        signed: true,
        decimal: true,
      ),
      decoration: dashFieldDecoration(
        DashTokens.of(context),
        labelText: widget.prefix,
      ),
      onChanged: (text) {
        final value = text.trim().isEmpty ? 0.0 : parseUserDecimal(text);
        if (value != null) widget.onChanged(value);
      },
    ).tagged(widget.id),
  );
}
