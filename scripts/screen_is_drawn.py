"""Exit 0 if a simulator screenshot shows real app content, 1 if it is a flat launch screen."""
import sys
from PIL import Image


def is_drawn(path):
    im = Image.open(path).convert("RGB")
    w, h = im.size
    # Look below the status bar: a launch screen is one flat colour.
    area = im.crop((0, int(h * 0.08), w, int(h * 0.9))).resize((60, 120))
    colors = area.getcolors(maxcolors=10000) or []
    return len(colors) > 40


if __name__ == "__main__":
    sys.exit(0 if is_drawn(sys.argv[1]) else 1)
