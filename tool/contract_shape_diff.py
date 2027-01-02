#!/usr/bin/env python3
"""Compare what two seeded servers really answer, route by route.

A matching status code proves nothing, and neither does a schema that two servers
declare alike. This walks every GET route both servers publish, with the ids it
finds in their own lists, and compares the **nested key paths and value types** of
the 200 answers. It is "the API is compatible", turned into a check that can be run
again after the next release of either server (docs/20-printbuddy-support.md, §3.1).

    contract_shape_diff.py --a bambuddy=http://172.17.0.1:18091 \\
                           --b printbuddy=http://172.17.0.1:18090 \\
                           [--known tool/ci/shape_known_differences.json]
    contract_shape_diff.py --self-test

Both servers must have been seeded the same way (`tool/ci/seed_bambuddy.sh`,
`tool/ci/seed_extras.py`), or an empty list on one side reads as a difference.

A difference is *explained* when a rule in the known-differences file matches it; the
file demands a reason for every rule. The exit status is 1 while any difference is
unexplained, so a new one fails a run until someone has said what it is.
"""

from __future__ import annotations

import argparse
import fnmatch
import json
import re
import sys
import urllib.error
import urllib.request
from collections import defaultdict
from pathlib import Path

CREDENTIALS = ("ci-admin", "CiTest!2026x")

# Path parameter -> the list route its ids come from. A route whose parameter is not
# here is reported as unresolved, never guessed at.
ID_SOURCES = {
    "printer_id": "/printers/",
    "archive_id": "/archives/",
    "item_id": "/queue/",
    "file_id": "/library/files/",
    "folder_id": "/library/folders",
    "project_id": "/projects/",
    "spool_id": "/inventory/spools",
    "group_id": "/groups",
    "user_id": "/users",
    "key_id": "/api-keys/",
    "provider_id": "/notifications/",
    "type_id": "/maintenance/types",
    "tag_id": "/library/tags",
}

# Routes that are endless, are not documents, or act when read: a whole path segment
# each, never a prefix (`/label-templates` and `/camera/stream-tokens` are JSON). A
# route that answers something other than JSON is skipped by its content type anyway.
SKIP = re.compile(
    r"(^|/)(ws|stream|download|export|thumbnail|snapshot|video|timelapse|photo|qr|"
    r"openapi|docs|redoc)(/|$)|/updates/check"
)

FIELD = re.compile(r"^[a-z][a-z0-9_]*$")
MAP_KEYS = 40
NON_JSON = object()  # a 200 that is not a JSON document, as opposed to a JSON `null`


def call(base, path, token=None):
    req = urllib.request.Request(base + path)
    if token:
        req.add_header("Authorization", f"Bearer {token}")
    try:
        with urllib.request.urlopen(req, timeout=30) as res:
            ctype = res.headers.get("content-type", "")
            raw = res.read()
            if "json" not in ctype:
                return res.status, NON_JSON
            return res.status, json.loads(raw)
    except urllib.error.HTTPError as e:
        return e.code, None
    except (urllib.error.URLError, TimeoutError, json.JSONDecodeError):
        return -1, None


def login(base):
    req = urllib.request.Request(
        base + "/api/v1/auth/login",
        data=json.dumps({"username": CREDENTIALS[0], "password": CREDENTIALS[1]}).encode(),
        headers={"Content-Type": "application/json"},
        method="POST",
    )
    with urllib.request.urlopen(req, timeout=30) as res:
        return json.loads(res.read())["access_token"]


def shapes(value, path="", out=None):
    """Key path -> set of value types. A list contributes the union of its items under
    `[]`; a dict whose keys are not field-like (a map keyed by material, by id) is one
    `{}` path, so a catalogue of 700 colours is not 700 differences."""
    out = defaultdict(set) if out is None else out
    if isinstance(value, dict):
        out[path].add("obj")
        # A catalogue is keyed by colour code, material or id, and every value is the
        # same kind of thing. A record is not: the printer status has 70 fields of
        # every type, and the root of an answer is never a map.
        is_map = bool(path) and len(value) > MAP_KEYS and len(
            {type(v).__name__ for v in value.values()}) == 1
        for key, item in value.items():
            segment = ".{}" if is_map or not FIELD.match(key) else f".{key}"
            shapes(item, path + segment, out)
    elif isinstance(value, list):
        out[path].add("list")
        for item in value:
            shapes(item, path + "[]", out)
    else:
        kind = {bool: "bool", int: "num", float: "num", str: "str", type(None): "null"}[type(value)]
        out[path].add(kind)
    return out


def compare(a, b):
    """The differences between two shape maps: ('a-only'|'b-only'|'type', path, detail)."""
    found = []
    for path in sorted(set(a) | set(b)):
        if path not in b:
            found.append(("a-only", path, ""))
        elif path not in a:
            found.append(("b-only", path, ""))
        else:
            ta, tb = a[path] - {"null"}, b[path] - {"null"}
            if ta and tb and ta != tb:
                found.append(("type", path, f"{sorted(a[path])} vs {sorted(b[path])}"))
    return found


