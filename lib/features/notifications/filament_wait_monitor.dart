import 'package:app_util/app_util.dart';

import '../../core/app_context.dart';
import '../../core/diagnostics/notif_probe.dart';
import '../../core/models/queue_todo.dart';
import '../../core/notifications/notification_prefs.dart';
import '../../core/notifications/notification_service.dart';
import '../../data/queue_repository.dart';
import '../../l10n/app_localizations.dart';
import '../queue/queue_todo_text.dart';

/// The band after [edgeSessionAlertId]'s.
const int _filamentWaitAlertBase = 20 * alertBandWidth;

/// How many alerted jobs are remembered.
// shortcut: an unbounded queue could outgrow it and hear of an old job again;
// raise it if anyone keeps that many waiting.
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
    Set<String>? initialNotified,
    this.persist,
    AppLocalizations Function()? l10n,
  }) : _notified = {...?initialNotified},
       _l10n = l10n ?? systemAppLocalizations;

  final NotificationService _notifications;
  final QueueRepository _repo;
  final NotificationPrefs _prefs;

  /// `<job id>:load` and `<job id>:stock`.
  final Set<String> _notified;
  final Future<void> Function(Set<String>)? persist;
  final AppLocalizations Function() _l10n;

  Future<void> check() async {
    if (!_prefs.isOn(NotifEvent.filamentWait)) return;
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

    var alerted = false;
    for (final group in todo.groups) {
      for (final entry in group.entries) {
        if (entry.kind != QueueTodoKind.loadFilament) continue;
        final gone = [
          for (final f in entry.filaments)
            if (f.noStock) f,
        ];
        if (_prefs.filamentWaitNoStockOnly && gone.isEmpty) continue;
        final what = gone.isEmpty ? 'load' : 'stock';
        final fresh = [
          for (final job in entry.jobs)
            if (!_notified.contains('${job.id}:$what')) job,
        ];
        if (fresh.isEmpty || entry.filaments.isEmpty) continue;
        for (final job in fresh) {
          _notified.add('${job.id}:load');
          if (gone.isNotEmpty) _notified.add('${job.id}:stock');
        }
        alerted = true;
        await _alert(group, entry, gone, fresh);
      }
    }
    if (!alerted) return;
    while (_notified.length > _remembered) {
      _notified.remove(_notified.first);
    }
    await persist?.call(_notified);
  }

  Future<void> _alert(
    TodoGroup group,
    TodoEntry entry,
    List<TodoFilament> gone,
    List<TodoJob> jobs,
  ) async {
    final l = _l10n();
    final names = jobs.length == 1
        ? jobs.first.name
        : '${jobs.first.name} +${jobs.length - 1}';
    String labels(Iterable<TodoFilament> filaments) =>
        filaments.map((f) => f.label).join(', ');
    final String title;
    final String body;
    if (gone.isNotEmpty) {
      title = l.notifFilamentOutOfStockTitle;
      body = l.notifFilamentWaitNoStockBody(
        names,
        group.printerName,
        labels(gone),
      );
    } else if (entry.shortOnly) {
      title = l.notifEvtFilamentWait;
      body = l.notifFilamentWaitShortBody(
        names,
        group.printerName,
        [
          for (final f in entry.filaments)
            todoFilamentText(l, f, printerModel: group.printerModel),
        ].join(', '),
      );
    } else {
      title = l.notifEvtFilamentWait;
      body = l.notifFilamentWaitLoadBody(
        names,
        group.printerName,
        labels(entry.filaments.where((f) => !f.short)),
      );
    }
    await _notifications.showAlert(
      event: NotifEvent.filamentWait,
      // A model's group is no one printer.
      printerId: group.printerId ?? 0,
      id:
          _filamentWaitAlertBase +
          stableDigest('${group.printerId}|${group.printerName}|$body') %
              alertBandWidth,
      title: title,
      body: body,
    );
  }
}
