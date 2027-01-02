# Android platform notes (phone)

Things that live in `android/` or depend on the Android version, device or
renderer, and that the code alone does not explain: the Android 16 Live Update,
the camera stream's ANR history, the home-screen widgets, the overscroll
stutter, a server behind a private CA and one behind mutual TLS. The watch's own platform notes are in [30-wear-os.md](30-wear-os.md). Where a
number is a measurement it says on what setup it was taken; none of them was
re-run when this file was written.

## The print progress as an Android 16 Live Update

`OngoingNotificationHost.kt` puts a progress bar on the foreground service's
notification and, on Android 16, asks the system to promote it to a Live Update
(status-bar chip with the percent, lock-screen card). What the notification says
and which printer it names is in
[20-notification-rules.md](20-notification-rules.md#the-ongoing-notification); this is
the platform side.

- **It edits the plugin's notification instead of building its own.**
  `flutter_foreground_task` owns the notification and takes a title and a text
  only. The host recovers the one it posted (`Notification.Builder.recoverBuilder`)
  and re-posts it under the service's own id, which is the call the plugin makes
  to update itself. That keeps the plugin's content and delete intents without
  copying them. `lastPosted` is the recovery source once there is one: Android 14+
  lets the user swipe a foreground-service notification away without stopping the
  service, and then there is nothing in `activeNotifications` to recover from.
  Any failure returns false and the Dart side posts through the plugin, which has
  no bar: a notification without a bar beats a service without one.
- **Every branch sets every field any branch touches** (style, short critical
  text, promotion request). The recovered builder carries the previous style and
  extras forward, so a finished print's bar, chip and promotion would otherwise
  stay on the idle "monitoring" notification, which Android 16 would go on
  promoting. The chip says the percent, not the ETA: the ETA is a clock time
  whose 12/24-hour format is resolved in Dart.
- **Live Updates need API 36.1 (the Android 16 minor release), not 36.0.**
  `POST_PROMOTED_NOTIFICATIONS`, `Builder.setRequestPromotedOngoing` and
  `Notification.EXTRA_REQUEST_PROMOTED_ONGOING` exist only from 36.1. `compileSdk`
  is 36, so the typed call does not compile and the extra is written by hand
  (`android.requestPromotedOngoing`, `EXTRA_REQUEST_PROMOTED_ONGOING`); on a 36.0
  device the request is simply ignored. Measured on a 36.1 emulator: the chip next
  to the clock and the lock-screen indicator both appear.
- **The permission is a normal one** (no runtime prompt, no Play declaration) and
  a request is only a request: the user can switch promotion off per app. Which manifest
  carries it: [10-play-compliance.md](10-play-compliance.md).
- **One UI 8.5 grants the flag and draws nothing.** Measured with `adb` during a
  print on a Galaxy S25 Ultra (Android 16): the system sets the
  `PROMOTED_ONGOING` flag, `ProgressStyle` and the short critical text are on the
  notification, and there is no status-bar chip and no lock-screen card. Ruled out
  by measurement: the channel's importance, AppOps (One UI adds its own `appop`
  gate that AOSP lacks, and allowing it changes nothing) and the permission. What
  is left is a Samsung-side allow-list (`settings system` keys of the form
  `key_now_bar_<package>`) that no app can enter. One UI 8.5 reports `sdk=36` with
  no minor version yet carries the 36.1 notification stack, so the version check
  cannot tell it apart. The promotion code stays: it works fully on stock 36.1,
  and on Samsung the bar in the shade still works.

## Camera stream and the ANR history

`lib/features/camera/mjpeg_frames.dart` cuts the byte stream into JPEG frames and
`mjpeg_view.dart` draws them, replacing `flutter_mjpeg` (no longer a dependency).

- **The splitter is bounded because the old package was not** (the 0.14.1 ANR: the main
  thread in the Dart GC while `flutter_mjpeg` grew a `List<int>` byte by byte on the UI
  isolate, with no cap on a frame that never ends and a new uncached `MemoryImage` per
  frame). The view uses a `BytesBuilder` with an 8 MB cap (`defaultMaxFrameBytes`, after
  which it drops the frame and resynchronises on the next SOI), scans each chunk once, and
  evicts the previous frame's image from the cache when the next one replaces it.
- **If a camera ANR shows up on 0.15+**, look at the frame splitter first. An
  earlier version re-joined the whole buffer for every chunk, which is quadratic
  (`1ebfaaef` made it a single linear pass); a regression would show up as the
  same GC stack.
- **The wall tile's cross-fade does not touch any of that.** `MjpegView.keepFrameOnError`
  holds the frame `_frame` already holds and puts the snapshot layer over it; the splitter,
  the cap, the eviction and the decode width are untouched, and the held error is dropped
  at the end of its fade (at once with animations off), so a tile that is live again does
  not keep a snapshot timer running behind it.
- **A second report on 0.15.0 is not actionable.** A MIUI device, one user, one
  event: "Input dispatching timed out (No focused window)" with the main thread
  idle in `nativePollOnce` and no app frame on any visible thread. The paste was
  cut before the UI thread's stack. Watch for repeats; without that stack there is
  nothing to fix.

### Zoom and what it decodes

`zoomable.dart` wraps the full-screen camera, the movement sheet's picture and the
controller's Move tab picture (`camera_pane.dart`) in an `InteractiveViewer`: pinch,
and a double tap that zooms to 2.5x about the finger and back out. The wall's tiles
do not zoom.

