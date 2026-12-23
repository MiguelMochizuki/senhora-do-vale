"""Sculpts the heads of the northern cast, one .glb for each.

Run: blender --background --factory-startup --python-exit-code 1 --python tools/north_faces.py

Same scale and axes as portrait.py."""
from pathlib import Path
from math import cos, sin, tau, exp, pi, radians
from random import Random
from mathutils import Vector
import bpy
import sys

out = Path(__file__).resolve().parents[1] / "assets" / "characters"
bpy.ops.wm.read_factory_settings(use_empty=True)
rng = Random(303)


def strand(path, radius, dye):
    samples = [Vector(path(i/15)) for i in range(16)]
    axis = Vector((1, 0, 0))
    rows = []
    for k, point in enumerate(samples):
        tangent = (samples[min(15, k+1)] - samples[max(0, k-1)]).normalized()
        other = tangent.cross(axis).normalized()
        axis = other.cross(tangent)
        r = radius * (1 - .98*(k/15)**2)
        rows.append([point+r*(axis*cos(i*tau/8)+other*sin(i*tau/8)) for i in range(8)])
    surface(rows, dye)


def surface(rows, dye):
    """A closed surface through rows of points."""
    n, base = len(rows[0]), len(verts)
    for row in rows:
        verts.extend((x, -z, y) for x, y, z in row)
    for k in range(len(rows)-1):
        for i in range(n):
            a, b = base+k*n+i, base+k*n+(i+1)%n
            faces.append((a, b, b+n, a+n))
            colors.append(dye)
    faces.extend([tuple(base+i for i in reversed(range(n))),
                  tuple(len(verts)-n+i for i in range(n))])
    colors.extend([dye, dye])


def bump(x, y, w, h):
    return exp(-(x/w)**2-(y/h)**2)


def skull(jaw, brow, nose):
    """The head, from jaw to crown, by width of jaw, brow and nose."""
    profile = [(-.157, .015, .099, .067), (-.134, .073, .121, -.01),
               (-.106, .09*jaw, .129, -.059), (-.079, .104*jaw, .134, -.105),
               (-.035, .116, .132, -.134), (.007, .121, .134, -.141), (.044, .125, .139, -.145),
               (.084, .122, .126, -.132), (.127, .101, .103, -.119),
               (.151, .073, .067, -.078), (.168, .007, .005, -.009)]
    rows = []
    for low, high in zip(profile, profile[1:]):
        for k in range(5):
            y, w, front, back = [a+(b-a)*k/5 for a, b in zip(low, high)]
            ring = []
            for i in range(76):
                t = tau*i/76
                x = w*sin(t)
                z = (front+back+(front-back)*cos(t))/2
                if cos(t) > 0:
                    z += (.017*bump(x, y+.004, .016, .051)+nose*bump(x, y+.036, .019, .014)
                          +.012*bump(abs(x)-.018, y+.041, .01, .008)
                          +brow*bump(abs(x)-.05, y-.032, .043, .014)
                          -.005*bump(abs(x)-.05, y-.005, .03, .014)
                          +.006*bump(abs(x)-.064, y+.024, .032, .019)
                          -.006*bump(abs(x)-.055, y+.063, .022, .024))
                ring.append((x, y, z))
            rows.append(ring)
    surface(rows, 0)


def wavy(count, across, fringe, curl, length):
    """Short hair swept from the parting, in waves: a fringe and two sides."""
    for s in [-1, 1]:
        for i in range(count):
            a = i/(count-1)
            turn = rng.random()*tau
            strand(lambda t:(s*(a*.128+.022*sin(pi*t)+curl*cos(t*11+turn)),
                             across-.05*a*a+.088*sin(pi*t)-(.13+fringe*(1-a))*t*t+curl*sin(t*13+turn),
                             .102-.05*a*a-(.262-fringe*1.1*(1-a))*t), .024, rng.choice([1, 1, 2]))
        for i in range(14):
            a = i/13
            turn = rng.random()*tau
            reach = length+rng.random()*.04
            strand(lambda t:(s*(.127+.012*sin(5*t+turn)+curl*sin(t*12+turn)), .086-t*reach,
                             .05-.196*a-.03*t), .023, rng.choice([1, 1, 2]))


