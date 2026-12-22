"""Sews the council's and the knights' outfits (counsel.glb and bronze.glb).

Run: blender --background --factory-startup --python-exit-code 1 --python tools/lords.py

cloth.py binds them afterwards."""
from math import cos, sin, pi, tau
from pathlib import Path
import bpy
from mathutils import Vector

OUT = Path(__file__).resolve().parents[1] / "assets/characters"
OUT.mkdir(parents=True, exist_ok=True)


def dye(name, rgb, metal=0.0):
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    shader = mat.node_tree.nodes.get("Principled BSDF")
    mat.diffuse_color = tuple((x/255)**2.2 for x in bytes.fromhex(rgb)) + (1,)
    shader.inputs["Base Color"].default_value = mat.diffuse_color
    shader.inputs["Metallic"].default_value = metal
    shader.inputs["Roughness"].default_value = .72 - .5 * metal
    return mat


class Tailor:
    """Gathers the faces of one outfit, piece by piece."""

    def __init__(self, knight):
        self.vertices, self.faces, self.indices = [], [], []
        self.textiles = [
            dye("Bronze brunido", "bc7746", .62) if knight else dye("Seda", "255452"),
            dye("Ouro velho", "e6ba76", .55),
            dye("Couro", "3d2925") if knight else dye("Veludo", "142d34"),
            dye("Manto", "532b29" if knight else "17283d"),
            dye("Tinta", "271c1b" if knight else "101c29"),
            dye("Ferro", "858890", .74) if knight else dye("Prata", "e1ded5", .65),
            dye("Patina", "80503a", .43) if knight else dye("Brocado", "3d7771"),
        ]

    def patch(self, n, m, coord, tint, wrap=True):
        width = n if wrap else n+1
        start = len(self.vertices)
        for row in range(m+1):
            for col in range(width):
                self.vertices.append(Vector(coord(col/n, row/m)))
                if col < n and row < m:
                    a = start + row * width + col
                    b = start + row * width + (col+1) % width
                    self.faces.append((a, b, b+width, a+width))
                    self.indices.append(tint(col, row) if callable(tint) else tint)

    def oval(self, center, radii, angle, tint):
        def point(u, v):
            a, b = tau*u, pi*(v-.5)
            x, y, z = radii[0]*cos(b)*cos(a), radii[1]*cos(b)*sin(a), radii[2]*sin(b)
            return (center[0]+x*cos(angle)+z*sin(angle), center[1]+y,
                    center[2]+z*cos(angle)-x*sin(angle))
        self.patch(10, 6, point, tint)

    def finish(self, name, pivot=(0, 0, 0)):
        """Turns the faces gathered so far into an object with its own pivot."""
        mesh = bpy.data.meshes.new(name)
        mesh.from_pydata([v-Vector(pivot) for v in self.vertices], [], self.faces)
        for mat in self.textiles:
            mesh.materials.append(mat)
        for poly, index in zip(mesh.polygons, self.indices):
            poly.material_index = index
            poly.use_smooth = True
        mesh.update()
        obj = bpy.data.objects.new(name, mesh)
        bpy.context.collection.objects.link(obj)
        obj.location = pivot
        self.vertices.clear()
        self.faces.clear()
        self.indices.clear()


