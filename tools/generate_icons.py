"""Generates the placeholder app icon and launch logo for MyLife.

Usage (needs Pillow):  python tools/generate_icons.py
Writes into MyLife/Resources/Assets.xcassets. Replace the PNGs with final art any time.
"""
from pathlib import Path
from PIL import Image, ImageDraw, ImageFilter

ROOT = Path(__file__).resolve().parent.parent
ASSETS = ROOT / "MyLife" / "Resources" / "Assets.xcassets"

CREAM = (255, 246, 236)
PEACH_TOP = (255, 217, 184)
PEACH_BOTTOM = (255, 166, 140)
CORAL = (255, 138, 122)
CORAL_DEEP = (226, 103, 90)
MINT = (158, 217, 195)
MINT_DEEP = (79, 174, 142)
BUTTER = (255, 224, 138)
GOLD = (255, 201, 74)
COCOA = (91, 70, 54)
WHITE = (255, 255, 255)

S = 4  # supersampling factor


def vertical_gradient(size, top, bottom):
    w, h = size
    img = Image.new("RGB", size, top)
    px = img.load()
    for y in range(h):
        t = y / (h - 1)
        c = tuple(int(top[i] + (bottom[i] - top[i]) * t) for i in range(3))
        for x in range(w):
            px[x, y] = c
    return img


def draw_house(layer, cx, base_y, scale):
    """Draws a cute house centered at cx, sitting on base_y. Units are 1024-icon units * scale."""
    d = ImageDraw.Draw(layer)

    def u(v):
        return int(v * scale)

    body_w, body_h = u(520), u(380)
    left = cx - body_w // 2
    top = base_y - body_h
    # chimney
    d.rounded_rectangle([cx + u(110), top - u(250), cx + u(190), top - u(40)], radius=u(14), fill=CORAL_DEEP)
    # soft shadow under house
    # body
    d.rounded_rectangle([left, top, left + body_w, base_y], radius=u(46), fill=CREAM)
    # roof (rounded triangle via thick outline)
    roof_pts = [(left - u(70), top + u(40)), (cx, top - u(250)), (left + body_w + u(70), top + u(40))]
    d.polygon(roof_pts, fill=CORAL)
    d.line(roof_pts + [roof_pts[0]], fill=CORAL, width=u(60), joint="curve")
    for p in roof_pts:
        r = u(30)
        d.ellipse([p[0] - r, p[1] - r, p[0] + r, p[1] + r], fill=CORAL)
    # roof shading band
    d.rounded_rectangle([left - u(60), top + u(18), left + body_w + u(60), top + u(62)], radius=u(22), fill=CORAL_DEEP)
    # heart on roof
    hx, hy, hr = cx, top - u(95), u(38)
    d.ellipse([hx - hr * 2 + u(6), hy - hr, hx + u(6), hy + hr], fill=WHITE)
    d.ellipse([hx - u(6), hy - hr, hx + hr * 2 - u(6), hy + hr], fill=WHITE)
    d.polygon([(hx - hr * 2 + u(10), hy + u(8)), (hx + hr * 2 - u(10), hy + u(8)), (hx, hy + u(92))], fill=WHITE)
    # door
    door_w, door_h = u(130), u(200)
    dl = cx - door_w // 2 - u(90)
    d.rounded_rectangle([dl, base_y - door_h, dl + door_w, base_y - u(14)], radius=u(56), fill=MINT_DEEP)
    d.ellipse([dl + door_w - u(40), base_y - door_h // 2, dl + door_w - u(18), base_y - door_h // 2 + u(22)], fill=BUTTER)
    # window with warm light
    wl, wt, ws = cx + u(40), top + u(110), u(150)
    d.rounded_rectangle([wl - u(14), wt - u(14), wl + ws + u(14), wt + ws + u(14)], radius=u(36), fill=WHITE)
    d.rounded_rectangle([wl, wt, wl + ws, wt + ws], radius=u(26), fill=BUTTER)
    d.rectangle([wl + ws // 2 - u(7), wt, wl + ws // 2 + u(7), wt + ws], fill=WHITE)
    d.rectangle([wl, wt + ws // 2 - u(7), wl + ws, wt + ws // 2 + u(7)], fill=WHITE)


def make_icon():
    size = 1024 * S
    img = vertical_gradient((size, size), PEACH_TOP, PEACH_BOTTOM).convert("RGBA")
    # Transparent pixels share the glow's color so blurring doesn't pull in black.
    glow = Image.new("RGBA", (size, size), (255, 246, 220, 0))
    ImageDraw.Draw(glow).ellipse([size * 0.15, size * 0.08, size * 0.85, size * 0.78], fill=(255, 246, 220, 150))
    glow = glow.filter(ImageFilter.GaussianBlur(size * 0.06))
    img = Image.alpha_composite(img, glow)

    # hill
    hill = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    hd = ImageDraw.Draw(hill)
    hd.ellipse([-size * 0.35, size * 0.74, size * 1.35, size * 1.6], fill=(126, 200, 172))
    hd.ellipse([-size * 0.2, size * 0.8, size * 1.2, size * 1.7], fill=MINT)
    img = Image.alpha_composite(img, hill)

    # house shadow
    shadow = Image.new("RGBA", (size, size), (91, 70, 54, 0))
    ImageDraw.Draw(shadow).ellipse([size * 0.2, size * 0.76, size * 0.8, size * 0.84], fill=(91, 70, 54, 70))
    shadow = shadow.filter(ImageFilter.GaussianBlur(size * 0.015))
    img = Image.alpha_composite(img, shadow)

    house = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    draw_house(house, size // 2, int(size * 0.79), S)
    img = Image.alpha_composite(img, house)

    final = img.convert("RGB").resize((1024, 1024), Image.LANCZOS)
    out = ASSETS / "AppIcon.appiconset" / "AppIcon.png"
    final.save(out)
    print("wrote", out)


def make_launch_logo():
    for scale_name, px in (("@2x", 400), ("@3x", 600)):
        size = 1024 * S
        layer = Image.new("RGBA", (size, size), (0, 0, 0, 0))
        draw_house(layer, size // 2, int(size * 0.86), S)
        logo = layer.resize((px, px), Image.LANCZOS)
        out = ASSETS / "LaunchLogo.imageset" / f"LaunchLogo{scale_name}.png"
        logo.save(out)
        print("wrote", out)


if __name__ == "__main__":
    make_icon()
    make_launch_logo()
