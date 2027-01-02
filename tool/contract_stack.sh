#!/usr/bin/env bash
# The contract-test stack of .github/workflows/contract-tests.yml on this
# machine: a stand-in printer's broker, a bambuddy image, its slicer sidecar, the
# fake WLED and Spoolman, seeded the way CI seeds them.
#
#   tool/contract_stack.sh up [tag] [port]   # tag: daily | latest | 1.2.5 ... | printbuddy
#   tool/contract_stack.sh down [tag]
#
# `up` writes build/contract-<tag>.env, which `just contract-test` reads.
# The label printer and Manyfold are left out (slow to build); their tests skip.
#
# CONTRACT_STACK_EXTRAS=1 also runs tool/ci/seed_extras.py (spools, a project, an archive,
# a group ...), for tool/contract_shape_diff.py.
# CONTRACT_STACK_NO_SLICER=1 leaves the 2 GB slicer sidecar out of the stack, for
# a run that only needs the REST API (tool/contract_shape_diff.py).
#
# Tag `printbuddy` (or `printbuddy-<docker tag>`, e.g. printbuddy-v0.2.5.7b1) starts
# vmhomelabde/printbuddy instead, with a real Moonraker on a simulated Klipper and an
# OctoPrint on its virtual printer next to the stand-in Bambu, and one printer of each
# provider seeded. docs/20-printbuddy-support.md, stage 0, says why those two and not
# PrusaLink or Elegoo.
#
# The server is published on the docker bridge's gateway, as in CI, and every
# stand-in is a container: on a host whose firewall drops container-to-host
# traffic (NixOS by default) the server could not reach a process on the host.
set -euo pipefail

cmd="${1:-}"
tag="${2:-daily}"
port="${3:-18000}"
repo="$(cd "$(dirname "$0")/.." && pwd)"
# Container names carry the user, so a CI-like run of another session or user
# on the same host is not torn down by this one.
prefix="contract-${USER:-local}-${tag//[^a-zA-Z0-9]/_}"
flavor=bambuddy
image="ghcr.io/maziggy/bambuddy:$tag"
if [[ "$tag" == printbuddy || "$tag" == printbuddy-* ]]; then
  flavor=printbuddy
  pb_tag="${tag#printbuddy}"
  image="docker.io/vmhomelabde/printbuddy:${pb_tag#-}"
  [[ "$image" == *: ]] && image="${image}dev"
fi
broker="$prefix-broker"
ftp="$prefix-ftp"
server="$prefix-server"
wled="$prefix-wled"
threedfp="$prefix-threedfp"
brother="$prefix-brother-ql"
spoolman="$prefix-spoolman"
slicer="$prefix-slicer"
klipper="$prefix-klipper"
octoprint="$prefix-octoprint"
envfile="$repo/build/contract-$tag.env"

down() {
  # The FTP stand-in first: it lives in the broker's network.
  docker rm -f "$ftp" "$broker" "$server" "$wled" "$brother" "$threedfp" "$spoolman" "$slicer" \
    "$klipper" "$octoprint" >/dev/null 2>&1 || true
  rm -f "$envfile"
}

ip_of() {
  docker inspect -f '{{range .NetworkSettings.Networks}}{{.IPAddress}}{{end}}' "$1"
}

# On a loaded machine the simulated Klipper can start in `shutdown` (*Timer too
# close*) and never leaves it: only a new process does.
wait_for_klippy() {
  for attempt in 1 2 3; do
    for _ in $(seq 1 45); do
      # `--rm`: a container that exited by itself is gone, logs and all.
      docker inspect "$klipper" >/dev/null 2>&1 || { echo "the Klipper container exited" >&2; exit 1; }
      curl -fsS --max-time 3 "http://$(ip_of "$klipper"):7125/server/info" 2>/dev/null |
        grep -q '"klippy_state":"ready"' && return 0
      sleep 2
    done
    # Not after the last try: the logs below must be those of the failed boot.
    [ "$attempt" = 3 ] && break
    echo "Klipper is not ready, restarting it" >&2
    docker restart -t 2 "$klipper" >/dev/null || break
  done
  echo "Klipper never became ready" >&2
  docker logs "$klipper" 2>&1 | tail -30 >&2
  exit 1
}

