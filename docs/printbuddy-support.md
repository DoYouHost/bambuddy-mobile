# Printbuddy support — implementation plan

Status: **plan, not built.** Issue: [#80](https://github.com/DoYouHost/bambuddy-mobile/issues/80)
("Printbuddy fork support"). Written to be reviewed by other agents before any code
is written; §10 lists what a reviewer should attack.

Everything below marked **measured** was read off a running container or the two
source trees on 2026-12-10; the rest is argument. Server facts cite files in
`reference/printbuddy` (clone of `vmhomelab/Printbuddy`, branch `dev`, commit
`6df59414`, `APP_VERSION = "0.2.5.7b1"`) and `reference/bambuddy` (`bb039e95`,
`1.3.3b1`). Both clones are git-excluded.

## 1. Goal

A user with a Printbuddy server connects the app and uses **every feature the app
offers a Bambuddy user**, on the same screens, with nothing hidden because the server
reports a different version number and nothing broken because a printer is not a
Bambu. **Parity is the scope of this plan.** Printbuddy's own features are recorded in
§7 (stage 6) as a backlog, designed for but not scheduled.

Non-goals: a second server in one install (AGENTS.md: exactly one `ServerProfile`);
Printbuddy's own iOS push relay (`/notifications/app-devices*`, Live Activities) —
the app has its own notification path; Printbuddy's self-update routes.

## 2. What Printbuddy is (measured)

- A **modified AGPL fork** of Bambuddy (`NOTICE-modifications.md`: upstream base
  `5d248e16`, not in our clone). It keeps porting upstream work (H3C "ported from
  upstream 1.3.1"), so it is neither a subset nor a superset of any one Bambuddy
  release.
- **Its own version line**: `0.2.5.7b1`. Bambuddy's lines are `0.2.4.9` → `1.2.5…` →
  `1.3.3b1`; `0.2.5.x` never existed there. To `ServerVersion.supports` it reads as
  "between 0.2.4.9 and 1.2.5" and almost every gate answers *no*, although the routes
  are there (§3.2).
- **Multi-provider printers.** `PrinterCreate.provider` ∈ `bambu, klipper, mainsail,
  fluidd, prusalink, prusaconnect, elegoo_sdcp, octoprint`
  (`printer_providers/factory.py::SUPPORTED_PROVIDERS`). Non-Bambu printers have no
  HMS and no airduct, and usually no AMS — but a Snapmaker U1 on Moonraker reports its
  feeders as `AMSTray` entries with extra fields (`schemas/printer.py:490-503`), so
  "has AMS" must come from the payload, not from the provider. They add `api_url`, `auth_token`, `provider_options`,
  `power_watts`, `reconnect_interval_seconds`. `serial_number` / `access_code` are
  *not* required for them (a create without them got past validation and failed only
  on the connection test, `printer_connection_failed`).
- **Identity**: `GET /api/v1/updates/version` → `{"version":"0.2.5.7b1",
  "display_version":"0.2.5.7b1 (6df5941)","source_ref":…,"repo":"vmhomelab/Printbuddy"}`
  (`updates.py::get_version`, `config.py::GITHUB_REPO`). The app's
  `AuthService._confirmBambuddy` accepts only `bambuddy` / `bambusy` after the slash,
  so today the app answers `notBambuddy` and stops. This is the issue's symptom.
- **Docker**: `docker.io/vmhomelabde/printbuddy:{latest,dev,v0.2.5.7b1,sha-…}`
  (519 MB). `latest` lags `dev` by days.

## 3. Compatibility, measured

Containers: `vmhomelabde/printbuddy:dev` and `ghcr.io/maziggy/bambuddy:daily`, both
with `ci-admin` set up through `POST /auth/setup` exactly as `seed_bambuddy.sh` does.

### 3.1 How far the two contracts agree

A matching status code proves nothing, so three different measurements were made, and
each one's blind spot is named.

**Method 1 — route sets** (`/openapi.json` of both servers).

| | Bambuddy daily | Printbuddy dev |
|---|---|---|
| operations | 874 | 894 |
| in both | 800 | 800 |
| only here | 74 | 94 |

**Method 2 — deep schema diff of the 800 shared operations**: request body, the 200/201
response, query and header parameters, every `$ref` resolved, nested objects and arrays
compared recursively (property names, `type`, `format`, `enum`, nullability, `required`).
129 operations differ (101 in the response, 43 in the request, 16 in parameters). The
differences are **additive**: leaf paths one side has and the other lacks (532
Bambuddy-only, 470 Printbuddy-only). **No property changes type or format.** The only
non-additive differences:
- one `enum`: notification `provider_type` (Printbuddy adds one provider; the app lists
  a fixed set, so it simply never offers it);
- two `required` lists: `PATCH /printers/{id}` response requires `access_code`,
  `/queue/history` requires `limit` and `offset` (both Printbuddy);
- query parameters: Printbuddy adds `storage` (printer files), `location` (print log,
  archive export), `include_history` (queue), `target_printer_id` (library upload);
  Bambuddy has `label`, `clears_plate`, `with_variant_members`, `clear_k_profile`, and
  declares `X-API-Key` on the three camera routes.
Blind spot: a schema is what a handler *declares*. It cannot see a handler that behaves
differently under the same schema.

**Method 3 — live responses.** The CI seed (`tool/ci/seed_bambuddy.sh`: admin, one Bambu
printer on the stand-in broker with the retained RUNNING + AMS report, a 3MF, one queue
item) ran unchanged on both servers (`printbuddy:dev`, `bambuddy:daily`). 326 GET
routes, ids substituted; 196 answered 200 JSON on both. Result: **0 status differences,
1 type difference** (`GET /settings/panda-breath/status` `.devices`: list vs object),
and **identical values for every key both return** except where §3.3 lists it — in the
printer status 122 shared scalar keys, 1 differs.
Blind spot — and this is why stage 0 ends with a committed tool, not with this
paragraph: the seed has no spools, archives, projects, notification providers or
maintenance history, so those lists were empty and **their item shapes were not seen**;
only GETs were compared, so request handling, side effects and permission semantics
are unmeasured; WebSocket payloads were not compared; no non-Bambu printer was present.

Other facts:
- `POST /auth/setup`, `POST /auth/login` (+ `user` object), the `requires_2fa` flow,
  `/auth/me`, `/auth/ws-token`, `/api/v1/ws` have the same shape. Printbuddy's
  `LoginRequest` adds an optional `remember_me`.
- Of the **333** endpoints in `lib/core/api/endpoints.dart`, **29 are absent from
  Printbuddy**: announcements (2), `inventory/preset-nozzle-range`,
  `labels/print-jobs/{}`, the whole maintenance log (5), `printers/inventory-filaments`,
  `ams/unload-all`, `camera/access`, `panda-breath` (printer-level), `refill-plates`,
  WLED (3), project labels print, `queue/duplicate`, `queue/todo`,
  `queue/{}/start-now`, `settings/label-printer/test`, and the 3D Filament Profiles
  family (6). All are newer Bambuddy features Printbuddy has not taken.
- WebSocket: Printbuddy never sends `library_files_changed` or
  `printer_plates_changed`; the other eleven message types of `core/websocket.py` exist
  on both (names only — payloads are unmeasured, see above).

### 3.2 The version table is wrong for Printbuddy

Checking each `ServerFeature` against Printbuddy's OpenAPI (route or schema field
present; a heuristic, stage 2 replaces it with probes):

- **Present** (route or field found): crossModelVariants, sliceLayoutOptions,
  processOverrides, printerSensorHistory, usersSlimListing, printerFilesDownloadJob,
  scheduledDryings, archivePrinterMedia, locationHaSensors, printerLocations,
  spoolModelPresets, libraryQueueTarget, libraryFileExtras, batchListing,
  batchGrouping, batchOrders, printOutcome, apiKeyNotificationScope, spoolSuppliers,
  spoolMaterialNumber, spoolLastDried, profileDefaults, assignmentMove, archiveRuns,
  archiveMerge, archiveCalendar, labelTemplates; `triStateCalibration` (the queue's
  `bed_levelling` enum is `off/on/auto`) and `chamberTemp65`
  (`utils/printer_models.py:333` `MAX_CHAMBER_TEMP_C = 65`). Of these, only
  printerSensorHistory, batchListing and batchGrouping have a threshold (old
  numbering, `0.2.x`) that `0.2.5.7b1` clears; **the rest are hidden today although
  the server has them.**
- **Absent**: printLogCostEnergy, wled, queueDuplicate, clearsPlate, sliceNozzles,
  queueLabel, groupFilamentRules, projectFileStatus, maintenanceLog, ams3hUnloadAll,
  queueTodo. The table already hides these (all thresholds are 1.2.6+), so the risk
  here is a *future* Printbuddy release that gains one of them: a hidden control never
  calls its route, so no latch can observe it (§4.2). The drift check and the weekly job
  are what catch that, not observation.
- **Needs a behaviour probe, not a schema read**: labelStartingPosition, labelFields,
  amsHtLoad, maintenanceCountedIntervals, and every "taken and ignored" gate (the
  silent-drop kind in `docs/server-gates.md`) — a schema lists a field a handler may
  still ignore.

Conclusion: a version *number* cannot carry the capabilities of a fork. The layer in
§4.2 needs a table **per flavor**, built from measurement, plus the observed-capability
latches that already outrank any table.

### 3.3 Field differences that matter (top-level keys, measured)

- `GET /settings`, `/settings/ui-flags`, `/settings/ui-preferences`: Printbuddy has no
  `announcements_*`, `billing_*`, `label_printer_*`, `filament_override_inventory`,
  `bambuddy_internal_url` (it has `printbuddy_internal_url`); it adds
  `moonraker_archive_gcode_max_mb`, `progress_milestone_mode`,
  `print_farm_monitor_refresh_interval`, `panda_breath_*`, `spoolman_sync_location`,
  `remember_me_extended_session`, `makerworld_*_default`, `open_filament_database_enabled`,
  `gyroidvault_enabled`.
- `PrinterResponse`/`PrinterStatus`: Printbuddy lacks `dispatch_priority`,
  `plate_capacity`, `plates_remaining`, `require_plate_clear`, `wled_config`,
  `queue_preheat`, `panda_breath`; adds `provider`, `api_url`, `provider_options`,
  `power_watts`, `custom_image_filename`, and in status `tool_slots`, `position`,
  `z_offset`, `connection_details`, `chamber_heater_supported`,
  `chamber_light_supported`, `chamber_temp_max`. `chamber_heater_supported` is the
  *provider-detected* flag (Moonraker objects, default `false`); Bambu's active-heater
  flag is the separate `supports_chamber_heater`, which both servers send and the app
  already reads (`printer_status.dart`). `chamber_light_supported` is nullable: `null` =
  "the provider does not say", not `false` (Printbuddy `schemas/printer.py:680-683`, `:769-770`; Bambuddy `schemas/printer.py:756`).
- Queue: no `clears_plate`, `label`, `preheat_note`, `slicer_ams_mapping`; adds
  `plan_item_id`, `print_platform_type`, `project_id`, `project_name`.
  `/queue/history` carries `limit`/`offset`.
- Projects: adds `order_number`, `waste_percent`, plan counters; lacks the per-state
  file counts.
- Notification providers: adds `printer_ids`, `on_print_almost_done`; lacks
  `on_filament_out_of_stock`, `on_plate_changer_empty`, `photo_skip_events`.
- `GET /slicer/printer-models`: `Snapmaker U1` instead of `Bambu Lab P3C`.

**Found only by the live comparison** (same MQTT input, different output):

- **AMS is the same feature on a different wire.** Printbuddy sends `ams_type` only for
  an H3C's AMS 3H (`printer_manager.py:1842`, `utils/tray_ids.py:437`); Bambuddy sends
  it for every unit. The app reads `ams_type` first and falls back to a heuristic only
  when it is absent (`lib/core/ams/slot_addressing.dart`), so every unit kind (AMS,
  AMS 2 Pro, AMS Lite, AMS HT, AMS 3H) needs a Printbuddy fixture and a test.
  The drying zone is `dry_zone_slots` (+ `name`) on Printbuddy
  (`schemas/printer.py:529`) but `dryer_slots` / `dryer_temp` / `dryer_humidity` on
  Bambuddy (`schemas/printer.py:369`); per tray Printbuddy adds `filament_*`,
  `remaining_weight`, `loaded_to_extruder|feeder`, `channel_*`, `active`, Bambuddy has
  `in_hotend`. That is an **adapter** in the model layer, not a gate.
- **`auth_token` is returned.** `GET /printers` and `/printers/{id}` include
  `access_code` and `auth_token` (the provider's API secret) for callers with
  `printers:update` (`PrinterResponseWithSecret`, `schemas/printer.py`); Bambuddy returns
  `access_code` the same way and has no token. The app must never model, cache or log
  `auth_token` (a diagnostics redaction test, §8).
- `estimated_cost` on a queue item is filled (`0.64`) where Bambuddy answers `null` for
  the same job: the cost estimate is computed differently; the field is not a gate.
- `GET /inventory/colors/map`: 608 colours / 180 Bambu entries on Printbuddy against 699
  / 327 on Bambuddy. Data, not shape: colour names resolve less often.

Every field difference above is one the app either already reads leniently
(absent ⇒ null) or must be made to; stage 3 proves it with recorded Printbuddy
fixtures, not by reading.

## 4. Architecture

You asked for the abstraction layer to be built now, because this is the cheapest
moment to unify. Three layers, each replacing something that exists in several copies.

### 4.1 `ServerIdentity` — two questions, answered separately

Today one check answers both: `AuthService._confirmBambuddy` accepts the server only if
`repo` of `/updates/version` ends in `bambuddy` / `bambusy`. That conflates

- **A. Is this server speaking the contract at all?** (acceptance), and
- **B. Which capability profile applies?** (selection).

The repo name is the wrong tool for A: it is `GITHUB_REPO`, the string the server's own
update check uses, chosen by whoever forks it. It says nothing about whether the
endpoints behave; allow-listing names means every fork is "unsupported" until someone
edits the app, and a renamed fork or a mirror breaks. It is acceptable for B, because a
wrong profile only costs features, and the drift check (§4.2) is what keeps the
profiles right.

**A — acceptance by structure, not by name.** The probe order stays (`/updates/version`
first, then `/auth/status`, then the `/printers` fallback); the *predicate* changes:
- `/updates/version`: a 200 JSON **object** with a non-empty string `version` **and a
  non-empty string `repo`** — the *key* is required, its *value* is not trusted. Every
  server this app accepts today already sends both (the current check reads `repo`), so
  no connected install is newly refused. Requiring `repo` keeps the guard of the
  401/403 shortcut below as strong as it is now for the realistic false positives: a
  generic `{"version": "1.0.0"}` from an unrelated service or a proxy's JSON does not
  pass. (The catch-all `{"error":"Frontend not built"}`, an HTML page and a proxy's JSON
  error fail it, as before.)
- `/auth/status`: an object whose `auth_enabled` is a bool (today any Map passes —
  this is a tightening; it must be run against the oldest image we still support before
  it ships).
- the 401/403 shortcut of `_probeViaPrinters` keeps its rule: only trusted after the
  version route answered.
What this still admits that the allow-list refused: a service that serves a string
`version` *and* a string `repo` on that exact route, which only a Bambuddy fork does.
The app only ever talks to an address the user typed.

**B — profile selection.**

```
ServerIdentity { ServerFlavor flavor; String? rawVersion; ServerVersion? version;
                 String? displayVersion /* display only */ }
enum ServerFlavor { bambuddy, printbuddy, other }
```

- `flavor` from the repo name after the slash, case-insensitive: `bambuddy`/`bambusy` →
  bambuddy, `printbuddy` → printbuddy, any other name → **`other`**.
- `other` is a server that passed A but is a fork this build has never measured. Its
  version number is **not trusted** (Printbuddy proves why), so the table answers
  *unknown* — not "no" — and each gate takes its own `whenUnknown`, exactly as it does
  today when the version read failed: silent-drop gates stay hidden, a gate with a probe
  probes, a gate that observes a payload field observes it. A gate without a probe whose
  `whenUnknown` is `false` stays hidden for good, because a hidden control never calls
  its route; that is today's behaviour for an unreadable version, and it is the
  conservative contract. A user on an unknown fork gets less, never something broken.
- **No flavor is observed ⇒ none is written.** `/updates/version` answering 404 (builds
  before 2025-12-01, which are all Bambuddy), 401/403 (a gated proxy) or failing leaves
  the persisted flavor as it is, and `absent ⇒ bambuddy` applies only to a profile that
  was never given one. A known flavor is replaced only by another *observed* one.
  On a **fresh connect**: a 404 on the version route means a build before 2025-12-01,
  which is Bambuddy, and `bambuddy` is written; a 401/403 (a gated proxy) or a failure
  writes nothing, the effective flavor is `bambuddy` until the first authenticated read
  of `/updates/version` after login, and if that says `printbuddy` the flip drops the
  latches once. That one-time flip is accepted behaviour (and tested), not a bug.
- Copy: `notBambuddy` keeps its wire code (log history) and its text changes to "not a
  Bambuddy-compatible server".
- `ServerProfile` gains `flavor` (nullable, **absent ⇒ bambuddy**, so a profile written
  by 1.0.0 reads back unchanged; `fromJson` ignores a missing or unknown value).
  Persisted so the first frame after a cold start knows its table before the network
  answers; refreshed on every successful read, because a server replaced behind the
  same URL must not keep the old profile. **A flavor that changes under an unchanged
  URL drops every latch exactly as "Change server" does** (the repositories rebuild when
  `apiClientProvider` changes; the flavor must reach them, or a latch filled under the
  old flavor outlives the swap). Test: a same-URL flip with no tap on "Change server".
  **But the flip must be a real one.** `apiClientProvider` watches the whole
  `serverProfileProvider` (`providers.dart:617-618`) and `ServerProfile` has value
  equality, so adding `flavor` to it would rebuild the client, every repository and the
  WebSocket on the first launch after the upgrade, when a stored `null` is rewritten to
  `bambuddy`. So: the profile exposes an *effective* flavor (`flavor ?? bambuddy`) and
  `apiClientProvider` selects `(baseUrl, authMode, effectiveFlavor)`. The effective value
  is `bambuddy` before and after the rewrite, so the first launch rebuilds nothing, and a
  real flip rebuilds the client and every repository through the one mechanism that
  already exists. No second provider that each latch-holding repository would have to
  remember to watch. Test: `null → bambuddy` on upgrade rebuilds nothing.
- `ServerVersionService` returns the identity; `cached` / `cachedRaw` stay as accessors
  so the ~40 call sites do not move in the first PR.
- Consumers: `serverVersionLabelProvider`, the bug-report header (`session_facts.dart`)
  and `usage_server.dart` read the identity, never parse a version themselves (a
  grep-based test: no `ServerVersion.tryParse` outside `ServerIdentity`).

### 4.2 `ServerCapabilities` — one table per flavor, one gate shape

`ServerVersion.supports(feature)` becomes flavor-aware: the version carries its
flavor (`ServerVersion.tryParse(raw, flavor:)`, default bambuddy), and
`supports` reads `introducedIn` of that flavor.

- `Bambuddy`: today's `introducedIn`, untouched (no behaviour change for the installed
  base — a hard requirement, tested by the existing `server_version_test.dart`).
- `other` (an accepted fork nobody measured): **`ServerVersionService.current()` returns
  `null`** for it (`rawVersion` and `displayVersion` stay on `ServerIdentity` for the
  About screen, the log and the usage counts). Every gate already treats a `null` version
  as unknown through `(await version.current())?.supports(feature) ?? whenUnknown`
  (`observed_capability.dart`), so the gate falls back to its own `whenUnknown` and probe
  (§4.1) with **no signature change**: `ServerVersion.supports` stays `bool`, and no
  caller can compare an untrusted fork's number by accident. `ServerVersion` therefore
  exists only for `bambuddy` and `printbuddy`.
- `Printbuddy`: a second table in **Printbuddy's own numbering**, filled from the
  measurement in stage 2, each row citing the Printbuddy commit / changelog line that
  introduced it. A feature Printbuddy does not have maps to `never`; one it has had
  since the 0.2.x line maps to `(0,0,0,0)`. **Be clear about what that costs:** a `never`
  feature is hidden, so its route is never called and no latch can ever see Printbuddy
  gain it later. Only the drift check and the weekly job (§9.1) close that gap; the
  observation order protects a feature a screen still calls, not one the table hides.
- The ordering of gates stays (`docs/server-gates.md`): refusal → observation → table.
  The latches (`ObservedCapability`, `capabilityGate`) do not change shape — they take
  the flavor's table through `ServerVersionService`. No `FutureProvider<bool>`
  (`capability_gate_shape_test.dart`).
- **A drift check keeps the second table honest**: `tool/` script + a contract test
  that fetches `/openapi.json` of the running server and asserts every
  `ServerFeature` the table says *present* has its route/field, and every *absent* one
  does not. It is the Printbuddy twin of the `server_citations_test` /
  `server-ref-diff.sh` pair. Without it a rolling fork makes the table stale in a week.

Alternative considered and **not recommended**: derive every capability from
`/openapi.json` at connect (no table at all). It is the honest source for a fork, and
the app already fetches it for the bed-jog sign (`bed_jog.dart`), but it is ~1.3 MB per
cold start, cannot see silent drops (a field in the schema that the handler ignores) and
would rewrite 45 gates for a flavor that has one table. Keep it as the *test* oracle,
not the runtime source.

### 4.3 `PrinterTraits` — what a printer has, by provider and model

Today hardware gating is `printer_capabilities.dart` + `printers/model_registry.dart`,
keyed on `PrinterStatus.model`, plus scattered `status.ams`, `hmsErrors`, `door_open`
tests. That is correct while every printer is a Bambu and wrong for a Klipper box
whose `model` is free text.

New: `PrinterProvider { bambu, klipper, mainsail, fluidd, prusalink, prusaconnect,
elegooSdcp, octoprint }` (wire value `elegoo_sdcp`, mapped explicitly) parsed from `Printer.provider` (absent ⇒ bambu; **unknown value ⇒
`unknown`, not a crash**), and

```
PrinterTraits traitsOf(Printer, PrinterStatus?)   // pure, one place
  hasAms (from the payload: `ams_exists` / a non-empty `ams`, never from the provider —
  a Snapmaker U1 reports feeders there), hasHms, hasAirduct, dualNozzle,
  hasChamberHeater (`supports_chamber_heater || chamber_heater_supported`; while no
  status is known, the Bambu model rule **only when `provider == bambu`**, else `false`),
  hasChamberLight (`chamber_light_supported ?? (provider == bambu ? <Bambu model rule> :
  false)` — `null` is not `false`, and a free-text model of a Klipper box is never looked
  up in the Bambu registry), cameraKind, filesStorage (ftp | http | none),
  canCalibrate, canDry, canJog, canSendGcode, usesToolSlots (tool_slots vs ams),
  hasZOffset
```

`printer_capabilities.dart` becomes the Bambu half of it (one source, no second
registry). Every control that today checks the model asks the traits instead; the
screens do not learn the word "provider" except the add/edit form.

Where the **server** already gates (e.g. `_require_send_gcode`, `_is_bambu_printer` in
`printers.py`) the app mirrors that route's preconditions branch by branch
(AGENTS.md "a gate mirrors every precondition"): the stage-4 table lists each
`HTTPException` per route with a test per condition.

### 4.4 What this unifies (the point of doing it now)

1. Five readers of `/updates/version` → one `ServerIdentity`.
2. `introducedIn` + two latch families + `serverGate` + the model registry → one
   capabilities story: *refusal → observation → flavor table* for the server (the order of §4.2),
   *traits* for the printer. No new gate shape.
3. `printer_create.dart` / `add_printer_screen.dart`: one request type with a provider
   discriminator and one field set per provider, instead of a Bambu-shaped form with
   exceptions bolted on.
4. The demo backend gets a flavor switch, so the same fixtures prove both.
5. Contract tests parametrised by server (`bambuddy:daily`, `bambuddy:latest`,
   `bambuddy:1.2.5`, `printbuddy:dev`) instead of one file family per server.

Deliberately **not** unified (see `docs/unification-lessons.md` for the rule): the
Printbuddy-only screens (§7 stage 6) stay separate features; the Bambu AMS widgets are
not generalised into a "filament unit" widget until a second provider with filament
units (QIDI Box) is in scope.

## 5. Feature-by-feature parity matrix

`as is` = measured same contract, only the gate changes; `adapt` = code change;
`hide` = the server lacks it, the gate hides it; `probe` = unknown until stage 0/2
measures it. Evidence is the OpenAPI/GET diff of §3 unless named.

| Area | Printbuddy | Work |
|---|---|---|
| Connect, setup, login, 2FA, API key, `/auth/me` | same shapes | **adapt** identity (§4.1); `remember_me` is optional, unused |
| Dashboard printer list, card, status | same + provider fields | **adapt** traits; status parse of `tool_slots`, `position`, `z_offset` |
| Bambu printers on Printbuddy | same as Bambuddy | as is, once gated right |
| Klipper/Mainsail/Fluidd | provider `klipper`… | **adapt** card (no HMS; AMS/feeders only if the payload has them), controls (§6) |
| PrusaLink, Prusa Connect, Elegoo SDCP, OctoPrint | providers | **adapt**, **probe** (no sim for Prusa/Elegoo, §6) |
| Add / edit printer, discovery | provider form; `/discovery/moonraker|octoprint` | **adapt** form, optional scan |
| Camera (MJPEG/snapshot, token) | `/printers/{id}/camera/stream`, `camera/stream-tokens`; no `camera/access` | **probe** per provider; `camera/access` gate hides, fallback exists |
| Printer files (list/upload/download/start) | `files/upload`, `files/start` added; FTP-only on Bambu | **adapt** per `filesStorage` |
| Controls: temps, fans, speed, light, jog, home, extrude | `axis-jog`, `extrude`, `disable-steppers`, `klipper/home|extrude|z_offset` | **adapt**, mirror `_require_send_gcode` |
| Queue, orders, pipelines, slicer | same minus `todo`, `duplicate`, `clears_plate`, `label`, `start-now` | as is + hide; `print_platform_type` **probe** |
| Archive, print log | same; no cost/energy columns on log | as is + hide; `fetch-printer-file` unused |
| Library, folders, tags, MakerWorld, Manyfold | same + `download-zip`, `source-snapshot` | as is |
| Inventory & Spoolman | same; `assign-on-next-slot`, `assignments/{id}` added; `spool_weight` on Spoolman create | as is; extras stage 6 |
| Projects | same + plan, costs, `order_number`, `waste_percent`; no per-state file counts | as is + hide `projectFileStatus` |
| Maintenance | same minus log; `printer_location` added | hide `maintenanceLog` |
| Statistics, failure analysis | same | as is; fail-reason widget stage 6 |
| Settings hub, users, groups, API keys, permissions | same set; different `AppSettings` keys | **adapt** the settings model to tolerate both key sets; hide label printer, billing, announcements |
| Notifications (in-app monitor over WS) | same message types minus two | as is; `library_files_changed`/`printer_plates_changed` absent ⇒ refresh by poll (already the fallback — verify) |
| Notification providers screen | `printer_ids`, `on_print_almost_done` | stage 6 for the extras; hide the two missing toggles |
| Virtual printers | `protocol`, `default_project_id`, `vp-host`, per-VP `api-key`; no `connect-info`/`my-access-code` | **adapt** (read-only list first) |
| WLED, label printer, 3DFP, announcements, SpoolBuddy | absent | hide |
| Wear OS, widgets, controller, wall mode | consume the same repositories | inherit; **test** a Printbuddy printer through each |
| Demo | none | **adapt** (§7 stage 7) |

## 6. Testing strategy

The contract suite (`test/contract`, 86 files) is the proof; mocks only prove our
reading. Rules from AGENTS.md apply: every feature that touches new fields gets a
contract file; a write is proven by `expectSentAsRecorded`; widget tests run at text
scale 1.0/1.5/2.0; the whole suite runs in name order on a fresh server.

- **Servers**: `printbuddy:dev` (and `:v0.2.5.7b1` as the released pair), next to
  `bambuddy:daily`, `:latest`, `:1.2.5`. A new file must pass on every generation it
  claims to support; Printbuddy-only files carry a skip when the server is Bambuddy.
- **Non-Bambu printers need something to talk to.** Measured: adding a Klipper/OctoPrint
  printer to the container fails the connection test (`printer_connection_failed`), so
  without a stand-in the dashboard has nothing to show. Stage 0 builds them, in order
  of fidelity:
  1. **Klipper + Moonraker**: images `mkuf/klipper` (`latest-hostmcu`) and
     `mkuf/moonraker` (both exist, pushed 2026-12) — a real Moonraker over a simulated
     MCU. Highest value: covers `klipper|mainsail|fluidd`, the provider with the most
     code (`moonraker.py`, 2839 lines).
  2. **OctoPrint**: `octoprint/octoprint:minimal` + its virtual printer plugin.
  3. **PrusaLink, Prusa Connect, Elegoo SDCP**: a small HTTP/WebSocket stand-in in
     `tool/ci/` (like `fake_wled.py`), replaying responses recorded from the source's
     own tests. **Not real hardware, and this plan does not claim it is** — see §9.
- A Bambu printer on Printbuddy uses the existing broker/FTP stand-ins unchanged.
- `tool/ci/seed_bambuddy.sh` gets a `--flavor` switch (or a `seed_printbuddy.sh`
  sibling); `tool/contract_stack.sh up printbuddy` starts the server, the provider
  stand-ins and the seed; `contract-tests.yml` gets a matrix entry. Dagu dispatch
  (`docs/release.md`) needs the same entry.
- **Fixtures**: `tool/capture_fixtures.sh` against the seeded Printbuddy, one fixture
  set per provider, committed; a parse test per fixture (absent field, null, unknown
  enum, extra field).
- **User-side widget tests** per stage: open the screen, tap, go back, refusal, lost
  connection, change the server **between flavors** (Bambuddy → Printbuddy and back —
  the gates must re-resolve, which the "latch lives as long as the repository" rule
  already implies and a test must prove).
- **Regression**: the whole existing suite stays green on Bambuddy with the flavor
  defaulting to bambuddy; `server_version_test.dart` is untouched in stage 2.

## 7. Stages

Each stage is one PR into `dev` from this branch's descendants, ends green on CI, and
changes no behaviour for a Bambuddy user unless it says so. Sizes assume one person who
knows the codebase; they are guesses, flagged as such.

### Stage 0 — Reference and test rig (~1 day)
- `just reference-pull` takes a name: `bambuddy` (default) or `printbuddy`
  (`https://github.com/vmhomelab/Printbuddy.git`, branch `dev`, `--depth 200`; the
  `/reference/` exclude already covers it). `docs/dev-environment.md` gets the second
  clone, the shallow-boundary note (the fork base `5d248e16` is not reachable) and
  `PRINTBUDDY_REF` for CI.
- `server_citations_test` accepts `printbuddy/…` citations; `tool/server-ref-diff.sh`
  and the `reference-update` skill take a `--ref`.
- Contract stack for `printbuddy` + Klipper/Moonraker + OctoPrint stand-ins; seed; CI
  matrix entry. **Exit**: `just contract-up printbuddy` then a smoke contract file that
  logs in, lists printers (one per provider) and reads each status.
- **A richer seed, run identically on both servers**: add spools (both inventory
  backends), an archive, a project with files, a notification provider, a maintenance
  type with a history entry, a group, a user, an API key, a library folder and a tag, so
  no list is empty. §3.1 Method 3 saw none of these.
- **`tool/contract_shape_diff.py`** (committed, run by `contract-up printbuddy`): the
  Method 3 comparison as a tool — every GET both servers serve, ids discovered from the
  lists rather than substituted, nested key paths and value types compared, a file of
  known differences (§3.3) that must be *explained* before the run is green. A new
  difference fails the run; that is how "the API is compatible" stays true after
  Printbuddy's next release. Extend it to the writes the app makes (the
  `expectSentAsRecorded` recordings replayed on both servers, response bodies compared).
