import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../providers.dart';
import 'media_auth_image_recovery.dart';
import '../../core/demo/demo_backend.dart';
import '../../core/theme/dash_theme.dart';

/// Why a [MediaImage] is showing its placeholder.
///
/// Three, not a flag: the tiles already drew a credential that would not mint
/// differently from a render the server lost.
enum MediaImageStatus { loading, unauthenticated, unavailable }

/// An image on one of the server's media routes — a thumbnail, a cover, a plate
/// render, a photo.
///
/// The element builds its own request, so the Dio client never sees these: each
/// has to carry the media credential itself, in the URL or in a header when the
/// session is an API key ([MediaAuth]). [timelapsePlayer] is the same idea for
/// the one media route that is a video.
class MediaImage extends ConsumerStatefulWidget {
  const MediaImage({
    super.key,
    required this.path,
    required this.placeholder,
    this.width,
    this.height,
    this.borderRadius,
    this.zoom = 1,
    this.fit = BoxFit.cover,
    this.imageKey,
  });

  /// Server-relative, query and all (`/api/v1/…/cover?view=top`).
  final String path;

  /// Drawn whenever the picture is not on screen.
  final Widget Function(MediaImageStatus status) placeholder;

  final double? width;
  final double? height;

  /// Null leaves the picture unclipped.
  final BorderRadius? borderRadius;

  /// Crops the empty margin a slicer leaves around a render.
  final double zoom;

  final BoxFit fit;

  /// Key on the `Image`, for tests looking past the placeholder.
  final Key? imageKey;

  @override
  ConsumerState<MediaImage> createState() => _MediaImageState();
}

