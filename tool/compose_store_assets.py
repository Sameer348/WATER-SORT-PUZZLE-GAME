"""Builds the store graphics from rendered artwork and raw simulator captures.

Inputs (create them first):
  build/brand/*.png          flutter test tool/render_brand_test.dart
  build/raw_screenshots/*.png  iPhone 17 Pro captures (1206x2622)
  build/raw_ipad/*.png         iPad Pro 13" captures (2064x2752)

Outputs:
  store/icon_1024.png, store/icon_256.png
  store/feature_graphic.png                    1024x500
  store/screenshots/iphone_6.9/NN_name.png     1320x2868
  store/screenshots/ipad_13/NN_name.png        2064x2752
  store/screenshots/preview/*.png              small copies for the README

Run: python3 tool/compose_store_assets.py
"""
import math
import os
import random

from PIL import Image, ImageDraw, ImageFilter, ImageFont

AVENIR = "/System/Library/Fonts/Avenir Next.ttc"
HEAVY, BOLD, DEMI = 8, 0, 2


def font(size, face=HEAVY):
    return ImageFont.truetype(AVENIR, size, index=face)


def lerp(a, b, t):
    return tuple(int(x + (y - x) * t) for x, y in zip(a, b))


def gradient(size, stops, angle=135):
    """Linear gradient; stops = [(t, (r,g,b)), ...]."""
    w, h = size
    small = Image.new("RGB", (256, 256))
    px = small.load()
    a = math.radians(angle)
    dx, dy = math.cos(a), math.sin(a)
    for y in range(256):
        for x in range(256):
            t = ((x / 255 - 0.5) * dx + (y / 255 - 0.5) * dy) / (abs(dx) * 0.5 + abs(dy) * 0.5) * 0.5 + 0.5
            t = min(1, max(0, t))
            for i in range(len(stops) - 1):
                t0, c0 = stops[i]
                t1, c1 = stops[i + 1]
                if t <= t1:
                    px[x, y] = lerp(c0, c1, (t - t0) / max(1e-6, t1 - t0))
                    break
    return small.resize((w, h), Image.BICUBIC)


def glow(img, center, radius, color, alpha):
    layer = Image.new("RGBA", img.size, (0, 0, 0, 0))
    d = ImageDraw.Draw(layer)
    cx, cy = center
    d.ellipse([cx - radius, cy - radius, cx + radius, cy + radius], fill=color + (alpha,))
    layer = layer.filter(ImageFilter.GaussianBlur(radius * 0.45))
    img.alpha_composite(layer)


def sparkle(img, center, r, alpha=230):
    layer = Image.new("RGBA", img.size, (0, 0, 0, 0))
    d = ImageDraw.Draw(layer)
    cx, cy = center
    pts = []
    for i in range(8):
        a = i * math.pi / 4 - math.pi / 2
        rr = r if i % 2 == 0 else r * 0.18
        pts.append((cx + math.cos(a) * rr, cy + math.sin(a) * rr))
    d.polygon(pts, fill=(255, 255, 255, alpha))
    halo = Image.new("RGBA", img.size, (0, 0, 0, 0))
    ImageDraw.Draw(halo).ellipse([cx - r * 0.6, cy - r * 0.6, cx + r * 0.6, cy + r * 0.6], fill=(255, 255, 255, 90))
    img.alpha_composite(halo.filter(ImageFilter.GaussianBlur(r * 0.3)))
    img.alpha_composite(layer)


def text_gradient(img, xy, text, f, c1, c2, anchor="la", shadow=True):
    d = ImageDraw.Draw(img)
    box = d.textbbox(xy, text, font=f, anchor=anchor)
    if shadow:
        sh = Image.new("RGBA", img.size, (0, 0, 0, 0))
        ImageDraw.Draw(sh).text((xy[0], xy[1] + f.size * 0.06), text, font=f, anchor=anchor, fill=(10, 5, 40, 150))
        img.alpha_composite(sh.filter(ImageFilter.GaussianBlur(f.size * 0.08)))
    w, h = box[2] - box[0], box[3] - box[1]
    g = Image.new("RGBA", (max(1, w), max(1, h)))
    gd = ImageDraw.Draw(g)
    for x in range(w):
        gd.line([(x, 0), (x, h)], fill=lerp(c1, c2, x / max(1, w - 1)) + (255,))
    m = Image.new("L", img.size, 0)
    ImageDraw.Draw(m).text(xy, text, font=f, anchor=anchor, fill=255)
    img.paste(g, (box[0], box[1]), m.crop(box))
    return box


