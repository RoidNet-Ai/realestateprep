#!/usr/bin/env python3
"""Read-only ASC inspect: does an app with this bundle id exist?"""
import json
import os
import time
import urllib.error
import urllib.request

import jwt  # PyJWT, installed in the workflow

key_id = os.environ["ASC_KEY_ID"]
issuer = os.environ["ASC_ISSUER_ID"]
pem = os.environ["ASC_KEY_P8"].replace("\\n", "\n")
if "BEGIN" not in pem:
    body = "".join(pem.split())
    lines = [body[i:i + 64] for i in range(0, len(body), 64)]
    pem = "-----BEGIN PRIVATE KEY-----\n" + "\n".join(lines) + "\n-----END PRIVATE KEY-----\n"
token = jwt.encode(
    {"iss": issuer, "iat": int(time.time()), "exp": int(time.time()) + 600,
     "aud": "appstoreconnect-v1"},
    pem, algorithm="ES256", headers={"kid": key_id, "typ": "JWT"})
req = urllib.request.Request(
    "https://api.appstoreconnect.apple.com/v1/apps"
    "?filter[bundleId]=com.roidnet.realestateprep",
    headers={"Authorization": f"Bearer {token}"})
try:
    with urllib.request.urlopen(req, timeout=60) as r:
        data = json.loads(r.read().decode())
        print("ASC_APPS", r.status, len(data.get("data", [])))
        for a in data.get("data", []):
            print("APP", a["id"], a["attributes"].get("name"),
                  a["attributes"].get("bundleId"))
        print("TARGET_FOUND", bool(data.get("data")))
except urllib.error.HTTPError as e:
    print("ASC_APPS", e.code, e.read().decode()[:400])
