import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/dash_theme.dart';
import 'package:app_diagnostics/app_diagnostics.dart';
import '../../core/api/endpoints.dart';
import '../../l10n/app_localizations.dart';
import '../../providers.dart';
import '../common/picture_token.dart';
import '../common/photo_pager.dart';
import 'camera_access.dart';
import 'mjpeg_view.dart';
import 'demo_camera_feed.dart';
import 'liveview_bar.dart';
import 'zoomable.dart';

/// Full-screen camera view (MJPEG). Stream lives only while screen is
/// mounted: [MjpegView] closes the connection on `dispose` (pop route) and
/// while the app is in the background.
///
/// Stream token (~60 min) from [cameraTokenProvider]; on 401 (expiry)
/// once force re-mint and restart stream.
class CameraView extends ConsumerStatefulWidget {
  const CameraView({
    super.key,
    required this.printerId,
    required this.printerName,
  });

  final int printerId;
  final String printerName;

  @override
  ConsumerState<CameraView> createState() => _CameraViewState();
}

class _CameraViewState extends ConsumerState<CameraView> {
  /// Token for which we already forced re-mint after 401 — protects against
  /// refresh loop if error doesn't stem from expired token.
  String? _remintedFor;

  /// The refused stream already asked about, so a rebuild does not ask again.
  Object? _askedAbout;

  void _retry() {
    setState(() => _remintedFor = null);
    ref.read(cameraTokenServiceProvider).invalidate();
    ref.invalidate(cameraTokenProvider);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final profile = ref.watch(serverProfileProvider);
    final baseUrl = ref.watch(serverUrlProvider);
    final refusal = cameraRefusal(
      l10n,
      ref.watch(cameraAccessProvider(widget.printerId)),
    );

    // The theme's own bar colours win over a bar's `foregroundColor`, so a
    // light theme drew the arrow and the name dark on black.
    return OnBlack(
      child: Scaffold(
        backgroundColor: Colors.black,
        appBar: loggedAppBar(
          AppBar(
            title: Text(widget.printerName),
            backgroundColor: Colors.black,
          ),
        ),
        bottomNavigationBar: refusal == null
            ? LiveviewBar(printerId: widget.printerId)
            : null,
        body: Stack(
          alignment: Alignment.center,
          children: [
            Center(
              // The demo has no MJPEG source; it shows a frame it ships with, and
              // explains when a printer has none (the offline one).
              // No token is minted and no stream opened for a closed camera.
              child: refusal != null
                  ? CameraRefused(refusal)
                  : profile?.isDemo == true
                  ? SizedBox.expand(
                      child: Zoomable(
                        builder: (_, _) => DemoCameraFeed(
                          printerId: widget.printerId,
                          empty: ResetsZoom(
                            child: _DemoUnavailable(
                              text: l10n.cameraDemoUnavailable,
                            ),
                          ),
                        ),
                      ),
                    )
                  : baseUrl == null
                  ? _Message(text: l10n.cameraError, onRetry: _retry)
                  : ref
                        .watch(cameraTokenProvider)
                        .when(
                          loading: () => _Loading(text: l10n.cameraConnecting),
                          error: (_, _) =>
                              _Message(text: l10n.cameraError, onRetry: _retry),
                          data: (token) => _stream(baseUrl, token, l10n),
                        ),
            ),
            LiveviewSwitching(printerId: widget.printerId),
          ],
        ),
      ),
    );
  }