class _MediaImageState extends ConsumerState<MediaImage>
    with MediaAuthImageRecovery {
  /// Whether a picture has been on screen here already, so that a new one
  /// replacing it is a swap, not an arrival. `gaplessPlayback` keeps the old
  /// pixels up while the new one loads, and a fade from a placeholder would
  /// undo that. Plain state, set while building: nothing reads it to draw
  /// anything but the next build.
  bool _hadPicture = false;

  /// A first frame is on screen but its fade has not ended: the picture is
  /// there, and a swap now must keep it as [_hadPicture] would.
  bool _sawFrame = false;

  bool? _demoMode;

  bool get _holdsPicture => _hadPicture || _sawFrame;

  /// A crop or a clip that appears or goes away changes what [_clipped] wraps
  /// the `Image` in, and a new key replaces it outright: either builds a new
  /// `Image` with no pixels to keep.
  @override
  void didUpdateWidget(MediaImage old) {
    super.didUpdateWidget(old);
    if ((old.zoom == 1) != (widget.zoom == 1) ||
        (old.borderRadius == null) != (widget.borderRadius == null) ||
        old.imageKey != widget.imageKey) {
      _forgetPicture();
    }
  }

  /// For every branch that does not draw the same `Image` again (a failure, no
  /// server, the credential going away, the demo coming or going): a new `Image`
  /// has no old pixels to keep, and its first picture is an arrival again.
  void _forgetPicture() {
    _hadPicture = false;
    _sawFrame = false;
  }

  /// The width alone: capping the height too makes `ResizeImage` decode to
  /// exactly the box, stretching a source of another shape instead of letting
  /// [BoxFit.cover] crop it.
  int? get _decodeWidth {
    final width = widget.width;
    if (width == null || !width.isFinite) return null;
    return (width * widget.zoom * MediaQuery.devicePixelRatioOf(context))
        .round();
  }

  @override
  Widget build(BuildContext context) {
    // No profile is terminal, not transient: there is no server to ask.
    final profile = ref.watch(serverProfileProvider);
    final baseUrl = ref.watch(serverUrlProvider);
    if (profile?.isDemo != _demoMode) {
      _demoMode = profile?.isDemo;
      _forgetPicture();
    }
    if (baseUrl == null) {
      _forgetPicture();
      return widget.placeholder(MediaImageStatus.unavailable);
    }
    if (profile!.isDemo) return _demo();

    return ref
        .watch(mediaAuthProvider)
        .when(
          loading: () {
            _forgetPicture();
            return widget.placeholder(MediaImageStatus.loading);
          },
          error: (_, _) {
            _forgetPicture();
            return widget.placeholder(MediaImageStatus.unauthenticated);
          },
          data: (auth) => _clipped(
            Image.network(
              auth.sign('$baseUrl${widget.path}'),
              headers: auth.headers,
              key: widget.imageKey,
              width: widget.width,
              height: widget.height,
              // Without this the decoder allocates the server's full-res
              // bitmap for a 50 dp tile, once per row of a long list.
              cacheWidth: _decodeWidth,
              fit: widget.fit,
              gaplessPlayback: true,
              frameBuilder: _arriving,
              errorBuilder: (_, error, _) {
                recoverMediaAuthOnError(error, auth);
                _forgetPicture();
                return _placeholderInside(MediaImageStatus.unavailable);
              },
              // A picture on screen stays while the next one streams in: a
              // placeholder over it would undo `gaplessPlayback`.
              loadingBuilder: (_, child, progress) => progress == null
                  ? child
                  : (_holdsPicture
                        ? child
                        : _placeholderInside(MediaImageStatus.loading)),
            ),
          ),
        );
  }

  /// The demo has no image server: its pictures ship with the app.
  Widget _demo() {
    final asset = demoAssetFor(widget.path);
    if (asset == null) {
      _forgetPicture();
      return widget.placeholder(MediaImageStatus.unavailable);
    }
    return _clipped(
      Image.asset(
        asset,
        key: widget.imageKey,
        width: widget.width,
        height: widget.height,
        cacheWidth: _decodeWidth,
        fit: widget.fit,
        gaplessPlayback: true,
        frameBuilder: _arriving,
        errorBuilder: (_, _, _) {
          _forgetPicture();
          return _placeholderInside(MediaImageStatus.unavailable);
        },
      ),
    );
  }

  /// A placeholder drawn where the picture would be, inside the crop's zoom
  /// that [_clipped] applies to everything under it. It is drawn at the size it
  /// has everywhere else (the one before the credential arrives is outside the
  /// zoom), so it does not grow while the picture loads and shrink when it
  /// arrives. In a box of known size it is centred in it, which is also where
  /// the fade puts it, so a placeholder smaller than the box does not jump when
  /// the first frame comes.
  Widget _placeholderInside(MediaImageStatus status) {
    var placeholder = widget.placeholder(status);
    if (widget.zoom != 1) {
      placeholder = Transform.scale(scale: 1 / widget.zoom, child: placeholder);
    }
    final width = widget.width;
    final height = widget.height;
    if (width == null ||
        height == null ||
        !width.isFinite ||
        !height.isFinite) {
      return placeholder;
    }
    return SizedBox(
      width: width,
      height: height,
      child: Center(child: placeholder),
    );
  }

  /// The picture's first frame: it fades in over the placeholder instead of
  /// replacing it, so a grid of thumbnails fills in rather than popping. A
  /// picture the image cache already held is there on the first build and is
  /// shown as it is, which is what scrolling back over a list looks like.
  Widget _arriving(
    BuildContext context,
    Widget image,
    int? frame,
    bool wasSynchronouslyLoaded,
  ) {
    if (wasSynchronouslyLoaded) {
      _hadPicture = true;
      return image;
    }
    if (frame == null) {
      // After a first picture, the pixels `gaplessPlayback` kept while the next
      // one loads; one that was still fading in is taken as shown. A failure
      // puts the placeholder back (`errorBuilder`).
      if (!_holdsPicture) return _placeholderInside(MediaImageStatus.loading);
      _hadPicture = true;
      return image;
    }
    if (_hadPicture || DashMotion.reduced(context)) {
      _hadPicture = true;
      return image;
    }
    _sawFrame = true;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: DashMotion.value,
      curve: DashMotion.curve,
      onEnd: () => _hadPicture = true,
      child: image,
      builder: (context, opacity, image) => Stack(
        // Keys, so the picture keeps its element when the placeholder leaves.
        children: [
          if (opacity < 1)
            // Centred in the picture's box, so the crop's zoom and its undo
            // turn about the same point whatever size the placeholder has.
            Positioned.fill(
              key: const ValueKey('arriving-placeholder'),
              child: Center(
                child: _placeholderInside(MediaImageStatus.loading),
              ),
            ),
          Opacity(
            key: const ValueKey('arriving-picture'),
            opacity: opacity,
            child: image,
          ),
        ],
      ),
    );
  }

  Widget _clipped(Widget image) {
    final scaled = widget.zoom == 1
        ? image
        : Transform.scale(scale: widget.zoom, child: image);
    final radius = widget.borderRadius;
    return radius == null
        ? scaled
        : ClipRRect(borderRadius: radius, child: scaled);
  }
}
