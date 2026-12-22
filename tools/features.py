"""Draws Eleonora's features on the surface of her face.

Called by portrait.py -- --features. Every object keeps its origin at its own
pivot, because actor.gd moves it: the eyes close by scaling their height, the
brows and the halves of the upper lip turn, the lower lip drops. Coordinates
are the portrait's: x, height, forward, in metres; `a` runs outwards from the
middle of an eye or of the mouth. The game looks materials up by name."""
from math import sin, cos, pi, tau

EYE, BROW, LIP, LOW = (.0500, .0050), (.0505, .0380), (0, -.0780), (0, -.0890)
DYES = {"Esclera": "fbf1e6", "Iris": "4f7896", "IrisClara": "86aec4", "Aro": "22384c", "Pupila": "15101a",
        "Luz": "ffffff", "Cilio": "2a1518", "Dobra": "9c5d49", "Sombra": "cf9180", "Sobrancelha": "5d2f22",
        "Labio": "bb6862", "LabioBaixo": "cb7d74", "LabioLuz": "d68c82", "Boca": "7d3a38", "Brilho": "efc3b6", "Nariz": "cf937a", "Ponta": "efc0a8",
        "Rubor": "e0605c"}


def build(mesh, depth):
    """Every feature. `depth` gives the face's surface at a point."""
    def flat(name, dye, points, faces, pivot, side, lift):
        """A shape drawn on the face, `lift` above it; (a, b) from the pivot."""
        px, py = side*pivot[0], pivot[1]
        pz = depth(px, py)
        placed = []
        for a, b in points:
            x, y = px+(side or 1)*a, py+b
            placed.append((x-px, y-py, depth(x, y)+(lift(a, b) if callable(lift) else lift)-pz))
        obj = mesh(name, placed, faces, DYES[dye])
        obj.location = (px, -pz, py)
        obj.data.materials.clear()
        import bpy
        mat = bpy.data.materials.get(dye)
        if not mat:
            mat = bpy.data.materials.new(dye)
            mat.use_nodes = True
            rgb = tuple((v/255)**2.2 for v in bytes.fromhex(DYES[dye]))+(1,)
            mat.node_tree.nodes.get("Principled BSDF").inputs["Base Color"].default_value = rgb
        obj.data.materials.append(mat)
        return obj

    def band(low, high, n, first=0.0, last=1.0, rows=1):
        """Between two curves of (a, b) over q in 0..1. Wide shapes take more
        rows, to follow the curve of the face instead of cutting through it."""
        points, faces = [], []
        for k in range(n+1):
            q = first+(last-first)*k/n
            for j in range(rows+1):
                points.append(tuple(u+(v-u)*j/rows for u, v in zip(low(q), high(q))))
        for k in range(n):
            for j in range(rows):
                c = k*(rows+1)+j
                faces.append((c, c+1, c+rows+2, c+rows+1))
        return points, faces

    def disc(cx, cy, r, clip=lambda a, b: (a, b), n=28, stretch=1.0):
        points = [clip(cx, cy)]+[clip(cx+r*g*cos(k*tau/n), cy+r*g*stretch*sin(k*tau/n)) for g in (.4, .7, 1) for k in range(n)]
        return points, [(0, 1+k, 1+(k+1) % n) for k in range(n)]+[
            (1+g*n+k, 1+g*n+(k+1) % n, 1+g*n+n+(k+1) % n, 1+g*n+n+k) for g in (0, 1) for k in range(n)]

    # An almond that rises to its outer corner.
    left, right = -.0275, .0310

    def reach(q):
        return left+(right-left)*q

    def upper(q):
        return reach(q), .0188*max(0, sin(pi*q**.88))**.76+.0062*q-.0028

    def lower(q):
        return reach(q), -.0100*max(0, sin(pi*q**1.2))**.85+.0062*q-.0028

    def inside(a, b):
        q = min(1, max(0, (a-left)/(right-left)))
        return a, min(upper(q)[1]-.0004, max(lower(q)[1]+.0003, b))

    for side, tag in ((-1, "A"), (1, "B")):
        def draw(part, dye, shape, lift):
            flat(part+tag, dye, shape[0], shape[1], EYE, side, lift)

        draw("Eye_Esclera", "Esclera", band(lower, upper, 30, rows=6), .0014)
        centre = (.0010, .0028)
        for name, dye, r, lift in (("Aro", "Aro", .0142, .0024), ("Iris", "Iris", .0122, .0031)):
            draw("Eye_"+name, dye, disc(*centre, r, inside), lift)
        # The lower part of the iris catches the light.
        def glow(q):
            a = pi+pi*q
            return a
        draw("Eye_Clara", "IrisClara", band(
            lambda q: inside(centre[0]+.0104*cos(glow(q)), centre[1]+.0104*sin(glow(q))),
            lambda q: inside(centre[0]+.0085*cos(glow(q)), centre[1]+.0040*sin(glow(q))-.0034), 18, rows=2), .0037)
        # Fine rays give the iris depth.
        rays, webs = [], []
        for k in range(22):
            a, long = tau*k/22, .0098+.0012*(k % 3)
            for r, w in ((.0058, .055), (long, .020)):
                for d in (-w, w):
                    rays.append(inside(centre[0]+r*cos(a+d), centre[1]+r*sin(a+d)))
            webs.append((4*k, 4*k+1, 4*k+3, 4*k+2))
        draw("Eye_Raios", "Aro", (rays, webs), .0040)
        draw("Eye_Pupila", "Pupila", disc(*centre, .0058, inside), .0043)
        # Light falls from the same side in both eyes.
        draw("Eye_Luz", "Luz", disc(centre[0]-side*.0042, centre[1]+.0050, .0038, inside, 16), .0050)
        draw("Eye_Luz2", "Luz", disc(centre[0]+side*.0046, centre[1]-.0050, .0016, inside, 12), .0050)

        def line(q):
            a, b = upper(q)
            return a, b-.0010*sin(pi*q)

        def lash(q):
            a, b = upper(q)
            thick = .0016+.0046*q**1.2
            return a+.0030*q**4, b+thick+.0020*q**5
        draw("Eye_Cilio", "Cilio", band(line, lash, 32), .0052)
        for k, (q, long, turn) in enumerate(((.50, .0052, 1.30), (.64, .0070, 1.12), (.77, .0088, .94), (.88, .0104, .74), (.972, .0118, .50))):
            a, b = upper(q)
            b += .0015
            # Each lash leaves the lid sideways and curls up to its tip.
            def curl(t):
                bend = turn-.55+.95*t
                return a+long*t*cos(bend), b+long*t*sin(bend)
            draw("Eye_Fio%d" % k, "Cilio", band(
                lambda t: (curl(t)[0]+.0016*(1-t)**.8, curl(t)[1]-.0008*(1-t)),
                lambda t: (curl(t)[0]-.0016*(1-t)**.8, curl(t)[1]+.0008*(1-t)), 8), .0062)
        draw("Eye_Baixo", "Dobra", band(lambda q: (lower(q)[0], lower(q)[1]-.0011*q), lambda q: (lower(q)[0], lower(q)[1]+.0003), 20, .25, 1), .0042)

        def crease(q):
            a, b = upper(q)
            return a*1.03, b+.0050+.0022*q
        draw("Eye_Dobra", "Dobra", band(crease, lambda q: (crease(q)[0], crease(q)[1]+.0011*sin(pi*q)), 24, .06, .97), .0016)
        draw("Eye_Sombra", "Sombra", band(upper, crease, 24), .0011)

        # A long, light arch, fuller by the nose.
        def arch(q):
            return -.0265+.0640*q, .0085*sin(pi*q**1.15*.92)-.0060*q-.0010
        def width(q):
            return .0032*(1-q**1.6)*min(1, .40+3*q)+.0006
        flat("Brow"+tag, "Sobrancelha", *band(lambda q: (arch(q)[0], arch(q)[1]-width(q)), lambda q: (arch(q)[0], arch(q)[1]+width(q)), 26), BROW, side, .0022)

        # Blush: ellipses of thin colour, one inside the other, over the cheek.
        for k, r in enumerate((1.0, .82, .64)):
            flat("Cheek%d%s" % (k, tag), "Rubor", *disc(.0070, 0, .0300*r, n=30, stretch=.62), (.0640, -.0330), side, .0012+.0004*k)

        # Half of the upper lip, with its bow.
        mouth = .0300

        def bow(q):
            a = mouth*q
            # A shallow bow that thins out long before the corner.
            top = .0060+.0016*sin(pi/2*min(1, q/.30)) if q < .30 else .0076*(1-((q-.30)/.70)**1.45)
            return a, top-.0040+.0066*q**2.2

        def seam(q):
            return mouth*q, -.0040-.0011*sin(pi*q)+.0004*(1-q)+.0066*q**2.2
        flat("LipSeam"+tag, "Boca", *band(lambda q: (seam(q)[0], seam(q)[1]-.0008*(1-q*.6)), lambda q: (seam(q)[0], seam(q)[1]+.0005*(1-q*.6)), 20), LIP, side, .0052)
        flat("Lip"+tag, "Labio", *band(seam, bow, 20, rows=3), LIP, side, lambda a, b: .0024+.0022*max(0, 1-(a/.026)**2))

    # The nose, seen from the front: the shadow under the tip, one side, a light.
    flat("Nose_Base", "Nariz", *band(lambda q: (-.0100+.0200*q, -.0065-.0022*sin(pi*q)+.0022*abs(2*q-1)), lambda q: (-.0100+.0200*q, -.0055+.0034*abs(2*q-1)**1.5), 16), (0, -.0400), 0, .0016)
    flat("Nose_Lado", "Nariz", *band(lambda q: (.0082+.0030*q, .0105-.0155*q), lambda q: (.0082+.0030*q+.0016*sin(pi*q), .0105-.0155*q), 12), (0, -.0400), 0, .0016)

    def rim(q):
        return -.0230+.0460*q, .0070+.0024*abs(2*q-1)**2

    def full(q):
        c = 2*q-1
        return -.0230+.0460*q, .0070-.0140*max(0, 1-abs(c)**2.1)**.9+.0024*c*c

    def inner(q, high):
        # The lit middle of the lower lip, a third of its height.
        c = 2*q-1
        return -.0165+.0330*q, (.0012 if high else -.0002)+(.0021 if high else -.0021)*(1-c*c)
    print("boca", depth(0, -.082))
    flat("LipLow", "LabioBaixo", *band(full, rim, 30, rows=4), LOW, 0, lambda a, b: .0022+.0030*max(0, 1-(a/.023)**2))
    flat("LipLow_Luz", "LabioLuz", *band(lambda q: inner(q, False), lambda q: inner(q, True), 20, rows=2), LOW, 0, .0058)
    flat("LipLow_Brilho", "Brilho", *band(lambda q: (-.0070+.0085*q, .0012-.0006*sin(pi*q)), lambda q: (-.0070+.0085*q, .0012+.0006*sin(pi*q)), 10), LOW, 0, .0064)
