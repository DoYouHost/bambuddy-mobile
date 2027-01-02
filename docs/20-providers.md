# Why `lib/providers.dart` is shaped the way it is

The providers that carry a decision, and the reasons behind it. The code keeps
one line per provider; the reasoning is here. Capability gates have their own
document: [20-server-gates.md](20-server-gates.md).

## Identity and permissions

`currentUserProvider` answers "who is signed in, and what may they do". `null`
means *nobody known*: no profile yet, a server with auth switched off, or a
`/auth/me` that did not answer. Login hands its own `user` over through
`ServerProfileNotifier.save`, which adopts it as the profile moves, so signing in costs
no extra request, and `build` consumes it once. A session restored at start-up
(profile loaded from settings, no login) is what the `GET /auth/me` is for. A
no-auth server answers 401 there (`auth.py::get_current_user_info`): there is no
identity behind an anonymous session and nothing it could be restricted from;
the demo backend does serve `/auth/me`, so it stays included.

Three gates read it, and they disagree on purpose:

| Provider | Unknown identity | API-key session |
|---|---|---|
| `permissionProvider(p)` | **`true`** | whatever `/auth/me` says |
| `identifiedPermissionProvider(p)` | `false` | **`false`** |
| `canUpdatePrintersProvider` | `true` | **`false`** |

- **`permissionProvider` answers `true` whenever the identity is unknown** (no
  profile, still loading, auth off server-side, a failed `/auth/me`, a response
  without `permissions`). The server is the only enforcer, so a permissive
  unknown leaves a screen reachable rather than hiding one the user is entitled
  to. An empty `permissions` list is *not* unknown: that is a user whose groups
  grant nothing, and they are refused. A screen that would rather not flash an
  entry and take it away watches `currentUserProvider` and handles `loading`
  itself. `isAdminProvider` follows the same rule.
- **`identifiedPermissionProvider` is the gate for anything administrative**: the
  opposite on an unknown identity (nothing administrative is offered when nobody
  can say who is signed in). An API-key session is refused outright,
  `CurrentUser.isAdmin` or not: the server denies a key every administrative
  permission (`_check_apikey_permissions`, `core/auth.py`), and what `/auth/me`
  says about a key never described that gate. Hence the decision on the auth mode
  rather than on the payload.
- **`canUpdatePrintersProvider`**: `printers:update` is outside the key scope
  allowlist ([10-server-contract-traps.md](10-server-contract-traps.md)), so an API-key
  session never may change a printer; decided on the auth mode like the one above. Unlike it, an unknown identity answers yes: the
  server is the enforcer, and a server without auth has nobody to refuse.

## Which server (`ServerProfile.id`)

A server is its `id`, never its address: the address may change, and two servers
number their printers alike. Nor is `baseUrl` where a request goes: that is the address
in use (below).

- **Where an id comes from.** `SettingsRepository.serverIdFor(url)`: the id the server
  at that address is known by, otherwise `serverTag(url)`, a digest, made unique when a
  server that has since moved already holds it. A server saved before ids existed gets
  `serverTag` of its address, which is what its notifications and widgets were tagged
  with. Every reader derives that until `settleServerIds` has written it down, because
  the service or a notification button may run before the app after an update.
- **Names.** `ServerKeys` builds the stored name of every per-server value, in the
  preferences and in the secure storage. The server from before ids keeps the bare
  names, so the update rewrites no secret; any other is `<key>@<id>`.
  `unscoped_server_id` says who owns the bare names (empty: nobody). It is written
  before the first profile with an id: the other way round, a process killed in
  between would look for the old server's secrets under `jwt@<id>`.
- **Exceptions.** The alarm's exclusions of that first server stay inside
  `notification_prefs`, another server's are in `alarm_exclusions@<id>`. What 1.0.0
  left after a sign-out does not say whose it was: the next server signed in to gets a
  copy (`_adoptLeftovers`).
- **Certificates and the gateway credential** are kept per address, a `TlsSlot`
  (`SettingsRepository.tlsNames`): the default address under the server's own names,
  the local one under `<key>@<id>@local`. Before there is a server they are a draft,
  which `TlsSlotsNotifier.takeOver` hands to the server signed in to. The draft uses
  the bare names while they are nobody's, because an earlier version left them there.
