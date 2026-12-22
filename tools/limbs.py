"""Builds the arms and legs that every actor shares, with their bones (limbs.glb).

Run: blender --background --factory-startup --python-exit-code 1 --python tools/limbs.py"""
from math import sin, cos, tau
from pathlib import Path
import bpy

OUTPUT = Path(__file__).resolve().parents[1] / "assets/characters/limbs.glb"
OUTPUT.parent.mkdir(exist_ok=True, parents=True)
bpy.ops.wm.read_factory_settings(use_empty=True)
armature = bpy.data.armatures.new("Articulations")
rig = bpy.data.objects.new("Tailor", armature)
bpy.context.collection.objects.link(rig)
bpy.context.view_layer.objects.active = rig
bpy.ops.object.mode_set(mode="EDIT")


def joint(name, parent, x, z, length):
    bone = armature.edit_bones.new(name)
    bone.head = (x, 0, z)
    bone.tail = (x, 0, z-length)
    if parent:
        bone.parent = armature.edit_bones[parent]


joint("Root", None, 0, 0, -.1)
joint("Torso", "Root", 0, .861, -.447)
for side in (-1, 1):
    suffix = "A" if side < 0 else "B"
    joint("Arm"+suffix, "Torso", .208*side, 1.308, .247)
    joint("Elbow"+suffix, "Arm"+suffix, .208*side, 1.061, .238)
    joint("Thigh"+suffix, "Root", .088*side, .813, .38)
    joint("Knee"+suffix, "Thigh"+suffix, .088*side, .433, .372)
    joint("Ankle"+suffix, "Knee"+suffix, .088*side, .061, .061)
bpy.ops.object.mode_set(mode="OBJECT")

# Profile rings: height, width radius, depth radius, material above, forward shift.
COAT, LINING, THREAD, LEATHER, SOLE = range(5)
sleeve = [
    (.820, .025, .028, LINING), (.820, .044, .043, THREAD), (.827, .045, .043, LINING),
    (.838, .045, .044, THREAD), (.843, .046, .044, LINING), (.883, .049, .046, THREAD),
    (.888, .049, .046, LINING), (.901, .05, .047, THREAD), (.91, .051, .048, COAT),
    (.914, .046, .044, COAT), (.949, .053, .05, COAT), (.986, .056, .053, COAT),
    (1.014, .051, .05, COAT), (1.028, .053, .051, COAT), (1.04, .049, .05, COAT),
    (1.051, .05, .051, COAT), (1.061, .052, .053, COAT), (1.071, .05, .052, COAT),
    (1.084, .049, .051, COAT), (1.1, .054, .053, COAT), (1.132, .054, .055, COAT),
    (1.182, .063, .062, COAT), (1.216, .067, .065, LINING), (1.223, .068, .066, THREAD),
    (1.234, .069, .067, LINING), (1.241, .069, .067, COAT), (1.302, .072, .072, COAT)]
# Close the sleeve with a dome centred on the shoulder pivot: a sphere about
# the joint looks the same however the arm turns, so no open rim shows.
PIVOT = 1.308
sleeve += [(PIVOT+.072*sin(a), max(.003, .072*cos(a)), max(.003, .072*cos(a)), COAT)
           for a in (tau*d/360 for d in (15, 30, 45, 60, 72, 82, 89))]
leg = [
    (0, .001, .001, SOLE, .045), (0, .048, .107, SOLE, .045), (.004, .056, .114, SOLE, .045),
    (.015, .056, .115, LEATHER, .045), (.019, .055, .113, SOLE, .045),
    (.022, .055, .113, LEATHER, .045), (.035, .055, .111, LEATHER, .045),
    (.046, .053, .103, LEATHER, .042), (.053, .052, .083, LEATHER, .023),
    (.061, .05, .073, LEATHER, .014), (.074, .049, .063, LEATHER, .005),
    (.084, .048, .056, LEATHER), (.096, .049, .054, LEATHER), (.11, .051, .055, SOLE),
    (.123, .052, .056, LEATHER), (.13, .049, .052, LEATHER),
    (.176, .052, .058, LEATHER), (.227, .06, .067, LEATHER), (.288, .071, .073, LEATHER),
    (.321, .073, .072, LEATHER), (.33, .081, .081, SOLE), (.339, .08, .08, LEATHER),
    (.36, .082, .081, SOLE), (.369, .083, .082, LEATHER), (.37, .063, .065, LINING),
    (.385, .065, .065, LINING), (.407, .069, .071, LINING), (.42, .068, .073, LINING),
    (.433, .067, .072, LINING), (.446, .069, .072, LINING), (.462, .07, .07, LINING),
    (.485, .071, .072, LINING), (.54, .077, .079, LINING), (.64, .083, .09, LINING),
    (.73, .087, .094, LINING), (.82, .087, .09, LINING)]

verts, faces, dyes, weights = [], [], [], []


def smooth(z, center, half):
    t = max(0, min(1, (z-center+half)/(2*half)))
    return t*t*(3-2*t)


def stitch(side, arm):
    """One limb, as rings from top to bottom, weighted at the joints."""
    profile = sleeve if arm else leg
    suffix = "A" if side < 0 else "B"
    base = len(verts)
    count = 28
    for r, (z, width, depth, material, *shift) in enumerate(profile):
        if arm:
            w = smooth(z, 1.061, .067)
            blend = {"Arm": w, "Elbow": 1-w}
        else:
            w = smooth(z, .433, .077)
            ankle = 1-smooth(z, .092, .034)
            blend = {"Thigh": w, "Knee": 1-w-ankle, "Ankle": ankle}
        for i in range(count):
            angle = tau*i/count
            toe = not arm and z < .062
            x = sin(angle)
            y = -cos(angle)
            if toe:
                # Broaden the toe box and keep a narrow heel.
                x *= (1+.25*y*y-.08*y)
            verts.append((side*(.208 if arm else .088)+width*x,
                          y*depth-(shift[0] if shift else 0), z))
            weights.append({bone+suffix: weight for bone, weight in blend.items() if weight > 0})
            if r+1 < len(profile):
                a = base+r*count+i
                b = base+r*count+(i+1)%count
                faces.append((a, b, b+count, a+count))
                edge = arm and .843 <= z < .901 and i in (6, 7, 20, 21)
                dyes.append(THREAD if edge else material)


for side in (-1, 1):
    stitch(side, True)
    stitch(side, False)
mesh = bpy.data.meshes.new("Tailored")
mesh.from_pydata(verts, [], faces)
for name in ("Coat", "Lining", "Thread", "Leather", "Sole"):
    mesh.materials.append(bpy.data.materials.new(name))
for polygon, dye in zip(mesh.polygons, dyes):
    polygon.material_index = dye
    polygon.use_smooth = True
mesh.update()
cloth = bpy.data.objects.new("Limbs", mesh)
bpy.context.collection.objects.link(cloth)
cloth.parent = rig
cloth.modifiers.new("Deform", "ARMATURE").object = rig
groups = {bone.name: cloth.vertex_groups.new(name=bone.name) for bone in armature.bones}
for i, blend in enumerate(weights):
    assert abs(sum(blend.values())-1) < 1e-6
    for bone, w in blend.items():
        groups[bone].add([i], w, "REPLACE")
bpy.ops.export_scene.gltf(filepath=str(OUTPUT), export_format="GLB", export_yup=True,
                          export_skins=True, export_animations=False)
