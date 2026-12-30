import 'dart:convert';

import 'package:app_util/app_util.dart';

import '../models/plate_check.dart';
import '../models/printer_status.dart';

/// Parsed frame off `/api/v1/ws`. Sealed, so the WS manager switches
/// exhaustively. The rule everything here serves: **a new or incomplete server
/// frame must never crash the client** — unknown ones land in [WsUnknown], and
/// only genuinely unparseable text yields `null` from [parseWsMessage].
sealed class WsMessage {
  const WsMessage();
}

/// The frame's `data` is REST-status shaped but carries **no `id`** — the
/// identifier lives in `printer_id`, and [status] has it injected.
class WsPrinterStatus extends WsMessage {
  const WsPrinterStatus(this.status, this.raw);
  final PrinterStatus status;

  /// Kept so the watch relay can forward the server's JSON without
  /// re-serializing [status] — the models are parse-only.
  final Map<String, dynamic> raw;
}

/// Camera detection found objects on the plate at print start and bambuddy
/// **paused** the print. The only true source of this event: the status field
/// `awaiting_plate_clear` is a queue gate raised at *every* print end, so it
/// cannot serve as the trigger.
class WsPlateNotEmpty extends WsMessage {
  const WsPlateNotEmpty(this.printerId, this.printerName, this.message);
  final int printerId;
  final String? printerName;
  final String? message;
}

/// The camera check at print start could not run, so the print goes on over a
/// plate nobody looked at.
class WsPlateCheckFailed extends WsMessage {
  const WsPlateCheckFailed(this.printerId, this.printerName, this.reason);
  final int printerId;
  final String? printerName;
  final PlateCheckFailure reason;
}

/// A completed print asked for its outcome verdict (#1898): the queue item
/// opted in, or the server asks about every print it did not start. Sent once,
/// as the print ends, to every connected client — whoever answers first
/// settles it, which is why the sheet re-reads the archive before asking.
class WsPrintConfirmRequest extends WsMessage {
  const WsPrintConfirmRequest(this.printerId, this.archiveId, this.printName);
  final int printerId;
  final int archiveId;
  final String? printName;
}

/// A printer's plate changer count moved (#3575): a print spent a plate, or the
/// count was reset or its capacity edited. Only a trigger: the values live in the
/// printer's row, which the roster re-read brings, so a missing or odd payload
/// still does its job.
class WsPlatesChanged extends WsMessage {
  const WsPlatesChanged(this.printerId);
  final int printerId;
}

/// What the server announces when billing goes wrong on a printer.
enum BillingAlertKind {
  /// The kill switch stopped a print nobody was authorised to start
  /// (`kill_switch_triggered`).
  killSwitch,

  /// A finished or stopped print could not be charged and the budget
  /// reservation was kept (`billing_charge_failed`).
  chargeFailed,
}

/// A billing problem on a printer, sent to every connected client. [filename]
/// is what the server printed from, and [archiveId] only comes with a failed
/// charge, which is booked against one archive.
class WsBillingAlert extends WsMessage {
  const WsBillingAlert(
    this.kind,
    this.printerId,
    this.printerName,
    this.filename, {
    this.archiveId,
  });
  final BillingAlertKind kind;
  final int printerId;
  final String? printerName;
  final String? filename;
  final int? archiveId;
}

/// Purely a trigger to refresh queue and maintenance: their state changes
/// exactly at these moments — the queue advances, maintenance counters tick —
/// and the server pushes neither over WS.
class WsPrintEvent extends WsMessage {
  const WsPrintEvent(this.printerId, {required this.completed});
  final int printerId;
  final bool completed;
}

/// An archive gained something after the print was already over. The only part
/// read here is the finish photo the server captures off the camera once the
/// toolhead parks — it lands seconds to minutes after the print-complete frame,
/// and this is the announcement that it is there ([photoAdded] is its filename).
///
/// The same frame carries other updates (a timelapse attached, metadata edited);
/// those leave [photoAdded] null and the listener ignores them.
class WsArchiveUpdated extends WsMessage {
  const WsArchiveUpdated(this.archiveId, {this.photoAdded});
  final int archiveId;
  final String? photoAdded;
}

/// One pipeline run reached a new stage. Carries the whole materialised run, so
/// the dashboard replaces its row without a request.
///
/// **It covers the slice, not the print.** It is emitted at run creation,
/// `slicing`, slice `failed`, `dispatching` and cancel, and nowhere else — the
/// scheduler never touches `PipelineRun`, so past `dispatching` the status and
/// the `copies_*` roll-up only exist as something `_materialise_run` computes
/// while answering a GET. It is also routed per `run.created_by`, so a session
/// hears only about runs it started itself.
///
/// Hence the dashboard's timer, which is not an optimisation to remove later:
/// without it a run sticks on `dispatching` for ever on a healthy socket.
class WsPipelineRunUpdated extends WsMessage {
  const WsPipelineRunUpdated(this.run);

  /// The run as `PipelineRunResponse` serialises it — parsed by the feature
  /// that cares, so `core/api` keeps no dependency on the run model.
  final Map<String, dynamic> run;
}