- The WebSocket: record a printing session's frames from both servers and compare the
  payload keys per message type (Method 3 never looked at them).
- Spike inside this stage: does a real Moonraker + simulated Klipper connect from the
  Printbuddy container (network, `api_url`)? If not, fall back to the stand-in for it
  too and say so in this document.

### Stage 1 — Identity and flavor (~2 days)
`ServerIdentity`, `ServerFlavor` (`bambuddy | printbuddy | other`),
`ServerProfile.flavor` (migration-safe, §8), the structural acceptance predicate of
§4.1 replacing the repo-name check, copy of `notBambuddy`, About screen and drawer
showing the flavor and `display_version`. **The flavor is reported** (decision 3):
bug-report header (`session_facts.dart`) and the usage counts (`usage_server.dart`),
which today send the version *numbers* only — a Printbuddy `0.2.5.7` would otherwise be
counted as a Bambuddy that never existed, so the flavor travels with it. This changes
what leaves the phone: `docs/usage-stats.md` (what leaves, the server-version rule at
line 69), `docs/privacy-policy.md` (line 144) and the Data Safety answers are updated
**in this stage**, in every language the policy ships in, before the build can send it.
**Exit**: a Printbuddy server connects, logs in (password, 2FA, API key), and every
screen that needs no capability works.
Tests: acceptance (valid fork under a third name, `repo` missing, `version` not a
string, 200 HTML, the "Frontend not built" catch-all, a proxy's JSON 401 on the
version route, 404 on the version route with `/auth/status` valid), identity parsing,
a profile written by 1.0.0 reads back as bambuddy, a flavor flip on "Change server" and
a same-URL flip without it (latches dropped), `/updates/version` 404 / 401 / failing
leaves the persisted flavor unchanged, a stored `null` rewritten to `bambuddy` on the
first launch rebuilds neither `apiClientProvider` nor a repository nor the socket, a
fresh connect with a 404 version route writes `bambuddy` and with a 401/403 writes
nothing, an `other` server yields a `null` version with its raw string kept, a service
answering `{"version":"1.0.0"}` with no
`repo` is refused (the 401/403 shortcut stays shut),
a usage payload for each flavor, the log header for each flavor.

