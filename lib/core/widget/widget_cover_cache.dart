import 'dart:io';

import 'package:dio/dio.dart';
import 'package:path_provider/path_provider.dart';

import '../api/media_auth.dart';
import '../api/media_fetch.dart';

/// Fetches and caches the current print cover (`cover_url`) to a file, whose path
/// the home screen widget reads (native provider decodes it via `setImageViewBitmap`).
/// The cover is authenticated as a media credential (NOT the Bearer header —
/// see archive-thumbnail-auth-m5 memory), so we fetch with bare Dio using a
/// freshly resolved [MediaAuth] and retry on 401.
///
/// Cache state is per-isolate (static): the foreground app and background isolate have
/// separate instances — each fetches once per `cover_url` change. The file is fixed
/// (`widget_cover.jpg`) and overwritten, so it doesn't grow.
class WidgetCoverCache {
  WidgetCoverCache._();

  static String? _lastUrl;
  static String? _lastPath;

  /// Returns the local cover file path, or `null` (missing/failed). Skips fetching
  /// if `cover_url` hasn't changed since the last call.
  static Future<String?> fetch({
    required String baseUrl,
    required String coverPath,
    required Dio dio,
    required Future<MediaAuth> Function({bool forceRefresh}) auth,
  }) async {
    final url = '$baseUrl$coverPath';
    if (url == _lastUrl && _lastPath != null) return _lastPath;

    try {
      final bytes = await mediaBytes(url, dio, auth);
      if (bytes == null || bytes.isEmpty) return null;
      final dir = await getApplicationSupportDirectory();
      final file = File('${dir.path}/widget_cover.jpg');
      // Foreground app and background service both fetch to this same fixed
      // path with no lock between them — a direct write could interleave with
      // a concurrent one and leave a torn file the native widget then tries to
      // decode. Write to a per-call temp file and rename into place: rename
      // within the same directory is atomic, so a reader only ever sees a
      // fully-written file, whichever isolate wrote it last.
      final tmp = File(
        // Real time: a fixed test clock would repeat the name.
        '${file.path}.${DateTime.now().microsecondsSinceEpoch}.tmp',
      );
      await tmp.writeAsBytes(bytes, flush: true);
      await tmp.rename(file.path);
      _lastUrl = url;
      _lastPath = file.path;
      return file.path;
    } on Object {
      // Cover fetch failure cannot break widget publication.
      return null;
    }
  }

  /// Clears the cached URL — forces a re-fetch on the next publish
  /// (e.g., when a print finishes and the cover should disappear).
  static void reset() {
    _lastUrl = null;
    _lastPath = null;
  }
}
