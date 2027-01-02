# Usage statistics

Opt-in, anonymous counts of **which parts of the app are used**, sent to a
self-hosted [Aptabase](https://github.com/aptabase/aptabase). The mechanism lives
in `app_usage` and its consent side in `app_usage_ui` (both shared with
lubelogger-mobile); this file is what only this app decides. Nothing is sent until the user agrees, and a build without a server
cannot send at all.

## What leaves the phone

One event per name per local day, sent **after** the day is over, sorted, with
the day as the only property. No counts, no time of day, no order: a ledger of
"used it today", not a trace of a session.

| name | meant | example |
|---|---|---|
| `screen:<route pattern>` | the screen was opened | `screen:/controller/:id` |
| `action:<METHOD>:<reduced path>` | the server accepted a write | `action:POST:/api/v1/queue/:id/start` |
| `tap:<control id>` | a named control was pressed | `tap:queue.add` |
| `server:<version>` | the version of the server it talked to, numbers only | `server:1.3.3` |
| `server:<family>:<version>` | the same for a server that is not Bambuddy; the family is the app's own id | `server:printbuddy:0.2.5.7` |

What the SDK adds to every event, read from its source (aptabase_flutter 0.5.0):
OS name and version, locale, app version and build, whether it is a debug build,
and the SDK version. **No device model, no identifier.** The server derives a
"user" from the IP and user agent with a salt that rotates daily; two phones behind
one NAT count as one.

Ids carry no user data by construction, three ways:

- a route is reported by its **pattern**, never the location;
- a path keeps only segments shaped like a word (`[a-z_-]`, or `v1`) and turns
  every other one into `:id`, so a serial, a UUID or a file name cannot get in;
- a tap is the control's `logTag` identifier after `bambuddyIdFields` has taken the
  filament off it, and the ledger's alphabet refuses an `@` should that step ever
  be skipped.

## Wiring

| where | what |
|---|---|
| `main.dart` | `UsageStats.open(PrefsUsageStorage(…))` reads the stored consent before the first frame and is the `usageReporterProvider` override |
| `router.dart` | `UsageRouteTracker` beside the diagnostic `NavigationProbe` |
| `createBareDio()` | `UsageActionTracker`, only where `UsageStats.reporter` is set |
| `usage_wiring.dart` | `usageBindingsOverride`: what counts as a demo, which server is counted, this app's lines of text and the example day. In `main` **and in `TourSandbox`**, whose container has no parent: without it App settings would throw during the tour |
| `app_usage_ui` | `usageControllerProvider`: consent, the tap probe and the server version while consent is granted, the flush at launch and on resume |
| `app.dart` | reads the controller once, like `backgroundHandoverProvider` |

Traps:

- **A path is reported below the base URL, and file names are values.** A user may
  serve the server under a prefix (`https://host/my-printers`); it has the shape of a
  route word and would travel in every `action:` id, so the tracker cuts the base URL's
  path first. `usageValueWords` names the route words after which the next segment is a
  value however it looks (`attachments`: a file name with no dot and no capital is
  shaped like a route word). A new route that carries a name in its path goes on that
  list.
- **The ledger checks the shape of each kind**, not only the alphabet: `server:` must be
  dotted numbers, `action:` must be `METHOD:/…`, `screen:` starts with `/`, `tap:` is not
  empty. A hostname fits the flat alphabet and would otherwise have passed.
- **One flush at a time, and consent is checked after every send.** A launch and a resume
  can both ask; withdrawing during a flush stops the rest, waits for the send under way,
  and only then empties the SDK's queue. What the screen shows is what the reporter holds
  after the answer, not what the last tap asked for.
- **A build with no server reads nothing.** `UsageStats.open` returns an inert reporter
  when the build defines neither key, so a "granted" stored by another build is neither
  loaded nor recorded into.
- **The SDK stamps the send time, and a session id.** The policy says so: the time is the
  moment a finished day is handed over, not the time of use, and days sent together after
  an offline spell share a session and a label.
- **The server version is read only after consent**, and only its numbers are sent
  (`usage_server.dart`): never the string the server reported, which may be anything a
  self-built server says. A server that is not a Bambuddy adds its **family**, one of
  the app's registry ids (`printbuddy`, `other`), so a Printbuddy `0.2.5.7` is not counted
  as a Bambuddy that never existed; the ledger (`app_usage` v0.16.3) accepts one lowercase
  token of 3 to 16 letters there and nothing else, so a hostname cannot pass for one. A resume re-notes it, because the version provider speaks only
  when the version changes and a wall-mode phone can stay open across midnight; one
  that never resumes sends no `server:` for the days after the first. It is there because
  Play Console knows the app's versions but not the server's, and the server is the side
  whose older shapes the app still has to read.

- **A second isolate counts nothing.** The print monitor and a notification button
  never run `main`, so `UsageStats.reporter` is null there and `createBareDio()`
  adds no tracker. A write made from a notification is the one action not seen.
- **The tap probe holds the semantics tree open while attached.** Measured on an
  emulator in profile mode (`integration_test/semantics_cost_test.dart`): about
  +0.06 ms build per frame while scrolling, and CPU time, memory (PSS) and frame
  counts within noise. A phone with a weak CPU was not measured.
- **A demo is not counted** (`isPaused`): its screens and writes are the app's own
  fake. The guided tour builds its own router and is not watched either.
- **Withdrawing consent** empties the ledger and the SDK's queue, and detaches the
  probe. A stored "granted" is ignored by a build with no server.
- **The server rejects events older than a day**, and the SDK stamps an event when
  it is queued, so a flush of yesterday arrives as today's. The dashboard's per-day
  chart is therefore one day late, and "average duration" and "sessions" mean
  nothing here (every event of a day is sent at once).
- **The dashboard shows debug builds by default**; switch to *release*.
  `isDebug` keeps development builds out of the real numbers.

## Build

`--dart-define=USAGE_APP_KEY=A-SH-…` and `--dart-define=USAGE_HOST=https://…`. The
`_build` recipe of the justfile passes both (`usage_app_key`, `usage_host`) to every
release build: they are public, every install carries them, so they are not a secret. The
server itself (Aptabase on an Oracle VM behind a Cloudflare Tunnel) is described in the
infra repository `doyouhost.dev`. Both
absent, `UsageConfig.isConfigured` is false: the controller does nothing and the
settings switch must not be shown.

## What the user sees

Decided from a mock-up (variant A with C and D):

- **The question** (`askForUsageStats` in `app_usage_ui`): one dialog, once, after the first-run
  prompts (the tour, then the notification permission) on the dashboard's first
  frame. Neither the barrier nor the back button answers it — a dismissal that
  counted as "no" would record a refusal nobody gave, one that counted as "later"
  would ask on every launch — and "No, thanks" is as near as "I agree". It is a
  `Dialog` with the button pair in its body, not an `AlertDialog`: that one wraps
  its content in an `IntrinsicWidth`, which `ButtonPair`'s measuring cannot answer.
- **Not asked** where an answer would be wrong or in the way: a build with no
  server, a consent already given or refused, a demo (waits for the first real
  server) and a rejected sign-in (its warning explains why nothing loads; the
  dashboard holds that one back itself).
- **Settings** (`app_settings_screen.dart`): a section with the switch (off is
  "refused", so the question is not asked again) and a row opening the details,
  both only in a build that can send.
- **What is sent** (`UsageDetailsScreen` in `app_usage_ui`): what is sent, what is not, and an
  example day *last*, so the list of what is not sent stays on the first screen at
  200 % text. The example is built from the trackers' own id builders. The screen
  says nothing about the IP: that is a decision about this screen, not about the
  policy, which still has to say it (below).

## Play Data safety

Console → App content → Data safety. Change it **before** the release that carries the
feature, since the form has to match what the release does. Checked against
[Google's Data safety guidance](https://support.google.com/googleplay/android-developer/answer/10787469).

| Data type | Collected | Shared | Optional | Purpose | Why |
|---|---|---|---|---|---|
| App activity → **App interactions** | yes | no | yes ("users can choose whether this data is collected") | Analytics | screens opened, controls pressed, writes accepted; Google's definition is "how a user interacts with the app", with "sections they tap on" as an example |
| Location → **Approximate location** | yes | no | yes | Analytics | the server infers the country, and a region or city where it can, from the IP address; Google: "approximate location that is inferred, such as via IP address … must be disclosed" |

- **Shared is no.** The statistics server is the developer's own, so sending to it is
  collection; sharing is a transfer to a third party.
- **Optional is truthful** because every user is asked first and can turn it off; the
  form says not to call collection optional if it is required for any user.
- **Not declared, decided by the developer on 2026-12-10:** *Device or other IDs*. The
  app has no identifier that stays on the device, and the server's daily "user" label is
  made from the connection and thrown away with its salt after two days. The one thing
  that could be read as an identifier is the random session id the statistics library
  sends (it changes after an hour without use). Google says pseudonymous data must be
  disclosed, so if its review flags this, declare *Device or other IDs* too (collected,
  not shared, optional, analytics).
- **No type exists for** the Android version, the app version and the language that the
  statistics library adds; Google's page does not name them. The bug report already sends
  the same three.
- **Unchanged:** the *Email addresses* row (Bambu cloud sign-in) and the news answers. If the
  form already declares *App interactions* for bug-report logs (they name pressed
  controls), keep that row and add Analytics as a second purpose instead of a new row.
- **Security section.** "Encrypted in transit" stays as it is: Google lets it be claimed
  only when it applies to all user data, and the app can still talk plain HTTP to a
  user's own server. The statistics host must be HTTPS all the same.
- **Deletion request.** The statistics carry no identifier that a request could point
  at, so the honest answer is no mechanism. Google also accepts automatic deletion or
  anonymisation within 90 days; whether the two-day salt counts as that is a decision for
  the maintainer, not something this app claims.

Also to change by hand before the release, not in the repository's text: the store
listing says "no analytics" in every language it ships (`docs/90-play-store-listing.md`);
a suggested English line is *"There is no advertising and no cloud service. Anonymous
usage statistics are off until you agree."* A listing-text commit to Play submits for
review, so it is the maintainer's click.

## What is not done

- **The policy is done** (`90-privacy-policy.md` and its published copy `site/privacy.html`,
  with the landing page and the README line); what it says about the region or city is
  the developer's to confirm. Retention (up to five years) is Aptabase's hardcoded
  default (`EventRow.cs`, no setting), kept on purpose.
- **The Console's Data safety form and the store listing**, by hand: the table above.
- **The shared release.** `app_usage` and `app_diagnostics` (`InteractionProbe.onTap`)
  ship in the same `app-shared` tag, and every shared ref moves to it together
  ([10-dependency-upgrades.md](10-dependency-upgrades.md)). How to verify against an
  unreleased tag is in that doc.
- **Sheets and dialogs** have no route pattern and are seen only as the taps inside
  them.
- **The rendered accessibility suite** (`test/a11y/`) does not cover the question or
  the details screen yet.
