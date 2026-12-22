"""Builds the Eyrie's hall: carved limestone, silk and mountains (eyrie.glb).

Run: blender --background --factory-startup --python-exit-code 1 --python tools/eyrie.py"""
from math import sin, cos, pi, tau
from pathlib import Path
from random import Random
import bpy
from mathutils import Vector

bpy.ops.wm.read_factory_settings(use_empty=True)
out = Path(__file__).resolve().parents[1]/'assets/environments/eyrie.glb'
out.parent.mkdir(parents=True, exist_ok=True)
rng = Random(303)
palette = []
for name, hexcode in [('Calcário', 'ded6c4'), ('Mármore', 'fff0cf'), ('Bronze', 'd3a65e'),
                      ('Céu', '6786a7'), ('Veludo', '162f50'), ('Seda', 'dfc48d'),
                      ('Granito', '728192'), ('Gelo', 'a9bfd6'), ('Neve', 'ecf5ff'),
                      ('Ferro', '3a3540'), ('Lápis', '345479')]:
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    mat.use_backface_culling = False
    rgb = tuple((c/255)**2.2 for c in bytes.fromhex(hexcode))+(1,)
    bsdf = mat.node_tree.nodes.get('Principled BSDF')
    bsdf.inputs['Base Color'].default_value = rgb
    bsdf.inputs['Metallic'].default_value = .5 if name == 'Bronze' else 0
    bsdf.inputs['Roughness'].default_value = .34 if name == 'Bronze' else .78
    palette.append(mat)

verts, faces, colors = [], [], []


def add(points, polys, mat):
    base = len(verts)
    verts.extend((x, -z, y) for x, y, z in points)
    for f in polys:
        faces.append(tuple(base+j for j in f))
        colors.append(mat)


def flush(name):
    """Turns the faces gathered so far into an object."""
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata(verts, [], faces)
    for mat in palette:
        mesh.materials.append(mat)
    mesh.polygons.foreach_set('material_index', colors)
    if name != 'Serra':
        mesh.polygons.foreach_set('use_smooth', [True]*len(colors))
    mesh.update()
    bpy.context.collection.objects.link(bpy.data.objects.new(name, mesh))
    verts.clear()
    faces.clear()
    colors.clear()


def tube(points, radius, mat, n=6):
    """A round rail along the points."""
    pts = list(map(Vector, points))
    lattice = []
    for i, p in enumerate(pts):
        direction = (pts[min(i+1, len(pts)-1)]-pts[max(i-1, 0)]).normalized()
        if not i:
            axis = direction.orthogonal().normalized()
        across = direction.cross(axis).normalized()
        axis = across.cross(direction)
        lattice.extend(p+radius*(cos(tau*j/n)*axis+sin(tau*j/n)*across) for j in range(n))
    add(lattice, [(k+j, k+(j+1)%n, k+(j+1)%n+n, k+j+n)
                  for k in range(0, len(lattice)-n, n) for j in range(n)], mat)


def lathe(x, z, profile, mat, n=16):
    points = [(x+r*cos(tau*j/n), y, z+r*sin(tau*j/n)) for y, r in profile for j in range(n)]
    add(points, [(k+j, k+j+n, k+n+(j+1)%n, k+(j+1)%n)
                 for k in range(0, len(points)-n, n) for j in range(n)], mat)


def ring(f, x, y, r, thick, mat):
    tube([f(x+r*cos(tau*i/24), y+r*sin(tau*i/24)) for i in range(25)], thick, mat)


def lancet(f, x, y, w, h, r, mat):
    for s in [-1, 1]:
        tube([f(x+s*w*(1-(i/14)**2), y+h*i/14) for i in range(15)], r, mat, 8)


def rose(f, x, y, r):
    ring(f, x, y, r, .032, 1)
    ring(f, x, y, r*.84, .014, 2)
    for i in range(6):
        ring(f, x+r*.55*cos(i*pi/3), y+r*.55*sin(i*pi/3), r*.27, .018, 0)


