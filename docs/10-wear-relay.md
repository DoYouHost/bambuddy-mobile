# The phone↔watch relay

`lib/core/watch/` (`wear_rpc.dart`, `wear_relay_handler.dart`,
`wear_relay_claim.dart`). The watch has no server session of its own by default:
it asks the phone, over the Wear Data Layer, and the phone answers with its own
authenticated connection. The code keeps one line per rule; the reasons are here.
The watch's own poll is in [30-wear-fleet-poll.md](30-wear-fleet-poll.md).

## The RPC contract (`wear_rpc.dart`)

- The watch sends a `WearRpcRequest`; the phone executes it and replies with a
  `WearRpcResponse` carrying the **raw server JSON**, which the watch parses with
  the same model `fromJson`s it uses for direct REST. There is no `toJson`
  anywhere: models are parse-only.
- `watch_connectivity` hardcodes **one `MessageClient` path** for every message,
  so requests and responses share a stream and are told apart by `kind`, not by
  Data Layer paths. Correlation is by `id`. Delivery is not guaranteed, so
  callers pair it with a timeout.
- **Retry semantics** (`WearRpcRetry`). `mayRepeatOverRest` is true for a *read*
  only, `idempotent` included: after the relay timed out, a command may have run
  with the reply lost on the way back, and the watch cannot tell that from a
  phone that never heard it. The user is owed one answer about one command, not
  two attempts at it.
- **`wearRpcVersion`** is bumped on incompatible changes; a decoder that sees a
  newer one still tries to parse, because fields are additive. **v2** = the sender
  understands `WearRpcAck` and waits `wearRpcWakeTimeout` once acked. The phone
  reads the version off a request to decide whether it may execute one on the
  *cold* path at all: a v1 watch has already given up by then, and its retry
  would run the command twice.
- **`WearRpcAck`** is the phone→watch "hold on": the phone had no relay
  listening, the message woke its process, and an answer to the `id` is coming
  later than the watch's normal deadline. It is a **separate `kind`**, not a
  field on the response, because a watch built before it existed must not read it
  as an answer: its decoders match on the kind and drop everything else, so an ack
  is silently ignored there and the request keeps the deadline it always had.

### Which server a request is for (`server`)

The watch may stay on a server the phone has left ("Not now" on the phone's
offer), and printer 1 there is not printer 1 here. So a watch with a profile sends
the id of its server (`ServerProfile.id`) with every request, and a phone on another one answers
`other-server` without touching anything; the watch reads that as unreachable and
uses its own connection, for a command too, because nothing ran. An older watch
sends no id and is answered as before; an older phone ignores it.

The phone pushes the id with the server's config (`serverId`), and the watch keeps
it. `WatchConfig.isSameServerAs` compares ids where both sides have one, so a server
whose address changed is adopted without asking; a config from an older phone is
compared by address, and the watch keeps the id it has. Adopting another server
writes in this order: the new server's certificates are stored, its old secrets go, the
profile moves, the new secrets are stored, and the server left is removed: the watch
holds one server, whichever the phone has selected when it is offered. A process killed in between finds the config still latched, and
adopts it without asking because the server is then the same.

**The watch knows the default address only.** A local address and the home networks are
never pushed: the watch has no location permission to read a network's name with.
Through the phone it uses whichever address the phone is on.

**Signing out on the phone signs the watch out of that server**, selected on the phone
or not (`BackgroundHandover` pushes when another one is removed). Every push carries
`signedOut`, the ids of the servers the phone has signed out of, until the next
sign-in there; a phone with no server left pushes only that, which also takes the
latched secrets off the Data Layer. It is a state and not an event because the watch
may sleep through both: after a sign-out and a new sign-in it must see neither. The
watch clears that server with everything the phone gave it and withdraws an offer of
it, without asking. An older watch reads a push without an address as no config; an
older phone never sends the key. The demo is left out, as a watch starts its own.

### The plate-clear setting (`getFleet`'s `plateGate`)

