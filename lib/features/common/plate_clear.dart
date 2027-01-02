import 'package:dash_kit/dash_kit.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/api/api_exceptions.dart';
import '../../core/models/printer_status.dart';
import '../../l10n/app_localizations.dart';
import '../../providers.dart';
import '../dashboard/ws_providers.dart';
import 'api_failure_snack.dart';
import 'dash_async.dart';

/// Whether this server releases the plate-clear gate on a printer it cannot
/// reach (server #2864). No version can answer it — the change landed mid-1.2.6
/// beta, where every build reports `1.2.6b1` — so the refusal is the answer.
final offlinePlateClearProvider =
    NotifierProvider<OfflinePlateClearNotifier, bool>(
      OfflinePlateClearNotifier.new,
    );

class OfflinePlateClearNotifier extends Notifier<bool> {
  @override
  bool build() {
    ref.watch(serverProfileProvider);
    return true;
  }

  void observeRefusal() => state = false;
}

/// Whether nothing queued for this printer can start until its plate is
/// acknowledged. [gateEnabled] is a callback so that reading the server setting
/// does not subscribe every dashboard card to the fetch behind it.
bool plateClearPending(
  PrinterStatus? status, {
  required bool Function() gateEnabled,
}) =>
    status?.awaitingPlateClear == true &&
    // A print under way is not waiting on the plate: a job started at the printer
    // keeps the flag an earlier finish raised, and asking "is the plate clear?"
    // then would clear the server's gate in the middle of it ([plateClearOffer]).
    status?.isJobActive != true &&
    gateEnabled();

/// Whether the plate-clear control belongs on this screen, and whether it can
/// be pressed yet.
///
/// Reads `awaitingPlateClear` before it watches anything: a card whose plate is
/// clean must not subscribe every printer on the dashboard to the settings
/// fetch, which is the same reason [plateClearPending] takes a callback.
///
/// [printerOverride] is the printer's own `require_plate_clear` (#2860): when
/// set it decides alone, and the app-wide setting is not even fetched. The
/// server raises `awaiting_plate_clear` at every print end and lets the policy
/// decide whether anything waits on it, so the button follows the same policy.
///
/// [required] is the setting's value where the caller was handed it with the
/// status, as the watch is by its fleet; null reads it from the server.
ControlOffer plateClearOffer(
  WidgetRef ref,
  PrinterStatus? status, {
  bool? required,
  bool? printerOverride,
}) {
  if (status?.awaitingPlateClear != true) return ControlOffer.hidden;
  // A print under way has a plate nobody is waiting to clear. The server raises
  // the flag at a print's end and a job started at the printer after an
  // unconfirmed one still carries it (measured on both Printbuddy stand-ins); the
  // web asks the same (`PrintersPage.tsx`: `needsPlateClear && !isPrintingOrPaused`).
  // [PrinterStatus.isJobActive], not `isPrinting`: the watch gets a printer that
  // has gone off with the state it had, and that one's plate is still to clear.
  if (status?.isJobActive == true) return ControlOffer.hidden;
  final offer = switch (printerOverride ?? required) {
    true => ControlOffer.offered,
    false => ControlOffer.hidden,
    null => ref.watch(requirePlateClearProvider).offer,
  };
  if (offer == ControlOffer.hidden) return ControlOffer.hidden;
  if (status?.connected != true && !ref.watch(offlinePlateClearProvider)) {
    return ControlOffer.hidden;
  }
  return offer;
}

/// [plateClearOffer] for a caller with no disabled state to render — the watch,
/// whose action list is built from plain callbacks.
bool plateClearOffered(
  WidgetRef ref,
  PrinterStatus? status, {
  bool? required,
  bool? printerOverride,
}) =>
    plateClearOffer(
      ref,
      status,
      required: required,
      printerOverride: printerOverride,
    ) ==
    ControlOffer.offered;

/// Posts the plate-clear acknowledgement for [printerId] and says how it went:
/// the card's button and the to-do list's are the same call with the same
/// refusal handling. [action] names the control for a report.
///
/// Everything the answer needs is read before the first await: the control that
/// asked can be gone by then (the printer reconnects and the card swaps layout,
/// the list loses its entry) and `ref` throws once it is.
Future<void> acknowledgePlateCleared(
  BuildContext context,
  WidgetRef ref,
  int printerId, {
  required String action,
}) async {
  final l10n = AppLocalizations.of(context);
  final messenger = ScaffoldMessenger.of(context);
  final commands = ref.read(printerCommandsRepositoryProvider);
  final statuses = ref.read(printerStatusesProvider.notifier);
  final gate = ref.read(offlinePlateClearProvider.notifier);
  try {
    await commands.clearPlate(printerId);
    statuses.plateGateAcknowledged(printerId);
    messenger.snack(l10n.plateClearedSnack);
  } on AppApiException catch (e) {
    showApiFailure(
      messenger,
      e,
      l10n,
      action: action,
      message: recordPlateClearRefusal(gate, e.detail)
          ? l10n.plateClearNeedsOnline
          : null,
    );
  }
}

/// The server's words rather than an exception: the phone has the status code
/// and the detail, the watch's relay forwards the detail alone. Follows
/// `AppApiException.isApiKeyOwnerDisabled`.
bool isOfflinePlateClearRefusal(String? serverSaid) =>
    serverSaid != null && serverSaid.toLowerCase().contains('not connected');

/// Takes the notifier, not a `WidgetRef`: this runs after the request came
/// back, by which time the control that sent it may be gone and `ref` throws.
/// Read the latch out before the request goes out, next to the messenger.
bool recordPlateClearRefusal(
  OfflinePlateClearNotifier gate,
  String? serverSaid,
) {
  if (!isOfflinePlateClearRefusal(serverSaid)) return false;
  gate.observeRefusal();
  return true;
}
