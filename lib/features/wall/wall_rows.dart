import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../core/theme/dash_theme.dart';

/// The rows of one panel list: a row that arrives opens its room and fades in,
/// one that leaves fades out and closes it, and the rest slide to make way.
/// Without it a new fault or job just appears, and the list below it jumps.
///
/// Rows are found by [idOf]. The list the wall opened with is drawn as it is,
/// and with animations off a row appears and goes at once.
class WallRows<T> extends StatefulWidget {
  const WallRows({
    super.key,
    required this.items,
    required this.idOf,
    required this.builder,
    this.empty,
  });

  final List<T> items;
  final Object Function(T item) idOf;
  final Widget Function(T item) builder;

  /// Shown while there are no rows, once the last one has closed.
  final Widget? empty;

  @override
  State<WallRows<T>> createState() => _WallRowsState<T>();
}

class _Entry<T> {
  const _Entry(this.id, this.item, {this.fresh = false, this.leaving = false});

  final Object id;
  final T item;

  /// Arrived after the list was first drawn, so it opens rather than stands.
  final bool fresh;
  final bool leaving;
}

class _WallRowsState<T> extends State<WallRows<T>> {
  late List<_Entry<T>> _rows = [
    for (final (at, i) in widget.items.indexed)
      _Entry(_idsOf(widget.items)[at], i),
  ];

  /// [WallRows.idOf] for each item, made unique: two equal faults on one
  /// printer would otherwise share a key, which a `Column` refuses.
  List<Object> _idsOf(List<T> items) {
    final seen = <Object, int>{};
    return [
      for (final i in items)
        // Always the pair, so an id that is itself such a pair cannot clash.
        (
          widget.idOf(i),
          seen.update(widget.idOf(i), (n) => n + 1, ifAbsent: () => 0),
        ),
    ];
  }

  @override
  void didUpdateWidget(WallRows<T> old) {
    super.didUpdateWidget(old);
    final reduced = DashMotion.reduced(context);
    final before = {for (final e in _rows) e.id: e};
    final ids = _idsOf(widget.items);
    final now = <_Entry<T>>[
      for (final (at, i) in widget.items.indexed)
        _Entry(ids[at], i, fresh: !reduced && (before[ids[at]]?.fresh ?? true)),
    ];
    final kept = {for (final e in now) e.id};
    // A row on its way out keeps its place until it has closed.
    if (!reduced) {
      for (final (at, e) in _rows.indexed) {
        if (kept.contains(e.id)) continue;
        now.insert(
          math.min(at, now.length),
          _Entry(e.id, e.item, leaving: true),
        );
      }
    }
    _rows = now;
  }

  void _gone(Object id) {
    if (!mounted) return;
    setState(() => _rows.removeWhere((e) => e.id == id && e.leaving));
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      if (_rows.isEmpty && widget.empty != null) widget.empty!,
      for (final e in _rows)
        _Row(
          key: ValueKey(e.id),
          opens: e.fresh,
          leaving: e.leaving,
          onGone: () => _gone(e.id),
          child: widget.builder(e.item),
        ),
    ],
  );
}

class _Row extends StatefulWidget {
  const _Row({
    super.key,
    required this.opens,
    required this.leaving,
    required this.onGone,
    required this.child,
  });

  final bool opens;
  final bool leaving;
  final VoidCallback onGone;
  final Widget child;

  @override
  State<_Row> createState() => _RowState();
}

class _RowState extends State<_Row> with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: DashMotion.value,
    value: widget.opens ? 0 : 1,
  );
  late final Animation<double> _eased = CurvedAnimation(
    parent: _controller,
    curve: DashMotion.curve,
  );
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (widget.opens) _controller.forward();
  }

  @override
  void didUpdateWidget(_Row old) {
    super.didUpdateWidget(old);
    if (widget.leaving == old.leaving) return;
    if (widget.leaving) {
      // A row that comes back cancels this, and then is not dropped.
      _controller.reverse().orCancel.then<void>(
        (_) => widget.onGone(),
        onError: (_) {},
      );
    } else {
      _controller.forward();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SizeTransition(
    sizeFactor: _eased,
    alignment: Alignment.topCenter,
    child: FadeTransition(opacity: _eased, child: widget.child),
  );
}
