# The shared UI primitives and why they behave as they do

The form fields (`dash_input.dart` in the `dash_kit` package, not this repo) and
`lib/features/common/dash_async.dart`. The code keeps the contract; the reasons
behind the non-obvious rules are here.

## Fields and selects (`dash_kit`'s `dash_input.dart`)

- **One chrome.** `dashDecoration` (`dash_kit`) is a rounded `subCard` fill with a hairline
  border, turning the accent on focus. A field built with Material's own
  defaults reads as a different app the moment it sits next to one of these,
  which is exactly what happens in a bottom sheet. A field's `helperText` may take
  three lines (Flutter's default is one, ellipsized, which cut a two-sentence hint
  off mid-word).
- **`dashInputTheme` (`dash_kit`) is the same chrome as an `InputDecorationTheme`**, for
  `DropdownMenu`, which builds its own text field and takes no `InputDecoration`.
  It is read off `dashFieldDecoration` (`dash_ui`) rather than restated, because that is how
  the two drifted apart. `suffixIconConstraints` is deliberately absent: it boxes
  a select's arrow (`dashCombo` applies it), while a text field's own suffix icon
  is a real button whose tap target nothing here should shrink.
- **Every select goes through `dashCombo`**, never `DropdownButtonFormField`,
  whose full-screen overlay is the old Material look. Rows carry their own
  diagnostic ids: the menu opens in a route of its own, so the field's id never
  reaches them ([20-logging-guide.md](20-logging-guide.md)). `filterable` turns it into
  a combo the user may type into, which is also what makes it take focus; a plain
  select must not, or the keyboard covers the list it just opened. It is an M3
  `DropdownMenu<T>` with `expandedInsets: EdgeInsets.zero`, `menuHeight: 320` and
  `dashInputTheme`. A bottom sheet is for complex or searchable pickers only
  (colours, the core-weight catalogue). Patterns: `_combo` in
  [inventory_form.dart](../lib/features/inventory/inventory_form.dart), the subnet
  and model fields in
  [add_printer_screen.dart](../lib/features/dashboard/add_printer_screen.dart).
- **The arrow is boxed at 40 × 40 (`dash_kit`'s private `_arrowBox`).** Flutter builds it as a bare
  `IconButton` with a 48 × 48 tap target, which pushes the field to 56 while every
  text field in the app is a dense 48: in a form holding both, the select stood
  8 px taller. `suffixIconConstraints` is routed straight to that button
  (`dropdown_menu.dart`). 40 is a *ceiling*, not a preference: the button sits in
  a `Padding(all: 4)` the caller cannot reach, so 40 + 8 is the most a 48-tall
  field has room for. That is under the 48 dp target an accessibility audit looks
  for, and it costs nothing because the arrow is a duplicate affordance: the
  field's own `onTap` opens the menu whenever the select is enabled (the inner
  `TextField`), filterable or not, so the real target is the whole field.
- **`dashAnyOrOne`** is a `dashCombo` whose first row means "no filter". **Null is
  the any-row**, which is why `T` is bound to a non-null type: the picker's value
  type is `T?`, so a filter's two states need no sentinel (`-1`, `''`) between
  them. A `DropdownMenu` does hold a null row and names it at
  `initialSelection: null`. Labels are names people gave things, so they stay out
  of the diagnostic id: the any-row records as `<id>.any` and **every** value row
  as `<id>.option`.
- **`dashPickerField`** opens a picker instead of taking typed input. `value` null
  or empty means nothing is picked and `placeholder` shows in tertiary ink: that is
  the whole of how the two are told apart. A value that *is* the word "none" is
  still a value; pass it as `value`, not as the placeholder, or a deliberate "use
  nothing here" reads as an empty field. `clear` is one record rather than two
  parameters so a call site cannot give the callback and forget the id: both ids
  come from the call site, because a shared control that tags itself reports every
  use under the first one's name.

## Banners (`DashBanner`, in `dash_kit`)

One look for a banner, app-wide: a tinted tile with a glyph, a bold title, an optional
quieter subtitle and, when there is something to open, a chevron, the whole row being
the target (48 dp at least). **No button**: a line at 200 % text gets the full width
instead of competing with a one-word button for it, which in the old tinted bar wrapped
to five lines. `tone` is error, warning or info; `announce` reads it out when it appears
(the answer to the tap just made). The role (button) and the live region sit *inside* the
`MergeSemantics`; outside it they land on an empty node of their own.

`actionLabel` names what the tap does under the text ("Sign in", "Merge"); `trailing` is
a control of its own at the end (a dismiss X, the plate-clear check) that sits outside the
row's target and outside its merged semantics, so a tap on it never opens the banner.

