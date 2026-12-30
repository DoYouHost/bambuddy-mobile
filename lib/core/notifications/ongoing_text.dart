import '../format/datetime_format.dart';
import '../models/printer_status.dart';
import '../../l10n/app_localizations.dart';

/// What the ongoing print notification says: the phone's foreground service and
/// the watch's Ongoing Activity both show it, and have to pick the same printer
/// and call it the same thing (docs/20-notification-rules.md, "The ongoing notification").
class OngoingText {
  const OngoingText({
    required this.lead,
    required this.title,
    required this.body,
    required this.progress,
  });

  /// The printer that finishes first; the bar and the ETA are its own.
  final PrinterStatus lead;
  final String title;
  final String body;

  /// Null while the lead is preparing: its zero percent is not progress.
  final int? progress;
}

/// The printers still running, earliest finish first.
List<PrinterStatus> runningByEta(Iterable<PrinterStatus> statuses) =>
    statuses.where((s) => s.isPrinting).toList()
      ..sort((a, b) => a.etaRank.compareTo(b.etaRank));

/// Null when nothing is running. [printing] comes from [runningByEta].
OngoingText? ongoingText(
  List<PrinterStatus> printing,
  AppLocalizations l,
  DateTimeFormats formats,
  DateTime now,
) {
  if (printing.isEmpty) return null;
  final lead = printing.first;
  final percent = (lead.progress ?? 0).round().clamp(0, 100);
  final eta = _etaText(lead, formats, now);
  final String title;
  final String body;
  if (printing.length == 1) {
    // The job is what the user is waiting for; the machine needs no saying.
    title = jobLabel(lead, l);
    body = eta == null ? '$percent%' : l.notifOngoingBody(percent, eta);
  } else {
    title = l.printingCount(printing.length);
    final name = printerLabel(lead, l);
    final line = eta == null
        ? l.notifOngoingMultiBodyNoEta(name, percent)
        : l.notifOngoingMultiBody(name, percent, eta);
    body = '${l.nextAvailableLabel}$line';
  }
  return OngoingText(
    lead: lead,
    title: title,
    body: body,
    progress: lead.isPreparing ? null : percent,
  );
}

/// What goes after "ETA", or null while [PrinterStatus.minutesLeft] is unknown.
String? _etaText(PrinterStatus s, DateTimeFormats formats, DateTime now) {
  final minutes = s.minutesLeft;
  if (minutes == null) return null;
  return formats.clockOnDay(now.add(Duration(minutes: minutes)), now: now);
}

/// The job name, falling back to the printer name.
String jobLabel(PrinterStatus s, AppLocalizations l) =>
    _jobName(s) ?? printerLabel(s, l);

String printerLabel(PrinterStatus s, AppLocalizations l) =>
    printerNameOr(l, s.name, s.id);

/// [name], or "Printer #[id]" for a printer that gave none: it is the subject of
/// a sentence, and a blank one would leave a gap between two separators.
String printerNameOr(AppLocalizations l, String? name, int id) {
  final trimmed = name?.trim() ?? '';
  return trimmed.isEmpty ? l.statsPrinterFallback('$id') : trimmed;
}

String? _jobName(PrinterStatus s) {
  for (final candidate in [s.currentPrint, s.gcodeFile]) {
    final v = candidate?.trim();
    if (v != null && v.isNotEmpty) return v;
  }
  return null;
}
