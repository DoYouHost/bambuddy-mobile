import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// The width a camera frame is decoded at: the box it is drawn in, in physical
/// pixels, and — only while the picture is [zoomed] — as many more as the zoom
/// can reach, capped at the widest frame a printer sends (1080p). Decoding the
/// larger frame all the time would cost every idle tile; decoding the small one
/// while zoomed shows a blur.
int cameraDecodeWidth(
  double boxWidth,
  double pixelRatio, {
  required bool zoomed,
  double maxScale = Zoomable.defaultMaxScale,
}) {
  final base = boxWidth * pixelRatio;
  return (zoomed ? math.min(base * maxScale, maxCameraWidth) : base).round();
}

/// The widest picture a Bambu chamber camera sends.
const maxCameraWidth = 1920.0;

/// Pinch-to-zoom and pan for a picture, with a double tap that zooms in and, when
/// already zoomed, back out.
///
/// [builder] is told whether the picture is zoomed so a camera can decode a
/// larger frame only then ([cameraDecodeWidth]). Panning is off at normal size,
/// so a single finger on the picture still reaches whatever scrolls or drags
/// behind it — the bottom sheet the camera sits in.
class Zoomable extends StatefulWidget {
  const Zoomable({
    super.key,
    required this.builder,
    this.maxScale = defaultMaxScale,
  });

  static const defaultMaxScale = 5.0;

  /// Where a double tap on an unzoomed picture takes it.
  static const doubleTapScale = 2.5;

  final Widget Function(BuildContext context, bool zoomed) builder;
  final double maxScale;

  @override
  State<Zoomable> createState() => _ZoomableState();
}

class _ZoomableState extends State<Zoomable> {
  final _controller = TransformationController();
  Offset _doubleTapAt = Offset.zero;
  bool _zoomed = false;

  @override
  void initState() {
    super.initState();
    _controller.addListener(_follow);
  }

  @override
  void dispose() {
    _controller.removeListener(_follow);
    _controller.dispose();
    super.dispose();
  }

  /// Rebuilds only when the picture crosses the line between zoomed and not.
  void _follow() {
    final zoomed = _controller.value.getMaxScaleOnAxis() > 1.001;
    if (zoomed != _zoomed) setState(() => _zoomed = zoomed);
  }

  /// Zooms about the tapped point, so what was under the finger stays there.
  void _toggleZoom() {
    if (_zoomed) {
      _controller.value = Matrix4.identity();
      return;
    }
    const s = Zoomable.doubleTapScale;
    _controller.value = Matrix4.identity()
      ..translateByDouble(
        -_doubleTapAt.dx * (s - 1),
        -_doubleTapAt.dy * (s - 1),
        0,
        1,
      )
      ..scaleByDouble(s, s, 1, 1);
  }

  @override
  Widget build(BuildContext context) => GestureDetector(
    onDoubleTapDown: (d) => _doubleTapAt = d.localPosition,
    onDoubleTap: _toggleZoom,
    child: InteractiveViewer(
      transformationController: _controller,
      maxScale: widget.maxScale,
      panEnabled: _zoomed,
      child: widget.builder(context, _zoomed),
    ),
  );
}