- **Secrets.** `credentialsStoreProvider` is a `CredentialsVault`, which reads nothing:
  a client takes `forServer(profile.id)` once, so the client of the server just left
  cannot pick up the next one's token. A sign-in stores its secrets under the new id
  *before* `ServerProfileNotifier.save` moves the profile.
- **Several saved, one selected.** `server_profile` is the selected one, which every
  isolate reads. The rest are in `other_servers`, written only once there is a second
  server. `loadServers` puts them together and an id counts once. A move writes the
  server left to the list *before* the profile is overwritten.
- **`serversProvider`** is that list. `ServerProfileNotifier` changes it: `save` (a
  sign-in adds or selects), `select`, `remove`, `rename`, `setAddresses`. They share one
  queue, and storage moves before the state does.
- **A switch.** What is out to the server left finishes there: its client keeps its own
  address, secrets and certificates (`presentAlso`), and a late answer is stored under
  its own id. `routerProvider` builds a router per server and shows an empty page until
  the old screens are gone: Riverpod keeps an `autoDispose` list whose new screen
  subscribes in the frame the old one leaves, and a tap on a row would send its id to
  the other server. What outlives the screens on purpose calls `ref.keepForServer()` and
  is dropped on that page.
- **Adding a server** (`addingServerProvider`): its setup reads and writes the draft
  (`setupTlsSlotProvider`), and `TlsSlotsNotifier.setUp` gives the address typed an
  entry of its own in the transport table. At an address of a saved server that
  server's own identity is used. Leaving the setup cancels.
