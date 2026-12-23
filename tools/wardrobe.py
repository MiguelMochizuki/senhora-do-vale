"""Sews Eleonora's other outfits, after docs/arte/ELEONORA_LOOKS.md.

Run: blender --background --factory-startup --python-exit-code 1 --python tools/wardrobe.py -- ID...

Each becomes ID_cloth.glb, bound by tools/cloth.py. Local origin at the
waist; x across, y backwards, z up. Pieces named Sleeve* sit at the arm and
elbow pivots and are hung on the arms by scripts/characters/actor.gd.
Materials whose name starts with Tule are drawn as gauze."""
from math import sin, cos, pi, tau, exp, asin, sqrt, floor
from pathlib import Path
from random import Random
import sys
import bpy
from mathutils import Vector
sys.path.insert(0, str(Path(__file__).parent))
import cloth

SKIN = "dfa88c"
verts, faces, dyes = [], [], []
rng = Random(5)


def fabric(name, color):
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    shader = mat.node_tree.nodes.get("Principled BSDF")
    shader.inputs["Base Color"].default_value = tuple((c/255)**2.2 for c in bytes.fromhex(color))+(1,)
    metal = name.startswith(("Prata", "Ouro"))
    shader.inputs["Metallic"].default_value = .55 if metal else .15 if name.startswith("Broche") else 0
    shader.inputs["Roughness"].default_value = .5
    return mat


def flush(name):
    """Everything gathered so far becomes one object; dyes are 'Name:hex'."""
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata(verts, [], faces)
    order = sorted(set(dyes))
    for dye in order:
        known = bpy.data.materials.get(dye.split(":")[0])
        mesh.materials.append(known or fabric(*dye.split(":")))
    for poly, dye in zip(mesh.polygons, dyes):
        poly.material_index = order.index(dye)
        poly.use_smooth = True
    mesh.update()
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(obj)
    verts.clear(), faces.clear(), dyes.clear()
    return obj


def grid(n, m, point, dye, loop=True):
    """A surface from point(u, v), closed around u when `loop`."""
    base, width = len(verts), n if loop else n+1
    for j in range(m+1):
        for i in range(width):
            verts.append(Vector(point(i/n, j/m)))
    for j in range(m):
        for i in range(n):
            colour = dye((i+.5)/n, (j+.5)/m) if callable(dye) else dye
            if colour:
                a, b = base+j*width+i, base+j*width+(i+1) % width
                faces.append((a, b, b+width, a+width))
                dyes.append(colour)


def ball(pos, size, dye, n=10, m=7):
    grid(n, m, lambda u, v: (pos[0]+size[0]*cos(pi*(v-.5))*cos(tau*u), pos[1]+size[1]*cos(pi*(v-.5))*sin(tau*u),
                             pos[2]+size[2]*sin(pi*(v-.5))), dye)


CLOSED = [(.474, .217, .122, .003), (.522, .180, .099, 0), (.539, .098, .086, 0), (.584, .077, .070, 0),
          (.59, .076, .069, 0), (.598, .075, .067, 0), (.598, .044, .042, 0)]
OPEN = [(.474, .217, .122, .003), (.522, .170, .097, 0), (.540, .096, .079, 0), (.557, .062, .059, 0),
        (.580, .050, .049, 0), (.620, .046, .046, 0), (.655, .046, .046, -.006), (.690, .040, .040, -.014)]


class Gown:
    """The body of a dress: a smooth lofted surface and things sewn on it."""

    def __init__(self, hem=(.361, .289), waist=1.0, fold=1.0, pleats=16, open_neck=False, train=0.0, bottom=-.797):
        """The body's rings from hem to neck, changed by these measures."""
        w, d = hem
        k = (w-.184)/(.361-.184)
        e = (d-.124)/(.289-.124)
        rows = [(-.797, .361, .289, 0, .032), (-.51, .287, .224, 0, .026), (-.26, .235, .181, 0, .018), (-.08, .208, .145, 0, .012),
                (.018, .184, .124, 0, .007), (.095, .145, .104, 0, .002), (.155, .139, .101, 0, 0),
                (.202, .145, .108, .002, 0), (.28, .164, .123, .012, 0), (.346, .18, .137, .018, 0), (.4, .189, .139, .013, 0)]
        self.rows = []
        for z, a, b, off, f in rows:
            if z < .018:
                a, b = .184+(a-.184)*k, .124+(b-.124)*e
            if .018 <= z < .25:
                a, b = a*waist, b*waist
            self.rows.append((z, a, b, off, f*fold))
        self.rows += [(z, a, b, off, 0) for z, a, b, off in (OPEN if open_neck else CLOSED)]
        self.pleats, self.train, self.bottom, self.open = pleats, train, bottom, open_neck

    def size(self, z):
        r = self.rows
        k = 0
        while k < len(r)-2 and r[k+1][0] < z:
            k += 1
        t = min(1, max(0, (z-r[k][0])/max(1e-6, r[k+1][0]-r[k][0])))
        p = [r[max(0, min(len(r)-1, k+i))] for i in (-1, 0, 1, 2)]
        if z > .46:
            return [a+(b-a)*t for a, b in zip(p[1][1:], p[2][1:])]
        return [.5*(2*b+(c-a)*t+(2*a-5*b+4*c-d)*t*t+(3*b-a-3*c+d)*t**3) for a, b, c, d in zip(p[0][1:], p[1][1:], p[2][1:], p[3][1:])]

    def at(self, a, z, lift=0.0):
        """Point at angle a (0 in front, towards her left) and height z."""
        w, d, off, fold = self.size(z)
        # Cloth hangs in round tubes with sharp valleys between them.
        ripple = fold*(2*abs(cos((self.pleats*a+1.1*sin(3*a)+z)/2))-1)*(.82+.18*sin(5*a+1))
        x, y = (w+ripple+lift)*sin(a), -(d+ripple+lift)*cos(a)-off
        if self.train and z < -.45:
            s = ((-.45-z)/.347)**1.7*max(0, -cos(a))**1.3
            y += self.train*s
            x *= 1+.25*s
            z -= .046*s
        return Vector((x, y, z))

    def turn(self, x, z):
        """The front angle where the surface is x from the middle."""
        return asin(max(-.999, min(.999, x/self.size(z)[0])))

    def sew(self, dye, n=208, neck=None):
        """Makes the faces, each coloured by dye(angle, height); None leaves a hole.

        Points next to the edge of `neck` move onto it, for a clean cut."""
        top = self.rows[-1][0]
        levels = [self.bottom+(.02-self.bottom)*k/26 for k in range(26)]+[.02+(top-.02)*k/64 for k in range(65)]
        if not self.open:
            levels.append(top+1e-4)

        def point(u, v):
            z = levels[round(v*(len(levels)-1))]
            if z > top:
                w, d = .063, .055
                return Vector((w*sin(tau*u), -d*cos(tau*u), top))
            a = tau*u if u <= .5 else tau*(u-1)
            if neck and abs(a) < neck.wide+tau/n and neck.low-.01 < z < neck.top:
                t = max(0, (z-neck.low)/(neck.top-neck.low))
                edge = neck.wide*t**(1/neck.bend)*(1 if a >= 0 else -1)
                if t > 0 and abs(edge-a) <= .5*tau/n:
                    a = edge
                elif abs(neck.edge(a)-z) <= .5*(top-.02)/64:
                    z = neck.edge(a)
            return self.at(a, z)

        def colour(u, v):
            k = v*(len(levels)-1)
            z = (levels[int(k)]+levels[min(len(levels)-1, int(k)+1)])/2
            a = tau*u if u < .5 else tau*(u-1)
            return dye(a, z)
        grid(n, len(levels)-1, point, colour)
        if not self.open:
            # The same neck as in the open dresses, standing inside the collar.
            rings = OPEN[3:]

            def throat(u, v):
                k = min(int(v*(len(rings)-1)), len(rings)-2)
                z, w, d, off = [a+(b-a)*(v*(len(rings)-1)-k) for a, b in zip(rings[k], rings[k+1])]
                return Vector((w*sin(tau*u), -d*cos(tau*u)-off, z))
            grid(64, 4*(len(rings)-1), throat, "Pele:"+SKIN)

    def trace(self, path, width, dye, lift=.004, n=60, taper=False, loop=False):
        """A ribbon laid along (a, z) points; path is a function of t."""
        points = [self.at(*path(k/n), lift) for k in range(n+1)]
        base = len(verts)
        for k, p in enumerate(points):
            a, _ = path(k/n)
            before = points[k-1] if k else (points[n-1] if loop else p)
            after = points[k+1] if k < n else (points[1] if loop else p)
            out = Vector((sin(a), -cos(a), 0))
            side = (after-before).cross(out)
            side = side.normalized() if side.length > 1e-9 else Vector((0, 0, 1))
            w = width/2*(sin(pi*min(1, max(0, .06+.94*k/n)))**.6 if taper else 1)
            # The middle stands above the edges, as couched thread does.
            verts.extend([p-side*w, p+out*min(.0022, .45*w), p+side*w])
        for k in range(n):
            for q in (0, 1):
                faces.append((base+3*k+q, base+3*k+q+1, base+3*k+q+4, base+3*k+q+3))
                dyes.append(dye)

    def ring(self, z, width, dye, lift=.004, dip=0.0, n=120):
        self.trace(lambda t: (tau*t-pi, z-dip*exp(-abs((tau*t-pi)/.30))), width, dye, lift, n, loop=True)

    def leaf(self, a, z, long, wide, tilt, dye, lift=.0045):
        """A pointed petal; tilt 0 points up, positive leans to her left."""
        w = self.size(z)[0]
        base = len(verts)
        for k in range(7):
            t = k/6
            s = max(.0004, wide*sin(pi*t)**.8)
            for q in (-s, 0, s):
                along, across = long*(t-.5), q
                high = 0 if q else min(.0024, .5*s)
                verts.append(self.at(a+(along*sin(tilt)+across*cos(tilt))/w, z+along*cos(tilt)-across*sin(tilt), lift+high))
        for k in range(6):
            for q in (0, 1):
                faces.append((base+3*k+q, base+3*k+q+1, base+3*k+q+4, base+3*k+q+3))
                dyes.append(dye)

    def curl(self, a, z, size, flip, dye, width=.0055, lift=.0045):
        """A curl of wind: a tail that winds into a spiral."""
        w = self.size(z)[0]

        def path(t):
            if t < .4:
                f = t/.4
                x, y = -1.5+1.5*f, -.55*(1-f)**2-1
            else:
                f = (t-.4)/.6
                r = 1-.72*f
                x, y = r*sin(4.4*f*1.45), -r*cos(4.4*f*1.45)
            return a+flip*size*x/w, z+size*y
        self.trace(path, width, dye, lift, 34, taper=True)

    def neckline(self, half, level, dye, width=.012, shoulder=.538):
        """The edge of an open square neckline, all the way round."""
        a = self.turn(half, level)
        b = self.turn(half, .515)
        corners = [(-b, shoulder), (-b, .50), (-a, level+.006), (-a*.93, level), (a*.93, level), (a, level+.006), (b, .50), (b, shoulder)]
        for p, q in zip(corners, corners[1:]):
            self.trace(lambda t: (p[0]+(q[0]-p[0])*t, p[1]+(q[1]-p[1])*t), width, dye, .0045, 12)
        self.trace(lambda t: (b+(tau-2*b)*t, shoulder), width, dye, .0045, 60)

    def bare(self, a, z, half, level, shoulder=.538):
        if z > shoulder:
            return True
        # The same slanted line that neckline() sews over the edge.
        low, high = self.turn(half, level), self.turn(half, .515)
        return z > level and abs(a) < low+(high-low)*min(1, max(0, (z-level)/(.50-level)))


