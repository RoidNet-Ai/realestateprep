#!/usr/bin/env python3
"""Refuse to produce store art from a build that carries Google test ad ids.

Exit 0 and print the publisher the art would be made with when the committed ad
ids are real; exit 1 and print what was found when any of them is a test id.

A test ad on a store screenshot is worse than a thin set, so this is a gate and
not a warning: the composer calls it before it draws anything. See
store/art_contract.md.

Usage: python3 store/check_ads_ready.py [--json]
"""
import json
import os
import re
import sys

TEST_PUBLISHER = "3940256099942544"  # Google's public test publisher
ID_RE = re.compile(r"ca-app-pub-(\d{16})[~/](\d+)")

SOURCES = [
    "lib/core/ads/ad_config.dart",
    "android/gradle.properties",
    "ios/Flutter/AdMob.xcconfig",
    "ios/Runner/Info.plist",
]


def main():
    root = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
    found = {}      # source -> list of (publisher, unit)
    test_hits = []  # (source, line number, id)
    missing = []

    for rel in SOURCES:
        path = os.path.join(root, rel)
        if not os.path.exists(path):
            missing.append(rel)
            continue
        with open(path, encoding="utf-8", errors="replace") as fh:
            for n, line in enumerate(fh, 1):
                # Skip the guard itself and comments: only real id literals count.
                for pub, unit in ID_RE.findall(line):
                    found.setdefault(rel, []).append(pub)
                    if pub == TEST_PUBLISHER:
                        test_hits.append((rel, n, "ca-app-pub-%s/%s" % (pub, unit)))

    env_hits = [
        (k, v) for k, v in os.environ.items()
        if k.upper().startswith("ADMOB_") and TEST_PUBLISHER in v
    ]

    publishers = sorted({p for v in found.values() for p in v})
    result = {
        "ready": not test_hits and not env_hits,
        "publishers": publishers,
        "sources_read": sorted(found),
        "sources_missing": missing,
        "test_ids_in_files": [{"file": f, "line": n, "id": i} for f, n, i in test_hits],
        "test_ids_in_env": [{"var": k, "value": v} for k, v in env_hits],
    }

    if "--json" in sys.argv:
        print(json.dumps(result, indent=2))
    else:
        if result["ready"]:
            print("ad ids ready: publisher(s) %s" % ", ".join(publishers))
            if missing:
                print("note: not present: %s" % ", ".join(missing))
        else:
            print("REFUSED: store art would carry a Google test ad id")
            for f, n, i in test_hits:
                print("  %s:%d  %s" % (f, n, i))
            for k, v in env_hits:
                print("  env %s=%s" % (k, v))
    return 0 if result["ready"] else 1


if __name__ == "__main__":
    sys.exit(main())
