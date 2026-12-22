"""Sculpts portraits: Eleonora's, Mindinho's and Royce's.

Run: blender --background --factory-startup --python-exit-code 1 --python tools/portrait.py

With `-- --style ID`: Eleonora under one of her hairstyles
(tools/hairstyles.py), exported as portrait_ID.glb. Without arguments:
Mindinho and Royce. Her features are painted by shaders/face.gdshader.
Axes are x, height, forward."""
from pathlib import Path
from math import sin, cos, pi, tau, exp, sqrt
from random import Random
import bpy
import sys
from mathutils import Vector

root = Path(__file__).resolve().parents[1]
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.context.preferences.filepaths.save_version = 0
materials = {}
rng = Random(303)
STYLE = sys.argv[sys.argv.index("--style")+1] if "--style" in sys.argv else ""


def mesh(name, positions, faces, dye):
    """An object made of points in the portrait's axes."""
    geo = bpy.data.meshes.new(name)
    geo.from_pydata([(x, -z, y) for x, y, z in positions], [], faces)
    geo.update()
    obj = bpy.data.objects.new(name, geo)
    bpy.context.collection.objects.link(obj)
    if dye not in materials:
        mat = bpy.data.materials.new(dye)
        mat.diffuse_color = tuple((v/255)**2.2 for v in bytes.fromhex(dye.split("_")[-1]))+(1,)
        mat.use_nodes = True
        shader = mat.node_tree.nodes.get("Principled BSDF")
        shader.inputs["Base Color"].default_value = tuple(mat.diffuse_color)
        shader.inputs["Roughness"].default_value = .68
        materials[dye] = mat
    geo.materials.append(materials[dye])
    for poly in geo.polygons:
        poly.use_smooth = True
    return obj


def grid(name, rows, dye, cap=False):
    n = len(rows[0])
    faces = [(k*n+j, k*n+(j+1)%n, (k+1)*n+(j+1)%n, (k+1)*n+j)
             for k in range(len(rows)-1) for j in range(1 if n == 2 else n)]
    if cap:
        faces.extend([tuple(reversed(range(n))), tuple(range(n*(len(rows)-1), n*len(rows)))])
    return mesh(name, [p for row in rows for p in row], faces, dye)


def gaussian(x, y, sx, sy):
    return exp(-((x/sx)**2+(y/sy)**2))


# Chin, jaw, zygomatic arch, temples, crown. Dimensions in millimetres.
profile = [(-151, 4, 94, 70), (-145, 39, 111, 38), (-128, 65, 123, -10),
    (-104, 89, 128, -53), (-78, 98, 132, -90), (-48, 108, 128, -112),
    (-20, 122, 132, -131), (7, 121, 134, -141), (36, 124, 138, -144),
    (78, 123, 129, -135), (115, 106, 107, -111), (145, 77, 78, -86), (165, 4, 2, -6)]
# Eleonora's own: a narrow jaw and chin, high cheeks, a small nose.
HERS = [(-146, 4, 97, 72), (-141, 32, 109, 42), (-127, 57, 118, -8),
    (-104, 80, 125, -50), (-78, 91, 130, -88), (-48, 103, 128, -112),
    (-20, 117, 131, -131), (7, 120, 134, -141), (36, 123, 138, -144),
    (78, 122, 130, -135), (115, 105, 107, -111), (145, 77, 78, -86), (165, 4, 2, -6)]

# Below the eyes the face is longer, and below the brow narrower, than the
# measures above: an oval, as on Bebel's sheet of expressions.
LONG, WIDE = 1.13, .90


def narrow(y):
    """Factor of the width at a height of the measures."""
    return WIDE+(1-WIDE)*ease((y-55)/60)


def ease(t):
    t = max(0, min(1, t))
    return t*t*(3-2*t)