def sleeve(name, side, rows, dye, n=36, ruffle=0.0, waves=0, shift=(0, 0), hang=None):
    """A tube around an arm pivot. rows: (height, radius across, radius deep).
    hang(a) stretches it downwards by angle, for bells and pointed cuffs."""
    def point(u, v):
        k = v*(len(rows)-1)
        i = min(int(k), len(rows)-2)
        z, rx, ry = [p+(q-p)*(k-i) for p, q in zip(rows[i], rows[i+1])]
        a = tau*u
        r = 1+ruffle*v*cos(waves*a)
        drop = hang(a)*v if hang else 0
        return side*shift[0]*v+rx*r*sin(a)*side, -ry*r*cos(a)+shift[1]*v, z-drop
    grid(n, (len(rows)-1)*3, point, dye)
    if name:
        flush(name+("A" if side < 0 else "B"))


def cape(bottom, wide, back, dye, gap=0.0, folds=1.0, n=128):
    def point(u, v):
        s = 2*u-1
        width = wide-(wide-.239)*v
        fold = folds*(.029-.020*v)*(2*abs(cos((s*7*pi+.6*v+.7*sin(3*s))/2))-1)
        return s*width, back-(back-.143)*v-.105*s*s+fold, bottom+(.495-bottom)*v+.13*s*s*(1-v)*min(1, .3-bottom)+.009*sin(11*s)*(1-v)
    grid(n, 80, point, lambda u, v: None if abs(2*u-1) < gap else dye(u, v), False)
    return point


def mantle(dye, low=.351, tall=.2, dip=.104, rough=0.0, wide=.306, edge=None):
    def point(u, v):
        a = tau*u
        d = max(0, cos(a))**3
        wave = .011*sin(6*pi*v)
        r = rough*(sin(23*a+17*v)+sin(41*a-29*v+1)+sin(13*a+47*v))*sin(pi*min(1, v*1.1+.05))
        return ((wide-(wide-.102)*v+wave+r)*sin(a), -(.162-.066*v+wave+r)*cos(a)-.031*d*(1-v), low+tall*v+dip*d*(1-v)-.018*d*v+r*.6)
    grid(128 if rough else 96, 30, point, dye)
    return point


def tufts(point, count, dyes_, long, low=0.0, high=1.0):
    """Fur: small pointed locks lying down over a surface point(u, v)."""
    for _ in range(count):
        u, v = rng.random(), low+(high-low)*rng.random()
        p, up, along = Vector(point(u, v)), Vector(point(u, min(1, v+.02))), Vector(point((u+.01) % 1, v))
        down = (p-up).normalized()
        side = (along-p).normalized()
        out = side.cross(down)
        if out.dot(Vector((p.x, p.y, .15))) < 0:
            out = -out
        size = long*rng.uniform(.6, 1.2)
        down = (down+side*rng.uniform(-.45, .45)).normalized()
        base = len(verts)
        w = size*.30
        verts.extend([p+side*w+out*.002, p-side*w+out*.002, p+out*size*.34+down*size*.2, p+down*size+out*size*.22])
        for f in ((0, 1, 2), (0, 2, 3), (1, 3, 2)):
            faces.append(tuple(base+i for i in f))
            dyes.append(rng.choice(dyes_))


def hood(dye, lining, rim=None, size=1.0):
    """Lowered: a wide roll of cloth from collar to collar, deep at the back."""
    def point(u, v):
        a = pi+(u-.5)*2*2.45
        back = max(0, -cos(a))**1.2
        t = tau*v
        r, h = .020+.048*back*size, .024+.080*back*size
        reach = .118+.052*back*size
        z = .560-.050*back
        fold = .006*sin(9*a+2*sin(t))*back
        return ((reach+(r+fold)*cos(t))*sin(a)*1.05, -(reach*.92+(r+fold)*cos(t))*cos(a), z+h*sin(t))
    grid(72, 28, lambda u, v: point(u, v), lambda u, v: lining if .20 < v < .62 else dye, False)
    if rim:
        tufts(lambda u, v: point(u, .10+.14*v), 520, rim, .030)


def buttons(gown, heights, dye, r=.0065, a=0.0):
    for z in heights:
        p = gown.at(a, z, .003)
        ball(p, (r, r*.7, r), dye, 8, 5)


def lace(gown, low, high, dye, wide=.024, rows=9):
    step = (high-low)/rows
    for k in range(rows):
        z = low+k*step
        for s in (-1, 1):
            gown.trace(lambda t: (s*wide*(1-2*t)/gown.size(z)[0], z+step*t), .0055, dye, .0055+.001*(s > 0), 6)
        for s in (-1, 1):
            ball(gown.at(s*wide/gown.size(z)[0], z, .003), (.0045, .003, .0045), dye, 6, 4)


def buckle(gown, z, dye, wide=.030, tall=.030):
    w = gown.size(z)[0]
    c = [(-wide/w, z-tall), (wide/w, z-tall), (wide/w, z+tall), (-wide/w, z+tall), (-wide/w, z-tall)]
    for p, q in zip(c, c[1:]):
        gown.trace(lambda t: (p[0]+(q[0]-p[0])*t, p[1]+(q[1]-p[1])*t), .008, dye, .017, 4)
    gown.trace(lambda t: (-.2*wide/w+1.2*wide/w*t, z), .006, dye, .019, 4)


# --- the outfits ----------------------------------------------------------


class Tube(Gown):
    """An upper sleeve, to be sewn on like a gown: a tube round the arm."""

    def __init__(self, side, rx, ry):
        """The body's rings from hem to neck, changed by these measures."""
        self.side, self.rx, self.ry = side, rx, ry

    def size(self, z):
        return self.rx, self.ry, 0, 0

    def at(self, a, z, lift=0.0):
        rx, ry = self.size(z)[:2]
        return Vector((self.side*(rx+lift)*sin(a), -(ry+lift)*cos(a), z))


def wing(gown, a, z, side, size, dye, lift=.0045):
    """A half-open wing: an arched arm with two rows of feathers under it."""
    w = gown.size(z)[0]
    arm = lambda t: (.08+.80*t, .10+.30*sin(pi*min(1, t*1.15)*.62))
    for row, (count, near, far, wide) in enumerate(((8, .34, .74, .105), (7, .20, .36, .095))):
        for k in range(count):
            f = k/(count-1)
            x, y = arm(f)
            # From hanging straight, by the body, to pointing outwards.
            turn, long = 2.95-1.35*f**1.2, near+(far-near)*f
            gown.leaf(a+side*size*(x+long/2*sin(turn))/w, z+size*(y+long/2*cos(turn)), size*long, size*wide/2, side*turn, dye, lift+.0012*row)
    gown.trace(lambda t: (a+side*size*arm(t)[0]/w, z+size*arm(t)[1]), size*.075, dye, lift+.0026, 24, taper=True)


PUFF = [(.0800, .004, .004), (.0770, .024, .024), (.0660, .047, .047), (.0440, .068, .068), (.0100, .080, .080), (-.040, .083, .084),
        (-.100, .076, .077), (-.170, .068, .069), (-.236, .064, .065)]


def puff(side, dye):
    """An upper sleeve gathered over the shoulder, down to the elbow."""
    arm = Fitted(side, PUFF)

    def point(u, v):
        z = .080-.316*v
        crown = max(0, 1-abs(z-.012)/.085)
        return arm.at(tau*u, z, .0045*crown*(2*abs(cos(9*tau*u))-1))
    grid(108, 34, point, dye)


def undersleeve(side, dye, metal):
    """A close sleeve from elbow to wrist, edged at the cuff."""
    lower = Fitted(side, [(.03, .040, .041), (.012, .055, .056), (-.03, .065, .065), (-.09, .066, .064), (-.150, .057, .056), (-.244, .0500, .049)])
    grid(44, 28, lambda u, v: lower.at(tau*u, .03-.275*v), dye)
    for z, wide in ((-.172, .0032), (-.239, .0070)):
        lower.trace(lambda t: (tau*t-pi, z), wide, metal, .002, 60, loop=True)
    return lower


def banquete():
    """Midnight velvet under a train of chiffon, feathers of silver thread."""
    velvet, silver, chiffon, pearl = "Veludo:2a3354", "Prata:9ca3b3", "Tule azul:4a5c98", "Pedra:eef0f4"
    g = Gown(hem=(.405, .325), fold=1.25, pleats=15, open_neck=True, train=.85)
    half, level = .112, .455
    g.sew(lambda a, z: "Pele:"+SKIN if g.bare(a, z, half, level) else velvet, 240)
    g.neckline(half, level, silver, .007)
    # Plumage lies round the neckline in two rows, longest in the middle.
    for row in range(2):
        for k in range(17):
            x = (-.104+.208*k/16)*(1-.10*row)
            long = (.050-.012*row)*(1-.35*abs(x)/.104)
            g.leaf(g.turn(x, level-.03), level-.010-.022*row-long/2, long, .0050, .85*x/.104, silver, .0045+.001*(1-row))
    for s in (-1, 1):
        for k in range(5):
            g.leaf(s*g.turn(half+.012, .47+.012*k), .462+.013*k, .030, .0045, s*(1.0+.10*k), silver)
        # The seams that shape the body, in thin thread.
        g.trace(lambda t: (s*(.12+.50*t), .060+.380*t-.05*sin(pi*t)), .0032, silver, .003, 50)
    for k in range(9):
        # A spray of feathers falls down the front and thins out.
        for s in (-1, 1):
            z = .372-.029*k
            g.leaf(s*(.052-.0045*k)/g.size(z)[0]*.55, z, .034-.0018*k, .0036, s*(2.75-.03*k), silver)
        ball(g.at(0, .384-.029*k, .004), (.0026-.0001*k,)*3, pearl, 8, 6)
    # Over the hem the feathers lie thick, then rise and scatter into stars.
    for row, (count, long, wide) in enumerate(((78, .100, .0060), (70, .080, .0050), (56, .060, .0042), (40, .046, .0034), (26, .036, .0028))):
        for k in range(count):
            a = tau*(k+.5*(row % 2))/count-pi
            loose = .012*row
            g.leaf(a+rng.uniform(-loose, loose), -.722+.082*row+rng.uniform(-loose, loose), long, wide, rng.uniform(-.10, .10)*(1+row)+.16*(1 if k % 2 else -1), silver)
    for k in range(120):
        a, t = tau*rng.random(), rng.random()**1.5
        ball(g.at(a, -.36+.36*t, .002), (.0021-.0008*t,)*3, pearl, 6, 5)
    g.ring(-.788, .009, silver, .004)
    # A belt of links that falls to a point.
    for k in range(52):
        a = tau*k/52-pi
        z = .108-.060*exp(-abs(a/.30))
        g.leaf(a, z, .018, .0050, pi/2, silver, .007)
        if k % 2:
            ball(g.at(a+tau/104, .108-.060*exp(-abs((a+tau/104)/.30)), .010), (.0032,)*3, pearl, 8, 6)
    for k in range(6):
        ball(g.at(0, .034-.026*k, .008), (.0045, .004, .0085) if k % 2 else (.0034,)*3, pearl if k % 2 else silver, 8, 6)
    # The second train: chiffon from the back of the waist, over the velvet.
    def veil(u, v):
        a = pi+(u-.5)*2*1.25
        z = .085-.870*v
        return g.at(a, z, .010+.030*v+.010*v*cos(22*a))
    grid(96, 40, veil, chiffon, False)
    for u in (0, 1):
        cord(lambda t: veil(u, t), .0032, silver, 80)
    cord(lambda t: veil(t, 1), .0040, silver, 160)
    flush("Robe")
    for s in (-1, 1):
        name = "A" if s < 0 else "B"
        puff(s, velvet)
        epaulet = Fitted(s, PUFF)
        for row in range(2):
            for k in range(16):
                epaulet.leaf(tau*(k+.5*row)/16, .020-.034*row, .050, .0052, 0, silver, .008-.001*row)
        flush("SleeveArm"+name)
        lower = undersleeve(s, velvet, silver)
        for k in range(12):
            lower.leaf(tau*k/12, -.205, .046, .0048, .12*(1 if k % 2 else -1), silver, .003)
        back = lambda a: .36*(.5-.5*cos(a))**1.4
        rows = [(.004, .064, .066), (-.05, .066, .070), (-.12, .076, .088), (-.20, .092, .116), (-.27, .104, .134)]
        sleeve(None, s, rows, chiffon, 64, .09, 13, (.016, .02), back)
        rim = lambda t: Vector((s*.016+.104*(1+.09*cos(13*tau*t))*sin(tau*t)*s, -.134*(1+.09*cos(13*tau*t))*cos(tau*t)+.02, -.27-back(tau*t)))
        cord(rim, .0034, silver, 120)
        cord(lambda t: Vector((s*.066*sin(tau*t), -.068*cos(tau*t), .004)), .0060, silver, 48)
        flush("SleeveElbow"+name)


