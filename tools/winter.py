"""Builds the courtyard of occupied Winterfell (winter.glb).

Run: blender --background --factory-startup --python-exit-code 1 --python tools/winter.py

Coordinates are designed with Y up."""
from pathlib import Path
from math import sin, cos, pi, tau
from random import Random
from mathutils import Vector
import bpy

bpy.ops.wm.read_factory_settings(use_empty=True)
r = Random(303)
materials = {}
for key, hexcode in dict(slate='465165', ice='8598ab', stone='657182', shade='293043',
                         snow='e0eafa', frost='aec5dc', pine='223849', wood='573835',
                         grain='845139', iron='1f1e2b', gold='c39863', silk='cb7685',
                         ember='ff923c', white='d4c9c4', leaf='a82037', blood='601228',
                         scarlet='ed423d', glow='ffcd76', rug='7d2940').items():
    mat = bpy.data.materials.new(key)
    mat.use_nodes = True
    mat.use_backface_culling = False
    bsdf = mat.node_tree.nodes['Principled BSDF']
    rgb = tuple((c/255)**2.2 for c in bytes.fromhex(hexcode))+(1,)
    bsdf.inputs['Base Color'].default_value = rgb
    bsdf.inputs['Roughness'].default_value = .82
    if key in ['ember', 'glow']:
        bsdf.inputs['Emission Color'].default_value = rgb
        bsdf.inputs['Emission Strength'].default_value = 2
    materials[key] = mat

v, f, c = [], [], []


def add(points, faces, color):
    idx = len(v)
    v.extend((x, -z, y) for x, y, z in points)
    for face in faces:
        f.append(tuple(idx+i for i in face))
        c.append(color)


def finish(name):
    """Turns the faces gathered so far into an object."""
    geo = bpy.data.meshes.new(name)
    geo.from_pydata(v, [], f)
    keys = sorted(set(c))
    for k in keys:
        geo.materials.append(materials[k])
    geo.polygons.foreach_set('material_index', [keys.index(k) for k in c])
    geo.update()
    bpy.context.collection.objects.link(bpy.data.objects.new(name, geo))
    v.clear()
    f.clear()
    c.clear()


def box(x, y, z, w, h, d, m, angle=0):
    points = [(x+u*cos(angle)-t*sin(angle), y+b, z+u*sin(angle)+t*cos(angle))
              for b in (-h/2, h/2) for u, t in [(-w/2, -d/2), (w/2, -d/2), (w/2, d/2), (-w/2, d/2)]]
    add(points, [(0, 1, 2, 3), (7, 6, 5, 4)]+[(i, i+4, 4+(i+1)%4, (i+1)%4) for i in range(4)], m)


def rod(a, b, w, m, end=None, n=8):
    a, b = Vector(a), Vector(b)
    axis = (b-a).normalized()
    x = axis.orthogonal().normalized()
    z = axis.cross(x)
    pts = [p+radius*(x*cos(tau*i/n)+z*sin(tau*i/n))
           for p, radius in [(a, w), (b, end if end is not None else w)] for i in range(n)]
    add(pts, [tuple(reversed(range(n))), tuple(range(n, 2*n))]
        +[(i, (i+1)%n, n+(i+1)%n, n+i) for i in range(n)], m)


def pole(x, z, y, h, w, m, end=None, n=12):
    rod((x, y, z), (x, y+h, z), w, m, end, n)


