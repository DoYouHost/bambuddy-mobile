import 'dart:async';

/// The chamber light of one printer while its plate check is open. Shared by the
/// visits of the screen: one that opens while the last is still leaving takes
/// the light over, and only the last to go puts it out.
///
/// The server may take two requests at once in either order, so they go one at a
/// time, and each decides whether it is still needed when its turn comes.
class PlateCheckLight {
  PlateCheckLight._();

  /// The light behind [key], the server and the printer. Kept for good: there
  /// are as many as printers, and one let go too early would leave a visit
  /// that follows with no request to wait for.
  factory PlateCheckLight.of(Object key) =>
      _all.putIfAbsent(key, PlateCheckLight._);

  static final _all = <Object, PlateCheckLight>{};

  int _visits = 0;
  bool _ours = false;

  /// The last turn taken, null once it is over.
  Future<void>? _last;

  /// Whether a visit lit it, or is lighting it, and nobody has put it out.
  bool get isOurs => _ours;

  void enter() => _visits++;

  /// Lights it with [send], which answers whether it did; true at once when
  /// another visit already has. [send] itself says no when its visit has left.
  Future<bool> light(Future<bool> Function() send) => _inTurn(() async {
    if (_ours) return true;
    _ours = true;
    var lit = false;
    try {
      return lit = await send();
    } finally {
      _ours = lit;
    }
  });

  /// Sends [putOut] once the last visit has left, if one of them lit it.
  Future<void> leave(Future<void> Function() putOut) {
    _visits--;
    return _inTurn(() async {
      if (_visits > 0 || !_ours) return;
      _ours = false;
      await putOut();
    });
  }

  Future<T> _inTurn<T>(Future<T> Function() turn) async {
    final before = _last;
    final over = Completer<void>();
    _last = over.future;
    try {
      // Also with nothing before: a screen may not change a provider as it goes.
      await before;
      return await turn();
    } finally {
      if (identical(_last, over.future)) _last = null;
      over.complete();
    }
  }
}
