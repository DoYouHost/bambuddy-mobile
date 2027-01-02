import 'package:app_util/app_util.dart';

import '../../core/app_context.dart';
import '../../core/diagnostics/notif_probe.dart';
import '../../core/models/queue_todo.dart';
import '../../core/notifications/background_api.dart' show taggedPayload;
import '../../core/notifications/notification_prefs.dart';
import '../../core/notifications/notification_service.dart';
import '../../data/queue_repository.dart';
import '../../l10n/app_localizations.dart';
import '../queue/queue_todo_text.dart';

/// The band after [edgeSessionAlertId]'s.
const int _filamentWaitAlertBase = 20 * alertBandWidth;

/// How many alerted jobs are remembered.
// shortcut: a job away from the list while this many others are alerted, or more
// than this many waiting at once, is heard of again; raise it if that happens.
const int _remembered = 200;

/// Says in the foreground-service isolate that a queued job waits for filament
/// (#3590), from the server's to-do list ([check], polled).
///
/// A job is alerted once for needing a filament loaded, and once more if the
/// inventory then runs out of it. Never again after leaving the list: the server
/// drops a hold while its printers are busy, and it would come back as news.
class FilamentWaitMonitor {
  FilamentWaitMonitor(
    this._notifications, {
    required this._repo,
    required this._prefs,
    required this._serverId,
    Set<String>? initialNotified,
    this.persist,
    AppLocalizations Function()? l10n,
  }) : _notified = {...?initialNotified},
       _l10n = l10n ?? systemAppLocalizations;

  final NotificationService _notifications;
  final QueueRepository _repo;
  final NotificationPrefs _prefs;
  final String _serverId;

  /// `<job id>:load` or `<job id>:stock`, one per job; the second covers the
  /// first.
  final Set<String> _notified;
  final Future<void> Function(Set<String>)? persist;
  final AppLocalizations Function() _l10n;

  bool _stopped = false;
  bool _checking = false;

  /// For the service going away: a look still waiting for the server must say
  /// and save nothing, or the next service, already started, says it again.
  void stop() => _stopped = true;

  /// One look at a time: a request held up by Doze can outlast the next tick.
  Future<void> check() async {
    if (_checking || !_prefs.isOn(NotifEvent.filamentWait)) return;
    _checking = true;
    try {
      await _look();
    } finally {
      _checking = false;
    }
  }

  Future<void> _look() async {
    final QueueTodo todo;
    try {
      // Empty from a server without the list, or for a session refused it.
      todo = await _repo.fetchTodo();
    } on Object catch (error) {
      NotifProbe.suppressed(
        NotifSkip.fetchFailed,
        event: NotifEvent.filamentWait,
        fields: {'cause': error.runtimeType.toString()},
      );
      return;
    }
    if (_stopped) return;

    // Every way each job could go ahead: a model job has one entry for each set
    // of printers that miss the fewest filaments.
    final ways = <int, List<TodoEntry>>{};
    final jobs = <int, (TodoGroup, TodoJob)>{};
    for (final group in todo.groups) {
      for (final entry in group.entries) {
        if (entry.kind != QueueTodoKind.loadFilament) continue;
        if (entry.filaments.isEmpty) continue;
        for (final job in entry.jobs) {
          ways.putIfAbsent(job.id, () => []).add(entry);
          jobs[job.id] = (group, job);
        }
      }
    }

    // One alert for each thing to do, naming every job that waits for it.
    final l = _l10n();
    final alerts = <(TodoGroup, _Say, String), List<TodoJob>>{};
    // Taken over only once saved, so a failed save is tried again.
    final next = {..._notified};
    for (final MapEntry(key: id, value: entries) in ways.entries) {
      final loadable = [
        for (final e in entries)
          if (!e.filaments.any((f) => f.noStock)) e,
      ];
      // Out of stock only when no way is left that a spool on the shelf opens.
      final stuck = loadable.isEmpty;
      if (!stuck && _prefs.filamentWaitNoStockOnly) continue;
      if (next.contains('$id:stock')) continue;
      if (!stuck && next.contains('$id:load')) continue;
      next.remove('$id:load');
      next.add('$id:${stuck ? 'stock' : 'load'}');
      final (group, job) = jobs[id]!;
      final (say, detail) = _describe(l, group, stuck ? entries : loadable);
      alerts.putIfAbsent((group, say, detail), () => []).add(job);
    }
    // Still waiting is not old: those go to the back before the oldest go, on
    // every look, as a later one may not list them (a busy printer). The new
    // order is saved too, for the service that starts next.
    for (final id in ways.keys) {
      for (final key in ['$id:load', '$id:stock']) {
        if (next.remove(key)) next.add(key);
      }
    }
    if (alerts.isEmpty && next.join(',') == _notified.join(',')) return;
    while (next.length > _remembered) {
      next.remove(next.first);
    }
    // Saved before posting: the service can be stopped between the two, and a
    // lost alert beats one said again on every start.
    await persist?.call(next);
    _notified
      ..clear()
      ..addAll(next);
    for (final MapEntry(key: (group, say, detail), value: waiting)
        in alerts.entries) {
      await _alert(l, group, say, detail, waiting);
    }
  }

  /// What the [entries] open to one job ask for.
  (_Say, String) _describe(
    AppLocalizations l,
    TodoGroup group,
    List<TodoEntry> entries,
  ) {
    final say = entries.every((e) => e.filaments.any((f) => f.noStock))
        ? _Say.noStock
        : entries.every((e) => e.shortOnly)
        ? _Say.short
        : _Say.load;
    // Some of what is named only needs loading, so what to buy is marked.
    final mixed = entries.any((e) => e.filaments.any((f) => !f.noStock));
    String named(TodoFilament f) => switch (say) {
      _Say.short => todoFilamentText(l, f, printerModel: group.printerModel),
      _Say.noStock when mixed && f.noStock =>
        '${f.label} (${l.queueTodoNoStock})',
      _ => f.label,
    };
    final options = {
      for (final e in entries) e.filaments.map(named).join(', '),
    };
    return (say, options.join(' ${l.queueTodoOr} '));
  }

  Future<void> _alert(
    AppLocalizations l,
    TodoGroup group,
    _Say say,
    String detail,
    List<TodoJob> jobs,
  ) async {
    final names = jobs.length == 1
        ? jobs.first.name
        : '${jobs.first.name} +${jobs.length - 1}';
    final body = switch (say) {
      _Say.noStock => l.notifFilamentWaitNoStockBody,
      _Say.short => l.notifFilamentWaitShortBody,
      _Say.load => l.notifFilamentWaitLoadBody,
    }(names, group.printerName, detail);
    await _notifications.showAlert(
      event: NotifEvent.filamentWait,
      // A model's group is no one printer.
      printerId: group.printerId ?? 0,
      // By the jobs, not the words: "out of stock" replaces the "load it" said
      // before, and two jobs of one name keep an alert each.
      id:
          _filamentWaitAlertBase +
          stableDigest(
                '${group.printerId}|${group.printerName}|'
                '${[for (final j in jobs) j.id].join(',')}',
              ) %
              alertBandWidth,
      title: say == _Say.noStock
          ? l.notifFilamentOutOfStockTitle
          : l.notifEvtFilamentWait,
      body: body,
      payload: taggedPayload('filament_wait', const [], serverId: _serverId),
    );
  }
}

enum _Say { load, short, noStock }
