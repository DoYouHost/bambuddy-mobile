# Queue, orders, pipelines and the slice screen

What the server does on these surfaces that the schema does not say. Billing's effect on
queue writes is in [40-billing.md](40-billing.md).

## The watch's queue

`lib/wear/screens/wear_queue_*.dart`, fed by `WatchQueueGateway`
([10-wear-relay.md](10-wear-relay.md)). It has the phone's list, reorder, start (printer
picker, filament mapping, plate question), the three removals with the same
questions, duplicate, resume after failure, and the history with remove and clear.
**Left on the phone on purpose** (the maintainer's call, 2026-11-30): the edit
form, bulk edit, queueing a history row again (it opens the print form) and the
G-code preview. The mapping screen matches with the same core functions as the
phone's sheet; from the queue neither offers "force colour match" nor changes a
rack position.

**Reorder is a long press and a drag** (picked over buttons and a move screen).
One recognizer serves the whole list: the curved list disposes rows it scrolls
away, and `ReorderableListView` cannot draw in it. At the face's edge
`EdgeDraggingAutoScroller` scrolls. A screen reader moves a row with the custom
actions "Move up" and "Move down". The 10 s poll waits while a row is lifted.

## Leaving the queue: three routes, not one

`print_queue.py` splits it, and each route refuses what the others handle. All three are
stable from `v0.1.2-bugfix` on, so none needs a version gate or a probe.

| Route | Accepts | Refusal (400) |
|---|---|---|
| `POST /queue/{id}/cancel` | `pending` only | `Cannot cancel item with status '<X>'` |
| `POST /queue/{id}/stop` | `printing` only | `Can only stop items that are printing, current status: '<X>'` |
| `DELETE /queue/{id}` | everything except `printing` | `Cannot delete item that is currently printing` |

`queueRemovalFor` (`lib/features/queue/queue_removal.dart`) maps a status to a route;
offering only one left a `printing` row with no way out (issue #35). All the refusals
read as one sentence, `queueRemovalStatusChanged`, because the user's remedy is the same:
the row changed under them, reload.

- The server sets `pending, printing, completed, failed, skipped, cancelled`. There is
  **no `paused`**: a paused print stays `printing` and the pause lives in the printer's
  state. The model tolerates `paused` and `scheduled` anyway, and neither may fall
  through to `delete`.
- `/stop` records the row as `cancelled` **whether or not the stop reached the
  printer**. With the printer offline it answers `Queue item cancelled (printer was
  offline)` and also closes the linked archive (server #2603). The UI words that case as
  "not shown as running" (`QueueRemoval.stopAbandoned`), never as "stopped".
- `dispatching_at` is not in the response schema, so a row mid-dispatch reads `pending`
  and `/cancel` works. That is the intended way out.
- An API key passes `require_ownership_permission` with scope `can_queue` and counts as
  `can_modify_all`, so a 400 here proves authorisation **succeeded**.

## The history: one page from the server, or everything from an older one

`GET /queue/history` (#2960) sorts (`sort_by` date/name/printer, `reverse`) and pages
on the server; `items` is the page followed by the other runs of the batches on it,
so a batch row still counts all of them. "Show more" asks for a longer first page,
as the web does, not the next one. An older server reads the path as
`/queue/{item_id}` and answers 422; `QueueRepository.fetchHistoryPage` then falls back
to the four `?status=` reads for good and the screen sorts and pages them itself
(`serverOrdered: false`), without asking again on a new order. Clearing follows the
same latch: `POST /queue/history/clear` once the route has answered, else one
`DELETE` per row. The contract test reads both generations and replays the clear
button's recorded write on `daily`.

## The queue's order: sort, shortest first and what runs next

The Queue tab's sort button copies the web's "Queued" header (`QueuePage.tsx`,
`pendingSortBy`): position, name, printer, schedule, print time, and a direction.
`lib/features/queue/queue_order.dart` holds it as pure functions.

- **Only the waiting jobs move**, each into the slot of the next waiting job in the
  new order. A printing, scheduled or paused row keeps its place. The sort is
  stable, so ties keep the server's order.
- **Print time puts a job with no time last in either direction** (a time of 0 is
  none, as on the web), so flipping it brings the longest jobs up and not the
  unknown ones. A job offered in versions is shown at its longest (#3823) but, for
  shortest-job-first, ordered by its shortest printable version
  (`schedulingPrintTime`, the scheduler's `_sjf_print_time`).
- **With `queue_shortest_first` on, the chosen sort is ignored** and the list is in
  the scheduler's order (`compareQueueOrder`: jumped jobs, then the shortest, then
  position, then id), as the web does since #3043. The sort button stays, greyed,
  and says why when tapped. The flag is read as a *value*: while `/settings` is out
  (and on a server without it) it reads as off, so the list follows the chosen sort.
  A session without `settings:read` takes it from `/settings/ui-flags` (the web's
  `useUiSettings`), through `settingsOrUiFlags`, the way the low-stock threshold does.
- **Dragging only means something in the server's own order**: position, ascending,
  shortest-first off. The web also offers it in "descending position", where a drop
  would be upside down, so this is stricter, and the handles go from the card in
  every other state.
- **"Start next" and the count follow the scheduler's order, never the order picked
  for reading** (`queuedInSchedulerOrder`). A sort changes what the list shows, not
  what runs.
- **A drag is followed by a re-read of the queue**: the rows keep their old
  `position` after an optimistic drop, and "position descending" and the shortest-first
  tie-break sort by it.
- The choice is kept in `queue.pending_sort_by` / `queue.pending_sort_asc`, as the
  History's is in `queue.history_sort_*`. An unknown value reads as the default.
- The demo's `queue_shortest_first` is off, or the sort and the handles would be
  unreachable there; the switch is on the queue settings screen.

A job offered in several versions shows its time as a button when a version has a
time (`QueueItem.alternativeTimes`, the web's `alternativeTimes`): it opens a sheet
with each model's time in the job's priority order, "—" for a version with none. The
web puts that list in a tooltip, which a phone has no hover for. The button is 48 dp
tall, so the facts line of such a card is taller than the others.

## A queue item's filament type and colour do not pair by index

`filament_type` and `filament_color` on a queue item are comma-joined lists the server
builds separately, and they diverge in both directions (the server paths are named in the
comment above `_requirements()` in `queue_edit_screen.dart`):

- the MQTT fallback (`main.py::_extract_filament_data_from_mqtt`) skips empty slots for
  types, and filters empty **colours** on the colour join alone, so a spool without an RFID
  colour shifts every later colour by one;
- the archive extractor deduplicates both lists independently, so two colours of one
  material give one type and two colours;
- the columns are capped (50 characters for types, 200 for colours).

Neither string says which slot a token belonged to, so the app cannot repair it. It pairs
by position, runs to the longer list, and shows an em dash for a slot with a colour and
no type. A shifted colour in the prefilled override is the known cost. Refusing to pair
whenever the lengths differ was rejected: a shortened list does not say where it was
shortened, so it would also blank rows that are right today. The real fix is server-side
(the same filter on both joins); it has not been reported upstream.

## The queue card

`lib/features/queue/queue_card.dart` draws a row; `queue_card_text.dart` its text,
`queue_filament_row.dart` the filaments, `queue_card_actions.dart` the three-dot menu.

- **One rule for position.** The drag handle, the picture and the menu are centred on
  the height of the card, whatever it holds. The text block (name, grey line, batch,
  filaments) is the only thing that decides that height. Earlier the handle sat at the
  top, the picture followed the header and the printing card had no handle, so pictures
  stood in two columns. `queue_screen_test.dart` ("where the handle, the picture and the
  menu stand") measures three cards of different height.
- **The slots stay.** The handle and the menu each have a 48 dp slot flush with the
  card's edge, the 24 dp glyph in its middle. The printing card keeps an empty handle
  slot, and a selection empties both slots instead of removing them, so no picture
  moves under the finger. On a 411 dp phone the text column is 221 dp wide.
- **From 150% text** the handle, the picture and the menu are a bar of their own, a
  fixed 48 dp on every card, and the text takes the card's width under it, starting on
  the picture's left edge. Measured in a mock-up with the real fonts, four cards took
  about 960 dp against about 1030 dp for one row with a three-line name; the bar costs
  height but keeps names whole.
- **A waiting job writes no status.** Every row in the queue is waiting, so the grey line
  starts with a status only when that is news: Printing, Paused, Scheduled, or a status
  this app does not know, in its colour. The Staged badge, the printer or target, the
  time and the slicer marker follow. A screen reader always hears the name and the
  status in one stop (`Hook, Waiting, A1 mini`).
- **The filaments are one capsule**, not one chip each: the colour discs side by side
  (at most six, each covering 30 % of the one before), then the materials counted
  (`PLA ×2 · PETG`) and the empty trays in the warning colour (`Empty ×2`). A row of six
  trays took three rows of chips. The tray, the spool and the colour name of each
  filament are in the spoken label (`A1 · PETG · Blue`), as the web's chips write them,
  but are no longer drawn. An empty tray is a ring in the warning colour, not the
  dashed one of the mock-up.

### Which filaments a row shows

`resolveQueueFilaments` (`lib/features/queue/queue_filaments.dart`) ports the web's
function of the same name in `QueuePage.tsx`. The plate metadata decides which slots
the job uses (`used_in_plate` and `used_grams > 0`), each slot's queue override
replaces only that slot (#3132), and where `ams_mapping` names a tray the row takes
the tray's live filament and label (`A1 · PETG · Blue`, which the capsule's spoken
label keeps). Before the plates arrive,
or for a file without them, the overrides and then the item's own colour stand in.

A mapped tray is flagged (a warning ring in the capsule, `Empty` counted, and
`A2 · Empty · White` spoken) only when the printer
**positively** reports it empty (`AmsTray.emptyKind` is `empty`): the scheduler
dispatches a stored mapping as-is, so a spool unloaded after queueing sends the job to
an empty slot. Offline, a unit gone, an external input (it sends no presence signal)
and a spool nobody named (#2527) say nothing.

While the job prints, a slot whose spool ran out shows the backup Filament Backup
moved it to (`backupTrays`): in the status's `tray_change_log` (`[[tray, layer], …]`,
absent on 1.2.5, which then shows the mapped tray as before) a tray the mapping does
not name, right after the one it took over from; a backup that runs out in turn hands
over again. A pending job ignores the log, which belongs to whatever prints now. The
server logs a swap at the layer it already holds, so a frame that carries the new tray
and a new layer together is logged at the old layer.

## Batch orders (`/orders`)

The screen lists `/queue/batches`: orders with per-plate targets and progress, and
groupings of queue items. `external_source` / `external_ref` exist for integrations (a
retried create from a shop connector gets 409); on a phone they are only a label on the
card. Which route arrived when is in [20-server-gates.md](20-server-gates.md) (`batchListing`,
`batchGrouping`, `batchOrders`); before 0.2.3 `/queue/batches` falls into
`GET /queue/{item_id}` and answers **422**.

- **Ownership answers 404, not 403.** Every batch write except `DELETE` is checked
  against the batch's owner and a stranger's batch is "not found" unless the caller holds
  `queue:update_all`; `DELETE` needs `queue:delete_all` for any batch. The 404's `detail`
  is dropped by `mapDioExceptionKeepingDetail`, so tell the cases apart by context
  (`ordersErrGone`), not by text.
- `POST /queue/batches` floors `quantity` at 1 even when it assigned nothing. Count the
  grouped items from `pending_count` + `printing_count`.
- A fulfilled order that is reopened flips straight back to `completed`
  (`refresh_batch_status`), so Reopen is offered only while `remaining_count > 0`.
- **Dispatch has no server-side guard against two concurrent requests**; a second one sent
  before the first commits counts the same owed runs and queues them twice.
  `ordersInFlightProvider` (app-wide, not per card, because a filter switch rebuilds the
  cards) is the only protection, and the edit form takes the same slot so nothing races
  its save.
- Dispatched clones lose their cost center: see
  [40-billing.md](40-billing.md#where-a-job-still-cannot-get-one).
- "Group as batch" lives here (the Orders screen's button), not in the queue's selection
  bar.

## Bulk edit and resume after failure

Bulk edit (`PATCH /queue/bulk`) and resume after failure
(`POST /queue/printer/{id}/resume`) are two routes the web's queue page uses. Neither
needs a version gate — bulk has been there since v0.1.x, resume since v0.2.4.8 — and
both sit behind `can_queue`, so an API key has them.

### Bulk edit

**The route answers 200 for work it did not do.** It changes `pending` rows and
only counts the rest (`print_queue.py::bulk_update_queue_items`): rows that are not
pending, rows a dispatch worker has claimed (`dispatching_at`, which the app cannot
see), rows the caller does not own without `queue:update_all`, and rows where
clearing `manual_start` needs a start right the caller lacks. The screen therefore
ends on `queueBulkSummary` — "updated N", then "skipped M" — never on a bare "done".

**A key that was not sent is not touched.** `QueueBulkChanges` carries thirteen
nullable settings, the same thirteen as the web's modal, and `toJson` leaves the
null ones out. The printer is the one three-way field (`kQueueUpdateUnset` leaves
it, `null` unassigns, an `int` assigns). `PrintQueueBulkUpdate` has no
`target_model`, so an "any X" item given a printer here keeps its model, where the
single edit clears it. The web behaves the same.

Where the app differs from the web, each follows the print form's own rule for the
same setting rather than the web modal:

- `auto` is a segment only on a tri-state server, and is **omitted** — never sent as
  a boolean — on an older one (`CalibrationOption.toWire`).
- "Ask for the outcome" is offered only where `queueOutcomeProvider` says the server
  reads it (an older server drops the field silently); the injection row only while
  the server holds snippets.
- There is no "no change" segment. A row with nothing picked is unchanged, and
  tapping the picked value again puts it back: a fourth segment would not fit a
  360 dp screen in every shipped language, and a dash has no accessible name.
- Segment order is Auto / On / Off, as in `QueueCalibrationRow`.

**Selection** is a provider (`queueSelectionProvider`), not the screen's state: the
cards that draw it are rebuilt by every poll. Long press starts it (the archive's
gesture) and only a `pending` row can be picked. An item that stops being pending
leaves the selection by itself, or the count in the bar would promise more than the
route can change. The selection is dropped only after a successful apply, so a
refused edit can be corrected and sent again.

Not built: the web's selection bar also has "Cancel selected" (ask before adding it).
"Group as batch" exists, but on the Orders screen, not in the selection bar
([Batch orders](#batch-orders-orders)).

### Resume after failure

A job queued with `require_previous_success` is skipped when the print before it
fails, with `error_message == 'Previous print failed or was aborted'`
(`kPreviousFailureGate`; the scheduler writes it and the resume route restores by
the same exact comparison). Any other skip reason keeps its own handling.

**The banner needs a request of its own.** The queue the app shows is
`pending` + `printing` (`QueueRepository.fetchActive`), so a skipped row is not in
it. `queueSkippedProvider` asks `GET /queue/?status=skipped`, is reloaded by every
`QueueNotifier.refresh`, and answers nothing for a user without `queue:update_all`
— the route's own requirement and the web's — so the request is not made for them.
`gateBlockedPrinters` is the web's grouping: per printer, by name, skipped rows
with no printer ignored.

Resume goes through plain `guard`, not `guardKeepingDetail`: that keeps `detail` for 400
and 422 only, and this route's refusals are a 403 and a 404.

The route is idempotent: a second call returns zeros. `acknowledged` counts the
failed prints that stopped holding the gate, `restored` the jobs that are `pending`
again; the toast reads `restored`.

Testing: the contract test checks the shape, the 403 for `update_own`, the 404 for a
missing printer and the idempotence, but cannot create a real gate — that needs the
scheduler to skip a job behind a print that fails over FTP. The demo seeds one on the
P1S (items 104–106) so the banner can be seen and the route exercised.

**An "any model" job is not skipped, it waits.** The scheduler passes over a printer
of the model whose last print failed and tries the next; when every free one is
held, the job stays `pending` with `waiting_reason == kModelGateWaitReason`
(`MODEL_GATE_WAIT_REASON`). It never reaches `queueSkippedProvider`, so
`gateBlockedModels` reads the active queue instead — the web's branches: pending, no
printer, a target model, that exact reason. Its banner calls
`POST /queue/model/{model}/resume`, which acknowledges the failures on every printer
of the model the caller may use and restores nothing; the toast is the plain "Queue
resumed". A server older than the route never writes the reason, so the banner and
the route arrive together. The demo's item 108 (any P1S) waits behind the same failed
print; the contract test replays the banner's recorded write on the seeded X1C.

## Clears its plate (server 1.3.3, #3576)

A job, a library file or an archive that clears its own plate (a plate-swap rig) skips
the plate-clear confirmation after it. Gate and facts: `20-server-gates.md`
(`clearsPlate`), `10-server-contract-traps.md`. What the screens do, and why:

- **The queue row wears an icon, not a word.** The grey facts line is `monoLabel`,
  two lines at most with an ellipsis, and the text column is 170 dp at 100%: a fact
  added at the end is the first one cut, and a longer line is a longer card. The icon
  (`layers_clear_outlined`, the plate-clear banner's) goes at the *start* of the line,
  green; a pending job whose alternatives differ wears it dimmed, and the spoken line
  says "on some printers". It costs 16 dp of the line's width.
- **The print form has one row, the last of When to print**, a checkbox row like the
  other flags, because that card is always open and Print Options is closed. It starts
  from what the file, archive or job says and is **sent only once touched**: untouched,
  the server takes each file's own flag, which a value copied from one file must never
  override. An edit sends it only when it changed. A job with printer alternatives has
  no row (the web hides it too): one switch cannot speak for files that differ, and a
  cross-model job is queued from the file manager with no form at all.
- **Locked without `printers:clear_plate`**, unless the value is already on: the server
  refuses switching it **on** with a 403, and a job that already has it may be switched
  off and back on (the web's `clearsPlateLocked`). In the bulk edit the whole row is shut,
  since the server refuses the whole call.
- **The file's flag** is a switch in the file details screen and a question between the
  pick and the upload (a small dialog, shown only where the server serves the flag), as
  the web has it in its details window and its upload window.
- **A requeue from the history reads the file's or archive's flag as it is now**, not
  what the old job ran with: the server applies the source's own when the form sends
  none, so the switch's first look, and the permission lock that follows from it, have to
  be that value (an unreadable source shows it off; the server still decides).

## To do (server 1.3.3, #3615)

`GET /queue/todo`: what the waiting jobs need a person for, by printer or by model.
Gate and the 422 trap: `20-server-gates.md` (`queueTodo`). The screen, and why:

- **A third tab of the Queue screen**, as the web has it (its tab, and a nav launcher the
  app does not copy: the tab bar is where the app keeps a screen's views). It is there on
  a server that has the route, with the count of **entries** (not jobs) beside the label
  in one `Row`; `QueueTodoView` is its body.
- **The bar scrolls only when the labels need it.** Three equal tabs give a label a third
  of the width less 32 dp of padding; "History", or "Do zrobienia" with a count, does not
  fit that at a large text size. `_tabsFit` measures the three labels (with the count's
  pill) against that room and makes the bar scrollable only when one would be cut; with
  two tabs nothing changes. Never `TabAlignment.fill` on a bar that scrolls.
- **The tab appears and goes while the screen is open** (the route answers a no, the
  server is changed), so the `TabController` is made again with the index kept; hence
  `TickerMixin` and not the single-ticker one, and the old controller is disposed after
  the frame. A crash there is what `queue_todo_screen_test.dart` pins.
- **The list follows the queue.** `queueTodoProvider` is read only while the screen
  shows it and is reloaded by `QueueNotifier.refresh()` (so by the 10 s poll, a pull, and
  every action that refreshes the queue), and by a plate changer moving. A failed reload
  keeps the list. It has no timer of its own.
- **Three kinds have a button that does it here**, with the web's permissions: confirm the
  plate and refill a changer (the same functions as the printer card, shut without
  `printers:clear_plate`), start a staged job (the queue's own `startQueueItem`, which
  needs the job in the queue the app holds, and the server's `can_start`). Sensor, power
  and filament entries say what to do and where. There is **no "open printer" link**: no
  screen scrolls to a printer card, so a link would land on the top of the dashboard.
- **A model group** ("Any X1C") names the printers where loading lets its jobs start; a
  group the server named nothing for is "Any printer". A short spool is "replace", and
  its tray is named as the mapping dialog names it ("A2"), with the grams the server
  sent.

## Duplicate (server 1.3.3)

A row's ⋮ menu and the selection bar (`mayDuplicateQueueProvider`: the gate row
`queueDuplicate` and `queue:create`) send `POST /queue/duplicate`; the entry is
absent, not greyed as on the web, where it cannot work. The row offers it for what
`QueueItem.canDuplicate` allows (queued or printing, not a printer-card upload), the bar
sends the whole selection (and shows only while something picked can be copied; a user with `queue:create` alone can still pick, as on the web) and the notifier counts what it left out with what the server
skipped. A selection holds queued jobs only, so a printing job is copied from its own row.
`QueueNotifier.duplicating` drops a second tap while a request is in flight: two taps
would add two sets of copies. The picks clear after a bulk copy that made one and stay after a refusal or a copy of none.
The bar's write is recorded in `test/fixtures/sent/queue_duplicate.json` and replayed by
the contract test.

## Slicer pipelines

The routes are `/slicer-pipelines` and `/pipeline-runs`. Presence and permission are
**observed, not versioned**: every pipeline route landed in one server commit and first
shipped as 0.2.4.9, before the renumbering to 1.2.5, so a threshold in either scheme is
wrong for the other. The wire schemas (`schemas/slicer_pipeline.py`,
`schemas/pipeline_run.py`) have no per-version differences the app handles, so
compatibility is only "the routes exist" plus "this session may use them". What a key can
do is in [20-api-keys-and-settings.md](20-api-keys-and-settings.md#pipelines).

`PipelinesRepository` holds **three** latches, not one, because a refusal to author is the
normal state of a key session and must not take the rest away:

| Latch | Provider | Settled by |
|---|---|---|
| `readCapability` | `pipelinesSupportedProvider` | the list route (a probe, warmed at start); owns *presence* |
| `runCapability` | `canRunPipelinesProvider` | a 403 on run, cancel or retry |
| `writeCapability` | `canWritePipelinesProvider` | a 403 on create, update, delete or clear |

`canRun` and `canWrite` are "supported **and** their own latch". The pipelines probe races
`/auth/me`: a session without `pipelines:read` sends one probe and meets a 403 before its
permission is known. That is accepted, since waiting would serialise two round trips in
front of the drawer entry.

### Runs: the socket covers slicing only

`pipeline_run_updated` is sent from `routes/pipeline_runs.py` at five transitions: run
created, `slicing`, a failed slice, `dispatching`, and `POST /{id}/cancel`.
`print_scheduler.py` never touches a `PipelineRun`: when a print starts, finishes or
fails, only the `PrintQueueItem` changes. Past `dispatching` the run's status and its
`copies_*` counters exist **only as a roll-up computed on each GET** (`_materialise_run`),
and the event goes to `broadcast_to_user(run.created_by)`, so a session hears only about
runs it started (an install without auth has no `created_by` and broadcasts globally).

Consequences:

- The runs screen's 4 s poll (`pipeline_runs_screen.dart`) is **not** a redundancy to
  remove when the socket is healthy; without it a run stays on `dispatching` forever. It
  runs only while a run is non-terminal and the app is in the foreground.
- `?status=` filters the stored SQL column, i.e. the snapshot, not the roll-up. The filter
  sheet says so.

## The slice screen

- **A refused `POST …/slice` needs two things to reach the user.** The route answers 400
  for three different reasons (a STEP file, a wrong format, an archive without a retained
  model), and `guardKeepingDetail` (used by `SlicerRepository._enqueue`) keeps the
  `detail`. That alone changes nothing on screen; see
  [10-server-contract-traps.md](10-server-contract-traps.md#a-400s-detail-takes-two-halves).
  The rules are `sliceRefusalMessage` in `slice_screen.dart`.
- Rule order is load-bearing: `must be stl` comes **before** `step`, because the
  archive route's format refusal reads "must be STL, 3MF, or STEP" and names STEP without
  being about it (`slice_refusal_test.dart` covers it).
- `guard_nozzle_class_reslice` is a no-op on the server (kept "for call-site
  compatibility"); cross-class conversion runs as a two-pass conversion in
  `_run_slicer_with_fallback`. There is no 400 to word.
- A refusal that happens **during** the slice is not a 400: it sits on the job as
  `error_detail` and the progress dialog already shows it.
- **Preset filtering follows the web.** Process and filament presets are filtered with
  `presetCompatibility` (`lib/core/slicer/preset_compatibility.dart`, a port of the web's
  `slicerPrinterMatch.ts`) with no exemption for imported presets, and an empty result
  falls back to the whole list (web #2982: a wrong preset can be changed, an empty list
  cannot). The owned-fleet printer filter goes through the model registry
  (`isConnectedModelPreset`), not a token match: a fleet stored as codes (`X1C`) never
  matched "X1 Carbon" by token. A printer change keeps the filament picks the new printer
  can still use (web #1325).
- The one place it still differs on purpose: the filament sheet's model chips use
  `presetFitsPrinterModel`, a user-chosen facet with no web counterpart.

### Mixed filaments (#3901, #3919)

A Bambu Studio colour-mixing project has "mixed filaments": project slots nothing is ever
loaded for, printed by alternating thin layers of two or more physical filaments. The form
lists them under the filament rows (`slice_mixed_section.dart`), a tap on a row opens the
tuning sheet (`slice_mix_sheet.dart`), and `mixed_edits` goes in the request. The rules are
pure and tested in `lib/core/slicer/mixed_filaments.dart`; they are the web's
(`SliceModal.tsx`, `MixEditor.tsx`, `utils/mixedFilaments.ts`), branch by branch.

- **There is no version gate.** The data decides: a server before #3901 sends no
  `mixed_filaments` and no `variable_layer_height` (`MixedPlan.none`), so no section is drawn
  and nothing is sent. One read serves both the slots and the mixes
  (`filamentRequirementsBodyProvider`).
- **A mix is never a slot.** It gets no preset and no tray; `filament_presets` stays one per
  physical filament, which is what the sidecar counts. A request with more presets than the
  project has physical filaments fails in Bambu Studio with a count mismatch.
- **The server applies the edits inside the slice job**, not in the request. A mix it
  cannot apply (not a mix, the wrong number of shares, shares that do not add up to 1, a
  share of 0, a range with an end outside (0, 1), a ratio on a gradient or a range on a plain
  mix) is a `202` followed by a failed job whose `error_detail` says why; the progress
  dialog shows it. The sheet cannot produce one: shares are whole percents of at least 1 that
  always add up to 100, a gradient's ends are 1 to 99.
- **The colour of an edited mix is Studio's.** The server stores `color` as the mix's
  `filament_colour`, so a tuned mix is coloured the way Studio would colour it: the measured
  blends of `standard_color_recipes.json`, else the FilamentMixer polynomial. `mix_color.dart`
  is the port, `mix_color_test.dart` replays what the web's own code answers on the same assets
  (`test/fixtures/mix_color_vectors.json`, made under node; `assets/slicer/PROVENANCE` says
  where the assets come from and under which licence). Single precision for `t` is kept as in
  the web, though no input of 60 000 random ones changed an answer by it.
- **A recoloured component resends its mixes.** When the spool picked for a physical row is
  not the project's colour, every mix made of that row is sent with its own shares (or range)
  and the colour it now prints in, so the sliced file shows the mix as it will print. Not with
  "use the file's own settings", whose filaments are the project's: only the user's own edits
  go then. A gradient whose end is 0 or 1 is not resent (the server refuses such a range).
- **The sublayer note.** A gradient prints as alternating 50/50 layers unless
  `enable_mixed_color_sublayer` is on, so the form says so and offers "Turn it on", which sets
  the process option like the settings screen would (it was re-vendored into
  `assets/slicer/process-schema.json` for this). The web also reads the file's own value; the
  form does not, so neither this note nor the variable-layer-height one is made when the
  file's own settings are sliced. "Turn it on" is offered only where the form can send the
  option (the process schema and the preset's values are in); without them no override goes
  out, and the button would only clear the note.
- **OrcaSlicer cannot slice a mix**, and the server refuses the whole project. With
  `preferred_slicer == orcaslicer` and a mix anywhere in the project (`has_mixed_filaments`
  of the plates list) the form says so, the rows are for reading, and Slice is off.
- **Edits are dialog state.** Never stored, dropped with the plate they were made for; with
  every plate sliced the list is the union of all plates' mixes, each marked as printed (the
  web keeps the picked plate's "not used" for a mix another plate prints, which also hides
  the sublayer note).
- Not done: the watch's slice screen.

### Filament settings per slot (#3878)

Each filament row the plate prints has a button after the preset's own target
(`slice_screen.dart`, `_slotTile`); it opens a sheet (`slice_filament_settings_sheet.dart`)
with five fields: nozzle temperature, nozzle temperature of the first layer, flow ratio,
retraction length and maximum volumetric speed. The rules and the request are pure and tested
in `lib/core/slicer/filament_settings.dart`; the web's are `SliceFilamentSettings.tsx` and
`utils/filamentSettingOverrides.ts`. The gate and what the server does are in
`20-server-gates.md` (`sliceFilamentSettings`).

- **Two targets in one row.** The row picks the preset as it always did; the button after the
  divider sets the slot's values. A row nothing prints with has no button (it takes a used
  slot's profile on the server), and neither has any row while "use the file's own settings"
  is on: the server loads no filament profile then. Its number is the count of what the slot
  carries, the file's ticked values included.
- **Used is the web's rule.** A slot is skipped only when the server really told used from
  unused **and** no process setting prints with it: a support or interface filament while
  supports are on, or a region filament (`processFilamentSlots`, a port of the web's, over
  the preset's values with the user's edits on top). The same rule marks a row "not used by
  this plate" and decides which slots the nozzle sheet lists, so a support filament the plate's
  G-code does not name is no longer called unused.
- **An empty field is the preset's.** Only non-blank text is sent, as the text typed (a comma
  is read as the decimal point, since a phone's number keyboard has one), and slots after the
  last one with something are dropped, so an untouched form sends nothing new. A slot's list
  entries before it are `{}` / `[]`: the lists are positional like `filament_presets`.
- **From the file.** `design_filament_setting_overrides` of the plates read says, per project
  slot, which of the five the file's own filament changed and to what. A tick sends the name in
  `design_filament_setting_keys`; the server reads the value from the file, so a dual-nozzle
  file's value per variant lands in the same variant. A value typed beside a tick wins.
- **Save is blocked while a field is wrong** (not a number, not whole for a temperature, out of
  range), with the server's own limits in the message. The server would drop the value and cut
  without it, so a checked field is the only way to say so.
- **Dialog state.** Dropped with the plate it was set for; kept when "every plate" is toggled,
  because the rows are the same project slots.
