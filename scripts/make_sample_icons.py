from PIL import Image, ImageDraw, ImageFilter
import os, math

root = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "examples", "sample-icons")
os.makedirs(os.path.join(root, "app"), exist_ok=True)
os.makedirs(os.path.join(root, "toolbar"), exist_ok=True)

def gradient(w, h, c1, c2):
    img = Image.new("RGBA", (w, h))
    px = img.load()
    for y in range(h):
        for x in range(w):
            t = (x + y) / max(1, (w + h - 2))
            r = int(c1[0] + (c2[0] - c1[0]) * t)
            g = int(c1[1] + (c2[1] - c1[1]) * t)
            b = int(c1[2] + (c2[2] - c1[2]) * t)
            px[x, y] = (r, g, b, 255)
    return img

def draw_glyph(size, c1, c2, kind):
    S = size * 4
    img = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    # rounded square with vertical gradient
    mask = Image.new("L", (S, S), 0)
    md = ImageDraw.Draw(mask)
    r = int(S * 0.22)
    md.rounded_rectangle([2, 2, S - 3, S - 3], radius=r, fill=255)
    grad = gradient(S, S, c1, c2)
    img.paste(grad, (0, 0), mask)
    w = (255, 255, 255, 245)
    lw = max(6, int(S * 0.07))
    cx, cy = S // 2, S // 2
    if kind == "home":
        d.polygon([(cx, S * 0.26), (S * 0.22, S * 0.48), (S * 0.78, S * 0.48)], fill=w)
        d.rectangle([S * 0.30, S * 0.48, S * 0.70, S * 0.76], fill=w)
        d.rectangle([S * 0.44, S * 0.58, S * 0.56, S * 0.76], fill=c1 + (255,))
    elif kind == "search":
        d.ellipse([S * 0.24, S * 0.24, S * 0.62, S * 0.62], outline=w, width=lw)
        d.line([S * 0.58, S * 0.58, S * 0.78, S * 0.78], fill=w, width=int(lw * 1.25))
    elif kind == "gear":
        d.ellipse([cx - S * 0.20, cy - S * 0.20, cx + S * 0.20, cy + S * 0.20], outline=w, width=lw)
        for a in range(0, 360, 45):
            rad = math.radians(a)
            x1 = cx + math.cos(rad) * S * 0.22
            y1 = cy + math.sin(rad) * S * 0.22
            x2 = cx + math.cos(rad) * S * 0.32
            y2 = cy + math.sin(rad) * S * 0.32
            d.line([x1, y1, x2, y2], fill=w, width=int(lw * 1.1))
    elif kind == "star":
        pts = []
        for i in range(10):
            a = -math.pi / 2 + i * math.pi / 5
            rr = S * (0.28 if i % 2 == 0 else 0.13)
            pts.append((cx + math.cos(a) * rr, cy + math.sin(a) * rr))
        d.polygon(pts, fill=w)
    elif kind == "play":
        d.polygon([(S * 0.38, S * 0.28), (S * 0.74, S * 0.50), (S * 0.38, S * 0.72)], fill=w)
    elif kind == "bell":
        d.ellipse([S * 0.30, S * 0.26, S * 0.70, S * 0.66], fill=w)
        d.rectangle([S * 0.26, S * 0.60, S * 0.74, S * 0.68], fill=w)
        d.ellipse([S * 0.44, S * 0.68, S * 0.56, S * 0.78], fill=w)
    elif kind == "download":
        d.line([cx, S * 0.28, cx, S * 0.60], fill=w, width=lw)
        d.polygon([(S * 0.36, S * 0.54), (S * 0.64, S * 0.54), (cx, S * 0.72)], fill=w)
        d.line([S * 0.28, S * 0.80, S * 0.72, S * 0.80], fill=w, width=lw)
    elif kind == "image":
        d.rounded_rectangle([S * 0.22, S * 0.26, S * 0.78, S * 0.74], radius=int(S * 0.05), outline=w, width=lw)
        d.ellipse([S * 0.34, S * 0.38, S * 0.44, S * 0.48], fill=w)
        d.polygon([(S * 0.28, S * 0.68), (S * 0.46, S * 0.50), (S * 0.60, S * 0.64), (S * 0.68, S * 0.56), (S * 0.76, S * 0.68)], fill=w)
    elif kind == "arrow":
        d.line([S * 0.26, cy, S * 0.70, cy], fill=w, width=lw)
        d.polygon([(S * 0.60, S * 0.34), (S * 0.78, cy), (S * 0.60, S * 0.66)], fill=w)
    elif kind == "shield":
        d.polygon([(cx, S * 0.22), (S * 0.74, S * 0.34), (S * 0.70, S * 0.62), (cx, S * 0.80), (S * 0.30, S * 0.62), (S * 0.26, S * 0.34)], fill=w)
        d.line([S * 0.42, S * 0.52, S * 0.54, S * 0.62, S * 0.68, S * 0.42], fill=c1 + (255,), width=int(lw * 0.9))
    elif kind == "cloud":
        d.ellipse([S * 0.24, S * 0.40, S * 0.50, S * 0.66], fill=w)
        d.ellipse([S * 0.36, S * 0.30, S * 0.64, S * 0.64], fill=w)
        d.ellipse([S * 0.52, S * 0.42, S * 0.78, S * 0.68], fill=w)
        d.rectangle([S * 0.34, S * 0.52, S * 0.68, S * 0.68], fill=w)
    return img.resize((size, size), Image.LANCZOS)

