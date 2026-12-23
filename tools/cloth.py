"""Binds the garments to bones: hem, cape and mantle (*_cloth.glb).

Run: blender --background --factory-startup --python-exit-code 1 --python tools/cloth.py

Goes after lords.py; wardrobe.py calls bind() for each dress. The unbound garments stay as fallbacks."""
from math import atan2, cos, sin, tau, floor
from pathlib import Path
import bpy
from mathutils import Vector
from mathutils.bvhtree import BVHTree

ASSETS = Path(__file__).resolve().parents[1] / "assets/characters"
# Cape width at shoulders and hem, height of hem, skirt depth below the waist.
CUTS = {
    "counsel": (.226, .302, -.703, .526),
    "bronze": (.226, .342, -.568, .228),
}
ROWS = {"Train": 8, "Hem": 3}
LANES = {"Train": 7, "Hem": 8}


def name(panel, row, lane):
    return f"{panel}_{row}_{lane}" if row else "Pin"


def train(position, cut):
    """Cape coordinates: t runs from the pinned shoulders (0) to the hem (1),
    u across the lanes from the actor's -X edge."""
    x, y, z = position
    shoulder, width, bottom, length = cut
    t = min(1, max(0, (.39-z)/(.39-bottom)))
    half = (LANES["Train"]-1)/2
    u = max(0, min(2*half, half+half*x/(shoulder+(width-shoulder)*t)))
    return t, u


def rig(cut, cape):
    """Train bones sit on the cape surface itself (the mean of the vertices
    around each grid point), so the game's cloth particles collide where the
    fabric actually is, wrapped edges and folds included."""
    shoulder, width, bottom, length = cut
    sums = {}
    params = []
    panels = ROWS if cape else {"Hem": ROWS["Hem"]}
    for vertex in cape.data.vertices if cape else []:
        t, u = train(vertex.co, cut)
        params.append((t*ROWS["Train"], u, vertex.co.copy()))
        key = (round(t*ROWS["Train"]), round(u))
        total, count = sums.get(key, (Vector((0, 0, 0)), 0))
        sums[key] = (total+vertex.co, count+1)

    def surface(i, j):
        if (i, j) in sums:
            total, count = sums[(i, j)]
            return total/count
        # Curved corners leave a bin empty: average the four nearest vertices.
        near = sorted(params, key=lambda p: (p[0]-i)**2+(p[1]-j)**2)[:4]
        return sum((p[2] for p in near), Vector((0, 0, 0)))/4
    armature = bpy.data.armatures.new("Cloth")
    obj = bpy.data.objects.new("Cloth", armature)
    bpy.context.collection.objects.link(obj)
    bpy.context.view_layer.objects.active = obj
    bpy.ops.object.mode_set(mode="EDIT")
    pin = armature.edit_bones.new("Pin")
    pin.head, pin.tail = (0, 0, 0), (0, 0, .1)
    for panel in panels:
        for i in range(1, ROWS[panel]+1):
            t = i/ROWS[panel]
            for j in range(LANES[panel]):
                bone = armature.edit_bones.new(name(panel, i, j))
                if panel == "Train":
                    x, y, z = surface(i, j)
                else:
                    angle = tau*j/LANES[panel]
                    x, y, z = (.16+.15*t)*sin(angle), -(.12+.12*t)*cos(angle), -length*t
                bone.head, bone.tail = (x, y, z), (x, y, z+.045)
                bone.parent = pin
    # Anchors mark the pinned top edge of the train for the game's cloth
    # solver; no vertex is weighted to them.
    for j in range(LANES["Train"]) if cape else []:
        bone = armature.edit_bones.new(f"Anchor_{j}")
        x, y, z = surface(0, j)
        bone.head, bone.tail = (x, y, z), (x, y, z+.045)
        bone.parent = pin
    # Shoulder pivots match the limb rig (A is the actor's -X side). The
    # mantle's shoulder caps turn with the upper arm instead of cutting it.
    # The cape's upper corners have their own pivots there, which only turn
    # back, so an arm swinging behind lifts the corner instead of crossing it.
    for suffix, side in (("A", -1), ("B", 1)):
        for part in ("Shoulder", "Cape"):
            bone = armature.edit_bones.new(part+suffix)
            bone.head, bone.tail = (.208*side, 0, .447), (.208*side, 0, .492)
            bone.parent = pin
    bpy.ops.object.mode_set(mode="OBJECT")
    return obj


