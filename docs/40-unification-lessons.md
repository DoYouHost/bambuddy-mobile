# Unification lessons

What the successive de-duplication passes over the UI and core code left behind:
where each shared helper lives, the traps that cost debugging time, and the merges
that were measured and **rejected**, so nobody proposes them a second time.
**Read it before extracting a helper from code that merely looks repeated.**
Per-helper reasoning lives in [30-ui-primitives.md](30-ui-primitives.md),
[30-test-harness.md](30-test-harness.md) and [40-conventions.md](40-conventions.md); this file
is the map and the decisions.

## Rules that survived

1. **Count the call sites and read what each one does before extracting.** Twice
   the right answer was a test, not a helper.
2. **Check whether the theme already does it.** `buildDashThemeData` (`dash_ui`)
   sets `TextButton`'s foreground to the accent ink, so a call site repeating
   `TextButton.styleFrom(foregroundColor: …)` is deleted, not wrapped. A button that
   is a *state* rather than an action (`onPressed: null` for good) gets its colour
   from `disabledForegroundColor`.
3. **A unification keeps each call site's behaviour.** It must not spread a rule
   that made sense in one place over all of them; a flag per difference is the sign
   the merge is wrong.
4. **Before changing a size, grep the number, not the widget.** `_HeaderLine` in
   [printer_card.dart](../lib/features/dashboard/widgets/printer_card.dart)
   subtracts the leading glyph square's width from the line, so growing the tile
   from 34 to 36 silently took 2 px from the name's guaranteed width. The number
   is now the named constant `glyphSquare`.
5. **A test that scans sources matches content, not line layout.** `dart format`
   moved a `?.add(` to a new line and broke the first version.
6. **Log the event, not the intent**, or the log fills with flows that did nothing
   ([20-logging-guide.md](20-logging-guide.md)).

## Where the shared code lives

