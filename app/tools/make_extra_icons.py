"""The extra app icons a tip opens (20 December 2026).

Tom: "if someone tips, then they should get access to some other app icon options", and "Maybe some of them
could use the holographic stuff we worked on?" Eleven plain ones (grounds, faces, hats, sunnies) and four foil
ones in the stickers' colours. Each is an Icon Composer document in Puggle/Resources/Icons/, drawn from
Puggle's rig like the main icon (tools/make_app_icon.py), so iOS can make its dark, clear and tinted looks.

An app icon is a still picture: the foil is painted in and does not move.

Run `python3 tools/make_extra_icons.py` from app/. It also asks Apple's ictool to draw each icon small into the
asset catalogue (IconChoice-<name>), for the chooser on the tip jar page, and with `--render` draws every
icon's Default, Dark and TintedLight looks into docs/previews/tips/icons/.
"""
import json, os, random, shutil, subprocess, sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from make_app_icon import HERE, RIG, ICTOOL, colour, draw, showing

ICONS = os.path.join(HERE, '..', 'Puggle', 'Resources', 'Icons')
MAIN = os.path.join(HERE, '..', 'Puggle', 'Resources', 'AppIcon.icon')
CATALOGUE = os.path.join(HERE, '..', 'Puggle', 'Resources', 'Assets.xcassets')
OUT = os.environ.get('ICON_OUT') or os.path.join(HERE, '..', '..', 'docs', 'previews', 'tips', 'icons')
CENTRE = (120, 102)   # the middle of her head in the rig
SPECTRUM = ['#FF8FB1', '#FFC46B', '#F6F08A', '#8DE8B0', '#7CC8FF', '#B49CFF', '#FF8FB1']   # the stickers' foil

# Front to back. Each group keeps its own layer so the clear and tinted looks still read.
GROUPS = [
    ('air', ['zed-a', 'zed-b']),
    ('top', ['beanie', 'sunhat', 'rainhat', 'clip']),
    ('shades', ['sunnies-big-sunset', 'sunnies-hearts-dark']),
    ('features', ['blush', 'zinc', 'eye-left', 'eye-right', 'eyes-happy', 'eyes-closed', 'brow-left', 'brow-right']),
    ('bill', ['bill']),
    ('head', ['head', 'lick']),
]

# name: ground (light, dark), her face, how big she is, and for the foil ones which foil.
EXTRAS = {
    'Sky':      dict(ground=('#BFD9F5', '#1F3246')),
    'Blush':    dict(ground=('#F3C9C4', '#4A2A2C'), face={'eyes': 'happy'}),
    'Sage':     dict(ground=('#BFDCCB', '#1F3A2E')),
    'Lilac':    dict(ground=('#D9CDF0', '#2E2550'), face={'eyes': 'happy'}, scale=0.9, sparkles=True),
    'Paper':    dict(ground=('#FBF6E9', '#3A2A20')),
    'Night':    dict(ground=('#1F2A4A', '#141B33'), face={'eyes': 'closed', 'air': 'zzz', 'brows': 'off'}, scale=0.9),
    'Blue':     dict(ground=('#2A62B8', '#16284A')),
    'Beanie':   dict(ground=('#BFD9F5', '#1F3246'), face={'outfit': 'warm'}, scale=0.86, lift=8),
    'SunHat':   dict(ground=('#F4BE2C', '#3A2A20'), face={'outfit': 'sun', 'shades': 'big-sunset'}, scale=0.78, lift=10),
    'RainHat':  dict(ground=('#9DB7C9', '#24323D'), face={'outfit': 'rain'}, scale=0.82, lift=10),
    'Hearts':   dict(ground=('#F3C9C4', '#4A2A2C'), face={'shades': 'hearts-dark'}),
    'Holo':     dict(ground=('#FBF6E9', '#FBF6E9'), foil='holo'),
    'HoloSticker': dict(ground=('#D3D1DB', '#D3D1DB'), face={'eyes': 'happy'}, scale=0.88, foil='soft', sticker=True),
    'Cosmos':   dict(ground=('#1F1B4A', '#1F1B4A'), scale=0.88, foil='cosmos', sticker=True),
    'Glitter':  dict(ground=('#F3C9C4', '#F3C9C4'), face={'eyes': 'happy'}, foil='glitter'),
}


