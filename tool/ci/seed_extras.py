#!/usr/bin/env python3
"""Fill a seeded server (seed_bambuddy.sh has run) with the rest of the data a list
screen reads, through the REST API only, so that no list the app shows is empty.

`seed_bambuddy.sh` leaves one printer, one library file and one queue item. That is
enough for the contract files, and not enough to compare two servers: an empty
list says nothing about the shape of its items (docs/20-printbuddy-support.md, §3.1,
method 3). This adds spools, a library folder and tag, a project, an archive, a
notification provider, a maintenance type with one history entry, a group, a user
and an API key, in the same order and with the same bodies on every server, and
`tool/contract_shape_diff.py` then compares what each one answers.

Every step either works or stops the run: a half-seeded server would make the
comparison look cleaner than it is.

    seed_extras.py --base-url http://172.17.0.1:18090 [--admin-user U --admin-pass P]
"""

from __future__ import annotations

import argparse
import json
import sys
import urllib.error
import urllib.request
import zipfile
from pathlib import Path

PROBE = Path(__file__).with_name("contract-probe.3mf")


def request(base, path, token, *, method="GET", data=None):
    body = json.dumps(data).encode() if data is not None else None
    req = urllib.request.Request(f"{base}/api/v1{path}", data=body, method=method)
    if body is not None:
        req.add_header("Content-Type", "application/json")
    req.add_header("Authorization", f"Bearer {token}")
    try:
        with urllib.request.urlopen(req, timeout=60) as res:
            raw = res.read()
        return json.loads(raw) if raw else {}
    except urllib.error.HTTPError as e:
        print(f"{method} {path} -> {e.code}: {e.read().decode(errors='replace')[:300]}",
              file=sys.stderr)
        raise


def upload(base, path, token, filename, content):
    """multipart/form-data by hand: the stdlib has no builder, and a seed script
    does not earn a dependency for one request."""
    boundary = "----contractSeedExtras"
    body = b"".join([
        f"--{boundary}\r\n".encode(),
        f'Content-Disposition: form-data; name="file"; filename="{filename}"\r\n'.encode(),
        b"Content-Type: application/octet-stream\r\n\r\n",
        content,
        f"\r\n--{boundary}--\r\n".encode(),
    ])
    req = urllib.request.Request(f"{base}/api/v1{path}", data=body, method="POST")
    req.add_header("Content-Type", f"multipart/form-data; boundary={boundary}")
    req.add_header("Authorization", f"Bearer {token}")
    try:
        with urllib.request.urlopen(req, timeout=120) as res:
            return json.loads(res.read())
    except urllib.error.HTTPError as e:
        print(f"POST {path} -> {e.code}: {e.read().decode(errors='replace')[:300]}",
              file=sys.stderr)
        raise


def login(base, user, password):
    req = urllib.request.Request(
        f"{base}/api/v1/auth/login",
        data=json.dumps({"username": user, "password": password}).encode(),
        method="POST",
        headers={"Content-Type": "application/json"},
    )
    with urllib.request.urlopen(req, timeout=30) as res:
        return json.loads(res.read())["access_token"]


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--base-url", required=True)
    ap.add_argument("--admin-user", default="ci-admin")
    ap.add_argument("--admin-pass", default="CiTest!2026x")
    args = ap.parse_args()
    base = args.base_url.rstrip("/")
    token = login(base, args.admin_user, args.admin_pass)

    def post(path, data):
        return request(base, path, token, method="POST", data=data)

    for spool in (
        {"material": "PLA", "brand": "Contract", "subtype": "Basic",
         "color_name": "Contract red", "rgba": "FF0000FF", "label_weight": 1000},
        {"material": "PETG", "brand": "Contract", "subtype": "HF",
         "color_name": "Contract blue", "rgba": "0000FFFF", "label_weight": 1000},
    ):
        print("spool", post("/inventory/spools", spool).get("id"))

    print("folder", post("/library/folders", {"name": "Contract folder"}).get("id"))
    print("tag", post("/library/tags", {"name": "contract-tag"}).get("id"))
    print("project", post("/projects/", {"name": "Contract project"}).get("id"))

    # A webhook that is off: nothing is sent, the row is what the list shows.
    print("notification", post("/notifications/", {
        "name": "Contract webhook", "provider_type": "webhook", "enabled": False,
        "config": {"webhook_url": "http://127.0.0.1:9/contract"},
    }).get("id"))

    # A maintenance type reaches the printers by itself; performing one item gives
    # the history a row.
    print("maintenance type", post("/maintenance/types",
                                   {"name": "Contract lubrication"}).get("id"))
    overview = request(base, "/maintenance/overview", token)
    items = [i for p in overview for i in p.get("maintenance_items", [])]
    if items:
        post(f"/maintenance/items/{items[0]['id']}/perform", {"notes": "seeded"})
        print("maintenance performed", items[0]["id"])

    group = post("/groups", {"name": "Contract group", "permissions": ["printers:read"]})
    print("group", group.get("id"))
    print("user", post("/users", {"username": "contract-user",
                                  "password": "Contract-user-1",
                                  "group_ids": [group["id"]]}).get("id"))
    print("api key", post("/api-keys/", {"name": "contract key",
                                         "can_read_status": True}).get("id"))

    archive = upload(base, "/archives/upload", token, PROBE.name, PROBE.read_bytes())
    print("archive", archive.get("id"))
    return 0


if __name__ == "__main__":
    sys.exit(main())
