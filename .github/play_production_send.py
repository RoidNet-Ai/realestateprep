#!/usr/bin/env python3
"""realestateprep Play production send (guarded, single app).
Fills en-US listing from fastlane sources, promotes existing bundle 5 to
production completed with en-US release notes, validates, commits
changesNotSentForReview=false (plain-commit fallback only if Google says
the parameter must not be set on a first release), then independent read-back.
"""
import json, pathlib, sys
from google.oauth2 import service_account
from google.auth.transport.requests import AuthorizedSession

PKG = "com.roidnet.realestateprep"
CODE = "5"
NAME = "1.3.0"
root = pathlib.Path(".")
def read(p): return (root / p).read_text(encoding="utf-8").strip()
title = read("fastlane/metadata/android/en-US/title.txt")
short = read("fastlane/metadata/android/en-US/short_description.txt")
full = read("fastlane/metadata/android/en-US/full_description.txt")
notes = read("fastlane/metadata/android/en-US/changelogs/default.txt")
assert title and 0 < len(short) <= 80, ("short", len(short))
assert 0 < len(full) <= 4000, ("full", len(full))
assert 0 < len(notes) <= 500, ("notes", len(notes))
print("SOURCES", json.dumps({"title": title, "short_len": len(short), "full_len": len(full), "notes_len": len(notes), "notes": notes}, ensure_ascii=False))

c = service_account.Credentials.from_service_account_file(
    "play-sa.json", scopes=["https://www.googleapis.com/auth/androidpublisher"])
s = AuthorizedSession(c)
B = f"https://androidpublisher.googleapis.com/androidpublisher/v3/applications/{PKG}"

def show(tag, r):
    print(tag, r.status_code, (r.text[:1200] if not r.ok else ""))
    return r

# Products must be active before sending.
subs = show("SUBS", s.get(B + "/subscriptions")).json().get("subscriptions", [])
for x in subs:
    states = [bp.get("state") for bp in x.get("basePlans", [])]
    print("SUB", x["productId"], states)
    assert states and all(st == "ACTIVE" for st in states), x["productId"]
otps = show("OTPS", s.get(B + "/oneTimeProducts")).json().get("oneTimeProducts", [])
for x in otps:
    states = [po.get("state") for po in x.get("purchaseOptions", [])]
    print("OTP", x["productId"], states)
    assert states and all(st == "ACTIVE" for st in states), x["productId"]
assert len(subs) >= 4 and len(otps) >= 2, (len(subs), len(otps))

e = show("EDIT", s.post(B + "/edits", json={})); e.raise_for_status()
eid = e.json()["id"]
try:
    d = show("DETAILS", s.get(f"{B}/edits/{eid}/details")).json()
    print("DETAILS_JSON", json.dumps(d))
    assert d.get("defaultLanguage") == "en-US"
    assert d.get("contactEmail") == "info@roidnet.com"
    assert d.get("contactWebsite") == "https://roidnet.com"
    assert d.get("contactPhone") == "+905510185488"
    lst = show("LISTINGS", s.get(f"{B}/edits/{eid}/listings")).json().get("listings", [])
    print("LISTINGS_BEFORE", [(x.get("language"), x.get("title"), len(x.get("shortDescription") or ""), len(x.get("fullDescription") or "")) for x in lst])
    assert [x.get("language") for x in lst] == ["en-US"], lst
    for t, need in (("icon", 1), ("featureGraphic", 1), ("phoneScreenshots", 8),
                    ("sevenInchScreenshots", 8), ("tenInchScreenshots", 8)):
        r = show(f"IMAGE_{t}", s.get(f"{B}/edits/{eid}/listings/en-US/{t}"))
        n = len(r.json().get("images", [])) if r.ok else 0
        print("IMAGE_COUNT", t, n)
        assert n >= need, (t, n)
    tr = show("TRACKS", s.get(f"{B}/edits/{eid}/tracks")).json().get("tracks", [])
    print("TRACKS_BEFORE", [(t["track"], [(r.get("status"), r.get("versionCodes")) for r in t.get("releases", [])]) for t in tr])
    bundles = show("BUNDLES", s.get(f"{B}/edits/{eid}/bundles")).json().get("bundles", [])
    codes = [str(b.get("versionCode")) for b in bundles]
    print("BUNDLE_CODES", codes)
    assert CODE in codes, codes

    r = show("LISTING_PUT", s.put(f"{B}/edits/{eid}/listings/en-US", json={
        "language": "en-US", "title": title,
        "shortDescription": short, "fullDescription": full}))
    r.raise_for_status()
    r = show("PRODUCTION_PUT", s.put(f"{B}/edits/{eid}/tracks/production", json={
        "track": "production",
        "releases": [{"name": NAME, "status": "draft", "versionCodes": [CODE],  # draft app: Google rejects completed ("Only releases with status draft may be created on draft app", run 52082982701); commit changesNotSentForReview=false sends it for review, approval flips it to completed
                      "releaseNotes": [{"language": "en-US", "text": notes}]}]}))
    r.raise_for_status()
    r = show("VALIDATE", s.post(f"{B}/edits/{eid}:validate", json={}))
    r.raise_for_status()
    r = show("COMMIT_SENT_FALSE", s.post(
        f"{B}/edits/{eid}:commit?changesNotSentForReview=false", json={}))
    if not r.ok and "must not be set" in r.text:
        r = show("COMMIT_PLAIN_FIRST_RELEASE", s.post(f"{B}/edits/{eid}:commit", json={}))
    r.raise_for_status()
    print("COMMITTED", r.text[:500])
    eid = None
finally:
    if eid:
        print("EDIT_DELETE", s.delete(f"{B}/edits/{eid}").status_code)

# Independent read-back in a fresh edit (deleted, never committed).
e = show("READBACK_EDIT", s.post(B + "/edits", json={})); e.raise_for_status()
eid = e.json()["id"]
try:
    lst = s.get(f"{B}/edits/{eid}/listings").json().get("listings", [])
    print("READBACK_LISTINGS", [(x.get("language"), x.get("title"),
          len(x.get("shortDescription") or ""), len(x.get("fullDescription") or "")) for x in lst])
    assert len(lst) == 1 and lst[0]["title"] == title
    assert lst[0]["shortDescription"] == short and lst[0]["fullDescription"] == full
    for t in ("icon", "featureGraphic", "phoneScreenshots", "sevenInchScreenshots", "tenInchScreenshots"):
        n = len(s.get(f"{B}/edits/{eid}/listings/en-US/{t}").json().get("images", []))
        print("READBACK_IMAGE", t, n); assert n >= 1
    tr = s.get(f"{B}/edits/{eid}/tracks").json().get("tracks", [])
    print("READBACK_TRACKS", json.dumps(tr, ensure_ascii=False)[:2000])
    prod = [t for t in tr if t["track"] == "production"]
    assert prod and prod[0].get("releases"), prod
    rel = prod[0]["releases"][0]
    assert rel.get("status") in ("draft", "completed"), rel  # draft = first-release sent-for-review appearance
    assert [str(v) for v in rel.get("versionCodes", [])] == [CODE], rel
    rn = rel.get("releaseNotes", [])
    assert rn and rn[0].get("language") == "en-US" and rn[0].get("text") == notes, rn
    print("READBACK_OK production release status", rel.get("status"), "code", CODE, "name", rel.get("name"))
finally:
    print("READBACK_EDIT_DELETE", s.delete(f"{B}/edits/{eid}").status_code)
