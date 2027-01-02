# Screens — the decisions behind the dashboard, maintenance, statistics, login and locations

One section per feature. What each does is in the code; this file keeps the decisions that
cannot be re-derived from it and the traps that cost a debugging session. Billing and
Finance have [their own file](40-billing.md), the single-printer controller
[another](30-single-printer-controller.md). Pixel arithmetic that the layout tests already
pin (tile widths, header gaps, measured card heights) is left to those tests.

## Dashboard: printer status and smart plugs

### Merging a frame never blanks a known value

`PrinterStatus.mergedWith(previous)` gives every field the new frame does not carry (`null`)
the last known value. REST and the WebSocket carry disjoint subsets, and before the socket
connects the only source is the five-second poll, whose snapshot of a booting printer is
partial. Overwriting would blank progress, temperatures and fans to "—" until the next poll.
A value that really changes always arrives non-null (`connected: false`, a fan at `0`), so
inheriting catches a missing field and never a change. `temperatures` merge per key.

**The one exception is `connected: false`.** The server keeps the last telemetry of a dropped
printer, so the frame still says "printing at 60 %". `_clearedIfOffline` drops the live state
(job, progress, temperatures, fans, light, door, speed) and keeps what survives a power-off:
identity and hardware, the AMS inventory, `hmsErrors` (so
[PrintMonitor](20-notification-rules.md) does not re-alert a known fault on reconnect) and
`awaitingPlateClear`. The last one is bambuddy's own database flag, not printer state, and the
control that releases it must stay reachable on a printer that switched itself off.

### The OFFLINE card

`PrinterCard` becomes one row when the status is missing or `connected != true`: a red
`wifi_off` tile (its name for a reader is "Printer offline"), the name, the smart plug and the
⋮ menu. No chip and no expand arrow, so it is the same whether the card was collapsed or not;
the expanded state survives and returns with the printer. The summary header counts only **connected** printers as printing.

The collapse is debounced by `OfflineDebounce` (`lib/core/printers/offline_debounce.dart`,
15 s), shared with the offline alert so the card and the notification agree. `connected`
flickers: after power is cut at a plug the socket says `false` at once while the poll lane
still says `true`, so a naive card folded and unfolded every poll. Each fresh `connected: true`
cancels the countdown. Not debounced: a printer that is offline when the card first builds (it
is *adopted*, not an event) and the first frame after the line to the server came up
(`inTouchSince`). A frame with `connected == null` says nothing and is never read as offline.

### The card's ⋮ menu

Last in the header row (standard) or the tool row (dense): "Plate check", "Files on the printer"
and "Edit". It is where a per-printer action goes that has no tile, since neither layout has room
for another button. A session that may not edit printers (an API key) has only the files, so it
gets the files button itself and no menu; offline it gets nothing there.

### The plate check (`plate_detection_enabled`)

At print start the server compares a camera frame with up to five photos of the empty plate and
pauses the print when something lies on it. `PlateCheckScreen`, from the ⋮ menu, holds the
switch, a check on demand, the photos and the area that is compared. As on the web, opening it
lights the chamber and leaving it puts the light back.

- **Read the area from the check, not from the printer.** `plate_detection_roi` is saved but every
  server up to 1.4.2b1 answers `null` for it in the printer's row; `check-plate` answers the real
  one as `roi`.
- **Photo numbers move.** Deleting a photo, or taking a sixth (it silently replaces the oldest),
  renumbers the ones after it. No row acts until the list has been read again, or it would delete
  another photo.
- **`is_empty` is also true when the check did not run.** `needs_calibration` and `failure_reason`
  are read first; 1.2.5 has no `failure_reason`, and a missing picture stands in for it.
