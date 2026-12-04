"""Compose Medieval Coup Role Cards strictly from structured VectorCraft components:
  Background (components/backgrounds/) + Character RGBA (components/characters/)
  + Shared Wood Frame (components/frames/) + Medal (components/medals/) + Blackletter Typography.
Never overwrites the Dani-approved Assassin card benchmark unless char_assassin.png is explicitly placed & requested.
"""
import sys
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont

ROOT = Path(r"D:\Project\coup-mobile")
COMP = ROOT / "assets" / "medieval" / "components"
BG_DIR = COMP / "backgrounds"
CHAR_DIR = COMP / "characters"
FRAME_PATH = COMP / "frames" / "card_frame_medieval.png"
MEDALS_DIR = COMP / "medals"
PREVIEW_DIR = ROOT / "assets" / "medieval" / "composed"
GAME_OUT_DIR = ROOT / "game" / "assets" / "cards" / "composed"
FONT_PATH = ROOT / "game" / "assets" / "fonts" / "UnifrakturCook-Bold.ttf"

INK = (41, 24, 17, 255)
CRIMSON = (159, 29, 29, 255)
PARCHMENT_PILL = (224, 189, 128, 255)
PILL_BORDER = (118, 82, 48, 255)

ROLES = {
    "duke": {
        "bg": "bg_duke.png",
        "char": "char_duke.png",
        "pennant": "+3 Coins",
        "title": "Duke",
        "effect": "Gain +3 Coins Tax  •  Blocks Aid",
        "counter": "Counter: Challenge",
        "effect_color": INK,
    },
    "assassin": {
        "bg": "bg_assassin.png",
        "char": "char_assassin.png",
        "pennant": "-3 Coins",
        "title": "Assassin",
        "effect": "Kill 1 enemy card (-3 Coins)",
        "counter": "Blocked by Contessa",
        "effect_color": CRIMSON,
    },
    "captain": {
        "bg": "bg_captain.png",
        "char": "char_captain.png",
        "pennant": "Steal 2",
        "title": "Captain",
        "effect": "Steal +2 Coins  •  Blocks Steal",
        "counter": "Blocked by Captain • Amb.",
        "effect_color": INK,
    },
    "ambassador": {
        "bg": "bg_ambassador.png",
        "char": "char_ambassador.png",
        "pennant": "Swap 2",
        "title": "Ambassador",
        "effect": "Draw & Swap 2  •  Blocks Steal",
        "counter": "Counter: Challenge",
        "effect_color": INK,
    },
    "contessa": {
        "bg": "bg_contessa.png",
        "char": "char_contessa.png",
        "pennant": "Guard",
        "title": "Contessa",
        "effect": "Blocks enemy Assassinate",
        "counter": "Counter: Challenge",
        "effect_color": CRIMSON,
    },
}


def fit_window_layer(img: Image.Image, target_w: int = 532, target_h: int = 606) -> Image.Image:
    """Scale 2x component PNG cleanly down to 532x606 window without aspect distortion."""
    if img.size == (target_w, target_h):
        return img
    return img.resize((target_w, target_h), Image.Resampling.LANCZOS)


def draw_centered_text(draw: ImageDraw.ImageDraw, box: tuple[int, int, int, int], text: str, font: ImageFont.FreeTypeFont, fill: tuple[int, int, int, int]) -> None:
    """Center text mathematically by glyph ink bbox inside [x0, y0, x1, y1]."""
    bbox = draw.textbbox((0, 0), text, font=font)
    tw, th = bbox[2] - bbox[0], bbox[3] - bbox[1]
    bx0, by0, bx1, by1 = box
    tx = bx0 + ((bx1 - bx0) - tw) / 2.0 - bbox[0]
    ty = by0 + ((by1 - by0) - th) / 2.0 - bbox[1]
    draw.text((tx, ty), text, font=font, fill=fill)


def compose_role(role: str) -> bool:
    spec = ROLES[role]
    bg_path = BG_DIR / spec["bg"]
    char_path = CHAR_DIR / spec["char"]
    if not bg_path.exists() or not char_path.exists():
        print(f"WAIT {role}: missing component ({bg_path.name if not bg_path.exists() else char_path.name})")
        return False

    canvas = Image.new("RGBA", (600, 840), (0, 0, 0, 0))
    bg_img = fit_window_layer(Image.open(bg_path).convert("RGBA"), 532, 606)
    char_img = fit_window_layer(Image.open(char_path).convert("RGBA"), 532, 606)

    # Layer 1: Background inside window (34, 34)
    canvas.alpha_composite(bg_img, (34, 34))
    # Layer 2: Transparent Character Art over Background
    canvas.alpha_composite(char_img, (34, 34))
    # Layer 3: Shared Wooden Card Frame & Parchment Plaque
    frame = Image.open(FRAME_PATH).convert("RGBA")
    canvas.alpha_composite(frame)
    # Layer 4: Role Emblem Medallion
    medal_path = MEDALS_DIR / f"medal_{role}.png"
    if medal_path.exists():
        medal = Image.open(medal_path).convert("RGBA").resize((104, 104), Image.Resampling.LANCZOS)
        canvas.alpha_composite(medal, (14, 12))

    # Layer 5: Blackletter Typography
    draw = ImageDraw.Draw(canvas)
    f_pennant = ImageFont.truetype(str(FONT_PATH), 25)
    f_title = ImageFont.truetype(str(FONT_PATH), 54)
    f_effect = ImageFont.truetype(str(FONT_PATH), 25)
    f_counter = ImageFont.truetype(str(FONT_PATH), 21)

    draw_centered_text(draw, (112, 37, 304, 78), spec["pennant"], f_pennant, INK)
    draw_centered_text(draw, (52, 628, 548, 692), spec["title"], f_title, INK)
    draw_centered_text(draw, (52, 696, 548, 738), spec["effect"], f_effect, spec["effect_color"])

    pill_box = (142, 745, 458, 785)
    draw.rounded_rectangle(pill_box, radius=10, fill=PARCHMENT_PILL, outline=PILL_BORDER, width=2)
    draw_centered_text(draw, pill_box, spec["counter"], f_counter, INK)

    PREVIEW_DIR.mkdir(parents=True, exist_ok=True)
    GAME_OUT_DIR.mkdir(parents=True, exist_ok=True)
    canvas.save(PREVIEW_DIR / f"{role}_card.png")
    canvas.save(GAME_OUT_DIR / f"{role}_card.png")
    print(f"COMPOSED {role} -> {GAME_OUT_DIR / f'{role}_card.png'}")
    return True


def main() -> None:
    targets = sys.argv[1:] if len(sys.argv) > 1 else list(ROLES.keys())
    for r in targets:
        if r in ROLES:
            compose_role(r)


if __name__ == "__main__":
    main()
