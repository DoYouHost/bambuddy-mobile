/// All bambuddy API endpoints in one place.
///
/// Contract: bambuddy v0.2.4.9 … v1.2.5.1 (`/api/v1`) — every path below was
/// diffed across that range and none of them moved. When updating the server,
/// compare with `/openapi.json` before changing anything here.
///
/// [usersSlim] is the one exception: it is gated from 1.2.5.7 and an older server
/// may refuse the path. Callers probe rather than check a version
/// number — see [StatsRepository].
abstract final class Endpoints {
  static const apiPrefix = '/api/v1';

  /// FastAPI's schema document — outside [apiPrefix], so the auth middleware
  /// never sees it (`main.py::auth_middleware`). Read only to tell which bed-jog
  /// sign a `1.2.6b1` server expects; ~1 MB, so nowhere else.
  static const openApi = '/openapi.json';

  static const authStatus = '$apiPrefix/auth/status';
  static const authLogin = '$apiPrefix/auth/login';

  /// The signed-in identity — `UserResponse` (role, `is_admin`, permissions,
  /// groups), the same object `POST /auth/login` embeds as `user`
  /// (`backend/app/api/routes/auth.py::login`). Without credentials it is a 401
  /// — a server with auth switched off has no identity to give.
  ///
  /// An `X-API-Key` session is answered differently by the two server
  /// generations, and both are still supported here:
  ///  - **≤ 1.2.5.2** — a synthetic admin: `id: 0`, `role: "admin"`,
  /// `is_admin: true`, every permission in the enum. None of it was true; a key
  /// is refused every administrative route whatever it claims.
  ///  - **1.2.5.3+** — the key owner's real `id` and `username`, `is_admin`
  /// always `false`, and a `permissions` list pinned to exactly what the route
  /// gate admits (`backend/app/api/routes/auth.py::_api_key_to_user_response`).
  /// `email` and `groups` are withheld on purpose. A key predating per-user
  /// ownership keeps `id: 0` and the `api-key:` username, but no longer claims
  /// admin.
  ///
  /// So `permissions` is the field to branch on, never `is_admin` or `role`.
  static const authMe = '$apiPrefix/auth/me';

  /// Second step of a login that answered `requires_2fa`: exchanges the
  /// pre-auth token plus a code (TOTP / e-mail OTP / backup) for the real JWT.
  static const authTwoFactorVerify = '$apiPrefix/auth/2fa/verify';

  /// Mails a 6-digit code to the user and answers with a **fresh** pre-auth
  /// token — the one sent in is consumed.
  static const authTwoFactorEmailSend = '$apiPrefix/auth/2fa/email/send';

  /// Server version (`{version, repo}`). **Unauthenticated** server-side, so it
  /// answers before login too. Read once per session to gate wire-format
  /// differences between server generations and to stamp the diagnostic log
  /// header — see `ServerVersionService`.
  static const updatesVersion = '$apiPrefix/updates/version';

  /// Mint a short-lived WebSocket token (valid ~60 min). Required as `?token=`
  /// on the `/ws` handshake (GHSA-r2qv follow-up) — the upgrade can't carry
  /// `Authorization`/`X-API-Key` headers, so the server validates this token
  /// before accepting the connection.
  static const wsToken = '$apiPrefix/auth/ws-token';

  /// Mint a short-lived media token (valid ~60 min). Required as `?token=` on
  /// every image/video route the app loads outside Dio — thumbnails, covers,
  /// plate renders, photos, timelapses — since server 1.2.5.5 (#3025) took
  /// those off the camera stream token. **Refused on older servers** (405 from
  /// the SPA catch-all, not 404), which still want [cameraStreamToken] there;
  /// `MediaAuthService` picks between the two.
  static const mediaToken = '$apiPrefix/auth/media-token';

  // Trailing slash required: server (FastAPI) has route at `/printers/`,
  // and `/printers` (without slash) returns 404 for authenticated requests.
  static const printers = '$apiPrefix/printers/';

  /// The built-in inventory per type, colour and variant (server #3590). Takes
  /// `queue:create` and `inventory:read`; empty on a Spoolman install.
  static const printersInventoryFilaments =
      '$apiPrefix/printers/inventory-filaments';

  /// Filaments currently loaded on active printers of a model (query `model`,
  /// optional `location`) — options for model-based filament overrides.
  static const printersAvailableFilaments =
      '$apiPrefix/printers/available-filaments';

  /// `PATCH` edits the printer — `printers:update`, refused to every API key.
  static String printer(int printerId) => '$apiPrefix/printers/$printerId';
  static String printerStatus(int printerId) =>
      '$apiPrefix/printers/$printerId/status';

  /// WLED behind a printer (server #1528), all `POST` with the URL in the body
  /// so a URL not yet saved can be tried: `presets` lists WLED's own presets,
  /// `test-connection` reads its name and version, `test-preset` switches one
  /// on. None changes what is stored; a WLED that does not answer is a 502.
  static String printerWledPresets(int printerId) =>
      '$apiPrefix/printers/$printerId/wled/presets';
  static String printerWledTestConnection(int printerId) =>
      '$apiPrefix/printers/$printerId/wled/test-connection';
  static String printerWledTestPreset(int printerId) =>
      '$apiPrefix/printers/$printerId/wled/test-preset';

  /// `GET` → `{inventory_remain_g: {"254": grams, …}, slot_materials:
  /// [...]}`: grams left on the spool bound to each loaded slot, which the
  /// web's mapping sorts by when "prefer lowest remaining" is on
  /// (`routes/printers.py::get_inventory_remain`). Newer than most servers in
  /// the field — a 404 is the same as nothing bound.
  static String printerInventoryRemain(int printerId) =>
      '$apiPrefix/printers/$printerId/inventory-remain';

  /// Pre-save connection diagnostic for the Add-Printer flow (`POST`, body
  /// `{ip_address, serial_number?, access_code?}`). Returns
  /// `PrinterDiagnosticResult` (`{overall, checks:[{id,status,params}]}`).
  /// Requires the `PRINTERS_CREATE` permission.
  static const printersDiagnostic = '$apiPrefix/printers/diagnostic';

  // --- Discovery (SSDP + subnet scan) ---
  // Requires the `DISCOVERY_SCAN` permission (missing → 403).

  /// Environment info (`GET`): `{is_docker, ssdp_running, scan_running,
  /// subnets:[cidr]}` — drives the subnet picker in the Add-Printer flow.
  static const discoveryInfo = '$apiPrefix/discovery/info';

  /// Start a subnet scan (`POST`, body `{subnet, timeout}`) →
  /// `SubnetScanStatus` `{running, scanned, total}`. Runs in the background;
  /// poll [discoveryScanStatus].
  static const discoveryScan = '$apiPrefix/discovery/scan';

  /// Current subnet-scan progress (`GET`) → `{running, scanned, total}`.
  static const discoveryScanStatus = '$apiPrefix/discovery/scan/status';

  /// Printers found so far (`GET`, from both SSDP + subnet scan) →
  /// `[{serial, name, ip_address, model, discovered_at}]`.
  static const discoveryPrinters = '$apiPrefix/discovery/printers';

  /// A Printbuddy's subnet scan for Klipper machines (Moonraker): the same three
  /// routes and shapes as [discoveryScan], [discoveryScanStatus] and
  /// [discoveryPrinters], each result also carrying `api_url`.
  static const discoveryMoonrakerScan = '$apiPrefix/discovery/moonraker/scan';
  static const discoveryMoonrakerScanStatus =
      '$apiPrefix/discovery/moonraker/scan/status';
  static const discoveryMoonrakerPrinters =
      '$apiPrefix/discovery/moonraker/printers';

  /// The same for OctoPrint.
  static const discoveryOctoprintScan = '$apiPrefix/discovery/octoprint/scan';
  static const discoveryOctoprintScanStatus =
      '$apiPrefix/discovery/octoprint/scan/status';
  static const discoveryOctoprintPrinters =
      '$apiPrefix/discovery/octoprint/printers';

  /// Start SSDP multicast discovery (`POST`, query `duration` seconds). Used on
  /// native installs; poll [discoveryPrinters] and stop with [discoveryStop].
  static const discoveryStart = '$apiPrefix/discovery/start';

  /// Stop SSDP discovery (`POST`).
  static const discoveryStop = '$apiPrefix/discovery/stop';

  /// AMS sensor history (temperature + humidity) for one AMS unit.
  /// Query `?hours=1..168`. Reference: bambuddy `ams_history.py`.
  static String amsHistory(int printerId, int amsId) =>
      '$apiPrefix/ams-history/$printerId/$amsId';

  /// Heater history (nozzle / bed / chamber) for one printer. Query
  /// `?hours=1..168` and `?kinds=` (comma-separated `nozzle,nozzle_2,bed,
  /// chamber`; all of them when omitted). Reference: bambuddy
  /// `printer_sensor_history.py`.
  static String printerSensorHistory(int printerId) =>
      '$apiPrefix/printer-sensor-history/$printerId';

  /// Mint camera stream token (valid ~60 min). Required as `?token=` on the
  /// camera stream and snapshot routes, and — on servers older than 1.2.5.5 —
  /// on every other `?token=` image route too; see [mediaToken]. Minting it
  /// costs `camera:view`, which is why #3025 split the rest off.
  static const cameraStreamToken = '$apiPrefix/printers/camera/stream-token';

  /// MJPEG camera stream (`multipart/x-mixed-replace; boundary=frame`).
  /// Authorization via `?token=` (minted at [cameraStreamToken]).
  static String cameraStream(int printerId) =>
      '$apiPrefix/printers/$printerId/camera/stream';

  /// One JPEG from the camera, authorised like [cameraStream]. The server's own
  /// camera wall polls it per tile every 8 s (`camera.py`, `camera_snapshot`).
  static String cameraSnapshot(int printerId) =>
      '$apiPrefix/printers/$printerId/camera/snapshot';

  /// `{allowed}`: whether the camera may be opened now (#3854). Asked only for
  /// an account on `camera:view_own`, so only of a server that has the route.
  static String cameraAccess(int printerId) =>
      '$apiPrefix/printers/$printerId/camera/access';

  /// Compares the plate with the saved pictures of it empty. The server takes a
  /// frame from the camera first, which can last 10 s.
  static String plateCheck(int printerId) =>
      '$apiPrefix/printers/$printerId/camera/check-plate';

  /// Saves the camera's current frame as a picture of the empty plate.
  static String plateCalibrate(int printerId) =>
      '$apiPrefix/printers/$printerId/camera/plate-detection/calibrate';

  static String plateReferences(int printerId) =>
      '$apiPrefix/printers/$printerId/camera/plate-detection/references';

  static String plateReference(int printerId, int index) =>
      '${plateReferences(printerId)}/$index';

  /// Authorised like [cameraStream], not like the media routes.
  static String plateReferenceThumbnail(int printerId, int index) =>
      '${plateReference(printerId, index)}/thumbnail';

  // --- Printer storage / file manager ---
  // Browse the printer's own storage (SD/eMMC) over the server's FTP bridge.
  // All require the `PRINTERS_FILES` permission. `path` is a query parameter.

  /// List entries at `?path=` (default `/`). Response: `{path, files:[...]}`.
  static String printerFiles(int printerId) =>
      '$apiPrefix/printers/$printerId/files';

  /// Download a single file (`?path=`) as a binary stream with
  /// `Content-Disposition`. Same route as [printerFiles] but `/download`.
  static String printerFileDownload(int printerId) =>
      '$apiPrefix/printers/$printerId/files/download';

  /// Download several files (`{"paths":[...]}` body) bundled as one ZIP.
  ///
  /// The whole bundle is built while the request is held open, so the reply
  /// arrives minutes later with no word in the meantime. [printerFilesJob] is
  /// the same work without the held socket, on servers that have it.
  static String printerFilesDownloadZip(int printerId) =>
      '$apiPrefix/printers/$printerId/files/download-zip';

  /// `POST {paths, sizes, filename, as_zip}` — start preparing a download on
  /// the server and answer at once with a job to poll (server #2850).
  ///
  /// 404 on an older server, which is what [printerFilesDownloadZip] stays for.
  static String printerFilesJob(int printerId) =>
      '$apiPrefix/printers/$printerId/files/download-job';

  /// `GET` one job's state, `DELETE` cancels it (and deletes what was already
  /// prepared). Note the plural, which the start route does not have.
  static String printerFilesJobStatus(int printerId, String jobId) =>
      '$apiPrefix/printers/$printerId/files/download-jobs/$jobId';

  /// The prepared bytes, addressed by the single-use token a `ready` job
  /// carries. **Unauthenticated by design** — the token is the authorisation,
  /// bound to this printer and consumed on first use (`create_slicer_download
  /// _token` / `verify_slicer_download_token`, five-minute TTL) — and the
  /// server deletes the staged file once it has been served, so there is no
  /// second attempt: a transfer that breaks needs a new job.
  ///
  /// [filename] only names the download for the client; the server sanitises
  /// it and it does not select the file.
  static String printerFilesPrepared(
    int printerId,
    String token,
    String filename,
  ) =>
      '$apiPrefix/printers/$printerId/files/dl/'
      '${Uri.encodeComponent(token)}/${Uri.encodeComponent(filename)}';

