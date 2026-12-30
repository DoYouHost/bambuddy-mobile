import 'package:app_util/app_util.dart';
import 'package:collection/collection.dart';
import 'package:json_annotation/json_annotation.dart';

import '../ams/fts_routing.dart';
import '../ams/slot_addressing.dart';
import '../printers/model_registry.dart';
import '../printers/nozzle_rack.dart';
import 'air_purifier.dart';
import 'next_pause.dart';
import 'panda_breath.dart';
import 'queue_preheat.dart';
import 'value_equality.dart';
import 'json_utils.dart';
import 'liveview_camera.dart';

part 'printer_status.g.dart';

/// One equality for every field, collections included: a list or map is
/// compared and hashed by its contents, anything else by its own `==`.
const _deepEquality = DeepCollectionEquality();

/// Printer status from `GET /printers/{id}/status` (and eventually from WS
/// `printer_status` frames in M2). Central DTO — follows defensive parsing pattern:
/// nullable fields, numbers via tolerant converters accepting int/double/string,
/// unknown keys ignored, never force-unwrap server data.
@JsonSerializable(createToJson: false, fieldRename: FieldRename.snake)
class PrinterStatus {
  const PrinterStatus({
    required this.id,
    this.name,
    this.connected,
    this.state,
    this.currentPrint,
    this.gcodeFile,
    this.progress,
    this.remainingTime,
    this.layerNum,
    this.totalLayers,
    this.temperatures,
    this.coverUrl,
    this.stgCur,
    this.stgCurName,
    this.coolingFanSpeed,
    this.bigFan1Speed,
    this.bigFan2Speed,
    this.leftAuxFanSpeed,
    this.exhaustFanPresent,
    this.heatbreakFanSpeed,
    this.speedLevel,
    this.chamberLight,
    this.airductMode,
    this.ams,
    this.vtTray,
    this.trayNow,
    this.activeExtruder,
    this.amsExtruderMap,
    this.amsSwitchInlet,
    this.model,
    this.wifiSignal,
    this.doorOpen,
    this.awaitingPlateClear,
    this.hmsErrors,
    this.supportsDrying,
    this.supportsChamberHeater,
    this.nozzles,
    this.nozzleRack,
    this.filaSwitch,
    this.amsFilamentBackup,
    this.trayChangeLog,
    this.extruderSlots,
    this.nextPause,
    this.queuePreheat,
    this.pandaBreath,
    this.airPurifier,
    this.cameras,
    this.activeCamera,
    this.toolSlots,
    this.position,
    this.zOffset,
    this.connectionDetails,
    this.chamberHeaterSupported,
    this.chamberLightSupported,
    this.chamberTempMax,
  });

  factory PrinterStatus.fromJson(Map<String, dynamic> json) =>
      _$PrinterStatusFromJson(json);

  final int id;
  final String? name;
  final bool? connected;

  /// Raw state from server (e.g. RUNNING/IDLE/FAILED) — not enum-backed to allow
  /// new values without breaking.
  final String? state;
  final String? currentPrint;
  final String? gcodeFile;

  /// Progress in percent 0–100.
  @JsonKey(fromJson: toDoubleOrNull)
  final double? progress;

  /// Remaining time in minutes.
  @JsonKey(fromJson: toIntOrNull)
  final int? remainingTime;

  @JsonKey(fromJson: toIntOrNull)
  final int? layerNum;

  @JsonKey(fromJson: toIntOrNull)
  final int? totalLayers;

  /// Undocumented keys from server (usually nozzle/bed/chamber) — render
  /// whatever arrives, don't assume set.
  @JsonKey(fromJson: _toTemperaturesOrNull)
  final Map<String, double>? temperatures;

  /// Path to current print cover (e.g. `/api/v1/printers/1/cover`). Fetched
  /// with the media credential, never the Bearer header — see `MediaAuth`.
  /// The same for every print: a picture on screen takes [coverPath].
  final String? coverUrl;

  /// Which stage the printer reports it is in: `0` is plain printing, `1`–`254`
  /// a named stage, `-1` (X1) and `255` (A1/P1) none. Read it through
  /// [inNamedStage] — that is the question every caller has.
  ///
  /// It is also the only stage field the WebSocket carries:
  /// `mc_print_sub_stage`, which bambuddy's own first-layer guard consults, is
  /// REST-only (`printer_state_to_dict`).
  @JsonKey(fromJson: toIntOrNull)
  final int? stgCur;

  /// Current stage name from server (e.g. "Auto bed leveling", "Heating");
  /// null/empty outside prep phase. Comes in English.
  final String? stgCurName;

  /// Part cooling fan, 0–100%.
  @JsonKey(fromJson: toIntOrNull)
  final int? coolingFanSpeed;

  /// Auxiliary fan (big fan 1), 0–100%.
  @JsonKey(fromJson: toIntOrNull)
  final int? bigFan1Speed;

  /// Chamber / exhaust fan (big fan 2), 0–100%.
  @JsonKey(fromJson: toIntOrNull)
  final int? bigFan2Speed;

  /// Left auxiliary part cooling fan, 0–100% — a P2S accessory kit, factory
  /// fitted on the X2D. Reported only from the printer's airduct data (part
  /// id 10), never mirrored into a `big_fanX_speed` field, so `null` covers
  /// both "server too old to send it" and "printer doesn't have this fan".
  /// Either way there is nothing to show, so no server-version gate is needed.
  /// Controlled with `fan=aux2` (server ≥ 1.2.5.2; older ones answer 400, which
  /// we never reach because the tile only renders when this is non-null).
  @JsonKey(fromJson: toIntOrNull)
  final int? leftAuxFanSpeed;

  /// Whether the chamber exhaust fan is physically fitted (airduct part id 3).
  /// Deliberately nullable to keep three states apart: `null` = server older
  /// than 1.2.5.2, which never reported presence; `false` = the printer sent a
  /// full airduct inventory without the fan; `true` = fitted.
  ///
  /// Only meaningful on P2S/X2D, where this fan is an add-on kit. Everywhere
  /// else the server sends `false` — X1C/P1S are on the old protocol and report
  /// no airduct at all — so it must never be used as a general gate, or every
  /// one of those printers would lose its chamber fan tile. See
  /// `usesExhaustFanLabel`.
  final bool? exhaustFanPresent;

  /// Heatbreak fan, 0–100% (usually 0 — firmware-controlled).
  @JsonKey(fromJson: toIntOrNull)
  final int? heatbreakFanSpeed;

  /// Bambu speed level: 1 Silent, 2 Standard, 3 Sport, 4 Ludicrous.
  @JsonKey(fromJson: toIntOrNull)
  final int? speedLevel;

  final bool? chamberLight;

  /// Chamber airduct mode: 0 = cooling, 1 = heating. Other values → null
  /// in [airductIsHeating] (don't assume modes beyond known).
  @JsonKey(fromJson: toIntOrNull)
  final int? airductMode;

  /// AMS units (one per module). Defensive parsing — non-map elements skipped,
  /// never breaks status.
  @JsonKey(fromJson: _toAmsListOrNull)
  final List<AmsUnit>? ams;

  /// External spool — same structure as AMS slot. Server usually provides 1–2
  /// entries (id 254/255).
  @JsonKey(fromJson: _toTrayListOrNull)
  final List<AmsTray>? vtTray;

  /// The firmware's global tray number for the loaded slot — see
  /// [globalTrayId] for the encodings.
  @JsonKey(fromJson: toIntOrNull)
  final int? trayNow;

  /// Active extruder (nozzle) on dual-head printers (X2D/H2D); 0/1.
  /// null/0 on regular single-head.
  @JsonKey(fromJson: toIntOrNull)
  final int? activeExtruder;

  /// Map "AMS unit ID → feeding extruder". Keys come as strings (e.g. `{"0":1}`)
  /// — normalize to int.
  @JsonKey(fromJson: _toExtruderMapOrNull)
  final Map<int, int>? amsExtruderMap;

  /// Map "AMS unit ID → Filament Track Switch inlet" (`{0: "A"}`), sent only by
  /// servers that know the accessory and only while one is fitted. An FTS-bound
  /// AMS reaches BOTH nozzles, so it is missing from [amsExtruderMap] and must
  /// not be labelled left or right — the inlet says where its slots sit between
  /// prints, which is what [extruderForSlot] answers with.
  @JsonKey(fromJson: _toInletMapOrNull)
  final Map<int, String>? amsSwitchInlet;

  /// Printer model from server (e.g. "X2D", "P1S"). A blank one is none: it
  /// would otherwise shadow a real model in a merge and stay there.
  @JsonKey(fromJson: toStringOrNull)
  final String? model;

  /// Wi-Fi signal strength in dBm (negative; closer to 0 = better). null = none/LAN.
  @JsonKey(fromJson: toIntOrNull)
  final int? wifiSignal;

  /// Whether door/cover is open (if printer reports it).
  final bool? doorOpen;

  /// Whether machine awaits print removal from plate before next task
  /// (key `awaiting_plate_clear`). Source of "plate not empty" event.
  final bool? awaitingPlateClear;

  /// Active printer HMS errors (`hms_errors`). List can be empty = no errors;
  /// element shape varies across server versions, so parse defensively
  /// (see [HmsError]).
  @JsonKey(fromJson: _toHmsListOrNull)
  final List<HmsError>? hmsErrors;

  /// Whether this printer model/firmware supports AMS drying commands
  /// (`supports_drying`, printer-level). Gates the AMS Dry action.
  final bool? supportsDrying;

  /// Whether the printer has an active chamber heater, so takes a chamber target
  /// (`supports_chamber_heater`). The web offers the control on `true` only
  /// (`PrintersPage.tsx`). Every server with the route sends it, over REST and
  /// not in a WebSocket frame.
  final bool? supportsChamberHeater;

  /// What an HTTP provider detects about its own machine (Printbuddy): an active
  /// chamber heater (`chamber_heater_supported`, Klipper's heater objects; apart
  /// from [supportsChamberHeater], which is Bambu's model rule and which both
  /// servers send), a chamber light (`chamber_light_supported`) and the hottest
  /// chamber target the machine takes (`chamber_temp_max`). All null on a
  /// Bambuddy, and the light is also null where a provider does not say —
  /// **null is not false**: `PrinterTraits` decides what an unsaid light means.
  final bool? chamberHeaterSupported;
  final bool? chamberLightSupported;

