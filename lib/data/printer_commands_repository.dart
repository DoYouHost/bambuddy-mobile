import 'dart:async';

import 'package:dio/dio.dart';

import '../core/ams/slot_addressing.dart';
import '../core/api/api_exceptions.dart';
import '../core/api/dio_json.dart';
import '../core/api/endpoints.dart';
import '../core/api/observed_capability.dart';
import '../core/api/server_version.dart';
import '../core/api/server_version_service.dart';
import '../core/models/drying_plan.dart';
import '../core/models/external_slot.dart';
import '../core/models/air_purifier.dart';
import '../core/models/liveview_camera.dart';
import '../core/models/panda_breath.dart';

/// Printer control commands — pause/resume/stop, light, speed, temperatures,
/// airduct, jogs. All `POST` with an empty body and the parameters in the query,
/// and success is simply returning: no response content is read.
///
/// A key without `can_control_printer` gets a 403, which maps to
/// `AuthException(forbidden)` like everywhere else.
class PrinterCommandsRepository {
  PrinterCommandsRepository(this._dio, [this._serverVersion]);

  final Dio _dio;
  final ServerVersionService? _serverVersion;

  /// Whether load and unload take an AMS-HT's unit id. Never observed: the
  /// app sends none until this says yes, so no refusal can settle it.
  late final amsHtLoadCapability = ObservedCapability(
    ServerFeature.amsHtLoad,
    _serverVersion,
  );

  /// Whether the server has the Unload All route of an AMS 3H. Never observed:
  /// the app sends nothing until this says yes.
  late final ams3hUnloadAllCapability = ObservedCapability(
    ServerFeature.ams3hUnloadAll,
    _serverVersion,
  );

  /// Whether the server has the drying plan (#3892). The row decides before the
  /// first answer; a 403 settles it for this session. A 404 does not: the route
  /// raises its own for a printer or unit it does not know, so [dryingPlan]
  /// reads one as "no plan" without learning anything from it.
  late final dryingPlanCapability = ObservedCapability(
    ServerFeature.dryingPlan,
    _serverVersion,
  );

  /// What the dryer of AMS unit [amsId] should dry at (#3892), or null where
  /// there is no plan to read: a server before the route, or a unit it does not
  /// know. Any other failure throws, and the sheet falls back to the material
  /// presets with a line saying so.
  Future<DryingPlan?> dryingPlan(int printerId, int amsId, {bool? printing}) =>
      dryingPlanCapability.watching(
        () => _dio.getObject(
          Endpoints.dryingPlan(printerId, amsId),
          DryingPlan.fromJson,
          query: {'printing': ?printing},
        ),
        absent: () => null,
      );

  /// Whether the server has the external slot names (#3874). The row decides
  /// before the first answer. The read never answers 404 for a row it does not
  /// know (it lists what exists), so a 404 here is the route missing and
  /// settles the latch; a 403 is the caller, as everywhere.
  late final externalSlotsCapability = ObservedCapability(
    ServerFeature.externalSlots,
    _serverVersion,
  );

  /// The names and links of [printerId]'s external inputs, empty on a server
  /// before the route or for a caller it refuses (the card then shows the
  /// default labels, as it always did). Any other failure throws.
  Future<ExternalSlotSettings> externalSlots(int printerId) =>
      externalSlotsCapability.watching(
        () => _dio.getObject(
          Endpoints.externalSlots(printerId),
          ExternalSlotSettings.fromJson,
        ),
        absent: () => const ExternalSlotSettings(),
        observing: treat404AsAbsent,
      );

  /// Sets one input's name and link; both null clears it. The server trims the
  /// name, checks the link (a 422 when it is not an http(s) address it can
  /// store) and answers with what it stored. Needs `printers:update`, which an
  /// API key never has.
  Future<ExternalSlotSetting> saveExternalSlot(
    int printerId,
    int trayId, {
    String? name,
    String? link,
  }) async {
    final res = await guard(
      () => _dio.put<Map<String, dynamic>>(
        Endpoints.externalSlot(printerId, trayId),
        data: {'name': name, 'link': link},
      ),
    );
    return ExternalSlotSetting.fromJson(res.data ?? const {});
  }

