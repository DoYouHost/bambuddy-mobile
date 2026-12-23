# Server gates — what each one is for

Every row of `ServerVersion.introducedIn`
([lib/core/api/server_version.dart](../lib/core/api/server_version.dart)) says which
bambuddy release introduced a capability. This file says **why that row exists**, what an
older server does without it, and what it costs to be on the wrong side of the threshold.
The enum keeps one line per member; the argument lives here. Commit hashes and landing
dates of the individual server changes are in git history of this file and in the server's
own log; what stays is what an older server does and what the app does about it.

Read this before adding a gate — most of the work is deciding whether you need one at all.

## When a version gate is the wrong tool

A threshold is the weakest of the three answers the app has. Prefer, in order:

1. **A refusal (403).** The route is there and this session may not use it — a question no
   version can answer.
2. **An observation.** The server revealed the capability in its own payload, or answered
   404 to the whole route family. The question is answered outright rather than inferred
   from a number.
3. **The version table**, for before anything has been seen — and for the one case
   (`chamberMaxTargetC`) where nothing can ever be seen.

`ObservedCapability` implements that order. A gate is load-bearing only where being wrong
is expensive **before the first reply comes back**, or where the server gives no sign.

The case that forces a gate is the **silent drop**: FastAPI models that do not forbid
extra fields take an unknown field, say nothing, and ignore it. A control that appears to
work and changes nothing is worse than no control, and no reply distinguishes the two — so
nothing can be observed and the version (or the server's schema, below) has to decide.

## Reading the thresholds

- **Numeric base only** (`major, minor, patch, micro`). `supports()` compares nothing
  else, deliberately: a feature ships during its release's beta cycle, so `1.2.6b1` has to
  count as 1.2.6. The alternative takes `auto` away from a server that stores it.
- Most rows landed *inside* the 1.2.6 or 1.3.x beta cycle, which the numeric base cannot
  split finer. A "daily older than the commit" is told yes and gets the early cost; each
  row says what that costs.
- **Three rows are in the old numbering** (`printerSensorHistory` and `batchGrouping` at
  `0.2.4.8`, `batchListing` at `0.2.3`). The project renumbered the 0.2.5 cycle to 1.2.5
  partway through; every 1.x outranks 0.2.x, so one row covers both schemes. Written as
  `(1, 2, 4, 8)` the heater row would hide the chart on exactly the 0.2.4.x servers that
  serve the route.
- An unmapped feature answers **no** (`server_version_test.dart` fails on a missing row),
  which keeps the app on the contract every server generation accepts.

## The gates

"Row decides" means no observation exists, so the version is the only answer. "Early" is
what being told yes by a daily older than the commit costs.

### Calibration and chamber

**triStateCalibration — 1.2.5.** `bed_levelling` / `flow_cali` / `nozzle_offset_cali` stored
as `off`/`on`/`auto`. Sending `auto` to a server that stores booleans is a **422**
(refused, not dropped). `QueueRepository.triStateCapability` reads the answer off the
payload and outranks the row, which cannot be trusted alone: `0.2.5b2` is a beta of the
very release that introduced the options yet sorts below `1.2.5`.

**chamberTemp65 — 1.2.6.** `MAX_CHAMBER_TEMP_C` 60 → 65: a *value*, and the one gate that
can never be observed (the only probe would heat somebody's chamber). The bound is a
`Query(le=…)`, so an older server answers **422** for 61–65. 60 whenever the version is
unknown; for a flavor with a manifest the bound comes from the document, capped at 65.

### Library and queue

**crossModelVariants — 1.2.6 (#671).** `POST /library/variant-groups`, `variants[]` on
queue create. `LibraryRepository.variantsCapability` observes it. Folding a group into one
card (#3628) has no row: the listing is asked `with_variant_members`, which an older server
ignores, and a file with no `variant_position` is never folded.

**libraryQueueTarget — 1.2.5.6 (#3112).** `printer_id` / `target_model` on
`POST /library/files/add-to-queue`. `AddToQueueRequest` forbids no extra fields, so an
older server queues the files unassigned and says nothing; nothing to observe. Early: the
choice is dropped (the queue screen can still assign rows one by one).

**libraryFileExtras — 1.2.6 (#3077).** Photos, a link and notes on a library file
(`photo_count` / `external_url` / `has_notes` on the listing, `photos` / `source_url` on
the detail). `LibraryRepository` observes `photo_count`, so the row only speaks before the
first listing. Early: a screen whose photo routes 404 and whose link `FileUpdate` drops.

**batchOrders — 1.2.5.3 (#342).** Per-plate targets on `/queue/batches`, `PATCH` and
`/dispatch` on one batch. `BatchRepository` observes `has_targets`. Early is the worst kind
of drop on create: `PrintBatchCreate` ignores `plates` / `due_date` / `notes` /
`project_id` and the "order" comes back as a grouping that owes nothing, while `PATCH`
answers 405 and `/dispatch` 404. `can_dispatch` / `dispatchable_count` (#2960, 1.2.5.4) are
not a row: the model reads their absence as "every owed run can be queued".

**batchListing — 0.2.3.** `GET /queue/batches` and `GET`/`DELETE` on one: the orders entry
in the queue's bar. Any list answer observes it (a 200 present; a 404, 403 or a 422 absent
— `GET /queue/{item_id}` refusing "batches" before v0.2.3). The same row gates the print
form's copies field (`quantity` arrived with batches; a server before it queues one copy
silently). Early: an error page, nothing silent.

**batchGrouping — 0.2.4.8.** `POST /queue/batches` and `…/ungroup` (405 and 404 before).
Only an order row (`has_targets`) observes it; otherwise the version decides. Early: a
refused button.

**printOutcome — 1.2.6 (#1898).** `user_verdict` / `user_verdict_source` on
`PATCH /archives/{id}`, four verdict fields on `ArchiveResponse`, `confirm_outcome` on the
queue. Both writes are silent drops (`ArchiveUpdate`, `PrintQueueItemCreate`).
`ArchiveRepository.outcomeCapability` observes `confirm_requested` and
`QueueRepository.outcomeCapability` observes `confirm_outcome` on any row. Early: a verdict
the reply shows was not stored (`setVerdict`'s `applied`) or a job that finishes without
asking.

**queueDuplicate — 1.3.3 (#3440).** `POST /queue/duplicate` with `{item_ids}` (1 to 500):
cloned on the server so it keeps project, rack pick and slicer mapping. The answer is
`{created_ids, skipped_count}`: jobs the caller may not see, that are not
`pending`/`printing`, and printer-card uploads are skipped and counted, never refused, so a
200 is not "all done". A refusal, not a silent drop; row decides (404/405 before). Early:
one 404 after a tap. Requests are cut into pieces of 500.

**queueLabel — 1.3.3 (#3847).** The user's own label (`?label=` on `/queue/history` and
`/queue/history/clear`). An older server drops `label` silently and a label-only bulk
update is a 400 ("No fields to update"). `QueueRepository.labelCapability` watches the key
on rows. **A filtered clear is not left to the version**: a server without labels ignores
`?label=` and would clear the whole history, so `clearHistory` sends it only after a row
has shown the field.

**queueTodo — 1.3.3 (#3615).** `GET /queue/todo`. An older server answers **422** (`todo`
falls into the `/queue/{item_id}` path capture, "not an int"), so the app reads 404, 405
and 422 as "no route" (`treatPathCaptureAsAbsent`) and 403 as this session's refusal.
`QueueRepository.todoCapability` observes it on the route and outranks the row; the
provider does not ask a server it has seen answer no.

**clearsPlate — 1.3.3 (#3576).** `clears_plate` on a queue job, library file and archive.
**A silent drop below it** (`PrintQueueItemCreate`, `PrintQueueItemUpdate`, `FileUpdate`):
the control is hidden, not merely left unsent. Both repositories observe the key into one
latch (`clearsPlateCapabilityProvider`). Switching it **on** takes `printers:clear_plate`
(403 naming it); off, and an edit that sends the value a job already has, take nothing
(`10-server-contract-traps.md`).

### Slicer

**sliceLayoutOptions — 1.2.6 (#2548).** `auto_orient` / `auto_arrange` on `SliceRequest`.
**The reference silent drop:** the model does not forbid unknown fields, so an older server
drops them. The controls must be *hidden*, not merely left unsent.

**processOverrides — 1.2.6.** `process_overrides` on `SliceRequest` plus
`GET /slicer/preset-values`. Same hazard, but that endpoint 404s on older servers, which
`SlicerRepository` uses as the outranking observation.

**sliceNozzles — 1.3.3 (#3136, #3270, #3814).** `nozzle_volume_type` and `filament_map` on
a slice request and pipeline, `nozzles` / `rack` on `GET /slicer/loaded-spools`. **A silent
drop**: a High Flow or Left pick would slice as if never made.
`SlicerRepository.nozzlesCapability` observes `rack` on a loaded-spools row; with no printer
online the version decides. The 1.3.3b1 dailies of 2026-11-22 to 12-02 have flow and sides
without `0` (auto) and without `rack`: they are offered by version and answer 422 to a map
with a 0.

**queueExtraModels — 1.4.2 (#2590).** `extra_target_models` on a queue job; the dailies of
1.4.1b1 had it, the 1.4.1 release did not (measured). **A silent
drop**: the job would wait for the target model alone. Every queue row carries the key from
the feature on (`QueueRepository.extraModelsCapability`). The server refuses a model that
is not G-code compatible with both the target and the sliced-for model, or has no active
printer (400), and drops the list itself on a new target or a printer.

**sliceObjectRotations — 1.4.1 (#3971).** `object_rotations` on a slice request. **A
silent drop**: the file would be sliced as it lies. An entry names an object by its place in
the `<build>` list of `3D/3dmodel.model` (the preview page reports it,
`tool/gcode_viewer/src/model_entry.js`); one entry per object, degrees turned X then Y then Z, `translate_*_mm` from where it stands.

**sliceOnePerPlate — 1.4.1 (#2818).** `one_file_per_plate` on a slice request,
`library_file_ids` / `archive_ids` on its result. **A silent drop**: the older server writes
one multi-plate file. The dailies of 1.4.1b1 before 2026-12-21 are offered it by version and
drop it; their OpenAPI document says no.

**sliceFilamentSettings — 1.3.3 (#3878).** `design_filament_setting_keys` and
`filament_setting_overrides` on a slice request. **A silent drop**: a value typed for a slot
would slice without it. No route to observe, but `GET …/plates` carries it: a server with
the feature sends `design_filament_setting_overrides` on every answer, an empty list
included (`plateListProvider` tells `SlicerRepository.filamentSettingsCapability`, which
outranks the version; a failed read, `PlateList.none`, says nothing; an STL has no plates
answer, so the version decides). What the server does, which the form copies
(`filament_setting_overrides.py`, `SliceFilamentSettings.tsx`): five settings with a range
each; a value outside it or not a plain decimal is **dropped with a warning and the slice
cuts without it**, so the form checks first and blocks Save. Temperatures are whole numbers;
a flow ratio or speed of 0 is refused, a retraction of 0 switches it off. A typed value goes
into every nozzle variant of the filament, a value carried from the file into its own
variant; `design_filament_setting_keys` takes names only and the server reads the values
from the file. The typed value wins. Not sent with "use the file's own settings".
`slice_filament_settings_contract_test.dart` reads the values back from the sliced file.

### Inventory and labels

**usersSlimListing — 1.2.6 (#1894).** `GET /users/slim`. **Listed for completeness;
`StatsRepository` decides by probing and that must not be replaced with this row.** The
route existing is not the same as *this session* being allowed to read it (403 without
`users:read_slim` or `users:read`), and using the row to skip the attempt would resurrect
the numbering trap: a server whose version parses below 1.2.6 while serving the route would
be pinned to the full listing — which an API key is refused outright.

**labelStartingPosition — 1.2.6 (#2879).** `starting_position` on the two label routes.
`LabelRequest` forbids no extra fields: an older server prints from position 1 anyway and
both replies are a valid PDF, so nothing is observable. Early: a wasted sheet.

**labelFields — 1.2.5.7 (#2981).** `fields`, `format`, `dpi` on the label routes (PNG for
one label, ZIP for several). Version-only for the same reason. Measured: 1.2.5.6 answers a
PDF to `format: png`, 1.2.5.7 the PNG (`label_options_contract_test.dart`). Early: a PDF
where a PNG was asked; the app checks the bytes against the format and says so instead of
saving a PDF as `.png`.

**labelStock141 — 1.4.1 (#3937, #4032, #4069).** `dymo_11352` / `dymo_99012`, the `62x29`
tape and QL-600 on the server's printer, the `4x6` sheet page. All enum values, so an older
server refuses them with a 4xx; the dailies of 1.4.1b1 before each one report the same
number. A value the server already holds (tape, model, a saved sheet) is shown whatever
the gate says.

#### labelTemplates — 1.3.0 (server #3296)

Custom label sheets: `GET/POST/PUT/DELETE
/label-templates` and `template: "custom"` with a `layout`. Printing never reads the saved
list — the layout travels with the request; saving, renaming and deleting need
`inventory:update`. Not a silent drop: an older server answers **404** to the list and
**422** to `custom` (its `template` is a `Literal`), so the listing settles
`LabelTemplatesRepository.capability` (`treat404AsAbsent`); the picker fetches it every
time it opens, so no probe. Both the 1.3.0 release and the dailies agree, measured
(`label_templates_contract_test.dart`): a name clashes ignoring case (409, on create and
rename), saving a template again under its own name is not a clash. The client's
`SheetLayout.problem` mirrors the server's `SheetLayout.problem()`, one case per condition;
the contract test posts each case and fails when they disagree.

**Server label printer (#3612) — no row.** Printing is offered from `GET
/settings/ui-flags`: a server with the feature always names `label_printer_configured`
there, an older one does not, and its absence hides the roll format, the print destination,
the spool form's checkbox and the project label. The settings screen goes by the
`label_printer_*` keys of `GET /settings` (a write without them is dropped in silence).
Printing needs `inventory:update` or `projects:update`, the settings `settings:update`.

**spoolMaterialNumber — 1.2.5.7 (#2870).** `material_number` on a spool, the bulk edit and
`GET /inventory/stats/material-numbers`; 1.2.5.6 has none (checked on both images, which is
why the row is not 1.2.6). **A silent drop** (`SpoolCreate`, `SpoolUpdate`, bulk update).
`InventoryRepository.materialNumberCapability` observes the key on the first spool row; an
empty inventory leaves the version, and early there means the first write is dropped. A 404
on the stats route also settles it, a 403 does not. The gate says the server *has* the
number; whether it can be *written* is the backend: Spoolman maps `article_number` onto it
read-only, so the form and bulk edit offer the field to the native backend only.

**spoolLastDried — 1.2.6 (#2863).** `last_dried_at/_temp/_hours` on a spool, `last_dried_at`
on its update. **A silent drop.** `InventoryRepository.lastDriedCapability` observes it on
the first spool row (the Spoolman listing unpacks its `bambu_last_dried_*` extras onto the
same keys). An empty inventory leaves the version, which costs nothing: the date is written
only to a spool that exists. Reading needs no gate.

**spoolModelPresets — 1.2.6.** `GET/PUT /inventory/spools/{id}/filament-presets` and the
Spoolman twin: the slicer preset a spool uses per printer *model*. A route pair, so
`InventoryRepository` prefers the 404. Early: a section offering to write where the write
404s.

**profileDefaults — 1.2.6 (#1326).** `/inventory/profile-defaults` (list, `PUT`, `DELETE`),
`/resolve`, `POST /{id}/apply`, with the Spoolman twin. The server applies a default to
every spool it creates whether or not the app knows, so the gate only decides whether the app
*offers* to read, save and manage one. The listing and `resolve` look no row up (their 404
and 403 both hide the feature); the writes settle nothing (a 404 is a default that is gone,
a 403 a missing `inventory:update`). Measured on 1.2.5.7: the routes 404. Early: a switch
row in the spool form until the first `resolve` 404s.

**spoolSuppliers — 1.2.6 (#2988).** `/inventory/suppliers`, a spool's assignments and
`GET /inventory/stats/suppliers`. A route family nothing shadows (`/inventory` has no
`/{id}` route), so the listing's 404 settles `SuppliersRepository.capability`; so does the
first spool row (`SpoolResponse` defaults `suppliers`). Early: one 404 and a supplier entry
that disappears.

**assignmentMove — 1.3.1 (#1574).** `move` on `POST /inventory/assignments` and
`POST /spoolman/inventory/slot-assignments`: the spool leaves every other slot in the same
commit. Without it a move is two requests with a manual put-back when the second fails.
**A silent drop with the costly side early**: an older server takes `move`, says nothing and
assigns the spool a second time, so it ends up in two slots; the reply is the same either
way. The commit landed on `dev` while `APP_VERSION` still read 1.3.0b1, so the row is 1.3.1
and a 1.3.0b1 daily that has it is merely sent the two-request path, which works everywhere.
The 1.3.0 release carries `move` too and the row stays 1.3.1: a 1.3.0b1 daily from before the
commit would take `move` and keep the spool in its old slot too. Late costs one extra request.

**groupFilamentRules — 1.3.3 (#3522).** `restrict_filaments`, `filament_rule_mode`,
`filament_rules` on a group, `filament_policies` on `/auth/me`. An older server drops the
three keys from a create or update silently. Observed: `restrict_filaments` on a row of
`GET /groups/`. The print side needs no gate (no `filament_policies` reads as "every
filament"). Server enforcement: `POST /queue/` answers 403 naming the filament; the
scheduler holds a job created any other way.

### Archive

**archiveRuns — 1.3.0.** Each print of an archive keeps its note, finish photos, video and
verdict. `GET /archives/{id}/runs` is older (#1378, 1.2.5); new are the keys on each row
and two writes, `notes` on `PATCH /print-log/{id}` and `run_id` on `PATCH /archives/{id}`.
Both are **silent drops** (`PrintLogEntryUpdate`, `ArchiveUpdate`): no note is stored, and a
verdict sent with `run_id` goes to the archive's latest print (measured on 1.2.5.7,
`ws_archive_runs_contract_test.dart`). `ArchiveRepository.runsCapability` observes the
`photos` key on the first runs row; an archive with no prints says nothing. The row is the
release (the commits came on 1.3.1b1 dailies); a 1.3.0b1 daily is told yes at no cost,
because both writes start from a runs row and `runs()` settles the latch off on a missing
`photos` key.

**archiveMerge — 1.3.0.** `GET /archives/merge-count`, `merge-preview`, `POST
/archives/merge` (archives of one file, owner and project merged into the oldest; all three
take `archives:update_all` and `archives:delete_all`). The count settles
`ArchiveRepository.mergeCapability`: a 403 is a session without both rights and an older
server answers **422**, not 404 (`/archives/{archive_id}` fails to parse `merge-count` as an
id; measured on 1.2.5.7). Below the row the count is never asked. On a contract stack a
group is always held back as `busy`: an upload counts as just printed for 30 minutes
(`archive_merge.py::_JUST_PRINTED`).

**archiveCalendar — 1.3.0.** `GET /archives/prints`: prints ended in a range of calendar
days (`tz` is the device's zone). An older server answers 422 like `merge-count`;
`printsBetween` returns null and records the absence. Not a missing feature: the calendar
places each archive as its one print, which is all an older server can say. On a live
server the row changes nothing (`printsBetween` asks whatever the row says).

**printLogCostEnergy — 1.2.6 (#2636).** `cost` / `energy_kwh` / `energy_cost` on a print-log
entry and the `sort_by` / `sort_dir` query params. Both halves are silent below it, in the two
ways that make a gate necessary: the three fields were written to the table all along but
never named by the serialiser, so they arrive **absent** and parse as `null`, exactly like a
run made without a smart plug (showing the columns anyway would put "no energy recorded"
against every row of a server that records it); and `sort_by` on an older server is an unknown
query param that FastAPI drops, so the list comes back `created_at desc` whatever was asked.

**archivePrinterMedia — 1.2.6 (#2853).** `GET /archives/{id}/printer-media` and the
media-download token pair. A route family, `ArchiveRepository` prefers the 404. Early: a
sheet that opens onto nothing, so the entry is hidden until this says yes.

### Printers

**printerSensorHistory — 0.2.4.8.** `GET /printer-sensor-history/{id}`: readings behind the
temperature tiles' chart. It 404s before, and reading it also needs
`printer_sensor_history:read`, so `HeaterHistoryRepository` treats both answers as
outranking the row (a version cannot see a permission). Old numbering, see **Reading the
thresholds**.

**printerFilesDownloadJob — 1.2.6 (#2850).** `POST /printers/{id}/files/download-job` and two
routes: a download prepared in the background. A route family; `PrinterFilesRepository`
prefers the 404. Free either way: the legacy `download-zip` is on every server.

**printerLocations — 1.2.6 (#2962).** `/printer-locations/*`: places a printer can be filed
under, with icon and colour, and three writes. A route family nothing shadows, so the
listing's 404 settles `PrinterLocationsRepository.capability`. Early: a "Manage locations"
link that opens onto an empty screen until the screen's 404 hides it. **The writes settle
nothing**: their 403 is a missing `printers:update`, which no API key can hold — the screen
is read-only for a key. The free-text `location` string the printer form sends is unchanged.

**locationHaSensors — 1.2.6 (#2827).** `GET /location-ha-sensors/` and per-location
readings through the server's Home Assistant connection. A route family; the gate only
spares one 404 on a known-older server: nothing is offered until the listing comes back
non-empty.

**scheduledDryings — 1.2.6 (#2638).** `GET/POST/DELETE /scheduled-dryings`: a manual AMS
drying run started later. The gate decides whether the drying sheet offers "Later" before the
first listing comes back (an offer ending in a 404 costs a filled-in form).

**dryingPlan — 1.3.3 (#3892).** `GET /printers/{id}/ams/{ams}/drying-plan` and
`dry_target_temp` / `dry_filament` / `dry_duration_hours` on the AMS unit. **Its 404 settles
nothing**: the handler raises one of its own for an unknown printer and unit, so an observed
404 could be a row and not the route. `PrinterCommandsRepository.dryingPlan` reads a 404 as
"no plan" (null, the sheet as it always was) without learning from it; a 403 settles the
latch for the session; the row decides before the first answer. A unit that cannot dry
answers **400** "This AMS unit cannot dry" — a failure, the sheet says it could not load the
recommended settings and shows the presets. The stack has no AMS that dries, so
`drying_plan_contract_test.dart` reads the parsed keys off the server's OpenAPI schema. API
key: `PRINTERS_READ` → `can_read_status`, full.

#### externalSlots — 1.3.3 (server #3874)

`GET /printers/{id}/external-slots` and
`PUT …/{tray_id}`: a name and optional link per external spool input, keyed by global tray
id (254 and 255, 247 to 255 on a rack printer). **The read's 404 settles the latch**: its
handler looks no row up and lists what exists, so even an unknown printer answers `200 {}`
(`external_slots_contract_test.dart`); a 404 can only be the route missing
(`treat404AsAbsent`). The write is the other way round (`404 "Printer not found"`) and sits
behind a pencil that exists only for `canUpdatePrintersProvider` with the latch open, so it
never learns anything. A server before the route reads as "no names"
(`PrinterCommandsRepository.externalSlots` answers an empty `ExternalSlotSettings`).
`GET /bulk/external-slots` is not used (one cached read per printer card). The server
stores a trimmed name (50 characters) and a link of at most 500 that is an absolute http(s)
address; anything else is a **422** ("check the links"). The app checks the same rules first
(`safeExternalLink`, a port of the web's) and again where it opens a link. Both empty
forgets the input. API key: the read is `can_read_status`; the write is `PRINTERS_UPDATE`,
outside a key's scopes, so a key gets no pencil.

**amsHtLoad — 1.3.0 (measured on the images).** `POST /printers/{id}/ams/load` and `/unload`
with an AMS-HT unit id (128..135) as `tray_id`. 1.2.5 and 1.2.5.7 answer **400**
("tray_id must be 0..15 …"), 1.3.0 and 1.3.1 load it. A refusal, but the app sends no AMS-HT
id until the row says yes, so nothing is observed. Early: one 400 after a tap; late: Load and
Unload hidden on an AMS-HT slot.

**ams3hUnloadAll — 1.3.3 (#3531).** `POST /printers/{id}/ams/unload-all`: unloads every AMS
3H slot of an H3C whose filament is in its hotend. Measured (`h3c_contract_test.dart`): 1.3.2
answers 404/405. Row decides; early: one 404 after a tap. The route's own refusals are 400
(no AMS 3H on the printer, or not connected) and 409 (no slot has its filament in the hotend);
the button's visibility rule (`state == 27` on a tray of the unit) and its lock while the
printer is out of reach keep both rare, but a stale frame still gets a 409, worded
`amsUnloadAllNoneLoaded`. The P3C's AMS 3P uses the same route (#3737): its tray state is 27
loaded or not, so the button and Load/Unload follow the tray's `in_hotend`; a server that
sends none refuses tray ids 37-43 with a 400 and the app offers neither
(`AmsUnit.takesSlotCommands`, `p3c_contract_test.dart`).

#### wled — 1.3.1 (server #1528)

`wled_config` on a printer row and `PATCH /printers/{id}`
and the three `…/wled/{presets|test-connection|test-preset}` routes. The write is a **silent
drop** (`PrinterUpdate`): an older server answers 200 and stores nothing.
`PrintersRepository.wledCapability` is settled by the **key on the printer row**
(`PrinterResponse` sends `wled_config`, null or not); an empty fleet leaves the version.
`saveWledConfig` reads the same key off the `PATCH` reply and throws when it is missing, so
even a server downgraded mid-session cannot report a save that did not happen. The three
routes settle nothing (404 printer gone, 403 missing `printers:update`, 502 a WLED that did
not answer); all four need `printers:update`, which no API key can hold, so the hub entry
also reads `canUpdatePrintersProvider`. On 1.2.5 the routes answer 405, not 404; the app
never calls them there.

**apiKeyNotificationScope — 1.2.6.** `can_send_notifications` on an API key (the one door to
`POST /notifications/app-message`). `APIKeyCreate`/`APIKeyUpdate` forbid no extra fields, so
an older server issues a key that cannot send — a switch that reads as on and does nothing.
`ApiKeysRepository.notificationScopeCapability` observes the field on the first row of
`GET /api-keys/`. Early with no keys yet: the issued key lacks the flag. A key that already
holds it keeps its switch either way, so it can be taken away.

**Queue preheat (#3839) — no row.** `queue_preheat` in a printer status and `preheat_note`
on a job are read when present; `POST /queue/{id}/start-now` is reachable only from the stage
they describe.

**3D Filament Profiles (#2981) — no row.** `ThreeDfpRepository.capability` is probed with
`GET /threedfp/status`: 404 on an older server, 403 for a user without `threedfp:auth` or a
key without cloud access. The spool links are inventory data with no such fence.

### Projects and maintenance

**projectFileStatus — 1.3.3 (#3745).** `queued_count`, `printing_count`, `failed_count`,
`rejected_count` beside `completed_count` on `GET /projects/{id}/file-progress`;
`completed_count` stops counting rejected runs. An older server sends the finished count
alone, so the others read zero and a file whose prints all failed looks untouched: the
per-file status line, the filter and the planned sets are hidden there (the sets bar stays).
`ProjectsRepository.fileStatusCapability` watches `queued_count`; early: filters that show
nothing under Queued and Printing.

**maintenanceLog — 1.3.2 (#3557).** A log of every maintenance reset: `GET
/maintenance/printers/{id}/log` (pages of 1..500, newest first, `{items,total}`), the CSV of
one printer (`…/log/export`) and of every printer, the cleanup of entries older than N days
(`DELETE …/log?older_than_days=`, 1..36500) and the delete of one entry (`DELETE
/maintenance/log/{id}`, which does not undo the reset). Measured: 1.3.2 and the 1.3.3b1 daily
serve it; before it was not measured (expect 404/405). Row decides. API key: reading and both
exports are `can_read_status`; cleanup and delete need `maintenance:delete` →
`can_manage_maintenance` only (403 otherwise). The CSV starts with a byte order mark and its
text columns are written as text, never formulas; the cleanup keeps at least the last day and
an age outside 1..36500 is a 422, not clamped.

**maintenanceCountedIntervals — 1.3.3 (#3086).** `prints` and `grams` as `interval_type` on
a maintenance type and `custom_interval_type` on a printer task, with
`count_since_maintenance` / `count_until_due` on each task's status. An older server holds
both fields to `^(hours|days)$`: a **422**, not a silent drop. Only the type form reads the
gate. `MaintenanceRepository.countedCapability` settles it off the overview; a fleet with no
task leaves the version.

### Printbuddy rows (no Bambuddy release)

**printerFileUpload** and **printerProviders** are `(999, 0, 0, 0)`: a threshold nothing
reaches, which is how the table says "never" for a flavor whose declared rung is a manifest.
`printerFileUpload` (`POST /printers/{id}/files/upload` and `/files/start`) is `flavorOnly`:
yes from the declared rung (both routes in the schema) or the observation
`PrinterFilesRepository.listFiles` makes (a Printbuddy's listing carries
`supported_print_extensions`, a Bambuddy's does not; the demo, a Bambuddy by version, turns on
through that key); the file manager shows **Upload** and **Print** only when it is true
**and** the provider can (`PrinterTraits.canUploadFiles`, `canStartFromStorage`).
`printerProviders` (`provider` on `POST /printers/`) is observed on any row of the printer
listing (`PrintersRepository.printerProvidersCapability`, since the demo's list mixes shapes)
and declared by `RequestFieldSpec('POST', '/printers/', 'provider')`; the add form shows the
type picker only when true. Being wrong costs a picker on a server that would ignore the field.

## Not a row: the bed-jog sign (server #1334)

`POST /printers/{id}/bed-jog` takes a signed nozzle-bed gap. From v0.2.4.1 up to v1.2.5.5 the
server negated it on the A1 family itself; from v1.2.5.6 it does not. Nothing in any payload
shows which, and a wrong guess is not a silent drop but a nozzle driven into the plate (the
jog is unguarded, firmware ignores soft endstops on MQTT G-code). So it is decided in
`lib/core/api/capabilities/bed_jog_resolver.dart`, not by `supports()` (the arithmetic stays in
`lib/core/printers/bed_jog.dart`):

- **Release numbers settle it** — which is why it is not a row: `supports()` ignores the
  prerelease, and the one build number that does not settle it is a prerelease (every 1.2.6
  daily reports `1.2.6b1`, before and after the fix).
- **For `1.2.6b1` and an unknown version, `/openapi.json` is read.** The `distance`
  description changed in exactly the two commits that changed the behaviour, and only the
  flipping generation says the backend "translates this into the right G-code Z sign". The
  probe looks for that frozen sentence. The document is outside `/api/`, so no session type is
  refused it; ~1 MB, fetched only for an A1 / A1 Mini on those versions, once per regained
  contact.
- **The version is read fresh**, not from `ServerVersionService`'s cache, after every regained
  contact (a 1.2.5.5 upgraded in place to 1.2.5.6 would otherwise keep reading as flipping). A
  failed read is unknown, never the earlier answer.
- **A server that is not a Bambuddy is read by its words alone.** A fork's version number
  means nothing here and the absence of the flip sentence proves only that it is absent. The
  jog opens on a **positive** statement, the sentence "no per-model sign translation exists"
  (Bambuddy 1.2.5.6 and later, Printbuddy), and on nothing else; neither sentence, or both, is
  unknown. A failed identity read is read the same way (not as a Bambuddy, not as the flavor
  the profile holds: the server may have been replaced behind the address).
- **Anything else is unknown, and the Z pair is replaced by a note.** Only the six model names
  the old server flipped depend on this; the A2L and every bed-on-Z printer get the same sign
  everywhere. **A printer with no model gets no Z jog either** (plate or toolhead is a question
  about the machine; the model comes from the printer row — REST `/status` carries none).

`test/contract/bed_jog_contract_test.dart` reads the G-code the server publishes to the
stand-in printer, the only place the sign is visible.

## Not a row: which server this is, and the ladder (Printbuddy, #80)

The design is in [20-printbuddy-support.md](20-printbuddy-support.md) §4.1 (identity,
flavor, acceptance by structure) and §4.2 (the ladder and the manifest); what a gate author
needs:

- `ObservedCapability.supported` resolves, in order: a **refusal** (403), an **observation**
  (a 404 latch, a payload key), the **declared** rung, and the latch's `whenUnknown`. The
  first two are the server's own answers and outrank everything. What stands third is the
  flavor's (`CapabilityPolicy` in `server_flavor.dart`): `bambuddy` → `ServerVersion.introducedIn`
  unchanged and **the manifest is never read**; `printbuddy` and `other` → the server's
  manifest.
- **Fail closed.** `ServerVersion` is produced only for a flavor whose numbering means
  something (`ServerFlavor.trustsVersionNumber`; today only `bambuddy`). For any other server
  `ServerVersionService.current()` is `null` however well `0.2.5.7b1` parses, so every
  versioned gate answers *unknown* and takes its own `whenUnknown`; a control with no probe
  and `whenUnknown: false` stays hidden.
- **The manifest** is the server's `/openapi.json`, read through the app's own client
  (private CA, mutual TLS, Cloudflare Access cookies work as for every request), decoded in an
  isolate and reduced to the answers to `capability_specs.dart` — a `CapabilitySpec` per
  `ServerFeature`. A spec answers `true`, `false` (the document was read and the route or
  field is not there) or `null` (cannot read this document: a dangling `$ref`), and `null` is
  never "no". Cached under `(address, flavor, build id, spec-set hash)`, believed for 24 h and
  never across another build. One chamber **value** is read the same way and capped at 65 °C.
- **Why a field in a schema is the oracle for the silent drop** (the reason most rows exist):
  an old server drops an unknown key *because* its model has no such field, so absence from
  the schema is the drop and presence is a model that honours it. The reverse — declared and
  ignored — is a server bug only a round trip can see.
- What this deliberately does **not** do: widen a Bambuddy (the document says 1.2.5.7 serves
  15 features the table keeps behind 1.2.6 — a separate product decision, see "Still open" in
  the Printbuddy doc); push into a latch (the manifest is a provider the gates watch, and the
  async path reaches it through `ServerVersionService.declares`); carry the bed-jog sign.
- `ServerFlavor`, `ServerIdentity` and the bed-jog resolver are importable only under
  `lib/core/api/`, `lib/core/auth/`, the diagnostics and usage code, the demo,
  `server_profile.dart` and `providers.dart`
  (`flavor_import_guard_test.dart`). A screen asks a capability, never a flavor.
- `test/contract/capability_oracle.dart` asks the same specs of every real server's own
  document: every question must be readable; a Bambuddy's table must never claim what its
  document lacks; the document's chamber bound is never below the table's; and the verdicts in
  `expected_capabilities.json` for that build must hold, so a new difference between two
  servers fails a run until someone explains it.

## Not a row: camera access for one's own prints (server #3854)

`camera:view_own` lets an account watch a printer only while it runs a queue job the account
created. Nothing is gated: only a server with the feature can grant the permission.
`cameraAccessProvider` (`lib/features/camera/camera_access.dart`) is the web's rule:
`camera:view` always; `camera:view_own` while a print runs and `GET
/printers/{id}/camera/access` says yes, asked again every 30 s, on another file and after
regained contact. The server ends such a stream with the print and answers the next request
403, on which the full-screen view asks again at once. An API key cannot hold the permission.

## From latch to screen

How an answer is decided is `ObservedCapability` (above). How it reaches a widget is one
path, the same for every capability:

```
repository                      lib/providers.dart                     screen
ObservedCapability ──notifies──► capabilityGate(latch) ──────────────► .orFalse / .offer
  (watching / probe)               ▲                ▲                  settledGate (outside a build)
                        serverVersionProvider   serverContactEpochProvider
```

- **The latch lives in its repository** (`xCapability`) and is settled by the requests that
  repository already makes, through `watching(...)` with the `observing:` its handler
  warrants. A capability the server never shows (`printLogCostEnergy`,
  `labelStartingPosition`, `sliceLayoutOptions`) still gets a latch — never observed, so the
  row decides — to keep one shape.
- **`capabilityGate`** turns it into a `Provider<AsyncValue<bool>>`, derived synchronously: no
  loading frame once the answer is known, and an observation reaches the screen the moment the
  latch records it (no invalidation, no `autoDispose` to "ask again"). Loading only while the
  version read or a probe is out, and not even then for `whenUnknown: true`. A repository that
  cannot be built (no profile) is `AsyncError`, which every reader folds into "no".
- **`serverVersionProvider`** is read once for the shell (`warmServerAnswers` in
  `root_scaffold.dart`), not by the first widget that needs it.
- **`serverContactEpochProvider`** counts regained contacts (bumped by
  `PrinterStatusesNotifier` on the first WebSocket frame or poll after a gap, including every
  return from the background). A version read or probe that met no network is asked again once
  per bump, so an app started away from the LAN recovers without a restart.
- **`refusalsForgottenProvider`** is bumped by the dashboard's pull-to-refresh: every gate
  drops the refusals its latch recorded before it (a control a 403 hid never calls its route
  again, so a permission granted on the server would otherwise wait for a restart). Refusals
  only: a 404 is the server, and the repositories stay.
- **A probe** (`ObservedCapability.unversioned(probe: …)`) is for a gate that hides an entry
  point nothing else asks about early — pipelines, whose drawer tile is built only when the
  drawer opens. Warm it in `warmServerAnswers`. Anything a screen fetches anyway needs no
  probe (the tag catalog, kept watched by the file manager, settles the tags latch).

Reading a gate:

| Situation | Read |
|---|---|
| Entry point to a route that may not exist | `.orFalse` — hidden while unknown |
| A button the user waits to press | `.offer` — disabled while unknown |
| Should be shown while unknown | `whenUnknown: true` on the **latch**, then `.orFalse` |
| Code outside a build | `await settledGate(container, gate)`, the container taken before the first `await`; a flow started unawaited reads an error as "no" (`.catchError((Object _) => false)`) |
| An async provider that depends on it | watch the gate and **stay loading** while it is unanswered — never resolve an empty value from "unknown" (`spoolPresetOverridesProvider`: a form seeds from it once and a save replaces the whole list) |

Combining: `a.and(b)` — a settled "no" on either side wins, an error is handed on. It
evaluates both sides, so a synchronous "no" that has to save a request
(`canUsePipelinesProvider` before the pipelines probe) is an `if` before the watch.
`capability_gate_shape_test.dart` fails on a `FutureProvider<bool>` gate and on a
`maybeWhen(data: (v) => v, …)` read.

Not on this path, on purpose: gates over `/settings` (`serverGate`, same idea over one warmed
fetch), permissions from `/auth/me` (a synchronous input to a gate), and latches that choose
*how* to call rather than whether a control exists (download jobs, media token,
`StatsRepository._hasSlimListing`, `QueueRepository._hasHistoryRoute`, the inventory backend
from `/spoolman/status`). Nor the Manyfold tab of Model Sources (#1471): the screen needs
`/manyfold/status`'s payload anyway, made each time it opens, so 404 and 403 read as "no tab"
and no latch would learn anything. The AI failure detection item on the print panel is the
same kind of read; see [30-screens.md](30-screens.md).

### Why the path is shaped like this

- **The re-ask signal is `PrinterStatusesNotifier._sawServer`**: the first WebSocket frame
  *or* poll after a gap. A WebSocket-only signal misses a server whose socket is blocked while
  REST works; a resume-only one misses offline to online in the foreground.
- **`serverContactEpochProvider` is never reset, not even per server**: watching the profile
  would make every gate test need a profile override, and a new server rebuilds every latch
  anyway.
- **`probeIfUnknown(epoch:)` remembers the epoch it failed at**, otherwise a failed probe
  notifies, the gate rebuilds and probes again as fast as being offline can fail.
- **`whenUnknown: true` gates read `AsyncData(true)` while the version is in flight**, or the
  heater chart's glyph shifts its label when the answer lands.
- **`capabilityGate` returns `AsyncError` when the repository cannot be built**; without it
  archive widget tests threw into `build`.
- **`forgetRefusalsBefore(epoch)` only marks the start on its first call**, or a gate rebuilt
  for another reason would drop a refusal it had just heard. Invalidating the repositories
  would refetch the queue and every provider built on them.
- **An async provider fed by a gate stays loading while the gate is unanswered**
  (`Completer().future`) and fails on a gate error.
- **Tags have no probe**: the file manager watches the catalog while the gate is not "no"; a
  probe version fetched the catalog twice and opened the sheets on a spinner.

Weighed and **rejected**; do not re-propose without a new argument: gating
`GET /slicer/preset-values` on the process-overrides gate (that request *is* the observation;
gated, a server whose version read failed could never answer yes); locking the queue settings
on a failed `/auth/me` (every permission is presumed on failure, and pull-to-refresh does not
re-ask it); moving `.orFalse` (`AsyncFlag` in `dash_async.dart`, a UI file) next to
`AsyncGate` (possible, not done).

### When a 404 may record absence

`ObservedCapability.watching` defaults to `observing = const {403}`: a 404 does **not** record
"route absent". A route that looks up no row by id opts in with `observing:
treat404AsAbsent`. The fail-safe direction: not recording absence leaves the version table
answering, while recording it wrongly hides a working feature with no explanation. Read the
handler: `_load_printer_or_404`, `_ensure_archive_visible` or its own "X not found" is a
second reason for a 404, so keep the default (before this rule, cancelling a drying, saving a
spool override and purging one archive's `printer-media` each hid the feature everywhere).

One deliberate exception: `POST /printers/{id}/files/download-job` keeps `treat404AsAbsent`
despite `_load_printer_or_404`, because that latch chooses between two **working**
implementations (the new route and `download-zip`): a wrong verdict costs a slower download,
not a feature. The question to ask: does the latch choose an implementation, or hide a
feature?

Test trap: a repository built **without** a version service reads `supported == false` from
the start, so a "404 means no route" assertion passes without a single request. Give it a
`ServerVersionService` with a mocked version, and mutation-check.

## The demo backend

`lib/core/demo/demo_backend.dart` is an in-process server (the API client swaps to it,
nothing leaves the device). It has to present **every** feature the app has, the newest
included, because it is what a reviewer, the guided tour and a first-time user see.

- **A feature built for a new server contract ships its demo in the same branch**: the
  routes, the observed keys the gate reads, and seed data rich enough for every state the
  screen has. A feature built without it is invisible in the demo, because its gate stays
  closed (suppliers once did).
- **The demo's reported server version must never be what hides a feature.** Gates are settled
  by observation first, so serve the key or route the gate observes.
- **Demo copy must be true.** Describe the feature; never invent claims about firmware or
  hardware.
- **The demo can play a Printbuddy** (`DemoBackend.flavor`, from the profile's address
  `http://demo-printbuddy`, offered by the question "Try the demo" asks; the address a reviewer
  types, `demo`, is still the Bambuddy). It answers `/updates/version` as a Printbuddy, serves
  an OpenAPI document that answers every question as the measured one does (`demo_openapi.dart`,
  built by the code the capability tests use, minus `demoPrintbuddyLacks`), sends printer rows
  without the keys a Bambuddy added, and strips from queue, library, archive, project, group,
  maintenance and slicer answers the keys a repository reads to learn a Bambuddy feature is
  there (`_bambuddyOnlyKeys`: an observed key outranks the document, so one left in turned the
  feature back on). `demo_flavor_test.dart` holds both to `expected_capabilities.json`. A fork
  has no billing, label printer, 3DFP or announcements, so the settings answer carries neither
  flag and `/threedfp` and `/announcements` 404 there (`_bambuddyOnlyRoutes`).
- Read the real demo data before writing a fixture that points at its ids.
- Stateful features get a stateful demo (`DemoFinance`, `lib/core/demo/demo_finance.dart`), so
  a write is visible on the next read. A route family the demo answers should filter like the
  server (`GET /queue/` filters `status`, which the resume banner relies on).

### Slicer

`use_slicer_api` is `true`; with `false`, half of the pipelines feature is unreachable. Easy
to break:

- `GET /slicer/preset-values` values are **strings** (`'0.2'`, `'15%'`); a number makes the
  panel treat the field as changed by the user on open. The `standard` tier deliberately has no
  entry, so it answers `sidecar_outdated`, the only path to "defaults from the schema, and why".
- `/library/files/{id}/plates`: a `.3mf` carries `embedded_printer` (spelled as in
  `/slicer/presets`) and the **key** `design_overrides`; a non-3MF omits the key, and the
  absence is the signal that "slice as designed" is not on offer.
- Slice jobs are computed from the clock. `DemoBackend.sliceSeconds` (default 9) is public so
  tests need not wait; restore it in `addTearDown`. It is longer than the dialog's 1.5 s poll
  on purpose (a job finished by the first poll never shows a stage or percentage). The result
  row is created once, on the first poll that finds the job done.
- Library ids: 1 to 5 are sliced output, 6 to 9 sliceable sources (9 is a STEP file); a
  completed slice adds rows from id 20 up.

### Pictures

Thumbnails, photos and camera frames are bundled as WebP under
`assets/demo/{thumbs,photos,camera}/` (about 1.3 MB) and **pruned from the watch APK**
(`wearPrunedAssetPaths` in `android/app/build.gradle.kts`, paired with
`tool/check_wear_apk.py`, which fails if the path reaches the watch).

- The picture key sits in the fixture's own `thumbnail_path` (`archive/demo/<key>.png`),
  `photos` (`<key>.jpg`) and `cover_image_filename`. `DemoBackend.pictureFor(route)` maps an
  image route to `thumbs/<key>` or `photos/<key>`, and to null where the real server would send
  nothing (STEP files, an offline printer, an idle printer's cover).
- `demoAssetFor` (phone only) is what `MediaImage` reads, because the app loads images outside
  Dio and the demo's HTTP adapter cannot answer them.
- Camera: `DemoBackend.cameraFrames(id)` returns a 12-frame loop for printer 1 while it prints
  and a still otherwise; `DemoCameraFeed` (`lib/features/camera/`) plays it in `CameraView` and
  `WallCamera`.

## Adding a gate

1. Find out what an older server actually does: refuse (422/400), 404 the route, or take the
   field and ignore it. The server source at `reference/bambuddy` answers this; `model_config` /
   `extra` on the request schema decides between the last two.
2. If the server gives *any* sign, prefer `ObservedCapability` and give the row only as its
   fallback.
3. Add the enum member, a row in `introducedIn`, and a paragraph here. `server_version_test.dart`
   fails on a member with no row, and its `supports()` test lists the 1.2.6 members (a few
   newer ones have a test of their own) — add yours to the right one.
4. Put the latch in the repository and route every call that can settle it through
   `watching(...)`. A 404 settles it only on a handler that raises no 404 of its own — read the
   handler, then pass `observing: treat404AsAbsent`.
5. One line in the providers: `capabilityGate((ref) => ref.watch(xRepositoryProvider).xCapability)`.
   Read it as in the table above.
6. A probe and a `warmServerAnswers` entry only if it hides an entry point nothing fetches
   before the user reaches it.
7. Tests: the latch in the repository test, with a mocked version service (a latch test without
   one reads `false` from the start and proves nothing); the screen with
   `gate.overrideWithValue(const AsyncData(...))`.
8. The demo serves the key or route the gate observes, in the same branch
   ([The demo backend](#the-demo-backend)).