| What | Where |
| --- | --- |
| `DashIconTile`, `DashProgressBar`, `ThumbnailPlaceholder`, `SheetSurface`, `InlineNote`, `TappableCard`, `DashStepper`, `dashCombo` / `dashPickerField` (`dash_input.dart`), `screenListPadding` (padding of every screen list), `ButtonPair`, `confirmDialog` | `dash_kit` package |
| `DashPill`, `DashSpace`, the `cardBox` and `subCardBox(radius)` decorations, `buildDashThemeData` | `dash_ui` package |
| `textWidth` (`text_measure.dart`), `classifyDioException` (`dio_failure.dart`), `ServerReachability` | `app_util` package |
| `testWithClock`, `identifiersIn`, `byLogId`, `settle`, `usePhoneWindow`, `ScriptedAdapter`, `RequestLog` | `app_test_kit` package, re-exported by [test/helpers.dart](../test/helpers.dart) |
| `FactRow`: a fact as the label on the left and its value on the right, read first, with an icon where the list has them (a spool's details, a user's, a nozzle's figures); the label takes up to 45% of the row and the value the rest, at its end; `stacked` and `below` for free text and a note under the row | [fact_row.dart](../lib/features/common/fact_row.dart) |
| `SectionLabel`: the small heading over a group, one look (bold, secondary ink, capitals, `DashTracking.caps`) and a heading for a screen reader; a card's title is another role (`titleSm`, `titleMd`) |
| `_StepSlider`, `_TargetNumeral`, `_HeldWhen` in [printer_card_target.dart](../lib/features/dashboard/widgets/printer_card_target.dart): the −/+ buttons, slider and presets of the temperature, Panda Breath, fan and drying sheets, the big number above them, and the dim-and-block that takes the keyboard with it |
| `dashAsync`, `dashAsyncStrip`, `BusyLine` | [dash_async.dart](../lib/features/common/dash_async.dart) |
| `plate_clear`, `openWebLink`, `showApiFailure`, `MediaImage` | `lib/features/common/` (`plate_clear.dart`, `web_link.dart`, `api_failure_snack.dart`, `media_image.dart`) |
| `ObservedCapability`, `ActionOutcome`, `mapDioException`, `guard` and its variants (`guardAbsent`: named statuses mean "nothing here", the rest is mapped), `MediaAuthService` | `lib/core/api/` (`observed_capability.dart`, `action_outcome.dart`, `api_exceptions.dart`, `media_auth.dart`) |
| `treat404AsAbsent`, and `treatPathCaptureAsAbsent` for a route an older server reads as `/<resource>/{id}` and refuses with a 422 (`/archives/merge-count`, `/queue/batches`) | [observed_capability.dart](../lib/core/api/observed_capability.dart) |
| `dashboardWatchedProvider`: the app in the foreground and the dashboard on screen, what the smart-plug and AI-detection polls run on; `absentOrRefused` (`api_exceptions.dart`): the `guardAbsent` statuses of a feed that shows nothing on a 404 or a 403 | [dashboard/providers.dart](../lib/features/dashboard/providers.dart), [api_exceptions.dart](../lib/core/api/api_exceptions.dart) |
| `printerListProvider`: every printer's configuration, no statuses, for any picker or filter that names printers | [providers.dart](../lib/providers.dart) |
| `tintBox(accent, {radius})`: the washed, outlined box of a banner or notice, and of an accent row or chip when it passes its own radius; `bodyBoldPrimary`: a heading inside a sheet or a row's main line; `caption` and `pillText(tone)`: the small tracked text of a temperature tile or a sheet's caption, and of a pill | [dash_theme.dart](../lib/core/theme/dash_theme.dart) (`BambuddyAccent`) |
| `verdictLook`: a kept or binned print's label, icon and colours, for the card's mark and a run's pill; each keeps its own "awaiting" | [print_outcome.dart](../lib/features/archive/print_outcome.dart) |
| `dateTimeFromJson`: server times are converted with `toLocal()` once, here, and nowhere else; `intListFromJson`: a server-sent id list | [json_utils.dart](../lib/core/models/json_utils.dart) |
| `TrayLayout`, `globalTrayId`, `rackExternalLabel`: a slot's numbers on any printer, the H3C's rack included; `mappingSlotLabel`: a slot as the filament mapping names it, on the phone's form and the controller's | [slot_addressing.dart](../lib/core/ams/slot_addressing.dart), [filament_mapping.dart](../lib/core/ams/filament_mapping.dart) |
| `detachFrom`, the handles of a flow that outlives its widget | [app_context.dart](../lib/core/app_context.dart), see [20-riverpod-traps.md](20-riverpod-traps.md) §6 |
| `taggedPayload` / `parseTaggedPayload`: a notification payload is `<kind>:<fields>:<serverTag>`, the tag appended in one place so a new kind cannot forget it (HMS, maintenance and outcome use it; what a field means stays with each parser, and maintenance still reads the bare list older builds wrote) | [background_api.dart](../lib/core/notifications/background_api.dart) |
| `_Feed<T>` in the WebSocket client: one broadcast stream per kind of frame, offered each frame in order. A new kind is a field, a `_feeds` entry and a getter, and `ws_client_test` has one frame per kind | [ws_client.dart](../lib/core/api/ws_client.dart) |
| `printerModels`, `printerModelOf`, `mapModelCode`: one row per printer model with its codes and traits (airduct, enclosure fan, two nozzles, bed slinger, rack AMS). A new model is a new row. The chamber heater is not one of them: the status says it (`supports_chamber_heater`), as the web reads it. A code matches as written, a name also without spaces and dashes. The add form's series list stays its own, held to the table by a test | [model_registry.dart](../lib/core/printers/model_registry.dart) |
| `_idleReport(id)` in the demo: what every connected, idle printer reports; a machine spreads it and writes what is its own | [demo_backend.dart](../lib/core/demo/demo_backend.dart) |
| `createBrokerPrinter`, `reportUntil`, `replayToPrinter`: a contract test's own printer on the stand-in broker, its report published until the status shows it, and a recorded write replayed with the command the printer got | [contract_harness.dart](../test/contract/contract_harness.dart) |
| `KeyedTimers`: one pending timer per key, a new one replacing the last (the hold of an optimistic value, the debounce of a save); `SerialQueue`: writes one at a time. A failure reaches only a caller that awaits `run`, so a fire-and-forget one awaits it in an `async` callback or loses it | [keyed_timers.dart](../lib/core/keyed_timers.dart), [serial_queue.dart](../lib/core/serial_queue.dart) |
| `_Override` in the printer controls: one optimistic value as a key, a read and a write, from which putting on, taking back and letting go follow | [controls_providers.dart](../lib/features/dashboard/controls_providers.dart) |
| `_sendAndClose`: a printer card sheet's command, closing the sheet once it went through (Panda Breath, air purifier) | [printer_card_target.dart](../lib/features/dashboard/widgets/printer_card_target.dart) |
| `closeOwnRoute(context, [result])`: a sheet or view that closes itself after an `await`, whatever came on top or however far it has slid away; a bare `pop()` there closes the screen under it (`dismissed_windows_test.dart`: add a row for a new window). `ownRouteShown` before going on after an `await`: a dismissed sheet is still `mounted` while it slides away | [own_route.dart](../lib/features/common/own_route.dart) |
| `FixedStatuses` (`report`, `put`), `SwitchableProfile` (`set`, `moveTo`), `HangingConnection`: statuses, a server and a socket that only the test moves | [test/helpers.dart](../test/helpers.dart) |
| `TimerFactory`, the injectable timer | [offline_debounce.dart](../lib/core/printers/offline_debounce.dart) |
| `startQueueItem`, `removeFromQueue`: a job's Start and Remove, from the queue screen and the controller alike | [queue_actions.dart](../lib/features/queue/queue_actions.dart) |
| `QueueThumbnail`, `queueStatusLabel`, `queueStagedLabel`, `queueTargetLabel`; `pollQueue` (in `queue_providers.dart`) for a screen that shows the queue outside its tab | [queue_item_view.dart](../lib/features/queue/queue_item_view.dart) |
| The controller's list tiles, header, chip and failure message; the frame of an item's dialog | [controller_list_parts.dart](../lib/features/controller/controller_list_parts.dart), [controller_detail_dialog.dart](../lib/features/controller/controller_detail_dialog.dart) |
| `libraryFileQueueDraft`, `archiveQueueDraft`: what a print form, the phone's or the controller's, is opened on | [queue_drafts.dart](../lib/features/queue/queue_drafts.dart) |
| `ColorDot`: a colour as a round mark (hairline or a ring); `colorDisplayName`, `colorNameCatalogProvider` and `ref.watchColorNames()`: a colour's name and the catalogue it comes from; `colorHexLabel` (`color_names.dart`): `#RRGGBB` | [color_dot.dart](../lib/features/common/color_dot.dart), [color_catalog.dart](../lib/features/common/color_catalog.dart) |
| `printRunStatusLabel` and `printRunTone`: a run's status word and colour | [print_run_labels.dart](../lib/features/common/print_run_labels.dart) |
| `ProgressRingPainter`: the screen saver's and the statistics' ring, pixel for pixel what each drew | [progress_ring.dart](../lib/features/common/progress_ring.dart) |
| `controllerPrintBlock`: why the controller may not print a file or an archive | [controller_print.dart](../lib/features/controller/controller_print.dart) |
| `buttonAt`, `useLogicalWindow`, `mockImmersiveChannels`, `landscapeRedmi` / `landscapePixel`; `FakeQueue`; `FakeArchives`; `pumpControllerScreen` | [test/helpers.dart](../test/helpers.dart), [queue_fakes.dart](../test/features/queue/queue_fakes.dart), [archive_fakes.dart](../test/features/archive/archive_fakes.dart), [controller_harness.dart](../test/features/controller/controller_harness.dart) |
| `writesOf` / `expectSentAsRecorded` / `replayWrites`: a screen's writes recorded by its widget test and replayed by a contract test, the live id swapped for the first all-digit path segment | [test/contract/sent_writes.dart](../test/contract/sent_writes.dart) |
| `inertDashboardPollOverrides`: the dashboard's polls silenced, for any test that puts a printing card on screen | [test/helpers.dart](../test/helpers.dart) |
| `FileCardLead`, `FileCardTitle`, `FileTagRow`, `fileCardColors`: a library card's thumbnail or tick, name over facts, and capped tags, for a file and for a group of versions | [version_group_tile.dart](../lib/features/files/version_group_tile.dart) |
| `jsonReply`, `heldReply`: a `ScriptedAdapter` step's JSON answer, at once or when the test says; `inertPrinterCardOverrides`: the printer card's side reads (not the profile, media auth or inventory backend) | [test/helpers.dart](../test/helpers.dart) |
| `mockActiveQueue`, `expectPrinterSave`: the queue screen's two opening reads; the edit-printer form's check and save | [queue_fakes.dart](../test/features/queue/queue_fakes.dart), [edit_printer_expect.dart](../test/features/dashboard/edit_printer_expect.dart) |
| `textScaled(scale)`: the `builder:` for a run at 150 % or 200 % text, for `plApp` and `pumpPhone` | [test/helpers.dart](../test/helpers.dart) |
| `mintContractApiKey`, `apiKeyClient`, `contractApiKeyDio`: a contract test's API key, waited for until committed and deleted with the test; `firstRequest`: what the server published to the stand-in printer | [test/contract/contract_harness.dart](../test/contract/contract_harness.dart) |
| `CopiesRow`: "how many copies" as a label and its stepper on one line, from the queue form and both label sheets | [copies_row.dart](../lib/features/common/copies_row.dart) |
| `nozzleFlowName`, `slicedNozzleLabel`, `fittedNozzleLabel`: a nozzle's flow, and size with flow, for what a file was sliced for and what a rack position holds. Naming only: which position fits stays with `rackSlotFits`, which knows just standard and high flow, as the web does | [nozzle_labels.dart](../lib/features/common/nozzle_labels.dart) |

## Traps that cost real debugging

- **`DropdownMenu` keeps its selection when the entry list changes.** In the Flutter
  version used, `didUpdateWidget` adopts a new `initialSelection` only if the value
  is among the entries. When the options' *range* changes (another printer, so other
  AMS slots), give the `dashCombo` a `ValueKey`, or the field shows empty while the
  state still holds the old value. The arrow's 8 px of extra height is in
  [30-ui-primitives.md](30-ui-primitives.md).