  Future<void> pause(int printerId) => _post(Endpoints.printPause(printerId));

  Future<void> resume(int printerId) => _post(Endpoints.printResume(printerId));

  Future<void> stop(int printerId) => _post(Endpoints.printStop(printerId));

  /// Acknowledge the build plate has been cleared, which lets the scheduler
  /// start the next queued print.
  ///
  /// Keeps what the server wrote on a 400: the route answers that status for two
  /// unrelated reasons — nothing is awaiting an acknowledgement, or a pre-#2864
  /// server will not release the gate on a printer it cannot reach — and only
  /// the text tells them apart (`isOfflinePlateClearRefusal`).
  Future<void> clearPlate(int printerId) =>
      _post(Endpoints.printerClearPlate(printerId), keepDetail: true);

  /// The plate changer was refilled and its bin emptied: the count goes back to
  /// the capacity, which releases every job the queue was holding (#3575).
  Future<void> refillPlates(int printerId) =>
      _post(Endpoints.printerRefillPlates(printerId));

  /// Chamber light: `on=true|false`.
  Future<void> setChamberLight(int printerId, {required bool on}) =>
      _post(Endpoints.chamberLight(printerId), query: {'on': on});

  /// Switches the printer's live view (#3870), for every viewer of it. Answers
  /// once the printer confirmed, within the server's 5 s; 504 = it did not.
  Future<void> setLiveviewCamera(int printerId, LiveviewCamera camera) => _post(
    Endpoints.cameraLiveview(printerId),
    query: {'camera': camera.wire},
    keepDetail: true,
  );

  /// Print speed: `mode` 1–4 (1 Silent … 4 Ludicrous).
  Future<void> setPrintSpeed(int printerId, int mode) {
    assert(mode >= 1 && mode <= 4, 'speed mode out of range 1..4: $mode');
    return _post(Endpoints.printSpeed(printerId), query: {'mode': mode});
  }

  /// Nozzle target temperature (°C, 0 turns heating off). [nozzle] 0=right/
  /// default, 1=left (dual-head only).
  Future<void> setNozzleTemperature(
    int printerId,
    int target, {
    int nozzle = 0,
  }) {
    assert(target >= 0 && target <= 320, 'nozzle target out of range: $target');
    return _post(
      Endpoints.nozzleTemperature(printerId),
      query: {'target': target, 'nozzle': nozzle},
    );
  }

  /// Bed target temperature (°C, 0 turns heating off).
  Future<void> setBedTemperature(int printerId, int target) {
    assert(target >= 0 && target <= 140, 'bed target out of range: $target');
    return _post(
      Endpoints.bedTemperature(printerId),
      query: {'target': target},
    );
  }

  /// Chamber target temperature (°C, 0 turns heating off). Only call for models
  /// with an active chamber heater — the server 400s otherwise.
  ///
  /// The ceiling is the server's (`MAX_CHAMBER_TEMP_C`: 60 up to 1.2.5.2, 65
  /// from 1.2.5.3), and the assert takes the higher one because it guards a caller
  /// bug rather than an old server — that one answers 422, which is an answer
  /// and not an assertion.
  Future<void> setChamberTemperature(int printerId, int target) {
    assert(target >= 0 && target <= 65, 'chamber target out of range: $target');
    return _post(
      Endpoints.chamberTemperature(printerId),
      query: {'target': target},
    );
  }

  /// The printer's Panda Breath: one change per request, as the route demands.
  Future<void> setPandaBreathOn(int printerId, {required bool on}) =>
      _pandaBreath(printerId, {'work_on': on});

  Future<void> setPandaBreathMode(int printerId, PandaBreathMode mode) =>
      _pandaBreath(printerId, {'mode': mode.wire});