  /// `POST` a multipart `file` into the directory `?path=` of the printer's own
  /// storage (Printbuddy only). A name that exists is a 409 unless
  /// `conflict_strategy` is `rename` or `delete_replace`.
  static String printerFileUpload(int printerId) =>
      '$apiPrefix/printers/$printerId/files/upload';

  /// `POST ?path=` starts printing a file already on the printer's storage
  /// (Printbuddy only).
  static String printerFileStart(int printerId) =>
      '$apiPrefix/printers/$printerId/files/start';

  /// `DELETE ?path=` removes one file. Same route as [printerFiles].
  static String printerFileDelete(int printerId) =>
      '$apiPrefix/printers/$printerId/files';

  /// Storage usage: `{used_bytes, free_bytes}` (both may be null).
  static String printerStorage(int printerId) =>
      '$apiPrefix/printers/$printerId/storage';

  // --- Control (M4) ---
  // All are POST; require `can_control_printer` permission on API key
  // (missing → 403). Body empty — parameters in query (see below).

  static String printPause(int printerId) =>
      '$apiPrefix/printers/$printerId/print/pause';
  static String printResume(int printerId) =>
      '$apiPrefix/printers/$printerId/print/resume';
  static String printStop(int printerId) =>
      '$apiPrefix/printers/$printerId/print/stop';

  /// Acknowledge the build plate is cleared after a finished/failed print, so
  /// the scheduler may start the next queued print (`POST`, empty body). Gated
  /// on the `require_plate_clear` server setting.
  static String printerClearPlate(int printerId) =>
      '$apiPrefix/printers/$printerId/clear-plate';

  /// Put the plate changer's count back to its capacity once it was refilled
  /// (`POST`, empty body; answers the printer row). 400 when the printer has no
  /// capacity set. Bambuddy-side state only, so it needs no connection.
  static String printerRefillPlates(int printerId) =>
      '$apiPrefix/printers/$printerId/refill-plates';

  /// Clear the printer's active error dialog (`clean_print_error`) — one call
  /// per printer, not per error. Empty body. 400 when it is not connected.
  static String hmsClear(int printerId) =>
      '$apiPrefix/printers/$printerId/hms/clear';

  /// Run one of the firmware's remediation actions for a fault. JSON body
  /// `{print_error, action, job_id}` — see [PrinterCommandsRepository].
  /// The server waits ~2.5s for the printer to acknowledge and answers 502 if
  /// it stays silent, so this call is slower than every other control route.
  static String hmsExecuteAction(int printerId) =>
      '$apiPrefix/printers/$printerId/hms/execute-action';

  /// Picks which camera feeds the live view (#3870).
  static String cameraLiveview(int printerId) =>
      '$apiPrefix/printers/$printerId/camera/liveview';

  /// Chamber light. Query: `on=true|false`.
  static String chamberLight(int printerId) =>
      '$apiPrefix/printers/$printerId/chamber-light';

  /// Print speed. Query: `mode=1..4` (1 Silent, 2 Standard, 3 Sport,
  /// 4 Ludicrous) — matches [PrinterStatus.speedLevel].
  static String printSpeed(int printerId) =>
      '$apiPrefix/printers/$printerId/print-speed';

  /// Nozzle target temperature. Query: `target` 0–320 (0 = off),
  /// `nozzle` 0|1 (0 = right/default, 1 = left on dual-head H2D/X2D).
  static String nozzleTemperature(int printerId) =>
      '$apiPrefix/printers/$printerId/temperature/nozzle';

  /// Bed target temperature. Query: `target` 0–140 (0 = off).
  static String bedTemperature(int printerId) =>
      '$apiPrefix/printers/$printerId/temperature/bed';

  /// Chamber target temperature. Query: `target` 0 = off, up to the server's
  /// own `MAX_CHAMBER_TEMP_C` — **60 up to 1.2.5.2, 65 from 1.2.5.3** (commit
  /// `b04664c6`). The bound is a `Query(le=…)`, so an older server answers 422
  /// rather than clamping; gate on [ServerVersion.chamberMaxTargetC]. Returns
  /// 400 unless the model has an active chamber heater, which the status says
  /// ([PrinterStatus.supportsChamberHeater]) — gate on it before calling.
  static String chamberTemperature(int printerId) =>
      '$apiPrefix/printers/$printerId/temperature/chamber';

  /// The Panda Breath bound to the printer (server #1466). JSON body with
  /// exactly one of `work_on`, `mode`, `target_temp` (0–60), else 400; 404 when
  /// no heater is bound, 503 when the server's MQTT broker is down. Offer it
  /// only for a status that carries `panda_breath`: the route came with it.
  static String pandaBreath(int printerId) =>
      '$apiPrefix/printers/$printerId/panda-breath';

  /// The attached E1 Air Purifier's mode (server #4064). Query:
  /// `mode=auto|max|standard|silent|off`; 400 without a purifier or a
  /// connected printer. Offer it only for a status that carries `air_purifier`.
  static String airPurifier(int printerId) =>
      '$apiPrefix/printers/$printerId/air-purifier';

  /// Airduct flap mode. Query: `mode=cooling|heating`. Supported on
  /// P2S/X2D/H2* — gate via `supportsAirduct` first.
  static String airductMode(int printerId) =>
      '$apiPrefix/printers/$printerId/airduct-mode';

  /// Fan speed. Query: `fan=part|aux|chamber`, `speed` 0–100 (%).
  static String fanSpeed(int printerId) =>
      '$apiPrefix/printers/$printerId/fan-speed';

  /// Select the active extruder on dual-nozzle printers. Query: `extruder=0|1`
  /// (0=right, 1=left).
  static String selectExtruder(int printerId) =>
      '$apiPrefix/printers/$printerId/select-extruder';

  /// Start AMS drying. Query: `ams_id`, `temp` 45–85, `duration` 1–24 (hours),
  /// optional `filament` (backfilled server-side) and `rotate_tray`. Gated on
  /// [PrinterStatus.supportsDrying]; server may 409 with a blocking reason.
  static String dryingStart(int printerId) =>
      '$apiPrefix/printers/$printerId/drying/start';

  /// What an AMS dryer should dry at: temperature and time per tray, which
  /// spool limits them, what to pull out of the inlet (server #3892). `GET`,
  /// query `printing` (left out, it follows whether the printer prints now).
  /// 404 for a printer or unit it does not know, and on a server before it.
  /// [ServerFeature.dryingPlan].
  static String dryingPlan(int printerId, int amsId) =>
      '$apiPrefix/printers/$printerId/ams/$amsId/drying-plan';

  /// The name and link a user gave each external spool input of a printer, by
  /// global tray id; only inputs that have one are listed (server #3874). `GET`
  /// never answers 404 for a printer it does not know, so a 404 is the route
  /// missing. [ServerFeature.externalSlots].
  static String externalSlots(int printerId) =>
      '$apiPrefix/printers/$printerId/external-slots';

  /// `PUT` one input's `name` and `link`; both empty clears it back to the
  /// default label. [trayId] is the global tray id (254 or 255, 247 to 255 on a
  /// rack printer); anything else is a 422. Needs `printers:update`.
  static String externalSlot(int printerId, int trayId) =>
      '$apiPrefix/printers/$printerId/external-slots/$trayId';

  /// Stop AMS drying. Query: `ams_id`.
  static String dryingStop(int printerId) =>
      '$apiPrefix/printers/$printerId/drying/stop';

  /// Drying runs the server will start later. `GET` lists the `pending` /
  /// `running` / `failed` rows (optional `printer_id` filter), `POST` schedules
  /// one. 404 on servers before the route shipped — see
  /// [ServerFeature.scheduledDryings].
  static const scheduledDryings = '$apiPrefix/scheduled-dryings';

  /// Cancel a pending or running scheduled drying run, or dismiss a failed one
  /// — the same `DELETE` does both.
  static String scheduledDrying(int id) => '$scheduledDryings/$id';

  // --- Movement / jog (manual control; idle only) --- All POST, empty body,
  // params in query. Relative moves. Require `can_control_printer`.

  /// Relative nozzle-bed gap jog. Query: `distance` (signed mm, |d|≤200,
  /// positive opens the gap). v0.2.4.1 up to the #1334 fix (v1.2.5.6) negated it
  /// on A1 / A1 Mini — which sign to send is `core/printers/bed_jog.dart`.
  /// `force` is no longer declared (absent in v1.2.5.5 and later, #2579), so
  /// servers drop it as an unknown param.
  static String bedJog(int printerId) =>
      '$apiPrefix/printers/$printerId/bed-jog';

  /// Relative toolhead X/Y jog. Query: `x`, `y` (signed mm, |·|≤200 each).
  static String xyJog(int printerId) => '$apiPrefix/printers/$printerId/xy-jog';

  /// Relative extrusion. Query: `distance` (signed mm, |d|≤100; +extrude,
  /// −retract). Firmware refuses extrusion below the min-extrude temperature.
  static String extruderJog(int printerId) =>
      '$apiPrefix/printers/$printerId/extruder-jog';

  /// Full auto-home (bare `G28`). Query `axes` is accepted but ignored — the
  /// server always runs the safe park → home-XY → home-Z sequence.
  static String homeAxes(int printerId) =>
      '$apiPrefix/printers/$printerId/home-axes';

  // --- AMS filament handling ---

  /// Ask the printer to republish its whole state (`pushall`). Unlike every
  /// other route in this block it needs read permission only, so a key that
  /// cannot control the printer may still call it. Answers 400 when the printer
  /// is not connected.
  static String printerRefreshStatus(int printerId) =>
      '$apiPrefix/printers/$printerId/refresh-status';

  /// Load filament into the extruder. Query: `tray_id`, the **global** tray
  /// number — `ams_id * 4 + slot` for a regular AMS (0..15, and 24..27 once the
  /// A2L AMS-Lite is normalised to unit 6), 28..36 for an H3C's AMS 3H, 254
  /// external / Ext-L, 255 Ext-R.
  /// 128..135, an AMS-HT's unit id, only from 1.3.0 (`ServerFeature.amsHtLoad`).
  /// The server rejects everything else with 400; build the number with
  /// `amsLoadTrayId`, which answers null where this server has no encoding.
  ///
  /// Optional `extruder_id` (0 = right/main, 1 = left/deputy) names the hotend
  /// to feed. Only a printer with a Filament Track Switch needs it — see
  /// `PrinterStatus.filaSwitch`. A server too old to know the parameter ignores
  /// it, which is the same answer as not having the accessory.
  static String amsLoad(int printerId) =>
      '$apiPrefix/printers/$printerId/ams/load';

  /// Unload filament. Optional `tray_id` — the same global encoding [amsLoad]
  /// takes — names the slot, and through it the hotend fed from that slot: a
  /// dual-nozzle printer has one `tray_now` for two loaded hotends, so an
  /// unaddressed unload picks whichever of them that field happens to name.
  /// Omitted, the server keeps that older behaviour, which is all a
  /// single-nozzle printer ever needs; a server too old to know the parameter
  /// ignores it and does the same.
  ///
  /// Answers 409 when no hotend is fed from the named slot — a per-slot menu
  /// offers the action on every slot, and most of them are not loaded.
  static String amsUnload(int printerId) =>
      '$apiPrefix/printers/$printerId/ams/unload';

  /// Unload every loaded slot of an H3C's AMS 3H. 400 when the printer has no
  /// AMS 3H or is not connected, 409 when no slot has its filament in a hotend.
  static String amsUnloadAll(int printerId) =>
      '$apiPrefix/printers/$printerId/ams/unload-all';

  /// Re-read one AMS slot's RFID tag. Path ids are **local** (unit id, slot
  /// within the unit) — not the global number [amsLoad] takes. Gated on
  /// `printers:ams_rfid`, a permission of its own: a key allowed to control the
  /// printer can still be refused here.
  static String amsSlotRfidRefresh(int printerId, int amsId, int slotId) =>
      '$apiPrefix/printers/$printerId/ams/$amsId/slot/$slotId/refresh';

  // --- AMS slot configuration ---
  //
  // Ids here are **local** throughout (unit id + slot within the unit), unlike
  // [amsLoad]. The external spool is unit 255 with slot 0 (Ext-L) or 1 (Ext-R):
  // the server adds 254 itself when it looks the slot up in `vt_tray`.

  /// Write a filament configuration into one slot (`POST`). The server computes
  /// nothing — all 12 query parameters (`tray_info_idx`, `tray_type`,
  /// `tray_sub_brands`, `tray_color`, `nozzle_temp_min`, `nozzle_temp_max`,
  /// `cali_idx`, `nozzle_diameter`, `setting_id`, `kprofile_filament_id`,
  /// `kprofile_setting_id`, `k_value`) are the caller's to derive, which is what
  /// `AmsSlotConfiguration` exists for. Needs `printers:control`, and answers
  /// 400 for a printer that is not connected.
  static String amsSlotConfigure(int printerId, int amsId, int trayId) =>
      '$apiPrefix/printers/$printerId/slots/$amsId/$trayId/configure';

  /// Clear a slot's filament configuration (`POST`). Also deletes the saved
  /// [amsSlotPreset] mapping, so the two undo each other.
  static String amsSlotReset(int printerId, int amsId, int trayId) =>
      '$apiPrefix/printers/$printerId/ams/$amsId/tray/$trayId/reset';