def corte():
    """Lavender velvet, plain but for the neckline and the upper arm."""
    velvet, silver, lined, gauze = "Veludo lavanda:a29eb4", "Prata:989eab", "Seda cinza:a5a2b4", "Tule lavanda:bdb6d2"
    pearl = "Pedra:eceef4"
    g = Gown(hem=(.350, .285), waist=.97, fold=1.35, pleats=22, open_neck=True)
    half, level = .106, .448
    g.sew(lambda a, z: "Pele:"+SKIN if g.bare(a, z, half, level) else velvet, 264)
    g.neckline(half, level, silver, .008)
    g.neckline(half+.010, level-.010, silver, .0035)
    # Wind and cloud: scrolls that gather under a pale stone.
    for s in (-1, 1):
        def gust(t):
            x = .118*(1-t)**1.15+.004
            z = .425-.150*t-.018*sin(tau*t)
            return s*g.turn(min(x, .15), z), z
        g.trace(gust, .0060, silver, .004, 70, taper=True)
        for k, (t, size) in enumerate(((.06, .015), (.24, .019), (.42, .018), (.60, .015), (.78, .011))):
            a, z = gust(t)
            g.curl(a+s*.004, z-size*.55, size, -s, silver, .0042)
            g.curl(a-s*.10, z+size*1.05, size*.72, s, silver, .0034)
            g.leaf(a+s*.07, z+.004, .030-.002*k, .0042, s*1.2, silver)
            ball(g.at(a-s*.05, z-.004, .003), (.0024,)*3, pearl, 8, 6)
    ball(g.at(0, .262, .007), (.0085, .006, .0125), pearl, 14, 9)
    g.trace(lambda t: (.013/g.size(.262)[0]*sin(tau*t), .262+.0175*cos(tau*t)), .0040, silver, .006, 28, loop=True)
    for k in range(3):
        ball(g.at(0, .235-.013*k, .004), (.0030-.0006*k,)*3, pearl, 8, 6)
    # Laced down both sides over a paler gap.
    for s in (-1, 1):
        side = s*1.95
        g.trace(lambda t: (side, .075+.300*t), .020, lined, .003, 40)
        for k in range(12):
            z = .085+.0235*k
            d = g.size(z)[1]
            for q in (-1, 1):
                g.trace(lambda t: (side+q*(.014-.028*t)/d, z+.0235*t), .0032, silver, .005+.001*(q > 0), 5)
    # A thin belt low on the hips, knotted, with two falling ends.
    belt = lambda t: (tau*t-pi, .045-.062*exp(-abs((tau*t-pi)/.42)))
    g.trace(lambda t: (belt(t)[0], belt(t)[1]+.004*sin(60*pi*t)), .0050, silver, .008, 240, loop=True)
    g.trace(lambda t: (belt(t)[0], belt(t)[1]-.004*sin(60*pi*t)), .0050, silver, .008, 240, loop=True)
    ball(g.at(0, -.018, .013), (.0110, .0070, .0140), pearl, 14, 9)
    g.trace(lambda t: (.0165/g.size(-.018)[0]*sin(tau*t), -.018+.0195*cos(tau*t)), .0050, silver, .011, 28, loop=True)
    for s in (-1, 1):
        fall = lambda t: (s*(.010+.030*t+.005*sin(5*t))/g.size(-.03-.42*t)[0], -.036-.42*t)
        g.trace(fall, .0060, silver, .010, 60)
        for k in range(1, 7):
            ball(g.at(*fall(k/7), .013), (.0034,)*3, pearl, 8, 6)
        ball(g.at(*fall(1), .012), (.0055, .005, .013), silver, 10, 7)
    flush("Robe")
    for s in (-1, 1):
        name = "A" if s < 0 else "B"
        puff(s, velvet)
        arm = Fitted(s, PUFF)
        for z, wide in ((-.070, .0060), (-.082, .0030), (-.158, .0030), (-.170, .0060)):
            arm.trace(lambda t: (tau*t-pi, z), wide, silver, .004, 72, loop=True)
        for k in range(8):
            a = tau*k/8
            arm.curl(a, -.112, .0155, 1 if k % 2 else -1, silver, .0040, .005)
            arm.leaf(a+.30, -.138, .030, .0045, 1.0 if k % 2 else -1.0, silver, .005)
            ball(arm.at(a+.39, -.106, .005), (.0024,)*3, pearl, 8, 6)
        flush("SleeveArm"+name)
        lower = undersleeve(s, lined, silver)
        for k in range(11):
            ball(lower.at(pi*.5, -.075-.0145*k, .002), (.0036, .0036, .0036), pearl, 8, 6)
        flush("SleeveElbow"+name)

        # Gauze cut in a circle: short in front, almost to the floor behind.
        def fall(u, v):
            a = tau*u
            back = (.5-.5*cos(a))**1.7
            long = .085+.845*back
            r = 1+.13*v*cos(11*a+2*v)
            rx, ry = .070+.036*v**.8, .072+.088*v**.8
            return Vector((s*(rx*r*sin(a)+.018*v), -ry*r*cos(a)+.050*v, .030-long*v))
        grid(110, 36, fall, gauze)
        cord(lambda t: fall(t, 1), .0040, silver, 160)
        cord(lambda t: fall(t, 0), .0070, silver, 48)
        flush("SleeveHang"+name)


def viagem():
    """Riding clothes: split linen skirt under wine leather."""
    linen, shade, ice, wine, gold = "Linho:efe4cc", "Linho dobra:d9caa9", "Azul-gelo:b4cde0", "Couro vinho:5a1f2b", "Ouro:d8ad5c"
    skirt = Gown(hem=(.330, .275), fold=1.0, pleats=14, bottom=-.70)
    split = lambda a, z: (abs(a) < .10+.42*(-.22-z)/.48 or abs(abs(a)-pi) < .08+.30*(-.22-z)/.48) and z < -.22
    skirt.sew(lambda a, z: None if z > -.05 or split(a, z) else linen)
    for s in (-1, 1):
        skirt.trace(lambda t: (s*(.10+.42*t), -.22-.48*t), .010, gold, .003, 30)
        skirt.trace(lambda t: (s*(pi-.08-.30*t), -.22-.48*t), .010, gold, .003, 30)
    # The tunic lies over it, to the middle of the thigh.
    g = Gown(hem=(.44, .37), fold=.7, pleats=10, bottom=-.255)
    front = lambda a, z: abs(a) < .05+.20*max(0, -z)/.25
    g.sew(lambda a, z: ice if front(a, z) and z < .02 else (ice if z > .588 else linen))
    g.trace(lambda t: (0, .02+.555*t), .004, shade, .003, 40)
    for s in (-1, 1):
        g.trace(lambda t: (s*(.022+.004*sin(pi*t))/g.size(.02+.52*t)[0], .02+.545*t), .0034, gold, .003, 40)
        g.trace(lambda t: (s*(.05+.20*t), -.25*t), .0050, gold, .003, 20)
        g.trace(lambda t: (s*(.9-.12*t), .13+.34*t), .0030, shade, .002, 30)
    g.ring(-.240, .0050, gold, .004)
    g.ring(.560, .0045, gold, .003)
    buttons(g, [.145+.047*k for k in range(9)], gold)
    # Wide wine belt, gold buckle, a short sheath on her right: she is left-handed.
    g.ring(.095, .058, wine, .011)
    for d in (-.024, .024):
        g.ring(.095+d, .0040, gold, .0125)
    buckle(g, .095, gold, .030, .026)
    p = g.at(-1.38, .04, .028)
    grid(10, 12, lambda u, v: (p.x-.030*v+(.021-.009*v)*cos(tau*u), p.y+.02*v+(.013-.005*v)*sin(tau*u), p.z+.030-.250*v), wine)
    ball((p.x-.031, p.y+.02, p.z-.222), (.010, .008, .012), gold)
    ball((p.x+.002, p.y, p.z+.032), (.024, .016, .008), gold)
    grid(8, 4, lambda u, v: (p.x+.004+.010*cos(tau*u), p.y+.008*sin(tau*u), p.z+.035+.070*v), "Couro escuro:33141b")
    ball((p.x+.004, p.y, p.z+.112), (.014, .011, .011), gold)
    flush("Robe")
    cape(-.170, .320, .235, lambda u, v: gold if min(u, 1-u) < .010 or v < .022 else ice, 0, .8)
    flush("Cape")
    mantle(lambda u, v: gold if v < .035 else ice, .392, .155, .055, 0, .286)
    flush("Mantle")
    c = Vector((.128, -.150, .455))
    ball(c, (.024, .010, .024), gold, 16, 8)
    ball(c+Vector((0, -.007, 0)), (.015, .007, .015), wine, 12, 6)
    flush("Fecho")
    for s in (-1, 1):
        sleeve("SleeveElbow", s, [(-.120, .057, .056), (-.150, .061, .059), (-.225, .054, .052), (-.232, .050, .048)],
               lambda u, v: gold if v < .10 or v > .90 else ice)