  Future<void> setPandaBreathTarget(int printerId, int target) {
    assert(target >= 0 && target <= pandaBreathMaxTargetC, 'out of range');
    return _pandaBreath(printerId, {'target_temp': target});
  }

  Future<void> _pandaBreath(int printerId, Map<String, dynamic> change) =>
      _post(Endpoints.pandaBreath(printerId), data: change);

  /// Only for a printer whose status carries `air_purifier`.
  Future<void> setAirPurifierMode(int printerId, AirPurifierMode mode) =>
      _post(Endpoints.airPurifier(printerId), query: {'mode': mode.wire});

  /// Airduct flap mode. Only call for models with an airduct (P2S/X2D/H2*).
  Future<void> setAirductMode(int printerId, {required bool heating}) => _post(
    Endpoints.airductMode(printerId),
    query: {'mode': heating ? 'heating' : 'cooling'},
  );

  /// Fan speed as a percentage. [fan] is 'part', 'aux', 'chamber', or — from
  /// server 1.2.5.2 — 'aux2' for the left auxiliary fan. Only send 'aux2' for a
  /// printer whose status reports `left_aux_fan_speed`: the server rejects it
  /// with 400 otherwise, and an older one rejects it always.
  Future<void> setFanSpeed(int printerId, String fan, int speed) {
    assert(speed >= 0 && speed <= 100, 'fan speed out of range: $speed');
    return _post(
      Endpoints.fanSpeed(printerId),
      query: {'fan': fan, 'speed': speed},
    );
  }

  /// Select active extruder (0=right, 1=left) on dual-nozzle printers.
  Future<void> selectExtruder(int printerId, int extruder) {
    assert(extruder == 0 || extruder == 1, 'extruder must be 0 or 1');
    return _post(
      Endpoints.selectExtruder(printerId),
      query: {'extruder': extruder},
    );
  }

  /// Start AMS drying. [temp] 45–85 °C, [duration] 1–24 hours. Filament is
  /// backfilled server-side from the loaded tray when omitted.
  Future<void> startDrying(
    int printerId, {
    required int amsId,
    required int temp,
    required int duration,
    String filament = '',
    bool rotateTray = false,
  }) {
    assert(temp >= 45 && temp <= 85, 'dry temp out of range: $temp');
    assert(duration >= 1 && duration <= 24, 'dry duration out of range');
    return _post(
      Endpoints.dryingStart(printerId),
      query: {
        'ams_id': amsId,
        'temp': temp,
        'duration': duration,
        if (filament.isNotEmpty) 'filament': filament,
        // Turns the unit's spools during the cycle. Sent only when asked:
        // every server that dries takes it (1.2.5 included) and reads its
        // absence as off, and an AMS 3H cannot turn them at all.
        if (rotateTray) 'rotate_tray': true,
      },
    );
  }

  /// Stop AMS drying for one unit.
  Future<void> stopDrying(int printerId, {required int amsId}) =>
      _post(Endpoints.dryingStop(printerId), query: {'ams_id': amsId});

  /// Relative nozzle-bed gap jog (mm), positive opens the gap. Which sign an
  /// arrow needs is `bedJogDistance` — older servers negate it on A1 models.
  Future<void> bedJog(int printerId, double distance, {bool force = false}) {
    assert(distance != 0 && distance.abs() <= 200, 'bed jog out of range');
    return _post(
      Endpoints.bedJog(printerId),
      query: {'distance': distance, 'force': force},
    );
  }

  /// The server's `/openapi.json`, decoded — only for
  /// `bedJogConventionFromOpenApi`, which is why it lives next to [bedJog].
  Future<Object?> fetchOpenApi() async =>
      (await guard(() => _dio.get<Object>(Endpoints.openApi))).data;

