#!/usr/bin/env python3
"""The stickers' own shapes and pictures (Tom, 21 December 2026: each kind of moment has its own).

Shapes are drawn on a 100-unit grid and written as `shape-<name>.imageset` on the 24-point grid, templated
like the soft shapes that came first. Run `tools/make_sticker_edges.py` afterwards for their white edges.

Pictures are drawn in the house style of the activity icons: the 24-point grid, ink lines 2 wide with
round ends, and the wattle yellow. A sticker is printed, so a picture has one version, in its day colours,
and may use cream paper inside a line. They are written as `sticker-<name>.imageset`.

Run from app/:  python3 tools/make_sticker_art.py [sheet.svg]
With a path, it also writes a sheet of every sticker for looking at.
"""
import json, math, pathlib, re, sys

INK, WATTLE, CREAM = "#3A2A20", "#F4BE2C", "#FFF8E8"
ASSETS = pathlib.Path(__file__).resolve().parent.parent / "Puggle/Resources/Assets.xcassets"


def lobes(n, r_in, r_out, turn=-90, steps=180):
    """A round shape with n soft bumps."""
    pts = []
    for i in range(steps):
        a = 2 * math.pi * i / steps
        r = r_in + (r_out - r_in) * (0.5 + 0.5 * math.cos(n * a))
        pts.append((50 + r * math.cos(a + math.radians(turn)), 50 + r * math.sin(a + math.radians(turn))))
    return "M" + "L".join(f"{x:.1f} {y:.1f}" for x, y in pts) + "Z"


SHAPES = {
    "egg": "M50 11C70 11 84 38 84 58C84 78 69 90 50 90C31 90 16 78 16 58C16 38 30 11 50 11Z",
    "rosette": lobes(10, 34.5, 39.5),
    "sun": lobes(8, 30, 40),
    "flower": lobes(6, 31, 40),
    "heart": "M50 88C46 88 12 64 12 38C12 24 22 14 34 14C41 14 47 18 50 23C53 18 59 14 66 14C78 14 88 24 88 38C88 64 54 88 50 88Z",
    "tooth": "M30 15C38 11 44 17 50 17C56 17 62 11 70 15C84 21 86 40 80 54C76 64 76 78 70 86C64 92 60 84 58 74C56 66 54 62 50 62C46 62 44 66 42 74C40 84 36 92 30 86C24 78 24 64 20 54C14 40 16 21 30 15Z",
    "bootie": "M30 13H52C59 13 64 18 64 25V42C64 47 66 50 71 52C83 56 90 64 90 74C90 82 84 88 76 88H26C19 88 14 83 14 76V29C14 20 21 13 30 13Z",
    "bubble": "M30 15H70C82 15 90 23 90 35V51C90 63 82 71 70 71H53L37 87C34 90 30 88 30 84V71C18 71 10 63 10 51V35C10 23 18 15 30 15Z",
    "drop": "M50 9C54 9 82 44 82 62C82 78 68 90 50 90C32 90 18 78 18 62C18 44 46 9 50 9Z",
    "cloud": "M28 77C16 77 8 69 8 59C8 50 14 43 23 41C25 28 36 19 49 19C60 19 70 26 74 36C85 36 93 45 93 56C93 68 84 77 72 77Z",
    "arch": "M14 83V52C14 30 30 13 50 13C70 13 86 30 86 52V83C86 86 84 88 81 88H19C16 88 14 86 14 83Z",
    "apple": "M50 27C56 19 70 19 78 27C90 39 88 62 78 78C72 88 62 92 50 86C38 92 28 88 22 78C12 62 10 39 22 27C30 19 44 19 50 27Z",
    "ticket": "M26 16H74C80.6 16 86 21.4 86 28V41C81 41 77 45 77 50C77 55 81 59 86 59V72C86 78.6 80.6 84 74 84H26C19.4 84 14 78.6 14 72V59C19 59 23 55 23 50C23 45 19 41 14 41V28C14 21.4 19.4 16 26 16Z",
}


def line(d, fill="none", w=2.0):
    return f'<path d="{d}" fill="{fill}" stroke="{INK}" stroke-width="{w}" stroke-linecap="round" stroke-linejoin="round"/>'


