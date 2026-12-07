"""Genera un icono alternativo de Bitácora con mosaico y flor de lis.

No sobrescribe el icono actual. Crea:
  - assets/branding/app_icon_mosaico.png
  - Android: mipmap-*/ic_launcher_mosaico.png, *_round.png, *_foreground.png
  - mipmap-anydpi-v26/ic_launcher_mosaico.xml
"""

from __future__ import annotations

from pathlib import Path
import random

from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parents[1]
GLYPH = "\u269C"  # ⚜
BG = (27, 94, 32, 255)
GOLD = (233, 168, 55, 255)
MASTER = 1024
FONT_CANDIDATES = [
    Path(r"C:\Windows\Fonts\seguiemj.ttf"),
    Path(r"C:\Windows\Fonts\seguisym.ttf"),
    Path("/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf"),
]
PALETTE = [
    (233, 162, 59, 210),   # ámbar
    (155, 89, 182, 200),   # violeta
    (79, 134, 247, 200),   # azul
    (232, 93, 117, 200),   # coral
    (46, 158, 91, 200),    # verde
    (42, 157, 143, 200),   # teal
]


def load_font() -> Path:
    for path in FONT_CANDIDATES:
        if path.exists():
            return path
    raise SystemExit("No se encontró una fuente con el glifo ⚜.")


def render_glyph(canvas: int, ratio: float) -> Image.Image:
    font_path = load_font()
    probe = Image.new("RGBA", (canvas, canvas), (0, 0, 0, 0))
    draw = ImageDraw.Draw(probe)
    target = int(canvas * ratio)
    chosen = None
    px = 8
    max_px = canvas * 2
    while px < max_px:
        font = ImageFont.truetype(font_path, px)
        box = draw.textbbox((0, 0), GLYPH, font=font)
        w, h = box[2] - box[0], box[3] - box[1]
        if max(w, h) > target:
            break
        chosen = (px, font, box, w, h)
        px += 4
    if chosen is None:
        raise SystemExit("No se pudo dimensionar el glifo.")
    _, font, box, w, h = chosen
    x = (canvas - w) // 2 - box[0]
    y = (canvas - h) // 2 - box[1]
    layer = Image.new("RGBA", (canvas, canvas), (0, 0, 0, 0))
    d = ImageDraw.Draw(layer)
    d.text((x, y), GLYPH, font=font, fill=(0, 0, 0, 255))
    alpha = layer.getchannel("A")
    tinted = Image.new("RGBA", layer.size, GOLD)
    tinted.putalpha(alpha)
    return tinted