  Widget _stream(String baseUrl, String token, AppLocalizations l10n) {
    final url =
        '$baseUrl${Endpoints.cameraStream(widget.printerId)}?token=$token';
    return SizedBox.expand(
      child: Zoomable(
        builder: (context, zoomed) => LayoutBuilder(
          builder: (context, box) => MjpegView(
            url: url,
            fit: BoxFit.contain,
            // `contain` never draws wider than the box; only a zoomed picture
            // is decoded larger ([cameraDecodeWidth]).
            cacheWidth: box.maxWidth.isFinite
                ? cameraDecodeWidth(
                    box.maxWidth,
                    MediaQuery.devicePixelRatioOf(context),
                    zoomed: zoomed,
                  )
                : null,
            // Centred here: inside the zoom the child is given the whole box,
            // where a bare `Column` would stick to its top.
            loading: (_) => Center(
              child: ResetsZoom(child: _Loading(text: l10n.cameraConnecting)),
            ),
            retrying: (_) => const CameraRetryingBadge(),
            error: (context, error) {
              // 401 = token expired -> once force re-mint and restart stream.
              // Until the new one comes the old one is still here, refused.
              if (_isTokenExpired(error) &&
                  (_remintedFor != token ||
                      ref.read(cameraTokenProvider).isLoading)) {
                if (_remintedFor != token) {
                  _remintedFor = token;
                  unawaited(remintCameraToken(ref, token));
                }
                return Center(
                  child: ResetsZoom(
                    child: _Loading(text: l10n.cameraConnecting),
                  ),
                );
              }
              // The server's 403 on a stream is "not your print" (#3854).
              if (error is MjpegHttpStatus &&
                  error.status == 403 &&
                  !identical(_askedAbout, error)) {
                _askedAbout = error;
                Future.microtask(() {
                  if (mounted) recheckCameraAccess(ref);
                });
              }
              return Center(
                child: ResetsZoom(
                  child: _Message(text: l10n.cameraError, onRetry: _retry),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

/// A closed camera: why, and nothing to retry. Scrolls where the room is small
/// (the Move sheet) rather than shrinking or clipping the sentence.
class CameraRefused extends StatelessWidget {
  const CameraRefused(this.reason, {super.key});

  final String reason;

  @override
  Widget build(BuildContext context) => Center(
    child: SingleChildScrollView(
      padding: const EdgeInsets.all(DashSpace.md),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.videocam_off,
            color: Colors.white54,
            size: DashIcon.xl,
          ),
          const SizedBox(height: DashSpace.sm),
          Text(
            reason,
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.white70),
          ),
        ],
      ),
    ),
  );
}

bool _isTokenExpired(Object error) =>
    error is MjpegHttpStatus && error.status == 401;

class _DemoUnavailable extends StatelessWidget {
  const _DemoUnavailable({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(DashSpace.xl),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.videocam_off,
            color: Colors.white54,
            size: DashIcon.xxl,
          ),
          const SizedBox(height: DashSpace.md),
          Text(
            text,
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.white70),
          ),
        ],
      ),
    );
  }
}

class _Loading extends StatelessWidget {
  const _Loading({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const CircularProgressIndicator(color: Colors.white),
        const SizedBox(height: DashSpace.lg),
        Text(text, style: const TextStyle(color: Colors.white70)),
      ],
    );
  }
}

/// Sits in the corner of the last frame while the stream is being retried. The
/// picture is frozen but still worth more than an error message a blip will
/// outlive — this is what says so.
class CameraRetryingBadge extends StatelessWidget {
  const CameraRetryingBadge({super.key});

  /// How far it reaches in from the picture's edge.
  static const double extent = DashSpace.md + DashSpace.sm * 2 + DashSize.d16;

  @override
  Widget build(BuildContext context) {
    return ResetsZoom(
      child: Semantics(
        label: AppLocalizations.of(context).cameraConnecting,
        liveRegion: true,
        child: Container(
          margin: const EdgeInsets.all(DashSpace.md),
          padding: const EdgeInsets.all(DashSpace.sm),
          decoration: const BoxDecoration(
            color: Colors.black54,
            shape: BoxShape.circle,
          ),
          child: const SizedBox.square(
            dimension: DashSize.d16,
            child: CircularProgressIndicator(
              strokeWidth: DashStroke.regular,
              color: Colors.white,
            ),
          ),
        ),
      ),
    );
  }
}

class _Message extends StatelessWidget {
  const _Message({required this.text, required this.onRetry});

  final String text;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Padding(
      padding: const EdgeInsets.all(DashSpace.xl),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.videocam_off,
            color: Colors.white54,
            size: DashIcon.xxl,
          ),
          const SizedBox(height: DashSpace.md),
          Text(
            text,
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.white70),
          ),
          const SizedBox(height: DashSpace.lg),
          FilledButton(
            onPressed: onRetry,
            child: Text(l10n.retry),
          ).tagged('camera.retry'),
        ],
      ),
    );
  }
}