def explained(route, diff, rules):
    kind, path, _ = diff
    for rule in rules:
        patterns = rule.get("paths") or [rule["path"]]
        routes = rule["route"] if isinstance(rule["route"], list) else [rule["route"]]
        # `[` opens a character class in fnmatch, and a path is full of `[]`.
        flat = path.replace("[]", "#")
        if (rule["kind"] in (kind, "*")
                and any(fnmatch.fnmatchcase(route, r) for r in routes)
                and any(fnmatch.fnmatchcase(flat, pattern.replace("[]", "#")) for pattern in patterns)):
            rule["_used"] = True
            return rule
    return None


def load_rules(path):
    rules = json.loads(Path(path).read_text()) if path else []
    for rule in rules:
        for key in ("kind", "route", "why"):
            if not rule.get(key):
                raise SystemExit(f"{path}: every rule needs {key!r}: {rule}")
        routes = rule["route"] if isinstance(rule["route"], list) else [rule["route"]]
        if rule["kind"] in ("status", "*") and any("*" in r for r in routes):
            raise SystemExit(f"{path}: a rule that explains a status must name its routes: {rule}")
        if not (rule.get("path") or rule.get("paths")):
            raise SystemExit(f"{path}: every rule needs 'path' or 'paths': {rule}")
    return rules


def unreadable(status):
    """A route neither server could be read from: a transport failure (-1) or a 5xx.
    Both servers failing the same way is not "the same", it is an unmeasured route."""
    return status < 0 or status >= 500


def first_id(listing):
    rows = listing.get("items") if isinstance(listing, dict) else listing
    if isinstance(rows, list) and rows and isinstance(rows[0], dict):
        return rows[0].get("id")
    return None


def routes_of(openapi):
    return {p.replace("/api/v1", "", 1): v for p, v in openapi["paths"].items()
            if "get" in v and not SKIP.search(p)}


def walk(a, b, rules, report):
    (name_a, base_a), (name_b, base_b) = a, b
    token_a, token_b = login(base_a), login(base_b)
    docs = [json.loads(urllib.request.urlopen(base + "/openapi.json", timeout=60).read())
            for base in (base_a, base_b)]
    routes_a, routes_b = routes_of(docs[0]), routes_of(docs[1])
    shared = sorted(set(routes_a) & set(routes_b))

    ids = {}
    for param, source in ID_SOURCES.items():
        status, listing = call(base_a, "/api/v1" + source, token_a)
        ids[param] = first_id(listing) if status == 200 else None

    stats = defaultdict(int)
    for route in shared:
        params = re.findall(r"\{(\w+)\}", route)
        if any(ids.get(p) is None for p in params):
            stats["unresolved"] += 1
            report["unresolved"].append(route)
            continue
        concrete = re.sub(r"\{(\w+)\}", lambda m: str(ids[m.group(1)]), route)
        sa, ja = call(base_a, "/api/v1" + concrete, token_a)
        sb, jb = call(base_b, "/api/v1" + concrete, token_b)
        stats["compared"] += 1
        if sa != sb:
            diff = ("status", "", f"{name_a} {sa}, {name_b} {sb}")
            (report["explained"] if explained(route, diff, rules) else report["new"]).append((route, diff))
            continue
        if unreadable(sa):
            diff = ("status", "", "both failed to answer" if sa < 0 else f"both answer {sa}")
            (report["explained"] if explained(route, diff, rules) else report["new"]).append((route, diff))
            continue
        if sa != 200:
            stats["not-200"] += 1  # a 4xx on both: the route needs a query or a state
            continue
        if (ja is NON_JSON) != (jb is NON_JSON):
            diff = ("type", "", "JSON on one side, not on the other")
            (report["explained"] if explained(route, diff, rules) else report["new"]).append((route, diff))
            continue
        if ja is NON_JSON:
            stats["not-json"] += 1
            continue
        stats["compared-json"] += 1
        found = compare(shapes(ja), shapes(jb))
        if (ja is None) != (jb is None):
            found.append(("type", "", "null on one side, a document on the other"))
        for diff in found:
            (report["explained"] if explained(route, diff, rules) else report["new"]).append((route, diff))
    report["stats"] = dict(stats)
    report["only"] = {name_a: sorted(set(routes_a) - set(routes_b)),
                      name_b: sorted(set(routes_b) - set(routes_a))}


def render(report, names):
    lines = [f"compared {report['stats'].get('compared-json', 0)} JSON routes "
             f"({report['stats']}); {len(report['explained'])} differences explained, "
             f"{len(report['new'])} NEW"]
    grouped = defaultdict(list)
    for route, (kind, path, detail) in report["new"]:
        grouped[route].append(f"    {kind:7} {path or '(whole answer)'} {detail}".rstrip())
    for route, rows in sorted(grouped.items()):
        lines.append(route)
        lines.extend(rows)
    return "\n".join(lines)


