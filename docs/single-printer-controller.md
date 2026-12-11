# Single-printer controller — design decisions (issue #54)

What the controller is, what it shows and the rules it keeps. The research it
rests on is in §10; this file is what was decided while designing the screens, on
2026-10-16.
Wall mode ([tv-flavor.md](tv-flavor.md) §13) is the sibling this borrows its
mechanics from.

## 1. Rules that hold everywhere

1. **One printer.** The controller is opened for one printer and everything on
   it is scoped to that printer: the fault count, the fault view, the alert,
   the screen-saver wake and any other event or notification. Another printer's
   fault never wakes the screen or opens a dialog. Filter by `printerId` in the
   provider, not in the widget (`controllerPrinterProvider` and
   `controllerErrorsProvider`, both families keyed by printer id), and test that a
   fault on printer B leaves printer A's controller alone
   (`controller_alert_test.dart`).
2. **Landscape only**, about 780–890 × 360–410 dp; height is the constraint, so
   every tab fits without scrolling. Entered from a "Controller" item in the
   dashboard's menu, through a printer picker, pushed over the dashboard (never
   `go`, [tv-flavor.md](tv-flavor.md) §13.2).
3. **Risky actions confirm** through `confirmDialog` (stop, and anything that
   cannot be undone). No lock, no PIN.
4. **A control that cannot be used says why**: a lock on the control, and a
   visible line where the reason is not obvious. Nothing is simply missing.
5. **No product name** of the device this was modelled on appears in the app.
6. Words are the printing words: *Extrude* and *Retract*, never push and pull.

## 2. Screens

A collapsible rail on the left (an arrow and one icon per tab) beside one tab at
a time. The arrow opens a panel that lies over the screen instead of pushing it:
the printer's name and model (a switcher when there are several printers), its
state, the tabs with their names and
Exit. The arrow, a touch outside the panel or the system Back closes it (Back
closes the panel first, the next one leaves); while it is open the screen and the
rail under it take no touch and say nothing to a reader. **Exit lives only in the
open panel** and in the system Back; the collapsed rail has none. The rail is
56 dp wide and 48 dp per item, so on a screen lower than about 340 dp it scrolls
(seven items); that is accepted.

| Tab | Content |
|---|---|
| Overview | camera or file preview, job progress, pause/resume and stop, skip objects, temperature readings, speed profile, chamber light, smart plug |
| Heat | nozzle(s), bed and chamber targets with −/+ and a typed value, the three fans |
| Move | X/Y pad, Z, extrude and retract, step and length, home. Locked while a print is running |
| Filament | AMS units, slots with their remaining amount, edit, load and unload, dry |
| Prints | a rail of three views: Files — the server's library (folders, files, six sorts), an inline search, upload into the open folder, and a file dialog that prints it on this printer or deletes it (§7); Queue and Archive — this printer's jobs and history (§8) |
| Settings | the controller's own settings (§4) |

### Size and layout

- **Designed for a phone in landscape.** The target is an ordinary smartphone
  held sideways, about 890–915 × 410 dp (the reporter's Redmi 9T Pro is
  891×411 dp); beside the rail the body is about 395 dp tall (337 dp with the old
  top bar) and about 800 dp wide. A layout is
  checked against that. The touch panel whose look the controller borrows is
  800×360, and that size is only the floor the body is laid out in
  (`controllerBodySize`), never the screen to design for.
- **One scale for the whole body.** Every tab is laid out in a box no smaller
  than `controllerBodySize` and scaled uniformly to fill the screen
  (`ScaleToFit`). Nothing inside scales on its own; a card that
  sized its own content made the same chip 44 in one card and 56 in the next.
- **No text is scaled to fit, anywhere.** Equal things are one size: a
  `FittedBox` around a label made each one a size of its own, so where text did
  not fit the layout gives way instead — the Overview tiles drop the target at
  four readings, the rail scrolls, the Prints tiles grow with the system font,
  the keypad takes the body's scale, and from 130 % text the screens reflow
  (next section). `controller_text_size_test.dart` scans for
  a `FittedBox` outside `scale_to_fit.dart` and the keypad, and measures the
  Overview and Heat texts in every language, in the app's real fonts, which
  every test runs with (docs/test-harness.md).