def text_shadowed(img, xy, text, f, fill, anchor="la", spacing=0, align="center"):
    sh = Image.new("RGBA", img.size, (0, 0, 0, 0))
    ImageDraw.Draw(sh).text((xy[0], xy[1] + f.size * 0.06), text, font=f, anchor=anchor, fill=(10, 5, 40, 140), spacing=spacing, align=align)
    img.alpha_composite(sh.filter(ImageFilter.GaussianBlur(f.size * 0.08)))
    ImageDraw.Draw(img).text(xy, text, font=f, anchor=anchor, fill=fill, spacing=spacing, align=align)


def rounded(img, radius):
    m = Image.new("L", img.size, 0)
    ImageDraw.Draw(m).rounded_rectangle([0, 0, img.size[0] - 1, img.size[1] - 1], radius=radius, fill=255)
    out = img.convert("RGBA")
    out.putalpha(m)
    return out


def device(shot, width, radius_frac, bezel_frac):
    """Wraps a screenshot in a simple dark device frame with a light rim."""
    sw = width
    sh = int(shot.height * sw / shot.width)
    screen = rounded(shot.resize((sw, sh), Image.LANCZOS), int(sw * radius_frac))
    b = int(sw * bezel_frac)
    W, H = sw + 2 * b, sh + 2 * b
    frame = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(frame)
    R = int(sw * radius_frac) + b
    d.rounded_rectangle([0, 0, W - 1, H - 1], radius=R, fill=(16, 16, 26, 255))
    d.rounded_rectangle([2, 2, W - 3, H - 3], radius=R - 2, outline=(120, 120, 150, 255), width=max(2, b // 6))
    frame.alpha_composite(screen, (b, b))
    return frame


def shadowed_paste(canvas, layer, pos, blur=40, offset=30, alpha=150):
    sh = Image.new("RGBA", canvas.size, (0, 0, 0, 0))
    m = layer.split()[3].point(lambda v: alpha if v > 0 else 0)
    sh.paste((8, 4, 30, 255), (pos[0], pos[1] + offset), m)
    canvas.alpha_composite(sh.filter(ImageFilter.GaussianBlur(blur)))
    canvas.alpha_composite(layer, pos)


def deco(name, height, angle=0):
    im = Image.open(f"build/brand/{name}.png").convert("RGBA")
    im = im.resize((int(im.width * height / im.height), height), Image.LANCZOS)
    if angle:
        im = im.rotate(angle, resample=Image.BICUBIC, expand=True)
    return im


# Each slide: raw file, headline, accent line, sub line, background palette.
SLIDES = [
    ("02_gameplay", "SORT THE", "COLOURS", "Tap, pour and relax",
     [(0, (122, 44, 240)), (0.55, (60, 34, 190)), (1, (14, 124, 156))], ((125, 249, 255), (255, 140, 230))),
    ("03_pour", "SATISFYING", "POURS", "Glassy bottles, flowing liquid",
     [(0, (240, 70, 160)), (0.5, (120, 40, 210)), (1, (40, 30, 120))], ((255, 226, 110), (255, 150, 90))),
    ("06_hidden", "HIDDEN", "COLOURS", "Mystery layers to uncover",
     [(0, (20, 140, 170)), (0.5, (30, 70, 160)), (1, (70, 30, 150))], ((140, 255, 200), (125, 220, 255))),
    ("07_victory", "EARN ALL", "3 STARS", "Solve in fewer moves",
     [(0, (255, 150, 60)), (0.45, (230, 60, 130)), (1, (90, 30, 170))], ((255, 240, 140), (255, 200, 80))),
    ("04_levels", "1000", "LEVELS", "From Beginner to Master",
     [(0, (60, 40, 200)), (0.5, (130, 50, 230)), (1, (230, 80, 200))], ((125, 249, 255), (190, 160, 255))),
    ("01_home", "NO ADS.", "NO TRACKING.", "Free, calm and fully offline",
     [(0, (14, 124, 156)), (0.5, (40, 60, 170)), (1, (122, 44, 240))], ((140, 255, 200), (125, 249, 255))),
]


def compose(raw_dir, out_dir, W, H, ipad):
    os.makedirs(out_dir, exist_ok=True)
    rnd = random.Random(3)
    for i, (name, l1, l2, sub, stops, accent) in enumerate(SLIDES, 1):
        canvas = gradient((W, H), stops, angle=120).convert("RGBA")
        glow(canvas, (W * 0.5, H * 0.62), W * 0.55, (255, 255, 255), 55)
        glow(canvas, (W * 0.1, H * 0.12), W * 0.3, accent[0], 60)

        # Decorative bottles, partly behind the device.
        if ipad:
            canvas.alpha_composite(deco("deco_a", int(H * 0.30), 14), (-int(W * 0.03), int(H * 0.60)))
            canvas.alpha_composite(deco("deco_c", int(H * 0.26), -16), (int(W * 0.84), int(H * 0.66)))
        else:
            canvas.alpha_composite(deco("deco_b", int(H * 0.20), 16), (-int(W * 0.07), int(H * 0.70)))
            canvas.alpha_composite(deco("deco_a", int(H * 0.18), -14), (int(W * 0.76), int(H * 0.74)))

        # Headline.
        hs = int(W * (0.085 if ipad else 0.115))
        top = int(H * (0.045 if ipad else 0.055))
        def fit(text, size):
            while font(size).getlength(text) > W * 0.86:
                size -= 4
            return font(size)
        text_shadowed(canvas, (W // 2, top), l1, fit(l1, hs), (255, 255, 255), anchor="ma")
        text_gradient(canvas, (W // 2, top + int(hs * 1.08)), l2, fit(l2, int(hs * 1.08)), accent[0], accent[1], anchor="ma")
        text_shadowed(canvas, (W // 2, top + int(hs * 2.45)), sub, font(int(hs * 0.42), DEMI), (235, 232, 255), anchor="ma")

        # Device.
        shot = Image.open(os.path.join(raw_dir, name + ".png")).convert("RGB")
        if ipad:
            dev = device(shot, int(W * 0.74), 0.028, 0.022)
        else:
            dev = device(shot, int(W * 0.76), 0.115, 0.035)
        y = top + int(hs * 3.25)
        shadowed_paste(canvas, dev, ((W - dev.width) // 2, y), blur=int(W * 0.03), offset=int(W * 0.02))

        # Sparkles only in the side margins next to the headline.
        for side in (0, 1, 0, 1):
            x = rnd.uniform(0.03, 0.09) if side == 0 else rnd.uniform(0.91, 0.97)
            sparkle(canvas, (x * W, rnd.uniform(0.03, 0.16) * H), rnd.uniform(0.012, 0.024) * W, 200)

        out = os.path.join(out_dir, f"{i:02d}_{name.split('_', 1)[1]}.png")
        canvas.convert("RGB").save(out, optimize=True)
        print(out, canvas.size)


def feature_graphic():
    img = Image.open("build/brand/feature_bg.png").convert("RGBA")
    text_gradient(img, (56, 96), "PRISM", font(118), (125, 249, 255), (255, 140, 230))
    text_gradient(img, (60, 222), "POUR", font(84), (150, 170, 255), (230, 140, 240))
    text_shadowed(img, (62, 338), "Sort the colours.\nFind your calm.", font(30, DEMI), (240, 238, 255), spacing=6, align="left")
    pills = Image.new("RGBA", img.size, (0, 0, 0, 0))
    d = ImageDraw.Draw(pills)
    x = 62
    for label in ["1000 LEVELS", "NO ADS", "OFFLINE"]:
        f = font(19, BOLD)
        w = d.textlength(label, font=f)
        d.rounded_rectangle([x, 432, x + w + 28, 466], radius=17, fill=(255, 255, 255, 46), outline=(255, 255, 255, 120), width=2)
        d.text((x + 14, 449), label, font=f, anchor="lm", fill=(255, 255, 255))
        x += w + 40
    img.alpha_composite(pills)
    img.convert("RGB").save("store/feature_graphic.png", optimize=True)
    print("store/feature_graphic.png", img.size)


def icons():
    icon = Image.open("build/brand/icon_1024.png").convert("RGB")
    icon.save("store/icon_1024.png", optimize=True)
    icon.resize((256, 256), Image.LANCZOS).save("store/icon_256.png", optimize=True)


def previews():
    os.makedirs("store/screenshots/preview", exist_ok=True)
    for sub in ["iphone_6.9", "ipad_13"]:
        for f in sorted(os.listdir(f"store/screenshots/{sub}")):
            im = Image.open(f"store/screenshots/{sub}/{f}")
            w = 300 if sub.startswith("iphone") else 420
            im.resize((w, int(w * im.height / im.width)), Image.LANCZOS).save(
                f"store/screenshots/preview/{sub.split('_')[0]}_{f}", optimize=True)


if __name__ == "__main__":
    icons()
    feature_graphic()
    compose("build/raw_screenshots", "store/screenshots/iphone_6.9", 1320, 2868, ipad=False)
    compose("build/raw_ipad", "store/screenshots/ipad_13", 2064, 2752, ipad=True)
    previews()