def outfit(knight):
    """The whole outfit: a knight's cuirass or a councillor's doublet."""
    bpy.ops.wm.read_factory_settings(use_empty=True)
    t = Tailor(knight)
    # Tailored from hem to neckline. Each course gives height, width and depth.
    hem = -.216 if knight else -.44
    profile = [
        (hem, .252, .21), (hem+.012, .25, .21), (hem+.033, .248, .205),
        (-.105, .211, .166), (.01, .191, .137), (.07, .169, .124),
        (.073, .177, .131), (.081, .177, .131), (.134, .173, .13),
        (.141, .173, .129), (.144, .163, .12), (.184, .165, .123),
        (.24, .173, .132), (.32, .187, .145), (.395, .202, .153),
        (.467, .212, .138), (.52, .2, .11), (.54, .107, .09),
        (.55, .102, .087), (.597, .093, .079), (.604, .092, .078),
        (.604, .061, .044)]

    def doublet(u, v):
        s = v*(len(profile)-1)
        k = min(int(s), len(profile)-2)
        z, w, d = (a+(b-a)*(s-k) for a, b in zip(profile[k], profile[k+1]))
        angle = u*tau
        pleat = .011*max(0, 1-s/5)*cos(angle*(16 if knight else 12))
        if knight:
            # Central ridge of the breastplate and flared laminated tassets.
            d += .018*max(0, cos(angle))**24*max(0, 1-abs(s-13.5)/3.5)
            z += .012*max(0, 1-s/4)*cos(8*angle)
        else:
            z -= .086*max(0, -cos(angle))*max(0, 1-s/4)
        return ((w+pleat)*sin(angle), -(d+pleat)*cos(angle), z)

    def pattern(i, j):
        seam = min(i, 191-i)
        if j in (0, 6, 8, 17, 19):
            return 1
        if j in (5, 7, 9):
            return 2
        if j == 18:
            return 2 if seam%6 < 5 else 1
        if j == 20:
            return 4
        if knight:
            if j < 5:
                return 4 if seam%12 == 0 else 6 if seam%12 == 1 else 2
            if seam in (0, 24, 49, 70):
                return 6
            return 0
        if seam in (0, 7, 20):
            return 1
        if seam < 7 or j == 1:
            return 2
        return 6 if seam%12 == 0 else 0

    t.patch(192, len(profile)-1, doublet, pattern)
    # Brass studs and a dark inset buckle.
    for i in range(24):
        x, y, z = doublet(i/24, 7.5/21)
        t.oval((x, y, z), (.006, .006, .006), 0, 1)
    t.oval((0, -.135, .108), (.055, .011, .033), 0, 1)
    t.oval((0, -.143, .108), (.044, .009, .025), 0, 4)
    for side in (-1, 1):
        t.oval((side*.011, -.152, .108), (.005, .005, .023), side*.56, 1)
    if knight:
        # Incised angular signs repeated down both sides of the breastplate.
        for side in (-1, 1):
            for i in range(5):
                x, y, z = doublet(side*.078, (11.65+i*.65)/21)
                t.oval((x, y-.002, z), (.003, .003, .018), 0, 4)
                for j in (-1, 1):
                    t.oval((x+side*.007, y+.001, z+j*.004),
                           (.0025, .0035, .011), side*j*.84, 4)
                t.oval((x*1.33, y+.018, z), (.007, .008, .007), 0, 1)
        for i in range(16):
            x, y, z = doublet((i+.5)/16, 2.55/21)
            t.oval((x, y, z), (.008, .008, .008), 0, 1)
    else:
        for i in range(8):
            x, y, z = doublet(0, (10.7+i*.55)/21)
            t.oval((x, y-.004, z), (.01, .007, .01), 0, 1)
            for side in (-1, 1):
                t.oval((side*.021, y-.004, z), (.020, .003, .003), 0, 1)
                t.oval((side*.033, y-.003, z+.007), (.004, .004, .012), side*.94, 1)
    t.finish("Cuirass" if knight else "Doublet")

    # The mantle is cut higher in front, with overlapping gathered folds.
    def mantle(u, v):
        a = tau*u
        front = max(0, cos(a))**4
        r = (.009 if knight else .006)*sin(6*pi*v)
        w = .264-.16*v+r
        d = .176-.081*v+r
        z = .379+.17*v+.078*front*(1-v)
        if not knight:
            z += .046*sin(a)*front*(1-v)
        return (w*sin(a), -d*cos(a), z)

    t.patch(112, 24, mantle, lambda i, j: 1 if j == 1 else 4 if j in (0, 2, 8, 16) else 3)
    if knight:
        for side in (-1, 1):
            t.oval((side*.116, -.161, .458), (.035, .016, .035), 0, 1)
            t.oval((side*.116, -.172, .458), (.027, .014, .027), 0, 6)
            t.oval((side*.116, -.185, .458), (.014, .007, .014), 0, 1)
        for i in range(-7, 8):
            t.oval((i*.015, -.18+.019*(i/7)**2, .415+.043*(i/7)**2),
                   (.011, .007, .006), -i*.08, 1 if i%2 else 5)
    else:
        # A silver spray of long leaves pinned to the left of the throat.
        for i in range(7):
            a = (i-3)*.34
            t.oval((.072+.024*sin(a), -.178-.002*(i%2), .466+.024*cos(a)),
                   (.006, .006, .028), a, 5)
        t.oval((.072, -.183, .463), (.015, .01, .015), 0, 1)
        t.oval((.072, -.193, .463), (.009, .006, .009), 0, 0)
    t.finish("Mantle")

    def cloak(u, v):
        s = 1-2*u
        w = .226+(.116 if knight else .076)*(1-v)
        y = .127 + (.173 if knight else .144)*(1-v)
        y += (.015+.012*(1-v))*cos(s*6*pi)-.077*s*s
        z = .499-(1-v)*(1.067 if knight else 1.202)
        return (w*s, y, z+.089*s*s*(1-v))

    def braid(i, j):
        if i in (1, 94) or j == 1:
            return 1
        return 4 if i < 4 or i >= 92 or j < 3 else 3

    t.patch(96, 40, cloak, braid, False)
    t.finish("Cape", (0, .1, .48))
    path = OUT/("bronze.glb" if knight else "counsel.glb")
    bpy.ops.export_scene.gltf(filepath=str(path), export_format="GLB", export_yup=True)


outfit(False)
outfit(True)
