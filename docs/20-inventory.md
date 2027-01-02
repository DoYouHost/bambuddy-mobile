# Inventory — slot numbering, the two backends, assigning and scanning

The Filaments tab (`/inventory`, the fifth bottom-bar branch) is the spool shelf:
create, edit and filter spools, assign one to an AMS slot, scan its QR code. The
feature set follows the web's inventory page; this file holds the parts the
contract does not show. The gate for each newer spool field is in
[20-server-gates.md](20-server-gates.md), the shape of the generic server traps in
[10-server-contract-traps.md](10-server-contract-traps.md).

## Slot numbering lives in one file

`lib/core/ams/slot_addressing.dart` owns every conversion between the three
numberings a slot answers to, and the holder table sits in its header. Call it;
**never write `* 4 +`, `254 +`, `1 - trayId` or a bare 254/255 for a slot.** Every
hand-written conversion was an inversion somebody had to get right from memory, and
the one that was skipped was a bug.

- Routes with ids in the path (`/slots/{ams}/{tray}/configure`, the RFID re-read,
  the inventory assignment) take **local** ids: a unit and a slot within it.
- The firmware, `tray_now`, every `ams_mapping` and `POST /ams/load` use one
  **global** number. An external holder gets a third numbering on top: Ext-L is
  local 255/0, global 254, extruder 1 (left); Ext-R is 255/1, 255, extruder 0.
  The extruder column is inverted on purpose and was verified on a live dual-nozzle
  printer.
- An **AMS-HT** is numbered from 128, one tray each, so its global id is its unit
  id, not `unit * 4 + slot` (that put it at 512). It mirrors
  `print_scheduler.py::_build_loaded_filaments`; `ams_mapping` and `tray_now` are
  wrong for an HT owner without it.

Two behaviours came from unifying the callers, and each looks like a bug to
someone who has not met the history. Do not "restore" them:

- `amsLoadTrayId` takes **local** ids like every other slot route (`amsId: 255,
  trayId: 0` becomes 254). It answers null where the server's `ams_load` has no
  encoding (an AMS-HT before 1.3.0, `ServerFeature.amsHtLoad`), and the caller
  hides the action.
- `PrinterStatus.activeTray` skips a tray that reports no id. Reading it as `-1`
  collided with the neighbouring unit's slot 3.

The inventory routes use a fourth shape: **both** external spools carry
`ams_id = 255` and only `tray_id` tells them apart (0 = left, 1 = right, checked
against live assignments of a dual-nozzle machine). This is not the MQTT `vt_tray`
254/255 of the dashboard, which is why `SpoolAssignment.extruder` goes through
`extruderForExternalSide`. Keying the extruder on `ams_id` put both spools on "left".
The UI shows the extruder, never "AMS255".

### The H3C: the AMS 3H and nine external inputs

Server #3442 numbers a slot by its unit's **AMS type** (`ams_type`, bits 0-3 of
`info`), not by `unit * 4`: `TrayLayout` in `slot_addressing.dart` is the port of
`utils/tray_ids.py` / `trayIds.ts`, and one `PrinterStatus.trayLayout` serves a
whole printer.

- The **AMS 3H** is unit 32 with nine slots, global **28-36** (28 + slot), stored
  as (32, 0-8). `POST /ams/load` takes 28-36 only from that unit: a unit 7 lands
  on 28 too, and the server refuses an AMS 3H id on a printer without one. Its
  dryer dries two slots (`dryer_slots`), which the card, the controller and the
  drying sheet name.
- A printer with a direct-connected rack (a **rack printer**: an AMS 3H reported,
  an input 247-253 seen, or the model H3C/N10 when the status lists no unit) has
  nine external inputs, **247-255**, one per hotend: input `v` feeds hotend
  `255 - v`, named **`Ext-n` = hotend + 1** (255 is Ext-1). They are stored as
  (255, `externalSlotIndex`): 254 → 0, 255 → 1, 247-253 → 2-8, so the two ids every
  other printer uses keep their trays. A tray past 1 under unit 255 names nothing
  on another printer, which is why the assign sheet takes it back to 0 when the
  printer changes.