def compose_master() -> Image.Image:
    rnd = random.Random(7)
    img = Image.new("RGBA", (MASTER, MASTER), BG)
    draw = ImageDraw.Draw(img)

    # Fondo de mosaico.
    tiles = 8
    gap = 7
    size = MASTER / tiles
    for row in range(tiles):
        for col in range(tiles):
            color = PALETTE[(row * 3 + col * 2 + rnd.randint(0, 1)) % len(PALETTE)]
            x0 = int(col * size) + gap
            y0 = int(row * size) + gap
            x1 = int((col + 1) * size) - gap
            y1 = int((row + 1) * size) - gap
            draw.rounded_rectangle(
                (x0, y0, x1, y1),
                radius=int(size * 0.20),
                fill=color,
            )

    # Velo verde para que el mosaico no compita con la flor de lis.
    veil = Image.new("RGBA", (MASTER, MASTER), (27, 94, 32, 160))
    img = Image.alpha_composite(img, veil)

    # Círculo central.
    overlay = Image.new("RGBA", (MASTER, MASTER), (0, 0, 0, 0))
    d = ImageDraw.Draw(overlay)
    center = MASTER // 2
    radius = int(MASTER * 0.32)
    d.ellipse(
        (center - radius, center - radius, center + radius, center + radius),
        fill=(27, 94, 32, 245),
        outline=GOLD,
        width=12,
    )

    # Flor de lis dorada.
    glyph = render_glyph(MASTER, 0.46)
    bbox = glyph.getchannel("A").getbbox()
    if bbox:
        glyph = glyph.crop(bbox)
        gl = Image.new("RGBA", (MASTER, MASTER), (0, 0, 0, 0))
        gl.alpha_composite(
            glyph,
            ((MASTER - glyph.width) // 2, (MASTER - glyph.height) // 2),
        )
        glyph = gl
    overlay = Image.alpha_composite(overlay, glyph)
    return Image.alpha_composite(img, overlay)


def compose_foreground(canvas: int = 432) -> Image.Image:
    fg = Image.new("RGBA", (canvas, canvas), (0, 0, 0, 0))
    draw = ImageDraw.Draw(fg)
    center = canvas // 2
    radius = int(canvas * 0.30)
    draw.ellipse(
        (center - radius, center - radius, center + radius, center + radius),
        outline=GOLD,
        width=max(4, canvas // 54),
    )
    glyph = render_glyph(canvas, 0.46)
    bbox = glyph.getchannel("A").getbbox()
    if bbox:
        glyph = glyph.crop(bbox)
        gl = Image.new("RGBA", (canvas, canvas), (0, 0, 0, 0))
        gl.alpha_composite(
            glyph,
            ((canvas - glyph.width) // 2, (canvas - glyph.height) // 2),
        )
        glyph = gl
    return Image.alpha_composite(fg, glyph)


def save(img: Image.Image, path: Path, size: int, opaque: bool = False) -> None:
    out = img.resize((size, size), Image.LANCZOS)
    if opaque:
        flat = Image.new("RGB", out.size, BG[:3])
        flat.paste(out, mask=out.getchannel("A"))
        out = flat
    path.parent.mkdir(parents=True, exist_ok=True)
    out.save(path)
    print(f"  {path.relative_to(ROOT)} {out.width}x{out.height}")


def main() -> None:
    master = compose_master()
    save(master, ROOT / "assets/branding/app_icon_mosaico.png", MASTER)

    android_res = ROOT / "android/app/src/main/res"
    densities = {"mdpi": 48, "hdpi": 72, "xhdpi": 96, "xxhdpi": 144, "xxxhdpi": 192}
    for name, size in densities.items():
        save(master, android_res / f"mipmap-{name}/ic_launcher_mosaico.png", size, opaque=True)
        save(master, android_res / f"mipmap-{name}/ic_launcher_mosaico_round.png", size, opaque=True)

    foreground = compose_foreground()
    for name, size in densities.items():
        target = round(size * 108 / 48)
        save(foreground, android_res / f"mipmap-{name}/ic_launcher_mosaico_foreground.png", target)

    anydpi = android_res / "mipmap-anydpi-v26"
    anydpi.mkdir(parents=True, exist_ok=True)
    adaptive = (
        '<?xml version="1.0" encoding="utf-8"?>\n'
        '<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">\n'
        '    <background android:drawable="@color/ic_launcher_mosaico_background" />\n'
        '    <foreground android:drawable="@mipmap/ic_launcher_mosaico_foreground" />\n'
        "</adaptive-icon>\n"
    )
    for filename in ("ic_launcher_mosaico.xml", "ic_launcher_mosaico_round.xml"):
        (anydpi / filename).write_text(adaptive, encoding="utf-8")
        print(f"  {(anydpi / filename).relative_to(ROOT)}")

    values = android_res / "values/ic_launcher_mosaico_background.xml"
    values.write_text(
        '<?xml version="1.0" encoding="utf-8"?>\n'
        "<resources>\n"
        '    <color name="ic_launcher_mosaico_background">#1B5E20</color>\n'
        "</resources>\n",
        encoding="utf-8",
    )
    print(f"  {values.relative_to(ROOT)}")


if __name__ == "__main__":
    main()