for s in [-1, 1]:
    for z in range(-14, 16, 4):
        def side(u, y): return (s*11.61, y, z+u)
        lancet(side, 0, 2.8, 1.77, 2.17, .18, 0)
        lancet(side, 0, 2.8, 1.56, 1.93, .045, 1)
        rose(side, 0, 3.94, .39)
        for u in [-.79, .79]:
            lancet(side, u, 2.74, .79, .96, .07, 1)
        tube([side(0, 1.25), side(0, 2.74)], .082, 0)
    for z in [-8, 8]:
        def front(x, y): return (x, y, z+s*.35)
        lancet(front, 0, 2.9, 2.33, 2.65, .19, 0)
        lancet(front, 0, 2.9, 2.13, 2.4, .065, 1)
        lancet(front, 0, 2.9, 2.05, 2.32, .026, 2)
        for sign in [-1, 1]:
            for x in [6.35, 8.43, 10.51]:
                x *= sign
                def inset(u, y): return (x+u, y, z+s*.24)
                lancet(inset, 0, 3.14, .91, 1.36, .088, 0)
                rose(inset, 0, 3.59, .32)
                for dx in [-.91, .91]:
                    tube([inset(dx, .45), inset(dx, 3.18)], .086, 0)
                for dx in [-.4, .4]:
                    lancet(inset, dx, 2.8, .4, .52, .037, 1)
                    tube([inset(dx, .48), inset(dx, 2.8)], .021, 2)
            for h in [.58, 4.64, 5.57]:
                tube([front(sign*2.52, h), front(sign*12, h)], .065, 1)
            for x in [2.4, 11.75]:
                lathe(sign*x, z, [(5.5, .52), (5.81, .38), (5.94, .43), (6.7, .015)], 0)
    flush('Galeria')
    for z in [-8, 8]:
        x = 2.4*s
        for angle in range(12):
            a = tau*angle/12
            tube([(x+.35*cos(a), y, z+.35*sin(a)) for y in [.9, 4.5]], .041, 0)
        for y in [.82, 4.32]:
            lathe(x, z, [(y, .41), (y+.08, .47), (y+.16, .41)], 1)
            lathe(x, z, [(y+.16, .43), (y+.22, .43)], 2)
        lathe(x, z, [(4.67, .41), (4.83, .59), (4.94, .59)], 1)
flush('Capitéis')


def textile(f, x, y, w, h, mat):
    add([f(x-w, y), f(x, y+h), f(x+w, y), f(x, y-h)], [(0, 1, 2, 3)], mat)


for z in range(-14, 15, 2):
    for s in [-1, 1]:
        for j in range(8):
            textile(lambda u, v:(u, .021, v), s*1.395, z-.875+j*.25, .105, .126, 5 if j%2 else 3)
        for j in range(4):
            textile(lambda u, v:(u, .019, v), s*1.04, z-.75+j*.5, .185, .24, 10)
    for i, (r, mat) in enumerate([(.941, 4), (.88, 5), (.847, 10), (.73, 3), (.69, 4), (.37, 5), (.31, 10)]):
        textile(lambda u, v:(u, .016+i*.002, v), 0, z, r, r, mat)
    for j in range(8):
        a = j*pi/4
        textile(lambda u, v:(u, .032, v), .42*cos(a), z+.42*sin(a), .077, .106, 5)
    textile(lambda u, v:(u, .033, v), 0, z, .1, .24, 1)
flush('Passadeira de seda')