def quatrefoil(x, y, r, fill, opacity=1):
    """Puggle's own sparkle: four round petals. Never a plain star."""
    d = r * 0.52
    petals = ''.join(f'<circle cx="{x + a * d:.2f}" cy="{y + b * d:.2f}" r="{r * 0.56:.2f}"/>'
                     for a, b in ((0, -1), (1, 0), (0, 1), (-1, 0)))
    return f'<g fill="{fill}" fill-opacity="{opacity}">{petals}</g>'


def box(scale, lift):
    side = 190 / scale
    return CENTRE[0] - side / 2, CENTRE[1] - lift - side / 2, side


def svg(inner, view, defs=''):
    x, y, side = view
    # Two specks too faint to see make each layer as big as the whole picture, so nothing is cut (see the main tool).
    specks = (f'<rect x="{x}" y="{y}" width="1" height="1" fill="#000000" fill-opacity="0.02"/>'
              f'<rect x="{x + side - 1}" y="{y + side - 1}" width="1" height="1" fill="#000000" fill-opacity="0.02"/>')
    return (f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="{x} {y} {side} {side}" width="1024" height="1024">'
            f'<defs>{defs}</defs>{specks}{inner}</svg>')


def stops(colours, opacity=1):
    return ''.join(f'<stop offset="{i / (len(colours) - 1):.3f}" stop-color="{c}" stop-opacity="{opacity}"/>'
                   for i, c in enumerate(colours))


def foil(kind, view, seed):
    """The ground of a foil icon, in the tile's own box."""
    x, y, side = view
    rect = lambda fill, extra='': f'<rect x="{x}" y="{y}" width="{side}" height="{side}" fill="{fill}" {extra}/>'
    band = ('<linearGradient id="band" x1="0" y1="0" x2="1" y2="1">'
            '<stop offset="0.2" stop-color="#FFFFFF" stop-opacity="0"/><stop offset="0.36" stop-color="#FFFFFF" stop-opacity="0.55"/>'
            '<stop offset="0.46" stop-color="#FFFFFF" stop-opacity="0"/><stop offset="0.62" stop-color="#FFFFFF" stop-opacity="0.35"/>'
            '<stop offset="0.7" stop-color="#FFFFFF" stop-opacity="0"/></linearGradient>')
    spec = f'<linearGradient id="spec" x1="0" y1="0" x2="1" y2="1">{stops(SPECTRUM + SPECTRUM[1:])}</linearGradient>'
    rnd = random.Random(seed)
    def scatter(count, colours, small, big, opacity):
        return ''.join(quatrefoil(x + rnd.uniform(0, side), y + rnd.uniform(0, side), rnd.uniform(small, big),
                                  rnd.choice(colours), opacity) for _ in range(count))
    if kind == 'holo':
        return svg(rect('url(#spec)', 'fill-opacity="0.8"') + rect('url(#band)'), view, spec + band)
    if kind == 'soft':
        soft = f'<linearGradient id="spec" x1="0" y1="0" x2="1" y2="1">{stops(SPECTRUM, 0.55)}</linearGradient>'
        return svg(rect('url(#spec)') + rect('url(#band)'), view, soft + band)
    if kind == 'cosmos':
        deep = ('<linearGradient id="spec" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="#3B2F8F"/>'
                '<stop offset="0.5" stop-color="#1F1B4A"/><stop offset="1" stop-color="#27508F"/></linearGradient>')
        return svg(rect('url(#spec)') + scatter(40, SPECTRUM, 1.2, 4.6, 0.95) + rect('url(#band)', 'fill-opacity="0.35"'), view, deep + band)
    if kind == 'glitter':
        return svg(scatter(120, SPECTRUM + ['#FFFFFF', '#FFFFFF'], 1.2, 3.4, 0.95) + rect('url(#band)', 'fill-opacity="0.6"'), view, band)
    raise ValueError(kind)


