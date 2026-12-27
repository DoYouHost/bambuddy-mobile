# Printbuddy support — design and what is built

Status: **built** (stages 0–5 and 7 done 2026-12-11 / 12-12; stage 6, Printbuddy's own
features, is a backlog). Issue: [#80](https://github.com/DoYouHost/bambuddy-mobile/issues/80)
("Printbuddy fork support"). This file keeps the design rules, the measured differences
between the two servers and what is still open. The per-stage delivery logs that used to
live here are in git history (`git log -- docs/20-printbuddy-support.md`).

Everything marked **measured** was read off a running container or the two source trees
on 2026-12-10/11; the rest is argument. Server facts cite files in `reference/printbuddy`
(clone of `vmhomelab/Printbuddy`, branch `dev`, commit `6df59414`, `APP_VERSION =
"0.2.5.7b1"`; re-measured 2026-12-16 on `0.2.5.7b3`) and `reference/bambuddy`
(`bb039e95`, `1.3.3b1`). Both clones are git-excluded.

## 1. Goal

A user with a Printbuddy server connects the app and uses **every feature the app offers
a Bambuddy user**, on the same screens, with nothing hidden because the server reports a
different version number and nothing broken because a printer is not a Bambu. **Parity is
the scope.** Printbuddy's own features are a backlog (§7, stage 6).

Non-goals: a second server in one install (AGENTS.md: exactly one `ServerProfile`);
Printbuddy's iOS push relay (`/notifications/app-devices*`, Live Activities) — the app
has its own notification path; its self-update routes.

## 2. What Printbuddy is (measured)

- A **modified AGPL fork** of Bambuddy (`NOTICE-modifications.md`: upstream base
  `5d248e16`). It keeps porting upstream work (H3C "ported from upstream 1.3.1"), so it is
  neither a subset nor a superset of any one Bambuddy release.
- **Its own version line**: `0.2.5.7b1`. Bambuddy's lines are `0.2.4.9` → `1.2.5…` →
  `1.3.3b1`; `0.2.5.x` never existed there. To `ServerVersion.supports` it reads as
  "between 0.2.4.9 and 1.2.5", so almost every gate answers *no* although the routes are
  there (§3.2).
- **Multi-provider printers.** `PrinterCreate.provider` ∈ `bambu, klipper, mainsail,
  fluidd, prusalink, prusaconnect, elegoo_sdcp, octoprint`
  (`printer_providers/factory.py::SUPPORTED_PROVIDERS`). Non-Bambu printers have no HMS and
  no airduct and usually no AMS — but a Snapmaker U1 on Moonraker reports its feeders as
  `AMSTray` entries (`schemas/printer.py:490-503`), so "has AMS" comes from the payload,
  not the provider. They add `api_url`, `auth_token`, `provider_options`, `power_watts`,
  `reconnect_interval_seconds`; `serial_number` / `access_code` are not required.
- **Identity**: `GET /api/v1/updates/version` → `{"version":"0.2.5.7b1",
  "display_version":"0.2.5.7b1 (6df5941)","source_ref":…,"repo":"vmhomelab/Printbuddy"}`
  (`updates.py::get_version`, `config.py::GITHUB_REPO`).
- **Docker**: `docker.io/vmhomelabde/printbuddy:{latest,dev,v0.2.5.7b1,sha-…}` (519 MB);
  `latest` lags `dev` by days.

## 3. Compatibility, measured

Containers: `vmhomelabde/printbuddy:dev` and `ghcr.io/maziggy/bambuddy:daily`, both with
`ci-admin` set up through `POST /auth/setup` exactly as `seed_bambuddy.sh` does.

### 3.1 How far the two contracts agree

A matching status code proves nothing, so three measurements were made, each with its
blind spot.

**Method 1 — route sets** (`/openapi.json`): Bambuddy daily 874 operations, Printbuddy dev
894, **800 in both**, 74 only on Bambuddy, 94 only on Printbuddy.

**Method 2 — deep schema diff of the 800 shared operations** (request body, 200/201
response, query and header parameters, `$ref`s resolved, nested objects compared
recursively): 129 operations differ, all **additively** (leaf paths one side lacks).
**No property changes type or format.** The only non-additive differences: one `enum`
(notification `provider_type`, Printbuddy adds one; the app lists a fixed set), two
`required` lists (`PATCH /printers/{id}` response requires `access_code`; `/queue/history`
requires `limit` and `offset`) and query parameters (Printbuddy adds `storage`,
`location`, `include_history`, `target_printer_id`; Bambuddy has `label`, `clears_plate`,
`with_variant_members`, `clear_k_profile`). Blind spot: a schema is what a handler
*declares*; it cannot see a handler that behaves differently under the same schema.

**Method 3 — live responses.** The CI seed ran unchanged on both servers: 326 GET routes,
196 answered 200 JSON on both. **0 status differences, 1 type difference**
(`/settings/panda-breath/status` `.devices`: list vs object), identical values for every
shared key except §3.3. Blind spot: the seed had no spools, archives, projects,
notification providers or maintenance history, so those item shapes were not seen; only
GETs were compared; WebSocket payloads were not compared. (Stage 0's richer seed and
`tool/contract_shape_diff.py` closed most of this.)

Other facts:
- `POST /auth/setup`, `POST /auth/login` (+ `user`), the `requires_2fa` flow, `/auth/me`,
  `/auth/ws-token` and `/api/v1/ws` have the same shape; Printbuddy's `LoginRequest` adds
  an optional `remember_me`.
- Of the **333** endpoints in `lib/core/api/endpoints.dart`, **29 are absent from
  Printbuddy**: announcements (2), `inventory/preset-nozzle-range`, `labels/print-jobs/{}`,
  the maintenance log (5), `printers/inventory-filaments`, `ams/unload-all`,
  `camera/access`, `panda-breath` (printer-level), `refill-plates`, WLED (3), project
  labels print, `queue/duplicate`, `queue/todo`, `queue/{}/start-now`,
  `settings/label-printer/test` and the 3D Filament Profiles family (6) — all newer
  Bambuddy features.
- WebSocket: Printbuddy never sends `library_files_changed` or `printer_plates_changed`;
  the other eleven message types exist on both (names only).

### 3.2 The version table is wrong for Printbuddy

Checking each `ServerFeature` against Printbuddy's OpenAPI (the stage 2 specs confirm it):
**32 of 43 rows are present**, but only `printerSensorHistory`, `batchListing` and
`batchGrouping` have a threshold that `0.2.5.7b1` clears: **the rest were hidden although
the server has them.** The 11 it lacks
(`wled`, `ams3hUnloadAll`, `queueDuplicate`, `clearsPlate`, `projectFileStatus`,
`queueLabel`, `groupFilamentRules`, `sliceNozzles`, `queueTodo`, `maintenanceLog`,
`maintenanceCountedIntervals`) the table already hid; the risk there is a *future*
Printbuddy release that gains one, which a hidden control never probes.

Conclusion: a version *number* cannot carry the capabilities of a fork. The layer in §4.2
asks the server and keeps a table only for the one flavor that has one (`bambuddy`).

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
  `z_offset`, `connection_details`, `chamber_heater_supported`, `chamber_light_supported`,
  `chamber_temp_max`. `chamber_heater_supported` is the *provider-detected* flag (default
  `false`); Bambu's active-heater flag is the separate `supports_chamber_heater`, which
  both servers send. `chamber_light_supported` is nullable: `null` = "the provider does
  not say", not `false` (Printbuddy `schemas/printer.py:680-683`, `:769-770`; Bambuddy
  `schemas/printer.py:756`).
