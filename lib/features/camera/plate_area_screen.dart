import 'dart:math' as math;

import 'package:clock/clock.dart';
import 'package:dash_kit/dash_kit.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/api/endpoints.dart';
import '../../core/models/liveview_camera.dart';
import '../../core/models/plate_check.dart';
import '../../core/theme/dash_theme.dart';
import '../../l10n/app_localizations.dart';
import '../dashboard/ws_providers.dart';
import 'camera_picture.dart';
import 'plate_check_write.dart';

/// Where on the camera's picture the plate is. The frame is for the eye and the
/// finger; the sliders are the same four numbers for a screen reader and for a
/// percent the finger cannot hit. Calls
/// [onSaved] and closes once the area is saved.
class PlateAreaScreen extends ConsumerStatefulWidget {
  const PlateAreaScreen({
    super.key,
    required this.printerId,
    required this.area,
    required this.camera,
    required this.onSaved,
  });

  final int printerId;
  final PlateArea area;

  /// Whose area it is, null on a printer with one camera.
  final LiveviewCamera? camera;

  /// Called for a save that landed, also after this screen was left.
  final VoidCallback onSaved;

  @override
  ConsumerState<PlateAreaScreen> createState() => _PlateAreaScreenState();
}

class _PlateAreaScreenState extends ConsumerState<PlateAreaScreen> {
  late PlateArea _area = widget.area.fitted;
  bool _saving = false;

  /// A finger holds the frame: the page stays put under it, whatever another
  /// finger does.
  bool _held = false;

  /// The camera's own shape once its picture is here: the area is a share of
  /// the picture, so a box of another shape would show the frame elsewhere.
  double _ratio = 16 / 9;

  /// One picture for as long as the screen is open.
  final _opened = '${clock.now().millisecondsSinceEpoch}';

  /// The picture is the live camera's. Once that is another one the frame would
  /// be drawn on one camera's view and saved as the other's.
  bool _otherIsLive(LiveviewCamera? live) =>
      widget.camera != null && live != null && live != widget.camera;