def relief(x, y):
    """How far her features stand out of the profile, in millimetres."""
    a = abs(x)
    # The nose rises from between the brows to its tip and ends sharply.
    bridge = (5.5+18.5*ease((12-y)/47))*ease((y+51)/9)*ease((34-y)/24)
    nose = bridge*exp(-(x/(8.8+4.4*ease((-y-14)/24)))**2)+8.5*gaussian(a-14.5, y+42, 6.3, 6.5)
    eyes = -10.5*gaussian(a-47, y-15, 28, 12)+5.5*gaussian(a-50, y-4, 23, 11)+5*gaussian(a-44, y-37, 40, 11)
    cheeks = 9.5*gaussian(a-64, y+20, 28, 18)-5*gaussian(a-64, y+64, 19, 23)
    mouth = (6*gaussian(x, y+81, 33, 17)-1.2*gaussian(x, y+61, 3.4, 8)+3.6*gaussian(x, y+75, 23, 4.8)
        -2.6*gaussian(x, y+80.6, 30, 1.8)+5.0*gaussian(x, y+87.5, 20, 6)-3.8*gaussian(x, y+102, 21, 6))
    return nose+eyes+cheeks+mouth+8*gaussian(x, y+126, 20, 13)


def contour(y):
    """Half width, front and back at a height: a smooth curve through HERS."""
    k = 0
    while k < len(HERS)-2 and HERS[k+1][0] < y:
        k+=1
    p = [HERS[max(0, min(len(HERS)-1, k+i))] for i in (-1, 0, 1, 2)]
    t = (y-p[1][0])/(p[2][0]-p[1][0])
    found = []
    for c in (1, 2, 3):
        slope = [(p[i+1][c]-p[i-1][c])/(p[i+1][0]-p[i-1][0])*(p[2][0]-p[1][0]) for i in (1, 2)]
        found.append((2*t**3-3*t*t+1)*p[1][c]+(t**3-2*t*t+t)*slope[0]+(3*t*t-2*t**3)*p[2][c]+(t**3-t*t)*slope[1])
    return found


def hers(x, y):
    """Depth of her face at a point, in metres, for what is drawn on it."""
    my = y*1000
    my = 5+(my-5)/LONG if my < 5 else my
    mx = x*1000/narrow(my)
    w, f, r = contour(my)
    c = sqrt(max(0, 1-(mx/w)**2))
    return ((f+r)/2+(f-r)/2*c+relief(mx, my))/1000


ROUND = 160


def around(j):
    """Angle of a column of her face: finer at the front, where the features are."""
    t = j*tau/ROUND
    return t-.62*sin(t)


her_rows, measured = [], []
for a, b in zip(HERS, HERS[1:]):
    steps = max(6, round((b[0]-a[0])/2)) if -141 <= a[0] < 78 else 6
    for step in range(steps):
        y = a[0]+(b[0]-a[0])*step/steps
        w, f, r = contour(y)
        row = []
        for j in range(ROUND):
            t = around(j)
            x = w*sin(t)
            z = (f+r)/2+(f-r)/2*cos(t)
            if cos(t) > 0:
                z+=relief(x, y)
            measured.append((x, y))
            row.append((x*narrow(y)/1000, (5+(y-5)*LONG if y < 5 else y)/1000, z/1000))
        her_rows.append(row)

rows = []
for a, b in zip(profile, profile[1:]):
    for step in range(6):
        y, w, f, r = [u+(v-u)*step/6 for u, v in zip(a, b)]
        row = []
        for j in range(112):
            t = j*pi/56
            x = w*sin(t)
            z = (f+r)/2+(f-r)/2*cos(t)
            if cos(t) > 0:
                z += (14*gaussian(x, y+10, 15, 48)+27*gaussian(x, y+36, 17, 14)
                    +11*gaussian(abs(x)-17, y+42, 9, 8)
                    +6*gaussian(abs(x)-62, y+21, 34, 22)
                    +6*gaussian(abs(x)-52, y-33, 46, 12)
                    -4*gaussian(abs(x)-48, y-6, 28, 13)
                    +4*gaussian(x, y+79, 35, 14)
                    +5*gaussian(x, y+128, 32, 15)
                    -3*gaussian(abs(x)-67, y+58, 21, 23))
            row.append((x/1000, y/1000, z/1000))
        rows.append(row)