- Queue: no `clears_plate`, `label`, `preheat_note`, `slicer_ams_mapping`; adds
  `plan_item_id`, `print_platform_type`, `project_id`, `project_name`; `/queue/history`
  carries `limit`/`offset`.
- Projects: adds `order_number`, `waste_percent`, plan counters; lacks the per-state file
  counts.
- Notification providers: adds `printer_ids`, `on_print_almost_done`; lacks
  `on_filament_out_of_stock`, `on_plate_changer_empty`, `photo_skip_events`.
- `GET /slicer/printer-models`: `Snapmaker U1` instead of `Bambu Lab P3C`.

**Found only by the live comparison** (same MQTT input, different output):
- **AMS is the same feature on a different wire.** Printbuddy sends `ams_type` only for an
  H3C's AMS 3H (`printer_manager.py:1842`, `utils/tray_ids.py:437`); Bambuddy sends it for
  every unit. The app reads `ams_type` first and falls back to a heuristic
  (`lib/core/ams/slot_addressing.dart`), so every unit kind needs a Printbuddy fixture.
  The drying zone is `dry_zone_slots` (+ `name`) on Printbuddy (`schemas/printer.py:529`)
  but `dryer_slots` / `dryer_temp` / `dryer_humidity` on Bambuddy (`schemas/printer.py:369`).
  That is an **adapter** in the model layer (`AmsUnit.dryerSlots`), not a gate.
- **`auth_token` is returned** by `GET /printers` and `/printers/{id}` for callers with
  `printers:update` (`PrinterResponseWithSecret`). The app must never model, cache or log
  it (`printer_secret_guard_test`, a redaction rule for the log).
- `estimated_cost` on a queue item is filled (`0.64`) where Bambuddy answers `null`: a
  different estimate, not a gate. `GET /inventory/colors/map` has 608 colours / 180 Bambu
  entries against 699 / 327: data, not shape.

### 3.4 What a version table cannot do (measured 2026-12-11)

**A. One version consumer is a safety rule.** `.supports(` has only 2 call sites
(`providers.dart`, `observed_capability.dart`), so re-seating the table is cheap. But two
consumers read the version *number* directly: `ServerVersion.chamberMaxTargetC` (a value)
and `bedJogConventionFor` (`core/printers/bed_jog.dart`, an enum). The bed-jog provider
used to answer from the version **before** it looked at `/openapi.json`. For Printbuddy
`0.2.5.7b1` the number says `flippedOnA1`, yet its route carries no flip sentence: the app
would negate the Z jog on an A1 where the server does not, and the file's own header says
what a wrong sign does: it drives the nozzle into the plate.

**B. The server's own OpenAPI answers the same question more precisely.** 41 of the 44
`ServerFeature` rows can be written as a predicate over the document. Run against five
servers (Bambuddy 1.2.5, 1.2.5.7, 1.3.0, daily, Printbuddy 0.2.5.7b1) against the existing
table over the four Bambuddy releases: **164 comparisons, 146 agree, 18 differ**; 4 are
mistakes of the throwaway predicate and **14 are rows where the document says 1.2.5.7
serves the feature and the table says it does not** — "1.2.6" rows were recorded at the
release that *named* them, and 1.2.5.7 was cut from a branch that already had them. A
version number says which release; the document says what the server serves.

**C. Reading it is cheap.** `GET /openapi.json` needs no session; Printbuddy 1.34 MB raw,
**181 KB gzip**; `jsonDecode` of 1.3 MB took 13.7 ms on the development machine. "Field in
the schema" is the right oracle for the *silent drop* that forced the version gates: an
old server drops an unknown field exactly because its model has no such field. The
reverse (declared and ignored) is a server bug only a contract test sees, and those stay
mandatory per AGENTS.md.

## 4. Architecture

The design rule that follows from §3.4: **ask the server first; a table is the least
trusted layer and exists for one flavor only, and a new server must cost no table at
all.**

### 4.1 `ServerIdentity` — two questions, answered separately

One check (the old `AuthService._confirmBambuddy`, which accepted the server only if
`repo` of `/updates/version` ended in `bambuddy` / `bambusy`) used to answer both. That conflates

