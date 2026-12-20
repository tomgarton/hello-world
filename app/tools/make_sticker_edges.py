#!/usr/bin/env python3
"""The white edge of each sticker shape, the same width all the way round.

The face of a sticker is its shape drawn at 86% of the frame. The edge used to be the same shape at
100%, which is wide at the tips of a lobe and thin in the notches between lobes. This writes
`edge-<name>.imageset` for every `shape-<name>.imageset`: the face with a round line drawn round it,
so the edge is the face grown by the same distance everywhere.

Run from `app/`:  python3 tools/make_sticker_edges.py
"""
import json, pathlib, re

ASSETS = pathlib.Path("Puggle/Resources/Assets.xcassets")
FACE = 0.86      # the face's size in the frame, as StickerView draws it
EDGE = 1.3       # the edge's width, in the 24-unit frame

for folder in sorted(ASSETS.glob("shape-*.imageset")):
    name = folder.name[len("shape-"):-len(".imageset")]
    d = re.search(r' d="([^"]+)"', (folder / f"shape-{name}.svg").read_text()).group(1)
    out = ASSETS / f"edge-{name}.imageset"
    out.mkdir(exist_ok=True)
    width = 2 * EDGE / FACE
    (out / f"edge-{name}.svg").write_text(
        '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" width="24" height="24">'
        f'<g transform="translate(12 12) scale({FACE}) translate(-12 -12)">'
        f'<path d="{d}" fill="#000" stroke="#000" stroke-width="{width:.3f}" stroke-linejoin="round"/>'
        '</g></svg>\n')
    (out / "Contents.json").write_text(json.dumps({
        "images": [{"idiom": "universal", "filename": f"edge-{name}.svg"}],
        "info": {"author": "xcode", "version": 1},
        "properties": {"preserves-vector-representation": True, "template-rendering-intent": "template"},
    }, indent=2) + "\n")
    print("edge-" + name)