  /// Which preset a slot was configured with (`GET` → the mapping or `null`,
  /// `PUT` with query `preset_id`/`preset_name`/`preset_source` to save it).
  /// The printer itself only keeps a filament id, and a user cloud preset's id
  /// resolves to no name anywhere — this mapping is the only way to show back
  /// what was picked.
  static String amsSlotPreset(int printerId, int amsId, int trayId) =>
      '$apiPrefix/printers/$printerId/slot-presets/$amsId/$trayId';

  /// Pressure-advance profiles stored on the printer (`GET`, query
  /// `nozzle_diameter`). The trailing slash is the route's own, and the printer
  /// has to be connected — the server asks it over MQTT and answers 400
  /// otherwise. Gated on `kprofiles:read`, which an API key that can read
  /// status already has.
  static String printerKProfiles(int printerId) =>
      '$apiPrefix/printers/$printerId/kprofiles/';

  /// Every saved slot→preset mapping for a printer (`GET`), keyed by the
  /// *global* tray number (AMS-HT by unit id). One request for a whole card.
  static String amsSlotPresets(int printerId) =>
      '$apiPrefix/printers/$printerId/slot-presets';

  /// Printable objects for the current print (`GET`). Query `reload=true`
  /// re-reads them from the 3MF (useful after a restart). Returns
  /// `{objects:[{id,name,x,y,skipped}], total, skipped_count, is_printing,
  /// bbox_all}`.
  static String printObjects(int printerId) =>
      '$apiPrefix/printers/$printerId/print/objects';

  /// Skip objects during the current print (`POST`, JSON body is a bare array
  /// of `identify_id` ints, e.g. `[683]`). Requires `can_control_printer`.
  static String printSkipObjects(int printerId) =>
      '$apiPrefix/printers/$printerId/print/skip-objects';

  /// Current print cover image. Query `view=top` gives the top-down build-plate
  /// render used for the skip-objects overlay. Auth via `?token=` ([mediaToken])
  /// or `X-API-Key`, NOT the Bearer header — same as [PrinterStatus.coverUrl].
  static String printerCover(int printerId) =>
      '$apiPrefix/printers/$printerId/cover';

  // --- Queue + archive (M5) ---

  // Trailing slash required: server (FastAPI) has route at `/queue/`,
  // and `/queue` (without slash) returns 404 for authenticated requests.
  static const queue = '$apiPrefix/queue/';
  static const queueReorder = '$apiPrefix/queue/reorder';

  /// One page of the finished, failed, skipped and cancelled runs, server-sorted
  /// (`sort_by` date/name/printer, `reverse`, `limit`), as `{items, total,
  /// locations}`; `items` is the page followed by the other runs of its batches.
  /// Newer servers only (#2960): an older one reads `history` as an item id, 422.
  static const queueHistory = '$apiPrefix/queue/history';

  /// Clears that history in one request, `{cleared, kept}`; same generation.
  static const queueHistoryClear = '$apiPrefix/queue/history/clear';
  static String queueItem(int itemId) => '$apiPrefix/queue/$itemId';
  static String queueItemStart(int itemId) => '$apiPrefix/queue/$itemId/start';
  static String queueItemCancel(int itemId) =>
      '$apiPrefix/queue/$itemId/cancel';

  /// `PATCH` — one change for many `pending` items at once
  /// (`print_queue.py::bulk_update_queue_items`), the web's "Edit selected". It
  /// answers 200 with counts even when it changed nothing: the rows it skips
  /// (not pending, claimed by a dispatch, not the caller's) are only counted.
  /// Present since server v0.1.2.
  static const queueBulk = '$apiPrefix/queue/bulk';

  /// `POST` — `{item_ids}` (1 to 500): another copy of each queued or printing
  /// job at the end of the queue. Answers `{created_ids, skipped_count}`: the
  /// jobs it may not copy are counted, not refused. Needs `queue:create` (a key
  /// with `can_queue`). Since server 1.3.3.
  static const queueDuplicate = '$apiPrefix/queue/duplicate';

  /// `GET` — what the waiting queue needs a person for, grouped by printer
  /// (`QueueTodoResponse`, #3615): a plate to clear, a plate changer to refill,
  /// filament to load, a staged job to start, a sensor or a power-on in the way.
  /// Needs `queue:read` (a key's `can_read_status`). An older server reads
  /// `todo` as a job id and answers 422.
  static const queueTodo = '$apiPrefix/queue/todo';

  /// `POST` — acknowledge the failed prints behind a printer's
  /// `require_previous_success` gate and put the jobs it skipped back to
  /// `pending` (`print_queue.py::resume_queue_after_failure`, #1818). A printer
  /// with nothing to clear answers 200 with zeros. Since server v0.2.4.8; an
  /// older one answers 404, which the caller only reaches from a banner that
  /// needs a skipped row the gate wrote.
  static String queuePrinterResume(int printerId) =>
      '$apiPrefix/queue/printer/$printerId/resume';

  /// The same gate cleared on every printer of [model] the caller may use, for
  /// "any model" jobs that wait behind it; answers `{acknowledged, printers}`.
  /// Newer servers only, but reached only from a banner that needs the waiting
  /// reason those servers write.
  static String queueModelResume(String model) {
    final name = Uri.encodeComponent(model);
    return '$apiPrefix/queue/model/$name/resume';
  }

  /// The only route a `printing` item accepts: `/cancel` takes `pending` alone
  /// and `DELETE` refuses anything currently printing, so without this a row
  /// the server holds as printing has no way out of the queue at all
  /// (issue #35 — a print that failed on the machine while the row stayed
  /// `printing`). Present and unchanged since server v0.1.2.
  static String queueItemStop(int itemId) => '$apiPrefix/queue/$itemId/stop';

  /// Ends the preheat or heat soak a job is in and sends it (`POST`, #3839);
  /// 409 when the job is not in one.
  static String queueItemStartNow(int itemId) =>
      '$apiPrefix/queue/$itemId/start-now';

  /// `GET` since server v0.2.3, `POST` (group by hand) since v0.2.4.8; orders
  /// with per-plate targets, `PATCH` and [queueBatchDispatch] since 1.2.5.3
  /// (#342). The list looks no row up, so its 404 is the route missing — and
  /// before v0.2.3 the path falls through to `GET /queue/{item_id}`, a 422.
  static const queueBatches = '$apiPrefix/queue/batches';

  /// `GET` / `PATCH` / `DELETE` — the last one cancels the pending items and
  /// marks the batch cancelled, it does not remove it. A batch that exists but
  /// is not the caller's is a 404 rather than a 403; a missing permission is
  /// still a 403.
  static String queueBatch(int batchId) => '$apiPrefix/queue/batches/$batchId';

  /// Queues the runs an order still owes, cloned from its latest item per plate.
  static String queueBatchDispatch(int batchId) =>
      '$apiPrefix/queue/batches/$batchId/dispatch';

  /// Clears `batch_id` from the members and deletes the batch row; the items
  /// stay queued. Since v0.2.4.8.
  static String queueBatchUngroup(int batchId) =>
      '$apiPrefix/queue/batches/$batchId/ungroup';

  // --- Finance ---

  /// The cost centers the session may book prints to — its own private one plus
  /// those it is a member of (`CostCenterSummaryResponse[]`,
  /// `finance.py::get_my_cost_centers`). Read when `billing_enabled`, since
  /// every queue create, edit and start then needs one.
  ///
  /// Open to any signed-in user, and to an API key that may queue **from the
  /// server commit for #3256 on** (the owner's centers; an ownerless key gets
  /// `[]`). Before it a key is answered 401 — `finance.py`'s permission checks
  /// hand it no user — so a refusal here is "this session cannot list them",
  /// never "there are none". No such route before billing (1.2.5.3).
  static const financeCostCentersMine = '$apiPrefix/finance/cost-centers/mine';

  /// The signed-in user's wallet balance (`WalletBalanceResponse`), gated on
  /// `cost_centers:read_own` — which no API key can hold, so a key is refused
  /// (`core/auth.py::_APIKEY_SCOPE_BY_PERMISSION` has no entry).
  static const financeMeBalance = '$apiPrefix/finance/me/balance';

  /// The user's own ledger, newest first, voided rows left out
  /// (`WalletTransactionListResponse`, `?limit=1..500&offset=`). Same gate as
  /// [financeMeBalance].
  static const financeMeTransactions = '$apiPrefix/finance/me/transactions';

  // The administrator's half of `finance.py`. Reads are `cost_centers:read_all`;
  // every write is `cost_centers:modify` (creating a center is
  // `cost_centers:create`). No API key can hold any of them, and a private center
  // answers 400 to a rename, a deactivation, a delete and any membership change
  // — only its budget moves.

  /// `GET` every center (`?include_inactive=`), `POST` a shared one. The listing
  /// answers anyone holding any of the three permissions; a plain member's
  /// `get_cost_center` is the same 403.
  static const financeCostCenters = '$apiPrefix/finance/cost-centers';

  /// `GET` one with its members (`CostCenterDetailResponse`), `PATCH` its name
  /// and active flag, `DELETE` it — refused while a ledger row or an active
  /// budget hold still points at it.
  static String financeCostCenter(int id) =>
      '$apiPrefix/finance/cost-centers/$id';

  /// `PATCH` the budget: a monthly figure wins over a total, and a body naming
  /// neither removes the budget altogether (`update_cost_center_budgets`).
  static String financeCostCenterBudgets(int id) =>
      '$apiPrefix/finance/cost-centers/$id/budgets';

  /// `POST` adds a member or changes its `can_print`.
  static String financeCostCenterMembers(int id) =>
      '$apiPrefix/finance/cost-centers/$id/members';

  /// `DELETE` takes a member off.
  static String financeCostCenterMember(int id, int userId) =>
      '$apiPrefix/finance/cost-centers/$id/members/$userId';

  /// Every user's ledger, newest first (`?limit=1..500&offset=&user_id=`).
  static const financeTransactions = '$apiPrefix/finance/transactions';

  /// `PATCH` (user, center, amount, description — the server appends
  /// "(Admin edit)" and rebuilds the ledger) and `DELETE` (voids the row).
  static String financeTransaction(int id) =>
      '$apiPrefix/finance/transactions/$id';

  /// A manual print charge. The amount sent is positive (`gt=0`, else 422) and
  /// is stored as a charge, negative.
  static const financeTransactionsManual =
      '$apiPrefix/finance/transactions/manual';

  /// POST — recompute `balance_after` on every ledger row (`cost_centers:modify`).
  /// Answers once it is done: `{status, transactions_rebuilt, message}`.
  static const financeRebuildLedger =
      '$apiPrefix/finance/rebuild-balance-ledger';

  /// `POST` money onto a user's wallet / off it; the amount is always positive.
  static String financeUserDeposit(int userId) =>
      '$apiPrefix/finance/users/$userId/deposit';
  static String financeUserWithdraw(int userId) =>
      '$apiPrefix/finance/users/$userId/withdraw';

  // Trailing slash required: similar to `/queue/`.
  static const archives = '$apiPrefix/archives/';
  static const archivesSearch = '$apiPrefix/archives/search';

  /// Archive aggregate statistics. Query (all optional):
  /// `date_from`/`date_to` (YYYY-MM-DD, inclusive), `created_by_id`
  /// (filter by author; `-1` = no user).
  static const archivesStats = '$apiPrefix/archives/stats';

  /// Lightweight print list (ArchiveSlim[]) for rich client-side stats.
  /// Query: `date_from`/`date_to`/`created_by_id`/`limit`/`offset`.
  static const archivesSlim = '$apiPrefix/archives/slim';

  /// Failure analysis. Query: `days` or `date_from`/`date_to`,
  /// `printer_id`/`project_id`/`created_by_id`.
  static const archivesFailures = '$apiPrefix/archives/analysis/failures';

  /// Delete an archive (`DELETE`). Soft by default (keeps aggregate stats);
  /// query `purge_stats=true` hard-deletes, removing the print from statistics.
  static String archive(int archiveId) => '$apiPrefix/archives/$archiveId';

  /// Toggle an archive's favorite flag (`POST`, no body) → updated archive.
  static String archiveFavorite(int archiveId) =>
      '$apiPrefix/archives/$archiveId/favorite';

  /// Bulk-delete prints older than a threshold (`POST`, body
  /// `{older_than_days, purge_stats}`) → `{deleted, purge_stats}`. Soft by
  /// default; `purge_stats=true` also drops them from /stats (irreversible).
  static const archivesPurge = '$apiPrefix/archives/purge';

  /// Read-only preview of [archivesPurge] (`GET`). Query: `older_than_days`
  /// (required), `purge_stats` → `ArchivePurgePreviewResponse`.
  static const archivesPurgePreview = '$apiPrefix/archives/purge/preview';

  /// Whether any print in the last 30 days archived without its 3MF, and why
  /// (`{has_fallback, reason}`). Stateless — dismissal is the client's business.
  ///
  /// `reason` is `internal_storage`, `no_external_storage`, or absent; the
  /// slugs are contract (`print_storage.py`), and an older server answers the
  /// same route with `has_fallback` alone. Absent means the original cause,
  /// the slicer's "Store sent files on external storage" being off, which is
  /// what the single-cause wording used to claim unconditionally.
  static const archivesNo3mfWarning = '$apiPrefix/archives/no-3mf-warning';

