#!/usr/bin/env python3
"""Generates texture assets: torch cookie, posters, signs, decals, paper."""
import os, math, random
from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = os.path.join(os.path.dirname(__file__), "..")
TEX = os.path.join(ROOT, "textures")
UI = os.path.join(TEX, "ui")
POST = os.path.join(TEX, "posters")
os.makedirs(UI, exist_ok=True)
os.makedirs(POST, exist_ok=True)
FONT_DIR = os.path.join(ROOT, "fonts")
rnd = random.Random(3)


def font(name, size):
    return ImageFont.truetype(os.path.join(FONT_DIR, name), size)


# ---------------------------------------------------------------- torch cookie
def torch_cookie():
    size = 256
    im = Image.new("L", (size, size), 0)
    d = ImageDraw.Draw(im)
    for r in range(size // 2, 0, -1):
        v = int(255 * (1.0 - (r / (size / 2)) ** 2.2))
        v = max(0, min(255, v))
        d.ellipse([size / 2 - r, size / 2 - r, size / 2 + r, size / 2 + r], fill=v)
    im = im.filter(ImageFilter.GaussianBlur(6))
    im.save(os.path.join(UI, "torch_cookie.png"))
    # soft round falloff for the UI glow
    print("torch_cookie")


def radial(name, size=128, power=2.0, color=(255, 255, 255)):
    im = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    px = im.load()
    c = size / 2
    for y in range(size):
        for x in range(size):
            d = math.hypot(x - c, y - c) / c
            a = max(0.0, 1.0 - d) ** power
            px[x, y] = (color[0], color[1], color[2], int(255 * a))
    im.save(os.path.join(UI, name + ".png"))
    print(name)


# ---------------------------------------------------------------- paper & letters
def paper_base(w=760, h=1000, tint=(226, 218, 198)):
    im = Image.new("RGB", (w, h), tint)
    d = ImageDraw.Draw(im)
    for i in range(900):
        x, y = rnd.randrange(w), rnd.randrange(h)
        g = rnd.randint(-18, 12)
        d.point((x, y), fill=(tint[0] + g, tint[1] + g, tint[2] + g))
    # stains
    stain = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    sd = ImageDraw.Draw(stain)
    for i in range(14):
        x, y = rnd.randrange(w), rnd.randrange(h)
        r = rnd.randrange(30, 140)
        a = rnd.randrange(10, 32)
        sd.ellipse([x - r, y - r, x + r, y + r], fill=(120, 96, 62, a))
    im = Image.alpha_composite(im.convert("RGBA"), stain.filter(ImageFilter.GaussianBlur(12)))
    # edge darkening
    vig = Image.new("L", (w, h), 0)
    vd = ImageDraw.Draw(vig)
    for i in range(26):
        vd.rectangle([i, i, w - i, h - i], outline=int(255 * (1 - i / 26) ** 3))
    im = Image.composite(Image.new("RGBA", (w, h), (60, 46, 30, 255)), im, vig.filter(ImageFilter.GaussianBlur(8)))
    return im


def letter(name, lines, date_line=""):
    im = paper_base()
    d = ImageDraw.Draw(im)
    f = font("SpecialElite-Regular.ttf", 26) if os.path.exists(os.path.join(FONT_DIR, "SpecialElite-Regular.ttf")) else font("IBMPlexMono-Regular.ttf.ttf", 24)
    y = 70
    if date_line:
        d.text((60, y), date_line, font=font("IBMPlexMono-Regular.ttf.ttf", 18), fill=(70, 60, 48))
        y += 56
    for line in lines:
        d.text((60, y), line, font=f, fill=(38, 32, 26))
        y += 36
    im.convert("RGB").save(os.path.join(POST, name + ".jpg"), quality=88)
    print("letter", name)


def poster(name, title, body_lines, w=420, h=600, bg=(226, 222, 206), fg=(40, 60, 70), accent=(150, 40, 40)):
    im = Image.new("RGB", (w, h), bg)
    d = ImageDraw.Draw(im)
    d.rectangle([0, 0, w - 1, h - 1], outline=accent, width=6)
    d.rectangle([14, 14, w - 15, 96], fill=accent)
    tf = font("Oswald.ttf", 40)
    d.text((26, 26), title, font=tf, fill=(240, 236, 226))
    y = 130
    bf = font("Inter.ttf", 24)
    for line in body_lines:
        d.text((30, y), line, font=bf, fill=fg)
        y += 34
    # grime
    for i in range(600):
        x, y2 = rnd.randrange(w), rnd.randrange(h)
        d.point((x, y2), fill=(bg[0] - rnd.randint(0, 40), bg[1] - rnd.randint(0, 40), bg[2] - rnd.randint(0, 40)))
    im.save(os.path.join(POST, name + ".jpg"), quality=86)
    print("poster", name)


def sign(name, text, sub="", w=512, h=160, bg=(30, 40, 46), fg=(226, 226, 210)):
    im = Image.new("RGB", (w, h), bg)
    d = ImageDraw.Draw(im)
    d.rectangle([0, 0, w - 1, h - 1], outline=(190, 190, 180), width=4)
    f = font("Oswald.ttf", 64)
    bb = d.textbbox((0, 0), text, font=f)
    d.text(((w - (bb[2] - bb[0])) / 2, 28), text, font=f, fill=fg)
    if sub:
        f2 = font("Inter.ttf", 26)
        bb2 = d.textbbox((0, 0), sub, font=f2)
        d.text(((w - (bb2[2] - bb2[0])) / 2, 104), sub, font=f2, fill=(180, 180, 170))
    im.save(os.path.join(POST, name + ".jpg"), quality=88)
    print("sign", name)


def splatter(name, size=256, color=(88, 8, 8)):
    im = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    cx, cy = size // 2, size // 2
    for i in range(70):
        a = rnd.random() * math.tau
        r = rnd.random() ** 0.6 * size * 0.34
        x, y = cx + math.cos(a) * r, cy + math.sin(a) * r
        s = rnd.randint(3, 26) * (1 - r / (size * 0.5))
        d.ellipse([x - s, y - s, x + s, y + s], fill=(color[0], color[1], color[2], rnd.randint(150, 245)))
    # drips
    for i in range(12):
        x = cx + rnd.randint(-60, 60)
        ln = rnd.randint(20, 90)
        d.rectangle([x, cy, x + rnd.randint(3, 7), cy + ln], fill=(color[0], color[1], color[2], 200))
    im = im.filter(ImageFilter.GaussianBlur(0.7))
    im.save(os.path.join(POST, name + ".png"))
    print("decal", name)


def puddle(name, size=256):
    im = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    d.ellipse([18, 60, size - 18, size - 60], fill=(12, 14, 14, 210))
    im = im.filter(ImageFilter.GaussianBlur(9))
    im.save(os.path.join(POST, name + ".png"))
    print("decal", name)


def chart(name):
    im = paper_base(420, 560, (232, 228, 214))
    d = ImageDraw.Draw(im)
    d.text((24, 20), "ST. AURELIA — PATIENT CHART", font=font("Inter.ttf", 20), fill=(30, 30, 30))
    d.line([24, 50, 396, 50], fill=(90, 90, 90), width=2)
    rows = ["NAME: ...........", "ID: 0044", "WARD: B", "ADM: 11/03/1994", "DX: ?", "PHYS: AL-HAKIM",
            "NOTES: refuses food. speaks of a", "binding. no next of kin.", "REVIEW: 3 weeks"]
    y = 66
    for r in rows:
        d.text((24, y), r, font=font("IBMPlexMono-Regular.ttf.ttf", 20), fill=(40, 40, 40))
        y += 30
    im.convert("RGB").save(os.path.join(POST, name + ".jpg"), quality=86)
    print("chart", name)


def notice_board(name):
    w, h = 700, 500
    im = Image.new("RGB", (w, h), (58, 48, 38))
    d = ImageDraw.Draw(im)
    for i in range(4):
        x = 20 + i * 168
        y = 24 + rnd.randint(-6, 6)
        pw, ph = 150, 200
        col = (220, 214, 196) if i % 2 == 0 else (200, 206, 190)
        d.rectangle([x, y, x + pw, y + ph], fill=col)
        for k in range(7):
            d.line([x + 12, y + 30 + k * 22, x + pw - 12, y + 30 + k * 22], fill=(90, 90, 88), width=2)
    d.rectangle([0, 0, w - 1, h - 1], outline=(40, 32, 26), width=10)
    im.save(os.path.join(POST, name + ".jpg"), quality=84)
    print("board", name)


def grime(name, size=512):
    im = Image.new("L", (size, size), 0)
    d = ImageDraw.Draw(im)
    for i in range(200):
        x, y = rnd.randrange(size), rnd.randrange(size)
        r = rnd.randint(20, 160)
        d.ellipse([x - r, y - r, x + r, y + r], fill=rnd.randint(20, 90))
    im = im.filter(ImageFilter.GaussianBlur(24))
    im.save(os.path.join(POST, name + ".png"))


def paper_ui():
    paper_base(900, 1200).convert("RGB").save(os.path.join(UI, "paper.jpg"), quality=90)
    print("paper_ui")


def vignette():
    size = 256
    im = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    px = im.load()
    c = size / 2
    for y in range(size):
        for x in range(size):
            d = math.hypot(x - c, y - c) / c
            a = int(255 * max(0.0, (d - 0.45) / 0.55) ** 1.6)
            px[x, y] = (0, 0, 0, min(255, a))
    im.save(os.path.join(UI, "vignette.png"))
    print("vignette")


torch_cookie()
radial("glow", 128, 2.4)
radial("soft_glow", 256, 3.2, (255, 220, 170))
vignette()
paper_ui()

poster("p_wash", "WASH YOUR HANDS", ["Protect yourself and others.", "Alcohol rub at every station.", "", "Infection Control 1993"])
poster("p_visiting", "VISITING HOURS", ["16:00 - 18:00 ONLY", "Two visitors per patient.", "No food in the wards.", "", "Ward B Sister"], accent=(40, 60, 90))
poster("p_notice", "NOTICE", ["The east wing is closed", "pending inspection.", "", "Do not remove the seals.", "", "Administration"], accent=(70, 60, 40))
poster("p_health", "YOUR HEALTH IS", ["YOUR RESPONSIBILITY", "", "Report every symptom.", "Early care saves lives.", "", "Ministry of Health"], accent=(30, 70, 60))
poster("p_evac", "FIRE EVACUATION", ["1. Leave by the nearest exit", "2. Do not use the lift", "3. Assembly at the front gate", "", "Drill every first Monday"], accent=(150, 30, 30))
poster("p_quiet", "SILENCE", ["Patients are resting.", "", "No radios. No running.", "No visitors after 18:00."], accent=(60, 60, 60))
poster("p_xray", "RADIOLOGY", ["Protect: lead apron required", "Film badge must be worn", "", "Do not enter during exposure"], accent=(30, 40, 60))
poster("p_quarantine", "QUARANTINE", ["WARD B - NO ENTRY", "", "By order of the", "District Health Officer", "07 / 1994"], accent=(140, 20, 20))

sign("s_ward_a", "WARD A", "General medicine")
sign("s_ward_b", "WARD B", "Closed")
sign("s_radiology", "RADIOLOGY", "Level 3")
sign("s_morgue", "MORGUE", "Authorised only")
sign("s_theatre", "THEATRE", "Sterile area")
sign("s_reception", "RECEPTION", "")
sign("s_exit", "EXIT", "Stairs")
sign("s_lab", "LABORATORY", "")
sign("s_records", "RECORDS", "")
sign("s_pharmacy", "PHARMACY", "")
sign("s_staff", "STAFF ONLY", "")
sign("s_laundry", "LAUNDRY", "")
sign("s_chapel", "CHAPEL", "")

splatter("blood_a")
splatter("blood_b", color=(70, 6, 6))
splatter("blood_smear", 256, (60, 8, 8))
puddle("puddle")
chart("c_patient44")
notice_board("b_notice")
grime("grime")
print("assets done")
