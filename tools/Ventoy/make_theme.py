"""Generate the LuckyBoot Ventoy theme (neon style): one background + one GRUB theme file per resolution.

    python tools/Ventoy/make_theme.py            writes tools/Ventoy/AutoInstaller/theme/LuckyBoot
    python tools/Ventoy/make_theme.py --preview  also writes tools/Ventoy/preview.png (1920x1080)

Change BRAND / TAGLINE / the colours below and run it again; then update the theme list in ventoy.json
(this script prints it). The layout table is the one of the original theme: the percentages are kept so the
boot menu text lines up with the panel drawn here.
"""
import argparse
import os
import sys

from PIL import Image, ImageChops, ImageDraw, ImageFilter, ImageFont

BRAND = ("LUCKY", "BOOT")                 # wordmark shown in the right column, two lines
TAGLINE = ("Windows 10  |  11", "automatic installer")
THEME_NAME = "LuckyBoot"

BG_TOP, BG_BOTTOM = (8, 9, 28), (2, 3, 10)
CYAN, MAGENTA, VIOLET = (0, 229, 255), (255, 43, 214), (122, 76, 255)
PANEL_FILL = (7, 9, 24, 222)
ITEM_COLOR, ITEM_SELECTED, TIMEOUT_COLOR = "#8E97CF", "#FFFFFF", "#7DF9FF"
VENTOY_LABEL_COLOR = "#5C6492"            # ventoy_color in ventoy.json (version text bottom right)

FONTS = os.path.join(os.environ.get("WINDIR", "C:\\Windows"), "Fonts")

