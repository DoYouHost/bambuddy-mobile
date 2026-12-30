# Server contract traps

How the bambuddy server really behaves, as opposed to what a reader of the API
would assume. The server source is in `reference/bambuddy` (see AGENTS.md).
**Read it before parsing a new field, touching the WebSocket client or choosing a
feature that must work with an API key.**

## A version number proves nothing

Bambuddy renumbered the `0.2.5` cycle to `1.2.5` mid-way (`0.2.5bN` is a beta of
`1.2.5`), and in the `1.2.6` cycle **every** daily build reports `1.2.6b1`, so features
that landed mid-cycle cannot be told apart by number. **Decide the shape of the
contract from what the server actually sends** (presence of a key, type of a field);
keep the version only as a "nothing seen yet" fallback. Pick the probe from a
**later** commit than the feature in question. The reasoning, the observation →
version → fallback order and every gate's probe are in
[20-server-gates.md](20-server-gates.md).

## Times are UTC, even without `Z`

The rule and the helpers are in AGENTS.md and `lib/core/models/json_utils.dart`. The
trap that is not: `serialize_utc_datetime` appends `Z` unconditionally, so the
response to `PATCH /queue/{id}` carries `scheduled_time: "…T16:00:00+00:00Z"` — an
offset and a `Z` together, which `DateTime.tryParse` rejects (null). The same value
on `GET` is fine. Timezone tests only bite with a non-zero offset; the
zone-independent assertion is `isUtc, isFalse`.

A `date_from`/`date_to` that is a calendar day (`YYYY-MM-DD`: archive stats, slim,
failures, supplier and material-number stats) is a day in the server's own `TZ`
unless the request carries `tz`, an IANA zone (server `day_zone`, `local_time.py`).
Every such read goes through `withDayZone`; older servers ignore the parameter. The
print log takes instants instead and needs no zone.

## WebSocket

- Path `wss://host/api/v1/ws` — one multiplexed connection for all printers.
- **Auth since v0.2.4.8 (GHSA-r2qv):** the server requires `?token=` on the handshake
  (validated before `accept()`); the header alone is NOT enough. The token comes from
  `POST /auth/ws-token` (~60 min), via `WsTokenService` and `queryToken` in
  `WsClient`. The app ALSO sends the header, as a fallback for old servers (mint 404 →
  token null → header-only).
- Frame: `{"type":"printer_status","printer_id":N,"data":{…}}` — the field is
  **`data`**, not `status`; `data` has no `id`, `parseWsMessage` injects it.
- `data.temperatures` also carries `*_heating` / `*_target` booleans and the metadata
  `chamber_target_set_time`; the parser skips keys ending in `_time`.
- Heartbeat: client `{"type":"ping"}` about every 30 s, server `pong`.
- **`printer_status` is sent ONLY on change** (dedup by `status_key`). An idle printer
  pushes nothing — 30 s of silence is normal, not a failure. An AMS change broadcast
  deliberately bypasses dedup. While printing, a frame about every 1.1 s (nozzle
  oscillation of ±1–2 °C alone changes `status_key`).
- After a stop by the user the `print_complete` frame carries status `FAILED` (the
  server maps a user stop to it), not `FINISH`; `stg_cur_name` disappears. What the
  monitor sees in `gcode_state` is a different question — see "Print end" in
  [20-notification-rules.md](20-notification-rules.md).
- Handled besides `printer_status`: `print_start/complete`, `plate_not_empty`,
  `plate_check_failed` (not sent by 1.2.5), `archive_updated`, `print_confirm_request`, `pipeline_run_updated`,
  `inventory_changed` / `spool_assignment_changed` / `spool_usage_logged` (one
  message: the shelf changed; the last is what a print's consumption sends *instead of*
  `inventory_changed`, `main.py` around `usage_on_print_complete`),
  `announcements_changed` (`ws_messages.dart`). Not handled: `queue_item_uploading`,
  `queue_item_upload_progress`, `queue_item_acked`.
- Codes 4000–4008 in the frontend bundle are printer HMS codes, not WebSocket close
  codes.
- Fixture: `test/fixtures/ws_printer_status.json`.

## Auth: what authenticates with what

- **Thumbnails and media do not use the ordinary session header.** Since 1.2.5.5 it is
  a media token (JWT), the `X-API-Key` header (key), or a camera token (older
  server); the only entry point is `MediaAuth`.
- **Check what an API key can do before choosing a feature.** The key is the
  recommended connection mode and the server fails closed on its allowlist, so a
  feature built on a denied permission is dead for the likeliest session. Judge
  **per surface (router prefix), not per route**: `tool/server-ref-diff.sh` prints
  the verdict (`full` / `read-only` / `partial` / `no` / `unresolved`). Readable but
  not writable is a smaller feature (show the readings, configure on the server),
  not a dead one; reject only what is write-only in its purpose.
- **An API key can never do administration**, although `/auth/me` may return an admin
  role for one — do not gate the UI on that field. The closed list lives in
  `backend/app/core/auth.py`: `_APIKEY_DENIED_PERMISSIONS` **and** the absence of an
  entry in `_APIKEY_SCOPE_BY_PERMISSION` (fail closed) — check both. It does not
  depend on the checkboxes when a key is created, so do not advise "add permission X"
  without checking that X can be granted at all. Met so far: `PRINTERS_UPDATE`
  (needed for `PUT /printers/{id}/slot-presets/…`) is denied, so the app skips that
  call when `authMode == apiKey`. Writes blocked for a key are not only settings:
  `SMART_PLUGS_CREATE/UPDATE/DELETE` too (all `/location-ha-sensors/*` writes hang on
  them; reads pass).
