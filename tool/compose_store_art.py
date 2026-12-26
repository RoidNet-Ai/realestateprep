#!/usr/bin/env python3
"""Compose the en-US store art set from real captured screens.

Inputs are the widget-test goldens the capture harness renders from the
current build (test/screenshots/en/*.png phone, .../en/ipad/*.png tablet),
seeded Pro so no price/free/discount wording renders in-screen.
Outputs land in store/art/en-US/. Every frame: emerald blueprint canvas,
centered Almarai headline, gold rule, device frame holding the real screen
cropped at a whole-row boundary (crop fractions below, tuned by eye).
"""
import os, sys
from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "store/art/en-US")
FONT_XB = os.path.join(ROOT, "store/art/fonts/Almarai-ExtraBold.ttf")
FONT_B = os.path.join(ROOT, "store/art/fonts/Almarai-Bold.ttf")
ICON = os.path.join(ROOT, "assets/icon/icon.png")

EMERALD = (6, 59, 46)
EMERALD2 = (10, 87, 65)
IVORY = (247, 241, 227)
GOLD = (201, 162, 39)
GOLD_L = (227, 197, 101)
DARK = (13, 32, 27)

# screen, headline lines, subline, crop-bottom fraction (phone, tablet)
SCREENS = [
    ("01_home", ["Get the keys", "to your license"], "588 questions, room by room", (0.712, 0.855)),
    ("02_quiz", ["Every answer", "explained"], "With the source behind it", (1.00, 0.58)),
    ("03_practice", ["7 rooms, one for", "each section"], "Ownership to settlement", (0.76, 0.86)),
    ("04_exam", ["Timed mock", "exams"], "50 questions at real exam pace", (0.875, 0.70)),
    ("05_stats", ["See where", "you stand"], "Accuracy in every section", (0.98, 0.72)),
    ("06_cheatsheet", ["Terms and", "formulas"], "The cheat sheet in your pocket", (0.805, 0.39)),
    ("07_dark_quiz", ["Fair housing,", "made clear"], "Easy on the eyes at night", (1.00, 0.58)),
    ("08_review", ["Save the", "hard ones"], "Bookmarks for later review", (0.575, 0.50)),
    ("09_math", ["Real estate math,", "step by step"], "Every formula worked out", (1.00, 0.58)),
    ("10_results", ["Results that", "teach you"], "See every missed answer", (0.705, 0.80)),
]
for _, lines, sub, _ in SCREENS:
    text = " ".join(lines + [sub]).lower()
    assert not any(w in text for w in ("free", "price", "discount", "$", "off")), text


def font(path, size):
    return ImageFont.truetype(path, size)


