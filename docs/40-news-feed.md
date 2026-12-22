# DoYouHost news — the app's own announcements

Announcements about the app itself, read from `news.doyouhost.dev` next to the ones
the bambuddy server relays. **Read this before touching `lib/features/news/`,
`lib/core/news/`, `lib/core/demo/demo_news.dart` or the news paragraphs of the privacy
policy.** The shared code is `app_news_core` (the trust: signatures, targeting,
fetching) and `app_news_ui` (transport, state file, HTML cleaning, cards, screens) in
`DoYouHost/app-shared`; the publisher is `DoYouHost/news-publisher`. This page is what
is specific to this app.

## What the user sees

One inbox, [announcements_screen.dart](../lib/features/announcements/announcements_screen.dart):
the update card from Play always first, then the server's messages and the posts
together, newest first, expired ones under "Earlier". A post with a picture or a
video's still is card C (a 72 dp thumbnail beside the title), one without is card A;
the source line reads **DoYouHost news**. A post opens as its own screen
(`/announcements/news/:id`), a video on another (`…/video?path=`).

The channel is **on by default** and has one switch, `newsEnabledProvider`, set from
App settings → Announcements and from the inbox's overflow menu. Off means **no
request to the host at all**: the notifier returns `null` before a client is even built
(`news_providers_test.dart` counts the clients). The inbox then keeps one line,
"DoYouHost news is off", with a way back.

## How it is judged

- **Keys**: `lib/core/news/news_keys.dart` holds the main key and a spare, both public
  halves, each an Ed25519 and an ML-DSA-87 key that count only together. The spare is
  there from the first release on purpose: the app trusts only what it was built with,
  so a key introduced after a leak would reach nobody. `news_keys_test.dart` pins their
  ids to the ones `keygen` printed.
- **Targeting**: a post names an app version range and a window (`not_before`,
  `not_after`). `newsPostsProvider` applies them with the clock (`clock.now()`, never
  the real one) and returns **nothing until the app version is known**: otherwise a
  post for another version shows for a frame and is taken away. An unreadable version
  counts as 0.0.0.
- **Unread** is local: the ids of opened posts, kept in preferences and pruned to the
  ids the feed still has. A post that is history (past its window, or flagged) is never
  a dot. The drawer's count adds the news ([announcements_widgets.dart](../lib/features/announcements/announcements_widgets.dart)).
- **Refresh**: the stored feed is shown first and the host asked after it; again on
  every resume; the pull on the inbox forces it. Every host is asked and the highest
  `serial` wins, so a stale mirror cannot pin the app.
- **Links** go only to `newsLinkHosts`; the page has no script and loads nothing; every
  tap is judged by `classifyBodyTap`.

## What leaves the phone

An HTTPS GET for a file, `User-Agent: bambuddy-mobile`. No version, no device, no
identifier. The privacy policy and the Play Data safety row say exactly this; change
one and the other two in the same commit.

## Demo

[demo_news.dart](../lib/core/demo/demo_news.dart): four posts (video, picture, plain,
history), no network, no signature. Its files are matched against digests computed from
the bytes served, so the real fetch, verify and play path runs on them.

## Releasing

The app names `app_news_core` and `app_news_ui` at app-shared tag v0.15.0, the first one
that has them ([10-dependency-upgrades.md](10-dependency-upgrades.md)). Working against
unreleased changes of them needs the git-excluded `pubspec_overrides.yaml`, which turns
`pubspec.lock` into paths: never commit it in that state, restore it with
`git checkout pubspec.lock` and move the override aside before running what CI runs.

## Left out on purpose

The watch. The Wear flavor has no inbox, so there is nowhere to show a post, and the
privacy policy says the watch app never contacts the host.

## Background check

`PrintMonitorTaskHandler._setUpNews` starts `NewsBackgroundRefresh` (`lib/core/news/`):
one `refresh()` an hour, only while the print monitor runs, never in demo. It is not a
WorkManager job on purpose: nothing may run in the background just for a feed, and the
service is already there while a printer prints.

- The switch is re-read from disk (`reloaded()`) on every tick, since the user flips it
  in the UI isolate.
- A fresh `NewsClient` per tick (`openNewsClient`, shared with the UI's provider).
  `NewsClient.refresh` reads `news_state.json` again every time, so `checkedAt` makes
  the 15-minute floor hold across both isolates, and a check that is too soon still
  returns the feed the other isolate stored: the UI shows it by serial, not by
  outcome (`NewsFeedNotifier.refresh`). A client that kept the state it read at start
  would ask again at once and show nothing of it while offline.
- A failure is one `news_refresh_failed` line in the recording, with the exception type.

## Not done

- A notification for an important post. The channel is read on open, on resume, on a
  pull, and hourly in the background (Background check); nothing is ever raised for a post.
- Verified only on the host: the web view's navigation delegate and first load, the
  Android text zoom held at 100 % with the scale in the stylesheet, `video_player` on a
  real file. Those need a phone.
