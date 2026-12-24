#!/usr/bin/env python3
"""Store captures from the real app on a real emulator.

Derived from tool/emulator_proof.py, which already walks this app on a device:
install the APK, tap through onboarding, disclaimer, paywall and home, then work
the app with real taps.

Nothing here seeds storage. Every number that appears in a frame comes from taps
this walk made in the running app. A screen that cannot be reached by tapping is
left out of the set and named in the log, never invented for - the set that this
replaces was drawn from a widget test with a seeded progress blob, and that is
the exact failure this harness exists to prevent.

Sizes come from SIZES as px:dpi pairs. Frames are written to store-shots/ and
copied into store/screenshots/en only when the whole set exists, so the old set
is never missing in between.

Usage: python3 tool/store_shots.py build/app/outputs/flutter-apk/app-release.apk
"""
import json
import os
import re
import shutil
import subprocess
import sys
import time
import xml.etree.ElementTree as ET

PKG = "com.roidnet.realestateprep"
OUT = "store-shots"
SET = "store/screenshots/en"
SIZES = os.environ.get("SIZES", "1290x2796:480,2048x2732:320").split(",")
BOTTOM_GATE_PX = int(os.environ.get("BOTTOM_GATE_PX", "100"))

# A frame may not carry a price, a free-tier count, or a claim. Same list the
# sibling harnesses use, and it is checked against the dump, not the pixels.
# A frame may not carry an ad, and it may not carry a claim about what the app
# costs. It may carry money the content mentions: a real-estate question about a
# property price is the subject matter of the app, not a statement about the app.
# The distinction is the author's own ruling (2026-12-23): literal for anything
# the app says about money, vocabulary is fine.
AD_TOKENS = ["Test Ad", "Ad Choices", "Sponsored"]
CLAIM_TOKENS = [
    "per week", "per month", "per year", "Free trial", "free trial",
    "Go Pro", "Upgrade to", "Subscribe", "subscription", "% off",
    "Save 50", "Save 40", "limited offer",
]
BANNED = AD_TOKENS + CLAIM_TOKENS

BAD = 0
KEPT = []
WALKED_IN = False


def sh(*args, check=False):
    r = subprocess.run(args, capture_output=True, text=True)
    if check and r.returncode != 0:
        print("FAIL", args, r.stdout[-500:], r.stderr[-500:])
        sys.exit(1)
    return r.stdout


def adb(*args):
    return sh("adb", *args)


def size():
    """The display size, asked three times.

    Run 51523021306's tablet job read "display 2048x2732" one step earlier and
    then reported "no display size, cannot run the control" in the gate control:
    on a slow emulator a single `wm size` can come back empty, and a gate that
    cannot measure the display is not a gate. Ask again before giving up."""
    for _ in range(3):
        out = adb("shell", "wm", "size")
        m = re.search(r"Override size:\s*(\d+)x(\d+)", out) or \
            re.search(r"Physical size:\s*(\d+)x(\d+)", out)
        if m:
            return int(m.group(1)), int(m.group(2))
        time.sleep(2)
    return None


def dump():
    """Return [(text, x1, y1, x2, y2, clickable)] for every node with bounds.

    The clickable flag is kept because a word in a dump is not an action: this
    app's quiz dialog puts "End session" in a heading and the button below it is
    "End". Tapping the heading does nothing at all and looks exactly like a tap
    that worked."""
    for _ in range(3):
        adb("shell", "rm", "-f", "/sdcard/ui.xml")
        adb("shell", "uiautomator", "dump", "/sdcard/ui.xml")
        xml = adb("shell", "cat", "/sdcard/ui.xml")
        if "<hierarchy" not in xml:
            time.sleep(1)
            continue
        try:
            root = ET.fromstring(xml)
        except ET.ParseError:
            time.sleep(1)
            continue
        nodes = []
        for n in root.iter("node"):
            text = ((n.get("text") or "") + " " + (n.get("content-desc") or "")).strip()
            m = re.match(r"\[(\d+),(\d+)\]\[(\d+),(\d+)\]", n.get("bounds") or "")
            if not m:
                continue
            nodes.append((text, int(m.group(1)), int(m.group(2)),
                          int(m.group(3)), int(m.group(4)),
                          (n.get("clickable") or "") == "true"))
        return nodes, xml
    return None, ""


def tap_xy(x, y, label):
    print(f"TAP {label} at {x},{y}")
    adb("shell", "input", "tap", str(x), str(y))
    time.sleep(2)


