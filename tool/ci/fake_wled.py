"""A WLED controller as far as bambuddy talks to one, for the contract tests.

`GET /presets.json` and `GET /json/info` answer fixed bodies; `POST /json/state`
records its body, which `GET /_switched` hands back so a test can see that a
preset test reached WLED. `GET /plate/empty.png` and `/plate/object.png` are not
WLED's: they are the stills of an external camera over a build plate, for the
plate check. Run in its own container on the bridge network: a
process on the host is not reachable from the server's container where the
host firewall drops that traffic.
"""

import json
import struct
import zlib
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer

# Ids as WLED keys them: 0 and 251 are outside the 1..250 the server keeps,
# 7 has no name and is named by its id.
PRESETS = {
    "0": {},
    "3": {"n": "Printing green"},
    "7": {"n": ""},
    "251": {"n": "Out of range"},
}
INFO = {"name": "Shelf strip", "ver": "0.15.1"}
switched = []


def _plate(with_object):
    """A 320x180 greyscale PNG: a lit plate, with or without a dark block on it."""
    rows = b"".join(
        b"\0"
        + bytes(
            20 if with_object and 200 < x < 260 and 90 < y < 140 else 90 + x // 3
            for x in range(320)
        )
        for y in range(180)
    )

    def chunk(kind, data):
        crc = struct.pack(">I", zlib.crc32(kind + data))
        return struct.pack(">I", len(data)) + kind + data + crc

    header = struct.pack(">IIBBBBB", 320, 180, 8, 0, 0, 0, 0)
    return (
        b"\x89PNG\r\n\x1a\n"
        + chunk(b"IHDR", header)
        + chunk(b"IDAT", zlib.compress(rows))
        + chunk(b"IEND", b"")
    )


STILLS = {
    "/plate/empty.png": _plate(False),
    "/plate/object.png": _plate(True),
}


class Handler(BaseHTTPRequestHandler):
    def _answer(self, body, status=200):
        self._send(json.dumps(body).encode(), "application/json", status)

    def _send(self, data, content_type, status=200):
        self.send_response(status)
        self.send_header("Content-Type", content_type)
        self.send_header("Content-Length", str(len(data)))
        self.end_headers()
        self.wfile.write(data)

    def do_GET(self):
        answers = {"/presets.json": PRESETS, "/json/info": INFO, "/_switched": switched}
        if self.path in answers:
            self._answer(answers[self.path])
        elif self.path in STILLS:
            self._send(STILLS[self.path], "image/png")
        else:
            self._answer({"error": "not found"}, 404)

    def do_POST(self):
        if self.path != "/json/state":
            self._answer({"error": "not found"}, 404)
            return
        length = int(self.headers.get("Content-Length") or 0)
        switched.append(json.loads(self.rfile.read(length) or b"null"))
        self._answer({"on": True})


if __name__ == "__main__":
    ThreadingHTTPServer(("0.0.0.0", 80), Handler).serve_forever()
