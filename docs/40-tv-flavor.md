# TV flavor and wall mode — plan and decisions

Status: **wall mode (§6) is built** in `lib/features/wall/`; the **`tv` flavor (§3–§5) is
a plan only, nothing of it exists.** Written 2026-09-28 from a planning discussion with
the maintainer and tracked so the decisions survive between sessions. The full plan of
the unbuilt flavor (scope, phases and estimate, tooling, testing) is in git history
(`git log -- docs/40-tv-flavor.md`); this file keeps what would still constrain the work.

**Order of work (D9, D10):** the always-on farm view is the point. It ships first as a
**wall mode in the existing `mobile` flavor** (§6) — a phone or tablet on a stand, no new
flavor, no pairing, no TV review. The `tv` flavor comes after it, built around a **camera
wall with status overlays**, because that is the only always-on view Google Play accepts on
a TV.

## 1. The `tv` flavor in one paragraph

A third Android flavor for Android TV / Google TV and Fire TV (Fire OS) under the same
Play listing and `applicationId` as the phone and the watch. MVP: a **passive, read-only,
always-on monitor** — a camera wall (the home screen; the same overlay tile as wall mode),
a printer screen (full-screen camera and faults), a read-only queue with `waitingReason`,
active HMS faults, a read-only stats summary and settings (server, language, hidden
printers, disconnect). Out of scope: any write action, a `DreamService` screensaver, an
Amazon Appstore listing, notifications, FGS. Estimate 2026-09-28: about 4–5 weeks after
wall mode, starting with a spike and an early Play TV review of a minimal camera-wall
build (go/no-go for D5′).

## 2. Decision log

| # | Decision |
|---|---|
| D1 | Pairing = **A (QR on TV, phone sends over LAN) + D (manual entry on TV) as fallback.** No server-mediated flow, no Nearby Connections. |
| D1a | Phone on **JWT with `api_keys:create`** → it mints a new read-only key dedicated to this TV and sends it. |
| D1b | Phone on **JWT without `api_keys:create`**, or on an **API key** → the user scans the TV QR, then scans the QR of a key created by hand in the Bambuddy web panel; the phone forwards that key. |
| D1c | **The phone never hands over its own key or token.** |
| D2 | New deep-link host `bambuddy://tv-pair` — approved (additive; `bambuddy://config` and `bambuddy://widget` untouched). |
| D3 | Pairing crypto and protocol may live in `app-shared` (new dependency allowed there). |
| D4 | TV key scope: **`can_read_status` only, all printers** (`printer_ids = null`). Hiding printers is a **local TV preference** only. |
| D5′ | An app-only dashboard cannot keep a TV on (TV-BY), and without always-on a TV app has little point. So the TV's home screen is the **camera wall with status overlays**: live video the user opened keeps the screen on, which TV-BU/TV-BY allow. Other screens still let Ambient Mode in. *(Supersedes D5: "A + B only".)* |
| D6 | D-pad focus layer: **our own**, in `dash_kit` — no `dpad` package. |
| D7 | Devices without Google services must work. **Fire TV = APK only** (GitHub Releases / Obtainium), no Amazon Appstore. |
| D8 | The TV **may open a temporary listening port** for pairing — an explicit "yes", scoped to the listener of §4.3 and nothing broader. |
| D9 | **Wall mode on phone/tablet first** (§6), in the `mobile` flavor. The TV flavor follows. |
| D10 | The TV flavor is **based on the camera wall** (D5′); its tile/overlay widget is shared with wall mode. |
| D11 | Wall mode keeps the screen on through **our own method channel** in `MainActivity` (`FLAG_KEEP_SCREEN_ON` add/clear), not `wakelock_plus`: a `…/window` channel registered with the existing `serve()` helper. Immersive mode stays in Dart (`SystemChrome`). |
| D12 | **No fixed cap on live camera tiles**: as many as fit and as the server sustains; the real limits are measured (§6.2) before a number is designed in. |
| D13 | Wall mode ships **with the queue + errors panel from the start**, so the grid is designed once around it. The TV camera wall reuses the layout. |
| D14 | Wall mode has a **"Keep screen awake" setting**; the D11 channel applies it only while wall mode is on screen. |
| D15 | Wall mode is **landscape only**. No portrait layout is designed or tested. |
| D16 | Below a width threshold the panel **starts collapsed, with a control to expand it**; above it, expanded. |
| D17 | Errors order: **most severe first, then printer name.** `HmsError` has no timestamp, so "newest" is dropped. |
| D18 | The queue panel **polls every 30 s** while wall mode is visible (the server pushes no queue add/delete/reorder event). |
| D19 | Wall settings live **in the side panel**: a settings button swaps the panel between the farm view and the settings. No floating card; a tap on the background does nothing, a tap on a tile opens that printer's camera. Leaving is a button in the settings, or Back. |
| D20 | Panel header and rail end with the **same pair: settings, then expand/collapse last**, on every device. Rail counts are read-only. Every control ≥ 48 dp. The panel body is **one scrolling list** (errors, then queue) under a pinned header — no "+N more". |
| D21 | The panel is **always on screen**, collapsed to the rail or expanded — no setting hides it. The rail is where the wall's settings and its way out live (D19). |
| D22 | A printer hidden on the wall takes its **HMS errors out of the panel and the rail count** too: the wall is a view, not a control. |