- **Two cameras (#3870)**: each has its own photos and its own area (`…_roi_birdseye`, dev only).
  The check says which camera it read, and the area is saved for that one. A photo without a
  camera is the chamber's.
- `plate_check_failed` (the check at print start could not run, and the print goes on) alerts
  under the "plate not empty" switch and id: one print start sends one of the two.
- `plate_check_contract_test.dart` checks real stills served by `tool/ci/fake_wled.py`.

### The Panda Breath (#1466)

A BIQU Panda Breath chamber heater bound to a printer arrives as `panda_breath` on its status.
The server writes the key into every status, `null` when no heater is bound, so the field is
replaced on each frame, never inherited. An older server sends no key, so no heater shows and
no gate is needed. The heater runs without the printer, so it outlives the OFFLINE collapse:
on a connected card it is the last tile of the temperature grid, on the collapsed card a row
with its own on/off switch — one place at a time, never both. A heater reported `online:
false` shows a dash and offers no controls. The sheet sends one change per request; a command
that goes through closes the sheet with "Sent" and the new state arrives with the next frame.
The server's `panda_breath_enabled` switch has no screen here: with it off the server sends
`null`.

### The temperature tiles (#74)

A tile names its sensor with a **pictogram** (`TempGlyph`, `assets/icons/temp_*.svg`), and the
heat state (orange heating or holding, blue cooling or off, from `TempReading.gaugeInk`) tints
**that pictogram only**; digits, setpoint and bar are neutral. The same rule holds in the
temperature sheet's header and on the controller's Heat cards (where the pictogram stands
beside the text name).

- **The air-duct mode is a drawing, not a colour**: waves (duct heating), a snowflake (cooling),
  an empty box (no duct mode). Shape carries the mode and colour the heat state, so neither
  rests on colour alone.
- **Two heads are the left and right letters, as the web writes them** (`NozzleBadge`,
  `PrintersPage.tsx`; `extruderLeftShort` / `extruderRightShort`, so L and P in Polish): the
  plain `nozzle` key is the left head, `nozzle_2` the right. A rack printer (H3C) shows the
  mounted nozzle's rack position beside the pictogram. The spoken name is the word ("Nozzle
  1", "Nozzle 2"), not the letter.
- **A row of three** only for exactly one nozzle and the bed with a chamber sensor or a Panda
  Breath (a P1S has no chamber sensor), no second head. `tempGridColumns` tries three, then
  two, then one, measured with the text scale, so a larger text size steps down by itself.
- **The Panda Breath has a pictogram** (`TempGlyph.panda`), grey while the server cannot reach
  it. **An unknown sensor keeps its text name** and the old colouring.

### A filament slot row (#64)

The material alone cannot tell slots apart (three white PLAs all read `PLA`), so a row
(`_FilamentRow`) leads with the slot's name and puts its colour on the line below. The slot
number sits inside the swatch, inked black or white by whichever has the higher contrast
(`_inkOn`): `ThemeData.estimateBrightnessForColor` switches only above luminance 0.34 while
contrast flips near 0.18, and of 26 typical filament colours it left 9 under 4.5:1.

- **Name**, first match wins: the preset bambuddy saved when the slot was configured
  (`GET /printers/{id}/slot-presets`, one request per card; only while
  `slotPresetDescribesTray` says it still describes the tray) → the spool assigned to the slot
  (`AssignedSpools.spoolOf`) → the server's name for the tray's filament id
  (`POST /cloud/filament-info`, the web's `cloudInfo`, `filamentNamesProvider`: "Bambu PETG HF"
  instead of "PETG") → `tray_sub_brands` → `tray_type`. Without a server name, for any reason,
  the last two. A spool the preset pushed out of the name gets a third line, so "Generic PLA"
  in a slot holding an eSun spool shows both.
- **Saving a preset** sends the slot's `tray_info_idx`; without it the server records none and a
  slot reconfigured on the printer keeps a name that no longer describes it.
- **Colour**: the spool's `color_name`, else the catalogue's name for the hex (the web uses the
  catalogue only; the spool's own name leads here because it is what the user wrote, and the
  queue's mapping sheet does the same).
- A slot is its tray id, not its place in the report (`AmsUnit.slotAt`, the web's
  `trayForSlot`): an AMS can report some trays or report them out of order, and the number,
  fill, name, preset and every action follow the id.
- The name is one line by decision (wrapped at 200 % text a row became a block with no
  hierarchy). A material chip was tried and dropped.

### Compact AMS tiles (PR #78)

The same slots as a grid of tiles, so a dual-nozzle machine's four AMS slots and two external
spools fit one row on a wide phone. `_CompactSlotTile` shows the material on the colour, the
slot number (or `L`/`R`, or `E` for an external spool on a single nozzle) in a pill on the
corner, and under it the colour's name, percent, grams and a bar. Its name is
`slotNaming(..., subBrandFirst: true).name` without the server's filament name: the printer's
`tray_sub_brands` leads, then the preset, the spool and the type, **read from the slot's
material on** (`fromMaterial`), so "Bambu PLA Matte" and "eSun PLA Matte" both read "PLA Matte"
with no list of brands. A name that does not hold the material, or reads "Support for PLA", is
kept whole. The row keeps the web's order and the brand, so the same slot reads "PLA Matte" in
the tile and "Bambu PLA Matte" in the row, the maintainer's choice
([the deviation](10-server-contract-traps.md#deliberate-deviations-from-the-web)). A compact
card does not ask the server for names at all.

- **Switching**: one app setting, `ams_view` (Settings, Dashboard: the detailed list, the tiles,
  the short tiles, with a drawn picture each; the list is the default, what every earlier
  version drew). A card has no switch of its own: the per-printer `compact_ams_printers` of an
  earlier version is forgotten, not read. An install with only the old on/off
  `compact_ams_layout` reads as tiles when it was on until it chooses; that key is read, never
  written. The choice governs all AMS units and external spools of every printer, a rack printer
  (H3C, P3C) included: its inputs wear the number of their hotend in the pill and sit under
  "External inputs" when they do not fit beside the AMS tiles.
- **The quick look**: while the slots are tiles, the first unit's header ends in a bare 48 dp
  icon (`printer.ams_quick_look`) that opens a popup nearly the size of the screen
  (`sheet.ams_quick_look`) with the printer's name, "Filament", an X (`ams_quick_look.close`,
  48 dp) and the detailed list of every unit and external spool (`_DetailsPanel(quickLook:
  true)`). The rows are the card's own, so a tap on a slot opens its sheet over the popup, and
  the popup reads the live status. One button per printer; the list view has none. **It costs
  27 dp where the unit has a drying control** (the readings drop to a line of their own on a
  411 dp phone).
- **Short tiles** are the dense card's tile on any card: the swatch is the height of its text,
  the colour's name is the tile's spoken label only (93 dp where the tile is 140 dp at four
  slots).
- **Rows** (`compactBlockLayout`, pure, tested over every width and text size): a visible tile
  is never narrower than 48 dp × the text scale plus a 4 dp gap. If AMS tiles and external
  spools fit one row they share it with no heading; otherwise the external group moves to rows
  of its own under "External spool". A group too long for one row splits equally (2 + 2, not
  3 + 1); only a single short row (under four tiles) is capped, at the slot of a row of four.
  The tile area is the phone minus 100 dp and a row of n tiles has n − 1 gaps (a gap per tile
  left a 411.43 dp phone 0.57 dp short, in two rows): six tiles need 408 dp, five 356, four 304
  at 100 % text.
- **Spools** ride on the printer's last AMS unit, so they can share its row; a last unit with no
  trays draws a dash and the spools get a block of their own.
- **Reading**: the tile is one merged node for a screen reader; the bar and the dash or question
  mark of a blank slot are outside it (its own "66 %" would be read twice, and "0 %" on a slot
  with no reading), and the caption says it in words.

### The dense card (`printer_card_layout`)

A second look for the printer card, chosen in Settings, Dashboard, as a pair of pictures
(`PrinterCardLayoutPicker`). The key is `printer_card_layout` (`standard` or `dense`); absent
or an unknown value reads as `standard`. It applies to every card; the offline and collapsed
cards are the same in both.

The goal is one fully expanded printer card on one screen: a printing demo X1C is 1213 dp
(standard, Details open) against 607 dp (dense), idle 1064 against 465. A 411 × 900 dp phone
leaves about **650 dp for the card** between the summary and the tab bar, so a printing X1C
fits with about 20 dp to spare and a second AMS unit does not; at 200 % text every card
scrolls. `printer_card_dense_test.dart` holds ceilings just above the measured numbers.

- **Header**: no status chip and no printer glyph beside the name; the *glyph is the state*:
  green when ready, green with a ring that fills as the print does while printing (amber and
  red mean pause and failure), amber paused, red `FAILED`. The state word is the glyph's
  spoken name (`_stateChipLabel`), so colour is never the only carrier. Firmware and total
  hours are one line under the name.
- **Print strip** (printing only, 126 dp against 181): the cover (48 dp) with the AI verdict as
  a round badge on its corner, the name over the bar with its percentage, Pause and Stop as
  48 dp icon buttons, and the meta row (time left, ETA, layers, next pause). The badge is the
  eye of `aiDetectionMetaItem` in the verdict's colour; a warning and a failure have an icon of
  their own, so colour is not all that tells them from "Safe". Its sentence is the badge's
  spoken name and what a tap shows. The badge is 24 dp inside a 48 dp target over the cover's
  corner, all within its stack's bounds (a hit test stops at the stack's edge). At a large text
  size the buttons drop under the rest; a session that may not control prints the reason in
  their place.
- **Temperatures**: four tiles are one row where the digits and pictogram fit, with no setpoint
  (a tap opens the sheet that has it); three tiles are the standard grid's row with setpoints.
- **Tools**: one row of 48 dp icon buttons, each opening what its tile or sheet opens on the
  standard card: light (a switch: state in the icon, `toggled` to a reader), fans (a sheet read
  from the live status, with an offline note if the printer goes away), move while idle or
  speed while printing, camera, skip objects while printing, the ⋮ menu. At most six (6 × 48 dp is
  288 of the 294 dp a 360 dp phone leaves), and the row wraps rather than shrink a target. A
  session that may not control keeps camera, fans and the menu, or the files button alone
  where it may not edit printers either.
- **Filament**: always shown, in a tighter frame, **in the app's AMS view, whatever it is** (the
  list stays the detailed list; the 650 dp budget is for short tiles, so tiles with names and
  the list scroll on a printing X1C — the user's choice to make, so the card does not override
  it). No "Filament" heading: the unit header says what the block is. The short tile has a
  swatch no taller than two lines of material and the pill, then percent, grams and bar; **the
  colour's name is not drawn** and is still the spoken label.
- **Footer**: Wi-Fi and the door, and the smart plug as a 48 dp button with its power draw
  (dimmed while it cannot be switched, an error border while it cannot be reached). The plug is
  not in the tool row, so that row is the same on every printer. A footer, tool row or filament
  block with nothing in it takes no room.

Deviation from the mock-up the maintainer approved: the mock had an Info icon as the sixth tool;
the real row has skip objects while printing, and firmware and hours moved under the name, so a
printing printer keeps all six within width.

### The movement sheet and its camera

The Details' Move tile opens the sheet. It shows the camera (`CameraPane`, 16:9) under the
title, and **the title with Home and the picture stay put while the controls scroll under
them**: a jog is never pressed without the head in view. Z sits beside the pad where the room
allows (`_buildPadAndZ`: 96 dp beside a 184 dp pad), under it on a narrow screen or above 130 %
text. The picture is never taller than 35 % of the screen (sideways on a phone a full-width 16:9
picture left the controls no room). Pinch zooms; the corner button opens the full-screen camera.
Opening the sheet starts the stream and closing ends it; the full-screen camera pauses the one
underneath (`MjpegView` out-of-sight rule).

### Nozzle figures (#1908)

A nozzle reports its wear, print time (`p_t`), status code, temperature rating and serial in
`nozzle_rack`; the web lists them in a hover card, a phone has no hover, so two taps open the
same rows (`NozzleFigures`, `printer_card_nozzle.dart`) in the web's order.

- **A rack chip opens a sheet** (`showNozzleSheet`); an empty dock is not a button. **A
  hotend's temperature sheet ends with a "Nozzle" section** (diameter, flow, wear, print
  time). The tile's hardware index is the entry's id: 0 is the right head (`nozzle_2`), 1 the
  left. A printer is dual when it reports `nozzle_2` **or** lists a non-empty id 1 (a frame can
  carry the list before the temperature); an empty entry proves nothing (argued from the H3C
  capture, not measured on a single-nozzle printer).