  @JsonKey(fromJson: toDoubleOrNull)
  final double? chamberTempMax;

  /// The tools of a multi-tool Klipper (`tool_slots`): one entry per extruder,
  /// with the sensors a filament feeder reports. Null where the printer has none
  /// — the server sends `[]` on every frame of every printer, tools or not, so an
  /// empty list is read as "no tools" rather than as news.
  @JsonKey(fromJson: _toToolSlotsOrNull)
  final List<ToolSlot>? toolSlots;

  /// The toolhead's position in G-code coordinates (`position`) and the active Z
  /// offset (`z_offset`), from Moonraker. Null on a Bambu, which reports neither.
  @JsonKey(fromJson: _toPositionOrNull)
  final ToolheadPosition? position;

  @JsonKey(fromJson: toDoubleOrNull)
  final double? zOffset;

  /// Provider-specific details the server marks safe to show (`connection_details`).
  /// Kept as the map it is: nothing reads a key of it yet.
  @JsonKey(fromJson: _toDetailsOrNull)
  final Map<String, dynamic>? connectionDetails;

  /// Fitted nozzles, index 0 first (left/primary). Read for the diameter, which
  /// the AMS slot configuration has to send and which nothing else reports.
  @JsonKey(fromJson: _toNozzleListOrNull)
  final List<NozzleInfo>? nozzles;

  /// The tool-changer rack's six positions (`nozzle_rack`), or null on a
  /// printer without one — and on every server that does not report the field.
  ///
  /// Read through [rackByPosition]: the ids are physical nozzle ids, not
  /// positions, and the position whose nozzle is currently mounted is omitted
  /// entirely rather than sent empty.
  @JsonKey(fromJson: _toNozzleRackListOrNull)
  final List<NozzleRackSlot>? nozzleRack;

  /// The Filament Track Switch accessory, or null on a printer without one —
  /// and on every server that does not report the field yet, which is the same
  /// answer: no switch, load the old way.
  @JsonKey(fromJson: _toFilaSwitchOrNull)
  final FilaSwitch? filaSwitch;

  /// AMS Filament Backup — whether the printer moves to a second spool of the
  /// same filament when one runs out. Null when the model does not report it
  /// (A1 family). Off is what stops "prefer lowest remaining" from picking a
  /// near-empty spool (`effectivePreferLowest`).
  final bool? amsFilamentBackup;

  /// The trays the running print has fed from, in order, each with the layer
  /// it took over at (`tray_change_log`, `[[tray, layer], …]`). A spool that
  /// runs out with AMS Filament Backup on hands over to a tray the job's mapping
  /// does not name — what a queue row's chip follows (`backupTrays`). Null on
  /// a server that does not send it.
  @JsonKey(fromJson: _trayChangeLogOrNull)
  final List<(int, int)>? trayChangeLog;

  /// The next pause the slicer put into the running print, null when none is
  /// ahead — and on a server that does not send it (docs/20-server-gates.md).
  /// **Not inherited by [mergedWith]**: the server writes the key into every
  /// status, REST and WebSocket alike, with null for "none ahead", so a frame
  /// without a pause is the answer. Carrying the last one forward would keep a
  /// marker for a pause the print is already past.
  @JsonKey(fromJson: nextPauseFromJson)
  final NextPause? nextPause;

  /// The queue job heating this printer before it is sent (#3839). **Not
  /// inherited by [mergedWith]**, as [nextPause] is not: carried forward, a
  /// stage that ended would stay on the card.
  @JsonKey(fromJson: queuePreheatFromJson)
  final QueuePreheat? queuePreheat;

  /// [queuePreheat] where a screen shows it: a running print outranks it, as on
  /// the web, and a printer that does not answer shows no stage. The server
  /// keeps the soak of one that dropped, and a REST read of it is not merged.
  QueuePreheat? get shownPreheat =>
      isPrinting || connected == false ? null : queuePreheat;

  /// The BIQU Panda Breath bound to this printer, null without one and on a
  /// server before #1466. **Not inherited by [mergedWith]**, for the reason
  /// [nextPause] is not: the server writes the key into every status with null
  /// for "none bound", so a heater unbound or switched off in bambuddy goes
  /// away on the next frame. Survives [_clearedIfOffline]: the heater runs
  /// without the printer, and the server keeps reporting it for an offline one.
  @JsonKey(fromJson: pandaBreathFromJson)
  final PandaBreathState? pandaBreath;

  /// The E1 Air Purifier attached to the printer, null without one and on a
  /// server before #4064. **Not inherited by [mergedWith]**, as [pandaBreath]
  /// is not. Unlike it, dropped by [_clearedIfOffline]: the printer is its only
  /// source, so what an offline one reports is the server's stale cache.
  @JsonKey(fromJson: airPurifierFromJson)
  final AirPurifierState? airPurifier;

  /// The live-view cameras the printer can switch between (#3870), chamber
  /// first: one for a single camera, empty before the first report, null on a
  /// server that does not say. **Not inherited by [mergedWith]**, nor is
  /// [activeCamera]: a server that knows them writes both keys into every
  /// status, so null or empty is the answer.
  @JsonKey(fromJson: LiveviewCamera.listFromWire)
  final List<LiveviewCamera>? cameras;

  /// The camera feeding the live view, null when unreported or unknown.
  @JsonKey(fromJson: LiveviewCamera.fromWire)
  final LiveviewCamera? activeCamera;

  /// Which AMS slot each hotend is fed from, keyed by extruder id (0 = right /
  /// main, 1 = left / deputy). Null on servers and printers that do not report
  /// it; [trayNow] is printer-wide and cannot answer the same question, because
  /// with two hotends loaded it names only one of them.
  @JsonKey(fromJson: _toExtruderSlotMapOrNull)
  final Map<int, ExtruderSlot>? extruderSlots;

  /// Which extruder one AMS slot feeds, or null when the printer has not said.
  /// See [slotExtruder] for why this refuses to guess. [trayId] only changes the
  /// answer for the external holder (unit 255), where it names the side.
  int? extruderForSlot(int amsId, int trayId) => slotExtruder(
    amsId: amsId,
    trayId: trayId,
    amsExtruderMap: amsExtruderMap,
    amsSwitchInlet: amsSwitchInlet,
  );

  /// On a hotend rack (H3C, P3C), the hotend a slot feeds: rack AMS slot k and
  /// external input 255 - k feed hotend k alone (`rackHotendForSlot`,
  /// `utils/rackHotend.ts`). [position] is 0-based, [nozzle] null while the
  /// printer lists none there. Null for every other slot and printer.
  RackHotend? rackHotendForSlot(int amsId, int trayId) {
    final layout = trayLayout;
    final int position;
    if (amsId == externalHolderUnit) {
      if (!layout.rack) return null;
      position = externalHotend(externalTrayId(trayId));
    } else if (isRackAms(layout.amsTypeOf(amsId))) {
      position = trayId;
    } else {
      return null;
    }
    final nozzle = nozzleRack?.firstWhereOrNull(
      (n) => n.id == 16 + position || (n.id == 0 && n.addrId == position),
    );
    return (position: position, nozzle: nozzle);
  }

  /// The flow of the nozzle one AMS slot feeds, null when the printer has not
  /// said. A rack slot answers for its own hotend only: the toolhead's nozzle
  /// says nothing about another one.
  NozzleFlow? nozzleFlowFor(int amsId, int trayId) {
    final hotend = rackHotendForSlot(amsId, trayId);
    if (hotend != null) return nozzleFlowOf(hotend.nozzle?.nozzleType);
    final fitted = nozzles ?? const <NozzleInfo>[];
    final own = fitted.elementAtOrNull(extruderForSlot(amsId, trayId) ?? 0);
    return nozzleFlowOf(own?.nozzleType) ??
        nozzleFlowOf(fitted.firstOrNull?.nozzleType);
  }

  /// Diameter of the nozzle one AMS slot feeds, as the string the server and the
  /// printer both use (`0.4`). Null when the printer has not reported its
  /// nozzles, and null when it wears two different ones and nothing says which
  /// side this slot is on — a caller that must send something falls back to
  /// `0.4`, but that guess belongs at the call site, not here.
  ///
  /// [nozzles] always carries two entries; on a single-nozzle machine the second
  /// one is an empty stub, which is why the count proves nothing and the
  /// distinct *reported* diameters are what decide whether the side matters.
  String? nozzleDiameterFor(int amsId, int trayId) {
    final rack = rackHotendForSlot(amsId, trayId)?.nozzle?.nozzleDiameter;
    if (rack != null && rack.trim().isNotEmpty) return rack.trim();
    final fitted = nozzles ?? const <NozzleInfo>[];
    final reported = [for (final n in fitted) n.nozzleDiameter?.trim() ?? ''];
    final distinct = reported.where((d) => d.isNotEmpty).toSet();
    if (distinct.isEmpty) return null;
    // One size across the machine — the side cannot change the answer.
    if (distinct.length == 1) return distinct.first;
    final extruder = extruderForSlot(amsId, trayId);
    if (extruder == null || extruder < 0 || extruder >= reported.length) {
      return null;
    }
    final own = reported[extruder];
    return own.isEmpty ? null : own;
  }

  /// Every field, once, for both [==] and [hashCode].
  ///
  /// Two hand-written lists of forty fields cannot be kept in step by review:
  /// one that forgets a field compares two different statuses equal and
  /// `ingestPoll` never publishes the newer one, and the same omission in the
  /// other only shows up as statuses that differ hashing alike. Deep equality
  /// covers the collection fields, so a list or map here needs no wrapper of
  /// its own — the models inside them define their own `==`.
  List<Object?> get _fields => [
    id,
    name,
    connected,
    state,
    currentPrint,
    gcodeFile,
    progress,
    remainingTime,
    layerNum,
    totalLayers,
    temperatures,
    coverUrl,
    stgCur,
    stgCurName,
    coolingFanSpeed,
    bigFan1Speed,
    bigFan2Speed,
    leftAuxFanSpeed,
    exhaustFanPresent,
    heatbreakFanSpeed,
    speedLevel,
    chamberLight,
    airductMode,
    ams,
    vtTray,
    trayNow,
    activeExtruder,
    amsExtruderMap,
    amsSwitchInlet,
    model,
    wifiSignal,
    doorOpen,
    awaitingPlateClear,
    hmsErrors,
    supportsDrying,
    supportsChamberHeater,
    nozzles,
    nozzleRack,
    filaSwitch,
    extruderSlots,
    amsFilamentBackup,
    trayChangeLog,
    nextPause,
    pandaBreath,
    airPurifier,
    queuePreheat,
    cameras,
    activeCamera,
    toolSlots,
    position,
    zOffset,
    connectionDetails,
    chamberHeaterSupported,
    chamberLightSupported,
    chamberTempMax,
  ];

