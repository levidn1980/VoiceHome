"""Turn raw simulator screenshots into App Store marketing screenshots.

Usage: python3 scripts/frame_screenshots.py <raw folder> <output folder>
Writes medium-N-*.png (1206x2622) and large-N-*.png (1320x2868) for 7 slides.
"""
import os
import sys
from PIL import Image, ImageDraw, ImageFont, ImageFilter

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from screen_is_drawn import is_drawn  # noqa: E402

HERE = os.path.dirname(os.path.abspath(__file__))
FONT_HEAD = os.path.join(HERE, "fonts", "InterDisplay-ExtraBold.otf")
FONT_SUB = os.path.join(HERE, "fonts", "Inter-Medium.otf")
W, H = 1320, 2868

# (raw file, output name, headline, subline). The first three show what makes the app different.
SLIDES = [
    ("5-running.png", "1-routines-run", "Whole\nroutines,\none tap", "Every step spoken in order. Smart\nwait lets your speaker answer first."),
    ("6-editor.png", "2-build-routine", "Build\nroutines\nyour way", "Add steps, set the pause, or send\nit as one natural sentence."),
    ("8-family.png", "3-family-mode", "Big buttons\nfor the whole\nfamily", "Labels in your own language.\nOptional PIN lock."),
    ("9-setup.png", "4-setup-guides", "New device?\nSet it up\neasily", "Pick your device. One picture\nand one short line per step."),
    ("1-remote.png", "5-quick-commands", "Quick\ncommands,\nno shouting", "Lights, music and timers,\nready at your fingertips."),
    ("3-rooms.png", "6-rooms", "Commands\nthat know\nyour rooms", "Built from your own room\nand device names."),
    ("7-voicelab.png", "7-voice-lab", "Tune the voice\nyour speaker\nhears best", "Voice, speed, pitch and the\npause after the wake word."),
]


def rounded_mask(size, r, ss=4):
    w, h = size
    m = Image.new("L", (w * ss, h * ss), 0)
    ImageDraw.Draw(m).rounded_rectangle([0, 0, w * ss - 1, h * ss - 1], r * ss, fill=255)
    return m.resize(size, Image.LANCZOS)


# One colour per slide, in rainbow order like the app icon (red roof → violet).
# (top colour, bottom colour) of each background gradient; all dark enough for white text.
PALETTE = [  # the app icon's rainbow, deepened so white headlines stay readable
    ((240, 48, 40), (160, 14, 40)),    # 1 red (roof top, chimney)
    ((255, 132, 0), (196, 64, 0)),     # 2 orange (roof)
    ((232, 168, 0), (176, 98, 0)),     # 3 gold (roof left)
    ((24, 184, 64), (6, 112, 60)),     # 4 green (wall left)
    ((0, 128, 255), (0, 66, 190)),     # 5 blue (wall right)
    ((128, 77, 250), (66, 34, 170)),   # 6 violet (roof right)
    ((237, 37, 143), (150, 14, 96)),   # 7 pink (roof right)
]
GLOW = (255, 214, 70)  # warm yellow, like the icon's left roof


def background(index):
    top, bot = PALETTE[index % len(PALETTE)]
    g = Image.new("RGB", (1, H))
    for y in range(H):
        t = y / (H - 1)
        g.putpixel((0, y), tuple(int(top[i] + (bot[i] - top[i]) * t) for i in range(3)))
    bg = g.resize((W, H))
    glow = Image.new("L", (W // 4, H // 4), 0)
    ImageDraw.Draw(glow).ellipse([W // 4 * 0.15, H // 4 * 0.38, W // 4 * 0.85, H // 4 * 0.70], fill=80)
    glow = glow.filter(ImageFilter.GaussianBlur(40)).resize((W, H), Image.BILINEAR)
    bg.paste(Image.new("RGB", (W, H), GLOW), (0, 0), glow)
    return bg


def center_text(d, text, font, y, fill, spacing):
    box = d.multiline_textbbox((0, 0), text, font=font, spacing=spacing, align="center")
    d.multiline_text(((W - (box[2] - box[0])) / 2 - box[0], y), text, font=font, fill=fill, spacing=spacing, align="center")
    return y + box[3]


def fit_font(d, text, path, size, max_w):
    while size > 40:
        f = ImageFont.truetype(path, size)
        box = d.multiline_textbbox((0, 0), text, font=f, spacing=10, align="center")
        if box[2] - box[0] <= max_w:
            return f
        size -= 4
    return ImageFont.truetype(path, size)


def head_size(d):
    """One size for every slide: the largest at which the longest headline still fits."""
    return min(fit_font(d, h.upper(), FONT_HEAD, 240, W - 90).size for _, _, h, _ in SLIDES)


def slide(src, head, sub, index):
    # Subheadlines are no longer drawn: big headline + phone only.
    img = background(index)
    d = ImageDraw.Draw(img)
    font = ImageFont.truetype(FONT_HEAD, head_size(d))
    y = center_text(d, head.upper(), font, 220, (255, 255, 255), 10)   # headlines in capitals

    shot = Image.open(src).convert("RGB")
    sw = 900
    sh = round(shot.height * sw / shot.width)
    shot = shot.resize((sw, sh), Image.LANCZOS)
    bez = 28
    pw, ph = sw + 2 * bez, sh + 2 * bez
    px, py = (W - pw) // 2, 940   # same height on every slide, lower so the headline has room

    sm = Image.new("L", (W // 4, H // 4), 0)
    ImageDraw.Draw(sm).rounded_rectangle([px // 4, (py + 40) // 4, (px + pw) // 4, (py + ph + 40) // 4], 38, fill=150)
    sm = sm.filter(ImageFilter.GaussianBlur(14)).resize((W, H), Image.BILINEAR)
    img.paste(Image.new("RGB", (W, H), (2, 20, 22)), (0, 0), sm)

    img.paste(Image.new("RGB", (pw, ph), (17, 17, 17)), (px, py), rounded_mask((pw, ph), 150))
    img.paste(shot, (px + bez, py + bez), rounded_mask((sw, sh), 124))
    iw, ih = 250, 72
    img.paste(Image.new("RGB", (iw, ih), (0, 0, 0)), (px + (pw - iw) // 2, py + bez + 26), rounded_mask((iw, ih), ih // 2))
    return img


def main(raw, out):
    os.makedirs(out, exist_ok=True)
    for f in os.listdir(out):
        if f.endswith(".png"):
            os.remove(os.path.join(out, f))
    for index, (src, name, head, sub) in enumerate(SLIDES):
        path = os.path.join(raw, src)
        if not os.path.exists(path):
            sys.exit(f"Missing raw screenshot: {path}")
        if not is_drawn(path):
            sys.exit(f"Raw screenshot looks empty (app had not finished opening): {path}. Nothing was uploaded.")
        im = slide(path, head, sub, index)
        im.save(os.path.join(out, f"large-{name}.png"))
        im.resize((1206, 2622), Image.LANCZOS).save(os.path.join(out, f"medium-{name}.png"))
        print("made", name)


if __name__ == "__main__":
    main(sys.argv[1], sys.argv[2])
