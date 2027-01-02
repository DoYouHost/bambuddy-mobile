import 'dart:async';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

import '../../core/theme/dash_theme.dart';
import 'mjpeg_frames.dart';

/// The server answered, but not with a stream we can show — the status is what
/// tells an expired token from a printer that is not there.
class MjpegHttpStatus implements Exception {
  const MjpegHttpStatus(this.status);

  final int status;

  @override
  String toString() => 'MjpegHttpStatus($status)';
}

/// The server closed the stream without an error.
class MjpegStreamEnded implements Exception {
  const MjpegStreamEnded();

  @override
  String toString() => 'MjpegStreamEnded';
}

/// Whether [a] and [b] are the same stream with only the `?token=` changed —
/// what the proactive camera-token refresher does to every URL once an hour.
bool sameStreamExceptToken(String a, String b) {
  final ua = Uri.tryParse(a);
  final ub = Uri.tryParse(b);
  if (ua == null || ub == null) return false;
  // Gaining or losing the token is a change of credentials, not a refresh.
  if (!ua.queryParameters.containsKey('token') ||
      !ub.queryParameters.containsKey('token')) {
    return false;
  }
  Map<String, String> rest(Uri u) => Map.of(u.queryParameters)..remove('token');
  final qa = rest(ua);
  final qb = rest(ub);
  return ua.replace(query: '') == ub.replace(query: '') &&
      qa.length == qb.length &&
      qa.entries.every((e) => qb[e.key] == e.value);
}

/// Renders an MJPEG stream (`multipart/x-mixed-replace`).
///
/// The connection lives exactly as long as the widget is mounted, shown and the
/// app is in the foreground; going to the background stops the socket but keeps
/// the last frame on screen, so returning to it does not flash a spinner.
///
/// "Shown" is [TickerMode], which the navigator turns off for a route another
/// opaque route covers and `StatefulShellRoute` for a tab that is not on
/// screen. Without it the camera wall kept every tile streaming and decoding
/// behind the full-screen camera a tile opens.
///
/// A connection that drops is retried on its own, on the backoff in
/// [reconnectDelays]: a two-second Wi-Fi blip is not something the user should
/// have to tap a button about, and the view this replaced (`flutter_mjpeg` with
/// `isLive`) healed from one by itself. A response with an HTTP status is the
/// exception — the server answered, and what to do about a 401 is the caller's
/// policy, not a delay.
///
/// While that retry is working the last frame stays on screen under
/// [retrying], and [error] waits: a blip is over before anyone has read an
/// error message, and swapping the picture for one costs the user the view they
/// came for. Once the backoff has been through [reconnectDelays] once the drop
/// has outlived a blip, and [error] takes over — as it does immediately when
/// there is no frame to keep.
///
/// **On `HttpClient` rather than the app's Dio.** Dio returns the status and the
/// headers of a `multipart/x-mixed-replace` response and then never emits a byte
/// of the body — proved on a device against a local MJPEG server in
/// `integration_test/camera_stream_test.dart`, where the same server feeds an
/// `HttpClient` frame after frame. Nothing Dio adds is needed here anyway: the
/// stream is authorised by the `?token=` in the URL, not by an interceptor.
class MjpegView extends StatefulWidget {
  const MjpegView({
    super.key,
    required this.url,
    required this.loading,
    required this.error,
    required this.retrying,
    this.fit,
    this.cacheWidth,
    this.fadeIn = false,
    this.keepFrameOnError = false,
    this.restart = 0,
    this.idleTimeout = const Duration(seconds: 15),
    this.reconnectDelays = const [
      Duration(seconds: 1),
      Duration(seconds: 2),
      Duration(seconds: 4),
      Duration(seconds: 8),
    ],
  });

  final String url;
  final WidgetBuilder loading;
  final Widget Function(BuildContext context, Object error) error;

  /// Painted over the last frame while a dropped stream is being retried,
  /// aligned to the top corner. Without it a frozen picture is indisting-
  /// uishable from a live one that happens to be of a still printer.
  final WidgetBuilder retrying;

  final BoxFit? fit;

  /// Decode frames at this width rather than the camera's own. A wall of
  /// small tiles otherwise decodes a 1080p frame per tile, several times a
  /// second each, and the full-screen camera a 1920 px frame for a phone
  /// 1080 px wide.
  final int? cacheWidth;

  /// The first frame comes up from black over [DashMotion.value] instead of
  /// cutting in. Only the first one of this stream: later frames, and the
  /// picture coming back after a dropped connection, are drawn as they are.
  final bool fadeIn;