def tower(x, z, h, w):
    """A round tower with its bands, snow and battlements."""
    pole(x, z, -1, h+1, w, 'slate', w*.89, 20)
    for y in [2, h*.53, h-1, h]:
        pole(x, z, y, .33, w, 'stone', w+.09, 20)
        pole(x, z, y+.33, .12, w+.11, 'snow', w-.04, 20)
    for i in range(16):
        a = tau*i/16
        for y in [h*.67, h*.34]:
            box(x+w*.945*cos(a), y, z+w*.945*sin(a), .3, 1.1, .28, 'glow' if r.random() < .22 else 'iron', a)
        box(x+w*.95*cos(a), h+.6, z+w*.95*sin(a), .42, .98, .65, 'slate', a)
        box(x+w*.95*cos(a), h+1.13, z+w*.95*sin(a), .54, .14, .73, 'snow', a)
    pole(x, z, h+.4, 1, w*.96, 'shade', w*.86, 20)
    pole(x, z, h+1.4, w*1.5, w*.87, 'snow', .1, 20)
    pole(x, z, h+1.4+w*1.5, 2, .053, 'iron')
    box(x+.74, h+2.87+w*1.5, z, 1.55, .72, .05, 'silk')


for x, z, h, w in [(-11, -22, 14, 4), (11, -22, 17, 3.8), (-6, -28, 19, 4), (4, -34, 24, 6),
                (17, 1, 13, 3), (-18, 0, 12, 3), (7, 23, 14, 3.4), (-7, 23, 14, 3.4)]:
    tower(x, z, h, w)
for s in (-1, 1):
    for j in range(21):
        z = j*2-20
        box(15.67*s, 3.9, z, 1.3, 8, 2, 'slate')
        box(15.68*s, 8, z, 1.58, .19, 2, 'snow')
        box(15.66*s, 8.32, z, 1.2, 1, 1, 'stone')
        box(15.66*s, 8.88, z, 1.38, .15, 1.1, 'snow')
        if j%3 == 0:
            box(15.11*s, 3.75, z, .72, 7.5, 1.1, 'stone')
        for k in range(12):
            box(s*15.02, k*.55+.25, z+(k%2)*.71, .12, .507, 1.95, r.choice(['slate', 'stone', 'stone']))
    box(0, 4, s*20.7, 32, 8, 1.4, 'stone')
    for j in range(-7, 8):
        box(j*2, 8.3, s*20.7, 1.06, 1, 1.3, 'slate')
        box(j*2, 8.86, s*20.7, 1.15, .18, 1.5, 'snow')
    for j in range(95):
        z = r.uniform(-35, 35)
        x = s*r.uniform(20, 45)
        pole(x, z, 0, r.uniform(9, 18), r.uniform(2, 4), 'pine', .01, 7)
    for j in range(18):
        x, z = s*r.uniform(42, 96), r.uniform(-94, 94)
        h = r.uniform(18, 56)
        pole(x, z, -4, h, 20, 'ice', .1, 7)
        pole(x, z, h*.55-4, h*.45, 9.3, 'snow', .1, 7)
finish('Muralhas')


# Open-front hall with heavy roof trusses, rose banners and a long hearth.
def pennant(x, y, z):
    box(x, y, z, 1.65, 4.2, .07, 'silk')
    box(x, y+2.13, z, 2.05, .09, .13, 'gold')
    for s in (-1, 1):
        rod((x-.62, y+s, z+.05), (x+.62, y-s, z+.05), .092, 'blood', n=4)
        box(x+s*.75, y, z+.05, .044, 4.1, .04, 'gold')
    add([(x-.825, y-2.1, z), (x+.825, y-2.1, z), (x, y-2.9, z)], [(0, 1, 2)], 'silk')


