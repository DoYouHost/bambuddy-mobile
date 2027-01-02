import 'package:app_util/app_util.dart';
import 'package:clock/clock.dart';
import 'package:flutter/foundation.dart' show mergeSort;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/models/json_utils.dart';
import '../../core/models/queue_item.dart';
import '../../core/settings/server_settings.dart';
import '../../providers.dart';

/// How the queue tab orders the jobs that wait, as the web's "Queued" header
/// offers it (`QueuePage.tsx`, `pendingSortBy`).
enum QueuePendingSort { position, name, printer, schedule, printTime }

typedef QueuePendingOrder = ({QueuePendingSort by, bool ascending});

/// The server's own order, which is also the one drag and drop edits.
const queueManualOrder = (by: QueuePendingSort.position, ascending: true);

/// The order the user chose, kept across launches as the web keeps it
/// (`queue.pendingSortBy`, `queue.pendingSortAsc`).
final queuePendingOrderProvider =
    NotifierProvider<QueuePendingOrderNotifier, QueuePendingOrder>(
      QueuePendingOrderNotifier.new,
    );

class QueuePendingOrderNotifier extends Notifier<QueuePendingOrder> {
  static const _byKey = 'queue.pending_sort_by';
  static const _ascendingKey = 'queue.pending_sort_asc';

  @override
  QueuePendingOrder build() {
    final prefs = ref.watch(sharedPreferencesProvider);
    return (
      by:
          enumByName(QueuePendingSort.values, prefs.getString(_byKey)) ??
          QueuePendingSort.position,
      ascending: prefs.getBool(_ascendingKey) ?? true,
    );
  }

  void set(QueuePendingOrder order) {
    state = order;
    final prefs = ref.read(sharedPreferencesProvider);
    prefs.setString(_byKey, order.by.name);
    prefs.setBool(_ascendingKey, order.ascending);
  }
}

/// `queue_shortest_first`: the scheduler takes the shortest job first, and the
/// web then lists the queue in that order whatever sort is chosen. A value, not
/// a gate: while the settings are out, and on a server that has no such setting,
/// it reads as off, so the queue is listed in the order the user chose (position
/// unless they picked another) and not in the scheduler's. A session that may
/// not read the settings reads it from the UI flags, as the web does
/// (`useUiSettings`).
final queueShortestFirstProvider = Provider.autoDispose<bool>(
  (ref) => settingsOrUiFlags(
    ref,
    'queue_shortest_first',
  ).settingBool('queue_shortest_first'),
);

/// Whether dragging a row means something: only in the server's own order. The
/// web also offers it in "descending position", which would turn every drop
/// upside down, so this is stricter.
bool queueOrderIsManual(
  QueuePendingOrder order, {
  required bool shortestFirst,
}) => !shortestFirst && order == queueManualOrder;

/// A placeholder date further out than this is "as soon as possible", as the
/// web reads it (`getScheduledTime`).
const _placeholderHorizon = Duration(days: 180);

/// The duration shortest-first orders a job by (`schedulingPrintTime`). A job
/// with versions no printer has taken yet is ordered by the shortest of the
/// versions that can print, while the card shows the longest as its time (#3823).
int? schedulingPrintTime(QueueItem item) {
  if (item.variants.isNotEmpty && item.printerId == null) {
    final known = [
      for (final v in item.variants)
        if (v.fileAvailable && (v.printTimeSeconds ?? 0) > 0)
          v.printTimeSeconds!,
    ];
    if (known.isNotEmpty) return known.reduce((a, b) => a < b ? a : b);
    // A server before #3823 gives the versions no time, and the row's own is
    // the file it read; from #3823 on the row is null when no version has one.
    return (item.printTimeSeconds ?? 0) > 0 ? item.printTimeSeconds : null;
  }
  return item.printTimeSeconds;
}