def winterfell():
    """Charcoal velvet with iron, plain as the castle."""
    velvet, dark, iron, leather = "Veludo chumbo:545a64", "Tom sobre tom:434852", "Ferro:23252a", "Couro cinza:6d6a68"
    frost = "Prata fosca:7f8794"
    g = Gown(hem=(.385, .310), fold=1.15, pleats=13)
    g.sew(lambda a, z: velvet, 240)
    g.ring(-.788, .010, frost, .004, n=240)
    g.ring(-.655, .0045, frost, .004, n=240)
    # Weirwood leaves, five fingers each, in dull silver over the hem.
    for k in range(26):
        a = tau*k/26-pi
        for n in range(-2, 3):
            g.leaf(a+.030*sin(.62*n), -.735+.026*cos(.62*n), .054-.008*abs(n), .0068, .62*n, frost, .004+.0005*(n % 2))
        g.leaf(a+tau/52, -.690, .034, .0045, 0, frost)
    for s in (-1, 1):
        g.trace(lambda t: (s*(.10+.50*t), .125+.330*t-.03*sin(pi*t)), .0040, frost, .003, 50)
        for k in range(7):
            t = (k+.5)/7
            g.leaf(s*(.10+.50*t+.05), .125+.330*t-.03*sin(pi*t)-.014, .030, .0052, s*1.0, frost)
    g.trace(lambda t: (0, .10+.47*t), .0040, iron, .002, 40)
    for k in range(13):
        z = .135+.034*k
        g.trace(lambda t: ((.013-.026*t)/g.size(z)[0], z), .0060, iron, .0055, 4)
        for s in (-1, 1):
            ball(g.at(s*.014/g.size(z)[0], z, .004), (.0046, .0036, .0046), iron, 6, 4)
    # Quiet embroidery, the same grey a tone lower.
    for k in range(20):
        g.leaf(tau*k/20+.15, .566, .026, .0042, .7 if k % 2 else -.7, dark, .003)
    # Two leather straps cross over her chest and hold the fur.
    for s in (-1, 1):
        g.trace(lambda t: (s*(1.05-1.75*t), .470-.250*t), .026, leather, .010+.003*(s > 0), 40)
        for d in (-.010, .010):
            g.trace(lambda t: (s*(1.05-1.75*t), .470-.250*t+d), .0024, dark, .0112+.003*(s > 0), 40)
    ball(g.at(0, .332, .016), (.017, .008, .017), iron, 12, 6)
    g.ring(.098, .036, leather, .008)
    buckle(g, .098, iron, .022, .020)
    flush("Robe")
    pelt = ["Pele branca:eceae6", "Pele cinza:b9bbbf", "Pele clara:d8d8d8", "Pele escura:8d9096"]
    point = mantle(lambda u, v: pelt[2], .405, .165, .050, .0035, .292)
    tufts(point, 2600, pelt[:1]*4+pelt[1:3]*2+pelt[3:], .040)
    flush("Mantle")
    for s in (-1, 1):
        arm = Fitted(s, [(.0800, .004, .004), (.0770, .024, .024), (.0660, .046, .046), (.0440, .063, .063), (.0100, .076, .076), (-.040, .077, .078), (-.100, .073, .074), (-.170, .067, .068), (-.236, .064, .065)])
        grid(56, 34, lambda u, v: arm.at(tau*u, .080-.316*v), velvet)
        arm.trace(lambda t: (tau*t-pi, -.226), .0070, leather, .003, 60, loop=True)
        flush("SleeveArm"+suffix(s))
        lower = undersleeve(s, velvet, leather)
        for k in range(10):
            lower.leaf(tau*k/10, -.206, .048, .0060, .3 if k % 2 else -.3, frost, .003)
        # The cuff runs to a point over the back of the hand.
        sleeve("SleeveElbow", s, [(-.170, .059, .058), (-.200, .057, .056), (-.236, .054, .053)],
               lambda u, v: leather if v > .8 else dark, hang=lambda a: .050*max(0, sin(a))**3)


def discreta():
    """Worn olive velvet, laced, under a hooded cloak."""
    velvet, worn, lacing, leather, wood = "Veludo oliva:646846", "Gasto:777a58", "Cordao:4a3322", "Couro marrom:6a4830", "Madeira:8f673e"
    cloak, inside = "Manto oliva:3d4230", "Manto dentro:4c5140"
    g = Gown(hem=(.318, .262), waist=1.06, fold=.75, pleats=11)
    patches = [(rng.uniform(-2.4, 2.4), rng.uniform(-.7, .3), rng.uniform(.03, .07)) for _ in range(16)]
    g.sew(lambda a, z: worn if any(((a-p)*.24)**2+((z-q)*.6)**2 < r*r*.4 for p, q, r in patches) or z < -.765 else velvet)
    g.trace(lambda t: (0, .14+.40*t), .026, "Fresta:4d5136", .002, 30)
    lace(g, .150, .520, lacing, .021, 9)
    for s in (-1, 1):
        g.trace(lambda t: (s*(.004+.020*t)/.14, .150-.085*t), .0050, lacing, .012, 10)
    g.ring(.095, .034, leather, .009)
    buckle(g, .095, wood, .019, .019)
    # A cloth pouch on the belt.
    p = g.at(.95, .035, .030)
    grid(14, 10, lambda u, v: (p.x+(.012+.034*sin(pi*v)**.8)*cos(tau*u), p.y+(.009+.021*sin(pi*v)**.8)*sin(tau*u), p.z+.040-.105*v), "Pano:8b7c5e")
    g.trace(lambda t: (.80+.30*t, .078), .008, lacing, .034, 8)
    flush("Robe")
    fur = ["Pele castanha:6d4a30", "Pele marrom:84603f", "Pele funda:4f3422"]
    point = cape(-.760, .435, .402, lambda u, v: fur[0] if min(u, 1-u) < .020 else cloak)
    for low, high in ((0, .022), (.978, 1)):
        tufts(lambda u, v: point(low+(high-low)*u, v), 420, fur, .030)
    flush("Cape")
    mantle(lambda u, v: cloak, .345, .205, .100)
    hood(cloak, inside, fur, 1.1)
    flush("Mantle")
    c = Vector((.030, -.156, .500))
    ball(c, (.021, .009, .021), wood, 14, 7)
    for x in (-.006, .006):
        ball(c+Vector((x, -.008, 0)), (.003, .003, .003), lacing, 6, 4)
    flush("Fecho")


def luto():
    """Pale silk under cobalt velvet, with a veil."""
    silk, cobalt, deep = "Seda celeste:94aec6", "Veludo cobalto:3b4d78", "Cobalto fundo:2a385c"
    silver, pearl = "Prata:9aa3b4", "Pedra:eef2f7"
    g = Overdress(hem=(.370, .296), fold=1.2, pleats=17, open_neck=True)
    g.sew(lambda a, z: "Pele:"+SKIN if z > .530 or (z > .485 and abs(a) < .62*(z-.485)/.045)
          else (silk if abs(a) < (g.BODICE if z > g.waist(a) else g.SKIRT) else cobalt), 256)
    # Rain: threads of pearls that thin out as they fall.
    for k in range(-6, 7):
        a = g.SKIRT*k/6.6
        length = .70-.25*abs(sin(2.3*k))
        g.trace(lambda t: (a, g.waist(a)-.02-length*t), .0018, silver, .003, 40)
        for n in range(1, 12):
            t = (n/11)**1.3
            ball(g.at(a, g.waist(a)-.02-length*t, .004), (.0024, .0024, .0036+.0030*(n == 11)), pearl, 8, 6)
    for k in range(10):
        for s in (-1, 1):
            g.leaf(s*.085, .440-.036*k, .032, .0050, s*(2.45-.04*k), silver)
        ball(g.at(0, .448-.036*k, .004), (.0030, .003, .0045), pearl, 8, 6)
    for s in (-1, 1):
        g.trace(lambda t: (s*(g.SKIRT+.022), -.790+(g.waist(g.SKIRT)+.785)*t), .0100, silver, .003, 90)
        g.trace(lambda t: (s*(g.BODICE+.012), g.waist(g.BODICE)+(.490-g.waist(g.BODICE))*t), .0080, silver, .003, 50)
        g.vine(s*(g.SKIRT+.130), -.760, .050, .011, .024, silver, 17, flip=s)
    g.trace(lambda t: (tau*t-pi, g.waist(tau*t-pi)), .0130, silver, .005, 160, loop=True)
    g.trace(lambda t: (g.SKIRT+.03+(tau-2*g.SKIRT-.06)*t, -.786), .0100, silver, .003, 300)
    stand(cobalt, silk, silver)
    flush("Robe")
    cape(-.785, .423, .402, lambda u, v: silver if min(u, 1-u) < .008 or v < .012 else (deep if min(u, 1-u) < .040 or v < .050 else cobalt), 0, .6, 160)
    flush("Cape")
    knot = (.0, .20)
    wrap = gathered(cobalt, silver, knot)
    flush("Mantle")
    pin = wrap(knot[0], knot[1])
    ball(pin+Vector((0, -.010, 0)), (.016, .008, .021), silver, 16, 10)
    ball(pin+Vector((0, -.017, 0)), (.0105, .007, .0150), pearl, 14, 9)
    for k in (-1, 0, 1):
        ball(pin+Vector((.010*k, -.014, -.032-.006*(k == 0))), (.0035, .0035, .0065), pearl, 8, 6)
    flush("Falcon")
    for s in (-1, 1):
        puff(s, cobalt)
        arm = Fitted(s, PUFF)
        arm.trace(lambda t: (tau*t-pi, -.226), .0070, silver, .003, 60, loop=True)
        flush("SleeveArm"+suffix(s))
        lower = undersleeve(s, silk, silver)
        for k in range(12):
            lower.leaf(tau*k/12, -.206, .044, .0050, 0, silver, .003)
        flush("SleeveElbow"+suffix(s))


def manto():
    """Mended grey wool, the cloak she had as a girl."""
    wool, shade, plain, thread = "La cinza:858a90", "La gasta:74797f", "La azulada:6f8197", "Fio escuro:4a4e55"
    inside, patch = "Forro:8d9298", "Remendo:9aa0a4"
    g = Gown(hem=(.325, .265), waist=1.04, fold=.8, pleats=12)
    g.sew(lambda a, z: "Bainha:62738a" if z < -.770 else plain)
    g.ring(.102, .012, "Cordao cinza:565b62", .005)
    flush("Robe")
    # Made for a younger girl: it ends halfway down her shins.
    point = cape(-.500, .395, .345, lambda u, v: shade if v < .020 else wool)
    # A patch near the hem, sewn by hand.
    def on(u, v, d):
        p, q, r = Vector(point(u, v)), Vector(point(u+.004, v)), Vector(point(u, v+.004))
        n = (q-p).cross(r-p).normalized()
        return p+n*(d if n.y > 0 else -d)
    grid(8, 8, lambda s, t: on(.655+.085*s, .070+.095*t+.006*s, .005), patch, False)
    for k in range(7):
        for s, t, ds, dt in ((k/6, 0, 0, .12), (k/6, 1, 0, -.12), (0, k/6, .12, 0), (1, k/6, -.12, 0)):
            base = len(verts)
            for f, w in ((-.4, -.03), (1, -.03), (1, .03), (-.4, .03)):
                a, b = s+ds*f+(w if dt else 0), t+dt*f+(w if ds else 0)
                verts.append(on(.655+.085*a, .070+.095*b+.006*a, .0075))
            faces.append((base, base+1, base+2, base+3)), dyes.append(thread)
    # The lining, and the small wolf over her heart.
    grid(100, 60, lambda s, t: on(.008+.984*s, .010+.97*t, -.006), inside, False)
    wolf = [(-1, 0), (-.55, .10), (-.30, .45), (-.12, .62), (-.05, 1), (.12, .70), (.32, .98), (.40, .62), (.85, .30), (.95, .12),
            (.55, .02), (.30, -.18), (.35, -.62), (.10, -.80), (-.15, -.55), (-.45, -.75), (-.60, -.35)]
    base = len(verts)
    verts.append(on(.900, .700, -.010))
    verts.extend(on(.900+.030*x, .700+.026*y, -.010) for x, y in wolf)
    for k in range(len(wolf)):
        faces.append((base, base+1+k, base+1+(k+1) % len(wolf))), dyes.append(thread)
    flush("Cape")
    mantle(lambda u, v: wool, .360, .190, .108, 0, .296)
    hood(wool, inside, None, .9)
    flush("Mantle")
    for s in (-1, 1):
        grid(6, 14, lambda u, v: (s*(.006+.020*sin(pi*v)+.010*v)+.0032*cos(tau*u), -.204-.004*sin(pi*v)+.0032*sin(tau*u), .492-.120*v), "Cordao cinza:565b62")
        ball((s*.016, -.204, .368), (.006, .006, .010), "Cordao cinza:565b62", 8, 5)
    ball((0, -.203, .492), (.011, .008, .009), "Cordao cinza:565b62", 8, 5)
    flush("Fecho")


