# Release pipeline

How a version leaves this repository, and the traps behind each recipe in the
`justfile`. Read it before touching `ship`, `ship-dev`, `release-publish`,
`play-internal` or the version scheme.

## `just ship X.Y.Z`

Bumps the version in `pubspec.yaml`, runs the tests, builds the phone and watch
APKs and publishes a GitHub Release with the APKs as assets. Users update through
Obtainium. `origin` is `DoYouHost/bambuddy-mobile` on GitHub; the recipes call
`gh --repo`, not `tea`, and nothing is released from Codeberg any more.

- **`versionCode` is derived from the version:**
  `(major*10000 + minor*100 + patch) * 20 + 2_000_000` (1.2.3 → 2_204_060); the
  watch adds `+1_000_000_000`. The 2 M offset exists because narrowing the
  multiplier from ×1000 to ×20 alone would have produced codes **lower** than the
  ones already installed. Obtainium updates only when `versionCode` rises — a tag
  or a `versionName` is not enough.
- **The server creates the tag.** Never push a tag separately. `release-publish`
  pushes the commit, then `gh release create vX.Y.Z --target <SHA>` creates tag
  and release atomically. Use the SHA, not the branch name: the tip can move
  between the push and the call. Pushing a tag and referring to it at once is a
  race, and it caused about six failed ships.
- **A stable release goes out from `release/X.Y.Z` and nowhere else**
  (`_require-release-branch`; the flow is in [20-branching.md](20-branching.md)), and only
  when it contains `origin/master`: a branch cut from a `dev` that never got master
  merged back would drop what the last release carried. `_branch`
  (one definition shared by both recipes) reads `git symbolic-ref` and refuses a
  detached HEAD. `_bump` fast-forwards onto `origin <that branch>` (`--ff-only`, a
  rebase would flatten the merge commits a release branch carries); it skips the
  pull only when `ls-remote` returns **2** (no such branch on origin) and aborts on
  128 (origin unreachable). `release-publish` pushes `HEAD:refs/heads/<that branch>`,
  makes sure the draft PR into `master` exists and marks it ready once the release
  is published.
- **`gh` takes one item per call** in `release delete` / `delete-asset` (unlike
  `tea`), hence the loops in `purge-assets` and `purge-releases`.
- **Capture `gh` output into a variable, then filter it.** `gh … | grep -q` under
  `set -o pipefail` deadlocks on SIGPIPE (141) and takes the wrong `if` branch.
- `just` passes no arguments to dependencies, so `ship` calls `_bump`, `test` and
  the builds by hand. In a shebang recipe the shebang must be the first line.
- The release keystore sits outside the repository and is referenced from
  `android/key.properties` (gitignored). The release build runs R8, so ML Kit
  needs its keep rules.
- Do not write manual-setup instructions ("make the repo public", "enable Pages")
  into code or workflows without checking the state through the API or asking.

## `just ship-dev [X.Y.Z | X.Y.Z-dev.N]`

Publishes a prerelease `vX.Y.Z-dev.N` with `--generate-notes`, no AAB and **no
commit**: the version travels as `--build-name` / `--build-number`, so `-dev`
never sits on a branch. `versionCode = code(X.Y.Z) - 20 + N`, so dev builds live in
the 19 slots **below** their target. `N` counts the target's builds (the first is
`dev.1`), read from the tags; a tag already on HEAD is reused.

It refuses a dirty tree (untracked files included), `N=0`, `N>19`, a target that
is not newer than the last tag, and an unpushed HEAD. `just purge-dev-tags [5]`
cleans up. A bug report's log header carries `0.12.1-dev.7+1200007`, so an issue
from a dev build points at a commit.

## Store screenshots

`tool/store_screenshots.sh [phone|tablet7|tablet10|wear|all] [--no-build]` retakes
`docs/store-assets/screenshots/` from release builds (no DEBUG banner) on the AVDs
the set was taken on: `pixel35`, `tablet7`, `tablet10` turned to portrait, and
`wear_round`. It reaches screens through Flutter's built-in deep links (an explicit
intent with `-d bambuddy://open/<route>`; no `intent-filter` declares them, so only
adb or another app's explicit intent can send one) and taps the rest by label from
`uiautomator dump`. A screen that moves or is renamed breaks the step that names it.

Play's limits ([Add preview assets](https://support.google.com/googleplay/android-developer/answer/9866151)):
a long side at most twice the short one, so the phone runs at `wm size 1080x1920`
for the shots (the Pixel's 1080x2400 is refused; 9:16 is also what promotion asks
for); and at most 8 screenshots per device type, so the script takes more than one
listing can hold, and `[screenshots]` in `tool/play.toml` names the ones that go.