def halo(shape):
    """A shape as the white edge of a cut-out sticker: itself, in white, 7 wider all round."""
    edge = dict(shape, fill='#FFFFFF', stroke='#FFFFFF', width=shape.get('width', 0) + 14)
    edge.pop('tint', None)
    return draw(edge, 'ink')


def make(name, spec, rig):
    face = dict(rig['face'], brows='on')
    face.update(spec.get('face', {}))
    parts = {p['id']: p for p in rig['parts']}
    view = box(spec.get('scale', 1), spec.get('lift', 0))
    icon = os.path.join(ICONS, f'{name}.icon')
    assets = os.path.join(icon, 'Assets')
    shutil.rmtree(icon, ignore_errors=True)
    os.makedirs(assets)
    # Icon Composer allows four groups at most, so the layers share them: what sits on her, her face,
    # her head, and what lies behind her.
    held = {'front': [], 'features': [], 'head': [], 'back': []}
    place = {'sparkles': 'front', 'air': 'front', 'top': 'front', 'shades': 'front', 'features': 'features',
             'bill': 'head', 'head': 'head', 'edge': 'back', 'foil': 'back'}
    def add(layer, text):
        open(os.path.join(assets, f'{layer}.svg'), 'w').write(text)
        held[place[layer]].append({'image-name': f'{layer}.svg', 'name': layer, 'glass': False})
    if spec.get('sparkles'):
        add('sparkles', svg(quatrefoil(38, 62, 11, '#F4C95D') + quatrefoil(212, 104, 8, '#F4C95D') + quatrefoil(66, 22, 6.5, '#F4C95D'), view))
    shown = []
    for layer, ids in GROUPS:
        ids = [pid for pid in ids if showing(parts[pid], face)]
        if not ids: continue
        shown += ids
        add(layer, svg(''.join(''.join(draw(s, 'tint') for s in parts[pid]['shapes']) for pid in ids), view))
    if spec.get('sticker'):
        add('edge', svg(''.join(halo(s) for pid in shown for s in parts[pid]['shapes']), view))
    if spec.get('foil'):
        add('foil', foil(spec['foil'], view, name))
    groups = [{'layers': layers, 'shadow': {'kind': 'neutral', 'opacity': 0.0},
               'translucency': {'enabled': False, 'value': 0.5}} for layers in held.values() if layers]
    light, dark = spec['ground']
    doc = {'fill-specializations': [{'value': {'solid': colour(light)}}, {'appearance': 'dark', 'value': {'solid': colour(dark)}}],
           'groups': groups, 'supported-platforms': {'squares': 'shared'}}
    json.dump(doc, open(os.path.join(icon, 'icon.json'), 'w'), indent=2)
    return icon


def export(icon, target, look='Default', size=512, scale=2):
    done = subprocess.run([ICTOOL, icon, '--export-image', '--output-file', target, '--platform', 'iOS',
                           '--rendition', look, '--width', str(size), '--height', str(size), '--scale', str(scale)],
                          capture_output=True, text=True)
    if done.returncode != 0: print(os.path.basename(icon), look, done.stderr.strip() or done.stdout.strip())


def choice(name, icon):
    """The small picture of an icon for the chooser."""
    folder = os.path.join(CATALOGUE, f'IconChoice-{name}.imageset')
    os.makedirs(folder, exist_ok=True)
    export(icon, os.path.join(folder, f'IconChoice-{name}.png'), size=96, scale=2)
    json.dump({'images': [{'idiom': 'universal', 'filename': f'IconChoice-{name}.png', 'scale': '2x'}],
               'info': {'author': 'xcode', 'version': 1}}, open(os.path.join(folder, 'Contents.json'), 'w'), indent=2)


def main():
    rig = json.load(open(RIG))
    os.makedirs(ICONS, exist_ok=True)
    choice('Wattle', MAIN)
    for name, spec in EXTRAS.items():
        icon = make(name, spec, rig)
        choice(name, icon)
        if '--render' in sys.argv:
            os.makedirs(OUT, exist_ok=True)
            for look in ('Default', 'Dark', 'TintedLight'):
                export(icon, os.path.join(OUT, f'{name}-{look}.png'), look)
    print('wrote', len(EXTRAS), 'icons:', ' '.join(EXTRAS))


if __name__ == '__main__':
    main()