### Stage 2 — Capability tables (~2 days)
Flavor-aware `supports`; the Printbuddy table filled by **behavioural probes** (not
only the schema read of §3.2) on `printbuddy:dev` and `:v0.2.5.7b1`; a row per
`ServerFeature` with its evidence; drift check (§4.2); `docs/server-gates.md` gets a
Printbuddy column. **Exit**: with a Printbuddy server every feature §3.2 lists as present
shows up, the absent ones stay hidden, no Bambuddy answer changed.

### Stage 3 — Provider model and tolerant parsing (~3 days)
`PrinterProvider`, `PrinterTraits`, `Printer`/`PrinterStatus` fields (`provider`,
`api_url`, `provider_options`, `power_watts`, `tool_slots`, `position`, `z_offset`,
`connection_details`, `chamber_*_supported`, `custom_image_filename`), regenerated
`*.g.dart`. `AppSettings` and the other models of §3.3 tolerate both key sets.
**Exit**: every fixture of every provider parses; dashboard lists a Klipper and an
OctoPrint printer without HMS chrome and without an empty AMS block, with temperatures,
progress and state; a fixture of a Snapmaker U1 shows its feeders. Demo routes and seed
for what the stage adds land **in the same PR** (AGENTS.md: the demo shows every
feature, in the same branch).
`PrinterStatus` is 1684 lines — touch it only through new fields, no rewrite.

