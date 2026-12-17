#!/usr/bin/env python3
"""Release-build emulator proof: install the exact APK, walk onboarding,
disclaimer, paywall, discount, home, practice, quiz, settings; save
screenshots; fail on FATAL/ANR in logcat."""
import os
import re
import subprocess
import sys
import time
import xml.etree.ElementTree as ET

PKG = "com.roidnet.realestateprep"
OUT = "proof-shots"
os.makedirs(OUT, exist_ok=True)


def sh(*args, check=False):
    r = subprocess.run(args, capture_output=True, text=True)
    if check and r.returncode != 0:
        print("FAIL", args, r.stdout[-500:], r.stderr[-500:])
        sys.exit(1)
    return r.stdout


def shot(name):
    data = subprocess.run(["adb", "exec-out", "screencap", "-p"],
                          capture_output=True).stdout
    open(f"{OUT}/{name}.png", "wb").write(data)
    print("SHOT", name, len(data))


def dump():
    sh("adb", "shell", "uiautomator", "dump", "/sdcard/ui.xml")
    return sh("adb", "shell", "cat", "/sdcard/ui.xml")


def tap_text(*needles, timeout=20):
    deadline = time.time() + timeout
    while time.time() < deadline:
        xml = dump()
        try:
            root = ET.fromstring(xml)
        except ET.ParseError:
            time.sleep(1)
            continue
        for node in root.iter("node"):
            text = (node.get("text") or "") + " " + (node.get("content-desc") or "")
            if any(n.lower() in text.lower() for n in needles):
                m = re.match(r"\[(\d+),(\d+)\]\[(\d+),(\d+)\]",
                             node.get("bounds") or "")
                if m:
                    x = (int(m[1]) + int(m[3])) // 2
                    y = (int(m[2]) + int(m[4])) // 2
                    print("TAP", needles, x, y, repr(text[:60]))
                    sh("adb", "shell", "input", "tap", str(x), str(y))
                    time.sleep(2)
                    return True
        time.sleep(1)
    print("NOT_FOUND", needles)
    return False


def main():
    apk = sys.argv[1]
    sh("adb", "install", "-r", apk, check=True)
    print("INSTALLED", apk)
    # Icon inside APK: list launcher icons in the package.
    out = sh("unzip", "-l", apk)
    icons = [l for l in out.splitlines() if ".png" in l or ".webp" in l][:20]
    print("APK_ICONS", len(icons))
    for l in icons:
        print(" ", l.strip())
    sh("adb", "logcat", "-c")
    sh("adb", "shell", "monkey", "-p", PKG, "-c",
       "android.intent.category.LAUNCHER", "1")
    time.sleep(6)
    tap_text("Wait", timeout=3)
    shot("01_onboarding")
    # Onboarding: Continue x3 then Start/Get started
    for i in range(4):
        if not tap_text("Continue", "Build my plan", "Get started", timeout=8):
            break
        shot(f"02_onboarding_{i}")
    tap_text("I understand", "Accept", "Agree", "OK", timeout=10)
    time.sleep(2)
    shot("03_paywall")
    # Close paywall (X top corner) -> discount offer
    sh("adb", "shell", "input", "tap", "80", "140")
    time.sleep(2)
    shot("04_discount")
    # Close discount -> home
    sh("adb", "shell", "input", "tap", "80", "140")
    time.sleep(2)
    shot("05_home")
    sh("adb", "shell", "input", "swipe", "540", "1700", "540", "700", "300")
    time.sleep(2)
    shot("05b_home_rooms")
    # Rooms tab by coordinates: the word also appears in home headings.
    sh("adb", "shell", "input", "tap", "324", "2258")
    time.sleep(3)
    shot("06_practice")
    sh("adb", "shell", "input", "swipe", "540", "1700", "540", "800", "300")
    time.sleep(1)
    tap_text("Ownership", timeout=10)
    time.sleep(2)
    sh("adb", "shell", "input", "swipe", "540", "1700", "540", "1000", "300")
    time.sleep(1)
    shot("07_practice_section")
    tap_text("All questions", timeout=10)
    time.sleep(2)
    shot("08_quiz")
    # One tap on an answer must show correct/wrong + explanation at
    # once in practice (no Check button anymore).
    sh("adb", "shell", "input", "tap", "540", "680")
    time.sleep(2)
    shot("08b_answer_tapped")
    xml = dump()
    shown = any(w in xml for w in ("Correct", "Incorrect"))
    print("INSTANT_ANSWER_SHOWN", shown)
    print("EXPLANATION_SHOWN", "Explanation" in xml or "Correct answer" in xml)
    if not shown:
        print("FAIL instant answer did not appear after one tap")
        sys.exit(1)
    shot("08c_explanation")
    sh("adb", "shell", "input", "keyevent", "4")  # back
    time.sleep(1)
    # Confirm the end-session dialog (button, not its title), then
    # Settings tab by coordinates.
    sh("adb", "shell", "input", "tap", "725", "1395")
    time.sleep(2)
    sh("adb", "shell", "input", "tap", "972", "2258")
    time.sleep(2)
    shot("09_settings")
    # Launcher icon
    sh("adb", "shell", "input", "keyevent", "3")  # home
    time.sleep(2)
    sh("adb", "shell", "input", "swipe", "540", "1800", "540", "600", "300")
    time.sleep(2)
    shot("10_launcher")
    log = sh("adb", "logcat", "-d")
    fatal = [l for l in log.splitlines()
             if "FATAL EXCEPTION" in l
             or f"ANR in {PKG}" in l]
    print("FATAL_LINES", len(fatal))
    for l in fatal[:10]:
        print(l)
    ads = [l for l in log.splitlines() if "AdsInit" in l]
    print("ADS_LOG_LINES", len(ads))
    for l in ads[-15:]:
        print(l.strip()[-160:])
    pid = sh("adb", "shell", "pidof", PKG).strip()
    print("APP_PID", pid or "not-running (backgrounded ok)")
    if fatal:
        sys.exit(1)
    print("PROOF_OK")


if __name__ == "__main__":
    main()