face = grid("Eleonora", her_rows, "dfa88c")
# For shaders/face.gdshader: the place on the face in the measures, in units of 400 mm, and
# then how far to the front. The first shares its name with the hair's.
place, ahead = (face.data.uv_layers.new(name=n) for n in ("Fios", "Frente"))
for corner in face.data.loops:
    x, y = measured[corner.vertex_index]
    place.data[corner.index].uv = (x/400+.5, 1-(y/400+.5))
    ahead.data[corner.index].uv = (cos(around(corner.vertex_index % ROUND)), 0)

# Locks that hang free and are carried by the hair chains (scripts/characters/physics/hair.gd).
HANGING = {"Waves", "Tail", "Tie"}


def swing(t):
    t = max(0, min(1, (t-.04)/.26))
    return t*t*(3-2*t)


locks_made = 0


def outward(p):
    """Away from her head at a point of the hair; level below the skull."""
    level = max(0, min(1, (p.y+.10)/.14))
    return Vector((p.x/.0204, (p.y-.042)/.0188*level, (p.z+.030)/.0216)).normalized()


def strand(name, path, radius, dye, segments=24, glint=None, hold=0.0, flat=None):
    """A tapering lock along `path`, with radius by position. `hold` keeps it stiff
    at the root. `flat`: how many times its radius a lock measures across and
    deep, for hair that lies in sheets instead of cords."""
    global locks_made
    points = [Vector(path(i/segments)) for i in range(segments+1)]
    if STYLE and name in HANGING:
        # Falling hair bends, it has no elbows.
        for _ in range(7):
            points = points[:1]+[(a+2*b+c)/4 for a, b, c in zip(points, points[1:], points[2:])]+points[-1:]
    rings = []
    if flat is None and name == "Comb":
        flat = (1.35, .34)
    sides = 8 if flat else 5 if STYLE and radius(.5) < .003 else 10
    normal = Vector((0, 0, 1))
    for i, p in enumerate(points):
        tangent = (points[min(i+1, segments)]-points[max(0, i-1)]).normalized()
        if abs(tangent.dot(normal)) > .98:
            normal = Vector((1, 0, 0))
        axis = tangent.cross(normal).normalized()
        normal = axis.cross(tangent).normalized()
        size = max(.0001, radius(i/segments))
        if flat:
            # Its face follows the head, and it thins out at the root.
            up = outward(p)
            across = up.cross(tangent).normalized()
            up = tangent.cross(across).normalized()
            wide, deep = size*flat[0]*min(1, .30+6*i/segments), size*flat[1]*min(1, .08+5*i/segments)
            rings.append([p+across*wide*cos(j*tau/sides)+up*(deep*sin(j*tau/sides)-(wide*cos(j*tau/sides))**2/.22) for j in range(sides)])
            continue
        rings.append([p+size*(normal*cos(j*tau/sides)+axis*sin(j*tau/sides)) for j in range(sides)])
    # Tuck the root inside its cap and close tips even in profile.
    lock = grid(name, rings, dye, cap=True)
    if STYLE:
        # Around the lock and along it, for the hair shader. The whole part of
        # y tells one lock from another.
        locks_made+=1
        layer = lock.data.uv_layers.new(name="Fios")
        # Half its width in decimetres, and 1 in the game if its end frays:
        # the exporter turns the second coordinate upside down.
        sheet = lock.data.uv_layers.new(name="Frente")
        for corner in sheet.data:
            corner.uv = (max(radius(.4), radius(.1))*flat[0]*10 if flat else 0, 0 if flat and name in HANGING else 1)
        for poly in lock.data.polygons:
            around = [lock.data.loops[l].vertex_index % sides for l in poly.loop_indices]
            wraps = len(around) == 4 and sides-1 in around and 0 in around
            for l, j in zip(poly.loop_indices, around):
                k = lock.data.loops[l].vertex_index//sides
                layer.data[l].uv = ((sides if wraps and j == 0 else j)/sides, locks_made+.98*k/segments)
    hang = name in HANGING
    if hang:
        # How freely each ring swings: rigid at the scalp, free below.
        group = lock.vertex_groups.new(name="Hang")
        for k in range(segments+1):
            # A tie starts far from the scalp: it goes whole with the braid.
            group.add([k*sides+j for j in range(sides)], 1.0 if name == "Tie" else swing((k/segments-hold)/(1-hold)), "REPLACE")
    if glint:
        # One narrow, interrupted ribbon following the lock's outer ridge.
        first = int(segments*rng.uniform(.06, .21))
        last = int(segments*rng.uniform(.69, .94))
        hair = []
        for k in range(first, last+1):
            p = points[k]
            f = (k-first)/(last-first)
            angle = rng.uniform(-.015, .015)+.35*sin(f*4)
            n = (rings[k][0]-p).normalized()
            u = (rings[k][1]-p).normalized()
            tangent = (u-n*n.dot(u)).normalized()
            hair.append([p+radius(k/segments)*1.012*(n*cos(a)+tangent*sin(a))
                         for a in (angle-.1*sin(pi*f)-.01, angle+.1*sin(pi*f)+.01)])
        ribbon = grid("Silk", hair, glint)
        if hang:
            group = ribbon.vertex_groups.new(name="Hang")
            for m, k in enumerate(range(first, last+1)):
                group.add([2*m, 2*m+1], swing(k/segments), "REPLACE")


