extends RefCounted
## What a character's soft bodies collide with, in body (torso) space.
##
## Dressed characters (an outfit from tools/cloth.py) are measured: a radial
## hull per 2 cm of height and per sector from the bodice and skirt, and an
## outer hull with the mantle over them. Undressed ones get a trunk capsule.
## Everyone has arm and leg capsules from the current pose, a head sphere and
## a neck. It also tracks the air the body moves through.

const STEP := 0.02
const SECTORS := 32

var hull: Array[PackedFloat32Array] = []
var hull_bottom := 0.0
var outer: Array[PackedFloat32Array] = []
var outer_bottom := 0.0
## The largest radius of each ring, to dismiss at once what is farther out.
var hull_widest := PackedFloat32Array()
var outer_widest := PackedFloat32Array()
var head := Vector3.ZERO
var head_radius := 0.12
var neck_top := Vector3.ZERO
var neck_base := Vector3(0, 0.45, -0.01)
## Air velocity relative to the ground, world space.
var air := Vector3.ZERO

## Capsules in body space: limbs, plus the trunk when undressed. Kept as
## separate packed columns because every particle reads them.
var _starts := PackedVector3Array()
var _spans := PackedVector3Array()
var _lengths := PackedFloat32Array()
var _radii := PackedFloat32Array()
var _last := Vector3.ZERO
var _started := false


func dressed() -> bool:
	return not hull.is_empty()


## Every garment that wraps the body (not the cape) feeds the hull; the
## mantle joins it in the outer hull.
func measure(outfit: Node) -> void:
	var body := PackedVector3Array()
	var mantle := PackedVector3Array()
	for mesh: MeshInstance3D in outfit.find_children("*", "MeshInstance3D", true, false):
		if mesh.name in ["Robe", "Doublet", "Cuirass", "Mantle"]:
			for s in mesh.mesh.get_surface_count():
				var points: PackedVector3Array = mesh.mesh.surface_get_arrays(s)[Mesh.ARRAY_VERTEX]
				if mesh.name != "Mantle":
					body.append_array(points)
				mantle.append_array(points)
	if body.is_empty():
		return
	var measured := _radial(body)
	hull = measured[0]
	hull_bottom = measured[1]
	hull_widest = _widest(hull)
	measured = _radial(mantle)
	outer = measured[0]
	outer_bottom = measured[1]
	outer_widest = _widest(outer)


static func _widest(rings: Array[PackedFloat32Array]) -> PackedFloat32Array:
	var most := PackedFloat32Array()
	for ring in rings:
		var sorted := ring.duplicate()
		sorted.sort()
		most.append(sorted[-1])
	return most


## The hull of [param points]: the widest radius per ring and sector.
func _radial(points: PackedVector3Array) -> Array:
	var rings: Array[PackedFloat32Array] = []
	var low := INF
	var high := -INF
	for p in points:
		low = minf(low, p.y)
		high = maxf(high, p.y)
	var steps := int(ceil((high - low) / STEP)) + 1
	for k in steps:
		var ring := PackedFloat32Array()
		ring.resize(SECTORS)
		ring.fill(0.0)
		rings.append(ring)
	for p in points:
		var k := int((p.y - low) / STEP)
		rings[k][sector(p)] = maxf(rings[k][sector(p)], Vector2(p.x, p.z).length())
	# Sparse rings borrow from their neighbours, so the hull has no gaps.
	for k in steps:
		var ring := rings[k]
		var filled := ring.duplicate()
		for s in SECTORS:
			if ring[s] <= 0.0:
				filled[s] = maxf(ring[(s + 1) % SECTORS], ring[(s + SECTORS - 1) % SECTORS])
		rings[k] = filled
	return [rings, low]


static func sector(p: Vector3) -> int:
	return int(fposmod(atan2(p.x, p.z) / TAU, 1.0) * SECTORS) % SECTORS


func hull_radius(p: Vector3) -> float:
	return _ring(hull, hull_bottom, p)


func _ring(rings: Array[PackedFloat32Array], bottom: float, p: Vector3) -> float:
	if rings.is_empty():
		return 0.0
	var k := int((p.y - bottom) / STEP)
	if k < 0 or k >= rings.size():
		return 0.0
	var f := fposmod(atan2(p.x, p.z) / TAU, 1.0) * SECTORS
	var a := int(f) % SECTORS
	var b := (a + 1) % SECTORS
	return lerpf(rings[k][a], rings[k][b], f - floor(f))