def camisola():
    """The nightgown: loose linen to the floor, gathered under a yoke."""
    linen, fold, ribbon, lace_ = "Linho claro:f5eee1", "Linho sombra:ebe3d4", "Fita azul:a9c1de", "Renda:fffaf0"
    g = Gown(hem=(.340, .285), waist=1.24, fold=1.25, pleats=17)
    g.sew(lambda a, z: linen, 260)
    # Gathered under a yoke, with ribbon run through it.
    g.ring(.330, .012, ribbon, .005, n=140)
    for k in range(44):
        a = tau*k/44
        g.trace(lambda t: (a, .322-.075*t), .0034, fold, .003, 6, taper=True)
    for z, amp in ((.548, .011), (-.735, .018)):
        # Ruffles at the neck and above the hem.
        w, d = g.size(z)[0], g.size(z)[1]
        grid(220, 4, lambda u, v: g.at(tau*u, z+(.040 if z > 0 else -.050)*v, .004+v*amp*(1.2+sin(tau*u*(26 if z > 0 else 46)))), lace_)
    g.ring(.546, .008, ribbon, .007)
    buttons(g, [.365+.036*k for k in range(5)], lace_, .0055)
    for s in (-1, 1):
        # A small bow at the yoke.
        for tilt, long in ((1.25, .046), (1.75, .040)):
            g.leaf(s*.024/g.size(.330)[0], .332, long, .0105, s*tilt, ribbon, .011)
        g.trace(lambda t: (s*(.004+.030*t+.006*sin(6*t))/g.size(.3)[0], .325-.115*t), .0080, ribbon, .009, 16)
    ball(g.at(0, .331, .012), (.0085, .006, .0085), ribbon, 8, 5)
    flush("Robe")
    for s in (-1, 1):
        sleeve("SleeveArm", s, [(.082, .020, .020), (.076, .046, .046), (.050, .072, .074), (.0, .088, .090), (-.09, .086, .088), (-.17, .080, .083), (-.247, .078, .081)],
               linen, 44, .035, 11)
        sleeve(None, s, [(.045, .066, .068), (.010, .079, .082), (-.07, .084, .087), (-.15, .076, .079), (-.198, .048, .047)],
               linen, 44, .03, 11)
        sleeve(None, s, [(-.196, .050, .049), (-.206, .050, .049)], ribbon)
        sleeve("SleeveElbow", s, [(-.204, .048, .047), (-.244, .070, .070)], lace_, 60, .16, 10)


class Overdress(Gown):
    """A gown open in front over a kirtle, its edges flat for embroidery."""
    SKIRT, BODICE = tau*18/256, tau*12/256

    def waist(self, a):
        """Height of the pointed waist at angle a."""
        a = (a+pi) % tau-pi
        return .098-.075*exp(-abs(a)/.26)

    def at(self, a, z, lift=0.0):
        """Point at angle a and height z, with the kirtle set behind the edges."""
        w, d, off, fold = self.size(z)
        a_ = (a+pi) % tau-pi
        ease = lambda x: max(0, min(1, x))**2*(3-2*max(0, min(1, x)))
        ripple = fold*(2*abs(cos((self.pleats*a_+1.1*sin(3*a_)+z)/2))-1)*ease((abs(a_)-.72)/.30)*(.82+.18*sin(5*a_+1))
        if z < self.waist(a):
            inside = 1-ease((abs(a_)-self.SKIRT+tau/256)/(tau/256))
            deep = ease((self.waist(a)-z)/.10)
            # The kirtle lies behind the edges and has small folds of its own.
            ripple += inside*(-.012*deep+.0045*deep*(2*abs(cos(a_*21))-1))+.004*(1-inside)*deep
        else:
            ripple += .003
        x, y = (w+ripple+lift)*sin(a), -(d+ripple+lift)*cos(a)-off
        if self.train and z < -.45:
            s = ((-.45-z)/.347)**1.7*max(0, -cos(a))**1.3
            x, y, z = x*(1+.25*s), y+self.train*s, z-.046*s
        return Vector((x, y, z))

    def vine(self, a, low, high, sway, size, dye, turns, lift=.004, flip=1):
        """A climbing stem with a leaf and a tendril at each bend."""
        wide = lambda z: sway/self.size(z)[0]
        self.trace(lambda t: (a+flip*wide(low+(high-low)*t)*sin(pi*turns*t), low+(high-low)*t), .0042, dye, lift, 26*turns)
        for k in range(turns):
            z = low+(high-low)*(k+.5)/turns
            s = flip*(1 if k % 2 == 0 else -1)
            w = self.size(z)[0]
            self.leaf(a+s*.25*sway/w, z+size*.50, size, size*.24, -s*.75, dye, lift)
            self.leaf(a-s*.25*sway/w, z+size*.05, size*.80, size*.20, -s*1.25, dye, lift)
            self.leaf(a+s*(sway+size*.40)/w, z+size*.42, size*.80, size*.20, s*.55, dye, lift)
            self.leaf(a+s*(sway+size*.45)/w, z-size*.20, size*.62, size*.17, s*1.45, dye, lift)


class Fitted(Tube):
    """A sleeve that follows the arm; rows are (height, across, deep)."""

    def __init__(self, side, rows):
        """Keeps the rows, from the lowest to the highest."""
        self.side, self.rows = side, sorted(rows)

    def size(self, z):
        r = self.rows
        k = 0
        while k < len(r)-2 and r[k+1][0] < z:
            k += 1
        t = min(1, max(0, (z-r[k][0])/(r[k+1][0]-r[k][0])))
        return r[k][1]+(r[k+1][1]-r[k][1])*t, r[k][2]+(r[k+1][2]-r[k][2])*t, 0, 0


def falcon(place, silver, dark):
    """The house's falcon at rest, in profile; place(x, z, lift) lies on the cloth."""
    # She leans back: x and z turn together, tail to the wearer's left.
    lean = lambda x, z, lift: place(x*.86-z*.51, x*.51+z*.86, lift)

    def plume(x, z, long, wide, turn, lift, dye):
        base = len(verts)
        for t, w, up in ((0, .45, .001), (.3, 1, .0028), (.7, .85, .0022), (1, .10, 0)):
            cx, cz = x+long*t*sin(turn), z-long*t*cos(turn)
            for q in (-1, 0, 1):
                verts.append(lean(cx+q*wide*w*cos(turn), cz+q*wide*w*sin(turn), lift+(up if q == 0 else 0)))
        for n in range(3):
            for q in (0, 1):
                faces.append((base+3*n+q, base+3*n+q+1, base+3*n+q+4, base+3*n+q+3))
                dyes.append(dye)

    def egg(x, z, across, tall, deep, dye, lift=.0):
        grid(18, 12, lambda u, v: lean(x+across*cos(pi*(v-.5))*cos(tau*u), z+tall*sin(pi*(v-.5)), lift+deep*(1+cos(pi*(v-.5))*sin(tau*u))), dye)
    for k in range(4):
        plume(.004+.004*k, -.022, .062-.004*k, .0050, .10+.07*k, .004+.001*k, silver)
    egg(0, .002, .0165, .034, .0085, silver)
    egg(-.004, .037, .0115, .0125, .0080, silver, .002)
    # Hooked beak, dark eye under its brow.
    egg(-.0150, .0375, .0060, .0036, .0035, dark, .007)
    egg(-.0195, .0345, .0018, .0036, .0025, dark, .008)
    egg(-.0080, .0405, .0020, .0020, .0020, dark, .0150)
    plume(-.0125, .0435, .012, .0013, 1.35, .0175, silver)
    for row, (count, long, wide) in enumerate(((7, .062, .0042), (6, .038, .0040), (5, .020, .0038))):
        for k in range(count):
            f = k/(count-1)
            plume(-.004+.017*f, .024-.007*f, long*(1-.25*f), wide, .16+.34*f, .0155+.0022*row-.002*f, silver)
    for k in (-1, 1):
        plume(-.004+.004*k, -.028, .014, .0017, -.35+.2*k, .009, dark)