  /// Thumbnail authenticated via `?token=` ([mediaToken]), NOT via the Bearer
  /// header — see cover in printer_card.
  static String archiveThumbnail(int archiveId) =>
      '$apiPrefix/archives/$archiveId/thumbnail';

  /// The archive's timelapse video, authenticated via `?token=` ([mediaToken])
  /// like [archiveThumbnail] — `archives.py::get_timelapse` takes the media
  /// token, not the Bearer header. 404 while the print has no video yet.
  ///
  /// Container is whatever the printer produced: MP4 from most models, AVI from
  /// a P1S until the server's background conversion catches up.
  static String archiveTimelapse(int archiveId) =>
      '$apiPrefix/archives/$archiveId/timelapse';

  /// How many groups of duplicate archives there are (`{groups}`): same file,
  /// owner and project. Cheap; reads no files. These three need
  /// `archives:update_all` **and** `archives:delete_all`, and arrived with the
  /// archive redesign (1.3.0). Older servers answer **422**: their
  /// `/archives/{archive_id}` takes the path and fails to parse it as an id.
  static const archivesMergeCount = '$apiPrefix/archives/merge-count';

  /// The groups themselves (`{groups: [{survivor, merged, skipped}]}`); the
  /// oldest archive of each stays. `skipped` is why a group is left out now.
  static const archivesMergePreview = '$apiPrefix/archives/merge-preview';

  /// `POST {survivor_ids}` (1..500) → `{merged: [{survivor_id, merged_ids}],
  /// skipped: [{survivor_id, reason}]}`. Each group as it stands when the merge
  /// runs; one failing leaves the others merged.
  static const archivesMerge = '$apiPrefix/archives/merge';

  /// Prints of the archives the caller sees that ended between `date_from` and
  /// `date_to` (calendar days in `tz`), `PrintLogResponse`, ordered by id.
  /// Query `printer_id`, `limit` (≤1000), `offset`. The archive calendar's
  /// source, from the archive redesign (1.3.0); older servers answer 422, as
  /// for [archivesMergeCount].
  static const archivePrints = '$apiPrefix/archives/prints';

  /// Every print of the archive (`PrintLogResponse`, `{items, total}`), newest
  /// first, only those on the caller's printers. Served since #1378; each print's
  /// own note, photos, video and plate estimate arrived with the archive
  /// redesign (1.3.0).
  static String archiveRuns(int archiveId) =>
      '$apiPrefix/archives/$archiveId/runs';

  /// One print's own timelapse, `?token=` like [archiveTimelapse], which serves
  /// only the latest print's. 404 when the print has none.
  static String archiveRunTimelapse(int archiveId, int runId) =>
      '$apiPrefix/archives/$archiveId/runs/$runId/timelapse';

  /// Recordings this print can still be given: the timelapse the server keeps,
  /// plus whatever the printer itself holds — an unattached timelapse and the
  /// `/ipcam` clips whose timestamps fall inside the print
  /// (`archives.py::get_archive_printer_media`).
  ///
  /// Slow on purpose: the server lists up to five directories over the
  /// printer's FTP, each with its own 8-second budget, so this outlasts the
  /// client's default receive deadline by a wide margin.
  static String archivePrinterMedia(int archiveId) =>
      '$apiPrefix/archives/$archiveId/printer-media';

  /// One photo attached to the archive, authenticated via `?token=`
  /// ([mediaToken]) like [archiveThumbnail]. [filename] comes from
  /// `Archive.photos` —
  /// `archives.py::get_photo` serves nothing that is not on that list.
  static String archivePhoto(int archiveId, String filename) {
    final name = Uri.encodeComponent(filename);
    return '$apiPrefix/archives/$archiveId/photos/$name';
  }

  /// Timelapse metadata read with ffprobe server-side — `{duration, width,
  /// height, fps, codec, file_size, has_audio}`. Unlike the video itself this
  /// one takes the ordinary auth header.
  static String archiveTimelapseInfo(int archiveId) =>
      '$apiPrefix/archives/$archiveId/timelapse/info';

  /// Evenly spaced frames for the editor's filmstrip — `{thumbnails: [base64
  /// JPEG], timestamps: [seconds]}`. Query `count` (1..30) and `width`
  /// (80..320); the server renders them with ffmpeg per request.
  static String archiveTimelapseThumbnails(int archiveId) =>
      '$apiPrefix/archives/$archiveId/timelapse/thumbnails';

  /// Trim/speed/audio re-encode of the timelapse (`POST`, multipart:
  /// `trim_start`, `trim_end`, `speed` 0.25–4.0, `save_mode`,
  /// `output_filename`, `audio`) → `{status, output_path, message}`.
  ///
  /// Runs ffmpeg inline and answers only when it is done, so this one needs a
  /// timeout measured in minutes rather than the client default. `save_mode`
  /// `replace` overwrites the recording; `new` writes a file alongside it that
  /// nothing then points at — which is why the web UI only ever sends
  /// `replace`.
  static String archiveTimelapseProcess(int archiveId) =>
      '$apiPrefix/archives/$archiveId/timelapse/process';

  /// The archive's G-code as `text/plain`, unzipped from its 3MF
  /// (`archives.py::get_gcode`). Query `plate=N` picks `Metadata/plate_N.gcode`.
  ///
  /// **Always send the plate for a multi-plate file.** Without it the answer
  /// depends on the server: newer ones pick the lowest-numbered plate, older
  /// ones the zip's first member — which is whatever order the slicer happened
  /// to write, so the same file could preview as a different plate on two
  /// servers. `Archive.plateId` / `QueueItem.plateId` is the plate the run
  /// belongs to and the one to ask for.
  ///
  /// Older than either embedded viewer the server has had, and untouched by the
  /// one it deleted — which is what makes it safe to draw the preview from.
  static String archiveGcode(int archiveId) =>
      '$apiPrefix/archives/$archiveId/gcode';

  /// Viewing/slicing capabilities of an archive's 3MF — `{has_model, has_gcode,
  /// has_source, build_volume, filament_colors}`. Slice is only meaningful when
  /// `has_source` or `has_model` is true (gcode-only archives can't be parsed).
  static String archiveCapabilities(int archiveId) =>
      '$apiPrefix/archives/$archiveId/capabilities';

  /// Enqueue a slice job for an archive's source/model (`POST`, body
  /// `SliceRequest`). Returns `202 {job_id}`; poll [sliceJob].
  static String archiveSlice(int archiveId) =>
      '$apiPrefix/archives/$archiveId/slice';

  /// Per-filament requirements parsed from an archive's 3MF — `{filaments:
  /// [{slot_id, type, color, ...}]}`. Drives the multi-filament slice mapping.
  static String archiveFilamentRequirements(int archiveId) =>
      '$apiPrefix/archives/$archiveId/filament-requirements';

  /// See [libraryFilePlates]. The archive twin answers two keys the library one
  /// does not: `has_gcode` and a per-plate `bed_type`.
  ///
  /// Each plate row carries its own `thumbnail_url` for
  /// `…/plate-thumbnail/{index}`, authenticated via `?token=` ([mediaToken])
  /// like [archiveThumbnail], and null when the 3MF has no render for that
  /// plate. That path is read from the row rather than rebuilt here: the archive
  /// and library routes spell it differently and the row knows which one it came
  /// from.
  static String archivePlates(int archiveId) =>
      '$apiPrefix/archives/$archiveId/plates';

  // --- Print log (one row per run, in its own table) ---

  /// Print log list (`GET`) → `{items: PrintLogEntry[], total}`. Query:
  /// `search` (print name), `printer_id`, `status`, `created_by_username`,
  /// `date_from`/`date_to` (instants, matched against `created_at`), `limit`
  /// (**capped at 500**), `offset`, plus `sort_by`/`sort_dir` on 1.2.5.3+.
  ///
  /// Trailing slash required, like [archives].
  ///
  /// There is no `archive_id` filter — the runs of one archive cannot be
  /// fetched here (`print_log.py::get_print_log`).
  ///
  /// `DELETE` on the same path clears the **whole** log, every user's rows,
  /// and answers `{deleted}`. It ignores every filter above.
  static const printLog = '$apiPrefix/print-log/';

  /// One log entry. `PATCH` re-classifies it (`{failure_reason, status}` →
  /// updated entry), `DELETE` removes that row alone and leaves the archive it
  /// points at untouched. Both arrived in server 0.2.4.6; older servers 405.
  static String printLogEntry(int entryId) => '$apiPrefix/print-log/$entryId';

  /// Thumbnail authenticated via `?token=` ([mediaToken]), NOT via the Bearer
  /// header — same as [archiveThumbnail]. 404 once the file behind it is gone,
  /// which
  /// also clears `thumbnail_path` on the entry server-side.
  static String printLogThumbnail(int entryId) =>
      '$apiPrefix/print-log/$entryId/thumbnail';

  // --- Slicer (server-side slicing via sidecar; gated by use_slicer_api) ---

  /// Enqueue a slice job for a library file (`POST`, body `SliceRequest`).
  /// Returns `202 {job_id}`; poll [sliceJob].
  static String libraryFileSlice(int fileId) =>
      '$apiPrefix/library/files/$fileId/slice';

  /// Per-filament requirements parsed from a library file's 3MF. See
  /// [archiveFilamentRequirements].
  static String libraryFileFilamentRequirements(int fileId) =>
      '$apiPrefix/library/files/$fileId/filament-requirements';

  /// Plates in a library file's 3MF, plus `embedded_printer` /
  /// `embedded_process` / `design_overrides`. Read for the "slice as designed"
  /// gate rather than for the plates — see `EmbeddedSettings`.
  static String libraryFilePlates(int fileId) =>
      '$apiPrefix/library/files/$fileId/plates';

  /// Poll a slice job (`GET`) → status/progress/result. See [archiveSlice].
  static String sliceJob(int jobId) => '$apiPrefix/slice-jobs/$jobId';

  /// Unified preset list across local/cloud/standard tiers for the slice modal
  /// (`GET`, query `refresh`). Returns `UnifiedPresetsResponse`.
  static const slicerPresets = '$apiPrefix/slicer/presets';

  /// Effective values of one process preset with its `inherits:` chain
  /// flattened (`GET`, query `source` = tier, `id`, `slot` — only `process` is
  /// supported and 400s otherwise). Lets the process-override fields start from
  /// what the preset actually contains: a preset setting a 0.42 mm line width
  /// would otherwise show the compiled-in default of 0.
  ///
  /// Answers `{resolved, values, reason}` and **never errors on a resolution
  /// failure** — `resolved: false` with a `reason` (`sidecar_unavailable`,
  /// `not_configured`, `preset_unresolved`, …) is the normal negative answer,
  /// and the panel stays usable with blank fields. A sidecar older than the
  /// endpoint is the common cause, which is why the reason is worth showing.
  ///
  /// **1.2.5.3+ only** — an older server 404s, and that (not `resolved: false`)
  /// is what [SlicerRepository] reads as "not supported here".
  static const slicerPresetValues = '$apiPrefix/slicer/preset-values';

  /// Server-wide app settings (`AppSettings`), read. Most of the map is read as
  /// feature flags scattered across the app (`use_slicer_api`,
  /// `require_plate_clear`, the AMS thresholds); the queue settings screen is
  /// the only place that edits any of it.
  ///
  /// The response always carries **every** field the server's schema knows,
  /// defaulted where no row was ever written (`AppSettings(**settings_dict)`,
  /// `api/routes/settings.py`). That is what makes a missing key a clean
  /// statement about the server's age rather than about its configuration.
  static const appSettings = '$apiPrefix/settings';

  /// The few settings the app shell needs (`billing_enabled` among them),
  /// readable by any signed-in user or key — unlike [appSettings], which wants
  /// `settings:read` and so answers a non-admin with 403 (#3023).
  ///
  /// **1.2.5.6+ only**; an older server 404s and [appSettings] is all there is.
  static const uiFlags = '$apiPrefix/settings/ui-flags';

  /// The settings a page needs to draw itself (`require_plate_clear` among
  /// them), readable without `settings:read`. The web reads the plate setting
  /// from here.
  static const uiPreferences = '$apiPrefix/settings/ui-preferences';

  /// The same settings, written — body `AppSettingsUpdate`, dumped with
  /// `exclude_unset=True`, so a request carrying three keys changes three rows.
  ///
  /// **The trailing slash is load-bearing.** `PUT` is registered only as `"/"`
  /// (`api/routes/settings.py`), unlike `GET` and `PATCH` which have both
  /// spellings — without it FastAPI answers a redirect that Dio replays as a
  /// GET, and the write silently does nothing.
  ///
  /// Unknown fields are dropped rather than refused: `AppSettingsUpdate` sets
  /// no `model_config`, so pydantic's default `extra="ignore"` applies and an
  /// older server answers **200 having written nothing**. Only send keys
  /// [appSettings] answered with.
  static const appSettingsUpdate = '$apiPrefix/settings/';

  // --- Slicer pipelines (reusable preset bundles + their runs) ---

