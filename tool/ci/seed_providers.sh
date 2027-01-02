#!/usr/bin/env bash
# Adds one printer per non-Bambu provider to a Printbuddy the Bambu seed has already
# run on (seed_bambuddy.sh), so every provider the app can meet has a row and a
# status. Printbuddy tests the connection before it stores a printer, which is why
# the Klipper and OctoPrint stand-ins must already be answering.
#
#   seed_providers.sh --base-url URL --klipper-url URL --octoprint-url URL \
#     [--octoprint-key KEY] [--admin-user U --admin-pass P]
set -euo pipefail

base=""
klipper_url=""
octoprint_url=""
octoprint_key="ci-octoprint-key"
admin_user="ci-admin"
admin_pass="CiTest!2026x"

while [[ $# -gt 0 ]]; do
  case "$1" in
    --base-url) base="${2%/}"; shift 2 ;;
    --klipper-url) klipper_url="$2"; shift 2 ;;
    --octoprint-url) octoprint_url="$2"; shift 2 ;;
    --octoprint-key) octoprint_key="$2"; shift 2 ;;
    --admin-user) admin_user="$2"; shift 2 ;;
    --admin-pass) admin_pass="$2"; shift 2 ;;
    *) echo "Unknown argument: $1" >&2; exit 1 ;;
  esac
done
[ -n "$base" ] || { echo "--base-url is required" >&2; exit 1; }

token=$(curl -fsS -X POST "${base}/api/v1/auth/login" \
  -H "Content-Type: application/json" \
  -d "{\"username\":\"${admin_user}\",\"password\":\"${admin_pass}\"}" \
  | grep -o '"access_token":"[^"]*"' | cut -d'"' -f4)
[ -n "$token" ] || { echo "login failed" >&2; exit 1; }

# Klippy takes a while after the container starts; Moonraker answers before it does,
# and a printer added while it is still "startup" reads as disconnected.
wait_for() { # url, jq-less predicate on the body, attempts
  local url="$1" needle="$2" tries="${3:-60}"
  for _ in $(seq 1 "$tries"); do
    if curl -fsS --max-time 3 "$url" 2>/dev/null | grep -q "$needle"; then return 0; fi
    sleep 2
  done
  echo "timed out waiting for $url ($needle)" >&2
  return 1
}

add_printer() { # name, json body
  local res id
  res=$(curl -fsS -X POST "${base}/api/v1/printers/" \
    -H "Authorization: Bearer $token" -H "Content-Type: application/json" -d "$2")
  id=$(echo "$res" | grep -o '"id":[0-9]*' | head -1 | cut -d: -f2)
  [ -n "$id" ] || { echo "no id for $1 in: $res" >&2; exit 1; }
  echo "$1 -> printer $id"
}

if [ -n "$klipper_url" ]; then
  wait_for "$klipper_url/server/info" '"klippy_state":"ready"'
  host=$(echo "$klipper_url" | sed -E 's#^https?://([^:/]+).*#\1#')
  add_printer "Contract Klipper" \
    "{\"name\":\"Contract Klipper\",\"provider\":\"klipper\",\"ip_address\":\"${host}\",\"api_url\":\"${klipper_url}\"}"
fi

if [ -n "$octoprint_url" ]; then
  # Connected means the virtual printer is up, not only the web server.
  operational=0
  for _ in $(seq 1 60); do
    if curl -fsS --max-time 3 -H "X-Api-Key: ${octoprint_key}" "$octoprint_url/api/connection" 2>/dev/null \
      | grep -q '"state": "Operational"'; then operational=1; break; fi
    sleep 2
  done
  [ "$operational" = 1 ] || { echo "timed out waiting for $octoprint_url (Operational)" >&2; exit 1; }
  host=$(echo "$octoprint_url" | sed -E 's#^https?://([^:/]+).*#\1#')
  add_printer "Contract OctoPrint" \
    "{\"name\":\"Contract OctoPrint\",\"provider\":\"octoprint\",\"ip_address\":\"${host}\",\"api_url\":\"${octoprint_url}\",\"auth_token\":\"${octoprint_key}\"}"
fi
