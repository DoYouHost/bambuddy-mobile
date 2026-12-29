import 'package:dash_kit/dash_kit.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/api/action_outcome.dart';
import '../../core/api/api_exceptions.dart';
import '../../core/models/queue_item.dart';
import '../../l10n/app_localizations.dart';
import '../../l10n/server_refusal.dart';

/// How an item leaves the queue. The server splits that across three routes,
/// each refusing what it does not handle (`print_queue.py`), so offering only
/// one of them left a `printing` row with no way out at all (issue #35).
enum QueueRemoval {
  /// `POST /queue/{id}/cancel` — accepted for a `pending` item alone.
  cancel,

  /// `POST /queue/{id}/stop` while the machine is printing it: this aborts a
  /// physical job.
  stopPrint,

  /// `POST /queue/{id}/stop` for a row the printer is not showing as running —
  /// an unreachable printer included, since the server cannot deliver a stop to
  /// it either and answers "cancelled (printer was offline)". Hence wording that
  /// claims only that the print is not *shown* as running.
  stopAbandoned,

  /// `DELETE /queue/{id}` — refused for `printing` and accepted for every
  /// other status, including the ones this app has no case for (`skipped`).
  delete,
}

/// Which removal [status] accepts. [printerBusy] only picks between the two
/// `/stop` wordings, never the route; no status at all counts as not busy,
/// which is what an offline printer degrades to.
QueueRemoval queueRemovalFor(
  QueueItemStatusKind status, {
  required bool printerBusy,
}) => switch (status) {
  QueueItemStatusKind.pending ||
  QueueItemStatusKind.scheduled => QueueRemoval.cancel,
  // The server has no `paused` status — it keeps such a job `printing` —
  // so the model's tolerance for one must not fall through to `delete`.
  QueueItemStatusKind.printing || QueueItemStatusKind.paused =>
    printerBusy ? QueueRemoval.stopPrint : QueueRemoval.stopAbandoned,
  _ => QueueRemoval.delete,
};

/// The queue screen's one way from an [ActionOutcome] to a sentence.
String? queueWriteMessage(AppLocalizations l10n, ActionOutcome outcome) =>
    outcomeRefusal(l10n, outcome, _rules);

/// Snacks what [queueWriteMessage] makes of [outcome], or [ok] on success — and
/// nothing on success when [ok] is null, for a change the list already shows.
void snackQueueOutcome(
  ScaffoldMessengerState messenger,
  ActionOutcome outcome,
  AppLocalizations l10n, {
  String? ok,
}) {
  final text = queueWriteMessage(l10n, outcome) ?? ok;
  if (text != null && messenger.mounted) messenger.snack(text);
}

/// [queueWriteMessage] for a caller that holds the exception itself, such as a
/// queue write made outside the queue's own notifier.
String queueRefusal(AppLocalizations l10n, AppApiException error) =>
    serverRefusal(l10n, error, _rules);

/// Five routes, five phrasings of "that is not the status I found", one thing
/// the user has to do about it. The edit route is here because opening the form
/// on an item that starts printing behind you refuses exactly this way; the
/// start route because the scheduler can dispatch the row while the start
/// sheet is open.
final _rules = <RefusalRule>[
  for (final phrase in const [
    'cannot cancel item with status',
    'can only stop items that are printing',
    'cannot delete item that is currently printing',
    'can only update pending items',
    'can only start pending items',
  ])
    ([phrase], (l10n) => l10n.queueRemovalStatusChanged),
  // Billing on: every create, edit and start is checked by
  // `finance_budget.py::validate_print_budget`. The form and the bulk add pick a
  // cost center, so what still reaches here is a start of a job queued without
  // one (before billing, or by a dispatch of an order), and a center that
  // changed under the user.
  (
    ['cost center is required when billing is enabled'],
    (l10n) => l10n.queueBillingUseWeb,
  ),
  (
    ['estimated cost is required for cost center prints'],
    (l10n) => l10n.queueBillingEstimateRequired,
  ),
  (['cost center is inactive'], (l10n) => l10n.queueBillingCostCenterInactive),
  (
    ['cannot print with this', 'cost center'],
    (l10n) => l10n.queueBillingCostCenterNoAccess,
  ),
  (
    ['exceeds available cost center budget'],
    (l10n) => l10n.queueBillingBudgetExceeded,
  ),
  // Start, or an edit clearing `manual_start`, by a user held for review
  // (#1620) — reached only where `awaitingReviewProvider` could not tell.
  (['waits for review'], (l10n) => l10n.queueAwaitingReviewRefused),
];
