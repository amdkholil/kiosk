#!/usr/bin/env python3
"""Mock CRM untuk mencoba kiosk tanpa backend asli.

Endpoint yang didukung:
  GET  /visitor/api/detail/<code>
  PUT  /visitor/api/<code>/status
  GET  /health

Jalankan:
  python3 tools/mock_crm.py --port 8002
"""

import argparse
import json
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from urllib.parse import parse_qs, urlparse

VISITORS = {
    "V-001": {
        "nomorvisit": "V-001",
        "status": "waiting",
        "levelone_validation": True,
        "company": "DTP",
        "name": "Budi Santoso",
        "visitfordescription": "Meeting lantai 2",
        "photo_data": "",
        "checkin_at": "",
    },
    "V-002": {
        "nomorvisit": "V-002",
        "status": "in",
        "levelone_validation": True,
        "company": "AREA31",
        "name": "Siti Aminah",
        "visitfordescription": "Interview",
        "photo_data": "",
        "checkin_at": "2026-01-01T09:00:00.000Z",
    },
    "V-003": {
        "nomorvisit": "V-003",
        "status": "out",
        "levelone_validation": True,
        "company": "DTP",
        "name": "Andi Wijaya",
        "visitfordescription": "Delivery",
        "photo_data": "",
        "checkin_at": "2026-01-01T08:00:00.000Z",
        "checkout_at": "2026-01-01T10:00:00.000Z",
    },
    "V-004": {
        "nomorvisit": "V-004",
        "status": "waiting",
        "levelone_validation": False,
        "company": "DTP",
        "name": "Belum Divalidasi",
        "visitfordescription": "Menunggu approval security",
        "photo_data": "",
        "checkin_at": "",
    },
}


class Handler(BaseHTTPRequestHandler):
    def _json(self, status, payload):
        body = json.dumps(payload).encode("utf-8")
        self.send_response(status)
        self.send_header("Content-Type", "application/json")
        self.send_header("Content-Length", str(len(body)))
        self.end_headers()
        self.wfile.write(body)

    def do_GET(self):
        path = urlparse(self.path).path
        if path == "/health":
            self._json(200, {"ok": True})
            return
        parts = path.strip("/").split("/")
        if (
            len(parts) == 4
            and parts[0] == "visitor"
            and parts[1] == "api"
            and parts[2] == "detail"
        ):
            code = parts[3]
            visitor = VISITORS.get(code)
            if visitor is None:
                self._json(404, {"error": "visitor tidak ditemukan"})
                return
            print(
                f"[mock-crm] GET detail {code} -> {visitor['status']}",
                flush=True,
            )
            self._json(200, visitor)
            return
        self._json(404, {"error": "endpoint tidak dikenal"})

    def do_PUT(self):
        path = urlparse(self.path).path
        parts = path.strip("/").split("/")
        if (
            len(parts) == 4
            and parts[0] == "visitor"
            and parts[1] == "api"
            and parts[3] == "status"
        ):
            code = parts[2]
            visitor = VISITORS.get(code)
            if visitor is None:
                self._json(404, {"error": "visitor tidak ditemukan"})
                return
            length = int(self.headers.get("Content-Length", "0"))
            raw = self.rfile.read(length).decode("utf-8")
            form = parse_qs(raw)
            status = form.get("status", [""])[0]
            photo = form.get("photo_data", [""])[0]
            checkin_at = form.get("checkin_at", [""])[0]
            checkout_at = form.get("checkout_at", [""])[0]

            visitor["status"] = status
            visitor["photo_data"] = ""
            if checkin_at:
                visitor["checkin_at"] = checkin_at
            if checkout_at:
                visitor["checkout_at"] = checkout_at

            print(
                f"[mock-crm] PUT {code} -> status={status}, "
                f"photo={len(photo)} chars, "
                f"checkin_at={checkin_at or '-'}, "
                f"checkout_at={checkout_at or '-'}",
                flush=True,
            )
            self._json(200, {"ok": True, "status": status})
            return
        self._json(404, {"error": "endpoint tidak dikenal"})

    def log_message(self, fmt, *args):
        # Jangan log setiap request (Basic Auth/photo tidak perlu masuk log).
        return


def main():
    parser = argparse.ArgumentParser(description="Mock CRM untuk kiosk")
    parser.add_argument("--host", default="127.0.0.1")
    parser.add_argument("--port", type=int, default=8002)
    args = parser.parse_args()

    server = ThreadingHTTPServer((args.host, args.port), Handler)
    print(
        f"[mock-crm] listening on http://{args.host}:{args.port}/",
        flush=True,
    )
    print(
        "[mock-crm] kode uji: V-001 (waiting), V-002 (in), "
        "V-003 (out), V-004 (belum validasi)",
        flush=True,
    )
    try:
        server.serve_forever()
    except KeyboardInterrupt:
        print("\n[mock-crm] stopped", flush=True)
    finally:
        server.server_close()


if __name__ == "__main__":
    main()
