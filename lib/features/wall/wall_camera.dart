import 'dart:async';
import 'dart:math' as math;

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
import '../camera/liveview_bar.dart';
import '../camera/liveview_switch.dart';
import '../common/picture_token.dart';

/// A printer's camera filling its wall tile (docs/40-tv-flavor.md §6.2, D12).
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
    this.crowded = false,
    this.onCorner,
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

  /// Something besides the camera's name is on the top edge (a fault), so "live
  /// paused" is its icon alone.
  final bool crowded;

  /// How much of the top-end corner the camera's own mark takes (retrying,
  /// "live paused"), 0 once it is gone. Reported after the frame.
  /// For "live paused" it is always the icon's width ([crowded]), not the
  /// words'.
  final ValueChanged<double>? onCorner;

  @override
  ConsumerState<WallCamera> createState() => _WallCameraState();
}

class _WallCameraState extends ConsumerState<WallCamera> {
  /// The token a 401 already made us re-mint, so a refusal that is not an
  /// expiry cannot loop — the same guard as [CameraView].
  String? _remintedFor;

  /// Who minted the current token: another one after a change of server or of
  /// sign-in.
  Object? _minter;

  /// Bumped to open the stream again after a refusal ([MjpegView.restart]).
  int _generation = 0;

  /// The refusal a restream was last scheduled for.
  Object? _refusal;
  Timer? _restream;

  /// The marks in the corner and their widths. Two can be there at once: one
  /// fading out under the next.
  final _cornerMarks = <Object, double>{};

  void _markCorner(Object mark, double width) {
    if (width == 0) {
      _cornerMarks.remove(mark);
    } else {
      _cornerMarks[mark] = width;
    }
    widget.onCorner?.call(_cornerMarks.values.fold(0, math.max));
  }

  Widget _retrying(BuildContext context) => _CornerMark(
    width: CameraRetryingBadge.extent,
    onChange: _markCorner,
    child: const CameraRetryingBadge(),
  );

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
    unawaited(remintCameraToken(ref, token));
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
    final baseUrl = ref.watch(serverUrlProvider);
    // Before the token's service, which cannot be built without a server.
    if (baseUrl == null) return const SizedBox.expand();
    final tokenState = ref.watch(cameraTokenProvider);
    // A server change keeps the old server's token until the new one arrives, or
    // for good when it does not, and it must not be sent to the new address.
    final minter = ref.watch(cameraTokenServiceProvider);
    if (!tokenState.isLoading &&
        !tokenState.hasError &&
        !identical(_minter, minter)) {
      _minter = minter;
      _remintedFor = null;
    }
    final token = identical(_minter, minter) ? tokenState.value : null;
    if (token == null) return const SizedBox.expand();
    final named = ref.watch(liveviewShownProvider(widget.printerId));
    return _TopEdge(
      sharesTop: named,
      iconOnly: named && widget.crowded,
      child: MjpegView(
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
        retrying: _retrying,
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
              return Align(
                alignment: AlignmentDirectional.topEnd,
                child: _retrying(context),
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
            onCorner: _markCorner,
            onUnauthorized: () => _remint(token),
          );
        },
      ),
    );
  }
}

/// What else is on the picture's top edge. Inherited, not handed to
/// [MjpegView.error]: while the stream is asked for again the view holds the
/// fallback it built last and asks for no new one.
class _TopEdge extends InheritedWidget {
  const _TopEdge({
    required this.sharesTop,
    required this.iconOnly,
    required super.child,
  });

  /// The other top corner names the live camera ([LiveviewChip]), so the marker
  /// keeps to what that leaves.
  final bool sharesTop;

  /// See [WallCamera.crowded].
  final bool iconOnly;

  static _TopEdge of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_TopEdge>()!;

  @override
  bool updateShouldNotify(_TopEdge old) =>
      sharesTop != old.sharesTop || iconOnly != old.iconOnly;
}

/// Tells the tile how much of the corner [child] takes while it is mounted.
class _CornerMark extends StatefulWidget {
  const _CornerMark({
    required this.width,
    required this.onChange,
    required this.child,
  });

  final double width;
  final void Function(Object mark, double width) onChange;
  final Widget child;