/// The spool inventory changed on the server: a spool added, edited, archived
/// or weighed, or one assigned to an AMS slot (`inventory_changed` and
/// `spool_assignment_changed`, `routes/inventory.py`), or its grams booked at
/// the end of a print (`spool_usage_logged`).
///
/// Carries nothing: the frames name no id in a shape worth parsing, and the
/// screen re-reads the list anyway. It exists so a spool edited on the web
/// reaches the phone without a pull.
class WsInventoryChanged extends WsMessage {
  const WsInventoryChanged();
}

/// The maintainers' announcements changed on the server: its periodic fetch of
/// the feed brought something new (`services/announcements.py`). Carries
/// nothing; the inbox is re-read.
class WsAnnouncementsChanged extends WsMessage {
  const WsAnnouncementsChanged();
}

/// Any arriving frame resets the watchdog; this one is told apart so the
/// manager can separate control traffic from data.
class WsPong extends WsMessage {
  const WsPong();
}

/// Any other frame type, or a `printer_status` missing its `printer_id`/`data`.
/// `type` is kept for the log and not interpreted.
class WsUnknown extends WsMessage {
  const WsUnknown(this.type);
  final String? type;
}

/// `null` only for text that is not a JSON object, which the caller logs and
/// ignores. Everything else — incomplete and unknown types included — yields a
/// [WsMessage], and this never throws.
WsMessage? parseWsMessage(String raw) {
  final Object? decoded;
  try {
    decoded = jsonDecode(raw);
  } on FormatException {
    return null;
  }
  if (decoded is! Map<String, dynamic>) return null;

  final type = decoded['type']?.toString();
  switch (type) {
    case 'printer_status':
      final data = decoded['data'];
      final printerId = toIntOrNull(decoded['printer_id']);
      if (data is! Map<String, dynamic> || printerId == null) {
        return WsUnknown(type);
      }
      // Spread *after* the injection, so if the server ever starts sending `id`
      // inside `data` the payload wins.
      final merged = <String, dynamic>{'id': printerId, ...data};
      return WsPrinterStatus(PrinterStatus.fromJson(merged), merged);
    case 'plate_not_empty':
      final printerId = toIntOrNull(decoded['printer_id']);
      if (printerId == null) return WsUnknown(type);
      return WsPlateNotEmpty(
        printerId,
        decoded['printer_name']?.toString(),
        decoded['message']?.toString(),
      );
    case 'plate_check_failed':
      final printerId = toIntOrNull(decoded['printer_id']);
      if (printerId == null) return WsUnknown(type);
      return WsPlateCheckFailed(
        printerId,
        decoded['printer_name']?.toString(),
        PlateCheckFailure.fromWire(decoded['reason']) ??
            PlateCheckFailure.error,
      );
    case 'kill_switch_triggered':
    case 'billing_charge_failed':
      final printerId = toIntOrNull(decoded['printer_id']);
      if (printerId == null) return WsUnknown(type);
      return WsBillingAlert(
        type == 'kill_switch_triggered'
            ? BillingAlertKind.killSwitch
            : BillingAlertKind.chargeFailed,
        printerId,
        decoded['printer_name']?.toString(),
        decoded['filename']?.toString(),
        archiveId: toIntOrNull(decoded['archive_id']),
      );
    case 'printer_plates_changed':
      final printerId = toIntOrNull(decoded['printer_id']);
      if (printerId == null) return WsUnknown(type);
      return WsPlatesChanged(printerId);
    case 'inventory_changed':
    case 'spool_assignment_changed':
    // A print's consumption: the server sends this instead of `inventory_changed`
    // when it books the grams at the end (`main.py`, `usage_on_print_complete`).
    case 'spool_usage_logged':
      return const WsInventoryChanged();
    case 'print_start':
    case 'print_complete':
      final printerId = toIntOrNull(decoded['printer_id']);
      if (printerId == null) return WsUnknown(type);
      return WsPrintEvent(printerId, completed: type == 'print_complete');
    case 'archive_updated':
      // Unlike the frames above, the id lives inside `data` — the server sends
      // the changed archive, not a printer-scoped event.
      final data = decoded['data'];
      if (data is! Map<String, dynamic>) return WsUnknown(type);
      final archiveId = toIntOrNull(data['id']);
      if (archiveId == null) return WsUnknown(type);
      final photo = data['photo_added'];
      return WsArchiveUpdated(
        archiveId,
        photoAdded: photo is String && photo.isNotEmpty ? photo : null,
      );
    case 'print_confirm_request':
      // Printer-scoped like `plate_not_empty`, with the archive under `data`.
      final printerId = toIntOrNull(decoded['printer_id']);
      final data = decoded['data'];
      if (printerId == null || data is! Map) return WsUnknown(type);
      final archiveId = toIntOrNull(data['archive_id']);
      if (archiveId == null) return WsUnknown(type);
      return WsPrintConfirmRequest(
        printerId,
        archiveId,
        data['print_name']?.toString(),
      );
    case 'pipeline_run_updated':
      // The run sits under `run`, not `data` — a third shape, alongside the
      // printer-scoped frames and `archive_updated`'s `data`.
      final run = decoded['run'];
      if (run is! Map<String, dynamic>) return WsUnknown(type);
      if (toIntOrNull(run['id']) == null) return WsUnknown(type);
      return WsPipelineRunUpdated(run);
    case 'announcements_changed':
      return const WsAnnouncementsChanged();
    case 'pong':
      return const WsPong();
    default:
      return WsUnknown(type);
  }
}
