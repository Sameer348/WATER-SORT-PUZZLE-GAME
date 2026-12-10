"""Adds the title text to build/assets/feature_bg.png -> store/feature_graphic.png (1024x500)."""
from PIL import Image, ImageDraw, ImageFont

FONT = "/System/Library/Fonts/Supplemental/Arial Rounded Bold.ttf"
img = Image.open("build/assets/feature_bg.png").convert("RGB")
d = ImageDraw.Draw(img)

def grad_text(xy, text, size, c1, c2):
    f = ImageFont.truetype(FONT, size)
    box = d.textbbox(xy, text, font=f)
    w, h = box[2] - box[0], box[3] - box[1]
    g = Image.new("RGB", (w, h))
    gd = ImageDraw.Draw(g)
    for x in range(w):
        t = x / max(1, w - 1)
        gd.line([(x, 0), (x, h)], fill=tuple(int(a + (b - a) * t) for a, b in zip(c1, c2)))
    m = Image.new("L", img.size)
    ImageDraw.Draw(m).text(xy, text, font=f, fill=255)
    img.paste(g, (box[0], box[1]), m.crop(box))
    return box

grad_text((60, 120), "PRISM", 104, (125, 249, 255), (232, 140, 230))
grad_text((64, 236), "POUR", 74, (140, 160, 255), (220, 140, 240))
small = ImageFont.truetype(FONT, 30)
d.text((64, 340), "Sort the colours.\nFind your calm.", font=small, spacing=8, fill=(230, 230, 255))
d.text((64, 430), "1000 levels   |   No ads   |   Offline", font=ImageFont.truetype(FONT, 24), fill=(170, 175, 220))
img.save("store/feature_graphic.png")
print("store/feature_graphic.png", img.size)