- **A figure the nozzle did not report is not a row**: a null print time is older firmware or a
  server before 1.3.1, and "0h" would say it never printed; a reported 0 is a row. Max temp 0
  and an empty serial are "not set".
- **Material and flow are ported from the web** (`nozzleMaterialOf` is `nozzleTypeName`,
  `nozzleFlowOf` is `normaliseFlow`), not from `highFlowFromCode`: a code naming no flow
  has no flow row where `highFlowFromCode` calls `HT01` standard to rule a queue pick in or out. Reads only, so an API key sees all of it (`PRINTERS_READ`).

### Smart plugs (`/api/v1/smart-plugs/`)

- `GET /smart-plugs/` lists plugs with `printer_id` (the plug-to-printer map), `enabled`,
  `last_state`, `show_on_printer_card`, `show_in_switchbar`; `GET /smart-plugs/{id}/status`
  returns `{state, reachable, device_name, energy}` (live watts are `energy.power`); `POST
  /smart-plugs/{id}/control` takes a JSON body `{"action": "on"|"off"|"toggle"}` (not a query
  string). A 403 means the key lacks the permission; the notifier keeps a sticky `forbidden`.
- **Plug state is not on the WebSocket.** `SmartPlugsNotifier` polls every 5 s
  (`smartPlugPollInterval`), paused in the background like the dashboard, with an optimistic
  toggle that rolls back.
