#!/usr/bin/env python3
"""Draws the face decals (eyes, brows, mouth) for every face style and mood.

python3 tools/make_faces.py            -> assets/faces/<style>/<mood>.png (256x256, transparent)

Own work (CC0 for this project). Drawn 4x larger and scaled down, so the lines stay smooth.
The layout matches Faces.FIT in scripts/faces.gd: the eyes sit at y=98, the mouth at y=178 (256 space).
"""
import math
import os

from PIL import Image, ImageChops, ImageDraw

SS = 4  # supersampling
N = 256
OUT = os.path.join(os.path.dirname(__file__), "..", "assets", "faces")

EYE = (23, 17, 14, 255)
MOUTH_LINE = (58, 30, 28, 240)
MOUTH_IN = (43, 13, 18, 255)
TEETH = (239, 233, 222, 255)
TEAR = (54, 58, 92, 235)

STYLES = {
    "m": {"brow": (29, 23, 18, 255), "brow_w": 9.0, "eye_w": 21.0, "eye_h": 27.0, "lash": False},
    "f": {"brow": (42, 29, 22, 255), "brow_w": 6.5, "eye_w": 23.0, "eye_h": 29.0, "lash": True},
    "oma": {"brow": (190, 185, 177, 255), "brow_w": 7.5, "eye_w": 20.0, "eye_h": 25.0, "lash": False, "wrinkles": True},
    "tear": {"brow": (36, 26, 22, 255), "brow_w": 6.5, "eye_w": 23.0, "eye_h": 29.0, "lash": True, "tear": True},
}

# eye: scale, top (lid covers this part of the eye from the top), tilt (+ = inner corner of the lid lower: angry,
# - = inner higher: sad), bottom (happy squint from below). brow: dy (whole brow), inner/outer (extra drop at the
# end, + = lower), arch. mouth: kind + params.
MOODS = {
    "neutral": {"eye": {"top": 0.14}, "brow": {"dy": 0, "inner": 0, "outer": 2, "arch": 3},
                "mouth": {"kind": "line", "w": 40, "curve": 3}},
    "happy": {"eye": {"top": 0.08, "bottom": 0.34}, "brow": {"dy": -4, "inner": 0, "outer": 2, "arch": 5},
              "mouth": {"kind": "line", "w": 48, "curve": 13, "cheeks": True}},
    "hyped": {"eye": {"scale": 1.18, "top": 0.0}, "brow": {"dy": -10, "inner": 0, "outer": 1, "arch": 7},
              "mouth": {"kind": "grin", "w": 54, "h": 26}},
    "focus": {"eye": {"top": 0.46}, "brow": {"dy": 3, "inner": 4, "outer": 0, "arch": 2},
              "mouth": {"kind": "o", "w": 18, "h": 18}},
    "annoyed": {"eye": {"top": 0.5}, "brow": {"dy": 4, "inner": 2, "outer": 2, "arch": 0},
                "mouth": {"kind": "line", "w": 34, "curve": -4, "skew": 6}},
    "angry": {"eye": {"top": 0.34, "tilt": 0.42}, "brow": {"dy": 3, "inner": 13, "outer": -5, "arch": -1},
              "mouth": {"kind": "grr", "w": 40, "h": 15, "curve": -7}},
    "sad": {"eye": {"top": 0.3, "tilt": -0.38}, "brow": {"dy": -2, "inner": -11, "outer": 5, "arch": 1},
            "mouth": {"kind": "line", "w": 30, "curve": -10}},
    "shock": {"eye": {"scale": 1.3, "top": 0.0, "round": True}, "brow": {"dy": -13, "inner": -2, "outer": 0, "arch": 8},
              "mouth": {"kind": "o", "w": 22, "h": 28}},
}
BLINKS = ["neutral", "annoyed", "angry", "sad"]

EYE_X = 42.0  # half the distance between the eyes
EYE_Y = 96.0
BROW_Y = 63.0
MOUTH_Y = 178.0


def s(v):
    return v * SS


