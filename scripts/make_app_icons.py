"""Genera el icono de la app (flor de lis) para Android, iOS, web y Windows.

Uso:
    python scripts/make_app_icons.py

Requiere Pillow y una fuente con el glifo U+269C (⚜). En Windows usa
Segoe UI Emoji. El máster queda en assets/branding/app_icon.png.
"""

from __future__ import annotations

from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parents[1]

GLYPH = "\u269C"  # ⚜
BG = (27, 94, 32, 255)  # AppColors.verde #1B5E20
GOLD = (233, 168, 55, 255)
FONT_CANDIDATES = [
    Path(r"C:\Windows\Fonts\seguiemj.ttf"),  # Segoe UI Emoji (color)
    Path(r"C:\Windows\Fonts\seguisym.ttf"),  # Segoe UI Symbol (monocromo)
    Path("/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf"),
]

MASTER = 1024


def load_font() -> Path:
    for path in FONT_CANDIDATES:
        if path.exists():
            return path
    raise SystemExit(
        "No se encontró una fuente con el glifo ⚜. Probá con Segoe UI Emoji."
    )


def render_glyph(canvas: int, ratio: float, color: bool) -> Image.Image:
    """Devuelve un lienzo transparente con el glifo centrado."""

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
    if color:
        d.text((x, y), GLYPH, font=font, embedded_color=True)
        return layer

    # Silueta monocroma: se tiñe el alfa del glifo.
    d.text((x, y), GLYPH, font=font, fill=(0, 0, 0, 255))
    alpha = layer.getchannel("A")
    tinted = Image.new("RGBA", layer.size, GOLD)
    tinted.putalpha(alpha)
    return tinted


def compose(canvas: int, ratio: float, background: tuple | None = BG) -> Image.Image:
    glyph = render_glyph(canvas, ratio, color=True)
    # Centrado exacto sobre el alfa real del glifo.
    bbox = glyph.getchannel("A").getbbox()
    if bbox:
        crop = glyph.crop(bbox)
        layer = Image.new("RGBA", (canvas, canvas), (0, 0, 0, 0))
        layer.alpha_composite(
            crop, ((canvas - crop.width) // 2, (canvas - crop.height) // 2)
        )
        glyph = layer

    img = Image.new("RGBA", (canvas, canvas), background or (0, 0, 0, 0))
    return Image.alpha_composite(img, glyph)


def save(img: Image.Image, path: Path, size: int | None = None, opaque: bool = False):
    out = img.resize((size, size), Image.LANCZOS) if size else img
    if opaque:
        flat = Image.new("RGB", out.size, BG[:3])
        flat.paste(out, mask=out.getchannel("A"))
        out = flat
    path.parent.mkdir(parents=True, exist_ok=True)
    out.save(path)
    print(f"  {path.relative_to(ROOT)}  {out.width}x{out.height}")


def main() -> None:
    print("Máster")
    master = compose(MASTER, 0.62)
    save(master, ROOT / "assets/branding/app_icon.png")

    print("Android (legacy)")
    android_res = ROOT / "android/app/src/main/res"
    densities = {"mdpi": 48, "hdpi": 72, "xhdpi": 96, "xxhdpi": 144, "xxxhdpi": 192}
    for name, size in densities.items():
        save(master, android_res / f"mipmap-{name}/ic_launcher.png", size, opaque=True)
        save(master, android_res / f"mipmap-{name}/ic_launcher_round.png", size, opaque=True)

    print("Android (adaptive)")
    # 108dp de lienzo con zona segura de 72dp: el glifo va al ~46% del lienzo.
    adaptive = compose(432, 0.46, background=None)
    for name in densities:
        size = round(densities[name] * 108 / 48)
        save(adaptive, android_res / f"mipmap-{name}/ic_launcher_foreground.png", size)

    anydpi = android_res / "mipmap-anydpi-v26"
    anydpi.mkdir(parents=True, exist_ok=True)
    adaptive_xml = (
        '<?xml version="1.0" encoding="utf-8"?>\n'
        '<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">\n'
        '    <background android:drawable="@color/ic_launcher_background" />\n'
        '    <foreground android:drawable="@mipmap/ic_launcher_foreground" />\n'
        "</adaptive-icon>\n"
    )
    for name in ("ic_launcher.xml", "ic_launcher_round.xml"):
        (anydpi / name).write_text(adaptive_xml, encoding="utf-8")
        print(f"  {(anydpi / name).relative_to(ROOT)}")

    values = android_res / "values/ic_launcher_background.xml"
    values.write_text(
        '<?xml version="1.0" encoding="utf-8"?>\n'
        "<resources>\n"
        '    <color name="ic_launcher_background">#1B5E20</color>\n'
        "</resources>\n",
        encoding="utf-8",
    )
    print(f"  {values.relative_to(ROOT)}")

    print("iOS")
    ios = ROOT / "ios/Runner/Assets.xcassets/AppIcon.appiconset"
    ios_icons = {
        "Icon-App-20x20@1x.png": 20,
        "Icon-App-20x20@2x.png": 40,
        "Icon-App-20x20@3x.png": 60,
        "Icon-App-29x29@1x.png": 29,
        "Icon-App-29x29@2x.png": 58,
        "Icon-App-29x29@3x.png": 87,
        "Icon-App-40x40@1x.png": 40,
        "Icon-App-40x40@2x.png": 80,
        "Icon-App-40x40@3x.png": 120,
        "Icon-App-60x60@2x.png": 120,
        "Icon-App-60x60@3x.png": 180,
        "Icon-App-76x76@1x.png": 76,
        "Icon-App-76x76@2x.png": 152,
        "Icon-App-83.5x83.5@2x.png": 167,
        "Icon-App-1024x1024@1x.png": 1024,
    }
    for filename, size in ios_icons.items():
        save(master, ios / filename, size, opaque=True)

    print("Web")
    web = ROOT / "web/icons"
    save(master, web / "Icon-192.png", 192)
    save(master, web / "Icon-512.png", 512)
    # Maskable: el glifo ocupa menos para sobrevivir al recorte circular.
    maskable = compose(512, 0.40)
    save(maskable, web / "Icon-maskable-192.png", 192)
    save(maskable, web / "Icon-maskable-512.png", 512)

    print("Windows")
    ico_src = compose(256, 0.62)
    ico_path = ROOT / "windows/runner/resources/app_icon.ico"
    if ico_path.exists():
        ico_src.save(
            ico_path,
            format="ICO",
            sizes=[(16, 16), (32, 32), (48, 48), (64, 64), (128, 128), (256, 256)],
        )
        print(f"  {ico_path.relative_to(ROOT)}")


if __name__ == "__main__":
    main()
