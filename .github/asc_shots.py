#!/usr/bin/env python3
"""Read-only: what screenshots does the live App Store listing hold?"""
import json
import os
import time
import urllib.request

import jwt

KEY_ID = os.environ["ASC_KEY_ID"]
ISSUER = os.environ["ASC_ISSUER_ID"]
PEM = os.environ["ASC_KEY_P8"].replace("\\n", "\n")
if "BEGIN" not in PEM:
    body = "".join(PEM.split())
    lines = [body[i:i + 64] for i in range(0, len(body), 64)]
    PEM = ("-----BEGIN PRIVATE KEY-----\n" + "\n".join(lines)
           + "\n-----END PRIVATE KEY-----\n")
TOKEN = jwt.encode(
    {"iss": ISSUER, "iat": int(time.time()), "exp": int(time.time()) + 600,
     "aud": "appstoreconnect-v1"},
    PEM, algorithm="ES256", headers={"kid": KEY_ID, "typ": "JWT"})


def get(path):
    req = urllib.request.Request(
        "https://api.appstoreconnect.apple.com" + path,
        headers={"Authorization": f"Bearer {TOKEN}"})
    with urllib.request.urlopen(req, timeout=60) as r:
        return json.loads(r.read().decode())


apps = get("/v1/apps?filter[bundleId]=com.roidnet.realestateprep")
if not apps["data"]:
    print("NO_APP")
    raise SystemExit(0)
app_id = apps["data"][0]["id"]
print("APP", app_id, apps["data"][0]["attributes"].get("name"))

versions = get(f"/v1/apps/{app_id}/appStoreVersions?limit=10")
for v in versions["data"]:
    print("VERSION", v["id"], v["attributes"].get("versionString"),
          v["attributes"].get("appStoreState"))
    locs = get(f"/v1/appStoreVersions/{v['id']}/appStoreVersionLocalizations?limit=50")
    for loc in locs["data"]:
        locale = loc["attributes"].get("locale")
        sets = get(f"/v1/appStoreVersionLocalizations/{loc['id']}/appScreenshotSets")
        if not sets["data"]:
            print("  LOCALE", locale, "NO_SCREENSHOT_SETS")
        for s in sets["data"]:
            dtype = s["attributes"].get("screenshotDisplayType")
            shots = get(f"/v1/appScreenshotSets/{s['id']}/appScreenshots?limit=20")
            names = []
            for sh in shots["data"]:
                asset = sh["attributes"].get("imageAsset") or {}
                names.append(f"{sh['attributes'].get('fileName')}"
                             f"[{asset.get('width')}x{asset.get('height')}]")
            print("  LOCALE", locale, dtype, len(names), "|".join(names))