- **Pan is off at normal size.** An `InteractiveViewer` that keeps panning on
  swallows a single finger, and the picture in the movement sheet sits in a sheet
  that drags down to close.
- **The decode width follows the zoom** (`cameraDecodeWidth`): the box in physical
  pixels at normal size, and up to five times that while zoomed, never more than 1920
  px either way (a phone wider than the camera decodes the same zoomed or not, so a
  zoom does not restart the decode). A frame decoded at the box width is a blur once
  enlarged; decoding the wide one for every idle tile was the cost the 0.15 ANR work
  removed.
- **The zoom is put back, and held there** (`ResetsZoom`, `ZoomScope`) while the
  picture shows anything that is not the picture: an error with its Retry button, the
  spinner of a stream asked for again, the badge of a retrying stream and the "live
  paused" pill of the snapshot fallback all sit in the picture's space, and zoomed in
  they pan off the screen, so a frozen frame would pass for live. While one is on
  screen a pinch and a double tap do nothing. It is also put back when the room changes (the phone is turned, a
  sheet resizes): the offset is in pixels of the old room. A double tap never zooms
  past `maxScale`.

## Home-screen widgets

Two App Widgets on `home_widget` and `RemoteViews` (not Glance, which needs the
WorkManager start-up this app removes; the Glance components `home_widget` pulls in
are removed from the watch APK): one printer (`BambuddyWidgetProvider`) and the list
of all (`BambuddyMultiWidgetProvider`). **The class names stay**: the launcher keeps
them for every widget already placed.

| Part | Where |
|---|---|
| What is shown, all texts localized | `widgetSnapshot` in `lib/core/widget/widget_snapshot.dart` |
| When it is written | `widget_publisher.dart`, storage keys in `widget_store.dart` |
| Reading it | `WidgetData.kt` |
| Drawing it | `WidgetPainter.kt` and `res/layout/widget_*.xml` |
| Settings of one widget | `lib/features/widget_settings/`, in `WidgetSettingsActivity`'s own engine |

`widget_native_contract_test.dart` holds the keys, colour roles and names equal on
both sides.

### RemoteViews traps

The launcher's only symptom is a generic "could not load widget".

- **`<Space>` and `<View>` are not supported.** A filler is an empty `FrameLayout`.
- **A shape as an `ImageView`'s `src` needs a `<size>`**, and one that is only a
  stroke needs a transparent `<solid>`: under a colour filter Android fills a shape
  that names no solid colour, so an outline painted over the whole card.
- **Colours are laid over white shapes with `setColorFilter`, so they must be
  opaque**; `widgetPalette` blends every translucent token over its ground.
- **A place along the bar** (the planned pause) is a weight: the filler has weight 1
  and `setWeightSum` gets 1 / share, as the width is not known.
- **`AppWidgetManagerCompat` throws for a widget that was just removed**, so
  `BambuddyWidget.draw` asks for its info first.
- `paddingHorizontal` and `paddingVertical` are ignored below API 26.

### Size, text and theme

- `updateAppWidget(id, sizes)` gets one layout per size and the launcher picks the
  closest that fits, in both orientations. The heights in `WidgetPainter.singleSizes`
  are what each layout needs **at the phone's font size**: a layout that grows a line
  changes its number there. `BambuddyApplication` redraws when the font size changes.
- **A single widget three cells tall or more has a card of its own** (`widget_card_tall`):
  the views of `widget_card` stacked, with a larger cover where the width allows, the
  percent as a headline and a second line for the file or the fault where the height
  allows. The cover's side follows from the size it is drawn
  for, and it is a bitmap of that side, as `RemoteViews` cannot scale a view to its row.
- Above 150 % text the lesser texts go (file, status word, cover; the pause minutes outside
  the card); the screen reader still gets all of it from `label`.
- The theme is the widget's own setting and follows the **phone**, not the app's mode.
  From Android 12 both colours are sent (`setColorInt`) and the launcher switches; below,
  the widgets are redrawn on a configuration change and at the half-hour update.
- The accent is the app's, Material You included. Until the app has written its palette
  the brand's colours in `values/colors.xml` and `values-night/` stand in.

### Publishing

- **Two isolates write the same widgets**: `PrinterStatusesNotifier` in the app and
  `PrintMonitorTaskHandler` in the foreground service, each with its own idea of what it
  last wrote. The app calls `WidgetPublisher.forget()` on resume for that reason. What the
  widgets need (fault words, the cover) is handed in as a callback, as the service has no
  Riverpod.
- **One write at a time, the newest waiting**: a slow cover must neither overwrite a later
  state nor lose the last one.
- **Old data says so.** Contact with the server is written down even when nothing
  changed, every ten minutes by the app and every half hour by the service; an hour without it and the widget turns grey with "Data from 3 h
  ago". `updatePeriodMillis` (30 min, the shortest Android allows) exists for that alone.
- **Leaving a server clears the widgets.** A printer picked in a widget's settings is
  stored with its server, as another one numbers its printers from one again.
- **The cover** is fetched with the media credential, retried on 401, one file per
  printer by write-then-rename (two isolates write it with no lock between them), and
  only for printers a placed widget shows. The server names one only while it prints, so a
  finished print keeps the picture already drawn for the same file.
- **Language follows the system** (`systemAppLocalizations()`), not the app's own setting.
- **Which printer:** the one picked in the widget's settings, otherwise the first one
  printing, otherwise the first by `id`.