def weights(panel, position, cut):
    """Bilinear weights use geometric coordinates, so vertices split at seams
    or material boundaries receive identical motion. The first row is pinned."""
    x, y, z = position
    shoulder, width, bottom, length = cut
    if panel == "Train":
        t, u = train(position, cut)
    else:
        t = min(1, max(0, -z/length))
        u = (atan2(x, -y)/tau % 1)*LANES[panel]
    v = t*ROWS[panel]
    i, j = floor(v), floor(u)
    result = {}
    for row, a in [(i, 1-v+i), (i+1, v-i)]:
        for lane, b in [(j, 1-u+j), (j+1, u-j)]:
            if a*b > 1e-7:
                key = name(panel, row, lane%LANES[panel])
                result[key] = result.get(key, 0)+a*b
    assert 1 <= len(result) <= 4 and abs(sum(result.values())-1) < 1e-5
    if panel == "Train" and "Pin" in result:
        c = min(1, max(0, (abs(x)-.1)/.12))
        c = c*c*(3-2*c)
        if c > 0:
            share = result.pop("Pin")
            if c < 1:
                result["Pin"] = share*(1-c)
            result["CapeB" if x > 0 else "CapeA"] = share*c
    return result


def shoulder(position):
    """Mantle weights: the collar stays pinned, the caps follow each arm."""
    x = position[0]
    t = min(1, max(0, (abs(x)-.085)/.13))
    w = t*t*(3-2*t)
    result = {"Pin": 1-w} if w < 1 else {}
    if w > 0:
        result["ShoulderB" if x > 0 else "ShoulderA"] = w
    return result


def clear(cape, bodies, margin=.014):
    """Lift the cape off the bodice at rest: any vertex closer to the body
    surface than the margin, or behind it, moves out along the outward normal."""
    tree = BVHTree.FromObject(bodies, bpy.context.evaluated_depsgraph_get())
    moved = 0
    for vertex in cape.data.vertices:
        point = vertex.co
        found = tree.find_nearest(point)
        if found[0] is None:
            continue
        location, normal = found[0], found[1]
        radial = Vector((location.x, location.y, 0))
        if radial.length < 1e-6:
            continue
        if normal.dot(radial) < 0:
            normal = -normal
        gap = (point-location).dot(normal)
        if gap < margin:
            vertex.co = point+normal*(margin-gap)
            moved += 1
    return moved


# The dome that closes each sleeve (tools/limbs.py) around the arm pivot, in
# Blender axes (x across, y depth, z up): centre and radii.
BALLS = [((side*.208, 0, .447), (.072, .072, .072)) for side in (-1, 1)]


