# Bambuddy mobile — Privacy Policy

_Last updated: 1 January 2027_

Bambuddy mobile is an unofficial, open-source Android companion app for a **self-hosted
bambuddy server** that manages Bambu Lab 3D printers. It is **not affiliated with,
endorsed by, or connected to Bambu Lab.**

This policy explains what data the app handles. In short: the app has **no advertising and no
account you create with the developer**, and everything it does while you use it stays
between your device and the bambuddy server address **you** configure, with three
exceptions.

The first is **DoYouHost news**: announcements about the app itself, published by the
developer. The app asks a server of the developer's (`news.doyouhost.dev`) for a small
signed file when you open it (and about once an hour while the background monitor for print alerts is running), the text and pictures of a post only when you open that
post (the small picture on a card in the list is fetched when the list shows it),
and a video only when you tap it. It sends no identifier, no account and nothing
from your phone or your printers. It is **on by default and you can switch it off** in
App settings or from the menu of the announcements screen; when it is off, the app never
contacts that server. See [Who the app talks to](#who-the-app-talks-to).

The second is **anonymous usage statistics**, which are **off until you agree**. The app
asks once, and you can change the answer at any time in App settings → Usage statistics.
Once you have agreed, it sends the developer's own statistics server, once a day, a list
of which screens, buttons and changes you used — with no count, no time, no names of your
printers or files, and no identifier that stays on your device. See
[Anonymous usage statistics](#anonymous-usage-statistics).

The third, and only you can trigger it: if you decide to report something
from inside the app — a bug, a change or a feature you would like — what you write is
published as a **public issue on GitHub**, together with a diagnostic log you have read
through first when the report is a bug. Nothing is sent unless you choose that, and the
whole path is described under [Sending a report](#sending-a-report).

## Who the app talks to

- **Your bambuddy server** — the self-hosted address you enter during setup, and, if you add
  one, a local address of the same server that is used only on the home Wi-Fi networks you
  list. You can add several servers: the app shows one at a time and, while print alerts are on
  for the others, also keeps a connection to those. While you use the app, your own servers are
  the only ones it talks to, apart from the update check, the
  DoYouHost news and, if you have agreed to them, the usage statistics below. There is no
  cloud backend and no advertising SDK, and the only statistics are the ones you opt in to. If a login gateway stands
  in front of your server and you sign in through the app, or if you sign in through your
  server's own identity provider, the sign-in window also loads the pages of that gateway and
  provider; those are handled under their own terms, and the app does not read what you type
  there.
- **DoYouHost news (`news.doyouhost.dev`)** — a storage bucket and cache on Cloudflare
  operated by the developer, from which the app reads announcements about itself. The app
  makes ordinary HTTPS requests for files, naming itself only as `bambuddy-mobile` (no
  version, no device, no identifier), when you open or return to the app, when you pull
  the announcements list down, and about once an hour while the background monitor for print alerts is running. The server necessarily sees your **IP address**, the time
  and which file was asked for, as any server does; Cloudflare processes that connection
  metadata in delivering and protecting the request. The developer keeps no list of who
  reads what, and there are no accounts. What comes back is checked against the
  developer's signing keys before it is shown, is displayed as a page that cannot run a
  script or load anything from the network, and a link in it opens in your browser only
  for `github.com`, `bambuddy.cool`, `play.google.com` and `doyouhost.dev`. Switch it off
  in App settings → Announcements, or from the menu of the announcements screen, and the
  app does not contact this server at all. The watch app never contacts it.
- **Usage statistics server** — contacted **only if you have agreed** to usage statistics,
  and then at most about once a day (and when the app goes to the background with something
  waiting). It is an instance of the open-source analytics software
  [Aptabase](https://github.com/aptabase/aptabase) run by the developer on a virtual
  server of Oracle Cloud Infrastructure in Frankfurt (EU). The connection passes through
  Cloudflare, which relays it and, like any such service, sees the IP address of the
  connection. What the server receives is not passed on to anyone else. What is sent, and what the server does with it,
  is described under [Anonymous usage statistics](#anonymous-usage-statistics). The watch
  app never contacts it.
- **Google Play, for app updates** — a phone app installed from Google Play asks the Play Store on your device whether a newer version of the app exists, when it opens and when you return to it, using Google's Play In-App Updates library. If you tap Update, Google Play downloads and installs it. For this Google processes device metadata, the app version and the list of installed app modules, under the Google Play Terms of Service. The developer receives none of it. A build installed from GitHub never asks, and neither does the watch app.
- **The report relay and GitHub** — contacted **only** when you open the report screen
  and choose to publish a report. The relay (`app-relay.morganmlg.com`) is a small
  Cloudflare Worker operated by the developer; it exists so that you can file a report
  without having a GitHub account. If you never send a report, the app never contacts
  either of them.

## Data stored on your device

- **Server address and login credentials** (API key or username/password/token for
  your bambuddy server). Credentials are stored in the Android **Keystore-backed
  encrypted storage** on your device and are never sent anywhere except to your own
  server, over the connection you configure. If you add several servers, each has its own
  credentials, and they are sent only to that server.
- **Certificates you import** for your server. A CA certificate is public and is kept in
  local app storage. A client certificate, with its private key and password, is kept in
  the same Keystore-backed encrypted storage as your credentials and is shown only to a
  server that asks for one when the app connects.
- **A login gateway credential**, if your server sits behind a login gateway (such as
  Cloudflare Access, Authentik, Authelia, Tinyauth, oauth2-proxy or Pangolin): either fixed
  credentials you enter (a user name and password, a token, or a header name and value) or the
  sign-in cookies the gateway set when you signed in through the app. It is kept in the same
  Keystore-backed encrypted storage and is sent only to your own server's host, over HTTPS.
  Signing out of bambuddy removes the sign-in cookies. Fixed credentials stay, because they
  belong to the gateway: remove them in the app's settings.
- **Cookies of the sign-in window**, set by the gateway and the identity provider you signed
  in with, so that signing in again needs no typing. They stay in the app's private storage,
  are left out of Android's backup and of the transfer to a new phone, and
  are cleared when you sign out, when you remove the gateway sign-in or replace it with fixed
  credentials, and before you sign in at a different server.
- **App settings and notification preferences**, stored in local app storage.
- **The names of the home Wi-Fi networks you add**, in local app storage, left out of
  Android's backup and device transfer. See
  [Location and home Wi-Fi networks](#location-and-home-wi-fi-networks-optional).
- **Your answer about usage statistics**, and, once you have agreed, the days whose lists
  have not been sent yet (described below). The statistics library keeps a list it is about
  to send in the same local storage until the server has it.
- **DoYouHost news**, in local app storage: the last announcements file the app accepted,
  the list of posts you have opened, and the videos you played, which sit in the app's
  cache until the system or you clear it.
- **A random installation identifier** — a UUID the app makes up for itself the first
  time you open the report form. It is not a device identifier and is not derived from
  one; its only job is to pace bug reports, so that whoever keeps sending them waits
  longer each time. Reinstalling the app replaces it.
- **A diagnostic log**, while a recording is running or waiting for you to decide what
  to do with it.

This data is removed when you uninstall the app or clear its storage.

## Location and home Wi-Fi networks (optional)

Bambuddy mobile collects location data to enable print alerts, home-screen widgets and your
watch to use your server's home address even when the app is closed or not in use.

This applies only if you add a home network. Android reveals the name of the Wi-Fi network
you are connected to only to an app with precise location permission, and in the background
only with "Allow all the time". The app uses the permission for that name and nothing else:
it never asks Android for your position and never reads coordinates. It compares the name
with the list you made, to decide which address of your server to use.

The names of your home networks are stored on your phone, are left out of Android's backup
and device transfer, are not sent to your server, your watch, the developer or anyone else,
and never appear in diagnostic logs, reports or usage statistics.

You can refuse either permission, or remove it later in Android settings. Without precise
location the app uses only your server's default address; without "Allow all the time" the
home address is used only while the app is open. Removing a network in the app deletes its
name.

## Signing in to Bambu Lab cloud (optional)

Downloading models from MakerWorld requires a Bambu Lab account, so the app offers a
sign-in screen under **Settings → Cloud account**. It is the only place in the app that
handles an **e-mail address**, and nothing happens there unless you use it.

When you do sign in, the app sends your **Bambu Lab e-mail address and password** — and,
if your account uses two-factor authentication, the **verification code** — to **your own
bambuddy server**. Your server signs in to Bambu Lab on your behalf, keeps the resulting
session token, and reports the signed-in e-mail address back so the app can show you which
account is in use. The app itself does not store your e-mail address or your password on
the device, and it never contacts Bambu Lab directly.

Two things worth being explicit about:

- Your bambuddy server is a server **you** run, but this is still data leaving your phone,
  and the server holds a Bambu Lab session on your behalf until you sign out.
- These credentials travel over the connection **you** configured. If your server address
  is plain `http://`, they are not encrypted in transit — the same as every other request
  the app makes. Use `https://` whenever the server is reachable beyond your own network.

Signing out from the same screen tells your server to discard the token.

## Anonymous usage statistics

These are **off until you agree**. The app asks once, in a dialog that cannot be closed
without an answer, and declining closes the question for good. You can change your mind in
App settings → Usage statistics. A demo is never counted, and nothing is recorded before
you agree.

### What is recorded and sent

When you have agreed, the app notes which of these happened on a calendar day, **at most
once each**:

- **A screen was opened**, named by its route pattern (for example `/queue`), never by an
  address that contains an identifier.
- **A control was pressed**, named by an internal name (for example `queue.add`), never by
  the label on screen and never with anything you typed.
- **A change was accepted by your server**, as the kind of request and its path with every
  identifier replaced (for example `POST /api/v1/queue/:id/start`). Reads, failed
  requests and signing in are not counted.
- **The version of your server**, as numbers only (for example `1.3.3`), and, when it is
  not Bambuddy itself, one word for the kind of server (`printbuddy`, or `other` for a fork
  the app does not know), so that the developer can tell which servers and versions are
  still in use. The word comes from a fixed list in the app, never from what your server
  says about itself. Nothing else your server says about itself is sent.

After the day is over the list is sent, sorted, **without how often, at what time it was
used or in what order**. With it go the properties the statistics software adds itself:
**the time it is sent** (a day is sent after it is over, usually when the app is next
opened, so this is not the time of use), a random **session id** that changes after an
hour without use, the Android version, the app version and build number, your language
setting (for example `en_US`), and whether the build is a debug build. **There is no device model, no advertising ID and
no identifier that stays on your device.**

Never in it: names of printers, files, filaments or projects; your server address;
passwords, keys or tokens; anything you type; the phone's model.

### What the server does with it

- The server sees the **IP address** of the connection, like any server (Cloudflare passes
  it on in a header, so the location can still be worked out). It uses it to work
  out a coarse location — the **country** and, where its location database has one, a
  region or a city — which is stored with the events. It also mixes the IP address and the
  app's user-agent string with a secret value that changes every day and keeps the result as
  a "user" label for that day; the secret is deleted after two days, so the labels of
  different days cannot be linked to each other or back to you. The one exception is days
  that were sent together after the phone had been offline: they share a session id and a
  label, so they can be seen to belong together. **The IP address itself is
  not written to the statistics database.**
- Events are kept for **up to five years**, the statistics software's default, so that
  trends over time can be seen. They are not shared with anyone else.

### Switching it off, and deleting

Switching it off in App settings stops the counting at once and discards everything not yet
sent. What has already been sent carries no identifier that could be matched to you, so the
developer cannot find, or delete, one phone's share of it; it exists only as part of the
totals.

## Diagnostic logs

The app **can** record a diagnostic log, but only when **you** start one yourself from the
report screen, and only for a bug report — the other two kinds record nothing at all.
Nothing is recorded before you press start, and a recording stops by itself after 30
minutes, or sooner if it reaches 20 MB.

Such a log describes what the app did: screens you opened, controls you pressed, requests
to your server and the status codes that came back, live-view connection events, what the
background service decided about notifications, where the app was installed from and what
Google Play answered about updates, and crashes. It never contains your API
key, your password, the name of any Wi-Fi network, or **any text you type into the app**. Your server address is reduced
to its shape — whether it is http or https, a name or an IP, and the port — file, model
and spool names are left out, and a control you press is recorded under an internal name
rather than the label shown on screen.

You review the whole log on screen, and then you choose one of two destinations:

- **Save to a file** — the log is written where you pick and stays on your phone. Nothing
  is uploaded, and whether you ever send that file to anyone is entirely your decision.
- **Report on GitHub** — the log is published, as described in the next section.

Once the log has been saved, published or discarded, the app deletes its own copy.

## Sending a report

This happens only when you write a description in the report form and press Report. It is
voluntary from beginning to end: if you do not send a report, nothing described in this
section takes place.

The report screen files three kinds, and they do not send the same thing. A **bug** is
settled by evidence, so it carries the log you have just reviewed. A **change** or a
**feature** request is an argument about what the app ought to do, which no recording
settles — so neither carries a log, and neither records anything in the first place.

### What leaves your phone

For every kind:

- **Your description**, exactly as you wrote it, in whatever language you used.
- **The installation identifier** described above.
- **Your IP address**, which the relay necessarily sees, as does any server you connect
  to.

For a **bug report** only, and in addition:

- **The diagnostic log** you have just reviewed, compressed.
- **A short session header**: the app version and build number, whether it is the phone
  or the watch build, your Android version, your device's language tag (for example
  `pl-PL`), the bambuddy version your server reports, the *shape* of your server address
  as described above, and which authentication mode you use.

For a **change or feature request**, the header is three fields instead: the app version
and build number, the bambuddy version your server reports, and your device's language
tag. The versions are there so that nobody asks you to wait for something already
released, and the language tag says which language your description is likely written in.
Nothing about your device, your server address or how you sign in is sent.

### Where it goes

The relay checks the report and opens a **public issue** on the app's public GitHub
repository that quotes your description and the session header. For a bug report it also
commits the log file to the repository's `bug-report-assets` branch and links it from the
issue. The app then shows you the address of that issue.

**A public issue is public and permanent by its nature.** Anyone can read it, search
engines index it, and other people can copy or quote it. Deleting an issue later cannot
undo a copy somebody has already taken. Please treat the description as something you are
publishing: do not put your name, e-mail address, home address, network details or
anything else you would not post publicly into it.

### What the relay stores

The relay's job is to keep this endpoint from being abused, and it holds as little as it
can to do that:

- Your installation identifier, your IP address and your description are turned into
  **keyed hashes (HMAC-SHA-256)** before anything is written down. The relay never stores
  or logs any of the three in the clear.
- Those hashes, with timestamps, sit in a small counter database used for the hourly and
  daily caps, the per-IP cap and duplicate detection. Report rows are deleted
  automatically within **25 hours**, and the rows that pace repeat reporting within
  **36 hours**.
- The relay keeps **no copy of your log or your description**. Both are forwarded to
  GitHub, and from then on they exist there and nowhere else.
- When a cap is hit, the developer receives an alert over Telegram. It carries counters
  only — never any part of any report.

### Services involved

- **Cloudflare** — hosts the relay and filters abusive traffic at the edge. It processes
  connection metadata, including your IP address, in the course of delivering and
  protecting the request.
- **GitHub** — hosts the public issue and the log file attached to it.
- **Telegram** — carries the maintainer alerts described above, which contain no report
  content.

## Permissions and why they are used

- **Internet / network state** — to reach the bambuddy server you configure, the DoYouHost
  news server, the usage statistics server if you have agreed to it, and the report relay
  if you choose to send a report.
- **Precise location, and location in the background** (phone only, optional) — used only to
  read the name of the connected Wi-Fi network, so that the home address of your server can
  be used. No coordinates are read and nothing is sent anywhere. Asked only when you add a
  home network.
- **Wi-Fi multicast** — used **only** when you search for a label printer in Settings →
  Label printer: the app asks the local network, by mDNS, which label print servers are
  there. Nothing leaves your network. If you choose one, the spool labels you print are
  sent to it (a PDF of the labels, over plain HTTP on your LAN) and to nobody else.
- **Camera** — used **only** when you scan a QR code (a spool, or the API key shown by
  your server during setup) or take a photo for a file in your library. Scanned frames
  are processed on-device and are neither stored nor transmitted; the scanned code goes
  only to your bambuddy server, and a photo you take is uploaded only to your bambuddy
  server.
- **Notifications + foreground service (connected device)** — to keep a live connection
  to your server while a print is running, and to each other server you added with alerts
  on, and show print status and alerts. No data leaves your device beyond the
  connection to your servers and, while DoYouHost
  news is on, its hourly check.
- **Wake lock** — requested by the notification and background-work libraries the app
  uses. The app itself does not keep the device awake during a print.

## Wear OS companion

If you use Bambuddy mobile on a paired Wear OS watch, your server configuration, with your
sign-in details, certificates and any login gateway credential, can be sent from the phone to
the watch over Google's encrypted **Wear Data Layer** between your own paired devices. This transfer happens directly between your phone and your watch;
the developer has no access to it.

## Children

Bambuddy mobile is a utility app for 3D-printer owners and is not directed at children.

## Data deletion

- **On your device** — uninstall the app or clear its storage in Android settings. That
  also removes the installation identifier and any log still waiting on the phone.
- **A report you published** — send a deletion request to **info.doyouhost@gmail.com** with
  the address of the issue. The issue, and its log file where it has one, are deleted from
  the repository, and no account or proof of identity is needed — the issue address is
  enough. Because the repository is public, copies that other people, forks, mirrors or
  search engines have already taken are outside the developer's control.
- **A Bambu Lab cloud session** — sign out in Settings → Cloud account, and your server
  discards the token it was holding. The Bambu Lab account itself is governed by Bambu Lab.
- **Usage statistics** — switch them off in App settings and anything not yet sent is
  discarded. What was already sent carries no identifier, so it cannot be traced back to you
  or deleted separately.
- **Relay counters** — they expire on their own within about a day and hold nothing but
  keyed hashes, so there is nothing there to identify or delete.
- **Your bambuddy server** — the data it holds is governed by that server, which you
  control.

## Changes to this policy

Updates to this policy will be published at this page. Material changes will be noted
by the "Last updated" date above.

## Contact

Questions about this policy: **info.doyouhost@gmail.com**

Source code (AGPL-3.0): https://github.com/DoYouHost/bambuddy-mobile