## Frozen `applicationId`

`page.codeberg.morganmlgman.bambuddy_mobile` stays **forever**, together with the
`namespace` and the MethodChannel and widget provider names. It is the identity of
the Play listing: changing it makes a different app and loses every install.
Never "tidy" these strings and never report them as an inconsistency; only links
are replaced.

## Scheduled workflows are dispatched by Dagu

`server-drift.yml` and `contract-tests.yml` have no `schedule:` trigger. They are
started through `workflow_dispatch` by [Dagu](https://github.com/dagu-org/dagu) on
`lxc-dagu` (`http://lxc-dagu.lan:8080`, an LXC on `pv1-rpi4` defined in
TofuSkierkiV2 `lxc_dagu.tf`).

| DAG | Workflow | When (UTC) |
|---|---|---|
| `bambuddy-server-drift` | `server-drift.yml` | Mon 06:37 |
| `bambuddy-contract-tests` | `contract-tests.yml` | daily 04:23 |

**Why not `schedule:`.** Measured in September and October 2026: GitHub created
the runs 4–8 hours late and, on 2026-10-05, not at all (`created_at ==
run_started_at`, so the self-hosted runner was never the delay; moving the minute
off `:00` changed nothing). GitHub staff call it deliberate load balancing
([community #196910](https://github.com/orgs/community/discussions/196910),
[#207346](https://github.com/orgs/community/discussions/207346)). A `schedule:` kept
as a fallback would make every run a double, so there is none. If `lxc-dagu` is
down nothing fires: start the workflow by hand from the Actions tab.

**The configuration lives in the Dagu web UI and nowhere else** — Tofu only builds
the container and installs Dagu:

- **DAGs**: one per workflow, a single `http.request` step doing
  `POST https://api.github.com/repos/DoYouHost/bambuddy-mobile/actions/workflows/<file>/dispatches`
  with body `{"ref":"master"}` and headers `Authorization: Bearer ${GITHUB_TOKEN}`,
  `Accept: application/vnd.github+json`. To change a time, edit `schedule:`;
  "Start" runs the DAG at once; a non-2xx answer fails the run.
- **Token**: Profiles → Secret Refs, a `dagu-managed` secret, which Dagu stores
  encrypted and the DAG reads with `secrets: [{name: GITHUB_TOKEN, ref: <secret
  ref>}]`, which keeps it masked in the run history (a plain `env`/`dotenv` value
  would sit in clear text in every run's status). It is a fine-grained PAT owned by
  `DoYouHost`, scoped to `bambuddy-mobile` only, with **Actions: read and write**.
  When it expires the runs fail with 401; "Rotate Secret" puts in the new one.

## Google Play

- The maintainer presses Publish themselves, on purpose. Wear OS goes on its
  **own Wear OS track**, not in the phone release (a Play rule since 2023).
  Before any upload go through [10-play-compliance.md](10-play-compliance.md).
- **Play API.** The service-account key lives outside the repository (path in
  `tool/play.toml`). `just play-tracks` is read-only; `just play-internal
  [--dry-run]` uploads both AABs to internal testing in one edit
  (`dart run app_guards:play internal`, which skips versionCodes already on a
  track). `just play-screenshots` shows what the listing holds next to
  `tool/play.toml`'s `[screenshots]`; `--send-for-review` replaces them. Only
  `en-US` holds images and the other listings inherit them. Every commit passes
  `changesNotSentForReview=true` (see AGENTS.md), except a listing change: Play
  refuses the flag for it ("must not be set"), so a screenshots commit goes to
  review, and the flag that sends it is the maintainer's to give.
- **Store page and privacy policy** are served by GitHub Pages from `site/` on
  `master` (`.github/workflows/pages.yml`):
  `https://doyouhost.github.io/bambuddy-mobile/privacy.html`. Pages does not work
  on a private repository in an organisation on the free plan, so the repository
  must stay public — a dead policy URL is a policy problem on a live listing.
- **Data Safety lesson.** An automated check once found an undisclosed **email
  address**: the only place is the Bambu cloud login, sent to the user's own
  server. For Play, "off the device" means off the device. The declaration is
  Personal info → Email addresses, collected, not shared, optional, purpose = app
  functionality; "encrypted in transit" is **no** (`usesCleartextTraffic`).
- **`WRITE_EXTERNAL_STORAGE` with `maxSdkVersion="29"` stays** — approved, do not
  ask again; the reason is in [10-play-compliance.md](10-play-compliance.md).
- The store name is **"Bambuddy"** (capital B, lower-case b in the middle).
