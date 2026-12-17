#!/usr/bin/env python3
"""Read-only RevenueCat inspect: find project for this app. Key from env."""
import json
import os
import urllib.error
import urllib.request

KEY = os.environ.get("REVENUECAT_DEV_KEY", "").strip()
if not KEY:
    print("RESULT missing_secret REVENUECAT_DEV_KEY")
    raise SystemExit(1)


def get(path):
    req = urllib.request.Request(
        "https://api.revenuecat.com" + path,
        headers={"Authorization": f"Bearer {KEY}",
                 "Content-Type": "application/json"})
    try:
        with urllib.request.urlopen(req, timeout=60) as r:
            return r.status, json.loads(r.read().decode() or "{}")
    except urllib.error.HTTPError as e:
        return e.code, json.loads(e.read().decode() or "{}")


status, data = get("/v2/projects?limit=100")
print("PROJECTS", status)
items = data.get("items", [])
print("PROJECTS_COUNT", len(items))
found = [p for p in items if "realestate" in (p.get("name") or "").lower()]
print("TARGET_FOUND", bool(found))
for p in found:
    print("PROJECT", p.get("id"), repr(p.get("name")))
    s2, apps = get(f"/v2/projects/{p['id']}/apps?limit=100")
    print("APPS", s2, len(apps.get("items", [])))
    for a in apps.get("items", []):
        print("APP", a.get("id"), a.get("type"), a.get("name"),
              a.get("bundle_id") or a.get("package_name"))
        print("APP_KEYS", sorted(a.keys()))
        for k in ("public_api_key", "api_key"):
            if a.get(k):
                print("PUBLIC_KEY_PRESENT", a.get("type"), k,
                      str(a[k])[:5] + "...")
    s3, prods = get(f"/v2/projects/{p['id']}/products?limit=100")
    print("PRODUCTS", s3, len(prods.get("items", [])))
    for pr in prods.get("items", []):
        print("PRODUCT", pr.get("store_identifier"), pr.get("type"))