up() {
  down
  local gateway certs
  gateway="$(docker network inspect bridge --format '{{(index .IPAM.Config 0).Gateway}}')"
  [ -n "$gateway" ] || { echo "the docker bridge reports no gateway" >&2; exit 1; }

  certs="$repo/build/contract-certs"
  # Made for 30 days, and an expired one fails the seed with "Protocol error".
  if [ -z "$(find "$certs/server.crt" -mtime -29 2>/dev/null)" ]; then
    mkdir -p "$certs"
    local subj=/CN=fake-bambu
    if command -v openssl >/dev/null; then
      openssl req -x509 -newkey rsa:2048 -nodes -days 30 -keyout "$certs/server.key" \
        -out "$certs/server.crt" -subj "$subj" >/dev/null 2>&1
    else
      docker run --rm --user "$(id -u):$(id -g)" -v "$certs:/certs" alpine/openssl \
        req -x509 -newkey rsa:2048 -nodes -days 30 -keyout /certs/server.key \
        -out /certs/server.crt -subj "$subj" >/dev/null 2>&1
    fi
    chmod -R a+rX "$certs"
  fi

  docker create --rm --name "$broker" eclipse-mosquitto:2 >/dev/null
  docker cp "$repo/tool/ci/mosquitto.conf" "$broker":/mosquitto/config/mosquitto.conf
  docker cp "$certs" "$broker":/mosquitto/certs
  docker start "$broker" >/dev/null

  # The stand-in printer's file storage, at the same address as its broker.
  docker create --rm --name "$ftp" --network "container:$broker" python:3.13-slim \
    python /fake_printer_ftp.py /certs/server.crt /certs/server.key >/dev/null
  docker cp "$repo/tool/ci/fake_printer_ftp.py" "$ftp":/fake_printer_ftp.py
  docker cp "$certs" "$ftp":/certs
  docker start "$ftp" >/dev/null

  # Routes Printbuddy does not have (label printer, WLED, 3D Filament Profiles), so
  # nothing to stand in for there.
  if [[ "$flavor" == bambuddy ]]; then
    # The Brother QL on the server's network that its label routes print on.
    docker create --rm --name "$brother" python:3.13-slim python /fake_brother_ql.py >/dev/null
    docker cp "$repo/tool/ci/fake_brother_ql.py" "$brother":/fake_brother_ql.py
    docker start "$brother" >/dev/null

    docker create --rm --name "$wled" python:3.13-slim python /fake_wled.py >/dev/null
    docker cp "$repo/tool/ci/fake_wled.py" "$wled":/fake_wled.py
    docker start "$wled" >/dev/null

    # 3D Filament Profiles, which the server is pointed at below.
    docker create --rm --name "$threedfp" python:3.13-slim python /fake_threedfp.py >/dev/null
    docker cp "$repo/tool/ci/fake_threedfp.py" "$threedfp":/fake_threedfp.py
    docker start "$threedfp" >/dev/null
  fi

  # The two providers that can be tested against the real thing: a Moonraker on a
  # simulated Klipper (its MCU is simulavr), and OctoPrint on its virtual printer.
  if [[ "$flavor" == printbuddy ]]; then
    docker run -d --rm --name "$klipper" ei99070/docker-klipper-simulavr >/dev/null
    docker create --rm --name "$octoprint" octoprint/octoprint:minimal >/dev/null
    docker cp "$repo/tool/ci/octoprint_config.yaml" "$octoprint":/octoprint/octoprint/config.yaml
    docker start "$octoprint" >/dev/null
  fi

  docker run -d --rm --name "$spoolman" ghcr.io/donkie/spoolman:latest >/dev/null

  # The sidecar of the server's own generation: `daily` and `latest` have tags of
  # their own, a release `bambuddy-X.Y.Z`. Where there is none the slicing tests
  # skip. None on 1.2.5, as in contract-tests.yml: that server cannot take the
  # nozzle choice they slice.
  local slicer_tag="$tag" slicer_url=""
  [[ "$tag" == daily || "$tag" == latest ]] || slicer_tag="bambuddy-$tag"
  # A fork has no sidecar tags of its own; it speaks to Bambuddy's `daily` one.
  [[ "$flavor" == printbuddy ]] && slicer_tag=daily
  if [[ "$tag" != 1.2.5 && -z "${CONTRACT_STACK_NO_SLICER:-}" ]] &&
    docker pull --quiet "ghcr.io/maziggy/bambu-studio-api:$slicer_tag" >/dev/null 2>&1; then
    docker run -d --rm --name "$slicer" "ghcr.io/maziggy/bambu-studio-api:$slicer_tag" >/dev/null
    slicer_url="http://$(ip_of "$slicer"):3000"
  elif [[ "$tag" != 1.2.5 ]]; then
    echo "no bambu-studio-api:$slicer_tag (or CONTRACT_STACK_NO_SLICER is set), the slicing tests will skip" >&2
  fi

  docker pull --quiet "$image" >/dev/null
  # Two directories the tests may mount as external library folders, one
  # writable and one to mount read-only: the server takes only paths under
  # BAMBUDDY_EXTERNAL_ROOTS (PRINTBUDDY_EXTERNAL_ROOTS on the fork), and they must exist.
  local server_env=(-e DATA_DIR=/app/data -e TZ=Europe/Warsaw)
  if [[ "$flavor" == printbuddy ]]; then
    server_env+=(-e PRINTBUDDY_EXTERNAL_ROOTS=/srv/external)
  else
    server_env+=(-e BAMBUDDY_EXTERNAL_ROOTS=/srv/external
      -e "THREEDFP_BASE_URL=http://$(ip_of "$threedfp")/api/v1")
  fi
  docker run -d --rm --name "$server" -p "$gateway:$port:8000" \
    "${server_env[@]}" \
    --tmpfs /srv/external/rw:mode=1777 --tmpfs /srv/external/ro:mode=1777 \
    "$image" >/dev/null

  local base="http://$gateway:$port"
  local broker_ip
  broker_ip="$(ip_of "$broker")"
  for _ in $(seq 1 90); do
    curl -sf "$base/api/v1/updates/version" >/dev/null 2>&1 && break
    sleep 2
  done
  curl -sf "$base/api/v1/updates/version" >/dev/null || {
    echo "bambuddy never answered on $base" >&2
    docker logs "$server" 2>&1 | tail -30 >&2
    exit 1
  }

  bash "$repo/tool/ci/seed_bambuddy.sh" --base-url "$base" \
    --broker-ip "$broker_ip" --broker-container "$broker" \
    --admin-user ci-admin --admin-pass 'CiTest!2026x' >/dev/null

  local klipper_url="" octoprint_url=""
  if [[ "$flavor" == printbuddy ]]; then
    wait_for_klippy
    klipper_url="http://$(ip_of "$klipper"):7125"
    octoprint_url="http://$(ip_of "$octoprint"):5000"
    bash "$repo/tool/ci/seed_providers.sh" --base-url "$base" \
      --klipper-url "$klipper_url" --octoprint-url "$octoprint_url" \
      --admin-user ci-admin --admin-pass 'CiTest!2026x' >/dev/null
  fi

  # Opt-in: the contract files written before this assume the small seed above, and a
  # spool or a group they did not create would change what they count.
  if [[ -n "${CONTRACT_STACK_EXTRAS:-}" ]]; then
    python3 -I "$repo/tool/ci/seed_extras.py" --base-url "$base" \
      --admin-user ci-admin --admin-pass 'CiTest!2026x' >/dev/null
  fi

  mkdir -p "$(dirname "$envfile")"
  cat >"$envfile" <<ENV
BAMBUDDY_CONTRACT_URL=$base
BAMBUDDY_CONTRACT_USER=ci-admin
BAMBUDDY_CONTRACT_PASS=CiTest!2026x
BAMBUDDY_CONTRACT_BROKER=$broker
BAMBUDDY_CONTRACT_BROKER_IP=$broker_ip
BAMBUDDY_CONTRACT_SPOOLMAN_URL=http://$(ip_of "$spoolman"):8000
BAMBUDDY_CONTRACT_FLAVOR=$flavor
BAMBUDDY_CONTRACT_PRINTER_FTP=1
BAMBUDDY_CONTRACT_EXTERNAL_ROOT=/srv/external
BAMBUDDY_CONTRACT_SLICER_URL=$slicer_url
TZ=Europe/Warsaw
ENV
  if [[ "$flavor" == bambuddy ]]; then
    cat >>"$envfile" <<ENV
BAMBUDDY_CONTRACT_WLED_URL=http://$(ip_of "$wled")
BAMBUDDY_CONTRACT_BROTHER_QL=$(ip_of "$brother")
BAMBUDDY_CONTRACT_THREEDFP=1
ENV
  else
    cat >>"$envfile" <<ENV
BAMBUDDY_CONTRACT_KLIPPER_URL=$klipper_url
BAMBUDDY_CONTRACT_KLIPPER_CONTAINER=$klipper
BAMBUDDY_CONTRACT_OCTOPRINT_URL=$octoprint_url
BAMBUDDY_CONTRACT_OCTOPRINT_KEY=ci-octoprint-key
ENV
  fi
  echo "$flavor:$tag $(curl -s "$base/api/v1/updates/version") at $base"
  echo "env: $envfile — run: just contract-test $tag"
}

case "$cmd" in
  up) up ;;
  down) down ;;
  *) echo "usage: $0 up|down [tag] [port]" >&2; exit 64 ;;
esac
