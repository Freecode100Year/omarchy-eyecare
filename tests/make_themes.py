#!/usr/bin/env python3
"""Writes themes/eyecare-*/ (colors.toml, a solid background, preview.png) and checks
every text colour against its background with the WCAG 2.2 contrast formula.

    python3 tests/make_themes.py          # regenerate and check
    python3 tests/make_themes.py --check  # only check, exit 1 on a failure

Body text must reach 7:1 (WCAG AAA) in all three themes; coloured text (red, green,
… used for errors, git diffs, syntax) must reach 4.5:1 (AA).

Each background is a full-resolution solid colour, because a calm, flat surface is
the point of an eye-care theme, and Omarchy 4.6 warns about backgrounds smaller
than 1920x1080.
"""
import struct
import sys
import zlib
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
BACKGROUND_SIZE = (1920, 1080)

THEMES = {
    # Pure black for OLED screens: black pixels are switched off.
    "eyecare-oled": {
        "title": "护眼 · 纯黑 OLED",
        "mode": "dark",
        "background": "#000000", "dark_background": "#000000", "darker_background": "#000000",
        "lighter_background": "#1c1c1c",
        "foreground": "#e6e6e6", "dark_foreground": "#a8a8a8", "light_foreground": "#f2f2f2",
        "bright_foreground": "#ffffff",
        "accent": "#ffd75f", "selection": "#3a3a3a", "muted": "#8a8a8a",
        "red": "#ff7b72", "yellow": "#ffd75f", "orange": "#ffa657", "green": "#7ee787",
        "cyan": "#56d4dd", "blue": "#79c0ff", "magenta": "#d2a8ff", "brown": "#c69c6d",
        "bright_red": "#ffa198", "bright_yellow": "#ffe58a", "bright_green": "#a5f2b0",
        "bright_cyan": "#8be9f0", "bright_blue": "#a5d6ff", "bright_magenta": "#e2c5ff",
        "hyprland_active_border": "rgba(ffd75fff)",
        "hyprland_inactive_border": "rgba(3a3a3aff)",
    },
    # Warm paper for long reading: cream background, dark brown ink.
    "eyecare-paper": {
        "title": "护眼 · 羊皮纸阅读",
        "mode": "light",
        "background": "#f4ecd8", "dark_background": "#ebe1c8", "darker_background": "#e2d6b8",
        "lighter_background": "#faf5e9",
        "foreground": "#33281a", "dark_foreground": "#5e4c33", "light_foreground": "#2a2115",
        "bright_foreground": "#1a140c",
        "accent": "#8a4b08", "selection": "#e0cfa5", "muted": "#6e5c42",
        "red": "#9e2a20", "yellow": "#7a5600", "orange": "#924400", "green": "#38611b",
        "cyan": "#1b5e5e", "blue": "#1d4a85", "magenta": "#782c69", "brown": "#6b4423",
        "bright_red": "#87231b", "bright_yellow": "#664800", "bright_green": "#2e5216",
        "bright_cyan": "#164f4f", "bright_blue": "#183f72", "bright_magenta": "#66255a",
        "hyprland_active_border": "rgba(8a4b08ff)",
        "hyprland_inactive_border": "rgba(cbb88fff)",
    },
    # Black and yellow, the classic low-vision high-contrast scheme.
    "eyecare-contrast": {
        "title": "护眼 · 黑底黄字高对比度",
        "mode": "dark",
        "background": "#000000", "dark_background": "#000000", "darker_background": "#000000",
        "lighter_background": "#202020",
        "foreground": "#ffff00", "dark_foreground": "#e6e600", "light_foreground": "#ffff66",
        "bright_foreground": "#ffffff",
        "accent": "#00ffff", "selection": "#004f6b", "muted": "#c8c800",
        "red": "#ff6e6e", "yellow": "#ffff00", "orange": "#ffb000", "green": "#5fff5f",
        "cyan": "#00ffff", "blue": "#8fb4ff", "magenta": "#ff8cff", "brown": "#e0a060",
        "bright_red": "#ff9e9e", "bright_yellow": "#ffff80", "bright_green": "#9cff9c",
        "bright_cyan": "#80ffff", "bright_blue": "#b8cfff", "bright_magenta": "#ffb8ff",
        "hyprland_active_border": "rgba(00ffffff)",
        "hyprland_inactive_border": "rgba(5a5a00ff)",
    },
}

ORDER = ["mode", "", "accent", "selection", "muted", "", "background", "dark_background",
         "darker_background", "lighter_background", "", "foreground", "dark_foreground",
         "light_foreground", "bright_foreground", "", "red", "yellow", "orange", "green", "cyan",
         "blue", "magenta", "brown", "", "bright_red", "bright_yellow", "bright_green", "bright_cyan",
         "bright_blue", "bright_magenta", "", "hyprland_active_border", "hyprland_inactive_border"]