  /// Value equality — `ingestPoll` uses this to skip publishing a merged
  /// status that's identical in content to the one already in state (REST
  /// polling otherwise builds a fresh `PrinterStatus` every 5s via
  /// `mergedWith`, so reference equality alone never matches even when
  /// nothing on the server changed).
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PrinterStatus && _deepEquality.equals(other._fields, _fields);

  @override
  int get hashCode =>
      Object.hashAll([for (final field in _fields) _deepEquality.hash(field)]);

  /// Merge fresh frame into previous state of same printer. Core rule:
  /// **never zero known value** — any field the new frame doesn't carry (`null`)
  /// inherits last known. Why: neither REST nor WS guarantees complete snapshot —
  /// they carry disjoint subsets (WS lacks `airduct_mode`; REST lacks
  /// `model`/`vt_tray`/`cover_url`/`stg_cur_name`/…), plus single booting printer
  /// poll is often partial/noisy. Unconditional overwrite of "live" fields
  /// (progress, temps, fans) would briefly blank them to "—", next poll restores
  /// → flicker every 5s on REST fallback (before WS connects). Field genuinely
  /// changing always arrives non-null (e.g. `connected:false`, fan `0`), so
  /// propagates; inheritance only catches missing field, not change.
  ///
  /// `temperatures` merged PER-KEY (overlay): missing sensor in frame doesn't
  /// blank its tile, present sensors get fresh reads.
  ///
  /// Exception to the whole "never zero" rule: a `connected:false` result is
  /// normalised by [_clearedIfOffline] — a disconnected printer has no live
  /// state, and its frame's telemetry is only the server's stale cache.
  PrinterStatus mergedWith(PrinterStatus? previous) {
    if (previous == null) return _clearedIfOffline();
    // Exception to inheritance rule: cover is tied to SPECIFIC file. When frame
    // carries different `gcode_file`/`current_print` than previous (new print or
    // entering calibration phase "auto_cali_for_user_param.gcode"), previous
    // print's cover no longer applies — must NOT inherit, else card & widget
    // briefly show previous model preview (calibration has no own cover, frame
    // carries null). Inheritance stays if file unchanged — REST lacks
    // `cover_url` so without this cover would flicker every poll.
    final job = gcodeFile ?? currentPrint;
    final prevJob = previous.gcodeFile ?? previous.currentPrint;
    final jobChanged = job != null && prevJob != null && job != prevJob;
    final inheritedCover = jobChanged ? null : previous.coverUrl;
    return PrinterStatus(
      id: id,
      name: name ?? previous.name,
      connected: connected ?? previous.connected,
      state: state ?? previous.state,
      currentPrint: currentPrint ?? previous.currentPrint,
      gcodeFile: gcodeFile ?? previous.gcodeFile,
      progress: progress ?? previous.progress,
      remainingTime: remainingTime ?? previous.remainingTime,
      layerNum: layerNum ?? previous.layerNum,
      totalLayers: totalLayers ?? previous.totalLayers,
      temperatures: _mergeTemps(previous.temperatures),
      coverUrl: coverUrl ?? inheritedCover,
      stgCur: stgCur ?? previous.stgCur,
      stgCurName: stgCurName ?? previous.stgCurName,
      coolingFanSpeed: coolingFanSpeed ?? previous.coolingFanSpeed,
      bigFan1Speed: bigFan1Speed ?? previous.bigFan1Speed,
      bigFan2Speed: bigFan2Speed ?? previous.bigFan2Speed,
      leftAuxFanSpeed: leftAuxFanSpeed ?? previous.leftAuxFanSpeed,
      exhaustFanPresent: exhaustFanPresent ?? previous.exhaustFanPresent,
      heatbreakFanSpeed: heatbreakFanSpeed ?? previous.heatbreakFanSpeed,
      speedLevel: speedLevel ?? previous.speedLevel,
      chamberLight: chamberLight ?? previous.chamberLight,
      airductMode: airductMode ?? previous.airductMode,
      ams: ams ?? previous.ams,
      vtTray: vtTray ?? previous.vtTray,
      trayNow: trayNow ?? previous.trayNow,
      activeExtruder: activeExtruder ?? previous.activeExtruder,
      amsExtruderMap: amsExtruderMap ?? previous.amsExtruderMap,
      amsSwitchInlet: amsSwitchInlet ?? previous.amsSwitchInlet,
      model: model ?? previous.model,
      wifiSignal: wifiSignal ?? previous.wifiSignal,
      doorOpen: doorOpen ?? previous.doorOpen,
      awaitingPlateClear: awaitingPlateClear ?? previous.awaitingPlateClear,
      hmsErrors: hmsErrors ?? previous.hmsErrors,
      supportsDrying: supportsDrying ?? previous.supportsDrying,
      supportsChamberHeater:
          supportsChamberHeater ?? previous.supportsChamberHeater,
      nozzles: nozzles ?? previous.nozzles,
      nozzleRack: nozzleRack ?? previous.nozzleRack,
      filaSwitch: filaSwitch ?? previous.filaSwitch,
      extruderSlots: extruderSlots ?? previous.extruderSlots,
      amsFilamentBackup: amsFilamentBackup ?? previous.amsFilamentBackup,
      trayChangeLog: trayChangeLog ?? previous.trayChangeLog,
      nextPause: nextPause,
      pandaBreath: pandaBreath,
      airPurifier: airPurifier,
      queuePreheat: queuePreheat,
      cameras: cameras,
      activeCamera: activeCamera,
      toolSlots: toolSlots ?? previous.toolSlots,
      position: position ?? previous.position,
      zOffset: zOffset ?? previous.zOffset,
      connectionDetails: connectionDetails ?? previous.connectionDetails,
      chamberHeaterSupported:
          chamberHeaterSupported ?? previous.chamberHeaterSupported,
      chamberLightSupported:
          chamberLightSupported ?? previous.chamberLightSupported,
      chamberTempMax: chamberTempMax ?? previous.chamberTempMax,
    )._clearedIfOffline();
  }

  /// This status with the plate-clear gate released, ahead of the server
  /// saying so. What [mergedWith] never inherits has to be carried by hand.
  PrinterStatus plateGateCleared() => _patched(awaitingPlateClear: false);

  /// This status showing [camera], after a confirmed live-view switch.
  PrinterStatus withActiveCamera(LiveviewCamera? camera) =>
      _patched(activeCamera: () => camera);

  PrinterStatus _patched({
    bool? awaitingPlateClear,
    LiveviewCamera? Function()? activeCamera,
  }) => PrinterStatus(
    id: id,
    awaitingPlateClear: awaitingPlateClear,
    nextPause: nextPause,
    pandaBreath: pandaBreath,
    airPurifier: airPurifier,
    queuePreheat: queuePreheat,
    cameras: cameras,
    activeCamera: activeCamera == null ? this.activeCamera : activeCamera(),
  ).mergedWith(this);

  /// Blank runtime telemetry when the printer is disconnected. On the backend an
  /// MQTT drop flips `connected:false` but never clears the last-known state
  /// (see bambu_mqtt `_on_disconnect`), so a disconnected frame still carries
  /// "printing at 60%, nozzle 210°C". Left alone, [mergedWith]'s inheritance
  /// then pins that stale snapshot forever — the card/widget keep showing a
  /// ghost job, a wrong state label, and frozen temps. An offline printer has no
  /// live state, so drop it: `state`, the job, progress, temps, fans, lights,
  /// door, wifi, speed, airduct, stage.
  ///
  /// `exhaustFanPresent` is kept rather than dropped: it says which fans the
  /// machine physically has, not what they are doing, and surviving the outage
  /// means a base P2S doesn't flash a chamber tile on reconnect while waiting
  /// for its first airduct frame (`null` there falls back to "show it").
  ///
  /// `awaitingPlateClear` is kept for a different reason: it is not the
  /// printer's state at all. The plate-clear gate is bambuddy's own flag, held
  /// in its database so it survives the printer being switched off, and
  /// acknowledging it sends nothing to the machine. Dropping it here hid the
  /// only control that releases the gate on exactly the printers that need it —
  /// with Auto Power Off the end of every print is "gate up, printer off" —
  /// and made the queue's pre-start acknowledgement skip a printer that was
  /// waiting (server #2864). Carrying it forward cannot resurrect a stale gate
  /// on an older server either: those answer the status route for a
  /// disconnected printer with an explicit `awaiting_plate_clear: false`, which
  /// wins over the inherited value in [mergedWith] the same as any other field.
  ///
  /// Kept: identity/hardware
  /// (`name`/`model`/`supportsDrying`/`supportsChamberHeater`/`nozzles`/
  /// `nozzleRack`/`filaSwitch`/`amsFilamentBackup`),
  /// the physical AMS inventory
  /// (`ams`/`vtTray`/`amsExtruderMap`/`amsSwitchInlet`/`extruderSlots`/`trayNow`/`activeExtruder`)
  /// which survives a power-off, and `hmsErrors` — [PrintMonitor] pauses its HMS
  /// clear-grace clock on the carried-forward codes so a fault known before the
  /// outage doesn't re-alert on reconnect.
  PrinterStatus _clearedIfOffline() {
    if (connected != false) return this;
    return PrinterStatus(
      id: id,
      name: name,
      connected: false,
      model: model,
      supportsDrying: supportsDrying,
      supportsChamberHeater: supportsChamberHeater,
      nozzles: nozzles,
      nozzleRack: nozzleRack,
      exhaustFanPresent: exhaustFanPresent,
      ams: ams,
      vtTray: vtTray,
      amsExtruderMap: amsExtruderMap,
      amsSwitchInlet: amsSwitchInlet,
      trayNow: trayNow,
      activeExtruder: activeExtruder,
      filaSwitch: filaSwitch,
      amsFilamentBackup: amsFilamentBackup,
      extruderSlots: extruderSlots,
      hmsErrors: hmsErrors,
      awaitingPlateClear: awaitingPlateClear,
      pandaBreath: pandaBreath,
      // Hardware; which one is live ([activeCamera]) is dropped.
      cameras: cameras,
      // Hardware, like the rest above; the position, the Z offset and the
      // connection details are live, and dropped with the Wi-Fi signal.
      toolSlots: toolSlots,
      chamberHeaterSupported: chamberHeaterSupported,
      chamberLightSupported: chamberLightSupported,
      chamberTempMax: chamberTempMax,
    );
  }

