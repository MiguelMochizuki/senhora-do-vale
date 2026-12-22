"""Sews Eleonora's first dress, the blue of the Vale (costume.glb).

Run: blender --background --factory-startup --python-exit-code 1 --python tools/costume.py

Local origin at the waist. cloth.py binds it afterwards."""
from math import sin, cos, pi, exp
from pathlib import Path
import bpy
from mathutils import Vector

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "assets/characters/costume.glb"
OUT.parent.mkdir(parents=True, exist_ok=True)
(ROOT / "build").mkdir(exist_ok=True)
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.context.preferences.filepaths.save_version = 0


def fabric(name, color, metal=0):
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    rgb = tuple((c/255)**2.2 for c in bytes.fromhex(color)) + (1,)
    mat.diffuse_color = rgb
    shader = mat.node_tree.nodes.get("Principled BSDF")
    shader.inputs["Base Color"].default_value = rgb
    shader.inputs["Metallic"].default_value = metal
    shader.inputs["Roughness"].default_value = .72 - .45*metal
    return mat


palette = [fabric("Lã azul", "6786a7"), fabric("Ouro antigo", "ecc98d", .45),
           fabric("Seda marfim", "edd9b7"), fabric("Lã de inverno", "36445e"),
           fabric("Veludo", "24324d"), fabric("Prata", "efe9da", .68),
           fabric("Céu", "8eaac3"), fabric("Olho", "153148", .15)]
verts, faces, colors = [], [], []


def flush(name, pivot=(0, 0, 0)):
    """Turns the faces gathered so far into an object with its own pivot."""
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata([v-Vector(pivot) for v in verts], [], faces)
    for mat in palette:
        mesh.materials.append(mat)
    for poly, color in zip(mesh.polygons, colors):
        poly.material_index = color
        poly.use_smooth = True
    mesh.update()
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(obj)
    obj.location = pivot
    verts.clear()
    faces.clear()
    colors.clear()


def grid(n, m, point, color, loop=True):
    base = len(verts)
    width = n if loop else n+1
    for j in range(m+1):
        for i in range(width):
            verts.append(Vector(point(i/n, j/m)))
            if j < m and i < n:
                a = base+j*width+i
                b = base+j*width+(i+1) % width
                faces.append((a, b, b+width, a+width))
                colors.append(color((i+.5)/n, (j+.5)/m) if callable(color) else color)


def petal(pos, size, tilt, color):
    def point(u, v):
        t, a = pi*(v-.5), 2*pi*u
        x = size[0]*cos(t)*cos(a)
        z = size[2]*sin(t)
        return (pos[0]+x*cos(tilt)+z*sin(tilt), pos[1]+size[1]*cos(t)*sin(a),
                pos[2]+z*cos(tilt)-x*sin(tilt))
    grid(10, 7, point, color)


# Height, half width, half depth, displacement toward the front, pleat depth.
profile = [
    (-.797, .361, .289, 0, .032), (-.788, .362, .29, 0, .032),
    (-.776, .361, .289, 0, .031), (-.754, .354, .284, 0, .03),
    (-.51, .287, .224, 0, .026), (-.26, .235, .181, 0, .018),
    (-.08, .208, .145, 0, .012), (.018, .184, .124, 0, .007),
    (.091, .144, .102, 0, .003), (.1, .146, .107, 0, 0),
    (.114, .146, .106, 0, 0), (.155, .139, .101, 0, 0),
    (.202, .145, .108, .002, 0), (.28, .164, .123, .012, 0),
    (.346, .18, .137, .018, 0), (.4, .189, .139, .013, 0),
    (.474, .217, .122, .003, 0), (.522, .187, .101, 0, 0),
    (.539, .106, .091, 0, 0), (.584, .088, .076, 0, 0),
    (.59, .087, .075, 0, 0), (.598, .086, .073, 0, 0),
    (.598, .063, .048, 0, 0)]


def dress(u, v):
    index = v*(len(profile)-1)
    lo = min(int(index), len(profile)-2)
    z, w, d, offset, fold = [a+(b-a)*(index-lo)
                              for a, b in zip(profile[lo], profile[lo+1])]
    angle = 2*pi*u
    ripple = fold*cos(16*angle+.6*v)
    dip = .059*exp(-abs((z-.101)/.063))*max(cos(angle), 0)**17
    return ((w+ripple)*sin(angle), -(d+ripple)*cos(angle)-offset, z-dip)