  /// Pipeline list (`GET` → `{pipelines: […]}`) and create (`POST`, body
  /// `SlicerPipelineCreate` → 201). Trailing slash required: the routes are
  /// registered as `""`-prefixed `/`, like `/printers/`.
  ///
  /// **404 on a server older than 0.2.4.9**, which is the whole compatibility
  /// story for this feature: every pipeline route landed in one server commit
  /// and the wire schemas have not moved since, so presence and permission are
  /// all there is to ask — see [PipelinesRepository.readCapability].
  static const slicerPipelines = '$apiPrefix/slicer-pipelines/';

  /// One pipeline: `GET`, `PUT` (partial — only the keys present are written)
  /// and `DELETE` (soft, so run history can still name it). No trailing slash.
  static String slicerPipeline(int pipelineId) =>
      '$apiPrefix/slicer-pipelines/$pipelineId';

  /// Pre-flight for a run (`POST`, body `{source_library_file_id |
  /// source_archive_id}` → `EligibilityReportResponse`). Exactly one source key
  /// may be set; both or neither is a 422.
  static String slicerPipelineCheckEligibility(int pipelineId) =>
      '$apiPrefix/slicer-pipelines/$pipelineId/check-eligibility';

  /// Start a run (`POST`, body adds `copies` + `force` → `202 PipelineRun`).
  ///
  /// Answers **409 with the eligibility report as its `detail`** when the
  /// pre-flight fails and `force` is not set — that body is the same shape
  /// [slicerPipelineCheckEligibility] returns, deliberately, so one screen
  /// renders both.
  static String slicerPipelineRun(int pipelineId) =>
      '$apiPrefix/slicer-pipelines/$pipelineId/run';

  /// The runs dashboard (`GET`, query `limit`/`offset` and the four filters
  /// `pipeline_id`/`status`/`target_printer_id`/`target_model_class`).
  /// **No trailing slash** — this router registers the bare path, unlike
  /// [slicerPipelines].
  ///
  /// `GET /slicer-pipelines/{id}/runs` is deliberately absent from this file.
  /// It answers the same thing as `?pipeline_id=` here and takes only a
  /// `limit`, with no `offset` — so it cannot page, and a screen built on it
  /// would stop at its first hundred runs. The pipeline card opens this one
  /// pre-filtered instead.
  static const pipelineRuns = '$apiPrefix/pipeline-runs';

  /// Drop every terminal run (`POST`, no body → `{deleted: n}`).
  static const pipelineRunsClear = '$apiPrefix/pipeline-runs/clear';

  /// One run (`GET`) — the poll target while a run is in flight.
  static String pipelineRun(int runId) => '$apiPrefix/pipeline-runs/$runId';

  /// Cancel a run (`POST`, no body). Cascades to its pending queue entries;
  /// a print already on the printer keeps going and needs a manual stop.
  static String pipelineRunCancel(int runId) =>
      '$apiPrefix/pipeline-runs/$runId/cancel';

  /// Re-run the failed + cancelled copies as a fresh run (`POST` → `202`).
  /// 400s when the pipeline or the source is gone, or nothing failed.
  static String pipelineRunRetryFailed(int runId) =>
      '$apiPrefix/pipeline-runs/$runId/retry-failed';

  // --- Smart plugs (M7) ---

  /// List of all smart plugs (SmartPlugResponse[]). Each entry carries
  /// `printer_id` — from this, map plug↔printer without N queries.
  /// Trailing slash required (FastAPI), similar to `/printers/`.
  static const smartPlugs = '$apiPrefix/smart-plugs/';

  /// Live smart plug status (SmartPlugStatus): on/off state + power/energy
  /// measurement.
  static String smartPlugStatus(int plugId) =>
      '$apiPrefix/smart-plugs/$plugId/status';

  /// Control smart plug. JSON body `{"action":"on"|"off"|"toggle"}`.
  /// Requires control permission on API key (missing → 403).
  static String smartPlugControl(int plugId) =>
      '$apiPrefix/smart-plugs/$plugId/control';

  // --- Maintenance (M7) ---

  /// Maintenance overview for all active printers
  /// (`PrinterMaintenanceOverview[]`).
  static const maintenanceOverview = '$apiPrefix/maintenance/overview';

  /// Maintenance overview for one printer (`PrinterMaintenanceOverview`).
  static String maintenancePrinter(int printerId) =>
      '$apiPrefix/maintenance/printers/$printerId';

  /// Maintenance types catalog (`MaintenanceTypeResponse[]`). `GET` lists
  /// (system + custom); `POST` creates a custom type (body
  /// `MaintenanceTypeCreate`). Requires create permission on `POST`.
  static const maintenanceTypes = '$apiPrefix/maintenance/types';

  /// Single maintenance type: `PATCH` (edit, body `MaintenanceTypeUpdate`),
  /// `DELETE` (custom → hard delete; system → soft-hidden, restorable).
  static String maintenanceType(int typeId) =>
      '$apiPrefix/maintenance/types/$typeId';

  /// Restore soft-deleted default (system) maintenance types (`POST`, no body).
  static const maintenanceRestoreDefaults =
      '$apiPrefix/maintenance/types/restore-defaults';

  /// Single printer maintenance item: `PATCH` (body `PrinterMaintenanceUpdate`:
  /// `custom_interval_hours`, `custom_interval_type`, `enabled`), `DELETE`
  /// (unassign a custom type from the printer). Requires update/delete
  /// permission.
  static String maintenanceItem(int itemId) =>
      '$apiPrefix/maintenance/items/$itemId';

  /// Assign a maintenance type to a printer (`POST`, no body) — needed for
  /// custom types to appear on that printer.
  static String maintenanceAssign(int printerId, int typeId) =>
      '$apiPrefix/maintenance/printers/$printerId/assign/$typeId';

  /// Mark task as performed (reset counter). Body
  /// `{"notes": string?}`. Requires control permission (missing → 403).
  static String maintenancePerform(int itemId) =>
      '$apiPrefix/maintenance/items/$itemId/perform';

  /// Task execution history (`MaintenanceHistoryResponse[]`).
  static String maintenanceHistory(int itemId) =>
      '$apiPrefix/maintenance/items/$itemId/history';

  /// A printer's maintenance log, newest first (`MaintenanceLogPage`): `GET`
  /// with `limit` (1..500, default 50) and `offset`; `DELETE` with
  /// `older_than_days` (1..36500) removes the entries older than that and answers
  /// `{deleted}`. Since server 1.3.2 (#3557).
  static String maintenancePrinterLog(int printerId) =>
      '$apiPrefix/maintenance/printers/$printerId/log';

  /// `GET` — that printer's log as CSV.
  static String maintenancePrinterLogExport(int printerId) =>
      '$apiPrefix/maintenance/printers/$printerId/log/export';

  /// `DELETE` with `older_than_days`: the cleanup across every printer the
  /// caller may see (`{deleted}`). Needs `maintenance:delete`, which no API key
  /// scope but `can_manage_maintenance` carries.
  static const maintenanceLog = '$apiPrefix/maintenance/log';

  /// `GET` — the log of every printer the caller may see, as CSV.
  static const maintenanceLogExport = '$apiPrefix/maintenance/log/export';

  /// `DELETE` — one entry of the log. The task's last reset stays as it is.
  static String maintenanceLogEntry(int entryId) =>
      '$apiPrefix/maintenance/log/$entryId';

  // --- Filaments: spool inventory ---
  //
  // Two backends under common interface (see [SpoolInventorySource]):
  // native `/inventory/*` (default) and Spoolman `/spoolman/inventory/*`.
  // Trailing slash NOT required — routes are at full path without slash.

  /// List spools. Query: `include_archived=true|false`. Also `POST` —
  /// create spool (body `SpoolCreate`, returns `SpoolResponse`).
  static const inventorySpools = '$apiPrefix/inventory/spools';

  /// `GET ?slicer_filament=` — the nozzle temperature range that preset
  /// carries (#3769), all null when it cannot be told. Absent on older servers.
  static const inventoryPresetNozzleRange =
      '$apiPrefix/inventory/preset-nozzle-range';

  /// Bulk-create identical spools ("restock"). `POST` body
  /// `SpoolBulkCreate` (`{spool: SpoolCreate, quantity: 1..100}`), returns
  /// `SpoolResponse[]`.
  static const inventorySpoolsBulk = '$apiPrefix/inventory/spools/bulk';

  // --- Bulk operations on a selection (server 0.2.5b1 and newer) ---
  //
  // All `POST`, all take `{ids: [int]}` — capped at 500 server-side, so the
  // client chunks — except [inventorySpoolsResetConsumedCounterBulk], whose key
  // is `spool_ids`. An unknown id is reported in the response body, never as a
  // 404, so a 404 here means one thing only: the server predates the routes.
  // Response shapes differ per backend and are normalized in `BulkOutcome`.

  /// Apply one partial `SpoolUpdate` to every listed spool. Body
  /// `{ids: [int], update: {…}}`, response `{updated, not_found}`.
  static const inventorySpoolsBulkUpdate =
      '$apiPrefix/inventory/spools/bulk-update';

  /// Response `{deleted, not_found}`.
  static const inventorySpoolsBulkDelete =
      '$apiPrefix/inventory/spools/bulk-delete';

  /// Response `{archived, already_archived, not_found}`.
  static const inventorySpoolsBulkArchive =
      '$apiPrefix/inventory/spools/bulk-archive';

  /// Response `{restored, already_active, not_found}`.
  static const inventorySpoolsBulkRestore =
      '$apiPrefix/inventory/spools/bulk-restore';

  /// Body `{spool_ids: [int]}` (not `ids`), response `{reset}` — the count of
  /// spools the server found, so it cannot report a partial failure.
  static const inventorySpoolsResetConsumedCounterBulk =
      '$apiPrefix/inventory/spools/reset-consumed-counter-bulk';

  /// Single spool: `GET` (details), `PATCH` (edit, body `SpoolUpdate`),
  /// `DELETE` (permanent deletion). Writes require permission on key (→ 403).
  static String inventorySpool(int spoolId) =>
      '$apiPrefix/inventory/spools/$spoolId';

  /// Archive spool (`POST`, no body). Reverse: [inventorySpoolRestore].
  static String inventorySpoolArchive(int spoolId) =>
      '$apiPrefix/inventory/spools/$spoolId/archive';

  /// Restore archived spool (`POST`, no body).
  static String inventorySpoolRestore(int spoolId) =>
      '$apiPrefix/inventory/spools/$spoolId/restore';

  /// Reset the "Total Consumed" counter (`POST`, no body). Stamps
  /// `weight_used_baseline = weight_used`, so remaining is preserved and
  /// `weight_locked` is left alone — the spool keeps taking AMS auto-sync.
  static String inventorySpoolResetConsumedCounter(int spoolId) =>
      '$apiPrefix/inventory/spools/$spoolId/reset-consumed-counter';

  /// The pre-0.2.5 name of [inventorySpoolResetConsumedCounter], kept for
  /// servers older than the rename (issue #1644). Try the current path first
  /// and fall back here on 404 — the two never coexist.
  static String inventorySpoolResetUsage(int spoolId) =>
      '$apiPrefix/inventory/spools/$spoolId/reset-usage';

  /// Spool usage history (`SpoolUsageHistoryResponse[]`).
  static String inventorySpoolUsage(int spoolId) =>
      '$apiPrefix/inventory/spools/$spoolId/usage';

  /// Spool-to-AMS-slot assignments (`SpoolAssignmentResponse[]`). Also
  /// `POST` — assign spool (body `SpoolAssignmentCreate`).
  static const inventoryAssignments = '$apiPrefix/inventory/assignments';

  /// Unassign spool from slot (`DELETE`) — key is triple (printer, AMS unit,
  /// tray). External spool: `amsId=255`, `trayId` 0=left/1=right.
  static String inventoryAssignment(int printerId, int amsId, int trayId) =>
      '$apiPrefix/inventory/assignments/$printerId/$amsId/$trayId';

  /// Create a spool from what an AMS slot currently holds and assign it there
  /// in the same call (`POST`, body `{printer_id, ams_id, tray_id}`, response
  /// `SpoolResponse`). Server-side the slot must hold a readable RFID tag —
  /// without one there is no stable identity and every confirm would make a
  /// duplicate, so it answers 400.
  static const inventorySpoolFromSlot = '$apiPrefix/inventory/spools/from-slot';

  // --- Spool form reference data (Phase 2) ---

  /// Spool core weight catalog (`CatalogEntryResponse[]`: id/name/weight/
  /// is_default) — for "Empty Spool Weight" field.
  static const inventoryCatalog = '$apiPrefix/inventory/catalog';

  /// Filament color database (`ColorEntryResponse[]`: manufacturer/color_name/
  /// hex_color/material/extra_colors/effect_type/is_default) — color picker.
  /// Material/brand dropdown source is existing [filamentCatalog].
  static const inventoryColors = '$apiPrefix/inventory/colors';

  /// Storage-location catalog (`LocationResponse[]`: id/name/spool_count/...).
  /// Drives the spool location picker. A spool create/update that sends a
  /// free-text `storage_location` auto-creates the matching catalog entry
  /// server-side, so the app doesn't need to POST here to "add" a location.
  static const inventoryLocations = '$apiPrefix/inventory/locations';

  /// Spool K calibration profiles (`SpoolKProfileResponse[]`). `PUT` replaces
  /// entire list (body `SpoolKProfileBase[]`). PA Profile tab.
  static String inventorySpoolKProfiles(int spoolId) =>
      '$apiPrefix/inventory/spools/$spoolId/k-profiles';

