"""Draws the icons made after the main set, in the house style: the toothbrush and scissors for Looking after
(Tom, 20 November 2026), then a hairbrush, a stethoscope and the sample family's teddy bear (Tom, 6 December 2026).

Each icon is drawn once here, on the 24-point grid the other activity icons use: ink lines 2 wide with round
ends, and one touch of the wattle yellow. It is written out in the six versions the app reads, like the hand-made
ones beside it:
  icon-NAME           ink and yellow, with a dark-mode copy in the light line colour
  icon-NAME-plain     one colour, the yellow as a faint fill (menus, templated)
  icon-NAME-fill      the yellow parts alone, and icon-NAME-line the lines alone, for tinting separately
  icon-NAME-reg-*     the same at large sizes, with slightly finer lines
Run from app/:  python3 tools/make_care_icons.py
"""
import json, math, os

INK, INK_DARK, WATTLE = '#3A2A20', '#EBDDC4', '#F4BE2C'
HERE = os.path.dirname(os.path.abspath(__file__))
ASSETS = os.path.join(HERE, '..', 'Puggle', 'Resources', 'Assets.xcassets')


def turned(points, degrees, about=(12, 12)):
    a = math.radians(degrees)
    cx, cy = about
    return [(cx + (x - cx) * math.cos(a) - (y - cy) * math.sin(a), cy + (x - cx) * math.sin(a) + (y - cy) * math.cos(a))
            for x, y in points]


def path(commands, degrees=0):
    """Commands as (letter, points…), turned about the middle of the grid."""
    out = []
    for letter, *points in commands:
        if letter == 'Z':
            out.append('Z')
            continue
        moved = turned(points, degrees)
        out.append(letter + ' '.join(f'{x:.2f} {y:.2f}' for x, y in moved))
    return ''.join(out)


def circle(cx, cy, r):
    return f'M{cx - r:.2f} {cy:.2f}A{r} {r} 0 1 0 {cx + r:.2f} {cy:.2f}A{r} {r} 0 1 0 {cx - r:.2f} {cy:.2f}Z'


def fitted(commands, degrees, box=(2.2, 21.8)):
    """Turns a drawing and scales it to fill the grid, so a long thing laid on the diagonal uses all of it."""
    pts = [p for c in commands for p in c[1:]]
    moved = turned(pts, degrees)
    xs, ys = [x for x, _ in moved], [y for _, y in moved]
    k = (box[1] - box[0]) / max(max(xs) - min(xs), max(ys) - min(ys))
    ox = box[0] + ((box[1] - box[0]) - (max(xs) - min(xs)) * k) / 2 - min(xs) * k
    oy = box[0] + ((box[1] - box[0]) - (max(ys) - min(ys)) * k) / 2 - min(ys) * k
    return lambda shape: [(c[0], *[(ox + x * k, oy + y * k) for x, y in turned(c[1:], degrees)]) if len(c) > 1 else c for c in shape]


# The toothbrush, drawn lying flat with its head on the right, then laid on the diagonal: a long handle, a
# slimmer neck, a head with three tufts of bristles, and a curl of toothpaste above them in yellow.
BRUSH = [
    [('M', (5.2, 12.6)), ('L', (12.5, 13.1)), ('Q', (14.2, 13.2), (15.6, 11.8)), ('L', (24.4, 11.8)), ('Q', (26.6, 11.8), (26.6, 14)),
     ('L', (26.6, 16)), ('Q', (26.6, 18.2), (24.4, 18.2)), ('L', (15.6, 18.2)), ('Q', (14.2, 16.8), (12.5, 16.9)), ('L', (5.2, 17.4)),
     ('Q', (2.8, 17.4), (2.8, 15)), ('Q', (2.8, 12.6), (5.2, 12.6)), ('Z',)],
    [('M', (18.2, 11.8)), ('L', (18.2, 8.6)), ('M', (21.2, 11.8)), ('L', (21.2, 8.6)), ('M', (24.2, 11.8)), ('L', (24.2, 8.6))],
]
PASTE = [[('M', (17.6, 5)), ('Q', (19.2, 2.8), (21.2, 4.2)), ('Q', (23.2, 2.6), (25, 4.6)), ('Q', (26, 6), (24.6, 6.4)),
          ('L', (18.2, 6.4)), ('Q', (16.8, 6.2), (17.6, 5)), ('Z',)]]