def canvas(w, h):
    img = Image.new("RGB", (w, h), EMERALD)
    d = ImageDraw.Draw(img, "RGBA")
    for y in range(h):  # vertical gradient
        t = y / max(h - 1, 1)
        d.line([(0, y), (w, y)], fill=tuple(
            int(EMERALD[i] + (EMERALD2[i] - EMERALD[i]) * t) for i in range(3)))
    step = max(72, w // 16)
    for x in range(0, w + step, step):
        d.line([(x, 0), (x, h)], fill=(255, 255, 255, 14), width=2)
    for y in range(0, h + step, step):
        d.line([(0, y), (w, y)], fill=(255, 255, 255, 14), width=2)
    # soft gold glow behind the device
    glow = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    gd = ImageDraw.Draw(glow)
    r = int(w * 0.62)
    gd.ellipse([w // 2 - r, int(h * 0.30) - r, w // 2 + r, int(h * 0.30) + r],
               fill=(201, 162, 39, 46))
    img = Image.alpha_composite(img.convert("RGBA"),
                                glow.filter(ImageFilter.GaussianBlur(120)))
    return img


def rounded_mask(size, radius):
    m = Image.new("L", size, 0)
    ImageDraw.Draw(m).rounded_rectangle([0, 0, size[0] - 1, size[1] - 1],
                                        radius=radius, fill=255)
    return m


def paste_rounded(base, img, xy, radius):
    base.paste(img, xy, rounded_mask(img.size, radius))


def device(base, screen_path, cx, top, frame_w, crop_frac, tablet=False,
           max_bottom=None):
    """Draw a device frame centered at cx; return bottom y."""
    screen = Image.open(screen_path).convert("RGB")
    bezel = max(10, frame_w // 64)
    inner_w = frame_w - 2 * bezel
    scaled_h = int(screen.height * inner_w / screen.width)
    inner_h = int(scaled_h * crop_frac)
    if max_bottom:
        inner_h = min(inner_h, max_bottom - top - 2 * bezel)
    screen = screen.resize((inner_w, scaled_h), Image.LANCZOS).crop(
        (0, 0, inner_w, inner_h))
    frame_h = inner_h + 2 * bezel
    x, y = cx - frame_w // 2, top
    radius = int(frame_w * (0.045 if tablet else 0.085))
    shadow = Image.new("RGBA", base.size, (0, 0, 0, 0))
    ImageDraw.Draw(shadow).rounded_rectangle(
        [x, y + 26, x + frame_w, y + frame_h + 26], radius=radius,
        fill=(0, 0, 0, 130))
    base.alpha_composite(shadow.filter(ImageFilter.GaussianBlur(34)))
    d = ImageDraw.Draw(base)
    d.rounded_rectangle([x, y, x + frame_w - 1, y + frame_h - 1],
                        radius=radius, fill=DARK, outline=GOLD,
                        width=max(4, frame_w // 220))
    paste_rounded(base, screen, (x + bezel, y + bezel),
                  max(8, radius - bezel))
    d = ImageDraw.Draw(base)
    if tablet:
        r = max(6, frame_w // 160)
        d.ellipse([cx - r, y + bezel // 2 - r // 2, cx + r, y + bezel // 2 + r],
                  fill=(70, 90, 84))
    else:
        nw, nh = int(frame_w * 0.30), max(14, bezel + 6)
        d.rounded_rectangle([cx - nw // 2, y + bezel + 4, cx + nw // 2,
                             y + bezel + 4 + nh], radius=nh // 2, fill=DARK)
    return y + frame_h


def headline(base, lines, sub, cx, top, size, sub_size):
    d = ImageDraw.Draw(base)
    f = font(FONT_XB, size)
    y = top
    for line in lines:
        d.text((cx, y), line, font=f, fill=IVORY, anchor="ma")
        y += int(size * 1.12)
    y += int(size * 0.18)
    rule_w = int(size * 2.4)
    d.rounded_rectangle([cx - rule_w // 2, y, cx + rule_w // 2,
                         y + max(8, size // 9)], radius=6, fill=GOLD)
    y += int(size * 0.42)
    d.text((cx, y), sub, font=font(FONT_B, sub_size), fill=GOLD_L, anchor="ma")
    return y + sub_size


def pill(base, text, cx, y, size):
    d = ImageDraw.Draw(base)
    f = font(FONT_B, size)
    tw = d.textlength(text, font=f)
    pad_x, pad_y = int(size * 0.9), int(size * 0.42)
    d.rounded_rectangle([cx - tw / 2 - pad_x, y - pad_y,
                         cx + tw / 2 + pad_x, y + size + pad_y],
                        radius=int(size * 0.95), outline=GOLD,
                        width=max(3, size // 14))
    d.text((cx, y), text, font=f, fill=IVORY, anchor="ma")


def screen_path(name, tablet):
    sub = "ipad/" if tablet else ""
    return os.path.join(ROOT, f"test/screenshots/en/{sub}{name}.png")


def framed(w, h, name, lines, sub, crop, tablet, frame_w, head_size,
           sub_size, top_head, frame_top):
    img = canvas(w, h)
    headline(img, lines, sub, w // 2, top_head, head_size, sub_size)
    if tablet and crop < 0.5:
        frame_w = int(w * 0.88)
    bottom = device(img, screen_path(name, tablet), w // 2, frame_top,
                    frame_w, crop, tablet=tablet, max_bottom=h - int(h * 0.035))
    if h - bottom > int(h * 0.075):
        pill(img, "House Tour: Real Estate Exam", w // 2,
             bottom + int(h * 0.028), max(30, int(w * 0.026)))
    return img.convert("RGB")


def icon_img(size):
    ic = Image.open(ICON).convert("RGB")
    inset = int(ic.width * 0.035)
    ic = ic.crop((inset, inset, ic.width - inset, ic.height - inset))
    ic = ic.resize((size, size), Image.LANCZOS)
    out = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    out.paste(ic, (0, 0), rounded_mask((size, size), int(size * 0.22)))
    return out


def feature():
    w, h = 1024, 500
    img = canvas(w, h)
    img.alpha_composite(icon_img(220), (48, 140))
    d = ImageDraw.Draw(img)
    d.text((300, 112), "House Tour:", font=font(FONT_XB, 54), fill=IVORY)
    d.text((300, 178), "Real Estate Exam", font=font(FONT_XB, 54), fill=IVORY)
    d.rounded_rectangle([304, 262, 464, 274], radius=6, fill=GOLD)
    d.text((300, 292), "588 questions, room by room",
           font=font(FONT_B, 32), fill=GOLD_L)
    d.text((300, 342), "Every answer explained",
           font=font(FONT_B, 30), fill=IVORY)
    device(img, screen_path("01_home", False), 934, 56, 168, 0.712,
           max_bottom=h + 260)
    return img.convert("RGB")


def header():
    w, h = 3840, 1646
    img = canvas(w, h)
    img.alpha_composite(icon_img(430), (190, 210))
    d = ImageDraw.Draw(img)
    d.text((190, 700), "House Tour:", font=font(FONT_XB, 150), fill=IVORY)
    d.text((190, 875), "Real Estate Exam", font=font(FONT_XB, 150), fill=IVORY)
    d.rounded_rectangle([198, 1085, 560, 1105], radius=10, fill=GOLD)
    d.text((190, 1150), "588 questions, room by room",
           font=font(FONT_B, 76), fill=GOLD_L)
    d.text((190, 1265), "Every answer explained, with its source",
           font=font(FONT_B, 64), fill=IVORY)
    for i, name in enumerate(["01_home", "02_quiz", "04_exam"]):
        device(img, screen_path(name, False), 2380 + i * 560, 150, 520,
               SCREENS[[s[0] for s in SCREENS].index(name)][3][0],
               max_bottom=h + 500)
    return img.convert("RGB")


def search():
    w, h = 3840, 2560
    img = canvas(w, h)
    headline(img, ["Get the keys to your license"],
             "588 questions  ·  7 sections  ·  timed mock exams",
             w // 2, 150, 150, 68)
    for i, name in enumerate(["01_home", "02_quiz", "05_stats"]):
        device(img, screen_path(name, False), 820 + i * 1100, 600, 860,
               SCREENS[[s[0] for s in SCREENS].index(name)][3][0],
               max_bottom=h - 90)
    return img.convert("RGB")


SETS = [
    # folder, count, tablet, canvas, frame_w, head, sub, top_head, frame_top
    ("apple-iphone", 10, False, (1290, 2796), 1040, 104, 44, 96, 560),
    ("apple-ipad", 10, True, (2048, 2732), 1640, 112, 48, 96, 560),
    ("play-phone", 8, False, (1080, 1920), 680, 70, 34, 54, 356),
    ("play-7in", 8, True, (1200, 1920), 980, 72, 36, 56, 384),
    ("play-10in", 8, True, (1600, 2560), 1320, 94, 44, 80, 500),
]


def main():
    for name, *_ in SCREENS:
        for tablet in (False, True):
            p = screen_path(name, tablet)
            assert os.path.exists(p), f"missing capture {p}"
    for folder, count, tablet, (w, h), fw, hs, ss, th, ft in SETS:
        os.makedirs(os.path.join(OUT, folder), exist_ok=True)
        for i, (name, lines, sub, crops) in enumerate(SCREENS[:count], 1):
            img = framed(w, h, name, lines, sub, crops[1 if tablet else 0],
                         tablet, fw, hs, ss, th, ft)
            path = os.path.join(OUT, folder, f"{i:02d}.png")
            img.save(path, optimize=True)
            print(path, img.size)
    for fname, img, size in [("feature.png", feature(), (1024, 500)),
                             ("header.png", header(), (3840, 1646)),
                             ("search.png", search(), (3840, 2560))]:
        assert img.size == size, (fname, img.size)
        img.save(os.path.join(OUT, fname), optimize=True)
        print(fname, img.size)
    ic = Image.open(ICON).convert("RGB")
    inset = int(ic.width * 0.035)
    ic = ic.crop((inset, inset, ic.width - inset, ic.height - inset))
    ic = ic.resize((512, 512), Image.LANCZOS)
    ic.save(os.path.join(OUT, "icon-512.png"), optimize=True)
    print("icon-512.png", ic.size)


if __name__ == "__main__":
    sys.exit(main())
