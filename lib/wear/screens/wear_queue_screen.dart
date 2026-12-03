import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/format/duration_format.dart';
import '../../core/models/queue_item.dart';
import '../../core/theme/dash_theme.dart';
import '../../core/watch/wear_queue_op.dart';
import '../../features/queue/queue_item_view.dart';
import '../../l10n/app_localizations.dart';
import '../wear_action.dart';
import '../wear_queue.dart';
import '../wear_theme.dart';
import '../widgets/wear_center_message.dart';
import '../widgets/wear_confirm_dialog.dart';
import '../widgets/wear_header.dart';
import '../widgets/wear_row.dart';
import '../widgets/wear_screen.dart';
import '../widgets/wear_scroll_view.dart';
import '../widgets/wear_spinner.dart';
import '../widgets/wear_toast.dart';
import 'wear_queue_history_screen.dart';
import 'wear_queue_job_screen.dart';

/// The way into the queue, from the printer list and a printer's screen.
class WearQueueEntry extends StatelessWidget {
  const WearQueueEntry({super.key, required this.pending});

  /// Jobs waiting, as the fleet poll counted them; null when it could not.
  final int? pending;

  @override
  Widget build(BuildContext context) {
    final title = AppLocalizations.of(context).navQueue;
    return OutlinedButton.icon(
      onPressed: () => Navigator.of(
        context,
      ).push(MaterialPageRoute<void>(builder: (_) => const WearQueueScreen())),
      icon: const Icon(Icons.format_list_numbered),
      label: Text(
        pending == null ? title : '$title · $pending',
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
    );
  }
}

/// Where a job runs and how long it takes, the phone row's status line.
String wearQueueJobLine(AppLocalizations l10n, QueueItem item) {
  final seconds = item.printTimeSeconds;
  return [
    item.printerName ?? queueTargetLabel(l10n, item),
    if (seconds != null) formatMinutes(l10n, seconds ~/ 60),
  ].join(' · ');
}

/// The whole queue, the printing jobs on top. A long press lifts a waiting job;
/// dragged to an edge of the face, the list scrolls under it.
class WearQueueScreen extends StatelessWidget {
  const WearQueueScreen({super.key});

  @override
  Widget build(BuildContext context) => const WearScreen(child: _QueueBody());
}

class _QueueBody extends ConsumerStatefulWidget {
  const _QueueBody();

  @override
  ConsumerState<_QueueBody> createState() => _QueueBodyState();
}

class _QueueBodyState extends ConsumerState<_QueueBody> with WearAction {
  /// One per waiting row, to find the row under the finger.
  final _rowKeys = <int, GlobalKey>{};

  /// The lifted job and the order it would leave, while a drag is on.
  int? _dragged;
  List<int> _order = const [];
  List<int> _startOrder = const [];
  Offset _finger = Offset.zero;
  EdgeDraggingAutoScroller? _scroller;

  /// The height of the zone around the finger that, past an edge of the list,
  /// scrolls it.
  static const _edgeZone = 80.0;

  GlobalKey _keyOf(int id) => _rowKeys.putIfAbsent(id, GlobalKey.new);

  Rect? _rectOf(int id) {
    final box = _rowKeys[id]?.currentContext?.findRenderObject();
    if (box is! RenderBox || !box.attached) return null;
    // Through the transform: the curved list draws its rows scaled.
    return MatrixUtils.transformRect(
      box.getTransformTo(null),
      Offset.zero & box.size,
    );
  }

  // One recognizer for the whole screen rather than one per row: the list
  // disposes rows it scrolls away, and a drag held by one of them would end
  // there.
  void _lift(LongPressStartDetails details) {
    final queue = ref.read(wearQueueProvider).value;
    if (queue == null || busy) return;
    final waiting = [for (final i in queue.waiting) i.id];
    if (waiting.length < 2) return;
    final id = waiting
        .where((id) => _rectOf(id)?.contains(details.globalPosition) ?? false)
        .firstOrNull;
    if (id == null) return;
    final row = _rowKeys[id]!.currentContext!;
    unawaited(HapticFeedback.mediumImpact());
    ref.read(wearQueueProvider.notifier).hold();
    _scroller = EdgeDraggingAutoScroller(
      Scrollable.of(row),
      onScrollViewScrolled: _follow,
      velocityScalar: 15,
    );
    setState(() {
      _dragged = id;
      _order = waiting;
      _startOrder = waiting;
      _finger = details.globalPosition;
    });
  }