BODY = ["foreground", "light_foreground", "bright_foreground"]
COLOURED = ["dark_foreground", "muted", "accent", "red", "yellow", "orange", "green", "cyan",
            "blue", "magenta", "bright_red", "bright_yellow", "bright_green", "bright_cyan",
            "bright_blue", "bright_magenta"]


def rgb(h):
    h = h.lstrip("#")
    return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4))


def luminance(h):
    def ch(v):
        v /= 255
        return v / 12.92 if v <= 0.04045 else ((v + 0.055) / 1.055) ** 2.4
    r, g, b = (ch(v) for v in rgb(h))
    return 0.2126 * r + 0.7152 * g + 0.0722 * b


def contrast(a, b):
    la, lb = sorted((luminance(a), luminance(b)), reverse=True)
    return (la + 0.05) / (lb + 0.05)


def png_size(path):
    """Width and height from a PNG's IHDR, without decoding the image."""
    data = path.read_bytes()
    if data[:8] != b"\x89PNG\r\n\x1a\n" or data[12:16] != b"IHDR":
        return None
    return struct.unpack(">II", data[16:24])


def check():
    bad = []
    for name, t in THEMES.items():
        background = ROOT / "themes" / name / "backgrounds" / "1-solid.png"
        size = png_size(background) if background.is_file() else None
        if size is None:
            bad.append(f"{name}: backgrounds/1-solid.png is missing or not a PNG")
        elif size[0] < BACKGROUND_SIZE[0] or size[1] < BACKGROUND_SIZE[1]:
            bad.append(f"{name}: backgrounds/1-solid.png is {size[0]}x{size[1]}, "
                       f"under {BACKGROUND_SIZE[0]}x{BACKGROUND_SIZE[1]}")
        for bg_key in ("background", "dark_background"):
            for k in BODY:
                c = contrast(t[k], t[bg_key])
                if c < 7:
                    bad.append(f"{name}: {k} on {bg_key} = {c:.2f} < 7")
            for k in COLOURED:
                c = contrast(t[k], t[bg_key])
                if c < 4.5:
                    bad.append(f"{name}: {k} on {bg_key} = {c:.2f} < 4.5")
        c = contrast(t["foreground"], t["selection"])
        if c < 4.5:
            bad.append(f"{name}: foreground on selection = {c:.2f} < 4.5")
    return bad


def png(path, w, h, pixel):
    """Minimal PNG writer: pixel(x, y) -> (r, g, b)."""
    raw = b"".join(b"\x00" + b"".join(bytes(pixel(x, y)) for x in range(w)) for y in range(h))
    write_png(path, w, h, raw)


def png_solid(path, w, h, color):
    """A one-colour PNG, without calling a pixel function for every point."""
    write_png(path, w, h, (b"\x00" + bytes(color) * w) * h)


def write_png(path, w, h, raw):
    def chunk(kind, data):
        c = struct.pack(">I", len(data)) + kind + data
        return c + struct.pack(">I", zlib.crc32(kind + data) & 0xFFFFFFFF)

    data = (b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", w, h, 8, 2, 0, 0, 0))
            + chunk(b"IDAT", zlib.compress(raw, 9)) + chunk(b"IEND", b""))
    path.write_bytes(data)


def write():
    for name, t in THEMES.items():
        d = ROOT / "themes" / name
        (d / "backgrounds").mkdir(parents=True, exist_ok=True)
        lines = [f"# {t['title']} — generated by tests/make_themes.py (omarchy-eyecare)"]
        for k in ORDER:
            lines.append("" if k == "" else f'{k} = "{t[k]}"')
        (d / "colors.toml").write_text("\n".join(lines) + "\n")
        bg = rgb(t["background"])
        # A solid background is deliberate: eye-care themes should not carry a
        # photo or texture. It is still full resolution so the compositor never
        # has to scale it up (Omarchy 4.6's theme checker warns under 1920x1080).
        png_solid(d / "backgrounds" / "1-solid.png", *BACKGROUND_SIZE, bg)
        # Preview: background with a bar of the main colours and a "text" block.
        bars = [rgb(t[k]) for k in ("foreground", "accent", "red", "green", "yellow", "blue", "magenta", "cyan")]
        fg = rgb(t["foreground"])

        def pv(x, y, bars=bars, bg=bg, fg=fg):
            if 30 <= y < 70:
                return bars[min(x * len(bars) // 640, len(bars) - 1)]
            if 110 <= y < 330 and 40 <= x < 600 and (y - 110) % 40 < 18 and x < 600 - ((y - 110) // 40) * 60:
                return fg
            return bg
        png(d / "preview.png", 640, 360, pv)


if __name__ == "__main__":
    if "--check" not in sys.argv:
        write()
    problems = check()
    for p in problems:
        print("FAIL", p)
    if problems:
        sys.exit(1)
    for name, t in THEMES.items():
        print(f"{name}: body {contrast(t['foreground'], t['background']):.1f}:1, "
              f"lowest colour {min(contrast(t[k], t['background']) for k in COLOURED):.1f}:1")
