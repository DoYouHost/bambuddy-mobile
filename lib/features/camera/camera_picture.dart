import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/demo/demo_backend.dart';
import '../../providers.dart';
import '../common/picture_token.dart';

/// One still picture behind the camera stream token: a snapshot, or a saved
/// picture of the empty plate. `MediaImage` is for the routes behind the media
/// credential, which these do not take.
class CameraPicture extends ConsumerStatefulWidget {
  const CameraPicture({
    super.key,
    required this.route,
    required this.version,
    required this.fallback,
    this.cacheWidth,
    this.fit = BoxFit.cover,
    this.onRatio,
  });

  /// The server path, with no query.
  final String route;

  /// Told apart in the image cache by this: one [route] serves another picture
  /// later.
  final String version;

  /// Shown while there is nothing to show.
  final Widget fallback;

  final int? cacheWidth;
  final BoxFit fit;

  /// The picture's width over its height, once it is known.
  final ValueChanged<double>? onRatio;

  @override
  ConsumerState<CameraPicture> createState() => _CameraPictureState();
}

class _CameraPictureState extends ConsumerState<CameraPicture> {
  /// The token a 401 already made us re-mint, so a refusal that is not an
  /// expiry cannot loop — the same guard as `CameraView`.
  String? _remintedFor;

  /// The token the picture is asked for with, kept while it works: a refreshed
  /// one is another address, so the same picture would be fetched again, and
  /// for a snapshot it is another picture.
  String? _token;

  /// Who minted [_token]: another one after a change of server or of sign-in.
  Object? _minter;

  ImageProvider? _measured;
  ImageStream? _stream;
  late final _listener = ImageStreamListener((info, _) {
    final ratio = info.image.width / info.image.height;
    info.dispose();
    // The picture may be in the cache, and the answer then comes during build.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) widget.onRatio?.call(ratio);
    });
  }, onError: (_, _) {});

  void _measure(ImageProvider picture) {
    if (widget.onRatio == null || picture == _measured) return;
    _measured = picture;
    _stream?.removeListener(_listener);
    _stream = picture.resolve(createLocalImageConfiguration(context))
      ..addListener(_listener);
  }

  Future<void> _remint(String token) async {
    if (_remintedFor == token) return;
    _remintedFor = token;
    // Refreshed meanwhile, or about to be, so take that one.
    if (!await remintCameraToken(ref, token) && mounted) setState(() {});
  }

  @override
  void dispose() {
    _stream?.removeListener(_listener);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final profile = ref.watch(serverProfileProvider);
    if (profile == null) return widget.fallback;
    String? token;
    final ImageProvider picture;
    if (profile.isDemo) {
      final asset = demoAssetFor(widget.route);
      if (asset == null) return widget.fallback;
      picture = AssetImage(asset);
    } else {
      final minted = ref.watch(cameraTokenProvider);
      final minter = ref.watch(cameraTokenServiceProvider);
      if (!identical(_minter, minter)) {
        _minter = minter;
        _token = null;
        _remintedFor = null;
      }
      // While another is on its way, or did not come, `value` is still the last
      // one: after a move to another server the old server's, after a 401 the
      // refused one.
      if (_token == null || _token == _remintedFor) {
        _token =
            minted.isLoading || minted.hasError || minted.value == _remintedFor
            ? null
            : minted.value;
      }
      token = _token;
      if (token == null) return widget.fallback;
      picture = NetworkImage(
        Uri.parse('${ref.watch(serverUrlProvider)}${widget.route}')
            .replace(queryParameters: {'token': token, 'v': widget.version})
            .toString(),
      );
    }
    _measure(picture);
    return Image(
      image: ResizeImage.resizeIfNeeded(widget.cacheWidth, null, picture),
      fit: widget.fit,
      gaplessPlayback: true,
      excludeFromSemantics: true,
      errorBuilder: (_, error, _) {
        if (token != null && refusedToken(error, token)) {
          unawaited(_remint(token));
        }
        return widget.fallback;
      },
      frameBuilder: (_, child, frame, _) =>
          frame == null ? widget.fallback : child,
    );
  }
}