- An **MQTT plug is monitor-only** (bambuddy subscribes and never publishes, so `control` answers
  400, `isMonitorOnly`); a Home Assistant `script.` entity runs rather than switches. The card's
  power button goes to the plug the server would call the printer's main plug
  (`SmartPlug.compareAsMainPlug`, a port of `_main_plug_rank`), not the first one listed (an
  exhaust fan is a plug too).

UI decisions, reached over several rounds; ask before changing them:
- The control is a **square icon button in the card's header row**, no text and no plug name
  (watts and state in the tooltip). Not a Switch, not a row under the controls.
- It stays visible **while the printer is OFFLINE**: remote power-on is how a sleeping printer
  is woken.
- It is disabled during a print (tooltip says why); switching goes through
  `confirmAndSwitchPlug`, which asks first and marks power-off as destructive (the printer card
  and the controller share it).
- **The watch follows the same rules** (`_plug` in `wear_printer_control_screen.dart`): a two-line
  button last under the actions, the second line the reading or the reason it is locked (no
  tooltip on a watch), and locked on a cached fleet frame like every watch command.
- The header's "N W" is the sum over every polled (enabled) plug, not just the card-visible ones.

Tests: a provider that polls needs an inert override (`_InertStatuses`, `_InertSmartPlugs` in
`test/helpers.dart`, applied by the shared harness), or the test hangs on the timer.

### AI failure detection (`/obico/printer-status`, `/octoeverywhere/printer-status`)