def costume():
    """The blue of the Vale: overdress on an ivory kirtle, cape and falcon."""
    wool, ivory, gold = "Lã azul:8ba0b8", "Seda marfim:e4d6bd", "Ouro antigo:cdb07c"
    slate, deep, silver, dark = "Lã de inverno:717d92", "Fundo:525e76", "Broche:c9ccd2", "Broche escuro:4f5460"
    g = Overdress(hem=(.375, .300), fold=1.25, pleats=18, open_neck=True)

    def cloth_at(a, z):
        if z > .530 or (z > .485 and abs(a) < .62*(z-.485)/.045):
            return "Pele:"+SKIN
        return ivory if abs(a) < (g.BODICE if z > g.waist(a) else g.SKIRT) else wool
    g.sew(cloth_at, 256)
    # Kirtle: one tall vine in the middle and a slight one on each side.
    g.vine(0, -.755, .005, .010, .034, gold, 15)
    for s in (-1, 1):
        g.vine(s*.27, -.755, -.03, .005, .019, gold, 17, flip=s)
        # Skirt edges: cord, scrolls, cord.
        for a, wide in ((g.SKIRT+.030, .0085), (g.SKIRT+.265, .0050)):
            g.trace(lambda t: (s*a, -.790+(g.waist(a)+.785)*t), wide, gold, .003, 90)
        g.vine(s*(g.SKIRT+.148), -.735, .055, .013, .027, gold, 17, flip=s)
        # Bodice: cords along the panel and the seams, vines between them.
        g.trace(lambda t: (s*(g.BODICE+.015), g.waist(g.BODICE)+(.500-g.waist(g.BODICE))*t), .0070, gold, .003, 50)
        g.trace(lambda t: (s*(.70-.10*sin(pi*t)), .095+.390*t), .0042, gold, .003, 50)
        g.vine(s*.50, .115, .44, .007, .021, gold, 8, flip=s)
    g.vine(0, .055, .480, .008, .025, gold, 10)
    g.trace(lambda t: (tau*t-pi, g.waist(tau*t-pi)), .0150, gold, .004, 160, loop=True)
    g.trace(lambda t: (tau*t-pi, g.waist(tau*t-pi)-.013), .0040, gold, .005, 160, loop=True)
    # Hem: two cords with leaves between them, all the way round.
    for z, wide in ((-.786, .0100), (-.700, .0045)):
        g.trace(lambda t: (g.SKIRT+.03+(tau-2*g.SKIRT-.06)*t, z), wide, gold, .003, 300)
    for k in range(64):
        a = .80+(tau-1.60)*k/63
        g.leaf(a, -.742, .052, .0085, .55*(1 if k % 2 else -1), gold, .004)
        g.leaf(a+.021, -.760, .026, .0055, -.9*(1 if k % 2 else -1), gold, .004)

    stand(wool, ivory, gold)
    flush("Robe")
    for s in (-1, 1):
        name = "A" if s < 0 else "B"
        upper = Fitted(s, [(.01, .078, .078), (-.06, .078, .079), (-.12, .073, .074), (-.17, .068, .069), (-.236, .066, .067)])
        grid(48, 22, lambda u, v: upper.at(tau*u, .01-.246*v), wool)
        for z, wide in ((-.158, .0060), (-.228, .0085)):
            upper.trace(lambda t: (tau*t-pi, z), wide, gold, .002, 60, loop=True)
        for k in range(12):
            upper.leaf(tau*k/12, -.192, .046, .0068, .5*(1 if k % 2 else -1), gold, .003)
        flush("SleeveArm"+name)
        lower = Fitted(s, [(.03, .040, .041), (.012, .055, .056), (-.03, .065, .065), (-.09, .066, .064), (-.150, .057, .056), (-.244, .0500, .049)])
        grid(44, 28, lambda u, v: lower.at(tau*u, .03-.275*v), wool)
        for z, wide in ((-.150, .0060), (-.239, .0075)):
            lower.trace(lambda t: (tau*t-pi, z), wide, gold, .002, 60, loop=True)
        for k in range(10):
            lower.leaf(tau*k/10, -.194, .052, .0065, .5*(1 if k % 2 else -1), gold, .003)
        flush("SleeveElbow"+name)

    # Mantle: gathered into the falcon, its folds fanning over the shoulders.
    knot = (.29, .27)
    wrap = gathered(slate, gold, knot)
    flush("Mantle")
    pin = wrap(knot[0]/tau, knot[1])

    def perch(x, z, lift):
        # Solves for the point of the mantle at this x and height.
        a, v = knot[0], knot[1]
        for _ in range(12):
            q = wrap(a/tau, v)
            a += (pin.x+x-q.x)/.32
            v += (pin.z+z-q.z)/.42
        return Vector((pin.x+x, q.y-lift-.002, pin.z+z))
    falcon(lambda x, z, lift: perch(1.25*x, 1.25*z, 1.25*lift), silver, dark)
    flush("Falcon")
    point = cape(-.785, .423, .402, lambda u, v: gold if min(u, 1-u) < .008 or v < .012 or .040 < min(u, 1-u) < .046 or .050 < v < .058
                 else (deep if min(u, 1-u) < .040 or v < .050 else slate), folds=1.0, n=160)
    stitched_falcon(point, "Prata:c4c8cf", gold)
    flush("Cape")


def stand(dye, lining, trim, tall=.074, leaves=True):
    """A standing collar, open in front."""
    def collar(u, v, lift=0.0):
        a = .34-.05*v+(tau-.68+.10*v)*u
        r = 1+.13*v+lift
        front = max(0, cos(a))
        return ((.079*r)*sin(a), -(.074*r)*cos(a)-.004*v, .528+(tall-.012*front)*v)
    grid(80, 8, collar, dye, False)
    grid(80, 8, lambda u, v: collar(u, v, -.030), lining, False)
    for v in (.02, .98):
        cord(lambda t: collar(t, v, .012), .0042, trim, 90)
    for u in (.002, .998):
        cord(lambda t: collar(u, t, .012), .0042, trim, 12)
    for k in range(26 if leaves else 0):
        u, s = (k+.5)/26, (1 if k % 2 else -1)
        for lean, middle, long in ((.012, .52, .30), (-.010, .34, .20)):
            blade(lambda x, y: collar(u+s*lean*y+.0062*x*(1+(middle < .5)*-.3), middle+long*y, .022), trim)


def gathered(dye, trim, knot):
    """A mantle whose folds fan out from knot (angle, height from 0 to 1)."""
    rows = [(.304, .182, .345), (.311, .178, .400), (.308, .166, .458), (.288, .148, .512), (.236, .128, .541), (.178, .114, .546), (.138, .106, .546), (.122, .101, .553)]

    def wrap(u, v, lift=0.0):
        a = tau*u
        k = v*(len(rows)-1)
        i = min(int(k), len(rows)-2)
        t = k-i
        p = [rows[max(0, min(len(rows)-1, i+q))] for q in (-1, 0, 1, 2)]
        w, d, z = [.5*(2*b+(c-e)*t+(2*e-5*b+4*c-f)*t*t+(3*b-e-3*c+f)*t**3) for e, b, c, f in zip(*p)]
        x, y = (a-knot[0]+pi) % tau-pi, 1.5*(v-knot[1])
        far = sqrt(x*x+y*y)
        near = min(1, far/.60)**1.5*max(0, 1-far/2.9)
        fan = abs(cos(8.0*(y/(abs(x)+.34))+.9*sin(1.7*x)+.4))
        r = .0230*near*fan*min(1, 6*v+.35)*min(1, 5*(1-v)+.15)+lift
        dip = max(0, cos(a-.18))**3
        return Vector(((w+r)*sin(a), -(d+r)*cos(a)-.020*dip*(1-v), z+.055*dip*(1-v)-.010*dip*v+.6*r*v))
    grid(160, 44, wrap, dye)
    cord(lambda t: wrap(t, .004, .003), .0070, trim, 160)
    return wrap


class Neck:
    """An open neckline; bend 1 makes a V, 2 a round one."""

    def __init__(self, gown, half, low, bend, shoulder=.536):
        """Its width at the shoulders and its lowest point in front."""
        self.gown, self.low, self.bend, self.top = gown, low, bend, shoulder
        self.wide = gown.turn(half, .500)

    def edge(self, a):
        return self.low+(self.top-self.low)*min(1, abs(a)/self.wide)**self.bend

    def bare(self, a, z):
        return z > self.top or (abs(a) < self.wide and z > self.edge(a))

    def trim(self, width, dye, below=0.0):
        """A cord along the edge and round the back, `below` metres under it."""
        self.gown.trace(lambda t: (self.wide*(2*t-1)*(1+below*2), self.edge(self.wide*(2*t-1))-below), width, dye, .0045, 80)
        self.gown.trace(lambda t: (self.wide+(tau-2*self.wide)*t, self.top-below), width, dye, .0045, 60)


def flower(gown, a, z, size, dye, heart, petals=5, turn=0.0, lift=.004):
    """An open blossom with a bead in the middle."""
    w = gown.size(z)[0]
    for k in range(petals):
        t = tau*k/petals+turn
        gown.leaf(a+.52*size*sin(t)/w, z+.52*size*cos(t), size, size*.30, t, dye, lift+.0006*(k % 2))
    ball(gown.at(a, z, lift+.002), (size*.17,)*3, heart, 8, 6)


def overlay(gown, dye, trim, top=.085, lift=(.010, .040), half=1.25, waves=22):
    """A veil of gauze over the back of a gown, moving with it."""
    def veil(u, v):
        a = pi+(u-.5)*2*half
        return gown.at(a, top-(top+.785)*v, lift[0]+(lift[1]-lift[0])*v+.010*v*cos(waves*a))
    grid(96, 48, veil, dye, False)
    for u in (0, 1):
        cord(lambda t: veil(u, t), .0032, trim, 80)
    cord(lambda t: veil(t, 1), .0040, trim, 160)


def bell(side, dye, trim, deep=.36, waves=13):
    """A wide gauze sleeve from the elbow, longest behind."""
    back = lambda a: deep*(.5-.5*cos(a))**1.4
    rows = [(.004, .068, .070), (-.05, .070, .074), (-.12, .078, .090), (-.20, .092, .116), (-.27, .104, .134)]
    sleeve(None, side, rows, dye, 64, .09, waves, (.016, .02), back)
    r = lambda t: 1+.09*cos(waves*tau*t)
    cord(lambda t: Vector((side*(.016+.104*r(t)*sin(tau*t)), -.134*r(t)*cos(tau*t)+.02, -.27-back(tau*t))), .0034, trim, 120)
    cord(lambda t: Vector((side*.070*sin(tau*t), -.072*cos(tau*t), .004)), .0060, trim, 48)


def suffix(side):
    return "A" if side < 0 else "B"