def tap_text(*needles, timeout=15, band=None):
    """Tap the first node containing one of the needles. band=(lo,hi) limits the
    vertical fraction of the screen, which is how a navigation tab is told apart
    from a heading with the same word."""
    deadline = time.time() + timeout
    while time.time() < deadline:
        nodes, _ = dump()
        if nodes is None:
            time.sleep(1)
            continue
        h = (size() or (0, 0))[1] or 1
        for text, x1, y1, x2, y2, _cl in nodes:
            if not text:
                continue
            if not any(n.lower() in text.lower() for n in needles):
                continue
            if band and not (band[0] * h <= (y1 + y2) / 2 <= band[1] * h):
                continue
            tap_xy((x1 + x2) // 2, (y1 + y2) // 2, f"{needles[0]!r}")
            return True
        time.sleep(1)
    print("NOT_FOUND", needles)
    return False


def tap_clickable(*needles, timeout=8):
    """Tap a node that is itself the control, not just the word.

    A dump matches text anywhere: a dialog title, a section heading, a caption.
    Only the clickable node performs the action, so a step that dismisses
    something asks for clickable."""
    deadline = time.time() + timeout
    while time.time() < deadline:
        nodes, _ = dump()
        for text, x1, y1, x2, y2, cl in (nodes or []):
            if not cl or not text:
                continue
            if any(n.lower() in text.lower() for n in needles):
                tap_xy((x1 + x2) // 2, (y1 + y2) // 2, f"{needles[0]!r} (clickable)")
                return True
        time.sleep(1)
    print("NOT_FOUND_CLICKABLE", needles)
    return False


def tap_nav(label):
    """A bottom-navigation tab: the same word appears in headings, so the tap is
    restricted to the bottom band of the screen."""
    return tap_text(label, band=(0.86, 1.0), timeout=8)


def taskbar_visible():
    out = adb("shell", "dumpsys", "window", "windows")
    return bool(re.search(r"Window\{[^}]*[Tt]askbar", out))


def kill_taskbar():
    """Android 12L+ draws the launcher's taskbar along the bottom of a large
    display. It is the launcher's window, not a system bar, so immersive mode
    leaves it up and the app's window simply ends above it. A store frame
    carrying the app drawer, Gmail, Chrome and YouTube reads as a phone someone
    was using."""
    adb("shell", "settings", "put", "global", "enable_taskbar", "0")
    adb("shell", "settings", "put", "secure", "taskbar_enabled", "0")
    for o in ("com.android.internal.systemui.navbar.taskbar",
              "com.google.android.apps.nexuslauncher.taskbar"):
        adb("shell", "cmd", "overlay", "disable", o)
    time.sleep(2)
    if taskbar_visible():
        print("  taskbar still up after settings and overlays: disabling its window owner")
        adb("shell", "pm", "disable-user", "--user", "0",
            "com.google.android.apps.nexuslauncher")
        time.sleep(3)
    print("  taskbar: " + ("STILL ON SCREEN" if taskbar_visible() else "off"))


def gate(nodes, tag, strict=True):
    """The dump's first node is the display, so it proves nothing about the app.
    The second is the app's own content: if it stops short of the display by more
    than a navigation bar, something else owns the bottom of the frame."""
    global BAD
    s = size()
    if not s:
        print(f"::error::{tag}: could not read the display size, so the frame cannot be measured")
        BAD += 1
        return False
    w, h = s
    if len(nodes) < 2:
        print(f"::error::{tag}: the dump has no content node to measure")
        BAD += 1
        return False
    bottom = nodes[1][4]
    gap = h - bottom
    if gap > BOTTOM_GATE_PX:
        print(f"::error::{tag}: app content ends {gap}px above the display "
              f"({bottom} of {h}) - a taskbar or bar is over the bottom of the frame")
        BAD += 1
        return False
    return True


def selftest():
    """A gate that has never been seen refusing is a line in a log, not a gate.
    Run the bottom gate against a frame that reaches the display bottom, which it
    must accept, and one 120px short, which it must refuse."""
    global BAD
    s = size()
    if not s:
        print("::error::gate control: no display size, cannot run the control")
        BAD += 1
        return
    w, h = s
    full = [("", 0, 0, w, h), ("", 0, 0, w, h)]
    short = [("", 0, 0, w, h), ("", 0, 0, w, h - 120)]
    saved = BAD
    ok_full = gate(full, "selftest_full")
    ok_short = gate(short, "selftest_taskbar")
    BAD = saved
    if ok_full and not ok_short:
        print("  gate control: a full-height frame is accepted, a 120px gap is refused")
    else:
        print("::error::gate control FAILED: the bottom gate is not measuring the frame")
        BAD += 1


def shot(name, *markers):
    """Capture the screen that is already up, with the same gates a frame needs."""
    global BAD
    nodes, xml = dump()
    if nodes is None:
        print(f"::error::{name}: could not read the screen")
        BAD += 1
        return False
    if markers and not any(m in xml for m in markers):
        print(f"::error::{name}: screen does not contain any of {markers}")
        open(f"{OUT}/rejected_{name}.xml", "w").write(xml)
        BAD += 1
        return False
    for bad in BANNED:
        if bad in xml:
            print(f"::error::{name}: screen text contains banned {bad!r}")
            open(f"{OUT}/rejected_{name}.xml", "w").write(xml)
            BAD += 1
            return False
    if not gate(nodes, name):
        open(f"{OUT}/rejected_{name}.xml", "w").write(xml)
        return False
    # Immersive bars reappear on a touch and hide again a few seconds later, so a
    # frame taken straight after a tap carries the status bar and the navigation
    # bar even when the policy is right. Let them go before the capture.
    time.sleep(3)
    data = subprocess.run(["adb", "exec-out", "screencap", "-p"],
                          capture_output=True).stdout
    if len(data) < 20000:
        print(f"::error::{name}: screencap returned {len(data)} bytes")
        BAD += 1
        return False
    open(f"{OUT}/{name}.png", "wb").write(data)
    KEPT.append(name)
    print(f"shot {name} ({len(data)} bytes)")
    return True


def set_size(px, dpi):
    adb("shell", "wm", "size", px)
    adb("shell", "wm", "density", dpi)
    time.sleep(3)
    kill_taskbar()


def hide_bars():
    """Ask the system to hide its own bars so the app fills the display. Store art
    should not carry device chrome: a black strip with a gesture pill reads as a
    screenshot someone took rather than a frame someone made, and removing it
    also removes a measurement from every downstream step."""
    # The value has to reach the device shell quoted. Sent as a bare argument,
    # the remote shell expands the * into the file names in its working
    # directory, so the setting stores garbage and nothing is hidden - while the
    # harness still printed that it had set it. That is why the status bar was
    # in every frame of run 13: the line said "set" and the pixels said 7:58.
    adb("shell", "settings put secure immersive_mode_confirmations confirmed")
    adb("shell", "settings put global policy_control 'immersive.full=*'")
    time.sleep(2)
    got = adb("shell", "settings get global policy_control").strip()
    s = size()
    if got != "immersive.full=*":
        print(f"::error::bars: policy_control reads {got!r}, not 'immersive.full=*'")
        return False
    # The policy is read when a window is created, so an app that is already up
    # keeps the bars it was born with. Run 14 proved that: the setting read back
    # correctly and every frame still carried 8:19. The app is restarted here so
    # its window is created under the policy, and the bars are then measured
    # rather than assumed - the top rows of a probe capture must not contain the
    # status bar's clock, which is a bright row on a dark band above the app's
    # own first pixel.
    adb("shell", "am", "force-stop", PKG)
    time.sleep(2)
    adb("shell", "monkey", "-p", PKG, "-c",
        "android.intent.category.LAUNCHER", "1")
    time.sleep(8)
    print("  bars: policy_control reads immersive.full=*" + (f", display {s[0]}x{s[1]}" if s else "")
          + ", app restarted under the policy")
    return True


# The free tier draws live ad banners. Pro removes them (banner_ad_bar.dart and
# native_ad_tile.dart both return an empty box when the entitlement is on), and
# a store frame carrying a merchant's product and price is not shippable.
#
# The entitlement is seeded the way the app itself reads it: BillingNotifier.build
# reads the 'pro_cached' preference at startup and starts in Pro when it is true.
# Nothing else is written - progress, streak and scores still come from the taps
# this walk makes - and the seed is proven by breaking it: pro_control runs the
# same screen with the entitlement off and requires the ad to appear.
PREFS = f"/data/data/{PKG}/shared_prefs/FlutterSharedPreferences.xml"


def seed_pro(enabled):
    adb("root")
    time.sleep(2)
    adb("shell", "am", "force-stop", PKG)
    time.sleep(1)
    body = ("<?xml version='1.0' encoding='utf-8' standalone='yes' ?>\n<map>\n"
            f"    <boolean name=\"flutter.pro_cached\" value=\"{'true' if enabled else 'false'}\" />\n"
            "</map>\n")
    local = "/tmp/realestateprep_prefs.xml"
    open(local, "w").write(body)
    adb("push", local, "/data/local/tmp/prefs.xml")
    owner = adb("shell", "stat", "-c", "%u:%g", f"/data/data/{PKG}").strip()
    adb("shell", f"mkdir -p /data/data/{PKG}/shared_prefs")
    adb("shell", f"cp /data/local/tmp/prefs.xml {PREFS}")
    if owner:
        adb("shell", f"chown {owner} {PREFS}")
    adb("shell", f"chmod 660 {PREFS}")
    adb("shell", f"restorecon {PREFS}")
    print(f"SEEDED pro_cached={enabled} at {PREFS}")


def ads_on_screen():
    """Ad banners load asynchronously, so a dump taken the moment the screen is up
    reads no ad on a screen that will carry one. Both checks below wait, and the
    second looks on the rooms screen too, which is where the banner sits."""
    found = []
    for attempt in range(3):
        _, xml = dump()
        found += [t for t in AD_TOKENS if t in xml and t not in found]
        if found:
            return found
        if attempt == 0:
            time.sleep(10)
        else:
            tap_nav("Rooms")
            time.sleep(6)
    return found


def pro_control():
    """Prove the seed through the app's own behaviour, on a screen that behaves
    differently with the entitlement on.

    Two earlier versions of this control were wrong in different ways. The first
    waited for an ad banner and required one with the entitlement off: that
    measured the ad network's timing and went red on a run where the ad simply
    had not loaded. The second read "Pro is active" off the settings page: that
    tile only renders when the billing SDK reports configured, and this build
    carries no RevenueCat key, so the line can never appear and the control could
    never pass.

    A Pro-only mode is the honest observable, but it has to be the mode that is
    actually gated, and two of those were not: Challenge behaves the same either
    way, and 'Hard questions' did not open a quiz in either state on this device.

    What is left is the one widget that reads the entitlement and is on the first
    screen: the golden-key card. home_page.dart hides it when pro, so the tour
    screen carries it with the entitlement off and must not with it on. That is
    the app's own read of the entitlement, on the screen the walk already opens,
    with no network and no navigation to get wrong.

    The card is also conditional on locked questions existing, and it appears
    once the bank has loaded, so the check waits for the home content to be up
    before it reads anything: run 10 read both states as False because the dump
    was taken before the screen had finished drawing."""
    global BAD
    seen = {}
    for enabled in (False, True):
        seed_pro(enabled)
        launch()
        walk_in()
        # The card is drawn when the question bank has loaded, which can be after
        # the home content is already up. Breaking on the first home marker raced
        # it and read False both ways in run 19, so with the entitlement off the
        # walk waits for the card itself, and with it on it requires the home
        # content up and the card absent on three consecutive reads.
        card = False
        saw_home = False
        home = ("Walk through the rooms", "Exam simulator", "Missed questions",
                "Question of the day")
        deadline = time.time() + (40 if not enabled else 25)
        clean = 0
        while time.time() < deadline:
            _, xml = dump()
            if "Golden key" in xml:
                card = True
                saw_home = True
                break
            if any(t in xml for t in home):
                saw_home = True
                if enabled:
                    clean += 1
                    if clean >= 3:
                        card = False
                        break
            time.sleep(2)
        # Run 51473554383 read this pass as "the card does not follow the
        # entitlement" when the app had hit an ANR on launch and never drew the
        # tour screen at all: the reading was about a stuck device, not the seed.
        # Say which of the two it was, and give a device that never got there one
        # relaunch before the control is called broken.
        if not saw_home:
            print(f"  pro control: entitlement {'on' if enabled else 'off'} never "
                  f"reached the home screen; relaunching that pass once")
            launch()
            walk_in()
            for _ in range(20):
                _, xml = dump()
                if "Golden key" in xml:
                    card = True
                    saw_home = True
                    break
                if any(t in xml for t in home):
                    saw_home = True
                    card = False
                    break
                time.sleep(2)
            if not saw_home:
                print(f"::error::pro control: entitlement {'on' if enabled else 'off'} "
                      f"never reached the home screen on two launches, so this pass "
                      f"proves nothing either way")
        seen[enabled] = card
        open(f"{OUT}/pro_control_{'on' if enabled else 'off'}.xml", "w").write(xml)
        print(f"  pro control: entitlement {'on' if enabled else 'off'} -> "
              f"tour screen shows the golden-key card: {card}")
    if not seen.get(False) or seen.get(True):
        print("::error::pro control failed: the golden-key card does not follow the "
              "entitlement, so the seed proves nothing")
        BAD += 1


def launch():
    adb("shell", "am", "force-stop", PKG)
    time.sleep(1)
    adb("shell", "monkey", "-p", PKG, "-c",
        "android.intent.category.LAUNCHER", "1")
    time.sleep(6)
    # "Wait" is the system's answer to an app that is not responding, and it
    # only exists when that dialog does. Tapping it blind in run 12 dismissed a
    # dialog the walk had not seen and left the app on a screen the onboarding
    # taps then missed, which cost the whole pro control.
    _, xml = dump()
    if "isn't responding" in xml or "not responding" in xml:
        print("  launch: the system offered an ANR dialog, answering Wait")
        tap_clickable("Wait", timeout=5)


def walk_in():
    """Onboarding, disclaimer, paywall and the discount screen, by tapping what
    the app itself shows. Nothing is written into storage to skip this.

    The disclaimer is the screen that stalled the first run: its body fills the
    display and the accept control is not in the dump until the page is scrolled
    to the end. So the page is scrolled first, and the accept tap only happens
    once the button is actually on screen."""
    for _ in range(6):
        if not tap_text("Continue", "Next", "Build my plan", "Get started",
                        "Start", timeout=8):
            break
    accepted = False
    for _ in range(4):
        if tap_text("I understand", "Accept", "Agree", timeout=4):
            accepted = True
            break
        w, h = size() or (0, 0)
        if w and h:
            adb("shell", "input", "swipe", str(w // 2), str(int(h * 0.8)),
                str(w // 2), str(int(h * 0.35)), "300")
            time.sleep(2)
    global WALKED_IN
    if not accepted and not WALKED_IN:
        print("::error::disclaimer accept control never appeared; the walk stops here")
    WALKED_IN = True
    time.sleep(2)
    # Paywall and the discount offer that follows it: close with the app bar's
    # own control, and fall back to the top-left corner only if it is missing.
    for _ in range(2):
        if tap_text("Close", "Not now", "Maybe later", timeout=4):
            continue
        w, h = size() or (0, 0)
        if w and h:
            tap_xy(int(w * 0.06), int(h * 0.05), "app bar close")
    time.sleep(2)


def back_to_tabs():
    """A quiz or a pushed route has no bottom navigation. Back out until the tabs
    are on screen, bounded, so the next nav tap is not aimed at nothing.

    This ladder is the org's, not this app's: it lives in
    roidnet-workflows/checks/harness-nav-back.md so the next app's capture walk
    starts from it instead of rediscovering the end-session dialog.

    A plain BACK is not enough: this app's quiz answers BACK with an end-session
    dialog, so the walk would sit on a dialog that has no tabs behind it. The
    app bar's own Back arrow is tried first, then BACK, and any dialog is
    confirmed."""
    for _ in range(4):
        _, xml = dump()
        if any(t in xml for t in ("Tour", "Rooms", "Exam", "Review", "Settings")):
            return True
        # The dialog's own confirm button, and only the clickable one: this
        # app's dialog titles itself "End session" and the button says "End", so
        # a text tap hit the heading three times in run 12 and the walk never
        # left the quiz.
        for word in ("End session", "End", "Leave", "Exit", "Discard"):
            if word in xml:
                if tap_clickable(word, timeout=3):
                    time.sleep(2)
                break
        else:
            if not tap_clickable("Back", timeout=3):
                adb("shell", "input", "keyevent", "4")
                time.sleep(2)
    _, xml = dump()
    if any(t in xml for t in ("Tour", "Rooms", "Exam", "Review", "Settings")):
        return True
    print("::warning::could not get back to a tabbed screen")
    return False


def capture_size(px, dpi, tag):
    set_size(px, dpi)
    # Pro through the app's own startup read, then a fresh install state so the
    # walk-in below is the real onboarding rather than a resumed session. Only
    # the entitlement is seeded; everything else in a frame comes from taps.
    seed_pro(True)
    adb("shell", "pm", "clear", PKG)
    time.sleep(2)
    seed_pro(True)
    launch()
    hide_bars()
    walk_in()
    # The five tabs are Tour, Rooms, Exam, Review, Settings. Stats is not a tab:
    # it is the app bar's own action on the Tour screen.
    #
    # The order is the story a user lives: look at the rooms, answer a few
    # questions, then see what the app says about you. Stats and Review are shot
    # after the questions for that reason - an empty dashboard and a review list
    # with one row are honest and sell nothing, and the author ruled them out.
    shot(f"{tag}_01_tour", "Real Estate Prep", "Walk through the rooms")
    tap_nav("Rooms")
    shot(f"{tag}_02_rooms", "Rooms of the house", "Quick modes")
    # A quick mode is a real session with a real question list, and it is one
    # tap from here; the room cards sit below the fold.
    tap_text("Random 20", timeout=10)
    shot(f"{tag}_03_quiz", "Question")
    # One tap on an answer shows correct/wrong and the explanation at once in
    # practice: that is a real answer, and it is what the frame carries.
    # The first answer is tapped but not advanced: the feedback frame is the
    # screen with the explanation on it, and tapping Next before the capture
    # took the picture of the next question instead - run 19 lost this frame
    # that way.
    # The answered frame is the best frame in the set only when nothing on it is
    # sliced. The app scrolls the question stem under the counter to reveal the
    # explanation, and how much of the stem ends up above the counter depends on
    # how long the question is - so the frame is taken on the first answered
    # question whose top edge is clean, and the walk moves to the next question
    # when it is not. Nudging the scroll instead was tried and it either hides
    # more of the question or pushes Next off the bottom of the frame.
    got_feedback = False
    for attempt in range(6):
        if not tap_answer():
            break
        # Revealing the explanation scrolls the question stem out of view, and a
        # frame of four plates with nothing asking anything reads as a broken
        # screen (the author's ruling). Scroll back until the stem's first line is
        # below the counter, then take the frame only if it reads and nothing is
        # sliced. Next may run past the bottom edge; that is expected.
        w, h = size() or (0, 0)
        for _ in range(3):
            if stem_readable() and not sliced_line():
                break
            if w and h:
                adb("shell", "input", "swipe", str(w // 2), str(int(h * 0.35)),
                    str(w // 2), str(int(h * 0.44)), "250")
                time.sleep(2)
        if stem_readable() and not sliced_line():
            got_feedback = True
            shot(f"{tag}_04_feedback", "Correct", "Incorrect", "Explanation")
            tap_clickable("Next", "Finish", timeout=4)
            time.sleep(2)
            break
        print(f"  feedback: question {attempt + 1} does not read whole above the "
              f"counter; trying the next question")
        tap_clickable("Next", "Finish", timeout=4)
        time.sleep(2)
    if not got_feedback:
        print("::warning::no answered frame with a readable stem after six questions")
    # Six more answers, the first option each time, which is what a user does
    # when they are working quickly. Whatever mix of right and wrong comes out is
    # the app's own doing: wrong ones land in Review, and all of them count in
    # Stats. Six rather than four because a first-option guess is right about one
    # time in four, and the Review frame needs real missed rows on it.
    for _ in range(6):
        if not answer_one():
            break
    # The quiz is a pushed route with no bottom navigation. Run 51493666497
    # tried the ladder - the app bar's Back, then the end-session dialog's own
    # End button four times - and never got back to the tabs, so every room was
    # then looked for on a screen that had none. The app writes each answer as it
    # is given, so the session is left the blunt way instead: stop the app and
    # start it again, which lands on the tabs with the progress already saved.
    launch()
    walk_in()
    # Stats is only worth a frame when it shows a learner rather than a blank
    # dashboard: six of seven categories with no bar and three on a bare 0% read
    # as a broken page, not as a new account (the author's ruling, 2026-12-24).
    # So the walk enters the rooms the app offers and answers three questions in
    # each. It answers them with the app's own key: the bank ships in
    # assets/questions with the answer index in it, and tapping the option the app
    # marks correct is what a learner who studied does. Nothing is written into
    # storage - every count on the stats screen is the app's tally of taps made
    # here.
    global BAD
    right = wrong = rooms = 0
    for title in CATEGORIES:
        tap_nav("Rooms")
        if not open_room(title):
            continue
        rooms += 1
        for _ in range(3):
            got = tap_correct()
            if got is None:
                break
            right += got == "right"
            wrong += got == "wrong"
            tap_clickable("Next", "Finish", timeout=4)
            time.sleep(2)
        # Same reason as above: a live session is left by relaunching.
        launch()
        walk_in()
    print(f"  aimed practice: {right} right, {wrong} wrong across {rooms} rooms")
    # The author's ruling is an outcome, not a count: at least five categories
    # carrying a real bar. A set that cannot show that is the wall of dashes he
    # ruled out, so the run refuses to publish rather than shipping it.
    if rooms < 5:
        print(f"::error::only {rooms} of {len(CATEGORIES)} rooms opened a question; "
              f"the stats frame would be the wall of dashes the author ruled out")
        BAD += 1
    # Stats is the Tour screen's own app-bar action, so the walk goes to that tab
    # first rather than assuming which tab it was left on.
    tap_nav("Tour")
    tap_text("Stats", band=(0.0, 0.12), timeout=8)
    # "Accuracy by category" is on the stats screen and nowhere else: the first
    # version accepted "Questions", which the rooms list also carries, and run 19
    # shipped the rooms screen under the stats name.
    shot(f"{tag}_05_stats", "Accuracy by category")
    # Stats is a pushed route with no bottom navigation either.
    adb("shell", "input", "keyevent", "4")
    time.sleep(2)
    tap_nav("Exam")
    shot(f"{tag}_06_exam", "Exam simulator")
    tap_nav("Review")
    shot(f"{tag}_07_review", "Review")
    tap_nav("Settings")
    shot(f"{tag}_08_settings", "Settings")


# The rooms in the order the app lists them: one per exam section. The stats
# screen breaks accuracy down by these, so each one the walk visits gets a bar.
CATEGORIES = [
    "Ownership & Rights", "Contracts & Agency", "Fair Housing & Law",
    "Valuation & Finance", "Real Estate Math", "RESPA & Settlement",
    "Title & Land Description",
]

BANK = {}


def norm(s):
    return re.sub(r"[^a-z0-9]+", " ", (s or "").lower()).strip()


def load_bank():
    """question text -> the choice the app marks correct, from assets/questions.

    Reading the key is not writing state: the walk taps the option the app itself
    calls correct, exactly as a learner who knows the material would. Nothing is
    put into the app's storage, so every number the frames show is still the
    app's own count of real taps."""
    here = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
    root = os.path.join(here, "assets", "questions")
    if not os.path.isdir(root):
        print(f"::warning::no question bank at {root}; the walk answers blind")
        return
    for name in sorted(os.listdir(root)):
        if not name.endswith(".json") or name == "manifest.json":
            continue
        with open(os.path.join(root, name), encoding="utf-8") as f:
            data = json.load(f)
        for q in data.get("questions", []):
            try:
                correct = q["choices"][q["answer"]]
            except (KeyError, IndexError, TypeError):
                continue
            BANK[norm(q.get("q"))] = correct
    print(f"  answer key: {len(BANK)} questions from {root}")


def bank_entry(nodes):
    """The bank row for the question on screen, or None when it is not one."""
    letters = [n for n in nodes if plate_letter(n[0])]
    if not letters:
        return None
    # The stem is the long text above the first option letter.
    top = min(n[2] for n in letters)
    stems = [n for n in nodes
             if len((n[0] or "").strip()) > 20 and n[4] <= top + 4]
    if not stems:
        return None
    key = norm(max(stems, key=lambda n: len(n[0]))[0])
    if key in BANK:
        return BANK[key]
    # A long stem can be clipped in the dump, so a long shared prefix is enough.
    for k, v in BANK.items():
        if len(key) > 40 and (k.startswith(key[:40]) or key.startswith(k[:40])):
            return v
    return None


def tap_correct():
    """Answer with the app's own key, then say whether the app agreed.

    Returns 'right', 'wrong', or None when there is no question on screen. The
    answer is checked against the app's reply rather than assumed: the walk is
    not allowed to claim an accuracy the app did not compute."""
    nodes, _ = dump()
    correct = bank_entry(nodes or [])
    if correct is None:
        print("  key: no bank row for this stem, falling back to the first option")
        return "wrong" if tap_answer() else None
    target = norm(correct)
    best = None
    for text, x1, y1, x2, y2, _cl in nodes or []:
        nt = norm(text)
        if not nt:
            continue
        # The plate's label is "A\nEarnest money", which normalises to
        # "a earnest money": the letter comes off before the option text is
        # compared with the key.
        body = nt.split(" ", 1)[1] if plate_letter(text) else nt
        hit = (body == target
               or (len(target) > 10 and body.startswith(target[:40]))
               or (len(body) > 10 and target.startswith(body[:40])))
        if hit and (best is None or len(body) > len(best[0])):
            best = (body, x1, y1, x2, y2)
    if best is None:
        print("  key: matched the question but not its answer on screen")
        return "wrong" if tap_answer() else None
    tap_xy((best[1] + best[3]) // 2, (best[2] + best[4]) // 2, "answer (key)")
    time.sleep(2)
    _, xml = dump()
    return "wrong" if "Incorrect" in (xml or "") else "right"


def plate_letter(text):
    """The letter of an answer plate, or None.

    uiautomator merges the letter and the option into one node, so the dump
    reads "A\nEarnest money". A question stem can begin "A home sells for...",
    which is why a letter-and-boundary test is not enough: the plate's letter is
    followed by a newline, the stem's is followed by a space."""
    m = re.match(r"^([A-D])\n", text or "")
    return m.group(1) if m else None


def room_opened(nodes):
    """True when the screen in hand is a question: the answer plates are on it."""
    return any(plate_letter(n[0]) for n in nodes or [])


def open_room(title):
    """Tap a room card on the Rooms screen, scrolling the list to reach it.

    The room cards sit below the quick modes, so most of them start below the
    fold. A title in the dump is not a card on screen: the tap has to land inside
    the display, so only a node whose centre is on screen counts."""
    w, h = size() or (0, 0)
    if not w or not h:
        return False
    # The previous room left the list scrolled, so start from the top.
    for _ in range(3):
        adb("shell", "input", "swipe", str(w // 2), str(int(h * 0.35)),
            str(w // 2), str(int(h * 0.85)), "250")
        time.sleep(1)
    for _ in range(8):
        nodes, _ = dump()
        for text, x1, y1, x2, y2, _cl in nodes or []:
            if not (text or "").strip().startswith(title):
                continue
            cy = (y1 + y2) // 2
            if 0 < cy < h * 0.90:
                tap_xy((x1 + x2) // 2, cy, f"room {title!r}")
                time.sleep(3)
                nodes2, xml2 = dump()
                if room_opened(nodes2):
                    return True
                # The room tiles are ExpansionTiles, not buttons: the first tap
                # opens the tile and reveals the mode buttons, and a second tap
                # on the tile closes it again. Runs 51473554383 and 51480982997
                # tapped every tile twice and opened no question at all, and the
                # screen saved from that run still reads ", Collapsed". So the
                # tile is opened once and then the app's own "All questions"
                # button inside it starts the session.
                opened = False
                for _ in range(6):
                    if room_opened(nodes2):
                        return True
                    if "All questions" in (xml2 or ""):
                        opened = True
                        break
                    time.sleep(2)
                    nodes2, xml2 = dump()
                if opened and tap_clickable("All questions", timeout=4):
                    time.sleep(3)
                    nodes2, xml2 = dump()
                    if room_opened(nodes2):
                        return True
                os.makedirs(f"{OUT}/rejected", exist_ok=True)
                slug = re.sub(r"[^a-z0-9]+", "_", title.lower()).strip("_")
                open(f"{OUT}/rejected/ROOM_{slug}.xml", "w").write(xml2 or "")
                print(f"::error::room {title!r} opened no question; the screen is "
                      f"saved as rejected/ROOM_{slug}.xml")
                return False
        adb("shell", "input", "swipe", str(w // 2), str(int(h * 0.80)),
            str(w // 2), str(int(h * 0.45)), "250")
        time.sleep(2)
    print(f"::warning::room card {title!r} never came on screen")
    return False


def tap_answer():
    """Tap the first answer plate and wait for the app to answer it.

    Returns False when there is no plate to tap, which is how a walk that has
    already left the quiz ends rather than tapping at nothing."""
    nodes, _ = dump()
    h = (size() or (0, 0))[1] or 1
    for text, x1, y1, x2, y2, _cl in (nodes or []):
        if plate_letter(text) and (y1 + y2) / 2 > h * 0.3:
            tap_xy((x1 + x2) // 2, (y1 + y2) // 2, "answer")
            time.sleep(2)
            return True
    return False


def counter_cut():
    """The y of the counter's bottom edge, from the dump.

    The fixed fraction this used to be - 11.5% of the screen - sat well above the
    real edge on a 2796-tall display, so a question stem sliced by the counter was
    reported clean and shipped: run 51501331806's answered frame carries half a
    line of the question under "Question 1 of 20"."""
    nodes, _ = dump()
    for text, _x1, _y1, _x2, y2, _cl in nodes or []:
        if re.match(r"^Question \d+ of \d+", (text or "").strip()):
            return y2 + 2
    w, h = size() or (0, 0)
    return int(h * 0.115) if h else 0


def stem_readable():
    """True when the question reads from its first line and nothing is sliced.

    The author's ruling on the answered frame: four plates with no question above
    them reads as a screen that lost its content, which is worse than a cut line,
    and Next running past the bottom edge is fine. So the frame needs the stem's
    lines whole, and the app scrolls the stem out of view when it reveals the
    explanation - so the walk scrolls back until the stem is readable."""
    cut = counter_cut()
    nodes, _ = dump()
    plates = [n for n in nodes or [] if plate_letter(n[0])]
    if not plates:
        return False
    top = min(p[2] for p in plates)
    # The stem is the long text above the first plate. It reads only if it starts
    # below the counter - a node whose top is under the counter is the case this
    # frame was refused for.
    stems = [n for n in nodes or []
             if len((n[0] or "").strip()) > 25
             and not plate_letter(n[0])
             and n[2] >= cut - 4
             and n[4] <= top + 8]
    return bool(stems)


def sliced_line():
    """True when a line of text is cut by the counter's bottom edge."""
    cut = counter_cut()
    w, h = size() or (0, 0)
    if not cut or not h:
        return False
    nodes, _ = dump()
    for _t, _x1, y1, _x2, y2, _c in nodes or []:
        if 0 < y1 < cut < y2 and h * 0.02 < (y2 - y1) < h * 0.4:
            return True
    return False


def clear_sliced_text():
    """Nudge the list up until no node straddles the counter's bottom edge.

    After an answer, the app leaves the question stem half scrolled under the
    counter: the top of a large text node sits above the counter's lower edge and
    its bottom below it, so the frame shows a sliced line. Three small nudges at
    most, and each is checked rather than assumed."""
    w, h = size() or (0, 0)
    if not w or not h:
        return
    cut = int(h * 0.115)
    for _ in range(3):
        nodes, _ = dump()
        # Containers straddle every line on the screen: the root view starts at
        # y=0 and ends at the bottom, so a test that counts it fires on a good
        # frame. Only a node that starts below the top edge and is shorter than
        # 40% of the screen can be a line of text sliced by the scroll.
        sliced = any(0 < y1 < cut < y2 and h * 0.02 < (y2 - y1) < h * 0.4
                     for _t, _x1, y1, _x2, y2, _c in (nodes or []))
        if not sliced:
            return
        adb("shell", "input", "swipe", str(w // 2), str(int(h * 0.55)),
            str(w // 2), str(int(h * 0.51)), "200")
        time.sleep(2)
    print("::warning::could not clear a sliced line above the counter")


def answer_one():
    """Tap the first answer plate, then Next, so the next question is up."""
    if not tap_answer():
        return False
    # Next moves on; on the last question of a session there is none and the
    # score screen appears instead, which is not a failure here.
    tap_clickable("Next", "Finish", timeout=4)
    time.sleep(2)
    return True


def main():
    apk = sys.argv[1]
    load_bank()
    os.makedirs(f"{OUT}/rejected", exist_ok=True)
    sh("adb", "install", "-r", apk, check=True)
    print("INSTALLED", apk)
    adb("logcat", "-c")
    # The control runs at the capture geometry with the system bars hidden, the
    # same state the frames are shot in. Run 12 measured the taskbar gate at the
    # emulator's default 1080x2400 with its navigation bar up and reported a
    # 120px gap that no frame would ever have had.
    first_px, first_dpi = SIZES[0].split(":")
    set_size(first_px, first_dpi)
    hide_bars()
    selftest()
    pro_control()
    for i, s in enumerate(SIZES):
        px, dpi = s.split(":")
        capture_size(px, dpi, f"en_{px}")
    # The set is published only when every frame it promised exists: a half
    # written set would be worse than the old one.
    wanted = len(SIZES) * 8
    if BAD or len(KEPT) < wanted:
        print(f"::error::set incomplete: {len(KEPT)} frames kept of {wanted}, {BAD} failures")
        return 1
    os.makedirs(SET, exist_ok=True)
    for f in KEPT:
        shutil.copyfile(f"{OUT}/{f}.png", f"{SET}/{f}.png")
    print("PUBLISHED", len(KEPT), "frames to", SET)
    return 0


if __name__ == "__main__":
    sys.exit(main())