icons = [
    ("app/zetimer", (14, 165, 233), (37, 99, 235), "play"),
    ("app/zeditor", (99, 102, 241), (124, 58, 237), "shield"),
    ("app/zecloud", (6, 182, 212), (8, 145, 178), "cloud"),
    ("app/zegallery", (236, 72, 153), (219, 39, 119), "image"),
    ("toolbar/home", (34, 197, 94), (22, 163, 74), "home"),
    ("toolbar/search", (249, 115, 22), (234, 88, 12), "search"),
    ("toolbar/settings", (100, 116, 139), (71, 85, 105), "gear"),
    ("toolbar/favorite", (250, 204, 21), (234, 179, 8), "star"),
    ("toolbar/bell", (239, 68, 68), (220, 38, 38), "bell"),
    ("toolbar/download", (16, 185, 129), (5, 150, 105), "download"),
    ("toolbar/arrow-right", (59, 130, 246), (37, 99, 235), "arrow"),
]

for rel, c1, c2, kind in icons:
    img = draw_glyph(256, c1, c2, kind)
    base = os.path.join(root, rel.replace("/", os.sep))
    os.makedirs(os.path.dirname(base), exist_ok=True)
    img.save(base + ".png")
    img.resize((64, 64), Image.LANCZOS).save(base + "_64.png")

# A jpg sample (opaque gradient with subtle pattern)
g = gradient(320, 240, (14, 116, 144), (217, 119, 6)).convert("RGB")
gd = ImageDraw.Draw(g)
for i in range(0, 320, 32):
    gd.line([i, 0, i + 120, 240], fill=(255, 255, 255), width=1)
g.save(os.path.join(root, "banner-gradient.jpg"), quality=90)

# BMP / GIF / TGA / TIFF samples
bmp = draw_glyph(64, (139, 92, 246), (91, 33, 182), "play").convert("RGB")
bmp.save(os.path.join(root, "toolbar", "legacy-bmp.bmp"))
gif = draw_glyph(96, (20, 184, 166), (13, 148, 136), "search")
gif.save(os.path.join(root, "toolbar", "legacy-gif.gif"))
tga = draw_glyph(128, (244, 63, 94), (190, 18, 60), "star")
tga.save(os.path.join(root, "app", "legacy-tga.tga"))
tiff = draw_glyph(128, (132, 204, 22), (77, 124, 15), "download")
tiff.save(os.path.join(root, "app", "legacy-tiff.tiff"))
print("sample icons created:", len(os.listdir(root)))