### Stage 4 — Printer features per provider (~5 days, the big one)
Add/edit form per provider (secret fields: `auth_token` is write-only and must never
reach the log — AGENTS.md security; `provider_options` is *not* secret: the server
returns it to viewers and PrusaLink keeps its username and modes there, so it
round-trips on `PATCH` and a test proves an edit that does not touch it does not wipe
it; `api_url` may carry `user:pass@` userinfo that the server stores and returns
unmasked, so the app redacts userinfo from every log line and never shows it in a
title); discovery scans; controls mirrored branch by
branch from `printers.py`; files (`files/upload`, `files/start`); camera per provider;
print start/pause/stop; the dashboard card, dense card, controller and wall mode driven
by traits. **Exit**: against the Klipper and OctoPrint rigs a user can add a printer,
watch a print, pause/resume/stop, jog, set temperatures and open the camera/files.
Prusa and Elegoo ship behind the stand-in's coverage only — see §9.

### Stage 5 — Parity sweep (~3 days)
Walk §5 top to bottom on Printbuddy: queue, archives, library, inventory, projects,
maintenance, stats, settings hub, users/groups/keys, notifications monitor, virtual
printers (read-only list), Wear and widgets. One contract file per touched surface,
parametrised by server. Hidden-feature copy checked (nothing says "update the server"
where the cause is the flavor — a Printbuddy user cannot upgrade to a Bambuddy version).

