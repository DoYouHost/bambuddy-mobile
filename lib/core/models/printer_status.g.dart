// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'printer_status.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

PrinterStatus _$PrinterStatusFromJson(Map<String, dynamic> json) =>
    PrinterStatus(
      id: (json['id'] as num).toInt(),
      name: json['name'] as String?,
      connected: json['connected'] as bool?,
      state: json['state'] as String?,
      currentPrint: json['current_print'] as String?,
      gcodeFile: json['gcode_file'] as String?,
      progress: toDoubleOrNull(json['progress']),
      remainingTime: toIntOrNull(json['remaining_time']),
      layerNum: toIntOrNull(json['layer_num']),
      totalLayers: toIntOrNull(json['total_layers']),
      temperatures: _toTemperaturesOrNull(json['temperatures']),
      coverUrl: json['cover_url'] as String?,
      stgCur: toIntOrNull(json['stg_cur']),
      stgCurName: json['stg_cur_name'] as String?,
      coolingFanSpeed: toIntOrNull(json['cooling_fan_speed']),
      bigFan1Speed: toIntOrNull(json['big_fan1_speed']),
      bigFan2Speed: toIntOrNull(json['big_fan2_speed']),
      leftAuxFanSpeed: toIntOrNull(json['left_aux_fan_speed']),
      exhaustFanPresent: json['exhaust_fan_present'] as bool?,
      heatbreakFanSpeed: toIntOrNull(json['heatbreak_fan_speed']),
      speedLevel: toIntOrNull(json['speed_level']),
      chamberLight: json['chamber_light'] as bool?,
      airductMode: toIntOrNull(json['airduct_mode']),
      ams: _toAmsListOrNull(json['ams']),
      vtTray: _toTrayListOrNull(json['vt_tray']),
      trayNow: toIntOrNull(json['tray_now']),
      activeExtruder: toIntOrNull(json['active_extruder']),
      amsExtruderMap: _toExtruderMapOrNull(json['ams_extruder_map']),
      amsSwitchInlet: _toInletMapOrNull(json['ams_switch_inlet']),
      model: toStringOrNull(json['model']),
      wifiSignal: toIntOrNull(json['wifi_signal']),
      doorOpen: json['door_open'] as bool?,
      awaitingPlateClear: json['awaiting_plate_clear'] as bool?,
      hmsErrors: _toHmsListOrNull(json['hms_errors']),
      supportsDrying: json['supports_drying'] as bool?,
      supportsChamberHeater: json['supports_chamber_heater'] as bool?,
      nozzles: _toNozzleListOrNull(json['nozzles']),
      nozzleRack: _toNozzleRackListOrNull(json['nozzle_rack']),
      filaSwitch: _toFilaSwitchOrNull(json['fila_switch']),
      amsFilamentBackup: json['ams_filament_backup'] as bool?,
      trayChangeLog: _trayChangeLogOrNull(json['tray_change_log']),
      extruderSlots: _toExtruderSlotMapOrNull(json['extruder_slots']),
      nextPause: nextPauseFromJson(json['next_pause']),
      queuePreheat: queuePreheatFromJson(json['queue_preheat']),
      pandaBreath: pandaBreathFromJson(json['panda_breath']),
      airPurifier: airPurifierFromJson(json['air_purifier']),
      cameras: LiveviewCamera.listFromWire(json['cameras']),
      activeCamera: LiveviewCamera.fromWire(json['active_camera']),
      toolSlots: _toToolSlotsOrNull(json['tool_slots']),
      position: _toPositionOrNull(json['position']),
      zOffset: toDoubleOrNull(json['z_offset']),
      connectionDetails: _toDetailsOrNull(json['connection_details']),
      chamberHeaterSupported: json['chamber_heater_supported'] as bool?,
      chamberLightSupported: json['chamber_light_supported'] as bool?,
      chamberTempMax: toDoubleOrNull(json['chamber_temp_max']),
    );