chestnut = ["2b1716", "43221b", "5f3020", "743a23", "351b19"]
scalp = []
for k in range(33):
    phi = pi*(k/32-.5)
    scalp.append([(.151*cos(phi)*sin(j*pi/32), .045+.146*sin(phi),
                   -.068+.168*cos(phi)*cos(j*pi/32)) for j in range(64)])
RIG = {}
if STYLE:
    sys.path.insert(0, str(Path(__file__).parent))
    import hairstyles
    RIG = hairstyles.RIG.get(STYLE, {})
    hairstyles.build(STYLE, strand, grid, mesh, rng, chestnut, hers)
(root/"build").mkdir(exist_ok=True)
(root/"assets/characters").mkdir(parents=True, exist_ok=True)


def combine(objects, active):
    """Joins the pieces into `active` and simplifies them for the game."""
    bpy.ops.object.select_all(action='DESELECT')
    for item in objects:
        item.select_set(True)
    bpy.context.view_layer.objects.active = active
    if active != face:
        bpy.ops.object.modifier_apply(modifier="Contour")
    else:
        # Her face keeps its regular grid, for clean shadows under any hair.
        locks = [item for item in objects if item != active]
        for group, limit in ((locks, 150000),):
            bpy.ops.object.select_all(action='DESELECT')
            for item in group:
                item.select_set(True)
            bpy.context.view_layer.objects.active = group[0]
            if len(group) > 1:
                bpy.ops.object.join()
            print("fios:", sum(len(p.vertices)-2 for p in group[0].data.polygons), "triângulos")
            reduction = group[0].modifiers.new("Game", "DECIMATE")
            reduction.ratio = min(1.0, limit/sum(len(p.vertices)-2 for p in group[0].data.polygons))
            bpy.ops.object.modifier_apply(modifier=reduction.name)
        active.select_set(True)
        bpy.context.view_layer.objects.active = active
        bpy.ops.object.join()
        return
    bpy.ops.object.join()
    # Preserve the editable high-resolution source and simplify only the game mesh.
    triangles = sum(len(p.vertices)-2 for p in active.data.polygons)
    reduction = active.modifiers.new("Game", "DECIMATE")
    reduction.ratio = min(1.0, 24500 / triangles)
    bpy.ops.object.modifier_apply(modifier=reduction.name)
    print(active.name, "triangles", sum(len(p.vertices)-2 for p in active.data.polygons))