  /// Keeps the last frame on screen under what [error] draws, and lets [error]
  /// fade away over the first frame of the stream that comes back. Without it
  /// the error replaces the picture at once and the next frame replaces the
  /// error, which is what a full-screen camera with its message wants and what
  /// a tile that falls back to snapshots does not.
  ///
  /// [error] is built while it is showing and not again while it fades out: a
  /// caller whose builder has side effects (the wall tile's re-mint and
  /// restream timer) would otherwise repeat them for an error that is over.
  final bool keepFrameOnError;

  /// Opens the stream again, on the same state, when this changes. A new key
  /// would do the same and take the frame and the error with it.
  final int restart;

  /// How long a live stream may say nothing before it counts as dead. A remote
  /// connection is slow, not silent — 15 s is the same figure the app's HTTP
  /// client uses for a receive.
  final Duration idleTimeout;

  /// Waits before the first, second, … reconnect; the last one repeats for as
  /// long as the stream keeps failing. The counter is reset by a frame, so a
  /// connection that comes back and drops again starts over at the front.
  /// Empty switches the retry off.
  final List<Duration> reconnectDelays;

  @override
  State<MjpegView> createState() => _MjpegViewState();
}

class _MjpegViewState extends State<MjpegView> with WidgetsBindingObserver {
  /// Also the identity of the current attempt: an event from an older one —
  /// the error a closed socket raises, above all — is not this stream's news.
  HttpClient? _client;
  Uint8List? _frame;

  /// A frame has been drawn, so a later one does not fade in again.
  bool _faded = false;

  /// What [MjpegView.error] last drew, kept while it fades out over the frame
  /// of a stream that came back ([MjpegView.keepFrameOnError]).
  Widget? _heldError;

  /// The error is on screen until a live frame replaces it, not only while
  /// [_showsError] says so: a resume, an uncover or a re-minted token clears the
  /// error and starts the stream again, and the picture it fell back to is still
  /// the truest one until that stream delivers. Set while the error shows,
  /// cleared by the frame.
  bool _holding = false;
  Object? _error;
  Timer? _reconnect;
  int _attempt = 0;