### Stage 6 — Printbuddy's own features: backlog, not scheduled
Out of the parity scope (decision 2), recorded so a later plan starts from facts.
Ranked by what a user of the fork would most miss; each is its own feature with its
own gate, demo data and tests:

| Feature | Routes | Notes |
|---|---|---|
| Job plan on projects | `/projects/{id}/plan*`, `plan/enqueue`, `plan/reorder`, `queue/project-link`; `ProjectResponse.order_number`, `waste_percent`, plan counters | the largest; reshapes the project screen |
| Fleet groups | `/printer-fleet-groups` | dashboard grouping |
| Fail-reason statistics | `/custom-failure-reports*` (15 routes), `custom-failure-reasons` | reports, editable reasons, widget |
| Printer image | `POST/GET/DELETE /printers/{id}/image` | `custom_image_filename` |
| Notification provider extras | `printer_ids`, `on_print_almost_done` | the app's providers screen |
| Queue resume after failure | `POST /queue/resume-after-failure/{printer_id}` | the app has its own banner and request; compare before adding |
| Small ones | `archives/{id}/fetch-printer-file`, `library/download-zip`, `inventory/spools/assign-on-next-slot`, `printers/{id}/files/firmware/upload` (PrusaLink) | |
| Integrations | Open Filament Database, GyroidVault, Panda Breath settings | settings-hub rows |
| Virtual-printer host | `/vp-host`, per-VP `api-key`, `protocol` | admin-only |

