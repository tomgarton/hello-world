import json, sys
sys.path.insert(0, 'tools')
from make_app_icon import draw, showing, RIG
rig = json.load(open(RIG))
HEAD = {'head','lick','blush','bill','zinc','eye-left','eye-right','eyes-happy','eyes-closed','eyes-squeeze','brow-left','brow-right','shy','beanie','sunhat','rainhat','clip','zed-a','zed-b','sparkle-a','sparkle-b','sparkle-c','heart-a','heart-b'}
def face(**k):
    f = dict(rig['face'], brows='on'); f.update(k)
    return ''.join(''.join(draw(s,'tint') for s in p['shapes']) for p in rig['parts']
                   if (p['id'] in HEAD or p['id'].startswith('sunnies')) and showing(p, f))
T = [  # label, ground, face, scale
 ('1', '#F4BE2C', {}, 1),
 ('2', '#BFD9F5', {}, 1),
 ('3', '#F3C9C4', {'eyes':'happy'}, 1),
 ('4', '#BFDCCB', {}, 1),
 ('5', '#D9CDF0', {'eyes':'happy','air':'sparkle'}, .9),
 ('6', '#FBF6E9', {}, 1),
 ('7', '#1F2A4A', {'eyes':'closed','air':'zzz','brows':'off'}, .9),
 ('8', '#2A62B8', {}, 1),
 ('9', '#BFD9F5', {'outfit':'warm'}, .86),
 ('10', '#F4BE2C', {'outfit':'sun','shades':'big-sunset'}, .78),
 ('11', '#9DB7C9', {'outfit':'rain'}, .82),
 ('12', '#F3C9C4', {'shades':'hearts-dark'}, 1),
]
W, G, cols = 300, 40, 4
out = []
for i,(lab,g,f,sc) in enumerate(T):
    x, y = G + (i%cols)*(W+G), G + (i//cols)*(W+G+40)
    k = W/190*sc
    out.append(f'<g transform="translate({x} {y})"><clipPath id="c{i}"><rect width="{W}" height="{W}" rx="68"/></clipPath>'
               f'<g clip-path="url(#c{i})"><rect width="{W}" height="{W}" fill="{g}"/>'
               f'<g transform="translate({W/2} {W/2}) scale({k}) translate(-120 -102)">{face(**f)}</g></g>'
               f'<text x="{W/2}" y="{W+30}" font-family="Helvetica" font-size="24" text-anchor="middle" fill="#3A2A20">{lab}</text></g>')
w = G+cols*(W+G); h = w; out = [f'<g transform="translate(0 {(w-(G+3*(W+G+40)))/2})">'] + out + ["</g>"]
open(sys.argv[1],'w').write(f'<svg xmlns="http://www.w3.org/2000/svg" width="{w}" height="{h}" viewBox="0 0 {w} {h}"><rect width="{w}" height="{h}" fill="#F2EBDD"/>{"".join(out)}</svg>')
