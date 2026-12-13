"""Generate official itch.io cover (630x500) and banner (960x300) for Margins of Physics."""

from pathlib import Path
from PIL import Image, ImageDraw, ImageFont, ImageFilter

MEDIA_DIR = Path(r"d:\legion\Projects\GameJam\build\itch_media")

FONT_SERIF_BOLD = "C:/Windows/Fonts/georgiab.ttf"
FONT_SERIF_REG = "C:/Windows/Fonts/georgia.ttf"
FONT_SANS_BOLD = "C:/Windows/Fonts/segoeuib.ttf"

COL_LEATHER = (74, 46, 27, 255)
COL_PARCHMENT = (247, 238, 220, 244)
COL_INK = (36, 27, 21, 255)
COL_MUTED = (90, 73, 60, 255)
COL_CRIMSON = (201, 64, 56, 255)
COL_BRASS = (217, 164, 65, 255)
COL_BORDER = (60, 47, 36, 255)


def load_font(path: str, size: int) -> ImageFont.FreeTypeFont:
    try:
        return ImageFont.truetype(path, size=size)
    except OSError:
        return ImageFont.load_default()


def crop_cover_region(
    img: Image.Image,
    focus_x: float,
    focus_y: float,
    target_w: int,
    target_h: int,
    crop_h: int,
) -> Image.Image:
    """Aspect-ratio-preserving crop centered around (focus_x, focus_y) in source pixels."""
    crop_w = int(round(crop_h * (target_w / float(target_h))))
    x0 = max(0, min(img.width - crop_w, int(round(focus_x - crop_w / 2.0))))
    y0 = max(0, min(img.height - crop_h, int(round(focus_y - crop_h / 2.0))))
    cropped = img.crop((x0, y0, x0 + crop_w, y0 + crop_h)).convert("RGBA")
    return cropped.resize((target_w, target_h), Image.Resampling.LANCZOS)


def apply_edge_vignette(canvas: Image.Image, strength: int = 120) -> Image.Image:
    w, h = canvas.size
    overlay = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    draw = ImageDraw.Draw(overlay)
    for i in range(44):
        alpha = int(strength * ((44 - i) / 44.0) ** 2)
        draw.rectangle([i, i, w - 1 - i, h - 1 - i], outline=(28, 18, 12, alpha))
    return Image.alpha_composite(canvas, overlay)


def draw_frame(draw: ImageDraw.ImageDraw, w: int, h: int) -> None:
    draw.rectangle([0, 0, w - 1, h - 1], outline=COL_LEATHER, width=10)
    draw.rectangle([10, 10, w - 11, h - 11], outline=COL_BRASS, width=2)
    draw.rectangle([13, 13, w - 14, h - 14], outline=COL_CRIMSON, width=1)


def center_text(
    draw: ImageDraw.ImageDraw,
    cx: float,
    y: float,
    text: str,
    font: ImageFont.FreeTypeFont,
    fill: tuple[int, int, int, int],
) -> None:
    bbox = draw.textbbox((0, 0), text, font=font)
    tw = bbox[2] - bbox[0]
    draw.text((cx - tw / 2.0 - bbox[0], y - bbox[1]), text, font=font, fill=fill)