### Stage 7 — Demo, docs, copy, release (~2 days)
The demo work itself is **not** deferred to here — each stage PR carries its own demo
routes and seed (stage 1 checks the demo's `/updates/version` identity so demo mode is
not classed `other`; stages 3–4 add the Printbuddy profile and a Klipper printer). This
stage only audits that every feature shows in the demo; `docs/server-gates.md`,
`docs/server-contract-traps.md` (Printbuddy traps found above), `docs/providers.md` if a
provider changes a permission gate, `docs/screens.md`; l10n through `just l10n-add` and
`just l10n-check`/`l10n-glue` in all nine locales; `docs/play-compliance.md` row if
anything user-visible about the store listing changes; release note. (The privacy
policy and `docs/usage-stats.md` are already done in stage 1.)

## 8. Stop-and-ask points (AGENTS.md) this plan touches

| Rule | Where | Plan |
|---|---|---|
| Stored state of an earlier version | `ServerProfile.flavor` | new key optional, absent ⇒ bambuddy; test reads a 1.0.0 profile; no key removed |
| Public contract older servers send | `ServerVersion`, `introducedIn` | Bambuddy table unchanged; flavor default bambuddy |
| Widening what is accepted from the server | acceptance by structure instead of an allow-list of repo names (§4.1 A) accepts any server that serves the contract | **decided: yes** — structural predicate of §4.1 A (version object with non-empty string `version` and `repo`; `auth_enabled` bool) |
| Credentials | printer `auth_token`; userinfo inside `api_url` and the unmasked external camera URLs | `auth_token` write-only, never modelled, logged or serialised; userinfo redacted from logs and titles; diagnostics redaction test for both. `provider_options` is non-secret configuration (returned to viewers) and round-trips |
| What leaves the phone | usage stats and the bug-report header carry the flavor | **decided: yes, both**; policy text, `docs/usage-stats.md` and Data Safety updated in stage 1 |
| Permissions / manifest / FGS | none | none planned |
| Do not rewrite a working solution | `printer_capabilities.dart`, model registry | absorbed behind `PrinterTraits`, not deleted |