  /// Null until the first [didChangeDependencies], which is what starts the
  /// first connection — `initState` cannot read [TickerMode] yet.
  bool? _shown;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final shown = TickerMode.valuesOf(context).enabled;
    if (shown == _shown) return;
    _shown = shown;
    if (shown) {
      // Coming back is a "try again", as it is on resume.
      _attempt = 0;
      _error = null;
      unawaited(_start());
    } else {
      _stop();
    }
  }

  @override
  void didUpdateWidget(MjpegView old) {
    super.didUpdateWidget(old);
    if (old.cacheWidth != widget.cacheWidth) {
      // The frame on screen was cached under the old width, which [_show]
      // would no longer find to evict when the next frame replaces it.
      _evictAt(_frame, old.cacheWidth);
    }
    if (old.url == widget.url) {
      // Same stream, asked for again. Only an error showing is waiting for
      // that: a stream that has come back by itself since the request was made
      // is not restarted, and a held error whose stream is already being opened
      // again (a resume, a new token) or retried is not cut off. The error stays on screen until a frame replaces it, and a
      // failure of this attempt does not start the blip grace period over (the
      // fallback is already showing, which is what that period guards against).
      if (old.restart != widget.restart && _showsError) {
        _attempt = widget.reconnectDelays.length + 1;
        if (_shown ?? false) unawaited(_start());
      }
      return;
    }
    if (sameStreamExceptToken(old.url, widget.url)) {
      // A live stream survives a re-minted token: the server checks the token
      // only when the connection opens (a route dependency; the fan-out never
      // re-checks), and `_start` reads `widget.url`, so the next reconnect
      // already carries the new one. Restarting here blanked every open camera
      // to a spinner once an hour. A stream stopped while hidden or in the
      // background has no connection to keep, but the same `_start` opens its
      // next one, so it keeps its frame too.
      if (_frame != null && _error == null) return;
      // Connecting or failed on the old token: start over on the new one, but
      // the picture is still this camera's, so it stays.
      _stop();
      _error = null;
      _attempt = 0;
      if (_shown ?? false) unawaited(_start());
      return;
    }
    // Any other change is another stream: the URL is what identifies it here,
    // not the widget position.
    _stop();
    _evict(_frame);
    _frame = null;
    _heldError = null;
    _holding = false;
    _faded = false;
    _error = null;
    _attempt = 0;
    if (_shown ?? false) unawaited(_start());
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      if (_client != null || !(_shown ?? false)) return;
      // Also when the stream is showing an error: coming back to the screen is
      // as clear a "try again" as the button is, and the blip that broke it is
      // usually over by now. The error goes too — with `_attempt` back at zero
      // it would otherwise replace the kept frame until the new connection
      // delivers one.
      setState(() {
        _attempt = 0;
        _error = null;
      });
      // After the first frame: callbacks reach observers before it, and a
      // token re-minted in the background reaches `widget.url` only in it.
      // Starting now opened the stream on the expired token, which the server
      // refused with a 401 and the caller re-minted for again.
      //
      // A vsync asked for by the resume still draws after a pause that beat
      // it, so the callback checks the app is still in front: the pause has
      // already been handled, and nothing would stop a stream opened here.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final inFront = switch (WidgetsBinding.instance.lifecycleState) {
          AppLifecycleState.resumed || AppLifecycleState.inactive => true,
          _ => false,
        };
        if (mounted && inFront && _client == null && (_shown ?? false)) {
          unawaited(_start());
        }
      });
    } else if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden) {
      _stop();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _stop();
    _evict(_frame);
    super.dispose();
  }

  void _stop() {
    _reconnect?.cancel();
    _reconnect = null;
    // Force, because a live stream never ends on its own: without it the socket
    // stays open behind whatever screen the user opened next.
    //
    // The subscription is deliberately not cancelled. Closing the socket makes
    // the response stream raise "Connection closed while receiving data", and a
    // cancelled subscription leaves that error with nobody to hand it to — an
    // unhandled async error. Left listening, it lands in `_fail`, which drops
    // it because the client it came from is no longer the current one.
    _client?.close(force: true);
    _client = null;
  }

  Future<void> _start() async {
    // Every entry point here has already stopped, except the one that did not:
    // a resume while a retry is pending would otherwise leave the connection it
    // opens behind when the timer opens the next one, with nobody left holding
    // the socket to close it.
    _stop();
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 8);
    _client = client;
    try {
      final response = await client
          .getUrl(Uri.parse(widget.url))
          .then((request) => request.close())
          .timeout(widget.idleTimeout);
      if (!mounted || !identical(_client, client)) {
        client.close(force: true);
        return;
      }
      if (response.statusCode < 200 || response.statusCode >= 300) {
        _fail(MjpegHttpStatus(response.statusCode), client);
        return;
      }
      mjpegFrames(response.timeout(widget.idleTimeout)).listen(
        (frame) {
          if (!mounted || !identical(_client, client)) return;
          _show(frame);
        },
        onError: (Object e) => _fail(e, client),
        onDone: () => _fail(const MjpegStreamEnded(), client),
      );
    } on Object catch (e) {
      _fail(e, client);
    }
  }

  void _show(Uint8List frame) {
    final previous = _frame;
    setState(() {
      _frame = frame;
      _error = null;
      _holding = false;
      _attempt = 0;
    });
    // `Image.memory` keys the image cache by the identity of the byte list, so
    // every frame is an entry of its own and a stream holds the cache at its
    // 100 MB ceiling — around a dozen decoded 1080p frames nothing will ever
    // ask for again. The widget keeps painting the one it is showing from its
    // own handle (that is what `gaplessPlayback` holds), not from the cache, so
    // dropping the entry does not take the picture with it.
    _evict(previous);
  }

  /// The cache key a frame is drawn under — the same one [_evict] must drop.
  ImageProvider _image(Uint8List frame) => _imageAt(frame, widget.cacheWidth);

  ImageProvider _imageAt(Uint8List frame, int? width) {
    final memory = MemoryImage(frame);
    // A zero width (a box not laid out yet) fails `TargetImageSize`'s assert.
    return width == null || width <= 0
        ? memory
        : ResizeImage(memory, width: width);
  }

  void _evict(Uint8List? frame) => _evictAt(frame, widget.cacheWidth);

  void _evictAt(Uint8List? frame, int? width) {
    if (frame != null) unawaited(_imageAt(frame, width).evict());
  }

  void _fail(Object error, HttpClient from) {
    if (!mounted || !identical(_client, from)) return;
    _stop();
    // A status is an answer, not a failure of the connection: retrying it on a
    // timer would replay an expired token at the server every few seconds while
    // the caller is already re-minting it. Nor is a URL that cannot be parsed
    // or opened — `Uri.parse` raises the first, a scheme `HttpClient` does not
    // speak the second, and the next attempt would be handed the same string.
    final transient =
        error is! MjpegHttpStatus &&
        error is! FormatException &&
        error is! ArgumentError;
    setState(() {
      _error = error;
      // Clearing the counter is what puts the error on screen: `_retrying`
      // holds the last frame in front of it, and an answer the caller has to
      // act on — a 401 it re-mints a token for — must not wait behind a
      // picture because a blip happened to come first.
      if (!transient) _attempt = 0;
    });
    if (transient) _scheduleReconnect();
  }

  void _scheduleReconnect() {
    final delays = widget.reconnectDelays;
    if (delays.isEmpty) return;
    final delay = delays[math.min(_attempt, delays.length - 1)];
    _attempt++;
    _reconnect = Timer(delay, () {
      if (!mounted) return;
      unawaited(_start());
    });
  }

  /// Whether the backoff is still inside its first pass through
  /// [MjpegView.reconnectDelays] — 15 s on the default, after which a drop has
  /// outlived anything worth calling a blip. A frame resets `_attempt`, and a
  /// failure that schedules no retry (a status, an unusable URL) clears it, so
  /// both reach [MjpegView.error] at once.
  bool get _retrying =>
      _attempt > 0 && _attempt <= widget.reconnectDelays.length;

  /// What [MjpegView.error] is for: a failure the backoff has been through, or
  /// one with no frame to keep on screen under it.
  bool get _showsError => _error != null && !(_retrying && _frame != null);

  @override
  Widget build(BuildContext context) {
    if (!widget.keepFrameOnError) {
      return _showsError ? widget.error(context, _error!) : _live(context);
    }
    return _keeping(context);
  }

  /// The tree of a view that keeps its frame under its error. One shape for
  /// all of its states, so the picture's element survives the error coming and
  /// going: a rebuilt one would lose the frame it holds while the next decodes.
  Widget _keeping(BuildContext context) {
    final fade = DashMotion.of(context, DashMotion.value);
    if (_showsError) {
      _holding = true;
      _heldError = widget.error(context, _error!);
    }
    final keep = _showsError || _holding;
    if (!keep && fade == Duration.zero) {
      // No fade to wait for, and a zero one never reports its end.
      _heldError = null;
    }
    final held = _heldError;
    final frame = _frame;
    return Stack(
      fit: StackFit.expand,
      children: [
        // The frame stays under the error, so a tile that fell to snapshots
        // never goes dark while the first one is on its way, and the error
        // fades away over the first frame of the stream that comes back (which
        // cannot fade in as well: the two together would dip to black).
        if (frame != null)
          _picture(context, frame, fade: held == null)
        else if (held != null)
          const SizedBox.expand()
        else
          widget.loading(context),
        if (held != null)
          AnimatedOpacity(
            opacity: keep ? 1 : 0,
            duration: fade,
            curve: DashMotion.curve,
            onEnd: _dropHeldError,
            child: held,
          ),
        // The error already says the picture is not live; the badge is for a
        // blip, where the frame is all there is.
        if (_retrying && frame != null && !keep)
          PositionedDirectional(
            top: 0,
            end: 0,
            child: widget.retrying(context),
          ),
      ],
    );
  }

  void _dropHeldError() {
    if (!mounted || _showsError || _holding) return;
    setState(() => _heldError = null);
  }

  Widget _live(BuildContext context) {
    final frame = _frame;
    if (frame == null) return widget.loading(context);
    final image = _picture(context, frame, fade: true);
    if (!_retrying) return image;
    return Stack(
      fit: StackFit.passthrough,
      children: [
        image,
        // Positioned, so the overlay is laid out loose: a parent that fills the
        // screen hands the stack tight constraints, which a plain child would
        // pass on and be stretched by.
        PositionedDirectional(top: 0, end: 0, child: widget.retrying(context)),
      ],
    );
  }

  /// The frame as a picture. [fade] is whether [MjpegView.fadeIn] may play for
  /// it: not under an error that is fading away over it.
  Widget _picture(BuildContext context, Uint8List frame, {required bool fade}) {
    final plain = Image(
      image: _image(frame),
      gaplessPlayback: true,
      fit: widget.fit,
    );
    final begin = fade && !_faded ? 0.0 : 1.0;
    if (widget.fadeIn) _faded = true;
    if (!widget.fadeIn) return plain;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: begin, end: 1),
      duration: DashMotion.of(context, DashMotion.value),
      curve: DashMotion.curve,
      builder: (context, v, picture) => Opacity(opacity: v, child: picture),
      child: plain,
    );
  }
}
