#!/usr/bin/env python3
"""Turns a rig file into an SVG that Rive's command-line tool can read, one group per part.

    python3 app/tools/rig_to_rive.py puggle design/rive/puggle/puggle.svg

Each part becomes a group placed at its pivot, holding its own drawing and then its child parts, so a
turn or a stretch of the group in Rive behaves as it does in the app. Only the parts of the everyday
face are written, with the extra face shapes named in EXTRA, which start hidden.
The trial of 29 November 2026; see docs/rive-review.md.
"""
import json
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
EXTRA = ["eyes-closed", "eyes-happy", "brow-left", "brow-right"]


def shown(part, face):
    for condition in (part.get("when") or "").split("&"):
        if not condition:
            continue
        key, values = condition.split("=")
        if face.get(key) not in values.split("|"):
            return False
    return True


def paint(shape):
    out = []
    out.append(f'fill="{shape["fill"]}"' if shape.get("fill") else 'fill="none"')
    if shape.get("stroke"):
        out.append(f'stroke="{shape.get("tint") or shape["stroke"]}" stroke-width="{shape.get("width", 1)}"')
        out.append(f'stroke-linejoin="round" stroke-linecap="{"round" if shape.get("cap") == "round" else "butt"}"')
    return " ".join(out)


def draw(shape):
    kind = shape["kind"]
    turn = ""
    if shape.get("rotate") and "x" in shape:
        turn = f' transform="rotate({shape["rotate"]} {shape["x"]} {shape["y"]})"'
    if kind == "ellipse":
        return f'<ellipse cx="{shape["x"]}" cy="{shape["y"]}" rx="{shape["rx"]}" ry="{shape["ry"]}" {paint(shape)}{turn}/>'
    if kind == "rect":
        return (f'<rect x="{shape["x"]}" y="{shape["y"]}" width="{shape["w"]}" height="{shape["h"]}" '
                f'rx="{shape.get("r", 0)}" {paint(shape)}{turn}/>')
    return f'<path d="{shape["d"]}" {paint(shape)}{turn}/>'


def main(name, out):
    rig = json.loads((ROOT / f"app/Puggle/Resources/Rigs/{name}.rig.json").read_text())
    face = rig.get("face", {})
    parts = [p for p in rig["parts"] if shown(p, face) or p["id"] in EXTRA]
    children = {}
    for part in parts:
        children.setdefault(part.get("parent"), []).append(part)

    def group(part, parent_pivot, depth):
        pad = "  " * depth
        px, py = part["pivot"]
        hidden = ' opacity="0"' if part["id"] in EXTRA else ""
        lines = [f'{pad}<g id="{part["id"]}" transform="translate({px - parent_pivot[0]} {py - parent_pivot[1]})"{hidden}>']
        if part["shapes"]:
            lines.append(f'{pad}  <g id="{part["id"]}-art" transform="translate({-px} {-py})">')
            lines += [f"{pad}    {draw(s)}" for s in part["shapes"]]
            lines.append(f"{pad}  </g>")
        for child in children.get(part["id"], []):
            lines += group(child, (px, py), depth + 1)
        lines.append(f"{pad}</g>")
        return lines

    width, height = rig["size"]
    lines = [f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {width} {height}" width="{width}" height="{height}">']
    for part in children.get(None, []):
        lines += group(part, (0, 0), 1)
    lines.append("</svg>")
    Path(out).write_text("\n".join(lines) + "\n")
    print(f"{len(parts)} parts written to {out}")


if __name__ == "__main__":
    main(sys.argv[1], sys.argv[2])