- **`ResizeImage` with both width and height decodes exactly to the box** and
  stretches a source of another aspect ratio. Cap `cacheWidth` only, so
  `BoxFit.cover` can crop (`_decodeWidth` in
  [media_image.dart](../lib/features/common/media_image.dart)).
- **A `DioException` fake needs `type: DioExceptionType.badResponse`.** Without it
  `classifyDioException` never reaches the status switch, so a 403 fake does not
  come out as the forbidden case and the test passes for nothing.
- **Order inside `MediaAuthService.invalidate()` matters**: the verdict "this route
  is absent" is read before `_media.invalidate()`, which clears it (commented at
  the call).
- **A shared control takes its diagnostic id from the call site**, never builds it
  by interpolation (`'$id.clear'`): the coverage scan does not see interpolated tags
  ([20-logging-guide.md](20-logging-guide.md)), and one id for six instances reports them
  as one. Hence `clear` is a `({String id, VoidCallback onPressed})` record. Ids are
  wire values; renaming one orphans reports already filed.
- **`action_tag_vocabulary_test` sees only literal `id: '…'`, `logTag('…')` and
  `.tagged('…')`**, so a shared widget takes the id as a parameter.
  `spacing_scale_test` rejects even a bar's `SizedBox(width: 4)`: name the constant.