- **A. Is this server speaking the contract at all?** (acceptance), and
- **B. Which capability profile applies?** (selection).

The repo name is the wrong tool for A: it is whatever string the fork's own update check
uses, so every fork would be "unsupported" until someone edits the app. It is acceptable
for B, because a wrong profile only costs features.

**A — acceptance by structure, not by name.** The probe order stays (`/updates/version`,
then `/auth/status`, then the `/printers` fallback); the predicate changes:
- `/updates/version`: a 200 JSON **object** with a non-empty string `version` **and a
  non-empty string `repo`** — the *key* is required, its *value* is not trusted. Every
  server accepted before already sends both, so no connected install is newly refused. A
  generic `{"version":"1.0.0"}`, the catch-all `{"error":"Frontend not built"}`, an HTML
  page or a proxy's JSON error fail it.
- `/auth/status`: an object whose `auth_enabled` is a bool (a tightening; it runs against
  the oldest image the suite still supports, `bambuddy:1.2.5`).
- The 401/403 shortcut of `_probeViaPrinters` keeps its rule: only trusted after the
  version route answered.

**B — profile selection.**

```
ServerIdentity { ServerFlavor flavor; String? rawVersion; ServerVersion? version;
                 String? displayVersion /* display only */ }
final class ServerFlavor {            // an open registry, not an enum
  final String id;                    // wire / persisted / reported value
  final bool Function(String repoName) matches;
  final CapabilityPolicy policy;      // §4.2
  // bambuddy, printbuddy and `other` (the fallback entry) are registered in one file.
}
```

A third server is **one registry entry**, not an enum member every `switch` must learn. A
flavor id read back from disk that this build does not know (a downgrade) resolves to
`other`.

- `flavor` from the repo name after the slash, case-insensitive: `bambuddy`/`bambusy` →
  bambuddy, `printbuddy` → printbuddy, anything else → **`other`**.
- `other` passed A but is a fork this build never measured. Its version number is **not
  trusted**, so the table answers *unknown* — not "no" — and each gate takes its own
  `whenUnknown`, as when the version read failed. A gate without a probe whose
  `whenUnknown` is `false` stays hidden, because a hidden control never calls its route.
  A user on an unknown fork gets less, never something broken.
- **No flavor is observed ⇒ none is written.** A 404 on the version route (builds before
  2025-12-01, all Bambuddy), a 401/403 or a failure leaves the persisted flavor as it is;
  `absent ⇒ bambuddy` applies only to a profile never given one. On a **fresh connect** a
  404 writes `bambuddy`; a 401/403 or failure writes nothing, the effective flavor is
  `bambuddy` until the first authenticated read, and if that says `printbuddy` the flip
  drops the latches once — accepted and tested.
- `ServerProfile.flavor` is nullable, **absent ⇒ bambuddy**, so a profile written by 1.0.0
  reads back unchanged. It is persisted so the first frame after a cold start knows its
  table, and refreshed on every successful read. **A flavor that changes under an
  unchanged URL drops every latch exactly as "Change server" does** (test: a same-URL flip
  with no tap). The flip must be a real one: `apiClientProvider` watches the whole
  `serverProfileProvider` and `ServerProfile` has value equality, so the profile exposes
  an *effective* flavor (`flavor ?? bambuddy`) and `apiClientProvider` selects
  `(baseUrl, authMode, effectiveFlavor)`. A stored `null` rewritten to `bambuddy` then
  rebuilds nothing (Riverpod 3.4 compares state with `==`).
- Profile writes are serialized (`save`, `clear`, `observeFlavor` on one `SerialQueue`) and
  a flavor report carries the address it was heard at, so a report in flight when the user
  moved to another server cannot write the old profile back.
- `ServerVersionService` returns the identity; `cached` / `cachedRaw` stay as accessors.
  `serverVersionLabelProvider`, the bug-report header (`session_facts.dart`) and
  `usage_server.dart` read the identity, never parse a version themselves (a grep-based
  test: no `ServerVersion.tryParse` outside `ServerIdentity`).
- Copy: `notBambuddy` keeps its wire code (log history); its text is "not a
  Bambuddy-compatible server".

### 4.2 Capabilities — the evidence ladder and the manifest

`ObservedCapability.supported` is the one place a capability is resolved. The ladder is
*refusal → observation → declared → `whenUnknown`*; a flavor chooses what stands third:

```
1. refusal        (403, per session)
2. observation    (404 latch; payload key: observeKey, Printer.servedKeys)
3. declared       bambuddy:           the introducedIn table (unchanged)
                  printbuddy, other:  the manifest (the server's own OpenAPI)
4. whenUnknown
```

No flavor combines the two: `bambuddy` never reads the manifest, `printbuddy` and `other`
have no table. The whole per-flavor difference sits in one place (`CapabilityPolicy`).

**CapabilitySpec — declared once per feature, independent of any server**
(`lib/core/api/capabilities/`): a predicate over the OpenAPI document citing the server
evidence — `route`, `requestField`, `responseField`, `queryParam`, `paramMax`,
`enumValue`, `descriptionContains`, combined with `all` / `any` — typed as
a `CapabilitySpec` (the chamber ceiling is a `ParamMaxSpec` value: the `maximum` of the
`target` parameter, 60 on 1.2.5, 65 from 1.2.5.7). A spec that cannot be evaluated answers
*unknown*, never *no*; a predicate that evaluates cleanly and finds the route absent does
answer *no*.

**The bed-jog sign is a safety class, not a spec.** It is the one value whose wrong answer
moves the machine with no guard behind it (`bed_jog.dart`). It never goes through the
manifest's cache:
- **never persisted**: resolved fresh on every regained contact and lazily when an A1's
  movement sheet opens (`1.2.6b1` dailies report one version string on both sides of the
  A1 fix, so a cached verdict could outlive an in-place upgrade);