LAYOUT = {
    '1024x768': dict(term_font='Cascadia Code Regular 12', term=('9%', '16%', '50%', '64%'), menu=('8%', '18%', '65%', '64%'), item_font='Cascadia Code Regular 20', icon=56, icon_space=16, item_h=64, pad=8, spacing=12, label=('11%', '24%', '43%'), label_font='Cascadia Code Regular 12'),
    '1152x864': dict(term_font='Cascadia Code Regular 12', term=('9%', '16%', '50%', '64%'), menu=('8%', '18%', '65%', '64%'), item_font='Cascadia Code Regular 20', icon=56, icon_space=16, item_h=64, pad=8, spacing=12, label=('11%', '24%', '43%'), label_font='Cascadia Code Regular 12'),
    '1280x720': dict(term_font='Cascadia Code Regular 12', term=('18%', '16%', '50%', '64%'), menu=('18%', '18%', '50%', '64%'), item_font='Cascadia Code Regular 20', icon=56, icon_space=16, item_h=64, pad=8, spacing=12, label=('11%', '30%', '36%'), label_font='Cascadia Code Regular 12'),
    '1366x768': dict(term_font='Cascadia Code Regular 12', term=('18%', '16%', '50%', '64%'), menu=('18%', '18%', '50%', '64%'), item_font='Cascadia Code Regular 20', icon=56, icon_space=16, item_h=64, pad=8, spacing=12, label=('11%', '30%', '36%'), label_font='Cascadia Code Regular 12'),
    '1600x1200': dict(term_font='Cascadia Code Regular 20', term=('9%', '16%', '50%', '64%'), menu=('8%', '18%', '65%', '64%'), item_font='Cascadia Code Regular 28', icon=76, icon_space=24, item_h=76, pad=10, spacing=16, label=('11%', '24%', '43%'), label_font='Cascadia Code Regular 20'),
    '1600x900': dict(term_font='Cascadia Code Regular 16', term=('18%', '16%', '50%', '64%'), menu=('18%', '18%', '50%', '64%'), item_font='Cascadia Code Regular 24', icon=76, icon_space=24, item_h=76, pad=10, spacing=16, label=('11%', '30%', '36%'), label_font='Cascadia Code Regular 16'),
    '1920x1080': dict(term_font='Cascadia Code Regular 20', term=('18%', '16%', '50%', '64%'), menu=('18%', '18%', '50%', '64%'), item_font='Cascadia Code Regular 28', icon=76, icon_space=24, item_h=76, pad=10, spacing=16, label=('11%', '30%', '36%'), label_font='Cascadia Code Regular 20'),
    '1920x1200': dict(term_font='Cascadia Code Regular 20', term=('15%', '16%', '55%', '64%'), menu=('16%', '18%', '52%', '64%'), item_font='Cascadia Code Regular 28', icon=84, icon_space=24, item_h=84, pad=10, spacing=16, label=('11%', '28%', '32%'), label_font='Cascadia Code Regular 20'),
    '2560x1080': dict(term_font='Cascadia Code Regular 20', term=('15%', '16%', '55%', '64%'), menu=('18%', '18%', '50%', '64%'), item_font='Cascadia Code Regular 28', icon=76, icon_space=24, item_h=76, pad=10, spacing=16, label=('11%', '30%', '36%'), label_font='Cascadia Code Regular 20'),
    '2560x1440': dict(term_font='Cascadia Code Regular 20', term=('15%', '16%', '55%', '64%'), menu=('18%', '18%', '50%', '64%'), item_font='Cascadia Code Regular 28', icon=76, icon_space=24, item_h=76, pad=10, spacing=16, label=('11%', '30%', '36%'), label_font='Cascadia Code Regular 20'),
    '2560x1600': dict(term_font='Cascadia Code Regular 20', term=('15%', '16%', '55%', '64%'), menu=('16%', '18%', '52%', '64%'), item_font='Cascadia Code Regular 28', icon=84, icon_space=24, item_h=84, pad=10, spacing=16, label=('11%', '28%', '32%'), label_font='Cascadia Code Regular 20'),
    '3440x1440': dict(term_font='Cascadia Code Regular 20', term=('15%', '16%', '55%', '64%'), menu=('18%', '18%', '50%', '64%'), item_font='Cascadia Code Regular 28', icon=76, icon_space=24, item_h=76, pad=10, spacing=16, label=('11%', '30%', '36%'), label_font='Cascadia Code Regular 20'),
    '3840x2160': dict(term_font='Cascadia Code Regular 20', term=('15%', '16%', '55%', '64%'), menu=('18%', '18%', '50%', '64%'), item_font='Cascadia Code Regular 28', icon=76, icon_space=24, item_h=76, pad=10, spacing=16, label=('11%', '30%', '36%'), label_font='Cascadia Code Regular 20'),
    '3840x2400': dict(term_font='Cascadia Code Regular 20', term=('15%', '16%', '55%', '64%'), menu=('16%', '18%', '52%', '64%'), item_font='Cascadia Code Regular 28', icon=84, icon_space=24, item_h=84, pad=10, spacing=16, label=('11%', '28%', '32%'), label_font='Cascadia Code Regular 20'),
}

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "AutoInstaller", "theme", THEME_NAME)


def pct(value, total):
    return float(value.strip().rstrip("%")) / 100.0 * total


def font(name, size, variation=None):
    f = ImageFont.truetype(os.path.join(FONTS, name), max(8, int(size)))
    if variation:
        try:
            f.set_variation_by_name(variation)
        except Exception:
            pass
    return f


def gradient_h(size, stops):
    """Horizontal gradient (RGB) through the colour stops, evenly spaced."""
    w, h = size
    strip = Image.new("RGB", (w, 1))
    px = strip.load()
    n = len(stops) - 1
    for x in range(w):
        t = x / max(1, w - 1) * n
        i = min(int(t), n - 1)
        f = t - i
        a, b = stops[i], stops[i + 1]
        px[x, 0] = tuple(int(a[k] + (b[k] - a[k]) * f) for k in range(3))
    return strip.resize((w, h))


def glow(mask, radius, color_img, strength=1.0):
    """Blurred copy of a mask tinted with color_img (RGB), to be added onto the background."""
    blurred = mask.filter(ImageFilter.GaussianBlur(radius))
    if strength != 1.0:
        blurred = blurred.point(lambda v: min(255, int(v * strength)))
    return ImageChops.multiply(color_img.convert("RGB"), Image.merge("RGB", (blurred, blurred, blurred)))


def add(base, layer):
    return ImageChops.add(base, layer)


