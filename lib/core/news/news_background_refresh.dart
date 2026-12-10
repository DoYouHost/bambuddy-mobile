import 'dart:async';

import 'package:app_news_core/app_news_core.dart';

/// Asks the news hosts now and then while the print monitor runs, so the inbox is
/// current when the app is opened. Silent by design: no alert is raised for a post.
///
/// A fresh client every tick, so nothing is held for the hours between two. The
/// state file is shared with the UI isolate: [NewsClient.refresh] reads it again
/// each time, so neither side asks sooner than the interval after the other.
class NewsBackgroundRefresh {
  NewsBackgroundRefresh({
    required this.enabled,
    required this.openClient,
    this.every = const Duration(hours: 1),
    this.onFailure,
  });

  /// Read on every tick: the switch may be turned off while the service runs.
  final Future<bool> Function() enabled;
  final Future<NewsClient> Function() openClient;
  final Duration every;
  final void Function(Object error)? onFailure;

  Timer? _timer;
  var _busy = false;
  var _stopped = false;

  void start() {
    _stopped = false;
    _timer ??= Timer.periodic(every, (_) => unawaited(tick()));
  }

  void stop() {
    _stopped = true;
    _timer?.cancel();
    _timer = null;
  }

  /// One look. Never throws: a failed one is the same as no look.
  Future<void> tick() async {
    if (_busy) return;
    _busy = true;
    try {
      // Checked after each wait: the service may have been torn down meanwhile,
      // and a request must not start in a dying isolate.
      if (!await enabled() || _stopped) return;
      final client = await openClient();
      if (_stopped) return;
      await client.refresh();
    } on Object catch (e) {
      onFailure?.call(e);
    } finally {
      _busy = false;
    }
  }
}
