#!/usr/bin/env python3
"""Publishes the web app and the table service to Cloudflare.

    server/deploy.py --check              tries the key, and changes nothing
    server/deploy.py HOST                 publishes to HOST, like app.example.com

Build the app first with tool/build_web.sh. The API key is read from the file
in CLOUDFLARE_TOKEN_FILE (~/.cloudflare_workers_token by default) and is never
shown. It needs these permissions:

    Account > Workers Scripts > Edit
    Zone > Workers Routes > Edit, and Zone > Zone > Read, for HOST's domain
"""

import base64
import hashlib
import json
import mimetypes
import os
import secrets
import sys
import urllib.error
import urllib.parse
import urllib.request
from pathlib import Path

API = "https://api.cloudflare.com/client/v4"
NAME = "witch-hunt"
ROOT = Path(__file__).resolve().parent.parent
BUILD = ROOT / "build/web"
# Not part of the app: debugging symbols, and engines it doesn't use.
SKIPPED = (".symbols", ".map", ".last_build_id")


def read_token():
    path = Path(os.environ.get("CLOUDFLARE_TOKEN_FILE", "~/.cloudflare_workers_token")).expanduser()
    if not path.exists():
        sys.exit(f"No key in {path}")
    if path.stat().st_mode & 0o077:
        sys.exit(f"Other people can read {path}. Run: chmod 600 {path}")
    return path.read_text().strip()


def call(method, path, token, body=None, content_type="application/json"):
    if isinstance(body, (dict, list)):
        body = json.dumps(body).encode()
    request = urllib.request.Request(
        API + path, data=body, method=method, headers={"authorization": f"Bearer {token}", "user-agent": "deploy.py"}
    )
    if body is not None:
        request.add_header("content-type", content_type)
    try:
        with urllib.request.urlopen(request, timeout=120) as response:
            return json.load(response)["result"]
    except urllib.error.HTTPError as error:
        try:
            reasons = "; ".join(f"{e['message']} ({e['code']})" for e in json.load(error)["errors"])
        except (ValueError, KeyError):
            reasons = error.reason
        raise SystemExit(f"Cloudflare refused {method} {path.split('?')[0]}: HTTP {error.code}: {reasons}")


def multipart(parts):
    boundary = secrets.token_hex(16)
    out = []
    for name, filename, content_type, data in parts:
        extra = f'; filename="{filename}"' if filename else ""
        out += [
            f'--{boundary}\r\ncontent-disposition: form-data; name="{name}"{extra}\r\ncontent-type: {content_type}\r\n\r\n'.encode(),
            data,
            b"\r\n",
        ]
    return b"".join([*out, f"--{boundary}--\r\n".encode()]), f"multipart/form-data; boundary={boundary}"


def find_zone(host, token):
    labels = host.split(".")
    for i in range(len(labels) - 1):
        zones = call("GET", "/zones?" + urllib.parse.urlencode({"name": ".".join(labels[i:])}), token)
        if zones:
            return zones[0]
    sys.exit(f"The key can't see a domain for {host}")


def files():
    for path in sorted(BUILD.rglob("*")):
        if path.is_file() and not path.name.endswith(SKIPPED) and (
            "canvaskit" not in path.parts or path.parent.name == "canvaskit" and path.name.startswith("canvaskit.")
        ):
            yield "/" + path.relative_to(BUILD).as_posix(), path


def upload_assets(account, token):
    by_hash, manifest = {}, {}
    for address, path in files():
        data = path.read_bytes()
        digest = hashlib.sha256(data + path.suffix.encode()).hexdigest()[:32]
        manifest[address] = {"hash": digest, "size": len(data)}
        by_hash[digest] = path
    session = call("POST", f"/accounts/{account}/workers/scripts/{NAME}/assets-upload-session", token, {"manifest": manifest})
    done = session["jwt"]
    for bucket in session.get("buckets") or []:
        parts = []
        for digest in bucket:
            path = by_hash[digest]
            kind = mimetypes.guess_type(path.name)[0] or "application/octet-stream"
            parts.append((digest, digest, kind, base64.b64encode(path.read_bytes())))
        body, content_type = multipart(parts)
        answer = call("POST", f"/accounts/{account}/workers/assets/upload?base64=true", session["jwt"], body, content_type)
        done = answer.get("jwt") or done
    sent = sum(len(bucket) for bucket in session.get("buckets") or [])
    print(f"App: {len(manifest)} files, {sent} of them new")
    return done


def main():
    if len(sys.argv) != 2:
        sys.exit(__doc__)
    token = read_token()
    if sys.argv[1] == "--check":
        print("Key:", call("GET", "/user/tokens/verify", token)["status"])
        for zone in call("GET", "/zones", token):
            print("Domain:", zone["name"])
            scripts = call("GET", f"/accounts/{zone['account']['id']}/workers/scripts", token)
            print("Workers there now:", ", ".join(s["id"] for s in scripts) or "none")
        return

    host = sys.argv[1].lower()
    if not (BUILD / "sw.js").exists():
        sys.exit("Build the app first: tool/build_web.sh")
    zone = find_zone(host, token)
    account = zone["account"]["id"]

    metadata = {
        "main_module": "worker.js",
        "compatibility_date": "2026-12-01",
        "assets": {"jwt": upload_assets(account, token), "config": {
            "html_handling": "auto-trailing-slash",
            # The worker sees these first, to send http visitors to https.
            "run_worker_first": ["/", "/index.html"],
        }},
        "bindings": [
            {"type": "assets", "name": "ASSETS"},
            {"type": "durable_object_namespace", "name": "TABLES", "class_name": "Table"},
        ],
    }
    scripts = call("GET", f"/accounts/{account}/workers/scripts", token)
    if not any(s["id"] == NAME and s.get("migration_tag") for s in scripts):
        metadata["migrations"] = {"new_tag": "v1", "new_sqlite_classes": ["Table"]}
    body, content_type = multipart([
        ("metadata", None, "application/json", json.dumps(metadata).encode()),
        ("worker.js", "worker.js", "application/javascript+module", (ROOT / "server/worker.js").read_bytes()),
    ])
    call("PUT", f"/accounts/{account}/workers/scripts/{NAME}", token, body, content_type)
    print("Service: published")

    call("PUT", f"/accounts/{account}/workers/domains", token,
         {"environment": "production", "hostname": host, "service": NAME, "zone_id": zone["id"]})
    print(f"Address: https://{host}")


if __name__ == "__main__":
    main()
