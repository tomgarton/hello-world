#!/usr/bin/env python3
"""Builds the Rive trial of Puggle from her rig file (29 November 2026; see docs/rive-review.md).

    python3 app/tools/rive_puggle.py          # writes design/rive/puggle/scene.rml

Needs Rive's command-line tool on the PATH (`rive`). The steps:
  1. rig_to_rive.py writes her everyday drawing as an SVG, one group per part.
  2. `rive svg` turns that into Rive's text format: a node per part, placed at its pivot.
  3. This script adds what the code rig cannot do, and the movement:
       - a two-bone tail whose outline bends (the path is skinned to the bones);
       - a blink that closes the eyes by squashing them, not by swapping the drawing;
       - an idle loop (breathing, tail sway) and three greets, all with eased curves;
       - a "sleepy" dial from 0 to 100 that mixes the idle with a drowsy one, eyelids included;
       - a walk on the spot, played while the "walking" input is on;
       - a state machine: idle, a blink layer, and three triggers: "greet-soft" (quiet, for night and repeats),
         "greet" (everyday) and "greet-bold" (a hop, for the first opening of the day and big moments).
The rig file stays the one source. scene.rml is written afresh each time; do not edit it by hand.
"""
import math
import os
import subprocess
import sys
import xml.etree.ElementTree as ET
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "design/rive/puggle"
FPS = 60

EASES = {
    "io": (0.42, 0, 0.58, 1),       # ease in and out
    "out": (0, 0, 0.58, 1),         # ease out
    "in": (0.42, 0, 1, 1),          # ease in
    "back": (0.34, 1.56, 0.64, 1),  # overshoot, then settle
}


class Ids:
    def __init__(self):
        self.next = 1000  # clear of the ids the converter gives out

    def new(self):
        self.next += 1
        return f"0:{self.next}"


