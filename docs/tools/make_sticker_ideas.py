#!/usr/bin/env python3
"""A sketch sheet of sticker ideas: a shape and a picture for each kind of moment.
Sketches for choosing, not the app's drawings. Run: python3 docs/tools/make_sticker_ideas.py out.svg"""
import math, sys

INK, WATTLE, PAPER = "#3A2A20", "#F4BE2C", "#F1EBDD"
FOILS = {
    "rainbow": ["#F9C6D8", "#FBE9A6", "#B9F0D2", "#B5D8FA", "#DCC3F7"],
    "sea": ["#B5F0E4", "#8FD3F4", "#C2C7FA", "#A8EDD0"],
    "sunset": ["#FFD3A5", "#FD9BB0", "#F7B2E0", "#FFE29A"],
    "pearl": ["#FFFFFF", "#F3E3EE", "#E2EEF9", "#FBF3E0"],
    "gold": ["#FBE59A", "#F4BE2C", "#FFF1C2", "#E9A917"],
    "night": ["#7C83D9", "#B79BE8", "#8FD3F4", "#F7B2E0"],
}

def poly(points):
    return "M" + "L".join(f"{x:.1f} {y:.1f}" for x, y in points) + "Z"

def lobes(n, r_in, r_out, turn=-90, steps=180):
    """A round shape with n soft bumps."""
    return poly([(50 + (r_in + (r_out - r_in) * (0.5 + 0.5 * math.cos(n * a))) * math.cos(a + math.radians(turn)),
                  50 + (r_in + (r_out - r_in) * (0.5 + 0.5 * math.cos(n * a))) * math.sin(a + math.radians(turn)))
                 for a in (2 * math.pi * i / steps for i in range(steps))])

SHAPES = {
    "egg": "M50 12C70 12 84 38 84 58C84 78 69 90 50 90C31 90 16 78 16 58C16 38 30 12 50 12Z",
    "rosette": lobes(10, 34, 39),
    "sun": lobes(8, 30, 40),
    "flower": lobes(6, 31, 40),
    "quatrefoil": "M30.5 30.5A19.6 19.6 0 0 1 69.5 30.5A19.6 19.6 0 0 1 69.5 69.5A19.6 19.6 0 0 1 30.5 69.5A19.6 19.6 0 0 1 30.5 30.5Z",
    "tooth": "M30 16C38 12 44 18 50 18C56 18 62 12 70 16C84 22 86 40 80 54C76 64 76 78 70 86C64 92 60 84 58 74C56 66 54 62 50 62C46 62 44 66 42 74C40 84 36 92 30 86C24 78 24 64 20 54C14 40 16 22 30 16Z",
    "bubble": "M30 16H70C82 16 90 24 90 36V52C90 64 82 72 70 72H52L36 88C33 91 30 89 30 85V72C18 72 10 64 10 52V36C10 24 18 16 30 16Z",
    "drop": "M50 10C54 10 82 44 82 62C82 78 68 90 50 90C32 90 18 78 18 62C18 44 46 10 50 10Z",
    "cloud": "M28 76C16 76 8 68 8 58C8 49 14 42 23 40C25 27 36 18 49 18C60 18 70 25 74 35C85 35 93 44 93 55C93 67 84 76 72 76Z",
    "heart": "M50 88C46 88 12 64 12 38C12 24 22 14 34 14C41 14 47 18 50 23C53 18 59 14 66 14C78 14 88 24 88 38C88 64 54 88 50 88Z",
    "arch": "M14 84V52C14 30 30 14 50 14C70 14 86 30 86 52V84C86 87 84 88 82 88H18C16 88 14 87 14 84Z",
    "bean": "M36 14C54 10 60 26 70 34C82 44 90 54 86 68C82 84 64 90 46 88C26 86 12 74 12 54C12 36 20 18 36 14Z",
    "apple": "M50 26C56 18 70 18 78 26C90 38 88 62 78 78C72 88 62 92 50 86C38 92 28 88 22 78C12 62 10 38 22 26C30 18 44 18 50 26Z",
    "tag": "M26 14H74C81 14 86 19 86 26V74C86 81 81 86 74 86H26C19 86 14 81 14 74V26C14 19 19 14 26 14Z",
}