- On a rack printer **254 and 255 are inputs, not holder sides**: no Ext-L/Ext-R,
  no extruder, and no load or unload on any input (the web offers none). Only a
  loaded input is listed; `tray_now` 255 means nothing is loaded.
- An assignment carries `printer_model` (#3442), which is how a label reads
  `Ext-n` where no live status is at hand.

### The P3C: the AMS 3P and seven external inputs

Server #3737. The P3C (SSDP code `N11`) is the other rack printer, numbered the
same way with other counts.

- The **AMS 3P** is unit 33 with seven slots, global **37-43** (37 + slot). 44 and
  45 are not its slots: the count is per rack type (`rackSlotCount`).
- Its **seven inputs are 249-255**. How many inputs and nozzle docks a printer has
  comes from its rack AMS, listed or else its model's (`TrayLayout.rackSlots`); the
  web asks the listed units only, which gives nine with the AMS 3P unplugged and
  another unit left.
- It reports tray state 27 for every slot, so which slot is in its hotend is the
  server's `in_hotend`. Without that field the app offers no Load, Unload or
  Unload all on it.
- No drying: its module is `n11a`.

## Two backends behind one interface

`SpoolInventorySource` has two implementations: `NativeInventorySource`
(`/inventory/*`) and `SpoolmanInventorySource` (`/spoolman/inventory/*`, a drop-in
for the same screens). Which one runs is **the server's decision**, asked once per
server by `detectInventoryBackend` (`inventoryBackendProvider`); there is no app
setting. Spoolman wins when `GET /spoolman/status` says `enabled` with a url — the
web's rule. `connected` is ignored on purpose: an unreachable Spoolman is still the
inventory the user keeps, and falling back would show an empty or stale built-in
table and send writes to it. A 403 or 404 from the status route settles on native;
a body of another shape, or a transport error, is thrown so the caller asks again
rather than settle on a backend it never heard. A server older than 0.2.4 has
no `/spoolman/inventory/*` (the slot ledger answers 404), and keeps the built-in
inventory even with Spoolman on.

`Spool`, `SpoolAssignment` and `SpoolUsageEntry` are hand-written, defensive
models with a factory per backend (`fromNative`, `fromSpoolman`). There is no
WebSocket feed for the shelf: it is fetched on entry and by pull-to-refresh, and
filtered on the client.

### How Spoolman mode binds a spool

From the bambuddy and Spoolman source:

- A spool **without RFID** is bound by `POST /spoolman/inventory/slot-assignments`
  (what the web's Assign sends, `inventory:update`). The tag route
  `POST /spoolman/spools/{id}/link` needs `filaments:update`, and the app has no
  Link action.
- An **RFID spool** is created or linked by the AMS sync (`sync_ams_tray`), keyed on
  the Spoolman spool's `extra.tag`, and the same sync upserts the slot row. Usage is
  charged to the tag first and to the slot row as the fallback.
- The web reads the slot row first and, on any RFID tray, disables Assign and hides
  Unassign (`isBambuLabSpool`).
- The spool sheet's usage list reads `GET /spoolman/inventory/spools/{id}/usage`
  (#3407, 1.3.1). Older servers 404 it and keep no per-print record, so
  `SpoolmanInventorySource.fetchUsage` reads that 404 as an empty list. The app has
  no clear-history action, so the route's `DELETE` is not wired.

**One deliberate deviation.** For an RFID tag that no spool carries (auto-add off)
the app keeps the picker enabled, where the web disables Assign and offers Link.
Usage then falls back to the slot row, so assigning works. `_SlotRef.lockedByTag`
(`printer_card_details.dart`) is the single line that would give strict parity;
ask before changing it.

A test trap from the same area: an absence assertion (`findsNothing`) in a lazily
built slot sheet passes vacuously until the list is scrolled — `scrollSheetDown`
first. It was caught only because a mutation survived.

## What "low" means

One rule in the list, the detail sheet and the Low stock filter, and the same one in the
background alert ([20-notification-rules.md](20-notification-rules.md#low-filament)) except for
a spool with no label weight (below), copied from the web
(`InventoryPage.tsx`) and the server: `remaining / label × 100`, **strictly below** the
spool's own `low_stock_threshold_pct` or else the server's `low_stock_threshold` (20 when
unset; `Spool.isLowStock`, `lowStockThresholdProvider`). The same float order as the server (`remaining / label * 100`) on
purpose: `290 / 1000 * 100` is `28.999999999999996` in all three, and a "fixed" order
would disagree with the server's alert at exactly those boundaries.

- The threshold lives in `GET /settings`, and a session without `settings:read` gets it
  from `GET /settings/ui-flags` (`_lowStockSourceProvider`), asked only when the first
  has no answer.
- A zero own threshold falls through to the server's (`pct or global`); the web's `??`
  would keep it, which `schemas/spool.py` (`ge=1`) never lets be stored.
- A spool with no label weight counts as 0% and low in the list, the tile and the filter,
  as on the web (`InventoryPage.tsx`: `label_weight > 0 ? ... : 0`), with an empty bar
  rather than an indeterminate one, and the sheet without its weight line. The background alert
  does not: the server's `_remaining_percent` is None for it and never alerts, and
  `lowStockSlots` skips it the same way, so one spool can read LOW without a notification.
- The tile and the detail sheet agree that an archived spool is never marked low; the
  filter does not exclude them, as the web's does not.

## Identical spools in one row, and the stock of each colour (#96)

Two views from the web, both computed on the client (`spool_grouping.dart`), so they
work on every server and in both inventory modes. They answer different questions
and disagree on purpose:

| | Folded list (`groupSpools`) | Stock by colour (`stockByColour`, `/inventory/stock`) |
|---|---|---|
| Web source | `spoolGroupKey`, `InventoryPage.tsx` | `stockByColor`, `utils/inventoryGrouping.ts` (server #3284) |
| Counts | new spools in no slot | every active spool, used and loaded ones too |
| Brand | tells groups apart | adds up; listed under the row |
| Colour | the stored name and hex, letter case included | the name shown, ignoring case, else the hex |

- **The fold is a choice of the device** (`inventory_group_spools`, off as on the web). Which
  groups are open is not stored, and turning the fold on or off closes them all.
- **The key compares raw strings like the web's**, so both show the same groups; do not
  trim or fold case in it. The drying date is in it: a dried spool is not interchangeable.
- **The count above the list is of spools, not rows**, and multi-select works on spool ids,
  so a pick survives folding. "Select all" reaches the spools of closed groups.
- **A colour name can be a stand-in.** Spoolman has no colour-name field, so the backend sends
  the subtype with `color_name_is_synthesized`; `spoolColorName` prefers the server's
  catalogue to it, and to a bare RFID code ("A06-D0"), as the web does.
- **Gradients with one colour name share a row of the stock**, as on the web: its key has
  the material, the subtype and the name, not the stops. Two gradients the folded list keeps apart can add up there.
- Material totals ignore the letter case of the material, where the web keeps "pla" and
  "PLA" as two totals over merged rows.

## Contract traps in the spool form

- **`SpoolCreate.rgba` is `^[0-9A-Fa-f]{8}$`**: eight hex digits, no `#`. The colour
  picker and `/inventory/colors` give `#RRGGBB`, which is a 422. `normalizeRgba`
  strips the `#` and appends `FF` to six digits; every write goes through it.
- Other limits (`schemas/spool.py`): `low_stock_threshold_pct` 1..99 (clamp it),
  `material` 1..50, `category` at most 50, `storage_location` at most 255,
  `material_number` at most 64. A create body may be a subset: the server defaults
  the rest.
- Print names in a spool's usage history are URL-encoded (`%20`) **and stay so** —
  that is the file's name on the server. Do not decode them.

### Blanking a field

`SpoolDraft` null means "leave it", so a form that must remove a value calls
`draft.clearing(before)` (`before` is the spool being edited, or the one a sheet
just created for a retry). The draft then carries `clears`, and each backend has its
own dialect:

| Backend | How a blanked field reaches the server |
|---|---|
| Built-in | an explicit `null` clears every nullable field except `last_scale_weight`; `""` leaves empty strings or is a 422 on numeric fields |
| Spoolman | `subtype`, `note` and the slicer preset clear on `""`; `storage_location`, `color_name` and `last_dried_at` on `null`; **brand, price and every other field are silently kept** |

`toSpoolmanJson` drops a clear Spoolman cannot do rather than send it, because it
is silently ignored. The form says so: in Spoolman mode a brand or price field the
user emptied shows `inventorySpoolmanCannotClear` under it (`_spoolmanKeeps`).
The extra colours and the effect have no Spoolman write at all, so the form hides both
there. `clearing` takes `except` for fields the user could not see: an empty draft field
there means "never offered", not "deleted". The contract test is
`test/contract/spool_clear_contract_test.dart` (needs
`BAMBUDDY_CONTRACT_SPOOLMAN_URL`).

## Profile defaults in the spool form

A default holds the slicer preset, the presets per printer model and the K profiles of
one product (brand, material, variant, optionally colour); the server lays it on every
spool it creates, in both inventory modes, whether or not the app knows (server #1326).
The app only reads, saves and manages them. The gate is in [20-server-gates.md](20-server-gates.md).

- **A save replaces everything, and the form has no K profile editor.** So the write
  reads the list first and sends back the K profiles of the row with the *same product
  key* — trimmed and case-folded, the server's `match_key`, colour included — never the
  K profiles `resolve` returns, which are the all-colours row with the colour's laid
  over it. Sending `[]` would delete the ones set on the web.
- **Prefill mirrors the web's spool form** (`SpoolFormModal.tsx`): only a fresh create
  asks `resolve`, 300 ms after the typing stops; the default fills only the models and
  the preset the user left empty, gives way to the next product's default when the
  product changes, and never replaces a pick. It does not mark the model rows dirty —
  the server lays the same default on the spool itself, so an untouched section still
  writes nothing.
- **Scope is a select under the switch.** "Only {color}" exists only while a colour is
  typed; a colour cleared after picking it saves for every colour.
- **A failed default save warns and closes the sheet**, like the web. The spool is
  already saved, and keeping the sheet open would make a retry of a restock create the
  spools again.
- **Known deviation:** from an edit or a copy the web saves the spool's own K profiles
  into the default; the app keeps the default's, since it cannot show the spool's.
- **The list is in the server settings hub**, with the other settings that change the
  server for everybody, and its entry shows only once the gate says yes
  (`ProfileDefaultsScreen`). Apply goes to the twin route of the live inventory — the one
  place the two modes differ — and refreshes the shelf when it changed anything; Delete
  asks first. A 403 on Delete can also mean the default holds K profiles of printers the
  session may not see (`delete_profile_default`), and the server's own words are what the
  snack shows. Neither write settles the gate.

## Assigning a spool to a slot: two flows, both stay

1. **From the AMS chip on a printer card.** The slot (printer, unit, tray) is known,
   the user picks only the spool. The sheet shows the slot's label, the spool
   currently assigned with an unassign button, and the shelf (spools not assigned
   elsewhere first, then least remaining weight first). The chip shows the exact remaining grams
   from the shelf, not the printer's percentage.
2. **From the Filaments tab.** The spool is known, the user picks the slot: a printer
   dropdown, then AMS or external, then unit and slot, or the left/right extruder.

Both exist because each is the quicker path from where the user stands. **A spool
sits in exactly one slot**: `InventoryNotifier.assignSpool(draft, {from})` unassigns
the old slot first (Spoolman takes a spool off by its id, so clearing afterwards
would take the new assignment too) and puts the spool back if the new assignment
fails.

## QR scanner

`QrScannerScreen<T>` (`lib/features/common/qr_scanner_screen.dart`) is generic over
the parser `extract: T? Function(String)`; `SpoolScannerScreen` is a thin wrapper.
Entries: the Filaments tab, the slot sheet, and the URL and key fields of the setup
screen.

- A spool's QR is the web URL `https://<host>/inventory?spool=24`. The parser
  (`parseScannedSpoolId`) is lenient on purpose: a bare number, `spool_id`/`id`, or
  the last numeric path segment.
- The server-setup QR is `bambuddy://config?v=1&url=<enc>&key=<enc>` — one code for
  the address **and** the key (`reference/bambuddy/frontend/src/utils/apiKeyQr.ts`,
  parsed in `features/setup/api_key_qr.dart`). A scan fills both fields and re-probes.
- The controller is `autoStart: false` with an explicit `start()` in `initState` and
  **no hand-written lifecycle observer**: a manual start/stop races the permission
  dialog (which sends the app to sleep) and leaves a black preview.
- **A black screen in release only is R8**, not the camera. R8 strips ML Kit classes
  that `mobile_scanner` loads by reflection, and `start()` then throws an NPE inside
  the plugin. The keep rules are in `android/app/proguard-rules.pro` (`com.google.mlkit.**`,
  `mlkit_vision_barcode`, `dev.steenbakker.mobile_scanner.**`; the same file keeps
  `com.dexterous.**` for notification actions). The log shows obfuscated names
  (`q5.c`, `a6.n`) and an `r8-map-id`. **Any new dependency that loads classes
  reflectively needs its own rule**, and per [AGENTS.md](../AGENTS.md) broadening
  keep rules is a security-stop decision for the maintainer.

## NFC tags (#71)

The reader is `NfcReader` (`lib/core/nfc/nfc_reader.dart`) over the native `NfcReader.kt`
of the `mobile` flavor; the watch flavor has a no-op twin, and the Dart side reads the
missing channels as `NfcStatus.unsupported`.

- **Only the tag's UID is read.** A spool is linked to its tag by that number
  (`tag_uid` on the spool; `GET /inventory/spools/by-tag` finds it, `tray_uuid` first),
  so nothing is read from or written to the tag. The UID reaches Dart upper-case hex and
  goes through `normalizeTagUid`, the server's own rule (the least-significant 16 characters
  of a longer one). Matching is `InventoryState.spoolForTag`, the same as for an AMS slot.
- **Reader mode, not foreground dispatch.** `enableReaderMode` needs no intent filter, so
  the app is never offered for a tag held to the phone for another reason; it runs only
  while a Dart listener is subscribed and the activity is in the foreground (`onPause` turns
  it off, `onResume` turns it back on for a listener still waiting).
- **An EventChannel with no host never says so**: it reports to the framework's error handler
  and stays open. `tags()` therefore asks `status()` first and ends at once when it says
  `unsupported`.
- The `NFC` permission is install-time and shows no dialog; `android.hardware.nfc` is
  declared `required="false"`. The watch manifest removes the permission
  (`docs/10-play-compliance.md`).
- **The scanner is one screen with two sides** (`spool_scanner_screen.dart`): the camera
  reads a QR code, and a Camera | NFC switch under the title reads the tag
  (`spool_nfc_scan.dart`). Both pop the spool's id, so the three callers (the Filaments
  button, the home-screen widget, assigning to a slot) need no change. The switch is absent
  where `NfcReader.status()` says `unsupported`, and that screen is the camera one as it was.
  **The side used last opens next** (`spool_scan_nfc`, a choice of the device kept across
  servers); a remembered NFC on a phone that has none shows the camera and keeps the choice.
  While the phone has not yet answered and the last side was NFC, an empty screen waits: the
  camera is not started for that moment. NFC off says so and opens the system settings;
  coming back (`resumed`) asks again, and `nfc_unavailable` from the stream does too.
- **A tag no spool has keeps the screen waiting** and says its number. The shelf is reloaded
  once before saying so (a tag linked in SpoolBuddy a moment ago is the normal case; a
  shelf still loading is waited for instead), a second tag read during that is ignored and
  read as any other when held again, tags read while the scanner closes are ignored, and a
  shelf that cannot be loaded says why instead of "no spool has this tag". The scanner holds `inventoryProvider` while it is open, so the
  first tag finds the shelf loaded.
- **The demo has its own reader** (`DemoNfcReader`, `lib/core/demo/demo_nfc.dart`): NFC is on, a
  tag nobody knows is "held" three seconds after the scanner starts listening, and three seconds
  later the tag of the first demo spool (PLA Basic Black). The demo shows every feature on a
  device without NFC, which an emulator is; `nfcReaderProvider` picks it for the demo server.
- **Not tried on a device** when it was written (no NFC phone to hand): the Kotlin compiles
  in both flavors and the Dart side is tested through mocked channels, nothing more.

## Label sheets of the user's own measures (server #3296)

The stock picker lists the built-in labels, the sheets saved on the server and a
"Custom sheet" entry. Gate: [labelTemplates](20-server-gates.md#labeltemplates--130-server-3296).

- **A saved sheet and a one-off one print the same way**: `template: "custom"` with the
  `layout` in the request. The saved list is never read to print, which is why anyone who
  may print may use it, and why a template deleted a second ago still prints from a
  picker that has not refetched.
- **`SpoolLabelTemplate.custom` has no grid of its own**, so nothing asks the enum how many
  labels a sheet holds. The picker hands on a `LabelStock` (template plus layout), whose
  `capacity` is the layout's; the starting-position sheet and the request read it there.
  The lines a label carries are kept once for `custom`, not per template.
- **`SheetLayout.problem` mirrors the server's `SheetLayout.problem()`**, condition by
  condition and in its order, with the same 0.01 mm tolerance on the page fit. The form
  names a problem while it is typed instead of after a 422;
  `label_templates_contract_test.dart` posts one layout per condition and fails when the
  two disagree.
- **The saved list is fetched every time the picker opens** (`autoDispose`): someone else
  may have saved or deleted one. It is also the request that settles the gate, so it is
  made whatever the gate says. A row with a page this app does not know is left out of the
  list rather than failing it.
- **The form opens on the sheet last used** (`LabelPrintPrefs.customLayout`, an additive
  key), else the web form's starting point, a 3 × 7 A4 grid.
- **Saving is part of the form, not a step after it.** With `inventory:update` the form has a
  name field and "Save as template"; once saved, the form *is* the editor of that template
  ("Save changes" replaces it as a whole, `PUT` has no merge; "Delete template" asks first).
  It stays open so the sheet can be used right after. The edit button on a saved card opens
  the same form. A 409 is said on the name field (names clash ignoring case and Unicode
  composition); every other refusal goes through `showApiFailure`, and anything that is not
  an `AppApiException` is rethrown with the busy flag lowered. The list behind the form is
  refetched after every write, refusals included: a 404 is a template someone deleted.
- **"Save as new"** sits below "Save changes" in the editor: the same `POST` as a first
  save, from the name and layout on screen, so a template becomes a copy without retyping
  it. Under the same name it is a 409, said on the name field.
- **The PNG cap is said before "Print"** (`pngSheetOverCap`, `spool_label.dart`): the server
  refuses a PNG of sheets with pages × dpi over 15 000 (`MAX_PNG_SHEET_PAGES_X_DPI`,
  `labels.py`), and the web modal does the arithmetic first too. The built-in sheets always
  fit; a custom one-label-per-page sheet does not at 26 spools and 600 dpi. Pages count the
  blank slots before the first label. A roll has no cap, and a PDF none either.
- What each button sends is recorded in `test/fixtures/sent/label_template_*.json` by the
  widget test and replayed on a live server by `label_templates_contract_test.dart`.