def bezier(p0, p1, p2, steps=24):
    pts = []
    for i in range(steps + 1):
        t = i / steps
        x = (1 - t) ** 2 * p0[0] + 2 * (1 - t) * t * p1[0] + t * t * p2[0]
        y = (1 - t) ** 2 * p0[1] + 2 * (1 - t) * t * p1[1] + t * t * p2[1]
        pts.append((x, y))
    return pts


def stroke(d, pts, width, color, taper=False):
    """A thick polyline with round ends. taper: thinner towards the last point."""
    n = len(pts)
    for i in range(n - 1):
        w = width * (1.0 - 0.55 * i / max(n - 1, 1)) if taper else width
        d.line([(s(pts[i][0]), s(pts[i][1])), (s(pts[i + 1][0]), s(pts[i + 1][1]))], fill=color, width=int(s(w)))
        r = s(w) / 2.0
        d.ellipse([s(pts[i][0]) - r, s(pts[i][1]) - r, s(pts[i][0]) + r, s(pts[i][1]) + r], fill=color)
    w = width * 0.45 if taper else width
    r = s(w) / 2.0
    d.ellipse([s(pts[-1][0]) - r, s(pts[-1][1]) - r, s(pts[-1][0]) + r, s(pts[-1][1]) + r], fill=color)


def lid_line(cx, cy, w, h, top, tilt, inner_side):
    """Y of the upper lid at the inner and outer corner (256 space)."""
    y = cy - h / 2 + top * h
    inner = y + tilt * h * 0.5
    outer = y - tilt * h * 0.5
    xi = cx + inner_side * (w / 2 + 2)
    xo = cx - inner_side * (w / 2 + 2)
    return (xi, inner), (xo, outer)


def draw_eye(img, cx, cy, st, e, closed=False):
    w = st["eye_w"] * e.get("scale", 1.0)
    h = st["eye_h"] * e.get("scale", 1.0)
    if e.get("round"):
        w = h * 0.86
    inner_side = 1.0 if cx < N / 2 else -1.0  # direction from this eye towards the nose
    d = ImageDraw.Draw(img)
    if closed:
        tilt = e.get("tilt", 0.0)
        a = (cx - w / 2 - 1, cy + 2 + (tilt * 6 * inner_side if inner_side < 0 else -tilt * 6))
        b = (cx + w / 2 + 1, cy + 2 + (tilt * 6 * inner_side if inner_side > 0 else -tilt * 6))
        stroke(d, bezier(a, (cx, cy + 8), b), 4.4, EYE)
        if st["lash"]:
            o = a if inner_side > 0 else b
            stroke(d, [o, (o[0] - inner_side * 4, o[1] - 2)], 3.0, EYE)
        return
    layer = Image.new("RGBA", img.size, (0, 0, 0, 0))
    ld = ImageDraw.Draw(layer)
    ld.ellipse([s(cx - w / 2), s(cy - h / 2), s(cx + w / 2), s(cy + h / 2)], fill=EYE)
    r = 3.5 * e.get("scale", 1.0)
    hx, hy = cx + w * 0.18, cy - h * 0.2
    ld.ellipse([s(hx - r), s(hy - r), s(hx + r), s(hy + r)], fill=(255, 255, 255, 255))
    r2 = 1.3
    ld.ellipse([s(cx - w * 0.15 - r2), s(cy + h * 0.18 - r2), s(cx - w * 0.15 + r2), s(cy + h * 0.18 + r2)], fill=(255, 255, 255, 200))
    mask = Image.new("L", img.size, 255)
    md = ImageDraw.Draw(mask)
    top = e.get("top", 0.0)
    tilt = e.get("tilt", 0.0)
    pi, po = lid_line(cx, cy, w, h, top, tilt, inner_side)
    if top > 0.0 or tilt != 0.0:
        md.polygon([(s(pi[0]), s(pi[1])), (s(po[0]), s(po[1])), (s(po[0]), 0), (s(pi[0]), 0)], fill=0)
    bottom = e.get("bottom", 0.0)
    if bottom > 0.0:
        yb = cy + h / 2 - bottom * h
        pts = [(s(x), s(y)) for x, y in bezier((cx - w / 2 - 3, yb + 3), (cx, yb - 5), (cx + w / 2 + 3, yb + 3))]
        md.polygon(pts + [(s(cx + w), s(cy + h)), (s(cx - w), s(cy + h))], fill=0)
    a = ImageChops.multiply(layer.getchannel("A"), mask)
    layer.putalpha(a)
    img.alpha_composite(layer)
    # the lid line on top (and a lash flick)
    if top > 0.0 or tilt != 0.0:
        stroke(d, [pi, po], 4.2 if not st["lash"] else 5.0, EYE)
    if st["lash"]:
        oy = po[1] if (top > 0.0 or tilt != 0.0) else cy - h * 0.32
        ox = po[0]
        stroke(d, [(ox, oy), (ox - inner_side * 5, oy - 3.5)], 3.2, EYE)
    if bottom > 0.0:
        yb = cy + h / 2 - bottom * h
        stroke(d, bezier((cx - w / 2 - 1, yb + 2), (cx, yb - 4), (cx + w / 2 + 1, yb + 2)), 2.2, (40, 28, 24, 200))