  void _move(LongPressMoveUpdateDetails details) {
    if (_dragged == null) return;
    _finger = details.globalPosition;
    _follow();
  }

  /// Puts the lifted row where the finger is, and keeps the list scrolling
  /// while the finger rests at an edge.
  void _follow() {
    final dragged = _dragged;
    if (dragged == null || !mounted) return;
    final over = _order
        .where((id) => _rectOf(id)?.contains(_finger) ?? false)
        .firstOrNull;
    if (over != null && over != dragged) {
      final to = _order.indexOf(over);
      setState(
        () => _order = [..._order]
          ..remove(dragged)
          ..insert(to, dragged),
      );
    }
    _scroller?.startAutoScrollIfNecessary(
      Rect.fromCenter(center: _finger, width: 1, height: _edgeZone),
    );
  }

  void _endDrag() {
    _scroller?.stopAutoScroll();
    _scroller = null;
  }

  Future<void> _drop() async {
    if (_dragged == null) return;
    _endDrag();
    final order = _order;
    final moved = !_sameOrder(order, _startOrder);
    final notifier = ref.read(wearQueueProvider.notifier);
    setState(() => _dragged = null);
    if (!moved) return notifier.release();
    await _send(() => notifier.reorder(order));
  }

  void _abandon() {
    if (_dragged == null) return;
    _endDrag();
    ref.read(wearQueueProvider.notifier).release();
    setState(() => _dragged = null);
  }

  static bool _sameOrder(List<int> a, List<int> b) =>
      a.length == b.length && a.indexed.every((e) => b[e.$1] == e.$2);

  /// The same move for a screen reader, which cannot long-press and drag.
  Future<void> _step(int id, int by) async {
    final waiting = ref.read(wearQueueProvider).value?.waiting;
    if (busy || waiting == null) return;
    final order = [for (final i in waiting) i.id];
    final from = order.indexOf(id);
    final to = from + by;
    if (from < 0 || to < 0 || to >= order.length) return;
    order
      ..removeAt(from)
      ..insert(to, id);
    await _send(() => ref.read(wearQueueProvider.notifier).reorder(order));
  }

  Future<void> _send(Future<void> Function() action, {String Function()? ok}) =>
      run(
        action,
        onDone: () {
          final text = ok?.call();
          if (text != null) {
            wearToast(context, text, tone: WearToastTone.success);
          }
        },
        onError: (error) => wearToast(
          context,
          wearQueueError(AppLocalizations.of(context), error),
          tone: WearToastTone.failure,
        ),
      );

  Future<void> _open(Widget screen) async {
    // A job screen pops with what it did, to be said here once it is gone.
    final done = await Navigator.of(
      context,
    ).push<String>(MaterialPageRoute<String>(builder: (_) => screen));
    if (!mounted) return;
    unawaited(ref.read(wearQueueProvider.notifier).refresh());
    if (done != null && done.isNotEmpty) {
      wearToast(context, done, tone: WearToastTone.success);
    }
  }

  @override
  void dispose() {
    _scroller?.stopAutoScroll();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final async = ref.watch(wearQueueProvider);
    return switch (async) {
      AsyncValue(:final value?) => Stack(
        children: [
          GestureDetector(
            onLongPressStart: _lift,
            onLongPressMoveUpdate: _move,
            onLongPressEnd: (_) => _drop(),
            onLongPressCancel: _abandon,
            child: _list(context, l10n, value),
          ),
          if (busy) wearBusyVeil,
        ],
      ),
      AsyncValue(hasError: true, :final error?) => WearCenterMessage(
        text: wearQueueError(l10n, error),
        onRetry: () => ref.invalidate(wearQueueProvider),
      ),
      _ => const Center(child: CircularProgressIndicator()),
    };
  }