  /// Overlay temperature readings on previous: fresh keys override, missing
  /// inherit from last known (absent sensor in frame doesn't blank to "—").
  Map<String, double>? _mergeTemps(Map<String, double>? previous) {
    if (temperatures == null) return previous;
    if (previous == null) return temperatures;
    return {...previous, ...temperatures!};
  }

  /// Whether this model calls its enclosure fan the *exhaust* fan rather than
  /// the chamber fan, as Bambu Studio does on the P2S, X2D, H2, H3C and P3C.
  /// Mirrors the server's `uses_exhaust_fan_label`
  /// (`EXHAUST_FAN_LABEL_MODELS`, #3521, #3737), including its normalization, so
  /// a model reported as an internal code resolves the same way.
  bool get usesExhaustFanLabel =>
      (printerModelOf(model)?.fan ?? EnclosureFan.chamber) !=
      EnclosureFan.chamber;

  /// Whether to offer the enclosure fan (big fan 2) at all.
  ///
  /// On P2S/X2D that fan is the External Exhaust Fan kit — an accessory, not
  /// standard equipment — and the printer reports `big_fan2_speed` regardless,
  /// so the speed alone cannot tell a fitted machine from a base one. Servers
  /// from 1.2.5.2 answer that with [exhaustFanPresent]; older ones don't know,
  /// and `null` there keeps the pre-1.2.5.2 behaviour of showing the fan rather
  /// than hiding a control that works. Everywhere else the fan is built in and
  /// always offered (`MODELS_WITH_EXHAUST_KIT`, `PrintersPage.tsx`).
  bool get chamberFanAvailable =>
      bigFan2Speed != null &&
      (printerModelOf(model)?.fan != EnclosureFan.exhaustKit ||
          (exhaustFanPresent ?? true));

  /// true = heating, false = cooling, null = none/unknown mode.
  bool? get airductIsHeating => switch (airductMode) {
    0 => false,
    1 => true,
    _ => null,
  };

  /// Speed percent matching [speedLevel] (Bambu mapping);
  /// null if level unknown/unset.
  int? get speedPercent => speedPercentFor(speedLevel);

  /// The percentage a speed [level] stands for on Bambu's scale. The server
  /// reports the level only (`spd_lvl`), so every screen that shows a
  /// percentage takes it from here.
  static int? speedPercentFor(int? level) => switch (level) {
    1 => 50,
    2 => 100,
    3 => 124,
    4 => 166,
    _ => null,
  };

  /// Both layer figures are here and there is something to count. A Klipper or an
  /// OctoPrint that cannot read the layers out of its G-code reports `0/0` (the
  /// stand-ins do, mid-print); the web shows the pair only for `total_layers > 0`
  /// (`PrintersPage.tsx`, `hasCompactLayers`), and a card showing `0/0` says a
  /// print has no layers.
  bool get reportsLayers {
    final total = totalLayers;
    return layerNum != null && total != null && total > 0;
  }

  /// Whether print job is running — including prep phases (heating, auto bed
  /// leveling, pause) where `progress`/`remainingTime` may be zero but server
  /// reports active state. Falls back to progress data if server omits state.
  bool get isPrinting {
    switch (state?.toUpperCase()) {
      case 'RUNNING':
      case 'PREPARE':
      case 'PAUSE':
      case 'PAUSED':
        return true;
      case 'IDLE':
      case 'FINISH':
      case 'FINISHED':
      case 'FAILED':
        return false;
    }
    return (progress ?? 0) > 0 && (remainingTime ?? 0) > 0;
  }

  /// A job is on a printer that can be reached — the question "is there a print
  /// to show progress for, and to pause or stop?". Not the same question as the
  /// status bucket (`classifyPrinter`): a printing machine with an HMS fault is
  /// in the error bucket and still has a job to stop, and a preparing one is in
  /// the idle bucket and already has one.
  bool get isJobActive => (connected ?? false) && isPrinting;

  /// The print's progress as a whole percent, 0–100. The server sends `progress`
  /// already as a percentage (`mc_percent`, a float), never a 0–1 fraction —
  /// 0.5 is half a percent — and the web rounds and clamps it the same way.
  int get progressPercent => (progress ?? 0).round().clamp(0, 100);

  /// Prep phase: active print but no real progress yet — show stage name
  /// instead of 0% bar in UI.
  bool get isPreparing => isPrinting && (progress ?? 0) <= 0;

  /// The stage a print is still preparing through (heating, bed levelling), or
  /// `null` once it prints or while the server names none. A screen shows it
  /// instead of a percentage and runs its bar indeterminate: a 0% there reads as
  /// a stalled job. The phone's card and the watch read it from here, so they
  /// cannot disagree.
  String? get preparingStage {
    final stage = stgCurName?.trim();
    return isPreparing && stage != null && stage.isNotEmpty ? stage : null;
  }

  /// [remainingTime] where the number says something: a positive count of
  /// minutes, else `null`. Zero is "no estimate", never "the last minute" — the
  /// server's field defaults to zero and stays there until the printer sends a
  /// time (`PrinterState` in `bambu_mqtt.py`), and a Printbuddy's Elegoo SDCP
  /// provider never fills it at all (`elegoo_sdcp.py` reads `RemainingTime` and
  /// friends, which a Centauri Carbon does not send, and keeps `CurrentTicks` /
  /// `TotalTicks` for the percentage). The web prints no time and ranks no
  /// machine at zero (`PrintersPage.tsx`: `remaining_time != null &&
  /// remaining_time > 0`), so a print in its own last minute reads as unknown
  /// here too, rather than being announced as imminent at 5 %.
  int? get minutesLeft {
    final minutes = remainingTime;
    return minutes != null && minutes > 0 ? minutes : null;
  }

  /// Ordering key for "which machine frees up first" — sort ascending. A machine
  /// with no estimate ([minutesLeft] null) goes last, as on the web.
  ///
  /// Used by the ongoing notification and by the dashboard's "next available"
  /// line, which have to name the same printer.
  int get etaRank => minutesLeft ?? 1 << 30;

  /// Whether the printer reports being in a stage of its own rather than
  /// plainly printing: bed levelling, bed scanning, homing, nozzle cleaning, a
  /// pause, a filament change (`STAGE_NAMES` in the server's `bambu_mqtt.py`).
  ///
  /// Reads [stgCur] rather than [stgCurName], which is derived server-side and
  /// says "Printing" at stage 0 — a non-null name settles nothing. Different
  /// question from [isPreparing], which is about the percentage.
  ///
  /// Null counts as no stage. The field has been in every status the server
  /// sends since v0.1.6, older than any version this app talks to, so its
  /// absence means an unexpected shape rather than an old server — and for
  /// what reads this (whether a layer or a percentage describes the job) the
  /// answer that keeps the previous behaviour is the safe one.
  bool get inNamedStage {
    final stage = stgCur;
    return stage != null && stage > 0 && stage < 255;
  }

  /// Whether this frame describes a job actually being laid down, as opposed to
  /// a printer that is busy with something of its own.
  ///
  /// A layer counter of at least 1 and no named stage. The firmware ticks
  /// `layer_num` through bed levelling, bed scanning and nozzle cleaning, so
  /// the counter alone says "the printer is doing something", not "the print is
  /// running" — [inNamedStage] is what separates the two. A frame with no
  /// counter at all is taken as underway, because a printer mid-job that simply
  /// omitted the field must not read as idle.
  ///
  /// The percentage is the other reason: during bed levelling the firmware
  /// reports a percentage of *that* phase, observed jumping 6 → 60 in 300 ms at
  /// `layer_num == 0`. A stage entered **mid**-print (a filament change, a
  /// pause) is deliberately not excused — it holds a milestone back until the
  /// stage clears, which is cheaper than a stale 100% crossing three thresholds
  /// at once, and nothing latches, so the crossing is announced from the next
  /// frame that describes the job.
  ///
  /// Here rather than in the notification monitor because it is a question about
  /// the frame, and the widget publisher and the watch ask it too.
  bool get jobUnderway => (layerNum ?? 1) >= 1 && !inNamedStage;

  /// Whether the first layer is behind this frame at all: layer **2** or
  /// beyond, no upper bound. Layer 1 is it being printed.
  ///
  /// The baseline half of a pair with [firstLayerInWindow] — a monitor waking
  /// up mid-print asks whether the alert is already **spent**, one watching
  /// asks whether it is **due**. Both lanes spelled `layer >= 2` out for
  /// themselves once, and the stage condition then reached only one of them:
  /// an isolate restarting mid-dispatch swallowed a new print's alert for a
  /// release. One floor in one place.
  bool get firstLayerPassed => (layerNum ?? 0) >= 2;

  /// Whether the layer counter is inside the window in which "the first layer
  /// is done" is still news, on the terms bambuddy's own `on_layer_change`
  /// uses (server #1837).
  ///
  /// [firstLayerPassed] plus the ceiling of **10**: a counter far past 2
  /// belongs either to a print joined halfway or to the job that has just
  /// ended, and neither is news. The ceiling is the whole of the difference
  /// between the two readings.
  ///
  /// Deliberately says nothing about [inNamedStage]. Whether a printer in a
  /// stage of its own has laid that layer down is a second question, and the
  /// caller that asks it also has to record the frame it turned down.
  bool get firstLayerInWindow =>
      firstLayerPassed && (layerNum ?? 0) <= firstLayerLayerCeiling;

  /// Upper bound of [firstLayerInWindow], matching bambuddy's `[2, 10]`.
  static const firstLayerLayerCeiling = 10;

