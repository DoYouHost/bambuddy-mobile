import 'package:dash_kit/dash_kit.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/api/action_failure.dart';
import '../../core/api/api_exceptions.dart';
import '../../l10n/app_localizations.dart';
import '../../l10n/error_messages.dart';

/// For a screen that suppresses its own snack, so one import covers both doors.
export '../../core/api/action_failure.dart' show recordActionFailure;

/// Tells the user an action failed, and records that they were told. The screen
/// door of the funnel `docs/10-diagnostics-log.md` describes.
///
/// Take [messenger] before the request and pass it whether or not the widget is
/// still mounted: a refused save nobody is told about reads as a saved one.
/// `null` is for a request whose answer only its own screen could use (a
/// connection test, a list), and records the failure as reaching nobody.
///
/// [message] is for the one status a feature words better than
/// [AppApiExceptionL10n.localized] — "a tag with that name exists" beats
/// "server returned error 409". Everything else falls through to it.
///
/// Do **not** use it on an outcome a notifier handed back: that was recorded
/// when it was built, and `messageFor` is its wording. `snackOutcome` says it.
void showApiFailure(
  ScaffoldMessengerState? messenger,
  AppApiException error,
  AppLocalizations l10n, {
  String? action,
  String? message,
}) {
  final shown = messenger != null && messenger.mounted;
  recordActionFailure(error, action: action, shown: shown);
  if (!shown) return;
  messenger.snack(message ?? error.localized(l10n));
}