def ink(d, fill="none", w=4.2):
    return f'<path d="{d}" fill="{fill}" stroke="{INK}" stroke-width="{w}" stroke-linecap="round" stroke-linejoin="round"/>'

def spark(x, y, r, fill=WATTLE, w=3.4):
    k = r * 0.3
    d = f"M{x} {y-r}Q{x+k} {y-k} {x+r} {y}Q{x+k} {y+k} {x} {y+r}Q{x-k} {y+k} {x-r} {y}Q{x-k} {y-k} {x} {y-r}Z"
    return ink(d, fill, w)

PICTURES = {
    "hatched": ink("M34 54C34 44 41 34 50 34C59 34 66 44 66 54", WATTLE) + ink("M30 54L38 60L44 53L50 60L56 53L62 60L70 54C70 68 62 74 50 74C38 74 30 68 30 54Z", "#FFF8E8") + spark(72, 36, 6),
    "cake": ink("M34 54H66V70C66 72 64 74 62 74H38C36 74 34 72 34 70Z", "#FFF8E8") + ink("M34 60C38 64 42 56 46 60S54 64 58 60S64 58 66 60") + ink("M50 54V42") + ink("M50 40C47 37 49 33 50 31C51 33 53 37 50 40Z", WATTLE, 3),
    "eyes": ink("M34 50C36 44 44 44 46 50") + ink("M54 50C56 44 64 44 66 50") + f'<ellipse cx="33" cy="60" rx="5" ry="3.4" fill="#F29C9C" opacity=".8"/><ellipse cx="67" cy="60" rx="5" ry="3.4" fill="#F29C9C" opacity=".8"/>',
    "spark": spark(48, 52, 15) + spark(68, 36, 5, INK, 2) + spark(70, 64, 3.5, INK, 2),
    "tooth-spark": spark(50, 38, 9),
    "feet": ink("M36 44C36 38 44 38 44 46C44 54 42 60 39 60C35 60 36 52 36 44Z", WATTLE) + ink("M56 52C56 46 64 46 64 54C64 62 62 68 59 68C55 68 56 60 56 52Z", WATTLE) + "".join(f'<circle cx="{x}" cy="{y}" r="2.3" fill="{INK}"/>' for x, y in [(35, 34), (40, 32), (45, 34), (55, 42), (60, 40), (65, 42)]),
    "word": "".join(f'<circle cx="{x}" cy="44" r="4.6" fill="{WATTLE}" stroke="{INK}" stroke-width="3.6"/>' for x in (34, 50, 66)),
    "duck": ink("M40 54C40 46 46 42 52 44C58 46 58 54 54 56H66C66 66 60 70 52 70H44C36 70 34 62 40 54Z", WATTLE) + ink("M58 49H64", w=3.6) + f'<circle cx="50" cy="50" r="1.8" fill="{INK}"/>' + ink("M30 78C35 74 40 82 45 78S55 74 60 78S68 80 70 78", w=3.4),
    "moon": ink("M56 30C46 32 40 40 40 50C40 62 50 70 62 68C54 66 50 58 50 50C50 42 52 34 56 30Z", WATTLE) + spark(66, 40, 5, INK, 2),
    "puggle": f'<circle cx="50" cy="48" r="20" fill="#8A5A3C" stroke="{INK}" stroke-width="4"/><ellipse cx="50" cy="58" rx="12" ry="6.5" fill="#6F8296" stroke="{INK}" stroke-width="3.4"/><circle cx="42" cy="46" r="2.4" fill="{INK}"/><circle cx="58" cy="46" r="2.4" fill="{INK}"/>',
    "roll": ink("M30 62C30 44 44 34 58 38C68 41 72 52 68 60") + ink("M60 58L68 61L71 52") + f'<circle cx="46" cy="60" r="7" fill="{WATTLE}" stroke="{INK}" stroke-width="4"/>',
    "rays": f'<circle cx="50" cy="50" r="13" fill="{WATTLE}" stroke="{INK}" stroke-width="4.2"/>',
    "spoon": ink("M32 52H68C68 64 60 70 50 70C40 70 32 64 32 52Z", "#FFF8E8") + ink("M38 52C40 44 60 44 62 52", WATTLE) + ink("M58 46L68 32"),
    "scissors": f'<circle cx="38" cy="64" r="7" fill="{WATTLE}" stroke="{INK}" stroke-width="4"/><circle cx="62" cy="64" r="7" fill="{WATTLE}" stroke="{INK}" stroke-width="4"/>' + ink("M42 58L62 30") + ink("M58 58L38 30"),
}

