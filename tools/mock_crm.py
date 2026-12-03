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
import base64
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
    "V-005": {
        "nomorvisit": "V-005",
        "status": "waiting",
        "levelone_validation": True,
        "company": "DTP",
        "name": "Belum Validasi Data",
        "visitfordescription": "validasidata=false",
        "photo_data": "",
        "checkin_at": "",
    },
    "V-006": {
        "nomorvisit": "V-006",
        "status": "in",
        "levelone_validation": True,
        "company": "DTP",
        "name": "Restricted Area",
        "visitfordescription": "Masih di Data Hall",
        "photo_data": "",
        "checkin_at": "2026-01-01T09:00:00.000Z",
    },
}

ACTIVE_RESTRICTIONS = {"V-006": 1}

EXPECTED_AUTH = None


def _rejection(code, status, data, error=True):
    return {
        "nomorvisit": code,
        "status": status,
        "error": error,
        "detail": "",
        "data": data,
    }


class Handler(BaseHTTPRequestHandler):
    def _json(self, status, payload):
        body = json.dumps(payload).encode("utf-8")
        self.send_response(status)
        self.send_header("Content-Type", "application/json")
        self.send_header("Content-Length", str(len(body)))
        self.end_headers()
        self.wfile.write(body)

    def _authorized(self):
        if EXPECTED_AUTH is None:
            return True
        header = self.headers.get("Authorization", "")
        return header == EXPECTED_AUTH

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
            if not self._authorized():
                print("[mock-crm] GET detail -> Not Authentication", flush=True)
                self._json(400, _rejection("", "Not Authentication", {}))
                return
            code = parts[3]
            visitor = VISITORS.get(code)
            if visitor is None:
                print(f"[mock-crm] GET detail {code} -> ERROR (not found)", flush=True)
                self._json(400, _rejection(code, "ERROR", {}))
                return
            if visitor["status"] == "out":
                print(f"[mock-crm] GET detail {code} -> Your status is out", flush=True)
                self._json(
                    400,
                    _rejection(code, "Your status is out", visitor, error=False),
                )
                return
            if code == "V-004":
                print(f"[mock-crm] GET detail {code} -> Not Validation Level One", flush=True)
                self._json(
                    400,
                    _rejection(code, "Not Validation Level One", visitor),
                )
                return
            if code == "V-005":
                print(f"[mock-crm] GET detail {code} -> Not Validation", flush=True)
                self._json(400, _rejection(code, "Not Validation", visitor))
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
            if not self._authorized():
                print("[mock-crm] PUT status -> Not Authentication", flush=True)
                self._json(400, _rejection("", "Not Authentication", {}))
                return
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

            active = ACTIVE_RESTRICTIONS.get(code, 0)
            if status == "out" and active:
                print(
                    f"[mock-crm] PUT {code} -> 409 active restricted area",
                    flush=True,
                )
                self._json(
                    409,
                    {
                        "error": "Visitor still has active restricted area.",
                        "code": "active_restricted_area",
                        "active_restrictions": active,
                    },
                )
                return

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
    global EXPECTED_AUTH
    parser = argparse.ArgumentParser(description="Mock CRM untuk kiosk")
    parser.add_argument("--host", default="127.0.0.1")
    parser.add_argument("--port", type=int, default=8002)
    parser.add_argument(
        "--username",
        default=None,
        help="Jika diisi, Basic Auth wajib cocok (untuk uji Not Authentication)",
    )
    parser.add_argument("--password", default="")
    args = parser.parse_args()

    if args.username is not None:
        token = base64.b64encode(
            f"{args.username}:{args.password}".encode("utf-8")
        ).decode("ascii")
        EXPECTED_AUTH = f"Basic {token}"

    server = ThreadingHTTPServer((args.host, args.port), Handler)
    print(
        f"[mock-crm] listening on http://{args.host}:{args.port}/",
        flush=True,
    )
    print(
        "[mock-crm] kode uji: V-001 (waiting), V-002 (in), "
        "V-003 (out), V-004 (Not Validation Level One), "
        "V-005 (Not Validation), V-006 (checkout 409 restricted area); "
        "kode lain -> ERROR (404 envelope)",
        flush=True,
    )
    if EXPECTED_AUTH is not None:
        print(
            "[mock-crm] Basic Auth diwajibkan; kredensial salah -> "
            "Not Authentication",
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
