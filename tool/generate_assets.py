"""Render documentation diagrams from exported parser output. Requires Pillow."""
import json
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "docs/assets"
DATA = json.loads((OUT / "sample.json").read_text())
BG, CARD, TEXT, MUTED, ACCENT = "#101b2c", "#1b2b42", "#f1f5fa", "#b9c9dd", "#62e3bf"


def font(size):
    for path in ["/System/Library/Fonts/Supplemental/Arial.ttf",
                 "/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf"]:
        if Path(path).exists():
            return ImageFont.truetype(path, size)
    return ImageFont.load_default(size=size)


def base(title, subtitle):
    image = Image.new("RGB", (1200, 800), BG)
    draw = ImageDraw.Draw(image)
    draw.text((48, 35), "meta_play_install_referrer", font=font(22), fill=ACCENT)
    draw.text((48, 82), title, font=font(38), fill=TEXT)
    draw.text((48, 140), subtitle, font=font(22), fill=MUTED)
    draw.text((48, 756), "Illustrative sample data  /  Developed by Baburam Nabik", font=font(19), fill=MUTED)
    return image, draw


def card(draw, box, title, lines):
    draw.rounded_rectangle(box, radius=18, fill=CARD)
    x, y = box[0] + 24, box[1] + 20
    draw.text((x, y), title, font=font(26), fill=ACCENT)
    for n, line in enumerate(lines):
        draw.text((x, y + 48 + n * 32), line, font=font(21), fill=TEXT)


image, draw = base("Android install attribution, ready to use", "Google Play Install Referrer via play_install_referrer")
card(draw, (48, 205, 1152, 330), "1  Retrieve", ["Sample: utm_source=google & gclid=demo-click", "Retrieve once, reuse cached data; refresh explicitly when needed."])
card(draw, (48, 350, 1152, 495), "2  Transform", ["Exact raw string  /  Raw data  /  Full camelCase map  /  Filtered map", "Optional Meta decryption  +  JSON output"])
card(draw, (48, 515, 1152, 710), "3  Connect to your reporting", ["Application backend  ->  Company admin panel  ->  Campaign analysis", "Backend and dashboard are built by you.", "Join your own conversion, retention, revenue and spend data."])
image.save(OUT / "overview.png")

frames = []
views = [
    ("1 / 3   Original referrer", "rawData", DATA["rawData"]),
    ("2 / 3   Complete camelCase output", "fullMap", DATA["fullMap"]),
    ("3 / 3   Custom attribution filtering", "filteredMap", DATA["filteredMap"]),
]
for title, label, values in views:
    image, draw = base(title, "Google Ads sample parameters / no Meta decryption key")
    lines = json.dumps(values, indent=2).splitlines()
    card(draw, (48, 205, 1152, 690), label, lines)
    frames.append(image)
frames[-1].save(OUT / "demo.png")
frames[0].save(OUT / "demo.gif", save_all=True, append_images=frames[1:],
               duration=[2500, 3500, 3000], loop=0, optimize=True)
assert (OUT / "demo.gif").stat().st_size < 2 * 1024 * 1024