def trim(u, v):
    edge = min(u, 1-u)
    row = int(v*(len(profile)-1))
    if row in (1, 9, 20) or edge < .005 or .046 < edge < .052 or .064 < edge < .07:
        return 1
    if edge < .046:
        return 2 if row < 9 else 0
    if edge < .064:
        return 4
    return 0


grid(224, len(profile)-1, dress, trim)
for row in range(18):
    t = (2.57+row*.346 if row < 16 else 8.4)/22
    if row >= 16:
        break
    for sign in (-1, 1):
        x, y, z = dress(.014*sign, t)
        petal((x, y-.006, z), (.006, .007, .024), sign*.68, 1)
for row in range(10):
    for sign in (-1, 1):
        x, y, z = dress(.022*sign, (10.6+row*.61)/22)
        petal((x, y-.003, z), (.005, .004, .018), sign*.69, 1)
flush("Robe")


def shawl(u, v):
    a = 2*pi*u
    dip = max(0, cos(a))**3
    wave = .011*sin(6*pi*v)
    return ((.306-.204*v+wave)*sin(a),
            -(.162-.066*v+wave)*cos(a)-.031*dip*(1-v),
            .351+.2*v+.104*dip*(1-v)-.018*dip*v)


grid(96, 30, shawl, lambda u, v: 4 if v < .05 or v > .96 else 3)
flush("Mantle")

# Folded wing with individual silver primaries on a circular clasp.
petal((.078, -.185, .474), (.042, .009, .042), 0, 1)
petal((.078, -.195, .474), (.037, .007, .037), 0, 4)
petal((.077, -.205, .479), (.016, .011, .036), -.52, 5)
petal((.062, -.206, .506), (.014, .013, .014), 0, 5)
petal((.048, -.205, .504), (.005, .005, .011), 1.31, 1)
petal((.059, -.219, .508), (.003, .003, .003), 0, 7)
for i in range(5):
    petal((.086+i*.005, -.216, .472-i*.003), (.005, .004, .027+i*.003),
          -.44-.08*i, 5)
flush("Falcon")


def cape(u, v):
    s = 2*u-1
    width = .423-.184*v
    folds = (.029-.016*v)*cos(s*7*pi+.6*v)
    return (s*width, .402-.259*v-.105*s*s+folds,
            -.785+1.28*v+.13*s*s*(1-v)+.009*sin(11*s)*(1-v))


def border(u, v):
    edge = min(u, 1-u)
    if edge < .009 or v < .016 or .047 < edge < .056 or .054 < v < .068:
        return 1
    if edge < .047 or v < .054:
        return 4
    return 3


grid(128, 80, cape, border, False)


# Embroidery follows the same coordinates as the cape, including its pleats.
def thread(u, v):
    x, y, z = cape(u, v)
    return x, y+.003, z


def stitch(start, end, width, dye):
    du, dv = end[0]-start[0], end[1]-start[1]
    length = (du*du+dv*dv)**.5
    def surface(u, v):
        r = width*(u-.5)*(.22+.78*sin(pi*v))/length
        return thread(start[0]+du*v-dv*r, start[1]+dv*v+du*r*.6)
    grid(2, 16, surface, dye, False)


for sign in [-1, 1]:
    for row in range(5):
        stitch((.5+sign*.018, .365+row*.029),
               (.5+sign*(.115+row*.047), .375+row*.049), .036, 5)
    stitch((.5, .23), (.5+sign*.119, .365), .029, 1)
    for row in range(7):
        u = .5+sign*(.092+.048*row)
        stitch((u, .09), (u-sign*.039, .156), .023, 1)
stitch((.5, .30), (.5, .53), .062, 5)
stitch((.5, .53), (.43, .512), .036, 1)
flush("Cape", (0, .10, .48))
bpy.ops.wm.save_as_mainfile(filepath=str(ROOT/"build/costume.blend"))
bpy.ops.export_scene.gltf(filepath=str(OUT), export_format="GLB", export_yup=True)