def build_cover_630x500() -> Path:
    ch12 = Image.open(MEDIA_DIR / "ch12_boss_red_pen.png")
    ch13 = Image.open(MEDIA_DIR / "ch13_formula_alchemy.png")

    # Aspect-ratio-preserving 3D diorama: HeroBall & Teacher's Red Pen (left) + Bouncy Eraser & Flag (right)
    left_strip = crop_cover_region(ch12, 260, 405, 390, 500, 500)
    right_strip = crop_cover_region(ch13, 610, 415, 330, 500, 500)

    canvas = Image.new("RGBA", (630, 500), COL_PARCHMENT)
    canvas.paste(left_strip, (0, 0))

    # Feather seam blend around x=300..380
    mask = Image.new("L", right_strip.size, 255)
    mdraw = ImageDraw.Draw(mask)
    for x in range(80):
        mdraw.line([(x, 0), (x, 500)], fill=int(255 * (x / 80.0)))
    canvas.paste(right_strip, (300, 0), mask)

    canvas = apply_edge_vignette(canvas, strength=140)
    draw = ImageDraw.Draw(canvas)

    # Top parchment ribbon
    ribbon_box = [26, 20, 604, 128]
    draw.rounded_rectangle(
        [ribbon_box[0] + 3, ribbon_box[1] + 5, ribbon_box[2] + 3, ribbon_box[3] + 5],
        radius=10,
        fill=(24, 15, 10, 110),
    )
    draw.rounded_rectangle(ribbon_box, radius=10, fill=COL_PARCHMENT, outline=COL_LEATHER, width=3)
    draw.line([(44, 83), (586, 83)], fill=COL_CRIMSON, width=3)
    draw.line([(44, 88), (586, 88)], fill=COL_BRASS, width=2)

    f_title = load_font(FONT_SERIF_BOLD, 34)
    f_sub = load_font(FONT_SERIF_REG, 19)
    f_badge = load_font(FONT_SANS_BOLD, 16)

    center_text(draw, 315, 34, "ФОРМУЛЫ НА ПОЛЯХ", f_title, COL_INK)
    center_text(draw, 315, 97, "MARGINS OF PHYSICS", f_sub, COL_CRIMSON)

    # Bottom badge pill
    badge_box = [48, 434, 582, 474]
    draw.rounded_rectangle(badge_box, radius=8, fill=(36, 27, 21, 232), outline=COL_BRASS, width=2)
    center_text(draw, 315, 444, "9 PHYSICS LAWS  |  14 CHAPTERS  |  3D WEB PUZZLE", f_badge, (247, 238, 220, 255))

    draw_frame(draw, 630, 500)
    out = MEDIA_DIR / "itch_cover_630x500.png"
    canvas.convert("RGB").save(out, format="PNG")
    return out


def build_banner_960x300() -> Path:
    ch10 = Image.open(MEDIA_DIR / "ch10_paper_fold.png")
    ch13 = Image.open(MEDIA_DIR / "ch13_formula_alchemy.png")

    left_bg = crop_cover_region(ch10, 320, 455, 500, 300, 340)
    right_bg = crop_cover_region(ch13, 620, 420, 500, 300, 340)

    canvas = Image.new("RGBA", (960, 300), COL_PARCHMENT)
    canvas.paste(left_bg, (0, 0))
    canvas.paste(right_bg, (460, 0))
    canvas = canvas.filter(ImageFilter.GaussianBlur(radius=1.0))
    canvas = apply_edge_vignette(canvas, strength=135)

    # Warm parchment center medallion
    medallion = Image.new("RGBA", (960, 300), (0, 0, 0, 0))
    md = ImageDraw.Draw(medallion)
    md.rounded_rectangle([168, 42, 798, 264], radius=16, fill=(24, 15, 10, 95))
    md.rounded_rectangle([164, 38, 796, 258], radius=16, fill=(247, 238, 220, 245), outline=COL_LEATHER, width=4)
    md.rectangle([164, 38, 174, 258], fill=COL_LEATHER)
    md.line([(204, 150), (756, 150)], fill=COL_CRIMSON, width=3)
    md.line([(204, 156), (756, 156)], fill=COL_BRASS, width=2)
    canvas = Image.alpha_composite(canvas, medallion)

    draw = ImageDraw.Draw(canvas)
    f_title = load_font(FONT_SERIF_BOLD, 40)
    f_en = load_font(FONT_SERIF_BOLD, 21)
    f_sub = load_font(FONT_SANS_BOLD, 16)

    center_text(draw, 482, 58, "ФОРМУЛЫ НА ПОЛЯХ", f_title, COL_INK)
    center_text(draw, 482, 112, "MARGINS OF PHYSICS", f_en, COL_CRIMSON)
    center_text(draw, 482, 174, "Interactive 3D Physics Textbook  |  Godot 4.7.2 Web", f_sub, COL_MUTED)
    center_text(draw, 482, 208, "Tutorial + 14 Chapters + Formula Alchemy + Boss Red Pen + Sandbox", f_sub, (130, 82, 24, 255))

    draw_frame(draw, 960, 300)
    out = MEDIA_DIR / "itch_banner_960x300.png"
    canvas.convert("RGB").save(out, format="PNG")
    return out


if __name__ == "__main__":
    cover = build_cover_630x500()
    banner = build_banner_960x300()
    print(f"Generated: {cover} and {banner}")
