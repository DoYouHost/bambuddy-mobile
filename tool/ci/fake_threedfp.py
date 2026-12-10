"""A stand-in 3D Filament Profiles for the contract tests (server #2981).

The server is pointed at it with THREEDFP_BASE_URL. It speaks what
backend/app/services/threedfp.py asks for: the device grant, /me and the
filament routes. Barcodes:

    4012345678901  two filaments (summaries)
    4000000000018  one filament
    4999999999999  429, the monthly limit
    anything else  none

A device code is approved on its second poll.
"""

import json
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from urllib.parse import parse_qs, urlparse

TOKEN = "fake-3dfp-token"
polls: dict[str, int] = {}
codes = 0

SUMMARIES = {
    101: {"id": 101, "brand_name": "Prusament", "material": "PLA", "color": "Galaxy Black", "rgb": "#222222"},
    102: {"id": 102, "brand_name": "Polymaker", "material": "PETG", "color": "Teal", "rgb": "009999"},
}


def full(filament_id: int) -> dict:
    return {
        **SUMMARIES[filament_id],
        "material_type": "Basic",
        "bambu_filament_id": None,
        "discontinued": filament_id == 102,
        "url": f"https://3dfilamentprofiles.com/filament/details/{filament_id}",
        "nominal_weight": 1000,
        "spool_weight": 201,
        "temp_min": 210,
        "temp_max": 230,
        "stores": [
            {"region": "eu", "price": 29.99, "currency": "EUR", "availability": "in_stock", "url": "https://3dfp.to/a"},
            {"region": "us", "price": None, "currency": None, "availability": "out_of_stock", "url": "https://3dfp.to/b"},
            # Dropped by the server: not https.
            {"region": "xx", "url": "http://3dfp.to/c"},
        ],
    }


class Handler(BaseHTTPRequestHandler):
    def reply(self, status: int, body: object, headers: dict | None = None) -> None:
        data = json.dumps(body).encode()
        self.send_response(status)
        self.send_header("Content-Type", "application/json")
        self.send_header("Content-Length", str(len(data)))
        for key, value in (headers or {}).items():
            self.send_header(key, value)
        self.end_headers()
        self.wfile.write(data)

    def do_POST(self) -> None:
        global codes
        form = parse_qs(self.rfile.read(int(self.headers.get("Content-Length") or 0)).decode())
        path = urlparse(self.path).path
        if path == "/api/v1/oauth/device/code":
            codes += 1
            self.reply(200, {
                "device_code": f"device-{codes}",
                "user_code": "ABCD-1234",
                "verification_uri": "https://3dfilamentprofiles.com/device",
                "verification_uri_complete": "https://3dfilamentprofiles.com/device?code=ABCD-1234",
                "interval": 1,
                "expires_in": 600,
            })
        elif path == "/api/v1/oauth/token":
            code = form.get("device_code", [""])[0]
            polls[code] = polls.get(code, 0) + 1
            if polls[code] < 2:
                self.reply(400, {"error": "authorization_pending"})
            else:
                self.reply(200, {"access_token": TOKEN, "token_type": "Bearer"})
        elif path == "/api/v1/oauth/revoke":
            self.reply(200, {})
        else:
            self.reply(404, {"error": {"code": "not_found"}})

    def do_GET(self) -> None:
        url = urlparse(self.path)
        if self.headers.get("Authorization") != f"Bearer {TOKEN}":
            self.reply(401, {"error": {"code": "invalid_key", "message": "Unknown token"}})
            return
        if url.path == "/api/v1/me":
            self.reply(200, {
                "account": {"email": "contract@example.com"},
                "plan": "free",
                "active_scopes": ["filaments:read"],
                "quota": {"limit": 100, "remaining": 97, "resets_at": "2027-01-01T00:00:00Z"},
                "upgrade_url": "https://3dfilamentprofiles.com/upgrade",
            })
        elif url.path == "/api/v1/filaments":
            gtin = parse_qs(url.query).get("gtin", [""])[0]
            if gtin == "4999999999999":
                self.reply(429, {"error": {"code": "rate_limited"}}, {"Retry-After": "3600"})
                return
            found = {"4012345678901": [101, 102], "4000000000018": [101]}.get(gtin, [])
            self.reply(200, {"data": [SUMMARIES[i] for i in found]})
        elif url.path.startswith("/api/v1/filaments/"):
            filament_id = int(url.path.rsplit("/", 1)[1])
            if filament_id in SUMMARIES:
                self.reply(200, full(filament_id))
            else:
                self.reply(404, {"error": {"code": "not_found"}})
        else:
            self.reply(404, {"error": {"code": "not_found"}})


ThreadingHTTPServer(("0.0.0.0", 80), Handler).serve_forever()