# name, shape, foil, picture, finish note
IDEAS = [
    ("The day they were born", "egg", "night", "hatched", "cosmos"),
    ("A birthday", "rosette", "sunset", "cake", "cosmos"),
    ("First smile", "heart", "sunset", "eyes", "holo"),
    ("First tooth", "tooth", "pearl", "tooth-spark", "glitter"),
    ("First steps", "bean", "sea", "feet", "holo"),
    ("First word", "bubble", "rainbow", "word", "holo"),
    ("First bath or swim", "drop", "sea", "duck", "glitter"),
    ("Slept through", "cloud", "night", "moon", "glitter"),
    ("Rolled, sat, crawled", "arch", "rainbow", "roll", "holo"),
    ("First food", "apple", "gold", "spoon", "glitter"),
    ("First haircut", "tag", "pearl", "scissors", "glitter"),
    ("Potty day", "sun", "gold", "rays", "holo"),
    ("Card filled", "flower", "rainbow", "puggle", "holo"),
    ("Anything else", "quatrefoil", "rainbow", "spark", "holo"),
]

def sticker(x, y, s, shape, foil, picture, n):
    d, k = SHAPES[shape], s / 100
    stops = FOILS[foil]
    grad = f'<linearGradient id="g{n}" x1="0" y1="0" x2="1" y2="1">' + "".join(
        f'<stop offset="{i/(len(stops)-1):.2f}" stop-color="{c}"/>' for i, c in enumerate(stops)) + "</linearGradient>"
    return (f'<g transform="translate({x} {y}) scale({k})"><defs>{grad}<clipPath id="c{n}"><path d="{d}"/></clipPath></defs>'
            f'<path d="{d}" fill="#000" stroke="#000" stroke-width="13" stroke-linejoin="round" opacity=".16" transform="translate(0 2.5)"/>'
            f'<path d="{d}" fill="#fff" stroke="#fff" stroke-width="13" stroke-linejoin="round"/>'
            f'<path d="{d}" fill="url(#g{n})"/>'
            f'<rect x="0" y="0" width="100" height="60" fill="url(#lit)" clip-path="url(#c{n})"/>'
            f'{PICTURES[picture]}</g>')

cols, cell, top, side = 4, 300, 150, 1280
rows = math.ceil(len(IDEAS) / cols)
out = [f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {side} {side}" width="{side}" height="{side}">',
       f'<rect width="{side}" height="{side}" fill="{PAPER}"/>',
       '<defs><linearGradient id="lit" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#fff" stop-opacity=".45"/><stop offset="1" stop-color="#fff" stop-opacity="0"/></linearGradient></defs>',
       f'<text x="50" y="76" font-family="-apple-system, Helvetica" font-size="38" font-weight="700" fill="{INK}">Sticker ideas: a shape and a picture for each moment</text>',
       f'<text x="50" y="116" font-family="-apple-system, Helvetica" font-size="22" fill="{INK}" opacity=".7">Sketches for choosing. Foil is shown flat here; the finish each would take is under its name.</text>']
for i, (name, shape, foil, picture, finish) in enumerate(IDEAS):
    cx, cy = 40 + (i % cols) * cell, top + (i // cols) * 280
    out.append(sticker(cx + 60, cy, 180, shape, foil, picture, i))
    out.append(f'<text x="{cx+150}" y="{cy+214}" text-anchor="middle" font-family="-apple-system, Helvetica" font-size="22" font-weight="600" fill="{INK}">{i+1}. {name}</text>')
    out.append(f'<text x="{cx+150}" y="{cy+242}" text-anchor="middle" font-family="-apple-system, Helvetica" font-size="18" fill="{INK}" opacity=".65">{shape}, {finish}</text>')
out.append("</svg>")
open(sys.argv[1], "w").write("\n".join(out))
