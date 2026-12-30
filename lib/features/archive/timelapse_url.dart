import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:video_player/video_player.dart';

import '../../core/api/api_exceptions.dart';
import '../../core/api/endpoints.dart';
import '../../core/api/loopback_proxy.dart';
import '../../core/api/media_auth.dart';
import '../../providers.dart';

/// The video's URL and the credential baked into it — the exports need it
/// again, and re-minting it per action would be wasteful.
typedef TimelapseSource = ({String url, MediaAuth auth});

/// Builds the URL both the player and the editor's preview stream from.
///
/// This is the one archive route gated on the media credential rather than on
/// the auth header, so the URL carries its own and cannot go through the Dio
/// client's interceptor. When that credential is a header instead of a token
/// ([MediaAuth]), the player has to be handed it separately.
///
/// [version] is the cache-buster the web UI also appends: after an edit the
/// file behind the URL is a different video. Returns null when there is no
/// server profile; throws whatever minting the credential throws.
///
/// [runId] is one print's own video; without it the archive's, which is its
/// latest print's.
Future<TimelapseSource?> timelapseSource(
  WidgetRef ref,
  int archiveId, {
  int? runId,
  int version = 0,
  bool freshToken = false,
}) async {
  final baseUrl = ref.read(serverProfileProvider)?.baseUrl;
  if (baseUrl == null) return null;
  final auth = await ref
      .read(mediaAuthServiceProvider)
      .auth(forceRefresh: freshToken);
  return (
    url: auth.sign(
      '$baseUrl${runId == null ? Endpoints.archiveTimelapse(archiveId) : Endpoints.archiveRunTimelapse(archiveId, runId)}?v=$version',
    ),
    auth: auth,
  );
}

/// The player for a [TimelapseSource].
///
/// Both halves of the credential have to reach it: the token rides in the URL,
/// but an `X-API-Key` session has no token and carries a header instead, so a
/// player built from `source.url` alone loads nothing at all for those users.
/// One constructor, so the next screen cannot take only the half it can see —
/// the editor's preview did exactly that and failed silently.
///
/// ExoPlayer is not `dart:io`: a private CA, a client certificate (#62, #65) or
/// a login gateway's credential (#72, #92) means nothing to it, and it follows a
/// redirect with every header it was given, an API key among them. So a video that
/// needs any of these comes through the app's loopback bridge, fetched by `dart:io`
/// with the whole identity, and the player is pointed at that.
Future<VideoPlayerController> timelapsePlayer(TimelapseSource source) async {
  final url = Uri.parse(source.url);
  if (source.auth.headers.isEmpty && !needsLoopbackBridge(url)) {
    return VideoPlayerController.networkUrl(url);
  }
  final lease = await LoopbackProxy.lease();
  return _BridgedPlayer(lease.expose(url, headers: source.auth.headers), lease);
}

/// Why the login gateway refused what [player] asked for, when it did: the
/// player itself only knows that the video did not load.
EdgeAccessException? gatewayRefusalOf(VideoPlayerController? player) =>
    player is _BridgedPlayer ? player._lease.refused : null;

/// A player that gives the bridge back with itself.
class _BridgedPlayer extends VideoPlayerController {
  _BridgedPlayer(super.url, this._lease) : super.networkUrl();

  final LoopbackLease _lease;

  @override
  Future<void> dispose() async {
    try {
      await super.dispose();
    } finally {
      await _lease.release();
    }
  }
}
