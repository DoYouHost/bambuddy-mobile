# Foreground service, wakelocks and Android vitals

Why the background monitor is a `connectedDevice` foreground service that holds no
wakelock, and what to re-check when the target SDK moves. **Read it before
touching the FGS type, `allowWakeLock`, `background_monitor.dart` or the manifest's
permissions.**

## The two limits that both applied

1. **A wakelock held ≥ 2 h cumulative per day marks a session as bad**; 5% bad
   sessions over 28 days is Google's threshold. A lock held during a foreground
   service counts exactly like one held in the background — the FGS is no loophole.
   Only wakelocks taken through the audio and location APIs and *user-initiated*
   JobScheduler jobs (UIDT) are exempt; plain WorkManager is not, but it holds the
   lock for seconds.
2. **A `dataSync` FGS gets 6 h per day** from targetSdk 35. `flutter.targetSdkVersion`
   is 36 on Flutter 3.44, so this was already in force: background monitoring died
   after 6 h unnoticed. The counter resets **only** when the app comes to the
   foreground. Types **without** a timeout: connectedDevice, specialUse, location,
   mediaPlayback, health, camera, microphone, phoneCall, mediaProjection,
   remoteMessaging.

Android vitals reported "excessive partial wakelocks" above the 5% threshold. Only a
minority was hit because **Doze ignores wakelocks**: the
lock kept the CPU awake only where Doze does not run — users who had exempted the app
from battery optimisation themselves (the app does not request the exemption, see
[10-play-compliance.md](10-play-compliance.md)) and phones on a charger. The lock worked
exactly for the users who were penalised for it and did nothing for the rest.

## What the app does

- `allowWakeLock: false` in `lib/main.dart`. The plugin took `acquire()` **without a
  timeout**, `setReferenceCounted(false)`, released only in `stopForegroundService()`.
- FGS type **`connectedDevice`** (manifest and `serviceTypes` in
  `background_monitor.dart` — they must agree, or `startForeground` throws).
  Permissions: `FOREGROUND_SERVICE_CONNECTED_DEVICE` plus `CHANGE_NETWORK_STATE`
  (the type needs one qualifying permission, and it accepts a network connection,
  not only BT/USB).
- `test/core/notifications/foreground_service_declaration_test.dart` pins the
  manifest↔Dart pair, the permissions, the stripping on wear and that nobody goes
  back to `allowWakeLock: true`.
- The foreground-service type declared in Play Console must say `connectedDevice`
  ([10-play-compliance.md](10-play-compliance.md)).

## Why dropping the lock is safe

The path from a WebSocket frame to `show()` is **entirely synchronous**
(`print_monitor.dart` has no `await`), and the CPU does not sleep while it has a
runnable thread. An incoming packet wakes the device by itself — the radio raises a
kernel wakeup source — and Google states that listening on a socket needs no app
wakelock.