- Presets, −/+ and actions (Load/Unload/Dry, Home) are one height
  (`controllerButtonHeight`, 56). The Move tab's jogs have no height of their
  own: every one fills its cell. The pad is a three-by-three grid over its
  section, and Z (up/down) and Extrude/Retract split their column between two
  buttons, so the two pairs are the same height wherever nothing else sits in
  the column (on two nozzles the extruder's choice takes a row).
- Each card has its title at its top (`ControllerCard`), never a caption
  glued to a control.
- Heat: a heater is a ring that fills toward its target with the current
  temperature in the middle. The ring takes the room its card has and the
  reading grows with it (28% of the ring's size, never scaled by the system
  font); nothing else on the card is scaled to fit. The target is only the bare
  number on the button between − and + ("220", "Off" when none). There is no
  heating/at-target/cooling label; the ring's colour says it.
- Move: two cards. Axes (X/Y and Z) with the step and Home under them, and the
  extruder with its own length presets.
- Filament: a tap chooses a slot (the one feeding the print until then); Load,
  Unload and Dry sit under the slots and act on it, through the card's own
  commands (at a large size Dry is in the same row). The pencil on a slot opens the card's slot sheet (spool,
  configuration).

The fault view (reached from the chip, not a tab) lists the printer's HMS
faults with Retry, Ignore and Dismiss and a link to the troubleshooting page.

### Large text (from 130 %)

Decided with the maintainer on the emulator-sized window (891×411 dp) at 100, 150
and 200 % text. The rule is that a tab is rearranged, not squeezed, and that a
touch target stays 48 dp or more at every size.

- **The box does not grow with the text.** `ScaleToFit(reflows: true)` (the
  controller screen's body) lays the tab out in `controllerBodySize` and scales to
  the screen, so the factor is about 1 at every text size; before, the box grew
  with the font and everything shrank (controls 45, 29 and 21 dp). The print-settings screen, its "More"
  dialog, the mapping dialogs and the Prints items' dialog (`ControllerDetailDialog`:
  file, job, archive) reflow too, so no controller screen scales with the font any more. Reflow starts at
  `controllerReflowTextScale` (1.3, `controllerLargeText(context)`).