  /// Relative toolhead X/Y jog (mm).
  Future<void> xyJog(int printerId, {double x = 0, double y = 0}) {
    assert(
      (x != 0 || y != 0) && x.abs() <= 200 && y.abs() <= 200,
      'xy jog out of range',
    );
    return _post(Endpoints.xyJog(printerId), query: {'x': x, 'y': y});
  }

  /// Relative extrusion (mm). Positive extrudes, negative retracts. Firmware
  /// refuses extrusion below the min-extrude temperature, so a cold call is
  /// rejected at the printer.
  Future<void> extruderJog(int printerId, double distance) {
    assert(distance != 0 && distance.abs() <= 100, 'extruder jog out of range');
    return _post(
      Endpoints.extruderJog(printerId),
      query: {'distance': distance},
    );
  }

  /// Run the printer's full auto-home sequence (`G28`).
  Future<void> homeAxes(int printerId) =>
      _post(Endpoints.homeAxes(printerId), query: {'axes': 'all'});

  /// Clear the printer's active error dialog. Printer-wide by nature: the
  /// firmware command behind it (`clean_print_error`) takes no code and drops
  /// whatever is on screen, so there is no per-error variant to offer.
  ///
  /// Also asks the printer to republish, so a fault that is still there is back
  /// in the status within a second and "did it work" can be read off it
  /// (`hmsStillReported`) instead of waiting on the printer's own schedule.
  Future<void> clearHmsErrors(int printerId) async {
    await _post(Endpoints.hmsClear(printerId));
    nudgeRepublish([printerId]);
  }

  /// Run one of the firmware's remediation actions for a fault.
  ///
  /// [printError] must be the fault's `full_code` **verbatim** — the server
  /// validates it as 8 or 16 hex digits and the firmware matches on it; a code
  /// rebuilt from `attr`/`code` is silently ignored by the printer. [jobId] is
  /// the fault's own `job_id` snapshot, omitted for an idle-state error.
  ///
  /// Throws `ApiException(statusCode: 502)` when the publish succeeded but the
  /// printer sent nothing back within the server's 2.5s window — a real outcome
  /// worth its own message, not a transport failure.
  Future<void> executeHmsAction(
    int printerId, {
    required String printError,
    required String action,
    String? jobId,
  }) => _post(
    Endpoints.hmsExecuteAction(printerId),
    data: {
      'print_error': printError,
      'action': action,
      if (jobId != null && jobId.isNotEmpty) 'job_id': jobId,
    },
  );

  /// Nudge the printer into republishing its full state. Read-level route, so
  /// it works with a key that may not control anything; callers treat it as a
  /// hint and ignore both the answer and a 400 from a disconnected printer.
  Future<void> refreshStatus(int printerId) =>
      _post(Endpoints.printerRefreshStatus(printerId));

  /// [refreshStatus] as the hint it is: sent for each printer and then
  /// forgotten.
  ///
  /// Nothing useful comes back — the republish arrives over the WebSocket, not
  /// in this response — and every way it can fail is one the caller already
  /// accepts: an offline printer answers 400, a narrow key may be refused, and
  /// neither is a reason to fail whatever the user actually asked for. Returning
  /// void rather than a future says that out loud, so no call site has to
  /// re-derive the same `unawaited(...).catchError(...)` and get it right.
  void nudgeRepublish(Iterable<int> printerIds) {
    for (final id in printerIds) {
      unawaited(refreshStatus(id).catchError((Object _) {}));
    }
  }

  /// Load filament from one slot. [trayId] is the global tray number from
  /// [amsLoadTrayId] — not the slot's local id.
  ///
  /// [extruderId] names the hotend to feed (0 = right/main, 1 = left/deputy)
  /// and is sent only when given, exactly as Bambu Studio sends it: without a
  /// Filament Track Switch the AMS is wired to a hotend and the firmware works
  /// the target out itself, so a value there says nothing the printer does not
  /// already know. See `PrinterStatus.filaSwitch` for when it is needed.
  Future<void> amsLoad(int printerId, int trayId, {int? extruderId}) {
    assert(_isLoadableTrayId(trayId), 'tray id not loadable: $trayId');
    assert(
      extruderId == null || extruderId == 0 || extruderId == 1,
      'extruder id out of range: $extruderId',
    );
    return _post(
      Endpoints.amsLoad(printerId),
      query: {'tray_id': trayId, 'extruder_id': ?extruderId},
    );
  }