  /// Per-printer-model slicer preset overrides for one spool
  /// (`SpoolFilamentPresetResponse[]`, server 1.2.5.4). `PUT` replaces the whole
  /// list (body `SpoolFilamentPresetBase[]`), so an empty list is how the last
  /// override is cleared — and why a caller that could not read the current
  /// rows must not write.
  static String inventorySpoolFilamentPresets(int spoolId) =>
      '$apiPrefix/inventory/spools/$spoolId/filament-presets';

  /// Profile defaults (#1326), shared by both inventory backends: `GET` lists
  /// them, `PUT` creates or replaces the one for the product in the body — the
  /// whole of it, K profiles included.
  static const inventoryProfileDefaults =
      '$apiPrefix/inventory/profile-defaults';

  /// What a new spool of a product starts with (`ResolvedProfileDefault | null`):
  /// query `material` (required), `brand`, `subtype`, `color_name`.
  static const inventoryProfileDefaultsResolve =
      '$apiPrefix/inventory/profile-defaults/resolve';

  /// `DELETE` — spools that already got its profiles keep them.
  static String inventoryProfileDefault(int id) =>
      '$apiPrefix/inventory/profile-defaults/$id';

  /// `POST` — fills in what active built-in spools of the product lack.
  static String inventoryProfileDefaultApply(int id) =>
      '$apiPrefix/inventory/profile-defaults/$id/apply';

  /// Spoolman twin of [inventoryProfileDefaultApply]: the only profile-default
  /// route whose answer depends on which inventory is live.
  static String spoolmanProfileDefaultApply(int id) =>
      '$apiPrefix/spoolman/inventory/profile-defaults/$id/apply';

  /// Supplier master list (`SupplierResponse[]`, server #2988) — `POST` here,
  /// `PATCH`/`DELETE` on [inventorySupplier]. The same list in Spoolman mode:
  /// the server keeps suppliers Bambuddy-side for both inventories.
  static const inventorySuppliers = '$apiPrefix/inventory/suppliers';

  static String inventorySupplier(int supplierId) =>
      '$apiPrefix/inventory/suppliers/$supplierId';

  /// Stock, consumption and cost per purchase-source supplier
  /// (`SupplierStats[]`). `date_from`/`date_to` narrow the usage half only.
  static const inventorySupplierStats = '$apiPrefix/inventory/stats/suppliers';

  /// Stock, consumption and cost per material number (`MaterialNumberStats[]`,
  /// server #2870), heaviest consumer first. `date_from`/`date_to` narrow the
  /// usage half only. Reads the built-in spool table, so Spoolman has no twin.
  static const inventoryMaterialNumberStats =
      '$apiPrefix/inventory/stats/material-numbers';

  /// One spool's supplier assignments. `PUT` only — there is no `GET` on the
  /// built-in side, the rows ride on `SpoolResponse.suppliers` — and it
  /// replaces the whole list.
  static String inventorySpoolSuppliers(int spoolId) =>
      '$apiPrefix/inventory/spools/$spoolId/suppliers';

  /// Render spool labels as a PDF stream (`POST`, body
  /// `{spool_ids:[int], template:str, monochrome:bool}`). Response is the raw
  /// PDF, not JSON — fetch with `ResponseType.bytes`. Server caps the batch at
  /// 500 ids and 404s if any id is unknown.
  static const inventoryLabels = '$apiPrefix/inventory/labels';

  /// The server's own label printer (#3612): `202 {job_id, total}`, then
  /// [labelPrintJob]. `inventory:update`, as a print uses up tape.
  static const inventoryLabelsPrint = '$inventoryLabels/print';
  static const projectLabelsPrint = '$apiPrefix/projects/labels/print';

  /// `{id, state, total, printed, error}`, kept 15 minutes after it ends.
  static String labelPrintJob(String id) => '$apiPrefix/labels/print-jobs/$id';

  /// Prints a small label with the values sent, saved or not.
  /// `settings:update`.
  static const labelPrinterTest = '$apiPrefix/settings/label-printer/test';

  /// Saved custom label sheets (`LabelTemplateResponse[]`, server #3296) —
  /// `POST` here, `PUT`/`DELETE` on [labelTemplate]. One list for both
  /// inventory backends, and everyone on the install sees it.
  static const labelTemplates = '$apiPrefix/label-templates';

  static String labelTemplate(int id) => '$apiPrefix/label-templates/$id';

  // --- Home Assistant sensors bound to a storage location (server #2827) ---

  /// Every configured binding (`LocationHASensorResponse[]`), optionally one
  /// location's with `?location_id=`.
  ///
  /// The trailing slash is the route as declared: `location_ha_sensors.py`
  /// registers only `"/"`, so the bare path is a 307 to this one — which Dio
  /// follows, but only after a wasted round trip.
  static const locationHaSensors = '$apiPrefix/location-ha-sensors/';

  /// Live state of one location's card-visible sensors
  /// (`LocationHASensorReading[]`), served from the server's poll cache.
  static String locationHaSensorReadings(int locationId) =>
      '$apiPrefix/location-ha-sensors/by-location/$locationId/readings';

  // --- Printer locations (server #2962) ---

  /// The managed list (`PrinterLocationResponse[]`): `GET` lists, `POST`
  /// creates, `PATCH` renames and/or restyles the one named in the body. The
  /// trailing slash is the declared route (`printer_locations.py`).
  ///
  /// No path carries a name, because a location name is free text: `PATCH`,
  /// delete and assign all take it in the body.
  static const printerLocations = '$apiPrefix/printer-locations/';

  /// `POST {names:[…]}` — deletes locations; their printers end up with none.
  static const printerLocationsDelete = '$apiPrefix/printer-locations/delete';

  /// `POST {printer_ids:[…], location}` — moves printers in one transaction,
  /// out of any location with `location: null`.
  static const printerLocationsAssign = '$apiPrefix/printer-locations/assign';

  // Backend Spoolman (drop-in replacement — different data shape).

  /// `GET` → `{enabled, connected, url}`. Decides which of the two inventory
  /// backends the app talks to (`detectInventoryBackend`); `connected` is a live
  /// health check of Spoolman, not part of that decision.
  static const spoolmanStatus = '$apiPrefix/spoolman/status';
  static const spoolmanSpools = '$apiPrefix/spoolman/inventory/spools';

  /// `GET` → `{linked: {TAG: {id, remaining_weight, filament_weight}}}`: every
  /// non-archived Spoolman spool with an `extra.tag`, keyed by the tag in
  /// upper case (`routes/spoolman.py::get_linked_spools`). The web reads a
  /// slot's fill from it first. Its `filament_weight` is null where Spoolman
  /// knows no net weight; the inventory routes give such a spool 1000
  /// (`_spoolman_helpers.py::_map_spoolman_spool`).
  static const spoolmanLinkedSpools = '$apiPrefix/spoolman/spools/linked';
  static const spoolmanSpoolsBulk = '$apiPrefix/spoolman/inventory/spools/bulk';
  static String spoolmanSpool(int spoolId) =>
      '$apiPrefix/spoolman/inventory/spools/$spoolId';
  static String spoolmanSpoolArchive(int spoolId) =>
      '$apiPrefix/spoolman/inventory/spools/$spoolId/archive';
  static String spoolmanSpoolRestore(int spoolId) =>
      '$apiPrefix/spoolman/inventory/spools/$spoolId/restore';
  static String spoolmanSpoolResetConsumedCounter(int spoolId) =>
      '$apiPrefix/spoolman/inventory/spools/$spoolId/reset-consumed-counter';

  /// Spoolman twin of [inventorySpoolUsage]: the per-print charges Bambuddy
  /// recorded against a Spoolman spool (`SpoolUsageHistoryResponse[]`). Newer
  /// servers only (1.3.1); older ones answer 404.
  static String spoolmanSpoolUsage(int spoolId) =>
      '$apiPrefix/spoolman/inventory/spools/$spoolId/usage';

  /// Pre-rename twin of [spoolmanSpoolResetConsumedCounter] — see
  /// [inventorySpoolResetUsage].
  static String spoolmanSpoolResetUsage(int spoolId) =>
      '$apiPrefix/spoolman/inventory/spools/$spoolId/reset-usage';

  /// Spoolman twins of the native bulk routes. Same request bodies; the
  /// responses report per-spool failures as `{errors: [{id, status, detail}]}`
  /// instead of native's `not_found` / `already_*` lists, because the backend
  /// loops the per-spool proxy calls rather than one SQL statement.
  static const spoolmanSpoolsBulkUpdate =
      '$apiPrefix/spoolman/inventory/spools/bulk-update';
  static const spoolmanSpoolsBulkDelete =
      '$apiPrefix/spoolman/inventory/spools/bulk-delete';
  static const spoolmanSpoolsBulkArchive =
      '$apiPrefix/spoolman/inventory/spools/bulk-archive';
  static const spoolmanSpoolsBulkRestore =
      '$apiPrefix/spoolman/inventory/spools/bulk-restore';
  static const spoolmanSpoolsResetConsumedCounterBulk =
      '$apiPrefix/spoolman/inventory/spools/reset-consumed-counter-bulk';
  static const spoolmanAssignments =
      '$apiPrefix/spoolman/inventory/slot-assignments/all';

  /// Spoolman counterpart of [inventorySpoolFromSlot]. Like [spoolmanLabels]
  /// it does NOT live under `/spoolman/inventory/`, and unlike every other
  /// inventory write it is gated on `filaments:update`, which no API key may
  /// hold — a key-authenticated session gets 403 here whatever its scopes.
  static const spoolmanSpoolFromSlot = '$apiPrefix/spoolman/spools/from-slot';

  /// Spoolman's answer to the native `POST /inventory/assignments` (`POST`,
  /// body `{spoolman_spool_id, printer_id, ams_id, tray_id}`): keyed on the
  /// slot, so a spool without RFID can be assigned too — what the web assign
  /// dialog sends. Gated on `inventory:update`, which an API key can hold.
  static const spoolmanSlotAssignment =
      '$apiPrefix/spoolman/inventory/slot-assignments';

  /// Takes a spool off its slot (`DELETE`). Keyed on the spool, not the slot —
  /// every ledger row for it goes (`spoolman_inventory.py::unassign_spoolman_slot`).
  static String spoolmanSlotUnassignment(int spoolId) =>
      '$apiPrefix/spoolman/inventory/slot-assignments/$spoolId';

  /// Spoolman counterpart of [inventoryLabels]. Note the path is NOT under
  /// `/spoolman/inventory/` — the label routes live at `/spoolman/labels`.
  static const spoolmanLabels = '$apiPrefix/spoolman/labels';
  static const spoolmanLabelsPrint = '$spoolmanLabels/print';

  /// Spoolman counterpart of [inventorySpoolFilamentPresets]. Spoolman owns the
  /// spool, bambuddy owns the override rows, so they are stored locally and
  /// keyed by the remote spool id — same body, same replace semantics.
  static String spoolmanSpoolFilamentPresets(int spoolId) =>
      '$apiPrefix/spoolman/inventory/spools/$spoolId/filament-presets';

  /// Spoolman counterpart of [inventorySpoolSuppliers]: rows stored
  /// Bambuddy-side and keyed by the remote spool id, same body.
  static String spoolmanSpoolSuppliers(int spoolId) =>
      '$apiPrefix/spoolman/inventory/spools/$spoolId/suppliers';

  // Filament catalog (definitions/profiles — `FilamentResponse[]`).
  static const filamentCatalog = '$apiPrefix/filament-catalog/';

  // --- Firmware ---

  /// Firmware for entire farm in one call (`FirmwareUpdatesResponse`:
  /// `{updates:[FirmwareUpdateInfo], updates_available:int}`).
  static const firmwareUpdates = '$apiPrefix/firmware/updates';

  /// Firmware for one printer (`FirmwareUpdateInfo`).
  static String firmwareUpdate(int printerId) =>
      '$apiPrefix/firmware/updates/$printerId';

  // Below for FUTURE — firmware update execution (not yet used in UI).

  /// Probe before firmware upload (`FirmwareUploadPrepareResponse`).
  static String firmwarePrepare(int printerId) =>
      '$apiPrefix/firmware/updates/$printerId/prepare';

  /// Start firmware upload (`FirmwareUploadStartResponse`). Query: `version`.
  /// Requires control permission on API key (missing → 403).
  static String firmwareUpload(int printerId) =>
      '$apiPrefix/firmware/updates/$printerId/upload';

  /// Firmware upload progress (`FirmwareUploadStatusResponse`).
  static String firmwareUploadStatus(int printerId) =>
      '$apiPrefix/firmware/updates/$printerId/upload/status';

  // --- File manager / library ---
  //
  // Print files (3mf/gcode/stl…) organized in folder tree. Auth via header
  // (X-API-Key / Bearer) — except thumbnail, which (like archive cover)
  // goes via `?token=` media token.

  /// File list. Query (all optional): `folder_id` (null = root level when
  /// `include_root=true`), `project_id`, `include_root` (default true).
  /// Returns `FileListResponse[]`. Also `POST` — file upload
  /// (multipart, query `folder_id` + `generate_stl_thumbnails`).
  static const libraryFiles = '$apiPrefix/library/files';