if not STYLE:
    for lord in ("Mindinho", "Royce"):
        bpy.ops.object.select_all(action='DESELECT')
        before = set(bpy.context.scene.objects)
        bronze = lord == "Royce"
        hair = "82746b" if bronze else "291e22"
        highlight = "aa9985" if bronze else "50383a"
        palette = [hair, "695e57", "928277", "756a62"] if bronze else [hair, "39282a", "23191c", "352527"]
        planes = []
        for row in rows:
            ring = []
            for x, y, z in row:
                jaw = gaussian(0, y+.102, 1, .05)
                x*=1.085+.22*jaw if bronze else 1+.08*jaw
                if z > 0:
                    z+=.008*gaussian(abs(x)-.05, y-.03, .048, .017)
                    z+=(.006 if bronze else .014)*gaussian(x, y+.03, .018, .031)
                    z-=.005*gaussian(abs(x)-.045, y+.064, .012, .022)
                ring.append((x, y, z))
            planes.append(ring)
        visage = grid(lord, planes, "c28d70" if bronze else "dca283")
        visage.modifiers.new("Contour", "SUBSURF").levels = 1
        grid("Cap", [[((1.03 if bronze else 1)*x, y-.008, z-.013) for x, y, z in ring] for ring in scalp], hair)
        for side in [-1, 1]:
            for i in range(24):
                a = i/23
                length = rng.uniform(.89, 1.02)
                def swept(t):
                    t*=length
                    return (side*(.119*a+.017*sin(t*pi))+.019*(1-a)*sin(5*t),
                        .091-.055*a*a+.085*sin(pi*t)-.098*t*t+.008*sin(7*a),
                        .109-.066*a*a-.27*t+.018*sin(t*6))
                strand("Comb", swept, lambda t:.026*sin(pi*t)**.5+.002, rng.choice(palette), 30, highlight)
            for i in range(14):
                a = i/13
                strand("Temple", lambda t:(side*(.108+.02*sin(t*pi)+.01*a), .084-.119*t+.035*a,
                    .063-a*.014-.123*t*a-.024*t),
                    lambda t:.018*(1-t**3), rng.choice(palette), 24, highlight)
            for i in range(14):
                a = i/13
                strand("Whisker", lambda t:(side*(.002+.067*t+.009*t*a),
                    -.053-.023*t-.011*a+.005*sin(7*t+a),
                    .144-.044*t*t+.004*sin(t*5+a)), lambda t:.006*(1-t**3),
                    rng.choice(palette), 20, highlight)
            for i in range(34):
                a = i/33
                length = rng.uniform(.91, 1.06)
                phase = rng.random()*2*pi
                def beard(t):
                    spread = .126 if bronze else .056
                    wave = .004*sin(10*t+phase)*t
                    u = a*(1-.78*t**1.6)
                    height = .061*a**3 if bronze else .033*a*a
                    return (side*(spread*u+wave), -.106+height*(1-t)-(.112 if bronze else .076)*length*t,
                            .127-(.092 if bronze else .019)*u*u-.026*t+.01*sin(t*pi)+wave)
                strand("Beard", beard, lambda t:.013*(1-t**1.5)+.0004, rng.choice(palette), 24, highlight)
        combine([obj for obj in bpy.context.scene.objects if obj not in before], visage)
        bpy.ops.export_scene.gltf(filepath=str(root/f"assets/characters/{lord}.glb"),
            export_format='GLB', export_apply=True, use_selection=True)
    sys.exit()

combine(list(bpy.context.scene.objects), face)
OUTPUT = root/("assets/characters/portrait_%s.glb"%STYLE)
if not RIG:
    bpy.ops.object.select_all(action='DESELECT')
    face.select_set(True)
    bpy.ops.export_scene.gltf(filepath=str(OUTPUT), export_format='GLB', export_apply=True, export_tangents=True, use_selection=True)
    sys.exit()