- **`bambuddy`**: version first, the document only for the `1.2.6b1` ambiguity, unchanged;
- **`printbuddy` and `other`: only a positive declaration opens it.** Bambuddy 1.2.5 says
  "The backend translates this into the right G-code Z sign per printer model" (the
  flipping builds); 1.2.5.7, Printbuddy dev and the daily say "identical on every model
  ... so no per-model sign translation exists". The verdict is `direct` **only if that
  second sentence is present**, `flippedOnA1` if the first is, and **absence of both is
  `unknown`** (no Z jog on an A1). Inferring *direct* from the absence of the flip
  sentence holds inside the Bambuddy lineage and nowhere else.

**The chamber ceiling is a cached value spec, not a safety class**: the server enforces
its own `le` and answers 422. `bambuddy` stays on the table (1.2.5.7 keeps 60);
`printbuddy` / `other` take the `maximum` and fall back to 60 when missing, with a **hard
client-side ceiling of 65 °C** (decision 6): raising it is a reviewed code change, never a
server's say-so.

**ServerManifest — one read per server build.** The document is fetched once through the
app's own authenticated client (private CA, mutual TLS, Cloudflare Access cookies — never
a bare client), decoded in an isolate and **reduced to the results of the specs** (about 45
entries, safety-class values excluded), persisted under `(address, flavor id, build id,
spec-set hash)` and believed for 24 h. A cache of another build is never served, even
offline. It does not call `observe()` and does not push into the latches
(`ObservedCapability` has no `dispose()`; a rebuild recreates its 55 instances): a
read-only manifest handle is passed into `ObservedCapability` at construction, and
`ServerVersionService.declares` reads it through the repository. Never read
`serverManifestProvider.future` for it: a provider that is read and not watched is ended
by a rebuild without answering. Until the manifest lands a gate answers by rungs 2 and 4.

**CapabilityPolicy — the one per-flavor switch.**

| flavor | manifest | table | no manifest |
|---|---|---|---|
| `bambuddy` | **not consulted at runtime** (the specs still run against Bambuddy images in the contract suite, as the oracle) | `introducedIn`, unchanged | table, as today |
| `printbuddy`, `other` | **authoritative** | none | rung 4, `whenUnknown` |

`bambuddy` does not consult the manifest at all. A "narrow only" draft had no measured
upside (0 real cases of table-on, document-off in 164 comparisons) and four ways to take a
feature from a Bambuddy user (a predicate bug, a proxy serving a partial document, a stale
cache after an in-place upgrade, a verdict reused across flavors). Widening changes what
the installed base sees (AGENTS.md "do not break what already works"), so the 16 rows
where the document says yes and the table says no are a **backlog** (below), each to be
lowered by a reviewed change with a contract test on the 1.2.5.7 image.

**The specs reach beyond the 44 rows.** Routes that "predate every server" are
`unversioned` latches (9, `whenUnknown: true` by default); on Printbuddy that assumption is
false for 29 of the app's 333 routes. The stage 1 audit (table in §7) read each from
source: **nothing needed to change in a latch**, no known control is visible and failing.
Still unproven without a Printbuddy with real data: payload-driven rows depend on
Printbuddy never sending the fields it lacks.

**What a third server costs.** One registry entry with policy `authoritative`: every
feature whose spec the server satisfies appears, the rest stay hidden. A new feature costs
one spec, correct for every server at once.

**The spec is also the test.** The same predicates run in the contract suite against every
docker server (`bambuddy:1.2.5`, `:1.2.5.7`, `:1.3.0`, `:daily`, `printbuddy:dev`):
(a) `test/contract/expected_capabilities.json`, expected verdicts per server, so a new
difference fails a run until explained; (b) for every silent-drop spec, the live round
trip (`expectSentAsRecorded`). The runtime and the oracle cannot disagree: one piece of
code.

**Fail closed, then open on evidence.** `ServerVersion` is read only for `bambuddy`. For
every other flavor `ServerVersionService.current()` returns `null` (the raw string stays
on `ServerIdentity` for display, the log and the usage counts) and the bed-jog convention
is `unknown`, so **no Z jog is offered on an A1 on a non-Bambuddy server** until the
positive sentence has been read from that server's own document.

### 4.3 `PrinterTraits` — what a printer has, by provider and model

Hardware gating used to be `printer_capabilities.dart` + `printers/model_registry.dart`
keyed on `PrinterStatus.model`: correct while every printer is a Bambu, wrong for a Klipper
box whose `model` is free text.

`PrinterProvider { bambu, klipper, mainsail, fluidd, prusalink, prusaconnect, elegooSdcp,
octoprint }` (wire `elegoo_sdcp`, an open registry; **absent ⇒ bambu, unknown value ⇒
`unknown`, not a crash**) and a pure `traitsOf(Printer, PrinterStatus?)`
(`core/printers/printer_traits.dart`):

- `hasAms` from the payload (`ams_exists` / a non-empty `ams`), never from the provider;
- `hasChamberHeater` = `supports_chamber_heater || chamber_heater_supported`; while no
  status is known, the Bambu model rule **only when `provider == bambu`**;
- `hasChamberLight` = `chamber_light_supported ?? (provider == bambu ? <Bambu model rule>
  : false)` — `null` is not `false`, and a free-text model is never looked up in the Bambu
  registry;
- `hasCamera`, `canBrowseFiles` / `canDownloadFiles` / `canDeleteFiles`, `canUploadFiles`,
  `canStartFromStorage`, `canSetSpeed`, `canSkipObjects`, `canSendGcode`,
  `canSetNozzleTemp`, `canSetBedTemp`, `canSetFan`, `bambuModel`, `usesToolSlots`.

