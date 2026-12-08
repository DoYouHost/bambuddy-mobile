import 'package:dash_kit/dash_kit.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/api/action_failure.dart';
import '../../core/api/api_exceptions.dart';
import '../../core/models/server_label_printer.dart';
import '../../data/server_label_printer_repository.dart';
import '../../l10n/app_localizations.dart';
import '../../l10n/error_messages.dart';

/// Why a followed print did not finish, in words.
String labelJobReason(AppLocalizations l10n, LabelJobOutcome outcome) =>
    switch (outcome.problem) {
      LabelJobProblem.unknown => l10n.labelJobUnknown,
      LabelJobProblem.timedOut => l10n.labelJobTimedOut,
      LabelJobProblem.unreachable => l10n.labelJobUnreachable,
      LabelJobProblem.refused =>
        outcome.error?.localized(l10n) ?? l10n.labelJobUnreachable,
      LabelJobProblem.failed || null => outcome.message ?? l10n.labelJobFailed,
    };

/// Says that [job] was taken, then how it ended. Runs on after the screen that
/// asked is gone: [messenger] is the app's, taken before the request.
Future<void> reportLabelJob({
  required ServerLabelPrinterRepository printer,
  required QueuedLabelJob job,
  required ScaffoldMessengerState messenger,
  required AppLocalizations l10n,
}) async {
  messenger.snack(l10n.labelJobPrinting(job.total));
  final outcome = await printer.follow(job.id);
  if (!messenger.mounted) return;
  messenger.snack(
    outcome.problem == null
        ? l10n.labelJobPrinted(outcome.printed)
        : l10n.labelJobError(labelJobReason(l10n, outcome)),
    clearQueue: true,
  );
}

/// Labels for spools just saved: pieces within the server's caps, one after the
/// other, one message at the end. The spools are saved whatever happens here,
/// and the message says so.
Future<void> printLabelsAfterSave({
  required List<int> spoolIds,
  required double lengthMm,
  required Future<QueuedLabelJob> Function(List<int> ids) queue,
  required ServerLabelPrinterRepository printer,
  required ScaffoldMessengerState messenger,
  required AppLocalizations l10n,
}) async {
  var printed = 0;
  String? problem;
  for (final ids in chunksForPrint(spoolIds, lengthMm)) {
    try {
      final job = await queue(ids);
      final outcome = await printer.follow(job.id);
      printed += outcome.printed;
      if (outcome.problem != null) problem = labelJobReason(l10n, outcome);
    } on AppApiException catch (e) {
      recordActionFailure(
        e,
        action: 'spool_form.print_label',
        shown: messenger.mounted,
      );
      problem = (e is ApiException ? e.detail : null) ?? e.localized(l10n);
    }
    if (problem != null) break;
  }
  if (!messenger.mounted) return;
  messenger.snack(switch (problem) {
    null => l10n.labelJobPrinted(printed),
    final reason when printed > 0 => l10n.spoolLabelPrintPartial(
      printed,
      spoolIds.length,
      reason,
    ),
    final reason when spoolIds.length > 1 => l10n.spoolLabelsPrintFailed(
      reason,
    ),
    final reason => l10n.spoolLabelPrintFailed(reason),
  });
}