## 9. Risks

1. **A rolling fork.** Printbuddy releases every few days; a table measured today
   drifts. Mitigation: the drift check of §4.2, a weekly job like `server-drift`
   (Dagu entry, `docs/release.md`), and observation outranking the table. Cost: a
   second maintenance stream for the maintainer.
2. **Hardware is not testable.** No Klipper, Prusa, Elegoo or OctoPrint printer is
   available; the rigs are stand-ins. What they cannot show: real camera latency, real
   firmware quirks, Prusa Connect's cloud mobile API (needs an account — likely
   untestable at all). The plan ships those providers as "works against the simulator"
   and says so in the release note; an Elegoo owner will test that provider on hardware,
   the issue reporter the others.
3. **Provider code is large.** `moonraker.py` is 2839 lines; the app mirrors its
   preconditions route by route, which is where most of stage 4's days go.
4. **`0.2.5.7b1` is also a plausible Bambuddy-line string** to anything that reads a
   version without the flavor; every consumer of a bare version must go through
   `ServerIdentity` (a grep-based test: no `ServerVersion.tryParse` outside it).
5. **Copy.** The app says "Bambuddy" in the UI, the store listing and the policy. Naming
   Printbuddy support there is a marketing/legal call, and the fork's licence is AGPL
   with its own notices — not something to decide in code.
