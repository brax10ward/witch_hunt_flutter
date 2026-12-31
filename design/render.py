"""Turns build/art/*.svg into assets/art/*.webp, using Chrome on port 9333.

Start Chrome with --headless --remote-debugging-port=9333 first.
Needs websocket-client and Pillow.
"""
import base64
import io
import itertools
import json
import re
import sys
import urllib.request
from pathlib import Path

import websocket
from PIL import Image

WIDTH = {"app_icon": 1024, "cover": 1290, "skull": 640, "ornament": 720}

req = urllib.request.Request("http://127.0.0.1:9333/json/new?about:blank", method="PUT")
page = json.load(urllib.request.urlopen(req))
ws = websocket.create_connection(page["webSocketDebuggerUrl"], suppress_origin=True, max_size=None)
ids = itertools.count(1)


def cmd(method, **params):
    i = next(ids)
    ws.send(json.dumps({"id": i, "method": method, "params": params}))
    while True:
        m = json.loads(ws.recv())
        if m.get("id") == i:
            return m["result"]


def app_icons(im):
    """Fills every size that the web, iOS and Android projects ask for."""
    for path in [
        Path("web/favicon.png"),
        *Path("web/icons").glob("*.png"),
        *Path("ios/Runner/Assets.xcassets/AppIcon.appiconset").glob("*.png"),
        *Path("android/app/src/main/res").glob("mipmap-*/ic_launcher.png"),
    ]:
        size = Image.open(path).size if path.stem != "favicon" else (48, 48)
        im.resize(size, Image.LANCZOS).save(path, optimize=True)
    print("app icons")


for f in sorted(Path("build/art").glob("*.svg")):
    if len(sys.argv) > 1 and f.stem not in sys.argv[1:]:
        continue
    svg = f.read_text()
    _, _, w, h = map(float, re.search(r'viewBox="([^"]+)"', svg)[1].split())
    out = WIDTH.get(f.stem, 384)
    cmd("Emulation.setDeviceMetricsOverride", width=int(w), height=int(h), deviceScaleFactor=out / w * 2, mobile=False)
    cmd("Emulation.setDefaultBackgroundColorOverride", color={"r": 0, "g": 0, "b": 0, "a": 0})
    frame = cmd("Page.getFrameTree")["frameTree"]["frame"]["id"]
    cmd("Page.setDocumentContent", frameId=frame, html=f"<style>body{{margin:0}}svg{{display:block;width:{w}px;height:{h}px}}</style>{svg}")
    shot = cmd("Page.captureScreenshot", format="png")["data"]
    im = Image.open(io.BytesIO(base64.b64decode(shot))).resize((out, round(out * h / w)), Image.LANCZOS)
    if f.stem == "app_icon":
        app_icons(im.convert("RGB"))
        continue
    if f.stem == "cover":
        im = im.convert("RGB")
    im.save(f"assets/art/{f.stem}.webp", quality=80, alpha_quality=90, method=6)
    print(f.stem, im.size, Path(f"assets/art/{f.stem}.webp").stat().st_size // 1024, "KB")
urllib.request.urlopen(f"http://127.0.0.1:9333/json/close/{page['id']}")