place = fitted(BRUSH[0] + BRUSH[1] + PASTE[0], -35)
brush_lines = [path(place(shape)) for shape in BRUSH]
brush_yellow = [path(place(shape)) for shape in PASTE]

# Scissors of our own: two round finger loops on the left and gently curved blades crossing at a yellow pin,
# opening to the right. The pin is drawn over the blades, so it shows.
scissor_lines = [
    circle(5.4, 6.4, 2.8),
    circle(5.4, 17.6, 2.8),
    'M7.5 8.3Q10 10.6 12 12Q16.4 15 21.4 19.2',
    'M7.5 15.7Q10 13.4 12 12Q16.4 9 21.4 4.8',
]
scissor_yellow = [circle(12, 12, 1.7)]

# A hairbrush for a haircut, seen from the side and laid on the diagonal: the handle and head are one shape in
# yellow, the head has a flat face, and four bristles stand on it, pointing down as when brushing. Tom chose it
# on 6 December 2026 after several combs, which read as rakes at this line weight.
def flipped(shape):
    return [(c[0], *[(x, 30 - y) for x, y in c[1:]]) for c in shape]


brush_body = flipped([('M', (3.2, 12.8)), ('L', (11, 12.6)), ('Q', (12, 11.5), (13.5, 11.5)), ('L', (24.8, 11.5)),
                      ('Q', (26.6, 11.5), (26.3, 13.2)), ('C', (25.7, 16.6), (22.8, 19), (19, 19)),
                      ('C', (15.5, 19), (13, 17.3), (11.5, 16.2)), ('L', (3.2, 16.2)), ('Q', (1.5, 16.2), (1.5, 14.5)),
                      ('Q', (1.5, 12.8), (3.2, 12.8)), ('Z',)])
brush_bristles = flipped([c for x in (14.6, 17.8, 21, 24.2) for c in (('M', (x, 11.5)), ('L', (x, 7.4)))])
hair_place = fitted(brush_body + brush_bristles, -40)
hair_lines = [path(hair_place(brush_body)), path(hair_place(brush_bristles))]
hair_yellow = [path(hair_place(brush_body))]

# A stethoscope for the doctor: the two ear tubes meet in a loop, and one tube runs on to the chest piece, in yellow.
steth_lines = ['M4 3V8.5A5 5 0 0 0 14 8.5V3', 'M9 13.5V16A4.5 4.5 0 0 0 18 16V14.2', circle(18, 11.5, 2.7)]
steth_yellow = [circle(18, 11.5, 2.7)]

# The sample family's teddy bear: a round head, two ears tucked behind it, a muzzle in yellow, two eyes as small
# solid marks, and a nose that stays dark in dark mode, since it sits on the yellow. It is a toy's face, so the rule against faces on activity icons does not apply.
bear_lines = [circle(12, 13.5, 8), 'M5.08 9.48A3 3 0 1 1 8.86 6.14', 'M18.92 9.48A3 3 0 1 0 15.14 6.14']
bear_yellow = ['M8.4 16.4A3.6 2.8 0 1 0 15.6 16.4A3.6 2.8 0 1 0 8.4 16.4Z']
bear_marks = [circle(8.6, 11.6, 0.95), circle(15.4, 11.6, 0.95)]
bear_nose = ['M10.8 15.3A1.2 0.9 0 1 0 13.2 15.3A1.2 0.9 0 1 0 10.8 15.3Z']

# Ten for a family's own Looking after item (Tom, 6 December 2026), in place of Apple's symbols. The app keeps
# the names it has always saved ("sun.max", "figure.pool.swim") and shows these for them: see `CareItem.ownAssets`.
def sparkle(cx, cy, r):
    """A four-point sparkle, the brand's star: as in docs/tools/make_icons.py."""
    k = r * 0.12
    return (f'M{cx} {cy - r}C{cx + k} {cy - r * .45} {cx + r * .45} {cy - k} {cx + r} {cy}'
            f'C{cx + r * .45} {cy + k} {cx + k} {cy + r * .45} {cx} {cy + r}'
            f'C{cx - k} {cy + r * .45} {cx - r * .45} {cy + k} {cx - r} {cy}'
            f'C{cx - r * .45} {cy - k} {cx - k} {cy - r * .45} {cx} {cy - r}Z')


