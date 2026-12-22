"""Sews Eleonora's other outfits, after docs/ELEONORA_LOOKS.md.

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
    shader.inputs["Metallic"].default_value = .55 if metal else 0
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
        (.580, .050, .049, 0), (.620, .046, .046, 0)]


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
        ripple = fold*cos(self.pleats*a+1.1*sin(3*a)+z)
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

    def sew(self, dye, n=208):
        """Makes the faces, each coloured by dye(angle, height); None leaves a hole."""
        top = self.rows[-1][0]
        levels = [self.bottom+(.02-self.bottom)*k/26 for k in range(26)]+[.02+(top-.02)*k/64 for k in range(65)]
        if not self.open:
            levels.append(top+1e-4)

        def point(u, v):
            z = levels[round(v*(len(levels)-1))]
            if z > top:
                w, d = .063, .055
                return Vector((w*sin(tau*u), -d*cos(tau*u), top))
            return self.at(tau*u, z)

        def colour(u, v):
            k = v*(len(levels)-1)
            z = (levels[int(k)]+levels[min(len(levels)-1, int(k)+1)])/2
            a = tau*u if u < .5 else tau*(u-1)
            return dye(a, z)
        grid(n, len(levels)-1, point, colour)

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
            verts.extend([p-side*w, p+side*w])
        for k in range(n):
            faces.append((base+2*k, base+2*k+1, base+2*k+3, base+2*k+2))
            dyes.append(dye)

    def ring(self, z, width, dye, lift=.004, dip=0.0, n=120):
        self.trace(lambda t: (tau*t-pi, z-dip*exp(-abs((tau*t-pi)/.30))), width, dye, lift, n, loop=True)

    def leaf(self, a, z, long, wide, tilt, dye, lift=.0045):
        """A pointed petal; tilt 0 points up, positive leans to her left."""
        w = self.size(z)[0]
        base = len(verts)
        for k in range(7):
            t = k/6
            s = wide*sin(pi*t)**.8
            for q in (-s, s):
                along, across = long*(t-.5), q
                verts.append(self.at(a+(along*sin(tilt)+across*cos(tilt))/w, z+along*cos(tilt)-across*sin(tilt), lift))
        for k in range(6):
            faces.append((base+2*k, base+2*k+1, base+2*k+3, base+2*k+2))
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
        fold = folds*(.029-.016*v)*cos(s*7*pi+.6*v)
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


def banquete():
    """Midnight velvet with a train, feathers of silver thread."""
    velvet, deep, silver, chiffon = "Veludo:1d2a5c", "Fundo:131c42", "Prata:d5dbe6", "Tule azul:2c3c80"
    g = Gown(hem=(.405, .325), fold=1.25, pleats=15, open_neck=True, train=.85)
    half, level = .112, .455
    g.sew(lambda a, z: "Pele:"+SKIN if g.bare(a, z, half, level) else (deep if cos(g.pleats*a+1.1*sin(3*a)+z) < -.55 and z < -.02 else velvet))
    g.neckline(half, level, silver, .009)
    # Small feathers of silver thread at the neckline and over the hem.
    for k in range(13):
        x = -.104+.208*k/12
        g.leaf(g.turn(x, level-.022), level-.022, .034, .0052, .75*x/.104, silver)
    for s in (-1, 1):
        for k in range(3):
            g.leaf(s*g.turn(half+.014, .47+.02*k), .468+.020*k, .026, .0045, s*.9, silver)
    count = 84
    for k in range(count):
        a = tau*k/count-pi
        g.leaf(a, -.705+.012*(k % 2), .078, .0052, .42*(1 if k % 2 else -1), silver)
        g.leaf(a+tau/count/2, -.650, .036, .0034, .30*(-1 if k % 2 else 1), silver)
    g.ring(-.775, .008, silver, .006)
    for s in (-1, 1):
        g.trace(lambda t: (s*(.10+.52*t), -.02+.46*t-.10*sin(pi*t)), .004, deep, .003, 30)
    # A belt of links that falls to a point.
    for k in range(44):
        a = tau*k/44-pi
        z = .108-.060*exp(-abs(a/.30))
        g.leaf(a, z, .021, .0062, pi/2, silver, .008)
    for k in range(5):
        ball(g.at(0, .030-.030*k, .008), (.0055, .004, .011), silver, 8, 5)
    flush("Robe")
    for s in (-1, 1):
        back = lambda a: .34*(.5-.5*cos(a))**1.4
        rows = [(.004, .062, .064), (-.05, .062, .066), (-.12, .072, .084), (-.20, .088, .112), (-.27, .098, .128)]
        sleeve(None, s, rows, chiffon, 40, .05, 9, (.016, .02), back)
        k = lambda a: Vector((s*.016+.098*(1+.05*cos(9*a))*sin(a)*s, -.128*(1+.05*cos(9*a))*cos(a)+.02, -.27-back(a)))
        for i in range(40):
            p, q = k(tau*i/40), k(tau*(i+1)/40)
            base = len(verts)
            verts.extend([p, q, q+Vector((0, 0, .010)), p+Vector((0, 0, .010))])
            faces.append((base, base+1, base+2, base+3)), dyes.append(silver)
        flush("SleeveElbow"+("A" if s < 0 else "B"))


class Tube(Gown):
    """An upper sleeve, to be sewn on like a gown: a tube round the arm."""

    def __init__(self, side, rx, ry):
        """The body's rings from hem to neck, changed by these measures."""
        self.side, self.rx, self.ry = side, rx, ry

    def size(self, z):
        return self.rx, self.ry, 0, 0

    def at(self, a, z, lift=0.0):
        return Vector((self.side*(self.rx+lift)*sin(a), -(self.ry+lift)*cos(a), z))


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


