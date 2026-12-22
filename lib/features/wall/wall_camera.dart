import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/endpoints.dart';
import '../../core/theme/dash_theme.dart';
import '../../l10n/app_localizations.dart';
import '../../providers.dart';
import '../camera/camera_view.dart';
import '../camera/mjpeg_view.dart';
import '../camera/zoomable.dart';
import '../camera/demo_camera_feed.dart';

/// A printer's camera filling its wall tile (docs/40-tv-flavor.md §13.2, D12).
///
/// Live MJPEG while the stream holds. A stream the backoff cannot bring back
/// falls to a snapshot every [snapshotEvery] under a "live paused" marker. A
/// dropped connection keeps retrying on [MjpegView]'s own backoff; a refusal
/// with a status (the server's 503 while the camera is busy) is retried here
/// every [restreamAfter], since [MjpegView] leaves a status to its caller.
/// Either way the tile goes live again on its own. A snapshot that fails too
/// leaves the last live frame under its marker.
class WallCamera extends ConsumerStatefulWidget {
  const WallCamera({
    super.key,
    required this.printerId,
    required this.cacheWidth,
  });

  /// The interval the server's own camera wall polls snapshots at.
  static const snapshotEvery = Duration(seconds: 8);

  /// How long a refused stream waits before it is asked for again. Each ask
  /// can start an upstream (`ffmpeg`) on the server, so it is kept well above
  /// the snapshot interval. Provisional until the D12 measurement.
  static const restreamAfter = Duration(seconds: 60);

  final int printerId;

  /// Decode width in physical pixels — the tile's, not the camera's.
  final int cacheWidth;

  @override
  ConsumerState<WallCamera> createState() => _WallCameraState();
}

class _WallCameraState extends ConsumerState<WallCamera> {
  /// The token a 401 already made us re-mint, so a refusal that is not an
  /// expiry cannot loop — the same guard as [CameraView].
  String? _remintedFor;

  /// Bumped to open the stream again after a refusal ([MjpegView.restart]).
  int _generation = 0;

  /// The refusal a restream was last scheduled for.
  Object? _refusal;
  Timer? _restream;

  @override
  void dispose() {
    _restream?.cancel();
    super.dispose();
  }

  /// Re-mint once per token: a 401 on the stream or on a snapshot means it
  /// expired, and a second one for the same token is not an expiry.
  bool _remint(String token) {
    // A refusal for a token that has already been replaced is the old news of a
    // fallback that still holds it: minting again would discard the new one.
    if (_remintedFor == token || ref.read(cameraTokenProvider).value != token) {
      return false;
    }
    _remintedFor = token;
    Future.microtask(() {
      if (!mounted) return;
      ref.read(cameraTokenServiceProvider).invalidate();
      ref.invalidate(cameraTokenProvider);
    });
    return true;
  }

