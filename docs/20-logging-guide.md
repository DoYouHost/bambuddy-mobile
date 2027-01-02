# Instrumenting a feature for the diagnostic log

[10-diagnostics-log.md](10-diagnostics-log.md) is the policy: what the recorder keeps,
what it refuses, and why. This file is the other half — what *you* have to do
when you add a screen, a call, a notification or a background path, so that a
bug report filed against it still explains anything.

Most of it is automatic. The work is in the five places it is not.

## What you get for free

| lane | hook | you touch it when |
|---|---|---|
| `http` | `HttpProbe`, a dio interceptor wired into `createBareDio()` | the endpoint should also contribute a **sample** (§2) |
| `ws` | `lib/core/api/ws_client.dart` | a new frame field belongs to the printer, not the user (§6) |
| `ui` route | `GoRouter` observers in `lib/router.dart` — one `ModalObserver` per `Navigator`, root **and** every shell branch | you add a shell branch; without its own observer, sheets opened from that tab are not logged (§5) |
| `ui` tap | `InteractionProbe`, a global entry in `pointerRouter` resolved against the semantics tree | always — an untagged control records as `role=button` and nothing else (§1) |
| `err` | `ErrorProbe` (`app_diagnostics`) hooks `FlutterError.onError` and `PlatformDispatcher.instance.onError`; there is deliberately no guarded zone | never |

So a new screen that calls the existing API client already logs its navigation,
its requests and its crashes. What it does not log is which control the user
touched, whether a refusal reached them, and anything that happens in another
isolate.

## 1. Name every control

An identifier is `area.thing`: lowercase, dots, never localized, **no data in
it**. The area is a screen or a sheet (`inventory`, `spool_form`, `queue_edit`,
`printer_files`, `setup`). All rows of a list share one id — `inventory.spool`,
not `inventory.spool.42`; which row it was is not what a report needs. A third
level is for buttons inside a dialog (`swatch_delete.confirm`) or menu entries
(`stats.range.month`).

Ids are **wire values**. The summarizing Action groups by them, so renaming one
breaks logs already sitting in an issue. Pick the name once.

Never interpolate: `'card.$name'` is not caught by anything. The redactor
deliberately leaves an `id` alone when it has the shape `\w+(\.\w+)*` — a server
named `printer` was otherwise turning `setup.demo` into `setup.[HOST]` — which
means an interpolated file name would ship intact.

| situation | how |
|---|---|
| ordinary widget | `logTag('area.thing', widget)` or `widget.tagged('area.thing')` (postfix, for long trees where wrapping would re-indent) |
| confirmation dialog | `confirmDialog(context, id: 'area.what_it_confirms_confirm', …)` names both buttons |
| `PopupMenuItem` | cannot be wrapped (`Semantics` is not a `PopupMenuEntry`) — the tag goes on its `child:` |
| hand-built `AppBar` (camera, G-code, QR) | `loggedAppBar(AppBar(…))` from `dash_kit`, or the back button is nameless |
| you also need an a11y label | `Semantics(identifier: …, label: …)` directly — the scanner understands it |
| the control is one of a set and currently the chosen one | `logTag(id, w, selected: …)` / `.tagged(id, selected: …)` — **not** a `Semantics(selected:)` wrapper of its own |
| filament material | `logTagMaterial` / `.taggedMaterial` — the one on-screen value allowed into a log, and only from `FilamentMaterial.known` |

**A11y state belongs on the tagged node, not beside it.** A segment or a preset
chip says which one is current by its fill alone, so it needs
`SemanticsFlag.isSelected` — and that flag has to sit on the *same* node as the
identifier. Measured, not assumed: `Semantics(selected: …)` wrapped around a
tagged control annotates a different node, and the reader is told nothing at all
while the id moves. Hence the parameter on `logTag`. Nothing about the state
reaches the log; the probe reads the identifier only. `MergeSemantics` is safe
next to this — a merged node carries the identifier of the control inside it,
and the probe stops at a merged subtree by design. Both facts are pinned in
`interaction_probe_test.dart` — the one in `app_diagnostics`, which is where the
probe now lives.

**A shared widget must not tag itself.** A control used from several places takes
its `id` as a **required parameter** from the call site; a tag written into its
`build` makes every use report under the first one's name. Really happened: "Off"
and "Apply" in the temperature sheet both logged `temperature.apply`, so the log
claimed the user applied a temperature they had switched off. A required
parameter is what stops the compiler from letting the next nameless call site
through. When several tiles of one kind exist (nozzle / nozzle 2 / bed, three
fans), the **server's own key** goes into the id: `printer.temperature_nozzle_2`,
`printer.fan_aux` — the same vocabulary as the WS frame.