## Refreshes the pose-dependent parts: limbs, head, neck, air. Called once
## per frame after the limbs are posed.
func update(actor: Node3D, delta: float, pace: float) -> void:
	var torso := actor.get("torso") as Node3D
	var to_torso := torso.transform.affine_inverse()
	_starts.clear()
	_spans.clear()
	_lengths.clear()
	_radii.clear()
	if not dressed():
		_limb(Vector3(0, -0.05, 0), Vector3(0, 0.4, 0), 0.16)
	var arms: Array = actor.get("arms")
	var elbows: Array = actor.get("elbows")
	var wrists: Array = actor.get("wrists")
	var legs: Array = actor.get("legs")
	var knees: Array = actor.get("knees")
	var feet: Array = actor.get("feet")
	for i in 2:
		var arm := arms[i] as Node3D
		var elbow := arm.transform * (elbows[i] as Node3D).transform
		var wrist := elbow * (wrists[i] as Node3D).position
		_limb(arm.position, elbow.origin, 0.062)
		_limb(elbow.origin, wrist, 0.05)
		# Legs hang from the actor, not the torso.
		var hip := (legs[i] as Node3D).transform
		var knee := hip * (knees[i] as Node3D).transform
		var ankle := knee * (feet[i] as Node3D).position
		_limb(to_torso * hip.origin, to_torso * knee.origin, 0.075)
		_limb(to_torso * knee.origin, to_torso * ankle, 0.058)
	var skull := (actor.get("head") as Node3D).transform
	head = skull * Vector3(0, 0.03, -0.02)
	head_radius = 0.135 * skull.basis.get_scale().x
	neck_top = skull * Vector3(0, -0.12, -0.01)
	# Air: when the body walks in place (menus, tests) the air passes instead.
	if not actor.is_inside_tree():
		return
	var origin := actor.global_position
	if not _started:
		_last = origin
		_started = true
	if delta > 0.0:
		var forward := (actor.global_basis * Vector3.BACK).normalized()
		var stride_speed := pace * 2.6
		var travel := (origin - _last) / delta
		var wind := Vector3.ZERO
		if travel.length() < 0.25 * stride_speed:
			wind = -forward * stride_speed
		air = air.lerp(wind, 1.0 - exp(-delta * 6.0))
	_last = origin


func _limb(a: Vector3, b: Vector3, radius: float) -> void:
	_starts.append(a)
	_spans.append(b - a)
	_lengths.append((b - a).length_squared())
	_radii.append(radius)


## Moves [param p] so that it, and every point of [param offsets] added to
## it, lies outside the body by [param margin], along the horizontal
## direction of that point; then out of the limbs by [param limb_margin].
## Every particle passes here several times a frame, so the lookup of _ring()
## is written out and points beyond the widest radius are dismissed first.
func push_out(p: Vector3, offsets: PackedVector3Array, margin: float, limb_margin: float, with_mantle: bool = false) -> Vector3:
	# The mantle is measured with the body, so the outer hull contains the inner.
	var rings := outer if with_mantle else hull
	var widest := outer_widest if with_mantle else hull_widest
	var bottom := outer_bottom if with_mantle else hull_bottom
	for n in range(-1, offsets.size()):
		var q := p if n < 0 else p + offsets[n]
		var k := int((q.y - bottom) / STEP)
		if k < 0 or k >= widest.size():
			continue
		var far := q.x * q.x + q.z * q.z
		var limit := widest[k] + margin
		if far >= limit * limit:
			continue
		var f := fposmod(atan2(q.x, q.z) / TAU, 1.0) * SECTORS
		var ring := rings[k]
		var radius := lerpf(ring[int(f) % SECTORS], ring[(int(f) + 1) % SECTORS], f - floorf(f))
		var gap := sqrt(far)
		var lack := radius + margin - gap
		if radius <= 0.0 or lack <= 0.0:
			continue
		p += Vector3(q.x / gap, 0, q.z / gap) * lack if gap > 1e-5 else Vector3(0, 0, -lack)
	for c in _starts.size():
		var span := _spans[c]
		var from := p - _starts[c]
		var away := from - span * clampf(from.dot(span) / _lengths[c], 0.0, 1.0)
		var reach := _radii[c] + limb_margin
		var near := away.length_squared()
		if near < reach * reach:
			var gap := sqrt(near)
			p += away * (reach / gap - 1.0) if gap > 1e-5 else Vector3(0, 0, -reach)
	return p


## Moves [param p] out of the head, keeping [param margin].
func push_head(p: Vector3, margin: float) -> Vector3:
	var away := p - head
	if away.length() < head_radius + margin:
		p = head + (away.normalized() if away.length() > 1e-5 else Vector3.BACK * -1.0) * (head_radius + margin)
	return capsule(p, neck_base, neck_top, 0.06 + margin)


## Moves [param p] out of the capsule from a to b.
static func capsule(p: Vector3, a: Vector3, b: Vector3, reach: float) -> Vector3:
	var ab := b - a
	var closest := a + ab * clampf((p - a).dot(ab) / ab.length_squared(), 0, 1)
	var away := p - closest
	var gap := away.length()
	if gap < reach:
		p = closest + (away / gap if gap > 1e-5 else Vector3.BACK * -1.0) * reach
	return p