def corte():
    """Lavender bliaut: low belt, fine pleats, open sleeves to the floor."""
    velvet, seam, silver, lined = "Veludo lavanda:9a96ae", "Costura:7d7894", "Prata:e0e3ec", "Forro cinza:c4c9d4"
    # A bliaut: long fitted body, low belt, a skirt of many fine pleats.
    g = Gown(hem=(.350, .285), waist=.97, fold=1.35, pleats=26, open_neck=True)
    half, level = .106, .448
    g.sew(lambda a, z: "Pele:"+SKIN if g.bare(a, z, half, level) else (seam if cos(26*a+1.1*sin(3*a)+z) < -.70 and z < -.03 else velvet), 260)
    # Embroidery only at the neckline: two wings that meet under a stone.
    g.neckline(half, level, silver, .013)
    for s in (-1, 1):
        wing(g, 0, .392, s, .092, silver)
    ball(g.at(0, .402, .008), (.0085, .006, .012), "Pedra:e8eefb", 10, 6)
    # Laced down both sides, over a paler gap, as the bliaut was.
    for s in (-1, 1):
        side = s*1.95
        g.trace(lambda t: (side, .075+.300*t), .020, lined, .003, 40)
        for k in range(9):
            z = .085+.031*k
            d = g.size(z)[1]
            for q in (-1, 1):
                g.trace(lambda t: (side+q*(.014-.028*t)/d, z+.031*t), .0050, silver, .006+.001*(q > 0), 5)
        for q in (-1, 1):
            g.trace(lambda t: (side+(q*.006+.012*q*t)/.11, .085-.120*t), .0046, silver, .009, 10)
    # The long belt: once round the waist, once low on the hips, and down.
    g.ring(.098, .014, silver, .006)
    g.ring(.030, .017, silver, .008, .052)
    ball(g.at(0, -.026, .012), (.015, .008, .017), silver, 12, 6)
    for s in (-1, 1):
        g.trace(lambda t: (s*(.020+.030*t+.006*sin(5*t))/g.size(-.03-.42*t)[0], -.03-.42*t), .012, silver, .012, 40)
        ball(g.at(s*.050/g.size(-.45)[0], -.462, .014), (.007, .006, .014), silver, 8, 5)
    flush("Robe")
    for s in (-1, 1):
        # Velvet close to the arm, embroidered high up and nowhere else.
        arm = Tube(s, .071, .073)
        grid(40, 24, lambda u, v: arm.at(tau*u, -.020-.225*v), velvet)
        for z in (-.052, -.142):
            arm.trace(lambda t: (tau*t-pi, z), .0085, silver, .003, 60, loop=True)
        for k in range(7):
            a = tau*k/7
            arm.leaf(a, -.097, .076, .0105, .42, silver, .003)
        flush("SleeveArm"+("A" if s < 0 else "B"))
        # Cut in a circle: short in front, almost to the floor behind.
        def fall(u, v, inset):
            a = tau*u
            back = (.5-.5*cos(a))**1.7
            long = .085+.845*back
            r = 1+.075*v*cos(9*a)
            rx, ry = .068+.034*v**.8-inset, .070+.085*v**.8-inset
            return s*(rx*r*sin(a)+.018*v), -ry*r*cos(a)+.050*v, .030-long*v
        grid(72, 30, lambda u, v: fall(u, v, 0), lambda u, v: silver if v > .985 else velvet)
        grid(72, 30, lambda u, v: fall(u, v, .004), lined)
        flush("SleeveHang"+("A" if s < 0 else "B"))