def stubble(length, spread, radius):
    for s in [-1, 1]:
        for i in range(25):
            a = i/24
            drop = rng.uniform(.8, 1.1)*length
            strand(lambda t:(s*spread*a*(1-.3*t), -.1+.066*a*a-t*drop,
                             .126-.096*a*a-.018*t), radius, rng.choice([1, 1, 2]))
        for i in range(9):
            a = i/8
            strand(lambda t:(s*(.003+.05*t), -.056-.018*t-.007*a, .146-.035*t*t), .0055, 1)


def unkempt():
    """Uncut hair that falls from the parting all round the head, down to the
    nape, so that no scalp shows from any side."""
    for layer, (count, lift, fall) in enumerate([(30, 1.03, .175), (26, 1.09, .135), (17, 1.13, .08)]):
        for s in [-1, 1]:
            for i in range(count):
                a = min(1, max(0, (i+rng.uniform(-.3, .3))/(count-1)))
                around = radians(48+132*a)
                tilt = radians(50-78*a+rng.uniform(-4, 4))
                root = Vector((s*.03, cos(tilt), sin(tilt)))
                rim = Vector((s*sin(around), -.12, cos(around)))
                drop = fall*rng.uniform(.8, 1.2)
                turn = rng.random()*tau
                front = max(0, 1-a*3.2)

                def path(t):
                    over = root.lerp(rim, min(1, t/.62)).normalized()
                    hang = max(0, t-.5)/.5
                    wave = .005*sin(9*t+turn)
                    return (over.x*(.146*lift+.004*front)+s*wave,
                            .046+over.y*(.142*lift+.012*front)-drop*hang**1.3,
                            -.057+over.z*(.154*lift+.020*front)+wave-.012*hang*(1-a))
                strand(path, .021-.002*layer, rng.choice([1, 1, 2]))
    # Loose locks beside the face, not over it.
    for s in [-1, 1]:
        for i in range(5):
            a = i/4
            strand(lambda t:(s*(.03+.075*sin(min(1, 1.5*t)*pi/2)+.018*a+.006*sin(8*t+i)),
                             .172-.012*a-.02*t-(.17+.05*a)*t*t,
                             .082+.05*sin(pi*min(1, 1.2*t))-.03*a-.035*t), .015, rng.choice([1, 2]))


def southron(role):
    """The faces of Castle Black. All invented for this game."""
    surface([[(.146*cos(phi)*sin(t), .046+.142*sin(phi), -.057+.154*cos(phi)*cos(t))
              for t in (j*tau/40 for j in range(40))]
             for phi in (pi*(k/24-.5) for k in range(25))], 1)
    if role == "Jon":
        wavy(26, .09, .012, .011, .17)
        stubble(.03, .108, .013)
    elif role == "Miguel":
        wavy(28, .093, .05, .008, .1)
    elif role == "Harry":
        wavy(28, .112, 0, .005, .135)
    elif role == "Sam":
        wavy(24, .088, .02, .004, .1)
        stubble(.018, .112, .011)
    else:
        wavy(22, .086, .004, .004, .08)
        stubble(.075, .115, .017)


