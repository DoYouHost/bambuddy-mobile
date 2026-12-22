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
  sliceFilamentSettings,
  queueLabel, groupFilamentRules, projectFileStatus, maintenanceLog, ams3hUnloadAll,
  queueTodo. The table already hides these (all thresholds are 1.2.6+), so the risk
  here is a *future* Printbuddy release that gains one of them: a hidden control never
  calls its route, so no latch can observe it. With the manifest of §4.2 this gap closes
  by itself on the next read of the server's OpenAPI document.
- **Not settled by the schema read alone**: `amsHtLoad` (a 400 on a tray id, a behaviour)
  and `archiveRuns` (a value on an existing route) — each gets a flavor rule backed by
  source reading, or stays hidden. `labelStartingPosition`, `labelFields` and
  `maintenanceCountedIntervals` are predicates (`starting_position`, `dpi`, an interval
  enum). Every "taken and ignored" gate (the silent-drop kind in `docs/20-server-gates.md`)
  still needs the live round trip of §4.2, because a schema lists a field a handler may
  still ignore.

Conclusion: a version *number* cannot carry the capabilities of a fork. The layer in
§4.2 therefore does not use a table per flavor; it asks the server (§3.4 measures why
that works) and keeps a table only for the one flavor that has one (`bambuddy`).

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

### 3.4 What a version table cannot do (measured 2026-12-11)

Three experiments, run because the plan was about to add a second table and a third
server would add a third.

**A. The version consumers are not only booleans, and one of them is a safety rule.**
`rg '\.supports\(' lib` finds **2** call sites (`providers.dart:1451`,
`observed_capability.dart:215`), so the table is cheap to re-seat: 55
`ObservedCapability` constructions and 50 `capabilityGate` uses sit behind those two
lines. But two consumers read the version *number* directly:
`ServerVersion.chamberMaxTargetC` (a value) and `bedJogConventionFor`
(`core/printers/bed_jog.dart:48-58`, an enum). `bedJogConventionProvider`
(`controls_providers.dart:677-690`) returns the version's answer **before** it ever looks
at `/openapi.json`. For Printbuddy `0.2.5.7b1` the number says `baseBelow((1,2,5,6))`
⇒ `flippedOnA1`, yet its route carries no flip sentence (measured: the sentence is in
neither server's schema; the app's own check `bedJogConventionFromOpenApi` would answer
`direct`). The app would negate the Z jog on an A1 where the server does not, and the
file's own header says what a wrong sign does: it drives the nozzle into the plate.
The first plan missed this because the version table it extended is booleans only.
This is a **stage 1 blocker**, not a stage 2 refinement (§7).

**B. The server's own OpenAPI answers the same question the table answers, and more
precisely.** 41 of the 44 `ServerFeature` rows can be written as a predicate over the
document (route present; request or response field present; query parameter present
or bounded; enum value present; a sentence in a description). The predicates were run
(a throwaway script, not committed) against the OpenAPI documents of **five servers**:
Bambuddy 1.2.5, 1.2.5.7, 1.3.0, daily 1.3.3b1 and Printbuddy 0.2.5.7b1. Against the
existing table, over the four Bambuddy releases: **164 comparisons, 146 agree, 18
differ.** Every difference was traced:
- 4 comparisons (3 rows: `printLogCostEnergy`, `assignmentMove`,
  `maintenanceCountedIntervals`) are mistakes in the throwaway predicate (wrong route,
  one of two routes, enum under another name), not in the oracle;
- **14 are rows where the document says Bambuddy 1.2.5.7 serves the feature and the
  table says it does not** (`usersSlimListing`, `scheduledDryings`, `locationHaSensors`,
  `spoolSuppliers`, `crossModelVariants`, `sliceLayoutOptions`, `processOverrides`,
  `labelStartingPosition`, `printerFilesDownloadJob`, `archivePrinterMedia`,
  `spoolModelPresets`, `libraryFileExtras`, `printOutcome`, `apiKeyNotificationScope`).
  Four were checked against the running 1.2.5.7 image (`/users/slim`,
  `/scheduled-dryings`, `/location-ha-sensors/`, `/inventory/suppliers` answer 200; the
  1.2.5 image answers 404 or 422); the other ten are the document's word only.
  `chamberTemp65` is the same: the chamber `target` parameter's `maximum` is 60 on 1.2.5
  and **65 on 1.2.5.7**, the row says 1.2.6.
So the table is conservative-wrong even for the one server it was built for: "1.2.6"
rows were recorded at the release that *named* them, and 1.2.5.7 was cut from a branch
that already had them. A version number says which release; the document says what the
server serves.

**C. The cost of reading it is small.** `GET /openapi.json` needs no session (it sits
outside `/api/v1`, `endpoints.dart:openApi`, and the app already reads it for the bed
jog). Printbuddy: 1 344 687 B raw, **181 369 B gzip**; Bambuddy daily 1 335 751 B /
184 217 B. `jsonDecode` of 1.3 MB took 13.7 ms per run on the development machine
(JIT; an order of magnitude slower on a phone is still a background isolate's 150 ms,
once per server build).
Why "field in the schema" is the right oracle for the *silent drop* that forced the
version gates (`docs/20-server-gates.md`): an old server drops an unknown field exactly
because its model has no such field, so absence from the schema **is** the drop, and
presence is the model that honours it. The reverse (declared and ignored) is a server
bug that only a contract test can see, and those stay mandatory per AGENTS.md.

## 4. Architecture

You asked for the abstraction layer to be built now, and to hold for more than two
servers and for a larger drift between them. The design rule that follows from §3.4:
**ask the server first; a table is the least trusted layer and exists for one flavor only, and a new
server must cost no table at all.** Five layers, each replacing something that exists in
several copies today.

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
final class ServerFlavor {            // an open registry, not an enum
  final String id;                    // wire / persisted / reported value
  final bool Function(String repoName) matches;
  final CapabilityPolicy policy;      // §4.2: which of the table or the manifest stands third
  // bambuddy, printbuddy and `other` (the fallback entry) are registered in one file.
}
```

A third server is **one registry entry** (an id, the repo names it answers to, a
policy), not an enum member that every `switch` in the app must learn. A flavor id read
back from disk that this build does not know (a downgrade) resolves to `other`.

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

### 4.2 Capabilities — the evidence ladder and the manifest

`ObservedCapability.supported` is the one place a capability is resolved
(`observed_capability.dart:208-216`, plus `providers.dart:1451` for the synchronous
twin). Today the ladder is *refusal → observation → version table → `whenUnknown`*.
It stays, and a flavor chooses what stands in the third place:

```
1. refusal        (403, per session)                       — exists
2. observation    (404 latch; payload key: observeKey,     — exists
                   Printer.servedKeys)
