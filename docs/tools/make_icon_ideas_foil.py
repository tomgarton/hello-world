import json, sys, random
sys.path.insert(0, 'tools')
from make_app_icon import draw, showing, RIG
rig = json.load(open(RIG))
HEAD = {'head','lick','blush','bill','eye-left','eye-right','eyes-happy','eyes-closed','brow-left','brow-right','clip'}
def face(**k):
    f = dict(rig['face'], brows='on'); f.update(k)
    return ''.join(''.join(draw(s,'tint') for s in p['shapes']) for p in rig['parts'] if p['id'] in HEAD and showing(p, f))
SPEC = ['#FF8FB1','#FFC46B','#F6F08A','#8DE8B0','#7CC8FF','#B49CFF','#FF8FB1']
def stops(cols, op=1): return ''.join(f'<stop offset="{i/(len(cols)-1):.3f}" stop-color="{c}" stop-opacity="{op}"/>' for i,c in enumerate(cols))
W = 560
defs = (f'<linearGradient id="spec" x1="0" y1="0" x2="1" y2="1">{stops(SPEC+SPEC[1:])}</linearGradient>'
        f'<linearGradient id="soft" x1="0" y1="0" x2="1" y2="1">{stops(SPEC, .55)}</linearGradient>'
        '<linearGradient id="band" x1="0" y1="0" x2="1" y2="1"><stop offset=".2" stop-color="#fff" stop-opacity="0"/><stop offset=".36" stop-color="#fff" stop-opacity=".55"/><stop offset=".46" stop-color="#fff" stop-opacity="0"/><stop offset=".62" stop-color="#fff" stop-opacity=".35"/><stop offset=".7" stop-color="#fff" stop-opacity="0"/></linearGradient>'
        '<filter id="edge" x="-20%" y="-20%" width="140%" height="140%"><feMorphology in="SourceAlpha" operator="dilate" radius="7"/><feFlood flood-color="#fff"/><feComposite operator="in" in2="SourceAlpha"/></filter>'
        '<filter id="edgew" x="-20%" y="-20%" width="140%" height="140%"><feMorphology in="SourceAlpha" operator="dilate" radius="7" result="d"/><feFlood flood-color="#FFFFFF"/><feComposite operator="in" in2="d"/><feMerge><feMergeNode/><feMergeNode in="SourceGraphic"/></feMerge></filter>'
        '<filter id="sh"><feGaussianBlur stdDeviation="3"/></filter>')
def quat(x, y, r, fill, op=1):
    d = r*.52
    return f'<g fill="{fill}" opacity="{op}">' + ''.join(f'<circle cx="{x+a*d}" cy="{y+b*d}" r="{r*.56}"/>' for a,b in ((0,-1),(1,0),(0,1),(-1,0))) + '</g>'
def puggle(sc=1, sticker=False, **f):
    k = W/190*sc
    g = f'<g transform="translate({W/2} {W/2}) scale({k}) translate(-120 -102)"'
    return (g + ' filter="url(#edgew)">' if sticker else g + '>') + face(**f) + '</g>'
random.seed(4)
def scatter(n, cols, rmin, rmax, op=1):
    return ''.join(quat(random.uniform(0,W), random.uniform(0,W), random.uniform(rmin,rmax), random.choice(cols), op) for _ in range(n))
tiles = [
 ('A  Holo ground', f'<rect width="{W}" height="{W}" fill="#FBF6E9"/><rect width="{W}" height="{W}" fill="url(#spec)" opacity=".8"/><rect width="{W}" height="{W}" fill="url(#band)"/>' + puggle()),
 ('B  Holo sticker', f'<rect width="{W}" height="{W}" fill="#D3D1DB"/><rect width="{W}" height="{W}" fill="url(#soft)"/><rect width="{W}" height="{W}" fill="url(#band)"/>' + puggle(.88, True, eyes='happy')),
 ('C  Cosmos', f'<rect width="{W}" height="{W}" fill="#1F1B4A"/><rect width="{W}" height="{W}" fill="url(#spec)" opacity=".28"/>' + scatter(46, SPEC, 3, 13, .9) + f'<rect width="{W}" height="{W}" fill="url(#band)" opacity=".5"/>' + puggle(.88, True)),
 ('D  Glitter', f'<rect width="{W}" height="{W}" fill="#F3C9C4"/>' + scatter(150, SPEC+['#FFFFFF','#FFFFFF'], 2, 7, .95) + f'<rect width="{W}" height="{W}" fill="url(#band)" opacity=".6"/>' + puggle(1, False, eyes='happy')),
]
G = 60; out = []
for i,(lab,body) in enumerate(tiles):
    x, y = G + (i%2)*(W+G), G + (i//2)*(W+G+50)
    out.append(f'<g transform="translate({x} {y})"><clipPath id="c{i}"><rect width="{W}" height="{W}" rx="126"/></clipPath><g clip-path="url(#c{i})">{body}</g>'
               f'<text x="{W/2}" y="{W+40}" font-family="Helvetica" font-size="28" text-anchor="middle" fill="#3A2A20">{lab}</text></g>')
w = G+2*(W+G); h = w+100
open(sys.argv[1],'w').write(f'<svg xmlns="http://www.w3.org/2000/svg" width="{h}" height="{h}" viewBox="{-50} 0 {h} {h}"><defs>{defs}</defs><rect x="-50" width="{h}" height="{h}" fill="#F2EBDD"/>{"".join(out)}</svg>')
