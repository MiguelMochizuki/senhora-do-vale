extends RefCounted
## A soft body: a grid of particles hanging from a pinned row.
##
## Every character's cape and long hair is one of these (scripts/characters/physics/cape.gd,
## scripts/characters/physics/hair.gd); the actor keeps them in a list and steps them all the
## same way each frame, after its pose and its BodyShape are updated, so any
## character inherits the behaviour by having the garment or the hair.
##
## Row 0 holds the anchors, which follow whatever the body is doing; rows
## 1..rows are particles. Particles keep world-space inertia (Verlet), feel
## gravity and the air the body moves through, hold their lengths through
## distance links, and end every iteration with the subclass's constraints,
## so collisions have the last word. Solving happens in body space (the
## torso), where the body's collision shape lives.

const GRAVITY := Vector3(0, -9.8, 0)

var rows := 0
var lanes := 0
var iterations := 6
var detail := 0
## Velocity kept per second, as exp(-damping*dt).
var damping := 1.6
## Pinned row and particles at rest, in the subclass's rest space.
var anchor_rest: Array[Vector3] = []
var rest: Array[Vector3] = []
## Precompute flat indices once; negative starts encode pinned lanes.
var starts := PackedInt32Array()
var ends := PackedInt32Array()
var lengths := PackedFloat64Array()
var stiffness := PackedFloat64Array()
## Particles as last solved, in body space.
var local := PackedVector3Array()
var anchors: Array[Vector3] = []

var _now := PackedVector3Array()
var _before := PackedVector3Array()
var _live := false
var _last := Vector3.ZERO


func particle(row: int, lane: int) -> int:
	return (row - 1) * lanes + lane


func rest_of(row: int, lane: int) -> Vector3:
	return anchor_rest[lane] if row == 0 else rest[particle(row, lane)]


## Links every point to the neighbours named by [row step, lane step,
## stiffness], with the rest distance as length.
func link_grid(pairs: Array) -> void:
	starts.clear()
	ends.clear()
	lengths.clear()
	stiffness.clear()
	for row in range(0, rows + 1):
		for lane in lanes:
			for pair: Array in pairs:
				var r2: int = row + pair[0]
				var l2: int = lane + pair[1]
				if r2 > rows or l2 < 0 or l2 >= lanes or (row == 0 and r2 == 0):
					continue
				starts.append(-1 - lane if row == 0 else particle(row, lane))
				ends.append(particle(r2, l2))
				lengths.append(rest_of(row, lane).distance_to(rest_of(r2, l2)))
				stiffness.append(pair[2])


## Pinned row and particles together, body space, row-major.
func grid() -> PackedVector3Array:
	var all := PackedVector3Array(anchors)
	all.append_array(local)
	return all


## One frame. rest_world places the rest space in the world (used to start
## at rest), body_world the body space; pinned are the anchors in body space.
## Returns false while starting, when there is nothing new to draw.
func step(rest_world: Transform3D, body_world: Transform3D, pinned: Array[Vector3], air: Vector3, delta: float, origin: Vector3) -> bool:
	anchors = pinned
	var to_body := body_world.affine_inverse()
	if delta <= 0.0:
		return false
	if not _live or origin.distance_to(_last) > 1.5:
		_now.clear()
		local.clear()
		for point in rest:
			_now.append(rest_world * point)
			local.append(to_body * (rest_world * point))
		_before = _now.duplicate()
		_live = true
		_last = origin
		return false
	_last = origin
	var steps := 2 if delta > 1.0 / 45.0 else 1
	var dt := delta / steps
	for step in steps:
		var keep := exp(-damping * dt)
		for i in _now.size():
			var t := float(i / lanes + 1) / rows
			var velocity := (_now[i] - _before[i]) / dt
			var drag := (air - velocity) * _drag(t)
			_before[i] = _now[i]
			_now[i] += (velocity * keep + (GRAVITY + drag) * dt) * dt
		local.clear()
		for p in _now:
			local.append(to_body * p)
		_prepare()
		var passes := iterations if detail == 0 else (3 if detail == 1 else 2)
		for iteration in passes:
			_satisfy()
			for i in local.size():
				local[i] = _constrain(i, local[i])
		for i in local.size():
			_now[i] = body_world * local[i]
	return true


## One pass over the links, bringing each back to its rest length.
func _satisfy() -> void:
	# Locals are read faster than members, and this is the busiest loop.
	var points := local
	var froms := starts
	var tos := ends
	var spans := lengths
	var strengths := stiffness
	for i in froms.size():
		var first := froms[i]
		var last := tos[i]
		var a := anchors[-first - 1] if first < 0 else points[first]
		var b := points[last]
		var span := b - a
		var length := span.length()
		if length < 1e-6:
			continue
		var fix := span * ((length - spans[i]) / length) * strengths[i]
		if first < 0:
			points[last] = b - fix
		else:
			points[first] = a + fix * 0.5
			points[last] = b - fix * 0.5
	local = points


## Air drag per unit of velocity at height t (0 at the anchors, 1 at the tip).
func _drag(_t: float) -> float:
	return 1.0


## Once per substep, before the iterations (e.g. find contacts).
func _prepare() -> void:
	pass


## Shape and collision constraints for particle i, in body space.
func _constrain(_i: int, p: Vector3) -> Vector3:
	return p