- **Twin routes of the two inventory backends have DIFFERENT gates.**
  `POST /inventory/spools/from-slot` sits on `INVENTORY_UPDATE` → scope
  `can_manage_inventory`, so a key passes; its Spoolman counterpart
  `POST /spoolman/spools/from-slot` (note: NOT under `/spoolman/inventory/`) sits on
  `FILAMENTS_UPDATE`, which is not on the allowlist at all → 403 for every key. For
  duplicated features check both routes separately; do not assume parity.
- **A key cannot exceed its owner** (1.2.6+): besides the scope,
  `owner.has_permission(...)` is checked, and keys without an owner (old ones,
  `user_id IS NULL`) run on the flags alone.

## Queue and archive

- **Reorder:** every item defaults to `position == 1` and `POST /queue/reorder`
  expects target positions → send SEQUENTIAL 1..N in the new order (a permutation of
  the existing values is all ones = a no-op).
- `POST /queue/{id}/start` **takes no printer**: to start on a specific one, `PATCH
  printer_id` first, then start. **Not on a job with alternatives** (#671, `variants`):
  that PATCH is a 400, so Start sends the bare `/start` and the scheduler picks the
  candidate. `POST /queue/` answers such a job with `variants: []`; only a read shows
  them (`queue_cross_model_contract_test.dart`).
- **Queueing an archive again** (reprint, add to queue) needs `queue:create` and
  `archives:reprint_all`, or `reprint_own` on the user's own print, never an ownerless
  one (`_assert_can_queue_archive`). The app gates on `archiveReprintBlockProvider`,
  which reads the archive's `created_by_id` (`archive_reprint_contract_test.dart`).
- `GET /archives/search` needs q ≥ 2 characters (422) and **returns 500 on short,
  common terms** (`co`, `X2`, `X2D`) while longer ones work — a server bug; the
  client degrades to a mild message.
- **Leaving the queue is three routes** (`/cancel` pending only, `/stop` printing only,
  `DELETE` everything but printing), and a filament type list does not pair with its
  colour list by index: both in [20-queue-and-pipelines.md](20-queue-and-pipelines.md).

## `next_pause` is the answer, not a delta

`next_pause` (`{layer, minutes}`, server #2984) is the first slicer pause on a layer
above the one printing, and the server writes the key into **every** status, REST and
WebSocket, with JSON null for "none ahead". `PrinterStatus.mergedWith` therefore does
*not* inherit it the way it inherits every other field: carrying the last value forward
would keep a marker for a pause the print is already past. An older server never sends
the key, which reads the same as "none", so the field needs no gate.

- `minutes` is null at the start of a print (the printer reports no time left) and in any
  speed mode but standard, where the slicer's times do not apply. The layer is right all
  the same, so the card shows the layer and never warns by time.
- It is null while the print is paused (`state` is `PAUSE`): the printer is waiting at a
  pause, or was stopped by hand. Only `RUNNING` has one.
- Readable with an API key (`PRINTERS_READ` is `can_read_status`); the server's own
  "Pause Coming Up" alert and its lead time are not writable with one
  ([20-api-keys-and-settings.md](20-api-keys-and-settings.md)).

## Clearing HMS errors does not clear a standing fault

`POST /printers/{id}/hms/clear` answers `200 {"success": true}` once the command is
**published**. The server sends `clean_print_error` (the on-screen dialog, the 8-char
`print_error` channel) and empties its own `state.hms_errors`, but rebuilds that list from
every report that carries an `hms` array (`bambu_mqtt.py`, the `"hms" in data` branch). A
16-char `hms[]` fault whose cause is still there is reported again within a second or two,
so the 200 proves nothing. Pinned by `test/contract/hms_clear_contract_test.dart`
(issue #56: AMS feed resistance, three clears, three 200s, the fault never left).

Nothing marks a fault as standing or one-off: `actions` says which buttons the printer's
screen offers, `severity` what the fault stops, and neither says whether it will return.
The one reliable split is the channel. So the app does not predict: the clear also asks the
printer to republish (`PrinterCommandsRepository.clearHmsErrors`), then
`hmsStillReported` (`lib/core/printers/hms_readback.dart`) reads the status back up to
three times 1.5 s apart and the toast says how many faults are still listed. The phone
reads it with `fetchStatus` (`ControlsNotifier.clearHmsErrors`), the watch with its own
`getFleet` (`WearActions.clearHmsErrors`) — the relay protocol is unchanged, and a
cached fleet counts as unreadable.

REST, not the socket, because a change in faults alone moves no field of the server's
`status_key` (`main.py`), so an idle printer broadcasts nothing for it.

## An unknown route answers 404 **or** 405

The SPA catch-all is declared as `@app.get("/{full_path:path}")` (`main.py::serve_spa`).
A `POST` to a path the server does not have therefore matches that path with the wrong
method, which Starlette treats as a partial match and answers **405**, never its own 404.
Any "route is absent" probe on a non-`GET` request has to read both
(`CachedTokenService._routeMissing`); one that reads only 404 never fires on an old
server. (A `GET` under `api/` gets the catch-all's own 404.)

Whether a 404 may *record* absence in a latch at all depends on the handler: see
[20-server-gates.md](20-server-gates.md#when-a-404-may-record-absence).

## Media credentials

**An address that outlives its picture needs a version in it**, or the image cache shows
the old one: the current print's cover (`PrinterStatus.coverPath`, as the web's
`CoverImage`), a linked app's icon, a plate photo, a project cover. The version never
holds what the user printed, because addresses reach the diagnostic log.

Thumbnails, plate previews, timelapses, print photos, project covers and similar image
routes were moved off the camera stream token by server #3025 (thirteen routes, from
server 1.2.5.5). The camera token costs `camera:view` to mint, and the
new media token carries no identity the route can check, so the old arrangement forced
a camera permission on anyone who wanted a thumbnail. `MediaAuthService`
(`lib/core/api/media_auth.dart`) picks **one of three** credentials:

1. **Server with `POST /auth/media-token`, signed in as a user:** the media token, in
   `?token=`.
2. **Same server, API key:** the `X-API-Key` header. The mint *works* for a key but returns
   a token with an empty username, which `_user_from_media_token` rejects with 401. The
   routes accept the header directly, and `Image.network` (`headers:`) and
   `VideoPlayerController.networkUrl` (`httpHeaders:`) can carry it.
3. **Older server:** the camera token, the only one those builds accept.

- **Detect by the mint's answer, never by version** (404 or 405, see above). The verdict is
  cached (`routeAbsent`) so a page of tiles does not ask an old server for a missing route
  once each. It is cleared by `invalidate()` **and** by `auth(forceRefresh: true)`, so the
  foreground-service isolate, which never calls `invalidate`, still notices a server
  upgraded under it.
- The camera stream routes (`/camera/stream`, snapshot) stay on `CameraTokenService`: a
  separate token and a separate permission.
- **A credential with two halves must not be handed to the call site as two halves.**
  Token in the URL or header: a call site that sees only `source.url` sends no credential
  on a key session, gets 401, and a swallowed `catch` leaves a blank preview while every
  test passes (the timelapse editor did exactly that). Hence `timelapsePlayer()` in
  `timelapse_url.dart` is the only player constructor, with a source scan in
  `timelapse_player_test.dart`.
- **Retry on 401, never on 403.** On these routes every expired credential is a 401
  (`_user_from_media_token`); a 403 is a permission verdict a fresh mint cannot change.
  `MediaAuthImageRecovery` can catch both only because it keeps a latch and fires once;
  `mediaBytes` has no latch and retries 401 alone, or it would double every refused
  request in a background isolate.
- Server-side consequence: archive thumbnails now pass `require_media_token_ownership`, so
  a user without the "all" permission may get a 403 on someone else's row where the camera
  token used to show everything. Intended.

## A 400's detail is shown as the server wrote it

For a rule the app does not re-implement (the slice route's three 400s, "cannot delete the
last admin user"), the sentence explaining the refusal exists only in the response's
`detail`.

1. `mapDioException` keeps it for **every** 400, so every caller has it. A 403's detail is
   kept the same way; a 404's, 409's and 500's is dropped (tell 404s apart by context).
   `guardKeepingDetail` / `mapDioExceptionKeepingDetail` are the opt-in for a 422 (a schema
   violation) or, with `anyStatus`, the routes that answer 409/502/503/504 with what is
   wrong at a device behind them.
2. `AppApiExceptionL10n.localized` **quotes the detail in the server's English** for a 400
   (bare, no frame; "Server returned error 400" only when the server wrote nothing). A
   feature that has a better sentence passes the error through `serverRefusal`
   (`lib/l10n/server_refusal.dart`) with a `RefusalRule` table: a known refusal is matched
   by lower-cased needles and shown from the ARB, an unknown one is quoted, and no
   `detail` falls back to `localized`. Order in the table is specificity (see
   `sliceRefusalMessage`).

Only `AppErrorCode.badResponse` is ever quoted: other failures carry a Dio message
("Connecting timed out") that must not reach the user untranslated. The `action_failed`
log record carries the detail as `reason` for everything except a 400, whose detail
echoes user input (a host, a file name) that the `http` lane keeps out of some bodies.

## Library, projects and model sources

The file manager (`lib/features/files/`), the projects screens
(`lib/features/projects/`) and the Model Sources screen (`/model-sources`: a
MakerWorld tab and a Manyfold tab) lean on routes whose behaviour does not show in
the OpenAPI document. The gates for the routes older servers lack are in
[20-server-gates.md](20-server-gates.md).

### Library tags

The catalog is `/library/tags` (CRUD), assignment is `bulk-assign`, and the filter is
`GET /library/files?tag_ids=…`.

- **`tag_ids` voids the folder scope on the server.** With a non-empty `tag_ids`,
  `list_files` skips `folder_id` and `include_root` and answers from the whole
  library (every tag must match). So the repository has a separate
  `listFilesByTags`, not a parameter on `listFiles`, and the UI hides the folders
  while a tag filter is on.
- **`tag_ids` must be a repeated key** (`tag_ids=1&tag_ids=2`). Dio does this by
  default (`ListFormat.multi`), but `tag_ids[]=` or `tag_ids=1,2` reads as zero tags
  and **silently returns the whole library**. The test checks the URL's shape
  (`test/data/library_repository_test.dart`), not the parameter map.
- **`files_updated` from `bulk-assign` can be lower than the number sent.** The
  server silently skips files the caller may not edit (`TagAssignResult`), and that
  difference is the only sign of a partial application.
- Catalog writes (create, rename, delete) need `LIBRARY_UPDATE_ALL`; tagging a file
  needs only the `*_OWN` permission. The app does not know the caller's permissions,
  so a rename or delete can answer 403: it shows the message instead of hiding the
  button.
- A duplicate name is a **409**, compared without case (`LOWER(TRIM(name))`).
- **A 404 on `/library/tags` is the feature gate**: an older server has no such
  routes, `listTags()` returns null, and every tag control disappears
  (`LibraryRepository.tagsCapability`). Any other error is a real error, so a network
  blip does not remove the feature.
- Tag names travel inside the file listing, so a rename refreshes the file list as
  well as the catalog.
- **Moving a folder takes `{"parent_id": 0}` for the root.** `null` is "no change", the
  same trap as the project link (`library.py::update_folder`). `LibraryRepository.moveFolder`
  sends `parentId ?? 0`. The route has taken `parent_id` since before 1.2.5, so there is
  no gate; server #3306 only added refusals (a local folder cannot go into a mount, a
  mount cannot move), which `folderMoveBlock` mirrors from the web's
  `moveDisallowedFolderIds` so the picker never lets one be picked: like the web's
  `FolderTargetList` it shows them in the tree, dimmed, with the reason.
- **A file moves into a writable mount with its bytes.** `POST /library/files/move`
  copies the file onto the mount and repoints it, and back again to the root; measured
  the same on 1.2.5, 1.3.1 and the dailies (`library_external_move_contract_test.dart`).
  A read-only mount is a 403 before anything moves, which `fileMoveBlock` mirrors. The
  other refusals are per file and arrive inside a **200**: `moved`, `skipped` and
  `skipped_reasons` (`code`, English `reason`) — a name already on the mount, a source
  gone from disk, a file the user does not own; a file deleted meanwhile is neither
  moved nor skipped. The web ignores the body and says "Files moved" on any 200; the app
  says the reason when nothing moved, and records only the `code`, since the reason
  names the file and the mount's path.

### Projects (`/api/v1/projects/*`)

- **Unlinking a folder takes `{"project_id": 0}`.** `{"project_id": null}` answers 200
  and does **not** unlink: the route reads null as "no change"
  (`library.py`, `if data.project_id is not None` / `== 0` unlinks).
  `ProjectsRepository.setFolderProject` therefore sends `projectId ?? 0`.
- **`GET /projects/{id}/timeline` has answered 500 for some projects** (a server
  defect, not the app's). The repository turns every failure but an auth error into
  an empty list, so the Timeline section reads "no activity" rather than a red
  screen.
- The detail screen is **one scrolling page of sections**, as on the web, not tabs:
  header, progress, statistics, notes, files (linked folders), attachments, parts
  list, timeline. "Plates" are print jobs (`target_count`), "Parts" are
  `target_parts_count`.

### MakerWorld

The tab lives in **Model Sources**, beside Manyfold; the drawer entry is
`drawer.makerworld` and the old `/makerworld` route redirects to `/model-sources`.
Flow: browse MakerWorld (below) or paste a URL, resolve it, pick a plate, import to
the library.

- **"Signing in to MakerWorld" is signing in to the Bambu cloud.** The gate is
  `GET /makerworld/status` -> `{has_cloud_token, can_download}`. Without
  `can_download` the import action does not download: it opens `/settings/cloud`, a
  screen of its own in the settings, **not** a login embedded in the MakerWorld tab.
  On return the tab invalidates `cloudAuthStatusProvider` and
  `makerworldStatusProvider`.
- The cloud login with a second factor is `POST /cloud/login {email, password,
  region}` -> `{success, needs_verification, verification_type, tfa_key}`, then
  `POST /cloud/verify {email, code, tfa_key?, region}`; the region must be the one
  used for the login. `GET /cloud/status` and `POST /cloud/logout` complete it. This
  is the cloud account's flow, unrelated to the bambuddy login's second factor in
  [30-screens.md](30-screens.md#two-factor-login).
- `POST /makerworld/resolve {url}` works **without** a token; only
  `POST /makerworld/import` needs one, and it is idempotent (`was_existing=true`,
  no second download).
- **`#profileId-N` is not a `profileId`.** `resolve` echoes it as `profile_id`, and
  it is an instance's `id` (`instances[].id`); the instance's own `profileId` is
  another number, and that one is what `import` takes. The tab puts the instance the
  address names first and folds the others; the web only builds a link with it
  (`MakerworldPage.tsx`), a deviation the maintainer chose. It never imports by
  itself: makerworld.com adds the fragment on opening a model, before anyone picks.
- `design` and `instances` are MakerWorld's own opaque maps: parse them defensively.
  The keys are camelCase (`profileId`, `cover`).
- `GET /makerworld/thumbnail?url=<enc>` is **public on purpose** (an `<img>` cannot
  send a token), so a plain `Image.network` is right for it
  (`makerworld_thumbnail.dart`).
- **Snack bar trap:** `SnackBar.persist` defaults to `action != null`, so a snack
  bar with a `SnackBarAction` never closes. Pass `persist: false` and a `duration`
  explicitly (`MakerWorldTab._snack`).

### Manyfold

- The tab shows when `GET /manyfold/status` answers **and** either Manyfold is
  configured or the session may configure it (`manyfoldTabShownProvider`) — the
  web's rule (`ModelSourcesPage.tsx`). Configuring needs `settings:update`, which an
  API key never holds (`canConfigureManyfoldProvider`), so on a key an unconfigured
  Manyfold has no tab at all. Accepted by the maintainer as the cost of the key's
  scope.
- Manyfold errors come as `{detail: {code: "manyfold_…"}}` (409, 404 or 502, never
  401/403) and become `ManyfoldFailure(code, cause)`. `manyfoldCause` holds the rule
  "expected, or rethrow", so a bug in the app still reaches the bug report.
- The contract test runs against a real Manyfold in the `daily` CI job
  (`tool/ci/manyfold_setup.rb`, the `BAMBUDDY_CONTRACT_MANYFOLD_*` variables).

## Filament names (`POST /cloud/filament-info`)

The web names a slot row with `cloudInfo.name` before it falls back to
`tray_sub_brands` (`PrintersPage.tsx`), and the detailed row does the same
(`slotNaming(filamentName:)`, `filamentNamesProvider`).

- **The body is a bare JSON array of filament ids** (`tray_info_idx`). Dio infers JSON
  for a map but **not for a list**: without an explicit content type the list goes out as
  text and the server answers `422 "Input should be a valid list"`. A mocked adapter never
  sees it; the repository test matches the `content-type` header, and the contract test
  (`filament_info_contract_test.dart`) is what found it.
- **The answer is an object with an entry for every id asked**, `{name, k}`, and an empty
  `name` where nothing resolved. The repository keeps only the non-empty ones.
- **Lookup order on the server** is its cache (five minutes, per account), the caller's
  Bambu Cloud presets, the imported profiles, then the built-in table
  (`cloud.py::get_filament_info`). Without a cloud login the answer is still 200, from the
  last two. A name from an imported profile is the preset's own name and can carry an
  `@printer` suffix, which the row cuts like a slot preset's (`presetDisplayName`; see the deviations below).
- **An API key needs `can_access_cloud` and the route's own scope, `can_read_status`.** The
  router-level cloud gate runs first (`cloud.py::_cloud_api_key_gate`: a key from before
  per-user ownership is a 401, one without the cloud scope a 403), then the route's own
  permission (`FILAMENTS_READ`, which a key holds as `can_read_status`). So the cloud scope
  alone is a 403 naming `can_read_status`, and a read-status key without it is a 403 from
  the gate. The call only decorates a row, so every API failure, the 401 included, reads as
  no names and ends no session.
- **Measured on** the `1.2.5`, `latest` (1.3.2) and `daily` (1.3.3b1) images: same shape,
  same fences, so there is no version gate. A server without the route answers 404 or 405
  ([above](#an-unknown-route-answers-404-or-405)) and the rows keep the older chain.
- The `k` (pressure advance) the answer also carries is not read.

## Plate clear, per printer, and the plate changer

Server #2860 (1.3.3) and #3575 (1.3.3). Both are `PrinterUpdate` fields, so an
older server takes them and keeps nothing: the editor offers them only when the
row carries the key (`Printer.servedKeys`), and `latest` (1.3.2) is the contract
suite's proof that it carries none.

- **The server raises `awaiting_plate_clear` at every print end** and lets the
  policy decide whether anything waits on it: the printer's own
  `require_plate_clear` when set, else the app setting (`plate_clear.applies`). The
  button, the queue start's confirmation and the watch therefore read
  `printer override ?? setting`, never the setting alone
  (`lib/features/common/plate_clear.dart`).
- **`refill-plates` only resets to the capacity.** The count can be any value
  through `PATCH` (`plates_remaining`, at most the capacity) but the web has no
  field for it and neither has the app: a partial top-up is not offered.
- **A save sends the capacity only when it changed**, as the web does. A capacity
  in the body is read as a reset whenever the server holds no count for the
  printer (`printers.py`, "Just turned on: the changer starts full"; a changer
  the scheduler treats as empty, not one counted down to 0), so repeating it can
  refill it, and it would overwrite one a second client changed meanwhile. With the
  count known the server leaves it alone (the contract test sets 3, repeats the
  capacity and reads 3 back), which is why that is no excuse to send it. A new
  capacity starts full, a lowered one clamps the count, none clears it.
- **Capacity 0 is a 422**, so the editor turns 0 and empty into null, as the web
  does. `plate_changer_show_count` null is "unchanged" (the column is NOT NULL).
- **A printer whose policy is off spends a plate at every print end**, since
  nobody clears it by hand (`consume_auto_cleared_plate`); one that requires the
  confirmation spends none. That is why the two settings sit side by side in the
  editor.
- **`printer_plates_changed` is a trigger only.** The count is a column of the
  printer row, which no socket frame carries, so the frame bumps
  `platesChangedProvider` and the dashboard re-reads its roster.

## `clears_plate` (server #3576, 1.3.3)

- **What a job takes when none is sent**: the library file's flag, else every alternative's
  (`all`), else the archive's, else false. The print dialog therefore sends it only once
  decided. A value sent on a cross-model create is every alternative's.
- **A pending job with alternatives reports "all alternatives clear"** in its own column;
  only the `variants[].clears_plate` tell some from all. A running or finished job keeps
  the winner's value. An edit sends it to the column and to every alternative unless they
  already match.
- **Switching on is the only thing that needs `printers:clear_plate`**: a 403 whose
  sentence names it, on the queue create, update and bulk update, the library upload and
  the file update. Off, and a value the row already has, ask for nothing. In the bulk
  update the whole call is refused, so the row is shut without it.
- **The key's presence is the gate** (`clears_plate` on the queue and library listings);
  an older server drops the field from every write.

## A Printbuddy's printers are not all Bambus (measured on `printbuddy:dev`, 2026-12-11)

A Printbuddy sends the Bambuddy printer contract for machines that are not Bambus —
Moonraker, OctoPrint, PrusaLink and others. The same keys, filled in for machines that
have no such thing. The fixtures are in `test/fixtures/printbuddy/` (a captured Bambu,
Klipper and OctoPrint; a constructed Snapmaker U1, see the README there).

- **`door_open` is a constant `false`** for every machine. Only a Bambu has a door sensor,
  so "door closed" on a Klipper card is not a reading. `PrinterTraits.hasDoorSensor`.
- **`chamber_light_supported` is a tri-state.** `false` is "the provider says there is no
  light" (Klipper), `null` is "the provider does not say" (OctoPrint, and a Bambu). Null
  is not false: a Bambu keeps its light, an OctoPrint is not offered one nobody said it
  has. The row's `chamber_light` is `false` on all of them, so it settles nothing.
  `PrinterTraits.hasChamberLight`.
- **`chamber_heater_supported` is the provider's own detection** (Moonraker's heater
  objects, default `false`), apart from Bambu's `supports_chamber_heater`, which both
  servers send. `PrinterTraits.hasChamberHeater` takes either.
- **`tool_slots: []` on every frame of every printer.** An empty list is "no tools", not
  news (the rack's rule): honouring it would blank the tools a REST poll had just
  reported. A multi-tool Klipper lists one entry per extruder, with sensors that are
  null where the machine has none — null is not "no filament".
- **A Snapmaker U1's feeders arrive as one `ams` unit**, `module_type: snapmaker_u1`,
  with a `name` (`Snapmaker U1 Feeders`; Creality's `CFS T1`) the app shows instead of
  AMS-A. The trays carry `tray_color` as `#RRGGBB`, `remain: -1` for unknown and extra
  keys the app ignores. Whether a printer has filament units is read off `ams`, never
  inferred from the provider.
- **`position` and `z_offset`** are Moonraker's: G-code coordinates, all three axes or
  nothing, `null` on a Bambu. Live telemetry: dropped when the printer goes offline.
- **`auth_token` is the provider's API key**, returned to a caller with `printers:update`.
  The model never reads it (`printer_secret_guard_test`) and the log blanks it by name.
  `provider_options` is not a secret: a string of provider configuration (PrusaLink keeps
  its username and modes there) that the server returns to every viewer and that stage 4's
  editor round-trips on `PATCH`; the log blanks it too, as free configuration.

### Controls on a Klipper and an OctoPrint (measured 2026-12-11, `printbuddy:dev` + stand-ins)

Each route's own code decides, not a table of providers: it calls a method on the provider's
client, and a client that lacks the method is an `AttributeError`, which the server does not
catch. Idle printers, admin session, one call each. 4b builds the traits from this; every row is
one test.

| Route | Klipper | OctoPrint |
|---|---|---|
| `print/pause`, `print/resume` | 409 `Cannot pause print while printer is IDLE` | same |
| `print/stop` | 200 | **500** `Failed to stop print` (idle) |
| `print-speed` | **500** bare, `no attribute 'set_print_speed'` | **500** bare, same |
| `temperature/nozzle`, `temperature/bed` | 200 | 200 |
| `temperature/chamber` | 400 `This Moonraker printer has no chamber heater` | 400 `provider does not support chamber temperature control` |
| `fan-speed` | 200 | 200 |
| `chamber-light` | **500** `Failed to control chamber light` (`chamber_light_supported: false`) | 400 `not supported by this printer provider` |
| `axis-jog`, `xy-jog`, `bed-jog` | **500** bare while the axis is not homed (`Must home axis first`, an unhandled `HTTPStatusError`); 200 after `home-axes` | 200 |
| `extruder-jog`, `extrude`, `home-axes`, `disable-steppers` | 200 | 200 |
| `print/objects` | **500** bare, `no attribute 'skipped_objects'` | **500** bare, same |
| `files`, `storage` | 200, empty, `storage: null` | 200, empty |
| `cover` | 404 `3MF cover extraction is unavailable for this printer provider` | same |
| `clear-plate` | 400 `not awaiting plate-clear acknowledgment` | same |
| `drying/stop` | 422 (`ams_id` required) | same |

A bare 500 has a plain-text body, no `detail`: nothing a screen can say beyond "failed". A route
that crashes for want of a method (`print-speed`, `print/objects`) is not worth offering to that
provider at all; whether a jog needs the axis to be known homed first is 4b's question (the
status carries `position` but not a homed flag).

The same table, by provider, for the ones with no stand-in (read off the clients in
`printer_providers/*.py`, so unmeasured): PrusaLink and Prusa Connect have no `set_fan_speed`
(`fan-speed` is a 400), an Elegoo has no `send_gcode`, no nozzle or bed setter (every jog is a
400 or a 500), and `home-axes` falls back to a bare `G28` for the providers that are not a
Klipper family or a PrusaLink. `PrinterTraits` carries each cell
(`canSetSpeed`, `canSkipObjects`, `canSendGcode`, `canSetNozzleTemp`, `canSetBedTemp`,
`canSetFan`/`canSetFanOf`), and `printbuddy_controls_contract_test.dart` asks the stand-ins whether
the traits are still true.

Two more things the stack taught:

- **A Klipper in `shutdown` answers every G-code route with a bare 500.** The simulated one went
  there ("MCU shutdown: Timer too close") under load, `state` in `/printer/info` said so, and only
  `FIRMWARE_RESTART` (or restarting the container) brought it back. A card for it still reads the
  last status; there is nothing in the printer row that says "needs a restart".
- **A bare 500 resets the next request on the same keep-alive connection** (`Connection reset by
  peer`), so a client that tries a route known to crash must expect its neighbour to fail once.

### Adding and editing a printer that is not a Bambu (measured 2026-12-11)

`schemas/printer.py` fills in what a provider does not need and each provider keeps the same
columns for different things. The form (`core/printers/provider_form.dart`) follows what the
server does, not what the names suggest.

- **`ip_address` is not always an address.** A Prusa Connect printer keeps its UUID there;
  an OctoPrint is configured by `api_url` and the server takes `ip_address` from its host
  when it is absent. Moonraker and PrusaLink want a host and derive `api_url` (`:7125` and
  `http://host`), which the form overrides only when asked.
- **The serial and the access code are synthetic** (`KLIPPER-192-168-4-30`, a placeholder
  code) and the serial is unique, so adding the same address twice is the same `400 "Printer
  with this serial number already exists"` a Bambu gets. The form sends neither.
- **The connection test is the create.** A wrong OctoPrint key is `400 {code:
  octoprint_api_key_invalid}`; a key without permissions is `octoprint_permissions_missing`
  with `missing_permissions`; everything else is `printer_connection_failed`. A **Moonraker
  that has no authentication still answers 401 to a token it was given** (measured with
  `X-Api-Key` and `Authorization`), so a token typed "just in case" fails the create. The token
  is optional on Klipper for that reason and the copy says "optional".
- **PrusaLink's connection test does not read `provider_options`**, so a user name other than
  `maker` is not used by the test, only by the printer's client afterwards.
- **`POST /printers/diagnostic` is a Bambu probe** (MQTT, FTPS, RTSPS ports): against a Klipper
  it answers `port_mqtt: fail`. The edit form therefore does not run it, nor offer it, for any
  other provider; every save of one used to end in "save anyway".
- **`PATCH` takes only what it is sent**, and a `null` clears a nullable column, so an unchanged
  `api_url` is not sent: the server moves a stored URL along with a new `ip_address` only when
  `api_url` is absent from the body and its host is the old address. An OctoPrint edit sends no
  `ip_address` at all, for the same reason.
- **`GET /printers/` returns `auth_token` and `access_code` to a caller with
  `printers:update`** (`PrinterResponseWithSecret`), and `api_url` unmasked to everyone, with
  any `user:pass@` in it. The app shows the host only (`Printer.apiAddress`) and shows the URL
  itself in the one field that edits it.
- **`provider_options` keeps keys the form does not know** (`prusalink_api_mode`, a camera
  URL), so the editor changes the `username` key inside the JSON and leaves the rest;
  text that is not a JSON object is never replaced.
- **Discovery has two more scans** (`/discovery/moonraker/*`, `/discovery/octoprint/*`), subnet
  only, each result carrying `api_url`; the starting POST answers `running: false` and the scan
  runs in the background, so the first status is read after a pause, as for a Bambu. OctoPrint
  results say `needs_auth: true`. The `/16` that `/discovery/info` reports in Docker would take
  minutes to walk; the contract test scans a `/24`.

### Files and the camera on a Klipper and an OctoPrint (measured 2026-12-11, `printbuddy:dev` + stand-ins)

- **The routes are the Bambu's, answered from the provider's own client** (`_provider_for_printer`
  in `printers.py`): `files`, `files/download`, `DELETE files`, `files/download-zip` and `storage`
  all work for both; `files/upload` and `files/start` are Printbuddy's own (a Bambuddy has neither).
  What differs is the data and what each client has behind the route.
- **`mtime` is not always text.** A Klipper's is ISO (`2026-12-11T18:02:06+00:00`), an OctoPrint's
  is **seconds since the epoch** (`"mtime": 1797012126`), passed on as the client had it. A reader that
  takes text only loses every OctoPrint date (`PrinterFile._mtimeFromJson`). A directory has no date on
  a Klipper (`null`) and a size on an OctoPrint.
- **A folder is made by uploading into it** (`path=/sub`); there is no mkdir route. Uploading a name
  that exists is a **409** unless `conflict_strategy` is `rename` (answers `renamed: true`) or
  `delete_replace`; a file that is not `.gcode/.gco/.g/.bgcode/.3mf` is a 400.
- **A Moonraker cannot delete a file.** `delete_file` posts to `server/files/delete_file`, a route
  Moonraker does not have (its own is `DELETE /server/files/{root}/{path}`,
  [file manager docs](https://moonraker.readthedocs.io/en/latest/external_api/file_manager/)),
  so `DELETE files` is a **bare 500** on a Klipper, a Mainsail and a Fluidd, and so is
  `conflict_strategy=delete_replace`. The app does not offer delete there
  (`PrinterTraits.canDeleteFiles`). An OctoPrint deletes files and folders; a missing file is a 500.
- **Source only** (no stand-in): a Prusa Connect's client lists nothing and refuses upload, start and
  delete (`printer_providers/prusaconnect.py`); an Elegoo has no download or delete and its
  `upload_file` takes no `storage`, which the route passes, so the upload is a `TypeError` (502).
  `canBrowseFiles`, `canDownloadFiles` and `canDeleteFiles` encode that.
- **Start** (`files/start?path=`) answers `{"status":"started"}` on both stand-ins; they finish the job
  at once (the Klipper one ends `FAILED`, the OctoPrint one `100 %`), so no print in progress was
  captured (stage 4d). A **second** start on the Klipper stand-in is a bare 500: the route does not
  catch Moonraker's `HTTPStatusError` (400 *Unknown*), so any refusal from the firmware reads as a 500.
  The simulated Klipper also drops into `shutdown` (*Timer too close*) on this machine within minutes;
  restart `contract-<user>-printbuddy-klipper` and wait for `/printer/info` to say `"state":"ready"`
  before a contract run.
- **Upload and Print in the app** (`printer_file_manager_screen.dart`): Upload is an app-bar action
  that opens the phone's file picker and sends the file into the folder being browsed (a name the
  server would refuse is not sent: `isPrintablePrinterFile`, the server's own rule). A 409 asks
  Cancel / Replace / Keep both (`conflict_strategy`); Replace is not offered where the provider
  cannot delete (a Klipper, whose `delete_replace` is the same bare 500). Print is in the selection
  bar for exactly one printable file, behind the `printers:control` gate and a confirmation.
- **The camera has no flag**; the same `camera/stream` and `camera/snapshot` routes serve every
  provider, and a machine with no camera answers an error frame inside a 200 stream
  (`Error: Camera connection failed…`) and a 503 snapshot. The web opens the camera for a Bambu, for
  an Elegoo that is connected and for any other machine **only with `external_camera_enabled` and a
  URL** (`utils/printerCamera.ts`), so `Printer.hasExternalCamera` keeps that one fact and **never the
  URL**, which the server returns as typed, userinfo included. The server would also serve a webcam
  Moonraker reports without one being set up (`_moonraker_discovered_camera_source`); the web ignores
  it and so does the app, so such a Klipper has no camera button until a URL is set.

### A print in progress on a Klipper and an OctoPrint (measured 2026-12-11, `printbuddy:dev` + stand-ins)

Started from storage with a long G-code (400 `G4 P500` dwells), so the stand-ins keep printing;
`test/fixtures/printbuddy/status_klipper_printing.json` and `status_octoprint_printing.json` are the raw
`GET /printers/{id}/status` of each, mid-print.

- **No layers, no time left**: `layer_num: 0`, `total_layers: 0`, `remaining_time: 0`, `speed_level: 2` (a constant,
  not a reading: speed stays gated by `canSetSpeed`). A card that prints the pair shows `0/0`; the web shows layers only for `total_layers > 0`
  (`PrintersPage.tsx`, `hasCompactLayers`), and so does `PrinterStatus.reportsLayers` now, on the cards,
  the wall tile, the controller's saver, the watch and the home widget.
- **What a status carries while it prints**: `state: RUNNING`, the file in `current_print`,
  `subtask_name` and `gcode_file` (a bare name, no `/data/Metadata/` path), a float `progress`,
  `cover_url` and `current_archive_id` (the server archives the print), and `awaiting_plate_clear:
  true` during the print, where it is `false` idle.
- **Pause, resume and stop work on both** (`POST print/{pause,resume,stop}` → 200); the state follows
  one poll later (`PAUSE`, then `RUNNING`). A stopped Klipper job reads `FAILED`, an OctoPrint one
  `IDLE`; the Klipper stand-in is also `FAILED` / `FINISH` after a short job. The Klipper stand-in
  refuses a start while a job runs (the route's bare 500, see above), and a status can show `IDLE` a
  poll after one has started, so a contract test asks again rather than trusting a state.
- **The contract suite runs one file at a time** (`--concurrency=1`, as CI does): two files that
  each start a job on the same stand-in fail each other.

## Deliberate deviations from the web

The web is the default ([AGENTS.md](../AGENTS.md)); these are the places the app follows
the server's rule or its own on purpose, each decided with the options in front of the
maintainer. Add to the list instead of deviating silently.

- **Start on an ownerless job** is offered to `queue:update_own` (the server claims it,
  server #1670); the web greys it. `queue_providers.dart`.
- **Upload is hidden in a read-only external library folder** (the server answers 403); the
  web offers it. `file_manager_screen.dart`.
- **Linking or unlinking a project's folder** needs `library:update_all`, the server's rule;
  the web has no such control on the project page. `project_detail_sections.dart`.
- **Printer edit, model "Not set"** sends `model: null` and clears the model; the web omits
  the key (`form.model || undefined`) and keeps the old one. `printer_create.dart`.
- **Nozzle-rack picker** keeps the app's two warnings ("the pick no longer fits", "no
  position holds this nozzle"), which the web lacks. `queue_mapping_sheet.dart`.
- **Billing**: no `created_at` on a manual print, a ledger row cannot be taken off its
  center, an empty budget amount means no budget, the ledger pages with "load more"
  instead of page buttons, and the personal center's edit sends only the budget. See
  [40-billing.md](40-billing.md).
- **The compact AMS tile names a slot from its material on, brand dropped**
  (`slotNaming(subBrandFirst: true)`: `tray_sub_brands`, then the preset, the spool, the
  type, then `fromMaterial` cuts everything before the slot's `tray_type`). The server
  writes a configured slot's sub-brand as "brand material subtype" (`inventory.py`), so
  the brand is already in it; the row, like the web, keeps it. A slot holding a Bambu spool
  reads "PLA Matte" in the tile and "Bambu PLA Matte" in the row; a name that does not hold
  the material as a whole word, or reads "Support for PLA", stays whole. A modifier in front
  of the material ("eSun Silk PLA") is cut with the brand: it cannot be told from a
  two-word brand without a list. The sub-brand also hides a preset or spool the slot was given,
  and the tile has no third line to say so. The tile never asks the server for a name.
  `printer_card_compact.dart`.
- **A server filament name loses its ` @printer` tail** ("Bambu PETG HF @BBL X1C" reads
  "Bambu PETG HF"): the row sits under its printer already and the tail only eats the
  line. The web shows it whole. Cut in `AmsSlotConfigRepository.filamentNames` by `presetDisplayName`,
  from the last `@`.
- **"Dismiss all" reads the status back** and says "the printer still reports N errors"
  when the fault returned; the web shows its "cleared" toast on the 200 alone.
  Phone and watch. [The section above](#clearing-hms-errors-does-not-clear-a-standing-fault).

## Two live-view cameras (#3870)

No version row: the status keys `cameras` / `active_camera` and the printer keys
`detection_camera*` say whether the server has it (an older one drops a `PATCH`
of the latter unseen). Both status keys are in every REST and WebSocket status,
so `mergedWith` does not inherit them. A switch does not end the MJPEG response:
the server restarts its capture inside it (`routes/camera.py`, `if switched:`),
so a viewer keeps its connection. A REST poll asked before a confirmed switch
still answers with the old camera (`ingestPoll(askedAt:)`).