  Future<void> _save() async {
    final onSaved = widget.onSaved;
    setState(() => _saving = true);
    try {
      final saved = await writePlateCheck(
        context,
        ref,
        logId: 'plate_check.area_save',
        write: (printers) => printers.savePlateArea(
          widget.printerId,
          _area,
          camera: widget.camera,
        ),
        done: (l10n) => l10n.editPrinterSaved,
      );
      if (saved) onSaved();
      if (!mounted) return;
      final live = ref
          .read(printerStatusesProvider)[widget.printerId]
          ?.activeCamera;
      if (saved || _otherIsLive(live)) closeOwnRoute(context);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = DashTokens.of(context);
    final l10n = AppLocalizations.of(context);
    // Back to the check, which reads the new camera.
    ref.listen(
      printerStatusesProvider.select((m) => m[widget.printerId]?.activeCamera),
      (_, now) {
        if (!_saving && _otherIsLive(now)) closeOwnRoute(context);
      },
    );
    final (x, y, w, h) = (_area.x, _area.y, _area.w, _area.h);
    Widget slider(
      String tag,
      String Function(int) label,
      double value,
      int min,
      double room,
      PlateArea Function(double) moved,
    ) {
      final percent = (value * 100).round();
      // As far as the picture goes, so a slider never moves another one's
      // number, nor runs on where nothing changes.
      final max = (room * 100).round();
      return SettingsSlider(
        tag: 'plate_check.area_$tag',
        label: label,
        bubble: (v) => '$v%',
        value: percent,
        min: min,
        max: math.max(max, min + 1),
        enabled: !_saving && max > min,
        onChanged: (v) => setState(() => _area = moved(v / 100)),
      );
    }

    return DashBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: dashAppBar(
          context,
          title: l10n.plateCheckArea,
          actions: [
            dashSaveAction(
              id: 'plate_check.area_save',
              label: l10n.fmSave,
              busy: _saving,
              onPressed: _save,
            ),
          ],
        ),
        body: SafeArea(
          child: ListView(
            physics: _held ? const NeverScrollableScrollPhysics() : null,
            padding: const EdgeInsets.all(DashSpace.lg),
            children: [
              PlatePictureBox(
                ratio: _ratio,
                child: ExcludeSemantics(
                  child: PlateAreaFrame(
                    area: _area,
                    onHeld: (held) => setState(() => _held = held),
                    onChanged: _saving
                        ? null
                        : (area) => setState(() => _area = area),
                    child: CameraPicture(
                      route: Endpoints.cameraSnapshot(widget.printerId),
                      version: _opened,
                      fit: BoxFit.fill,
                      onRatio: (ratio) => setState(() => _ratio = ratio),
                      fallback: ColoredBox(color: t.subCard),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: DashSpace.md),
              Text(l10n.plateCheckAreaHint, style: t.body),
              const SizedBox(height: DashSpace.lg),
              SettingsCard(
                rows: [
                  slider(
                    'left',
                    l10n.plateCheckAreaLeft,
                    x,
                    0,
                    1 - w,
                    (v) => _area.movedBy(v - x, 0),
                  ),
                  slider(
                    'top',
                    l10n.plateCheckAreaTop,
                    y,
                    0,
                    1 - h,
                    (v) => _area.movedBy(0, v - y),
                  ),
                  slider(
                    'width',
                    l10n.plateCheckAreaWidth,
                    w,
                    10,
                    1 - x,
                    (v) => PlateArea.between(x, y, x + v, y + h),
                  ),
                  slider(
                    'height',
                    l10n.plateCheckAreaHeight,
                    h,
                    10,
                    1 - y,
                    (v) => PlateArea.between(x, y, x + w, y + v),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A camera picture in its own shape, never taller than most of the screen: on
/// a phone held sideways the rest has to be reachable past it.
class PlatePictureBox extends StatelessWidget {
  const PlatePictureBox({super.key, this.ratio = 16 / 9, required this.child});

  final double ratio;
  final Widget child;

  static const _screenShare = .6;

  @override
  Widget build(BuildContext context) => Center(
    child: ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * _screenShare,
      ),
      child: AspectRatio(
        aspectRatio: ratio,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(DashRadius.lg),
          child: child,
        ),
      ),
    ),
  );
}

/// What of the frame a drag moves.
enum _Grip { topLeft, topRight, bottomLeft, bottomRight, whole }

/// [child] with the area's frame on it, dragged whole or by a corner.
class PlateAreaFrame extends StatefulWidget {
  const PlateAreaFrame({
    super.key,
    required this.area,
    required this.onChanged,
    required this.onHeld,
    required this.child,
  });

  final PlateArea area;
  final ValueChanged<PlateArea>? onChanged;

  /// A drag of the frame began, or is over.
  final ValueChanged<bool> onHeld;
  final Widget child;

  @override
  State<PlateAreaFrame> createState() => _PlateAreaFrameState();
}

class _PlateAreaFrameState extends State<PlateAreaFrame> {
  _Grip? _grip;

  /// Where the drag began. The area is worked out from here on every move, not
  /// step by step: a step under half a percent would round to nothing.
  late PlateArea _from;
  late Offset _down;

  /// The nearest corner within a finger's reach, or the frame itself.
  _Grip? _gripAt(Offset at, Size size) {
    final frame = _frameOf(widget.area, size);
    final corners = {
      _Grip.topLeft: frame.topLeft,
      _Grip.topRight: frame.topRight,
      _Grip.bottomLeft: frame.bottomLeft,
      _Grip.bottomRight: frame.bottomRight,
    };
    final nearest = corners.entries.reduce(
      (a, b) => (a.value - at).distance <= (b.value - at).distance ? a : b,
    );
    // The middle of a small frame stays free to move it by.
    final reach = math.min(
      kMinInteractiveDimension / 2,
      frame.shortestSide / 3,
    );
    // Outside the frame nothing competes with the corner.
    final within = frame.contains(at) ? reach : kMinInteractiveDimension / 2;
    if ((nearest.value - at).distance <= within) {
      return nearest.key;
    }
    return frame.contains(at) ? _Grip.whole : null;
  }

  void _move(Offset at, Size size) {
    final dx = (at.dx - _down.dx) / size.width;
    final dy = (at.dy - _down.dy) / size.height;
    final PlateArea(:x, :y, :right, :bottom) = _from;
    const min = PlateArea.minSize;
    // The corner across stays put, so a side stops at the smallest size.
    double before(double v, double end) => v.clamp(0.0, end - min);
    double after(double v, double start) => v.clamp(start + min, 1.0);
    widget.onChanged?.call(switch (_grip!) {
      _Grip.whole => _from.movedBy(dx, dy),
      _Grip.topLeft => PlateArea.between(
        before(x + dx, right),
        before(y + dy, bottom),
        right,
        bottom,
      ),
      _Grip.topRight => PlateArea.between(
        x,
        before(y + dy, bottom),
        after(right + dx, x),
        bottom,
      ),
      _Grip.bottomLeft => PlateArea.between(
        before(x + dx, right),
        y,
        right,
        after(bottom + dy, y),
      ),
      _Grip.bottomRight => PlateArea.between(
        x,
        y,
        after(right + dx, x),
        after(bottom + dy, y),
      ),
    });
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final size = box.biggest;
      return RawGestureDetector(
        gestures: {
          _FramePan: GestureRecognizerFactoryWithHandlers<_FramePan>(
            _FramePan.new,
            (pan) => pan
              ..grabs = ((at) =>
                  widget.onChanged != null && _gripAt(at, size) != null)
              ..dragStartBehavior = DragStartBehavior.down
              ..onStart = (details) {
                _grip = _gripAt(details.localPosition, size);
                _from = widget.area;
                _down = details.localPosition;
                widget.onHeld(true);
              }
              ..onEnd = ((_) => widget.onHeld(false))
              ..onUpdate = (details) {
                if (_grip != null) _move(details.localPosition, size);
              },
          ),
        },
        child: Stack(
          fit: StackFit.expand,
          children: [
            widget.child,
            CustomPaint(
              painter: _FramePainter(
                widget.area,
                DashTokens.of(context).accent,
              ),
            ),
          ],
        ),
      );
    },
  );
}

Rect _frameOf(PlateArea a, Size size) => Rect.fromLTRB(
  a.x * size.width,
  a.y * size.height,
  a.right * size.width,
  a.bottom * size.height,
);

/// A drag that is the frame's from the first touch, or the list under it would
/// take every vertical one. A touch beside the frame still scrolls the list.
class _FramePan extends PanGestureRecognizer {
  bool Function(Offset at) grabs = (_) => false;

  /// A finger is on the frame. A second one would take the drag over from where
  /// the first began, and the frame would jump to it.
  bool _held = false;

  @override
  bool isPointerAllowed(PointerEvent event) =>
      !_held && grabs(event.localPosition) && super.isPointerAllowed(event);

  @override
  void addAllowedPointer(PointerDownEvent event) {
    _held = true;
    super.addAllowedPointer(event);
    resolve(GestureDisposition.accepted);
  }

  @override
  void didStopTrackingLastPointer(int pointer) {
    _held = false;
    super.didStopTrackingLastPointer(pointer);
  }
}

class _FramePainter extends CustomPainter {
  const _FramePainter(this.area, this.color);

  final PlateArea area;
  final Color color;

  static const _handle = 9.0;

  @override
  void paint(Canvas canvas, Size size) {
    final frame = _frameOf(area, size);
    canvas.drawPath(
      Path.combine(
        PathOperation.difference,
        Path()..addRect(Offset.zero & size),
        Path()..addRect(frame),
      ),
      Paint()..color = Colors.black.withValues(alpha: DashAlpha.scrim),
    );
    final line = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = DashStroke.regular;
    canvas.drawRect(frame, line);
    // Outlined in black: the picture under a handle can be of its own colour.
    final edge = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = DashStroke.regular;
    for (final corner in [
      frame.topLeft,
      frame.topRight,
      frame.bottomLeft,
      frame.bottomRight,
    ]) {
      canvas
        ..drawCircle(corner, _handle, Paint()..color = color)
        ..drawCircle(corner, _handle, edge);
    }
  }

  @override
  bool shouldRepaint(_FramePainter old) =>
      old.area != area || old.color != color;
}
