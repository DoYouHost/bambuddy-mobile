# Google Play compliance — what the app must meet before it ships

Every requirement Google publishes for this app, and what checks it. Gone through
**before every Play upload** (`just ship`, `just ship-dev`, `just play-internal`).
A Play rejection names a rule from one of the sources below, and the Wear build
was once rejected (WO-V4) for a rule that had been on the Wear
quality page all along — this list exists so the next one is caught here first.

Sources (re-read them when Google announces a change, and update this file):

- [Wear OS app quality](https://developer.android.com/docs/quality-guidelines/wear-app-quality) — `WO-*`
- [Core app quality](https://developer.android.com/docs/quality-guidelines/core-app-quality) — the phone
- [Play Developer Policy Center](https://play.google.com/about/developer-content-policy/)
- [Target API level](https://developer.android.com/google/play/requirements/target-sdk)

Status: **test** — a test fails when it breaks; **device** — the on-device tests
in `patrol_test/` (run by `just test` where an emulator is installed);
**manual** — a person checks it before the upload; **open** — known not to be
met, decision pending; **n/a** — does not apply to this app.

## Before an upload

1. `just test` on a machine with the emulators (host tests, phone and watch
   device tests on Wear OS 5 and 6).
2. Compare the permissions of the built APKs with the table below:
   `aapt2 dump badging build/dist/app-{mobile,wear}-<version>.apk | grep uses-permission`
   (`aapt2` is in `~/Android/Sdk/build-tools/<newest>/`). Plugins add
   permissions the source manifest never names; a new one needs a row here and
   a reason before it ships.
3. Go through every **manual** and **open** row below.

## Permissions

`compliance_test.dart` reads this table: every permission a source manifest
declares must have a row with source `manifest`, and the watch column must say
what the watch manifest leaves in. Rows with source `plugin` come from merged
plugin manifests and are compared by hand (step 2 above).

| Permission | Source | Phone | Watch | Why |
|---|---|---|---|---|
| `INTERNET` | manifest | yes | yes | The server is the whole app. |
| `WRITE_EXTERNAL_STORAGE` | manifest | yes | no | Saving a file on Android ≤ 9 (`maxSdkVersion` 29). The `mobile` flavor inherits minSdk 24 and the gallery plugin cannot save a timelapse on API 24–29 without it; approved by the maintainer, do not ask again. |
| `POST_NOTIFICATIONS` | manifest | yes | yes | Print alerts; the watch's Ongoing Activity. |
| `POST_PROMOTED_NOTIFICATIONS` | manifest | yes | no | Android 16 Live Update for the print in progress. |
| `USE_FULL_SCREEN_INTENT` | manifest | yes | no | The print alarm's screen over the lock screen (#61). Play Console declaration: not a calling or alarm app, so no default grant — the user enables it from the alarm settings, and without it the alarm rings as a heads-up notification. |
| `FOREGROUND_SERVICE` | manifest | yes | yes | Background print monitor; the watch's Ongoing Activity. |
| `FOREGROUND_SERVICE_CONNECTED_DEVICE` | manifest | yes | yes | The service type; declared in Play Console. |
| `CHANGE_NETWORK_STATE` | manifest | yes | yes | Qualifies the `connectedDevice` type. |
| `CHANGE_WIFI_MULTICAST_STATE` | manifest | yes | no | mDNS discovery of the server on the LAN. |
| `CAMERA` | manifest | yes | no | QR / spool scanner, print photos. |
| `NFC` | manifest | yes | no | Spool NFC scanner (#71): reads a tag's UID in reader mode while the scanner is open. Install-time, no dialog; the feature is declared `required="false"`, so a phone without NFC still installs it. Approved by the maintainer as optional, 2026-11-23. |
| `WAKE_LOCK` | plugin | yes | yes | flutter_local_notifications, WorkManager. |
| `RECEIVE_BOOT_COMPLETED` | plugin | yes | no | Rescheduling notifications after a reboot. |
| `VIBRATE` | plugin | yes | yes | Notification vibration. |
| `ACCESS_NETWORK_STATE` | plugin | yes | yes | Connectivity checks. |
| `READ_EXTERNAL_STORAGE` | plugin | yes | no | file_picker on Android ≤ 9 (`maxSdkVersion` 29). |

## Wear OS app quality

| ID | Requirement | Status | Checked by |
|---|---|---|---|
| target SDK | API 34+ for Wear | test | `compliance_test.dart` |
| 64-bit | Support 64-bit devices (from 2026-09-15) | test | `compliance_test.dart` (no ABI filter); the AAB ships `arm64-v8a` |
| WO-V1 | Follow the user's font size; nothing overlaps or is cut off | manual | widget tests use the default scale only |
| WO-V2 | Touch targets ≥ 48×48 dp where they are pressed (the list shrinks rows toward the edge like `ScalingLazyColumn`; auto-centering brings each to the middle) | test + device | `compliance_wear_test.dart`, `patrol_test/wear_app_test.dart` |
| WO-V3 | Swipe to close from almost every screen | device | `patrol_test/wear_app_test.dart` (root and inner screen) |
| WO-V4 | Long-running operation → Ongoing Activity | device | `patrol_test/wear_app_test.dart` (home, back, swipe) |
| WO-V5 | Preserve state when leaving and coming back | device | `patrol_test/wear_app_test.dart` (same screen after `openApp`) |
| WO-V6 | Launcher icon and name correct | manual | |
| WO-V8 | Scroll bar while scrolling | test | `wear_scroll_view_test.dart` |
| WO-V9, V10 | Tiles | n/a | the app has no tile |
| WO-V13 | Black background | test | `compliance_wear_test.dart` |
| WO-V14 | ≥ 12 sp essential text, ≥ 10 sp the rest | test + manual | `wear_type_scale_test.dart` (every size in `wear_theme.dart`; no screen sets its own); whether a `WearText.fine` call site is really non-essential is read by a person |
| WO-V15 | 48 dp icon on black at startup, same as the launcher icon | test | `compliance_test.dart` (the splash theme) |
| WO-V16 | Fits the round face, nothing overlaps or is cut off | test | `wear_scroll_view_test.dart`, `expectOnGlass` in the wear tests |
| WO-P1 | Play's target API level | test | `compliance_test.dart` |
| WO-P2 | Installs, launches, completes tasks without crashing | device | `patrol_test/wear_app_test.dart` |
| WO-P5 | Companion app connects | manual | the phone → watch handoff |
| WO-P6 | No username or password typed on the watch | test | `wear_setup_screen_test.dart`: nothing on the setup screen leads to a field — an API key or URL is not typed either; the phone hands both over |
| standalone | `com.google.android.wearable.standalone` says whether the watch app works without the phone app | test | `compliance_test.dart`: `false`, since setup needs the phone; the watch offers to install the phone app (`WearPhoneApp.kt`), and the phone's capability survives a release build (`res/raw/keep.xml`) |
| WO-P3, P7, P8, P10, G4, G6, G9–G12 | Watch faces | n/a | |
| WO-G1 | Play policies | manual | the Play policy section below |
| WO-G2 | Listing: main features, no "Android Wear", localised in every app language | test | `compliance_test.dart` |
| WO-G3 | Listing icon follows the spec | manual | `docs/store-assets/play-icon-512.png` |
| WO-G5 | ≥ 1 Wear screenshot, current, 1:1, no frames or extra graphics | test + manual | `compliance_test.dart` checks 1:1; currency and content by hand |
| WO-G7 | Same package and signing key as the phone | manual | one `applicationId` in Gradle; one upload key |
| WO-G8 | Login credentials in Play Console for paid features | n/a | no paid features |

## Core app quality (phone)

Only the rows that apply; audio, video, messaging, foldable-only and WebView
asset rows are n/a.

| ID | Requirement | Status | Checked by |
|---|---|---|---|
| Target_SDK_Version | Target Play's current level (API 35+ since 2025-08-31) | test | `compliance_test.dart` |
| Compile_SDK_Version | Latest SDK | test | `compliance_test.dart` (compileSdk ≥ targetSdk) |
| Back_Button_Nav, Back_Gesture_Nav | System back, no on-screen back prompts | manual | |
| State_Preservation, App_Switcher | Survive background and return | manual | |
| Notification_Quality | Relevant, not promotional | manual | `docs/20-notification-rules.md` |
| Touch_Target_Size | ≥ 48 dp | manual | |
| Content_Description | Every control described | manual | `log-coverage` names controls for the log, not for accessibility |
| Runtime_Permissions | Asked when the feature is used | manual | notifications at onboarding, camera at the scanner |
| Graceful_Degradation | Works on a denied permission | manual | |
| Sensitive_Data_Storage | Secrets in internal storage | manual | `flutter_secure_storage` only (AGENTS.md "Stop and ask: security") |
| Sensitive_Data_Storage (sign-in window) | Gateway credentials only in `flutter_secure_storage`; the window's cookies cleared as the privacy policy says and kept out of the backup | test | `setup_oidc_test.dart`, `edge_access_setup_test.dart`, `compliance_test.dart` |
| Sensitive_Data_Logging | No personal data logged | manual | `docs/10-diagnostics-log.md` |
| Component_Export | `android:exported` set explicitly | test | `compliance_test.dart` |
| Network_Security_Traffic | All traffic over TLS | **deliberate** | `usesCleartextTraffic="true"`: self-hosted servers on plain HTTP in a LAN (AGENTS.md) |
| Background_Service_Optimization, Power_Management | No needless long services; Doze-friendly | manual | history in [10-foreground-service.md](10-foreground-service.md), no wake lock held (`allowWakeLock: false` in `lib/main.dart`) |
| Play_Content_Policies, Play_Content_Rating | Content, rating | manual | copy stays within PEGI 16 (AGENTS.md) |
| Play_Device_References, Play_Misleading_Content | Screenshots honest, no other devices | manual | `docs/store-assets/screenshots/` |

## Play policy

| Policy | Status | Notes |
|---|---|---|
| Foreground service declaration | manual | Play Console declares `connectedDevice` with a video; the watch now runs one too (WO-V4) — the video may need the watch. |
| Full-screen intent declaration | **open** | Required before the first upload that ships `USE_FULL_SCREEN_INTENT` (the print alarm, #61): answer that the app's core function is not calling or alarms, so the permission is not granted by default. The app asks the user to turn it on and degrades to a heads-up alarm without it. |
| Battery optimisation exemption | test | Not requested (#53). `REQUEST_IGNORE_BATTERY_OPTIMIZATIONS` is allowed only for messaging without FCM, safety, task automation or a peripheral companion keeping a device online — a print monitor is none of them. The app opens its own settings page and the user sets battery use to unrestricted; an exemption granted before stays across the update. `compliance_test.dart` refuses the permission in the manifest. |
| Store screenshots | test + manual | `compliance_test.dart` checks the size limits ([Add preview assets](https://support.google.com/googleplay/android-developer/answer/9866151)); retaken by `tool/store_screenshots.sh`, limits in `docs/10-release.md`. |
| Store listing: Printbuddy | manual | The full description of every language says the app also works with Printbuddy, the bambuddy fork (`docs/90-play-store-listing.md`); short description and title are unchanged. |
| Data safety form | manual | `docs/90-privacy-policy.md`; the bug report sends a log only on the user's tap. **DoYouHost news** (`news.doyouhost.dev`, on by default, switchable) reads files (the feed on open and resume, hourly while the print monitor runs, the card thumbnails when the list shows them, a post's text and pictures on opening it, a video on a tap) and sends only an HTTPS request with the user agent `bambuddy-mobile`: no identifier, no account, no data from the phone; the host sees the IP address like any server. Google's page names no IP-address data type: an IP address matters only as *inferred location*, which the app never derives. Answer "data collected: none" for it, as for the update check, and name the host where the form asks which servers the app contacts. **Usage statistics** (opt-in, [30-usage-stats.md](30-usage-stats.md#play-data-safety)) are different: they are collected, and the server infers a location from the IP address, which Google says must be declared (*Approximate location*) together with *App interactions*; the answers are in that file and the form is changed before the release that carries the feature. **Login gateway** (#92): its credential stays on the phone and goes only to the user's own server and the paired watch, and the sign-in window shows the gateway's and the identity provider's own pages; the developer receives nothing, so the answers stay as they are. |
| In-app updates (Play Core) | manual + test | The flexible flow of [In-app updates](https://developer.android.com/guide/playcore/in-app-updates), phone only. Under the [Play Core terms](https://developer.android.com/guide/playcore#license). Check the Data safety answers against the table in that guide. `check_wear_apk.py` keeps Play Core's activity out of the watch APK. |
| Account deletion | n/a | the app creates no accounts; they live on the user's own server. |
| Target API deadline | test | see above |
| Local Network permission | **open** | Policy announcement of 2026-10-29: `ACCESS_LOCAL_NETWORK` is restricted to core functionality that a device picker cannot cover, and an app **targeting API 37+** must submit a Play Console declaration for it (effective 2027-08-25, via the general permission declaration form `goo.gle/play-permission-decl-form`; no Local Network-specific questions were published yet). Not due while the target is 36; it becomes due together with the permission itself ([10-foreground-service.md](10-foreground-service.md#trap-ahead-access_local_network-android-17)). The declaration has to say that the user's own server sits on a LAN address, so a picker cannot replace the permission. |
