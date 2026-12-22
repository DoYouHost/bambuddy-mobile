# Screens — the decisions behind the dashboard, maintenance, statistics, login and locations

One section per feature. What each does is in the code; this file keeps the
decisions that cannot be re-derived from it and the traps that cost a debugging
session. Billing and Finance have [their own file](40-billing.md), the single-printer
controller [another](30-single-printer-controller.md).

## Dashboard: printer status and smart plugs

### Merging a frame never blanks a known value

`PrinterStatus.mergedWith(previous)` gives every field the new frame does not carry
(`null`) the last known value. REST and the WebSocket carry disjoint subsets, and
before the socket connects the only source is the five-second poll, whose snapshot
of a booting printer is partial. Overwriting would blank progress, temperatures and
fans to "—" and restore them on the next poll. A value that really changes always
arrives non-null (`connected: false`, a fan at `0`), so inheriting catches a missing
field and never a change. `temperatures` merge per key, so a sensor missing from a
frame keeps its tile.

**The one exception is `connected: false`.** The server keeps the last telemetry of
a dropped printer, so the frame still says "printing at 60 %". `_clearedIfOffline`
drops the live state (job, progress, temperatures, fans, light, door, speed) and
keeps what survives a power-off: identity and hardware, the AMS inventory, `hmsErrors`
(so [PrintMonitor](20-notification-rules.md) does not re-alert a known fault on
reconnect) and `awaitingPlateClear`. The last one is bambuddy's own database flag, not
printer state, and the control that releases it must stay reachable on a printer
that switched itself off.

### The OFFLINE card

`PrinterCard` collapses to a header (greyed icon, name, red OFFLINE chip) when the
status is missing or `connected != true`. The expanded state survives and returns
with the printer. The summary header counts only **connected** printers as printing.

The collapse is debounced by `OfflineDebounce` (`lib/core/printers/offline_debounce.dart`,
15 s), shared with the offline alert so the card and the notification agree.
`connected` flickers: after power is cut at a plug the socket says `false` at once
while the poll lane still says `true`, so a naive card folded and unfolded every
poll. Each fresh `connected: true` cancels the countdown. Not debounced: a printer
that is offline when the card first builds (it is *adopted*, not an event), and the
first frame after the line to the server came up (`inTouchSince`), where nothing
could contradict it. A frame with `connected == null` says nothing about
reachability and is never read as offline.

### The Panda Breath (#1466)

A BIQU Panda Breath chamber heater bound to a printer arrives as `panda_breath`
on its status. The server writes the key into every status, with `null` when no
heater is bound, so the field is replaced on each frame, never inherited. An older
server sends no key, so no heater shows and no `ServerFeature` gate is needed; the
`POST /printers/{id}/panda-breath` route arrived together with the field.

The heater runs without the printer, so it outlives the OFFLINE collapse. On a
connected card it is the last tile of the temperature grid, as on the web. On the
collapsed card the grid is gone, so it shows as a row with its own on/off switch.
It appears in one of the two places at a time, never both. A heater the server
reports `online: false` shows a dash, not its last reading, and offers no controls.
The sheet sends one change per request, as the route accepts. Like the web, a
command that goes through closes the sheet with "Sent", and the new state comes
with the next frame. The server's `panda_breath_enabled` switch has no screen in
the app: with it off, the server sends `null` and nothing shows.

### The temperature tiles (#74)

A tile names its sensor with a **pictogram** (`TempGlyph`, `assets/icons/temp_*.svg`) in place
of a word, and the heat state (orange: heating or holding, blue: cooling or off, from
`TempReading.gaugeInk`) tints **that pictogram only**. The digits, the setpoint and the bar are
neutral. The same rule holds in the temperature sheet's header and on the controller's Heat
and readings cards, where the pictogram stands beside the text name instead of replacing it.

- **The air-duct mode is a drawing, not a colour.** The chamber icon has three: waves (duct
  heating), a snowflake (cooling) and an empty box (a printer with no duct mode). That is the
  flame and snowflake that used to sit before the digits; with it gone the digits are the
  tile's widest part. Shape carries the mode and colour the heat state, so neither rests on
  colour alone, and the pictogram speaks both (`ctrlAirduct: ctrlAirductHeating`).
- **Two heads are the left and right letters, as the web writes them** (`NozzleBadge`,
  `PrintersPage.tsx`; here `extruderLeftShort` and `extruderRightShort`, so L and P in Polish):
  the plain `nozzle` key is the left head, `nozzle_2` the right. A rack printer (H3C) shows the
  mounted nozzle's rack position beside the pictogram; a single hotend shows nothing. The
  spoken name is the word, not the letter ("Nozzle 1" and "Nozzle 2", as on the controller),
  so a screen reader gets the same name a sighted reader gets from the letter.
- **A row of three** is taken only for exactly one nozzle and the bed, with a chamber
  sensor or with a Panda Breath (a P1S has no chamber sensor), and no second head.
  `tempGridColumns` tries three (8 dp padding, `compact`, setpoints kept), then two, then
  one, and takes the first where the digits and each tile's first line fit, measured with
  the text scale, so a larger text size steps down by itself. A chamber sensor and a Panda
  Breath together are four tiles, which never make a row.
- **The Panda Breath has a pictogram too** (`TempGlyph.panda`, an air-flow drawing), tinted by
  its heat state, grey while the server cannot reach it. Its sheet has it in the header.
- **A sensor the app does not know keeps its text name and the old colouring**: an unknown key
  has no drawing to put in its place.

### A filament slot row (#64)

The material alone cannot tell slots apart: most users load one material, and three
white PLAs all read `PLA`. A row (`_FilamentRow`) therefore leads with the slot's
name and puts its colour on the line below. The slot number sits inside the
swatch, inked black or white by whichever has the higher contrast (`_inkOn`):
`ThemeData.estimateBrightnessForColor` switches to black only above luminance
0.34, while contrast flips near 0.18, and of 26 typical filament colours it left 9
under 4.5:1, green and orange at 2.9:1.