  Widget _list(BuildContext context, AppLocalizations l10n, WearQueue queue) {
    final waiting = queue.waiting;
    final byId = {for (final i in waiting) i.id: i};
    final shown = _dragged == null
        ? waiting
        : [for (final id in _order) ?byId[id]];
    final scheme = Theme.of(context).colorScheme;
    return WearScrollView(
      curved: true,
      onRefresh: () => ref.read(wearQueueProvider.notifier).refresh(),
      children: [
        WearHeader('${l10n.navQueue} · ${waiting.length}'),
        const SizedBox(height: WearSpace.titleToContent),
        for (final p in queue.blocked) ...[
          _banner(
            l10n.queueResumeBanner(p.name, p.skipped),
            () => _resume(
              l10n.queueResumeConfirmBody(p.skipped, p.name),
              WearQueueOp.resumePrinter,
              {'printerId': p.printerId},
            ),
          ),
          const SizedBox(height: WearSpace.inGroup),
        ],
        for (final m in queue.blockedModels) ...[
          _banner(
            l10n.queueResumeModelBanner(m.model, m.waiting),
            () => _resume(
              l10n.queueResumeModelConfirmBody(m.model),
              WearQueueOp.resumeModel,
              {'model': m.model},
            ),
          ),
          const SizedBox(height: WearSpace.inGroup),
        ],
        for (final item in queue.items)
          if (item.statusKind == QueueItemStatusKind.printing)
            Padding(
              padding: const EdgeInsets.only(bottom: WearSpace.inGroup),
              child: WearRow(
                title: item.displayName,
                lines: [
                  wearRowLine(l10n.queueStatusPrinting, color: scheme.primary),
                ],
                border: scheme.primary,
                onTap: () => _open(WearQueueJobScreen(itemId: item.id)),
              ),
            ),
        for (final (index, item) in shown.indexed)
          Padding(
            key: ValueKey(item.id),
            padding: const EdgeInsets.only(bottom: WearSpace.inGroup),
            child: Semantics(
              customSemanticsActions: {
                if (index > 0)
                  CustomSemanticsAction(
                    label: WidgetsLocalizations.of(context).reorderItemUp,
                  ): () =>
                      _step(item.id, -1),
                if (index < shown.length - 1)
                  CustomSemanticsAction(
                    label: WidgetsLocalizations.of(context).reorderItemDown,
                  ): () =>
                      _step(item.id, 1),
              },
              child: KeyedSubtree(
                key: _keyOf(item.id),
                child: WearRow(
                  title: item.displayName,
                  lines: [wearRowLine(wearQueueJobLine(l10n, item))],
                  leading: Text('${index + 1}', style: wearButtonLabel),
                  color: item.id == _dragged
                      ? scheme.primaryContainer
                      : wearSurface,
                  border: item.id == _dragged ? scheme.primary : null,
                  onTap: () => _open(WearQueueJobScreen(itemId: item.id)),
                ),
              ),
            ),
          ),
        if (queue.items.isEmpty) wearBodyLine(l10n.queueEmpty),
        const SizedBox(height: WearSpace.betweenGroups),
        OutlinedButton.icon(
          onPressed: () => _open(const WearQueueHistoryScreen()),
          icon: const Icon(Icons.history),
          label: Text(
            l10n.queueHistory,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }

  /// A hold a failed print put on the queue, and the way to lift it.
  Widget _banner(String message, VoidCallback onTap) => Material(
    color: Colors.transparent,
    child: InkWell(
      borderRadius: BorderRadius.circular(wearRadiusCard),
      onTap: onTap,
      child: Ink(
        padding: const EdgeInsets.all(DashSpace.md),
        decoration: wearTintedBox(Colors.amber),
        child: Column(
          children: [
            Text(message, textAlign: TextAlign.center, style: WearText.body),
            const SizedBox(height: DashSpace.xs),
            Text(
              AppLocalizations.of(context).queueResumeButton,
              style: wearButtonLabel.copyWith(color: Colors.amber),
            ),
          ],
        ),
      ),
    ),
  );

  /// Asks first: the next held job may start as soon as the scheduler looks.
  Future<void> _resume(
    String body,
    WearQueueOp op,
    Map<String, dynamic> args,
  ) async {
    final l10n = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final ok = await wearConfirm(
      context,
      icon: Icons.play_arrow,
      title: l10n.queueResumeConfirmTitle,
      subtitle: body,
      confirmColor: scheme.primary,
      onConfirmColor: scheme.onPrimary,
    );
    if (!ok || !mounted) return;
    var restored = 0;
    await _send(() async {
      final answer = await ref.read(wearQueueActionsProvider).run(op, args);
      restored = answer['restored'] is int ? answer['restored'] as int : 0;
      await ref.read(wearQueueProvider.notifier).refresh();
    }, ok: () => l10n.queueResumed(restored));
  }
}
