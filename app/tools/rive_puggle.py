#!/usr/bin/env python3
"""Builds the Rive trial of Puggle from her rig file (29 November 2026; see docs/rive-review.md).

    python3 app/tools/rive_puggle.py          # writes design/rive/puggle/scene.rml

Needs Rive's command-line tool on the PATH (`rive`). The steps:
  1. rig_to_rive.py writes her everyday drawing as an SVG, one group per part.
  2. `rive svg` turns that into Rive's text format: a node per part, placed at its pivot.
  3. This script adds what the code rig cannot do, and the movement:
       - a two-bone tail whose outline bends (the path is skinned to the bones);
       - a blink that closes the eyes by squashing them, not by swapping the drawing;
       - an idle loop (breathing, tail sway) and a greet, both with eased curves;
       - a state machine: idle, greet on the "greet" trigger (a tap anywhere fires it), a blink layer.
The rig file stays the one source. scene.rml is written afresh each time; do not edit it by hand.
"""
import math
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
        self.next = 100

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
    ids = Ids()

    # Every part's node gets an id, so a timeline can name it.
    parents = {child: parent for parent in artboard.iter() for child in parent}
    node = {}
    for element in artboard.iter("Node"):
        name = element.get("name", "")
        if name and name != "Transform" and not name.endswith("-art"):
            element.set("id", ids.new())
            node[name] = element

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
    idle = timeline("idle", 432, True, {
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
    })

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

    # Greet: the body goes first, then the head, the arm, the forearm, and last the flower, hair and tail.
    # Each part goes a little past where it is going and comes back, so nothing stops dead.
    greet = timeline("greet", 120, False, {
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

    # ---- The state machine.
    machine = ET.SubElement(artboard, "StateMachine", name="Mood", id=ids.new())
    trigger = ET.SubElement(machine, "StateMachineTrigger", name="greet", id=ids.new())
    listener = ET.SubElement(machine, "StateMachineListenerSingle", targetId=hit.get("id"),
                             listenerTypeValue="click", name="tap")
    ET.SubElement(listener, "ListenerTriggerChange", inputId=trigger.get("id"))

    body_layer = ET.SubElement(machine, "StateMachineLayer", name="body", id=ids.new())
    idle_state, greet_state = ids.new(), ids.new()
    entry = ET.SubElement(body_layer, "EntryState")
    ET.SubElement(entry, "StateTransition", stateToId=idle_state)
    resting = ET.SubElement(body_layer, "AnimationState", animationId=idle.get("id"), id=idle_state)
    to_greet = ET.SubElement(resting, "StateTransition", stateToId=greet_state, duration="180", interpolationType="cubic")
    ET.SubElement(to_greet, "TransitionTriggerCondition", inputId=trigger.get("id"))
    ET.SubElement(to_greet, "CubicEaseInterpolator", x1="0.42", y1="0", x2="0.58", y2="1")
    greeting = ET.SubElement(body_layer, "AnimationState", animationId=greet.get("id"), id=greet_state)
    to_idle = ET.SubElement(greeting, "StateTransition", stateToId=idle_state, duration="380", interpolationType="cubic",
                            enableExitTime="true", exitTimeIsPercetange="true", exitTime="100")
    ET.SubElement(to_idle, "CubicEaseInterpolator", x1="0.42", y1="0", x2="0.58", y2="1")

    blink_layer = ET.SubElement(machine, "StateMachineLayer", name="blink", id=ids.new())
    blink_state = ids.new()
    entry = ET.SubElement(blink_layer, "EntryState")
    ET.SubElement(entry, "StateTransition", stateToId=blink_state)
    ET.SubElement(blink_layer, "AnimationState", animationId=blink.get("id"), id=blink_state)

    artboard.set("defaultStateMachineId", machine.get("id"))
    ET.indent(tree, space="    ")
    tree.write(OUT / "scene.rml", encoding="unicode")
    print(f"Wrote {OUT / 'scene.rml'}")


if __name__ == "__main__":
    main()