def drape(mesh, margin=.012, step=.04, rounds=200, decay=.995):
    """Lift the fabric over the sleeve domes.

    Each vertex moves away from a point inside the chest below its shoulder,
    up and out, until it clears the dome grown by the margin (the exit of a
    ray from inside a sphere). The lift is stored on a grid of directions
    from that point (azimuth, elevation, in radians of `step`), taking the
    largest need in each cell and spreading it smoothly to the cells around;
    every vertex then reads the grid. Layers lying along one direction rise
    together, so gathered folds keep their order and nothing folds at the
    dome's rim. A vertex never ends lower than its own need."""
    from math import atan2, asin, floor
    data = mesh.data
    roots = {1: Vector((.1, 0, .33)), -1: Vector((-.1, 0, .33))}
    cells = {}
    entries = []
    for vertex in data.vertices:
        side = 1 if vertex.co.x >= 0 else -1
        ray = (vertex.co-roots[side]).normalized()
        need = 0.0
        for centre, radii in BALLS:
            d = vertex.co-Vector(centre)
            radius = radii[0]+margin
            if d.length < radius:
                b = d.dot(ray)
                need = max(need, -b+(b*b-(d.length_squared-radius*radius))**.5)
        u = atan2(ray.y, ray.x)/step
        v = asin(max(-1, min(1, ray.z)))/step
        entries.append((vertex, side, ray, u, v, need))
        if need > 0:
            key = (side, round(u), round(v))
            cells[key] = max(cells.get(key, 0.0), need)
    if not cells:
        return 0
    floor_ = dict(cells)
    lift = dict(cells)
    for _ in range(rounds):
        grown = {}
        for (side, i, j) in set(k for c in lift for k in
                                [(c[0], c[1]+di, c[2]+dj) for di in (-1, 0, 1) for dj in (-1, 0, 1)]):
            around = [lift.get((side, i+di, j+dj), 0.0) for di, dj in ((1, 0), (-1, 0), (0, 1), (0, -1))]
            value = decay*(.5*lift.get((side, i, j), 0.0)+.125*sum(around))
            value = max(value, floor_.get((side, i, j), 0.0))
            if value > 1e-4:
                grown[(side, i, j)] = value
        lift = grown

    def read(side, u, v):
        i, j = floor(u), floor(v)
        fu, fv = u-i, v-j
        return sum(lift.get((side, i+di, j+dj), 0.0)*(fu if di else 1-fu)*(fv if dj else 1-fv)
                   for di in (0, 1) for dj in (0, 1))

    moved = 0
    for vertex, side, ray, u, v, need in entries:
        amount = max(need, read(side, u, v))
        if amount > 1e-5:
            vertex.co += ray*amount
            moved += 1
    data.update()
    return moved


def tuck(cape, mantle, margin=.01):
    """The cape hangs from under the mantle: a cape vertex with mantle fabric
    between it and the body axis (it would show through the mantle) moves to
    just inside that fabric."""
    tree = BVHTree.FromObject(mantle, bpy.context.evaluated_depsgraph_get())
    moved = 0
    for vertex in cape.data.vertices:
        point = vertex.co
        inward = -Vector((point.x, point.y, 0))
        if inward.length < 1e-6:
            continue
        inward.normalize()
        hit = tree.ray_cast(point, inward, Vector((point.x, point.y, 0)).length)
        if hit[0] is not None:
            vertex.co = hit[0]+inward*margin
            moved += 1
    return moved


def slight(mesh, face):
    """Whether a face is thread, bead or gauze, which casts no shade on cloth."""
    return mesh.data.materials[face.material_index].name.startswith(("Ouro", "Prata", "Broche", "Pedra", "Tule"))


def weave(rays=16, reach=.10):
    """Gives every garment what the cloth shader reads.

    First map: metres along the cloth, for thread and wrinkles. Second map:
    how open each point is to the light (x), and a mark that it is cloth (y).
    The cape shades itself but nothing under it, as it blows away."""
    meshes = [m for m in bpy.context.scene.objects if m.type == "MESH"]
    points, faces = [], []
    for mesh in meshes:
        if mesh.name != "Cape" and not mesh.name.startswith("Sleeve"):
            base = len(points)
            points.extend(v.co.copy() for v in mesh.data.vertices)
            # Embroidery lies on the cloth and must not darken it.
            faces.extend([base+i for i in p.vertices] for p in mesh.data.polygons if not slight(mesh, p))
    worn = BVHTree.FromPolygons(points, faces)
    ways = []
    for k in range(rays):
        # Directions spread evenly over the half sphere, denser on top.
        r, a = ((k+.5)/rays)**.5, 2.399963*k
        ways.append((r*cos(a), r*sin(a), (1-r*r)**.5))
    for mesh in meshes:
        data = mesh.data
        alone = mesh.name == "Cape" or mesh.name.startswith("Sleeve")
        tree = BVHTree.FromPolygons([v.co for v in data.vertices], [p.vertices for p in data.polygons if not slight(mesh, p)]) if alone else worn
        known = {}
        for vertex in data.vertices:
            key = tuple(round(c, 4) for c in vertex.co)
            if key in known:
                continue
            up = vertex.normal.copy()
            if up.dot(Vector((vertex.co.x, vertex.co.y, .02))) < 0:
                up = -up
            side = up.orthogonal().normalized()
            across = up.cross(side)
            start = vertex.co+up*.003
            if mesh.name.startswith("SleeveHang"):
                known[key] = 1.0
                continue
            open_ = 0
            for x, y, z in ways:
                hit = tree.ray_cast(start, side*x+across*y+up*z, reach)
                open_ += 1 if hit[0] is None else hit[3]/reach*.6
            known[key] = open_/rays
        while data.uv_layers:
            data.uv_layers.remove(data.uv_layers[0])
        cloth_, light = data.uv_layers.new(name="Cloth"), data.uv_layers.new(name="Light")
        around = .0667 if mesh.name.startswith("Sleeve") else .20
        for face in data.polygons:
            first = None
            for loop in face.loop_indices:
                p = data.vertices[data.loops[loop].vertex_index].co
                a = atan2(p.x, -p.y)
                first = a if first is None else first
                a += tau*round((first-a)/tau)
                cloth_.data[loop].uv = (a*around, p.z)
                light.data[loop].uv = (known[tuple(round(c, 4) for c in p)], 0)


