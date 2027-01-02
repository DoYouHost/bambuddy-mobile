import 'package:dio/dio.dart';
import 'package:path_provider/path_provider.dart';

import '../api/media_auth.dart';
import '../api/media_fetch.dart';
import '../replace_file.dart';

/// Fetches a printer's current cover (`cover_url`) into a file the home-screen
/// widget reads.
/// The cover is authenticated as a media credential (NOT the Bearer header —
/// see archive-thumbnail-auth-m5 memory), so we fetch with bare Dio using a
/// freshly resolved [MediaAuth] and retry on 401.
///
/// Cache state is per-isolate (static): the foreground app and background isolate have
/// separate instances — each fetches once per `cover_url` change. One file per
/// printer of a server, overwritten, so they do not pile up.
class WidgetCoverCache {
  WidgetCoverCache._();

  /// Counts [resetAll], for a fetch it overtook.
  static int _round = 0;

  /// By what the cover is, not by where it was fetched from: the server's other
  /// address has the same one.
  static final _last = <int, ({String cover, String path})>{};

  /// Returns the local cover file path, or `null` (missing/failed). Skips fetching
  /// if `cover_url` hasn't changed since the last call.
  static Future<String?> fetch({
    required String serverId,
    required int printerId,
    required String baseUrl,
    required String coverPath,
    required Dio dio,
    required Future<MediaAuth> Function({bool forceRefresh}) auth,
  }) async {
    final url = '$baseUrl$coverPath';
    final cover = '$serverId $coverPath';
    final last = _last[printerId];
    if (last != null && last.cover == cover) return last.path;

    final round = _round;
    try {
      final bytes = await mediaBytes(url, dio, auth);
      if (bytes == null || bytes.isEmpty) return null;
      final dir = await getApplicationSupportDirectory();
      // The app was away or has left the server meanwhile, and the other isolate
      // may have put a later print's there.
      if (round != _round) return null;
      final path = await replaceFile(
        '${dir.path}/widget_cover_${serverId}_$printerId.jpg',
        bytes,
      );
      if (round == _round) _last[printerId] = (cover: cover, path: path);
      return path;
    } on Object {
      // Cover fetch failure cannot break widget publication.
      return null;
    }
  }

  /// Has [printerId]'s next cover fetched even under the same address.
  static void reset(int printerId) => _last.remove(printerId);

  /// The same for every printer: the file may be the other isolate's by now, or
  /// an ended print's whose end this one never saw.
  static void resetAll() {
    _last.clear();
    _round++;
  }
}