- **A regex replace across many files**: diff the log ids and `onTap` handlers
  before and after (`git diff | grep`), and cut a class by its exact text; matching to
  "the end of the block" once swallowed half of the next class.
- **A comment sweep for Polish needs two filters**: diacritics *and* common Polish
  stopwords. A sentence written without the diacritics passes the first.

## Deliberately not unified

- **The `_asked` / `_answered` pair of the roster and detection polls** (2026-12-29). Two
  integers and one comparison each; what counts as answered differs (an API error does
  not, an expired session does, a resume counts everything), and that is the logic.
- **`saveDetectionCamera` and `saveWledConfig`.** Both PATCH a printer, but one keeps the
  server's reason and proves the field was stored; what they share is the `_dio.patch` call.
- **The saves that pop only while their sheet is on top** (external slots, edge access,
  project form). They stay open under another route, where `closeOwnRoute` would remove them.
- **The copies steppers of the slice screen and of a pipeline run** (2026-12-29). Both
  sit in a `ListTile` with an icon and a subtitle, not `CopiesRow`'s plain line.
- **The two maintenance screen tests' `ProviderScope`s** (2026-11-30). They share four
  overrides (repository, preferences, profile, user); the log screen adds its own
  overview, gate and leave-the-screen switch. A helper would be about as long as what
  it saves in two places.