def rays(cx, cy, near, far, count=8):
    out = ''
    for i in range(count):
        a = math.radians(i * 360 / count)
        out += f'M{cx + near * math.cos(a):.2f} {cy + near * math.sin(a):.2f}L{cx + far * math.cos(a):.2f} {cy + far * math.sin(a):.2f}'
    return out


STAR = sparkle(12, 12, 10)
DROP = 'M12 2.5C15 6.5 18.5 10 18.5 14.5A6.5 6.5 0 0 1 5.5 14.5C5.5 10 9 6.5 12 2.5Z'
EYE = 'M2 12C4.8 7.6 8.2 5.5 12 5.5C15.8 5.5 19.2 7.6 22 12C19.2 16.4 15.8 18.5 12 18.5C8.2 18.5 4.8 16.4 2 12Z'
PAGE_L = 'M12 6.5C10 5 7 4.5 3 5V18.5C7 18 10 18.5 12 20Z'
BOOK = 'M12 6.5C10 5 7 4.5 3 5V18.5C7 18 10 18.5 12 20C14 18.5 17 18 21 18.5V5C17 4.5 14 5 12 6.5Z'
LEAF = 'M6 18C6 9.5 10.5 4 20.5 3.5C20 13.5 14.5 18 6 18Z'
HEART = 'M12 20.5C6 16 3 12.5 3 8.8A4.6 4.6 0 0 1 12 7.2A4.6 4.6 0 0 1 21 8.8C21 12.5 18 16 12 20.5Z'
WAVE = 'M2.5 16.5C4.5 14.8 6.5 14.8 8.5 16.5C10.5 18.2 12.5 18.2 14.5 16.5C16.5 14.8 18.5 14.8 21.5 16.5'
WAVE_LOW = 'M2.5 20.5C4.5 18.8 6.5 18.8 8.5 20.5C10.5 22.2 12.5 22.2 14.5 20.5C16.5 18.8 18.5 18.8 21.5 20.5'
# The swimmer follows the pool pictogram Tom sent (6 December 2026): the elbow high and behind, the forearm
# coming forward over the head, the head low at the water, one long wave and a short one under it. Earlier
# tries had the arm trailing behind the head, or ahead of it as a peak, and read as a hill and a sun.
SWIM_CAP = 'M14.9 11.5C17.11 11.5 19.49 10.55 20.44 8.75'
SWIM_BODY = 'M17.4 4.4L10.6 6.2C9.3 6.5 8.8 7.8 9.5 8.9L12.6 12.6L6.4 14.8'
SWIM_WAVE = 'M2.5 19C5.5 16.2 9.5 16.6 12.5 18.2C15.5 19.8 19 19.8 21.5 17.4'
SWIM_WAVE_LOW = 'M4 22C6 21 8.6 21 10.6 22'
OWN = {
    'star': ([STAR], [STAR], False, [], []),
    'drop': ([DROP, 'M9 14.5C9 16.3 10 17.6 11.5 18'], [DROP], False, [], []),
    'sun': ([circle(12, 12, 4.5), rays(12, 12, 8, 10)], [circle(12, 12, 4.5)], False, [], []),
    # A swimmer, drawn like the parent on the breastfeeding icon (Tom, 6 December 2026): an outlined head with
    # no face, a line across it with colour above (hair there, a swim cap here), and one soft line for the arm
    # coming over. Two lines of water below, so it cannot be read as a hill and a sun.
    'swim': ([circle(18.3, 11.4, 3.4), SWIM_CAP, SWIM_BODY, SWIM_WAVE, SWIM_WAVE_LOW],
             [SWIM_CAP + 'A3.4 3.4 0 0 0 14.9 11.5Z'], False, [], []),
    'ear': (['M5.5 9A6.5 6.5 0 0 1 18.5 9C18.5 14.5 13 15 13 18.5A3.5 3.5 0 0 1 6 18.5', 'M14.5 9.5A2.5 2.5 0 0 0 9.5 9.5V11'],
            [circle(11.2, 13.6, 1.5)], False, [], []),
    'eye': ([EYE, circle(12, 12, 3.4)], [circle(12, 12, 3.4)], False, [], [circle(12, 12, 1.3)]),
    'music': (['M9 17.5V6.5L19 4.5V15.5', circle(6.5, 17.5, 2.5), circle(16.5, 15.5, 2.5)],
              [circle(6.5, 17.5, 2.5), circle(16.5, 15.5, 2.5)], False, [], []),
    'book': ([BOOK, 'M12 6.5V20'], [PAGE_L], False, [], []),
    'leaf': ([LEAF, 'M3.5 20.5L13 11'], [LEAF], False, [], []),
    'heart': ([HEART], [HEART], False, [], []),
}

