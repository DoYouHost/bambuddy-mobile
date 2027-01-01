import 'package:clock/clock.dart';

import '../../l10n/app_localizations.dart';
import '../app_context.dart';
import '../diagnostics/notif_probe.dart';
import '../format/datetime_format.dart';
import '../models/printer_status.dart';
import '../models/value_equality.dart';
import 'notification_service.dart';
import 'ongoing_text.dart';

/// Throttling key for the ongoing notification: one field per thing the
/// notification actually shows — which printer leads, its whole percent, its ETA
/// minute and how many are running. Anything else would redraw it on a WS frame
/// that changes nothing a reader can see.
class _OngoingKey with ValueEquality {
  const _OngoingKey(this.lead, this.percent, this.etaMinutes, this.count);
  final (String, int) lead;
  final int percent;
  final int? etaMinutes;
  final int count;

  @override
  List<Object?> get props => [lead, percent, etaMinutes, count];
}

/// The one ongoing notification, over the printers of every server watched: all
/// that print are counted, and the one that finishes first leads, whichever server
/// has it (docs/20-notification-rules.md, "The ongoing notification").
class OngoingPrints {
  OngoingPrints(
    this._notifications, {
    this._l10n = systemAppLocalizations,
    this._formats = DateTimeFormats.system,
  });

  final NotificationService _notifications;
  final AppLocalizations Function() _l10n;
  final DateTimeFormats Function() _formats;

  final _fleets = <String, List<PrinterStatus>>{};
  _OngoingKey? _last;

  /// What the printers of [serverId] do now; none for one watched no more.
  void update(String serverId, Iterable<PrinterStatus> statuses) {
    statuses.isEmpty
        ? _fleets.remove(serverId)
        : _fleets[serverId] = [...statuses];
    final printing = runningByEta([
      for (final fleet in _fleets.values) ...fleet,
    ]);

    if (printing.isEmpty) {
      if (_last != null) {
        _last = null;
        NotifProbe.ongoingReset();
        _notifications.clearOngoing();
      }
      return;
    }

    final lead = printing.first; // Finishes earliest
    final percent = lead.progressPercent;
    // The mean over every printing machine, for the log only
    // (docs/20-notification-rules.md, "The ongoing notification").
    final reported = [for (final s in printing) ?s.progress?.clamp(0, 100)];
    final overall = reported.isEmpty
        ? percent
        : (reported.reduce((a, b) => a + b) / reported.length).round().clamp(
            0,
            100,
          );
    // Everything the notification shows, and nothing else. The mean used to be
    // here because the body printed it; now that it does not, keeping it would
    // re-post a notification whose every visible field is unchanged.
    final server = _fleets.entries
        .firstWhere((fleet) => fleet.value.any((p) => identical(p, lead)))
        .key;
    final key = _OngoingKey(
      (server, lead.id),
      percent,
      lead.minutesLeft,
      printing.length,
    );
    if (key == _last) return;
    _last = key;
    // Recorded here, not in the notification decorator, whose title and body carry the
    // job name that never enters a log.
    NotifProbe.ongoing(
      printerId: lead.id,
      percent: percent,
      etaMin: lead.remainingTime,
      active: printing.length,
      overall: overall,
    );

    final text = ongoingText(printing, _l10n(), _formats(), clock.now())!;
    _notifications.showOngoing(
      title: text.title,
      body: text.body,
      progress: text.progress,
    );
  }
}