AmsUnit _$AmsUnitFromJson(Map<String, dynamic> json) => AmsUnit(
  id: toIntOrNull(json['id']),
  humidity: toIntOrNull(json['humidity']),
  temp: toDoubleOrNull(json['temp']),
  trays: _toTrayListOrNull(json['tray']),
  isAmsHt: json['is_ams_ht'] as bool?,
  dryTime: toIntOrNull(json['dry_time']),
  dryStatus: toIntOrNull(json['dry_status']),
  moduleType: json['module_type'] as String?,
  name: json['name'] as String?,
  dryCountdownStalled: json['dry_countdown_stalled'] == null
      ? false
      : toBoolOrFalse(json['dry_countdown_stalled']),
  dryerSlots: _dryerSlotsOf(json, 'dryer_slots') == null
      ? const []
      : intListFromJson(_dryerSlotsOf(json, 'dryer_slots')),
  dryerHumidity: toIntOrNull(json['dryer_humidity']),
  dryerTemp: toDoubleOrNull(json['dryer_temp']),
  amsType: toIntOrNull(json['ams_type']),
  dryTargetTemp: toIntOrNull(json['dry_target_temp']),
  dryFilament: json['dry_filament'] as String?,
  dryDurationHours: toIntOrNull(json['dry_duration_hours']),
);

AmsTray _$AmsTrayFromJson(Map<String, dynamic> json) => AmsTray(
  id: toIntOrNull(json['id']),
  trayColor: json['tray_color'] as String?,
  trayType: json['tray_type'] as String?,
  traySubBrands: json['tray_sub_brands'] as String?,
  remain: toIntOrNull(json['remain']),
  trayInfoIdx: json['tray_info_idx'] as String?,
  caliIdx: toIntOrNull(json['cali_idx']),
  k: toDoubleOrNull(json['k']),
  tagUid: json['tag_uid'] as String?,
  trayUuid: json['tray_uuid'] as String?,
  state: toIntOrNull(json['state']),
  exists: json['exists'] as bool?,
  inHotend: json['in_hotend'] as bool?,
);

NozzleInfo _$NozzleInfoFromJson(Map<String, dynamic> json) => NozzleInfo(
  nozzleType: json['nozzle_type'] as String?,
  nozzleDiameter: json['nozzle_diameter'] as String?,
);

ToolSlot _$ToolSlotFromJson(Map<String, dynamic> json) => ToolSlot(
  id: toIntOrNull(json['id']),
  extruder: json['extruder'] as String?,
  nozzleDiameter: json['nozzle_diameter'] as String?,
  active: json['active'] as bool?,
  filamentPresent: json['filament_present'] as bool?,
  docked: json['docked'] as bool?,
  pathPresent: json['path_present'] as bool?,
);

NozzleRackSlot _$NozzleRackSlotFromJson(Map<String, dynamic> json) =>
    NozzleRackSlot(
      id: toIntOrNull(json['id']),
      nozzleType: json['nozzle_type'] as String?,
      nozzleDiameter: json['nozzle_diameter'] as String?,
      filamentColor: json['filament_color'] as String?,
      filamentType: json['filament_type'] as String?,
      addrId: toIntOrNull(json['addr_id']),
      wear: toIntOrNull(json['wear']),
      printTimeS: toIntOrNull(json['print_time_s']),
      stat: toIntOrNull(json['stat']),
      maxTemp: toIntOrNull(json['max_temp']),
      serialNumber: json['serial_number'] as String?,
    );

FilaSwitch _$FilaSwitchFromJson(Map<String, dynamic> json) => FilaSwitch(
  installed: json['installed'] == null
      ? false
      : toBoolOrFalse(json['installed']),
  ready: json['ready'] == null ? false : toBoolOrFalse(json['ready']),
);

ExtruderSlot _$ExtruderSlotFromJson(Map<String, dynamic> json) => ExtruderSlot(
  amsId: toIntOrNull(json['ams_id']),
  slotId: toIntOrNull(json['slot_id']),
  hasFilament: json['has_filament'] == null
      ? false
      : toBoolOrFalse(json['has_filament']),
);

HmsError _$HmsErrorFromJson(Map<String, dynamic> json) => HmsError(
  code: _toCodeStringOrNull(json['code']),
  message: json['message'] as String?,
  severity: toIntOrNull(json['severity']),
  attr: toIntOrNull(json['attr']),
  module: toIntOrNull(json['module']),
  actions: json['actions'] == null
      ? const []
      : _toStringListOrEmpty(json['actions']),
  jobId: toStringOrNull(json['job_id']),
  fullCode: toStringOrNull(json['full_code']),
  description: toStringOrNull(json['description']),
);