The safety net: **the server sends a full snapshot of every printer's status on each
WebSocket connect** (`api/routes/websocket.py`, "Send initial status of all
printers"). After a CPU suspend the watchdog (`idleTimeout`, 60 s) forces a
reconnect and the snapshot replays the missed edge. What is lost is **latency**, not
the **event**.

## Several servers

One service watches every saved server whose alerts are on. Each has a socket and timers
of its own (`ServerWatch`), and what they cost the phone is the number of separate
moments something has to run, not the number of servers:

- **A server that is down** is tried again for as long as the service lives, at most
  30 s apart. With the plain jittered backoff three of them pick their moments
  independently. `SharedBackoff` puts all tries at the longest delay on the same 30 s
  marks once two or more servers are watched. Counted over a simulated hour after the
  first five minutes (`shared_backoff_test.dart`; seconds in which at least one try
  starts):

  | | one server | three, `SharedBackoff` | three, plain backoff |
  |---|---|---|---|
  | connection refused | 227 | 120 | 652 |
  | no answer (15 s handshake limit) | 118 | 120 | 353 |

  The marks have a random phase per process, so that phones do not meet at the server.
  One server alone keeps the plain backoff. The price is that a server that comes back
  after a long outage is found up to 30 s later, as it could be before.
- **The polls** (maintenance, filament wait, low stock, pause lead, finish photo) have
  fixed periods and start with the service, within the same moment, so those of several
  servers run together. A server added later is off by its own start.
- **A server that answers** costs its own ping every 25 s and the frames it sends.
- These are Dart timers: none of them is an alarm, and none wakes a sleeping CPU (there
  is no wakelock, above). They run while something else has the phone awake, which with
  a healthy server next to a dead one is that server's traffic.

Not measured on a phone.

## What was verified, and what was not

Verified on an Android 15 (API 35) emulator with a demo print, app minimised: the service type
is enforced (`isForeground=true types=0x00000010`, `connectedDevice`, no exception); `dumpsys
power` shows **no wake lock** held by the app (only the system's
`NotificationManagerService:post:<pkg>`); the isolate lives on its own WebSocket; and `Background
started FGS: Allowed` (reason `ACTIVITY_VISIBILITY_GRACE_PERIOD`) means a start from `onPause`
fits the grace period and **does not depend on the battery optimisation exemption**, which
matters only for restarting the service from an alarm.

Not covered: real Doze and socket expiry over hours, a hard process kill by an OEM killer,
real-device policies.

## Dead end: the FGS isolate has no platform channels from `MainActivity`

Those channels are attached to the activity's engine (`configureFlutterEngine`),
while the service creates its own `FlutterEngine(context)` in which
`GeneratedPluginRegistrant` registers **only pub plugins**. So `battery`, `clock`
and `wear_input` are unavailable there. If the isolate ever needs native code of our
own, there are two ways: a local plugin package in `packages/` (registers itself in
every engine), or `FlutterForegroundTaskPlugin.addTaskLifecycleListener` from
`onEngineCreate` — the latter needs an `Application` class, because after the service
is restarted by `RestartReceiver` `MainActivity` may never have started.

## Trap ahead: `ACCESS_LOCAL_NETWORK` (Android 17)

Android 17 gates local-network access behind the runtime permission
`ACCESS_LOCAL_NETWORK` (NEARBY_DEVICES group). Opt-in on Android 16, **mandatory from
targetSdk 37**: without it a TCP connection to a LAN address **times out** and UDP
fails with EPERM, by IP and by host name alike (DNS on port 53 is exempt).

The app targets 36, so nothing hurts today. **When a Flutter upgrade raises the
default target to 37, the permission must be declared and requested at runtime**, or
the app stops working for everyone with a server on the LAN (most users). Users
connecting through a public domain are unaffected. A new permission is a maintainer
decision — see "Stop and ask: security" in AGENTS.md.

Google Play adds a second step (policy announcement of 2026-10-29): an app targeting
API 37+ must also submit a **Local Network declaration** in Play Console to use the
permission. Raising the target is therefore two jobs — the manifest and runtime
request, and the declaration — and the declaration must go in before the upload that
raises the target. Tracked in [10-play-compliance.md](10-play-compliance.md#play-policy).

## Trap ahead: background audio (Android 17)

Android 17 lets an app in the background play sound or take the audio focus only while
it runs a foreground service that is not `shortService`; playback outside that fails
**silently**, the focus request with `AUDIOFOCUS_REQUEST_FAILED`
([bg-audio](https://developer.android.com/about/versions/17/changes/bg-audio)). The
print alarm's own player depends on it: it rings from this service's process
([10-notification-delivery.md](10-notification-delivery.md#the-alarm-printalarmkt)), which
also holds the fallback when the focus is refused.

**From targetSdk 37 the service must also hold while-in-use capabilities**, or the app the
exact-alarm permission (for `USAGE_ALARM` only). The service starts from `onPause`,
inside the visibility grace period (above), and never at boot (`autoRunOnBoot: false`);
AOSP's `ActiveServices` grants while-in-use for a start in that grace period, **unverified
on Android 17** — read `allowWhileInUsePermissionInFgs` in `dumpsys activity services`
before relying on it. A service that `RestartReceiver` brings back in the background has
no while-in-use. Without it the alarm rings on the fallback: audible, but cut by the next
noisy notification of another app. Before
raising the target, decide whether that is acceptable or whether to add
`SCHEDULE_EXACT_ALARM` (special access the user grants, denied by default since Android 14;
`USE_EXACT_ALARM` is reserved for clock and calendar apps on Play). A new permission is a
maintainer decision.

Related: [10-notification-delivery.md](10-notification-delivery.md),
[10-server-contract-traps.md](10-server-contract-traps.md).