for s in (-1, 1):
    x = s*7.15
    for z in [-10, -14, -18]:
        pole(x, z, 0, 6, .38, 'wood')
        for y in [0, .85, 5.1]:
            pole(x, z, y, .29, .47, 'gold' if y > .5 else 'stone')
        rod((x, 3.8, z), (x-2*s, 5.8, z), .19, 'grain', n=4)
        rod((x, 5.8, z), (0, 10, z), .28, 'wood', n=4)
    box(x, 5.9, -15, .52, .5, 11, 'wood')
    for i in range(24):
        u = (i+.5)/24
        box(s*(8-8*u), 5.87+4.19*u, -15, .4, .42, 12, 'snow')
    for z in [-20, -9]:
        rod((s*8, 5.72, z), (0, 9.9, z), .28, 'grain', n=4)
    pennant(5.28*s, 4, -9.82)
    pennant(5.6*s, 4, -19.64)
    box(s*2.9, .62, -15.7, 1.15, .24, 6, 'wood')
    for j in range(7):
        pole(s*2.9, -18+j*.8, .75, .13, .16, 'gold')
        if j%2 == 0:
            pole(s*3.26, -18+j*.8, .75, .36, .07, 'white')
            pole(s*3.26, -18+j*.8, 1.11, .15, .05, 'glow', .01)
    for z in [-18, -13.4]:
        box(s*2.9, .34, z, .8, .65, .24, 'grain')
    for i in range(10):
        box(s*2.22, .27+i*.54, -19.42, .63, .5, .9, r.choice(['ice', 'stone']))
    box(s*1.47, .026, -14.72, .055, .012, 9, 'gold')
for i in range(18):
    box(0, .001, -10.25-i*.5, 14, .022, .491, r.choice(['grain', 'wood']))
box(0, .016, -14.72, 3.2, .012, 9, 'rug')
box(0, 2, -19.8, 4.2, 4, .5, 'shade')
box(0, 4, -19.38, 5.4, .38, 1, 'slate')
for i in range(28):
    pole(r.uniform(-1.8, 1.8), r.uniform(-19.4, -18.7), 0, r.uniform(.44, 1.65), .22, r.choice(['ember', 'glow']), .016, 5)
for i in range(21):
    x = (i-10)*.6
    h = 9.55-abs(x)*.51
    box(x, (6+h)/2, -9.3, .61, h-6, .24, 'wood')
box(0, 5.73, -9.31, 15, .6, .66, 'grain')
for i in range(24):
    a = tau*i/24
    rod((1.18*cos(a), 7.47+1.18*sin(a), -9), (1.18*cos(a+tau/24), 7.47+1.18*sin(a+tau/24), -9), .062, 'gold')
for s in (-1, 1):
    rod((-.5, 7.47+s*.82, -8.9), (.5, 7.47-s*.82, -8.9), .12, 'silk')
finish('Salão')

# Snow and worn paths.
box(0, -.14, 0, 31, .28, 41, 'snow')
for i in range(-20, 20):
    for j in range(-2, 2):
        if i >= -10:
            box(j+.5, .001, i+.5, .972, .009, .966, r.choice(['frost', 'ice', 'frost']))
for z in [-6, 8]:
    for i in range(-12, 12):
        if -2 <= i < 2:
            continue
        for j in [-1, 0]:
            box(i+.5, .001, z+j+.5, .97, .009, .965, r.choice(['frost', 'ice']))
for i in range(400):
    x, z = r.uniform(-14, 14), r.uniform(-9, 19)
    if abs(x) > 2.5 and min(abs(z+6), abs(z-8)) > 1.3:
        pole(x, z, -.025, r.uniform(.035, .15), r.uniform(.12, .6), r.choice(['frost', 'snow', 'snow']), .018, 6)
for i in range(16):
    box((i-7.5)*.39, 2.7, 19.85, .363, 5.4, .34, 'wood')
for y in [.64, 2.5, 4.8]:
    box(0, y, 19.62, 6.4, .18, .18, 'iron')
for s in (-1, 1):
    box(s*3.5, 3, 19.75, .65, 6, .75, 'slate')
    box(s*5.4, 3.44, 19.6, 1.48, 3.72, .24, 'silk')
box(0, 5.91, 19.76, 7.64, .55, .84, 'wood')
finish('Pátio')