# name: (lines, yellow, whether the yellow sits over the lines, small solid marks in the line's colour,
#        marks that are dark ink in light and dark alike)
ICONS = {'toothbrush': (brush_lines, brush_yellow, False, [], []), 'scissors': (scissor_lines, scissor_yellow, True, [], []),
         'hairbrush': (hair_lines, hair_yellow, False, [], []), 'stethoscope': (steth_lines, steth_yellow, False, [], []),
         'teddy': (bear_lines, bear_yellow, False, bear_marks, bear_nose)}
ICONS.update({f'own-{name}': drawing for name, drawing in OWN.items()})


# Three for the rows on a child's page (Tom, 6 December 2026): Stickers, the Stamp book and the Summary for the doctor.
def scallop(cx, cy, r, bumps=8, bump=3.3):
    """A round badge with a scalloped edge, like the stickers a child earns."""
    pts = [(cx + r * math.cos(math.radians(i * 360 / bumps - 90)), cy + r * math.sin(math.radians(i * 360 / bumps - 90))) for i in range(bumps)]
    d = f'M{pts[0][0]:.2f} {pts[0][1]:.2f}'
    for x, y in pts[1:] + pts[:1]:
        d += f'A{bump} {bump} 0 0 1 {x:.2f} {y:.2f}'
    return d + 'Z'


STICKER = scallop(12, 12, 8)
STAMP_HANDLE = 'M12 2.5A3.2 3.2 0 0 1 14.6 7.6C14 9.5 14.3 11.5 15 13H9C9.7 11.5 10 9.5 9.4 7.6A3.2 3.2 0 0 1 12 2.5Z'
STAMP_BASE = 'M5.5 13H18.5A1.5 1.5 0 0 1 20 14.5V16.5A1.5 1.5 0 0 1 18.5 18H5.5A1.5 1.5 0 0 1 4 16.5V14.5A1.5 1.5 0 0 1 5.5 13Z'
BOARD = 'M8.5 4.5H7A2.5 2.5 0 0 0 4.5 7V19.5A2.5 2.5 0 0 0 7 22H17A2.5 2.5 0 0 0 19.5 19.5V7A2.5 2.5 0 0 0 17 4.5H15.5'
CLIP = 'M10 2.5H14A1.5 1.5 0 0 1 15.5 4V5A1.5 1.5 0 0 1 14 6.5H10A1.5 1.5 0 0 1 8.5 5V4A1.5 1.5 0 0 1 10 2.5Z'
ICONS.update({
    # A scalloped sticker with the brand's star on it. The star stays dark in dark mode, as it sits on the yellow.
    'sticker': ([STICKER], [STICKER], False, [], [sparkle(12, 12, 4.2)]),
    # A rubber stamp: a knob, a base in yellow, and the mark it leaves.
    'stamp': ([STAMP_HANDLE, STAMP_BASE, 'M5.5 21.5H18.5'], [STAMP_BASE], False, [], []),
    # A clipboard: the clip in yellow and two lines of writing.
    'summary': ([BOARD, CLIP, 'M8.5 11.5H15.5M8.5 15.5H13'], [CLIP], False, [], []),
})

