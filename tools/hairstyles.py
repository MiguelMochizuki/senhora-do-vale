"""Combs Eleonora's hairstyles.

Called by portrait.py -- --style ID. Axes are the portrait's: x, height,
forward. Hair lies on an ellipsoid around her skull: every strand is combed
along it from the hairline or a parting to where it is gathered, so nothing
starts in the air or sinks in the head. Strands named Tail hang free on the
hair chains; the others follow the head."""
from math import sin, cos, pi, tau, sqrt
import bpy
from mathutils import Vector
from mathutils.bvhtree import BVHTree

CENTRE = Vector((0, .042, -.030))
SKULL = Vector((.143, .137, .147))
GLINT = None  # the shader lights the hair
PEARL, SILVER, ROSE, LEAF = "f3ead8", "d9dde4", "e9b9b4", "8fa58a"
WINE, GOLD, WOOD, GREY = "5a1f2b", "d8ad5c", "8a6238", "8b9099"
VEIL = "Tule_eef3fb"
SKIN = "dfa88c"
# The style "folha", in metres and radians: see tools/hair_likeness.py.
LOOK = {
    "crown": .010, "corner": .006, "side": .008, "ripple": .0070, "beat": 12.0, "lock": .012, "waves": 28,
    "back_wave": 1.0, "brow": .0, "rolls": 8, "roll": .015, "roll_out": .006, "stray": 8, "curl": .012, "curl_beat": 17.0}
# The first eight follow the user's own sheet (docs/arte/ELEONORA_LOOKS.md).
STYLES = ("vale", "alta", "rede", "sela", "norte", "ninguem", "recolhida", "catorze",
          "ondas", "coroa", "coque", "rabo", "folha")
LOOSE = dict(lanes=11, rows=6, spread=2.25, top=.0)
# How the free hair is divided into chains: columns, links, where they start,
# and which column a point belongs to (None: by angle, up to `spread`).
RIG = {
    "ondas": LOOSE, "vale": LOOSE, "rede": LOOSE, "norte": LOOSE, "folha": LOOSE,
    "catorze": dict(lanes=2, rows=7, spread=1, top=-.10,
                    lane=lambda x, y, z: .5+(-x-braid_at(y)[0])/.05),
    "sela": dict(lanes=2, rows=7, spread=1, top=-.09, lane=lambda x, y, z: .5+x/.05),
    "recolhida": dict(lanes=7, rows=9, spread=1.25, top=-.02),
    "rabo": dict(lanes=5, rows=7, spread=.42, top=.06),
}


def way(p):
    """Direction, in the ellipsoid's own units, of a point near the head."""
    d = Vector(p)-CENTRE
    return Vector((d.x/SKULL.x, d.y/SKULL.y, d.z/SKULL.z)).normalized()


def dome(d, lift=0.0):
    return Vector((CENTRE.x+d.x*(SKULL.x+lift), CENTRE.y+d.y*(SKULL.y+lift), CENTRE.z+d.z*(SKULL.z+lift)))


def slerp(a, b, t):
    angle = a.angle(b)
    if angle < 1e-4:
        return a.copy()
    return (a*sin((1-t)*angle)+b*sin(t*angle))/sin(angle)


def along(points, t):
    """Catmull-Rom through points."""
    n = len(points)-1
    k = min(int(t*n), n-1)
    f = t*n-k
    p = [Vector(points[max(0, min(n, k+i))]) for i in (-1, 0, 1, 2)]
    return .5*(2*p[1]+(p[2]-p[0])*f+(2*p[0]-5*p[1]+4*p[2]-p[3])*f*f+(3*p[1]-p[0]-3*p[2]+p[3])*f**3)


# Right half of the hairline, from the middle of the forehead to the nape.
HAIRLINE = [(.0, .117, .100), (.035, .116, .097), (.070, .103, .086), (.097, .077, .071),
            (.112, .046, .052), (.121, .020, .022), (.126, .012, -.030), (.112, -.040, -.075),
            (.080, -.068, -.105), (.040, -.080, -.120), (.0, -.083, -.125)]
BRAID = [(.050, -.055, -.150), (.105, -.095, -.080), (.128, -.130, .010), (.136, -.180, .105),
         (.130, -.270, .190), (.118, -.400, .225), (.106, -.530, .225), (.098, -.640, .210)]


def braid_at(y):
    lo, hi = 0.0, 1.0
    for _ in range(18):
        mid = (lo+hi)/2
        lo, hi = (mid, hi) if along(BRAID, mid).y > y else (lo, mid)
    return along(BRAID, lo)