The "Clear plate" button needs the server's `require_plate_clear`. It travels
**with the fleet**, and only where a status says `awaiting_plate_clear`; over
REST `RestTransport` reads it the same way (`WatchQueueGateway.plateGateFor`).
A read that fails sends the last value read, and leaves the key out only while
there is none. Without the key (an older phone) the watch asks the server itself
through the phone's shared gate: a watch with no profile never shows the button,
and one failed read is cached as "off" until the app restarts.

### The smart plug (`getPlug`, `plugOn`, `plugOff`)

- **Not part of `getFleet`.** The server asks the plug itself and takes 5 s
  (Tasmota) to 10 s (Home Assistant, REST) to call one unreachable, so inside the
  fleet it would fail the whole poll. `getPlug` has its own deadline
  (`wearPlugTimeout`, which `plugOn`/`plugOff` share) and is asked after each fleet poll while a printer's
  control screen is up, which is a second relay message per tick.
- The phone picks the plug (`SmartPlug.forPrinterCard`); the switch carries the
  `plugId` the user confirmed, so it is never picked again.
- No `toggle` on the wire: `plugOn` and `plugOff` are `idempotent`.
- **A phone older than these actions stays silent.** The read times out, a watch
  with its own server profile reads over REST, and without one there is no button.

### The print queue (`queueRead`, `queueWrite`, `queueDuplicate`)

- **One class builds it for both transports**: `WatchQueueGateway`
  (`lib/data/watch_queue_gateway.dart`) runs on the phone for the relay and on
  the watch for REST. The request carries the `op` (`WearQueueOp`) and its
  arguments in `args`; there is **no pass-through of arbitrary requests**, which
  would widen what a watch can ask the phone's session to do.
- **The action is the retry class**, so the phone refuses an `op` sent under
  another action's name (`bad-request`). Only copying a job is destructive: a
  second start is refused by the server, a second resume finds nothing held.
- **Rows are cut down** to what the screens read: the Data Layer takes about
  100 kB a message and a full queue row is several kilobytes. The list is never
  paged — a reorder renumbers every active job, so a partial list would corrupt
  the order. A test holds 150 jobs under 90 kB.
- **Permissions are answered by whoever holds the session** (`startable`,
  `claims`, `mayDuplicate`, `removable`), from the rules the phone's providers
  use (`queue_access.dart`). The phone therefore hands the handler its
  `AuthMode`.
- Clearing the history first reads one row: only then does
  `QueueRepository.clearHistory` know the server's one-request route, and on a
  fresh connection it would otherwise delete only the rows it was handed.
- A queue request gets `wearQueueTimeout`, being several server requests.
- A phone older than these actions stays silent: reads fall back to REST where
  the watch has a profile, commands fail.

## The phone side (`WearRelayHandler`)

It runs only while a Flutter engine hosts it: the app's own, the foreground
service's, or the headless one the native listener service starts when the process
was dead (`wear_relay_engine.dart`). **Which of them may answer at any moment is
decided by `WearRelayClaim`**, so a request never reaches both a listener and a
freshly woken engine. Fleet statuses are fetched as raw JSON and passed through
untouched.

Constructor arguments, and why each exists:

- **`dio`** returns the current authenticated client, or null when no server
  profile is configured (the watch is then told `phone-unconfigured`).
- **`liveStatus`** (FGS isolate only) returns the raw last-known WebSocket status
  frame for a printer, or null when there is nothing trustworthy (socket down,
  printer never seen); the handler then falls back to a REST status fetch for that
  printer. Live frames are served only while the socket is up: after a disconnect
  the cache may be stale.
- The service answers for the **selected** server only, though it watches the others
  too. With that one muted it does not listen at all: the app keeps its own relay when it
  goes to the background, and a dead process is woken, as with monitoring off.
- **`claim`** tells the native listener service that this process is answering.
  Null where there is nothing to coordinate with: tests, and the woken engine
  itself, which never listens (the service hands it each request).
- **`plateGateAcknowledged`** lets that cache be told the plate-clear gate is
  down. The server pushes a fresh frame for the flag only while the printer has a
  live MQTT client, so after acknowledging a printer that Auto Power Off already
  switched off nothing would ever correct the cached `true`, and the watch's own
  post-action refresh would draw the button again.