def deg(value):
    return value * math.pi / 180


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    svg = OUT / "puggle.svg"
    subprocess.run([sys.executable, str(ROOT / "app/tools/rig_to_rive.py"), "puggle", str(svg)], check=True)
    raw = OUT / "build/converted.rml"
    raw.parent.mkdir(exist_ok=True)
    subprocess.run(["rive", "svg", str(svg), f"--out={raw}", "--artboard=Puggle", "--force", "--quiet"], check=True)

    tree = ET.parse(raw)
    root = tree.getroot()
    artboard = root.find("Artboard")
    artboard.set("id", "0:1")  # the converter picks one that can clash with ours
    ids = Ids()

    # Every part's node gets an id, so a timeline can name it.
    parents = {child: parent for parent in artboard.iter() for child in parent}
    node = {}
    for element in artboard.iter("Node"):
        name = element.get("name", "")
        if name and name != "Transform" and not name.endswith("-art"):
            element.set("id", ids.new())
            node[name] = element

    # Her head is wide and her arms are short, so a raised hand hides behind it. A second copy of the waving
    # arm sits in front of the head, unseen until a move swaps to it.
    import copy
    front = copy.deepcopy(node["arm-right"])
    for element in front.iter("Node"):
        if element.get("id"):
            element.set("name", element.get("name") + "-front")
            element.set("id", ids.new())
            node[element.get("name")] = element
    front.set("opacity", "0")
    upper = parents[node["arm-right"]]
    upper.insert(list(upper).index(node["head"]), front)  # earlier in the list draws in front
    parents = {child: parent for parent in artboard.iter() for child in parent}

    def world(element):
        x = y = 0.0
        while element is not None and element.tag != "Artboard":
            x += float(element.get("x", 0))
            y += float(element.get("y", 0))
            element = parents.get(element)
        return x, y

    # ---- The tail bends: two bones from its root to its tip, and its outline skinned to them.
    tail = node["tail"]
    base = world(tail)
    joint = (194.0, 221.0)
    tip = (222.0, 210.0)
    first = math.atan2(joint[1] - base[1], joint[0] - base[0])
    second = math.atan2(tip[1] - joint[1], tip[0] - joint[0])
    bone1 = ET.SubElement(tail, "RootBone", x="0", y="0", length=f"{math.dist(base, joint):.3f}",
                          rotation=f"{first:.5f}", name="tail-bone-1", id=ids.new())
    bone2 = ET.SubElement(bone1, "Bone", length=f"{math.dist(joint, tip):.3f}",
                          rotation=f"{second - first:.5f}", name="tail-bone-2", id=ids.new())

    def tendon(skin, bone, at, angle, name):
        ET.SubElement(skin, "Tendon", boneId=bone.get("id"), name=name,
                      xx=f"{math.cos(angle):.6f}", xy=f"{math.sin(angle):.6f}",
                      yx=f"{-math.sin(angle):.6f}", yy=f"{math.cos(angle):.6f}",
                      tx=f"{at[0]:.3f}", ty=f"{at[1]:.3f}")

    length = math.dist(base, tip)
    for shape in tail.iter("Shape"):
        sx, sy = world(shape)
        for path in shape.findall("PointsPath"):
            for vertex in list(path):
                # How far along the tail this point sits decides how much of each bone moves it.
                vx, vy = sx + float(vertex.get("x")), sy + float(vertex.get("y"))
                along = ((vx - base[0]) * (tip[0] - base[0]) + (vy - base[1]) * (tip[1] - base[1])) / length ** 2
                t = min(max((along - 0.2) / 0.55, 0), 1)
                far = round(255 * t * t * (3 - 2 * t))
                packed = str((255 - far) | (far << 8))
                ET.SubElement(vertex, "CubicWeight", values=packed, indices="513",
                              inValues=packed, inIndices="513", outValues=packed, outIndices="513")
            skin = ET.SubElement(path, "Skin", tx=f"{sx:.3f}", ty=f"{sy:.3f}", name="Skin")
            tendon(skin, bone1, base, first, "root")
            tendon(skin, bone2, joint, second, "tip")

    # ---- A tap anywhere fires the greet, for trying it in the preview window.
    hit = ET.SubElement(artboard, "Shape", x="120", y="150", name="tap", id=ids.new())
    ET.SubElement(hit, "Rectangle", width="240", height="300", originX="0.5", originY="0.5", name="Path")
    fill = ET.SubElement(hit, "Fill", name="Fill")
    ET.SubElement(fill, "SolidColor", colorValue="00000000", name="Color")

    # ---- Timelines.
    def timeline(name, frames, loop, tracks):
        animation = ET.SubElement(artboard, "LinearAnimation", name=name, duration=str(frames), fps=str(FPS),
                                  loopValue="loop" if loop else "oneShot", id=ids.new())
        for target, properties in tracks.items():
            element = target if isinstance(target, ET.Element) else node[target]
            keyed = ET.SubElement(animation, "KeyedObject", objectId=element.get("id"))
            for prop, keys in properties.items():
                start = float(element.get(prop, 1 if prop in ("scaleX", "scaleY", "opacity") else 0))
                track = ET.SubElement(keyed, "KeyedProperty", property=prop)
                for frame, value, ease in keys:
                    # x, y and rotation are written as a change from where the part was drawn.
                    absolute = value if prop in ("scaleX", "scaleY", "opacity") else start + value
                    kind = {"hold": "hold", "lin": "linear"}.get(ease, "cubic")
                    key = ET.SubElement(track, "KeyFrameDouble", frame=str(frame), value=f"{absolute:.5f}",
                                        interpolationType=kind)
                    if kind == "cubic":
                        x1, y1, x2, y2 = EASES[ease]
                        ET.SubElement(key, "CubicEaseInterpolator", x1=str(x1), y1=str(y1), x2=str(x2), y2=str(y2))
        return animation

    # Idle: two breaths long, so the small things in it do not repeat too soon. Nothing starts or stops with
    # anything else: the eyes go before the head, the flower and the flick of hair come after it.
    idle_tracks = {
        "body": {"x": [(0, 0, "io"), (150, 1.2, "io"), (330, -1.0, "io"), (432, 0, "io")],
                 "rotation": [(0, 0, "io"), (156, deg(0.6), "io"), (336, deg(-0.5), "io"), (432, 0, "io")]},
        "upper": {"scaleY": [(0, 1, "io"), (108, 1.018, "io"), (216, 1, "io"), (324, 1.018, "io"), (432, 1, "io")],
                  "scaleX": [(0, 1, "io"), (108, 0.994, "io"), (216, 1, "io"), (324, 0.994, "io"), (432, 1, "io")]},
        "arm-left": {"rotation": [(0, 0, "io"), (116, deg(0.9), "io"), (224, 0, "io"), (332, deg(0.9), "io"), (432, 0, "io")]},
        "arm-right": {"rotation": [(0, 0, "io"), (116, deg(-0.9), "io"), (224, 0, "io"), (332, deg(-0.9), "io"), (432, 0, "io")]},
        "eye-left": {"x": [(0, 0, "hold"), (112, 0, "io"), (120, 1.6, "hold"), (192, 1.6, "io"), (200, 0, "hold")]},
        "eye-right": {"x": [(0, 0, "hold"), (112, 0, "io"), (120, 1.6, "hold"), (192, 1.6, "io"), (200, 0, "hold")]},
        "head": {"rotation": [(0, 0, "io"), (118, deg(-0.8), "io"), (136, deg(3.4), "io"), (146, deg(2.8), "hold"),
                              (200, deg(2.8), "io"), (218, deg(-0.5), "io"), (230, 0, "io"), (340, deg(-0.8), "io"),
                              (432, 0, "io")]},
        "clip": {"rotation": [(0, 0, "hold"), (124, 0, "io"), (142, deg(6), "io"), (154, deg(-2.5), "io"), (164, 0, "hold"),
                              (206, 0, "io"), (224, deg(-5), "io"), (236, deg(2), "io"), (246, 0, "hold")]},
        "lick": {"rotation": [(0, 0, "hold"), (126, 0, "io"), (144, deg(7), "io"), (156, deg(-3), "io"), (166, 0, "hold"),
                              (172, 0, "out"), (176, deg(-10), "io"), (184, deg(5), "io"), (192, 0, "hold"),
                              (208, 0, "io"), (226, deg(-6), "io"), (238, deg(2), "io"), (248, 0, "hold")]},
        bone1: {"rotation": [(0, deg(-3), "io"), (108, deg(3), "io"), (216, deg(-2), "io"), (324, deg(4), "io"),
                             (432, deg(-3), "io")]},
        # The tip follows the root a little late, so the tail curls as it sways.
        bone2: {"rotation": [(0, deg(-4), "io"), (22, deg(-7), "io"), (130, deg(7), "io"), (238, deg(-5), "io"),
                             (346, deg(8), "io"), (432, deg(-4), "io")]},
    }

    blink = timeline("blink", 252, True, {
        eye: {"scaleY": [(0, 1, "hold"), (228, 1, "in"), (233, 0.08, "out"), (245, 1, "hold"), (252, 1, "hold")]}
        for eye in ("eye-left", "eye-right")
    })

    # The wag dies away instead of stopping.
    wag1, wag2 = [(0, 0, "hold"), (10, 0, "io")], [(0, 0, "hold"), (14, 0, "io")]
    for beat, size in enumerate([1, 1, 1, 1, 0.8, 0.6, 0.35, 0.15]):
        side = 1 if beat % 2 == 0 else -1
        wag1.append((19 + beat * 10, deg(11 * side * size), "io"))
        wag2.append((23 + beat * 10, deg(20 * side * size), "io"))
    wag1.append((100, 0, "hold"))
    wag2.append((106, 0, "hold"))

    brow = lambda turn: {"opacity": [(0, 0, "hold"), (10, 0, "out"), (15, 1, "hold"), (84, 1, "in"), (94, 0, "hold")],
                         "y": [(0, 0, "hold"), (10, 0, "out"), (17, -5.2, "io"), (24, -4, "hold")],
                         "rotation": [(0, 0, "hold"), (10, 0, "out"), (17, deg(turn * 1.3), "io"), (24, deg(turn), "hold")]}
    eye_out = [(0, 1, "hold"), (33, 1, "lin"), (37, 0, "hold"), (80, 0, "lin"), (85, 1, "hold")]

    # The quiet greet (the first one made). Kept as "greet-soft"; the "greet-soft" trigger plays it.
    # The body goes first, then the head, the arm, the forearm, and last the flower, hair and tail.
    # Each part goes a little past where it is going and comes back, so nothing stops dead.
    soft = timeline("greet-soft", 120, False, {
        "body": {"y": [(0, 0, "out"), (6, 2, "out"), (15, -3.5, "io"), (24, 0.6, "io"), (32, 0, "hold")]},
        "upper": {"scaleY": [(0, 1, "out"), (6, 0.96, "out"), (15, 1.03, "io"), (23, 0.992, "io"), (31, 1, "hold")],
                  "scaleX": [(0, 1, "out"), (6, 1.025, "out"), (15, 0.985, "io"), (23, 1.004, "io"), (31, 1, "hold")]},
        "head": {"rotation": [(0, 0, "hold"), (3, 0, "out"), (9, deg(2), "io"), (20, deg(-6.5), "io"), (28, deg(-4.4), "io"),
                              (35, deg(-5), "io"), (44, deg(-4.2), "io"), (53, deg(-5.4), "io"), (62, deg(-4.4), "io"),
                              (70, deg(-5), "io"), (88, deg(1.2), "io"), (98, 0, "hold")]},
        "arm-right": {"rotation": [(0, 0, "hold"), (4, 0, "out"), (10, deg(8), "io"), (21, deg(-64), "io"),
                                   (28, deg(-56), "io"), (34, deg(-58), "io"), (43, deg(-55), "io"), (52, deg(-60), "io"),
                                   (61, deg(-56), "io"), (68, deg(-58), "io"), (87, deg(4), "io"), (97, 0, "hold")]},
        "forearm-right": {"rotation": [(0, 0, "hold"), (8, 0, "out"), (14, deg(7), "io"), (25, deg(-46), "io"),
                                       (34, deg(-6), "io"), (43, deg(-44), "io"), (52, deg(-8), "io"), (61, deg(-42), "io"),
                                       (72, deg(-20), "io"), (90, deg(6), "io"), (101, 0, "hold")]},
        "arm-left": {"rotation": [(0, 0, "hold"), (6, 0, "out"), (16, deg(5), "io"), (28, deg(-1.5), "io"), (38, 0, "hold")]},
        "clip": {"rotation": [(0, 0, "hold"), (6, 0, "out"), (14, deg(-7), "io"), (25, deg(9), "io"), (34, deg(-4), "io"),
                              (43, deg(2), "io"), (52, 0, "hold"), (74, 0, "io"), (92, deg(-6), "io"), (102, deg(3), "io"),
                              (112, 0, "hold")]},
        "lick": {"rotation": [(0, 0, "hold"), (7, 0, "out"), (15, deg(-9), "io"), (27, deg(11), "io"), (37, deg(-5), "io"),
                              (46, deg(2), "io"), (55, 0, "hold"), (75, 0, "io"), (94, deg(-8), "io"), (105, deg(3), "io"),
                              (115, 0, "hold")]},
        "brow-left": brow(-6),
        "brow-right": brow(6),
        # Her eyes close into the smile and open out of it: one shape gives way to the other.
        "eye-left": {"opacity": eye_out},
        "eye-right": {"opacity": eye_out},
        "eyes-happy": {"opacity": [(0, 0, "hold"), (33, 0, "lin"), (37, 1, "hold"), (80, 1, "lin"), (85, 0, "hold")],
                       "scaleY": [(0, 0.5, "hold"), (33, 0.5, "back"), (43, 1, "hold")]},
        "blush": {"scaleX": [(0, 1, "hold"), (35, 1, "back"), (45, 1.14, "hold"), (80, 1.14, "io"), (92, 1, "hold")],
                  "scaleY": [(0, 1, "hold"), (35, 1, "back"), (45, 1.14, "hold"), (80, 1.14, "io"), (92, 1, "hold")]},
        bone1: {"rotation": wag1},
        bone2: {"rotation": wag2},
    })

    # ---- The bold greet: a crouch, a hop with the arm thrown right up, a landing that squashes, three big
    # waves with the whole body swaying, then down. About three times the range of the quiet one.
    def planted(keys):
        """The top half drops by d and the legs shorten to match, so the feet stay on the ground."""
        return ({"y": [(f, d, e) for f, d, e in keys]},
                {"y": [(f, d, e) for f, d, e in keys], "scaleY": [(f, (28 - d) / 28, e) for f, d, e in keys]},
                {"scaleY": [(f, 28 / (28 - d), e) for f, d, e in keys]})

    upper_y, leg, foot = planted([(0, 0, "io"), (9, 7, "out"), (14, -3, "io"), (24, -2, "io"), (36, 0, "out"),
                                  (41, 8, "io"), (52, -1.5, "io"), (62, 0, "hold")])
    up = -20  # the tail lifts while she is pleased
    big1, big2 = [(0, 0, "hold"), (8, 0, "io")], [(0, 0, "hold"), (11, 0, "io")]
    sizes = [1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 0.8, 0.6, 0.4, 0.2]
    for beat, size in enumerate(sizes):
        side = 1 if beat % 2 == 0 else -1
        raised = up * min(1, (beat + 1) / 2) * (1 if beat < 10 else size)
        big1.append((16 + beat * 8, deg(raised + 15 * side * size), "io"))
        big2.append((19 + beat * 8, deg(30 * side * size), "io"))
    big1.append((134, 0, "hold"))
    big2.append((138, 0, "hold"))

    high = lambda turn: {"opacity": [(0, 0, "hold"), (3, 0, "out"), (8, 1, "hold"), (102, 1, "in"), (114, 0, "hold")],
                         "y": [(0, 0, "hold"), (3, 0, "out"), (14, -7.5, "io"), (24, -6, "hold")],
                         "rotation": [(0, 0, "hold"), (3, 0, "out"), (14, deg(turn * 1.3), "io"), (24, deg(turn), "hold")]}
    shut = [(0, 1, "hold"), (12, 1, "lin"), (16, 0, "hold"), (102, 0, "lin"), (107, 1, "hold")]
    glad = [(0, 1, "hold"), (12, 1, "back"), (24, 1.25, "hold"), (102, 1.25, "io"), (116, 1, "hold")]
    # Her arm rests 42 degrees out from straight down, so -75 is a little above level. The forearm swings from
    # out to the side to straight up; any further in and the hand covers her bill.
    wave = [(49, -70, -5), (58, -80, -52), (67, -70, -5), (76, -80, -52), (85, -70, -5), (94, -78, -44)]
    reach = [(0, 1, "hold"), (12, 1, "io"), (24, 1.18, "hold"), (98, 1.18, "io"), (118, 1, "hold")]

    bold = {
        "body": {"y": [(0, 0, "hold"), (10, 0, "out"), (24, -26, "in"), (36, 0, "hold"), (58, 0, "out"), (62, -3, "in"),
                       (67, 0, "hold"), (76, 0, "out"), (80, -3, "in"), (85, 0, "hold")],
                 "rotation": [(0, 0, "hold"), (10, 0, "io"), (24, deg(3), "io"), (40, deg(4), "io"), (49, deg(1), "io"),
                              (58, deg(4.5), "io"), (67, deg(1), "io"), (76, deg(4.5), "io"), (85, deg(1), "io"),
                              (94, deg(4), "io"), (114, deg(-1), "io"), (126, 0, "hold")]},
        "upper": {"y": upper_y["y"],
                  "scaleY": [(0, 1, "io"), (9, 0.9, "out"), (15, 1.09, "io"), (24, 1, "io"), (34, 1.06, "out"),
                             (41, 0.88, "io"), (52, 1.035, "io"), (62, 1, "hold")],
                  "scaleX": [(0, 1, "io"), (9, 1.07, "out"), (15, 0.94, "io"), (24, 1, "io"), (34, 0.96, "out"),
                             (41, 1.09, "io"), (52, 0.98, "io"), (62, 1, "hold")]},
        "leg-right": {**leg, "rotation": [(0, 0, "hold"), (11, 0, "out"), (22, deg(-14), "io"), (35, 0, "hold")]},
        "leg-left": {**leg, "rotation": [(0, 0, "hold"), (11, 0, "out"), (22, deg(14), "io"), (35, 0, "hold")]},
        "foot-right": {**foot, "rotation": [(0, 0, "hold"), (11, 0, "out"), (22, deg(-12), "io"), (35, 0, "hold")]},
        "foot-left": {**foot, "rotation": [(0, 0, "hold"), (11, 0, "out"), (22, deg(12), "io"), (35, 0, "hold")]},
        "dress": {"scaleX": [(0, 1, "hold"), (10, 1, "out"), (16, 0.96, "io"), (30, 1.08, "io"), (41, 1.12, "io"),
                             (52, 0.98, "io"), (62, 1, "hold")]},
        "head": {"rotation": [(0, 0, "io"), (9, deg(5), "io"), (22, deg(-12), "io"), (36, deg(-9), "out"), (42, deg(-3), "io"),
                              (52, deg(-11), "io"), (61, deg(-6), "io"), (70, deg(-11), "io"), (79, deg(-6), "io"),
                              (88, deg(-11), "io"), (98, deg(-8), "io"), (118, deg(2), "io"), (130, 0, "hold")],
                 "y": [(0, 0, "hold"), (10, 0, "out"), (14, 3, "io"), (24, -1, "io"), (36, 0, "out"), (43, 4, "io"),
                       (54, -1, "io"), (64, 0, "hold")]},
        "arm-right": {"rotation": [(0, 0, "hold"), (2, 0, "io"), (10, deg(22), "out"), (22, deg(-90), "io"),
                                   (30, deg(-70), "io"), (40, deg(-76), "io")]
                      + [(f, deg(a), "io") for f, a, _ in wave] + [(120, deg(8), "io"), (132, 0, "hold")],
                      # The arm grows a little as it comes forward, so the hand clears her cheek.
                      "scaleX": reach, "scaleY": reach},
        "forearm-right": {"rotation": [(0, 0, "hold"), (4, 0, "io"), (12, deg(20), "out"), (26, deg(-58), "io"),
                                       (36, deg(-14), "io"), (44, deg(-40), "io")]
                          + [(f + 4, deg(a), "io") for f, _, a in wave] + [(124, deg(10), "io"), (136, 0, "hold")]},
        "arm-left": {"rotation": [(0, 0, "hold"), (2, 0, "io"), (10, deg(-18), "out"), (22, deg(50), "io"), (36, deg(30), "out"),
                                  (42, deg(-8), "io"), (54, deg(16), "io"), (66, deg(8), "io"), (100, deg(8), "io"),
                                  (118, deg(-3), "io"), (128, 0, "hold")]},
        "forearm-left": {"rotation": [(0, 0, "hold"), (4, 0, "io"), (12, deg(-10), "out"), (25, deg(26), "io"),
                                      (40, deg(-14), "io"), (52, deg(8), "io"), (64, 0, "hold")]},
        "clip": {"rotation": [(0, 0, "hold"), (10, 0, "out"), (18, deg(-16), "io"), (28, deg(14), "io"), (38, deg(-12), "io"),
                              (46, deg(18), "io"), (56, deg(-8), "io"), (66, deg(4), "io"), (76, 0, "hold"),
                              (104, 0, "io"), (118, deg(-7), "io"), (128, deg(3), "io"), (138, 0, "hold")]},
        "lick": {"rotation": [(0, 0, "hold"), (11, 0, "out"), (20, deg(-22), "io"), (31, deg(18), "io"), (40, deg(-16), "io"),
                              (49, deg(24), "io"), (59, deg(-11), "io"), (69, deg(5), "io"), (79, 0, "hold"),
                              (105, 0, "io"), (120, deg(-10), "io"), (131, deg(4), "io"), (141, 0, "hold")]},
        "brow-left": high(-8),
        "brow-right": high(8),
        "eye-left": {"opacity": shut},
        "eye-right": {"opacity": shut},
        "eyes-happy": {"opacity": [(f, 1 - v, e) for f, v, e in shut],
                       "scaleY": [(0, 0.5, "hold"), (12, 0.5, "back"), (22, 1, "hold")]},
        "blush": {"scaleX": glad, "scaleY": glad},
        "bill": {"scaleX": [(f, 1 + (v - 1) * 0.3, e) for f, v, e in glad],
                 "scaleY": [(f, 1 + (v - 1) * 0.25, e) for f, v, e in glad]},
        bone1: {"rotation": big1},
        bone2: {"rotation": big2},
    }
    # The waving arm swaps to its copy in front of the head while it is out to the side, clear of her body.
    seen = [(0, 0, "hold"), (15, 1, "hold"), (113, 0, "hold")]
    for part in ("arm-right", "forearm-right"):
        bold[part + "-front"] = dict(bold[part])
    bold["arm-right-front"]["opacity"] = seen
    bold["arm-right"]["opacity"] = [(f, 1 - v, e) for f, v, e in seen]
    bold_greet = timeline("greet-bold", 150, False, bold)

    # ---- The everyday greet, between the two: no hop. She rises onto her toes, waves twice beside her cheek
    # and wags her tail. This is the one a plain "greet" plays.
    upper_y, leg, foot = planted([(0, 0, "io"), (7, 3, "out"), (17, -5, "io"), (28, 0, "io"), (45, 0, "out"), (49, -2, "in"),
                                  (54, 0, "hold"), (63, 0, "out"), (67, -2, "in"), (72, 0, "hold")])
    mid1, mid2 = [(0, 0, "hold"), (8, 0, "io")], [(0, 0, "hold"), (11, 0, "io")]
    for beat, size in enumerate([1, 1, 1, 1, 1, 1, 0.8, 0.6, 0.35, 0.15]):
        side = 1 if beat % 2 == 0 else -1
        mid1.append((16 + beat * 8, deg(-10 * min(1, (beat + 1) / 2) * size + 12 * side * size), "io"))
        mid2.append((19 + beat * 8, deg(24 * side * size), "io"))
    mid1.append((100, 0, "hold"))
    mid2.append((104, 0, "hold"))
    raised = lambda turn: {"opacity": [(0, 0, "hold"), (6, 0, "out"), (11, 1, "hold"), (76, 1, "in"), (88, 0, "hold")],
                           "y": [(0, 0, "hold"), (6, 0, "out"), (15, -6.2, "io"), (23, -5, "hold")],
                           "rotation": [(0, 0, "hold"), (6, 0, "out"), (15, deg(turn * 1.3), "io"), (23, deg(turn), "hold")]}
    shut = [(0, 1, "hold"), (18, 1, "lin"), (22, 0, "hold"), (76, 0, "lin"), (81, 1, "hold")]
    glad = [(0, 1, "hold"), (18, 1, "back"), (30, 1.17, "hold"), (76, 1.17, "io"), (90, 1, "hold")]
    wave = [(40, -70, -5), (49, -80, -50), (58, -70, -5), (67, -78, -44)]
    reach = [(0, 1, "hold"), (10, 1, "io"), (22, 1.18, "hold"), (70, 1.18, "io"), (90, 1, "hold")]
    everyday = {
        "body": {"rotation": [(0, 0, "hold"), (8, 0, "io"), (22, deg(2.5), "io"), (40, deg(0.8), "io"), (49, deg(3), "io"),
                              (58, deg(0.8), "io"), (67, deg(2.8), "io"), (86, deg(-0.6), "io"), (98, 0, "hold")]},
        "upper": {"y": upper_y["y"],
                  "scaleY": [(0, 1, "io"), (7, 0.95, "out"), (17, 1.045, "io"), (27, 0.99, "io"), (36, 1, "hold")],
                  "scaleX": [(0, 1, "io"), (7, 1.035, "out"), (17, 0.975, "io"), (27, 1.006, "io"), (36, 1, "hold")]},
        "leg-right": leg, "leg-left": leg, "foot-right": foot, "foot-left": foot,
        "head": {"rotation": [(0, 0, "hold"), (2, 0, "io"), (8, deg(3), "io"), (21, deg(-8.5), "io"), (30, deg(-6), "io"),
                              (43, deg(-5), "io"), (52, deg(-8), "io"), (61, deg(-5), "io"), (70, deg(-7.5), "io"),
                              (90, deg(1.5), "io"), (102, 0, "hold")]},
        "arm-right": {"rotation": [(0, 0, "hold"), (3, 0, "io"), (9, deg(12), "out"), (21, deg(-86), "io"), (30, deg(-72), "io")]
                      + [(f, deg(a), "io") for f, a, _ in wave] + [(92, deg(6), "io"), (104, 0, "hold")],
                      "scaleX": reach, "scaleY": reach},
        "forearm-right": {"rotation": [(0, 0, "hold"), (6, 0, "io"), (12, deg(12), "out"), (25, deg(-54), "io"),
                                       (34, deg(-16), "io")]
                          + [(f + 4, deg(a), "io") for f, _, a in wave] + [(96, deg(8), "io"), (108, 0, "hold")]},
        "arm-left": {"rotation": [(0, 0, "hold"), (4, 0, "io"), (10, deg(-6), "out"), (22, deg(16), "io"), (34, deg(7), "io"),
                                  (72, deg(7), "io"), (90, deg(-2), "io"), (100, 0, "hold")]},
        "clip": {"rotation": [(0, 0, "hold"), (8, 0, "out"), (16, deg(-10), "io"), (27, deg(12), "io"), (36, deg(-6), "io"),
                              (45, deg(3), "io"), (54, 0, "hold"), (76, 0, "io"), (92, deg(-6), "io"), (102, deg(3), "io"),
                              (110, 0, "hold")]},
        "lick": {"rotation": [(0, 0, "hold"), (9, 0, "out"), (18, deg(-14), "io"), (30, deg(15), "io"), (40, deg(-8), "io"),
                              (49, deg(4), "io"), (58, 0, "hold"), (77, 0, "io"), (94, deg(-8), "io"), (104, deg(3), "io"),
                              (110, 0, "hold")]},
        "brow-left": raised(-7),
        "brow-right": raised(7),
        "eye-left": {"opacity": shut},
        "eye-right": {"opacity": shut},
        "eyes-happy": {"opacity": [(f, 1 - v, e) for f, v, e in shut],
                       "scaleY": [(0, 0.5, "hold"), (18, 0.5, "back"), (28, 1, "hold")]},
        "blush": {"scaleX": glad, "scaleY": glad},
        "bill": {"scaleX": [(f, 1 + (v - 1) * 0.3, e) for f, v, e in glad],
                 "scaleY": [(f, 1 + (v - 1) * 0.25, e) for f, v, e in glad]},
        bone1: {"rotation": mid1},
        bone2: {"rotation": mid2},
    }
    seen = [(0, 0, "hold"), (14, 1, "hold"), (84, 0, "hold")]
    for part in ("arm-right", "forearm-right"):
        everyday[part + "-front"] = dict(everyday[part])
    everyday["arm-right-front"]["opacity"] = seen
    everyday["arm-right"]["opacity"] = [(f, 1 - v, e) for f, v, e in seen]
    greet = timeline("greet", 112, False, everyday)

    # ---- The walk: a waddle on the spot, two steps in two thirds of a second, going round until told to stop.
    # Every curve is one wave worked out for each second frame, so nothing holds or snaps and the loop has no
    # seam (Rive's checker warns about keys this close together; the late-running waves do not start on a turn, so
    # eased keys would hitch once a loop). Her weight goes over the standing foot, the other foot lifts, and the head, arms, flower, hair and tail follow a little late.
    STEP = 40
    walk_tracks = {}

    def curve(target, prop, fn):
        walk_tracks.setdefault(target, {})[prop] = [(f, fn(2 * math.pi * f / STEP), "lin") for f in range(0, STEP + 1, 2)]

    up = lambda p: max(0.0, math.sin(p)) ** 0.8                 # 0 to 1 while the left foot is off the ground
    drop = lambda p: 2 - 5 * (1 - math.cos(2 * p)) / 2        # hips: low as a foot lands, high as it passes
    curve("body", "x", lambda p: 3.2 * math.sin(p))
    curve("body", "rotation", lambda p: deg(4.6) * math.sin(p))
    curve("upper", "y", drop)
    curve("upper", "scaleY", lambda p: 1 + 0.02 * math.cos(2 * p - 0.9))
    curve("upper", "scaleX", lambda p: 1 - 0.012 * math.cos(2 * p - 0.9))
    for side, lifted in (("left", up), ("right", lambda p: up(p + math.pi))):
        turn = 1 if side == "left" else -1
        curve(f"leg-{side}", "y", drop)
        curve(f"leg-{side}", "scaleY", lambda p, lifted=lifted: (28 - drop(p) - 11 * lifted(p)) / 28)
        curve(f"leg-{side}", "rotation", lambda p, lifted=lifted, turn=turn: deg(6 * turn) * lifted(p))
        curve(f"foot-{side}", "scaleY", lambda p, lifted=lifted: 28 / (28 - drop(p) - 11 * lifted(p)))
        curve(f"foot-{side}", "rotation", lambda p, lifted=lifted, turn=turn: deg(15 * turn) * lifted(p))
    curve("head", "rotation", lambda p: deg(-4.2) * math.sin(p - 0.5))
    curve("head", "y", lambda p: 1.4 * math.cos(2 * p - 1.0))
    for side in ("left", "right"):
        curve(f"arm-{side}", "rotation", lambda p: deg(-14) * math.sin(p - 0.6))
        curve(f"forearm-{side}", "rotation", lambda p: deg(-11) * math.sin(p - 1.3))
    curve("dress", "scaleX", lambda p: 1 + 0.025 * math.cos(2 * p - 1.4))
    curve("clip", "rotation", lambda p: deg(8) * math.cos(2 * p - 1.3))
    curve("lick", "rotation", lambda p: deg(12) * math.cos(2 * p - 1.8))
    curve(bone1, "rotation", lambda p: deg(14) * math.sin(p - 0.9))
    curve(bone2, "rotation", lambda p: deg(24) * math.sin(p - 1.6))
    walk = timeline("walk", STEP, True, walk_tracks)

    # The idle names every part the walk moves, at rest, so she is left tidy whenever the walk stops.
    for target, properties in walk_tracks.items():
        for prop in properties:
            if prop not in idle_tracks.setdefault(target, {}):
                idle_tracks[target][prop] = [(0, 1 if prop in ("scaleX", "scaleY") else 0, "hold")]

    # ---- The drowsy idle, for the "sleepy" dial. Slumped, one slow breath, the tail low, and her head sinking
    # until she catches it. The dial mixes this with the idle, so it names the same parts.
    drowsy_y, drowsy_leg, drowsy_foot = planted([(0, 2.5, "io"), (216, 1.5, "io"), (432, 2.5, "io")])
    drowsy_tracks = {
        "body": {"x": [(0, -0.8, "io"), (216, 0.8, "io"), (432, -0.8, "io")],
                 "rotation": [(0, deg(1.2), "io"), (216, deg(1.8), "io"), (432, deg(1.2), "io")]},
        "upper": {"y": drowsy_y["y"],
                  "scaleY": [(0, 0.97, "io"), (200, 1.012, "io"), (432, 0.97, "io")],
                  "scaleX": [(0, 1.012, "io"), (200, 0.996, "io"), (432, 1.012, "io")]},
        "leg-left": drowsy_leg, "leg-right": drowsy_leg, "foot-left": drowsy_foot, "foot-right": drowsy_foot,
        "arm-left": {"rotation": [(0, deg(-5), "io"), (210, deg(-3.5), "io"), (432, deg(-5), "io")]},
        "arm-right": {"rotation": [(0, deg(5), "io"), (210, deg(3.5), "io"), (432, deg(5), "io")]},
        # The nod: down slowly, further, then a small start as she catches herself.
        "head": {"rotation": [(0, deg(6), "io"), (180, deg(9), "in"), (300, deg(13), "out"), (314, deg(3), "io"),
                              (336, deg(5), "io"), (432, deg(6), "io")],
                 "y": [(0, 4, "io"), (180, 6, "in"), (300, 10, "out"), (314, 1.5, "io"), (336, 3, "io"), (432, 4, "io")]},
        "clip": {"rotation": [(0, deg(3), "io"), (300, deg(6), "out"), (320, deg(-9), "io"), (338, deg(5), "io"),
                              (356, deg(1), "io"), (432, deg(3), "io")]},
        "lick": {"rotation": [(0, deg(4), "io"), (300, deg(8), "out"), (322, deg(-12), "io"), (342, deg(6), "io"),
                              (362, deg(2), "io"), (432, deg(4), "io")]},
        bone1: {"rotation": [(0, deg(7), "io"), (216, deg(10), "io"), (432, deg(7), "io")]},
        bone2: {"rotation": [(0, deg(9), "io"), (240, deg(14), "io"), (432, deg(9), "io")]},
    }
    for mine, other in ((idle_tracks, drowsy_tracks), (drowsy_tracks, idle_tracks)):
        for target, properties in other.items():
            for prop in properties:
                if prop not in mine.setdefault(target, {}):
                    mine[target][prop] = [(0, 1 if prop in ("scaleX", "scaleY") else 0, "hold")]
    idle = timeline("idle", 432, True, idle_tracks)
    drowsy = timeline("idle-drowsy", 432, True, drowsy_tracks)
    # Her eyes when drowsy: half shut, then shut for a second, then dragged open again.
    heavy = timeline("blink-drowsy", 252, True, {
        eye: {"scaleY": [(0, 0.55, "io"), (60, 0.5, "io"), (92, 0.08, "hold"), (150, 0.08, "io"), (178, 0.62, "io"),
                         (252, 0.55, "hold")]}
        for eye in ("eye-left", "eye-right")
    })

    # ---- The state machine. Three greets, each on its own trigger. The app picks one for the moment; a tap in
    # the preview window fires "greet", or the one named in PUGGLE_TAP when making a film.
    machine = ET.SubElement(artboard, "StateMachine", name="Mood", id=ids.new())
    body_layer = ET.SubElement(machine, "StateMachineLayer", name="body", id=ids.new())
    idle_state = ids.new()
    entry = ET.SubElement(body_layer, "EntryState")
    ET.SubElement(entry, "StateTransition", stateToId=idle_state)
    # Standing still is a mix of two idles, set by the "sleepy" dial: 0 is wide awake, 100 is nodding off.
    sleepy = ET.SubElement(machine, "StateMachineNumber", name="sleepy", id=ids.new(),
                           value=os.environ.get("PUGGLE_SLEEPY", "0"))
    resting = ET.SubElement(body_layer, "BlendState1DInput", inputId=sleepy.get("id"), id=idle_state)
    ET.SubElement(resting, "BlendAnimation1D", animationId=idle.get("id"), value="0")
    ET.SubElement(resting, "BlendAnimation1D", animationId=drowsy.get("id"), value="100")

    def ease(transition):
        ET.SubElement(transition, "CubicEaseInterpolator", x1="0.42", y1="0", x2="0.58", y2="1")

    triggers = {}
    for name, animation in (("greet", greet), ("greet-soft", soft), ("greet-bold", bold_greet)):
        triggers[name] = ET.SubElement(machine, "StateMachineTrigger", name=name, id=ids.new())
        state = ids.new()
        going = ET.SubElement(resting, "StateTransition", stateToId=state, duration="180", interpolationType="cubic")
        ET.SubElement(going, "TransitionTriggerCondition", inputId=triggers[name].get("id"))
        ease(going)
        playing = ET.SubElement(body_layer, "AnimationState", animationId=animation.get("id"), id=state)
        back = ET.SubElement(playing, "StateTransition", stateToId=idle_state, duration="380", interpolationType="cubic",
                             enableExitTime="true", exitTimeIsPercetange="true", exitTime="100")
        ease(back)
    # She walks while "walking" is on.
    walking = ET.SubElement(machine, "StateMachineBool", name="walking", id=ids.new())
    walk_state = ids.new()
    going = ET.SubElement(resting, "StateTransition", stateToId=walk_state, duration="220", interpolationType="cubic")
    ET.SubElement(going, "TransitionBoolCondition", inputId=walking.get("id"), opValue="equal")
    ease(going)
    stepping = ET.SubElement(body_layer, "AnimationState", animationId=walk.get("id"), id=walk_state)
    back = ET.SubElement(stepping, "StateTransition", stateToId=idle_state, duration="300", interpolationType="cubic")
    ET.SubElement(back, "TransitionBoolCondition", inputId=walking.get("id"), opValue="notEqual")
    ease(back)

    listener = ET.SubElement(machine, "StateMachineListenerSingle", targetId=hit.get("id"),
                             listenerTypeValue="click", name="tap")
    tap = os.environ.get("PUGGLE_TAP", "greet")
    if tap == "walk":
        ET.SubElement(listener, "ListenerBoolChange", inputId=walking.get("id"), value="1")
    else:
        ET.SubElement(listener, "ListenerTriggerChange", inputId=triggers[tap].get("id"))

    blink_layer = ET.SubElement(machine, "StateMachineLayer", name="blink", id=ids.new())
    blink_state = ids.new()
    entry = ET.SubElement(blink_layer, "EntryState")
    ET.SubElement(entry, "StateTransition", stateToId=blink_state)
    lids = ET.SubElement(blink_layer, "BlendState1DInput", inputId=sleepy.get("id"), id=blink_state)
    ET.SubElement(lids, "BlendAnimation1D", animationId=blink.get("id"), value="0")
    ET.SubElement(lids, "BlendAnimation1D", animationId=heavy.get("id"), value="100")

    artboard.set("defaultStateMachineId", machine.get("id"))
    ET.indent(tree, space="    ")
    tree.write(OUT / "scene.rml", encoding="unicode")
    print(f"Wrote {OUT / 'scene.rml'}")


if __name__ == "__main__":
    main()