- **Offline never carries an HMS error** ([20-notification-rules.md](20-notification-rules.md)).
- **The tour's demo is never published.**

### Taps

Every tap is a `HomeWidgetLaunchIntent` with `bambuddy://widget`: `?action=scan` runs
`scanSpoolFlow` on `/inventory`, and every other tap, a list row included, opens the
printers screen (`showPrinters`), closing whatever was open over it except a window that cannot be
dismissed. `app.dart` listens to
`HomeWidget.widgetClicked` **and** reads `initiallyLaunchedFromHomeWidget`, so **a cold
start delivers the URI twice**: `_scanInFlight` drops the second scan, and going to the
printers twice changes nothing.
The list's rows share one mutable `PendingIntent` template with the activity and the action
fixed; a row fills in only the data.

### Idle and offline quips

An idle or offline printer's card (not a finished one, whose plate is not empty) shows
a line from `widget_idle_quips`, another every 15
minutes. The sets are written per language, not translated, from lines its speakers know;
the tone rule is the PEGI 16 one in `AGENTS.md`.

## Overscroll stutter on Impeller

**Cause.** `StretchingOverscrollIndicator` draws through `StretchEffect`, which
uses `ImageFiltered(ImageFilter.shader)` where Impeller supports it. Each time a
stretch **starts**, the raster thread allocates an offscreen target the size of the
scrollable (the drawer: 37.2 + 4.8 + 37.2 MB; a full-width list: 58 + 7.4 + 58 MB)
and that frame takes 28-42 ms, against about 1.5 ms for a normal raster frame. The
Dart side was never the bottleneck (frame callback under 0.5 ms). Mid-list
scrolling had no slow frames and no allocations.

Measured on a Galaxy S25 Ultra (Android 16, 1440x3120 at 120 Hz), a release build,
Flutter 3.44 with Impeller on Vulkan. Not re-measured on later Flutter versions.

**Why the drawer is the worst case.** Its list overflows by only about 100 dp, so
almost every swipe is an overscroll: 4-5 hitches a second. A long list only hitches
at its ends.

**Decision.** The stretch stays app-wide and is off only in the drawer list
(`ScrollConfiguration(...copyWith(overscroll: false))` around the `ListView` in
`_AppDrawer`, `dashboard_screen.dart`). `ListView` does not forward
`scrollBehavior`, only `CustomScrollView` does, hence the wrapper. The follow-ups (the
old-style `Transform` stretch for every list, an upstream report) were dropped on
2026-12-28: a long list hitches only at its ends.

**How to measure it again.** Wireless `adb` (pair first: the `_adb-tls-connect`
service refuses an unpaired host), then
`atrace -t 20 -b 96000 -a <package> gfx view input sched freq -o <file>` on the
device, pull and parse: a raster frame is `AcquireNextImageKHR` to
`QueuePresentKHR` on the `1.raster` thread, and the interesting count is the
`vkAllocateMemory` calls inside it. On this setup Dart ran on the process's main
thread (no `1.ui`), and a second `N.raster` in the process is the foreground
service's engine. Release builds emit no Flutter trace events, but the
Android/Vulkan markers are enough.

## A server behind a private CA (#62)

**Why a CA installed on the phone does not help.** Almost every request goes through
`dart:io`: Dio, the WebSocket, the MJPEG stream and `Image.network`. (The two that do not,
the timelapse player and the G-code viewer, are below: *ExoPlayer and a WebView*.) `dart:io`
keeps its own copy of the system roots and never reads the Android user store. It
also ignores `network_security_config`. A reverse proxy signed by the user's own
root CA therefore fails with `CERTIFICATE_VERIFY_FAILED` even when Chrome on the
same phone trusts it.

**What we do instead.** Google's guidance for an unknown CA is to trust that one
issuer on top of the system roots (`base-config` with the extra CA plus `system`).
Trusting every user-installed CA is shown only under `debug-overrides`. We follow
the first, at run time, because the CA differs per user. The setup screen imports
one file, PEM or DER (`lib/features/setup/certificate_rows.dart`). `CustomCa.parse`
keeps only its `CERTIFICATE` blocks. The import button sends a file with a private key
to the client certificate instead (below), so a key never reaches the CA slot. The certificate lives in SharedPreferences under `custom_ca`; it is public,
not a secret.

**Where it applies.** `HttpOverrides.global` is per isolate, so each isolate that
talks to the server calls `openServerAccess`, and through it `useServerIdentity`
(`lib/core/api/tls_overrides.dart`), before its first request. That fills a
`TransportTable` (app-shared, `app_server`), which every `HttpClient` of the isolate asks
at each request: the local address has an entry of its own, and everything else is
reached with the default address's identity, the fallback.

- **UI isolate:** `main()`.
- **Foreground service, notification-button and watch-relay isolates:**
  `buildBackgroundApiClient`. Dio creates its `HttpClient` lazily, so trust set
  there is in time.
- **The watch:** the relay through the phone needs nothing of its own. For the
  direct-REST fallback the phone sends its CA with the server config
  (`WatchConfigCodec`, `caName` and `caPem`), again whenever it changes, and
  `PendingWatchConfig.adopt` stores it; a config without one clears the watch's.
  `main_wear.dart` trusts the stored CA at start. The watch cannot import one
  itself.

**Traps.**

