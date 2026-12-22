# Server gates — what each one is for

Every row of `ServerVersion.introducedIn`
([lib/core/api/server_version.dart](../lib/core/api/server_version.dart)) says
which bambuddy release introduced a capability. This file says **why that row
exists**, what an older server does without it, and what it costs to be on the
wrong side of the threshold. The enum keeps one line per member; the argument
lives here.

Read this before adding a gate — most of the work is deciding whether you need
one at all.

## When a version gate is the wrong tool

A threshold is the weakest of the three answers the app has. Prefer, in order:

1. **A refusal (403).** The route is there and this session may not use it — a
   question no version can answer.
2. **An observation.** The server revealed the capability in its own payload, or
   answered 404 to the whole route family. Same question answered outright
   rather than inferred from a number.
3. **The version table**, for before anything has been seen — and for the one
   case (`chamberMaxTargetC`) where nothing can ever be seen.

`ObservedCapability` implements that order. A gate is only load-bearing where
being wrong is expensive **before the first reply comes back**, or where the
server gives no sign at all.

The case that forces a gate is the **silent drop**: FastAPI models that do not
forbid extra fields take an unknown field, say nothing, and ignore it. A control
that appears to work and changes nothing is worse than no control, and no reply
distinguishes the two — so nothing can be observed and the version has to
decide.

## Reading the thresholds

- **Numeric base only** (`major, minor, patch, micro`). `supports()` compares
  nothing else, deliberately: a feature ships during its release's beta cycle,
  so `1.2.6b1` has to count as 1.2.6. The alternative takes `auto` away from a
  server that stores it.
- Most rows below landed *inside* the 1.2.6 beta cycle, which the numeric base
  cannot split any finer. Where that matters, the row says what being early
  costs.
- **Three rows are in the old numbering** (`printerSensorHistory` and
  `batchGrouping` at `0.2.4.8`, `batchListing` at `0.2.3`). The project
  renumbered the 0.2.5 cycle to 1.2.5 partway through; every 1.x outranks
  0.2.x, so a single row covers both schemes. Written as `(1, 2, 4, 8)` the
  heater row would hide the chart on exactly the 0.2.4.x servers that serve the
  route.
- An unmapped feature answers **no**. That is a programming error —
  `server_version_test.dart` fails on a missing row — but answering no keeps the
  app on the contract every server generation accepts.

## The gates

### triStateCalibration — 1.2.5

Queue and settings store `bed_levelling` / `flow_cali` / `nozzle_offset_cali` as
`off`/`on`/`auto` instead of booleans. Sending `auto` to a server that stores
booleans is a **422**, so this one is refused rather than dropped.
`QueueRepository.triStateCapability` reads the real answer off the
payload and outranks the row.
The row cannot be trusted alone: bambuddy renumbered the 0.2.5 development cycle
to 1.2.5 partway through, so `0.2.5b2` is a beta of the very release that
introduced the options yet sorts below `1.2.5`, and no ordering of those two
strings says whether that particular beta predates the change. The field's type
says it outright.

### chamberTemp65 — 1.2.6 (server commit b04664c6)

`MAX_CHAMBER_TEMP_C` 60 → 65. The one gate that is a *value* rather than a
yes/no, and the one that can never be settled by observation: no response
reveals the ceiling, and the only probe would be a real command heating
somebody's chamber to ask a question. The bound is a `Query(le=…)`, so an older
server answers **422** for 61–65 rather than clamping. 60 whenever the version
is unknown.

### crossModelVariants — 1.2.6 (server #671)

`POST /library/variant-groups` and the `variants[]` field on queue create:
several sliced files, one job, whichever printer frees up first.
`LibraryRepository.variantsCapability` observes it and outranks the row.