def build(style, strand, grid, mesh, rng, chestnut, face):
    """Combs one style with the tools portrait.py hands over."""
    dyes = chestnut

    def cap():
        rows = []
        for k in range(29):
            phi = pi*(k/28-.5)
            rows.append([tuple(dome(Vector((cos(phi)*sin(j*pi/28), sin(phi), cos(phi)*cos(j*pi/28))), -.009))
                         for j in range(56)])
        grid("Cap", rows, dyes[1])

    def comb(start, end, radius, lift=.012, name="Comb", glint=.45, bow=0.0, tip=.45, root=.5):
        a, b = way(start), way(end)
        phase = rng.random()*tau
        side = 1 if a.x >= 0 else -1
        # Hair from the forehead goes over the crown. Its goal is almost
        # opposite, where the shortest way round could cross the face.
        far = max(0, min(1, (-a.dot(b)-.35)/.4))
        over = Vector((a.x*.9+side*.10, .85, .05)).normalized()

        def path(t):
            d = slerp(a, b, t)
            if far:
                d = d.lerp(slerp(slerp(a, over, t), slerp(over, b, t), t), far).normalized()
            p = dome(d, lift*sin(pi*min(1, t*1.25+.06))+.0035+.0025*sin(9*t+phase))
            p.y -= bow*sin(pi*t)
            p.x += side*bow*.35*sin(pi*t)
            if name == "Comb":
                p -= d*.007*max(0, 1-9*t)
            return p
        strand(name, path, lambda t: radius*(root+(1-root)*sin(pi*min(1, t*.9+.1))**.6)*(1-(1-tip)*t**4),
               rng.choice(dyes[1:4]+[dyes[4]]), 22, GLINT if rng.random() < glint else None)

    def swept(goal, count, radius, lift=.012, first=0.0, last=1.0, parting=0.0, spread=.02, bow=0.0):
        """From the whole hairline to one gathering point."""
        for s in (-1, 1):
            for i in range(count):
                a = first+(last-first)*i/(count-1)
                p = along(HAIRLINE, a)
                shift = parting*max(0, 1-a*5)
                q = Vector((s*p.x+shift, p.y, p.z))
                g = Vector(goal)+Vector((s*spread*(1-2*a), spread*(.5-a), 0))
                comb(q, g, radius*(.85+.3*rng.random()), lift*(.75+.5*rng.random()), bow=bow*(1-a))

    def braid(name, path, wide, thick, turns, segments, out=None, taper=0.0, colours=None):
        """A true three-strand plait: each strand weaves over and under."""
        def frame(t):
            e = 1e-3
            tangent = (path(min(1, t+e))-path(max(0, t-e))).normalized()
            p = path(t)
            normal = out(p) if out else p-Vector((CENTRE.x, p.y, CENTRE.z))
            normal = (normal-tangent*normal.dot(tangent)).normalized()
            return p, tangent.cross(normal), normal
        for k in range(3):
            def ply(t):
                p, side, normal = frame(t)
                phase = turns*tau*t+k*tau/3
                size = (1-taper*t)*(min(1, .25+9*t) if name == "Plait" else 1)
                return p+side*wide*size*sin(phase)+normal*wide*.55*size*sin(2*phase)
            strand(name, ply, lambda t: thick*(1-taper*t)*((.6+.4*min(1, 14*t, 14*(1-t)+taper)) if name != "Plait" else min(1, .3+9*t, .3+9*(1-t))),
                   (colours or dyes[1:4])[k], segments, GLINT)

    def bead(p, r, dye):
        p = Vector(p)
        grid("Bead", [[tuple(p+r*Vector((cos(a)*sin(j*tau/10), sin(a), cos(a)*cos(j*tau/10)))) for j in range(10)]
                      for a in (pi*(k/6-.5)*.98 for k in range(7))], dye, cap=True)

    def flower(p, size, dye, heart=PEARL):
        p = Vector(p)
        normal = way(p)
        u = normal.cross(Vector((0, 1, .01))).normalized()
        v = normal.cross(u)
        for k in range(5):
            a = k*tau/5+rng.random()*.2
            at = u*cos(a)+v*sin(a)
            strand("Petal", lambda t: p+normal*(.004+.006*t)+at*size*t,
                   lambda t: size*.42*sin(pi*min(1, .12+.85*t))**.7, dye, 6)
        bead(p+normal*.010, size*.3, heart)

    def tendril(s, start, drop, radius, sway=.010):
        phase = rng.random()*2
        strand("Curl", lambda t: (s*(start[0]+.016*t+sway*t**.5*sin(10*t+phase)), start[1]-drop*t,
                                  start[2]+.014*sin(8*t+phase)-.01*t),
               lambda t: radius*(1-t**2)+.0003, dyes[2], 30, GLINT)

    def crown(part, goal, count, radius, lift=.012, spread=.03):
        """From the parting, over the crown, to where the hair is gathered."""
        for s in (-1, 1):
            for i in range(count):
                f = i/(count-1)
                start = along(part, f)+Vector((s*.004, 0, 0))
                comb(start, Vector(goal)+Vector((s*spread*(1-f), spread*(.6-f), 0)), radius,
                     lift*(.8+.4*rng.random()))

    def loose(part, count=42, length=.52, volume=.0, front=3, wavy=1.0, round_to=1.80):
        """Waves from a parting: the sides flow back behind the shoulders and
        only the first few locks of each side fall in front of them."""
        for s in (-1, 1):
            for i in range(count):
                ahead = i >= count-front
                back = 1.98+.05*(i-count+front) if ahead else round_to*(i+.5)/(count-front)
                a = way(along(part, max(.05, min(1, 1.0-back/2.02))))
                equator = Vector((s*sin(back), -.12, -cos(back))).normalized()
                long = length+.075*sin(i*2.3)-(.12 if ahead else .05*sin(back))
                phase = rng.uniform(-.25, .25)+back*1.1
                puff = volume+.010+.012*rng.random()
                turn = .30+.05*back/2.1
                aside = sin(back)**2

                def lock(t):
                    if t < turn:
                        f = t/turn
                        p = dome(slerp(a, equator, f), puff*sin(f*pi/2)+.006*sin(pi*f)-.002*max(0, 1-5*f))
                        if back > 1.4:
                            # The front locks clear the brow before they fall.
                            p.y += .040*(back-1.4)*sin(pi*f)
                            p.z -= .010*sin(pi*f)
                        return p
                    f = (t-turn)/(1-turn)
                    p = dome(equator, puff)
                    away = Vector((equator.x, 0, equator.z)).normalized()
                    across = Vector((away.z, 0, -away.x))
                    wave = .040*wavy*sqrt(f)*sin(12.5*f+phase)
                    p = p+Vector((0, -long*f, 0))+away*(.010*f+.6*wave)+across*wave
                    if ahead:
                        p.z += .17*f**.8
                        p.x -= s*.020*f
                    else:
                        p.z -= (.19*aside+.035)*f**.9
                        p.x -= s*.050*aside*f
                    return p
                strand("Tail", lock, lambda t: ((.0105 if ahead else .0215)+volume*.3)*(.42+.58*min(1, 3.5*t))*(1-.90*t**3)+.0003,
                       dyes[(i*2+1) % 5], 40, flat=(1.55, .42))
                if i % 2:
                    # Single hairs that stray from the lock keep the edge soft.
                    drift, start = rng.uniform(-.012, .012), rng.uniform(.10, .28)
                    strand("Tail", lambda t: lock(start+(1.03-start)*t)+min(1, 3*t)*(Vector((s*(.007+.012*t), 0, 0))*(1 if back > .9 else 0)
                           +Vector((drift*t, 0, -(.008+.012*t) if back < 1.3 else 0))),
                           lambda t: .0015*min(1, 6*t)*(1-t**3)+.0002, dyes[2], 40)

    def on_face(x, y, lift):
        """A point just above her skin, or above the skull where that is higher."""
        d = way((x, y, .1))
        skull = CENTRE.z+SKULL.z*sqrt(max(0, 1-((x-CENTRE.x)/SKULL.x)**2-((y-CENTRE.y)/SKULL.y)**2))
        return Vector((x, y, max(face(x, y), skull)+lift))

    def curtain(start, count=5, length=.30):
        """Locks that part over the brow and follow temple and cheek down.

        They close the opening between the loose hair and her face. The first
        one is the edge; the others lie behind it."""
        for s in (-1, 1):
            for y in (.122, .110, .098, .084, .070, .056):
                # Under them, the temple is covered as far as the plaits.
                comb((s*(.098+.42*(.088-y)), y, .066), (s*.150, y-.055, -.060), .0165, .010)
            for i in range(count):
                o = .0135*i
                phase = rng.uniform(-.4, .4)
                top = along(start, min(1, .10*i))
                line = [dome(way(top), .010)]
                for x, y, lift in ((.010, .134, .007), (.038, .119, .006), (.067, .095, .006), (.091, .060, .006), (.106, .018, .006), (.1135, -.028, .007)):
                    line.append(on_face(s*(x+.30*o), y+o*(.9 if y > .05 else .4), lift+.10*o)-Vector((0, 0, .75*o)))
                long = length-.02*i+.03*rng.random()
                for f in (.14, .28, .42, .56, .70, .85, 1.0):
                    line.append(Vector((s*(.117+.016*sin(pi*f)+.019*sqrt(f)*sin(10*f+phase)+.35*o), -.028-long*f,
                                        .056+.075*f+.015*sqrt(f)*sin(10*f+phase+1.4)-.9*o)))
                strand("Tail", lambda t: along(line, t), lambda t: (.0135-.0008*i)*(.45+.55*min(1, 4*t))*(1-.90*t**3)+.0003,
                       dyes[(2*i+1) % 4], 46, hold=.50, flat=(1.35, .45))
                strand("Tail", lambda t: along(line, .1+.9*t)+Vector((-s*.004*t, .004, .004+.006*t)),
                       lambda t: .0022*(1-t**3)+.0002, dyes[2], 40, hold=.45)

    def down(reach):
        """Short fine hairs along the hairline, so it does not start as a wall.
        `reach`: how far they run back into the hair."""
        for s in (-1, 1):
            for i in range(30):
                a = .06+.36*i/29
                p = along(HAIRLINE, a)
                low = .003+.006*rng.random()
                x, y = s*p.x*(.97+.02*rng.random()), p.y-low
                lean = rng.uniform(.016, .030)
                strand("Down", lambda t: on_face(x+s*lean*t*(1-.3*t), y+(low+reach)*t, .0006+.0022*t*t),
                       lambda t: .0009*(.15+.85*t), dyes[2+i % 2], 8)

    def plait(points, wide, thick, turns, lift=.020, segments=100, wobble=0.0):
        d = [way(p) for p in points]

        def path(t):
            e = slerp(slerp(d[0], d[1], t), slerp(d[1], d[2], t), t)
            return dome(e, lift*(1-wobble*(1-t)**3))
        braid("Plait", path, wide, thick, turns, segments)
        return path

    def combed():
        """The outside of the hair combed so far: a function that lays a point
        on it, `gap` above, in the direction given."""
        points, faces = [], []
        for item in bpy.data.objects:
            if item.type == "MESH":
                base = len(points)
                points += [(v.co.x, v.co.z, -v.co.y) for v in item.data.vertices]
                faces += [[base+i for i in poly.vertices] for poly in item.data.polygons]
        tree = BVHTree.FromPolygons(points, faces)

        def reach(d):
            ray = Vector((d.x*SKULL.x, d.y*SKULL.y, d.z*SKULL.z))
            hit = tree.ray_cast(CENTRE+ray*2.5, -ray)[0]
            return (hit-CENTRE).length/ray.length if hit else 1.0

        def outer(d, gap):
            # The mean of the neighbourhood: a plait bridges the gaps between
            # locks and does not climb each of them.
            u = d.cross(Vector((.01, 1, .02))).normalized()
            w = d.cross(u)
            near = sorted(reach((d+u*x+w*y).normalized()) for x in (-.09, 0, .09) for y in (-.09, 0, .09))
            ray = Vector((d.x*SKULL.x, d.y*SKULL.y, d.z*SKULL.z))
            return CENTRE+ray*(sum(near[4:])/5)+ray.normalized()*gap
        return outer

    def laid(points, outer, gap):
        """A smooth line over the hair, through three places on her head."""
        d = [way(p) for p in points]
        spots = [outer(slerp(slerp(d[0], d[1], t), slerp(d[1], d[2], t), t), gap) for t in (i/40 for i in range(41))]
        for _ in range(5):
            spots = spots[:1]+[(a+2*b+c)/4 for a, b, c in zip(spots, spots[1:], spots[2:])]+spots[-1:]
        return lambda t: along(spots, max(0, min(1, t)))

    def hugged(points, wide, thick, turns, outer, gap, segments=130, laced=True):
        """A plait that lies flat on the hair, laced with a silver thread or not."""
        path = laid(points, outer, gap)
        braid("Plait", path, wide, thick, turns, segments, out=lambda p: p-CENTRE)

        def lace(t):
            up = (path(t)-CENTRE).normalized()
            ahead = (path(min(1, t+.01))-path(max(0, t-.01))).normalized()
            size = min(1, .3+9*t, .3+9*(1-t))
            return path(t)+ahead.cross(up)*wide*.8*size*sin(turns*tau*t)+up*(thick+wide*.35)*size
        if laced:
            strand("Thread", lace, lambda t: .0013, SILVER, 150)

    def twist(points, wide, radius, turns, outer, gap=.004):
        """Two locks wound around each other, lying on the hair."""
        path = laid(points, outer, gap)
        for k in range(2):
            def ply(t):
                p = path(t)
                up = (p-CENTRE).normalized()
                ahead = (path(min(1, t+.01))-path(max(0, t-.01))).normalized()
                phase = turns*tau*t+k*pi
                return p+wide*min(1, .2+6*t)*(ahead.cross(up)*sin(phase)+up*cos(phase))
            strand("Rope", ply, lambda t: radius*(.35+.65*sin(pi*min(1, t+.10))), dyes[2+k], 60)

    def bun(knot, size, turns=7, pearls=False):
        bead(knot, size*.86, dyes[1])
        for k in range(11):
            tilt = k*pi/11

            def coil(t):
                a = tau*t
                x, y = size*.88*cos(a), size*.88*sin(a)
                return knot+Vector((x*cos(tilt), y*.96, x*sin(tilt)))
            strand("Bun", coil, lambda t: size*.21, dyes[1+k % 3], 26, GLINT)
        braid("Bun", lambda t: knot+Vector((size*1.13*cos(tau*t), size*1.1*sin(tau*t), .012-size*.2*sin(tau*t)**2)),
              size*.29, size*.23, turns, 120, out=lambda p: p-knot+Vector((0, 0, -.02)))

    MIDDLE = [(0, .115, .101), (0, .174, .030), (0, .180, -.030), (0, .165, -.095)]
    ASIDE = [(.050, .118, .096), (.046, .172, .030), (.036, .180, -.030), (.018, .168, -.090)]

    def ring(t):
        """The line of a crown of braids, from the nape (0) round the brow."""
        a = tau*t+pi
        q = Vector((.150*sin(a), .098+.052*cos(a), -.045+.128*cos(a)))
        return dome(way(q), .024)

    def gather_to_ring():
        for s in (-1, 1):
            for i in range(20):
                p = along(HAIRLINE, i/19)
                # Upwards from the hairline to the plait that circles the head.
                comb((s*p.x, p.y, p.z), ring((pi+s*pi*i/19)/tau % 1), .0205, .008, tip=.8)
            for i in range(13):
                # And from the middle parting out to it.
                f = i/12
                start = Vector((s*.004, .168+.010*sin(pi*f), .075-.20*f))
                comb(start, ring((pi+s*(.35+2.3*f))/tau % 1), .0195, .007, tip=.85)

    cap()
    down(.004 if style in ("folha", "vale", "ondas", "norte", "rede") else .022)
    if style == "ondas":
        # A deep side part and long waves, let down for the night.
        loose(ASIDE, front=0)
        curtain(ASIDE, length=.32)
        for k in range(4):
            comb((.052-.02*k, .134, .088-.006*k), (-.135, .035-.012*k, .030-.02*k), .019, .020, glint=1, tip=.8)
    elif style == "vale":
        loose(MIDDLE, front=0)
        curtain(MIDDLE)
        # Two plaits from the temples cross behind and make the low crown.
        outer = combed()
        for s in (-1, 1):
            hugged([(s*.096, .092, .068), (s*.152, .074, -.070), (-s*.062, .022, -.200)], .0120, .0094, 11, outer, .002+.005*(s > 0), 140, False)
            twist([(s*.128, .020, -.020), (s*.120, -.020, -.120), (s*.004, -.050, -.190)], .0070, .0095, 4, outer)
        clip = Vector((0, -.048, -.242))
        bead(clip, .0125, SILVER)
        for s in (-1, 1):
            for k in range(5):
                a = .15+.27*k
                strand("Clip", lambda t: clip+Vector((s*(.006+(.062-.007*k)*cos(a)*t), .004+(.062-.007*k)*sin(a)*t-.012*t*t, -.006+.012*t)),
                       lambda t: .0062*sin(pi*min(1, .2+.8*t))**.6+.0004, SILVER, 10)
    elif style == "folha":
        # Bebel's sheet of expressions: a middle parting, the front drawn back
        # in soft waves over the temples and caught behind the ears, a waved
        # lock before each ear and the rest loose down her back. LOOK holds
        # the measures taken from the sheet.
        k = LOOK

        def swell(d):
            """Height of the hair over the skull: low at the crown, full above
            the temples, as the outline of the sheet."""
            return k["crown"]+k["corner"]*2*abs(d.x)*max(0, d.y)+k["side"]*abs(d.x)

        def above(p, lift):
            """A point over her scalp, which her forehead overtakes in front."""
            q = dome(way(p), lift)
            return on_face(q.x, q.y, lift) if q.z > .06 else q

        loose(MIDDLE, count=38, front=0, wavy=k["back_wave"], round_to=1.30, volume=.001)
        for s in (-1, 1):
            # Skin shows in the parting.
            strand("Down", lambda t: above(along([(0, .108, .104)]+MIDDLE[1:], .80*t), .0032), lambda t: .0062-.0035*min(1, 3*t), SKIN, 40, flat=(1, .30))
            for y in (.128, .112, .096, .080, .064, .048, .032, .016):
                # Under the waves, the temple is covered back to the ear.
                comb((s*(.090+.30*(.100-y)), y, .066), (s*.150, y-.050, -.060), .0185, .013, tip=.8)
            for i in range(int(k["waves"])):
                # From the parting, over the side of the head, back and down.
                f = i/(int(k["waves"])-1)
                start = along(MIDDLE, .04+.66*(1-f))
                a = way((s*.0032, start.y, start.z))
                b = way((s*(.122-.045*(1-f)), .030*(1-f)-.012, -.105-.045*(1-f)))
                side = way((s*.150, .085+.060*(1-f), .020-.030*(1-f)))
                phase, high = rng.uniform(-.9, .9), rng.uniform(-.002, .003)
                beat = k["beat"]*rng.uniform(.85, 1.15)

                def wave(t):
                    d = slerp(slerp(a, side, t), slerp(side, b, t), t)
                    root = sin(pi/2*min(1, 4*t))
                    p = dome(d, (k["crown"]-.005)*(1-root)+(swell(d)+high+k["ripple"]*.6*sin(beat*t+phase))*root)
                    p.y += k["ripple"]*sin(beat*t+phase+1.3)*min(1, 3*t)
                    return p
                strand("Comb", wave, lambda t: k["lock"]*(.55+.45*min(1, 4*t))*(1-.45*t**3), dyes[rng.randrange(5)], 40, flat=(1.60, .40))
            for i in range(10):
                # The front ones arch over the brow and the temple first.
                o = .0075*i
                line = [above(along([(0, .113, .102)]+MIDDLE[1:], .028*i)+Vector((s*.0048, 0, 0)), .0040)]
                for x, y, lift in ((.016, .1220, .0045), (.038, .1170, .0060), (.069, .099, .0070), (.090, .066, .0080), (.102, .032, .0085)):
                    line.append(on_face(s*(x+.25*o), y+k["brow"]+o*(1.0 if y > .05 else .6), lift+.14*o)-Vector((0, 0, .60*o)))
                for x, y, z in ((.120, .008, .012), (.134, -.006, -.035), (.126, -.018, -.085), (.090, -.022, -.140)):
                    line.append(Vector((s*(x+.05*o), y+.8*o, z-.2*o)))
                if i == 0:
                    edge = line
                phase, beat = rng.uniform(-.9, .9), rng.uniform(15, 21)
                strand("Comb", lambda t: along(line, t)+Vector((0, .6*k["ripple"]*sin(beat*t+phase)*min(1, 3*t), .3*k["ripple"]*sin(beat*t+phase+1)*min(1, 3*t))),
                       lambda t: .0098*(.75+.25*min(1, 4*t))*(1-.50*t**3), dyes[rng.randrange(5)], 46, flat=(1.70, .34))
            for i in range(5):
                # Fine hairs soften the edge along the brow.
                drift, end = rng.uniform(-.004, .003), rng.uniform(.45, .75)
                strand("Comb", lambda t: along(edge, .06+end*t)+Vector((0, drift*sin(pi*t)-.002, .0015)), lambda t: .0011*sin(pi*min(1, .1+.9*t))+.0002, dyes[2], 30, flat=(1, 1))
            rolls = int(k["rolls"])
            for i in range(rolls):
                # Soft rolls, one above another, make the scalloped outline
                # from the crown to the ear.
                f = (i+rng.uniform(.25, .75))/rolls
                y = .172-.190*f
                d = way((s*.150, y, -.030+.020*f))
                front = way((s*(.085+.030*sin(pi*f)), y+.022, .055-.030*(1-f)))
                back = way((s*.105, y-.028, -.115))
                out = k["roll_out"]*rng.uniform(.6, 1.3)
                phase = rng.uniform(-1, 1)

                def roll(t):
                    q = slerp(slerp(front, d, t), slerp(d, back, t), t)
                    p = dome(q, swell(q)-.016*max(0, 1-3.5*t)-.006*t+(.004+out)*sin(pi*t)+.0015*sin(11*t+phase))
                    p.y += .0045*sin(9*t+phase)*sin(pi*t)
                    return p
                strand("Curl", roll, lambda t: k["roll"]*sin(pi*min(1, .10+.88*t))**.7+.0004, dyes[rng.randrange(1, 5)], 34, flat=(1.25, .62))
                for n in range(int(k["stray"])):
                    # Single hairs loop out of the outline and back into it.
                    top, tall = y+rng.uniform(.004, .022), rng.uniform(.020, .042)
                    away, deep = rng.uniform(.010, .018), rng.uniform(-.045, .015)

                    def loop(t):
                        q = way((s*.150, top-tall*t, deep-.030*t))
                        return dome(q, swell(q)+k["roll"]*.30+away*sin(pi*t)**.8-.003)
                    strand("Curl", loop, lambda t: .0012*sin(pi*min(1, .1+.9*t))+.0002, dyes[2+n % 2], 22)
            for n, (start, drop, sway, thick) in enumerate((((.094, .058, .062), .235, 1.0, .0040), ((.098, .050, .055), .200, .8, .0024),
                                                           ((.104, .040, .046), .260, 1.2, .0018), ((.120, .010, .010), .170, .9, .0022))):
                # Before the ear, one waved lock with thinner ones around it.
                phase = .5*s+.45*n+rng.uniform(-.3, .3)
                turns = k["curl_beat"]*rng.uniform(.88, 1.12)

                def fall(t):
                    x = start[0]+(.012 if n < 3 else .016)*min(1, 3*t)+.022*t+k["curl"]*sway*sqrt(t)*sin(turns*t+phase)
                    return Vector((s*x, start[1]-drop*t, start[2]+.012*min(1, 4*t)+.030*t*t+.6*k["curl"]*sway*sqrt(t)*sin(turns*t+phase+1.5)))
                strand("Tail", fall, lambda t: thick*(.5+.5*min(1, 5*t))*(1-.8*t**3)+.0002, dyes[1+n % 3], 48, hold=.45, flat=(1.3, .7))
    elif style == "alta":
        gather_to_ring()
        braid("Crown", ring, .0250, .0195, 13, 220)

        def upper(t):
            a = tau*t+pi
            q = Vector((.104*sin(a), .150+.012*cos(a), -.050+.082*cos(a)))
            return dome(way(q), .026)
        braid("Crown", upper, .0185, .0150, 11, 200)

        def between(t):
            return (ring(t)+upper(t))/2+way((ring(t)+upper(t))/2)*.012
        for k in range(2):
            strand("Rope", lambda t: between(t)+way(between(t))*.007*cos(26*tau*t+k*pi)+Vector((0, .007*sin(26*tau*t+k*pi), 0)),
                   lambda t: .0085, dyes[2+k], 160)
        for k in range(46):
            p = between((k+.5)/46)
            bead(p+way(p)*.0145, .0046, PEARL)
        bun(Vector((0, -.040, -.190)), .044)
        for s in (-1, 1):
            tendril(s, (.103, .070, .072), .21, .0072, .014)
    elif style == "rede":
        loose(MIDDLE, front=0, length=.55, wavy=1.25)
        curtain(MIDDLE)
        outer = combed()
        # Four fine plaits from the hairline. The upper two cross behind the
        # head and end on the lower two, which meet under the brooch.
        for s in (-1, 1):
            hugged([(s*.082, .102, .078), (s*.150, .104, -.070), (-s*.098, .010, -.150)], .0084, .0066, 12, outer, -.002+.004*(s > 0))
            hugged([(s*.108, .056, .054), (s*.158, .010, -.080), (-s*.004, -.056, -.190)], .0084, .0066, 12, outer, -.002)

        def knot(u, v):
            """A point of the net: u across, from -1 to 1, and v downwards."""
            a, h = u*(.60*sin(pi*min(1, .04+.96*v))**.75+.02), (.050-.092*v-CENTRE.y)/SKULL.y
            r = sqrt(1-h*h)
            return outer(Vector((sin(a)*r, h, -cos(a)*r)), .0035)

        def fold(u):
            """Bounces a thread back at the edges of the net."""
            u = (u+1) % 4
            return u-1 if u < 2 else 3-u
        for s in (-1, 1):
            for k in range(4):
                strand("Thread", lambda t: knot(fold(-1+.5*k*(1 if s > 0 else -1)+(0 if s > 0 else 2)+s*2.5*t), t),
                       lambda t: .0017, SILVER, 60)
        for m in range(1, 9):
            for k in range(-2, 3):
                u = .5*k+.25*(m % 2)
                if abs(u) <= 1:
                    bead(knot(u, m/10), .0034, PEARL)
        brooch = outer(way((0, -.058, -.190)), .016)
        grid("Brooch", [[tuple(brooch+Vector((.020*cos(a)*sin(j*tau/16), .027*cos(a)*cos(j*tau/16), -.009*sin(a)))) for j in range(16)]
                        for a in (pi*(k/8-.5)*.98 for k in range(9))], SILVER, cap=True)
        bead(brooch+Vector((0, 0, -.008)), .0075, "dfe6f2")
    elif style == "sela":
        nape = (0, -.060, -.150)
        swept(nape, 22, .0200, .009, spread=.022)
        crown(MIDDLE, nape, 18, .0200, .010)
        outer = combed()
        for s in (-1, 1):
            hugged([(s*.080, .102, .078), (s*.146, .110, -.050), (s*.012, -.058, -.165)], .0160, .0125, 9, outer, -.002, 140, False)
        down = [(0, -.055, -.168), (0, -.120, -.192), (0, -.280, -.225), (0, -.460, -.240), (0, -.640, -.240)]
        braid("Tail", lambda t: along(down, t), .0310, .0230, 6, 130, out=lambda p: Vector((0, .1, -1)), taper=.45)
        end = Vector(down[-1])
        for k in range(6):
            y = -.592-.008*k
            strand("Tie", lambda t: Vector((.0205*cos(t*tau), y+.006*t, end.z+.0195*sin(t*tau))), lambda t: .0046, WINE, 16)
        rows = []
        for k, (y, r) in enumerate(((-.636, .019), (-.640, .021), (-.655, .020), (-.680, .013), (-.700, .003))):
            rows.append([(r*sin(j*tau/12), y, end.z+r*cos(j*tau/12)) for j in range(12)])
        tip = grid("Tail", rows, GOLD, cap=True)
        tip.vertex_groups.new(name="Hang").add(list(range(60)), 1.0, "REPLACE")
        for x, y in ((-.052, .128), (-.022, .134), (.030, .133), (.060, .122)):
            strand("Curl", lambda t: (x*(1+.35*t), y-.034*t, .088+.030*t-.012*t*t), lambda t: .0030*(1-t)+.0002, dyes[2], 10)
    elif style == "norte":
        loose(MIDDLE, count=42, volume=.010, front=0, wavy=1.2)
        curtain(MIDDLE, count=6)
        outer = combed()
        braid("Crown", lambda t: ring(t)+way(ring(t))*(.004+.004*sin(5*tau*t)+.003*sin(3*tau*t+1)), .0245, .0195, 13, 220)
        for s in (-1, 1):
            twist([(s*.118, .040, .030), (s*.150, .010, -.070), (s*.016, .030, -.200)], .0080, .0110, 4, outer)
    elif style == "ninguem":
        nape = (0, -.040, -.165)
        swept(nape, 23, .0205, .014, spread=.030)
        crown(MIDDLE, nape, 18, .0205, .010)
        knot = Vector((.010, -.050, -.205))
        bead(knot, .034, dyes[1])
        # One slack plait, wound once and a half and pinned.
        braid("Bun", lambda t: knot+Vector(((.052-.026*t)*cos(tau*1.6*t+1), (.050-.025*t)*sin(tau*1.6*t+1), -.004-.030*t)),
              .0170, .0135, 9, 150, out=lambda p: p-knot+Vector((0, 0, -.035)))
        strand("Pin", lambda t: knot+Vector((-.088+.176*t, .040-.078*t, -.030-.006*sin(pi*t))), lambda t: .0052-.0016*t, WOOD, 10)
        for s, start, drop, thick in ((1, (.104, .066, .070), .20, .0066), (1, (.114, .036, .040), .13, .0046), (-1, (.102, .072, .072), .16, .0056),
                                      (-1, (.112, .044, .050), .22, .0050), (1, (.096, .084, .078), .10, .0036), (-1, (.120, .006, .010), .12, .0042)):
            tendril(s, start, drop, thick, .016)
        for x in (-.030, .012, .040):
            strand("Curl", lambda t: (x+.05*t*(1 if x > 0 else -1), .165+.018*sin(pi*t), .03-.10*t), lambda t: .0020*sin(pi*t)+.0002, dyes[3], 12)
    elif style == "recolhida":
        nape = (0, -.045, -.160)
        swept(nape, 26, .0185, .005, spread=.020)
        crown(MIDDLE, nape, 13, .0185, .006)
        for s in (-1, 1):
            plait([(s*.108, .070, .060), (s*.150, -.020, -.030), (s*.012, -.050, -.170)], .0115, .0092, 9, .014)
        bun(Vector((0, -.050, -.190)), .036, 6)
        band = [way((s*x, y, z)) for s, x, y, z in ((-1, .143, .035, -.004), (-1, .100, .140, .030), (1, .0, .178, .042), (1, .100, .140, .030), (1, .143, .035, -.004))]
        for k in range(3):
            strand("Tiara", lambda t: dome(way(along([dome(d) for d in band], t)), .0215)+Vector((0, .003*(k-1), .003*(1-k))), lambda t: .0042, SILVER, 46)

        def veil(u, v):
            side = 2*u-1
            top = dome(way(along([dome(d) for d in band], u)), .026)
            fold = .013*sin(side*17+.8)
            low = Vector((side*(.150+.050*v)+.012*sin(5*v+side*3), -.10-1.60*v, -.262-.13*v+.085*side*side+fold*(.4+.8*v)))
            f = min(1, v/.14)
            f = f*f*(3-2*f)
            # Over the crown and the bun first, then straight down.
            behind = Vector((sin(side*1.35), -.30, -cos(side*1.35))).normalized()
            over = dome(slerp(way(top), behind, f), .024+.060*sin(f*pi/2)*(1-side*side)**2+fold*f*.5)
            return over.lerp(low, max(0, (v-.10)/.90)**.8)
        rows = [[tuple(veil(i/44, (k/54)**1.3)) for i in range(45)] for k in range(55)]
        sheet = []
        for k in range(54):
            for i in range(44):
                a = k*45+i
                sheet.append((a, a+1, a+46, a+45))
        cloth = mesh("Tail", [p for row in rows for p in row], sheet, VEIL)
        group = cloth.vertex_groups.new(name="Hang")
        for k in range(55):
            w = max(0, min(1, ((k/54)**1.3-.03)/.12))
            group.add([k*45+i for i in range(45)], w, "REPLACE")
    elif style == "catorze":
        # Begun behind the ear, a little crooked, over the right shoulder.
        behind = (-.048, -.045, -.145)
        swept(behind, 24, .0205, .013, parting=.012, spread=.026)
        crown([(.010, .134, .088), (.004, .174, .030), (.012, .180, -.030), (0, .165, -.095)], behind, 12, .0205, .013)
        slack = [(-x-.004*sin(3*k), y, z) for k, (x, y, z) in enumerate(BRAID)]
        braid("Tail", lambda t: along(slack, t)+Vector((.006*sin(11*t), 0, .004*sin(8*t))), .0330, .0225, 5, 130,
              out=lambda p: p-Vector((0, p.y, -.02)), taper=.40)
        end = Vector(slack[-1])
        for k in range(9):
            a = k*tau/9
            strand("Tie", lambda t: end+Vector((.010*cos(a)*(1+t), .02-.10*t, .010*sin(a)*(1+t)-.01*t)),
                   lambda t: .0085*sin(pi*(.25+.75*t))+.0002, dyes[1+k % 3], 14)
        for k in range(4):
            y = -.614-.007*k
            strand("Tie", lambda t: Vector((end.x+.0215*cos(t*tau), y, end.z+.0215*sin(t*tau))), lambda t: .0044, GREY, 16)
        for s in (-1, 1):
            strand("Tie", lambda t: Vector((end.x+s*.040*t+.004, -.626-.060*t, end.z+.020+.008*sin(pi*t))), lambda t: .0055*(1-.4*t), GREY, 10)
        for s, start, drop, thick in ((-1, (.103, .070, .072), .19, .0068), (1, (.106, .066, .066), .17, .0068), (1, (.116, .030, .036), .12, .0045)):
            tendril(s, start, drop, thick, .014)
    elif style == "coroa":
        gather_to_ring()
        braid("Crown", ring, .0265, .0205, 13, 220)
        for k, t in enumerate((.30, .355, .42, .58, .645, .70)):
            p = dome(way(ring(t)), .050)
            flower(p, .0185 if k % 2 else .0145, "f6efe2" if k % 2 else "c9d6e8", "ecc98d")
        for t in (.33, .39, .61, .67):
            bead(dome(way(ring(t)), .049), .0055, PEARL)
        for s in (-1, 1):
            tendril(s, (.104, .066, .070), .17, .0072)
            tendril(s, (.116, .020, .030), .15, .0055, .012)
    elif style == "coque":
        knot = Vector((0, -.022, -.222))
        swept((0, -.015, -.172), 26, .021, .020, spread=.032, bow=.012)
        crown(MIDDLE, (0, -.015, -.172), 18, .0205, .016)
        # Two twists from the temples meet over the bun.
        for s in (-1, 1):
            a, m, b = way((s*.095, .090, .068)), way((s*.140, .040, -.050)), way((s*.030, .012, -.170))
            for k in range(2):
                def rope(t):
                    d = slerp(slerp(a, m, t), slerp(m, b, t), t)
                    p = dome(d, .021)
                    return p+Vector((0, .0095*sin(20*t+k*pi), 0))+d*.0095*cos(20*t+k*pi)
                strand("Rope", rope, lambda t: .0125*(.55+.45*sin(pi*min(1, t+.12))), dyes[2+k], 48, GLINT)
        bead(knot, .050, dyes[1])
        for k in range(11):
            tilt = k*pi/11
            def coil(t):
                a = tau*t
                x, y = .051*cos(a), .051*sin(a)
                return knot+Vector((x*cos(tilt), y*.96, x*sin(tilt)))
            strand("Bun", coil, lambda t: .0125, dyes[1+k % 3], 26, GLINT)
        braid("Bun", lambda t: knot+Vector((.066*cos(tau*t), .064*sin(tau*t), .020)), .0165, .0130, 9, 130,
              out=lambda p: p-knot+Vector((0, 0, -.02)))
        for k in range(14):
            a = tau*k/14
            bead(knot+Vector((.047*cos(a), .045*sin(a), -.040)), .0062, PEARL)
        for k in range(6):
            a = tau*k/6
            bead(knot+Vector((.022*cos(a), .021*sin(a), -.060)), .0055, PEARL)
        for s, y in ((1, .030), (-1, .044)):
            strand("Pin", lambda t: knot+Vector((s*(.02+.085*t), y+.045*t-.02, .012-.01*t)), lambda t: .0032, SILVER, 6)
            bead(knot+Vector((s*.108, y+.027, .001)), .0100, SILVER)
        for s in (-1, 1):
            tendril(s, (.103, .068, .072), .185, .0080)
            tendril(s, (.112, .040, .046), .12, .0050, .013)
    elif style == "rabo":
        root = Vector((0, .128, -.178))
        swept((0, .118, -.150), 27, .0205, .012, spread=.026)
        braid("Wrap", lambda t: root+Vector((.041*cos(tau*t), .020*sin(tau*t)+.010, .036*sin(tau*t)+.010)),
              .0125, .0105, 7, 90, out=lambda p: p-root)
        for k in range(38):
            a = tau*k*.381966
            r = sqrt((k+.5)/38)
            x0, z0 = r*cos(a), r*sin(a)
            long = .60+.07*sin(k*2.1)-.05*r
            phase = x0*1.6+rng.uniform(-.25, .25)

            def tail(t):
                # Up and over the wrap, then down behind her.
                arch = Vector((0, .030*sin(pi*min(1, t*3.2)), -.062*sin(min(1, t*2.4)*pi/2)))
                fall = max(0, t-.10)/.90
                full = .030+.046*sin(pi*min(1, fall*.92+.05))**.8
                p = root+arch+Vector((x0*full, z0*.020*(1-fall)-long*fall**1.18, z0*full*.72-.012*fall))
                wave = .018*sqrt(fall)
                p.x += wave*sin(13*fall+phase)
                p.z += .7*wave*cos(13*fall+phase)
                return p
            strand("Tail", tail, lambda t: .0175*(.55+.45*min(1, 6*t))*(1-.7*t**3)+.0003, dyes[k % 5], 34, flat=(1.5, .5))
        # Plaits run back from the temples into the tail.
        for s in (-1, 1):
            for j in range(2):
                a = way((s*(.108-.022*j), .070+.034*j, .062+.014*j))
                m = way((s*(.140-.022*j), .090+.045*j, -.050))
                b = way((s*.018, .128, -.165))
                braid("Plait", lambda t: dome(slerp(slerp(a, m, t), slerp(m, b, t), t), .019),
                      .0095, .0075, 8, 100)
        for k in range(5):
            a = pi*(k/4)
            bead(root+Vector((.053*cos(a), .026*sin(a)+.018, .046*sin(a)+.004)), .0065, SILVER)
        for s in (-1, 1):
            tendril(s, (.105, .064, .068), .16, .0065)