- **Name**: the preset bambuddy saved when the slot was configured
  (`GET /printers/{id}/slot-presets`, one request per card, present on 1.2.5),
  as the web's slot card leads with it, but only while `slotPresetDescribesTray`
  says it still describes the tray; else the spool assigned to the slot
  (`AssignedSpools.spoolOf`, the chain of `fillOf` without its weight conditions,
  so a spool with no label weight still names it), else **the server's name for the
  tray's filament id** (`POST /cloud/filament-info`, the web's `cloudInfo`: one
  request per card, `filamentNamesProvider`; so a slot with no sub-brand reads
  "Bambu PETG HF" instead of "PETG", and one that reports "PLA Basic" reads "Bambu PLA
  Basic"), else `tray_sub_brands`, else `tray_type`. Without a name from the server,
  for any reason, the row falls back to the two last steps. A spool the preset pushed out of the name gets a third line in the
  colour's style, so "Generic PLA" in a slot holding an eSun spool shows both.
- **Saving a preset** sends the slot's `tray_info_idx` with it. Without it the
  server records none, and a slot reconfigured on the printer keeps a name that
  no longer describes it.
- **Colour**: the spool's `color_name`, else the catalogue's name for the hex. The
  web's hover card uses the catalogue only; the spool's own name comes first here
  because it is what the user wrote to tell those spools apart, and the queue's
  mapping sheet already does the same.

A slot is its tray id, not its place in the report (`AmsUnit.slotAt`, the web's
`trayForSlot`): an AMS can report only some trays or report them out of order, and
the row's number, fill, name, preset and every slot action follow the id. Only ids
that do not tell the trays apart fall back to the position.

The name is one line by decision: wrapped, a row at 200 % text turned into a block
of text with no hierarchy. A material chip was tried and dropped: the name already
carries the material.

### Compact AMS tiles (PR #78)