## 3. Server facts the TV plan relies on

Checked against the bambuddy server at `0a81c864` (2026-09-28):

- `POST /api-keys/` is gated on `Permission.API_KEYS_CREATE`
  (`backend/app/api/routes/api_keys.py:38`). `API_KEYS_CREATE/READ/UPDATE/DELETE` are in
  `_APIKEY_DENIED_PERMISSIONS` (`backend/app/core/auth.py` ~252): **an API-key session can
  never create, list or delete keys**, by design. Only **Administrators** hold
  `api_keys:create` by default (`core/permissions.py`, `DEFAULT_GROUPS`).
- `can_read_status` covers every `*_READ`, `CAMERA_VIEW`, stats, system and
  `WEBSOCKET_CONNECT` (`core/auth.py` ~60, 100, 128) — everything the MVP needs.
- JWTs live 24 h (`ACCESS_TOKEN_EXPIRE_MINUTES`, `core/auth.py:636`) and there is no
  refresh token — another reason the phone's session is never forwarded.
- The web panel renders a `bambuddy://config?v=1&url=…&key=…` QR for a created key
  (`frontend/src/utils/apiKeyQr.ts`); the app parses it (`lib/features/setup/api_key_qr.dart`).
  Auth disabled on the server → no key at all; pairing carries only the URL.