for x, z in [(x, z) for x in [-4, 4] for z in [-7.73, 7.73]]+[(-2.85, -15.77), (2.85, -15.77)]:
    for side in [-1, 1]:
        def flag(u, y): return (x+u, y, z+side*.045)
        for a in [-1, 1]:
            tube([flag(a*.64, 1.35), flag(a*.64, 4.66)], .018, 5)
            for i in range(12):
                textile(flag, a*.56, 1.53+i*.26, .04, .078, 5)
        ring(flag, 0, 3.17, .48, .016, 5)
        for a in [-1, 1]:
            for i in range(5):
                pts = [(0, 3.14-i*.06), (.48-i*.044, 3.54-i*.12),
                       (.39-i*.043, 3.36-i*.115), (0, 3.07-i*.055)]
                add([flag(a*u, y) for u, y in pts], [(0, 1, 2, 3)], 1)
        textile(flag, 0, 2.94, .115, .44, 1)
        textile(flag, 0, 3.34, .09, .1, 1)
        textile(flag, 0, 2, .26, .34, 5)
flush('Falcão')


def mantle(x, y): return (x, y, -14.87)


lancet(mantle, 0, 1.1, 1.34, 1.11, .14, 0)
lancet(mantle, 0, 1.1, 1.23, 1.01, .04, 2)
for s in [-1, 1]:
    lathe(s*1.43, -14.91, [(0, .24), (.22, .23), (.36, .14), (1.88, .14), (2.14, .23)], 0)
    for y in [.3, 1.87, 2.11]:
        lathe(s*1.43, -14.91, [(y, .19), (y+.07, .19)], 2)
for i in range(13):
    tube([(-1.08+i*.18, .03, -14.69), (-1.08+i*.18, .43, -14.69)], .025, 9)
tube([(-1.16, .34, -14.69), (1.16, .34, -14.69)], .032, 9)


def chimney(x, y): return (x, y, -15.72)


rose(chimney, 0, 3.79, .88)
for x in [-1.43, 1.43]:
    tube([chimney(x, 2.49), chimney(x, 6.3)], .14, 0)
for y in [2.6, 5, 6.2]:
    tube([chimney(-1.48, y), chimney(1.48, y)], .064, 1)
flush('Lareira')

for x, z, h, r in [(19, 22, 7, 3), (-22, 19, 11, 3), (-23, -20, 6, 4), (22, -24, 13, 4),
                (-9, -28, 8, 3), (12, -34, 5, 3), (7, 41, 10, 5), (-7, 41, 10, 5)]:
    lathe(x, z, [(-50, r*1.36), (h-2, r), (h-1, r*1.16), (h, r*1.16)], 0, 24)
    for y in [h-1, h-5, h-10]:
        lathe(x, z, [(y, r*1.13), (y+.27, r*1.13)], 2)
    lathe(x, z, [(h, r*1.24), (h+1, r), (h+2*r, .1)], 4, 24)
    lathe(x, z, [(h+2*r-.2, .18), (h+2*r+1, .02)], 2)
    for j in range(12):
        a = tau*j/12
        for y in [h-4, h-9]:
            tube([(x+r*1.01*cos(a), v, z+r*1.01*sin(a)) for v in [y, y+1.7]], .19, 4)
flush('Torres')

for radius in [67, 114, 154]:
    count = 360
    grid = []
    phases = [rng.random()*tau for i in range(5)]
    for i in range(count):
        a = tau*i/count
        ridge = sum(k*cos(a*j+p) for j, k, p in zip([5, 11, 22, 39, 73], [.094, .065, .043, .021, .014], phases))
        top = radius*(.0028*radius+ridge-.12)
        row = []
        for j in range(12):
            d = radius*(.53+.047*j+.055*sin(a*31+j*.14)+rng.uniform(-.024, .024))
            y = top-(11-j)*radius*.054+rng.uniform(-2, 2)
            row.append((d*cos(a), y, d*sin(a)))
        grid.append(row)
    for i in range(count):
        for j in range(11):
            a, b = grid[i-1][j:j+2]
            c, d = grid[i][j:j+2]
            for tri in [(a, b, c), (c, b, d)]:
                h = sum(p[1] for p in tri)/3+rng.uniform(-4, 4)
                add(tri, [(0, 1, 2)], 8 if h > radius*.17 else 7 if h > radius*.08 else 6)
    flush('Serra')
bpy.ops.export_scene.gltf(filepath=str(out), export_format='GLB', export_yup=True)