`printer_capabilities.dart` is the Bambu half of it (one source). Screens never learn the
word "provider" except the add/edit form. Where the **server** already gates (e.g.
`_require_send_gcode`, `_is_bambu_printer` in `printers.py`) the app mirrors that route's
preconditions branch by branch, one test per condition (AGENTS.md).

### 4.4 What this unifies

1. Five readers of `/updates/version` → one `ServerIdentity`.
2. Two readers of the version table → one ladder; `chamberMaxTargetC` became a value spec
   and `bedJogConventionFor` a fail-closed safety-class resolver.
3. The oracle and the runtime are one piece of code (the specs).
4. Flavor and provider are open registries.
5. One printer request type with a provider discriminator.
6. The demo backend has a flavor switch; contract tests are parametrised by server.

Deliberately **not** unified: Printbuddy-only screens stay separate features; Bambu AMS
widgets are not generalised into a "filament unit" widget until a second provider with
filament units (QIDI Box) is in scope; **route paths** are not made flavor-aware until one
is measured to differ.

### 4.5 How each kind of divergence is absorbed, and when to escalate

| # | Divergence | Seam | Measured | Escalate when |
|---|---|---|---|---|
| 1 | a route or field exists or not | spec over the manifest | 29 of 333 app routes absent | never (the design) |
| 2 | a bounded value (chamber ceiling) | `ParamMaxSpec` from a parameter bound | 60 vs 65 by build | — |
| 3 | behaviour only a description states (bed-jog sign) | **safety class**: version first for `bambuddy`; positive sentence only elsewhere; never cached | 2 Bambuddy builds flip, 3 do not; Printbuddy does not | a fork states it nowhere: stays `unknown` |
| 4 | a field renamed (`dryer_*` / `dry_zone_*`) | one normalising reader per model, **by key presence, not by flavor** | AMS drying zone | the same key means two things |
| 5 | the same key, a different meaning | flavor adapter, listed in `docs/10-server-contract-traps.md` | **0** in 122 shared status keys | first one found |
| 6 | a route moved or renamed | `Endpoints` flavor-aware (471 references in 66 files: expensive) | **0** renames in 800 shared operations | `contract_shape_diff` flags an operation missing on one side whose `operationId` exists on the other |
| 7 | auth or WebSocket protocol differs | the `AuthService` and `WsClient` seams | none | a server needs a different login or frame |
| 8 | a server-only feature | a spec plus its own feature module | Printbuddy backlog | — |
| 9 | hardware and provider | `PrinterTraits` from the payload first, provider and model last | `tool_slots`, `supports_chamber_heater` | — |

**One guard keeps the abstraction from leaking**: `ServerFlavor`, `ServerIdentity` and
`ServerVersion` may be imported only under `lib/core/api/` (including `capabilities/`),
`lib/core/auth/`, the diagnostics and usage code, the demo backend and `lib/providers.dart`
(the wiring file; `bedJogConventionProvider` lives there for that reason). Screens and
repositories ask a capability or a trait, never a flavor. A source-scanning test (the
pattern of `spacing_scale_test.dart`) refuses the import elsewhere; without it the first
`if (flavor == printbuddy)` in a widget turns the registry back into an enum.

## 5. Feature-by-feature parity matrix

`as is` = same contract, only the gate changes; `adapt` = code change; `hide` = the server
lacks it. Evidence is the OpenAPI/GET diff of §3 unless named.

| Area | Printbuddy | Work |
|---|---|---|
| Connect, setup, login, 2FA, API key, `/auth/me` | same shapes | **adapt** identity (§4.1); `remember_me` unused |
| Dashboard printer list, card, status | same + provider fields | **adapt** traits; `tool_slots`, `position`, `z_offset` |
| Bambu printers on Printbuddy | same as Bambuddy | as is, once gated right |
| Klipper/Mainsail/Fluidd, PrusaLink, Prusa Connect, Elegoo SDCP, OctoPrint | providers | **adapt** card (no HMS; AMS/feeders only if the payload has them) and controls |
| Add / edit printer, discovery | provider form; `/discovery/moonraker\|octoprint` | **adapt** form, optional scan |
| Camera | `camera/stream`, `camera/stream-tokens`; no `camera/access` | per provider; the `camera/access` gate hides |
| Printer files | `files/upload`, `files/start` added; FTP-only on Bambu | **adapt** per `canBrowseFiles` etc. |
| Controls: temps, fans, speed, light, jog, home, extrude | `axis-jog`, `extrude`, `disable-steppers`, `klipper/home\|extrude\|z_offset` | **adapt**, mirror `_require_send_gcode` |
| Queue, orders, pipelines, slicer | same minus `todo`, `duplicate`, `clears_plate`, `label`, `start-now` | as is + hide |
| Archive, print log | same; no cost/energy columns on the log | as is + hide |
| Library, folders, tags, MakerWorld, Manyfold | same + `download-zip`, `source-snapshot` | as is |
| Inventory & Spoolman | same; `assign-on-next-slot`, `assignments/{id}` added | as is; extras stage 6 |
| Projects | same + plan, costs, `order_number`, `waste_percent`; no per-state file counts | as is + hide `projectFileStatus` |
| Maintenance | same minus log | hide `maintenanceLog` |
| Panda Breath settings status | **a different design** (device state vs a `devices` list) | **adapt** the model, or hide |
| Settings hub, users, groups, API keys | same set; different `AppSettings` keys | **adapt** to tolerate both; hide label printer, billing, announcements |
| Notifications (in-app monitor over WS) | same message types minus two | as is; absent frames ⇒ refresh by poll |
| WLED, label printer, 3DFP, announcements, SpoolBuddy | absent | hide |
| Wear OS, widgets, controller, wall mode | consume the same repositories | inherit; a Klipper is tested through each |
| Notification providers screen, virtual printers | — | the app has **no such screens** on either server |

## 6. Testing strategy