def viagem():
    """Riding clothes: split linen skirt under wine leather."""
    linen, shade, ice, wine, gold = "Linho:efe4cc", "Linho dobra:d9caa9", "Azul-gelo:b4cde0", "Couro vinho:5a1f2b", "Ouro:d8ad5c"
    skirt = Gown(hem=(.330, .275), fold=1.0, pleats=14, bottom=-.70)
    split = lambda a, z: (abs(a) < .10+.42*(-.22-z)/.48 or abs(abs(a)-pi) < .08+.30*(-.22-z)/.48) and z < -.22
    skirt.sew(lambda a, z: None if z > -.05 or split(a, z) else (shade if cos(14*a+1.1*sin(3*a)+z) < -.6 else linen))
    for s in (-1, 1):
        skirt.trace(lambda t: (s*(.10+.42*t), -.22-.48*t), .010, gold, .003, 30)
        skirt.trace(lambda t: (s*(pi-.08-.30*t), -.22-.48*t), .010, gold, .003, 30)
    # The tunic lies over it, to the middle of the thigh.
    g = Gown(hem=(.44, .37), fold=.7, pleats=10, bottom=-.255)
    front = lambda a, z: abs(a) < .05+.20*max(0, -z)/.25
    g.sew(lambda a, z: ice if front(a, z) and z < .02 else (ice if z > .588 else (shade if cos(10*a+1.1*sin(3*a)+z) < -.72 and z < .0 else linen)))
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
    g = Gown(hem=(.385, .310), fold=1.15, pleats=13)
    g.sew(lambda a, z: dark if z < -.725 or z > .59 else velvet)
    g.ring(-.722, .008, iron, .004)
    g.ring(-.790, .010, leather, .005)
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
        # The cuff runs to a point over the back of the hand.
        sleeve("SleeveElbow", s, [(-.150, .054, .053), (-.185, .054, .052), (-.232, .050, .047)],
               lambda u, v: dark, hang=lambda a: .052*max(0, sin(a))**3)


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
    silk, soft, cobalt, deep = "Seda celeste:9dbfdc", "Seda sombra:88aecf", "Veludo cobalto:2b4482", "Cobalto fundo:1b3070"
    g = Gown(hem=(.335, .272), waist=1.12, fold=1.1, pleats=13)
    over = lambda z: .62+.16*max(0, -z)
    g.sew(lambda a, z: cobalt if abs(a) > over(z) and z < .50 else (cobalt if z < -.735 else (soft if cos(13*a+1.1*sin(3*a)+z) < -.62 and z < .05 else silk)))
    for s in (-1, 1):
        g.trace(lambda t: (s*over(-.797+1.26*t), -.797+1.26*t), .016, deep, .008, 70)
    flush("Robe")
    cape(-.785, .430, .350, lambda u, v: deep if min(u, 1-u) < .016 or v < .014 else cobalt, 0, .6)
    flush("Cape")
    mantle(lambda u, v: deep if v < .045 else cobalt, .372, .185, .118, 0, .296)
    flush("Mantle")
    for s in (-1, 1):
        sleeve("SleeveElbow", s, [(.012, .058, .060), (-.06, .058, .059), (-.18, .060, .060), (-.292, .064, .066)],
               lambda u, v: cobalt if v > .93 else silk)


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
    g.sew(lambda a, z: fold if cos(17*a+1.1*sin(3*a)+z) < -.66 and z < .30 else linen, 260)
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
               lambda u, v: fold if cos(tau*u*11) < -.7 else linen, 44, .035, 11)
        sleeve(None, s, [(.045, .066, .068), (.010, .079, .082), (-.07, .084, .087), (-.15, .076, .079), (-.198, .048, .047)],
               lambda u, v: fold if cos(tau*u*11) < -.7 else linen, 44, .03, 11)
        sleeve(None, s, [(-.196, .050, .049), (-.206, .050, .049)], ribbon)
        sleeve("SleeveElbow", s, [(-.204, .048, .047), (-.244, .070, .070)], lace_, 60, .16, 10)


OUTFITS = {f.__name__: f for f in (banquete, corte, viagem, winterfell, discreta, luto, manto, camisola)}
CAPES = {"viagem": (.239, .320, -.170, .797), "discreta": (.239, .435, -.760, .797),
         "luto": (.239, .430, -.785, .797), "manto": (.239, .395, -.500, .797)}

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