6. **Upstream relationship.** Printbuddy may merge back or diverge further; the flavor
   enum and the table isolate that, but a future "Bambuddy ≥ 2" with its own provider
   model would make §4.3 redundant — acceptable.

## 10. Decisions and what reviewers should attack

Decided by the maintainer:

1. The repo name is **not** a verification of the server. Acceptance goes by structure,
   the name only picks a capability profile (§4.1). Predicate confirmed.
2. **Scope is parity.** Printbuddy's own features are recorded (stage 6), not planned.
3. **The flavor is reported** in the bug-report header and in the usage counts.

4. **Providers without a real printer ship as experimental.** The Klipper family and
   OctoPrint are tested against a real Moonraker / OctoPrint in Docker. PrusaLink, Prusa
   Connect and Elegoo SDCP are tested only against a stand-in written from Printbuddy's
   provider code, which proves the app understands that reading, not that a real
   printer answers the same way. They are marked experimental in the release note. The
   maintainer has a contact with an Elegoo printer who will test it on hardware; PrusaLink
   and Prusa Connect have no tester yet.

Reviewers, please try to break:

- §3.1: the three methods and their stated blind spots; is there a fourth that would
  catch what they miss (e.g. replaying the app's recorded write bodies on both servers)?
- §3.2: is any "present" feature only present as a schema field a handler drops? (the
  silent-drop rule) — each needs a behavioural probe in stage 2.
- §4.1: any path where the flavor is stale (server replaced behind the same URL, proxy,
  Cloudflare Access page answering 200 JSON) and the wrong table applies.
- §4.2: whether a per-flavor table beats "intersection of both tables" (a feature is on
  only if both flavors have it) as a first release — cheaper, hides more, never wrong.
- §4.3: provider values the app has never seen (`PrinterProvider.unknown`) and a Bambu printer whose
  `provider` is absent.
- Stage ordering: could stage 3 start before 2? (It can; they only meet in stage 5.)
- Anything in §5 marked "as is" that has a permission gate the app's three gates
  (`docs/providers.md`) read differently on the fork — Printbuddy changed
  `auth.py` and `settings.py`.