  /// The file's own bytes (`GET`).
  static String libraryFileDownload(int fileId) =>
      '$apiPrefix/library/files/$fileId/download';

  /// The un-sliced project an archive was made from (`GET`), where it kept one.
  static String archiveSourceFile(int archiveId) =>
      '$apiPrefix/archives/$archiveId/source';

  /// Single file: `GET` (details), `PUT` (edit `FileUpdate`:
  /// filename/folder_id/notes, and `external_url` from #3077 — `""` clears
  /// it, `null` leaves it), `DELETE` (to trash).
  static String libraryFile(int fileId) => '$apiPrefix/library/files/$fileId';

  /// Photos of the printed result (#3077): `POST` multipart `file` (.jpg,
  /// .jpeg, .png, .webp, at most 10 MB — 400 / 413 otherwise). Answers
  /// `{filename, photos}`. `library.py::upload_file_photo`.
  static String libraryFilePhotos(int fileId) =>
      '$apiPrefix/library/files/$fileId/photos';

  /// One photo: `GET` via `?token=` ([mediaToken]) like
  /// [libraryFileThumbnail], `DELETE` with the Bearer header (answers
  /// `{photos}`). [filename] comes from the file's `photos` list; the server
  /// serves nothing that is not on it.
  static String libraryFilePhoto(int fileId, String filename) {
    final name = Uri.encodeComponent(filename);
    return '$apiPrefix/library/files/$fileId/photos/$name';
  }

  /// File thumbnail — authenticated via `?token=` ([mediaToken]), NOT the
  /// Bearer header, similar to [archiveThumbnail].
  static String libraryFileThumbnail(int fileId) =>
      '$apiPrefix/library/files/$fileId/thumbnail';

  /// The file's G-code as `text/plain`: a `.gcode` served as it is, a
  /// `.gcode.3mf` unzipped first (`library.py::get_gcode`).
  ///
  /// Takes no plate: the server returns the **first** `.gcode` in the archive
  /// whatever is asked, so a multi-plate sliced file always previews plate 1.
  static String libraryFileGcode(int fileId) =>
      '$apiPrefix/library/files/$fileId/gcode';

  /// Move files to folder (`POST`, body `FileMoveRequest`:
  /// `{file_ids, folder_id}`; `folder_id=null` = root).
  static const libraryFilesMove = '$apiPrefix/library/files/move';

  /// Add files to queue (`POST`, body `AddToQueueRequest`:
  /// `{file_ids}`).
  static const libraryFilesAddToQueue = '$apiPrefix/library/files/add-to-queue';

  /// Bulk delete to trash (`POST`, body `BulkDeleteRequest`:
  /// `{file_ids, folder_ids}`).
  static const libraryBulkDelete = '$apiPrefix/library/bulk-delete';

  /// Folder tree (`FolderTreeItem[]`, nested via `children`).
  /// Also `POST` — create folder (`FolderCreate`: name/parent_id…).
  static const libraryFolders = '$apiPrefix/library/folders';

  /// Single folder: `PUT` (edit `FolderUpdate`: name/parent_id),
  /// `DELETE` (delete folder and contents).
  static String libraryFolder(int folderId) =>
      '$apiPrefix/library/folders/$folderId';

  /// Library statistics (file/folder count, size, free space).
  static const libraryStats = '$apiPrefix/library/stats';

  // --- Library tags ---

  /// Tag catalog (`TagResponse[]`, alphabetical, with `file_count`).
  /// Also `POST` — create tag (`TagCreate`: name); `409` on a
  /// case-insensitive duplicate.
  static const libraryTags = '$apiPrefix/library/tags';

  /// Single tag: `PATCH` (rename `TagUpdate`: name, `409` on duplicate),
  /// `DELETE` (drops the tag; files themselves are untouched).
  static String libraryTag(int tagId) => '$apiPrefix/library/tags/$tagId';

  /// Add / remove / replace tags across files (`POST`, body
  /// `{file_ids, tag_ids, action}` → `TagBulkAssignResponse`).
  static const libraryTagsBulkAssign = '$apiPrefix/library/tags/bulk-assign';

  // --- 3D Filament Profiles (server #2981) ---

  static const threedfpStatus = '$apiPrefix/threedfp/status';
  static const threedfpAccount = '$apiPrefix/threedfp/account';
  static const threedfpDeviceStart = '$apiPrefix/threedfp/device/start';
  static const threedfpDevicePoll = '$apiPrefix/threedfp/device/poll';
  static const threedfpDisconnect = '$apiPrefix/threedfp/disconnect';

  /// `GET ?q=` — a barcode, a filament id or a link to a filament's page.
  static const threedfpLookup = '$apiPrefix/threedfp/lookup';
  static String threedfpFilament(int id) => '$apiPrefix/threedfp/filaments/$id';

  /// `GET`/`PUT {filament_id}`. A Spoolman spool's id is Spoolman's own.
  static String threedfpSpoolLink({
    required bool spoolman,
    required int spoolId,
  }) =>
      '$apiPrefix/threedfp/spool-links/'
      '${spoolman ? 'spoolman' : 'inventory'}/$spoolId';

  // --- Library variant groups (server #671) ---
  //
  // The same job sliced for different printer models, grouped so a queue item
  // can offer them as alternatives and take whichever printer frees up first.
  // **Gated from 1.2.5.7**; a server without it 404s every path here.

  /// Create a group (`POST`, body `{members:[{library_file_id, target_model?}],
  /// name?}` → `VariantGroupResponse`). Minimum two members: a group of one
  /// expresses no choice and is refused. Member order is the priority order.
  ///
  /// `target_model` is normally omitted and read from the file's own
  /// `sliced_for_model`; send it only for a legacy 3MF that declares none.
  static const libraryVariantGroups = '$apiPrefix/library/variant-groups';

  /// One group: `GET` (with members), `PATCH` (body `{name?,
  /// member_file_ids?}` — a partial `member_file_ids` is rejected rather than
  /// guessing, so send the full current membership), `DELETE` (ungroups; the
  /// files themselves are untouched).
  static String libraryVariantGroup(int groupId) =>
      '$apiPrefix/library/variant-groups/$groupId';

  /// Add a member (`POST`, body `{library_file_id, target_model?}`).
  static String libraryVariantGroupMembers(int groupId) =>
      '$apiPrefix/library/variant-groups/$groupId/members';

  /// Remove one member (`DELETE`, 204). Removing the second-to-last member
  /// **dissolves the whole group** server-side
  /// (`library_variants.py::_dissolve_if_too_small`) — a one-member group is
  /// not a choice. So the caller must refresh the other file's state too, not
  /// just this one's.
  static String libraryVariantGroupMember(int groupId, int fileId) =>
      '$apiPrefix/library/variant-groups/$groupId/members/$fileId';

  // --- Library trash ---

  /// Trash file list (`TrashListResponse`: items/total/retention_days).
  /// Also `DELETE` — empty trash (`EmptyTrashResponse`).
  static const libraryTrash = '$apiPrefix/library/trash';

  /// Restore file from trash (`POST`, no body).
  static String libraryTrashRestore(int fileId) =>
      '$apiPrefix/library/trash/$fileId/restore';

  /// Permanently delete file from trash (`DELETE`).
  static String libraryTrashItem(int fileId) =>
      '$apiPrefix/library/trash/$fileId';

  // --- AI failure detection (Obico #1546, OctoEverywhere #3169) ---
  //
  // Two providers, one at a time (`routes/settings.py` refuses both enabled).
  // Each has a `printer-status` made for the printer cards: no configuration,
  // so `printers:read` (an API key's `can_read_status`) is enough, narrowed to
  // the printers the caller may see. A server from before a provider 404s its
  // route: Obico's is there from 1.2.5.2 (1.2.5 has `/obico/status` only, which
  // wants `settings:read`), OctoEverywhere's from 1.3.0. The rest of both
  // routers is settings, left to the web.

  /// `GET` → `{enabled, monitored_printers, per_printer, last_error}`; an entry
  /// of `per_printer` is `{class, frame_count, score, error}`.
  static const obicoPrinterStatus = '$apiPrefix/obico/printer-status';

  /// `GET` → the same envelope plus `last_error_code`; an entry carries
  /// `print_quality` (1 to 10, null before the first result) instead of
  /// `score`, and `error_code`.
  static const octoEverywherePrinterStatus =
      '$apiPrefix/octoeverywhere/printer-status';

  // --- Manyfold (#1471, server dev from 2026-10-04) ---
  //
  // A self-hosted model library, browsed through the server; nothing is
  // mirrored. An older server 404s the whole family. Failures Manyfold causes
  // answer `{"detail": {"code": "manyfold_…", "message"}}` with 409 (not set
  // up), 404 (model or file gone) or 502 — never 401/403, which stay Bambuddy's
  // own refusals (`routes/manyfold.py::_map_error`).

  /// `GET` → `{configured, url}`. `manyfold:view`, which an API key's
  /// `can_read_status` covers.
  static const manyfoldStatus = '$apiPrefix/manyfold/status';

  /// `GET ?q=&page=` → one page of `{id, name}`. `q` is Manyfold's own search
  /// syntax (capped at 200 chars server-side).
  static const manyfoldModels = '$apiPrefix/manyfold/models';

  /// `GET` → the model and its files, each with the library file an earlier
  /// import made.
  static String manyfoldModel(String id) => '$apiPrefix/manyfold/models/$id';

  /// `GET` → image bytes; 404 for a model without one. Behind the normal auth,
  /// not the media token, so it is fetched rather than given to an image URL.
  static String manyfoldPreview(String id) =>
      '$apiPrefix/manyfold/models/$id/preview';

  /// `POST {model_id, file_id, folder_id?}` → `{library_file_id, filename,
  /// folder_id, was_existing}`. `manyfold:import` (a key's
  /// `can_manage_library`). No folder files it under a top-level "Manyfold"
  /// folder, created on first use.
  static const manyfoldImport = '$apiPrefix/manyfold/import';

  /// `GET` (`settings:read`) → `{url, client_id, has_client_secret,
  /// configured}`; `PUT {url, client_id, client_secret?}` stores it and
  /// `DELETE` forgets it (`settings:update`, never an API key). An empty
  /// secret keeps the stored one.
  static const manyfoldConfig = '$apiPrefix/manyfold/config';

  /// `POST {url, client_id, client_secret?}` → `{model_count}`; stores
  /// nothing. `settings:update`.
  static const manyfoldConfigTest = '$apiPrefix/manyfold/config/test';

  // --- Announcements (server 1.2.5.7 and the 1.2.6 dailies, 5eb37cd4) ---
  //
  // Messages from the Bambuddy maintainers, which the server pulls from a
  // signed feed. Not a permission gate but `_may_see`: an admin, everyone
  // signed in once `announcements_all_users` is on, anyone with auth off — and
  // never an API key, which is answered `visible: false` rather than 403. An
  // older server 404s both.

  /// `GET` → `{visible, announcements: [{id, level, texts, link_url,
  /// published_at, expires_at, archived, read}]}`, newest first.
  static const announcements = '$apiPrefix/announcements';

  /// `POST`, no body → 204. 404 for an unknown id, and for every id when this
  /// session may not see announcements.
  static String announcementRead(String id) =>
      '$apiPrefix/announcements/$id/read';

  // --- External links (the web's sidebar apps) ---
  //
  // Read only here. `PUT /external-links/badge` is for the app a link points
  // at, to report its own count (`can_send_notifications`); this app is never
  // that app. Reading is `external_links:read`, which an API key holds as
  // `can_read_status`; every write is outside the key scope allowlist.

  /// `GET` → `[{id, name, url, icon, custom_icon, open_in_new_tab, sort_order,
  /// badge_count}]` in `sort_order`. `badge_count` is `null` unless the app
  /// behind the link reported within ten minutes. 403 without the permission;
  /// an older server may not have the route.
  static const externalLinks = '$apiPrefix/external-links/';

  /// `GET` (image, auth via `?token=` [mediaToken]) the uploaded picture; 404
  /// for a link without one. The format is whatever was uploaded, SVG included.
  static String externalLinkIcon(int id) =>
      '$apiPrefix/external-links/$id/icon';

  // --- SpoolBuddy ---

  /// `GET` → the registered kiosks (`DeviceResponse`), `inventory:read`.
  static const spoolbuddyDevices = '$apiPrefix/spoolbuddy/devices';

  /// `PUT {scan_start_weight}`, `inventory:update`; 404 for an unknown device.
  static String spoolbuddyDeviceScale(String deviceId) =>
      '$spoolbuddyDevices/${Uri.encodeComponent(deviceId)}/scale';

  // --- MakerWorld + Bambu Cloud ---

  /// MakerWorld integration status (`GET`): `{has_cloud_token, can_download}`.
  /// `can_download=false` → missing/invalid Bambu cloud token, download
  /// unavailable (user must log in — see [cloudLogin]).
  static const makerworldStatus = '$apiPrefix/makerworld/status';

  /// Resolve any MakerWorld model URL (`POST`, body `{url}`)
  /// → `MakerWorldResolvedModel` (design + list of instances/plates).
  /// Does not require cloud token — works logged out too.
  static const makerworldResolve = '$apiPrefix/makerworld/resolve';