  @override
  State<_CornerMark> createState() => _CornerMarkState();
}

class _CornerMarkState extends State<_CornerMark> {
  // Mounting and going both happen while the tree is locked.
  void _report(double width) {
    final onChange = widget.onChange;
    WidgetsBinding.instance.addPostFrameCallback((_) => onChange(this, width));
  }

  @override
  void initState() {
    super.initState();
    _report(widget.width);
  }

  @override
  void didUpdateWidget(_CornerMark old) {
    super.didUpdateWidget(old);
    if (old.width != widget.width) _report(widget.width);
  }

  @override
  void dispose() {
    _report(0);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

class _Snapshots extends StatefulWidget {
  const _Snapshots({
    required this.url,
    required this.cacheWidth,
    required this.onCorner,
    required this.onUnauthorized,
  });

  final String url;
  final int cacheWidth;

  final void Function(Object mark, double width) onCorner;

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

  /// The address a snapshot was refused at with 401: asked again, it would be
  /// refused again, until a new token changes it.
  String? _refused;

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
      if (!_shown || _refused == widget.url) return;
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
    final edge = _TopEdge.of(context);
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
                _refused = widget.url;
                Future.microtask(widget.onUnauthorized);
              }
              return const SizedBox.expand();
            },
          ),
        ),
        FractionallySizedBox(
          alignment: AlignmentDirectional.topEnd,
          widthFactor: edge.sharesTop && !edge.iconOnly
              ? LiveviewChip.restShare
              : 1,
          child: Container(
            alignment: AlignmentDirectional.topEnd,
            // The icon lines up with the name and the fault beside it.
            padding: EdgeInsets.all(
              edge.iconOnly ? DashSpace.md : DashSpace.sm,
            ),
            // Back to normal size when a zoomed picture falls to snapshots: the
            // pill must be on screen, or a still frame passes for live.
            child: _marked(
              context,
              ResetsZoom(
                // Fades in with the first snapshot, so the stream falling away
                // reads as a change and not a glitch.
                child: AnimatedOpacity(
                  opacity: _settled ? 1 : 0,
                  duration: fade,
                  curve: DashMotion.curve,
                  child: edge.iconOnly
                      ? _pausedIcon(t, l10n)
                      // A pill does not ellipsize; on a narrow tile it shrinks
                      // instead.
                      : FittedBox(
                          fit: BoxFit.scaleDown,
                          child: DashPill(
                            label: l10n.wallLivePaused,
                            accent: t.accentOrange,
                            accentInk: t.accentOrangeInk,
                            icon: _pausedGlyph,
                            dense: true,
                          ),
                        ),
                ),
              ),
            ),
          ),
        ),
        // Last, so taking it away shifts nothing. The stream is still being asked for while no snapshot is on screen,
        // which is all the frozen frame under it says.
        if (!_settled)
          Align(
            alignment: AlignmentDirectional.topEnd,
            child: _CornerMark(
              width: CameraRetryingBadge.extent,
              onChange: widget.onCorner,
              child: const CameraRetryingBadge(),
            ),
          ),
      ],
    );
  }

  static const _pausedGlyph = Icons.pause_circle_outline_rounded;

  /// The icon's width even while the pill shows, so a fault that comes finds
  /// its room in the same frame.
  Widget _marked(BuildContext context, Widget marker) => _CornerMark(
    // Until then the spinner has the corner.
    width: _settled
        ? MediaQuery.textScalerOf(context).scale(DashIcon.sm) +
              DashSpace.xs * 2 +
              DashSpace.md
        : 0,
    onChange: widget.onCorner,
    child: marker,
  );

  Widget _pausedIcon(DashTokens t, AppLocalizations l10n) => DecoratedBox(
    decoration: BoxDecoration(
      color: const Color(0xB3000000),
      borderRadius: BorderRadius.circular(DashRadius.md),
    ),
    child: Padding(
      padding: const EdgeInsets.all(DashSpace.xs),
      child: Icon(
        _pausedGlyph,
        size: DashIcon.sm,
        applyTextScaling: true,
        color: t.accentOrangeInk,
        semanticLabel: l10n.wallLivePaused,
      ),
    ),
  );
}