- **The server has a kiosk Cam Wall for TVs (#2531).** `GET /camwall/printers`
  (`backend/app/api/routes/camwall.py`) returns every printer by name with only what a
  tile draws (`id`, `name`, `camera_rotation`, `connected`, `state`, `progress`,
  `remaining_time`, `layer_num`, `total_layers`, `hms_errors` codes) and deliberately **no
  filename, serial or IP**. It is gated by a long-lived **`camwall`**-scoped token, which
  also opens the camera streams (`STREAM_SCOPES` in `services/long_lived_tokens.py`).
- Long-lived tokens come from `POST /auth/tokens` (`routes/auth.py` ~1720), gated on
  `CAMERA_VIEW`, which **Operators and Viewers hold too**. Max **365 days**; **JWT only**
  (an API-key session gets 403); refused when auth is disabled. Scopes: `camera_stream`,
  `camwall`, `overlay` (the last includes the filename). A `camwall` token is a narrower
  credential than a `can_read_status` key and more users can mint one, but it expires, it
  reaches no queue, stats or fault detail, and the feed is polled, not pushed (open
  question 4).

## 4. The `tv` flavor — design notes (not built)

### 4.1 Google requirements (fetched 2026-09-28; refetch before building)

From [TV app quality](https://developer.android.com/docs/quality-guidelines/tv-app-quality),
Tier 3 "TV Ready" is what review checks:

- **TV-ML / TV-LM**: activity with `ACTION_MAIN` + `CATEGORY_LEANBACK_LAUNCHER`.
- **TV-MT**: `required="false"` for `touchscreen`, `faketouch`, `telephony`, `camera`,
  `nfc`, `location.gps`, `microphone`, `sensor`, `wifi`. The `CAMERA` permission implies
  `camera` + `camera.autofocus`: strip it in the `tv` manifest.
- **TV-LB / TV-BN**: 320×180 banner containing the app name (localized) + ≥160×160 icon.
- **TV-LO / TV-OV / TV-TR**: landscape only, no letterboxing, overscan-safe margin 48 dp
  left/right and 27 dp top/bottom, opaque background.
- **TV-DP / TV-DM / TV-DB**: usable with the D-pad, Back and Home only; focus clearly
  visible; repeated Back always ends at the TV home screen, no exit confirmation.
- **TV-BU / TV-BY**: keep the screen on only for user-initiated video; never for automatic
  playback or animations. **The camera-wall reading of TV-BY is ours, not Google's**: only
  a review settles it, so the first phase submits a minimal build. If Google rejects it the
  Play build loses always-on, and the question becomes whether an APK-only TV flavor is
  worth shipping (Fire TV, boxes without Play).
- **TV-PS**: minSdk ≤ 31 (ours is 24). **TV-G1 / TV-G6**: AAB only; both 32- and 64-bit and
  16 KB page size (our `_build` does not filter ABIs: **verify 16 KB alignment of every
  native lib**). **TV-G4**: a real TV screenshot, "Android TV" in the description.
  **TV-G5**: reviewer credentials — the existing demo mode.
- Publishing: Play Console → Setup → Advanced settings → Form factors → Android TV; a
  dedicated track (prefixed like our `wear:internal`; the exact name is to be confirmed on
  the first upload).
- Flutter has no official TV support; umbrella
  [flutter/flutter#180542](https://github.com/flutter/flutter/issues/180542): D-pad
  traversal through `TextField` throwing, focus loss, the soft keyboard not closing with
  Back on Fire TV.

### 4.2 Architecture in this repo

- **Gradle**: `create("tv")` in the `device` dimension with
  `versionCode = (flutter.versionCode ?: 0) + 100_000_000`, the band reserved in the
  `justfile` comment above `_bump`; minSdk stays 24. Asset prune like the watch's, verified
  by `check_tv_apk.py`; ML Kit (via `mobile_scanner`) is dead weight and a 16 KB risk, so
  the spike checks whether the `tv` variant can exclude it.
- **`android/app/src/tv/AndroidManifest.xml`**: `LEANBACK_LAUNCHER` filter,
  `android.software.leanback required="true"`, the `required="false"` list above,
  `android:banner`, landscape, `configChanges="keyboard|keyboardHidden|navigation"`;
  remove CAMERA, FGS, notification, boot and battery-exemption permissions, the widgets,
  the FGS service, the notification-action receiver and the wear relay (mirror of the
  `wear` manifest).
- **Dart**: `lib/tv/main_tv.dart` (no FGS, notifications, widget, wear relay; WebSocket
  on) over `lib/core` + `lib/data`; reconnect on resume and network change. Every TV
  control gets a `logTag('tv.<area>.<thing>')`.
- **`app-shared`** (D3, D6): focus tokens in `dash_ui`; in `dash_kit` a focusable wrapper
  with visible focus, directional traversal groups with memory, an overscan-safe scaffold
  and a focus-correct `confirmDialog`/`ButtonPair`; a domain-free pairing package (QR
  payload, crypto, TV listener, phone sender).
- **Release**: `build-tv`, `build-tv-aab`, `run-tv`, a third asset for Obtainium/Fire TV;
  `tool/play.toml` routes the TV band to the TV track; Fire OS devices only (newer Vega OS
  Fire TV devices do not run Android apps, to confirm). Docs to update when it lands:
  AGENTS.md (flavor list), `docs/90-play-store-listing.md`, `docs/90-privacy-policy.md`
  (pairing is local-network only).
- **Tests**: pure-function tests of the QR parser, payload builder (refuses anything but a
  minted/scanned key) and listener limits; a `pumpTv` helper at 1920×1080 and 960×540 with
  D-pad key events, Back reaching the root and nothing outside the overscan-safe area.

### 4.3 Pairing

**Phone side.** Entry: a "Pair a TV" action (settings, and the scanner recognising a
`bambuddy://tv-pair` QR). Scan the TV QR (parse with a pure function and tests), then:
- **Server auth disabled** → payload = `{url}` only.
- **JWT with `api_keys:create`** (D1a) → `POST /api-keys/` named `TV – <device> <date>`,
  only `can_read_status`, `printer_ids: null`. If sending to the TV then fails, delete the
  key just created; if that fails too, tell the user which key to remove. Decide the path
  from where the app already knows the user's permissions, not by trying the POST and
  reading a 403.
- **JWT without the permission, or an API-key session** (D1b) → guided screen ("In
  Bambuddy web: Settings → API keys → create a key with only *Read status* → show its
  QR"), then scan it (`parseApiKeyQr`). Check it is a `bb_` key, warn and show both URLs
  when the QR's differs from the phone's server, optionally probe it (`GET /printers/`).
  **The scanned key is held in memory only, never persisted on the phone.**
- **Never** send the phone's own key or JWT (D1c), enforced by the payload builder
  accepting only a key minted or scanned in this flow. Pairing steps are logged by id only.

**Protocol** (in `app-shared`). The TV makes an ephemeral X25519 key pair and a pairing id
per QR: `bambuddy://tv-pair?v=1&h=<lan-ip>:<port>&k=<b64url TV pubkey>&c=<pairing id>`.
The phone makes its own pair, ECDH → HKDF-SHA256 (info binds `v`, `c` and both public
keys) → AES-256-GCM over `{"v":1,"url":…,"key":"bb_…"|null,"label":…}` and
`POST http://<h>/pair/<c>` with `{"v":1,"pk","n","ct"}`. Encrypting on a LAN that already
carries the server traffic in cleartext is for the one moment a key crosses the network to
a new device: a passive sniffer must not lift it. Candidate library: `cryptography`
(confirm in the spike).

**TV listener (D8 — the exact scope of the approval):**
- Opened **only while the pairing screen is visible**; closed on leave, on success and
  after **120 s** (QR regenerated with a new key pair, id and port).
- A random high port on the LAN interface, local IP from `NetworkInterface.list()` — **no
  new Android permission** (if one turns out to be needed, stop and ask).
- Exactly one route, `POST /pair/<c>`; anything else → 404 and close. Body limit ~4 KB.
  **Single use.** **5 failed attempts** → close and regenerate the QR.
- Before saving, the TV shows **"Connect to <server URL>?"** and waits for OK, so a device
  on the LAN that learned an old id cannot silently repoint the TV. Then it validates the
  URL, probes the server with the key, stores the key in `flutter_secure_storage` and the
  URL in preferences, and answers the phone.
- Known limit: client isolation (guest Wi-Fi) breaks it, so the screen offers fallback D.

**Fallback D — manual entry on the TV.** URL + login/password (with "remember me", so the
24 h JWT renews) or an API key; 2FA users are told a key fits better. Test against the
Flutter TV text-field and Fire TV keyboard/Back issues.

**Re-pairing.** Pairing again replaces the stored config. The TV cannot delete its old key
(keys cannot manage keys), so the phone flow tells the user to revoke the old "TV – …"
key. Hidden printers are a local list of ids in `SharedPreferences` on the TV; unknown ids
are ignored.

### 4.4 Ambient Mode and the always-on camera wall

TV-BY: *"When there is no user-initiated active video playback or animation, the app does
not prevent the device from going into Ambient Mode."* So:
- **Camera wall** (live video the user opened) and the full-screen camera set
  `FLAG_KEEP_SCREEN_ON` while visible and clear it on close.
- A wall where **no printer has a camera** is a dashboard, not video: do not keep the
  screen on, and say so in the UI.
- Every other screen lets the TV enter Ambient Mode; settings explain where the TV's own
  screensaver timeout lives. Energy Saver cannot be prevented by any app. `DreamService`
  stays a later idea.

## 5. Still open (TV flavor)

1. Exact Play track name for TV — confirm on the first upload.
2. Where the phone reads the user's permissions to pick path D1a vs D1b.
3. Whether Google TV lets a user choose a third-party screensaver, and whether "never" is
   available on the target devices (only matters if `DreamService` comes back).
4. TV credential: `can_read_status` API key (D4) or a `camwall` token (§3)? Decide before
   the pairing phase.
5. If the Play review rejects the always-on camera wall: APK-only TV, or drop the flavor?
6. Vega OS vs Fire OS: which current Fire TV devices can sideload.
7. Tizen (Samsung TVs): assessed 2026-09-28 and deferred. flutter-tizen supports Tizen 6.0+
   but is a separate toolchain (`.tpk`), distribution is Samsung TV Seller Office only and
   there is no sideload path. Revisit once the Android TV flavor exists.

## 6. Wall mode in the mobile flavor (D9) — built

An always-on farm view on a phone or tablet on a stand. Phone apps are not under the TV
quality rules, so keeping the screen on is ordinary. No new flavor, no pairing: it runs in
the app the user is already signed in to, with the credentials it already has.

### 6.1 What it shows

- A grid of **printer tiles with status overlays** — name, state, progress bar, remaining
  time, layer x/y, HMS fault chip, "connection lost" — over the live camera when the
  printer has one, status-only otherwise. The same tile widget becomes the TV camera wall
  (D10). Data comes from the existing providers and WebSocket, not the `/camwall` feed.
- **Landscape only (D15).** Entering locks the orientation to both landscape directions
  (`SystemChrome.setPreferredOrientations`); leaving restores the app's normal orientation,
  which is *unconstrained* (the manifest sets no `screenOrientation`), so restoring means
  `setPreferredOrientations([])`, never a portrait lock, plus `SystemUiMode.edgeToEdge`.
  Both go in the screen's `dispose`, so every exit path restores them. The grid adapts to
  the width (about 2–3 columns on a phone, 3–5 on a tablet); a tap on a tile opens that
  printer's full-screen camera.
- **Queue + errors panel (D13)**, a side column next to the grid on every device (the grid
  is never laid out under it):
  - *Errors*: active HMS faults of the printers on the wall (hidden ones excluded, D22),
    most severe first, each naming its printer; a fault also highlights its tile. The
    empty state is a quiet "no faults", not a hidden panel, so the layout does not jump.
  - *Queue*: the next items (name, target printer or model, `waitingReason`) in one
    scrolling list under the errors (D20). The server pushes no queue event (only
    `queue_item_{acked,failed,uploading,upload_progress}`, `core/websocket.py`) and the app
    refreshes the queue only on print events (`ws_providers.dart`), so the panel **polls**
    every 30 s while visible (D18).
  - **Collapsed below a width threshold (D16)** to a slim rail that still shows the fault
    and queue counts; one tap expands it and the grid reflows into the remaining width. The
    last choice is remembered per device. Read-only: nothing in the panel acts on a printer.
- Settings (local, per device, inside the panel, D19): **Keep screen awake** (D14, on by
  default), which printers appear, live video or status only.

### 6.2 Behaviour and traps

- Entered explicitly (a "Wall mode" action in the dashboard's ⋮ menu); left with Back or
  the exit button in the panel settings — never by accident, never trapping the user.
- **Pushed on top of the dashboard (`context.push`), never `go`.** The dashboard's `build`
  starts the three token refreshers, so replacing it would end token renewal for the
  session. A test asserts the dashboard is still mounted under the wall. Background
  monitoring no longer depends on it (`background_handover.dart`).
- **Keeps the screen on only while wall mode is visible and "Keep screen awake" is on**
  (`FLAG_KEEP_SCREEN_ON`, no permission): set on enter, cleared on exit and when the
  setting is turned off, not touched on background/resume. Mechanism (D11): two handlers on
  the method-channel table `MainActivity.kt` already has.
- Immersive full screen while in wall mode. It survives what a wall meets for days: WebSocket
  reconnect after Wi-Fi drops and server restarts, and camera streams reconnecting
  individually (`MjpegView` retries on its own backoff and keeps the last frame).
- **JWT expiry (24 h).** A password session with "remember me" renews silently. A 2FA
  session has no remember-me by design (`auth_service.dart`, `verifyTwoFactor`): the
  dashboard poll meets the 401, sets `authExpired`, and the dashboard — still mounted under
  the wall — answers with `context.go('/setup')`, which replaces the wall; the wall's
  `dispose` restoring orientation, bars and the screen flag is what keeps the user from
  landing on a landscape-locked, immersive login screen. `_showSignInRequired` is raised
  only on first frame and on resume, which an always-on wall never has, so the wall does not
  rely on it. An API-key session never expires and can mint camera tokens (`CAMERA_VIEW`
  maps to `can_read_status`, `core/auth.py:100`): worth a hint in the settings for 2FA users.
- **Camera token refresh (~55 min) must not restart the streams.**
  `cameraTokenRefresherProvider` re-mints before the 60-min server TTL and the new token
  changes `?token=` in every stream URL. `MjpegView.didUpdateWidget` treats any URL change
  as a new stream and would drop every socket and last frame hourly. The server checks the
  token only at connect (`RequireCameraStreamTokenIfAuthEnabled` is a route dependency), so
  an open stream is unaffected: when only the `token` parameter changed, keep the live
  connection and use the new URL for the next reconnect; restart at once only if the stream
  is down or retrying. This also fixes the same hourly blink in the full-screen camera.
- **Live tiles (D12)**: no designed-in cap. The limits decide how many work: the *device*
  (decoding N MJPEG streams) and the *server* (it fans each printer's camera out to every
  viewer over one upstream, `camera_fanout`, #1089, so N tiles cost N upstreams — one
  `ffmpeg` per RTSP printer or one chamber-image connection for A1/P1). The stream route
  takes `fps` (default 10, clamped to 5 on A1/P1 and 30 otherwise, `routes/camera.py`), but
  **the fan-out's fps is fixed by the first viewer**: a wall open 24/7 at 2 fps pins the
  phone's full-screen view and the web UI of that printer to 2 fps too. A tile whose stream
  fails or stalls falls back to a periodic snapshot with a "live paused" marker and retries
  (`wall_camera.dart`).
- Burn-in: static chrome is minimal; the overlay layout shifts a few pixels periodically.
  Screen pinning is left to Android's own app pinning; no device owner mode. Not on the watch.

### 6.3 Still provisional

Values in the code that no measurement has confirmed; change them from a measurement on
real devices, not from a guess: the rail threshold (`panelExpandedFromWidth`, 960 dp), a
refused stream asked for again after 60 s (`restreamAfter`), the burn-in step (3 min round
four offsets of 2 px). The snapshot interval (8 s) is the server's own camera wall's. The
live-tile limits (D12) are recorded here once measured.