# Four for Help and Play (Tom, 6 December 2026), the last of Apple's symbols on those pages. The other Help
# topics use icons the app already has: a note, the moon, the medicine, the heart and the stamp.
#   people: two heads and shoulders, the nearer one in front, for "Family and sharing".
#   phone: for "Without opening the app".
#   question: for "What the app can't do". The dot is a small solid mark.
#   crayon: laid on the diagonal with a line it has drawn, for Draw.
CRAYON = 'M5.56 14.9L16.87 3.59L20.41 7.13L9.1 18.44Z'
ICONS.update({
    'people': ([circle(9, 8, 3.5), 'M2.5 20C2.5 16.2 5.4 14 9 14C12.6 14 15.5 16.2 15.5 20',
                'M15.2 4.6A3.5 3.5 0 0 1 15.2 11.4', 'M17.6 14.4C20 15.2 21.5 17.2 21.5 20'], [circle(9, 8, 3.5)], False, [], []),
    'phone': (['M9 2.5H15A2.5 2.5 0 0 1 17.5 5V19A2.5 2.5 0 0 1 15 21.5H9A2.5 2.5 0 0 1 6.5 19V5A2.5 2.5 0 0 1 9 2.5Z', 'M10.8 18.6H13.2'],
              ['M9 2.5H15A2.5 2.5 0 0 1 17.5 5V15.6H6.5V5A2.5 2.5 0 0 1 9 2.5Z'], False, [], []),
    'question': ([circle(12, 12, 9.5), 'M9.3 9.7A2.8 2.8 0 1 1 12 12.6V13.8'], [circle(12, 12, 9.5)], False, [circle(12, 17, 1.05)], []),
    'crayon': ([CRAYON, 'M5.56 14.9L4.3 19.7L9.1 18.44', 'M9.6 10.86L13.14 14.4', 'M13.6 6.86L17.14 10.4',
                'M12.5 20.6C13.8 19 14.8 21.6 16.2 20.4C17.6 19.2 18.6 21.6 20 20.6'], [CRAYON], False, [], []),
})


def svg(lines, yellow, ink, width, accent, accent_opacity=None, show_lines=True, show_yellow=True, on_top=False, marks=(), fixed=(), fixed_colour=INK):
    """The yellow is a flat touch with no outline, as on the tooth's sparkle."""
    opacity = f' fill-opacity="{accent_opacity}"' if accent_opacity else ''
    filled = [f'<path d="{d}" fill="{accent}"{opacity}/>' for d in yellow] if show_yellow else []
    stroked = [f'<path d="{d}" fill="none" stroke="{ink}" stroke-width="{width}" stroke-linecap="round" stroke-linejoin="round"/>'
               for d in lines] if show_lines else []
    if show_lines: stroked += [f'<path d="{d}" fill="{ink}"/>' for d in marks]
    parts = stroked + filled if on_top else filled + stroked
    parts += [f'<path d="{d}" fill="{fixed_colour}"/>' for d in fixed]
    return '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" width="24" height="24">' + ''.join(parts) + '</svg>'


def imageset(name, light, dark=None, template=False):
    folder = os.path.join(ASSETS, f'{name}.imageset')
    os.makedirs(folder, exist_ok=True)
    images = [{'idiom': 'universal', 'filename': f'{name}.svg'}]
    open(os.path.join(folder, f'{name}.svg'), 'w').write(light)
    if dark:
        open(os.path.join(folder, f'{name}-dark.svg'), 'w').write(dark)
        images.append({'idiom': 'universal', 'filename': f'{name}-dark.svg',
                       'appearances': [{'appearance': 'luminosity', 'value': 'dark'}]})
    contents = {'images': images, 'info': {'author': 'xcode', 'version': 1},
                'properties': {'preserves-vector-representation': True}}
    if template: contents['properties']['template-rendering-intent'] = 'template'   # menus tint it
    json.dump(contents, open(os.path.join(folder, 'Contents.json'), 'w'), indent=2)


for name, (lines, yellow, on_top, marks, fixed) in ICONS.items():
    base = f'icon-{name}'
    imageset(base, svg(lines, yellow, INK, 2, WATTLE, on_top=on_top, marks=marks, fixed=fixed),
             svg(lines, yellow, INK_DARK, 2, WATTLE, on_top=on_top, marks=marks, fixed=fixed))
    imageset(base + '-plain', svg(lines, yellow, '#000000', 2, '#000000', accent_opacity=0.16, on_top=on_top, marks=marks,
                                  fixed=fixed, fixed_colour='#000000'), template=True)
    imageset(base + '-fill', svg(lines, yellow, '#000000', 2, '#000000', show_lines=False))
    imageset(base + '-line', svg(lines, yellow, '#000000', 2, '#000000', show_yellow=False, marks=marks))
    imageset(base + '-reg-fill', svg(lines, yellow, '#000000', 1.65, '#000000', show_lines=False))
    imageset(base + '-reg-line', svg(lines, yellow, '#000000', 1.65, '#000000', show_yellow=False, marks=marks))
    if fixed:   # shown as drawn, never tinted
        for tag in ('-fixed', '-reg-fixed'):
            imageset(base + tag, svg([], [], INK, 2, WATTLE, fixed=fixed))
    print(base, 'written')