  /// [coverUrl] with the print in it, as the web's `CoverImage` does: an image
  /// cache would show the last print's cover under the bare address. A hash,
  /// because addresses end up in the diagnostic log and file names must not.
  String? coverPath({String? view}) {
    final url = coverUrl;
    if (url == null || url.isEmpty) return null;
    final query = [
      if (view != null) 'view=$view',
      if (currentPrint != null || gcodeFile != null)
        'v=${Object.hash(currentPrint, gcodeFile)}',
    ].join('&');
    if (query.isEmpty) return url;
    return '$url${url.contains('?') ? '&' : '?'}$query';
  }

  /// Whether "print" is printer built-in calibration (e.g. file
  /// `auto_cali_for_user_param.gcode`). No own cover, so UI doesn't show
  /// thumbnail — else would hang previous model preview (cover inherited before
  /// frame zeroes it — see [mergedWith]).
  bool get isCalibration {
    final file = (gcodeFile ?? currentPrint)?.toLowerCase();
    if (file == null || file.isEmpty) return false;
    return file.contains('auto_cali') || file.contains('_cali_for_');
  }

  /// Print paused. Controls show "Resume" instead of "Pause". From server,
  /// so appears English in various forms.
  bool get isPaused => switch (state?.toUpperCase()) {
    'PAUSE' || 'PAUSED' => true,
    _ => false,
  };

  /// How this printer numbers its trays: unit types, and whether it is a rack
  /// printer with nine external inputs.
  TrayLayout get trayLayout => TrayLayout.of(
    [
      for (final (i, unit) in (ams ?? const <AmsUnit>[]).indexed)
        (id: unit.id ?? i, amsType: unit.amsType),
    ],
    [for (final t in vtTray ?? const <AmsTray>[]) t.id],
    model,
  );

  /// External spools sorted by global id ascending (254 = Ext-L first).
  List<AmsTray> get externalSpools {
    final list = [...?vtTray];
    list.sort((a, b) => (a.id ?? 0).compareTo(b.id ?? 0));
    return list;
  }

  /// The hotend on a rack printer's toolhead, by its 1-based rack position:
  /// it reports id 0 with `addr_id`, its home (`PrintersPage.tsx`,
  /// `mountedHotend`). Null on every other printer.
  int? get mountedRackPosition {
    if (!trayLayout.rack) return null;
    final addr = nozzleRack
        ?.where((n) => n.id == 0 && n.addrId != null)
        .firstOrNull
        ?.addrId;
    return addr == null ? null : addr + 1;
  }

  /// The external spools the card and the controller list: on a rack printer
  /// a loaded input, or an empty one with a spool [assigned] to its tray so the
  /// assignment stays visible and can be undone, Ext-1 first
  /// (`PrintersPage.tsx`, `shownExternals`); elsewhere every holder.
  List<AmsTray> shownExternalSpools(bool Function(int trayId) assigned) =>
      trayLayout.rack
      ? (externalSpools
            .where(
              (t) =>
                  (t.trayType?.isNotEmpty ?? false) ||
                  assigned(externalSlotIndex(t.id ?? externalTrayIdBase)),
            )
            .toList()
          ..sort((a, b) => (b.id ?? 0).compareTo(a.id ?? 0)))
      : externalSpools;

  /// Two-nozzle machine, by the web's rule wherever it has the printer and its
  /// status (`PrintersPage.tsx`, `AssignToAmsModal.tsx`): the printer row's
  /// `nozzle_count` ([nozzleCount], from `GET /printers`) or a second nozzle
  /// temperature, which the server reports only for a second nozzle.
  bool isDualNozzle(int? nozzleCount) =>
      nozzleCount == 2 || (temperatures?.containsKey('nozzle_2') ?? false);

  /// Extruder fed by the external spool whose `vt_tray` id is [trayId], or null
  /// when this printer reports no such spool. The holder's id says it alone —
  /// 254 is the left one — as on the web, never how many holders the latest
  /// report happened to carry; a single-nozzle machine does not ask
  /// ([isDualNozzle]). [extruderForExternalSide] holds the table.
  int? extruderForExternal(int? trayId) {
    if (!externalSpools.any((t) => t.id == trayId)) return null;
    return extruderForExternalSide(externalSideOf(trayId));
  }

  /// The tray a slot triple names, or null when this printer reports no such
  /// slot. Inside an AMS the tray id is *local* to the unit, while `vt_tray`
  /// carries the holder's *global* id — which is why only the external side
  /// goes through [globalTrayId].
  AmsTray? trayAt({required int amsId, required int trayId}) {
    if (isExternalHolder(amsId)) {
      final global = globalTrayId(amsId: amsId, trayId: trayId);
      for (final tray in externalSpools) {
        if (tray.id == global) return tray;
      }
      return null;
    }
    final units = ams ?? const <AmsUnit>[];
    for (var i = 0; i < units.length; i++) {
      if ((units[i].id ?? i) != amsId) continue;
      for (final tray in units[i].trays ?? const <AmsTray>[]) {
        if (tray.id == trayId) return tray;
      }
      return null;
    }
    return null;
  }

  /// Currently loaded material on printer (on active extruder).
  ///
  /// `tray_now` is the firmware's global tray number, so it is read through
  /// [globalTrayId] — see that table for the three encodings behind it. An
  /// external spool is picked by [activeExtruder] rather than by the number
  /// alone: on a dual-head machine `tray_now` does not tell the two apart.
  AmsTray? get activeTray {
    final now = trayNow;
    if (now == null) return null;

    // A rack printer has one extruder and an input per hotend: the id alone
    // names the spool. 255 there is "nothing loaded" (`NO_TRAY`), not Ext-1.
    final layout = trayLayout;
    if (layout.rack && isExternalTray(now, rack: true)) {
      if (now == 255) return null;
      return externalSpools.firstWhereOrNull((t) => t.id == now);
    }
    if (isExternalHolder(now)) {
      final spools = externalSpools;
      if (spools.isEmpty) return null;
      final ext = activeExtruder ?? 0;
      for (final t in spools) {
        if (extruderForExternal(t.id) == ext) return t;
      }
      // Fallback: match by ID, else first spool.
      return spools.firstWhere((t) => t.id == now, orElse: () => spools.first);
    }

    // Keyed on the unit's real hardware id, falling back to list position only
    // when it reports none: `tray_now` tracks the id, not the position, and a
    // machine left with one unit reporting id 1 gets that wrong either way.
    final units = ams ?? const [];
    for (var u = 0; u < units.length; u++) {
      final unitId = units[u].id ?? u;
      for (final t in units[u].trays ?? const []) {
        final slot = t.id;
        // An id-less tray cannot be addressed; assuming slot 0 for it would
        // match some other unit's slot rather than admit the gap.
        if (slot == null) continue;
        if (layout.globalTrayIdOf(unitId, slot) == now) return t;
      }
    }
    return null;
  }

  /// Whether there is any data to expand in details section (AMS, external
  /// spool, or connectivity/model metadata).
  bool get hasDetails => hasDetailsOf();

  /// [hasDetails] for a printer whose door [doorSensor] may not mean anything: a
  /// constant `door_open: false` is not data to expand.
  bool hasDetailsOf({bool doorSensor = true}) =>
      (ams != null && ams!.isNotEmpty) ||
      (vtTray != null && vtTray!.isNotEmpty) ||
      model != null ||
      wifiSignal != null ||
      (doorSensor && doorOpen != null);
}

/// Single AMS unit: humidity, temperature, and slots (trays).
@JsonSerializable(createToJson: false, fieldRename: FieldRename.snake)
class AmsUnit with ValueEquality {
  const AmsUnit({
    this.id,
    this.humidity,
    this.temp,
    this.trays,
    this.isAmsHt,
    this.dryTime,
    this.dryStatus,
    this.moduleType,
    this.name,
    this.dryCountdownStalled = false,
    this.dryerSlots = const [],
    this.dryerHumidity,
    this.dryerTemp,
    this.amsType,
    this.dryTargetTemp,
    this.dryFilament,
    this.dryDurationHours,
  });

  factory AmsUnit.fromJson(Map<String, dynamic> json) =>
      _$AmsUnitFromJson(json);

  @JsonKey(fromJson: toIntOrNull)
  final int? id;

  /// Whether this is AMS-HT module (high-temperature) — distinguished in
  /// humidity/temperature notifications. Server key `is_ams_ht`.
  final bool? isAmsHt;

  /// Humidity inside AMS in percent (if module measures).
  @JsonKey(fromJson: toIntOrNull)
  final int? humidity;

  /// Temperature inside AMS in °C (server sometimes sends as string).
  @JsonKey(fromJson: toDoubleOrNull)
  final double? temp;

  /// Filament slots. Server key is `tray`.
  @JsonKey(name: 'tray', fromJson: _toTrayListOrNull)
  final List<AmsTray>? trays;

  /// Minutes of drying remaining (`dry_time`); 0/null = not drying.
  @JsonKey(fromJson: toIntOrNull)
  final int? dryTime;

  /// Drying status (`dry_status`): 0=Off, 1=Checking, 2=Drying, 3=Cooling,
  /// 4=Stopping, 5=Error.
  @JsonKey(fromJson: toIntOrNull)
  final int? dryStatus;

  /// `dry_countdown_stalled` (server #2896): [dryTime] has not ticked for a
  /// while and no drying phase is reported — a start the firmware accepted and
  /// never ran, or a paused cycle. Such a timer never reaches 0 on its own.
  /// False on older servers, which cannot tell.
  @JsonKey(fromJson: toBoolOrFalse)
  final bool dryCountdownStalled;

  /// The AMS 3H's built-in dryer: the 0-based slots its drying zone holds, and
  /// that zone's own humidity and temperature, apart from the unit's
  /// [humidity]/[temp]. Empty and null on every other unit and on a server
  /// older than the field (`_dryer_fields`, `printer_manager.py`), so
  /// [hasDryer] is false there.
  ///
  /// A Printbuddy names the slots `dry_zone_slots` and sends no humidity or
  /// temperature of the zone ([_dryerSlotsOf]); a Bambuddy's key wins where both
  /// are there.
  @JsonKey(readValue: _dryerSlotsOf, fromJson: intListFromJson)
  final List<int> dryerSlots;

  @JsonKey(fromJson: toIntOrNull)
  final int? dryerHumidity;