- Only one responder listens at a time (the UI-engine handler is stopped on
  pause): a command answered twice would execute twice, e.g. a double `startNext`.

### `start` and `stop` order

`start` is idempotent. Requests are handled sequentially per message (each in its
own async task; the stream is not awaited), which is fine for a watch that sends
one request at a time per screen.

**Claim first, listener second, and the reverse in `stop`.** Between those two
acts the native service believes nobody is answering, and a request arriving then
would be answered by a woken engine as well as by this listener. A claim that
could not be written means no listener at all, for the same reason.

**`_sequenced` runs start and stop one at a time.** Each is two steps (the claim
and the subscription) and every caller is a lifecycle callback that fires them
without awaiting, so the next one arrives while the previous is in flight.
Interleaved, they leave either a listener with no claim (a woken engine answers
the same request) or a claim with no listener (nothing answers at all), and
`start`'s own `_sub` check would read a subscription that `stop` is half-way
through cancelling.

## Waking a closed phone

When the phone's process is dead, `WearRelayListenerService` (a
`WearableListenerService` declared in the manifest) is what answers: Play services
binds a declared listener and starts the process for it. It executes nothing
itself, because the request needs the phone's authenticated session, which lives in
Dart; it sends the `WearRpcAck`, checks the sender and hands the request to a
headless engine (`WearRelayEngineHost`, entry point `wearRelayMain`, served by
`WearRelayEngine`). There are no extra buttons on the watch: a connected phone is
woken automatically, and a phone that is not connected is the fallback below.

- **Transport policy** (`HybridWearTransport._attempt`). `WearRelayUnreachable`
  falls back to REST for every call, because nothing went out. `WearRelayTimeout`
  falls back only for a read (`mayRepeatOverRest`): a timed-out command may have
  run, and a doubled `startNext` prints twice.
- **The service is `exported="true"` on purpose**: the binder comes from Play
  services' own process. The check is the sender, not the caller: a real request
  comes from a node connected to this phone right now (3 s to find out; it fails
  closed), and an ack to a forged node id costs one message to a node that does
  not exist. The ack goes out first, before that check, because every millisecond
  ahead of it comes out of the deadline it extends. The intent filter has no
  `pathPrefix`: `watch_connectivity` sends on a path with no leading slash, so a
  path filter is a coin toss on how Play services builds the URI. The path is
  checked in code.
- **The entry point must be in `lib/main.dart`.** `@pragma('vm:entry-point')` keeps
  a declaration nothing calls, but not a *library* nothing imports: with
  `wearRelayMain` alone in `wear_relay_engine.dart` the name was missing from the
  release AOT snapshot (`startCallback` was in `libapp.so`, this was not), so the
  engine started and never installed its handler. A debug build hides it and CI
  builds debug, so build a release APK and check `libapp.so`.
- **The claim is `<pid>:<nonce>`** (`wear_relay_claim`, in preferences as
  `flutter.wear_relay_claim` on the native side, which reads only the pid). The pid
  so that a killed process cannot leave a claim that silences the service for good;
  the nonce because the foreground service's isolate **shares the process with the
  UI** (the manifest has no `android:process`): on a hand-over both write the same
  pid, and the outgoing handler used to clear the incoming one's claim. Code review
  found that; the regression is `wear_relay_handler_test`, "the hand-over inside one
  process survives the outgoing release".
- **The Dart and Kotlin sides share four bare strings** (the preferences key, the
  channel name, the entry-point name and the ack's fields) that no compiler
  connects, and a mismatch means the phone stops waking. `wear_relay_native_contract_test`
  scans both sources.
- **Deadlines.** The watch's normal relay timeout is 4 s; after an ack it waits
  `wearRpcWakeTimeout` (15 s). The service blocks up to 12 s
  (`ANSWER_TIMEOUT_MS` in `WearRelayEngineHost.kt`) for the engine's answer.

Open, not measured on hardware: a force-stopped phone and a command from the
watch; whether Play services delivers one message both to the service and to the
plugin's own listener (the claim prevents a double execution, but the double
delivery itself was not observed); and how long a real cold start takes.