  /// Unload filament. [trayId] — the global number from [amsLoadTrayId], as on
  /// [amsLoad] — names the slot to unload; omitted, the printer unloads whatever
  /// its own `tray_now` names. See [Endpoints.amsUnload] for why naming it
  /// matters on a dual-nozzle machine.
  Future<void> amsUnload(int printerId, {int? trayId}) {
    assert(
      trayId == null || _isLoadableTrayId(trayId),
      'tray id not loadable: $trayId',
    );
    return _post(Endpoints.amsUnload(printerId), query: {'tray_id': ?trayId});
  }

  /// Unload every loaded slot of the printer's AMS 3H, one after another. The
  /// printer then asks for the filament to be pulled out by hand.
  Future<void> amsUnloadAll(int printerId) =>
      _post(Endpoints.amsUnloadAll(printerId));

  /// Re-read the RFID tag of one AMS slot. Ids are local to the unit.
  Future<void> refreshAmsSlot(
    int printerId, {
    required int amsId,
    required int slotId,
  }) => _post(Endpoints.amsSlotRfidRefresh(printerId, amsId, slotId));

  Future<void> _post(
    String path, {
    Map<String, dynamic>? query,
    Map<String, dynamic>? data,
    bool keepDetail = false,
  }) {
    send() => _dio.post<dynamic>(path, queryParameters: query, data: data);
    return keepDetail ? guardKeepingDetail(send) : guard(send);
  }
}

/// The global tray number `POST /ams/load` takes for a slot, or null where the
/// server has no encoding for it.
///
/// Ids in are **local**, like every other slot route: an AMS unit and a slot
/// within it, or [externalHolderUnit] and a holder side. [globalTrayId] does
/// the encoding; the only thing added here is the route's acceptance. An
/// AMS-HT is numbered by its unit id, which only a server with [amsHt]
/// (`ServerFeature.amsHtLoad`) takes; elsewhere the caller hides the action.
int? amsLoadTrayId({
  required int amsId,
  required int trayId,
  bool amsHt = false,
}) {
  // Guarded before encoding, not after: an out-of-range holder side would
  // otherwise land on a perfectly valid AMS slot number, and the printer would
  // load a different spool with nothing on the way flagging it.
  if (isExternalHolder(amsId) && trayId != 0 && trayId != 1) return null;
  final global = globalTrayId(amsId: amsId, trayId: trayId);
  // A rack AMS's ids only from that unit: a unit 7 lands on 28..31 too, and
  // the server refuses a rack id on a printer without the unit
  // (`_refuse_foreign_rack_tray`).
  final rackUnit = rackUnitOfTray(global);
  if (rackUnit != null && amsId != rackUnit) return null;
  if (isAmsHtId(global)) return amsHt ? global : null;
  return _isLoadableTrayId(global) ? global : null;
}

/// Mirrors the server's own validation (`printers.py` `ams_load`): AMS slots
/// 0..15, the A2L AMS-Lite's normalised 24..27, the AMS 3H's 28..36 (#3442) and
/// the AMS 3P's 37..43 (#3737; an older server answers 400, so a caller offers
/// an AMS 3P load only where [AmsUnit.takesSlotCommands]), an AMS-HT's
/// 128..135 (from 1.3.0) and the two external ids.
bool _isLoadableTrayId(int trayId) =>
    (trayId >= 0 && trayId <= 15) ||
    (trayId >= 24 && trayId <= 27) ||
    rackUnitOfTray(trayId) != null ||
    isAmsHtId(trayId) ||
    trayId == 254 ||
    trayId == 255;