Every banner in the app is a `DashBanner`: the setup screen's certificate and Cloudflare
Access banners (#90), `ConnectionBanner` (a wrapper that puts the margin around one), the
queue's resume banner, archive merge, no-3MF, MakerWorld login, notifications blocked, the
plate-changer refill row and the plate-clear and scheduled-drying badges in a printer card.
A new banner starts as a `DashBanner`, never as a copy of the old tinted bar. A banner with
no tap (`onTap` null) draws its `actionLabel` quiet, as a disabled button would be: the
action is under way. A banner whose action the user may not take passes no `actionLabel`
at all (the plate-changer row without the plate-clear permission).

Left as tinted boxes on purpose, because each is a note or a card inside its screen, not a
banner: the notes above the user and group form fields (`_Notice`), skip objects, slice
notices and the controller's file and list parts. If one of them grows an action, it moves
to `DashBanner` rather than getting a button. The panda card is a device control (a power
switch and a sheet), not a status line, so it is neither.

## Async state (`dash_async.dart`)

- **`AsyncFlag.orFalse`: unresolved is off.** A name rather than a spelling,
  because `!= false` says the opposite and looks just as reasonable at the call
  site. Every one of these gates a control, so loading, an error and a refusal
  must all read the same way, or a control flashes into a screen and out again, or
  leads to a route the server does not have. A gate that would rather show its
  control while the answer loads belongs on the other side of the question, in
  `ObservedCapability.whenUnknown`.
- **`offer` / `pending`**: on screen but not pressable, because nothing has
  answered yet. A button the user is waiting to press reads better greyed out for
  a moment than absent and then suddenly there. Only for a widget that **watches**
  the answer (one that cannot rebuild would sit greyed for as long as it is on
  screen), and only while there is nothing to say: a control left disabled for good
  owes the user a line saying why, next to it.
- **`dashAsync`** writes the two branches every screen words identically (the
  spinner and "could not load it, try again") and leaves the data branch to the
  caller. A screen that needs different words for a failure (the photo view, which
  explains that *this print* has no picture) still writes its own `when`. Both skip
  flags are on by default: a list already on screen should not blink back to a
  spinner because it is being refreshed underneath.
- **`dashAsyncStrip`** is the same for a section inside a screen. One `padding`
  for both states on purpose, since a section that pads its spinner differently
  from its failure line makes the page jump as the answer arrives. `height` gives
  the waiting and failed states the height the content will have, so a chart's slot
  does not collapse and spring back (the history sheets). `failureBuilder` is for a
  section that already has its own way of saying "nothing here".

## Menus and notes for a screen reader

Rules for any menu or caveat a form adds; the references are the
`_Dropdown` in [queue_edit_screen.dart](../lib/features/queue/queue_edit_screen.dart)
and the rack-position rows in
[queue_mapping_sheet.dart](../lib/features/queue/queue_mapping_sheet.dart).

- **State goes on the tagged node.** `.tagged(id, selected: …)` takes `selected`
  and `expanded`, and both ride on the same node as the identifier
  ([20-logging-guide.md](20-logging-guide.md)); a separate `Semantics` wrapper annotates
  another node, so the reader speaks of a state while the log resolves the tap
  somewhere else, or the state reaches no one. A menu row is
  `.tagged('area.menu_item', selected: isCurrent)` and the anchor field
  `.tagged('area.picker', expanded: isOpen)`. The greyed text and the radio glyph
  are information for the eye only; without the flag the reader says "button" and
  nothing more.
- **A disabled row says why in its text.** A reader announces "dimmed" and stops,
  and a sighted user sees grey with no reason. The rack-position rows carry the
  reason as a subtitle ("This rack position is empty", "Holds a 0.2 Standard
  nozzle; this filament needs 0.4 High flow").
- **`announce` (a live region) only for one note, and only as the answer to a
  tap.** The missing-G-code-snippet warning is deliberately drawn twice (next to
  the checkbox and in the Target section, so someone who came in only to change the
  printer still sees it); marking both as live regions would read the same sentence
  twice in a row, so only the copy beside the checkbox announces
  (`queue_create_screen_test.dart`, "the warning is read out once, not once per
  copy"). Notes that can all change at once (a printer switch can invalidate every
  group's rack pick) do not announce at all: a burst of announcements is worse than
  silence.
- **A note is quiet unless it will fail the work.** `inlineNote(…, urgent: true)`
  (`dash_kit`) is for a caveat about something the server will refuse *after* the
  point where the user could have done anything: a rack pick the live rack no
  longer fits (`queueEditRackPickStale`), a cost center that is required but
  unavailable. The test is not "important" but "does this stop the job even though
  the file was uploaded"; every other note on these forms is advice about a setting
  the user may change, and colouring those makes the colour stop being read.
  `urgent` colours the icon only: the light theme's amber is 2.7:1 on the palest
  card, fine for a 16 px mark and under the 4.5:1 a 12 px line needs, while the
  sentence keeps the tertiary ink at 4.6:1.

## Optimistic removal (`restoredPositionOf`, `withRowRestored`)

When a row is removed before the server has answered and the request fails, it has
to go back **into the list as it is now**, never into the snapshot it was removed
from. Restoring the snapshot is the bug these exist to stop: swipe A, swipe B, A's
request fails, and the rollback puts B back on screen, undoing whatever a refresh
landed in between. Only the row that failed goes back.

Its place is read off the rows that were around it, **never off the index it used
to sit at**. An index is wrong as soon as a second removal is in flight: delete A
then B from `[A, B, C]` and both remember index 0 (B was at 0 once A had gone), and
when both fail, both are put back at 0 and the list comes back as `[B, A, C]`, two
rows swapped although neither was deleted. Neighbours survive that: the row goes
after the last row that was above it. `before` is the list as it stood when the row
was still in it. With nothing above it left, the row goes in front of the first row
that was below it, so a row the server added meanwhile keeps its place.
`withRowRestored` returns `now` itself when something has already restored the row,
so a caller can assign the result unconditionally and a no-op stays a no-op. The
queue does its own insertion (`QueueNotifier` pins printing rows on top) but reads
its position from the same function.

## Refetching when the server returns (`_WhenServerReturns`)

It rebuilds on `ServerReachability` (`app_util`) and asks its screen to fetch again the moment
the server comes back. Without that, only the dashboard recovered by itself (it is
the one screen that polls); every other tab kept the failure it had collected in
flight mode until the user pulled it down by hand, though the app knew the
connection was back. **Only a connection failure is retried**: a 500 or a refusal
is the server's answer, and asking again the moment the radio comes back would be
a request per screen for a state nothing has changed about. `_waitingOnTheServer`
is false while a request is still in the air: it may well be the one that brings
the server back, and a second alongside it means two requests and a race over which
answer the provider keeps. Whatever it ends as reaches `didUpdateWidget`, which is
where a late failure is picked up.

## Motion (`DashMotion`, `DashRollingText`, `DashRiseIn`)

All of it lives in `app-shared` (`dash_ui` for the timing, `dash_kit` for the
widgets), so a change to how things move is a change there and a new tag here.
The app only chooses where a value follows data.

- **One timing.** `DashMotion.value` (450 ms) and `DashMotion.curve` for anything
  that follows data: `DashProgressBar`, the glyph's progress ring, a rolling
  digit. A frame that changes several of them moves them together, which is why a
  bar and the figures beside it arrive at the same moment. Nothing in `lib/` types
  its own `Duration` for an animation that follows data; the statistics charts' draws
  (`StatsRevealIn`, `HeatGrid`, the bars' fall) are longer than a value change and keep
  their own constants.
- **A figure that changes goes through `DashRollingText`**, not `Text`: the
  percentage, the time left, the clock, the layer count and the temperatures. Only
  the characters that differ from the ones in the same place roll (compared from
  the right), so `34%` to `35%` moves one digit. Between updates it *is* a `Text`,
  so a finder, the layout and a screen reader see what they would without it; the
  semantics never hold the old value. It is for one short line, not a paragraph.
- **A surface that arrives goes through `DashRiseIn`.** The dashboard plays it
  for the first screenful only: `entranceOpen` (`DashEntrance`) closes a second after the list
  first has rows, because the list builds rows lazily and an entrance on every
  build would replay while scrolling. A row that appears later, or after a refresh,
  is simply there.
- **A tab that comes back plays its entrance again** (`DashEntrance`, app-shared's
  `dash_kit`). The five tabs stay mounted, so without it the first
  screenful rose once per cold start. The mixin holds the one-second window and an
  `entranceEpoch`; a tab that was out of sight for 30 s (`entranceReplayAfter`), or
  an app that was in the background that long, opens the window again and bumps the
  epoch the next time the list is on screen (`armEntrance`, so a tab back on its History
  view waits for the queue), and `DashRiseIn(replay: entranceEpoch)` plays for the rows already built. A
  shorter absence is still what the user just saw. 30 s is the product's choice, not
  Google's: Material says nothing about replaying an entrance, and recommends a plain
  cross-fade between bottom-navigation destinations. A screen pushed from the drawer
  is built again at each opening, so it needs none of this (Projects, Finance and
  Statistics keep their own window). The visibility check keeps `TickerMode` and the
  app's lifecycle apart: a dependency change while the app is in the background must
  not read as the tab coming back (`RefreshWhenShown` had the same flaw).
- **Animations off.** `DashMotion.of(context, d)` is `Duration.zero` where the
  system turned animations off (Android's "Remove animations", which Flutter
  reports as `MediaQuery.disableAnimations`), and `DashRollingText`/`DashRiseIn`
  skip their animation entirely. A new animation reads that setting the same way
  and has a test with `disableAnimations: true`. There is no in-app switch: the
  system's is the one a person already set for every app.
- **The drawer, sheets and dialogs** (chosen 2026-12-22 from a mock-up of three
  options each). The drawer slides as Flutter's does; only its header settles,
  the icon growing from 80 % and the glow's alpha rising (`_HeaderSettle`, a
  fifth of `DashMotion.enter` in). It plays once per opening, because Flutter
  drops a closed drawer's contents, and not on a rebuild of an open one. The
  tiles stay still on purpose: a drawer dragged open by a finger would start
  their entrance mid-drag. A sheet (`dashSheet`, `dashSurfaceSheet`) arrives over
  `DashMotion.screen` on `DashMotion.enterCurve` through Flutter's own
  `sheetAnimationStyle`, and leaves with Flutter's 200 ms. A dialog opened through
  `dashDialog` (`confirmDialog`, `promptName`) fades with its route and grows from
  90 % over `DashMotion.dialog`; leaving is the fade alone. The hand-built
  `showDialog` calls keep Flutter's plain fade: moving them is a separate step,
  and a dialog that grows beside one that does not is the price until then.
  Where the system turned animations off, none of it runs (Flutter's own routes
  would only run about twenty times faster).
- **The camera tile** (`WallCamera`: the wall, the controller's overview and its Move
  tab; chosen 2026-12-22 from a mock-up, option B of three). Falling from a stream to
  snapshots: `MjpegView.keepFrameOnError` keeps the last live frame
  under the snapshots, with the retry spinner on it, until the first snapshot has
  arrived; the snapshot then fades in over it over `DashMotion.value` and the "live
  paused" marker with it (a snapshot that is refused still brings the marker, in place
  of the spinner). Later snapshots replace each other outright. When the stream is back the snapshot layer stays until the first
  live frame (across a resume, an uncover and a re-minted token too, which clear the
  error and open the stream again, and across a failed attempt of that) and fades out
  over it; the picture does not also fade in, or the two would
  dip to black. A restream is `MjpegView.restart`, not a new key, which would lose the
  frame and the error; the error builder is not run again for an error that is over,
  and the tile schedules one restream per refusal (`_refusal`), since a timer started
  by that rebuild restarted a stream that had just come back. A token refused while a
  re-mint is under way, or already replaced, mints nothing more, and a 401 counts only for
  the snapshot being asked for now. The full-screen camera
  has no snapshots and keeps its message cutting in. While the tile is on snapshots
  the last live frame stays mounted under the current one, so two decoded images at tile
  width exist for the whole fallback and not only during the fades (the frame was cached
  anyway; a snapshot is the second); the frame splitter, the 8 MB cap and the cache
  eviction are as they were ([30-android-platform.md](30-android-platform.md)).
- **No loop.** Everything here ends, so `pumpAndSettle` still settles. An animation
  that repeats forever hangs it in every test that mounts the card.
- **The queue** uses the same pieces. A pick is a cross-fade: `_CardSurface`
  fades a wash over the gradient (a gradient cannot be interpolated into a flat
  colour) and moves the border colour, and `_Picture` is an `AnimatedSwitcher`, so
  once the fade ends only the picture *or* the tick is in the tree. Keeping both in
  the tree and fading one of them looked the same and cost a hidden thumbnail per
  card, and it broke every test that counts ticks. A job that starts printing
  leaves the list for the pinned header in one frame and is built again there.
  `_QueueListState` compares the previous and the new items (`_moved`) and hands
  the card the side it came from (`wasPinned`), which becomes the `begin` of the
  border's `ColorTween`: grey to green instead of a card that appears green. The
  entries live for the frame that builds the moved cards, so a card that scrolls
  back into view later is simply grey. A
  `GlobalKey` that carried the card's state across was tried and dropped: a refresh
  that lands while a card is dragged puts the same card in the header and in the
  drag overlay in one frame, and a key cannot be in two places (a test holds the
  promoted case). The entrance window closes with a `setState`, because the list
  reads it as a prop when it builds a card, and it opens only while the Queue tab
  is the one on screen. Anything that changes
  the rows drawn (a refresh, the label filter, the sort order) cancels the drag in
  progress when it moves, adds, removes or pins a waiting row. The screen listens to
  the four providers behind the list and compares what was last built with what
  would be built now, so a poll that touches only rows the filter hides, or swaps two
  printing jobs in the header, leaves the drag alone. A sort order that
  ends manual dragging, or a pick that hides the handles, cancels it too. A dragged card that lands
  on another index throws `Duplicate GlobalKey` from `ReorderableListView`'s own
  wrapper key, and the overlay of a card in the air is only taken down after the
  frame it is cancelled in, so the cancel must not meet new rows in that frame:
  a provider that tells its listeners from inside a frame (the derived label
  filter) makes the screen keep the old rows for that frame, with the handles off, and cancel
  after it.
  A finger that has touched a handle but not yet moved is outside the list's own
  cancel, so the handles note their pointers and the cancel resolves each as rejected in
  the gesture arena (`cancelHandlePointers`), which drops only that recognizer:
  neither a synthetic pointer cancel, which would abort the card's other gestures,
  nor a bare `rejectGesture`, which leaves the recognizer in the arena. Until the frame that builds what the cancel was for,
  the handles let no new finger in (`blockHandlesForAFrame`): the ones on screen still
  count the old rows. `DashPill(rolling: true)`
  is for a count on a pill, and `DashRollingText(maxLines: null)` for a line that
  may wrap (the heating line).
- **The archive** rises its first screenful like the dashboard (`DashEntrance`,
  the window opens only while the tab is on screen) and does three things the
  others do not. The rise sits *inside* the swipe-to-delete, and the child of `DashRiseIn` keeps its
  state when a rise ends, so a swipe or the delete dialog it waits on survives. The list finds rows by
  key (`findChildIndexCallback`), or a filter inside the window would give each
  shifted row a fresh rise: a key on a `SliverList` item does nothing without it.
  A thumbnail (`MediaImage`, so also the queue's, the dashboard's covers and the
  photos) fades in over its placeholder when the first picture arrives:
  `frameBuilder` tells a first frame from one the image cache held, which is shown
  as it is. A picture that *replaces* another is not faded and does not hide it:
  `gaplessPlayback` keeps the old pixels up, `frameBuilder` is told "no frame yet"
  again meanwhile, and the stock `loadingBuilder` puts a placeholder over them as
  soon as the bytes stream in (a real server's answer is chunked, so that is the
  usual case, not the edge). `_hadPicture`, and `_sawFrame` for a swap that comes
  while the first fade still runs, hold the old picture through both; every branch
  that draws a different `Image` (a failure, no server, the credential going
  away, the demo coming or going) forgets them, since a new `Image` has no pixels
  to keep. Every placeholder inside the `Image` (loading, fade, error) is drawn
  through `_placeholderInside`, which undoes the crop's `zoom`: it is applied by
  `_clipped` to everything under it; in a box of known size it is centred in it in every phase, so the zoom
  and its undo turn about the same point whatever its size and it does not jump
  when the first frame comes; a zoom or a clip that appears under a loaded picture
  builds a new `Image`, which forgets the old pixels like any other branch. With
  animations off the placeholder is still drawn while loading: only the fade is
  skipped. A change of filter or sort dims the list to 25 % and brings it back (`FilterFade` in `lib/features/common/filter_fade.dart`, over a sliver, shared with the shelf, and letting go of a running dim when
  the system turns animations off); the search text is left
  out of what it compares, because it re-filters on every pause in typing and a
  fade per pause is a flicker. The rows that leave are simply gone and none
  move: animating their exit would hold the list at the old height at large text.
  The swipe stays in the tree while rows are being picked, with no direction, so
  starting a selection does not build every card (and play its rise) again; a
  selection does not start while a swipe is under way (`_swiping`, from
  `Dismissible.onUpdate`, and dropped by `_SwipeTracker` when the row leaves the
  tree, since a `Dismissible` disposed under a finger never says its swipe
  ended), because taking the direction away under a finger leaves
  the row stuck half-way and a fling that finishes later would ask to delete in the
  middle of picking.
- **The shelf** (Filaments tab) takes the archive's list pieces unchanged: the first
  screenful rises (`DashEntrance`, rows keyed `spool_row_<id>` and found again by
  `findChildIndexCallback`, with the header taking place 0), and `FilterFade` dims
  the list on a change of filter or sort, not of the search text. The key it
  compares is the filters JSON-encoded, not joined (`{"A,B"}` and `{"A","B"}` must
  differ), and the direction counts only for a sort that has one: the standard
  order ignores it, so flipping it moves nothing. On the tile, the weight and the
  two figures above the shelf (count, consumed) go through `DashRollingText`; the
  card and the bar's colour move over a tint (`AnimatedContainer`,
  `TweenAnimationBuilder<Color?>`, since `DashProgressBar` glides its value but
  switches its colour), and the *Low* badge fades and makes room for itself, in or
  out, together over one tint (one `TweenAnimationBuilder`: an `AnimatedSwitcher`
  keeps the outgoing badge's full width until its fade ends, so the title would
  wait a whole tint for the room back, and a zero-length `AnimatedSize` re-dirties
  its own layout where animations are off). A tile that is low from its first frame is drawn with the badge, so one
  scrolling back into view does not play it again. From the large-text scale (`dashLargeText`) the badge leaves the
  title row for a line of its own under the title, which opens downwards over the
  same tint: beside the material tag it left the title no room and the row
  overflowed. Not in the meta `Wrap`: a badge growing there would
  push the weight onto another line the moment it crossed a run's width. `SpoolSwatch` moves between
  colours only where `animate: true`: the tile and the form's previews, which stay
  with one spool. Anywhere else (the colour catalogue, the label list, the AMS slot
  options) a list is matched by place, and a filter hands the same swatch to
  another spool, which would cross-fade between two unrelated colours. The detail
  sheet keeps a snapshot of the spool it was opened with and does not follow the
  shelf, so there is nothing there to animate.
- **The printer card** (dense layout) moves what a status frame or the plug poll
  changes. The plug button's watts roll like any figure; switching the plug moves
  the label out of and back into the button's width over 450 ms
  (a `Align.widthFactor` inside a `ClipRect`, **not** `AnimatedSize`, which re-dirties
  its layout where animations are off), still showing the last reading while it
  does; the icon cross-fades and the ink, the border and the dimming of a locked
  button change over 400 ms. The label stays under an `Opacity` even at 1.0: another
  widget type there would build the rolling text again and cut a roll in flight. At zero width the
  label is out of the tree, so a plug that is off has no text for a finder to match
  (a reader hears the tooltip either way: the button excludes what is inside), and a plug that is off from its first frame never builds one. The farm
  total and the power sheet's figures roll too, and each bar segment tweens its own
  watts (a segment that stops drawing shrinks to nothing, one that starts grows from
  it) on the same 450 ms, so the bar and the numbers beside it arrive together. The
  whole bar narrows to the track's start as the total goes to zero, and widens
  from it: the shares alone stay at 100 % until the last frame. A run is keyed by
  its group (the printer it feeds, or the unassigned plugs), not its place, so a
  group that goes away does not hand its state to the next one; a group added or
  removed while the sheet is open appears or goes at once (but the first one to
  draw, on an empty bar, widens the bar from nothing over 450 ms).
  An AMS slot tile rolls its percent and grams, glides its bar (`DashProgressBar`
  in place of the stock indicator) and moves every colour it owns (swatch, edge, the
  inks, bar) and the outline's width (1 to 2 dp for the slot that feeds the print) in one `SlotTileLook` tween, so the green edge moving to the slot that takes
  over, or a spool swapped in, is one 400 ms change. `SlotTileLook` compares by value, or
  every status frame would restart the tween under a tile whose colours did not
  change. A fan cell rolls its speed and moves
  its ink between neutral and blue. The sections that come and go with the printer's
  state (HMS panel, print strip, preheat panel) go through `DashSectionReveal`
  (`app-shared`, `dash_kit`): a non-null child grows to its height
  while it fades in and rises 8 dp, null shrinks and fades it (sinking the same 8 dp,
  so a section turned round half-way continues instead of snapping), and the *last* child
  stays on screen while it leaves, because its data (a print's name) is gone by
  then. A leaving section is out of semantics and takes no taps, and is dropped from
  the tree when its controller is dismissed (a status listener builds the frame
  without it; without one the hidden strip stays and keeps what it ticks alive). A
  card built with its section already there shows it at once. A test that asserts a
  section is gone must settle first. The three sections on the dense card are keyed (`section.hms`,
  `section.print`, `section.preheat`): a frame with no status removes the plate-clear
  banner above them and the temperatures and everything from the tools down, and a section matched by place
  would be built again at once instead of leaving.
- **Maintenance** moves what the hours change and what a person opens. A task row's
  status line rolls (`DashRollingText`, wrapping allowed, since it is a localised
  sentence), and the bar, the status ink and the check button follow the task's
  urgency (green to orange and back) in one `TaskRowLook` tween on 400 ms, the time
  the tile takes to change colour itself (the tile's curve is linear, the rest's is
  `DashMotion.curve`); `TaskRowLook` compares by value, or
  every refresh would restart the tween under a row whose colours did not move. A
  printer's hours roll, and "N due" (`_DueBadge`) grows out of the header's width when
  the first task falls due and shrinks away when the last is done, as the plug's
  label does: a width factor under a clip, the last count kept while it leaves,
  `begin` named from whether that printer had nothing due when its badge was first built (a tween made with
  only an end starts at it), out of the tree at zero width. A printer's section
  opens and closes through `DashSectionReveal` on the app's own timing, the
  chevron turns on `DashMotion.value`, and the rows of an opening section rise one
  after another (`DashRiseIn`, the first six, then together); a section that is
  open when the screen opens has its rows in place (`_rowsRise` starts `false`, is set
  to whether the section is open on each tap, and goes back to `false` after a second,
  so a task arriving in a section opened long ago appears as it is). The first screenful of printers rises like the dashboard's
  cards (`DashEntrance`, one second after the list first has rows, opened only
  while the tab is the one on screen), keyed by printer id so a refresh keeps each
  section open. The log dims over a different printer's history and brings it back
  (`FilterFade.box` over the whole list, not the rows: the new printer may still be
  loading when the dim starts, so a load that outlasts the 450 ms shows its rows
  without a fade; the dim is not keyed on the data arriving as well, which dimmed a
  first load and a quick switch twice), and its first screenful rises with keyed rows under
  the same window. Picking another printer closes the window at once (the dim is
  its entrance); after the window a page loaded or a refresh shows new rows as they
  are, and inside it the keys only keep the rows already on screen from rising
  again.
- **Statistics** (`lib/features/stats/`) moves what a new range changes and draws each
  chart once. **A range or user change keeps the old figures on screen** while the new
  ones load (both `skipLoadingOnReload` and `skipLoadingOnRefresh` keep the body, except
  over a failure, below; `skipLoadingOnReload: false` blanks the whole body into a spinner and
  builds it again, so nothing could move) and
  a thin `LinearProgressIndicator` at the top says it is loading. `statsComputedProvider`
  holds the previous aggregates for the same reason: `whenData` on a reload hands back a
  bare loading state, and the computed cards vanished. Pull to refresh no longer blanks
  the body either: `StatsNotifier.refresh()` assigns a bare loading state, which Riverpod
  reports as a reload (`ref.invalidate`, which the pull does to the list behind the
  computed cards, reports a refresh instead), so it is `skipLoadingOnReload` that keeps
  the cards, and the screen knows it is pulling (`_pulling`) to leave out the thin bar and
  the spinner of a failed load; the thin bar then stays for the list that is still
  loading after the pull has ended. A failed load asked again still
  shows the spinner (both flags are `_pulling || !stats.hasError`: a retry and an
  invalidation from elsewhere are told apart from a pull), so the retry
  looks like it did something; the list behind the computed cards is watched only once
  there is a body.
  What moves: the overview figures, the ring's label and the success legend's counts roll (a material's name does not)
  (`DashRollingText`); `RingGauge` moves its arc and its colour (value on
  `DashMotion.value`, colour on `tint`) and, built first, stands at its value (a
  tween made with only an end starts at it); a bar list's bars move from where they
  are (`GrowingBar`, which `DashProgressBar` cannot be: it starts every bar at its
  value), and fl_chart's own morph is set to `DashMotion.value` for the line and the
  donuts (its default is 150 ms, linear). **A first showing plays once per card per
  visit**, not per build: `StatsMotion.claim(id)` is true the first time and false when
  the lazy list builds the card again after scrolling away or a refresh. It draws a
  line from the left and a donut clockwise (`StatsRevealIn`: a clip that is switched
  off, not removed, when it ends, so the chart keeps its state), rises a bar list's rows
  (`DashRiseIn`, the first six) and grows each bar once its row is half risen, and pops
  the heatmap's cells along a diagonal. The heatmap is one painter (`HeatGrid`), not a
  `Container` per cell: it has up to 371 cells and all of them animate; a new colour of
  the same grid fades, another shape replaces it. The first three cards rise like the
  archive's (`StatsMotion.entranceOpen`, one second, started while the screen is the one on
  screen). The three bar charts (print duration, habits, time of day) draw their own
  bars: `fl_chart`'s morph is off (`Duration.zero`) because it slides every bar while the
  axis numbers hop with the new scale. A first showing grows the bars one after another
  from the left over the same 0.9 s as the lines; a change of metric or range lets the
  drawn bars fall to the baseline (0.2 s), changes the axis on the empty chart, and grows
  the new bars in the same wave, so a change mid-fall or mid-growth falls from what is
  on screen. Identical figures (a refresh) do nothing. Not moved: the failure analysis
  card.
- **Projects and Finance** take the archive's pieces. The project list and the ledger
  rise their first screenful (`_entranceOpen`, one second from the first rows) and
  `FilterFade.box` dims them on a change of status, type or cost center. Counts, the
  stat tiles, the balance and the budget figures go through `DashRollingText`;
  `ProjectProgressBar` glides both segments, `ProjectStatusChip` and the budget bar
  move their colour over a tint (the bar turns red as it fills). The ledger's own rule
  is by id: `_seenRows` holds every row that has been on screen, so a page from "load
  more" or a row a refresh found rises in (staggered among the new ones) and a filter
  that builds a seen row again does not replay it. A count of rows shown was tried
  first and mistook the oldest row for a new one when a refresh prepended one. The
  status line under a project file (`_FileStatus`) moves when the counts are read
  again while something is queued or printing: the bar and the finished count change
  colour on one tint (two `TweenAnimationBuilder`s with the same duration and curve),
  a count rolls (`DashRollingText`), and the words "printing", "queued", "failed" and
  "rejected" slide in and out beside the others. They are laid out by `WordFlow`
  (`dash_kit`, app-shared), not a
  `Wrap`: a `Wrap` breaks a line by the width a child has at that moment, so a growing
  word starts on a line it will not stay on and drops down mid-slide, and a word that
  is not there still costs its spacing. `WordFlow` breaks lines by every word's full
  width (a word above 0 counts, at 0 it does not), so a word is on its final line from
  its first frame and the gap is exactly the spacing; only the room taken along the
  line and the height of a line follow the reveal. The fade and the clip to the
  revealed part are the child's own (`_WordSlot`); a word on its way out is out of
  semantics and stays on screen while it leaves. A word that is there when the file is
  first shown is simply there. Left to right only. A word that leaves lets the next
  line's words move up only once it is gone, in one step. A file leaving the list
  because a status filter no longer matches it does not move.
- **The bottom navigation** moves in three ways. The screen changes by Material's *fade
  through* (`DashFadeThroughStack`, app-shared's `dash_kit`, wired in as the shell's
  `navigatorContainerBuilder`, `shellTabContainer`): 90 ms for the old one out, then 210 ms
  for the new one in, growing from 92 %. The five branches stay mounted with
  `Offstage` and a `TickerMode` per branch, as in go_router's own `IndexedStack`
  container, so what tells a screen it is out of sight (the tab timers, `DashEntrance`)
  is unchanged; the wrapper widgets around a branch are the same whatever it is doing,
  so a change never builds one again. The tab tapped changes its colour over
  `DashMotion.tint` and, on a tab that has a filled twin of its glyph, the outlined one gives way to it
  by a cross-fade (`AnimatedSwitcher`, keyed by `selected`; the two SVG glyphs only
  tint, since a glyph faded against itself dips to 75 % half way). The count on a tab (`_NavBadge`) scales and
  fades in at one and out at zero, and keeps its last number while it leaves; a count
  already there on the first frame is drawn as it is. Material names fade through for
  exactly this, and its `NavigationBar` animates the selection too, with a pill the
  app does not draw. The drawer, sheets and dialogs are covered by their own bullet
  above.
- **The controller** (`lib/features/controller/`) moves its figures the same way: the
  Heat ring glides (`TweenAnimationBuilder` round the `CircularProgressIndicator`, no
  `begin`, so the first frame stands at the reading), the reading in it and the
  Overview's percentage are `DashRollingText`, and the heat pictogram changes colour
  over `DashMotion.tint` (blue off or cooling, orange heating or at target, as
  `gaugeInk` decides). The figures that must not follow the system font sit under a
  `MediaQuery` that resets the scaler, because `DashRollingText` reads the ambient one.
  The "actual / target" reading is two rolling figures in a `Row`: the actual one is
  bounded by the row and the target is the `Flexible` that gives way. Two equal
  `Flexible`s cap each at half the row and cut a pair that fits.
  The fan's percentage and the Filament tab's figures (what is left in a slot and its
  grams, the unit's humidity and temperature) are `DashRollingText` too; a slot's ink
  and a fan's move over `DashMotion.tint` when a spool drops under the low mark or a fan
  starts or stops. A slot's grams arrive after its first frame (the inventory loads
  separately). The percentage and the grams are two figures, so the arrival of the
  grams rolls nothing of its own: the grams are simply there, and the percentage rolls
  only if the inventory reports another one than the printer did (88 % for 82 %). A test
  reads the card after `pumpAndSettle`.
- **The controller's tab switch** is the same fade through as the bottom navigation, by
  another widget: `DashFadeThroughSwitcher` mounts **one tab at a time** (the camera
  view and the tabs that poll must not run behind another one; the stack keeps every
  branch mounted). The new tab is built on the first frame of the change, so what it
  loads is there when it fades in; the old one is dropped from the tree as soon as it
  has faded out (the first 30 % of `DashMotion.screen`), which keeps the two tabs
  mounted together for 90 ms and no longer. Each tab is a `KeyedSubtree` keyed by
  `ControllerTab`; a widget without a key is refused. The numbers are shared with the
  stack in `fade_through.dart`, so the two cannot drift apart.
- **The wall mode** (`lib/features/wall/`) is looked at from across a room and
  nobody touches it, so a motion there answers one question, "what changed?", and
  ends. Nothing loops: an always-on screen that redraws all night for a glow is what
  this rules out and the burn-in guard's
  2 px step every 3 minutes stays a jump, which nobody sees.
  - **Figures:** the percentage, time left and layer roll (`DashRollingText`), the
    bar glides, and the counts in the panel and on the rail roll, the rail's colour
    moving with a fault.
  - **A print that ends** while the wall watches: `WallHalo` sends one green ring off
    the tile, the percentage gives way to a tick that is drawn on, the state pill
    crossfades. **A fault that appears** does the same in red, twice, and its pill pops
    in and the border comes in over a tint. A tile built already finished, or already
    faulted, or hit by the frames that follow, stays still: `_signalEpoch` is bumped
    only on a change between two frames (`was.isPrinting` then finished; no fault, then
    one).
  - **The halo is always a `DecoratedBox`**, an empty shadow at rest: a box that
    appeared only while a pulse ran would change the tile's tree and build it, camera
    stream and all, again. The tile's `Stack` children are keyed for the same reason
    (a fault coming and going shifts the caption's slot otherwise).
  - **Offline** dims over `DashMotion.value` and the cloud crossfades in; the 15 s
    debounce is unchanged.
  - **The panel's lists** (`WallRows`): a row that arrives opens its room and fades in,
    one that leaves fades out and closes it, and a closing row keeps its place. The
    list the wall opened with stands as drawn, "nothing here" waits for the last row
    to close, and two equal rows (the same fault twice) get an index each so their keys
    differ.
  - **The side column slides** between rail and panel (`_PanelSlot`), the old shape
    fading out as the new one fades in. The grid takes the room frame by frame, so
    every tile's size changes for 450 ms: the camera picture is decoded at a width
    stepped up to 128 px (`decodeWidth`) instead of at each frame's, and the column
    count may change on the way, which moves the tiles once.
  - **First screenful and camera:** the tiles rise in one after another (the
    dashboard's `DashEntrance` window), and a stream's first frame comes up from black
    (`MjpegView.fadeIn`, the first frame of a stream only). The fall from a stream to
    the snapshot and the way back are cross-fades, above.
- **Not covered:** the watch keeps its own, still values; `lib/wear/` does not use the
  shared widgets.