def bind(identifier, cut):
    """Garments without a cape have no mantle either, and may bring sleeve
    pieces (Sleeve*), which stay unbound for actor.gd to hang on the arms."""
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=str(ASSETS / (identifier+".glb")))
    bound = set()
    for mesh in bpy.context.scene.objects:
        if mesh.type == "MESH":
            mesh.data.transform(mesh.matrix_world)
            mesh.matrix_world.identity()
    body = [m for m in bpy.context.scene.objects if m.name in {"Robe", "Doublet", "Cuirass"}]
    cape = bpy.context.scene.objects.get("Cape")
    if cape:
        fit(identifier, cape, body)
    elif bpy.context.scene.objects.get("Mantle"):
        mantle = bpy.context.scene.objects["Mantle"]
        print(identifier, "manto", drape(mantle, .02), clear(mantle, body[0], .012))
    weave()
    arm = rig(cut, cape)
    for mesh in list(bpy.context.scene.objects):
        if mesh.name not in {"Cape", "Robe", "Doublet", "Cuirass", "Mantle"}:
            continue
        panel = {"Cape": "Train", "Mantle": "Mantle"}.get(mesh.name, "Hem")
        bound.add(panel)
        mesh.data.transform(mesh.matrix_world)
        mesh.matrix_world.identity()
        mesh.parent = arm
        mesh.modifiers.new("Tailoring", "ARMATURE").object = arm
        groups = {b.name: mesh.vertex_groups.new(name=b.name) for b in arm.data.bones}
        for vertex in mesh.data.vertices:
            chosen = shoulder(vertex.co) if panel == "Mantle" else weights(panel, vertex.co, cut)
            for key, influence in chosen.items():
                groups[key].add([vertex.index], influence, "REPLACE")
    assert bound-{"Mantle"} == (set(ROWS) if cape else {"Hem"})
    bpy.ops.export_scene.gltf(filepath=str(ASSETS / (identifier+"_cloth.glb")),
                              export_format="GLB", export_yup=True, export_skins=True,
                              export_animations=False, export_influence_nb=4)


def fit(identifier, cape, body):
    """Moves cape and mantle out of the body, and says how much was moved."""
    print(identifier, "capa afastada do corpo em", clear(cape, body[0]), "vértices")
    mantle = bpy.context.scene.objects.get("Mantle")
    if not mantle:
        print(identifier, "ombros cobertos: capa", drape(cape, .012), "fora do corpo", clear(cape, body[0], .010))
        return
    print(identifier, "ombros cobertos: manto", drape(mantle, .02), "capa", drape(cape, .012),
          "manto fora do corpo", clear(mantle, body[0], .02))
    # Between bodice and mantle the gap is narrow: alternate both passes with
    # small margins until neither moves anything, then make sure of the mantle.
    for round in range(6):
        tucked = tuck(cape, mantle, .006)
        cleared = clear(cape, body[0], .004)
        print(identifier, "rodada", round, "sob o manto", tucked, "fora do corpo", cleared)
        if not tucked and not cleared:
            break
    tuck(cape, mantle, .004)


if __name__ == "__main__":
    for identifier, cut in CUTS.items():
        bind(identifier, cut)