  void _scheduleRestream() {
    _restream ??= Timer(WallCamera.restreamAfter, () {
      if (!mounted) return;
      setState(() {
        _restream = null;
        _generation++;
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    final profile = ref.watch(serverProfileProvider);
    if (profile?.isDemo ?? false) {
      return DemoCameraFeed(
        printerId: widget.printerId,
        fit: BoxFit.cover,
        cacheWidth: widget.cacheWidth,
        empty: const SizedBox.expand(),
      );
    }
    final baseUrl = profile?.baseUrl;
    final tokenState = ref.watch(cameraTokenProvider);
    final token = tokenState.value;
    if (baseUrl == null || token == null) return const SizedBox.expand();
    return MjpegView(
      url: '$baseUrl${Endpoints.cameraStream(widget.printerId)}?token=$token',
      fit: BoxFit.cover,
      cacheWidth: widget.cacheWidth,
      fadeIn: true,
      // The last frame stays under the snapshots and the snapshot fades away
      // over the first frame that comes back, rather than the picture going
      // dark between them. A restream is the same view asked again, not a new
      // one, or it would lose both.
      keepFrameOnError: true,
      restart: _generation,
      loading: (_) => const SizedBox.expand(),
      retrying: (_) => const CameraRetryingBadge(),
      error: (context, error) {
        if (error is MjpegHttpStatus) {
          // A re-mint that is under way is still a re-mint: the rebuild it
          // causes comes back here with the same token and the same error.
          if (error.status == 401 &&
              (_remint(token) ||
                  (_remintedFor == token && tokenState.isLoading))) {
            // The spinner, not nothing: the frame under it is only the last
            // one, and a tile with neither it nor the marker would pass for
            // live.
            return const Align(
              alignment: AlignmentDirectional.topEnd,
              child: CameraRetryingBadge(),
            );
          }
          // Once per refusal: this builder also runs for the same one again
          // when the restream asks the view to open the stream, and a timer
          // started then would restart a stream that has just come back.
          if (!identical(_refusal, error)) {
            _refusal = error;
            _scheduleRestream();
          }
        }
        return _Snapshots(
          url:
              '$baseUrl${Endpoints.cameraSnapshot(widget.printerId)}'
              '?token=$token',
          cacheWidth: widget.cacheWidth,
          onUnauthorized: () => _remint(token),
        );
      },
    );
  }
}

class _Snapshots extends StatefulWidget {
  const _Snapshots({
    required this.url,
    required this.cacheWidth,
    required this.onUnauthorized,
  });

  final String url;
  final int cacheWidth;

  /// A snapshot refused with 401: the token expired while the stream was down.
  final VoidCallback onUnauthorized;

  @override
  State<_Snapshots> createState() => _SnapshotsState();
}

class _SnapshotsState extends State<_Snapshots> {
  late final Timer _tick;
  int _n = 0;

  /// A snapshot has been drawn, so the first one fades in over what is under
  /// it and later ones just replace the one before.
  bool _arrived = false;

  /// The snapshot was refused or lost before any arrived: nothing is coming
  /// soon, and the marker has to say so rather than the spinner.
  bool _failed = false;

  /// Whether the tile has told the user what it is showing: a snapshot, or that
  /// there is none. Until then the frame under it is only a frozen one, so the
  /// spinner of a stream being retried stays on it.
  bool get _settled => _arrived || _failed;

  /// From a build callback, which cannot `setState` itself.
  void _settle({required bool arrived}) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      setState(() {
        if (arrived) {
          _arrived = true;
        } else {
          _failed = true;
        }
      });
    });
  }

  /// [TickerMode], as in [MjpegView]: a tile under the full-screen camera it
  /// opened skips its shots rather than fetching and decoding them unseen.
  bool _shown = true;

  ImageProvider _shot(int n) => _shotOf(widget, n);

  // A fresh query per shot, or the image cache answers with the first one.
  // A zero width (a tile not laid out yet) fails `TargetImageSize`'s assert.
  static ImageProvider _shotOf(_Snapshots tile, int n) {
    final shot = NetworkImage('${tile.url}&n=$n');
    return tile.cacheWidth <= 0
        ? shot
        : ResizeImage(shot, width: tile.cacheWidth);
  }

  @override
  void initState() {
    super.initState();
    _tick = Timer.periodic(WallCamera.snapshotEvery, (_) {
      if (!_shown) return;
      final previous = _shot(_n);
      setState(() => _n++);
      unawaited(previous.evict());
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _shown = TickerMode.valuesOf(context).enabled;
  }

  @override
  void didUpdateWidget(_Snapshots old) {
    super.didUpdateWidget(old);
    // The same fallback lives through a re-minted token and a resize, so a shot
    // cached under the old URL or width is dropped here, not at dispose, which
    // would look for it under the new ones.
    if (old.url == widget.url && old.cacheWidth == widget.cacheWidth) return;
    unawaited(_shotOf(old, _n).evict());
  }

  @override
  void dispose() {
    _tick.cancel();
    unawaited(_shot(_n).evict());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = DashTokens.of(context);
    final l10n = AppLocalizations.of(context);
    final fade = DashMotion.of(context, DashMotion.value);
    return Stack(
      fit: StackFit.expand,
      children: [
        AnimatedOpacity(
          opacity: _arrived ? 1 : 0,
          duration: fade,
          curve: DashMotion.curve,
          child: Image(
            image: _shot(_n),
            fit: BoxFit.cover,
            gaplessPlayback: true,
            frameBuilder: (_, picture, frame, _) {
              if (frame != null && !_arrived) _settle(arrived: true);
              return picture;
            },
            errorBuilder: (_, error, _) {
              if (!_settled) _settle(arrived: false);
              // Only a refusal of the snapshot being asked for now: this state
              // outlives a re-minted token, and the 401 of the old one is still
              // the image's error until the new one loads, which would mint a
              // token for the token just minted.
              if (error is NetworkImageLoadException &&
                  error.statusCode == 401 &&
                  error.uri.toString().startsWith('${widget.url}&')) {
                Future.microtask(widget.onUnauthorized);
              }
              return const SizedBox.expand();
            },
          ),
        ),
        Align(
          alignment: AlignmentDirectional.topEnd,
          child: Padding(
            padding: const EdgeInsets.all(DashSpace.sm),
            // A pill does not ellipsize; on a narrow tile it shrinks instead.
            // Back to normal size when a zoomed picture falls to snapshots: the
            // pill must be on screen, or a still frame passes for live.
            child: ResetsZoom(
              // Fades in with the first snapshot, so the stream falling away
              // reads as a change and not a glitch.
              child: AnimatedOpacity(
                opacity: _settled ? 1 : 0,
                duration: fade,
                curve: DashMotion.curve,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: DashPill(
                    label: l10n.wallLivePaused,
                    accent: t.accentOrange,
                    accentInk: t.accentOrangeInk,
                    icon: Icons.pause_circle_outline_rounded,
                    dense: true,
                  ),
                ),
              ),
            ),
          ),
        ),
        // Last, so taking it away shifts nothing. The stream is still being asked for while no snapshot is on screen,
        // which is all the frozen frame under it says.
        if (!_settled)
          const Align(
            alignment: AlignmentDirectional.topEnd,
            child: CameraRetryingBadge(),
          ),
      ],
    );
  }
}