def self_test():
    a = shapes({"id": 1, "name": "x", "nested": {"on": True}, "rows": [{"k": 1}, {"k": 2, "z": None}],
                "by": {"pla basic|fff": 1}})
    b = shapes({"id": "1", "extra": 1, "nested": {"on": True}, "rows": [{"k": 1}], "by": {"abs|000": 2}})
    diffs = compare(a, b)
    assert ("type", ".id", "['num'] vs ['str']") in diffs, diffs
    assert ("a-only", ".name", "") in diffs and ("b-only", ".extra", "") in diffs, diffs
    assert ("a-only", ".rows[].z", "") in diffs, diffs
    # A map keyed by anything but a field name is one path, whatever its keys.
    assert not [d for d in diffs if ".by" in d[1] and d[1] != ".by"] or all(
        d[1] in (".by", ".by.{}") for d in diffs if d[1].startswith(".by")), diffs
    assert shapes({"by": {"a b": 1}}) == shapes({"by": {"c d": 1}})
    # Fifty keys that all look like fields are still a catalogue.
    big = shapes({"colors": {f"c{i:02d}": "x" for i in range(50)}})
    assert set(big) == {"", ".colors", ".colors.{}"}, set(big)
    # null on one side is not a type difference: a field the seed left unset.
    assert compare(shapes({"v": None}), shapes({"v": 3})) == []
    rules = [{"kind": "a-only", "route": "/printers/*", "paths": [".x", ".wled_config"], "why": "w"}]
    nested = [{"kind": "b-only", "route": "/s", "paths": [".ams[].tray[].active"], "why": "w"}]
    assert explained("/s", ("b-only", ".ams[].tray[].active", ""), nested)
    assert not explained("/s", ("b-only", ".ams[].tray[].other", ""), nested)
    assert not explained("/s", ("b-only", ".ams[].active", ""), nested)
    assert explained("/printers/1", ("a-only", ".wled_config", ""), rules)
    assert not explained("/printers/1", ("b-only", ".wled_config", ""), rules)
    assert not explained("/queue/1", ("a-only", ".wled_config", ""), rules)
    assert first_id([{"id": 7}]) == 7 and first_id({"items": [{"id": 9}]}) == 9 and first_id([]) is None
    # A printer status is a record, not a catalogue: 70 fields of mixed types stay fields.
    record = {f"field_{i}": (i if i % 2 else "x") for i in range(70)}
    assert ".field_3" in shapes({"status": record, **record}) and "" in shapes(record)
    assert ".field_3" in shapes(record)
    # A catalogue (one kind of value) nested under a field is one `{}` path.
    assert ".colors.{}" in shapes({"colors": {f"c{i:02d}": "x" for i in range(50)}})
    # A status that every route has no rule for is refused when the rules load.
    try:
        import tempfile
        with tempfile.NamedTemporaryFile("w", suffix=".json", delete=False) as f:
            json.dump([{"kind": "*", "route": "*", "paths": ["*"], "why": "x"}], f)
        load_rules(f.name)
        raise AssertionError("a rule for every status of every route was accepted")
    except SystemExit:
        pass
    assert SKIP.search("/label-templates") is None and SKIP.search("/printers/1/camera/stream-tokens") is None
    assert SKIP.search("/printers/1/camera/stream") and SKIP.search("/archives/1/download")
    assert unreadable(-1) and unreadable(500) and unreadable(504)
    assert not unreadable(200) and not unreadable(404) and not unreadable(422)
    print("self-test ok")
    return 0


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--a", help="NAME=URL")
    ap.add_argument("--b", help="NAME=URL")
    ap.add_argument("--known", help="JSON file of explained differences")
    ap.add_argument("--self-test", action="store_true")
    args = ap.parse_args()
    if args.self_test:
        return self_test()
    if not (args.a and args.b):
        ap.error("--a and --b are required")
    a, b = (tuple(x.split("=", 1)) for x in (args.a, args.b))
    report = {"new": [], "explained": [], "unresolved": []}
    rules = load_rules(args.known)
    walk(a, b, rules, report)
    print(render(report, (a[0], b[0])))
    print(f"unresolved routes, not compared ({len(report['unresolved'])}): a path parameter "
          "with no id source, or an empty list on the server the ids come from")
    for route in report["unresolved"]:
        print(f"    {route}")
    stale = [r for r in rules if not r.get("_used")]
    print(f"rules that matched nothing this run ({len(stale)}): the difference is gone, or "
          "the rule never matched")
    for rule in stale:
        print(f"    {rule['kind']} {rule['route']} {rule.get('paths') or rule.get('path')}")
    for name, only in report["only"].items():
        print(f"routes only on {name}: {len(only)}")
    return 1 if report["new"] else 0


if __name__ == "__main__":
    sys.exit(main())