The contract suite (`test/contract`) is the proof; mocks only prove our reading. AGENTS.md
rules apply (a contract file per feature touching new fields; a write proven by
`expectSentAsRecorded`; text scales; the whole suite in name order on a fresh server).

- **Servers**: `printbuddy:dev` (and `:v0.2.5.7b1`) next to `bambuddy:daily`, `:latest`,
  `:1.2.5`. A new file must pass on every generation it claims; Printbuddy-only files skip
  on a Bambuddy.
- **Non-Bambu printers need something to talk to.** Adding a Klipper/OctoPrint printer to
  a bare container fails the connection test, so `just contract-up printbuddy` starts a real
  Moonraker on a simulated Klipper (`ei99070/docker-klipper-simulavr`), OctoPrint on its
  virtual printer and one seeded printer of each provider (`tool/ci/seed_providers.sh`,
  about 17 s). **PrusaLink, Prusa Connect and Elegoo SDCP have no stand-in** and no
  hardware: their forms and traits are written from the server's source and covered by
  widget tests only (§9).
- `tool/ci/seed_extras.py` seeds spools, folder, tag, project, notification provider,
  maintenance, group, user, API key and archive with the same bodies and ids on both
  servers (`CONTRACT_STACK_EXTRAS=1`).
- `tool/contract_shape_diff.py` (with `--self-test` and
  `tool/ci/shape_known_differences.json`, 33 rules each with a reason) compares the JSON
  routes of both servers: a new difference fails the run, so does a route both answer with
  a 5xx, a rule that matched nothing is reported. Its first version mistook a record with
  more than 40 keys for a catalogue and hid every field difference on the printer status
  and `/settings`; the self-test pins the fix.
- Fixtures per provider are captured from the seeded server (`test/fixtures/printbuddy/`,
  a Snapmaker U1 constructed from the `filament_feed` branch of `moonraker.py`, said so in
  the fixtures' README).
- `contract-tests.yml` has a `printbuddy-suite` job that runs every contract file on the
  fork (`just contract-test printbuddy`); the controls file runs last because the
  simulated Klipper can drop into `shutdown` under its load (`docs/30-dev-environment.md`).
- **User-side widget tests**: open the screen, tap, go back, refusal, lost connection,
  change the server **between flavors** (Bambuddy → Printbuddy and back; the gates must
  re-resolve).

## 7. What was built, by stage

Each stage was one PR into `dev` and changed nothing for a Bambuddy user unless stated.

**Stage 0 — reference and test rig.** Moonraker and OctoPrint got rigs because both have a
real simulator (a real server over a simulated MCU or a virtual printer). PrusaLink, Prusa
Connect and Elegoo SDCP have none, and a stand-in written from Printbuddy's source would
only replay the app's own reading of it (§10 decision 4), so they got no stand-in.
`just reference-pull [bambuddy|printbuddy]`,
`server_citations_test` reading a `printbuddy/` prefix, the contract stack and seed
above, `printbuddy_smoke_contract_test.dart` (identity, one printer per provider, every row
decodes, non-Bambu printers use Bambu's state vocabulary, an edit never writes
`auth_token` back). First shape diff: 212 JSON routes, 307 differences, all explained. It
exposed what the poor seed hid: Panda Breath status is a different design, the library
listing carries Printbuddy's `source_*` fields, projects carry its plan counters.

**Stage 1 — identity, flavor registry, fail-closed rule.** §4.1 and the fail-closed rule
of §4.2 landed before a Printbuddy server could connect, with the bed-jog resolver moved
into `lib/core/api/capabilities/` (`bed_jog_resolver.dart`) and the import guard. **The
flavor is reported** (decision 3): the bug-report header (`Printbuddy 0.2.5.7b1
(6df5941)`) and the usage counts (`server:printbuddy:0.2.5.7`, an optional family in
`app-shared` v0.16.3; display and counting only, never a capability input). The watch keeps
receiving the display version string; `wearRpcVersion` stays 2. `docs/30-usage-stats.md`,
`docs/90-privacy-policy.md` and `site/privacy.html` say so.

*The audit of the 29 absent routes* (read from source), on a server that does not read as
a Bambuddy:

| Family | Gate | Result |
|---|---|---|
| queue `duplicate`, `todo` | `ObservedCapability` with a version row | hidden |
| maintenance log (5) | row `maintenanceLog` | hidden |
| WLED (3) | row `wled` + payload key `wled_config` | hidden |
| AMS `unload-all` | row `ams3hUnloadAll` | hidden |
| 3D Filament Profiles (7) | `unversioned(whenUnknown: false)` + probe, 404 as absent | probed, then hidden |
| announcements (2) | `guardAbsent` → an empty feed | no entry shown |
| `camera/access` | asked only of `camera:view_own` accounts; 404 reads as refused | "not your print" |
| `inventory/preset-nozzle-range` | 404 swallowed in the sheet | no range prefilled |
| `printers/inventory-filaments` | server setting `filament_override_inventory` | off unless the setting is there |
| server label printer (3) | settings keys, `configured` | no tile, no destination |
| `refill-plates`, `queue/{}/start-now`, `panda-breath` | payload-driven | no control unless the payload carries it |

**Stage 2 — manifest and specs.** 43 of the 44 rows as predicates (`capability_spec.dart`,
`capability_specs.dart`), `server_manifest.dart`, `server_manifest_repository.dart`,
`CapabilityPolicy`, the manifest cache in `SettingsRepository` (dropped with a server's
state), the oracle (`test/contract/capability_oracle.dart` + `expected_capabilities.json`).
Printbuddy declares 32 of 43. Traps found by review: an empty-routes document must not
replace a good cache; two entries for one route (with and without the slash) keep the one
that says more; `EnumValueSpec`, a `requestBody` that is a `$ref` and nesting past the
followed depth read as *unknown*, not *no*; a read in flight must not write the cache of
the server the user left. The watch keeps its own `ServerVersionService` with no manifest
handle: on a non-Bambuddy server its gates answer `whenUnknown`.

**Stage 3 — provider model and tolerant parsing.** `PrinterProvider`, `PrinterTraits` /
`traitsOf`, `Printer` and `PrinterStatus` fields (new fields only, `PrinterStatus` is not
rewritten), regenerated `*.g.dart`. The models already parsed every provider; the gap was
*claims*: a Klipper card said "chamber light" and "door closed". `provider_options` is
modelled with the editor that needs it (it is **not** a secret, it round-trips on
`PATCH`); `auth_token` is never modelled.

**Stage 4 — printer features per provider** (4a form and scans, 4b controls, 4c files and
camera, 4d a print in progress):
- `ServerFeature.printerProviders` and `printerFileUpload` (observed from the listing);
  `core/printers/provider_form.dart`; Klipper and OctoPrint subnet scans.
- **`PATCH` must not send what the user did not change**: `api_url` beside a new
  `ip_address` stops the server moving the URL; an OctoPrint's `ip_address` would undo the
  host derived from the URL. A Moonraker without authentication still refuses a token (401),
  so the token is optional. `api_url` may carry `user:pass@` that the server returns
  unmasked: the app redacts userinfo from every log line and title.
- Every edit of a Klipper asked "save anyway" because the pre-save check is a Bambu probe;
  no check and no diagnostic button for a non-Bambu now.
- Measured bare 500s: `print-speed` and `print/objects` on both firmwares, jogging an
  un-homed Klipper axis, **delete on a Klipper** (wrong Moonraker route). The controls read
  what the provider's route can do, not the free-text model.
- **The Z jog of a non-Bambu is G-code's own, labelled `Z+` and `Z−`** (maintainer's
  decision, 2026-12-11): the route sends `G1 Z` unchanged and `Z+` opens the nozzle gap on
  every machine, so no sign is looked up. Only the part fan is offered on a non-Bambu
  (`aux2` is a 400).
