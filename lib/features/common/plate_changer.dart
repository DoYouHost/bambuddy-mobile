import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/api_exceptions.dart';
import '../../core/models/printer.dart';
import '../../core/theme/dash_theme.dart';
import '../../l10n/app_localizations.dart';
import '../../providers.dart';
import 'api_failure_snack.dart';

/// Whether [printer] has a plate changer whose count is worth showing: a
/// capacity is set and the count is not switched off for this printer. An empty
/// changer shows regardless, as the web does, since the queue is held on it.
bool plateChangerShown(Printer printer) =>
    printer.platesLeft != null &&
    (printer.plateChangerShowCount || printer.platesLeft == 0);

/// Confirm, put the count back to the capacity, say so. One path for the card
/// and the edit screen: the route can only reset to full, and doing it releases
/// every job the queue holds for the printer, so it never runs on a single tap.
///
/// Everything the answer needs is read before the first await: the card that
/// opened this can be gone by then and `ref` throws once it is.
///
/// [action] is the diagnostic id of the control that asked, so a failure lands in
/// a report under the button that was pressed.
Future<void> refillPlateChanger(
  BuildContext context,
  WidgetRef ref,
  Printer printer, {
  required String action,
}) async {
  if (printer.platesLeft == null) return;
  final capacity = printer.plateCapacity!;
  final l10n = AppLocalizations.of(context);
  final messenger = ScaffoldMessenger.of(context);
  final commands = ref.read(printerCommandsRepositoryProvider);
  final changed = ref.read(platesChangedProvider.notifier);
  final confirmed = await confirmDialog(
    context,
    id: 'printer.plate_refill_confirm',
    title: l10n.plateRefillTitle,
    message: l10n.plateRefillBody(printer.name, capacity),
    confirmLabel: l10n.plateRefillAction,
  );
  if (!confirmed) return;
  try {
    await commands.refillPlates(printer.id);
    // The socket says so too, but only while it is up.
    changed.bump();
    messenger.snack(l10n.plateRefilledSnack);
  } on AppApiException catch (e) {
    showApiFailure(messenger, e, l10n, action: action);
  }
}