# Hair chains: LANES columns around the back of the head, each a chain of
# ROWS particles below a pinned anchor. Every bone sits at the mean of the
# hanging hair around its grid point, so the game's particles move where the
# hair actually is. Portrait axes: x, height, forward; Blender: x, -forward,
# height. All bones hang from Head at the origin with identity rest, so the
# game sets their positions directly in skeleton space.
LANES, ROWS, SPREAD, TOP = [RIG.get(key, own) for key, own in (("lanes", 9), ("rows", 6), ("spread", 1.6), ("top", .03))]
from math import atan2, floor
group = face.vertex_groups.get("Hang")


def portrait_axes(co):
    return co.x, co.z, -co.y


def grid_of(co):
    x, y, z = portrait_axes(co)
    lane = RIG["lane"](x, y, z) if "lane" in RIG else (atan2(x, -(z+.02))+SPREAD)/(2*SPREAD)*(LANES-1)
    return lane, y


hung = []
for vertex in face.data.vertices:
    w = 0.0
    for g in vertex.groups:
        if g.group == group.index:
            w = g.weight
    hung.append(w)
bottom = min(face.data.vertices[i].co.z for i, w in enumerate(hung) if w > .5)
spacing = (TOP-bottom)/ROWS


def cell(co):
    lane, y = grid_of(co)
    return (TOP-y)/spacing, lane


sums = {}
params = []
for vertex, w in zip(face.data.vertices, hung):
    if w > .3:
        row, lane = cell(vertex.co)
        params.append((row, lane, vertex.co.copy()))
        key = (round(row), round(lane))
        total, count = sums.get(key, (Vector((0, 0, 0)), 0))
        sums[key] = (total+vertex.co, count+1)


def surface(i, j):
    if (i, j) in sums:
        total, count = sums[(i, j)]
        return total/count
    near = sorted(params, key=lambda q:(q[0]-i)**2+(q[1]-j)**2)[:4]
    return sum((q[2] for q in near), Vector((0, 0, 0)))/4


def bone_name(i, j):
    return f"Anchor_{j}" if i == 0 else f"Hair_{i}_{j}"


armature = bpy.data.armatures.new("Hair")
rig = bpy.data.objects.new("Hair", armature)
bpy.context.collection.objects.link(rig)
bpy.context.view_layer.objects.active = rig
bpy.ops.object.mode_set(mode="EDIT")
head = armature.edit_bones.new("Head")
head.head, head.tail = (0, 0, 0), (0, 0, .1)
for i in range(ROWS+1):
    for j in range(LANES):
        bone = armature.edit_bones.new(bone_name(i, j))
        at = surface(i, j)
        bone.head, bone.tail = at, at+Vector((0, 0, .03))
        bone.parent = head
bpy.ops.object.mode_set(mode="OBJECT")
groups = {b.name:face.vertex_groups.new(name=b.name) for b in armature.bones}
for vertex, w in zip(face.data.vertices, hung):
    if w <= 0:
        groups["Head"].add([vertex.index], 1.0, "REPLACE")
        continue
    row, lane = cell(vertex.co)
    row = max(0.0, min(ROWS, row))
    lane = max(0.0, min(LANES-1, lane))
    i0, j0 = min(int(floor(row)), ROWS-1), min(int(floor(lane)), LANES-2)
    fr, fl = row-i0, lane-j0
    if 1-w > 0:
        groups["Head"].add([vertex.index], 1-w, "REPLACE")
    for di, a in ((0, 1-fr), (1, fr)):
        for dj, b in ((0, 1-fl), (1, fl)):
            if a*b*w > 1e-4:
                groups[bone_name(i0+di, j0+dj)].add([vertex.index], a*b*w, "ADD")
face.vertex_groups.remove(group)
face.parent = rig
face.modifiers.new("Deform", "ARMATURE").object = rig
print("cabelo:", LANES, "mechas x", ROWS, "elos, espaçamento", round(spacing, 3))
bpy.ops.object.select_all(action='DESELECT')
face.select_set(True)
rig.select_set(True)
bpy.ops.export_scene.gltf(filepath=str(OUTPUT), export_format='GLB',
    export_apply=True, use_selection=True, export_tangents=True, export_skins=True, export_animations=False)