def realeza():
    """Royal blue brocade, high collar, a cape on a golden chain."""
    brocade, velvet, ice, gold, pearl = "Brocado real:405f9c", "Veludo real:2c4374", "Seda gelo:c3cede", "Ouro real:c9a45c", "Pedra:eef0f4"
    g = Gown(hem=(.385, .305), fold=1.25, pleats=16, open_neck=True)
    neck = Neck(g, .115, .468, 1.0)
    g.sew(lambda a, z: "Pele:"+SKIN if neck.bare(a, z) else brocade, 256, neck)
    neck.trim(.0110, gold)
    # A breastplate of embroidery: two wings open under the collar.
    for s in (-1, 1):
        wing(g, 0, .372, s, .125, gold)
        g.trace(lambda t: (s*(.10+.62*t), .062+.400*t-.03*sin(pi*t)), .0065, gold, .004, 60)
    for k in range(9):
        ball(g.at(0, .335-.027*k, .005), (.0048, .0040, .0048), pearl, 10, 7)
    # Girdle of plates with a long pendant end.
    line = lambda a: .088-.085*exp(-abs(a)/.30)
    for d, wide in ((.012, .0045), (-.012, .0045)):
        g.trace(lambda t: (tau*t-pi, line(tau*t-pi)+d), wide, gold, .006, 160, loop=True)
    for k in range(40):
        a = tau*k/40-pi
        g.leaf(a, line(a), .020, .0065, pi/2, gold, .007)
    for k in range(13):
        flower(g, 0, -.030-.034*k, .012, gold, pearl, 4, 0 if k % 2 else pi/4, .008)
    # Hem of wings, feather by feather.
    for z, wide in ((-.786, .0110), (-.660, .0050)):
        g.ring(z, wide, gold, .004, n=300)
    for k in range(24):
        a = tau*k/24-pi
        for s in (-1, 1):
            for n in range(4):
                g.leaf(a+s*(.018+.020*n), -.742+.016*n, .066-.007*n, .0070, s*(.30+.24*n), gold, .004+.0006*n)
        ball(g.at(a, -.752, .005), (.0052,)*3, pearl, 8, 6)
    stand(velvet, ice, gold, .078)
    for k in range(25):
        # The chain that holds the cape, from shoulder to shoulder.
        t = k/24*2-1
        a = g.turn(.150, .47)*t
        g.leaf(a, .488-.062*(1-t*t), .017, .0052, pi/2-.55*t, gold, .012)
    for s in (-1, 1):
        flower(g, s*g.turn(.158, .485), .486, .028, gold, pearl, 8, 0, .012)
    flush("Robe")
    for s in (-1, 1):
        puff(s, brocade)
        arm = Fitted(s, PUFF)
        for k in range(9):
            # Bands of velvet over the shoulder, firm as a uniform.
            a = tau*k/9
            arm.trace(lambda t: (a, .060-.180*t), .0095, velvet, .0075, 24)
            arm.trace(lambda t: (a, .060-.180*t), .0030, gold, .0095, 24)
        for z in (-.124, -.146, -.230):
            arm.trace(lambda t: (tau*t-pi, z), .0065, gold, .005, 60, loop=True)
        for k in range(14):
            arm.leaf(tau*k/14, -.186, .052, .0062, .45*(1 if k % 2 else -1), gold, .004)
        flush("SleeveArm"+suffix(s))
        lower = undersleeve(s, velvet, gold)
        for k in range(12):
            lower.leaf(tau*k/12, -.205, .048, .0062, .45*(1 if k % 2 else -1), gold, .003)
        for k in range(8):
            ball(lower.at(pi*.5, -.045-.0155*k, .002), (.0038,)*3, pearl, 8, 6)
        flush("SleeveElbow"+suffix(s))
    trim = lambda u, v: gold if min(u, 1-u) < .008 or v < .012 or .052 < min(u, 1-u) < .058 or .064 < v < .072 else (ice if min(u, 1-u) < .052 or v < .064 else velvet)
    point = cape(-.785, .423, .402, trim, folds=1.0, n=160)
    stitched_falcon(point, gold, gold)
    flush("Cape")

    # A yoke over the shoulders, where the cape hangs and the hair rests.
    rows = [(.306, .184, .350), (.312, .180, .400), (.308, .166, .458), (.288, .148, .512), (.236, .128, .541), (.178, .114, .546), (.138, .106, .546), (.122, .101, .553)]

    def yoke(u, v, lift=0.0):
        a = 1.36+(tau-2.72)*u
        k = v*(len(rows)-1)
        i = min(int(k), len(rows)-2)
        w, d, z = [p+(q-p)*(k-i) for p, q in zip(rows[i], rows[i+1])]
        point_ = max(0, -cos(a))**6*(1-v)
        return Vector(((w+lift)*sin(a), -(d+lift)*cos(a)+.012*point_, z-.085*point_))
    grid(150, 40, yoke, velvet, False)
    cord(lambda t: yoke(t, .004, .002), .0070, gold, 150)
    for u in (.002, .998):
        cord(lambda t: yoke(u, t, .002), .0070, gold, 40)
    for k in range(34):
        u, s = (k+.5)/34, (1 if k % 2 else -1)
        blade(lambda x, y: yoke(u+s*.012*y+.0060*x, .105+.115*y, .003), gold)
    flush("Mantle")


def vinho():
    """Wine velvet with circle-cut sleeves that show a rose lining."""
    velvet, rose, gold, pearl = "Veludo vinho:7a2c40", "Seda rosa:c79298", "Ouro rosa:c79a68", "Pedra:f3e9e2"
    g = Gown(hem=(.392, .316), waist=.98, fold=1.3, pleats=17, open_neck=True, train=.45)
    neck = Neck(g, .150, .398, 1.25)
    g.sew(lambda a, z: "Pele:"+SKIN if neck.bare(a, z) else velvet, 256, neck)
    neck.trim(.0120, gold)
    neck.trim(.0040, gold, .014)
    # Roses climb from the girdle to both shoulders.
    for s in (-1, 1):
        for k in range(6):
            t = k/5
            a = neck.wide*(.10+.86*t)
            z = neck.edge(a)-.036
            flower(g, s*a*1.05, z, .0135+.004*sin(pi*t), gold, pearl, 6, k)
            if k < 5:
                g.leaf(s*(a+neck.wide*.09), z+.010, .024, .0050, s*.8, gold)
                g.leaf(s*(a+neck.wide*.09), z-.012, .020, .0044, s*1.7, gold)
        g.trace(lambda t: (s*(.03+.44*t+.05*sin(pi*t)), .340*(1-t)+.085*t), .0040, gold, .003, 50)
    for k in range(5):
        flower(g, 0, .322-.048*k, .0145-.0012*k, gold, pearl, 6, k)
        for s in (-1, 1):
            g.leaf(s*.085, .300-.048*k, .027, .0050, s*2.2, gold)
    line = lambda a: .060-.075*exp(-abs(a)/.34)
    g.trace(lambda t: (tau*t-pi, line(tau*t-pi)), .0150, gold, .005, 160, loop=True)
    for k in range(30):
        a = tau*k/30-pi
        ball(g.at(a, line(a), .009), (.0036,)*3, pearl, 8, 6)
    flower(g, 0, -.022, .021, gold, pearl, 8, 0, .012)
    # Garland over the hem: roses joined by swags of leaves.
    count = 22
    for k in range(count):
        a = tau*k/count-pi
        flower(g, a, -.640, .024, gold, pearl, 6, k)
        swag = lambda t: (a+tau/count*t, -.640-.050*sin(pi*t))
        g.trace(swag, .0040, gold, .003, 16)
        for n in range(1, 6):
            q = swag(n/6)
            for s in (-1, 1):
                g.leaf(q[0], q[1]+s*.011, .024, .0048, pi/2+s*(.75)-.6*cos(pi*n/6), gold)
        for n in range(3):
            g.leaf(a, -.690-.026*n, .028-.005*n, .0050, 0, gold)
    g.ring(-.787, .0110, gold, .004, n=300)
    flush("Robe")
    for s in (-1, 1):
        arm = Fitted(s, [(.0800, .004, .004), (.0770, .024, .024), (.0660, .046, .046), (.0440, .063, .063), (.0100, .076, .076), (-.040, .077, .078), (-.100, .073, .074), (-.170, .067, .068), (-.236, .064, .065)])
        grid(56, 34, lambda u, v: arm.at(tau*u, .080-.316*v), velvet)
        for z, wide in ((-.060, .0070), (-.140, .0070)):
            arm.trace(lambda t: (tau*t-pi, z), wide, gold, .003, 60, loop=True)
        for k in range(7):
            flower(arm, tau*k/7, -.100, .0140, gold, pearl, 6, k)
            for q in (-1, 1):
                arm.leaf(tau*(k+.5)/7, -.100+q*.012, .026, .0048, pi/2+q*.6, gold)
        flush("SleeveArm"+suffix(s))
        lower = undersleeve(s, rose, gold)
        for k in range(9):
            lower.leaf(tau*k/9, -.206, .040, .0060, 0, gold, .003)
        flush("SleeveElbow"+suffix(s))

        def fall(u, v, inset=0.0):
            a = tau*u
            back = (.5-.5*cos(a))**1.7
            r = 1+.10*v*cos(9*a+2*v)
            rx, ry = .072+.036*v**.8-inset, .074+.088*v**.8-inset
            return Vector((s*(rx*r*sin(a)+.018*v), -ry*r*cos(a)+.050*v, .030-(.085+.845*back)*v))
        grid(96, 36, fall, velvet)
        grid(96, 36, lambda u, v: fall(u, v, .004), rose)
        cord(lambda t: fall(t, 1), .0060, gold, 160)
        cord(lambda t: fall(t, 0), .0080, gold, 48)
        flush("SleeveHang"+suffix(s))


def lua():
    """Moon silk, a net of pearls down the front, sleeves and train of gauze."""
    silk, net, silver, pearl, gauze = "Seda lua:b3b4bd", "Brocado lua:a4a8b6", "Prata:8d94a5", "Pedra:f4f2ee", "Tule lua:dfe3ee"
    g = Overdress(hem=(.392, .314), fold=1.2, pleats=16, open_neck=True, train=.60)
    neck = Neck(g, .165, .452, 2.4)
    g.sew(lambda a, z: "Pele:"+SKIN if neck.bare(a, z) else (net if abs(a) < (g.BODICE if z > g.waist(a) else g.SKIRT) else silk), 256, neck)
    neck.trim(.0120, silver)
    for k in range(34):
        a = neck.wide*(2*k/33-1)
        ball(g.at(a, neck.edge(a)-.013, .005), (.0036,)*3, pearl, 8, 6)
        ball(g.at(a, neck.edge(a)-.026-.010*(1-abs(2*k/33-1)), .004), (.0022, .0022, .0050), pearl, 8, 6)

    # Threads cross in lozenges, a pearl wherever they meet.
    def lozenges(low, high, half, rows, lanes):
        for k in range(rows):
            z, tall = low+(high-low)*k/rows, (high-low)/rows
            for n in range(-lanes, lanes):
                p, q = half*n/lanes, half*(n+1)/lanes
                if k % 2 == n % 2:
                    p, q = q, p
                g.trace(lambda t: (p+(q-p)*t, z+tall*t), .0024, silver, .003, 5)
                ball(g.at(p, z, .004), (.0030,)*3, pearl, 6, 5)
    lozenges(.045, .430, .262, 14, 3)
    lozenges(-.780, .000, .405, 22, 4)
    for s in (-1, 1):
        g.trace(lambda t: (s*(g.SKIRT+.020), -.790+(g.waist(g.SKIRT)+.785)*t), .0110, silver, .003, 90)
        g.trace(lambda t: (s*(g.BODICE+.012), g.waist(g.BODICE)+(.446-g.waist(g.BODICE))*t), .0085, silver, .003, 50)
        g.vine(s*(g.SKIRT+.130), -.760, .050, .012, .026, silver, 17, flip=s)
    g.trace(lambda t: (tau*t-pi, g.waist(tau*t-pi)), .0130, silver, .005, 160, loop=True)
    for k in range(48):
        a = tau*k/48-pi
        ball(g.at(a, g.waist(a), .009), (.0034,)*3, pearl, 8, 6)
    for k in range(4):
        ball(g.at(0, .004-.020*k, .012), (.0060-.0008*k, .005, .0085-.001*k), pearl, 10, 7)
    # Moons, from new to full, round the hem.
    for k in range(18):
        a = .82+(tau-1.64)*k/17
        g.trace(lambda t: (a+.022*sin(tau*t)/g.size(-.72)[0], -.722+.022*cos(tau*t)), .0040, silver, .004, 24, loop=True)
        ball(g.at(a, -.722, .003), (.0050+.010*abs(sin(pi*k/17)), .003, .0050+.010*abs(sin(pi*k/17))), pearl, 12, 8)
    g.trace(lambda t: (g.SKIRT+.03+(tau-2*g.SKIRT-.06)*t, -.786), .0100, silver, .003, 300)
    overlay(g, gauze, silver, .500, (.012, .045), 1.05, 18)
    flush("Robe")
    for s in (-1, 1):
        puff(s, silk)
        arm = Fitted(s, PUFF)
        for k in range(18):
            for n in range(3):
                ball(arm.at(tau*(k+.5*(n % 2))/18, .030-.030*n, .006), (.0030-.0004*n,)*3, pearl, 6, 5)
        for z in (-.112, -.226):
            arm.trace(lambda t: (tau*t-pi, z), .0065, silver, .004, 60, loop=True)
        flush("SleeveArm"+suffix(s))
        lower = undersleeve(s, silk, silver)
        for k in range(12):
            ball(lower.at(tau*k/12, -.205, .002), (.0034,)*3, pearl, 8, 6)
        bell(s, gauze, silver, .44)
        flush("SleeveElbow"+suffix(s))