  @JsonKey(fromJson: toDoubleOrNull)
  final double? dryerTemp;

  bool get hasDryer => dryerSlots.isNotEmpty;

  /// What the running cycle was started with, as Bambuddy sent it (the printer
  /// does not echo them): the target °C, the filament it named and the cycle's
  /// length in hours. Null when the cycle was started at the printer, before a
  /// server restart, or on a server older than the field (#3892).
  @JsonKey(fromJson: toIntOrNull)
  final int? dryTargetTemp;

  final String? dryFilament;

  @JsonKey(fromJson: toIntOrNull)
  final int? dryDurationHours;

  /// Bambu Studio's AMS type ([AmsType]); absent on a server older than the
  /// H3C, where [unitAmsType] tells the type from the id.
  @JsonKey(fromJson: toIntOrNull)
  final int? amsType;

  /// The H3C's nine-slot AMS 3H.
  bool get isAms3h => unitAmsType(id ?? -1, amsType) == AmsType.zmultiA;

  /// The P3C's seven-slot AMS 3P.
  bool get isAms3p => unitAmsType(id ?? -1, amsType) == AmsType.zmultiB;

  /// Whether the server takes Load and Unload for this unit's slots. Only the
  /// AMS 3P can say no: a server that sends no [AmsTray.inHotend] refuses its
  /// tray ids with a 400.
  bool get takesSlotCommands =>
      !isAms3p || (trays ?? const <AmsTray>[]).any((t) => t.inHotend != null);

  /// Whether any slot of a rack AMS has its filament in its hotend: what the
  /// web's Unload all waits for (`rackHasLoadedSlot`). A server without
  /// [AmsTray.inHotend] can only say it of the AMS 3H, through the state.
  bool get hasRackSlotInHotend =>
      isRackAms(unitAmsType(id ?? -1, amsType)) &&
      (trays ?? const <AmsTray>[]).any(
        (t) => t.inHotend ?? (isAms3h && t.state == ams3hTrayInHotend),
      );

  /// Wider than [isDrying]: the web lights the dryer through every phase from
  /// checking to stopping (`ams3hDryerActive`, `PrintersPage.tsx`), not only 2.
  /// Unlike the web's dryer box, a parked timer stays dark — the server flags
  /// it so no amber badge claims a cycle that is not running.
  bool get isDryerActive =>
      hasDryer &&
      ((!dryCountdownStalled && (dryTime ?? 0) > 0) ||
          const [1, 2, 3, 4].contains(dryStatus));

  /// What the server calls the unit (`name`, Printbuddy): `Snapmaker U1 Feeders`,
  /// `CFS T1`. A Bambuddy sends none, and the unit is then named the way the web
  /// names it ([nameAt]).
  final String? name;

  /// The name to show: the server's own where it gives one, else AMS-A, HT-A…
  /// [position] is the unit's place in the list, for a unit with no id.
  String nameAt(int position) {
    final given = name?.trim();
    return given != null && given.isNotEmpty
        ? given
        : amsUnitName(id ?? position, amsType: amsType);
  }

  /// Module type: 'n3f' (AMS 2 Pro), 'n3s' (AMS-HT), 'ams' (original AMS), …
  /// Only the drying-capable modules ('n3f'/'n3s') accept dry commands.
  final String? moduleType;

  /// Whether this AMS module can dry filament: an AMS 2 Pro, an AMS-HT or the
  /// AMS 3H (`isAms3hUnit` in the web's drying gate).
  bool get canDry => moduleType == 'n3f' || moduleType == 'n3s' || isAms3h;

  /// [slotOfTray] for the entry of [trays] at [position].
  int slotAt(int position) =>
      slotOfTray([for (final t in trays ?? const <AmsTray>[]) t.id], position);

  /// AMS-HT (high-temp) module — dries hotter (up to 85 °C vs 65 °C). The web
  /// opens the AMS 3H's drying with the AMS-HT's presets too.
  bool get isHtDryModule => moduleType == 'n3s' || isAms3h;

  /// Whether a drying cycle is currently running (time remaining or an active
  /// status phase).
  bool get isDrying => (dryTime ?? 0) > 0 || (dryStatus ?? 0) == 2;

  /// A drying timer is held but not running (`ams_drying.py::is_countdown_parked`).
  /// Still [isDrying], since the sheet has to offer Stop for it; only what the
  /// card claims about it changes.
  bool get isDryingParked => dryCountdownStalled && (dryTime ?? 0) > 0;

  @override
  List<Object?> get props => [
    id,
    name,
    isAmsHt,
    humidity,
    temp,
    dryTime,
    dryStatus,
    moduleType,
    dryCountdownStalled,
    dryerSlots,
    dryerHumidity,
    dryerTemp,
    amsType,
    dryTargetTemp,
    dryFilament,
    dryDurationHours,
    trays,
  ];
}

/// [AmsTray.emptyKind]: really empty, or holding a spool nobody named.
enum EmptySlotKind { empty, unconfigured }

/// Filament slot (AMS tray or external spool). Only fields needed for chips —
/// color, material, remaining amount; rest ignored.
@JsonSerializable(createToJson: false, fieldRename: FieldRename.snake)
class AmsTray with ValueEquality {
  const AmsTray({
    this.id,
    this.trayColor,
    this.trayType,
    this.traySubBrands,
    this.remain,
    this.trayInfoIdx,
    this.caliIdx,
    this.k,
    this.tagUid,
    this.trayUuid,
    this.state,
    this.exists,
    this.inHotend,
  });

  factory AmsTray.fromJson(Map<String, dynamic> json) =>
      _$AmsTrayFromJson(json);

  @JsonKey(fromJson: toIntOrNull)
  final int? id;

  /// Filament color as hex RRGGBBAA (e.g. "F55A74FF"); null/empty = none.
  final String? trayColor;

  /// Material type (e.g. "PLA", "PETG", "TPU"); null/empty = empty slot.
  final String? trayType;

  /// Brand variant (e.g. "PLA Basic") if server provides.
  final String? traySubBrands;

  /// Remaining amount in percent (0–100); -1 = unknown (no RFID tag).
  @JsonKey(fromJson: toIntOrNull)
  final int? remain;

  /// Bambu filament id the printer has bound to this slot (`GFL05`, or a user
  /// preset's own id). Identifies which preset the slot is configured with —
  /// [traySubBrands] is only its name, and two presets can share one.
  final String? trayInfoIdx;

  /// Calibration profile the slot is using; -1 or null = the printer's default
  /// K. Read when re-opening the slot configuration so the K profile already in
  /// force is the one preselected.
  @JsonKey(fromJson: toIntOrNull)
  final int? caliIdx;

  /// Pressure advance the slot prints with, as the server resolves it.
  @JsonKey(fromJson: toDoubleOrNull)
  final double? k;

  /// RFID identifiers of the physical spool in the slot. The server sends both
  /// as null when the firmware reports an unwritten tag (empty or all-zero
  /// string), so a non-null value here means a real, readable tag.
  final String? tagUid;
  final String? trayUuid;

  /// The firmware's tray state (9 empty, 10 present but not loaded, 11
  /// loaded), read only where [exists] is missing.
  @JsonKey(fromJson: toIntOrNull)
  final int? state;

  /// The firmware's presence bit (`tray_exist_bits`); null where the printer
  /// did not send it, and always on an external spool.
  final bool? exists;

  /// A rack AMS slot's filament is in its hotend (server #3737, null on any
  /// other unit and from an older server). The server decides it: the AMS 3H
  /// from [state], the AMS 3P from its hotends, as it reports the same state
  /// for every slot.
  final bool? inHotend;

  /// Why a slot with no material is blank: `amsHelpers.ts::getEmptySlotKind`.
  /// [EmptySlotKind.unconfigured] is a spool the printer sees but cannot name
  /// (no RFID, or swapped in mid-print, #2527); the presence bit decides, and
  /// states 9/10 only without it. Null for a slot that names its material.
  EmptySlotKind? get emptyKind {
    if (trayType?.trim().isNotEmpty ?? false) return null;
    if (exists != null) {
      return exists! ? EmptySlotKind.unconfigured : EmptySlotKind.empty;
    }
    return state == 9 || state == 10
        ? EmptySlotKind.empty
        : EmptySlotKind.unconfigured;
  }

  /// Empty slot: no material or fully transparent color (alpha 00).
  bool get isEmpty {
    final type = trayType?.trim();
    if (type == null || type.isEmpty) return true;
    final color = trayColor;
    return color != null && color.length == 8 && color.endsWith('00');
  }

  /// Material label for chip (brand variant, if sensible).
  String? get materialLabel {
    final sub = traySubBrands?.trim();
    if (sub != null && sub.isNotEmpty) return sub;
    final type = trayType?.trim();
    return (type == null || type.isEmpty) ? null : type;
  }

  @override
  List<Object?> get props => [
    id,
    trayColor,
    trayType,
    traySubBrands,
    remain,
    trayInfoIdx,
    caliIdx,
    k,
    tagUid,
    trayUuid,
    state,
    exists,
    inHotend,
  ];
}

/// One fitted nozzle, from the status response's `nozzles` (index 0 =
/// left/primary). Only the diameter is read: the AMS slot configuration has to
/// send it, and it is also the key the printer's calibration table is indexed
/// by.
@JsonSerializable(createToJson: false, fieldRename: FieldRename.snake)
class NozzleInfo with ValueEquality {
  const NozzleInfo({this.nozzleType, this.nozzleDiameter});

  factory NozzleInfo.fromJson(Map<String, dynamic> json) =>
      _$NozzleInfoFromJson(json);

  /// `stainless_steel` / `hardened_steel`.
  final String? nozzleType;

  /// As a string, e.g. `0.4` — the form both the server and the printer's own
  /// calibration table use, so it is never parsed into a number here.
  final String? nozzleDiameter;

  @override
  List<Object?> get props => [nozzleType, nozzleDiameter];
}

/// One tool of a multi-tool Klipper, from `tool_slots`
/// (`printbuddy/services/printer_providers/moonraker.py::_generic_moonraker_tool_slots`).
/// The sensors are tri-state: null is "this machine has no such sensor", which
/// is not the same as "no filament".
@JsonSerializable(createToJson: false, fieldRename: FieldRename.snake)
class ToolSlot with ValueEquality {
  const ToolSlot({
    this.id,
    this.extruder,
    this.nozzleDiameter,
    this.active,
    this.filamentPresent,
    this.docked,
    this.pathPresent,
  });