  /// Import (download) instance to library (`POST`, body
  /// `{model_id, profile_id?, folder_id?}`) → `MakerWorldImportResponse`.
  /// Requires valid Bambu cloud token (otherwise error).
  static const makerworldImport = '$apiPrefix/makerworld/import';

  /// Recent MakerWorld imports (`GET`, query `limit`).
  static const makerworldRecentImports = '$apiPrefix/makerworld/recent-imports';

  /// MakerWorld thumbnail proxy (`GET`, query `url=<cover URL>`). Public
  /// — no auth; used directly by `Image.network`.
  static const makerworldThumbnail = '$apiPrefix/makerworld/thumbnail';

  /// Bambu Cloud login status (`GET`): `{is_authenticated, email?, region?}`.
  static const cloudStatus = '$apiPrefix/cloud/status';

  /// Bambu Cloud login (`POST`, body `{email, password, region}`)
  /// → `CloudLoginResponse`. `needs_verification=true` → send code via
  /// [cloudVerify].
  static const cloudLogin = '$apiPrefix/cloud/login';

  /// Verify 2FA/OTP code (`POST`, body `{email, code, tfa_key?, region}`).
  static const cloudVerify = '$apiPrefix/cloud/verify';

  /// Bambu Cloud logout (`POST`, no body).
  static const cloudLogout = '$apiPrefix/cloud/logout';

  /// Slicer presets stored in the user's Bambu Cloud account (`GET`) —
  /// `{filament: [...], printer: [...], process: [...]}`, each entry a
  /// `SlicerSetting` with `setting_id`/`name`/`is_custom`. **401 when no cloud
  /// login exists**, which is a normal answer here: the filament picker falls
  /// back to [cloudBuiltinFilaments] plus the local presets.
  static const cloudSettings = '$apiPrefix/cloud/settings';

  /// One cloud preset in full (`GET`). Read for a custom preset's own
  /// `filament_id`, which is what the printer needs and what the id in the list
  /// is not. Never substitute the response's `base_id`: that is the generic the
  /// preset inherits from, and using it makes the slicer resolve the slot back
  /// to "Generic …" (bambuddy #1053).
  static String cloudSettingDetail(String settingId) =>
      '$apiPrefix/cloud/settings/$settingId';

  /// Bambu's built-in filament table (`GET`) — `[{filament_id, name}]`. Static
  /// and needs no cloud login (only `filaments:read`), which makes it the floor
  /// the filament picker always has.
  static const cloudBuiltinFilaments = '$apiPrefix/cloud/builtin-filaments';

  /// `GET` → `{filament_id: name}` for the user's own cloud presets,
  /// which the built-in table cannot name. Needs a cloud login: without one
  /// the answer is an error, and the built-in names are all there is.
  static const cloudFilamentIdMap = '$apiPrefix/cloud/filament-id-map';

  /// `POST` a JSON list of filament ids (`tray_info_idx`) → `{id: {name, k}}`, one
  /// entry for **every** id asked, with an empty `name` where nothing resolved. The
  /// server looks in its cache, then the caller's Bambu Cloud presets, then the
  /// imported profiles, then the built-in table, so without a cloud login the answer
  /// is still 200. An API key needs the cloud scope (403 without it, 401 for a key
  /// that predates per-user ownership). This is the web's `cloudInfo` (`PrintersPage`).
  static const cloudFilamentInfo = '$apiPrefix/cloud/filament-info';

  /// `GET` → the colour catalogue, `{colors: {hex: name}, by_material:
  /// {"material|hex": name}}`. Not gated on an inventory permission:
  /// every view that names a sliced colour needs it (`routes/inventory.py`).
  static const inventoryColorMap = '$apiPrefix/inventory/colors/map';

  /// `GET ?hex=&material=` → `{color_name}`, null when the catalogue has no
  /// such hex. The material picks between colours sharing one hex.
  static const inventoryColorByMaterial =
      '$apiPrefix/inventory/colors/by-material';

  /// Presets imported from a slicer bundle (`GET`) — same grouping as
  /// [cloudSettings], entries carry `filament_type`, `nozzle_temp_min/max` and
  /// a JSON-encoded `compatible_printers` string. Gated on `settings:read`, so
  /// a narrow key can be refused this tier while still having the other two.
  static const localPresets = '$apiPrefix/local-presets/';

  /// Bambu's model registry (`GET`) — `{"Bambu Lab X1 Carbon": "X1C", …}`.
  /// Static reference data, no auth. Maps the long names that appear inside
  /// preset names to the short codes `Printer.model` uses.
  static const slicerPrinterModels = '$apiPrefix/slicer/printer-models';

  /// What the connected printers have loaded (`GET`, server #3172, 1.2.6 dailies
  /// from 2026-10-04): every printer online now with its AMS units, external
  /// holders and the profile saved per slot, limited to the caller's printers.
  /// Needs `library:upload` and `printers:read`. An older server answers 404.
  static const slicerLoadedSpools = '$apiPrefix/slicer/loaded-spools';

  // --- Projects ---
  //
  // Group prints (archives + queue) toward a goal: stats, BOM, timeline,
  // attachments, cover image, templates and a parent/child hierarchy.

  /// List projects (`ProjectListResponse[]`). Query: `status` (optional).
  /// Also `POST` — create project (body `ProjectCreate`). Trailing slash
  /// required (FastAPI), similar to `/printers/`.
  static const projects = '$apiPrefix/projects/';

  /// Project templates (`ProjectListResponse[]`, `is_template=true`).
  static const projectsTemplates = '$apiPrefix/projects/templates';

  /// Create project from template (`POST`). Query `name` (new project name).
  static String projectFromTemplate(int templateId) =>
      '$apiPrefix/projects/from-template/$templateId';

  /// Import project from exported file (`POST`, multipart `{file}`).
  static const projectsImportFile = '$apiPrefix/projects/import/file';

  /// Single project: `GET` (full `ProjectResponse` incl. stats/children),
  /// `PATCH` (body `ProjectUpdate`), `DELETE`.
  static String project(int projectId) => '$apiPrefix/projects/$projectId';

  /// Turn a project into a reusable template (`POST`, no body).
  static String projectCreateTemplate(int projectId) =>
      '$apiPrefix/projects/$projectId/create-template';

  /// Export project as a downloadable archive (`GET`, byte stream).
  /// Query `format` (default `zip`).
  static String projectExport(int projectId) =>
      '$apiPrefix/projects/$projectId/export';

  /// Project archives (`GET`, query `limit`/`offset`).
  static String projectArchives(int projectId) =>
      '$apiPrefix/projects/$projectId/archives';

  /// Finished-run count per library file (`GET`, `ProjectFileProgress[]`).
  /// Server ≥ 1.2.5.2 — older ones answer 404, which the repository turns into
  /// an empty list rather than an error.
  static String projectFileProgress(int projectId) =>
      '$apiPrefix/projects/$projectId/file-progress';

  /// Add archives to project (`POST`, body `{archive_ids:[]}`).
  static String projectAddArchives(int projectId) =>
      '$apiPrefix/projects/$projectId/add-archives';

  /// Remove archives from project (`POST`, body `{archive_ids:[]}`).
  static String projectRemoveArchives(int projectId) =>
      '$apiPrefix/projects/$projectId/remove-archives';

  /// Project queue items (`GET` → queue item list).
  static String projectQueue(int projectId) =>
      '$apiPrefix/projects/$projectId/queue';

  /// Add queue items to project (`POST`, body `{queue_item_ids:[]}`).
  static String projectAddQueue(int projectId) =>
      '$apiPrefix/projects/$projectId/add-queue';

  /// BOM items (`GET` → `BOMItemResponse[]`; `POST` create body
  /// `BOMItemCreate`).
  static String projectBom(int projectId) =>
      '$apiPrefix/projects/$projectId/bom';

  /// Single BOM item: `PATCH` (edit), `DELETE`.
  static String projectBomItem(int projectId, int itemId) =>
      '$apiPrefix/projects/$projectId/bom/$itemId';

  /// Project attachments (`POST` multipart `{file}` — upload).
  static String projectAttachments(int projectId) =>
      '$apiPrefix/projects/$projectId/attachments';

  /// Single attachment by filename: `GET` (download byte stream), `DELETE`.
  static String projectAttachment(int projectId, String filename) =>
      '$apiPrefix/projects/$projectId/attachments/$filename';

  /// Cover image: `POST` multipart `{file}` (upload), `GET` (image — auth via
  /// `?token=` [mediaToken], NOT the Bearer header), `DELETE`.
  static String projectCoverImage(int projectId) =>
      '$apiPrefix/projects/$projectId/cover-image';

  /// Project timeline (`GET` → `TimelineEvent[]`). Query `limit` (optional).
  static String projectTimeline(int projectId) =>
      '$apiPrefix/projects/$projectId/timeline';

  /// Library folders linked to a project (`GET` → `FolderTreeItem[]`).
  static String libraryFoldersByProject(int projectId) =>
      '$apiPrefix/library/folders/by-project/$projectId';

  // --- Users ---

  /// User list (`UserResponse[]`) — the administration user list, and the
  /// fallback behind [usersSlim] for the Stats "filter by user" picker. Gated
  /// server-side on `USERS_READ` only
  /// (`backend/app/api/routes/users.py::_user_to_response`), so a custom group
  /// without the admin role reaches it, but an API key never does: `users:read`
  /// is unmapped in the key scope allowlist, which makes it administrative.
  /// Ordered by `created_at`. Trailing slash required (FastAPI), like
  /// `/printers/`.
  static const users = '$apiPrefix/users/';

  /// Id → name only (`[{id, username}]` —
  /// `backend/app/schemas/auth.py::UserSlim`), so the `created_by_id` values
  /// that come back from archives, the queue and statistics can be shown as
  /// names. Ordered by `username`. **Gated from 1.2.5.7.**
  ///
  /// Reachable where [users] is not: gated on `users:read_slim` *or*
  /// `users:read` (any-of), and the slim permission is mapped to the API-key
  /// `can_read_status` scope
  /// (`backend/app/core/auth.py::_APIKEY_SCOPE_BY_PERMISSION`) — so a key
  /// reads this and not the full listing, which is the whole point of server
  /// issue #1894.
  ///
  /// **An older server cannot answer this successfully**, so support is probed
  /// rather than derived from a version number (that numbering is a trap).
  /// `/{user_id}` is declared `int` there, so the path yields **422** for a
  /// caller that would otherwise pass, and **403** for one refused before the
  /// path is even parsed. Never a 404 — treat any non-200 as "not supported
  /// here" and fall back to [users].
  ///
  /// No trailing slash: `slim` is a literal segment, not a collection.
  static const usersSlim = '$apiPrefix/users/slim';

  /// What this account owns (`{archives, queue_items, library_files}` —
  /// `backend/app/api/routes/users.py::update_user`). Read-only, `USERS_READ`;
  /// answers what a later edit or deletion would be touching.
  static String userItemsCount(int userId) =>
      '$apiPrefix/users/$userId/items-count';

  /// One account: `PATCH` (edit, `users.py::list_users_slim`) and `DELETE`
  /// (`users.py::get_user_items_count`, query `delete_items=true|false` — see
  /// [UsersRepository.delete]). Both are admin-only *and* permission-gated; API
  /// keys are refused outright.
  static String userById(int userId) => '$apiPrefix/users/$userId';

  /// Whether the server generates and mails the password instead of the admin
  /// setting one (`{advanced_auth_enabled, smtp_configured, ...}` —
  /// `backend/app/api/routes/auth.py::disable_advanced_auth`). Unauthenticated
  /// server-side, and what decides the shape of the account form.
  static const advancedAuthStatus = '$apiPrefix/auth/advanced-auth/status';

  // --- API keys ---

  /// Key list (`GET`, `APIKeyResponse[]` — never the keys themselves) and
  /// creation (`POST`, whose answer carries the full key **once**;
  /// `backend/app/api/routes/api_keys.py::create_api_key`). Gated on
  /// `api_keys:read` / `api_keys:create` — no admin role on top, unlike users
  /// and groups.
  static const apiKeys = '$apiPrefix/api-keys/';

  /// One key: `PATCH` (rename, scopes, enable/disable, expiry) and `DELETE`
  /// (revoke — the key stops working immediately).
  static String apiKeyById(int keyId) => '$apiPrefix/api-keys/$keyId';

  // --- Groups ---

  /// Group list (`GroupResponse[]` —
  /// `backend/app/api/routes/groups.py::list_permissions`), gated on
  /// `groups:read`. Trailing slash required, like `/users/`.
  static const groups = '$apiPrefix/groups/';

  /// Every permission the server knows, by category (`PermissionsListResponse`,
  /// `groups.py::_permission_label`). Gated on `groups:read` — the same key
  /// that opens the group screens.
  static const groupPermissions = '$apiPrefix/groups/permissions';

  /// One group with its member list (`GroupDetailResponse`,
  /// `groups.py::create_group`). `PATCH` and `DELETE` on the same path are
  /// admin-only and refuse system groups.
  static String groupById(int groupId) => '$apiPrefix/groups/$groupId';

  /// Membership from the group's side: `POST` adds, `DELETE` removes
  /// (`groups.py::delete_group`, `:297`). Admin-only on top of `groups:update`,
  /// and both answer 204 with no body.
  static String groupMember(int groupId, int userId) =>
      '$apiPrefix/groups/$groupId/users/$userId';
}