def esmeralda():
    """Emerald silk over golden brocade, ivy climbing everywhere."""
    silk, cloth_, gold, pearl, gauze = "Seda esmeralda:2f6b55", "Brocado ouro:c4ab78", "Ouro velho:c9a55e", "Pedra:f2ead8", "Tule verde:4f8a74"
    g = Overdress(hem=(.388, .310), fold=1.3, pleats=20, open_neck=True, train=.40)
    half, level = .118, .446
    g.sew(lambda a, z: "Pele:"+SKIN if g.bare(a, z, half, level) else (cloth_ if abs(a) < (g.BODICE if z > g.waist(a) else g.SKIRT) else silk), 256)
    g.neckline(half, level, gold, .011)
    for s in (-1, 1):
        # Two stems of ivy cross each other on either edge.
        for flip in (-1, 1):
            g.vine(s*(g.SKIRT+.145), -.770, .055, .017, .030, gold, 13, flip=flip)
        g.trace(lambda t: (s*(g.SKIRT+.022), -.790+(g.waist(g.SKIRT)+.785)*t), .0120, gold, .003, 90)
        g.trace(lambda t: (s*(g.BODICE+.014), g.waist(g.BODICE)+(.440-g.waist(g.BODICE))*t), .0090, gold, .003, 50)
        g.vine(s*.54, .110, .430, .010, .026, gold, 8, flip=s)
    for k in range(9):
        # Bows of cord close the front, smaller towards the waist.
        z = .415-.040*k
        w = .040-.0022*k
        for s in (-1, 1):
            g.leaf(s*w*.55/g.size(z)[0], z, w, .0070-.0003*k, s*1.35, gold, .004)
        ball(g.at(0, z, .006), (.0045,)*3, pearl, 8, 6)
    for d, wide in ((.009, .0060), (-.009, .0060)):
        g.trace(lambda t: (tau*t-pi, g.waist(tau*t-pi)+d), wide, gold, .006, 160, loop=True)
    for k in range(36):
        a = tau*k/36-pi
        ball(g.at(a, g.waist(a), .007), (.0052, .004, .0042), pearl if k % 2 else gold, 8, 6)
    for k in range(46):
        a = .95+(tau-1.90)*k/45
        g.leaf(a, -.735, .070, .0110, .50*(1 if k % 2 else -1), gold)
        g.leaf(a+.030, -.690, .034, .0060, -.35*(1 if k % 2 else -1), gold)
    g.trace(lambda t: (g.SKIRT+.03+(tau-2*g.SKIRT-.06)*t, -.786), .0110, gold, .003, 300)
    overlay(g, gauze, gold, .085, (.010, .040), 1.25)
    flush("Robe")
    for s in (-1, 1):
        # Two puffs tied with gold, brocade showing between the panes.
        arm = Fitted(s, [(.0800, .004, .004), (.0770, .026, .026), (.0660, .050, .050), (.0420, .074, .074), (.0050, .088, .088), (-.050, .088, .089),
                         (-.095, .076, .077), (-.110, .072, .073), (-.150, .080, .081), (-.195, .078, .079), (-.236, .064, .065)])
        grid(120, 44, lambda u, v: arm.at(tau*u, .080-.316*v, .0040*sin(pi*v)*(2*abs(cos(6*tau*u))-1)),
             lambda u, v: cloth_ if abs((u*12) % 1-.5) < .17 and .10 < v < .94 else silk)
        for z in (-.103, -.230):
            arm.trace(lambda t: (tau*t-pi, z), .0110, gold, .006, 60, loop=True)
        for k in range(12):
            ball(arm.at(tau*k/12, -.103, .010), (.0040,)*3, pearl, 8, 6)
        flush("SleeveArm"+suffix(s))
        lower = undersleeve(s, silk, gold)
        for q in (-1, 1):
            lower.trace(lambda t: (q*(tau*1.5*t), -.030-.200*t), .0036, gold, .003, 90)
        for k in range(16):
            lower.leaf(tau*1.5*k/16+.20, -.040-.200*k/16, .024, .0055, .9, gold, .003)
        flush("SleeveElbow"+suffix(s))


def aurora():
    """Dawn rose: silk under falling tiers of tulle, strewn with blossoms."""
    silk, blush, gauze, gold, white, pearl = "Seda aurora:c79c99", "Prata rosa:c98f8b", "Tule aurora:e9c3bd", "Ouro claro:cfac7c", "Prata alva:c8bdb8", "Pedra:f6efe8"
    g = Gown(hem=(.385, .310), waist=.97, fold=1.1, pleats=18, open_neck=True)
    neck = Neck(g, .172, .446, 2.0)
    g.sew(lambda a, z: "Pele:"+SKIN if neck.bare(a, z) else silk, 256, neck)
    neck.trim(.0100, gold)
    # Three tiers of tulle, each fuller than the one above.
    for top, low, flare in ((.080, -.300, .034), (.075, -.540, .024), (.070, -.775, .014)):
        def tier(u, v):
            a, z = tau*u, top+(low-top)*v
            return g.at(a, z, .006+flare*v**.8+.010*v*cos(31*a+9*top))
        grid(200, 26, tier, gauze)
        cord(lambda t: tier(t, 1), .0030, gold, 240)
    # Blossoms gather at the neckline and the waist, and fall over the skirt.
    for k in range(13):
        a = neck.wide*(2*k/12-1)*.94
        flower(g, a, neck.edge(a)-.020, .0130+.003*(k % 2), white if k % 2 else blush, pearl if k % 2 else gold, 5, k, .005)
        g.leaf(a+.05, neck.edge(a)-.040, .020, .0042, .5 if k % 2 else -.5, gold)
    for s in (-1, 1):
        for k in range(7):
            t = k/6
            flower(g, s*(.62*(1-t)**1.2+.03), .400-.290*t, .0135-.004*t, blush if k % 2 else white, gold, 5, k, .004)
            g.leaf(s*(.62*(1-t)**1.2+.10), .392-.290*t, .022, .0042, s*.7, gold)
    g.ring(.090, .024, blush, .006, .030)
    for d in (-.013, .013):
        g.ring(.090+d, .0036, gold, .009, .030)
    for k in range(170):
        a, t = tau*rng.random(), rng.random()**1.7
        z = .040-.760*t
        lift = .012+.034*t
        flower(g, a, z, rng.uniform(.0095, .0165)*(1.05-.35*t), rng.choice((white, blush, white)), rng.choice((gold, pearl)), 5, 6*rng.random(), lift)
        if k % 2:
            g.leaf(a+.06, z-.012, .020, .0045, rng.uniform(-1.5, 1.5), gold, lift)
    flush("Robe")
    for s in (-1, 1):
        puff(s, silk)
        arm = Fitted(s, PUFF)
        for k in range(9):
            flower(arm, tau*k/9, -.098, .0135, white if k % 2 else blush, gold, 5, k, .006)
        arm.trace(lambda t: (tau*t-pi, -.120), .0060, gold, .004, 60, loop=True)
        flush("SleeveArm"+suffix(s))
        lower = undersleeve(s, silk, gold)
        for k in range(10):
            flower(lower, tau*k/10, -.205, .0095, white if k % 2 else blush, gold, 5, k, .003)
        bell(s, gauze, gold, .30, 11)
        flush("SleeveElbow"+suffix(s))


def cord(line, width, dye, n):
    """A round cord along line(t)."""
    points = [Vector(line(k/n)) for k in range(n+1)]
    base = len(verts)
    for k, p in enumerate(points):
        along = (points[min(n, k+1)]-points[max(0, k-1)]).normalized()
        side = along.cross(Vector((p.x, p.y, .001))).normalized()
        up = side.cross(along)
        verts.extend([p+width/2*(cos(tau*q/6)*side+sin(tau*q/6)*up) for q in range(6)])
    for k in range(n):
        for q in range(6):
            faces.append((base+6*k+q, base+6*k+(q+1) % 6, base+6*k+6+(q+1) % 6, base+6*k+6+q))
            dyes.append(dye)


def blade(surface, dye):
    """A small leaf on surface(x, y), with x from -1 to 1 and y about 0."""
    base = len(verts)
    for k in range(6):
        w = sin(pi*k/5)**.8
        verts.extend([Vector(surface(x*w, k/5-.5)) for x in (-1, 1)])
    for k in range(5):
        faces.append((base+2*k, base+2*k+1, base+2*k+3, base+2*k+2))
        dyes.append(dye)


def stitched_falcon(cloth_, silver, gold):
    """The falcon of the Vale with open wings, sewn on the back of a cape."""
    def on(u, v):
        x, y, z = cloth_(u, v)
        return x, y+.004, z

    def feather(start, end, width, dye):
        du, dv = end[0]-start[0], end[1]-start[1]
        long = sqrt(du*du+dv*dv)

        def surface(u, v):
            r = width*(u-.5)*(.22+.78*sin(pi*v))/long
            return on(start[0]+du*v-dv*r, start[1]+dv*v+du*r*.6)
        grid(4, 18, surface, dye, False)
    for s in (-1, 1):
        for row, (count, near, long) in enumerate(((9, .030, 1.0), (7, .026, .62))):
            for k in range(count):
                f = k/(count-1)
                start = (.5+s*(near+.150*f), .455+.105*sin(pi*.62*f)-.012*row)
                turn = 1.45-1.25*f
                reach = long*(.115+.055*f)
                feather(start, (start[0]+s*reach*cos(turn)*.95, start[1]-reach*sin(turn)*1.15), .024, silver)
        feather((.5+s*.010, .470), (.5+s*.200, .555), .026, silver)
        feather((.5+s*.004, .330), (.5+s*.040, .235), .024, silver)
    feather((.5, .345), (.5, .225), .026, silver)
    feather((.5, .305), (.5, .530), .062, silver)
    feather((.5, .500), (.488, .565), .046, silver)
    feather((.492, .552), (.468, .543), .016, gold)


OUTFITS = {f.__name__: f for f in (costume, realeza, vinho, lua, esmeralda, aurora, banquete, corte, viagem, winterfell, discreta, luto, manto, camisola)}
CAPES = {"costume": (.239, .423, -.785, .797), "realeza": (.239, .423, -.785, .797), "viagem": (.239, .320, -.170, .797), "discreta": (.239, .435, -.760, .797),
         "luto": (.239, .423, -.785, .797), "manto": (.239, .395, -.500, .797)}

if __name__ == "__main__":
    for name in sys.argv[sys.argv.index("--")+1:]:
        bpy.ops.wm.read_factory_settings(use_empty=True)
        OUTFITS[name]()
        path = cloth.ASSETS/(name+".glb")
        bpy.ops.export_scene.gltf(filepath=str(path), export_format="GLB", export_yup=True)
        cloth.bind(name, CAPES.get(name, (.239, .423, -.785, .797)))
        # Only the bound garment is used by the game.
        path.unlink()
        print(name, "pronto")