def dot(x, y, r, fill=INK):
    return f'<circle cx="{x}" cy="{y}" r="{r}" fill="{fill}"/>'


def glint(cx, cy, size):
    """Puggle's quatrefoil, as a glint: never a plain star."""
    k = size / 9.39
    def p(x, y): return f"{cx + (x - 12) * k:.2f} {cy + (y - 12) * k:.2f}"
    r = f"{4.7 * k:.2f}"
    return (f"M{p(7.31, 7.31)}A{r} {r} 0 0 1 {p(16.69, 7.31)}A{r} {r} 0 0 1 {p(16.69, 16.69)}"
            f"A{r} {r} 0 0 1 {p(7.31, 16.69)}A{r} {r} 0 0 1 {p(7.31, 7.31)}Z")


def foot(cx, cy, turn, side):
    """A small footprint: the sole, and four toes going down in size from the inside."""
    toes = [(-1.9, -4.0, 1.1), (-0.1, -4.6, 0.88), (1.4, -4.3, 0.76), (2.5, -3.5, 0.64)]
    marks = "".join(dot(x * side, y, r) for x, y, r in toes)
    sole = "M-2.4 0.2C-2.4 -2.5 2.4 -2.5 2.4 0.2C2.4 2.6 1.7 5.6 0 5.6C-1.7 5.6 -2.4 2.6 -2.4 0.2Z"
    return f'<g transform="translate({cx} {cy}) rotate({turn}) scale(1.12)">{line(sole, WATTLE, 1.7)}{marks}</g>'


def quote(cx, cy):
    mark = "M0 4.2C-1.9 4.2 -3.2 2.8 -3.2 0.9C-3.2 -2 -1.4 -4 1.6 -4.6C2.2 -4.7 2.5 -4 2 -3.6C0.8 -2.8 0.3 -2 0.2 -1.3C1.7 -1.2 2.9 0 2.9 1.5C2.9 3 1.6 4.2 0 4.2Z"
    return f'<g transform="translate({cx} {cy})">{line(mark, WATTLE, 1.8)}</g>'