The same slots as a grid of tiles instead of rows, so a dual-nozzle machine's four
AMS slots and two external spools fit one row on a wide phone instead of six rows.
`_CompactSlotTile` takes the inputs of `_FilamentRow` and shows the material on the
colour, the slot number (or `L`/`R`, or `E` for an external spool on a single
nozzle) in a pill on the corner, and under it the colour's name, the percent, the
grams and a bar. The material is centred in the swatch. The pill (and the dryer mark on
the other corner) stands 8 dp out of it, so its inner half ends where a two-line name
begins, and the swatch is never shorter than two lines plus that 8 dp on each side
(the pill used to take 20 dp from the top and left the name 8 dp under the centre). The tile's name is `slotNaming(..., subBrandFirst: true).name` without
the server's filament name: the printer's own `tray_sub_brands` leads, then the preset, the
spool and the type, and the winner is read **from the slot's material on**
(`fromMaterial`). The server writes a slot it configures as "brand material subtype"
(`inventory.py`), so "Bambu PLA Matte" and "eSun PLA Matte" both read "PLA Matte" and
"Professional Lab PETG" reads "PETG", with no list of brands. A name that does not hold
the material, or reads "Support for PLA", is kept whole; the type has to be a whole word
(a hyphen in it may be a space in the name). The row keeps the web's order and the brand, so the same slot
reads "PLA Matte" in the tile and "Bambu PLA Matte" in the row, which is the maintainer's
choice ([the deviation](10-server-contract-traps.md#deliberate-deviations-from-the-web)).
A compact printer card does not ask the server for names at all.

- **Switching**: one app setting, `ams_view` (Settings, Dashboard, a choice of three
  with a drawn picture each: the detailed list, the tiles, the short tiles; the list is
  the default, which is what every earlier version drew). A card has no switch of its
  own: an earlier version had one per printer (`compact_ams_printers`), which is
  forgotten, and not read, from the first choice made. An install that had only the old
  on/off `compact_ams_layout` reads as tiles when it was on and as the list when it was
  off, until it chooses; the key is read, never written. The choice governs all AMS
  units and the external spools of every printer together, a rack printer (H3C, P3C)
  included: its inputs wear the number of their hotend in the pill, as the rows' badge
  does, and sit under "External inputs" when they do not fit beside the AMS tiles. A
  printer with no AMS, or with nothing to draw, has no tiles to switch.
- **The quick look**: while the slots are tiles (either kind), the first unit's header
  ends in a bare 48 dp icon (`printer.ams_quick_look`, no outline or fill). It opens a
  popup nearly the size of the screen (`sheet.ams_quick_look`, 12 dp of scrim) with the
  printer's name, "Filament", an X in the corner (`ams_quick_look.close`, 48 dp) and the
  detailed list of every unit and external spool (`_DetailsPanel(quickLook: true)`: no
  frame, heading, nozzle rack or connectivity row). The rows are the card's own, so a tap
  on a slot opens its sheet over the popup, and the popup reads the live status. X, Back
  and a tap on the scrim close it. One button per printer, so a card with two units has
  it on the first; the list view has none, being the list. **It costs height where the
  unit has a drying control**: the name, the two readings, that control and the 48 dp
  button are wider than the 319 dp row of a 411 dp phone, so the readings drop to a line
  of their own (+27 dp: the X2D fixture is 481 dp idle and 623 dp printing, up from 454
  and 596). The demo X1C, with no dryer, is unchanged at 607 dp.
- **Short tiles** are the dense card's tile (below) on any card: the swatch is the
  height of its text, the colour's name is the tile's spoken label only, 93 dp where the
  tile is 140 dp at four slots.
- **Rows** (`compactBlockLayout`, pure and tested over every width and text size):
  a visible tile is never narrower than 48 dp times the text scale, and the slot
  adds a 4 dp gap. If the AMS tiles and the external spools fit one row at that
  minimum they share it, with no heading; otherwise the whole external group moves
  to rows of its own under the "External spool" heading. A group never splits
  across rows apart from wrapping on its own; a group too long for one row splits
  equally (2 + 2, not 3 + 1) and its tiles fill the rows. Only a single short row
  (under four tiles) is capped, at the slot of a row of four, so one AMS HT is not a
  slab. An external group below reuses the AMS tile width when it fits.
- **Width**: the tile area is the phone minus 100 dp, measured off the real card
  (2 × 16 of card margin, card padding and group padding, and two 1 dp borders each
  of the card and the group card). A row of n tiles has n - 1 gaps, so six tiles in a
  row need a 408 dp phone, five 356 dp, four 304 dp at 100 % text. Counting a gap per
  tile (412 dp for six) left a 411.43 dp phone (1440 px at 560 dpi, a Galaxy S25
  Ultra in QHD+, or 1080 px at 420 dpi) 0.57 dp short, in two rows. The layout adds
  one gap to the width and the last tile of a row is drawn one gap narrower, so a full
  row ends flush with the area. A 384 dp phone (the same Samsung in FHD+) fits five in
  a row, so six split four and two.
- **Header gaps**: the "Filament" heading (19 dp of text, 4 dp over the first unit's
  header, which is a 48 dp tap target) sits over the first unit, not over the block: a
  rack printer's nozzle rack comes first and has a heading of its own. The header sits
  8 dp over the tiles, in the detailed list too. The 48 dp rows cannot shrink without
  failing the tap-target guideline.
- **Spools**: they ride on the printer's last AMS unit, so they can share its row.
  A last unit with no trays draws a dash, and the spools get a block of their own.
- **Reading**: the tile is one merged node for a screen reader. The bar is outside
  it (its own "66 %" would be read twice, and "0 %" on a slot with no reading), and
  the dash or question mark on a blank slot is outside it too; the caption says it
  in words.

Not done on purpose: the row's fill ring and its percent-over-grams column become the
bar and two lines; the compact tile has no ring.

### The dense card (`printer_card_layout`)

A second look for the printer card, chosen in Settings, Dashboard, as a pair of pictures
of the Printers screen (`PrinterCardLayoutPicker`), so the choice is made by looking.
The key is `printer_card_layout` (`standard` or `dense`); absent, or a value a later
version wrote, reads as `standard`, which is what every earlier version drew. It
applies to every card at once; the offline card and the collapsed card are the same
in both.

The goal is one fully expanded printer card on one screen. Measured in the app for
the demo X1C (printing "Bag dispenser", one AMS, 411 dp wide, 100 % text), without
the firmware and hours line, which the demo's inert providers leave out:

| | Standard, Details open | Dense |
|---|---|---|
| Printing | 1213 dp | 607 dp (about 631 dp with the firmware line) |
| Idle | 1064 dp | 465 dp (about 489 dp with it) |

The X2D fixture (an AMS and two external spools) is 623 dp printing and 481 dp idle with short tiles; 596 and 454 dp without the quick look's button, whose 27 dp come from the unit header wrapping (see the quick look).
A 411 x 900 dp phone leaves about 650 dp for the card between the summary and the tab
bar, so a printing X1C fits with about 20 dp to spare and a second AMS unit does not. At
200 % text every card scrolls. `printer_card_dense_test.dart` holds ceilings just above
these numbers.

- **Header**: no status chip and no printer glyph beside the name; the *glyph is the
  state*. Green when ready, green with a ring that fills as the print does while
  printing (amber and red mean a pause and a failure, so printing, which is neither,
  does not borrow them), amber paused, red `FAILED`. The state word is the glyph's spoken name
  (`_stateChipLabel`), so colour is never the only carrier. The name has the whole
  row at 200 % text, which the chip took from it. Firmware and total hours are one
  line under the name.
- **Print strip** (printing only): the cover (48 dp) with the AI verdict as a round
  badge on its corner, the name over the bar with its percentage, Pause and Stop as
  48 dp icon buttons, and under them the meta row (time left, ETA, layers, next pause).
  The bar shares the column beside the cover, so it has no row of its own, and the
  verdict is a badge instead of a fifth meta item: five items were three lines in
  `PrintMetaRow`'s two-column grid, four are two. 181 dp before, **126 dp** now, for the
  demo X1C with a verdict. The badge is the eye of `aiDetectionMetaItem` in the
  verdict's colour (green safe, amber warning, red failure, orange not checking); a
  warning and a failure have an icon of their own (a triangle, a circled bang), so
  colour is not all that tells them from "Safe". Its sentence is the badge's spoken
  name and what a tap shows (an error's reason and a score are only there); no entry,
  no badge. The badge is 24 dp inside a 48 dp target over the cover's corner, all
  within its stack's bounds (a hit test stops at the stack's edge). The cost is that "Safe" and "Failure" are an icon and a
  colour on this card, not a word. At a large text size the buttons drop under the rest. A session that may not
  control prints the reason in their place.
- **Temperatures**: four tiles (two nozzles, bed and chamber, or nozzle, bed, chamber
  and the Panda Breath) are one row where the digits and the pictogram fit; the tile
  has no setpoint (they leave no room beside the name; a tap opens the sheet that has
  it, and the heat state is the pictogram's colour), keeps the Panda's offline cloud
  and an unknown sensor's name. Three tiles (nozzle, bed and chamber, or nozzle, bed
  and the Panda Breath) are the standard grid's row of three with their setpoints, as
  on the standard card, and so is any other set.
- **Tools**: one row of 48 dp icon buttons, each opening what its tile or sheet opens in
  the standard card: light (a switch: state in the icon, and `toggled` to a reader), fans (a sheet with
  the fan cells, read from the live status like the standard card's, and an offline
  note if the printer goes away with it open), move while idle or speed
  while printing, files, camera, and skip objects while printing. Five or six are
  spread over the card's width; at most six, because 6 x 48 dp is 288 of the 294 dp a
  360 dp phone leaves, and the row wraps rather than shrink a target. Fewer sit together
  at the start. Fans and speed are one tap deeper than the always-visible tiles were.
  A session that may not control keeps files, camera and fans, and an idle card says
  why the rest are gone (the standard card's note), as the print strip does while
  printing.
- **Filament**: always shown, in a tighter frame, **in the app's AMS view, whatever it
  is**: the list stays the detailed list. The 650 dp budget below is for short tiles;
  tiles with the colour's name make the demo X1C card 654 dp printing and the list 750 dp
  (X2D: 760 dp), so those two scroll. That is the user's choice to make, so the card does
  not override it. There is no "Filament" heading: the unit
  header ("AMS-A", humidity, temperature) says what the block is. The tile
  (`_CompactSlotTile(short: true)`) has a swatch no taller than two lines of
  material and the pill (about 53 dp, where the standard swatch is nearly square),
  then the percent, the grams and the bar; **the colour's name is not drawn**, and is
  still the tile's spoken label. That takes the tile from 140 dp to 93 dp at four
  slots and from 114 dp to 93 dp at six.
- **Footer**: Wi-Fi and the door, and the smart plug as a 48 dp button with its power
  draw (a button to a reader, with its tap; while it cannot be switched the icon and the
  border are dimmed and the power draw stays readable; an error border while it cannot
  be reached). The plug is not in the tool row, so that row is the same
  on every printer. At a large text size the plug goes under the readings. A footer
  with nothing in it takes no room, and neither does an empty tool row or a filament
  block with no AMS and no spools.

Deviation from the mock-up the maintainer approved: the mock had an Info icon as the
sixth tool; the real row has skip objects while printing instead, and firmware and hours
moved to the line under the name, so a printing printer keeps all six within width.

### The movement sheet and its camera

The printer card's Details has a Move tile that opens the sheet. The sheet shows the
camera (`CameraPane`, 16:9) under the title, and **the title with Home and the
picture stay put while the controls scroll under them**: a jog is never pressed
without the head in view. The pad has Z beside it, one button over the other, where
the room allows (`_buildPadAndZ`: 96 dp beside a 184 dp pad). The picture is never
taller than 35 % of the screen: sideways on a phone a 16:9 picture as wide as the
sheet is taller than the screen and left the controls no room; on a narrow screen, or
at a large text size (above 130%), Z goes under the pad as it did before the camera.
Pinch zooms the picture; the corner button opens the full-screen camera. Opening the
sheet starts the stream and closing it ends it; the full-screen camera pauses the
one underneath (`MjpegView` out-of-sight rule).

### Nozzle figures (#1908)

A nozzle reports its own wear, print time (`p_t`), status code, temperature rating and
serial in `nozzle_rack`, and the web lists them in a hover card. A phone has no hover, so
two taps open the same rows (`NozzleFigures`, `printer_card_nozzle.dart`), in the web's
order: diameter, type, flow, status, wear, print time, max temp, serial, filament.

- **A rack chip opens a sheet** (`showNozzleSheet`). An empty dock is not a button: the web
  shows a line for it, and there is nothing to show. The touch target is 48 dp, the chip's
  40 plus half the old gap on each side, so the row is no wider than before.
- **A hotend's temperature sheet ends with a "Nozzle" section** (`_NozzleSection`) of four
  rows: diameter, flow, wear, print time. The tile's hardware index is the entry's id: 0 is
  the right head (`nozzle_2`), 1 the left. The sheet already names the hotend, and its
  status is the "Activate" control above, so the rest of the card is left out. A printer is
  dual when it reports `nozzle_2` **or** lists a non-empty id 1: a frame can carry the list
  before the temperature, and the one decision then drives the tile's target index, its
  nozzle switch and its figures. An empty entry proves nothing (a stub), which is argued
  from the H3C capture listing no id 1, not measured on a single-nozzle printer.
- **A figure the nozzle did not report is not a row.** A null print time is older firmware
  or a server before 1.3.1 (the key is absent, 1.3.0 measured), and "0h" would say the
  nozzle never printed; a reported 0 is a row. Max temp 0 and an empty serial are "not set".
- **Material and flow are ported from the web, not from `highFlowFromCode`.**
  `nozzleMaterialOf` is `nozzleTypeName` and `nozzleHighFlowStated` is `nozzleFlowName`: a
  code naming neither `HH` nor `HS` (`HT01`) has no flow row, where `highFlowFromCode` calls
  it standard to rule a queue pick in or out. An unknown type is shown as the printer sent it.
- **Reads only**, so an API key sees all of it (`PRINTERS_READ`).

### Smart plugs (`/api/v1/smart-plugs/`)

- `GET /smart-plugs/` lists the plugs with `printer_id` (the plug-to-printer map in
  one call), `enabled`, `last_state`, `show_on_printer_card`, `show_in_switchbar`.
- `GET /smart-plugs/{id}/status` returns `{state, reachable, device_name, energy}`;
  live watts are `energy.power`.
- `POST /smart-plugs/{id}/control` takes a JSON body `{"action": "on"|"off"|"toggle"}`
  (not a query string). A 403 means the key lacks the permission, and the notifier
  keeps a sticky `forbidden` flag.
- **Plug state is not on the WebSocket.** `SmartPlugsNotifier` polls every 5 s
  (`smartPlugPollInterval`), paused in the background like the dashboard, with an
  optimistic toggle that rolls back.
- An **MQTT plug is monitor-only**: bambuddy subscribes and never publishes, so
  `control` answers 400 (`isMonitorOnly`); a Home Assistant `script.` entity runs
  rather than switches. The card's power button goes to the plug the server would call
  the printer's main plug (`SmartPlug.compareAsMainPlug`, a port of
  `_main_plug_rank`), not the first one listed — an exhaust fan is a plug too.

UI decisions, reached over several rounds; ask before changing them:

- The control is a **square icon button in the card's header row**, with no text and
  no plug name; watts and state live in the tooltip. Not a Switch, not a row under
  the controls.
- It stays visible **while the printer is OFFLINE** (card collapsed): remote power-on
  is how a sleeping printer is woken.
- The button is disabled during a print (tooltip says why); switching goes through
  `confirmAndSwitchPlug`, which asks first and marks power-off as destructive. The
  same function serves the printer card and the controller.
- **The watch follows the same rules** (`_plug` in
  `wear_printer_control_screen.dart`): a two-line button last under the actions,
  the second line being the reading or the reason it is locked, since a watch has
  no tooltip. On top of the phone's locks it is locked on a cached fleet frame,
  like every watch command.
- The header's "N W" is the sum over every polled (enabled) plug, not just the
  card-visible ones.

Tests: a provider that polls needs an inert override (`_InertStatuses`,
`_InertSmartPlugs` in `test/helpers.dart`, applied by the shared harness), or the
test hangs on the timer.

### AI failure detection (`/obico/printer-status`, `/octoeverywhere/printer-status`)

The server watches a print through the camera with one of two providers, Obico
(#1546) or OctoEverywhere (#3169), and the web shows the verdict as a badge on the
printer card. Here it is one item of the print panel's meta row
([ai_detection_item.dart](../lib/features/dashboard/widgets/ai_detection_item.dart)):
an eye and one word, in the class's colour. Read only.

- **Which provider answers is the web's rule** (`aiPrinterStatus` in `PrintersPage.tsx`):
  OctoEverywhere when it is enabled, otherwise Obico. The server refuses to enable
  both (`routes/settings.py`). A server from before OctoEverywhere (1.2.5.7 and
  older) 404s that route and Obico answers alone; one from before Obico's
  `printer-status` (1.2.5 and 1.2.5.1, which have only the `settings:read`
  `/obico/status`) 404s both and the card shows nothing
  (`AiDetectionRepository.fetch`).
- **A feed, not a `capabilityGate`**, for the same reason as the linked apps: the
  payload is the answer, and a 404 or a 403 on either route reads as "nothing to
  show". Neither handler looks up a row by id.
- **`printers:read` is enough**, which a key holds as `can_read_status`. The routes
  were made for the cards and carry no configuration. Without `settings:read` the
  server withholds the reason of an error (it can name a configured URL) and still
  sends the `error` class, so "Not checking" shows either way and only the sentence
  behind it loses its reason.
- **An unknown class is "Starting", never "Safe".** Collapsing everything that is
  not a failure into a green badge is what made a print nothing was looking at read
  as healthy (server #2952). The same for the measurement: Obico's score and
  OctoEverywhere's print quality are quoted only beside a verdict.
- **The two providers are told apart by the `print_quality` key**, as the web does
  (`'print_quality' in aiDetection`): OctoEverywhere sends it as null before its
  first result, Obico never sends it.
- **Polling follows what there is to see** (`aiDetectionProvider`). The print panels
  are its only watchers, so it exists while something prints. Detection that is off
  is asked about once, and again on regained contact and pull-to-refresh; detection
  that is on is re-read every 10 s like the web, while the app is in the foreground
  and the dashboard is the tab on screen (`dashboardWatchedProvider`, which the
  smart-plug poll runs on too). That flag lives outside the notifier because the
  notifier comes and goes with the prints, and one born while the user sits on
  another tab has to start silent.
- **Deviations from the web.** No grey "Idle" badge between prints: the card is
  tall already and the item would say nothing. No detail dialog (frames analysed,
  the settings link): a tap on the item shows the web badge's `title` sentence as a
  tooltip, which is also what a screen reader says. Configuring a provider, its
  history and its test-connection are settings and stay in the web UI. The collapsed
  card, the controller and the watch do not show it.
- Seen on 1.2.5 (neither route), 1.2.5.7 (Obico only) and `dev` at 1.3.2b1
  (both): `ai_detection_contract_test.dart` passes on the last two and, on
  1.2.5, runs only the test that the app reads nothing.
  No print reached the detection loop there, so an entry of `per_printer` is
  checked against the shapes `get_per_printer` builds in both services, not
  against a live one.

### The plate changer (#3575) and where its count lives

A printer with a capacity set shows its count as a badge on the glyph square and
refills from a tap on that glyph; the last plate and an empty changer also raise
one banner row. Nothing else is added, and that is the point: the first mock-ups
gave the count a line of its own, or a chip in the header, and every card grew
(or lost its printer name at 200 % text). The glyph is the one place on the card
with room at every text size.

- **The banner is the only height it may cost**, at the last plate and at zero,
  when the queue is about to stop or has. `plate_changer_card_test.dart` measures
  the card with and without a changer at 100, 150 and 200 % in both looks.
- **The button drops under the copy** when both do not fit on one line, measured
  with the button's own theme style (`40-conventions.md`, "Layout and widgets").
- **The collapsed card keeps the count on its glyph**, except where a fault or a
  waiting plate has taken the glyph for something that needs doing now.
- **The count follows `plate_changer_show_count`**, but an empty changer shows
  regardless, as the web does: the queue is held on it.
- **Refill only resets to full** (`10-server-contract-traps.md`), through the glyph,
  the banner and the edit screen: one confirmation, `refillPlateChanger`.
- **Refill takes `printers:clear_plate`**, as in the web: without it the count is still
  shown and the glyph, the banner's button and the edit screen's button do nothing. (It
  was left open first, while the app did not know the permission; it does since
  `clears_plate`, #3576.)

## Edit printer and printer locations

**Edit printer** is the web's form, `AddPrinterScreen(printer:)`, opened by a **long
press on the card's name**, hidden when `canUpdatePrintersProvider` is false (an API
key never holds `printers:update`). Alternatives were considered and rejected: an icon
on the card, the locations screen, the server settings hub.

The wear-cost field (cost per hour of printing, #694) is offered only when
`GET /printers` carries the key `wear_cost_per_hour` at all (`Printer.servesWearCost`):
an older server would take it on a `PATCH` and drop it without a word. It is an
observation of the answer, not a version row. The "most expensive" record adds
filament, energy and wear, as the web does.

**Locations** (`/locations`, server 1.2.6; gate in [20-server-gates.md](20-server-gates.md))
is reached from the printer form, add or edit: the location field is a combo of the
managed names plus the names printers already carry (free text allowed, the server
adds it to the list) with a "Manage locations" button under it. There is deliberately
no entry in the dashboard's filter sheet.

Deviations from the web kept on purpose:

- The locations screen's hide-empty and sort are not persisted (web: `localStorage`),
  while the dashboard's own filters, sort and folded sections are (`DashboardView`).
- The dashboard banner's "N printing" counts `PREPARE` and `PAUSE` as printing
  (`PrinterStatus.isPrinting`); the status filter's "printing" chip counts `RUNNING`
  only, with pausing in a bucket of its own and preparing in idle
  (`classifyPrinter`, the web's `classifyPrinterStatus`).
- That one classification (`lib/core/printers/printer_bucket.dart`) is also what the
  home-screen widgets (`WidgetStatus.keyFor`) and the watch (`wearStateOf`) name a
  printer by: a failed job is finished, a fault is error, an unreported connection is
  offline. What they do with a job — progress, ETA, pause and stop — follows
  `PrinterStatus.isJobActive`, not the bucket, so a printing machine with a fault
  keeps its Stop. Progress is `PrinterStatus.progressPercent` everywhere: the server
  sends a percentage, never a fraction.
- The web reverses location and model sections twice on a descending sort; the app
  reverses once.

## Maintenance

The Maintenance tab (fourth bottom-bar branch) is a **status view only**: per-printer
overview, progress bar, "Mark done" (resets the counter) and history. Everything
configurable lives on `/settings/maintenance` (gear in the app bar). That split is a
maintainer decision; do not merge settings back into the status screen.

Contract (`/api/v1/maintenance/*`):

- Used: `overview`, `printers/{id}`, `items/{id}/perform` (body `{notes}`),
  `items/{id}/history`, `items/{id}` (`PATCH`: `{enabled}` mutes, `{custom_interval_hours}`
  overrides the interval and `null` restores the default — the route applies exactly
  the fields sent), `types*` and `printers/{pid}/assign/{tid}`.
- `MaintenanceTypeCreate/Update`: `name`, `default_interval_hours >= 1`,
  `interval_type` `hours|days`, `icon`, `wiki_url`. **A custom type must be assigned
  to each printer** (`POST .../assign/{tid}`) or it never appears.
- `DELETE types/{id}` removes a custom type and only hides a system one;
  `POST types/restore-defaults` brings the hidden ones back.
- In `MaintenanceStatus`: `is_due`, `is_warning`, `hours_until_due` (negative =
  overdue), `interval_hours`, `hours_since_maintenance`.

**Icons** are bambuddy's Lucide names (`iconMap` in `MaintenancePage.tsx`), 21 of
them. `maintenance_icons.dart` maps each to a Material glyph and the picker keeps the
web's order; keep index parity when adding one. An unknown name falls back to a wrench.

**Due alerts.** `due` is computed by the server and is not in WebSocket frames, so
`MaintenanceMonitor` polls the overview over REST every 30 minutes
(`_maintenanceCheckInterval`), in the same foreground-service isolate as the other
alerts ([10-foreground-service.md](10-foreground-service.md)). Already-notified item ids are
kept in SharedPreferences (`maintenance_notified_due_ids`), which survives an isolate
restart and re-arms an item once it stops being due. After every print
`PrintMonitor` also sends one summary reminder, independent of the finish-alert
preferences. The "Mark done" notification button runs in the background through
`handleMaintenanceAction`; how that isolate rebuilds its client and avoids losing the
dedup set is in [10-notification-delivery.md](10-notification-delivery.md).

**The log of resets (server 1.3.2, `maintenance_log_screen.dart`).** A history icon in the
app bar (gate `maintenanceLog`) opens `/maintenance/log`: one chip per printer, that
printer's entries newest first, 50 at a time. Which printer was open last is kept
(`maintenance_log_printer`) and opens next time; an id that is gone falls back to the first
printer, and a new server forgets it, as it does every other id. **The printers are chips
while they fit in two rows and a select (`dashCombo`) once they would take a third**
(`ChipsOrSelect`, `lib/features/common/chips_or_select.dart`): a fleet of 20 was six rows
at 100% text and more than the screen at 200%. The edge is measured from the real layout,
the chips' runs after they are laid out, never from a count, since the labels, the width and
the text scale all move it. Both are built and both laid out, only one is painted,
hit-tested, read by a screen reader and reachable with a keyboard (the render object says
which is shown and a frame later the other gets `ExcludeFocus`), so a finder that means the
visible one says `hitTestable()`. The ⋮ menu exports and
cleans up this printer or all of them; a long press on a row deletes it. Cleanup and delete
need `maintenance:delete` (an API key's `can_manage_maintenance`) and are absent without
it, reading and exporting are not. The cleanup offers 30, 90, 180 days and a year and starts
at the year, the age that takes the least; the web asks for a number of days and starts
there too. The CSV is small, so it goes through `saveBytesToDevice`. The deleted entry's
task keeps its last reset, which the confirmation says. Recordings: `maintenance_log_cleanup`
and `maintenance_log_delete_entry`, replayed by `maintenance_log_contract_test.dart`.

## Statistics

`lib/features/stats/`. Totals come from `GET /archives/stats`; the web's richer
widgets (activity heatmap, records, colours, usage over time, histograms) are
computed in the app from the slim archive list (`archiveSlimProvider`, same date
filter), so no extra contract was needed. Charts use `fl_chart`. Cost is a bare
number: the contract carries no currency symbol. "Most expensive" is filament +
energy + wear, as the web's `RecordsWidget` adds it up.

**Navigation:** the bottom bar is full at five tabs, so an app-level screen goes in
the dashboard drawer (`_AppDrawer`), not on the bar.

**Trap — a blank screen with no error.** `Row(crossAxisAlignment: stretch)` directly
in a vertical `ListView` throws "RenderBox was not laid out" (unbounded cross axis),
then a cascade of null-check errors, and the whole screen renders empty. Wrap the
row in `IntrinsicHeight` (`statistics_screen.dart` does). The app has no custom
`ErrorWidget.builder`, so the failure shows **no red screen**, and its log appears
under `flutter run` only, not in `adb logcat`.

## Two-factor login

A password login on an account with 2FA (TOTP, mailed code or backup code) answers
`requires_2fa` with a `pre_auth_token`, and `POST /auth/2fa/verify` finishes it
(`lib/core/auth/two_factor.dart`, `auth_service.dart`). Two things are invisible in
the contract:

1. **The token is bound to an HttpOnly cookie, `2fa_challenge`**
   (`peek_pre_auth_token` in `mfa.py`). Dio has no cookie jar, so the app copies the
   cookie from the login response's `Set-Cookie` into a `Cookie` header on every
   `/2fa/*` call (`TwoFactorChallenge.cookieHeader`). Without it every correct code
   answers "Invalid or expired pre-auth token". A missing cookie on a token issued
   with a binding is the signature of a reverse proxy stripping `Set-Cookie`, which
   `AuthProbe` logs. `POST /2fa/email/send` also **consumes the token and returns a
   new one**: carry it forward (`withToken`), and keep the old one if the send failed.
2. **The token lives five minutes** (`PRE_AUTH_TOKEN_TTL`) and the body never says
   so. Finding out at the moment of sending the code was a bug caught live (a code
   screen still open after eight minutes), so the controller counts down itself from
   the moment the answer arrived (`TwoFactorChallenge.lifetime`): later than the
   server started, so it never cuts a live challenge short.

Out of scope on purpose: OIDC (a browser and a redirect) and enabling or disabling
2FA from the phone. A session with 2FA cannot be renewed in the background, so the
password is **not remembered** after such a login, and a silent re-login that meets
`requires_2fa` stops trying, forgets the saved credentials and raises the
`twoFactorRequired` sign-in reason with its own message.

**A throwaway server to test any auth change** (no need to touch a real one):

```sh
docker run -d --name bambuddy-2fa -p 8000:8000 -v ./data:/app/data ghcr.io/maziggy/bambuddy:latest
```

Run the setup wizard, enable authentication, turn on TOTP in Settings, and feed the
base32 secret shown there to `oathtool --totp -b <secret>` — no authenticator app
needed. An Android emulator reaches the host at `10.0.2.2:8000`.

## Linked apps (`/api/v1/external-links/`)

The web sidebar's other apps (Bambuddy Orders, Spoolman, a wiki), with the count each
app reports for itself. One drawer tile, one screen, read only
([external_links_screen.dart](../lib/features/links/external_links_screen.dart)).

- **The write is not ours.** `PUT /external-links/badge` is for the app a link points at
  (`can_send_notifications`); this app is never that app. Creating, editing and ordering a
  link are outside the API-key scope allowlist and stay in the web UI.
- **Reading is `external_links:read`, a key holds it as `can_read_status`.** The tile is
  gated on that permission and on the list being non-empty; a 403 or a 404 on the list
  both read as "no links" (`ExternalLinksRepository.fetch`), because the list handler
  looks up no row by id. This is a feed, not a `capabilityGate`: the screen needs the
  payload anyway, as Manyfold's tab does ([20-server-gates.md](20-server-gates.md)).
  `externalLinksProvider` is warmed by the shell so the tile is in the drawer's first
  frame, and re-read when the drawer opens, because a count moves while the app stays open.
- **A count is hidden at 0 and when absent**, and capped at `99+`, as the web's sidebar
  does (`Layout.tsx`, `badge_count ?? 0`). The server drops a count ten minutes after its
  app last reported (`BADGE_FRESH_FOR`), so an absent one means "stopped reporting", not
  zero. The pill is amber, as on the web. The drawer tile carries the sum of all counts.
- **Deviations from the web.** Every link opens in the browser: the web shows the ones with
  `open_in_new_tab` off in a frame, which a phone has no place for. A link's Lucide icon
  name is not mapped to a Material icon; an uploaded picture is drawn through `MediaImage`
  and the name's first letter stands in when there is none, while it loads and when it
  cannot be drawn (an SVG, which `Image.network` does not decode). Order is the server's
  `sort_order`, not the user's own sidebar order.
- **A URL can carry a login** (`http://user:pass@host`). It is opened but never shown or
  logged: `ExternalLink.address` is host and port only. A scheme other than http(s) is
  refused by `openWebLink` before anything is launched.
- Seen on `:latest` (1.2.5.7) and `:daily` (1.3.1b1): the route and the list exist on
  both; only `daily` has `badge_count` and `PUT /badge`. `external_links_contract_test.dart`
  passes on both and skips the badge half on the older one.

## Bug report recording bar

The report feature itself is documented in [10-diagnostics-log.md](10-diagnostics-log.md)
and [20-logging-guide.md](20-logging-guide.md); the bar lives in the shared package
`app_report_ui` ([10-dependency-upgrades.md](10-dependency-upgrades.md#shared-packages-app-shared)). One trap for whoever
touches how it is mounted: it is placed in `MaterialApp.builder`, **above the
`Navigator`**, so there is no `Overlay` there and a `tooltip:` inside it throws.
Use a `Semantics` label, and in a test mount the widget through `builder:`, not
`home:`.

## Printers that are not Bambus (Printbuddy)

A Printbuddy server lists Klipper, Mainsail, Fluidd, OctoPrint, PrusaLink, Prusa Connect and
Elegoo machines beside Bambus. The full plan is [20-printbuddy-support.md](20-printbuddy-support.md); what a
screen has to know is this.

- **A screen asks `traitsOf(printer, status)`, never the model or the provider.** The model of a
  Klipper is free text and is never looked up in the Bambu table. Speed, skip objects, the camera, the
  files and what can be sent as G-code each have a trait that mirrors the route's own preconditions
  (`printer_traits.dart`); a control the route would answer with a bare 500 is not offered.
- **The camera is the web's rule**: a Bambu has its own, an Elegoo has the stream it serves once connected,
  any other machine only the camera somebody set up (`Printer.hasExternalCamera`, the fact, never the URL,
  which the server returns with any `user:pass@` in it). A closed camera says so ("No camera is set up")
  instead of showing an error frame.
- **Layers and time are shown only when the machine reports them**: `PrinterStatus.reportsLayers` is
  `total_layers > 0`. A Klipper or an OctoPrint with a file that carries no slicer metadata reports `0/0`
  and no time left, and the card then shows the file and the percent alone.
- **A print under way has no plate to clear**, whatever `awaiting_plate_clear` says: a job started at the
  printer keeps the flag an earlier finish raised (`plate_clear.dart`).
- **The file manager adds Upload and Print** on a server that has `files/upload` and `files/start`
  (`ServerFeature.printerFileUpload`), for the providers whose client can take them; Delete is not offered
  on a Moonraker, whose delete route Printbuddy gets wrong.
- **What is deliberately not done yet** (stage 5 of the plan): ETA and progress alerts for a job that
  reports neither, which need the provider carried to the readers of a status.

## The AMS drying sheet (#3892)

`printer_card_drying.dart`. Idle, it lists the dryer's slots with what the server's drying
plan gives each spool, then the filament, temperature and duration pickers, which start from
the plan, and a Start pinned under the scroll (the plan adds about 250 dp, and at large text
Start was the first thing to go). Running, it shows the time left, the cycle's length and a
bar (only when `dry_duration_hours` says how long it is: a cycle started at the printer or
before a server restart has the time alone), the readings, and Change | Stop.

- **The pickers' seed**: the temperature is the plan's **inlet-safe** one, as auto-drying
  uses, not Studio's higher one, which needs filament ends pulled out of the AMS inlet; the
  sheet offers it as an opt-in button. A picker the user has touched is not re-seeded by a
  plan that arrives late (`_edited`), and Change clears them.
- **Folded slots**: the rows are one "3 spools" line until tapped; the plan's one-line note
  stays under it either way. A tap on a row opens the same slot sheet as the filament list,
  where a spool is assigned (not for a rack's bypass inlet, which is an external input).
- **Stop asks first** (`confirmDialog`): a cycle is hours of heating. **Restart** stops, waits
  up to 15 s for the AMS to report idle, and only then starts the new cycle; if it never does,
  nothing is started and the sheet says so. It runs on the handles taken before the first
  `await`, so closing the sheet mid-wait does not leave the dryer stopped and never restarted.
- **No plan, no change**: a server before the route, or a unit it does not know, gets the sheet
  as it was, with no slots and no error line. A plan that fails says so under the slots (above the pickers) and
  falls back to the material presets.
- **When the plan is asked again**: on every opening, and when what it depends on changes
  (a tray, a spool assigned to a slot, a rack's external input, the printer starting to
  print: the plan is cooler while it does). A plan below the dryer's 45 °C floor is held to the
  floor, and a spool at the floor is not flagged as over it.
- **A late presets table never undoes the plan**: the table is adopted, then the plan re-seeds
  the pickers the user has not touched.
- **An AMS 3H that has not reported its dryer slots** says so, and seeds no filament from the
  ambient slots.
- **Rotate spool during drying** is the web's switch: off by default, sent as `rotate_tray`
  only when on (every server that dries takes it, 1.2.5 included, so there is no gate), absent
  on an AMS 3H, which cannot turn its spools. A slot loaded to the toolhead locks the whole
  unit's spools (`amsHasLoadedTray`: a tray in state 11, the printer's active tray, a hotend's
  feed), so the switch is off with the reason under it, and a switch left on before a slot was
  loaded is not sent. Restart and a scheduled run carry it too; a restart decides at the moment it starts, since a spool fed to the toolhead during its wait locks the unit and the firmware refuses a start that turns them. A pull-out note offers only temperatures the dryer reaches, and none when the two come to the same. The contract stack has no dryer
  that can turn spools, so the request is recorded (`ams_drying_start_rotate.json`) and not
  replayed.
- **Not built**: the assign dialog's rules for a tagged spool.

## External inputs: a name and a link (#3874)

A user can name each external spool input ("Feeder", "Dryer") and give it the address of
the device that feeds it. The name replaces the label the input has without one — the
extruder, `Ext-n` on a rack printer, or "External spool" — wherever the input is named;
nothing is added beside it. Gate and routes: [20-server-gates.md](20-server-gates.md#externalslots--133-server-3874-commit-ad6c6010).

- **The detailed list** leads a named row with its name and puts what is in it on the
  second line (`PETG HF · Blue`), with a link icon after a name that has an address. The
  heading gets a pencil (a 48 dp target) that opens the editor for every input. The
  web puts the name in the section's heading instead, which truncates on a phone and has
  no tooltip there; this was chosen on mock-ups.
- **The compact tiles keep their text.** A tile is 52 dp wide at 100 % text, so there is
  no room for a name, and the two groups share a row without a heading. The name is on the
  slot's sheet, which every tile opens. The short tiles have no text line at all.
- **The slot's sheet** names the slot in its subtitle, offers **Open <name>** when the
  input has a link that `safeExternalLink` accepts, and **Name and link** (one input,
  the same editor) for a session that may edit printers. The sheet closes first, as the
  configuration sheet does.
- **The editor reads before it draws.** A form opened over names it could not read would
  save its untouched half as "empty" and clear a link nobody looked at, so it shows a
  retry instead. Save sends only the inputs that changed, one request each; a failure part
  way keeps the form open, and what was saved shows on the card either way.
- **Other places the name is used:** the queue's filament mapping and the controller's
  print screen (`mappingSlotLabel`), the spool's slot in the inventory and the reassign
  question (`assignmentSlotLabel`), the slicer's spool picker, and the rack input chooser of
  the assign dialog. Not used: the to-do list's tray names (`queue_todo_text.dart`) read
  across printers from a pure function and keep their label, the controller's own slot
  cards keep their marks (L, R, `Ext-n`), and the watch.