def draw_brow(img, cx, st, b):
    d = ImageDraw.Draw(img)
    inner_side = 1.0 if cx < N / 2 else -1.0
    xi = N / 2 - inner_side * 18
    xo = N / 2 - inner_side * 64
    yi = BROW_Y + b["dy"] + b["inner"]
    yo = BROW_Y + b["dy"] + b["outer"]
    mid = ((xi + xo) / 2, (yi + yo) / 2 - b["arch"])
    stroke(d, bezier((xi, yi), mid, (xo, yo)), st["brow_w"], st["brow"], taper=True)


def draw_mouth(img, m, st):
    d = ImageDraw.Draw(img)
    cx = N / 2 + m.get("skew", 0)
    cy = MOUTH_Y
    w = m["w"]
    k = m["kind"]
    if k == "line":
        c = m["curve"]
        a, b = (cx - w / 2, cy - c * 0.3), (cx + w / 2, cy - c * 0.3 + m.get("skew", 0) * 0.3)
        stroke(d, bezier(a, (cx, cy + c), b), 4.6, MOUTH_LINE)
        if m.get("cheeks"):
            for side in (-1, 1):
                x = cx + side * (w / 2 + 3)
                stroke(d, bezier((x - side * 2, cy - c * 0.3 - 4), (x + side * 1.5, cy - c * 0.3), (x - side * 1, cy - c * 0.3 + 4)), 2.4, (70, 40, 36, 170))
    elif k == "o":
        h = m["h"]
        d.ellipse([s(cx - w / 2), s(cy - h / 2), s(cx + w / 2), s(cy + h / 2)], fill=MOUTH_IN, outline=MOUTH_LINE, width=int(s(3.8)))
    elif k == "grin":
        h = m["h"]
        top = [(cx - w / 2, cy - h * 0.35), (cx, cy - h * 0.45), (cx + w / 2, cy - h * 0.35)]
        bot = bezier((cx + w / 2, cy - h * 0.35), (cx, cy + h * 1.15), (cx - w / 2, cy - h * 0.35))
        poly = [(s(x), s(y)) for x, y in bezier(top[0], top[1], top[2]) + bot]
        d.polygon(poly, fill=MOUTH_IN)
        # upper teeth
        layer = Image.new("RGBA", img.size, (0, 0, 0, 0))
        ld = ImageDraw.Draw(layer)
        ld.rectangle([s(cx - w / 2), s(cy - h * 0.6), s(cx + w / 2), s(cy - h * 0.05)], fill=TEETH)
        mask = Image.new("L", img.size, 0)
        ImageDraw.Draw(mask).polygon(poly, fill=255)
        layer.putalpha(ImageChops.multiply(layer.getchannel("A"), mask))
        img.alpha_composite(layer)
        d.line(poly + [poly[0]], fill=MOUTH_LINE, width=int(s(3)), joint="curve")
    elif k == "grr":
        h = m["h"]
        c = m["curve"]
        top = bezier((cx - w / 2, cy - h / 2 - c * 0.2), (cx, cy - h / 2 + c * 0.5), (cx + w / 2, cy - h / 2 - c * 0.2))
        bot = bezier((cx + w / 2, cy + h / 2 - c * 0.2), (cx, cy + h / 2 + c * 0.5), (cx - w / 2, cy + h / 2 - c * 0.2))
        poly = [(s(x), s(y)) for x, y in top + bot]
        d.polygon(poly, fill=TEETH)
        mid = bezier((cx - w / 2, cy - c * 0.2), (cx, cy + c * 0.5), (cx + w / 2, cy - c * 0.2))
        stroke(d, mid, 2.0, (90, 70, 66, 255))
        for i in range(1, 4):
            x = cx - w / 2 + w * i / 4
            d.line([(s(x), s(cy - h / 2 + 1 + c * 0.1)), (s(x), s(cy + h / 2 - 1 + c * 0.1))], fill=(150, 130, 124, 255), width=int(s(1.4)))
        d.line(poly + [poly[0]], fill=MOUTH_LINE, width=int(s(3.2)), joint="curve")


