# Development environment

The local setup the project is developed on (Linux, zsh), the traps in it, and how
to run the pieces CI does not. What CI itself checks is in
[AGENTS.md](../AGENTS.md); the recipes are in the [justfile](../justfile) (`just`
lists them). **Read it when a local build fails on the toolchain rather than on the
code.**

## Toolchain

- **Flutter** is a git checkout of a stable tag. `flutter --version` in
  [ci.yml](../.github/workflows/ci.yml) prints the version CI runs; keep the local
  SDK on it. `dart format` output differs between releases, so a local SDK that
  drifts from the runners turns the Format step red on code that looked clean.
- **Android SDK** with the platform and build-tools of the current target SDK, plus
  `cmdline-tools/latest`. Android Studio (the tarball, not the Flatpak) is used as
  SDK and AVD manager; day-to-day editing is VS Code with the Dart and Flutter extensions.
- **The system JDK can be newer than Android supports** (JDK 25 against AGP). Point
  Flutter at the JDK bundled with Studio: `flutter config --jdk-dir <studio>/jbr`.
  A build that dies on the JDK is checked against this setting first.
- **`flutter doctor` reports no Chrome.** Web is not a target (there is no `web/`
  directory); ignore it.

### Compile Kotlin without building an APK

```sh
JBR=<studio>/jbr
cd android && ./gradlew --offline \
  -Dorg.gradle.java.home=$JBR -Porg.gradle.java.installations.paths=$JBR \
  :app:compileMobileDebugKotlin :app:compileWearDebugKotlin
```

Both flags are needed. Without them Gradle's toolchain resolution picks the system
JDK, which on a JRE-only install has no compiler, and fails with
`Toolchain installation ... does not provide the required capabilities:
[JAVA_COMPILER]` — it reads like a dependency problem and is a toolchain choice.
`--offline` is enough once a normal build has filled the Gradle cache.

### After changing a plugin version, `flutter clean`

An incremental build otherwise fails in `GeneratedPluginRegistrant.java` with
`cannot find symbol` for a plugin class that exists: stale generated output, not a
real break. Run `flutter clean` (or `just clean`) before suspecting the upgrade.
[10-dependency-upgrades.md](10-dependency-upgrades.md) lists the upgrades that need more
than a bump.

## Emulators

`just emu-list`, `just emu-boot [avd=…]`, `just run`, `just run-wear` and
`just test-device` drive them; the default phone AVD is `pixel35` (Pixel 7, API 35,
Google Play, x86_64). Hardware acceleration needs `/dev/kvm` to be usable by your
user (`emulator -accel-check`).

`emu-boot` kills a boot that has not finished in `EMU_BOOT_TIMEOUT` seconds (180 by
default) and tries again, three times in all: a hung emulator shows as `offline` in
adb, and nothing waiting on it would ever give up. The test recipes boot with
`cold`, which adds `-no-snapshot-load`; a snapshot saved from a killed or half-booted
run is what hangs the next boot, and the hung one is killed with SIGKILL so it cannot
save one. An emulator that was already hung before `emu-boot` ran is not found by it
(it reads as not running) and blocks the AVD's lock; kill that process by PID first.