The server page and its sheets log under `server` (`server.address_local`,
`server.network_remove`), the same steps during setup under `setup`. The switcher logs under `drawer`
(`drawer.switcher`, `drawer.server_select`), the list under `app_settings`
(`app_settings.server_open`): one id for every server, as a name or an id of one would
say whose it is. No id, and no
record, carries an address or a Wi-Fi name.

Target state: `dart run app_guards:log_coverage` (or
`/log-coverage`) reports **zero** unnamed controls. More than before your change
is a regression.

## 2. Decide whether the endpoint is sampled

Every request records method, reduced path, status and duration. A **content**
endpoint also contributes its record count plus one record in full, because a
200 hiding twenty rows and a 200 with nothing in it look identical otherwise.

That list is `_sampledPaths` in `report_config.dart`, handed to the probe as
`bambuddyHttpProbe` — an **allowlist**, with `_neverSampled` (`token|api-keys`)
checked first (why: [10-diagnostics-log.md](10-diagnostics-log.md#what-never-enters-a-record)).
Add your route when "the screen is empty / shows the wrong thing" is a question
reports will ask about it. The probe itself is in `app_diagnostics` and samples
nothing until an app hands it this config.

If a route interpolates user text into the path, `loggablePath` masks the
segment. Do not add a special case for it: a test measures the rule against every
route in `Endpoints`.

## 3. Record the refusal the user was shown

`recordActionFailure` records that a failure was shown to the user (why it exists,
and what its fields mean: [10-diagnostics-log.md](10-diagnostics-log.md#what-stopped-somebody-app-action_failed)).
It is reached through the two shapes of caller:

- a screen holds a `BuildContext` → `showApiFailure(…, action: 'area.thing')`;
- a notifier does not → `ActionOutcome.failed(…, action: 'area.thing')`, worded
  later by a widget.

Pass `action:` in the `logTag` vocabulary — `action_tag_vocabulary_test.dart`
keeps the two in step. Pass `shown: false` where the message was built and then
not delivered (the screen was left while the request was in flight); absent means
it landed.

Do not move the recording into `localized` or into a constructor (reasons in the
policy doc, same section).

## 4. Notifications and background isolates

`showAlert` takes `event` and `printerId` as **required** parameters, so a new
notification cannot be added without a name in the log (an HMS `nid` is a
one-way hash, so the decorator could not work the printer out by itself). A
notification the app decides *not* to post records as `suppressed` with a reason
— and must collapse: one record for a run, not one per frame.

In a fresh isolate `DiagnosticRecorder.active` is null, and each isolate writes
its own file:

- **FGS** — a strict continuation of the UI stream (how the two merge:
  [10-diagnostics-log.md](10-diagnostics-log.md#streams-and-the-merge)). **No readable UI
  header ⇒ the isolate does not record at all.**
- **an isolate woken for one job** — the notification action engine
  (`handleMaintenanceAction`, `handleHmsAction`, `handleOutcomeAction`,
  registered in three isolates) and the watch-relay engine (`wear_relay_engine.dart`, started by
  `WearRelayListenerService` when the app's process is dead). One guard, not
  one per path: **call `startActionRecording()`** (`diagnostics_wiring.dart`,
  which is where this app's settings, keystore, redactor and ceiling are named)
  — it writes into
  the store that already exists where there is one, and otherwise opens a
  standalone `-act` stream for the caller to close. It cannot throw, which on
  these paths matters more than the record: the caller is carrying out the
  user's tap.

Two rules for anything you add on those paths: write the record **before** the
`await` that tears the isolate down (a closed `LogFileSink` drops lines
silently), and never let the recorder throw
([why](10-diagnostics-log.md#the-durable-mirror)).

### What the notification probe records, and why

`NotifProbe` (`lib/core/diagnostics/notif_probe.dart`) records what the
notification layer decided and what it decided *not* to do: the useful half is
usually a decision not to post, which by definition leaves no trace on the
device. Stateless and static like the other always-on probes, so an idle app pays
nothing and the fakes in tests stay silent. `title` and `body` never enter a
record, which is why `postError` logs the exception's *class*: the only strings in
scope there are the two we may not keep.

- **`withdrawn`** is an alert the app took back off the screen because it was no
  longer true (`nid` only): a gateway ending that recovered. Written before the
  call, like `posted`, so a vanished alert is not mistaken for a swipe.
- **`finishPhoto`** says what became of the finish photo attached to an archive.
  It is its own record, not a `NotifSkip`: the alert is already on screen, so this
  decides only whether a photo reached it, and every way that fails (no alert to
  update, swiped away, download failed) looks identical from outside.
- **`alarm`** says what the alarm decided for an event while the alarm is on:
  `ringing` (asked to ring, written before the answer, like `posted`), then `rang`
  with its `sound` (`player`, or `system` when Android refused the player the audio
  focus), or `refused` if nothing could ring (no host, or notifications off);
  `type_off` for an event cleared in the alarm settings; `outside_window`; or
  `ended_early` for a drying cycle stopped with time left.
  Nothing while the alarm is off, which is every install that never asked for it.
- **Which server.** `posted`, `withdrawn` and `alarm_stop` carry the id Android has:
  `nid ~/ 100000000` is the server's alert slot and the rest the band and row
  (`alertIdIn`). `finish_photo` has it without the slot. `ws` records have the slot as
  `srv` while the service watches several. Slot numbers say nothing about a server; its
  id, a digest of an address, stays out. The other `notif` records have `printer_id`
  alone, which two servers may share.
- **`alarm_stop`** and **`alarm_recover`** come from `PrintAlarm.kt`, which reports
  over the alarm channel to the newest engine serving it: the service's engine is
  torn down when the app comes back while the alarm still rings. `alarm_stop` carries
  the notification id (`nid`), `why` (`screen`, `notification`, `timeout`,
  `expired`, `removed` with its server), `rang_s` and `sound`, so "it rang for two seconds" reads as a tap or a
  dead sound. `alarm_recover` (warn) is a player that died mid-ring and the sound the
  alarm moved to. A stop with no engine alive is not recorded.
- **`primed`** is the baseline a fresh monitor latched from a printer's first
  frame. The background isolate is rebuilt on every entry into the background and a
  new monitor fires nothing from the first frame it sees (otherwise a print
  started an hour ago would announce itself as just begun). That silence is
  correct, invisible, and the answer to a whole class of "the app swallowed my
  notification". It is *not* a `suppressed`: at priming no event was evaluated, so
  calling it a suppression would describe a decision that never took place.
- **`openSession`** opens the lane with the state that decides everything else:
  which event types the user disabled, whether alerts are off wholesale, whether
  the OS permission is granted and how important the alerts channel is. One line
  instead of a record per suppressed event, and it works even when the recording
  covers none of the moments an alert was due (prints run for hours; a session is
  capped at `recordingLimit`). `permission` and `channelImportance` are injected so
  it is testable, and either may answer null, logged as an absent field rather than
  a guess. A granted permission with a muted channel is a real configuration and
  looks identical from `areNotificationsEnabled` alone.
- **`LoggingNotifications`** wraps the *outer* service in the foreground-service
  isolate, not the `LocalNotificationService` inside it: that isolate's
  `showOngoing` rewrites the service notification instead of delegating, so
  wrapping from underneath would miss it. It is one decorator rather than a log
  call at each site, so it cannot be forgotten in new code, and it is unused in the
  UI isolate, where the ongoing methods are no-ops and a record would be a
  fabrication.

### `startActionRecording` and the watch socket probe

`startActionRecording` is `startBackground` for an isolate woken to do one job and
gone a second later. Two of the three such paths are already recording, and there
the records land in the stream they belong to for free; `LogStream.action` is the
third one's stream, because `fgs` is the service's file for the same session and
two writers would tear it. It lives here, not in the package, because every
argument is bambuddy's own (settings repository, keystore, redactor, ceiling). **It
never throws**: the caller is carrying out the user's tap, and
`SettingsRepository.opened` alone is a platform read a locked keystore can fail.

`WsProbe` explains "the dashboard says Reconnecting and never stops": a 401
handshake, a failed token mint, a server that accepts the socket and sends
nothing, and a Wi-Fi roam leaving a half-open TCP all look identical from the UI,
and only the last is the app's own fault. It writes through
`DiagnosticRecorder.active` rather than holding a store, because a probe outlives
any recording and recordings routinely start mid-connection. `WsSessionListener`
tells it when a session opens and closes: it reports *changes*, so state left by
the previous session would make the next one's first frame read as "unchanged",
and it aggregates repeats, so a session closed without a flush loses the tail of
the socket's story. `_temperatures` logs every temperature the server sent under
its own name: the first version picked `nozzle`/`bed`/`chamber` and so logged
neither the targets (a bed target of zero mid-print explains a whole report on its
own) nor `nozzle_2`, half of what a dual-head X2D/H2D is doing.

### The service's lifecycle is one lane, written from two isolates

`LogSource` names the **subsystem, not the writer**, so everything about the
foreground service files under `fgs` — including the moments only the UI
can report, because they happen before the service exists or after it is gone.
The verbs say who acted:

| event | written by | means |
|---|---|---|
| `ui_start` | UI | the app went to the background and asked for the service; with `front` it came to the front and asked for one over the servers that are not selected |
| `ui_start_refused` | UI | it asked and Android said no, so nothing runs; `why` is the exception's name |
| `ui_stop` | UI | a running service was stopped because the app resumed |
| `ui_stop_survivor` | UI | a service that outlived the app it was started from was found running and stopped |
| `ui_stop_disabled` | UI | a running service was stopped because the user switched background monitoring off |
| `start` | service | the service's own start-up ran |
| `ui_stop_refused` | UI | the last server went and the platform would not stop the service |
| `all_muted` | service | every saved server's alerts are switched off, so it stopped itself |
| `addresses_unread` | service | a change of a server could not be read; it goes on as it was |
| `no_profile`, `start_failed`, `frame_dropped`, `attach`, `notification_dismissed`, `destroy` | service | see `print_monitor_task_handler.dart` |

`started` on `ui_start` is **not** a success flag. It mirrors
`BackgroundMonitor.start`: `true` = this pause actually started the service,
`false` = one was **already running**, which is the normal state after the user
has swiped the app away once and means the service never re-ran its start-up
and so knows nothing the app has decided since. A refusal is `ui_start_refused`;
before 2026-12-30 it was written as `started: true`.

The three `ui_stop*` verbs are written only when a service was really stopped,
never for having asked: with background monitoring switched off the app asks on
every resume, and recording the asking filled the lane with stops for a service
that had never run. That the app was paused or resumed is already in the log as
`lifecycle` in the `app` lane, so nothing is lost by staying quiet here.

`ui_start_refused`, or `ui_start` without a following `start`, is the report worth
opening: the UI asked and the service never came up.

A bug report filed before 2026-09-10 spells these `app` / `bg_service` with the
verb in an `action` field (`start`, `stop`, `stop_survivor`); search `bg_service`
for anything older.

## 5. Two traps in the navigation lane

Both are covered by tests; both were live bugs first.

- **The screen name comes from `router.state.matchedLocation`, not from
  `currentConfiguration.uri`.** Nearly every screen here opens with `context.push`,
  and the uri stays on the screen underneath — so the log names the wrong screen
  for exactly the navigation style the app uses.
- **One `NavigatorObserver` belongs to one `Navigator`.** Flutter asserts
  `observer.navigator == null`, so the root and every shell branch get their own
  `ModalObserver()`. Share one and the app crashes in debug; give the branches
  none and sheets opened from a tab are never logged.

## 6. Adding a field or a whole record

- **Whose is the value?** Everything the printer or the server owns goes in
  (states, stages, temperatures with targets, fans, slots, HMS codes, AMS). The
  user's own text — file, model, printer, spool and colour names — never does
  ([10-diagnostics-log.md](10-diagnostics-log.md#what-a-successful-answer-contributes)).
- **The field's name is behaviour.** `LogRedactor` blanks by key name (the list is
  split between `app_report_client`'s `LogRedactor` and this app's `_secretKey` in
  `report_config.dart`), so a boolean called `cookie` ships as `"[REDACTED]"`
  whatever it held. Name the flag beside the list (`binding`) and pin a test that
  it survives the redactor readably.
- **Collapse bursts into a count**, as `ErrorProbe`, `WsProbe` and
  `InteractionProbe` do ([why](10-diagnostics-log.md#repeats)).
- Use `LogStore.add(..., at:)` when the moment being recorded is not now — a
  button's handler runs before the probe sees the pointer lift, so a tap stamped
  at write time lands after the route change it caused.

## Before you ship

1. `flutter analyze`, and the tests of the files you touched and their neighbours.
2. `/log-coverage` → 0 gaps.
3. After bulk tagging, check **where** each tag landed: a misplaced `logTag`
   wraps a `ButtonStyle` or an `Icon` and still type-checks, so the analyzer says
   nothing. Same for `confirmDialog` — line the `id:` up against the `title:`,
   twice they were off by one and the log claimed the user had confirmed
   something else.
4. A live recording (the user runs it — see the run-app-emulator skill). Every
   `role` without an `id` is a control the scanner counted as covered on trust.
5. Read the report preview: no user text, no host, no key.

## Test patterns already in the repo

In **`app_diagnostics`**, for anything about the recorder itself:
`log_store_test` (ceilings), `log_file_sink_test` (store + sink on a temp dir),
`background_recording_test` (background stream, rejected headers, clock run
backwards), `log_merge_test` (`iso`, three-way merge), `http_probe_test`
(sampling rules as configuration).

Here, for anything that is a question about *this* app: `ws_probe_test`
(recorder with `resolveDirectory: () async => null`, plus the
`WsSessionListener` that opens and flushes it), `start_action_test`,
`redaction_lanes_test` and `log_redactor_test` (assertions against the **raw**
JSONL that a model or printer name appears nowhere), `notif_probe_test`
(suppression collapsing), `action_tag_vocabulary_test` (`action:` strings match
real tags), `http_probe_test` (bambuddy's own routes and payloads),
`log_wire_format_test` (the header keys the relay and every archived log
expect).