def extras(img, st):
    d = ImageDraw.Draw(img)
    if st.get("wrinkles"):
        for side in (-1, 1):
            x = N / 2 + side * (EYE_X + st["eye_w"] / 2 + 5)
            for dy in (-5, 0, 5):
                stroke(d, [(x, EYE_Y + dy * 0.8), (x + side * 6, EYE_Y + dy * 1.4)], 1.8, (120, 92, 80, 150))
        for side in (-1, 1):
            x = N / 2 + side * 26
            stroke(d, bezier((x, 152), (x + side * 6, 168), (x + side * 3, 184)), 2.0, (120, 92, 80, 130))
    if st.get("tear"):
        x, y = N / 2 + EYE_X + 3, EYE_Y + 24
        pts = [(x, y - 7)] + [(x + 4.2 * math.sin(a), y + 2 + 4.2 * math.cos(a)) for a in [i * math.pi / 8 for i in range(-6, 7)]] + [(x, y - 7)]
        stroke(ImageDraw.Draw(img), pts, 1.9, TEAR)


def face(style, mood, blink=False, talk=False):
    st = STYLES[style]
    m = dict(MOODS[mood])
    if talk:
        # talking: same eyes and brows, an open mouth (angry keeps its teeth, but opened up)
        w = m["mouth"]["w"]
        m["mouth"] = {"kind": "grr", "w": 36, "h": 20, "curve": -6} if mood == "angry" else (
            m["mouth"] if m["mouth"]["kind"] in ("o", "grin") else {"kind": "o", "w": 18 if w < 44 else 24, "h": 15 if mood != "happy" else 18})
    img = Image.new("RGBA", (s(N), s(N)), (0, 0, 0, 0))
    extras(img, st)
    for side in (-1, 1):
        cx = N / 2 + side * EYE_X
        draw_eye(img, cx, EYE_Y, st, m["eye"], closed=blink)
        draw_brow(img, cx, st, m["brow"])
    draw_mouth(img, m["mouth"], st)
    return img.resize((N, N), Image.LANCZOS)


def main():
    for style in STYLES:
        folder = os.path.join(OUT, style)
        os.makedirs(folder, exist_ok=True)
        for mood in MOODS:
            face(style, mood).save(os.path.join(folder, mood + ".png"), optimize=True)
        for mood in BLINKS:
            face(style, mood, blink=True).save(os.path.join(folder, mood + "_blink.png"), optimize=True)
        for mood in MOODS:
            face(style, mood, talk=True).save(os.path.join(folder, mood + "_talk.png"), optimize=True)
    # a contact sheet for checking by eye
    moods = list(MOODS) + [b + "_blink" for b in BLINKS] + [m + "_talk" for m in list(MOODS)[:4]]
    sheet = Image.new("RGBA", (N * len(moods) // 2, N * 2 * len(STYLES)), (196, 160, 128, 255))
    for r, style in enumerate(STYLES):
        for i, mood in enumerate(moods):
            im = Image.open(os.path.join(OUT, style, mood + ".png"))
            sheet.alpha_composite(im, ((i % (len(moods) // 2)) * N, (r * 2 + i // (len(moods) // 2)) * N))
    sheet.convert("RGB").save("/tmp/faces_sheet.png")


if __name__ == "__main__":
    main()