Folding a group into one card in the File Manager (#3628) has no row of its own:
the listing is asked `with_variant_members`, which an older server ignores, and a
file with no `variant_position` is never folded.

### Queue preheat (#3839) — no row

`queue_preheat` in a printer status and `preheat_note` on a job are read when
they are there; an older server sends neither and `POST /queue/{id}/start-now`
is only reachable from the stage they describe.

### Server label printer (#3612) — no version row

Printing is offered from `GET /settings/ui-flags`: a server with the feature
always names `label_printer_configured` there (true or false), an older one does
not, and its absence hides the roll format, the print destination, the spool
form's checkbox and the project label. Every user may read the flags; the
printer's address is not in them. The settings screen goes by the
`label_printer_*` keys of `GET /settings`, because a write to a server without
them is dropped in silence. Printing needs `inventory:update` (spools) or
`projects:update` (projects), the settings `settings:update`.

### 3D Filament Profiles (#2981) — no version row

`ThreeDfpRepository.capability` is probed with `GET /threedfp/status`: 404 on an
older server, 403 for a user without `threedfp:auth` or a key without cloud
access. The spool links are inventory data with no such fence, so a linked spool
shows its filament to anyone who may read the inventory.

### sliceLayoutOptions — 1.2.6 (server #2548)

`auto_orient` / `auto_arrange` on `SliceRequest`. **The reference silent drop:**
`SliceRequest` does not forbid unknown fields, so an older server drops these
without a word. The controls must be *hidden*, not merely left unsent.

### processOverrides — 1.2.6

`process_overrides` on `SliceRequest`, plus the `GET /slicer/preset-values` that
seeds the panel. Same silent-drop hazard as `sliceLayoutOptions`, but the
endpoint 404s on older servers, which `SlicerRepository` uses as the outranking
observation.

### printerSensorHistory — 0.2.4.8 (server commit 090c180e)

`GET /printer-sensor-history/{id}` — recorded nozzle / bed / chamber readings
behind the temperature tiles' chart shortcut. The route 404s before it, and
reading it also needs `printer_sensor_history:read`, so `HeaterHistoryRepository`
treats both answers as outranking the row: a version cannot see a permission.
See **Reading the thresholds** for why this row is in the old numbering.

### usersSlimListing — 1.2.6 (server #1894)

`GET /users/slim` — id + username only, so `created_by_id` can be shown as a
name.

**Listed for completeness; `StatsRepository` decides by probing and that must
not be replaced with this row.** Two reasons, both load-bearing:

- The route existing is not the same as *this session* being allowed to read it.
  A 1.2.6 server still answers 403 to a caller holding neither `users:read_slim`
  nor `users:read`; the probe covers both questions where a version answers only
  the first.
- Using the row to skip the attempt would resurrect the numbering trap: a server
  whose reported version parses below 1.2.6 while actually serving the route
  would be pinned to the full listing forever — which an API key is refused
  outright, removing exactly the picker #1894 added.

### printLogCostEnergy — 1.2.6 (server #2636, commit a08d3e62)

`cost` / `energy_kwh` / `energy_cost` on a print-log entry, and the `sort_by` /
`sort_dir` query params that go with them. Both halves are silent below it, in
the two different ways that make a gate necessary rather than optional:

- The three fields were written to the table all along but never named by the
  serialiser, so they arrive **absent** — which parses as `null`, exactly like a
  run made without a smart plug. Showing the columns anyway would put "no energy
  recorded" against every row of a server that records it.
- `sort_by` on an older server is an unknown query param, and FastAPI drops
  those: the list comes back `created_at desc` whatever was asked for.

### labelStartingPosition — 1.2.6 (server #2879)

`starting_position` on `POST /inventory/labels` / `POST /spoolman/labels` —
resume a part-used Avery sheet instead of always printing from slot 1.

Gated for the same reason as `sliceLayoutOptions`: `LabelRequest` forbids no
extra fields, so an older server takes the number, says nothing, and prints from
position 1 anyway. Nothing in the reply distinguishes the two — both are a valid
PDF — so there is no observation to prefer over the row. A 1.2.6b1 daily older
than the commit is told yes and prints from position 1, which is the same sheet
it prints today: being early costs a wasted sheet of labels, not a refused
request.

### labelFields — 1.2.5.7 (server #2981)

`fields`, `format` and `dpi` on the two label routes — which lines a label
carries, and a PNG (one label) or ZIP (several) instead of a PDF.

Version-only, like `labelStartingPosition`: `LabelRequest` forbids no extra
fields, so an older server takes all three and answers a PDF with the default
lines. The response is still a valid file, so nothing can be observed. The
threshold was measured on the released images: 1.2.5.6 answers a PDF to
`format: png`, 1.2.5.7 answers the PNG, a ZIP for several labels, and honours
`fields` and `dpi` (`label_options_contract_test.dart` keeps both halves true). Being
early costs a PDF where a PNG was asked for; the app checks the bytes it got
against the format it asked for and says so instead of saving a PDF as `.png`.

### printerFilesDownloadJob — 1.2.6 (server #2850)

`POST /printers/{id}/files/download-job` and the two routes that go with it — a
printer-file download prepared in the background instead of behind a held
request. A route family, so an older server answers **404** and
`PrinterFilesRepository` prefers that observation. Being early costs nothing
either way: the legacy `download-zip` is on every server, including the newest,
and is what the app falls back to.

### dryingPlan — 1.3.3 (server #3892, commit 4738d256)

`GET /printers/{id}/ams/{ams}/drying-plan`, and `dry_target_temp`, `dry_filament` and
`dry_duration_hours` on the AMS unit: what an AMS dryer should dry at, per tray, the same
plan the server's auto-drying starts from. Landed on the 1.3.3b1 dailies of 2026-12-09;
measured on the images, `latest` (1.4.0) and the daily both serve it, 1.2.5 does not.

A route, but **its 404 settles nothing**: the handler raises one of its own for a printer
and for a unit it does not know ("AMS unit not found"), so an observed 404 could be a row
and not the route. `PrinterCommandsRepository.dryingPlan` therefore reads a 404 as "no
plan" (null, and the sheet looks as it always did, with no error line) without learning
from it, and a 403 settles the latch for the session. The row decides before the first
answer, so a server before 1.3.3 is never asked. A server with the row but older than the
commit (a 1.3.3b1 daily) costs one 404 per opening of the sheet.

A unit that cannot dry answers **400** "This AMS unit cannot dry" (measured on the
stand-in printer, an AMS that is not a dryer); that one is a failure, and the sheet says it
could not load the recommended settings and shows the material presets. The stack has no
AMS that dries, so `drying_plan_contract_test.dart` reads the keys the app parses off the
server's own OpenAPI schema instead of a plan.

What an API key can do: `PRINTERS_READ` → `can_read_status`, full.

### externalSlots — 1.3.3 (server #3874, commit ad6c6010)

`GET /printers/{id}/external-slots` and `PUT /printers/{id}/external-slots/{tray_id}`: a
name and an optional link per external spool input, keyed by global tray id (254 and 255,
247 to 255 on a rack printer). Landed on the 1.3.3b1 dailies of 2026-12-07; measured on
the images, `latest` (1.4.0) and the daily serve it, 1.2.5 does not.

The read is a route whose **404 settles the latch**: its handler looks no row up and lists
what exists, so even a printer it does not know answers `200 {}` (measured, and asserted by
`external_slots_contract_test.dart`); a 404 can only be the route missing, which is what
`treat404AsAbsent` says. The write is the other way round (`404 "Printer not found"`), and
it is behind a pencil and a button that exist only for `canUpdatePrintersProvider` with the
latch open, so it is never the call that learns anything. A server before the route reads
as "no names" (`PrinterCommandsRepository.externalSlots` answers an empty
`ExternalSlotSettings`) and the card looks as it always did.

`GET /bulk/external-slots` (the web's batched read) is not used: the app asks per printer
card, and `externalSlotsProvider` is one cached read per printer.

The server stores a trimmed name (50 characters) and a link of at most 500 that is an
absolute http(s) address "as a browser must read it"; anything else is a **422**, which the
editor words as "check the links". The app checks the same rules first
(`safeExternalLink`, a port of the web's `safeExternalLink` and the server's validator) and
again where it opens a link, so a row written some other way is never launched. Both empty
forgets the input.

What an API key can do: the read is `PRINTERS_READ` → `can_read_status`, so names and links
show for a key; the write is `PRINTERS_UPDATE`, outside the key's scopes, so a key gets no
pencil and no "Name and link".

### scheduledDryings — 1.2.6 (server #2638, commit d37ce94f)

`GET/POST/DELETE /scheduled-dryings` — a manual AMS drying run the scheduler
starts later. A route family, so `ScheduledDryingRepository` prefers the 404.
The gate exists for the moment before the first listing comes back: the drying
sheet has to decide whether to offer "Later" at all, and an offer that ends in a
404 costs the user a filled-in form.

### archivePrinterMedia — 1.2.6 (server #2853, commit 55cc64c8)

`GET /archives/{id}/printer-media` and the media-download token pair — the
recordings a finished print can still be given, off the printer's own storage. A
route family, so `ArchiveRepository` prefers the 404. Being early would cost a
sheet that opens onto nothing, so the archive hides the entry until this says
yes.

### locationHaSensors — 1.2.6 (server #2827, commit 54af3146)

`GET /location-ha-sensors/` and the per-location readings behind it — the
thermometer or hygrometer a storage location can be given, read through the
server's Home Assistant connection. A route family, so
`LocationSensorsRepository` prefers the 404. The gate only spares that one 404 on
a server known to be older: nothing is offered until the listing comes back
non-empty, so being early costs a request and never a control.

### printerLocations — 1.2.6 (server #2962, PR #2995, commit fa259567)

`/printer-locations/*`: the list of places a printer can be filed under, with an
icon and a colour, and the three writes (create or restyle or rename, delete,
assign printers). Only in 1.2.6 dailies from 2026-10-03.

A route family nothing shadows (`/printers/{id}` is a different prefix), so the
listing's 404 settles `PrinterLocationsRepository.capability`. Being early costs
a "Manage locations" link, in the dashboard's filter sheet, that opens onto an
empty screen on a 1.2.6b1 daily older than the commit: the version row shows the
link before any request, and the 404 the screen meets on opening settles the
latch, which hides the link and the write controls from then on. The writes settle nothing: their 403
is a missing `printers:update`, which no API key can hold — the screen is
read-only for a key — and taking it for "no locations here" would hide a list
the session may read.

What an older server does with the free-text `location` string the printer form
already sends is unchanged, so the form keeps working on both.

### spoolModelPresets — 1.2.6 (server commit a7b56333)

`GET/PUT /inventory/spools/{id}/filament-presets` and the Spoolman twin — the
slicer preset a spool uses on one printer *model*, instead of the one value it
carries for the whole fleet. A route pair, so `InventoryRepository` prefers the
404. Being early costs a section offering to write where the write would 404, so
the spool form hides it until this says yes.

### profileDefaults — 1.2.6 (server #1326)

`/inventory/profile-defaults` (list, `PUT` save, `DELETE /{id}`), `/resolve` and
`POST /{id}/apply` with its Spoolman twin — what a new spool of a product starts
with. The server lays a default on every spool it creates whether or not the app
knows about it, so the gate only decides whether the app *offers* to read, save and
manage one. A route family, so `ProfileDefaultsRepository` prefers the answers: the
listing and `resolve` look no row up, so their 404 and 403 both hide the feature;
the writes settle nothing (a 404 there is a default that is gone, a 403 a missing
`inventory:update`). Measured on `:latest` (1.2.5.7): the routes 404. Being early
costs a switch row in the spool form on a 1.2.6 beta older than the commit, until
the form's first `resolve` 404s and the latch closes.

### libraryQueueTarget — 1.2.5.6 (server #3112, commit 70b42d1c)

`printer_id` / `target_model` on `POST /library/files/add-to-queue` — a bulk
add aimed at one printer or one model instead of leaving each row unassigned.
`AddToQueueRequest` forbids no extra fields, so an older server takes both,
says nothing, and queues the files exactly as before; its reply carries no
printer either, so there is nothing to observe. The one release it is not
early for is 1.2.5.6 itself; a 1.2.6b1 daily older than the commit still reads
as yes (its base outranks 1.2.5.6) and drops the choice — the unassigned rows
it queues today, which the queue screen can still assign one by one.

### libraryFileExtras — 1.2.6 (server #3077, commit 12dddada)

Photos of the printed result, a link and notes on a library file:
`photo_count` / `external_url` / `has_notes` on the listing row, `photos` /
`source_url` on the detail, and `/library/files/{id}/photos`. Only in 1.2.6
dailies from 2026-09-26. `LibraryRepository` observes `photo_count` on the
listing, which is defaulted from that commit on and absent before it, so the
row only speaks before the first listing — and the details entry lives in the
per-file sheet, which cannot open before one. Being early would cost a screen
whose photo routes 404 and whose link is silently dropped by `FileUpdate`.

### batchOrders — 1.2.5.3 (server #342)

Orders: per-plate targets on `/queue/batches`, `PATCH` and `/dispatch` on one
batch. The routes themselves are older — see `batchListing` and
`batchGrouping` below.
`BatchRepository` observes `has_targets` on any batch row, which the response
schema defaults from 1.2.5.3 on, so an observation outranks the row as soon as
one batch exists. Being early costs the worst kind of drop on create:
`PrintBatchCreate` ignores `plates` / `due_date` / `notes` / `project_id`, and
the "order" comes back as a grouping that owes nothing, while `PATCH` answers
405 (the path exists for `GET`) and `/dispatch` 404. `can_dispatch` and `dispatchable_count` (#2960) came a
release later, in 1.2.5.4 — not a row: the model reads their absence as "every
owed run can be queued", which is what 1.2.5.3 itself assumed.

### batchListing — 0.2.3

`GET /queue/batches`, `GET` and `DELETE` on one — the orders screen's entry in
the queue's bar. Any list answer observes it: a 200 as present, a 404 or 403
as absent, and so is a 422, which is `GET /queue/{item_id}` refusing "batches"
before v0.2.3. Until the screen has asked once, the version decides, so a
server older than the route does not show an entry that leads to an error
page — a probe would cost every session a request for the sake of servers
that old. Being early costs that error page, nothing silent.

The same row gates the print form's copies field: `quantity` on
`POST /queue/` arrived with batches, and a server before it queues one copy
without a word.

### batchGrouping — 0.2.4.8 (server commit eb5154f6)

`POST /queue/batches` (group pending items by hand, or an empty batch to fill
with `batch_id` on queue creates) and `…/ungroup`. Before it a batch only came
from `POST /queue/` with `quantity > 1`, and the two routes answer 405 and 404.
Nothing in a batch row differs between 0.2.4.7 and 0.2.4.8, so only an order
row (`has_targets`, 1.2.5.3) observes it; otherwise the version decides, in the
old numbering like `printerSensorHistory`. Being early costs a refused button,
nothing silent.

### printOutcome — 1.2.6 (server #1898, PR #3047, commit 44c7e6fb)

Post-print outcome verdicts: `user_verdict` / `user_verdict_source` on
`PATCH /archives/{id}`, the four verdict fields on `ArchiveResponse`, and
`confirm_outcome` on queue create / update / response. Only in 1.2.6 dailies
from 2026-09-26.

Both writes are silent drops below it — `ArchiveUpdate` and
`PrintQueueItemCreate` forbid no extra fields — so a verdict would read as
saved and a queued job would never ask. `ArchiveRepository.outcomeCapability`
observes `confirm_requested` on any archive row, which `archive_to_response`
sends from that commit on, and `QueueRepository.outcomeCapability` observes
`confirm_outcome` on any queue row the same way. Each outranks the row as soon
as its screen has loaded one row; before that a 1.2.6b1 daily older than the
commit is told yes, and what that costs is a verdict the reply shows was not
stored (`setVerdict`'s `applied`) or a job that finishes without asking.

## Not a row: the bed-jog sign (server #1334)

`POST /printers/{id}/bed-jog` takes a signed nozzle-bed gap. From v0.2.4.1 up
to v1.2.5.5 the server negated it on the A1 family itself; from v1.2.5.6 it
does not. Nothing in any payload shows which, and a wrong guess is not a
silent drop but a nozzle driven into the plate — the jog is unguarded, since
firmware ignores soft endstops on MQTT G-code. So it is decided in
`lib/core/api/capabilities/bed_jog_resolver.dart`, not by `supports()` (the
arithmetic that uses the answer stays in `lib/core/printers/bed_jog.dart`):

- **Release numbers settle it** — which is why this is not a row: `supports()`
  ignores the prerelease, and the one build number that does not settle it is a
  prerelease. Every 1.2.6 daily reports `1.2.6b1`, before and after the fix.
- **For `1.2.6b1` and an unknown version, `/openapi.json` is read.** The
  `distance` description changed in exactly the two commits that changed the
  behaviour, and only the flipping generation says the backend "translates this
  into the right G-code Z sign". The probe looks for that frozen sentence, so a
  later rewording of the current text still reads as "direct". The document is
  outside `/api/`, so no session type is refused it; it is ~1 MB, fetched only
  for an A1 / A1 Mini on those versions, once per regained contact.
- **The version is read fresh, not from `ServerVersionService`'s cache**, after
  every regained contact: a 1.2.5.5 upgraded in place to 1.2.5.6 would
  otherwise keep reading as flipping. A failed read is unknown — never the
  earlier answer.
- **A server that is not a Bambuddy is read by its words alone.** A fork's or a
  Printbuddy's version number means nothing here (see "Not a row: which server
  this is"), and the absence of the flip sentence proves only that the sentence
  is absent — the route may have been reworded. So the jog opens on a **positive**
  statement, the sentence "no per-model sign translation exists" (Bambuddy 1.2.5.6
  and later, Printbuddy), and on nothing else; neither sentence, or both, is
  unknown. A failed identity read is read the same way, not as a Bambuddy and not
  as the flavor the profile holds (a server may have been replaced behind the
  address since): it costs nothing a Bambuddy since 0.2.4.1 has, because both of
  its wordings are positive statements, and it never turns the absence of a
  sentence into `direct` for a server nobody identified.
- **Anything else is unknown, and the Z pair is replaced by a note.** Only the
  six model names the old server flipped depend on this at all; the A2L and
  every bed-on-Z printer get the same sign on every server.
- **A printer with no model gets no Z jog either.** Plate or toolhead is a
  question about the machine, and the two answers are opposite gaps. The model
  comes from the printer row: REST `/status` carries none, only WS frames do.

`test/contract/bed_jog_contract_test.dart` reads the G-code the server
publishes to the stand-in printer, which is the only place the sign is visible.

## Not a row: which server this is (Printbuddy, #80)

The app talks to Bambuddy and to forks of it. Two questions are answered
separately (`lib/core/api/capabilities/`, docs/20-printbuddy-support.md §4.1):

- **Is this the contract's server at all?** By structure, never by name: a 200
  JSON object from `/updates/version` with a non-empty string `version` and
  `repo`, and an `auth_enabled` bool from `/auth/status`. A fork under any name
  passes; a generic `{"version": "1.0.0"}`, a proxy's JSON or the web catch-all
  does not.
- **Which capability profile applies?** `ServerFlavor`, an open registry
  (`bambuddy`, `printbuddy`, `other`), chosen from the repo name after the slash. A
  wrong flavor costs features, never a connection. It is persisted in
  `ServerProfile.flavor` (absent is a Bambuddy, which is what every install made
  before it talks to) and the client is rebuilt on a change of the *effective*
  flavor — so a server swapped behind an unchanged address drops every latch, and a
  stored `null` becoming `bambuddy` rebuilds nothing. A connect that could observe
  nothing (401/403 on the version route) keeps what an earlier one learnt.

**Fail closed.** `ServerVersion` is produced only for a flavor whose numbering
means something (`ServerFlavor.trustsVersionNumber`; today only `bambuddy`).
For any other server `ServerVersionService.current()` is `null`, however well
`0.2.5.7b1` parses, so every versioned gate answers *unknown* and takes its own
`whenUnknown`. A control with no probe and `whenUnknown: false` stays hidden — the
conservative contract — until stage 2 gives these servers a better answer (the
server's own OpenAPI document).

`ServerFlavor`, `ServerIdentity` and the bed-jog resolver are importable only
under `lib/core/api/`, `lib/core/auth/`, the diagnostics and usage code, the demo,
`server_profile.dart` and `providers.dart`
(`test/core/api/capabilities/flavor_import_guard_test.dart`). A screen asks a
capability, never a flavor.

## The ladder, and whose third rung it is

`ObservedCapability.supported` resolves, in order: a **refusal** (403), an
**observation** (a 404 latch, a payload key), the **declared** rung, and the latch's
own `whenUnknown`. The first two are the server's own answers and outrank everything.
What stands third is the flavor's (`CapabilityPolicy`, in `server_flavor.dart` — the one
per-flavor switch):

| flavor | declared rung | when it cannot answer |
|---|---|---|
| `bambuddy` | `ServerVersion.introducedIn`, unchanged; **the manifest is never read** | `whenUnknown` |
| `printbuddy`, `other` | the server's manifest | `whenUnknown` |

**The manifest** (`lib/core/api/capabilities/`) is the server's `/openapi.json`, read
through the app's own client (private CA, mutual TLS and Cloudflare Access cookies work
as for every other request), decoded in an isolate and reduced to the answers to
`capability_specs.dart` — a `CapabilitySpec` per `ServerFeature`: `route`,
`requestField`, `responseField`, `queryParam`, `enumValue`, `descriptionContains`,
combined with `all` / `any`. A spec answers `true`, `false` (the document was read and
the route or field is not there) or `null` (it cannot read this document — a dangling
`$ref`, not a document at all), and `null` is never "no". Only the answers are kept:
cached under `(address, flavor, build id, spec-set hash)`, believed for 24 h, and — when
the document cannot be fetched — for as long as it takes, but never across another build.
One chamber **value** is read the same way (`maximum` of the `target` parameter) and
capped at 65 °C whatever a document says; raising the cap is a reviewed code change.

Why a field in a schema is the oracle for the silent drop (the reason most rows exist):
an old server drops an unknown key *because* its model has no such field, so absence from
the schema is the drop and presence is a model that honours it. The reverse — declared and
ignored — is a server bug that only a round trip can see.

What this deliberately does **not** do:
- **Widen a Bambuddy.** The document says Bambuddy 1.2.5.7 serves 15 features the table
  keeps behind 1.2.6, and 1.3.0 serves `assignmentMove` a release early. Each is a
  separate product decision with its own risk, written up in
  [20-printbuddy-support.md](20-printbuddy-support.md) (stage 2 result) and not enabled.
- **Push into a latch.** The manifest is a provider (`serverManifestProvider`) the
  gates watch, and the async path reaches it through `ServerVersionService.declares`.
- **Carry the bed-jog sign.** That is a safety class resolved fresh on every regained
  contact (see its section above); the manifest stores booleans and one chamber bound.

`test/contract/capability_oracle.dart` asks the same specs of every real server's own
document: every question must be readable; a Bambuddy's table must never claim what its
document lacks; the document's chamber bound is never below the table's; and the verdicts
recorded in `test/contract/expected_capabilities.json` for that build must hold, so a new
difference between two servers fails a run until someone explains it. A build that is not
recorded (a daily, a moving dev image) is checked for soundness only and prints what it
says.

## Not a row: camera access for one's own prints (server #3854)

`camera:view_own` lets an account watch a printer only while it runs a queue job
the account created. Nothing is gated: only a server with the feature can grant
the permission, so on an older one no account holds it and the app asks nothing
new. `cameraAccessProvider` (`lib/features/camera/camera_access.dart`) is the
web's rule: `camera:view` always; `camera:view_own` while a print runs and
`GET /printers/{id}/camera/access` says yes, asked again every 30 s, on another
file and after regained contact. The server ends such a stream with the print
and answers the next request 403, on which the full-screen view asks again at
once. An API key cannot hold the permission.

## From latch to screen

How an answer is decided is `ObservedCapability` (above). How it reaches a
widget is one path, the same for every capability:

```
repository                      lib/providers.dart                     screen
ObservedCapability ──notifies──► capabilityGate(latch) ──────────────► .orFalse / .offer
  (watching / probe)               ▲                ▲                  settledGate (outside a build)
                        serverVersionProvider   serverContactEpochProvider
```

- **The latch lives in its repository** (`xCapability`) and is settled by the
  requests that repository already makes, through `watching(...)` with the
  `observing:` its handler warrants. A capability the server never shows
  (`printLogCostEnergy`, `labelStartingPosition`, `sliceLayoutOptions`) still
  gets a latch — never observed, so the version row decides — to keep one shape.
- **`capabilityGate`** turns it into a `Provider<AsyncValue<bool>>`, derived
  synchronously: no loading frame once the answer is known, and an observation
  reaches the screen the moment the latch records it — no invalidation, no
  `autoDispose` to "ask again". Loading only while the version read or a probe
  is out, and not even then for `whenUnknown: true` (the control is shown while
  unknown, so it is shown while waiting too). A repository that cannot be built
  (no profile) is `AsyncError`, which every reader folds into "no".
- **`serverVersionProvider`** is read once for the shell (`warmServerAnswers`
  in `root_scaffold.dart`) rather than by the first widget that needs it.
- **`serverContactEpochProvider`** counts regained contacts: bumped by
  `PrinterStatusesNotifier` on the first WebSocket frame or poll after a gap,
  including every return from the background. A version read or a probe that
  met no network is asked again once per bump — an app started away from the
  LAN recovers without a restart.
- **`refusalsForgottenProvider`** is bumped by the dashboard's pull-to-refresh:
  every gate drops the refusals its latch recorded before it. A control a 403
  hid never calls its route again, so a permission granted on the server would
  otherwise wait for a restart. Refusals only — a 404 is the server, and the
  repositories (with their data) stay.
- **A probe** (`ObservedCapability.unversioned(probe: …)`) is for a gate that
  hides an entry point nothing else asks about early — pipelines, whose drawer
  tile is built only when the drawer opens. Warm it in `warmServerAnswers`.
  Anything a screen fetches anyway needs no probe: the tag catalog, kept
  watched by the file manager, settles the tags latch.

Reading a gate:

| Situation | Read |
|---|---|
| Entry point to a route that may not exist | `.orFalse` — hidden while unknown |
| A button the user waits to press | `.offer` — disabled while unknown |
| Should be shown while unknown | `whenUnknown: true` on the **latch**, then `.orFalse` |
| Code outside a build | `await settledGate(container, gate)`, the container taken before the first `await`; a flow started unawaited reads an error as "no" (`.catchError((Object _) => false)`) |
| An async provider that depends on it | watch the gate and **stay loading** while it is unanswered — never resolve an empty value from "unknown" (`spoolPresetOverridesProvider`: a form seeds from it once and a save replaces the whole list) |

Combining: `a.and(b)` — a settled "no" on either side wins, an error is handed
on. It evaluates both sides, so a synchronous "no" that has to save a request
(`canUsePipelinesProvider` before the pipelines probe) is an `if` before the
watch, not the left side of `and`.

`capability_gate_shape_test.dart` fails on a `FutureProvider<bool>` gate and on
a `maybeWhen(data: (v) => v, …)` read.

Not on this path, on purpose: gates over `/settings` (`serverGate`, same idea
over one warmed fetch), permissions from `/auth/me` (enter a gate as a
synchronous input), and latches that choose *how* to call rather than whether a
control exists (download jobs, media token, `StatsRepository._hasSlimListing`,
`QueueRepository._hasHistoryRoute`,
the inventory backend from `/spoolman/status`). Nor the Manyfold tab of Model
Sources (#1471): the screen needs `/manyfold/status`'s payload anyway — whether
a connection exists decides the tab too — so that one read, made each time the
screen opens, answers 404 (older server) and 403 (no `manyfold:view`) as "no
tab", and no latch would learn anything it does not. The AI failure detection item on
the print panel is the same kind of read (two routes, 404 and 403 as "nothing to
show"); see [30-screens.md](30-screens.md).

### Why the path is shaped like this

- **The re-ask signal is `PrinterStatusesNotifier._sawServer`**: the first WebSocket frame
  *or* poll after a gap, including every return from the background. It is the app's only
  "the line is up". A WebSocket-only signal misses a server whose socket is blocked while
  REST works; a resume-only one misses offline to online in the foreground.
- **`serverContactEpochProvider` is never reset, not even per server.** Watching the
  profile would make every gate test need a profile override, and a new server rebuilds
  every latch and the version service anyway.
- **`probeIfUnknown(epoch:)` remembers the epoch it failed at.** Without that, a failed
  probe notifies, the gate rebuilds and probes again, as fast as being offline can fail.
- **`whenUnknown: true` gates read `AsyncData(true)` while the version is in flight**,
  otherwise the heater chart's glyph shifts its label when the answer lands.
- **`capabilityGate` returns `AsyncError` when the repository cannot be built** (no
  profile). The old `FutureProvider`s did so implicitly, and without it archive widget
  tests threw into `build`.
- **`forgetRefusalsBefore(epoch)` only marks the start on its first call.** Otherwise a
  gate rebuilt for another reason would drop a refusal it had just heard. Refusals only:
  invalidating the repositories would refetch the queue and every provider built on them.
- **An async provider fed by a gate stays loading while the gate is unanswered**
  (`Completer().future`) and fails on a gate error. Resolving `[]` from "unknown" is wrong:
  the spool form seeds once and a save replaces the whole list.
- **Tags have no probe.** The file manager watches the catalog while the gate is not "no";
  a probe version fetched the catalog twice and opened the sheets on a spinner.

Proposals that were weighed and **rejected**; do not re-propose them without a new
argument:

- Gating `GET /slicer/preset-values` on the process-overrides gate. That request *is* the
  observation; gated, a server whose version read failed could never answer yes. The cost
  left open: after an observed 404, each preset change sends another 404.
- Locking the queue settings on a failed `/auth/me`. Every permission in the app is
  presumed on failure, and pull-to-refresh does not re-ask `/auth/me`.
- Moving `.orFalse` (`AsyncFlag` in `dash_async.dart`, a UI file) next to `AsyncGate`. Possible, not done.

### When a 404 may record absence

`ObservedCapability.watching` defaults to `observing = const {403}`: a 404 does **not**
record "route absent". A route that looks up no row by id opts in with
`observing: treat404AsAbsent`. The fail-safe direction: not recording absence leaves the
version table answering, while recording it wrongly hides a working feature with no
explanation. Read the handler: `_load_printer_or_404`, `_ensure_archive_visible` or its own
"X not found" is a second reason for a 404, so keep the default. (Before this rule, cancelling a drying, saving a
spool override and purging one archive's `printer-media` each hid the feature everywhere.)

One deliberate exception: `POST /printers/{id}/files/download-job` keeps
`treat404AsAbsent` despite `_load_printer_or_404`, because that latch chooses between two
**working** implementations (the new route and `download-zip`), so a wrong verdict costs a
slower download, not a feature. The question to ask: does the latch choose an
implementation, or hide a feature?

Test trap: a repository built **without** a version service reads `supported == false`
from the start, so a "404 means no route" assertion passes without a single request. Give
it a `ServerVersionService` with a mocked version, and mutation-check.

## The demo backend

`lib/core/demo/demo_backend.dart` is an in-process server (the API client swaps to it, and
nothing leaves the device). It has to present **every** feature the app has, the newest
included, because it is what a reviewer, the guided tour and a first-time user see.

### Rules

- **A feature built for a new server contract ships its demo in the same branch**: the
  routes, the observed keys the gate reads, and seed data rich enough for every state the
  screen has. Not a follow-up. A feature built without it is invisible in the demo, because
  its gate stays closed (suppliers once did: no `suppliers` key on the spools, no routes).
- **The demo's reported server version must never be what hides a feature.** Gates are
  settled by observation first (above), so serve the key or
  route the gate observes.
- **Demo copy must be true.** Describe the feature; never invent claims about firmware or
  hardware.
- **The demo can play a Printbuddy** (`DemoBackend.flavor`, set from the profile's address:
  `http://demo-printbuddy`, offered by the question "Try the demo" asks on the sign-in screen).
  It then answers `/updates/version` as a Printbuddy, serves an OpenAPI document that answers
  every question as the measured Printbuddy does (`demo_openapi.dart`, built by the same code
  the capability tests use, minus `demoPrintbuddyLacks`), and sends printer rows without the keys
  a Bambuddy added, and from the answers of the queue, library, archives, projects, groups,
  maintenance and slicer the keys a repository reads to learn a Bambuddy feature is there
  (`_bambuddyOnlyKeys`: an observed key outranks the document, so one left in turned the feature
  back on). The demo profile of a Printbuddy carries no stored flavor, so `effectiveFlavor` reads it
  off the address. `demo_flavor_test.dart` holds both to `expected_capabilities.json`, so a
  feature the fork lacks is hidden in the demo by the same gate that hides it on a real one. The
  address a reviewer types (`demo`) is still the Bambuddy. A fork has no billing, no label printer of its own,
  no 3DFP and no announcements, so the settings answer carries neither flag and `/threedfp` and
  `/announcements` are a 404 there (`_bambuddyOnlyRoutes`).
- Read the real demo data before writing a fixture that points at its ids; the ids below
  are what the fixtures use.
- Stateful features get a stateful demo (`DemoFinance` in
  `lib/core/demo/demo_finance.dart` for billing), so a write is visible on the next read.
- A route family the demo answers should filter like the server does. `GET /queue/` used to
  ignore `status`; it filters now, which the resume banner relies on.

### Slicer

`use_slicer_api` is `true`; with `false`, half of the pipelines feature is unreachable
(Slice and "Run pipeline" both hang on it). Rules that are easy to break:

- `GET /slicer/preset-values` values are **strings** (`'0.2'`, `'15%'`); a number makes the
  panel treat the field as changed by the user on open. The `standard` tier deliberately has
  no entry, so it answers `sidecar_outdated`, the only path to "defaults from the schema,
  and why".
- `/library/files/{id}/plates`: a `.3mf` carries `embedded_printer` (spelled as in
  `/slicer/presets`) and the **key** `design_overrides`; a non-3MF omits the key, and the
  absence is the signal that "slice as designed" is not on offer.
- Slice jobs are computed from the clock. `DemoBackend.sliceSeconds` (default 9) is public
  so tests need not wait; restore it in `addTearDown`. It is longer than the dialog's 1.5 s
  poll on purpose: a job already finished by the first poll never shows a stage or a
  percentage. The result row is created once, on the first poll that finds the job done.
- Library ids: 1 to 5 are sliced output, 6 to 9 are sliceable sources (9 is a STEP file);
  a completed slice adds rows from id 20 up.

### Pictures

Thumbnails, photos and camera frames are bundled as WebP under `assets/demo/{thumbs,photos,camera}/`
(about 1.3 MB) and **pruned from the watch APK** (`wearPrunedAssetPaths` in
`android/app/build.gradle.kts`, paired with `tool/check_wear_apk.py`, which fails if the
path reaches the watch).

- The picture key sits in the fixture's own `thumbnail_path` (`archive/demo/<key>.png`),
  `photos` (`<key>.jpg`) and `cover_image_filename`. `DemoBackend.pictureFor(route)` maps an
  image route to `thumbs/<key>` or `photos/<key>`, and to null where the real server would
  send nothing (STEP files, an offline printer, an idle printer's cover).
- `demoAssetFor` (in `demo_backend.dart`, phone only) is what `MediaImage` reads, because
  the app loads images outside Dio and the demo's HTTP adapter cannot answer them.
- Camera: `DemoBackend.cameraFrames(id)` returns a 12-frame loop for printer 1 while it
  prints and a still otherwise; `DemoCameraFeed` (`lib/features/camera/`) plays it in
  `CameraView` and `WallCamera`.

## Adding a gate

1. Find out what an older server actually does: refuse (422/400), 404 the route,
   or take the field and ignore it. The server source at
   `reference/bambuddy` answers this; `model_config` / `extra` on the request
   schema is what decides between the last two.
2. If the server gives *any* sign, prefer `ObservedCapability` and give the row
   only as its fallback.
3. Add the enum member, a row in `introducedIn`, and a section here.
   `server_version_test.dart` fails on a member with no row, and its
   `supports()` test lists the 1.2.6 members (a few newer ones have a test of their
   own) — add yours to the right one.
4. Put the latch in the repository and route every call that can settle it
   through `watching(...)`. A 404 settles it only on a handler that raises no
   404 of its own — read the handler, then pass `observing: treat404AsAbsent`.
5. One line in the providers: `capabilityGate((ref) =>
   ref.watch(xRepositoryProvider).xCapability)`. Read it as in the table above.
6. A probe and a `warmServerAnswers` entry only if it hides an entry point that
   nothing fetches before the user reaches it.
7. Tests: the latch in the repository test, with a mocked version service — a
   latch test without one reads `false` from the start and proves nothing; the
   screen with `gate.overrideWithValue(const AsyncData(...))`.
8. The demo serves the key or route the gate observes, in the same branch
   ([The demo backend](#the-demo-backend)).

### apiKeyNotificationScope — 1.2.6 (server commit 6855d65d)

`can_send_notifications` on an API key: the one door to
`POST /notifications/app-message`, which lets another app post through the
server's notification channels. Only in 1.2.6 dailies from 2026-09-27.

`APIKeyCreate` and `APIKeyUpdate` forbid no extra fields, so an older server
takes the flag, says nothing and issues a key that cannot send — a switch that
reads as on and does nothing. `ApiKeysRepository.notificationScopeCapability`
observes the field on the first row of `GET /api-keys/`, which `APIKeyResponse`
sends on every row from that commit on; the list screen loads before the form,
so the row settles it whenever the server has a key at all. With no keys yet, a
1.2.6b1 daily older than the commit is told yes, and the key it issues simply
lacks the flag. A key that already holds it keeps its switch either way, so it
can be taken away again.

### spoolSuppliers — 1.2.6 (server #2988, PR #2996, commit 053cfa73)

Where filament is bought: the master list on `/inventory/suppliers`, a spool's
assignments (`PUT /inventory/spools/{id}/suppliers` and the Spoolman twin), and
`GET /inventory/stats/suppliers`. Only in 1.2.6 dailies from 2026-09-28.

A route family, and nothing shadows it on an older server — `/inventory` has no
`/{id}` route — so the listing's 404 settles `SuppliersRepository.capability`.
So does the first spool row: `SpoolResponse` defaults `suppliers` on every row
from the commit on, and the Spoolman listing merges it in, so an inventory with
a single spool answers before any supplier route is asked. Being early costs a
1.2.6b1 daily older than the commit one 404 on the listing and a supplier entry
that disappears with it; nothing is written to a server that could drop it.

### assignmentMove — 1.3.1 (server #1574, commit 96c90de)

`move` on `POST /inventory/assignments` and `POST /spoolman/inventory/slot-assignments`:
the spool leaves every other slot in the same commit as the new one. Without it a
move is two requests (`DELETE` the old slot, `POST` the new one) with a manual
put-back when the second fails.

`SpoolAssignmentCreate` and `SpoolSlotAssignmentRequest` forbid no extra fields,
so an older server takes `move`, says nothing and assigns the spool a second
time: it ends up in two slots. The reply is the same assignment either way, so
nothing can be observed and the row decides. The commit landed on `dev` on
2026-10-27 while `APP_VERSION` still read 1.3.0b1; the bump to 1.3.1b1 came the
next day, so the row is 1.3.1 and a 1.3.0b1 daily that already has it is merely
sent the two-request path, which works on every server. Being early is the costly
side here (a spool in two slots), being late costs nothing, which is why the
threshold is not 1.3.0.

The 1.3.0 release (2026-11-07) carries `move` as well, and the row still stays at
1.3.1: `supports` reads every 1.3.0b1 daily as 1.3.0, and one from before the commit
would take `move` and keep the spool in its old slot too. On the release that costs
one extra request per move.

### amsHtLoad — 1.3.0 (measured on the images)

`POST /printers/{id}/ams/load` and `/ams/unload` with an AMS-HT's unit id,
128..135, as `tray_id`. Measured, not read off a commit (the reference clone is
shallow): 1.2.5 and 1.2.5.7 answer **400** ("tray_id must be 0..15 …"), 1.3.0 and
1.3.1 load it. A refusal, not a silent drop, but the app sends no AMS-HT id until
the row says yes, so nothing is ever observed and the row decides. Being early
costs one 400 shown after a tap; being late hides Load and Unload on an AMS-HT
slot, as every app version before this one did. A 1.3.0b1 daily older than the
change is told yes and gets that 400.

### archiveRuns — 1.3.0 (archive redesign, commits 809eaf4 and d43bf57)

Each print of an archive keeps its own note, finish photos, video and verdict.
`GET /archives/{id}/runs` itself is older (#1378, on 1.2.5) and lists the prints
on every server; what is new is the keys on each row and two writes: `notes` on
`PATCH /print-log/{id}` and `run_id` on `PATCH /archives/{id}`.

Both writes are silent drops below it. `PrintLogEntryUpdate` and `ArchiveUpdate`
forbid no extra fields, so an older server stores no note, and gives a verdict
sent with `run_id` to the archive, which is its latest print (measured on
1.2.5.7 by `ws_archive_runs_contract_test.dart`). The runs listing answers it
first: `PrintLogEntrySchema` sends a `photos` key on every row from the redesign
on, null or not, so `ArchiveRepository.runsCapability` observes it on the first
row. An archive with no prints says nothing, and the row decides. Being early
costs a note that does not stay and a verdict on the wrong print.

The commits came on 1.3.1b1 dailies (2026-10-31) and the 1.3.0 release was cut
after them, so the row is the release. Every 1.3.0b1 daily predates them and is
told yes, which costs nothing: both writes start from a row of the runs listing
(`archive_runs.dart`, `showOutcomeSheet(..., runId:)` and the note), and `runs()`
settles the latch off on that row's missing `photos` key before returning it.

### archiveMerge — 1.3.0 (archive redesign P2, commit 926957f)

`GET /archives/merge-count`, `GET /archives/merge-preview` and `POST /archives/merge`:
archives of one file, owner and project merged into the oldest. All three take
`archives:update_all` and `archives:delete_all` together. The count settles
`ArchiveRepository.mergeCapability`: a 403 is a session without both rights, and an
older server answers **422**, not 404, because `/archives/{archive_id}` takes the path
and fails to parse `merge-count` as an id (measured on 1.2.5.7). Being early costs
nothing visible: the count reads 0 and no entry is shown.

Below the row the count is never asked (`archiveMergeCountProvider`), so the row
alone hides merge; at 1.3.1 it hid it from the 1.3.0 release, which serves it. A
1.3.0b1 daily, older than the commit, is told yes and latches off on its 422.

On a contract stack a group is always held back as `busy`: an upload counts as just
printed for half an hour (`archive_merge.py::_JUST_PRINTED`). The demo carries one
mergeable group (a second "Handle" archive) for the merge itself.

### archiveCalendar — 1.3.0 (archive redesign P4, commit d43bf57)

`GET /archives/prints`: every print of the archives the caller sees that ended in a
range of calendar days (`tz` is the device's zone, as for the statistics). An older
server answers 422 for the same reason as `merge-count`, and
`ArchiveRepository.printsBetween` then returns null and records the absence in
`printsCapability`. That is not a missing feature: the calendar places each printed
archive as its one print, which is all an older server can say (it logs runs but has
no route that lists them by day). Being early costs one 422 and that fallback.

In the 1.3.0 release. `printsBetween` asks whatever the row says, so on a live server
the row changes nothing; the contract tests read it to choose their branch.

### spoolMaterialNumber — 1.2.5.7 (server #2870)

A purchasing number shared by every spool of a product: `material_number` on a
spool, in the bulk edit, and `GET /inventory/stats/material-numbers`. In
1.2.5.7, the first release to carry it; 1.2.5.6 has none (checked against both
images, which is why the row is not 1.2.6 like its neighbours).

`SpoolCreate`, `SpoolUpdate` and the bulk `update` take no extra-field
refusal, so an older server accepts the key, says nothing and stores nothing —
a field that reads as saved and is gone on the next load. `SpoolResponse` sends
the key on every row from the feature on, null or not, and the Spoolman listing
merges it in as well, so `InventoryRepository.materialNumberCapability`
observes it on the first row of the spool listing. An empty inventory says
nothing and the version row answers. Being early costs something there: a
1.2.6b1 daily older than the commit, with no spool yet, is offered the field
and drops the first write silently. Once a row has loaded, its missing key
settles the gate. Only a 404 on the stats route also settles it; a 403 there
is a session that may not read the aggregate, not a server without the field.

The gate says the server *has* the number. Whether it can be *written* is the
backend: Spoolman maps the filament's `article_number` onto it and keeps it
read-only, so the form and the bulk edit offer the field to the native backend
only.

### spoolLastDried — 1.2.6 (server #2863, commit 84f320b8)

When a spool was last dried: `last_dried_at`, `last_dried_temp` and
`last_dried_hours` on a spool, and `last_dried_at` on its update. Only in 1.2.6
dailies from 2026-10-06.

`SpoolUpdate` and `SpoolmanInventoryUpdate` forbid no extra fields, so an older
server takes the date, says nothing and stores nothing — the date field would
read as saved and be gone on the next load. `SpoolResponse` sends the key on
every row from the commit on, null or not, and the Spoolman listing unpacks its
three `bambu_last_dried_*` extras onto the same keys, so
`InventoryRepository.lastDriedCapability` observes it on the first row of the
spool listing. An empty inventory says nothing and the version row answers,
which costs nothing: the date is written only to a spool that exists (neither
create schema takes it), and that spool's own row has already settled the gate.
Reading needs no gate: an older server never sends a date to show.

### labelTemplates — 1.3.0 (server #3296, PR #3385, commit 9a92f7d)

Custom label sheets: `GET/POST/PUT/DELETE /label-templates` for the saved list, and
`template: "custom"` with a `layout` on the two label routes. Printing never reads the
saved list — the layout travels with the request, so a saved sheet and a one-off one print
the same way and anyone who may print may use either; saving, renaming and deleting need
`inventory:update`.

Not a silent drop: an older server answers **404** to the list and **422** to `custom`
(measured on 1.2.5: its `template` is a `Literal` of the built-in names), so the listing
settles `LabelTemplatesRepository.capability` — `treat404AsAbsent`, since the handler looks
no row up — and nothing is ever sent to a server that would drop it. The label picker
fetches that listing every time it opens, so no probe is needed.

The commit landed on 1.3.1b1 dailies (2026-11-02) and is in the 1.3.0 release image, the
same way the archive redesign is, so the row is 1.3.0: a 1.3.0b1 daily older than the
commit is told yes and corrected by its 404. Being early costs the "Custom sheet" entry
for the length of one request.

Two things the 1.3.0 release and the dailies agree on, measured on both images
(`label_templates_contract_test.dart`): a name clashes ignoring case (409, on create and on
rename), and saving a template again under its own name is not a clash. The client's
`SheetLayout.problem` is a mirror of the server's `SheetLayout.problem()`, one case per
condition; the contract test posts each case and fails when the two disagree.

### wled — 1.3.1 (server #1528, PR #3124, commit 0bf86c2)

`wled_config` on a printer row and on `PATCH /printers/{id}`, and the three
`POST /printers/{id}/wled/{presets|test-connection|test-preset}` routes: the server
switches a WLED controller to the preset mapped to the printer's state. Measured on the
images: 1.3.0 has none of the routes, the 1.3.1 release has them (the commit landed on
1.3.2b1 dailies on 2026-11-08 and went into the release too).

The write is a silent drop: `PrinterUpdate` forbids no extra fields, so an older server
answers 200 and stores nothing. What settles `PrintersRepository.wledCapability` is the
**key on the printer row**: `PrinterResponse` sends `wled_config`, null or not, from the
commit on, and the dashboard lists printers anyway, so no probe is needed. An empty fleet
settles nothing, and the version decides; the screen has nothing to offer then either.
`saveWledConfig` reads the same key off the `PATCH` reply and throws when it is missing,
so even a server downgraded mid-session cannot report a save that did not happen.

The three routes settle nothing: a 404 there is a printer gone, a 403 a missing
`printers:update` on that printer, and a 502 a WLED that did not answer. All four need
`printers:update`, which no API key can hold, so the hub entry also reads
`canUpdatePrintersProvider`. Being early costs a 1.3.1b1 daily older than the commit
the hub entry until the first printer listing comes back without the key. On 1.2.5 the
three routes answer 405, not 404 (a `GET` route takes the path); the app never calls
them there, so nothing reads that status.

### ams3hUnloadAll — 1.3.3 (server #3531, commit e45aead)

`POST /printers/{id}/ams/unload-all`: unloads every AMS 3H slot of an H3C whose filament
is in its hotend, one after another, as the printer's own Unload All. The commit landed
on the 1.3.3b1 dailies on 2026-11-21, so the row is 1.3.3 and the release that carries it
is not out yet. Measured on the images (`h3c_contract_test.dart`): 1.3.2 answers 404 or
405 to the path, the 1.3.3b1 daily serves it. A refusal and not a silent drop, but the app
sends nothing until the row says yes, so nothing is observed and the row decides. Being early costs one 404 shown after a tap, on a 1.3.3b1 daily older
than the commit; being late hides the button, as every app version before this one did.
The route's own refusals are 400 (no AMS 3H on the printer, or the printer not connected)
and 409 (no slot has its filament in the hotend). The button's visibility rule (`state == 27`
on a tray of the unit) and its lock while the printer is out of reach keep both from being
common, but a frame that went stale between the render and the tap still gets a 409, which
the button words (`amsUnloadAllNoneLoaded`).

The P3C's AMS 3P uses the same route and button (server #3737, commit 4c6996e7). Its tray
state is 27 whether loaded or not, so the button, and Load and Unload on its slots, follow
the tray's `in_hotend`, which arrived with the route's support for it. A server that sends
none refuses the AMS 3P's tray ids (37-43) with a 400, and the app offers neither
(`AmsUnit.takesSlotCommands`, `p3c_contract_test.dart`).

### queueDuplicate — 1.3.3 (server #3440, commit 42cd1fc)

`POST /queue/duplicate` with `{item_ids}` (1 to 500): another copy of each queued or
printing job at the end of the queue, cloned on the server so it keeps what the queue
response cannot carry (project, rack pick, a virtual printer job's slicer mapping). The
answer is `{created_ids, skipped_count}`: a job the caller may not see or queue, one that
is not `pending` or `printing`, and a printer-card upload whose file goes when the
original dispatches, are skipped and counted, never refused, so a 200 is not "all done".
The commit landed on the 1.3.3b1 dailies on 2026-11-22, so the row is 1.3.3 and the release
that carries it is not out yet. Measured on the images (`queue_duplicate_contract_test.dart`):
1.3.2 answers 404 or 405 to the path, the 1.3.3b1 daily serves it. A refusal and not a
silent drop, but the app sends nothing until the row says yes, so nothing is observed and
the row decides. Being early costs one 404 shown after a tap, on a 1.3.3b1
daily older than the commit; being late hides the action, as every app version before this
one did. The request is cut into pieces of 500 ids, the route's own limit.

### sliceNozzles — 1.3.3 (server #3136, #3270, #3814)

`nozzle_volume_type` and `filament_map` on a slice request, `filament_map` on a
slicer pipeline, and `nozzles` / `rack` on `GET /slicer/loaded-spools`.
**A silent drop below it**: `SliceRequest` and the pipeline schemas take the
unknown field and say nothing, so a High Flow or a Left pick would slice as if
never made. `SlicerRepository.nozzlesCapability` observes `rack` on a
loaded-spools row, which outranks the version; with no printer online the
version decides. The 1.3.3b1 dailies from 2026-11-22 to 12-02 have the flow and
the sides without `0` (auto) and without `rack`: they are offered by version and
answer 422 to a map with a 0 in it. `latest` (1.3.2) has none of it.

### sliceFilamentSettings — 1.3.3 (server #3878, commit c8be1661)

`design_filament_setting_keys` and `filament_setting_overrides` on a slice request: a
temperature, flow, retraction or speed per filament slot, and which of the values the file's
own filament changed to carry. **A silent drop below it**: `SliceRequest` takes the unknown
fields and says nothing, so a value typed for a slot would slice without it. Measured on the
images (their own OpenAPI documents): `latest` (1.4.0) and the daily have both fields, 1.2.5,
1.2.5.7, 1.3.0 and Printbuddy do not.

The row cannot be observed on a route (there is none), but `GET …/plates` carries the answer:
a server that has the feature sends `design_filament_setting_overrides` on every answer, an
empty list included, and one that has not leaves the key out. `plateListProvider` tells the
latch what each real answer said (`SlicerRepository.filamentSettingsCapability`), which
outranks the version: the 1.3.3b1 dailies from before 2026-12-07 are offered by version and
closed on the first plates read. A failed read (`PlateList.none`) says nothing. An STL has no
plates answer, so the version decides there.

What the server does with them, which the form's rules copy (`filament_setting_overrides.py`,
`SliceFilamentSettings.tsx` on the web): five settings with a range each, a value outside it
or not a plain decimal is **dropped with a warning and the slice cuts without it**, so the
form checks first and blocks Save. Temperatures are whole numbers; a flow ratio or a speed of
0 is refused (it extrudes nothing), a retraction of 0 is how it is switched off. A typed value
goes into every nozzle variant of the filament (a dual-nozzle profile keeps one entry per
variant, measured in the sliced file's `project_settings.config`); a value carried from the
file goes into its own variant. `design_filament_setting_keys` takes names only, the server
reads the values from the file, and only for a setting the file lists as changed and can carry
(a `nil`, an out-of-range value or one the file does not hold is not offered by the plates read,
so a tick never promises it). The typed value wins over the file's.

Not sent with "use the file's own settings", which loads no filament profile.
`slice_filament_settings_contract_test.dart` slices a crafted project and reads the values
back from the sliced file.

### clearsPlate — 1.3.3 (server #3576, commit b55335e)

`clears_plate` on a queue job, a library file and an archive: the job skips the
plate-clear confirmation after it (a plate-swap rig swapped the plate itself). On the
create, the update and the bulk update of the queue, on the library upload and file update,
and read back on every one of those rows. **A silent drop below it**: `PrintQueueItemCreate`,
`PrintQueueItemUpdate` and `FileUpdate` take an unknown field and say nothing, so a switch
that looked saved would change nothing, and the control is hidden, not merely left unsent.
Both repositories observe the key on their own listing into one latch
(`clearsPlateCapabilityProvider`), which outranks the row, since the key's presence
answers outright what a version can only suggest. Landed on the 1.3.3b1 dailies on
2026-11-26; `latest` (1.3.2) has no key. Switching it **on** takes `printers:clear_plate`
and is refused with a 403 whose sentence names it; switching it off, and an edit that sends
the value a job already has, take nothing (`10-server-contract-traps.md`).

### groupFilamentRules — 1.3.3 (server #3522, commit 33ecb151)

`restrict_filaments`, `filament_rule_mode` and `filament_rules` on a group, and
`filament_policies` on `/auth/me`.

- **An older server:** drops the three keys from a create or an update without a
  word, so an editor offered there would save nothing.
- **How it is observed:** `restrict_filaments` on a row of `GET /groups/`. The
  print side needs no gate: an older `/auth/me` has no `filament_policies`, which
  reads as "every filament".
- **Server enforcement:** `POST /queue/` answers 403 naming the filament; the
  scheduler holds a job created any other way.

### queueLabel — 1.3.3 (server #3847, commit 93e9174d)

The user's own label on a queue job (an order number), `?label=` on
`GET /queue/history` and on `POST /queue/history/clear`.

- **An older server:** drops `label` from a create, an update or a bulk update
  without a word, and a bulk update of the label alone is a 400 ("No fields to
  update"). The field, the card's label and the filter are hidden there.
- **How it is known:** `QueueRepository.labelCapability` watches for the `label`
  key on queue rows; before any row, the version.
- **Being early costs:** a typed label that is not stored, and a label-only bulk
  edit answered with that 400. A filtered clear is not left to the version: a
  server without labels ignores `?label=` and would clear the whole history, so
  `clearHistory` sends it only after a row has shown the field.

### projectFileStatus — 1.3.3 (server #3745, commit e16bc4af)

`queued_count`, `printing_count`, `failed_count` and `rejected_count` beside
`completed_count` on `GET /projects/{id}/file-progress`; `completed_count` also
stops counting runs the user rejected.

- **An older server:** sends the finished count alone, so the others would read
  zero and a file whose prints all failed would look untouched. The per-file
  status line, the filter and the planned sets are hidden there; the complete
  sets bar stays.
- **How it is known:** `ProjectsRepository.fileStatusCapability` watches for
  `queued_count` on the rows; an empty answer leaves it to the version.
- **Being early costs:** filters that show nothing under Queued and Printing.

### queueTodo — 1.3.3 (server #3615, commit 7439170)

`GET /queue/todo`: what the waiting queue needs a person for, grouped by printer or by
model. A route, so an older server answers an error and not a silent drop, but not a plain
404: `todo` falls into the `/queue/{item_id}` path capture and answers **422** ("not an
int"), which is why the app reads 404, 405 and 422 as "no route" (`treatPathCaptureAsAbsent`)
and 403 as this session's refusal. `QueueRepository.todoCapability` observes it on the
route itself and outranks the row; the row only decides before the first answer. The
provider does not ask a server it has seen answer no. Landed on the 1.3.3b1 dailies on
2026-11-30; `latest` (1.3.2) answers no (`queue_todo_contract_test.dart` keeps both halves
true).

### maintenanceLog — 1.3.2 (server #3557, commit fab0025)

A log of every maintenance reset, with who made it, when, the printer's running hours and
the comment: `GET /maintenance/printers/{id}/log` (pages of 1..500, newest first, `{items,
total}`), the CSV of one printer (`.../log/export`) and of every printer
(`/maintenance/log/export`), the cleanup of entries older than N days (`DELETE
.../log?older_than_days=`, 1..36500, for one printer or all) and the delete of one entry
(`DELETE /maintenance/log/{id}`, which does not undo the reset). The commit landed on the
1.3.2b1 dailies on 2026-11-17 and is in the 1.3.2 release: measured on the images
(`maintenance_log_contract_test.dart`), 1.3.2 and the 1.3.3b1 daily both serve it. A server
before it was not measured; the routes are new, so 404 or 405 is the expectation. The app
asks for nothing until the row says yes, so nothing is observed and the row decides; being
early costs one 404 on a 1.3.2b1 daily older than the commit.

What an API key can do, per surface: reading the log and both exports is `can_read_status`
(full); the cleanup and the delete need `maintenance:delete`, which maps to
`can_manage_maintenance` only. A key without it reads and exports but is refused (403) on
the other two. The CSV starts with a byte order mark (so Excel reads UTF-8) and its text
columns are written as text, never as formulas; the cleanup keeps at least the last day, and
an age outside 1..36500 is a 422, not clamped.

### maintenanceCountedIntervals — 1.3.3 (server #3086, commit 7feb5fe4)

`prints` and `grams` as `interval_type` on a maintenance type and as
`custom_interval_type` on a printer's task, with `count_since_maintenance` and
`count_until_due` on each task's status. An older server holds both fields to
`^(hours|days)$`, so a write is a **422** and not a silent drop. Only the type form
reads the gate: what a task is counted in comes from the task itself.
`MaintenanceRepository.countedCapability` settles it off the overview, where a server
from the commit on names the count fields on every task, null on the clock types. A fleet
with no task leaves the version to decide. Being early costs one refused save on a
1.3.3b1 daily older than the commit, until the overview has been read.

### printerFileUpload — no Bambuddy release (Printbuddy, #80)

`POST /printers/{id}/files/upload` (send a G-code file into the printer's storage) and
`POST /printers/{id}/files/start` (print a file from it). No Bambuddy release has either, so the
row is `(999, 0, 0, 0)` and the feature is `flavorOnly`. What says yes: the declared rung (both
routes in the schema, for a flavor that answers from its manifest) or the observation
`PrinterFilesRepository.listFiles` makes: a Printbuddy's listing carries `supported_print_extensions`
and a Bambuddy's does not. The demo is a Bambuddy by version, so the observation is what turns it
on there (its listing carries the key). The file manager shows **Upload** and **Print** only when
this is true **and** the provider can (`PrinterTraits.canUploadFiles`, `canStartFromStorage`).
Being wrong costs a button whose route answers 404.

### printerProviders — no Bambuddy release (Printbuddy, #80)

`provider` on `POST /printers/`: a printer that is a Klipper, an OctoPrint, a PrusaLink and
the like. No Bambuddy release has it, so the row is `(999, 0, 0, 0)`: a threshold nothing
reaches, which is how the table says "never" for a flavor whose rung it speaks. A server that
has it says so itself: every printer row it lists carries `provider`
(`PrintersRepository.printerProvidersCapability`, observed on any row of the listing, since the
demo's list mixes shapes), and the declared rung reads the create body's schema
(`RequestFieldSpec('POST', '/printers/', 'provider')`). The add form shows the type picker only
when this is true. Being wrong costs a picker on a server that would ignore the field (it takes
and drops an unknown key), never a connection.