The server watches a print through the camera with Obico (#1546) or OctoEverywhere (#3169); here
the verdict is one item of the print panel's meta row
([ai_detection_item.dart](../lib/features/dashboard/widgets/ai_detection_item.dart)): an eye and
one word, in the class's colour. Read only.

- **Which provider answers is the web's rule** (`aiPrinterStatus`): OctoEverywhere when enabled,
  otherwise Obico (the server refuses to enable both). A server from before OctoEverywhere
  (1.2.5.7 and older) 404s that route and Obico answers alone; one from before Obico's
  `printer-status` (1.2.5, 1.2.5.1) 404s both and the card shows nothing
  (`AiDetectionRepository.fetch`).
- **A feed, not a `capabilityGate`**: the payload is the answer, and a 404 or 403 on either route
  reads as "nothing to show" (neither handler looks up a row by id).
- **`printers:read` is enough** (a key's `can_read_status`). Without `settings:read` the server
  withholds an error's reason (it can name a configured URL) and still sends the `error` class,
  so "Not checking" shows either way.
- **An unknown class is "Starting", never "Safe"**: collapsing everything that is not a failure
  into a green badge made a print nothing was looking at read as healthy (server #2952). Obico's
  score and OctoEverywhere's print quality are quoted only beside a verdict. The two providers
  are told apart by the `print_quality` key, as the web does (OctoEverywhere sends it null before
  its first result, Obico never sends it).
- **Polling follows what there is to see** (`aiDetectionProvider`): the print panels are its only
  watchers. Detection that is off is asked about once and again on regained contact and
  pull-to-refresh; detection that is on is re-read every 10 s while the app is foreground and the
  dashboard is the visible tab (`dashboardWatchedProvider`, outside the notifier, which comes and
  goes with the prints and, born on another tab, must start silent).
- **"Detection paused"** ([detection_pause.dart](../lib/features/camera/detection_pause.dart)): on a
  printer with two cameras (#3870) detection stops while the live view shows the one it does not
  read. The app works this out from the live camera and `detection_camera`, not from the server's
  `camera_not_live`, which follows a switch about 10 s late; the code alone reads as "Starting".
  A tap opens a sheet with two ways out: switch the live view back (`printers:control`) or read
  the live camera from now on (`printers:update`). An external camera never pauses it.
  `detection_camera` is a roster column, so a check that disagrees with the app's own answer
  re-reads the roster: somebody may have changed the camera.
- **Deviations from the web**: the pause is also said on the camera screen, where the switch that
  causes it is; no grey "Idle" badge between prints; no detail dialog for a verdict (a tap shows
  the badge's `title` sentence as a tooltip, which a screen reader says too); configuring a
  provider, its history and test-connection stay in the web UI; the collapsed card, controller and
  watch do not show it.
- `ai_detection_contract_test.dart` passes on 1.2.5.7 and dev 1.3.2b1; on 1.2.5 it runs only the
  test that the app reads nothing. No print reached the detection loop, so `per_printer` is
  checked against the shapes `get_per_printer` builds, not a live one.

### The plate changer (#3575) and where its count lives

A printer with a capacity set shows its count as a badge on the glyph square and refills from a
tap on that glyph; the last plate and an empty changer also raise one banner row. Nothing else is
added: the first mock-ups gave the count a line of its own or a chip in the header, and every
card grew (or lost its printer name at 200 % text). The glyph is the one place with room at every
text size.

- **The banner is the only height it may cost**, at the last plate and at zero.
  `plate_changer_card_test.dart` measures the card with and without a changer at 100, 150 and
  200 % in both looks. Its button drops under the copy when both do not fit on one line, measured
  with the button's own style (`40-conventions.md`, "Layout and widgets").
- **The collapsed card keeps the count on its glyph**, except where a fault or a waiting plate has
  taken the glyph for something that needs doing now.
- **The count follows `plate_changer_show_count`**, but an empty changer shows regardless, as the
  web does (the queue is held on it).
- **Refill only resets to full** (`10-server-contract-traps.md`), through the glyph, the banner and
  the edit screen: one confirmation, `refillPlateChanger`, and it takes `printers:clear_plate`
  as in the web: without it the count is shown and the three controls do nothing.

## Edit printer and printer locations

**Edit printer** is the web's form, `AddPrinterScreen(printer:)`, opened by a **long press on the
card's name**, hidden when `canUpdatePrintersProvider` is false (an API key never holds
`printers:update`). Rejected alternatives: an icon on the card, the locations screen, the server
settings hub.

The wear-cost field (cost per hour of printing, #694) is offered only when `GET /printers`
carries `wear_cost_per_hour` at all (`Printer.servesWearCost`): an older server would take it on a
`PATCH` and drop it. An observation of the answer, not a version row. The "most expensive" record
adds filament, energy and wear, as the web does.

**Locations** (`/locations`, server 1.2.6; gate in [20-server-gates.md](20-server-gates.md)) is
reached from the printer form: the location field is a combo of the managed names plus the names
printers already carry (free text allowed, the server adds it) with a "Manage locations" button
under it. There is deliberately no entry in the dashboard's filter sheet.

Deviations from the web kept on purpose:
- The locations screen's hide-empty and sort are not persisted (web: `localStorage`), while the
  dashboard's own filters, sort and folded sections are (`DashboardView`).
- The dashboard banner's "N printing" counts `PREPARE` and `PAUSE` as printing
  (`PrinterStatus.isPrinting`); the status filter's "printing" chip counts `RUNNING` only, with
  pausing in a bucket of its own and preparing in idle (`classifyPrinter`, the web's
  `classifyPrinterStatus`).
- That one classification (`lib/core/printers/printer_bucket.dart`) is also what the home-screen
  widgets (`WidgetStatus.keyFor`) and the watch (`wearStateOf`) name a printer by: a failed job is
  finished, a fault is error, an unreported connection is offline. What they do with a job
  follows `PrinterStatus.isJobActive`, not the bucket, so a printing machine with a fault keeps
  its Stop. Progress is `PrinterStatus.progressPercent` everywhere (the server sends a percentage,
  never a fraction).
- The web reverses location and model sections twice on a descending sort; the app reverses once.

## Maintenance

The Maintenance tab (fourth bottom-bar branch) is a **status view only**: per-printer overview,
progress bar, "Mark done" (resets the counter) and history. Everything configurable lives on
`/settings/maintenance` (gear in the app bar). That split is a maintainer decision; do not merge
settings back into the status screen.

Contract (`/api/v1/maintenance/*`):
- Used: `overview`, `printers/{id}`, `items/{id}/perform` (body `{notes}`), `items/{id}/history`,
  `items/{id}` (`PATCH`: `{enabled}` mutes, `{custom_interval_hours}` overrides the interval and
  `null` restores the default — the route applies exactly the fields sent), `types*` and
  `printers/{pid}/assign/{tid}`.
- `MaintenanceTypeCreate/Update`: `name`, `default_interval_hours >= 1`, `interval_type`
  `hours|days`, `icon`, `wiki_url`. **A custom type must be assigned to each printer** (`POST
  .../assign/{tid}`) or it never appears. `DELETE types/{id}` removes a custom type and only hides
  a system one; `POST types/restore-defaults` brings the hidden ones back.
- In `MaintenanceStatus`: `is_due`, `is_warning`, `hours_until_due` (negative = overdue),
  `interval_hours`, `hours_since_maintenance`.

**Icons** are bambuddy's Lucide names (`iconMap` in `MaintenancePage.tsx`), 21 of them;
`maintenance_icons.dart` maps each to a Material glyph and the picker keeps the web's order (keep
index parity when adding one). An unknown name falls back to a wrench.

**Due alerts.** `due` is computed by the server and is not in WebSocket frames, so
`MaintenanceMonitor` polls the overview over REST every 30 minutes (`_maintenanceCheckInterval`) in
the same foreground-service isolate as the other alerts
([10-foreground-service.md](10-foreground-service.md)). Already-notified item ids are kept in
SharedPreferences (`maintenance_notified_due_ids`), which survives an isolate restart and re-arms an
item once it stops being due. After every print `PrintMonitor` sends one summary reminder,
independent of the finish-alert preferences. The "Mark done" notification button runs in the
background through `handleMaintenanceAction` (how that isolate rebuilds its client and avoids
losing the dedup set: [10-notification-delivery.md](10-notification-delivery.md)).

**The log of resets (server 1.3.2, `maintenance_log_screen.dart`).** A history icon in the app bar
(gate `maintenanceLog`) opens `/maintenance/log`: one chip per printer, that printer's entries
newest first, 50 at a time. The last printer is kept (`maintenance_log_printer`); an id that is
gone falls back to the first, and a new server forgets it. **The printers are chips while they fit
in two rows and a select (`dashCombo`) once they would take a third** (`ChipsOrSelect`,
`lib/features/common/chips_or_select.dart`): a fleet of 20 was six rows at 100 % text. The edge is
measured from the real layout (the chips' runs after they are laid out), never from a count. Both
are built and laid out, only one is painted, hit-tested, read by a screen reader and reachable with
a keyboard (the other gets `ExcludeFocus` a frame later), so a finder that means the visible one
says `hitTestable()`. The ⋮ menu exports and cleans up this printer or all of them; a long press on
a row deletes it. Cleanup and delete need `maintenance:delete` (an API key's
`can_manage_maintenance`) and are absent without it. The cleanup offers 30, 90, 180 days and a year
and starts at the year, the age that takes the least. The CSV is small, so it goes through
`saveBytesToDevice`. The deleted entry's task keeps its last reset, which the confirmation says.
Recordings: `maintenance_log_cleanup` and `maintenance_log_delete_entry`, replayed by
`maintenance_log_contract_test.dart`.

## Server page

The drawer's "Server", or the server's row behind its "Servers" when several are saved
(`ServersScreen`, `lib/features/settings/server_screen.dart`, the widgets from
`app_server_ui`). Nothing of it is in App settings. It
takes a server id and edits that one without selecting it. It took over the certificate card, the gateway tile and the
drawer's "Change server"; the tour does not show it, as signing out would end the
tour's demo.

- **An address sheet edits a draft** (`AddressDraft`): certificates and gateway
  credential are written with the address by `ServerAddressesNotifier.saveAddress`,
  and dropped when the sheet is left. A write that fails puts the stored ones back.
- **The check presents the draft, not what is in force** (`tryAddress`), sends
  nothing of the sign-in, and the address it *reached* is the one saved: the
  selector refuses a local address that redirects. "Save anyway" is there for a
  server that is off, a certificate and a gateway; never for an address where
  something else answers, as the sign-in would be sent to it.
- **Edits are queued and computed from what the one before left**: two networks
  removed in a row are both gone.
- **Location is asked for in `HomeNetworkSteps` and nowhere else**: the current
  network, a typed one, and the page's own "Allow". Sent to the system settings, the
  person gets the network added on the way back. The page reads the network only
  with a local address and a home network to use it on.
- **"In use" and "not a home network" are said of the selected server only.** A
  missing background permission is said even while the local address is in use, as it
  then works on screen alone.
- **The name is saved once it is typed**, not per key: many providers watch the whole
  profile and would ask the server again.
- **The demo plays a local address in memory**: any address passes, nothing is sent
  there, and "in use" follows the phone's real Wi-Fi, which is how a store reviewer
  sees the feature.
- **Setup offers the local address and never forces it** (`LocalAddressScreen`), not
  for the demo and not to a server that has one. What is given there is saved right
  after the server.

## Several servers

One is selected; `lib/features/servers/` holds the switcher's and the list's side of it.

- **With one server nothing of this shows**: no chip, no list, no name. A server
  without a name is called by its host; equal hosts are told apart by the port, then
  the local address, then the whole address (`serverNames`).
- **The switch is told by the router** (`_BetweenServers`), whatever caused it: the
  drawer, a notification, a removal, a sign-in. It also clears the snacks, as an
  "undo" in one would act on the server left.
- **What is kept per server is dropped there** (`keepForServer`,
  `lib/core/kept_for_server.dart`): a Riverpod provider that is asked again goes on
  showing its last value, which would be the other server's. A provider that is not
  `autoDispose` must not watch one of these; `kept_for_server_test.dart` reads the
  source for it.
- **Adding is the setup screen pushed over the app** (`openAddServer`), so Back leaves
  everything as it was. It works on the draft's certificates
  (`setupTlsSlotProvider`), never on the selected server's.
- **A saved address is only opened, never signed in to again**: that server's own
  certificates win at its address, so what was just given would be ignored. The path
  counts, as two servers may share an origin: the second one then takes a copy of the
  first one's certificates and gateway credential, as TLS and a gateway see no path.
  The address a redirect leads to is checked too.
- **A session that ended is renewed in the same setup, not in "add" mode**, and the
  other servers are listed under the form: without them one dead session would lock
  the person out of all.

## Statistics

`lib/features/stats/`. Totals come from `GET /archives/stats`; the web's richer widgets (activity
heatmap, records, colours, usage over time, histograms) are computed in the app from the slim
archive list (`archiveSlimProvider`, same date filter), so no extra contract was needed. Charts use
`fl_chart`. Cost is a bare number: the contract carries no currency symbol. "Most expensive" is
filament + energy + wear, as the web's `RecordsWidget` adds it up.

**Navigation:** the bottom bar is full at five tabs, so an app-level screen goes in the dashboard
drawer (`_AppDrawer`), not on the bar.

**Trap — a blank screen with no error.** `Row(crossAxisAlignment: stretch)` directly in a vertical
`ListView` throws "RenderBox was not laid out" (unbounded cross axis), then a cascade of null-check
errors, and the whole screen renders empty. Wrap the row in `IntrinsicHeight`
(`statistics_screen.dart` does). The app has no custom `ErrorWidget.builder`, so the failure shows
**no red screen**, and its log appears under `flutter run` only, not in `adb logcat`.

## Two-factor login

A password login on an account with 2FA (TOTP, mailed code or backup code) answers `requires_2fa`
with a `pre_auth_token`, and `POST /auth/2fa/verify` finishes it (`lib/core/auth/two_factor.dart`,
`auth_service.dart`). Two things are invisible in the contract:

1. **The token is bound to an HttpOnly cookie, `2fa_challenge`** (`peek_pre_auth_token` in
   `mfa.py`). Dio has no cookie jar, so the app copies the cookie from the login response's
   `Set-Cookie` into a `Cookie` header on every `/2fa/*` call (`TwoFactorChallenge.cookieHeader`).
   Without it every correct code answers "Invalid or expired pre-auth token". A missing cookie on a
   token issued with a binding is the signature of a reverse proxy stripping `Set-Cookie`, which
   `AuthProbe` logs. `POST /2fa/email/send` also **consumes the token and returns a new one**: carry
   it forward (`withToken`), and keep the old one if the send failed.
2. **The token lives five minutes** (`PRE_AUTH_TOKEN_TTL`) and the body never says so, so the
   controller counts down itself from the moment the answer arrived (`TwoFactorChallenge.lifetime`),
   later than the server started, so it never cuts a live challenge short.

Out of scope on purpose: OIDC (a browser and a redirect) and enabling or disabling 2FA from the
phone. A session with 2FA cannot be renewed in the background, so the password is **not remembered**
after such a login, and a silent re-login that meets `requires_2fa` stops trying, forgets the saved
credentials and raises the `twoFactorRequired` sign-in reason with its own message.

**A throwaway server to test any auth change:**

```sh
docker run -d --name bambuddy-2fa -p 8000:8000 -v ./data:/app/data ghcr.io/maziggy/bambuddy:latest
```

Run the setup wizard, enable authentication, turn on TOTP in Settings, and feed the base32 secret to
`oathtool --totp -b <secret>`. An Android emulator reaches the host at `10.0.2.2:8000`.

## Linked apps (`/api/v1/external-links/`)

The web sidebar's other apps (Bambuddy Orders, Spoolman, a wiki), with the count each app reports for
itself. One drawer tile, one screen, read only
([external_links_screen.dart](../lib/features/links/external_links_screen.dart)).

- **The write is not ours.** `PUT /external-links/badge` is for the app a link points at
  (`can_send_notifications`). Creating, editing and ordering a link are outside the API-key scope
  allowlist and stay in the web UI.
- **Reading is `external_links:read`, a key holds it as `can_read_status`.** The tile is gated on that
  permission and on the list being non-empty; a 403 or 404 on the list both read as "no links"
  (`ExternalLinksRepository.fetch`). A feed, not a `capabilityGate`: the screen needs the payload
  anyway, as Manyfold's tab does ([20-server-gates.md](20-server-gates.md)). `externalLinksProvider` is
  warmed by the shell so the tile is in the drawer's first frame, and re-read when the drawer opens.
- **A count is hidden at 0 and when absent**, capped at `99+`, as the web's sidebar does (`Layout.tsx`,
  `badge_count ?? 0`). The server drops a count ten minutes after its app last reported
  (`BADGE_FRESH_FOR`), so absent means "stopped reporting", not zero. The pill is amber; the drawer tile
  carries the sum.
- **Deviations from the web.** Every link opens in the browser (the web frames the ones with
  `open_in_new_tab` off). A link's Lucide icon name is not mapped; an uploaded picture is drawn through
  `MediaImage` and the name's first letter stands in while it loads or when it cannot be drawn (an SVG).
  Order is the server's `sort_order`.
- **A URL can carry a login** (`http://user:pass@host`). It is opened but never shown or logged:
  `ExternalLink.address` is host and port only. A scheme other than http(s) is refused by `openWebLink`
  before anything is launched.
- `external_links_contract_test.dart` passes on 1.2.5.7 and 1.3.1b1 and skips the badge half on the older
  one (only the newer has `badge_count` and `PUT /badge`).

## Bug report recording bar

The report feature is documented in [10-diagnostics-log.md](10-diagnostics-log.md) and
[20-logging-guide.md](20-logging-guide.md); the bar lives in the shared package `app_report_ui`
([10-dependency-upgrades.md](10-dependency-upgrades.md#shared-packages-app-shared)). One trap: it is placed
in `MaterialApp.builder`, **above the `Navigator`**, so there is no `Overlay` there and a `tooltip:` inside
it throws. Use a `Semantics` label, and in a test mount the widget through `builder:`, not `home:`.

## Printers that are not Bambus (Printbuddy)

The design is [20-printbuddy-support.md](20-printbuddy-support.md) (§4.3 for the traits). What a screen has
to know:

- **Ask `traitsOf(printer, status)`, never the model or the provider.** A control the route would answer
  with a bare 500 is not offered.
- **The camera is the web's rule** (a Bambu has its own, an Elegoo the stream it serves once connected, any
  other machine only the camera somebody set up: `Printer.hasExternalCamera`, the fact, never the URL, which
  the server returns with any `user:pass@`). A closed camera says "No camera is set up", not an error frame.
- **Layers and time are shown only when the machine reports them**: `PrinterStatus.reportsLayers` is
  `total_layers > 0`; a Klipper or OctoPrint with a file with no slicer metadata reports `0/0` and no time
  left, and the card shows the file and the percent alone.
- **A print under way has no plate to clear**, whatever `awaiting_plate_clear` says (a job started at the
  printer keeps the flag an earlier finish raised, `plate_clear.dart`).
- **The file manager adds Upload and Print** on a server with `files/upload` and `files/start`
  (`ServerFeature.printerFileUpload`) for providers whose client can; Delete is not offered on a Moonraker.

## The AMS drying sheet (#3892)

`printer_card_drying.dart`. Idle, it lists the dryer's slots with what the server's drying plan gives each
spool, then the filament, temperature and duration pickers (seeded from the plan) and a Start pinned under
the scroll (the plan adds about 250 dp, and at large text Start was the first thing to go). Running, it shows
the time left, the cycle's length and a bar (only when `dry_duration_hours` says how long: a cycle started at
the printer or before a server restart has the time alone), the readings, and Change | Stop.

- **The pickers' seed**: the plan's **inlet-safe** temperature, as auto-drying uses, not Studio's higher one
  (which needs filament ends pulled out of the AMS inlet; offered as an opt-in button). A picker the user has
  touched is not re-seeded by a plan that arrives late (`_edited`); Change clears them. A late presets table
  never undoes the plan: it is adopted, then the plan re-seeds the untouched pickers.
- **Folded slots**: one "3 spools" line until tapped; a tap on a row opens the same slot sheet as the filament
  list (not for a rack's bypass inlet).
- **Stop asks first** (`confirmDialog`): a cycle is hours of heating. **Restart** stops, waits up to 15 s for
  the AMS to report idle, and only then starts the new cycle; if it never does, nothing is started and the
  sheet says so. It runs on the handles taken before the first `await`, so closing the sheet mid-wait does not
  leave the dryer stopped and never restarted.
- **No plan, no change**: a server before the route, or a unit it does not know, gets the sheet as it was, no
  error line. A plan that fails says so under the slots and falls back to the material presets.
- **When the plan is asked again**: on every opening and when what it depends on changes (a tray, a spool
  assigned to a slot, a rack's external input, the printer starting to print: the plan is cooler while it
  does). A plan below the dryer's 45 °C floor is held to the floor, and a spool at the floor is not flagged as
  over it.
- **An AMS 3H that has not reported its dryer slots** says so and seeds no filament from the ambient slots.
- **Rotate spool during drying** is the web's switch: off by default, sent as `rotate_tray` only when on (every
  server that dries takes it, 1.2.5 included, so no gate), absent on an AMS 3H. A slot loaded to the toolhead
  locks the whole unit's spools (`amsHasLoadedTray`: a tray in state 11, the printer's active tray, a hotend's
  feed), so the switch is off with the reason under it, and a switch left on before a slot was loaded is not
  sent. Restart and a scheduled run carry it too; a restart decides at the moment it starts, since a spool fed
  to the toolhead during its wait locks the unit and the firmware refuses a start that turns them. A pull-out
  note offers only temperatures the dryer reaches. The contract stack has no dryer that can turn spools, so the
  request is recorded (`ams_drying_start_rotate.json`), not replayed.
- **Not built**: the assign dialog's rules for a tagged spool.

## External inputs: a name and a link (#3874)

A user can name each external spool input ("Feeder", "Dryer") and give it the address of the device that feeds
it. The name replaces the label the input has without one (the extruder, `Ext-n` on a rack printer, or
"External spool") wherever the input is named; nothing is added beside it. Gate and routes:
[20-server-gates.md](20-server-gates.md#externalslots--133-server-3874).

- **The detailed list** leads a named row with its name and puts what is in it on the second line
  (`PETG HF · Blue`), with a link icon after a name that has an address. The heading gets a pencil (48 dp) that
  opens the editor for every input (the web puts the name in the heading, which truncates on a phone; chosen on
  mock-ups).
- **The compact tiles keep their text** (a tile is 52 dp wide at 100 % text, no room for a name); the name is
  on the slot's sheet, which every tile opens. The short tiles have no text line at all.
- **The slot's sheet** names the slot in its subtitle, offers **Open <name>** when the input has a link that
  `safeExternalLink` accepts, and **Name and link** for a session that may edit printers. The sheet closes
  first, as the configuration sheet does.
- **The editor reads before it draws.** A form opened over names it could not read would save its untouched
  half as "empty" and clear a link nobody looked at, so it shows a retry instead. Save sends only the inputs
  that changed, one request each; a failure part way keeps the form open, and what was saved shows on the card.
- **Other places the name is used:** the queue's filament mapping and the controller's print screen
  (`mappingSlotLabel`), the spool's slot in the inventory and the reassign question (`assignmentSlotLabel`),
  the slicer's spool picker, the rack input chooser of the assign dialog. Not used: the to-do list's tray names
  (`queue_todo_text.dart`), the controller's own slot cards (L, R, `Ext-n`) and the watch.