- **A switch row widget for the light row and the Panda Breath row.** Same box
  (that is `tintBox(radius: xl)`), but the light row toggles on a tap of the whole
  row, the Panda row opens a sheet and toggles only on its switch, which is its
  own 48 dp target, and it carries a second line and a state where no switch is
  offered. A widget for two would take a subtitle, a tap mode and a no-switch
  flag.
- **The tile caption and the pill text stay tight.** A temperature tile's text caption
  (an unknown sensor's; the Panda Breath's was one until it got a pictogram) shares a
  line with the setpoint, and `tempGridColumns` measures it; at the
  heading's `caps` tracking "PANDA BREATH" would have turned the two-column grid into
  one on a 360 dp phone. They are `caption` and `pillText(tone)` in the theme, and
  `BambuddyAccent.caption` is what the grid measures with, so the measuring and the
  drawing cannot drift apart.
- **Three tracked texts are not headings:** the Bambuddy wordmark, the "ID" badge
  of a skip-objects row and the card titles. `tracking_roles_test.dart` lists the
  first two by name.
- **The queue bulk-edit rows' keyboard hole.** `IgnorePointer` alone leaves a
  focused control answering Enter (measured). `_HeldWhen` closes it for the
  card's sheets; `queue_bulk_edit_screen.dart` still dims with `Opacity` and
  `IgnorePointer` at 0.5, a different opacity, and is the maintainer's call.

- **A table of the edit-printer form's optional fields.** Each row differs in what
  it builds: a text field whose keyboard action depends on the next one, a select,
  a group with a switch and a button. A table of `(key, builder)` would only move
  the four `servesX` getters.
- **"The button drops under the copy"** has one one-button user, the plate changer
  banner; `ButtonPair` measures two buttons.
- **A search field that owns its debouncer.** It would save three lines at five
  sites and drop a pending keystroke whenever the field leaves the tree.
- **The slice screen tests' overrides.** The two lists share their providers and
  almost none of their values: the screen test passes its own for nearly every one,
  so a shared base would be replaced entry by entry.

Each of these was measured; the merge either changes pixels or behaviour, or costs
more than the lines it saves.

- **`_rgb` and `_hexToHsl` vs `rgbFromHex`.** `filament_mapping.dart` and
  `color_names.dart` keep their own readers instead of `app_util`'s. They port the web's per-channel `parseInt` and are pinned
  by goldens generated from the web; `rgbFromHex` parses all six digits at once, so a
  string like `+12345` reads as a colour there and as none here.