def style(role):
    """Hair and beard of one of the cast."""
    if role in ("Jon", "Miguel", "Harry", "Sam", "Irmao"):
        southron(role)
        return
    guard = role == "Sentinela"
    surface([[(.146*cos(phi)*sin(t), .046+.142*sin(phi), -.057+.154*cos(phi)*cos(t))
              for t in (j*tau/40 for j in range(40))]
             for phi in (pi*(k/24-.5) for k in range(25))], 1)
    if guard:
        for h, r, w, d in [(.034, .053, .148, 3), (.083, .116, .15, 4), (.192, .033, .036, 3)]:
            surface([[(rad*sin(t), y, rad*1.16*cos(t)-.018)
                     for t in (j*tau/36 for j in range(36))]
                     for y, rad in [(h, r), (h+r*.04, w), (h+.018, w)]], d)
        surface([[(r*sin(t), h, r*1.16*cos(t)-.018)
                 for t in (j*tau/36 for j in range(36))]
                 for h, r in [(.06, .146), (.13, .136), (.18, .091), (.214, .01)]], 3)
    if role == "Theon":
        unkempt()
    for s in [-1, 1]:
        if role in ("Roose", "Ramsay"):
            for i in range(24):
                a = i/23
                curl = .014 if role == "Ramsay" else .004
                start = .114 if role == "Roose" else .087
                strand(lambda t:(s*(a*.13+.017*sin(pi*t)+curl*cos(t*13+a*7)),
                                 start-.063*a*a+.093*sin(pi*t)-.145*t*t+curl*sin(t*19+a*8),
                                 .101-.052*a*a-.273*t), .024, rng.choice([1, 1, 2]))
        for i in range(0 if role == "Theon" else 13):
            a = i/12
            reach = .12+rng.random()*.053
            strand(lambda t:(s*(.125+.011*sin(6*t+a)), .081-t*reach,
                             .061-.207*a-.04*t), .023, rng.choice([1, 1, 2]))
        if role in ("Sentinela", "Theon"):
            for i in range(21):
                a = i/20
                length = rng.uniform(.083, .106) if guard else rng.uniform(.046, .065)
                strand(lambda t:(s*.111*a*(1-.43*t), -.102+.054*a*a-t*length,
                                 .125-.084*a*a-.025*t), .016, rng.choice([1, 1, 2]))


for role, params, palette in [
    ("Roose", (1.07, .007, .032), ["c9957c", "665853", "ad9e91"]),
    ("Ramsay", (1.02, .009, .019), ["ddb099", "302122", "482f2e"]),
    ("Theon", (.93, .005, .027), ["c8a48d", "695044", "886857"]),
    ("Sentinela", (1.12, .008, .022), ["af7962", "3d2e25", "4c362d", "42434a", "ab8c7e"]),
    ("Jon", (.97, .009, .021), ["d3a98b", "2a1f1c", "3d2c27"]),
    ("Miguel", (.95, .004, .024), ["d9a88a", "3a2620", "543a2f"]),
    ("Harry", (1.03, .006, .02), ["dfb193", "a57b4a", "c79a62"]),
    ("Sam", (1.24, .004, .02), ["dcae96", "4a342a", "5f4638"]),
    ("Irmao", (1.1, .01, .027), ["b98a72", "4b4540", "6b645c"])]:
    # Naming roles after -- builds only those.
    if "--" in sys.argv and role not in sys.argv[sys.argv.index("--")+1:]:
        continue
    verts, faces, colors = [], [], []
    skull(*params)
    style(role)
    mesh = bpy.data.meshes.new(role)
    mesh.from_pydata(verts, [], faces)
    for dye in palette:
        mat = bpy.data.materials.new(dye)
        mat.node_tree.nodes.get("Principled BSDF").inputs["Base Color"].default_value = tuple((v/255)**2.2 for v in bytes.fromhex(dye))+(1,)
        mesh.materials.append(mat)
    for poly, index in zip(mesh.polygons, colors):
        poly.material_index = index
        poly.use_smooth = True
    mesh.update()
    obj = bpy.data.objects.new(role, mesh)
    bpy.context.collection.objects.link(obj)
    obj.select_set(True)
    bpy.ops.export_scene.gltf(filepath=str(out/(role+".glb")), export_format="GLB", use_selection=True)
    obj.select_set(False)