- The camera follows the web's rule (a Bambu, a connected Elegoo, or any machine with a
  camera set up); the layer figure follows `PrinterStatus.reportsLayers` (a Klipper and an
  OctoPrint report no layers (`0/0`) and no time left).
- PrusaLink, Prusa Connect and Elegoo: no stand-in, source-derived only; a PrusaLink user
  name other than `maker` is untested.

**Stage 5 — parity sweep.** The whole Bambuddy contract suite ran against `printbuddy:dev`:
27 files red first, none a screen: the harness assumed a Bambuddy (now
`contractServes(feature)` asks the way the app does), "the printer" was a Klipper
(`isSeededRow` / `seededPrinterOf`), and real differences, now in the tests that meet them:
- the queue has **no model gate** (a library file sliced for another model is accepted;
  Bambuddy 1.3.3 refuses with 400), so the phone's `isGcodeCompatible` is the only guard a
  Printbuddy user has;
- **H3C support is partial**: drying zone is `dry_zone_slots`, no `addr_id` on `nozzle_rack`
  slots (the card shows eight docked and places none as mounted), an AMS 3H unload ignored
  the slot until 0.2.5.7b3;
- `GET /updates/version` of a fork is a label, not a Bambuddy number.
All 91 files green on a fresh stack; some skip where the fork lacks the route or the stack
lacks a sidecar. Four messages that said "Update bambuddy" now say "Update the server".
Notification rules for a printer that is not a Bambu: `docs/20-notification-rules.md`
("A printer that is not a Bambu"); a Klipper's `remaining_time: 0` is no estimate, as on
the web (issue 89, 2026-12-19). The watch and home widget are tested with a Klipper
(`wear_provider_printing_test.dart`).

**Stage 6 — Printbuddy's own features: backlog, not scheduled** (parity is the scope).
Ranked by what a fork's user would most miss; each is its own feature with its own gate,
demo data and tests:

| Feature | Routes | Notes |
|---|---|---|
| Job plan on projects | `/projects/{id}/plan*`, `plan/enqueue`, `plan/reorder`, `queue/project-link`; `order_number`, `waste_percent`, plan counters | the largest; reshapes the project screen |
| Fleet groups | `/printer-fleet-groups` | dashboard grouping |
| Fail-reason statistics | `/custom-failure-reports*` (15 routes), `custom-failure-reasons` | reports, editable reasons, widget |
| Printer image | `POST/GET/DELETE /printers/{id}/image` | `custom_image_filename` |
| Notification provider extras | `printer_ids`, `on_print_almost_done` | no such screen in the app |
| Queue resume after failure | `POST /queue/resume-after-failure/{printer_id}` | the app has its own banner; compare first |
| Small ones | `archives/{id}/fetch-printer-file`, `library/download-zip`, `inventory/spools/assign-on-next-slot`, `printers/{id}/files/firmware/upload` | |
| Integrations | Open Filament Database, GyroidVault, Panda Breath settings | settings-hub rows |
| Virtual-printer host | `/vp-host`, per-VP `api-key`, `protocol` | admin-only |

**Stage 7 — demo, docs, copy.** "Try the demo" asks which server the demo plays
(Bambuddy fills `demo`, Printbuddy `demo-printbuddy`), so a fork's missing features are
hidden in it by the same gates; the demo holds a Klipper, an OctoPrint and a Snapmaker U1
(ids 9–11); the watch's demo is still a Bambuddy. The README has a Printbuddy paragraph and
the full description of every language in `docs/90-play-store-listing.md` says the app
also works with Printbuddy (nothing sent to Play). **For the Play Data Safety form** the
only thing that leaves the phone differently is the server family in the usage counts and
the bug-report header (`server:printbuddy:<version>`); no new data type, recipient,
permission or SDK. The form itself is not touched.

### Still open