- **A shared card tile.** `subCardBorder` stands in about 90 places in about 50
  files; one widget would be a design-system change, not de-duplication. The
  decoration alone is shared (`cardBox`, and `subCardBox` for the box inside a card), without layout.
- **`_StateChip` (printer card header) vs `DashPill`.** Radius 14 vs 20, offline
  gets a solid 1.5 px border where `DashPill` has a 0.4-alpha one, upper-case, and an
  ellipsis that carries the header's layout. Four parameters for two users, and
  `DashPill` lives in `dash_ui`, so it would also be a package release. Likewise
  `ProjectStatusChip` (the queue row had a second one, `_Chip`, until its status became a
  word in the grey line): `DashPill(dense: true)` has other padding, alpha and font, so
  moving a status pill over changes pixels.
- **The online and offline printer-card headers** are two layouts of the same
  extracted widgets, not two copies of logic.
- **The three printer pickers** are three different UIs.
- **`NotificationService` decorators** (`RememberingNotifications`,
  `LoggingNotifications`, `FgsNotificationService`, …) all `implements` the
  interface and share no base. That is the point: a new method becomes a compile
  error in every decorator. A forwarding base class would let a new alert through
  unlogged and unremembered. **The duplication is a safety property.**
- **Two model-name readers.** `isBedSlinger` strips and upper-cases (it matches
  a table), `ownedPrinterCodesProvider` upper-cases to narrow presets, while
  `printerModelsProvider` keeps the server's spelling because the server compares
  that string by plain equality. Each mirrors a different server or web function;
  pointing one at another changes behaviour (see the comment on
  `printerModelsProvider` in
  [inventory_providers.dart](../lib/features/inventory/inventory_providers.dart)).
- **The other colour dots.** `FilamentDot` (archive rows and calendar, and the nozzle
  sheet; `lib/features/common/filament_dot.dart`) outlines in `textTertiary`, and
  the mapping sheet's and controller's swatches draw a question mark for an unknown
  colour. Each differs from `ColorDot` in outline or fallback, so merging them would
  change pixels or need a flag per difference; only the three identical ones
  (queue history, queue edit, substitution chip) share it, and the two identical
  `FilamentDot`s (the archive's and the one the nozzle sheet wrote for itself) share
  theirs.
- **`Archive.isSliced`** mirrors the web's `isSlicedFile` (a `.gcode` / `.gcode.*`
  name, or slice metadata), so it is not folded into `isSlicedFilename`.
- **`plateLabel` vs `batchPlateLabel`** word things differently on purpose, and
  `assignmentSlotLabel` names an external spool by extruder (left / right), as the
  dashboard does, not by slot.
- **One "Save" string in l10n.** Every feature keeps its own key (`fmSave`, …) so
  translators get the context.
- **A shared "N of M" runner.** Manyfold import, `_perSpoolFallback` in
  [inventory_providers.dart](../lib/features/inventory/inventory_providers.dart) and
  the announcements' "mark all" each report and stop differently (progress and
  names, a bare count, stop at the first error); a flag per difference.
- **The drawer openers outside the dashboard test.** `announcements_test.dart` opens
  its own two-widget host with a tap, and `dashboard_a11y_test.dart` settles with
  the a11y harness's clock; neither builds the dashboard. Only the dashboard test's
  `openWith` was a copy of `openDrawer`, and it now calls it.
- **`ws_billing_contract_test.dart`'s key block.** The key is minted by a
  non-admin user and proved usable by calling the server with the key itself, not by
  the owner's key listing, so it does not go through `mintContractApiKey`.
- **`_goneWithin` (projects contract test) vs `pollUntil`** (`contract_harness.dart`):
  there a timeout is the answer ("it never went away"), not an error.