  factory ToolSlot.fromJson(Map<String, dynamic> json) =>
      _$ToolSlotFromJson(json);

  @JsonKey(fromJson: toIntOrNull)
  final int? id;

  /// The Klipper object (`extruder`, `extruder1`…).
  final String? extruder;

  /// As a string, like [NozzleInfo.nozzleDiameter].
  final String? nozzleDiameter;

  /// The tool on the carriage now.
  final bool? active;

  final bool? filamentPresent;
  final bool? docked;
  final bool? pathPresent;

  @override
  List<Object?> get props => [
    id,
    extruder,
    nozzleDiameter,
    active,
    filamentPresent,
    docked,
    pathPresent,
  ];
}

/// The toolhead in G-code coordinates, millimetres.
class ToolheadPosition with ValueEquality {
  const ToolheadPosition({required this.x, required this.y, required this.z});

  final double x;
  final double y;
  final double z;

  @override
  List<Object?> get props => [x, y, z];
}

/// The hotend a slot feeds: its 0-based rack position, and the nozzle there.
typedef RackHotend = ({int position, NozzleRackSlot? nozzle});

/// One position of the H2C's six-nozzle tool-changer rack, from `nozzle_rack`.
///
/// [id] is a **physical nozzle id**, not a position: the six rack docks report
/// 16–21 and the nozzle currently picked up onto the carriage reports 0. The
/// translation, and the recovery of the position the carriage emptied, live in
/// `core/printers/nozzle_rack.dart`.
///
/// What the nozzle reports about itself rides along: the diameter and flow type
/// a queue pick is checked against, the filament sitting there, and wear, print
/// time, status, temperature rating and serial number for the nozzle's own card.
@JsonSerializable(createToJson: false, fieldRename: FieldRename.snake)
class NozzleRackSlot with ValueEquality {
  const NozzleRackSlot({
    this.id,
    this.nozzleType,
    this.nozzleDiameter,
    this.filamentColor,
    this.filamentType,
    this.addrId,
    this.wear,
    this.printTimeS,
    this.stat,
    this.maxTemp,
    this.serialNumber,
  });

  factory NozzleRackSlot.fromJson(Map<String, dynamic> json) =>
      _$NozzleRackSlotFromJson(json);

  @JsonKey(fromJson: toIntOrNull)
  final int? id;

  /// The printer's own flow-type code — `HS…` standard, `HH…` high flow. The
  /// slicer states the same property as a name ("Standard", "High Flow"), which
  /// is why matching the two is a prefix test rather than a comparison.
  final String? nozzleType;

  /// As a string, e.g. `0.4` — the form the printer reports. The slicer pads
  /// it (`0.40`), so a comparison has to go through the numeric value.
  final String? nozzleDiameter;

  /// RGBA hex of the filament loaded on this nozzle, `00000000` when none.
  final String? filamentColor;

  /// Material loaded on this nozzle (`PLA`, `PETG`). An older server's
  /// WebSocket frame leaves it out.
  final String? filamentType;

  /// H3C only: every nozzle's home rack position (0-8), the docked ones and
  /// the one on the toolhead, which reports id 0 and is placed by this alone.
  /// Null on an H2C and an older server.
  @JsonKey(fromJson: toIntOrNull)
  final int? addrId;

  /// Wear in percent, as the nozzle reports it. Null when it does not.
  @JsonKey(fromJson: toIntOrNull)
  final int? wear;

  /// Seconds this nozzle has printed (`p_t`, server #1908, 1.3.1). H2C firmware
  /// only: null on other models, on older firmware and on a server that does not
  /// send it, and a null row is left out rather than shown as "0h".
  @JsonKey(fromJson: toIntOrNull)
  final int? printTimeS;

  /// The printer's own status code for the nozzle (mounted, docked).
  @JsonKey(fromJson: toIntOrNull)
  final int? stat;

  /// Temperature rating in °C; 0 and null both mean "not reported".
  @JsonKey(fromJson: toIntOrNull)
  final int? maxTemp;

  /// Empty or null when the nozzle does not report one.
  final String? serialNumber;

  /// Whether the position holds a nozzle at all. A dock the operator left
  /// empty still arrives, with its properties blank.
  bool get isEmpty =>
      (nozzleDiameter?.trim().isEmpty ?? true) &&
      (nozzleType?.trim().isEmpty ?? true);

  @override
  List<Object?> get props => [
    id,
    nozzleType,
    nozzleDiameter,
    filamentColor,
    filamentType,
    addrId,
    wear,
    printTimeS,
    stat,
    maxTemp,
    serialNumber,
  ];
}

/// The Filament Track Switch (FTS), from the status response's `fila_switch`.
///
/// The accessory sits between the AMS units and the hotends: with one fitted an
/// AMS is no longer wired to a nozzle but plumbed into one of the switch's two
/// inlets, from where either hotend is reachable. That is why it matters here —
/// the firmware then has nothing to derive a load's target from and drops a
/// command that does not name one, so `PrinterCommandsRepository.amsLoad` has to
/// send the hotend and the user has to be asked which.
///
/// Only the two questions the app asks are read. The switch's own routing table
/// (`in`/`out`/`stat`/`info`) is the server's business.
@JsonSerializable(createToJson: false, fieldRename: FieldRename.snake)
class FilaSwitch with ValueEquality {
  const FilaSwitch({this.installed = false, this.ready = false});

  factory FilaSwitch.fromJson(Map<String, dynamic> json) =>
      _$FilaSwitchFromJson(json);

  /// Whether the accessory is fitted at all.
  @JsonKey(fromJson: toBoolOrFalse)
  final bool installed;

  /// Whether every AMS has been bound to one of the switch's two inlets on the
  /// printer's own "Manual AMS Setup" screen. Until that is done the switch can
  /// route nothing, and a load command is dropped whatever hotend it names —
  /// Bambu Studio refuses one up front rather than send it, and so does the app.
  ///
  /// Absent on a server that reports `fila_switch` but predates the field: read
  /// as false, which blocks the load with an explanation rather than sending a
  /// command that would silently do nothing.
  @JsonKey(fromJson: toBoolOrFalse)
  final bool ready;

  @override
  List<Object?> get props => [installed, ready];
}

/// Which AMS slot one hotend is currently fed from, from `extruder_slots`.
///
/// Ids are **local** — [amsId] is the unit, [slotId] the slot within it — so
/// they compare against a slot's own coordinates, not against the global tray
/// number the load command takes.
@JsonSerializable(createToJson: false, fieldRename: FieldRename.snake)
class ExtruderSlot with ValueEquality {
  const ExtruderSlot({this.amsId, this.slotId, this.hasFilament = false});

  factory ExtruderSlot.fromJson(Map<String, dynamic> json) =>
      _$ExtruderSlotFromJson(json);

  /// Null when this hotend is fed from nothing.
  @JsonKey(fromJson: toIntOrNull)
  final int? amsId;

  @JsonKey(fromJson: toIntOrNull)
  final int? slotId;

  @JsonKey(fromJson: toBoolOrFalse)
  final bool hasFilament;

  /// Whether this hotend is fed from the given slot.
  bool holds({required int amsId, required int slotId}) =>
      this.amsId == amsId && this.slotId == slotId;

  @override
  List<Object?> get props => [amsId, slotId, hasFilament];
}

/// Single printer HMS error from `hms_errors`. Server reports in two shapes per
/// version: `{code, attr, module, severity}` or `{code, message}` — so all
/// nullable, and `code` normalized to string (can be hex-string or number).
@JsonSerializable(createToJson: false, fieldRename: FieldRename.snake)
class HmsError with ValueEquality {
  const HmsError({
    this.code,
    this.message,
    this.severity,
    this.attr,
    this.module,
    this.actions = const [],
    this.jobId,
    this.fullCode,
    this.description,
  });

  factory HmsError.fromJson(Map<String, dynamic> json) =>
      _$HmsErrorFromJson(json);

  @JsonKey(fromJson: _toCodeStringOrNull)
  final String? code;

  final String? message;

  @JsonKey(fromJson: toIntOrNull)
  final int? severity;

  /// HMS attribute (upper 32 bits of full code). From Bambu firmware.
  @JsonKey(fromJson: toIntOrNull)
  final int? attr;

  /// Module/subsystem number, Bambu's `(attr >> 24) & 0xFF` (e.g. 5=mainboard,
  /// 7=AMS). Reported, never rendered: the code's own description is the only
  /// thing the UI shows (see `hmsIsDisplayable`).
  @JsonKey(fromJson: toIntOrNull)
  final int? module;

  /// Remediation actions the firmware offers for this fault, as `HMSAction`
  /// keys (`RESUME_PRINTING`, `IGNORE_RESUME`, …). The server resolves them from
  /// Bambu's catalog against the printer model, so the app renders what arrives
  /// instead of guessing. Empty on servers older than 0.2.4.8 and for faults
  /// Bambu lists no action for.
  @JsonKey(fromJson: _toStringListOrEmpty)
  final List<String> actions;

  /// `subtask_id` snapshotted onto the fault when it was parsed. Echoed back
  /// with the action so the firmware matches it to the right job.
  @JsonKey(fromJson: toStringOrNull)
  final String? jobId;

  /// The identifier the firmware matches HMS commands against, 8 hex chars for
  /// a `print_error` fault and 16 for an `hms[]` one, sent verbatim as
  /// `HmsActionBody.print_error`. Never rebuild it from [attr]/[code]: for the
  /// `print_error` path `attr` holds the whole 32-bit value, so the 16-char
  /// [ecode] this class composes would be a code the printer does not know, and
  /// the firmware drops such a command without a word.
  ///
  /// Null when the fault carries no identifier — the signal that no action can
  /// be offered for it. Two different servers arrive at that: one too old to
  /// send the field at all, and a current one whose `HMSError.full_code`
  /// defaults to `""`, which the parser folds into null so a blank never
  /// reaches the route (its regex demands 8 or 16 hex digits and answers 422).
  @JsonKey(fromJson: toStringOrNull)
  final String? fullCode;