- The **Play Data Safety answers** for the server family are the maintainer's to confirm.
- **`auto_arrange` is only half proven on Printbuddy**: the server acts on it (an arrange of
  all plates reads the plate records), but the `daily` sidecar lays out the test model by
  itself, so no output shows the arrange. Every other silent-drop spec has a live round trip;
  `printbuddy_silent_drop_contract_test.dart` holds the ones no other file writes on the
  fork.
- **The 16-row Bambuddy backlog** (§3.4 B, measured by the specs): Bambuddy 1.2.5.7 serves
  `crossModelVariants`, `sliceLayoutOptions`, `processOverrides`, `usersSlimListing`,
  `printLogCostEnergy`, `labelStartingPosition`, `printerFilesDownloadJob`,
  `scheduledDryings`, `archivePrinterMedia`, `locationHaSensors`, `spoolModelPresets`,
  `libraryFileExtras`, `printOutcome`, `apiKeyNotificationScope`, `spoolSuppliers` and a
  chamber ceiling of 65 (the table says 60); 1.3.0 serves `assignmentMove` (the table says
  1.3.1). Only four 1.2.5.7 rows were checked on the running image (`/users/slim`,
  `/scheduled-dryings`, `/location-ha-sensors/`, `/inventory/suppliers`); the rest are the
  document's word. Lowering a row is a reviewed change with a contract test on the 1.2.5.7
  image; it changes what the installed base sees, so it is a separate decision.
- **Not checked at all**: the app on a real Printbuddy server with real printers, Wear OS and
  the home-screen widgets against a Printbuddy printer, the foreground service over a
  Printbuddy WebSocket for hours, the 2FA login against Printbuddy (the routes match, no
  account was exercised), and the `printbuddy` smoke file against `printbuddy:v0.2.5.7b1`.

## 8. Stop-and-ask points (AGENTS.md) this work touched

| Rule | Where | Decision |
|---|---|---|
| Stored state of an earlier version | `ServerProfile.flavor` | new key optional, absent ⇒ bambuddy; a 1.0.0 profile reads back; no key removed |
| Public contract older servers send | `ServerVersion`, `introducedIn` | Bambuddy table unchanged, manifest not consulted for it |
| Widening what is accepted from the server | the manifest is **authoritative** for `printbuddy` and `other` | **yes** (§10 decision 5). Mitigated: read from the address the user typed, it only enables calls that server serves, a doubtful spec answers *unknown*, and the one value that moves the machine opens only on a positive sentence |
| Safety | bed-jog sign by version number on a non-Bambuddy server | closed in stage 1 (fail closed) |
| Widening what is accepted from the server | acceptance by structure instead of an allow-list of repo names (§4.1 A) | **yes** — version object with non-empty string `version` and `repo`; `auth_enabled` bool |
| Credentials | printer `auth_token`; userinfo inside `api_url` and unmasked external camera URLs | `auth_token` write-only, never modelled, logged or serialised; userinfo redacted; redaction test for both. `provider_options` is non-secret and round-trips |
| What leaves the phone | usage stats and the bug-report header carry the flavor | **yes, both**; policy, `docs/30-usage-stats.md` updated |
| Permissions / manifest / FGS | none | none |
| Do not rewrite a working solution | `printer_capabilities.dart`, model registry | absorbed behind `PrinterTraits`, not deleted |

## 9. Risks

1. **A rolling fork.** Printbuddy releases every few days. With no table to go stale the
   exposure is the specs: a server that renames a schema hides a feature (fail closed)
   until the oracle run shows the expected-verdicts file no longer matches. Cost: a
   second maintenance stream. The manifest adds: a document blocked by a proxy (the
   fallback rungs apply), 181 KB per server build on mobile data, a spec that matches a
   route that exists but misbehaves (the live round trip is the answer), a cache that
   outlives an in-place upgrade (the build id changes; the 24 h TTL covers a daily).
2. **Hardware is not testable.** No Klipper, Prusa, Elegoo or OctoPrint printer is
   available; the rigs are stand-ins. What they cannot show: real camera latency, real
   firmware quirks, Prusa Connect's cloud mobile API. Those providers are **experimental**
   and the release note says so; an Elegoo owner will test that provider on hardware,
   PrusaLink and Prusa Connect have no tester yet.
3. **Provider code is large** (`moonraker.py` is 2839 lines); the app mirrors its
   preconditions route by route.
4. **`0.2.5.7b1` is also a plausible Bambuddy-line string** to anything that reads a
   version without the flavor; every consumer goes through `ServerIdentity`.
5. **Copy.** The app says "Bambuddy" in the UI, the listing and the policy; naming
   Printbuddy support there is a marketing/legal call, and the fork's licence is AGPL with
   its own notices.
6. **Upstream relationship.** Printbuddy may merge back or diverge; the registry and the
   table isolate that, but a future "Bambuddy ≥ 2" with its own provider model would make
   §4.3 redundant — acceptable.

## 10. Decisions

Decided by the maintainer:

1. The repo name is **not** a verification of the server. Acceptance goes by structure; the
   name only picks a capability profile (§4.1).
2. **Scope is parity.** Printbuddy's own features are recorded (stage 6), not planned.
3. **The flavor is reported** in the bug-report header and in the usage counts.
4. **Providers without a real printer ship as experimental.** Klipper family and OctoPrint
   are tested against a real Moonraker / OctoPrint in Docker; PrusaLink, Prusa Connect and
   Elegoo SDCP only against the app's reading of Printbuddy's provider code, which proves
   the app understands that reading, not that a real printer answers the same way.
5. **The manifest is authoritative for `printbuddy` and `other`** (§4.2, §8): the design
   that lets a third server or a larger drift cost nothing; the price is that a server
   that lies in its schema gets a control the server then refuses (the refusal latch still
   closes it).
6. **A hard 65 °C ceiling on a chamber target** derived from a non-Bambuddy server's
   schema (§4.2). Applied.