- **A change starts the API clients afresh.** A new CA would reach them through the
  table, but what they learnt while refused (latches, the socket's back-off) would stay,
  so it invalidates `bareDioProvider`. Dio does not watch it: that would make every Dio
  depend on preferences. The one client of `Image.network` follows through the table.
- **Dio's error type.** Dio reports an untrusted certificate as a connection
  error. `mapDioException` turns a `HandshakeException` carrying
  `CERTIFICATE_VERIFY_FAILED` into a `NetworkException` with
  `AppErrorCode.badCertificate`. Other handshake failures,
  such as plain http on an https port, stay connection errors.
- **The default address's CA is trusted for every host the app contacts** but the local
  address, as `base-config` would be. The local address's is trusted there alone. A custom anchor also skips Certificate Transparency.
- **Never add a `badCertificateCallback` that returns true.**

`test/core/api/custom_ca_test.dart` proves the trust against a real TLS server on
127.0.0.1 (fixtures in `test/fixtures/tls/`; the CA's key was discarded).

## A refused certificate says why, and shows it (#90)

A Let's Encrypt certificate is refused for a reason about *this* setup, not because
the phone distrusts Let's Encrypt: the address typed is an IP or a LAN name and the
certificate is for a domain, or the server sends its own certificate without the
intermediate (Chrome fetches a missing intermediate itself, `dart:io` does not).
The banner on the setup screen names the cause and opens a sheet with the advice and
the certificate the server presented. **There is no "trust anyway"**, on purpose:

- `badCertificateCallback` sees the leaf only (subject, issuer, dates, DER). No
  chain, no SANs, no error code, so a callback cannot accept "only a name mismatch"
  and would accept any forged certificate that claims the name.
- A pin of the leaf breaks at every renewal (Let's Encrypt: every 60 to 90 days), and
  the isolates that cannot ask the user (foreground service, notification buttons,
  watch relay) would fail silently. A pin of the key breaks too: Certbot, Caddy and
  Traefik make a new key by default.

**How the cause is read.** `classifyTlsFailure` (`lib/core/api/tls_failure.dart`)
reads the BoringSSL text of the `HandshakeException`, which `mapDioException` puts on
`NetworkException.tlsFailure`. The texts, measured through `dart:io` against the
fixtures in `test/fixtures/tls/chain`: `Hostname mismatch` and `IP address mismatch`
(wrong address), `certificate has expired`, `certificate is not yet valid`, and
`unable to get local issuer certificate`. That last one is a server missing its
intermediate **and** an issuer the phone does not know, in the same words; the sheet
tells them apart by the issuer on the certificate (`ServerCertificate.isLetsEncrypt`),
which needs the certificate read by `fetchServerCertificate`.

**Traps.**

- `fetchServerCertificate` answers `false` to the bad-certificate question; it reads,
  it never accepts (`tls_failure_test.dart` counts the handshakes a server completes:
  none). `SecureSocket.connect` applies its timeout to the TCP connect only, so the
  handshake has its own, or a server that accepts and then says nothing holds the sheet.
- **Which address it reads.** Only an https hop can refuse a certificate. An address
  typed as http (or with no scheme) reached it by a redirect that Dio does not report,
  and the port typed belongs to the http hop, so it reads port 443; an https address
  keeps its port. An alias that redirects to another host is read at the typed host.
  A server that cannot be read leaves the cause from the handshake and a line saying
  the certificate could not be read; the date causes then say only to check the server
  and the clock.
- The sheet is not shown for a server the Wear setup talks to: the watch shows the
  one-line cause from `setupErrorText` only.
- The fixtures last a hundred years, so no test depends on the date; the expired one
  is 2000 and the not-yet-valid one 2099. Regenerate them with `openssl` 3.4 or newer
  (`-not_before` / `-not_after`); the CA keys are discarded.

## A server behind mutual TLS (#65)

A reverse proxy can ask the client for a certificate during the handshake. Android's
KeyChain does not help, for the reason a user CA does not: every request goes through
`dart:io`, which needs the key's bytes, and a KeyChain key is usually held in hardware
and cannot be exported. Using it would mean a native HTTP stack under Dio, the socket,
the camera stream and `Image.network`. So the user imports a file instead: a `.p12` or
`.pfx`, or a PEM holding the certificate and its key
(`lib/features/setup/certificate_rows.dart`, on the setup screen and in the sheet of each
address on the server's page, where a change is kept with the address).
`ClientCert.parse` loads it into a throwaway `SecurityContext`. A wrong password is told
apart by BoringSSL's `INCORRECT_PASSWORD` in a `.p12`. An encrypted PEM key fails as
"no key found" whatever the password, so there the `ENCRYPTED PRIVATE KEY` or
`Proc-Type: 4,ENCRYPTED` header is what says a password is needed. The dialog asks only
when the file needs one.

**One import button for both.** The file decides: a key or a password makes it the
client certificate, a bare certificate the CA. The client certificate is tried first,
because `CustomCa.parse` takes the certificates out of any PEM, a bundle with its key
included. A file that asked for a password or carries a PEM private key never falls
through to the CA slot: one that fails (a key that does not match, a `.p12` with no key)
says so as a client certificate and leaves the installed CA alone. A certificate PEM
without its key does land as a CA; the proxy then refuses the app with the
client-certificate message, which names the problem. Each
kind has one slot, so the button stays and a new import replaces the old one.

**Storage.** The file and its password are a secret, so they go to
`flutter_secure_storage` under a namespace of their own (`client_cert`). That namespace
keeps them apart from the sign-in secrets, which another sign-in to the same server
replaces. Signing out removes them all. Each address has its own
([names](20-providers.md#which-server-serverprofileid)). The flag `has_client_cert` in preferences lets
`loadClientCert` skip secure storage when there is no certificate. Opening the namespace
creates its Keystore key, and every install would otherwise pay for that before its
first frame.

**Where it applies.** It applies wherever the CA does, through the same call, which
takes both and builds the one `SecurityContext` that carries them. The traps above hold
as written. With one address the certificate is shown to any host that asks for one, not
only the server. With two, the local address has its own and every other host still
gets the default address's; neither follows a redirect from its address to another
origin.

**The watch** gets the certificate with the rest of its config, beside the password it
already receives (`certName`, `certData`, `certPassword`). It re-parses the certificate
and stores it in its own secure storage. A CA and a certificate both near their 64 KB
caps would overflow the 100 KB Data Layer item; real ones are a few KB, and this is not
checked.

**A refusal says so.** `mapDioException` turns a proxy's refusal into
`AppErrorCode.clientCertRefused` ("The server needs a valid client certificate"). In
TLS that is the alert the proxy sends, received as `…ALERT_CERTIFICATE_REQUIRED` (TLS
1.3, none sent) or `…ALERT_UNKNOWN_CA` (one it does not trust), both recorded against
`openssl s_server -Verify`. Over HTTP it is nginx's 400 page for `ssl_verify_client on`.
TLS 1.2 without a certificate gives only `HANDSHAKE_FAILURE`, which a cipher mismatch
gives as well, so it stays a connection error. A proxy that answers 403 by its own rule
cannot be told apart from bambuddy's 403.

**One state for both** (`tlsSlotsProvider`, a `TlsIdentity` record per address; `tlsIdentityProvider` and `addressTlsProvider` are views of it), because one
context carries both. `setCa`, `setCert` and `setBoth` each make one change: one
`useServerIdentity`, one invalidate, one push to the watch. "Remove all" and a watch adopting both
are a single change, not two rebuilds of every client. `customCaProvider` and
`clientCertProvider` are read-only views of it.

**Writes are queued** (`SerialQueue`), and each computes its target from the state as
it is when its turn comes, skipping what is unchanged. Two calls side by side could
otherwise finish in either order. Secure storage is written first, as the write most
likely to throw, and before its flag both ways. A write that throws leaves the key, the
flag, the CA and the state as they were, so there is never a key on disk behind a flag
that says there is none.

**Removing** either one asks first. App settings show both under "Certificates", with
"Remove all" once there are two.

`test/core/api/client_cert_test.dart` proves the handshake against a server on 127.0.0.1
that asks for a certificate. `dart:io` cannot make one mandatory, so the server answers
with the subject it received.

## ExoPlayer and a WebView behind a private CA or mutual TLS (#62, #65)

The timelapse player (`video_player`, ExoPlayer) and the G-code viewer (a WebView whose page
`fetch`es the file) run on Android's own network stack, not on `dart:io`. `useServerIdentity` only sets
`HttpOverrides`, so neither knew the CA or the client certificate the user imported: ExoPlayer
trusts the system roots and a WebView the same, and neither presents a client certificate
(`webview_flutter` does not implement `onReceivedClientCertRequest`, and answering
`onReceivedSslError` with `proceed` would switch certificate checking off). Behind a private
CA or mTLS both screens failed. `NativeTlsTest` shows it on a device: an `HttpURLConnection`
(what ExoPlayer opens) and a WebView both refuse a server no system root vouches for.

**The bridge.** For an https server, while this isolate holds a CA or a client certificate
for that address (`needsLoopbackBridge`, `presentsTlsIdentity(url)`), the video and the G-code are fetched by the
app and the native stack is pointed at the app (`lib/core/api/loopback_proxy.dart`):

- **Timelapse:** `timelapsePlayer` returns a player on `http://127.0.0.1:<port>/<token>`;
  `Range` is passed through so seeking works, and `HEAD` too.
- **G-code:** the page is loaded with the bridge as its base URL, so its `fetch` is
  same-origin with it, and the credential headers stay inside the bridge instead of in the
  page. (`NativeTlsTest` also checks that a WebView page based on a loopback origin fetches
  from it, and that `HttpURLConnection` reaches the loopback over cleartext, which the manifest
  allows.)
- The same way for a login gateway's credential, and for the timelapse of an API-key
  session ([why](#a-server-behind-a-login-gateway-72-92)). With none of these the player and
  the page talk to the server directly.

**What the bridge is, and why it is narrow.** A listener on the loopback carries the app's
credentials, and anything on the phone can connect to a loopback port. So: it exists only while
something holds a `LoopbackLease` (the shared server opens with the first and closes with the
last, and a later one gets a new port); it binds `127.0.0.1` only; it serves only the URLs it was
given, each under its own 128-bit random path, and answers anything else with 404; it refuses a
`Host` that is not `127.0.0.1:<its port>` (DNS rebinding); GET and HEAD only; it forwards
`Range` and nothing else the caller sent, and sends the headers it was registered with. It
fetches through `dart:io`, so the CA, the client certificate and the gateway's wrapper
apply; it follows a redirect on the same address and hands back one to another, with no
`Location`. A fetch that cannot be made is a 502. The response body follows the caller's pace, and a caller that goes
away stops the download.

**Traps.**

- A `VideoPlayerController` gives its lease back in `dispose` (`_BridgedPlayer`); a screen that
  drops one without disposing it keeps the listener up.
- **`HttpClientRequest.abort` does nothing once the response has arrived** (`_HttpClientRequest`
  completes the connection's destruction only while the response is still pending). Dio's
  cancel of a streamed download works by cancelling the read, which leaves the connection open
  until the next write finds it closed.

## A server behind a login gateway (#72, #92)

A login gateway in front of the server answers a request it does not accept with a refusal of
its own instead of bambuddy's. Two credentials get a request through:

- a **browser sign-in**: the cookies the gateway sets in a WebView (`GatewaySignInScreen`),
  taken whole, because which of them it needs is its own business;
- **fixed credentials** in headers (`GatewayPreset` in app-shared): a service token for
  Cloudflare, Basic in `Authorization` for Authentik, Authelia, Tinyauth and oauth2-proxy, an
  access token for Pangolin, one named header otherwise.

**Basic takes the header bambuddy's JWT goes in** (`takesAuthorization`), so behind such a
gateway a server with its login on is signed in to with an API key only: the setup screen
offers nothing else, and asks for no identity providers.

**One sign-in for both.** bambuddy has OIDC of its own. When the gateway and bambuddy ask the
same provider, the person types a password once: the window passes the gateway, asks bambuddy
for its providers (`SetupController.passedGateway`: the autologin one, or the only one) and goes
on to that provider, which still remembers them. The server sends its answer to
`/login#oidc_token=<code>` or `/?oidc_error=<code>`. The window takes it from the address and
never loads that page, which would spend the single-use code. It is read only from the main
frame, at the server's own address or at that of the `redirect_uri` the server named, so an
address that only looks like it gives nothing. Which page sent the person there is not
checked, and cannot be: the server does not tie the code to whoever started the sign-in, in a
browser either. A code without a session the gateway accepts is dropped and the window says
it failed, with Retry. A `redirect_uri` on `localhost` means bambuddy's external URL is not set, and the app says so before opening it.

**A browser session ends**, and alerts, the ongoing notification, widgets and the watch stop
until the person signs in again (24 h is Cloudflare's default); the setup screen says so. Fixed
credentials need no sign-in, though the gateway may give them an end too. Some providers (Google
among them) refuse an embedded browser. The user agent is left alone: posing as another browser
would be a lie to those providers.

**Where it is offered.** The setup screen probes the server; only when the probe raises
`EdgeAccessException` (somebody other than the server answered) does it show the way in
(`_gatewaySection`). On the server's page every address has a "Login gateway" row in
its sheet (`showGatewaySheet`), saved with the address.

**One wrapper, in `dart:io`.** The credential is stamped onto every request by an
`HttpClient` wrapper installed through `HttpOverrides` (`GatewayHttpClient` and
`GatewayRequest` in app-shared's `app_gateway`, with the credential, the probe and the
cookie rules; storage, screens and the native channel stay here), which `useServerIdentity` sets per isolate like the CA. REST,
the WebSocket, the MJPEG stream, `Image.network` and the background isolates all pass
through it. The WebSocket makes a fresh `HttpClient` per connection (`ws_client.dart`):
`WebSocket.connect`'s own static client is created once and would keep the credential it
started with.

**Traps.**

- **A credential is bound to one host and to https.** `GatewayCredential.appliesTo` compares the
  host lower-cased and the scheme; the port is not compared. Plain http never carries it.
- **Never follow a redirect to another origin with it.** `GatewayRequest` follows redirects
  itself: same-origin ones through `response.redirect()`, a cross-origin 3xx it returns as
  it is. The SDK's own follower copies headers it does not know cross-origin, which would
  hand the secret to the team domain or the identity provider. `GatewayProbe` then reads
  that unfollowed 302 as the sign-in page it is.
- **The same rule covers bambuddy's own `X-API-Key`**, with or without Access: the SDK
  strips `Authorization` cross-origin but not that header. So `useServerIdentity` installs the wrapper
  even with nothing to present, and an isolate that skips it sends the key wherever a
  redirect points. One exception to the origin check: http to https on the same host is
  followed, or a profile saved with an http address would stop working behind a proxy that
  upgrades it. A request with neither credential follows to any host.
- **Headers are stamped late, and idempotently.** A caller's own `Cookie` (the two-factor
  challenge sends one) is merged with the session cookie, not replaced by it.
- **The sign-in page is not an API answer.** See "Whose answer was it" below.
- **ExoPlayer and a WebView do not go through `dart:io`.** ExoPlayer would take every
  header along on a redirect, and a page's `fetch` may not set a `Cookie`. So a video or a
  preview that needs the gateway's credential comes through `LoopbackProxy`, as it does for
  a private CA, and so does a timelapse of an API-key session: that key is a header too.
  Neither stack is ever handed a credential.
- **The cookies are HttpOnly.** `document.cookie` cannot see them; Android's `CookieManager`
  can, so the `edge_cookie` channel (`EdgeCookies.kt`, `edge_cookie.dart`) reads them.
- **A cookie being there proves nothing**: a gateway sets some before the sign-in too, and the
  same value may be let in later. So `GatewaySignIn.check` asks the server after every page, with
  the cookies of that moment, and the window is done when bambuddy answers. Of several
  `CF_Authorization` the one that ends last is kept: the store lists an older one first. Its
  expiry is read from the token (`jwtExpiry`), never taken on faith.
- **The window's cookies are kept**, so signing in again needs no typing while the provider
  remembers the person. They are cleared when a server is removed, unless they
  are of a host another saved server is on (`dropSignInCookies`), when the
  session is removed or replaced by fixed credentials, and before the window opens for another
  host than it was last opened for (`openSignInWindow`; the host is kept on disk, as the cookies
  are). They are excluded from Android's backup and device transfer
  (`res/xml/data_extraction_rules.xml`, `full_backup_content.xml`); a new phone signs in anew.
  The store writes to disk in batches, so a sign-in and a clear
  both flush: a process killed in between would lose the one or undo the other.
  `EdgeCookiesTest` runs the native half against a real WebView on the emulator
  (`just test-device`).

**Whose answer was it (#92).** Any login gateway may stand in front of the server
(Authentik, Authelia, Tinyauth, oauth2-proxy, Cloudflare in "strict service token" mode),
and their refusals have nothing in common: a 302 to another host, a 401 with a page, a 401
with JSON of their own, a 403. A gateway's 401 read as bambuddy's starts a silent
re-login, whose own 401 **wipes the saved password**. So `GatewayCheck` (app-shared's
`app_gateway`; the app's half is `lib/core/api/gateway_check.dart`) works in two steps:

1. *Suspect*: the answer came from or points to another origin; or it is a 401/403
   without FastAPI's `detail`; or a credential was sent and a page came back. A 5xx
   never is.
2. *Ask the server's address who is there* (`identifyServer`): `/updates/version` (a 404 is
   a build without the route), then `/printers`, through a client of its own that sends the
   gateway credential the suspect carried and no login.

| Verdict | What the caller gets |
|---|---|
| the server | the original answer, untouched |
| someone else | `EdgeAccessException`, required or rejected, with no response |
| nobody said (5xx, 429, timeout) | `NetworkException` with no response, whatever the suspect was |

- **A finished verdict is never reused**, only shared by suspects that wait at the same
  time. A remembered "server" would let the next gateway 401 through.
- **The version alone proves nothing**: a gateway may let it through for an uptime monitor
  and guard the rest, so the printers, never public while a login is on, decide. A 401/403
  without `detail` on either is someone else. Only the setup probe goes on past a guarded
  version route, because a proxy may guard that one alone.
- **The saved password goes only on a 401 with `detail`** (`AuthService._login`), the last
  line of defence for a gateway that guards the login and nothing else.
- **Which server a request is for** is read off its own address (`serverOf`: what stands
  before `/api/v1`), so a server being set up is not judged by the saved one, and the
  bug-report relay is never asked about.
- **The WebSocket has no body to go by**: bambuddy refuses a handshake with a plain-text
  403. A handshake answered with 200, 3xx, 401 or 403 always asks. Only "the server" goes on
  to the re-login; the rest back off.
- **Cloudflare's redirect is known by its team domain** and costs no question. The host in
  the error is the one that *sent* the request there, which is why an alias that redirects
  to the canonical host binds the credential to the canonical one. For any other gateway it
  is the host the address named.
- **The bridge judges what it fetches** and answers 502 for a refusal; the reason waits on
  the lease (`LoopbackLease.refused`) for the screen to show.

**Storage.** The secrets go to `flutter_secure_storage` under a namespace of their own
(`edge_access`), like the client certificate, one per address. None outlives a sign-out
(`ServerProfileNotifier.remove`): on a server without a login of its own a
browser session is the only sign-in there is. The flag
`has_edge_access` in preferences lets `loadEdgeAccess` skip secure storage when there is
none. It is part of `TlsIdentity`, so `setEdge`, `setAll` and the others share the queued,
undoable `_change`: writes before deletes, a secret before its flag, undo in reverse.

**A credential that stops working.** `GatewayProbe` tells `GatewaySessionSignal` when it
presented a credential and the gateway still refused: a browser session that ended or was
revoked, or fixed credentials that expired or were. Each isolate
that can say so sets a listener: the UI isolate and the foreground service post, the
isolates a notification button wakes only record (`EdgeSessionAlert`). Two marks in
preferences, because "recorded" is not "told": `edge_session_ended` (what the dashboard
banner reads, refreshed on resume) and `edge_session_notified` (claimed before the post
and given back if it fails, so two isolates that find out together ring once and a failed
post is retried). The event is `NotifEvent.edgeSessionEnded`, alert id band 19, on by
default, with a switch in the notification settings. Banner and notification are the
same for both kinds and differ in words and in the way out: a session says "expired" and
signs in again in the window; fixed credentials say "refused" and open the form to replace
them. Any change of the credential made on the phone
(`setEdge`) clears both marks, the same one saved again included; the watch, which keeps
no marks, does not. Nothing is raised before a server is set up: the setup screen probes
with the credential it was just given, and a wrong one is shown there. (With "Change
server" the old profile is still saved, so a wrong credential typed for the new server
does raise it.) **It clears itself.** A request that carried the credential in force and came back as
an answer of the server's (not a 5xx, a redirect or a page, and a 401 or 403 only with its
`detail`) was accepted by the gateway, and the probe says so (`GatewaySessionSignal.accepted`). An isolate looks at
the marks at most once a minute, and never within a minute of the ending, which is
kept with the mark (`edge_session_ended_at`), so whichever isolate asks is held off by the
ending's own time and a request that was already on its way when the refusal came cannot
take the banner down at once. A recovery takes down only the banner of that host. If an ending is recorded for that host, both marks go and the banner with them; the
next refusal is told again. A refusal that was only for a while (a policy being edited, a
rule that missed) therefore does not leave a banner up for a token that works. The
notification already in the tray is taken back by the isolate that clears the marks, if it can
post (`NotificationService.cancelAlert`, recorded as `withdrawn`); an isolate that cannot post
leaves it. The probe also drops a refusal that
arrives after the credential was replaced: it snapshots what was presented when the request
left (`options.extra`) and signals only if that is still the one in force.
**There is no notification ahead of the expiry:** signing in while the
cookie is still valid does not renew it. The banner lives on the dashboard only.

**Re-login behind a gateway.** `AuthService.silentReLogin` lets `EdgeAccessException` out
instead of swallowing it: a re-login that met the gateway says nothing about the password,
and the interceptor used to turn it into `serverUnreachable`.

**The watch** has no screen for any of this. It gets the credential with the rest of its
config (`WatchConfigCodec`, one JSON string under `edge`), as it does the certificate, and
`PendingWatchConfig.adopt` stores it with `setAll`, so a push without one clears the
watch's. The codec binds it to the profile's server on both ends (`https` and the same
host) and takes a session's expiry from its cookie again on decode. The phone re-pushes
whenever the identity changes, a re-sign-in included.

## Google Play in-app updates

The check, the download and the install are `app_update` in app-shared; the entry
on the Announcements screen and the dashboard's restart banner are
`lib/features/announcements/app_update.dart`. The entry is the app's own and never
reaches the server: the maintainers' feed is signed, and the server has no route
that adds to it.

- **Which version is offered is Play's choice** and the API does not name the track:
  production users hear of production releases, a tester of the track they are on.
  Internal testers hear of a `play-internal` upload before it is promoted.
- **Only a Play install asks** (`installerStore`). It cannot be tried from a local
  build; use [internal app sharing](https://developer.android.com/guide/playcore/in-app-updates/test).
- **A missing entry is explained by `play_check`** in the diagnostic log: the
  installer and, for a Play install, what Play answered. The last one is written
  again when a recording starts.
- **The watch has no in-app updates.** `in_app_update` and Play Core are still in
  its APK, because the generated plugin registrant names the plugin in both flavors
  and catches only `Exception`, so excluding the library is not an option. Nothing
  calls it there. Its activity is stripped in the wear manifest. It adds no
  permission; the release APK grew by 33 KB when it came in.

## MakerWorld in a Custom Tab

"Browse MakerWorld" opens makerworld.com in the browser's Custom Tab with an
"Import to Bambuddy" bar under the page (`MakerWorldBrowser.kt`, mobile only).
A Custom Tab and not a WebView: it is what Android recommends for another
domain, it shares the browser's cookies, and no third-party page runs inside the
app. A WebView also stuck on Cloudflare's check in one of four runs.

The tap comes back through a mutable `PendingIntent.getActivity`: the browser puts
the tab's current address in the intent's data, and `CLEAR_TOP | SINGLE_TOP`
closes the tab. Measured on Chrome 124, API 35: the address follows in-page
navigation and profile switches, `#profileId-` included, and a tap after the app's
process was killed behind the tab still arrives. At 200 % text the English label
grows, stays on one line and is not clipped. Not measured: longer translations
there, other browsers (one without a secondary toolbar shows no button; pasting
the link still works).

- **Take the data off before Flutter sees the intent** (`makerWorldCapture`, called
  before `super`), or its deep linking routes to the address.
- **`MainActivity` is exported**, so the action alone proves nothing: the intent
  must carry the token only our `PendingIntent` holds. It is stored, as the process
  may die while the tab is open. The address is still checked in Dart
  (`makerWorldModelUrl`).
- **The tap may restart the app**, so native keeps the address until Dart takes it.
- **The browser is named** (`setPackage`, with the `<queries>` entry), or an app
  that claims makerworld.com links opens instead of the tab.
- The button is on every page: the browser does not report where the tab is, so a
  tap off a model page is answered in the app.
- **One channel per engine** (as `PrintAlarm`). With a single shared one, cleaning
  up an older activity took the handler off a newer one, and 1.0.0-dev.7 answered
  "Couldn't open the link" until it was force-stopped. Reproduced on API 35:
  `am start -f 0x18080000` for a second `MainActivity`, then `am stack remove` of
  the first one's task. How a phone gets a second one is not known. A failed
  `open` records why (`app` / `makerworld_browser`: `no_channel`, `no_browser` or
  what Android threw).

"Share > Bambuddy" ends in the same place: the shared text becomes the picked
page, `makerWorldModelUrlIn` takes the model link out of it, and the user still
confirms the import. It goes through `MakerWorldShareActivity`, because Android
starts a share target in the sharing app's task, where `MainActivity` would be a
second app. It adds the same token as the `PendingIntent`, so a share sent
straight to `MainActivity` is ignored. The filter takes any `text/plain`, so
anything but a model link is answered in the app. On API 35 a share from Chrome
reached the one running `MainActivity` (warm, cold, and from the Custom Tab,
which it closed), `taskAffinity=""` included. The
"Open in Bambu Handy" links are not handled, by the maintainer's choice.