- **A base class for the dashboard's three polls** (`DashboardNotifier`,
  `SmartPlugsNotifier`, `AiDetectionNotifier`). Each has a timer, a generation
  counter and a `ref.mounted` check, about ten lines, and differs in everything
  else: the roster poll retunes between two intervals on the socket's state and
  reports its error, the plugs keep optimistic overrides with timers of their
  own, detection arms its timer only once the server says it is on. A shared
  base would take a hook per difference.
- **`DashboardNotifier`'s pause vs `dashboardWatchedProvider`.** The roster poll
  stops for the background only, not for another tab: it feeds the statuses
  every tab and the print monitor read. Pointing it at the shared flag would
  stop it off screen.
- **`_cardWithPlugs` in `printer_card_test.dart`** lists `aiDetectionOverride()`
  by itself instead of `inertDashboardPollOverrides`: that scope stubs the plugs
  it is about.

- **The banner widgets.** `_ResumeBanner` (queue) and `ArchiveMergeBanner` share
  their geometry, but differ in tone, icon, a dismiss button and a confirm dialog;
  `_No3mfBanner` has another layout altogether (a title and a body, a docs button).
  A widget for two users would take an `actions` list and a tone pair. Only the
  decoration is shared, `tintBox`.
- **Save and delete handlers with a busy flag** (`_CustomSheetFormState`,
  `_SupplierFormSheetState`, the finance, location, tag, user and group forms).
  Each differs in what success does (stay open, pop), which statuses get their own
  wording (409, a 404 that means "create a new one"), and when to invalidate. Only
  the three-line `catch (_) { …; rethrow; }` is the same, and that is the rule in
  AGENTS.md, not a helper. Same reason as the "N of M" runner.
- **A base class for the small gated repositories** (label templates, suppliers,
  profile defaults). They share a constructor and one `late final capability`
  line; the rest is each route's own request. `watching(observing: const {}, …)`
  on a write stays spelled out: the parameter is the rule ("a write settles
  nothing"), and a name for it hides that.
- **The native and Spoolman inventory sources.** Besides the shared private
  helpers, the twins that differ only by endpoint are one-liners; the rest differ
  in decoder, body or behaviour (Spoolman unassigns by spool id, parses a 207, has
  no `skippedKey`), which a record of paths would need an override for.
- **A registry for capability gates.** Each gate needs the same three facts (the
  feature, where its latch lives, `whenUnknown`) however it is declared, and the
  explicit `capabilityGate(...)` lines are what a grep finds.
- **Demo `PATCH`/`PUT` key copying.** The `containsKey` copies in
  `demo_backend.dart` each go on to their own transform (a folder's `parent_id` 0
  becomes null, a supplier's name is trimmed, a queue item's printer name is
  derived); a helper would save about twenty lines and sit next to the special case
  anyway.
- **`_StockCard` and the other option cards** fall under the shared card tile
  above: radius, fill, border and padding differ per picker.
- **The archive media routes.** `/timelapse`, `/archive/photos` and
  `/timelapse/edit` are each built once; two go through `Uri`, and the editor's
  link encodes its name. Three builder functions would have one caller each.
- **Five text-scale builders keep their own `builder:`**: they pass a ready
  `TextScaler` or wrap the child (`TourHost`, `wearShapeBuilder`).
- **A finder for "the `TextField` under this log id".** It fits 33 of 71
  `find.descendant` calls, one or two per file, and saves a line at each.
- **The label picker's test harness** (`_CapturingRepository`, `_MemoryPrefs`,
  `openTemplatePicker`) has one user, `inventory_labels_test.dart`.

## Measured, and audits that came back clean

- **`ValueEquality` on a hot key** (measured): `_OngoingKey` on the mixin costs 45 ns per
  `==` against 1 ns by hand, once per frame, which is fine; `PrinterStatus` stays
  hand-written (its own `_fields` / `_deepEquality`).
- Audits that came back clean (timers vs `dispose`, `==` without `hashCode`,
  `firstWhere` without `orElse`, deep-link `int.parse`, division by a possible zero)
  are not standing rules; re-run one when the code it covered changes.