- **Alerts come from every saved server**, whichever is selected. `alertsMutedProvider(id)`
  is a server's switch (`alerts_muted`, on by default, forgotten with the server); the
  events and thresholds are the app's. What the service does with the list is in
  [10-notification-delivery.md](10-notification-delivery.md#one-service-several-servers).
- **Signing out is removing.** It takes the server's secrets, the certificates and
  gateway credentials of both its addresses, its home networks, and everything stored
  under its id, the user's choices included. The next saved server is then selected.
  `sign_out_pending` is written first and `sign_in_pending` before a sign-in stores
  secrets of a server not saved yet; what either was killed in is finished at the next
  start (`finishSignOut`), before anything reads what it left.
- The stored id is a digest of a home address: keep it out of logs and reports.

## Which address (`addressSelectorProvider`)

A server may have a second, local address, used on the home Wi-Fi networks. The
choice is `AddressSelector`'s (app-shared, `app_server`); one runs per isolate.

- **Never build a request from `profile.baseUrl`.** `apiClientProvider` puts the
  address in use on each request as it leaves. What something else fetches (an image,
  a stream, a page) takes `serverUrlProvider`, and a call through the bare Dio takes
  `selector.settledUrl()`.
- **A switch rebuilds no client**, so no latch is lost: the local address is not in
  `clientKeyProvider`. The socket is told to move (`WsClient.moveTo`).
- **`ServerProfileNotifier.setAddresses` is the only writer** of the local address and
  the home networks; `save` is a sign-in and keeps what was there.
- **Each address has its own identity**: `addressTlsProvider(slot)`, and
  `tlsSlotInUseProvider` for the one in use. `tlsIdentityProvider` is the default
  address's, or the draft's.
- **The home networks say where the user lives.** They are in a preferences file of
  their own (`home_networks`), which the backup rules exclude, and never go to the
  watch. The diagnostic log says `default` or `local` and no more.
- **A local address that redirects is refused**, as a write would not follow it. Store
  the URL that was reached (`AuthProbeResult.baseUrl`), not the one typed.

## The client and the teardown frame

`apiClientProvider` throws without a profile, by design: routes without a profile
redirect to `/setup`, so the UI never touches it when null. The exception is the
transient frame between the last server's removal clearing the profile and the router
redirecting: the non-`autoDispose` repositories watching it are still mounted
under the drawer and would rebuild into that throw. `_lastApiClient` is the
most recently built client for exactly that frame. It is never used for a
request (its consumers are guarded or about to unmount) and is replaced with the
next profile. In debug it prints when it is reused, because anywhere but the
teardown frame that means a consumer reads the client without a null-profile
guard and would hit the previous server.

## Token refreshers

Proactive, so REST and the WebSocket handshake do not hit a 401 we would only
retry reactively. None of them runs itself: the dashboard's `build` starts them,
`BackgroundHandover` pauses and resumes them with the app, and the service
isolate takes over in the background.

- `tokenRefresherProvider`: silent re-login just before expiry. `null` for the
  other two auth modes (an API key is static, a no-auth server has nothing to
  expire).
- `cameraTokenRefresherProvider`: re-mints the camera stream token before its
  client TTL lapses, so the live view does not hit a 401 first; the reactive
  re-mint on 401 stays the safety net. Demo has no token to refresh.
- `mediaAuthRefresherProvider`: the same for the media credential behind
  thumbnails, covers, photos and timelapses, so a scrolled list does not flash a
  page of broken tiles while the reactive recovery re-mints. UI-only: the FGS
  isolate's cover fetch re-mints reactively. A no-op while the credential is a
  header, which does not expire (`MediaAuthService.expiresAt` is null there and
  the refresher just ticks on its fallback delay).

## Versions

- **`serverVersionProvider`** is for a synchronous reader: warmed by the shell at
  start and asked again on every regained contact (the contact epoch, see
  [20-server-gates.md](20-server-gates.md)), keeping the previous value up meanwhile so
  nothing blinks. `null` is "the server did not say".
- **`appVersionProvider`** is a provider rather than a future held in each
  widget's `State`, which is how three screens did it: `PackageInfo.fromPlatform`
  hands back a fresh future on every call, so a `FutureBuilder` given one
  re-enters `waiting` and flashes its placeholder, and a `State` only avoids that
  for as long as the widget lives, which for the drawer footer is one opening.
  Cached in the container, the answer is there synchronously from the second read
  on.
- **`serverVersionLabelProvider`** (drawer footer): `null` is "nobody knows" (too
  old to serve `/updates/version`, unreachable, or a reply the parser made nothing
  of), and with no profile it answers `null` synchronously rather than letting
  `apiClientProvider` throw — a future would put a loading frame in front of a
  known answer. It is `autoDispose` with a link kept on success; why both halves
  are needed, and where the link is taken: [20-riverpod-traps.md](20-riverpod-traps.md) §4.
- **`serverIdentityProvider`** is `serverVersionProvider` with the flavor in it
  (`ServerIdentity`): who the server is, from the one cached read of the version
  service. Today the statistics read it; a screen asks a capability, never a flavor
  (`flavor_import_guard_test`).
- **`serverManifestProvider`** is what the connected server's own OpenAPI document
  says it can do — the declared rung for any flavor but a Bambuddy, whose table it
  never replaces and whose provider answers `null`. It is a provider and not a
  latch: a gate **watches** it, so a synchronous screen rebuilds when it lands, and
  nothing pushes into a latch (`ObservedCapability` has no `dispose()`, and
  `apiClientProvider` recreates its 55 instances). The latch's async `supported`
  reaches the same answers through `ServerVersionService.declares`, a read-only
  handle that goes to the *repository* (one read per service, shared by every
  capability) and **not** through this provider: a provider that is read and not
  watched is ended by a rebuild without ever answering, and the capability waiting
  on it would wait for good. Until it
  lands a gate on such a server is loading (or its `whenUnknown` where that is
  `true`), and a server whose document cannot be read answers each gate's
  `whenUnknown`.
- **`chamberMaxTargetProvider`** is a *value*, not a gate: 65 from 1.2.6, 60
  before it and whenever the version is not known yet; never a loading state. For a
  flavor whose capabilities are its manifest it is the `maximum` the document puts
  on the chamber `target`, never above 65 and 60 where the document is silent. It
  and `labelStartingPositionProvider` are the two with nothing to observe; every
  other capability provider asks a repository, which has seen the server's own
  answers, and that outranks reasoning from a version number
  (`ServerVersion.chamberMaxTargetC`).
- **`triStateCalibrationProvider`** drives whether the print form offers an
  `auto` position: while loading, or when nothing knows, the form stays on two
  states and no `auto` is sent to a server that would reject it. It asks the queue
  repository, not the version service, for the reason in
  [20-server-gates.md](20-server-gates.md) (`triStateCalibration`).

## Repositories that must not be `autoDispose`

- `pipelinesRepositoryProvider` caches whether the routes are there at all;
  throwing that away between screens would put the entry point back to guessing.
  It is rebuilt with `apiClientProvider`, so a new server or new credentials get
  a fresh answer.
- `serverSettingsRepositoryProvider` carries the 403 latch that tells the queue
  settings screen a write was refused; that answer must survive leaving the
  screen to look at what it said.
- `inventoryRepositoryProvider` is a facade over the chosen source, usable before
  the server has said which one: its calls wait for the answer. A failed answer is
  not kept (the next call asks again, so Retry and pull-to-refresh recover once
  the server is back), but only a *settled* failure: one still being asked again
  is awaited, not doubled. Code that needs the backend itself reads
  `InventoryRepository.backend` for the same reason, never
  `inventoryBackendProvider`'s future.

## Billing

- **`printableCostCentersProvider` answers `null` for a session the server will
  not list for, and `[]` for a user with nothing to print to.** The two read
  alike in a list and need opposite words: an API key on a server before #3256
  is answered 401 by `GET /finance/cost-centers/mine` (the permission checks hand
  a key no user) and only a browser gets around that, while an empty list is
  fixed by an administrator granting a center. Every other failure is an
  `AsyncError`, which the form offers to retry.
- **It filters as the web does** (active and `can_print`) and asks nothing while
  billing is off, so a server without billing sees no request for it.
- **autoDispose**, so each form opens on the budget as it stands; a center's
  `budget_available` moves with every queued job.
- **An edit of an item that already has a center never waits for it.** The
  server keeps the stored center on a PATCH that omits it, so an API key that
  cannot list centers still edits what was queued with one.

- **The personal finance screen reads the same list unfiltered.**
  `myCostCentersProvider` keeps the centers the user may *see* but not print
  with, because the budget a member cannot use is still theirs to look at; the
  print form's provider drops them. The ledger is paged on the wire
  (`financeTransactionsProvider`, 50 a page, fetched ahead of the scroll), and
  the type and center filters narrow the rows already loaded — the endpoint
  filters on neither, so a filter that matches nothing on this page is not proof
  that nothing matches.
- **The drawer entry needs `identifiedPermissionProvider`, not
  `permissionProvider`**: no API key can hold `cost_centers:read_own`, and an
  unknown identity must not offer a screen the server will refuse.

## Server settings

- **`ServerSettingsNotifier.adopt`** takes the map a write answered with.
  `PUT /settings/` replies with the whole of `AppSettings`, so a second `GET` after
  every save can only confirm what is known, and it can *fail*, which would drop
  every flag in the app back to nothing right after a save had succeeded.
- **`refresh`** keeps what is already known if the read fails. `fetch` degrades a
  failure to an empty map, and the route answers with the full schema whenever it
  answers at all, so an empty map can only mean the read did not land; letting it
  overwrite a good one turns a dropped packet into a screen with nothing on it.
  The shell calls it on every return to the app and the dashboard on
  pull-to-refresh; nothing else tells the app that the web changed a setting.
- **`serverGate` vs `serverValue`.** A *gate* decides whether a control exists, so
  a caller must tell "not answered yet" from "answered, and the answer is no":
  reading such a flag as `false` while `/settings` is in flight shows a screen
  missing a button the server does offer. It is derived synchronously ([20-riverpod-traps.md](20-riverpod-traps.md) §3): it
  keeps the last answer up during a refetch and hands on an error rather than
  reading "off". A caller outside a build wants `settledGate`. A *value* (a
  symbol, a limit, a set of presets) resolves immediately against the fallback the
  server itself would have used: nothing is hidden while the settings are in
  flight, because a spinner in the middle of a price column is worse than the
  default it replaces.