PICTURES = {
    # The day they were born: a shell just opened, its top lifted off, and a glint.
    "hatched": (
        line("M4.5 14.2L7 12.4L9.5 14.8L12 12.4L14.5 14.8L17 12.4L19.5 14.2C19.5 18.6 16.3 21.6 12 21.6C7.7 21.6 4.5 18.6 4.5 14.2Z", CREAM)
        + f'<g transform="translate(-1.2 -1.3) rotate(-12 12 7)">'
        + line("M6.8 9.8C6.8 5.9 9.1 3 12 3C14.9 3 17.2 5.9 17.2 9.8L14.6 8.1L12 10.2L9.4 8.1Z", WATTLE) + "</g>"
        + f'<path d="{glint(20.4, 8.4, 2.1)}" fill="{INK}"/>'),
    # A birthday: one cake, its icing running down, one candle.
    "cake": (
        line("M4.5 13.5C4.5 12.4 5.4 11.5 6.5 11.5H17.5C18.6 11.5 19.5 12.4 19.5 13.5V19.5H4.5Z", CREAM)
        + line("M6.5 11.5H17.5C18.6 11.5 19.5 12.4 19.5 13.5V14.6C18 16.6 16.5 16.6 15 14.6C13.5 16.6 10.5 16.6 9 14.6C7.5 16.6 6 16.6 4.5 14.6V13.5C4.5 12.4 5.4 11.5 6.5 11.5Z", WATTLE)
        + line("M2.5 19.5H21.5") + line("M12 11.5V8.6")
        + line("M12 7.2C9.9 5.8 10.9 3.4 12 1.8C13.1 3.4 14.1 5.8 12 7.2Z", WATTLE, 1.6)),
    # A first smile: happy eyes and warm cheeks. No mouth: Puggle smiles with her eyes.
    "eyes": (
        line("M4.8 12.4C5.8 9.2 9.4 9.2 10.4 12.4", w=2.2) + line("M13.6 12.4C14.6 9.2 18.2 9.2 19.2 12.4", w=2.2)
        + f'<ellipse cx="5.2" cy="16.4" rx="2.1" ry="1.35" fill="{WATTLE}"/><ellipse cx="18.8" cy="16.4" rx="2.1" ry="1.35" fill="{WATTLE}"/>'),
    # A first tooth: the sticker is the tooth, so the picture is only its shine.
    "shine": (
        line(glint(11, 9.5, 5.2), WATTLE, 1.8) + f'<path d="{glint(17.6, 15.2, 2.0)}" fill="{INK}"/>'
        + f'<path d="{glint(6.2, 16.6, 1.3)}" fill="{INK}"/>'),
    # First steps: two footprints, one ahead of the other.
    "steps": foot(7.8, 15.4, -10, -1) + foot(16.2, 10.6, 10, 1),
    # A first word: speech marks.
    "word": quote(7.6, 12) + quote(16.4, 12),
    # A first bath or swim: a bath duck on the water.
    "duck": (
        line("M9 4.4C11.2 4.4 12.8 6.1 12.8 8.2C12.8 9.5 12.2 10.6 11.3 11.3C13 11.5 14.4 12.2 15.6 13.2C17.2 14.3 19 14.1 20.5 12.8C20.9 16.6 18 19 14.5 19H10C6.5 19 4 17.2 4 14.6C4 13.3 4.8 12.1 6 11.5C5.4 10.7 5.2 9.5 5.2 8.2C5.2 6.1 6.8 4.4 9 4.4Z", WATTLE)
        + line("M5.3 7.6L2.6 8.2C2.7 9.6 3.9 10.3 5.5 10Z", CREAM, 1.6)
        + dot(8.7, 7.7, 0.95) + line("M10.6 14.6C11.8 16.4 14.2 16.4 15.4 14.8", w=1.6)
        + line("M2.5 22C4.4 20.7 6.3 23.3 8.2 22S12 20.7 13.9 22S17.7 23.3 21.5 22", w=1.8)),
    # A potty day: the sun's face, on a sticker cut as the sun. Eyes only.
    "sunface": (
        f'<circle cx="12" cy="12" r="7.4" fill="{WATTLE}" stroke="{INK}" stroke-width="2"/>'
        + line("M7.9 12C8.5 10.3 10.3 10.3 10.9 12", w=1.7) + line("M13.1 12C13.7 10.3 15.5 10.3 16.1 12", w=1.7)),
}


def scaled(d, k=0.24):
    return re.sub(r"-?\d+\.?\d*", lambda m: f"{float(m.group()) * k:.2f}", d)


def write(name, svg, template):
    folder = ASSETS / f"{name}.imageset"
    folder.mkdir(exist_ok=True)
    (folder / f"{name}.svg").write_text(svg + "\n")
    properties = {"preserves-vector-representation": True}
    if template: properties["template-rendering-intent"] = "template"
    (folder / "Contents.json").write_text(json.dumps({
        "images": [{"idiom": "universal", "filename": f"{name}.svg"}],
        "info": {"author": "xcode", "version": 1}, "properties": properties}, indent=2) + "\n")


HEAD = '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" width="24" height="24">'
for name, d in SHAPES.items():
    write(f"shape-{name}", f'{HEAD}<path d="{scaled(d)}" fill="#000"/></svg>', template=True)
for name, art in PICTURES.items():
    write(f"sticker-{name}", f"{HEAD}{art}</svg>", template=False)
print(len(SHAPES), "shapes,", len(PICTURES), "pictures")

if len(sys.argv) > 1:
    # A sheet for looking at: the pictures large on paper.
    cell, cols = 300, 4
    names = list(PICTURES)
    side = cols * cell
    out = [f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {side} {side}" width="{side}" height="{side}">',
           f'<rect width="{side}" height="{side}" fill="#F1EBDD"/>']
    for i, name in enumerate(names):
        x, y = (i % cols) * cell, (i // cols) * cell
        out.append(f'<g transform="translate({x + 54} {y + 40}) scale(8)">{PICTURES[name]}</g>')
        out.append(f'<text x="{x + 150}" y="{y + 270}" text-anchor="middle" font-family="-apple-system, Helvetica" font-size="24" fill="{INK}">{name}</text>')
    out.append("</svg>")
    pathlib.Path(sys.argv[1]).write_text("\n".join(out))
