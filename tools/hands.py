"""Models the hand that every actor shares (hand.glb).

Run: blender --background --factory-startup --python-exit-code 1 --python tools/hands.py

The left hand, hanging relaxed from the wrist at the origin: x away from the
body, y backwards, z up; the palm looks at the thigh. actor.gd mirrors it for
the other side. Palm and fingers have materials of their own, so that a
glove may leave the fingers bare."""
from math import sin, cos, pi, radians
from pathlib import Path
import bpy
from mathutils import Vector

OUT = Path(__file__).resolve().parents[1] / "assets/characters/hand.glb"
bpy.ops.wm.read_factory_settings(use_empty=True)


def dye(name, color):
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    rgb = tuple((c/255)**2.2 for c in bytes.fromhex(color))+(1,)
    mat.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = rgb
    return mat


def ball(pos, size, turn=None):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=20, ring_count=12, radius=1, location=pos)
    obj = bpy.context.object
    obj.scale = size
    if turn:
        obj.rotation_mode = "QUATERNION"
        obj.rotation_quaternion = turn
    return obj


def limb(points, radii, flat=1.0):
    """Beads close together along a bent line; the remesh melts them."""
    made = []
    for (p, q), (a, b) in zip(zip(points, points[1:]), zip(radii, radii[1:])):
        count = max(2, int((q-p).length/.0022))
        for k in range(count+1):
            t = k/count
            r = a+(b-a)*t
            made.append(ball(p.lerp(q, t), (r*flat, r, r)))
    return made


parts, nails, ring_at = [], [], None
wrist = [Vector((0, -.013, .020)), Vector((0, -.004, .020)), Vector((0, .006, .020)), Vector((0, .013, .020))]
knuckles = [(-.0285, -.079), (-.0095, -.084), (.0090, -.081), (.0260, -.073)]
lengths = [(.034, .021, .018), (.038, .024, .019), (.035, .023, .019), (.027, .017, .017)]
for k, ((y, z), long) in enumerate(zip(knuckles, lengths)):
    knuckle = Vector((.002-.0015*abs(k-1.2), y, z))
    middle = wrist[k].lerp(knuckle, .5)+Vector((.002, 0, 0))
    parts += limb([wrist[k], middle, knuckle], [.0150, .0125, .0092], .92)
    line, angle, p = [knuckle], radians(8+3*k), knuckle.copy()
    spread = (-.10, -.03, .04, .12)[k]
    for bone, bend in zip(long, (0, 17+3*k, 15+2*k)):
        angle += radians(bend)
        way = Vector((-sin(angle), spread, -cos(angle))).normalized()
        p = p+way*bone
        line.append(p.copy())
    thick = .0078-(.0009 if k == 3 else 0)
    parts += limb(line, [thick*1.05, thick*.93, thick*.86, thick*.68])
    out = Vector((cos(angle), 0, -sin(angle)))
    nails.append((line[-1]-way*.0062+out*thick*.56, way, out, thick))
    if k == 2:
        ring_at = (line[0].lerp(line[1], .55), (line[1]-line[0]).normalized(), thick)
thumb = [Vector((-.004, -.014, -.012)), Vector((-.012, -.036, -.043)), Vector((-.017, -.044, -.071)), Vector((-.020, -.043, -.093))]
parts += limb(thumb, [.0150, .0115, .0090, .0068])
way = (thumb[3]-thumb[2]).normalized()
out = Vector((.45, -.89, .1)).normalized()
nails.append((thumb[3]-way*.0055+out*.0056, way, out, .0082))
# The pads of the palm.
parts += [ball((-.0085, -.022, -.034), (.0105, .0140, .0250)), ball((-.0080, .017, -.036), (.0095, .0120, .0270))]
bpy.ops.object.select_all(action="DESELECT")
for part in parts:
    part.select_set(True)
bpy.context.view_layer.objects.active = parts[0]
bpy.ops.object.join()
hand = bpy.context.object
bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
for kind, values in (("REMESH", {"mode": "VOXEL", "voxel_size": .00125}), ("SMOOTH", {"factor": .5, "iterations": 7}),
                     ("DECIMATE", {"ratio": .09})):
    modifier = hand.modifiers.new(kind, kind)
    for key, value in values.items():
        setattr(modifier, key, value)
    bpy.ops.object.modifier_apply(modifier=kind)
hand.name = hand.data.name = "Hand"
hand.data.materials.clear()
for mat in (dye("Palma", "dfa88c"), dye("Dedos", "dfa88c")):
    hand.data.materials.append(mat)
for face in hand.data.polygons:
    x, y, z = face.center
    face.use_smooth = True
    face.material_index = 1 if z < -.088 or (y < -.036 and z < -.050) else 0
print("mão:", len(hand.data.polygons), "faces")
tint = dye("Unha", "e0a593")
polish = []
for at, way, out, thick in nails:
    side = way.cross(out)
    from mathutils import Matrix
    turn = Matrix((side, way, out)).transposed().to_quaternion()
    polish.append(ball(at, (thick*.56, thick*.82, thick*.22), turn))
bpy.ops.object.select_all(action="DESELECT")
for nail in polish:
    nail.select_set(True)
bpy.context.view_layer.objects.active = polish[0]
bpy.ops.object.join()
bpy.context.object.name = "Nails"
bpy.context.object.data.materials.append(tint)
at, way, thick = ring_at
bpy.ops.mesh.primitive_torus_add(location=at, rotation=way.to_track_quat("Z", "Y").to_euler(), major_radius=thick*1.02,
                                 minor_radius=.0011, major_segments=24, minor_segments=8)
band = bpy.context.object
stone = ball(at+Vector((thick*1.12, 0, 0)), (.0022, .0036, .0046))
band.select_set(True)
bpy.context.view_layer.objects.active = band
bpy.ops.object.join()
band.name = "Ring"
band.data.materials.append(dye("Prata", "d4dbe2"))
for obj in bpy.context.scene.objects:
    for face in obj.data.polygons:
        face.use_smooth = True
bpy.ops.export_scene.gltf(filepath=str(OUT), export_format="GLB", export_yup=True)