3. declared       bambuddy:           today's introducedIn table (unchanged)
                  printbuddy, other:  the manifest (the server's own OpenAPI, §3.4)  — NEW
4. whenUnknown                                             — exists
```

No flavor combines the two: `bambuddy` never reads the manifest, `printbuddy` and `other`
have no table. A third rung that is a *table* for one flavor and a *document* for
another is the whole of the per-flavor difference, and it sits in one place
(`CapabilityPolicy`, below).

**CapabilitySpec — declared once per feature, independent of any server.** One
declaration per `ServerFeature` in `lib/core/api/capabilities/`, written as a predicate
over the OpenAPI document and citing the server evidence it was read from:
`route(method, path)`, `requestField(method, path, name)`,
`responseField(method, path, name)`, `queryParam`, `paramMax`, `enumValue`,
`descriptionContains`, combined with `all` / `any`. It is **typed**:
`Capability<bool>`, and value capabilities for what the table could never express —
`ValueCapability<int>` for the chamber target ceiling (the `maximum` of the `target`
parameter of `POST /printers/{id}/temperature/chamber`, 60 on 1.2.5 and 65 from 1.2.5.7).
A spec that cannot be evaluated (document missing, a predicate structurally unable to
read the schema) answers *unknown*, never *no*. A predicate that evaluates cleanly and
finds the route or field absent does answer *no*: that is the point, and §4.2's policy
table is why it can never hide something a Bambuddy user has today.

**The bed-jog sign is a safety class, not a spec.** It is the one value in the app whose
wrong answer moves the machine with no guard behind it (`bed_jog.dart:7-9`: the jog is
unguarded and a wrong sign drives the nozzle into the plate). It never goes through the
manifest's cache:
- **never persisted across restarts**: resolved fresh on every regained contact, as
  `bedJogConventionProvider` does today (`controls_providers.dart:677-690`), and fetched
  lazily when a movement sheet for an A1 opens, as today, not at startup; `1.2.6b1`
  dailies report one version string on both sides of the A1 fix (`bed_jog.dart:45-47`),
  so a cached verdict could outlive an in-place upgrade;
- **`bambuddy`**: today's rule, version first and the document only for the `1.2.6b1`
  ambiguity, unchanged;
- **`printbuddy` and `other`: only a positive declaration opens it.** The route's
  `distance` description carries it, measured on five servers: Bambuddy 1.2.5 says
  "The backend translates this into the right G-code Z sign per printer model" (the
  flipping builds, today's `_flipSentence` is a substring of it); Bambuddy 1.2.5.7,
  Printbuddy dev and the daily say "identical on every model ... so no per-model sign
  translation exists". The verdict is `direct` **only if that second sentence is
  present** and `flippedOnA1` if the first is; **absence of both is `unknown`** (no Z jog
  on an A1). The present code infers *direct* from the *absence* of the flip sentence;
  that inference holds inside the Bambuddy lineage and says nothing about a fork or an
  older Printbuddy build that reworded the route, so it is kept for `bambuddy` and
  nowhere else. This also covers a Printbuddy build from before it took upstream's fix
  (`2c7c97c1`, "send the nozzle-bed gap the API promises on every model"): it will not
  carry the positive sentence, so it stays `unknown` rather than inheriting a flavor-wide
  `direct`. Source evidence for the current build: Printbuddy `routes/printers.py`, the
  `bed_jog` handler near line 5001 ("the sign goes onto the wire unchanged").

**The chamber ceiling is a cached value spec, not safety class**: the server enforces its
own `le` on the `target` query and answers 422 above it, so a wrong ceiling in the app
is an unaccepted request, not a hotter chamber. `bambuddy` stays on the table (so 1.2.5.7
keeps 60, nothing widens); `printbuddy` / `other` take the `maximum` of the `target`
parameter and fall back to 60, today's value for an unknown version, when it is
missing. **Decided (§10 decision 6):** a hard client-side ceiling of 65 °C on whatever
the document declares, so a misconfigured schema cannot raise a heater target the app has
never seen on any measured server. Raising it is a reviewed code change, never a server's
say-so.

**ServerManifest — one read per server build.** The document is fetched once, decoded
in an isolate and **reduced to the results of the specs**, not stored: a map of
`featureId → value` (about 45 entries, safety-class values excluded), persisted with the
key `(profile, flavor id, build id, spec-set hash)` — the flavor is in the key so a fork
replaced by Bambuddy behind the same URL cannot reuse the fork's verdicts. The build id is the version plus `source_ref` where
the server sends one; it is re-read when the build id changes, when the app ships a
different spec set, and after 24 h for a server whose build id cannot change reliably (a
daily). **It does not call `observe()` and does not push into the latches**: `ObservedCapability`
has no `dispose()` and a rebuild of `apiClientProvider` recreates its 55 instances, so
subscriptions would leak, and an `observe(present:)` would pass for rung 2 and could
overwrite a real 200/404. Instead the manifest is a Riverpod provider, and a **read-only manifest handle is passed
into `ObservedCapability` at construction, next to its version service**
(`observed_capability.dart:55`), so the async `supported` getter that repositories call
directly consults it without a subscription; `capabilityGate` and `providers.dart:1451`
watch the provider so a synchronous UI rebuilds when it lands. Until it has landed a gate
answers by rungs 2 and 4, which for `printbuddy` and `other` means each latch's own
`whenUnknown` — optimistic for the `unversioned` ones, which is why the stage 1 audit
comes before a Printbuddy server is accepted (§7). Offline starts read the cache.

**CapabilityPolicy — the one per-flavor switch, and where it sits.**

| flavor | manifest | table | no manifest (blocked or disabled docs) |
|---|---|---|---|
| `bambuddy` | **not consulted at runtime** (the specs still run against the Bambuddy images in the contract suite, as the oracle) | today's `introducedIn`, unchanged | table, as today |
| `printbuddy`, `other` | **authoritative** | none | rung 4, `whenUnknown` |

`bambuddy` does not consult the manifest at all. A first draft made it "narrow only"
(it may switch a feature off, never on); the review showed that had no measured upside
(0 real cases of table-on, document-off in 164 comparisons) and four ways to take a
feature from a Bambuddy user: a predicate bug, a proxy that serves a partial document, a
stale cache after an in-place upgrade, and a verdict reused across flavors. Widening it
changes what the installed base sees (AGENTS.md "do not break what already works"), and
the 14 rows of §3.4 B are 14 separate product decisions with their own risk (a route that
exists on 1.2.5.7 may not behave as it does on 1.2.6). They are a backlog (§11), each to
be lowered in the table by a reviewed change with a contract test on the 1.2.5.7 image.
This is one policy per flavor in one place, not a flag at a call site
(`40-unification-lessons.md`, rule 3).

**The specs reach beyond the 44 rows.** `ServerFeature` lists only what Bambuddy added
late enough to need a threshold. Routes that "predate every server" are `unversioned`
latches (9 constructions: pipelines ×3, threedfp, server settings, printers, library,
AMS history) with `whenUnknown: true` as the default, and a handful of families sit in
repositories with no capability code at all. On Printbuddy the assumption "predates every
server" is false for **29 of the app's 333 routes**. A triage by grep (file-level, so it
proves nothing about the gate itself) found the families announcements,
`inventory/preset-nozzle-range` and the three label-printer routes in files with no
capability machinery. **Stage 1 includes an audit**: for each of the 9 latches and each
of the 29 absent routes, how the app reaches it and what a 404 does (hidden, or visible
and failing), and the result is a spec, an observation, or `whenUnknown: false` for the
non-Bambuddy flavors. Until the audit is done the plan does not claim that the absent
routes are hidden.

**What a third server costs.** One registry entry with policy `authoritative`. No table
row, no measurement campaign: every feature whose spec the server satisfies appears, the
rest stay hidden. A new feature costs one spec, correct for every server at once, where
the table costs one row per flavor. A flavor whose users block `/openapi.json` gets a
fallback table only when someone asks for it, measured then.

**The spec is also the test.** The same predicates run in the contract suite against
every docker server (`bambuddy:1.2.5`, `:1.2.5.7`, `:1.3.0`, `:daily`, `printbuddy:dev`):
(a) a file of *expected* verdicts per server, so a new difference between two servers
fails a run until someone has explained it (this replaces the "drift check" of the first
draft, which was a second implementation of the same question); (b) for every silent-drop
spec, the live round trip (`expectSentAsRecorded`) that proves the server honours what
its schema declares. The runtime and the oracle cannot disagree because they are one
piece of code.

**Stage 1 safety rule, independent of all of the above.** `ServerVersion` is only read
for `bambuddy`. For every other flavor `ServerVersionService.current()` returns `null`
(the raw string stays on `ServerIdentity` for display, the log and the usage counts) and
the bed-jog convention is `unknown`, so **no Z jog is offered on an A1 on a non-Bambuddy
server** until the positive declaration above has been read from that server's own
document (which needs no manifest cache: it is the lazy fetch of the movement sheet).
Fail closed, then open on evidence.

### 4.3 `PrinterTraits` — what a printer has, by provider and model

Today hardware gating is `printer_capabilities.dart` + `printers/model_registry.dart`,
keyed on `PrinterStatus.model`, plus scattered `status.ams`, `hmsErrors`, `door_open`
tests. That is correct while every printer is a Bambu and wrong for a Klipper box
whose `model` is free text.

New: `PrinterProvider { bambu, klipper, mainsail, fluidd, prusalink, prusaconnect,
elegooSdcp, octoprint }` (wire value `elegoo_sdcp`, mapped explicitly; the same open
registry as `ServerFlavor`, an unknown id keeps its raw string) parsed from `Printer.provider` (absent ⇒ bambu; **unknown value ⇒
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

Counted before proposing (`40-unification-lessons.md`, rule 1):

1. **Five readers of `/updates/version` → one `ServerIdentity`.**
2. **Two readers of the version table → one ladder** (`.supports(` appears twice outside
   `server_version.dart`; the 55 `ObservedCapability` constructions and 50
   `capabilityGate` uses do not change shape). Two raw-version readers:
   `chamberMaxTargetC` becomes a value spec of the third rung, `bedJogConventionFor` a
   separate safety-class resolver that fails closed (§4.2).
3. **The oracle and the runtime become one piece of code** (the specs), replacing the
   hand-kept pair "table row + docs row + drift script".
4. **Flavor and provider become open registries**, so a third server or a ninth printer
   provider is an entry, not a `switch` edit across the app.
5. `printer_create.dart` / `add_printer_screen.dart`: one request type with a provider
   discriminator and one field set per provider.
6. The demo backend gets a flavor switch, so the same fixtures prove both.
7. Contract tests parametrised by server instead of one file family per server.

Deliberately **not** unified: the Printbuddy-only screens stay separate features
(stage 6); the Bambu AMS widgets are not generalised into a "filament unit" widget until
a second provider with filament units (QIDI Box) is in scope; **route paths**
(§4.5, row 6) are not made flavor-aware until one is measured to differ.

### 4.5 How each kind of divergence is absorbed, and when to escalate

The design is a ladder of seams, cheapest first, each with the measurement that says
whether it is needed yet.

| # | Divergence | Seam | Measured today | Escalate when |
|---|---|---|---|---|
| 1 | a route or field exists or not | spec over the manifest | 29 of 333 app routes absent on Printbuddy | never (this is the design) |
| 2 | a bounded value (chamber ceiling) | `ValueCapability` from a parameter bound | 60 vs 65 by build | — |
| 3 | behaviour only a description states (bed-jog sign) | **safety class**: version first for `bambuddy`; for `printbuddy` and `other` only the positive sentence in that server's own route description opens it, otherwise `unknown`; never cached | 2 Bambuddy builds flip, 3 do not; Printbuddy does not (source) | a fork states it nowhere: stays `unknown` |
| 4 | a field renamed (`dryer_*` / `dry_zone_*`) | one normalising reader per model, **by key presence, not by flavor** | AMS drying zone | the same key means two things (row 5) |
| 5 | the same key, a different meaning | flavor adapter, listed in `docs/10-server-contract-traps.md` | **0** in 122 shared status keys | first one found |
| 6 | a route moved or renamed | `Endpoints` becomes flavor-aware (471 references in 66 files: expensive) | **0** renames in 800 shared operations | `contract_shape_diff` flags an operation missing on one side whose `operationId` or summary exists on the other |
| 7 | auth or WebSocket protocol differs | the `AuthService` and `WsClient` seams | none | a server needs a different login or frame |
| 8 | a server-only feature | a spec plus its own feature module | Printbuddy backlog | — |
| 9 | hardware and provider | `PrinterTraits` from the payload first, provider and model last | `tool_slots`, `supports_chamber_heater` | — |

**One guard keeps the abstraction from leaking**: `ServerFlavor`, `ServerIdentity` and
`ServerVersion` may be imported only under `lib/core/api/` (including the new
`capabilities/` package that holds the bed-jog resolver and the policy dispatch, so
`bed_jog.dart` keeps only the enum and the distance arithmetic and takes a
`BedJogConvention`), `lib/core/auth/`, the diagnostics and usage code, the demo backend
and `lib/providers.dart`, the one wiring file that already imports the version service
(`providers.dart:1451`, `controls_providers.dart` reads the resolver through a provider). Screens and repositories ask a
capability or a trait, never a flavor. A source-scanning test (the pattern of
`spacing_scale_test.dart`) refuses the import elsewhere. Without it, the first
`if (flavor == printbuddy)` in a widget turns the registry back into an enum.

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
| Panda Breath settings status | **a different design** (device state vs a `devices` list) | **adapt** the model, or hide until read: found by stage 0's shape diff |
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
  (`docs/10-release.md`) needs the same entry.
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

### Stage 0 — Reference and test rig (done 2026-12-11)

**Delivered**
- `just reference-pull [bambuddy|printbuddy]`; `docs/30-dev-environment.md` has the second
  clone and the shallow-boundary note. `tool/server-ref-diff.sh` already took `--ref`.
  The CI workflows clone no reference (only the Claude Action does, through the shared
  workflow outside this repository), so no `PRINTBUDDY_REF` was needed.
- `server_citations_test` reads a `printbuddy/` prefix (a mutation check proves a wrong
  symbol under it fails). It also caught a stale citation unrelated to Printbuddy:
  upstream renamed `ams3hSlotGridPlacement` to `rackSlotGridPlacement` (#3899), now
  followed in `controller_filament.dart`. That upstream change also staggers the AMS 3P in
  two rows on the web, which the app does only for the AMS 3H: a server-drift item, not
  done here.
- `just contract-up printbuddy`: the server, the stand-in Bambu, **a real Moonraker on a
  simulated Klipper** (`ei99070/docker-klipper-simulavr`), **OctoPrint on its virtual
  printer**, one printer of each provider seeded (`tool/ci/seed_providers.sh`), up in
  about 17 s. `just contract-test printbuddy` runs the `printbuddy_*` files; the harness
  gained `contractFlavor` / `flavorSkipReason`.
- `test/contract/printbuddy_smoke_contract_test.dart` (6 tests, one mutation-checked):
  identity, one printer per provider, every row and status decodes through the app's
  models, every printer connected, non-Bambu printers use Bambu's state vocabulary with
  no AMS or HMS, an edit never writes `auth_token` back.
- `tool/ci/seed_extras.py` (spools, folder, tag, project, notification provider,
  maintenance type and a history entry, group, user, API key, archive), the same bodies
  and the same ids on both servers; opt-in through `CONTRACT_STACK_EXTRAS=1`.
- `tool/contract_shape_diff.py` with `--self-test` and
  `tool/ci/shape_known_differences.json` (33 rules, each with a reason and named routes):
  **212 JSON routes compared, 307 differences, all explained, 0 new, 0 stale rules.** A
  new difference fails the run; so does a route both servers answer with a 5xx; the
  47 routes it cannot resolve an id for are listed by name, and a rule that matched
  nothing is reported. The first version of this tool said "176 explained, 0 new" and
  was wrong: it treated any dict with more than 40 keys as a catalogue, which collapsed
  the printer status (67 keys) and `/settings` (174) into one path and hid every field
  difference on them. An agy review found it; the fix tells a catalogue (one kind of
  value, never the root) from a record, and the self-test pins it.
- The `printbuddy` job of `contract-tests.yml` (both stacks, smoke, shape diff);
  `actionlint` is clean. It has not run on GitHub yet.

**What the stage measured, beyond the plan**
- The spike answered yes: Printbuddy connects to the Moonraker and OctoPrint rigs over
  the docker bridge.
- The app's models decode the first real non-Bambu payloads without a crash
  (`temperatures` carries nested objects the app's `Map<String, double>` tolerates; a
  Klipper's `model` is null and its `serial_number` is generated,
  `KLIPPER-172-17-0-2`). Only an idle printer was read: **a print in progress, and
  therefore `PrintMonitor`, is still unmeasured** (§11 row 4).
- The richer seed exposed what the poor one hid: **Panda Breath status is a different
  design** (`/settings/panda-breath/status`: Printbuddy answers the bridge's device
  state, Bambuddy a `devices` list; the app's `panda_breath.dart` reads Bambuddy's), the
  library listing carries Printbuddy's `source_*` fields and Bambuddy's variant fields,
  and the project listing Printbuddy's plan counters. All are in the known-differences
  file with a reason.
- `GET /printers` on Printbuddy returns `auth_token` (null for the seeded Bambu; the
  value for a provider that has one). The smoke test pins that the app never writes it
  back.

**Moved out of this stage**
- Stand-ins for PrusaLink, Prusa Connect and Elegoo SDCP: stage 4, written with the code
  that talks to them (the maintainer's Elegoo tester will cover that provider).
- WebSocket frame comparison and write replay in `contract_shape_diff.py`: stage 5. The
  stdlib has no WebSocket client and a write replay needs the app's recordings.
- The `printbuddy` smoke file against `printbuddy:v0.2.5.7b1` (the released pair of
  `dev`): the stack takes `printbuddy-v0.2.5.7b1`, not run here.

### Stage 1 — Identity, flavor registry and the fail-closed rule (done 2026-12-11)
`ServerIdentity`, `ServerFlavor` (`bambuddy | printbuddy | other`),
`ServerProfile.flavor` (migration-safe, §8), the structural acceptance predicate of
§4.1 replacing the repo-name check, copy of `notBambuddy`, About screen and drawer
showing the flavor and `display_version`. **The flavor is reported** (decision 3):
bug-report header (`session_facts.dart`) and the usage counts (`usage_server.dart`),
which today send the version *numbers* only — a Printbuddy `0.2.5.7` would otherwise be
counted as a Bambuddy that never existed, so the flavor travels with it. This changes
what leaves the phone: `docs/30-usage-stats.md` (what leaves, the server-version rule at
line 69), `docs/90-privacy-policy.md` (line 144) and the Data Safety answers are updated
**in this stage**, in every language the policy ships in, before the build can send it.
The **fail-closed rule of §4.2** lands here, before a Printbuddy server can connect:
`ServerVersion` only for `bambuddy`, `bedJogConventionFor(null)` unknown, **and the
bed-jog resolver of §4.2 lands here too** — today's provider falls through from an
`unknown` version to `bedJogConventionFromOpenApi`, which answers `direct` for any
document without the flip sentence, so leaving that path alone would hand a fork or an
older Printbuddy a `direct` it never earned. The resolver moves into
`lib/core/api/capabilities/` in this stage (so `bed_jog.dart` drops its
`server_version.dart` import and the import guard of §4.5 can pass), and for a
non-Bambuddy flavor reads only the positive sentence. Tests: a document with the positive
sentence → `direct`; with the flip sentence → `flippedOnA1`; with neither → `unknown`
(no Z jog); a Printbuddy `0.2.5.7b1` version number alone never produces `flippedOnA1`;
mutation check: restore the fall-through and watch the "neither sentence" test fail. The flavor registry and the import
guard of §4.5 land here too. So does the **audit** of §4.2: the 9 `unversioned` latches and the 29 routes Printbuddy
lacks, how each is reached, what a 404 does, and the spec, observation or
`whenUnknown: false` that results. It is **done before acceptance of a Printbuddy server
is enabled**, because on a non-Bambuddy flavor a latch whose default is `true` shows its
control before anything has been observed. The watch keeps receiving the display version string
(`WearRpcAction.getServerVersion`), `wearRpcVersion` stays 2, and a test decodes the
reply with the previous watch decoder.
**Exit**: a Printbuddy server connects, logs in (password, 2FA, API key), and every
screen that needs no capability works; capability-gated features stay at their
conservative defaults until stage 2.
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

**Stage 1 result (2026-12-11).**

Landed: `lib/core/api/capabilities/` (`ServerFlavor` registry, `ServerIdentity`,
`bed_jog_resolver.dart`); `ServerProfile.flavor` with an *effective* flavor in its
equality; `ServerVersionService` returning the identity (`cached` / `cachedRaw`
kept), announcing a flavor once per change to `ServerProfileNotifier.observeFlavor`;
structural acceptance in `AuthService` (`version` + `repo` strings on
`/updates/version`, `auth_enabled` bool on `/auth/status`), the probe result carrying
the observed flavor into the saved profile; `apiClientProvider` keyed on
`(baseUrl, authMode, effectiveFlavor)`; `errNotBambuddy` reworded in all eight
languages; the import guard test. Tests: new and rewritten, and seven mutations
(identity trusting every number, absence read as `direct` off-Bambuddy, the client
watching the whole profile, `save` forgetting a known flavor, acceptance back to the
repo name, a 404 on the version route observing nothing, `auth_enabled` not required)
each turn a named test red. An eighth (`observeFlavor` writing state on `null` →
`bambuddy`) stayed green, because equality already absorbs it; the branch was removed
instead of being kept as an untested guard.

Deviations from the text above, each for a reason found while building:
- **Usage counts carry the flavor through a release of the shared package.** The ledger
  (`app_usage`) refused anything after `server:` that was not dotted numbers, so
  `app-shared` v0.16.3 adds an optional family (`server:printbuddy:0.2.5.7`, one
  lowercase token of 3 to 16 letters; a Bambuddy keeps `server:1.3.3`). The app counts
  the numbers of `ServerIdentity.numbers` — display and counting only, never a capability
  input — under the registry id (`printbuddy`, `other`). `docs/30-usage-stats.md`,
  `docs/90-privacy-policy.md` and `site/privacy.html` say so. **Still open**: the Play Data
  Safety answers (the data category is unchanged, but the answer text is the maintainer's
  to confirm). The bug-report header carries it too:
  `Printbuddy 0.2.5.7b1 (6df5941)`, from the same label the drawer and About screen show.
- **`bedJogConventionProvider` lives in `lib/providers.dart`**, not
  `controls_providers.dart`: it needs the flavor, and the import guard keeps flavors out
  of feature files. The controller and the card read it through `providers.dart`.
- **Riverpod 3.4 compares state with `==`**, not `identical` (the comment on
  `ServerProfile.props` says the opposite and predates it). A stored `null` becoming
  `bambuddy` is equal to what it replaces and notifies nobody; the key of
  `apiClientProvider` makes the same guarantee for a label change.
- **Profile writes are serialized.** `save`, `clear` and `observeFlavor` run on one
  `SerialQueue`, and a flavor report carries the address it was heard at: a report in
  flight when the user logged out, or moved to another server, would otherwise write the
  old profile back (found by the stage 1 review, reproduced with a held write, red with
  either guard removed).
- **A failed identity read does not fall back to the stored flavor** for the bed-jog
  resolver (the first draft did, with `bambuddy` for an unobserved profile): it is read as
  an unmeasured server, positive sentence only.
- **Test fixtures that said `repo: x/y`** meant "a Bambuddy" and now read as `other`
  (an untrusted number). They say `maziggy/bambuddy`; `stubServerVersion` defaults to it.

**The audit (read from source, not exercised through the UI).** Printbuddy answers 404 on
29 of the app's 333 routes. For each, how the app reaches it and what happens on a server
that does not read as a Bambuddy (`ServerVersion` is `null`, `whenUnknown` applies):

| Family | Gate | On a non-Bambuddy flavor |
|---|---|---|
| queue `duplicate`, `todo` | `ObservedCapability` with a version row | hidden (`whenUnknown: false`) |
| maintenance log (5 routes) | row `maintenanceLog` | hidden |
| WLED (3 routes) | row `wled` + payload key `wled_config` | hidden |
| AMS `unload-all` | row `ams3hUnloadAll` | hidden |
| 3D Filament Profiles (7 routes) | `unversioned(whenUnknown: false)` + probe, 404 as absent | probed, then hidden |
| announcements (2) | `guardAbsent` → an empty feed | no entry shown |
| `camera/access` | asked only of `camera:view_own` accounts; 404 reads as refused | falls to "not your print" |
| `inventory/preset-nozzle-range` | 404 swallowed in the sheet | no range prefilled |
| `printers/inventory-filaments` | server setting `filament_override_inventory` | off unless the setting is there |
| server label printer (3 routes) | settings keys (`ServerLabelPrinterSettings.fromSettings`), `configured` | no tile, no destination |
| `refill-plates`, `queue/{}/start-now`, `panda-breath` | payload-driven (`platesLeft`, the preheat stage, the status object) | no control unless the payload carries it |

The nine `unversioned` latches: six sit on routes Printbuddy serves (server settings,
library tags, slicer pipelines ×3, AMS history, printers review gate with `whenUnknown:
false`); the 3DFP one is the family above. `heater_history` has `whenUnknown: true` on a
route Printbuddy serves. **Result: nothing needed to change in a latch**; no known control
is visible and failing. Still open, and not provable without a Printbuddy with real
data: the payload-driven rows depend on Printbuddy never sending the fields it lacks, which
the stage 0 diff shows for the seeded printers only, and Panda Breath's status is a
different design (stage 4).

**Not yet measured**: the `/auth/status` `auth_enabled` tightening against the oldest
image the contract suite still runs (`bambuddy:1.2.5`), and the three new Printbuddy
smoke tests (acceptance, no `ServerVersion`, the bed-jog sentence) — both are in the CI
contract job.

### Stage 2 — Manifest and specs (done 2026-12-11)
`CapabilitySpec` for the 44 rows (41 are predicates; `amsHtLoad` and `archiveRuns` are
flavor rules backed by source reading) and for what the stage 1 audit found,
`ServerManifest` (fetch, isolate, reduce, persist, key with the flavor, TTL, a Riverpod
provider the gates watch — no push into the latches), the rung in
`ObservedCapability.supported` and `providers.dart:1451`, `CapabilityPolicy` per flavor,
the chamber ceiling as a value spec for the non-Bambuddy flavors and the safety-class
rules of §4.2 for the bed jog. The expected-verdicts file
for the five docker servers, the shared oracle test, and the live round trip for every
silent-drop spec on every server. `docs/20-server-gates.md` gets the ladder section. The document is fetched **through the
app's own authenticated client** (private CA, mutual TLS, Cloudflare Access cookies), as
`fetchOpenApi` already is, never a bare client; a test with an edge-cookie server.
**Exit**: on a Printbuddy server every feature §3.2 lists as present shows up and the
absent ones stay hidden; on every Bambuddy image **every answer is bit-for-bit today's**
(a test over the five servers, with the manifest present, absent and partial); the 14
rows of §3.4 B are written up as a backlog with their 1.2.5.7 evidence, not enabled.
Tests also cover: manifest unreachable, document disabled (404), a proxy serving a partial
document, a spec that cannot read a reshaped schema (answers unknown), cache hit offline,
cache invalidated by a build id change, a new spec-set hash and a flavor change, a gate
that rebuilds when the manifest lands without any latch listener, a bed-jog verdict never
read from disk after an in-place upgrade (same version string, other behaviour), and
mutation checks that make `bambuddy` consult the manifest and watch the
"bit-for-bit" test fail. Bed jog: Printbuddy dev (positive sentence) → `direct`; a
Printbuddy or fork document with neither sentence → `unknown`; the flip sentence →
`flippedOnA1`; the verdict is read again after an in-place upgrade that keeps the version
string; mutation check: treat "no flip sentence" as `direct` outside `bambuddy` and watch
the fork case fail.

**Stage 2 result (2026-12-11).**

Landed (`lib/core/api/capabilities/`): `capability_spec.dart` (the predicates and a
three-valued evaluator over the document: `route`, `requestField`, `responseField`,
`queryParam`, `enumValue` — a pydantic `pattern=` alternation counts as an enum —
`descriptionContains`, `all` / `any`, `ParamMaxSpec`); `capability_specs.dart` (43 of the 44
rows as predicates, `chamberTemp65` as the value spec below); `server_manifest.dart` (the
reduced answers, the chamber bound capped at 65, the spec-set hash);
`server_manifest_repository.dart` (fetch through the app's own client, isolate, cache key
`(address, flavor, build id, spec-set hash)`, 24 h); `CapabilityPolicy` on `ServerFlavor`;
`ServerVersionService.declares` (the declared rung, per flavor) used by
`ObservedCapability.supported`; `serverManifestProvider` and the manifest branch of the
synchronous twin and of `chamberMaxTargetProvider` in `providers.dart`; the manifest cache
in `SettingsRepository` (dropped with the rest of a server's state); the contract oracle
(`test/contract/capability_oracle.dart`, `expected_capabilities.json`) on both stacks.

**What the five documents say** (the specs run against Bambuddy 1.2.5, 1.2.5.7, 1.3.0,
daily and Printbuddy 0.2.5.7b1): the specs answer yes or no on **all 43** rows on every
document, none unknown. Against the table over the four Bambuddy documents there is **no
row where the table says yes and the document says no** (the table never offers what the
server cannot take) and **16 where the document says yes and the table says no** — the
backlog below, none enabled. Printbuddy declares 32 of the 43 rows: everything §3.2 lists as
present, plus `printLogCostEnergy` (its `sort_by` / `sort_dir` exist, which the first
heuristic missed), `amsHtLoad` and `archiveRuns`; the 11 it lacks are `wled`,
`ams3hUnloadAll`, `queueDuplicate`, `clearsPlate`, `projectFileStatus`, `queueLabel`,
`groupFilamentRules`, `sliceNozzles`, `queueTodo`, `maintenanceLog` and
`maintenanceCountedIntervals`. The chamber bound is 60 on Bambuddy 1.2.5 and 65 on every
later document, Printbuddy included.

**The backlog (§3.4 B), measured by the specs**: rows where a Bambuddy's own document says
it serves what the table keeps behind a later release. Bambuddy **1.2.5.7** (15):
`crossModelVariants`, `sliceLayoutOptions`, `processOverrides`, `usersSlimListing`,
`printLogCostEnergy`, `labelStartingPosition`, `printerFilesDownloadJob`,
`scheduledDryings`, `archivePrinterMedia`, `locationHaSensors`, `spoolModelPresets`,
`libraryFileExtras`, `printOutcome`, `apiKeyNotificationScope`, `spoolSuppliers`; and
`chamberTemp65` (a value: 65 against the table's 60). Bambuddy **1.3.0** (1): `assignmentMove`
(the table says 1.3.1). Four of the 1.2.5.7 rows were checked earlier against the running
image (`/users/slim`, `/scheduled-dryings`, `/location-ha-sensors/`, `/inventory/suppliers`);
the rest are the document's word, which says what a model declares and not what a handler
does. Each is lowered in the table by a reviewed change with a contract test on the 1.2.5.7
image — not here.

Deviations, each for a reason found while building:
- **`amsHtLoad` and `archiveRuns` are predicates**, not flavor rules: the first reads the
  sentence on the `tray_id` parameter that both servers that load an AMS-HT carry, the
  second the `notes` and `run_id` fields, and both agree with the table on all four
  Bambuddy documents. The live round trip that proves a handler honours them is the
  contract test's job, and there is none for Printbuddy yet (below).
- **The cache is believed for 24 h for every server**, not only for one whose build id
  "cannot change reliably": a daily keeps its version string, and a release that is
  replaced in place keeps both. A 180 KB gzip read a day is the price.
- **A cache of another build is never served**, even offline: its answers are another
  server's. Offline with the same build it is, whatever its age.
- **The live round trip for every silent-drop spec on every server is not done.** The
  oracle proves the document says what the app believes; the existing Bambuddy contract
  files round-trip the writes of most silent-drop rows (`expectSentAsRecorded`), and none
  of those has been run against Printbuddy. That is stage 5's parity sweep, per row.
- **The async path does not go through the provider.** `ServerVersionService.declares`
  reads the manifest through the repository, once per service (an answer kept, no answer
  asked again after 5 minutes). A first draft read `serverManifestProvider.future`, and
  the review found that a provider that is read and not watched is ended by a rebuild
  without ever answering: a capability awaiting it would have waited for good.
- **Found by the stage 2 review** (agy neon high, six findings, all measured before
  fixing): an empty-routes document replaced a good cache for 24 h (a document that
  answers nothing is now no manifest); two entries for one route (with and without the
  slash) kept the first, which may be the bare redirect (the one that says more wins);
  `EnumValueSpec`, a `requestBody` that is a `$ref`, and nesting past the followed depth
  read as *no* where they cannot be read (now unknown); a read in flight could write the
  cache of the server the user had left (writes are dropped once the client is gone,
  concurrent reads of one key fold into one, and the provider reads the profile again
  after its await); and one test that compared a thing with itself.
- **The watch** keeps its own `ServerVersionService` with no manifest handle: on a
  non-Bambuddy server its gates answer `whenUnknown`. A Bambuddy is untouched.

### Stage 3 — Provider model and tolerant parsing (done 2026-12-11)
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

**Stage 3 result (2026-12-11).**

Landed: `PrinterProvider` (open registry, `core/models/printer_provider.dart`: absent is a
Bambu, an unknown id keeps its spelling); `Printer.provider`, `apiUrl`, `powerWatts`,
`customImageFilename`; `PrinterStatus.toolSlots` (`ToolSlot`), `position`
(`ToolheadPosition`), `zOffset`, `connectionDetails`, `chamberHeaterSupported`,
`chamberLightSupported`, `chamberTempMax` (new fields only, merge and offline rules
included; no rewrite), `AmsUnit.name`; `PrinterTraits` / `traitsOf`
(`core/printers/printer_traits.dart`); the dashboard card (standard and dense) reading
them for the chamber light, the door, the chamber heater, the Bambu model rules and the
unit name; the demo's three machines; real fixtures; a source guard for the provider's
secrets and a redaction rule for `provider_options`.

**What the captured payloads showed** (live `printbuddy:dev`, a Bambu, a Klipper and an
OctoPrint): the models already parsed all three without a crash — the gap was not parsing
but *claims*. A Klipper or OctoPrint card said "chamber light" (a control that has no
backing: the Klipper says `chamber_light_supported: false`, the OctoPrint says nothing) and
"door closed" (a constant `false`). Both are gone; a Bambu behind a Printbuddy keeps both.
The HMS block and an empty AMS block were already absent, because the card draws them from
the lists, which are empty. The traps are in `docs/10-server-contract-traps.md`.

Deviations, each for a reason found while building:
- **`provider_options` and `auth_token` are not modelled yet** (the plan listed both).
  `auth_token` is the provider's API key and is never modelled; `provider_options` is
  *not* a secret (it is returned to every viewer and round-trips on `PATCH`, §7 stage 4), so
  it is modelled with the editor that needs it, not here, where nothing reads it. The log
  blanks both by name; `printer_secret_guard_test` keeps every reader of the key out of
  `lib/`. An earlier draft of this note called both secrets; the stage 3 review caught the
  contradiction with stage 4's text.
- **Only the traits a screen reads today exist.** The plan lists `cameraKind`,
  `filesStorage`, `canCalibrate`, `canDry`, `canJog` and `canSendGcode` as well; each of
  those mirrors a server route's preconditions branch by branch and belongs to stage 4, where
  the route table is built. The movement sheet, the controller screens and the queue's
  model-keyed rules still read `model` strings; they migrate with their features.
- **A Snapmaker U1 fixture is constructed**, from the `filament_feed` branch of
  `moonraker.py`, on top of the captured Klipper status. There is no U1 to capture; the
  README of the fixtures says so. A print in progress on a non-Bambu printer is not
  captured either (stage 4 starts one on the stand-ins).
- **The demo holds a Klipper, an OctoPrint and a U1** (ids 9–11) in Workshop and none
  of the Bambu-only keys; they never print, so the demo's print cycle, queue and statistics
  are untouched. The demo's server is still a Bambuddy (a flavor switch for it is stage 7).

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

**Stage 4 is cut into four slices** (decided 2026-12-11, after measuring the routes on the
stack): 4a the add and edit form and the scans; 4b the controls and the traits that gate them;
4c files and the camera; 4d a print in progress on the stand-ins, the demo's last gaps and this
document. Each slice carries its own demo routes and tests.

**Stage 4a result (2026-12-11).**

Landed: `ServerFeature.printerProviders` (§ `20-server-gates.md`; observed from the listing, declared
by the create body's schema, `(999,0,0,0)` in the table); the type picker in the add form for a
server that has it; `core/printers/provider_form.dart` (what each provider asks for, read off the
server's own create path, and which scan finds it); `Printer.providerOptions`/`apiAddress`,
`PrinterCreate`/`PrinterUpdate` with `provider`, `api_url`, `auth_token` (write-only),
`provider_options` and `power_watts`; the OctoPrint refusals named in the form; Klipper and OctoPrint
subnet scans (`DiscoveryKind`); the demo's `POST /printers/` and `/discovery/*`.

What measuring changed:
- **Every edit of a Klipper asked "save anyway".** The pre-save check is a Bambu probe and always
  fails on the MQTT port for anything else. Fixed on its own (the first change of the stage): no
  check, no diagnostic button for a non-Bambu.
- **`PATCH` must not send what the user did not change**: `api_url` beside a new `ip_address`
  stops the server moving the URL with it; an OctoPrint's `ip_address` would undo the host the
  server derives from the URL. Each is a test that fails with the guard removed.
- **A Moonraker without authentication still refuses a token** (401), so the token is optional and
  the contract test replays the recorded Klipper create without the token the widget test typed.
- **`GET /printers/` hands the key back to an updater**, which is why the guard
  (`printer_secret_guard_test`) now allows exactly the write side (request bodies, the form, the
  provider table) and asserts the request shapes have no parser.
- The controls were measured on the stack while planning 4b (table in `10-server-contract-traps.md`):
  `print-speed` and `print/objects` are bare 500s on both firmwares, and jogging an un-homed Klipper
  axis is a bare 500.

Not done in 4a, by decision: PrusaLink, Prusa Connect and Elegoo have no stand-in, so their
forms are written from the server's source and the widget tests only; their create cannot be
replayed. A PrusaLink user name other than `maker` is untested against a real PrusaLink (the
server's own connection test ignores it, see the traps).

**Stage 4b result (2026-12-11).**

Landed: the controls of the cards (standard and dense) and the single-printer controller read what the
provider's route can do (`PrinterTraits.canSetSpeed`, `canSkipObjects`, `canSendGcode`,
`canSetNozzleTemp`, `canSetBedTemp`, `canSetFan`/`canSetFanOf`) and no longer the printer's free-text
model: the speed tile and the skip-objects button are Bambu-only (a bare 500 anywhere else), the
movement tile and the controller's Move tab need G-code (not an Elegoo, whose tab says so), the
temperature tiles and the fan cells are readings where the provider has no setter, and the chamber
light and heater, the airduct switch and the dual-nozzle layout are looked up by `traits.bambuModel`
only. The controller used to offer a Klipper a speed select, a light switch and a skip-objects row; it
no longer does.

Decided with measurements:
- **The Z jog of a machine that is not a Bambu is G-code's own, labelled `Z+` and `Z−`** (the
  maintainer's decision, 2026-12-11). The route sends `G1 Z` unchanged and `Z+` opens the
  nozzle-to-bed gap on every machine, so the sign is `+step` / `−step` with nothing looked up. The
  arrows are not called up and down because that is what the plate or the toolhead does, which is the
  machine's kinematics and which nothing a Printbuddy row says. The jog is unguarded (a Marlin printer
  moves before it is homed; a Klipper one answers a bare 500 when the axis is not homed), as a Bambu's
  is.
- **Only the part fan is offered on a provider that is not a Bambu**: it is the one measured to take
  a name (`aux2` is a 400 there). The other fans are readings.
- Printing a print on the stand-ins, the print-start flow and the files stay in 4c/4d, so the queue's
  and the print dialog's model-keyed rules (`isGcodeCompatible`, snippets) still read `model`.

**Stage 4c result (2026-12-11).**

Landed: the camera and the printer's storage read what the provider has. `Printer.hasExternalCamera`
(the fact only, never the URL) and `PrinterTraits.hasCamera` follow the web's rule: a Bambu, a
connected Elegoo, or any machine with a camera set up; the cards, the wall tile and the controller
(overview and Move tab) all ask the traits, and a closed camera says "No camera is set up for this
printer". `canBrowseFiles` / `canDownloadFiles` / `canDeleteFiles` hide the files button of a Prusa
Connect and the download and delete of what a provider's client cannot do — notably **delete on a
Klipper, which is a bare 500 in Printbuddy** (wrong Moonraker route). An OctoPrint's `mtime` (epoch
seconds) is read. The demo lists G-code (not Bambu folders) for its three machines and gives the Voron
a camera. Contract tests: `printbuddy_camera_contract_test.dart`, `printbuddy_files_contract_test.dart`;
measurements in `10-server-contract-traps.md`.

Then the files themselves (the maintainer picked layout A of the mock-up): **Upload** in the file
manager's app bar and **Print** in its selection bar, both only on a server that has `files/upload`
and `files/start` (`ServerFeature.printerFileUpload`, observed from the listing) and for a provider
whose client can (`canUploadFiles`, `canStartFromStorage`); a name that exists asks what to do; the
bar's buttons sit right-aligned under the count, stacking against one edge at large text. The demo
takes an upload (its own `DemoUploadAdapter`, since the shared adapter drops a form's URL) and answers
a start, but **its machines still never print**: that is 4d.

**Stage 4d result (2026-12-11).**

Landed: a print in progress was captured on both stand-ins (`status_*_printing.json`, measured in
`10-server-contract-traps.md`) and every card reads it: a Klipper and an OctoPrint report no layers
(`0/0`) and no time left, so `PrinterStatus.reportsLayers` (the web's `total_layers > 0`) decides the
layer figure on the cards, the wall tile, the controller's saver, the watch and the home widget;
pause and stop are on a printing card (tested on the captured payloads, both layouts); pause, resume
and stop were driven on the stand-ins (`printbuddy_print_contract_test.dart`). The demo's Voron and
Ender print when the setting asks for more machines (they come last in the order, so the default two
stay the X1 and the H2D) and report a print as the stand-ins do. Not done: the queue and the print
dialog's model-keyed rules (`isGcodeCompatible`, snippets) and the archive rows of a non-Bambu print
(stage 5); the demo's non-Bambu machines still do not react to pause and stop; Prusa and Elegoo have no
stand-in, so their prints are source-derived only.

**Exit of stage 4** (against the Klipper and OctoPrint rigs a user can add a printer, watch a print,
pause, resume, stop, jog, set temperatures and open the camera and the files): met for the rigs, by
contract tests for each step and by widget tests on the captured payloads.

### Stage 5 — Parity sweep (~3 days)
Walk §5 top to bottom on Printbuddy: queue, archives, library, inventory, projects,
maintenance, stats, settings hub, users/groups/keys, notifications monitor, virtual
printers (read-only list), Wear and widgets. One contract file per touched surface,
parametrised by server. Hidden-feature copy checked (nothing says "update the server"
where the cause is the flavor — a Printbuddy user cannot upgrade to a Bambuddy version).

**Known from 4d, decided 2026-12-11: status consumers get what the machine says about itself, here.**
The two captured prints are **dwell-only G-code with no slicer metadata**. A Moonraker fills `layer_num`,
`total_layers` and `remaining_time` when the file has them (`printer_providers/moonraker.py`); an OctoPrint
fills only `remaining_time` and **never layers** (`octoprint.py` leaves both at `0`). So for a Moonraker a
layerless frame is a fact about the *job*, for an OctoPrint about the provider, and three readers still
take it for a Bambu's (measured on the captured `status_*_printing.json`):
- `etaRank` reads `remaining_time: 0` with a progress as "finishing right now" (`0`), so such a job leads
  "Next available", the ongoing notification says "ETA soon" and the watch polls every 30 s; the dashboard's
  `_nextSuffix` prints `0min` for the same zero;
- `jobUnderway` needs `layer_num >= 1`, so a job that reports no layers never passes it and the
  25/50/75/90 % milestone alerts never fire (the finished and failed alerts do);
- anything else that asks a status "is this a prep phase?" by its layer.
The rule to build must read what the job reports (`totalLayers > 0`, a stage, an estimate seen) rather
than assume a provider never reports them; the provider is the cheaper half of it where a caller already
holds the printer (the dashboard, the watch's fleet, the monitor's task handler). A threshold on
progress was considered and left out, since it would move a Bambu's ordering too.

**Superseded 2026-12-19 (issue 89), the `etaRank` bullet only:** neither a provider nor a threshold is needed. The web
treats `remaining_time: 0` as no estimate for every job, and so does `minutesLeft` now, layers
or not; the Elegoo SDCP provider's zero (it never fills the field) falls under the same rule.

**Stage 5 result (2026-12-11, first slice: the contract sweep).**

Method: the whole Bambuddy contract suite (84 files besides the seven `printbuddy_*` ones, one of them `save_of_test`, which needs no server), each file alone
against a fresh `printbuddy:dev` stack, in name order — the proof of §6 rather than another reading of
the OpenAPI diff. First run: **27 files red**, which sorted into three causes and none of them was a
screen:
- **The harness assumed a Bambuddy** (10 files): `contractServerVersion()` is null for a fork (its number
  is not a Bambuddy number, by design of stage 1), so every `.supports(...)` crashed. Now
  `contractServes(feature)` asks the way the app does: the version table for a Bambuddy, the server's own
  OpenAPI document for any other flavor; `contractBaseBelow` / `contractAtLeast` treat a fork as new.
- **"The printer" was a Klipper** (about 20 files): the stack lists the stand-ins by name, ahead of the
  seeded Bambu, and files took the first row. `isSeededRow` / `seededPrinterOf` pick the Bambu.
- **Real differences** (measured, now written into the tests that meet them):
  - the queue has **no model gate**: a library file sliced for another model is accepted for a printer
    (Bambuddy 1.3.3 refuses with 400). The test asks the server instead of the version; the app judges the
    pairing on the phone (`isGcodeCompatible`), which is the only guard a Printbuddy user has;
  - **H3C support is partial**: the drying zone is `dry_zone_slots` (and no zone humidity or
    temperature), which the app now reads (`AmsUnit.dryerSlots`, an adapter in the model); an assignment row
    names no printer model; the nine hotends reach `nozzle_rack` but **without `addr_id`**
    (`NozzleRackSlot`), so the rack card shows eight docked and places none as mounted (the one on the
    carriage has no home position; it could be inferred as the free one of nine, which is not done); and an
    AMS 3H unload ignored the slot asked for until 0.2.5.7b3, which fixed it;
  - `GET /updates/version` of a fork is a label, not a Bambuddy number (`server_contract_test` now asks
    for a parsed version only of a flavor that trusts its numbering).

Second run, fresh stack, all 91 files (the 84 and the seven `printbuddy_*`): **all green**. Some tests skip:
where the fork lacks the route (the file asks `contractServes`, or probes the route or the payload itself),
or where the stack lacks a sidecar (the slicer, the delayed-commit server, the label printer, Manyfold, the
3DFP stand-in). The simulated Klipper can drop into `shutdown` under the load of the controls file (a
restart cures it, `30-dev-environment.md`), so the CI job runs that one file last.

Also landed: a CI job, `printbuddy-suite` in `contract-tests.yml`, that runs every contract file on the fork
(`just contract-test printbuddy` no longer narrows to `printbuddy_*`); and the four messages that told a
user to "Update bambuddy" (archive filament weight, mass edit, offline plate release, print outcome) now say
"Update the server", which is true of a fork too (§5, "nothing says update where the cause is the flavor").

Not applicable, checked: the app has **no virtual-printers screen and no notification-providers screen**,
on either server, so those two rows of §5 ask nothing of it.

Stage 5 closed: the watch and home-widget test of a Klipper (`wear_provider_printing_test.dart`,
2026-12-12) and the status-consumer rules above (2026-12-16, `20-notification-rules.md`, "A printer that is not a Bambu").

Measured again on 2026-12-16 against 0.2.5.7b3 (`a3e3b4b8`, the image and the reference at the same
commit): every contract file green once the unload fix was taken into its test, and two new fields in the
shape diff, both explained (`gate_failed_models` of Bambuddy 1.4.1b1, `external_url_from_env` here). The
release added the P3C with its AMS 3P, which the app already models.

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
stage only audits that every feature shows in the demo; `docs/20-server-gates.md`,
`docs/10-server-contract-traps.md` (Printbuddy traps found above), `docs/20-providers.md` if a
provider changes a permission gate, `docs/30-screens.md`; l10n through `just l10n-add` and
`just l10n-check`/`l10n-glue` in all nine locales; `docs/10-play-compliance.md` row if
anything user-visible about the store listing changes; release note. (The privacy
policy and `docs/30-usage-stats.md` are already done in stage 1.)

**Stage 7 — what changed for the Play Data Safety form (listed once, as the maintainer asked; the form
itself is not touched).** Compared with the last published release, the only thing that leaves the phone
differently is **the server family in the usage counts and the bug-report header**: `server:printbuddy:<version>`
beside `server:bambuddy:<version>` (`usage_server.dart`, `session_facts.dart`; `docs/30-usage-stats.md`,
`docs/90-privacy-policy.md` and `site/privacy.html` already say so). No new data type, no new recipient, no new
permission and no new SDK: the answers for "app activity" and "app info and performance" keep their
categories, and a free-text field in them should say the server family travels with the version.
Everything else of stages 3 to 5 is traffic to the user's own server.

**Stage 7 — the demo (2026-12-12).** The audit: every feature the stages added shows in the demo — the
provider picker and the scans of the add form (`ServerFeature.printerProviders`, observed from the rows), a
Klipper, an OctoPrint and a Snapmaker U1 in the fleet, their cards, files, upload and Print
(`ServerFeature.printerFileUpload`, observed from the listing key), the Voron's camera, and a printing Voron
and Ender when the demo is asked for more machines. What it did not show was a server that is a Printbuddy.
Now **"Try the demo" asks which server the demo should play** (the maintainer's choice: a question on the
sign-in screen, not a setting): Bambuddy fills `demo`, as the store review has always typed it; Printbuddy
fills `demo-printbuddy`. The demo then answers as a Printbuddy (identity, an OpenAPI document that says what
the measured one says, printer rows without a Bambuddy's keys), so the features a fork lacks are hidden in it
by the same gates. Mock-up not made: the question is an `AlertDialog` with two choices and a cancel, tested
at text 1.0, 1.5 and 2.0 and in the a11y suite. The watch's demo is still the Bambuddy.

**Stage 7 — store listing and README.** The README has a Printbuddy paragraph, and the full description of
every language in `docs/90-play-store-listing.md` says the app also works with Printbuddy; the short
description and the title are unchanged. Nothing was sent to Play (`docs/10-play-compliance.md`).

## 8. Stop-and-ask points (AGENTS.md) this plan touches

| Rule | Where | Plan |
|---|---|---|
| Stored state of an earlier version | `ServerProfile.flavor` | new key optional, absent ⇒ bambuddy; test reads a 1.0.0 profile; no key removed |
| Public contract older servers send | `ServerVersion`, `introducedIn` | Bambuddy table unchanged and the manifest not consulted for it; flavor default bambuddy |
| Widening what is accepted from the server | the manifest is **authoritative** for `printbuddy` and `other`: the server's own OpenAPI decides which controls the app offers | **decided: yes** (§10 decision 5). Mitigated: the document is read from the address the user typed, it only enables calls the user's own server serves, a doubtful spec answers *unknown*, never *yes*, and the one value that moves the machine (the bed jog) opens only on a positive sentence in that document, never on an absence |
| Safety | bed-jog sign by version number on a non-Bambuddy server | closed in stage 1 (fail closed), not left to stage 2 |
| Widening what is accepted from the server | acceptance by structure instead of an allow-list of repo names (§4.1 A) accepts any server that serves the contract | **decided: yes** — structural predicate of §4.1 A (version object with non-empty string `version` and `repo`; `auth_enabled` bool) |
| Credentials | printer `auth_token`; userinfo inside `api_url` and the unmasked external camera URLs | `auth_token` write-only, never modelled, logged or serialised; userinfo redacted from logs and titles; diagnostics redaction test for both. `provider_options` is non-secret configuration (returned to viewers) and round-trips |
| What leaves the phone | usage stats and the bug-report header carry the flavor | **decided: yes, both**; policy text, `docs/30-usage-stats.md` and Data Safety updated in stage 1 |
| Permissions / manifest / FGS | none | none planned |
| Do not rewrite a working solution | `printer_capabilities.dart`, model registry | absorbed behind `PrinterTraits`, not deleted |

## 9. Risks

1. **A rolling fork.** Printbuddy releases every few days. With no table to go stale,
   the exposure is the specs, not the data: a server that renames a schema hides a
   feature (fail closed) until the next daily oracle run in the contract suite shows
   the expected-verdicts file no longer matches. A weekly dispatch like `server-drift`
   (Dagu entry, `docs/10-release.md`) runs it. Cost: a second maintenance stream.
   **New risks the manifest adds** (named, because the first draft had none): the
   document disabled or blocked by a proxy (the fallback rungs apply); 181 KB per server
   build on mobile data; a spec that matches a route which exists but misbehaves (the
   live round trip is the answer, per silent-drop spec per server); the cache outliving
   an in-place upgrade (the build id changes; the 24 h TTL covers a daily).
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

5. **The manifest is authoritative for `printbuddy` and `other`** (§4.2, §8): the
   server's own OpenAPI decides which controls appear. It is the design that lets a third
   server or a larger drift cost nothing in the app; the price is that a server that
   lies in its schema gets a control the server then refuses (the refusal latch still
   closes it). Decided.

6. **A hard 65 °C ceiling on a chamber target derived from a non-Bambuddy server's
   schema** (§4.2). Decided: applied.

Reviewers, please try to break:

- §3.1: the three methods and their stated blind spots; is there a fourth that would
  catch what they miss (e.g. replaying the app's recorded write bodies on both servers)?
- §3.2: is any "present" feature only present as a schema field a handler drops? (the
  silent-drop rule) — each needs the live round trip of §4.2 on every server.
- §4.1: any path where the flavor is stale (server replaced behind the same URL, proxy,
  Cloudflare Access page answering 200 JSON) and the wrong table applies.
- §3.4 B: the experiment is a throwaway script with 3 predicate mistakes of its own;
  is "146 of 164 agree" evidence for the oracle or only for my predicates? (Every
  disagreement was traced, but only four of the fourteen table-conservative rows were
  confirmed live.)
- §4.2: can a spec be satisfied by a route that exists and behaves differently on a fork
  (a declared-and-ignored field)? Which silent-drop spec is most likely to be one?
- §4.2: `bambuddy` never consults the manifest, so the 14 rows stay conservative for
  good unless someone lowers them. What keeps that backlog alive?
- §4.2 safety class: is there another value in the app that turns a version number or a
  schema into a physical or destructive action (heat, motion, a delete)?
- §4.5: is there a divergence kind missing from the table, one that none of the nine
  seams absorbs?
- §4.3: provider values the app has never seen (`PrinterProvider.unknown`) and a Bambu printer whose
  `provider` is absent.
- Stage ordering: could stage 3 start before 2? (It can; they only meet in stage 5.)
- Anything in §5 marked "as is" that has a permission gate the app's three gates
  (`docs/20-providers.md`) read differently on the fork — Printbuddy changed
  `auth.py` and `settings.py`.

## 11. Self-review of the weakest points (2026-12-11)

Written after the agy rounds, by re-reading the plan against the code rather than
against its own claims. Ranked by what it would cost if it shipped unnoticed.

| # | Weak point | Evidence | Status |
|---|---|---|---|
| 1 | **A wrong Z-jog sign on a Printbuddy A1.** The first plan extended a boolean table; the bed-jog convention reads the version number and answers before it reads `/openapi.json`. | `controls_providers.dart:677-690`, `bed_jog.dart:48-58`, §3.4 A | **Fixed in the plan**, lands in stage 1 as a fail-closed rule with a mutation-checked test |
| 2 | **The design stopped at two servers.** A table per flavor is one measurement campaign and 44 rows per server, and it is the weakest evidence the app has (14 rows wrong on the one server it was built for). | §3.4 B | **Replaced** by the ladder and the manifest (§4.2); a third server costs one registry entry |
| 3 | **Stage order.** Stage 1 let a Printbuddy server connect while every gate still read Bambuddy's table. | §4.2 last paragraph | **Fixed**: `ServerVersion` is read only for `bambuddy` from stage 1 |
| 4 | **The notification path for non-Bambu printers is unmeasured.** Printbuddy maps Moonraker states onto Bambu's vocabulary (`moonraker.py:79-85`: `RUNNING`, `PAUSE`, `FINISH`, `FAILED`, `IDLE`), so `PrintMonitor`'s string states probably hold; nothing has been observed. Its rules that read Bambu-only fields (`layer_num`, HMS, the humidity band, the first-layer window) have never met a status where those are absent. | §3.1 blind spots; no non-Bambu payload read | **Open.** Stage 0's spike records a real status stream from the Klipper rig and replays it through `PrintMonitor`; every rule gets an "absent field ⇒ rule off, no crash, no false alert" test. Until then the plan does not claim notifications work |
| 5 | **The manifest must travel the same road as every other request.** Fetched through a bare client it would miss a private CA, mutual TLS and Cloudflare Access cookies (`docs/30-android-platform.md`), and those users would never leave rung 4. | `fetchOpenApi` already goes through the authenticated repository | **Added to stage 2**: fetched through the app's client; a test with an edge-cookie server |
| 6 | **Phone↔watch contract.** `WearRpcAction.getServerVersion` sends a version string for the watch's footer. A flavor field must not change the wire shape. | `wear_rpc.dart:19-23`, `wearRpcVersion = 2` | **Constraint added**: send the display string as today; no `wearRpcVersion` bump; test an old watch decoder |
| 7 | **The estimates are guesses.** Stage 4 (5 days) rests on reading Printbuddy's code, not on any provider's real payload; the whole of stages 3–4 is unmeasured until the rig exists. | §7 | **Open.** Re-estimate after the stage 0 spike, in this document |
| 8 | **Method 3 compared one printer and one queue item.** Lists were empty; item shapes of spools, archives, projects were never seen. | §3.1 | Stage 0's richer seed and `contract_shape_diff` |
| 9 | **The oracle experiment is a throwaway with three predicate mistakes of its own** (3 of 41 specs). Productionising it will find more. | §3.4 B | Stage 2 runs every spec on five servers before it counts |
| 10 | **Bambuddy stays on its table for good** unless someone owns the 14 rows. | §3.4 B | Reported as a backlog: lower each row in `introducedIn` by a reviewed change with a contract test on the 1.2.5.7 image. Not part of this plan's scope, and it is a separate decision for the maintainer |
| 11 | **Safety-class values must not ride the manifest.** The bed-jog verdict inferred *direct* from the absence of a Bambuddy sentence, and a cached verdict outlives an in-place upgrade when a daily keeps its version string. | agy round 4; `bed_jog.dart:45-47,60-81` | **Fixed in §4.2**: never persisted, version first for `bambuddy`, a positive description sentence for `printbuddy` and `other`, otherwise `unknown` |
| 12 | **Gates that assume "this route predates every server".** 9 `unversioned` latches default to `whenUnknown: true`; 29 app routes are absent on Printbuddy; a file-level triage found 5 families (announcements, preset nozzle range, the three label-printer routes) in repositories with no capability code. | §4.2 "The specs reach beyond the 44 rows" | **Open until the stage 1 audit** is done; the plan claims no absent route is hidden before then |

Not checked at all: the app on a real Printbuddy server with real printers; Wear OS and
home-screen widgets against a Printbuddy printer; the foreground service over a
Printbuddy WebSocket for hours; the 2FA login against Printbuddy (the routes match, no
account was exercised).
