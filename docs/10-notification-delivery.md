# How a notification gets its content and its buttons

The rules for *when* to alert are in [20-notification-rules.md](20-notification-rules.md).
This is what happens to an alert once it exists: the contract of
`NotificationService`, the finish photo that arrives after it, the buttons on
it, which HMS faults count at all, and the alarm. The code keeps one line per rule.
`lib/core/notifications/`.

## The alert contract (`NotificationService`)

- **`showOngoing`** draws one ongoing notification with a progress bar. A null
  `progress` means "running, position unknown" (heating, levelling, anything
  before the first percent) and draws the *indeterminate* bar; that is not
  `clearOngoing`, which is for nothing printing at all. It takes no diagnostic
  arguments: the record is written by `OngoingPrints.update`, the only
  place that holds printer, percentage, ETA and print count as separate values;
  here they are baked into a title and body that never enter a log.
  `LocalNotificationService.showOngoing` is a no-op on purpose: the only
  production monitor runs in the background isolate against
  `FgsNotificationService`, whose ongoing notification *is* the foreground
  service's, and a second one on another channel would be a duplicate. The method
  stays only so the class still satisfies the interface.
- **`showAlert`** takes `event` and `printerId` for the diagnostic log and
  *requires* them, so the compiler refuses a new notification without a name.
  Neither can be recovered from the other arguments: `title` and `body` are the
  user's own file and printer names, which never enter a log, and `id` is a
  one-way hash for HMS alerts. `LocalNotificationService` ignores them; the log
  wraps the service from outside (`LoggingNotifications`).
- **`picture` marks an update of an alert already on screen**: the finish photo
  lands after the print-finished alert, never with it, so it re-posts silently
  (same `id`, no second sound or buzz, on the phone and a paired watch alike).
  `quiet` says the same for an update without a picture (the outcome buttons
  added to a finished alert). `onlyAlertOnce` follows from either.
- **`AlertPicture`**: both paths are files on *this* device, read at post time;
  the plugin decodes them and puts the bitmaps inside the notification. That is
  what lets the photo survive the trip to a paired watch, which mirrors the
  notification but cannot open a phone file path. The thumbnail is the collapsed
  state's; expanded, the photo is already there and a large icon would take room.
- **`isAlertActive`** is false for one the user swiped away: re-posting it to add
  a photo would resurrect it. A platform that will not answer reads *true*:
  treating the notification as gone would drop the photo for everyone on that
  device.
- **Action buttons**: `opensApp` brings the app up instead of running the action
  where it was tapped (stopping a print cannot be taken back, and the app is the
  only place a confirmation can be shown); `dismisses` false keeps the
  notification for an answer that may fail, and the handler removes it once the
  answer landed. (The cap of three actions is in `20-notification-rules.md`.)
- **Channel health**: app-level permission is not the whole story. A user can
  mute the one alerts channel and keep everything else, which looks like a
  granted permission and delivers nothing; `alertsChannelImportance` reads it
  (`Importance.none` is 0). `notificationsEnabled` *asks* instead of requesting,
  so it is safe in the background where prompting is impossible.

## The finish photo (`FinishPhotoNotifier`)

The alert goes out when the printer reports the print over; the server's photo
exists a minute or so later. The notifier finds the alert the print left behind
(`FinishAlertMemory`) and re-posts it, same id, with the picture. Android replaces
it in place and a paired watch gets the update over the same bridge. Nothing here
is load-bearing: no alert, a notification already swiped away, a download that
failed, each ends quietly and leaves the text-only one as is.

- **Two ways in, because the server announces only one.** An `archive_updated`
  frame with `photo_added` is sent from exactly one place
  (`main.py::_upgrade_finish_photo_from_timelapse`), reached only when a print
  recorded a timelapse whose video was still in transit. The ordinary capture
  (every other finished print) is written straight to `archive.photos` with
  nothing on the wire, which is why `poll` has to go looking while an alert is
  live; the frame is the fast path for the case it does cover.
- **`poll` reads the work list from `FinishAlertMemory`**, not from a callback on
  the alert, so an app opened mid-window takes the search over from the
  background service that started it: the entry outlives the isolate.
