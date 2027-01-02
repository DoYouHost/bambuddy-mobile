import 'dart:async';

/// At most one pending timer per key: a new one replaces the last.
class KeyedTimers<K> {
  final _timers = <K, Timer>{};

  void start(K key, Duration delay, void Function() onFired) {
    _timers[key]?.cancel();
    _timers[key] = Timer(delay, () {
      _timers.remove(key);
      onFired();
    });
  }

  void cancelAll() {
    for (final timer in _timers.values) {
      timer.cancel();
    }
    _timers.clear();
  }
}