# Kitchen, kennel and crypt façades.
for s, z in [(-1, -6), (1, -6), (1, 8)]:
    crypt = z > 0
    stone = 'stone' if crypt else 'wood'
    for i in [-1, 1]:
        box(13.72*s, 1.95, z+i*2.42, 2.54, 3.9, 2.95, stone)
        for j in range(6):
            box(12.42*s, j*.64+.32, z+i*2.42, .18, .59, 2.91,
                r.choice(['stone', 'slate']) if crypt else 'grain')
        for k in [1.08, 3.74]:
            box(12.13*s, 2, z+i*k, .38, 4, .33, stone)
        if not crypt:
            box(12.14*s, 1.94, z+i*2.38, .13, 1.63, 1.83, 'glow' if s == -1 else 'shade')
            for j in range(6):
                box(12.03*s, 1.94, z+i*(1.53+.34*j), .09, 1.78, .082, 'iron')
            box(12.02*s, 1.94, z+i*2.38, .08, .088, 1.93, 'iron')
    box(13.8*s, 1.9, z, 1.2, 3.8, 2.05, 'iron')
    box(13.47*s, 3.99, z, 4, .4, 8.52, stone)
    box(13.47*s, 4.27, z, 4.12, .22, 8.66, 'snow')
    for i in range(20):
        pole(11.59*s, z-4+.42*i, 4, -r.uniform(.04, .52), .053, 'ice', .01, 5)
    if crypt:
        for j in range(15):
            a = pi*j/14
            box(12.12, 2.24+sin(a)*1.32, z+cos(a)*1.32, .72, .36, .36, 'ice')
    elif s == -1:
        box(-13.1, 5, -7.5, .9, 2, .9, 'stone')
        for i in range(4):
            pole(-10.5+i*.86, -8.13, 0, .94, .385, 'wood')
            for y in [.19, .73]:
                pole(-10.5+i*.86, -8.13, y, .09, .41, 'iron')
finish('Oficinas')


# Twisting pale trunk with layered polygonal red crowns.
def crown(x, y, z, w):
    for k in range(8):
        a = k*tau/8
        pole(x+w*.52*cos(a), z+w*.52*sin(a), y+r.uniform(-.4, .4), w*.54,
             w*.68, r.choice(['blood', 'leaf', 'scarlet']), w*.25, 7)
        pole(x+w*.52*cos(a), z+w*.52*sin(a), y+.75, w*.18, w*.38, 'leaf', .08, 6)


origin = Vector((-12.8, 0, 9.6))
rod(origin, origin+Vector((.4, 3, -.12)), .85, 'white', .49, 13)
for i in range(10):
    a = tau*i/10
    direction = Vector((cos(a), 0, sin(a)))
    base = origin+Vector((.4, 2.4, -.12))
    p = base+direction*r.uniform(.6, 1.9)+Vector((0, r.uniform(.6, 2), 0))
    q = p+direction*r.uniform(1.2, 2.9)+Vector((0, r.uniform(1, 3), 0))
    rod(base, p, .28, 'white', .21)
    rod(p, q, .21, 'white', .074)
    tip = q+Vector((.6, 1.4, -.5))
    rod(q, tip, .1, 'white', .026)
    crown(*tip, 1.58)
    crown(*q, 1.36)
    rod(origin+Vector((0, .29, 0)), origin+direction*1.65, .28, 'white', .04)
for j in range(240):
    a = r.random()*tau
    dist = r.uniform(.65, 5.4)
    box(-12.8+dist*cos(a), .013, 9.6+dist*sin(a), .086, .008, .153, r.choice(['blood', 'leaf']), a)
finish('Represeiro')

for x, z in [(-4, -9), (4, -9), (-4, 17), (4, 17), (10, 5), (-10, -3), (10, -3)]:
    pole(x, z, 0, .35, .44, 'slate', .23)
    pole(x, z, .32, .7, .14, 'iron')
    pole(x, z, .92, .39, .12, 'iron', .41)
    for j in range(6):
        a = j*pi/3
        pole(x+.22*cos(a), z+.22*sin(a), 1.3, r.uniform(.32, .7), .132, 'ember', .005, 5)
    pole(x, z, 1.31, .56, .21, 'glow', .01, 7)
finish('Braseiros')

out = Path(__file__).resolve().parents[1]/'assets/environments/winter.glb'
bpy.ops.export_scene.gltf(filepath=str(out), export_format='GLB', export_yup=True)