def make_background(w, h, lay):
    s = h / 1080.0

    # 1. dark vertical gradient
    col = Image.new("RGB", (1, h))
    for y in range(h):
        t = y / (h - 1)
        col.putpixel((0, y), tuple(int(BG_TOP[k] + (BG_BOTTOM[k] - BG_TOP[k]) * t) for k in range(3)))
    img = col.resize((w, h))

    # 2. soft neon clouds
    for (cx, cy, r, color, a) in ((0.12, 0.10, 0.45, VIOLET, 0.55), (0.88, 0.95, 0.50, CYAN, 0.40),
                                  (0.92, 0.18, 0.35, MAGENTA, 0.35), (0.10, 0.92, 0.35, MAGENTA, 0.22)):
        m = Image.new("L", (w, h), 0)
        rr = r * h
        ImageDraw.Draw(m).ellipse((cx * w - rr, cy * h - rr, cx * w + rr, cy * h + rr), fill=int(255 * a))
        img = add(img, glow(m, rr * 0.55, Image.new("RGB", (w, h), color), 0.55))

    # 3. fine grid
    grid = Image.new("L", (w, h), 0)
    d = ImageDraw.Draw(grid)
    step = max(24, int(54 * s))
    for x in range(0, w, step):
        d.line((x, 0, x, h), fill=14)
    for y in range(0, h, step):
        d.line((0, y, w, y), fill=14)
    img = add(img, Image.merge("RGB", (grid.point(lambda v: v // 2), grid.point(lambda v: v // 2), grid)))

    # 4. panel around the boot menu, neon outline
    ml, mt, mw, mh = pct(lay["menu"][0], w), pct(lay["menu"][1], h), pct(lay["menu"][2], w), pct(lay["menu"][3], h)
    px0, py0 = ml - 0.028 * w, mt - 0.115 * h
    px1, py1 = ml + mw + 0.028 * w, mt + mh + 0.035 * h
    radius = int(34 * s)
    panel = (int(px0), int(py0), int(px1), int(py1))
    ring = Image.new("L", (w, h), 0)
    ImageDraw.Draw(ring).rounded_rectangle(panel, radius, outline=255, width=max(2, int(3 * s)))
    ring_color = gradient_h((w, h), [CYAN, VIOLET, MAGENTA])
    img = add(img, glow(ring, 16 * s, ring_color, 1.6))
    img = add(img, glow(ring, 5 * s, ring_color, 1.2))
    fill = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    ImageDraw.Draw(fill).rounded_rectangle(panel, radius, fill=PANEL_FILL)
    img = Image.alpha_composite(img.convert("RGBA"), fill).convert("RGB")
    img = Image.composite(ring_color, img, ring)

    # header: "SELECT" tag and a separator line
    d = ImageDraw.Draw(img)
    d.text((int(ml), int(pct(lay["label"][0], h))), "SELECT", font=font("consolab.ttf", 22 * s), fill=CYAN)
    line_y = int(mt - 0.03 * h)
    sep = Image.new("L", (w, h), 0)
    ImageDraw.Draw(sep).line((int(ml), line_y, int(ml + mw), line_y), fill=255, width=max(1, int(2 * s)))
    img = add(img, glow(sep, 6 * s, ring_color, 1.3))
    img = Image.composite(ring_color, img, sep.point(lambda v: 255 if v > 200 else 0))

    # 5. right column: wordmark + tagline
    col_l = px1 + 0.03 * w
    col_r = w * 0.97
    d = ImageDraw.Draw(img)
    size = 10
    while True:
        f = font("bahnschrift.ttf", size + 2, "Bold")
        if d.textlength(BRAND[0], font=f) > col_r - col_l or size > 400 * s:
            break
        size += 2
    word_font = font("bahnschrift.ttf", size, "Bold")
    y = mt
    for word, color in zip(BRAND, (CYAN, MAGENTA)):
        m = Image.new("L", (w, h), 0)
        ImageDraw.Draw(m).text((int(col_l), int(y)), word, font=word_font, fill=255)
        img = add(img, glow(m, 14 * s, Image.new("RGB", (w, h), color), 1.7))
        img = Image.composite(Image.new("RGB", (w, h), tuple(min(255, c + 90) for c in color)), img, m)
        y += size * 1.05
    d = ImageDraw.Draw(img)
    y += 0.02 * h
    d.line((int(col_l), int(y), int(col_r), int(y)), fill=VIOLET, width=max(2, int(3 * s)))
    y += 0.025 * h
    tf = font("segoeui.ttf", max(14, size * 0.17))
    for t in TAGLINE:
        d.text((int(col_l), int(y)), t, font=tf, fill=(150, 160, 210))
        y += tf.size * 1.5
    return img


def make_select():
    """Highlight bar as a nine-slice: west cap, centre, east cap (507x64 cut into 52 + 403 + 52 pixels)."""
    W, H, R = 507, 64, 30
    img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    fill = gradient_h((W, H), [CYAN, VIOLET, MAGENTA]).convert("RGBA")
    mask = Image.new("L", (W, H), 0)
    ImageDraw.Draw(mask).rounded_rectangle((4, 4, W - 5, H - 5), R, fill=70)
    img.paste(fill, (0, 0), mask)
    ring = Image.new("L", (W, H), 0)
    ImageDraw.Draw(ring).rounded_rectangle((4, 4, W - 5, H - 5), R, outline=255, width=3)
    halo = ring.filter(ImageFilter.GaussianBlur(3)).point(lambda v: min(255, v * 2))
    img.paste(fill, (0, 0), halo)
    img.paste(fill, (0, 0), ring)
    return img.crop((0, 0, 52, H)), img.crop((52, 0, 455, H)), img.crop((455, 0, W, H))


def theme_text(res, lay):
    return f"""# {THEME_NAME} - neon theme generated by tools/Ventoy/make_theme.py ({res})

# Global Property
title-text: ""
desktop-image: "neon_{res}.jpg"
desktop-color: "#03040C"
terminal-font: "{lay['term_font']}"
terminal-box: "terminal_*.png"
terminal-left: "{lay['term'][0]}"
terminal-top: "{lay['term'][1]}"
terminal-width: "{lay['term'][2]}"
terminal-height: "{lay['term'][3]}"
terminal-border: "0"

# Show the boot menu
+ boot_menu {{
  left = {lay['menu'][0]}
  top = {lay['menu'][1]}
  width = {lay['menu'][2]}
  height = {lay['menu'][3]}
  item_font = "{lay['item_font']}"
  item_color = "{ITEM_COLOR}"
  selected_item_color = "{ITEM_SELECTED}"
  icon_width = {lay['icon']}
  icon_height = {lay['icon']}
  item_icon_space = {lay['icon_space']}
  item_height = {lay['item_h']}
  item_padding = {lay['pad']}
  item_spacing = {lay['spacing']}
  selected_item_pixmap_style = "select_*.png"
}}

# Show a countdown message using the label component
+ label {{
  top = {lay['label'][0]}
  left = {lay['label'][1]}
  width = {lay['label'][2]}
  align = "left"
  id = "__timeout__"
  text = "Booting in %d seconds"
  color = "{TIMEOUT_COLOR}"
  font = "{lay['label_font']}"
}}
"""


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--preview", action="store_true")
    ap.add_argument("--only", help="build a single resolution, e.g. 1920x1080")
    args = ap.parse_args()

    os.makedirs(OUT, exist_ok=True)
    for name, img in zip(("select_w.png", "select_c.png", "select_e.png"), make_select()):
        img.save(os.path.join(OUT, name))
    files = []
    for res, lay in LAYOUT.items():
        if args.only and res != args.only:
            continue
        w, h = (int(v) for v in res.split("x"))
        bg = make_background(w, h, lay)
        bg.save(os.path.join(OUT, "neon_%s.jpg" % res), quality=88, optimize=True)
        if args.preview and res == "1920x1080":
            bg.save(os.path.join(HERE, "preview.png"))
        with open(os.path.join(OUT, "neon_%s.txt" % res), "w", encoding="utf-8", newline="\n") as fh:
            fh.write(theme_text(res, lay))
        files.append("/ventoy/theme/%s/neon_%s.txt" % (THEME_NAME, res))
        print("wrote", res, flush=True)
    print("\nventoy.json theme.file entries:")
    for f in files:
        print('    "%s",' % f)
    print("ventoy_color:", VENTOY_LABEL_COLOR)


if __name__ == "__main__":
    sys.exit(main())
