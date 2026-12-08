import 'package:dash_kit/dash_kit.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/models/server_label_printer.dart';
import '../../data/server_label_printer_repository.dart';
import '../../l10n/app_localizations.dart';

/// Why a followed print did not finish, in words.
String labelJobReason(AppLocalizations l10n, LabelJobOutcome outcome) =>
    switch (outcome.problem) {
      LabelJobProblem.unknown => l10n.labelJobUnknown,
      LabelJobProblem.timedOut => l10n.labelJobTimedOut,
      LabelJobProblem.unreachable => l10n.labelJobUnreachable,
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