- **`runForAlert`** is never "the first of `recent`": the server orders by
  `created_at`, which a reprint leaves on the original print because it reuses
  the archive row. `completed_at` moves with the run, so it is the one to match,
  and requiring it near the alert is what puts *no* photo, not a wrong one, on a
  notification when nothing here belongs to this print.
- **`finishPhotoIn`** takes the newest shot the server itself took. Neither end of
  the list is the answer (captures and uploads append, the timelapse upgrade
  prepends, a reused row keeps every run's photos); the name each capture path
  builds orders them, `finish_<YYYYMMDD>_<HHMMSS>` sorting chronologically as
  text. Uploads carry no such name and are skipped.
- **The alert is asked about again after the download**, which can run the better
  part of a minute (connect and receive timeouts, plus a retry after a 401). A
  notification swiped away inside that window would be brought back by the post,
  and Android counts a post after a cancel as new, so it would ring again for a
  print already dealt with. The memory entry is **re-read** too: the other
  isolate may have put the outcome buttons on while this one downloaded, and
  re-posting the entry as it was would take them off.
- **`addOutcome`** puts the outcome buttons (#1898) on the same notification and
  answers whether it did (false: the caller asks with a notification of its own).
  It goes through the *same queue* as the photo: both re-post one notification
  and each has to carry what the other added.
- **Known gap: the frame path does not match the photo to the run.**
  `_handleFrame` attaches the frame's photo to whatever alert the printer holds,
  where `poll` matches by `completed_at` (`runForAlert`). Two runs of one file on
  one printer share the archive id (a reprint reuses the row), and the frame
  carries only `{id, photo_added}`, so the server's later "upgraded" shot of run 1
  can land on run 2's alert when both end within the photo window. No id on the
  wire tells them apart; waiting on upstream, which was asked to add `run_id` to
  `print_complete` and `archive_updated`
  (https://github.com/maziggy/bambuddy/issues/3578). A time tolerance would only
  narrow it, and its value is a decision, not a default.
- **`dispose` is bounded** (2 s): it is awaited inside
  `PrintMonitorTaskHandler.onDestroy` ahead of the socket's dispose and the
  recording's flush, and a poll against an unreachable server sits on Dio's
  connect and receive timeouts. Whatever is in flight finishes on its own.

## One service, several servers

`PrintMonitorTaskHandler` keeps what the phone has one of (the service's notification,
the widgets, the watch relay, the recording, the news) and one `ServerWatch` for each
server of `loadServiceServers()`: its client, socket, monitors, caches and timers. They
share no state, so one that is down, signed out or behind a gateway that refuses says
nothing about the others.

- **Watched**: every saved server whose alerts are not switched off; the demo only while
  it is selected. With none left the service ends, and a pause starts none.
- **What follows the selected server**: the widgets, the watch relay, and the identity
  shown to an address that is nobody's (`useServerIdentity`). Nothing else, so a switch
  restarts neither the service nor a socket.
- **Changes reach it as `BackgroundSync.servers`**: it reads the list again, ends the
  watches that are gone, tells the others their addresses, and starts the new ones
  (`_follow`, one at a time). The app waits for its answer, at most 3 s, before it
  deletes a removed server's secrets.
- **With the app in front it watches every server but the selected one**, which is on
  screen and raises no alert (`loadServiceServers`, `BackgroundHandover._watchOthers`).
  With no other server it does not run. The app writes `app_in_front` before it tells
  the service; a service Android restarts by itself takes the app for gone. Coming to
  the front starts it anew, so what ends in that second or two is not announced; going
  away only tells it, as Android may refuse a start by then.
- **Certificates**: each watch has an entry of its own in the transport table. Every
  address it ever had keeps an entry that shows nothing, or a request that outlasts the
  watch or an edit would fall through to the selected server's certificate. Where two
  servers have the same origin the selected one's identity is used, otherwise one that
  has any; TLS and a gateway cannot tell them apart.

### Alert ids

`ServerAlerts` sits between a server's monitors and the platform and moves the band ids
into the server's **slot**: `slot × 100 × alertBandWidth + id`, 21 slots in 32 bits. What
is above it, `FinishAlertMemory` included, knows band ids alone; what talks to the plugin
directly (`cancelOutcomeAlert`, `takeAlertsDown`) shifts for itself (`alertIdIn`), and
`AlarmRinger` has the slot of its server. The Kotlin side takes any id.

- The slot is given once (`alert_slots`, the ids of the servers in slot order). The server
  from before slots has 0, where the ids are what they were, so an alert on the screen
  during the update is still found. A removed server keeps its slot until all 21 are
  taken. Past 21 saved servers the last slot is shared.
- **With two or more saved, the title ends with the server's name** (`… · Workshop`): the
  collapsed line, a paired watch and a screen reader all have the title, and the event
  comes first because a long name is what may be cut off. Two unnamed servers on one
  machine are told apart by the port.
- **Removing a server takes its alerts down** (`takeAlertsDown`) and stops its alarms,
  whose sound cancelling the notification would leave on.

## Button taps (`background_api.dart`)

A tap runs in whichever isolate the plugin delivered it to, so nothing can assume
Riverpod or the UI.

- **`backgroundAuthService`** is what the isolates without Riverpod build. A
  rejection noticed out here happens hours before the user next opens the app,
  and the flag left in prefs is the only thing that lets the UI explain the
  silence; both isolates must leave the same mark.
- **`buildBackgroundApiClient`** mirrors `apiClientProvider`. A caller that also
  opens a socket or a token refresher passes its own `credentials` and `auth`:
  silent re-login is single-flight per `AuthService`, so a second instance for
  the REST lane is a second login racing the first against the server's
  failed-attempt budget.
- **`_runAction`** opens the recording first, so everything after it is on the
  record; records the tap; builds a client for the server the payload names, selected
  or not, from preferences **re-read off disk** (the other isolate may have switched
  servers since this one opened them); and records every failure instead of throwing: the callback
  cannot crash, and a swallowed error is "I pressed it and nothing happened".
  `failedItems` is what the failure record says was still pending when the whole
  handler broke; null where `run` records its items one by one.
- **Outcome buttons** (`handleOutcomeAction`): Good and Reject are recorded from
  here, like "Mark Done": a reject *without* a cause, and never touching one the
  print already carries. The notification body opens the app, so it only arrives
  where the app is coming up and is handed to the shell's sheet, where a reject
  can be given a cause. The buttons do not dismiss the notification themselves
  (the server asks once): it is taken away here once the answer landed, or once no
  retry can land it: a refusal, or a question from a server that was removed.
- **HMS actions** (`handleHmsAction`): stopping a print never runs from a
  notification. A tap that abandons hours of printing has to be confirmed and a
  notification has nowhere to ask, so that button brings the app up and the
  request is parked in `hmsStopRequests` for the shell. The payload carries
  the server's id, and the action goes to that server: the same printer id on the
  selected one is another machine. Once the server is removed it sends nothing and
  takes the alert away. A payload without it, from a build before ids, is ignored.
- **Maintenance "Mark Done"** rebuilds everything from scratch (prefs, client,
  repository), resets the item counter, removes the items from the dedup set
  (re-arm for future alerts) and dismisses the notification. All errors are
  swallowed: the callback must not throw. The payload is
  `maint:<ids>:<server id>`: item ids are autoincrement rows, so the tap goes to
  the server that issued them. A bare id list is an alert posted by a build before
  that; it is still accepted, for the selected server, so a button already on screen
  keeps working across the update.
- **A tap that opens the app selects the payload's server first** (`openServer`, set by
  `BackgroundHandover`) and waits for its screens; then the sheet or the question is
  opened. An action for a server that is not selected is reached with that server's own
  certificates (`presentAlso`) and says nothing about the selected one's reachability.
  Every payload ends with the server's id; one from a build before that (`printer:3`)
  only opens the app.
- **What is remembered by row id is stored per server**
  ([20-providers.md](20-providers.md), "Which server"): the maintenance dedup set
  and the finish-alert memory. Another server reuses the numbers, so an id
  announced on one would silence a due item on the other for as long as it stays
  due. Moving to another server and back keeps both; signing out does not
  (`SettingsRepository._forgetServerState`), and the overdue items are announced
  once more after the next sign-in.
  `saveNotifiedMaintenanceDueIds` takes the server it is for and writes there; for a
  server that was removed it is refused, or it would undo the sign-out.
- **`FinishAlertMemory` writes go one at a time per isolate.** Each is a read
  of the whole map, a change and a write of the whole map. The queue is static because one isolate
  holds several instances over the same key. It does not reach across
  isolates, which is why only one finish-photo notifier may run: the UI's is
  built stopped and `BackgroundHandover` starts it once the service is down.
  The queue gives up on one write after 10 s, so a platform call that never
  answers costs that entry and not every one after it.
- **Who watches is decided in one place, owned by the app**
  (`BackgroundHandover`, `lib/features/dashboard/background_handover.dart`,
  started from `app.dart`). In the foreground this isolate holds the selected
  server's socket, the watch relay and the finish-photo hunt; in the background the
  service does; never both. It does not live in the dashboard's state, because a mounted
  dashboard must not be a condition of background monitoring (a `go` to a route
  outside the tabs would background with no service). On a cold start the survivor
  of the last launch is stopped first, then the relay and the hunt are taken.
- **Service starts and stops are queued** (`BackgroundHandover._serviceTurn`).
  Each is a platform call that takes time: a stop that overtook the start it
  followed found nothing to stop and left the service running under a
  foreground app, and a stop that landed after the next pause started the UI's
  relay and photo hunt in the background. The second is what the epoch check
  in `_takeBack` refuses.
- **Providers a screen may never have built are not built by a pause**
  (`ref.exists`): the dashboard's poll and the status feed are paused only
  where they exist. The token refreshers are still started by the dashboard's
  `build`; the hand-over only pauses and resumes them.

## Which address the service uses

The service and a button's isolate each run an `AddressSelector` of their own
([providers](20-providers.md#which-address-addressselectorprovider)), because the app's
isolate may be gone. It may choose otherwise than the app: Android can refuse the
network's name to a process in the background, and the default address is used then.

- The app tells the service of an edit with `BackgroundSync.servers`. The service
  reads the addresses, certificates and networks off disk again, one edit at a time,
  and moves its socket without a restart.
- A button's isolate waits for the first choice before its request, and disposes of the
  selector when the action ends.

## Which HMS faults count (`hms_catalog.dart`)

- **Description lookup** (`HmsCatalog.describe`): the lossless full code first,
  then the short form for a `print_error` fault from a server too old to send
  `full_code`, then the English sentence a 1.2.5.4+ server attaches, last because
  this table is the localized one. **Never the short form of an `hms[]` code**
  (`hms_errors.py::lookup_fault`): no real one has an error group at or above
  0x4000, where every `print_error` key sits, so the collapse only ever found a
  neighbouring fault's sentence (#2728). A missing or corrupt asset is an empty
  table, which reads every code as unknown and hides the panel rather than filling
  it with raw hex.
- **`hmsIsDisplayable`**: only a fault the client can name: parity with
  bambuddy's `filterKnownHMSErrors`, with one departure. bambuddy keeps an
  uncataloged fault when the firmware offers actions for it; a card headed by a
  bare hex code asks the user to gamble, so it is dropped here. **No "recognized
  severity" escape hatch**, deliberately: before #2728 `severity` was not the HMS
  level. bambuddy derived it as `(attr >> 8) & 0xF`, BambuStudio's `part_id`,
  while the level lives in `code >> 16`. Against the bundled catalog the two agree
  on 39% of codes, and 835 arrive as level 1 ("Fatal") while being nothing of the
  sort, which is where the invented "Fatal · mainboard" label on a healthy X2D
  came from.
- **`displayableHmsErrors`**: **a disconnected printer has none**, whatever its
  `hms_errors` still say. `PrinterStatus.mergedWith` carries the codes through an
  outage on purpose, so the notification path can pause its clear-grace clock on
  them, and this is the one place that answers "last-known, not live".
  `describe` is *required*, not defaulted to `HmsCatalog.instance`: the
  home-screen widget and the notification isolate hold their own catalogue or
  none, and a hidden fallback would hand them the UI isolate's.
  `firstDisplayableHmsError` exists so the walk stops at the first hit: the
  dashboard filter asks it of every printer on every rebuild, the home widget on
  every publish.
- **`hmsIsNotifiable`** is `hmsIsDisplayable` plus bambuddy's level rule
  (`main.py::_hms_fault_counts`). One physical fault makes the firmware emit
  several codes at once, most undocumented, and a described code the card lists
  can still be too quiet to wake anybody for. It reads `HmsError.level`, never
  `severity`: the old `severity >= 2` floor dropped exactly the faults that stop a
  print. A numeric code with no level is Bambu's "invalid" 0; a fault without
  `attr` (the legacy `{code, message}` shape) is left to the text checks. An
  `hms[]` notification without actions ("top cover open", "chamber hot, fan up")
  can stand through a whole print and does not notify; a `print_error` prompt at
  the same level still does, as on the server.
- **Labels**: `hmsLabel` is the server message, else what the catalog resolved,
  else null, never anything composed from `severity`/`module`; the card shows the
  code separately. `hmsHumanText` falls back to the bare code, which only callers
  that bypass `hmsIsDisplayable` can reach.
- **`hmsWikiUrl`**: per-code wiki pages exist for the `hms[]` channel only (its
  16-hex code maps to `hmscode/0500_0500_0001_0007`). A `print_error` fault has no
  page of its own (every URL shape 404s) and its 8-hex `full_code` cannot be
  padded into one: `HmsError.ecode` would compose 16 hex out of a 32-bit value
  that means something else, which is how a link lands on a page about a
  different fault. Those get bambuddy's own answer, the HMS index.

## The alarm (`PrintAlarm.kt`)

When the alarm rings is in [20-notification-rules.md](20-notification-rules.md#the-alarm-61).
This is how: `PrintMonitor` calls `AlarmRinger` (`lib/core/notifications/alarm_ringer.dart`),
a channel to `PrintAlarm.kt`, served on the foreground service's engine (from
`OngoingNotificationHost`) and on `MainActivity`'s (permission and test button).

- **Its own activity, not `flutter_local_notifications`.** The plugin aims a
  full-screen intent only at the launcher activity, and `MainActivity` shown over the
  keyguard would hand the whole app, stopping a print included, to anyone holding the
  locked phone. `AlarmActivity` is a `FlutterActivity` on a Dart entry point of its
  own, `alarmMain` (in `lib/main.dart` for the same AOT reason as `wearRelayMain`),
  which builds only `AlarmScreen` (`lib/features/alarm/alarm_screen.dart`): the app's
  look — dark, the user's accent, the logo — every alarm still ringing with its
  printer's name, and one Stop, nothing that leads into the app. `PrintAlarm` keeps
  that list (`ringing`), and a Stop on one notification drops its alarm from the
  screen, which closes with the last. The printer's name is also the notification's
  sub-text. It runs in its own task (`taskAffinity`, `singleInstance`, out of
  recents) and talks to the native side over `…/alarm_screen` (`content`, `stop`, and
  `show` pushed when another alarm reaches the screen already up).
- **On an awake, unlocked phone Android does not launch the full-screen intent**; it
  shows the alarm as a heads-up, whose Stop is the notification's own. A second alarm
  arriving while the screen is up but the phone is not locked comes as a heads-up over
  it for the same reason.
- **The sound is `PrintAlarm`'s own player**, not the notification's: a looping
  `MediaPlayer` on the default alarm tone at `USAGE_ALARM` (plays on a silenced phone
  at alarm volume), one player shared by every alarm ringing, released with the last. The
  notification sits on `print_alarm_player`, which vibrates (`FLAG_INSISTENT` loops it;
  the app has no `VIBRATE` permission of its own) and makes no sound. Why not the
  notification's sound: the system plays one notification sound at a time, and the
  next noisy notification of **any** app took over the loop for good — measured on the
  AVD (`anotherAppsNotificationDoesNotCutTheLoop`), and the reason 0.17.2-dev.4 went
  quiet after a print. It rings with or without the full-screen permission; opening
  the shade no longer silences it, only a stop does.
- **The fallback is the old way, kept as a channel.** The player first asks for the
  audio focus. Android refuses it to an app with no visible activity and no foreground
  service (`Audio focus request blocked by hardening` in logcat, already on the API 35
  AVD; see [10-foreground-service.md](10-foreground-service.md#trap-ahead-background-audio-android-17)),
  and a tone that will not prepare fails the same way. Then the notification goes on
  `print_alarm` (renamed "Print alarm (system sound)"), whose `USAGE_ALARM` sound the
  system plays with `FLAG_INSISTENT`, so the alarm is never silent — only cuttable as
  before. While one alarm rings on the fallback, the next ones join it: two tones at
  once otherwise. A player that errors mid-ring is replaced, or every alarm moves to
  the fallback. Sound and usage are frozen once a channel exists, hence two ids. The
  user silences the alarm by switching `print_alarm_player` off in the system
  settings, which the player respects.
- **The event's own notification goes out silent while the alarm rings**
  (`showAlert(silent: true)`, from `PrintMonitor._ringAlarm`'s result): a second tone
  over the alarm, and on the fallback it would mute or cut the alarm's sound (Android
  mutes an app's second noisy post within a second, `Muting recently noisy` in logcat).
  When the alarm does not ring (off, excluded, outside the hours), the notification
  rings as usual.
- **Four ways it stops**, each reported to the bug-report log as `alarm_stop`
  ([20-logging-guide.md](20-logging-guide.md)): Stop on the screen, which stops every printer's alarm,
  since the screen lists them all; Stop on the notification, which stops its own
  (`AlarmStopReceiver`, also the delete intent where Android lets an ongoing
  notification be swiped away); and the timeout. The timeout is `setTimeoutAfter`
  plus a main-looper timer, whichever comes first (a no-op below API 26 for the first).
  Removing the notification fires its delete intent, usually ahead of the timer, so
  `AlarmStopReceiver` reports a stop at or past the deadline as `timeout`, not as the
  user's. The timer stalls while
  the CPU sleeps, so each alarm keeps its deadline and the screen stops every one past
  it on its next `onResume` (`stopExpired`, the fourth). A new ring under the same id restarts the
  timeout.
- **The full-screen permission** (`USE_FULL_SCREEN_INTENT`) is not granted by default
  on Android 14+ to an app that is not a clock or a phone. The settings show a note
  with a button to `ACTION_MANAGE_APP_USE_FULL_SCREEN_INTENT` while it is missing,
  asked again on every resume. Without it Android shows the alarm as a heads-up
  notification, still ringing. Play needs a declaration ([10-play-compliance.md](10-play-compliance.md)).
- **The settings** are a screen of their own (`AlarmSettingsScreen`, `/settings/alarm`,
  an entry under app settings), not part of the notification screen: the alarm has its
  own switches and does not follow the notification ones. Excluded locations are the
  distinct `location` values of the printers listed; a printer in an excluded location
  reads as excluded and cannot be switched back on its own.
- **Test alarm** in the settings rings for one minute through the same path, so the
  user hears the volume and sees whether the screen comes up. It can only be tested
  with the app open; the real thing comes from the service.
- **Phone only.** The watch manifest strips the permission, the activity and the
  receiver; `tool/check_wear_apk.py` asserts it.
- **Device test:** `PrintAlarmTest` (`android/app/src/androidTestMobile/kotlin/…`, phone flavor only, run by
  `just test-device`): the player on the soundless channel and the fallback on the
  sounding one (`refuseFocusForTest`), a second alarm joining an alarm already on the
  fallback rather than starting the player, the player
  playing as `USAGE_ALARM` with the ringer on silent and through another app's
  notification (read from `dumpsys audio`), the player released with the last stop and
  past every deadline (`clockOffsetForTest`), the notification's flags, the screen over
  a swipe lock screen, each stop path and the one-minute timeout. The player's tests
  bring `MainActivity` up first: the test process has no foreground service, so its
  focus would be refused. A player that errors mid-ring is not covered.
- **Doze, measured on the API 35 emulator** with `tool/fake_bambuddy.dart` (`print`,
  screen off, then `finish`): screen off only, 60 s and 10 min into a forced deep idle
  (`dumpsys battery unplug`, `deviceidle force-idle`) all posted the alarm within one
  `dumpsys` poll (under 0.5 s) and had the screen up at 0.6 s. The service's process
  keeps its network in Doze, so the socket delivers at once. Not covered: a real
  device's OEM battery manager, and hours rather than minutes of idle.

## Testing an alert without printing

- `dart run tool/fake_bambuddy.dart` is a fake REST+WebSocket server with no
  dependencies; its header explains the commands (`finish`, `fail`, `photo`, `go`).
  A phone on the LAN uses `http://<ip>:8099`, or `adb reverse tcp:8099 tcp:8099`.
  **The app must be in the background**, otherwise there is no service and no alert.
- To check only how a watch renders a big picture:
  `adb shell cmd notification post -S bigpicture --picture data:base64,<…>`. Two
  misleading traps: after `adb root` the call fails with `NameNotFoundException: root`
  (use `adb unroot`), and `file:///data/local/tmp/…` fails under SELinux and is
  reported as "not a bitmap". Wear OS 5 renders the picture only once expanded.
  Two more: `adb shell` joins its arguments and splits them again on the watch, so
  a title with a space must go inside one quoted string
  (`adb shell "cmd notification post -t 'A b' -S bigpicture --picture … tag 'text'"`),
  and `--picture` has to follow `-S bigpicture` directly, with `-t` before `-S`.
- **The huge gaps around the photo are Samsung's.** On a Galaxy Watch (SM-R910,
  Wear OS 6, One UI Watch) the detail screen puts about 200 px between the text, the
  photo and the buttons; stock Wear OS 6 on a paired emulator renders the same
  notification as one compact card (title, photo, text, one button). The
  notification is identical on both, so there is nothing to fix on our side short
  of dropping the big picture, which was decided against: the photo stays.
- **A mobile-flavor build installed on the watch itself shows nothing.** Wear
  services hide every notification of such an app ("hidden because of 14", the
  foreground service's included) while a `cmd notification post` from `shell` is
  shown. Only an alert mirrored from a phone is testable on a real watch.

## The system 12/24 h setting

The `flutter/settings` channel is sent **only** by an engine that has a view, and
only when the view attaches. Two separate bugs follow from that:

1. **The foreground-service isolate never receives it.** `ForegroundTask` creates a
   bare `FlutterEngine(context)`, so `PlatformDispatcher.alwaysUse24HourFormat` is
   always `false` there — a phone set to 24 h got `ETA 8:29 PM`. The locale does
   arrive (the engine sends it from `Configuration`); the clock does not.
2. **The UI receives it once and never refreshes.** Switching the clock in Android
   settings and returning to the app does not change `MediaQuery` until the process
   dies.

The fix is a native channel (`…/clock` → `DateFormat.is24HourFormat` in
`MainActivity`) asked by `SystemClockSync` (in `MaterialApp.builder`) at start and
**on every resume**. The answer overrides `MediaQuery` for the whole tree and lands
in `DateTimeFormats.rememberSystemClock` and in the `clock_24h` preference, which the
service reads (`onStart`, plus a `BackgroundSync.clock` ping that
`publishSystemClock` sends after writing the preference, when the service is
running). No answer
means the locale convention (the `jm` pattern), never a hard-coded 12 h. **Every
other `MediaQuery` system setting (font scale, brightness) has both problems.**

A 12 h clock makes the ETA about 20 px wider, so `PrintMetaRow` measures its text and
drops to a two-column grid (or one column) rather than let a `Wrap` break it anywhere. **Measurement trap:** a `TextPainter` with the widget's own style is not
enough — `Text` merges the style with `DefaultTextStyle` (the theme's `bodyMedium`
has `letterSpacing: 0.25`, about 8 px over the whole row), and an `Icon` scales with
the font only when `IconTheme.applyTextScaling` is set. Measure with the `.merge()`d
style, add slack, and put the element in a `Flexible` proportional to the
measurement, so an error ends in an ellipsis rather than overflow stripes.