  /// The sentence the server's own fault catalog holds for this code (server
  /// 1.2.5.4+, `#2926`). Null on older servers and on any code its table does
  /// not cover, which is most of the `hms[]` channel. English only — the server
  /// ships one language — so it is read as the fallback behind this app's own
  /// localized catalog, never before it (`HmsCatalog.describe`).
  @JsonKey(fromJson: toStringOrNull)
  final String? description;

  @override
  List<Object?> get props => [
    code,
    message,
    severity,
    attr,
    module,
    actions,
    jobId,
    fullCode,
    description,
  ];

  /// Numeric value of `code` (firmware sends hex-string "0x20070" or number);
  /// null if `code` already in canonical form with separators.
  int? get _codeInt {
    final c = code?.trim();
    if (c == null || c.isEmpty) return null;
    if (c.contains('_') || c.contains('-')) return null;
    final hex = c.toLowerCase().startsWith('0x') ? c.substring(2) : c;
    return int.tryParse(hex, radix: 16);
  }

  /// The HMS level — 1 error (task stopped), 2 warning (task paused),
  /// 3 notification, 4 info, BambuStudio's `HMSMessageLevel`. Computed here
  /// rather than read from [severity], which servers before #2728 filled with
  /// the part byte of `attr`; `code` carries the level on every server version.
  ///
  /// An `hms[]` fault keeps it in `code`'s high half. A `print_error` one has a
  /// 16-bit code whose first hex digit stands for it (`0x4xxx` stops, `0x8xxx`
  /// pauses, `0xCxxx` prompts — `hms_errors.py::alert_level_from_print_error`).
  /// null when the code is not numeric or its level is Bambu's "invalid" 0.
  int? get level {
    final c = _codeInt;
    if (c == null) return null;
    final l = isHmsChannel
        ? (c >> 16) & 0xFFFF
        : const {0x4: 1, 0x8: 2, 0xC: 3}[(c >> 12) & 0xF] ?? 0;
    return l >= 1 && l <= 4 ? l : null;
  }

  /// Whether this came over the `hms[]` channel rather than `print_error`. A
  /// server too old to send [fullCode] still tells them apart by `code`: only
  /// an `hms[]` code has a level in its high half.
  bool get isHmsChannel {
    final full = fullCode;
    if (full != null) return full.length == 16;
    return (_codeInt ?? 0) > 0xFFFF;
  }

  /// Full 16-hex HMS code (`attr`+`code`) used by Bambu catalog, e.g.
  /// `0500060000020070`. null if missing `attr` or `code` not numeric.
  String? get ecode {
    final a = attr;
    final c = _codeInt;
    if (a == null || c == null) return null;
    return (a.toRadixString(16).padLeft(8, '0') +
            c.toRadixString(16).padLeft(8, '0'))
        .toUpperCase();
  }

  /// Bambu's short form `MMMM_EEEE` — module from `attr`'s high half, error
  /// from `code`'s low half. The key the print-error catalog is written in, and
  /// the fallback the server itself uses to look a fault up
  /// (`bambu_mqtt.py::_update_state`). null when `code` is not numeric.
  String? get shortCode {
    final a = attr;
    final c = _codeInt;
    if (a == null || c == null) return null;
    // An `hms[]` fault keeps the module in attr's high half; a `print_error`
    // one stores the whole 32-bit value there, and its low half is the module
    // — hence the fallback, which mirrors the server's own getShortCode.
    final module = (a >> 16) & 0xFFFF != 0
        ? (a >> 16) & 0xFFFF
        : ((a >> 8) & 0xFF) << 8 | (a & 0xFF);
    return '${module.toRadixString(16).padLeft(4, '0')}_'
            '${(c & 0xFFFF).toRadixString(16).padLeft(4, '0')}'
        .toUpperCase();
  }

  /// Readable canonical code with dashes: `0500-0600-0002-0070` for an `hms[]`
  /// fault, `0300-8004` for a `print_error` one — the form its own screen shows
  /// it in. Falls back to raw `code` (after separator normalization) when
  /// neither can be composed.
  String get displayCode {
    final full = fullCode;
    if (full != null && full.length == 8) {
      return '${full.substring(0, 4)}-${full.substring(4)}'.toUpperCase();
    }
    final e = ecode;
    if (e != null && e.length == 16) {
      return '${e.substring(0, 4)}-${e.substring(4, 8)}'
          '-${e.substring(8, 12)}-${e.substring(12, 16)}';
    }
    final c = code?.trim();
    if (c == null || c.isEmpty) return '?';
    return c.replaceAll('_', '-').replaceAll(' ', '-').toUpperCase();
  }
}

/// HMS code arrives as string (`"0x20070"`, `"0500_0100"`) or number — convert
/// to string for dedup in sets. A number becomes `0x…`: [HmsError] reads a bare
/// digit string as hex, so `65546` spelled in decimal would read as 0x65546.
String? _toCodeStringOrNull(dynamic value) => switch (value) {
  String s when s.trim().isNotEmpty => s.trim(),
  num n when n >= 0 && n == n.truncate() => '0x${n.toInt().toRadixString(16)}',
  _ => null,
};

/// Action keys — non-string elements dropped rather than crashing the frame.
///
/// Private on purpose, next to `json_utils`'s [toStringList]: this one trims and
/// drops what is left blank, because an empty action key would be echoed back to
/// the firmware as a command. Unifying the two would change what one of them
/// parses.
List<String> _toStringListOrEmpty(dynamic value) {
  if (value is! List) return const [];
  return [
    for (final e in value)
      if (e is String && e.trim().isNotEmpty) e.trim(),
  ];
}

/// The status is merged frame by frame, so every list here is read through
/// [parseJsonListOrNull]: a frame that does not carry the block has to answer
/// null (inherit what is known) rather than an empty list (the hardware is
/// gone). Each one is still a named function because `@JsonKey(fromJson:)`
/// takes a tear-off, not a closure.
List<HmsError>? _toHmsListOrNull(dynamic value) =>
    parseJsonListOrNull(value, HmsError.fromJson);

Map<String, double>? _toTemperaturesOrNull(dynamic value) {
  if (value is! Map) return null;
  final out = <String, double>{};
  for (final entry in value.entries) {
    final key = entry.key.toString();
    // The server mixes non-temperature metadata into this map (e.g.
    // `chamber_target_set_time`, a unix timestamp). Such keys parse as a
    // double and would render as a bogus sensor tile — drop time fields.
    // Real sensor keys (nozzle/bed/chamber + `_target`) never end in `_time`.
    if (key.endsWith('_time')) continue;
    final v = toDoubleOrNull(entry.value);
    if (v != null) out[key] = v;
  }
  return out;
}

/// Map `AMS ID → extruder` with string keys (`{"0":1}`) → `{0:1}`.
Map<int, int>? _toExtruderMapOrNull(dynamic value) =>
    parseJsonMapByIdOrNull(value, toIntOrNull);

/// `{ams_id: "A"|"B"}` — the inlet as the server spells it. [extruderForInlet]
/// is what decides whether a value means anything, so an unknown letter travels
/// rather than being dropped here.
Map<int, String>? _toInletMapOrNull(dynamic value) =>
    parseJsonMapByIdOrNull(value, toStringOrNull);

List<AmsUnit>? _toAmsListOrNull(dynamic value) =>
    parseJsonListOrNull(value, AmsUnit.fromJson);

/// Filament slots — AMS trays and external spools share one shape.
List<AmsTray>? _toTrayListOrNull(dynamic value) =>
    parseJsonListOrNull(value, AmsTray.fromJson);

List<ToolSlot>? _toToolSlotsOrNull(dynamic value) {
  final slots = parseJsonListOrNull(value, ToolSlot.fromJson);
  return (slots == null || slots.isEmpty) ? null : slots;
}

/// `{x, y, z}`, all three or nothing: a position with an axis missing is not one.
ToolheadPosition? _toPositionOrNull(dynamic value) {
  if (value is! Map) return null;
  final x = toDoubleOrNull(value['x']);
  final y = toDoubleOrNull(value['y']);
  final z = toDoubleOrNull(value['z']);
  return x == null || y == null || z == null
      ? null
      : ToolheadPosition(x: x, y: y, z: z);
}

Map<String, dynamic>? _toDetailsOrNull(dynamic value) =>
    value is Map ? value.cast<String, dynamic>() : null;

List<NozzleInfo>? _toNozzleListOrNull(dynamic value) =>
    parseJsonListOrNull(value, NozzleInfo.fromJson);

/// The rack, with an empty list read as "no rack" rather than as news.
///
/// Every other list here keeps that distinction (an empty `ams` means the unit
/// was unplugged), but the WebSocket frame carries `nozzle_rack: []` for every
/// printer, rack or not — so honouring the empty list would let one frame blank
/// the rack a REST poll had just reported. A rack is fitted hardware: it does
/// not become empty, it is either there or the model has none.
List<NozzleRackSlot>? _toNozzleRackListOrNull(dynamic value) {
  final slots = parseJsonListOrNull(value, NozzleRackSlot.fromJson);
  return (slots == null || slots.isEmpty) ? null : slots;
}

/// Booleans the server may omit on an older version of a block it already
/// sends. Absent reads as false everywhere it is used here, and false is the
/// cautious answer in each case: no switch fitted, not set up, nothing loaded.
FilaSwitch? _toFilaSwitchOrNull(dynamic value) =>
    parseJsonObjectOrNull(value, FilaSwitch.fromJson);

/// Map `extruder id → slot` with string keys (`{"0": {...}}`) → `{0: ...}`.
Map<int, ExtruderSlot>? _toExtruderSlotMapOrNull(dynamic value) =>
    parseJsonMapByIdOrNull(
      value,
      (e) => parseJsonObjectOrNull(e, ExtruderSlot.fromJson),
    );

/// `[[tray, layer], …]`; a malformed entry is dropped, not the whole log.
List<(int, int)>? _trayChangeLogOrNull(Object? json) => json is List
    ? [
        for (final e in json)
          if (e is List &&
              e.length >= 2 &&
              toIntOrNull(e[0]) != null &&
              toIntOrNull(e[1]) != null)
            (toIntOrNull(e[0])!, toIntOrNull(e[1])!),
      ]
    : null;

Object? _dryerSlotsOf(Map<dynamic, dynamic> json, String _) =>
    json['dryer_slots'] ?? json['dry_zone_slots'];