- **A tab is a page, or it stretches.** `controllerPaged(context)` is the one question
  every tab asks: from `controllerReflowTextScale` (1.3x), or when the room is shorter
  than the design's (`controllerBodySize` height) grown by the text, **Overview, Heat,
  Move, Filament and Settings are a `ControllerPage`**: the cookbook pattern
  (`LayoutBuilder` + `SingleChildScrollView` + `ConstrainedBox(minHeight)`) around cards
  as tall as their content. No `Expanded`, nothing that takes the room's height: a card
  handed a height somebody guessed (440 dp for Heat, once) is squeezed the day a printer
  shows more, and its buttons go under 48 dp. `ScaleToFit` sets the answer (sticky: it
  leaves page mode only at 1.03 of the design's height) and, in page mode, scales by the
  **width only**: a page scrolls vertically, so a window narrower than the design's 800 dp
  (the body is the window less the rail and gutters) still shrinks it. That is a known
  limit, not a fix: at 800 dp of window a 48 dp button is 42.7 dp. Prints, Files, Queue
  and Archive keep `Expanded`: a list scrolls itself and cannot be squeezed.
  A cost: crossing the height threshold swaps the tab's tree, so its scroll offset is
  lost (state in the tab's own `State` is kept).
- **Overview** has a layout of its own (`_LargeOverview`), still one screen: the
  readings are two columns of one-line tiles with no target, the switches are 48 dp
  rows, the job card is no taller than it needs. **Speed is a `dashCombo` at every
  size**, not four buttons. There is no Status/Controls split (the maintainer
  rejected it).
- **Heat**: on a page, every heater count is a grid of compact cards two to a row,
  the ring beside the buttons (three heaters used to be three stacked columns).
  Four heaters (two nozzles) are a 2×2 grid of compact cards. A ring is
  never taller than the row it is in: a ring squeezed into a shorter box is drawn
  as an ellipse. "Chamber has no heater" is one line with an ellipsis.
- **Filament**: from a large size the unit's header is gone and the row of units
  above the slots says it all: name, which head it feeds (`L` / `R`, said in words
  to a reader) and humidity. The unit's temperature is not shown at those sizes.
  Drying moves into the row with Load and Unload. A slot's facts are one line
  (`88% · 880 g`) unless the fullest spool (`100% · 1000 g`) would not fit the card,
  measured with the real text style; then each fact takes a line, for every card in
  the row. A card with one fact has one line, and an empty slot none: the spool
  takes the line that is not there, so a card is filled to its bottom edge. While
  printing, Load and Unload carry a lock and the reason is their tooltip; there is
  no line of text for it. An external spool's side is a round `L` / `R` mark (the
  printer's own marks, like `AMS-A`), not a pill with the word, which covered the
  spool. An H3C's AMS 3H takes two rows, 2-4-6-8 half a slot in behind 1-3-5-7-9
  as on the unit: nine cards in one row were about 44 dp wide, too narrow for a
  material name. Its dryer's two slots are tinted. The H3C's external inputs are
  listed as on the card: only a loaded one, as an `Ext-n` pill, Ext-1 first, with
  no Load or Unload (the web offers none), and one line when none is loaded.
- **Icons** grow with the text, up to 150 % (`_IconScale` in the screen,
  `controllerIconSize(context, base)` for an icon with a size of its own). Inside
  the controller body an icon button has no padding: with the default 8 dp padding
  the box of a 48 dp button was 32 dp, a 36 dp glyph was drawn from its corner and
  looked off-centre by up to 3.6 dp (measured on the pixels of a render, not on the
  layout, which reported the box as centred). The snowflake (`ac_unit`) is 1.6 dp
  off by the shape of its glyph.
- **Colours**: Load, Unload and the Move tab's jogs, Home, Extrude and Retract take
  the theme accent (the preset or Material You), not a blue and an orange of their
  own (`controllerButtonStyle(tone: t.accent, ink: t.accentInk)`). Drying is still
  `accentBlue`: undecided.
- **Prints tiles** are one column at a large size, `controllerTileHeight` times
  `1 + (scale - 1) / 3`.
- The demo gives printer 6 (H2D) a smart plug, so the fullest Overview (four
  readings, light and plug) can be rendered.

### Camera and preview

With "Live camera" on, the Overview shows the stream. With it off, it shows the
cover of the file being printed (`GET /printers/{id}/cover`, extracted from the
`.3mf`), marked as a file preview. A file without a cover shows an image icon
and "No preview".

### Move

The rules are the printer card's movement sheet's: steps of 1, 10 and 50 mm for
the pad and Z, lengths of 5, 10 and 25 mm for extrude and retract, and the Z
direction from `bedJogDistance` — where it cannot be known the buttons give way
to a note, never a guess. Home is the full auto-home only (`G28`): the server
ignores the `axes` argument (`routes/printers.py`, `home-axes`), so there is no
per-axis home to offer.

**With the camera.** With "Live camera" on and the printer answering, the Move tab
shows the picture (`CameraPane`) beside the axes, so the head is in view while the
jogs are pressed. The axes card keeps the width it has without a picture; the
extruder card moves under the picture as a length row and Extrude beside Retract,
and on two nozzles the choice of nozzle rides in the card's title row. Nothing
scrolls. The picture is 1.9:1, a little wider than the printers' 16:9, because at
the design height 16:9 leaves the extruder buttons 40 dp and 1.9 keeps them over 44
(`cover` crops about 3% off the top and the bottom). On a wider screen than the
design (a 1000 x 392 window, say) the column is wider and the picture would be taller
than the extruder card has room for, so its height is capped at what the card can
spare (`_extruderCardMin`, which keeps the buttons at 44 dp) and it narrows instead;
where the column has less than a picture with its button needs (56 dp) there is none,
and no stream behind a 0 x 0 widget. The nozzle labels in the card's title row are cut with an
ellipsis, not shrunk: one scale over the body.
At a large text size the tab is
a scrolling page, where a picture would scroll away with the buttons, so it is left
to the Overview. Pinch or a double tap zooms it, and the corner button opens the
full-screen camera.

### Dual-nozzle printers (H2D, X2D)

- Overview shows four readings (Nozzle 1, Nozzle 2, bed, chamber); the active
  nozzle is outlined.
- Heat shows two nozzle cards. "Activate" is locked while printing, as the
  dashboard's nozzle sheet already does (`enabled: !widget.printing`).
- Move carries a Nozzle 1 / Nozzle 2 switch above Extrude and Retract.
  `POST /printers/{id}/extruder-jog` has no nozzle parameter: the server sends
  `G1 E…` to whichever extruder is active, so the switch is `select-extruder`
  (index 0 = right, 1 = left) followed by the jog.
- Chamber has a heater where the status says so (`supports_chamber_heater`, as
  the web reads it) and an airduct switch on the models that have one
  (`supportsAirduct`).

### A printer that is not a Bambu (Printbuddy)

Every control above is offered by `traitsOf(printer, status)`, never by the row's model: a Klipper's
model is free text and is not looked up in the Bambu table. Speed and Skip objects are Bambu-only (the
server answers a bare 500 to them on any other provider), Move needs G-code (an Elegoo's tab says it has
none) and keeps Z off with its own note, and Heat's targets, fans, chamber heater and airduct follow the
provider's routes and what the status says. Why, and the table: `docs/printbuddy-support.md` (stage 4b),
`docs/server-contract-traps.md`.

### Filament lock

Load and unload are off while the printer is actively printing and on when it
is paused (the filament-runout case): `status.isPrinting && !status.isPaused`
for the whole printer, as in `printer_card_details.dart`. The server checks
nothing here; the lock is ours. Whether the firmware would take a load into the
idle hotend mid-print on a dual-nozzle printer is **not confirmed**, so the lock
stays on for both kinds.

## 3. Screen saver

A bouncing box, like the old DVD logo: it travels the whole screen and turns at
the edges, and its hue changes on every wall hit (a corner hit changes it by
both). Nothing keeps a fixed position or colour, which is the point on OLED
panels. It is dim. The colour stays between green and violet: red, amber and
yellow mean a fault in this app, and a saver passing through them looked like
a printer asking for attention.

- While it is up, everything under it is inactive. The first touch only wakes the
  screen and goes nowhere else.
- Waking restarts the idle timer. With no touch before it runs out the saver
  returns, also over an open fault dialog.
- A fault that **pauses the print** wakes the screen and opens the fault dialog
  (Retry, Ignore, Stop print; Stop goes through `confirmDialog`). Closing the
  dialog leaves the print paused and the fault in the chip. The app does not
  rely on a server flag for "this fault paused the print"; it infers it: the printer is
  `paused` and lists at least one displayable fault (`_onFaults` in
  `controller_saver.dart`, run when either changes). Each fault code raises the
  alert once; a fault that clears and comes back is new again.
- A fault that has already paused the print when the controller opens raises
  nothing: the chip shows it. A fault that is a warning, whether it arrives
  before the controller opens or after, opens the dialog when it pauses the
  print.
- A printer that drops off the network lists no faults; that is not its faults
  clearing, so one already answered does not raise the alert again when the
  printer comes back. The fault view never opens twice for one printer, from
  the chip and from the alert alike.
- It is not a screen lock: it protects the panel, not the printer.

## 4. Settings

| Setting | Meaning |
|---|---|
| Start after | idle time before the saver: 1, 2, 5, 10 or 15 minutes, or *Never* |
| Brightness | the screen's backlight while the saver is up, 10–100%: this window's own brightness, not the system setting, given back on wake and on leaving |
| Wake on warnings | whether a fault that does **not** pause the print also wakes the screen; faults that pause it always do |
| Screen always on | holds the screen on while the controller is open; the saver still runs |
| Live camera | on: stream; off: file preview |

The saver needs *Screen always on*: without it the phone's own timeout turns
the screen off, so the saver's settings are locked, the switch's line says the
saver is off, and the idle timer does not run.

Stored per device, like the wall-mode settings. Choosing *Never* raises a popup
that warns the screen may burn in and asks the user to confirm the risk; the
choice is stored only once confirmed. The list of times (1, 2, 5, 10, 15) is
provisional.

## 5. Server facts this relies on

Checked in the server reference (commit `219d8a4a8`, 2026-10-09; it may lag the
live server):

- `ams/load` and `ams/unload` do no print-state check.
- `extruder-jog` takes only a distance, no nozzle.
- `select-extruder`: `extruder` 0 = right, 1 = left.
- `cover` serves the active print's cover.

## 6. Build order

Milestone 1 — foundation and Overview: settings storage, entry and shell,
Overview. Milestone 2 — Heat, Move and Filament. Milestone 3 — faults, the
alert, the screen saver and the Settings tab. Each stage is one commit; each
milestone ends with a review.

## 7. Files tab

The Files tab browses the server's library and prints a file on the controller's
printer. The working plan is local (`docs/plans/` is gitignored), so what stays
open lives here. Built: the model-compatibility guard (`gcode_compat.dart`), the
shared create service (`queue_create_service.dart`), the tab and its listing
(`controller_files.dart`), the file dialog (`controller_file_dialog.dart`), the print
screen (`controller_print.dart`) with its "More options" dialog and the cost center
(`controller_print_more.dart`, `queue_cost_center_state.dart`).

- **File dialog.** A tap on a file opens a dialog scaled like the body (the scale is
  read before `showDialog`, under the body, because the route is not): thumbnail,
  name, size, sliced-for model, print time, grams, created date, a close icon, and two
  buttons. Print closes the dialog with a choice and the tab then pushes
  `openControllerPrint`; it is disabled, with the reason on the dialog, for a printer
  missing from the roster, an account without `queue:create` (which `POST /queue/`
  asks of every source), a file that is not sliced, or a model the printer cannot
  take (`controllerPrintBlock`, in that order). Delete (through `confirmDialog`) is absent
  for an external file and for a file in an external, read-only or unwritable
  folder (`mayDeleteLibraryFile`).
- **Search.** A header button expands into a field in place of the path card (a
  dialog is inset by the keyboard and is left with about 100 dp). It applies on the
  keyboard's search action, never per key: the first search fetches the whole library.
  The applied query is a chip on the path card, cleared by a tap. A refresh or a
  folder change drops the query, as in the library screen.
- **Upload.** Picks one file and sends it into the open folder. Off, with the reason
  as the tooltip, for an external, read-only or unwritable folder. While a file is
  picked or sent the whole header and the grid answer nothing, and the path card
  carries a determinate bar; this is also what guards against a second upload. Done:
  refresh, invalidate `libraryStatsProvider`, toast. A tab left mid-upload does not
  stop the request: a success still refreshes the listing (while the controller is
  open) and invalidates the stats, without a toast; a failure writes only the log
  record.

Open points:

- **Toasts.** The Files tab and the print screen both use the screen's snackbar. Decide
  whether the controller wants a mechanism of its own before a third surface copies it.
- **Demo backend.** The library listing and delete are there; the upload route answers
  501 (as it does for the library screen), so the demo cannot show an upload end to end
  (`lib/core/demo/demo_backend.dart`).
- **Contract tests.** A library file queued from the controller sends the same fields
  as the print form, plus the new options of the More dialog; cover `cost_center_id`,
  the preheat fields and `confirm_outcome` against a docker server on `daily` and
  `latest` (`test/contract/`).
- **Chamber target stepper.** It moves in steps of 5 °C from "filament default"; 0 is
  not selectable and the maximum takes 12 taps. Revisit if it proves slow on a device.
- **The print screen takes a queue draft**, as the phone's print form does: a file's
  (`libraryFileQueueDraft`) or an archive's (`archiveQueueDraft`), both in
  `queue_drafts.dart`. An archive's draft carries the plate it ran and its sticky
  outcome request, so a reprint runs the same plate and still asks; every route the
  screen reads (plates, filament, cost) is keyed by the archive.
- **Shared provider.** `fileManagerProvider` is shared with `FileManagerScreen`, which
  the dashboard can push beneath the controller; both would then share folder and
  search state. Theoretical, noted.
- **USB-stick uploads** depend on the phone's document provider and are not verified.
- **Compatibility guard** is deliberately stricter than the server for named printers;
  an unlisted-but-working model combination is blocked. Unknown models stay compatible.
- **Device check.** Nothing here was checked on a phone: the maintainer should try the
  file dialog, a search, an upload, and Print on a billing server, a multi-plate file,
  a dual-nozzle printer and a manual filament mapping.

## 8. Queue and Archive views

The Prints tab's other two views. Editing, reordering and picking several jobs,
and an archive's delete, favourite, verdict, media, search and filters, stay on the
phone screens and the web: they are not things done at the printer (maintainer,
2026-10-23).

All three lists (Files, Queue, Archive) sit in `ControllerListBody`, which says what
a failed refresh does to a listing already on screen (`ControllerListFailureMode`).
The Archive keeps its tiles and puts the failure and a retry under them, since a
dropped connection takes nothing from tiles that are still true (maintainer,
2026-11-01; it replaced them before), and the line stays up through the retry.
The Queue keeps its tiles and says nothing: it is polled every ten seconds, and a
bar that came and went with each failed poll would flicker. Files replaces the
tiles with the failure: its old answer can be another folder's, and a user looking
at it with no word would be misled.

### Queue

- **What is listed** is what the server's own per-printer filter returns
  (`print_queue.py::list_queue`): jobs pinned to this printer, and jobs with no
  printer whose `target_model` is its model, compared case-insensitively. A
  cross-model job (#671) matches by its first candidate only, which the server
  mirrors onto `target_model`; one whose first candidate is another model is not
  listed, as on the printer card. `queueForPrinter` in `controller_queue.dart`.
- **The number on a tile** is its place in this printer's list. The server's
  `position` numbers the whole queue and defaults to 1.
- **Refreshed** every 10 s while the view is shown, as the queue screen is, and
  once the view has been built (`pollQueue`: a refresh writes the provider before
  it awaits, and the view opens mid-build).
- **Start and Remove** are the queue screen's flows (`queue_actions.dart`). Start
  puts this printer on a job that has none, so the printer picker never opens; the
  mapping dialog takes the body's scale. Remove follows `queueRemovalFor`:
  cancelling a waiting job goes straight through, as on the queue screen.
- **Start is off, with the reason**, for a printer gone from the roster, for a
  cross-model job (the server refuses a printer on it, and a bare start would let
  the scheduler run it elsewhere), and where `mayStartQueueItemProvider` says no.
  That gate is fed the job's own printer, never this one: an ownerless job for the
  model is one an update-own user may not put a printer on (403), so it is not
  theirs to start.
- The job on the plate offers no actions: Stop is on Overview.

### Archive

- **What is listed** is the server's archive with its own printer filter
  (`GET /archives/?printer_id=`), newest first (`created_at desc`), 50 rows a
  request (`controllerArchiveProvider` in `controller_archive.dart`). It is read
  again on each visit, on Refresh, and when the server announces an archive it
  changed (`RefreshWhenShown`).
- **Paging.** The next 50 are asked for when the grid builds one of its last two
  rows, which it does only as they come near the screen. Not from a footer: a
  sliver builds its first child even far off screen, so a footer that asked when
  built read the whole archive page after page. One page at a time; a failed page
  keeps what was read and its footer offers Retry; a page shorter than 50 is the
  end. The offset counts the rows the server handed over, and a row a print
  finished meanwhile pushed into the next page is kept once.
- **Print again** opens the print screen on the archive's draft
  (`archiveQueueDraft`). It is off, with the reason, by `controllerPrintBlock`: a
  printer gone, no `queue:create`, no reprint right for this print
  (`archiveReprintBlockProvider`: reprint-all, or reprint-own on the user's own,
  never an ownerless one), not sliced, a model this printer cannot take. A tile is
  quieter for the last two, as a file's is.
- A dialog's choice is acted on from the view's context, not the tile's: a refresh
  while the dialog is open may take the tile away.

## 9. Left to do

Open, most useful first:

1. **Slot number badge on Filament** (the circle with the digit) overlapped the
   material name at 200 % on a first render, when the spool was small. Check it with
   the header gone; the latest renders look right.
2. **The print-settings route at large text** (done 2026-10-28): the factor is about
   1.07, from 1.3x text the job and its options stack on the left and the mapping gets
   the wider right side, every card is as tall as its content (`ControllerCard.single(
   shrink: true)`) and the page scrolls with the buttons pinned. The Prints items' dialog
   (file, job, archive) is natural-height from 1.3x text, body scrolling and actions
   in equal shares, or one under the other across the width where a label does not fit its share (never a `Wrap`: a stacked button would keep its content width and stand at one side). The print bar's choices and submit follow the same rule.
   **Decided (A):** at a large text size the bar's note ("Printer is busy…", the wrong
   model…) is at the top of the scrolling page, not pinned. After scrolling to the options
   a disabled button has no reason on screen; pinning one line costs 30-40 dp of a window
   that has about 200 dp at 200 %. Pin only the notes that disable the button if someone
   reports it.
3. **Settings at a large size** show one card at a time behind a [Screen saver |
   Display] choice. The maintainer disliked splits in general and did not say
   whether this one stays.
4. **Unit temperature** is not shown on Filament at a large size; say if it should
   come back (the row of units has room for one more number).
5. **Tests**: the L/R mark's reader label is mutation-checked, the colour tests too;
   `ControllerRailPanel`'s width test only checks the number. No contract test is
   needed (nothing new is read from the server).
6. A second Argon round on the Filament and Move changes was not done; the first one
    (the rail, `_IconScale`, the large-text scroll) found three real bugs, all fixed.

## 10. Reference research: the BTT screen (issue #54)

Researched 2026-10-16 from BIGTREETECH's public pages, official screenshots and the
UI string table they publish; the `en-US.img` language pack and the v1.0.8.0 firmware
`.bin` were opened only as far as their structure and readable strings (no
disassembly, no bitmap extraction). Nothing from them is copied into this repo.

**The device.** "BTT" below is BIGTREETECH's 5" 800×480 ESP32-S3 touch screen
(about 686×411 dp) that talks to Bambu printers directly, in LAN mode or through the
Bambu Cloud. A phone in landscape is wider and a little shorter, so **height is the
layout constraint**. Our app already did most of what the BTT screen does, through the
bambuddy server; what was missing was a single-printer landscape layout, not new API.

**Licence, and what follows from it.** `bigtreetech/PandaTouch` is public but has
`license: null` (all rights reserved) and **no firmware source**; BIGTREETECH said in
writing (issue #351) that it will not publish it. So nothing in it — strings, bitmaps,
layout — is reusable as ours. This is an engineering judgement, not legal advice; BTT's
terms of sale were not read.

- Functions are not protected, a copied interface can be: same *kinds* of screens
  (a printer list, a filament view, a file browser are generic), own layout, icons,
  colours and wording.
- Do not copy their artwork (the mascot, the AMS spool drawing, the icon set), and do not
  use the product's name or BIGTREETECH branding in the app, the store listing or the
  in-app copy. Naming it in internal docs is fine.

**The firmware** is an MQTT client of the printer plus an FTPS client for uploads;
temperatures, fans and jogging go out as plain G-code. None of that matters here: the
app calls the bambuddy server, which already exposes the same operations as REST routes.

**Ideas carried over** because the server allows them: the guided load/unload sequence
with a failure hint per step, per-fault answer buttons, confirmation wording that names
the consequence ("cannot be resumed"), a *read only* state with a reason, a pre-flight
reminder on start. The vendor's own warning on "Always On" (burn-in) supports the screen
saver (§3).

**Mapping to the app.** Route constants are in
[endpoints.dart](../lib/core/api/endpoints.dart), actions in
[controls_providers.dart](../lib/features/dashboard/controls_providers.dart).

| BTT screen | In the app |
|---|---|
| Pause / resume / stop | `printPause` / `printResume` / `printStop` |
| Chamber light, speed profile | `chamberLight`, `printSpeed` |
| Nozzle / bed / chamber target | `nozzleTemperature`, `bedTemperature`, `chamberTemperature` (chamber only on models with an active heater, version-gated) |
| Fans | `fanSpeed` (part / aux / chamber) |
| Axis / extruder | the `move` and `extruder` control actions, `bed_jog.dart` |
| AMS view, load/unload, edit slot | AMS slot configuration, `ControlAction.ams` |
| Filament drying | `dry`, AMS drying route |
| HMS list, dismissal | `hmsClear`, `hmsExecuteAction` |
| File browser of the printer | `printerFiles*` routes (needs `PRINTERS_FILES`) |
| Skip objects | skip-objects screen |
| Multi-printer list | dashboard / wall mode |
| Print screensaver | the controller's screen saver (`controller_saver.dart`) |

No equivalent, and none wanted (the server owns it): Wi-Fi and printer setup,
cloud-mode login, firmware OTA, USB drive, power-module binding (the server's
smart plugs cover power), groups and group printing (the queue covers it).

Sources: the [PandaTouch repository](https://github.com/bigtreetech/PandaTouch) (releases,
v1.0.8.0 release notes, `Translation/en-GB.yml` and its README), its issues
[#351](https://github.com/bigtreetech/PandaTouch/issues/351),
[#39](https://github.com/bigtreetech/PandaTouch/issues/39) and
[#3](https://github.com/bigtreetech/PandaTouch/issues/3), and the
[BIGTREETECH wiki](https://global.bttwiki.com/PandaTouch.html).