/// The order the scheduler takes waiting jobs in (`compareQueueOrder`): with
/// shortest-first on, a job something jumped ahead of goes first, then the
/// shortest, a job of unknown length last; otherwise by position.
int compareSchedulerOrder(QueueItem a, QueueItem b, {required bool sjf}) {
  if (sjf) {
    final jumped = (b.beenJumped ? 1 : 0) - (a.beenJumped ? 1 : 0);
    if (jumped != 0) return jumped;
    final aTime = schedulingPrintTime(a);
    final bTime = schedulingPrintTime(b);
    if (aTime != bTime) {
      if (aTime == null) return 1;
      if (bTime == null) return -1;
      return aTime.compareTo(bTime);
    }
  }
  final byPosition = a.position.compareTo(b.position);
  return byPosition != 0 ? byPosition : a.id.compareTo(b.id);
}

/// "Print time" (#3823): shortest first, and a job without a time last in either
/// direction, so flipping the sort brings the longest jobs up rather than the
/// unknown ones. The web reads a time of 0 as none (`comparePrintTime`).
int comparePrintTime(QueueItem a, QueueItem b, {required bool ascending}) {
  final aTime = (a.printTimeSeconds ?? 0) > 0 ? a.printTimeSeconds : null;
  final bTime = (b.printTimeSeconds ?? 0) > 0 ? b.printTimeSeconds : null;
  if (aTime == null || bTime == null) {
    if (aTime == null && bTime == null) return 0;
    return aTime == null ? 1 : -1;
  }
  return ascending ? aTime - bTime : bTime - aTime;
}

/// [items] with the jobs that wait in [order], or in the scheduler's when
/// [shortestFirst] is on (the chosen sort is then ignored, as on the web). Only
/// the waiting jobs move, each list slot of one going to the next of them in
/// the new order: a printing, scheduled or paused row stays where it stands.
/// Stable, as the browser's sort is, so ties keep the server's order.
List<QueueItem> arrangeQueue(
  List<QueueItem> items,
  QueuePendingOrder order, {
  required bool shortestFirst,
}) {
  if (!shortestFirst && order == queueManualOrder) return items;
  final waiting = [
    for (final i in items)
      if (i.statusKind == QueueItemStatusKind.pending) i,
  ];
  final horizon = clock.now().add(_placeholderHorizon);
  int scheduled(QueueItem i) {
    final at = i.scheduledTime;
    return at == null || at.isAfter(horizon) ? 0 : at.millisecondsSinceEpoch;
  }

  int text(String? a, String? b) => compareIgnoringCase(a ?? '', b ?? '');
  mergeSort(
    waiting,
    compare: (a, b) {
      if (shortestFirst) return compareSchedulerOrder(a, b, sjf: true);
      if (order.by == QueuePendingSort.printTime) {
        return comparePrintTime(a, b, ascending: order.ascending);
      }
      final cmp = switch (order.by) {
        QueuePendingSort.name => text(
          a.archiveName ?? a.libraryFileName,
          b.archiveName ?? b.libraryFileName,
        ),
        QueuePendingSort.printer => text(a.printerName, b.printerName),
        QueuePendingSort.schedule => scheduled(a).compareTo(scheduled(b)),
        QueuePendingSort.position => a.position.compareTo(b.position),
        // Returned above: its direction must not flip the jobs with no time.
        QueuePendingSort.printTime => 0,
      };
      return order.ascending ? cmp : -cmp;
    },
  );
  var next = 0;
  return [
    for (final i in items)
      i.statusKind == QueueItemStatusKind.pending ? waiting[next++] : i,
  ];
}

/// The jobs that are not printing, in the order the scheduler takes them: what
/// "Start next" and the count follow, never the order picked for reading. The
/// sort changes what the list shows, not what runs.
List<QueueItem> queuedInSchedulerOrder(
  List<QueueItem> items, {
  required bool shortestFirst,
}) => [
  for (final i in arrangeQueue(
    items,
    queueManualOrder,
    shortestFirst: shortestFirst,
  ))
    if (i.statusKind != QueueItemStatusKind.printing) i,
];
