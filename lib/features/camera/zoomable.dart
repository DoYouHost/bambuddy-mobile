import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// The width a camera frame is decoded at: the box it is drawn in, in physical
/// pixels, and — only while the picture is [zoomed] — as many more as the zoom
/// can reach. Never wider than the widest frame a printer sends (1080p): a phone
/// wider than that decodes no larger frame zoomed than idle, so zooming does not
/// change the width and restart the decode for nothing. Decoding the larger frame
/// all the time would cost every idle tile; decoding the small one while zoomed
/// shows a blur.
int cameraDecodeWidth(
  double boxWidth,
  double pixelRatio, {
  required bool zoomed,
  double maxScale = Zoomable.defaultMaxScale,
}) {
  final base = boxWidth * pixelRatio;
  return math.min(zoomed ? base * maxScale : base, maxCameraWidth).round();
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

  /// The room the picture had when it was last laid out, for [_resized].
  Size? _room;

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

  /// A picture's non-picture overlay that is on screen now: while there is one
  /// the zoom is held at normal size, or the user could pan the overlay away.
  int _locks = 0;

  bool get _locked => _locks > 0;

  void _lock() {
    if (!mounted) return;
    setState(() => _locks++);
  }

  void _unlock() {
    if (!mounted) return;
    setState(() => _locks--);
  }

  /// Guarded: a reset a [ResetsZoom] asked for after the frame may arrive when
  /// the picture is already gone and its controller disposed.
  void _reset() {
    if (!mounted) return;
    _controller.value = Matrix4.identity();
  }

  /// A zoomed picture's offset is in pixels of the room it was zoomed in: after a
  /// turn of the phone or a sheet resizing it points the picture off the screen,
  /// and nothing the finger can reach brings it back. Put the picture back.
  void _resized(Size room) {
    final before = _room;
    _room = room;
    if (before != null && before != room && _zoomed) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _reset();
      });
    }
  }

  /// Zooms about the tapped point, so what was under the finger stays there.
  void _toggleZoom() {
    if (_zoomed) {
      _reset();
      return;
    }
    final s = math.min(Zoomable.doubleTapScale, widget.maxScale);
    if (s <= 1) return;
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
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      _resized(box.biggest);
      return GestureDetector(
        // Not while locked: a double-tap recognizer in the arena delays a tap on
        // the retry button and can win against two quick ones.
        onDoubleTapDown: _locked ? null : (d) => _doubleTapAt = d.localPosition,
        onDoubleTap: _locked ? null : _toggleZoom,
        child: InteractiveViewer(
          transformationController: _controller,
          maxScale: widget.maxScale,
          scaleEnabled: !_locked,
          panEnabled: _zoomed && !_locked,
          child: ZoomScope(
            reset: _reset,
            lock: _lock,
            unlock: _unlock,
            child: widget.builder(context, _zoomed),
          ),
        ),
      );
    },
  );
}

/// What a [Zoomable] lets its picture ask of it: to be put back to normal size.
class ZoomScope extends InheritedWidget {
  const ZoomScope({
    super.key,
    required this.reset,
    required this.lock,
    required this.unlock,
    required super.child,
  });

  final VoidCallback reset;

  /// Holds the zoom at normal size until [unlock]ed — once per [lock].
  final VoidCallback lock;
  final VoidCallback unlock;

  static ZoomScope? maybeOf(BuildContext context) =>
      context.getInheritedWidgetOfExactType<ZoomScope>();

  @override
  bool updateShouldNotify(ZoomScope old) => false;
}

/// Puts the zoom back to normal size when it appears and keeps it there while it
/// is on screen — for what the picture shows that is not the picture. An error
/// with its Retry button, the spinner of a stream being asked for again and the
/// badge of a stalled one sit in the picture's own space, and zoomed in they pan
/// off the screen with it: the frozen frame would pass for live. Nothing happens
/// outside a [Zoomable], so the wall's tiles use the same widgets.
class ResetsZoom extends StatefulWidget {
  const ResetsZoom({super.key, required this.child});

  final Widget child;

  @override
  State<ResetsZoom> createState() => _ResetsZoomState();
}

class _ResetsZoomState extends State<ResetsZoom> {
  ZoomScope? _scope;
  bool _locked = false;

  @override
  void initState() {
    super.initState();
    _scope = ZoomScope.maybeOf(context);
    // After the frame: the picture is being built, and cannot be asked to change.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final scope = _scope;
      if (!mounted || scope == null) return;
      scope.reset();
      scope.lock();
      _locked = true;
    });
  }

  @override
  void dispose() {
    final scope = _scope;
    if (_locked && scope != null) {
      // The picture may be going with this overlay; its own guard says so.
      WidgetsBinding.instance.addPostFrameCallback((_) => scope.unlock());
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