- **A narrow-screen AVD catches layout bugs the default one hides.** Create one
  from the *Galaxy Nexus* device profile, API 35 Google APIs x86_64, 720×1280 at
  320 dpi — 360 dp wide, against 411 dp for the Pixel 7. The justfile mentions it as
  `small360`. Set it to the locale and text size the layout work is measured at
  (see [40-conventions.md](40-conventions.md#layout-and-widgets)):

  ```sh
  adb -s <serial> shell setprop persist.sys.locale pl-PL
  adb -s <serial> shell setprop ctl.restart zygote    # kills a running `flutter run`
  adb -s <serial> shell settings put system font_scale 0.85    # no restart needed
  ```

- **Wear OS 3 (API 30) has no x86_64 system image**; only `x86` and `arm64-v8a`
  exist. On `x86` the APK installs (the image translates ARM) but the Dart VM
  crashes with SIGSEGV, and Flutter no longer builds 32-bit x86 (`--target-platform`
  accepts `android-arm`, `android-arm64`, `android-x64`). Such an AVD is good for
  the splash screen, which the window manager draws from resources before Dart
  starts, and for nothing else; test the watch UI on API 34 or newer. Raise the
  AVD's RAM to 1536 MB — the profile's 512 MB stopped the boot early.

- **Pairing the phone and watch emulators works without Android Studio**, which is
  what tests the real notification bridge (a mirrored alert, its photo, its buttons).
  The Google companion app (now named "Google Pixel Watch", package
  `com.google.android.apps.wear.companion`) only scans for physical watches, so the
  steps below are the ones Studio's pairing assistant runs. The phone AVD must be a
  Google Play image signed in to a Google account (`pixel35` is
  `google_apis_playstore`), the watch a signed one (`wear6_round`).

  ```sh
  adb -s <phone> forward tcp:5601 tcp:5601
  for d in <watch> <phone>; do adb -s $d shell "am broadcast -a com.google.android.gms.wearable.EMULATOR --es operation refresh-emulator-connection"; done
  adb -s <watch> shell "dumpsys activity service WearableService | grep 'local:'"   # the node id
  adb -s <phone> shell "am start -n com.google.android.apps.wear.companion/.EmulatorActivity --es emulator-name wear6_round --es emulator-id <node id>"
  ```

  Accept the Google terms on the phone by hand; `logcat` then prints
  `[EMULATOR_PAIRING:SUCCESS]`. The companion's own wizard keeps spinning on an
  emulator and never asks for notification access, so grant it, or no alert is
  mirrored: `adb -s <phone> shell cmd notification allow_listener
  com.google.android.apps.wear.companion/com.google.android.libraries.wear.companion.notification.service.CompanionNotificationListenerService`.
  A watch emulator that was killed has to be paired again from the first step.
  Run `adb forward` once per phone boot, and run `fake_bambuddy` with the app in
  the background (see [10-notification-delivery.md](10-notification-delivery.md#testing-an-alert-without-printing)).
  **Pairing breaks the watch tests.** A paired watch, and any other watch AVD on
  the same Google account, keeps reaching the phone through the account's cloud
  node with the forward removed and even with the phone emulator shut down, so
  WO-P6 ("no install without a phone") fails in `patrol_test/`. Clearing the
  companion does not drop it; Play services holds the pairing. Before
  `just test` / `ship-dev`, cold-boot each watch AVD the tests use with
  `-wipe-data`, which also signs the watch out of the account.

## On-device tests

`just test-device` runs `integration_test/` and `just test` adds the watch tests
under `patrol_test/` when `adb` and the emulator exist (and says so when it skips
them; the watch ones need `dart pub global activate patrol_cli`). They exist because
a host `flutter test` cannot see a socket: its binding replaces the HTTP client, so
a server and a client in one test exchange status and headers and no body.
The traps that shaped them are written next to the code they bit:

- Dio never delivers a `multipart/x-mixed-replace` body, which is why the camera
  view is on `dart:io` — [mjpeg_view.dart](../lib/features/camera/mjpeg_view.dart).
- A test server must push frames periodically; one write proves nothing — and the
  subscription is not cancelled before the socket closes, which would leave an
  unhandled "Connection closed" error — both in
  [camera_stream_test.dart](../integration_test/camera_stream_test.dart) and
  `mjpeg_view.dart`.
- The debug APK is reinstalled with `adb install -r -g` before each test file, for
  the notification permission — comment on the `test-device` recipe.

## Contract tests locally

`test/contract/` runs against a real bambuddy and is skipped everywhere
`BAMBUDDY_CONTRACT_URL` is unset. `just contract-up <tag>`
([contract_stack.sh](../tool/contract_stack.sh)) mirrors
[contract-tests.yml](../.github/workflows/contract-tests.yml): a broker standing in
for a printer with its [file storage](../tool/ci/fake_printer_ftp.py) at the same
address, `ghcr.io/maziggy/bambuddy:<tag>` published on the docker bridge's
gateway, the [fake WLED](../tool/ci/fake_wled.py), a
[fake Brother QL](../tool/ci/fake_brother_ql.py) the server prints labels on,
Spoolman and the Bambu Studio
sidecar (`ghcr.io/maziggy/bambu-studio-api`, 2 GB, the tag of the server's
generation) as containers, all
seeded, under names that carry your user so another session's stack survives. The
server gets `/srv/external/{rw,ro}` and `BAMBUDDY_EXTERNAL_ROOTS` for the
external-folder tests.
`just contract-test <tag> [files]` runs the suite against it, `just contract-down
<tag>` removes it. The label printer and Manyfold are left out; their tests skip.

The workflow's matrix is `latest` (last release), `daily` (development branch, newest
features) and a pinned older release. A new field is asserted on `daily`; the older
tags prove the silent drop, so write each test to pass on all of them (detect the
feature from the payload, `markTestSkipped` where an old server has nothing to check).

**A slice is tested by slicing.** `slice_nozzles_contract_test.dart` replays what
the form sends against the sidecar and reads the settings back out of the G-code
3MF; a new field of `SliceRequest` belongs there, not in a "check it on the phone"
note. Two traps it met: a printer counts as dual-nozzle only once it reports a
second nozzle temperature, and a multi-filament 3MF without project colours crashes
the sidecar (the web's request does the same).

**A queued job is really dispatched.** The server uploads it to the FTP stand-in
and sends `project_file`; the test then reports the print itself
(`camera_access_contract_test.dart`). `BAMBUDDY_CONTRACT_PRINTER_FTP=1` says the
stand-in is there. A job a user without `queue:start_unreviewed` queues waits for
approval instead.

A stand-in is never a process on the host: on a host whose firewall drops
container-to-host traffic (NixOS by default) the server cannot reach it, and a WLED
call, for one, ends in a 502 after the 2 s connect timeout.

Why the flags: `--concurrency=1` because every file writes to the same server and
SQLite reuses a deleted row's id, so one file's "id is gone" check can read
another's new row. A non-UTC `TZ` (the workflow uses `Europe/Warsaw`) because in UTC
a naive timestamp read as local or as UTC is the same instant, and the timestamp
tests would pass whatever the parser did.

**Pass the files in name order.** The suite relies on it: the `ws_…` files move the
seeded printer and are named to run last. `flutter test test/contract` takes the
directory's own listing order, which on one laptop was not alphabetical, and then
`seeded_state_contract_test.dart` failed with `FINISH` where it expected `RUNNING`
and `outcome-probe.3mf` where it expected `contract-probe.3mf` (alone, on a fresh
server, it passes). `just contract-test` hands over the sorted list; by hand it is
`flutter test $(ls test/contract/*_test.dart | LC_ALL=C sort) --concurrency=1`. A red
pair like that after a green CI run is this, not a regression.

The write-then-read guarantee (maziggy/bambuddy#3320, fixed in 1.3.1) has its own file,
`commit_before_response_contract_test.dart`, skipped unless `BAMBUDDY_CONTRACT_COMMIT_DELAY`
is set. Run it last, against a server `tool/ci/delay_commit.sh <container> <url>` has made
commit a second late: the script patches `get_db` inside the container and restarts it, so
use a container of your own. `_CommitLag` in the harness stays for servers older than 1.3.1.

Working with the seeded server: it has a library file but no archive; one is made by
`POST /archives/upload` with that file's bytes. A print is driven with
`publishReport` in [contract_harness.dart](../test/contract/contract_harness.dart)
(`mosquitto_pub` into the broker container); the server's print-start handling
looks for the 3MF on the printer's FTP for a while, so wait for the archive before
publishing `FINISH`. A test that moves the seeded printer is named to sort last
(`ws_…`), since the files run in name order. Prove a new test bites: invert the
detection it relies on and watch it fail.

What a button sends is checked end to end without a device: its widget test
records the writes into `test/fixtures/sent/<name>.json` through
[sent_writes.dart](../test/contract/sent_writes.dart) (`flutter test
--update-goldens` rewrites the file), and a contract test replays that file on the
docker server and reads back what the server stored. A screen that starts sending
something else fails its widget test until the file is rewritten and replayed.

### Printbuddy

`just contract-up printbuddy` starts `vmhomelabde/printbuddy:dev` (or
`printbuddy-<docker tag>`, e.g. `printbuddy-v0.2.5.7b1`) in the same stack, plus one
printer of every provider that can be tested against the real thing: a Bambu on the
stand-in broker, **a Moonraker on a simulated Klipper**
(`ei99070/docker-klipper-simulavr`, its MCU is simulavr) and **OctoPrint on its virtual
printer** ([octoprint_config.yaml](../tool/ci/octoprint_config.yaml)), seeded by
[seed_providers.sh](../tool/ci/seed_providers.sh). The env file carries
`BAMBUDDY_CONTRACT_FLAVOR=printbuddy` and the two stand-ins' addresses.
`just contract-test printbuddy` then runs **every** contract file, as the Bambuddy images
get them (stage 5): a file about a feature the fork lacks asks the server
(`contractServes`, which reads the OpenAPI document where a Bambuddy would read its
version table) and skips, a file about one family skips itself through
`flavorSkipReason`, and a file that needs "the printer" takes the seeded Bambu
(`isSeededRow`), because the stack lists the two stand-ins beside it by name. The simulated
Klipper can drop into `shutdown` (*Timer too close*) on a loaded machine: restart its
container and wait for `/printer/info` to say `"state":"ready"`. PrusaLink, Prusa Connect and Elegoo SDCP have no
simulator and no stand-in yet; they come with the stage that builds them
([20-printbuddy-support.md](20-printbuddy-support.md), stage 4).

Two environment switches for any stack: `CONTRACT_STACK_NO_SLICER=1` leaves the 2 GB
slicer out, `CONTRACT_STACK_EXTRAS=1` runs
[seed_extras.py](../tool/ci/seed_extras.py) after the seed (spools, a library folder and
tag, a project, an archive, a notification provider, a maintenance history entry, a
group, a user, an API key), so that no list is empty. It is opt-in because the older
contract files count what the small seed leaves.

**Compare two servers' answers**, which a green status code does not do:

```sh
CONTRACT_STACK_NO_SLICER=1 CONTRACT_STACK_EXTRAS=1 just contract-up printbuddy 18090
CONTRACT_STACK_NO_SLICER=1 CONTRACT_STACK_EXTRAS=1 just contract-up daily 18091
python3 -I tool/contract_shape_diff.py \
  --a bambuddy=http://172.17.0.1:18091 --b printbuddy=http://172.17.0.1:18090 \
  --known tool/ci/shape_known_differences.json
```

It walks every GET route both servers publish, with ids found in their own lists, and
compares nested key paths and value types. A difference is explained by a rule in
[shape_known_differences.json](../tool/ci/shape_known_differences.json), which refuses a
rule without a reason; any other difference fails the run (and the `printbuddy` job of
the contract workflow). When a server adds a field, the run names it: decide whether it
is a divergence (add a rule saying why) or something the app has to follow. A rule names
its routes and anchors its paths; the tool refuses one that would explain a status for
every route, and reports a rule that matched nothing. It also lists the routes it could
not compare (a path parameter with no id source, such as the second id of
`/ams-history/{printer_id}/{ams_id}`), and takes ids from the first server only, so
the Klipper and OctoPrint printers are read by the smoke test, not by the diff. Writes
and WebSocket frames are not compared yet. `--self-test` runs its own checks.

## The server reference clone

`reference/printbuddy` is the same for the Printbuddy fork
(`vmhomelab/Printbuddy`, branch `dev`): `just reference-pull printbuddy`. Its history
starts in 2026-02 and does not reach the upstream commit it forked from, so a range
that crosses the boundary cannot be diffed. A citation into it carries a prefix,
`printbuddy/routes/printers.py::bed_jog`, because the two servers share file names
(`server_citations_test` reads the prefix).

`reference/bambuddy` is a shallow clone of the server, excluded through
`.git/info/exclude` so the tracked `.gitignore` stays untouched. It answers contract
questions (see AGENTS.md); these are the ways it misleads.

- **Keep it current: `just reference-pull`** clones it if missing, otherwise fetches
  `dev` by name and fast-forwards, refusing local changes. `server_citations_test`
  checks every `file.py::symbol` comment against this clone, so a stale one fails
  `just test` (and `ship`) on a machine whose clone lags the code.
- **Know what it stands on.** `git -C reference/bambuddy log -1 --format='%h %cs'`
  — the checkout moves between a tag, `dev` and a detached commit. Read an older
  state with `git show <tag>:<file>`. `git log A..B` does not cross the shallow
  boundary; `git fetch --unshallow` if you need the history.
- **Match the issue you are triaging.** The `Server drift: <sha>` issue (#31)
  carries a `server_sha:` line; `git -C reference/bambuddy checkout --detach <sha>`
  before judging it, or you read older code than the report describes and conclude
  a route "does not exist". Back to current: `checkout dev && git pull`.
- **A clone whose `remote.origin.fetch` lists only `main` never updates
  `origin/dev` on a bare `git fetch origin`**, and prints nothing about it. Check
  `git config --get-all remote.origin.fetch`; fetch explicitly with
  `git fetch origin "+dev:refs/remotes/origin/dev"` and compare
  `git ls-remote origin dev` with `git log -1 origin/dev` before denying that
  something in a report exists.
- **Use absolute paths.** `cd reference/bambuddy` in a command moves the shell's
  working directory for everything after it.
- The server version a running instance reports is readable without a key:
  `curl -s <host>/api/v1/updates/version`.
- **Fixtures from a live server:** `tool/capture_fixtures.sh <base-url>`, key read
  from a file (see the script header). Capture with a printer connected: an offline
  printer's status has no `ams`, and the capture would replace a full fixture with a
  thin one. The script skips a non-200 endpoint and leaves the old file in place, so
  check `git status` afterwards.

## Copy checks (LanguageTool)

`just l10n-check` (branch diff) and `just l10n-check-all` send the strings to a
LanguageTool server. Without configuration that is the public API: the **whole copy
of the app goes to a third party** and it is limited to 20 requests a minute. Set
`LANGUAGETOOL_URL` to a self-hosted instance in your shell or agent environment, not
in the repository — the script default stays the public URL, and no instance address
belongs in the justfile, `tool/l10n_language.toml` or the docs. A self-hosted
instance may reject Python's default `urllib` User-Agent with a 403; the checker
sends its own. After touching the check, `grep -rn` the repo for your instance's host name:
there must be no hit.

Terminology the check cannot judge (printer part names in Polish) is in
[40-conventions.md](40-conventions.md#polish-names-of-printer-parts).
