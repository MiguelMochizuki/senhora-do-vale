extends "res://scripts/characters/physics/soft_body.gd"
## Long hair: each lane is a chain hanging from an anchor on the head, tied
## to its neighbours so the hair keeps its width. The chains drive either the
## Hair bones of a sculpted portrait (assets/characters/portrait_*.glb,
## tools/portrait.py) or, for heads built from primitives, the hanging lock
## nodes themselves (actor.gd).
##
## Besides the base physics, a soft pull toward the styled shape (stronger at
## the scalp) keeps the waves, and the hair stays clear of the head and neck,
## of the body (with the mantle over it), of the limbs, and of the cape, which
## it always lies outside of. Each particle carries the depth of the hair
## below it, so the inner surface of the lock, not its middle, stays clear.

const CLEARANCE := 0.012
## A lock is at most this thick: deeper than that, a point behind the cape is
## another part of the body (the front of the shoulders), not a crossing.
const THROUGH := 0.08
## Hair styled to hang behind this depth collides with the cape by depth.
const BACK := 0.0
## Cloth of the pleats between two cape particles.
const PLEAT := 0.026
const SHAPE_ROOT := 0.3
const SHAPE_TIP := 0.04

## The portrait's skeleton, when the hair is sculpted.
var skeleton: Skeleton3D
## The space the rest positions are in: the skeleton, or the head that holds
## the lock nodes.
var frame: Node3D

const BodyShape = preload("res://scripts/characters/physics/body_shape.gd")

var shape: BodyShape
var cape  # scripts/characters/physics/cape.gd, or null
var depth := PackedFloat32Array()
## Tests switch the cape off to show that the measure catches crossings.
var cape_collision := true
var _bones: Array[int] = []
var _nodes: Array[Node3D] = []
var _styled := PackedVector3Array()
## Samples of the cape this substep: where, its outer normal, how far each
## one speaks for; and the nearest of them to each particle, or -1.
var _places := PackedVector3Array()
var _normals := PackedVector3Array()
var _spans := PackedFloat32Array()
var _nearest := PackedInt32Array()
var _cape_side := 1.0
## The cape grid this substep, for hair that hangs over it.
var _curtain := PackedVector3Array()
## Lanes of the curtain, from side to side, and its outermost depth.
var _curtain_lanes := 0
var _lane_low := PackedFloat32Array()
var _lane_high := PackedFloat32Array()
var _outermost := INF
## Whether a mantle covers the top of the cape: -1 until asked.
var _has_mantle := -1

const NOTHING: PackedVector3Array = []


func _init() -> void:
	iterations = 6
	damping = 2.2


## Hair bones of a portrait; false if it has none.
func from_portrait(portrait: Node) -> bool:
	var rigs := portrait.find_children("*", "Skeleton3D", true, false)
	if rigs.size() != 1:
		return false
	var rig := rigs[0] as Skeleton3D
	var count := 0
	while rig.find_bone("Anchor_%d" % count) >= 0:
		count += 1
	var depthwise := 0
	while rig.find_bone("Hair_%d_0" % (depthwise + 1)) >= 0:
		depthwise += 1
	if count < 2 or depthwise < 1:
		return false
	skeleton = rig
	frame = rig
	lanes = count
	rows = depthwise
	for lane in lanes:
		anchor_rest.append(rig.get_bone_rest(rig.find_bone("Anchor_%d" % lane)).origin)
	for row in range(1, rows + 1):
		for lane in lanes:
			var index := rig.find_bone("Hair_%d_%d" % [row, lane])
			_bones.append(index)
			rest.append(rig.get_bone_rest(index).origin)
	_measure_depth()
	_link()
	return true


## Lock nodes on a head, one chain per lane (top to bottom, lanes side by
## side round the head): the top node stays on the head, the others swing.
func from_chains(head: Node3D, chains: Array, half_width: float) -> bool:
	if chains.size() < 2 or (chains[0] as Array).size() < 2:
		return false
	frame = head
	lanes = chains.size()
	rows = (chains[0] as Array).size() - 1
	for chain: Array in chains:
		anchor_rest.append((chain[0] as Node3D).position)
	for row in range(1, rows + 1):
		for chain: Array in chains:
			var node := chain[row] as Node3D
			_nodes.append(node)
			rest.append(node.position)
	depth.resize(rest.size())
	depth.fill(half_width)
	_link()
	return true


func active() -> bool:
	return frame != null


func _link() -> void:
	link_grid([[1, 0, 1.0], [0, 1, 0.35], [1, 1, 0.15], [1, -1, 0.15], [2, 0, 0.3]])


## How far the hair a particle carries reaches in toward the head axis.
func _measure_depth() -> void:
	depth.resize(rest.size())
	depth.fill(0.0)
	var lookup := {}
	for i in _bones.size():
		lookup[_bones[i]] = i
	for mesh: MeshInstance3D in skeleton.find_children("*", "MeshInstance3D", true, false):
		var skin := mesh.skin
		for s in mesh.mesh.get_surface_count():
			var arrays := mesh.mesh.surface_get_arrays(s)
			var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var joints = arrays[Mesh.ARRAY_BONES]
			var weights = arrays[Mesh.ARRAY_WEIGHTS]
			if joints == null or weights == null or skin == null:
				continue
			var per: int = joints.size() / points.size()
			for v in points.size():
				var best := -1
				var most := 0.25
				for k in per:
					var joint: int = joints[v * per + k]
					var name := skin.get_bind_name(joint)
					var bone := skeleton.find_bone(name) if name != &"" else skin.get_bind_bone(joint)
					if weights[v * per + k] > most and lookup.has(bone):
						most = weights[v * per + k]
						best = lookup[bone]
				if best < 0:
					continue
				var centre := rest[best]
				var inward := Vector2(centre.x, centre.z + 0.02).length() - Vector2(points[v].x, points[v].z + 0.02).length()
				depth[best] = maxf(depth[best], clampf(inward, 0.0, 0.05))


## One tick of the chains, then the bones or locks that follow them.
func update(actor: Node3D, delta: float) -> void:
	if frame == null or not frame.is_inside_tree():
		return
	var rest_world := frame.global_transform
	var body_world := (actor.get("torso") as Node3D).global_transform
	var into := body_world.affine_inverse() * rest_world
	var pinned: Array[Vector3] = []
	for point in anchor_rest:
		pinned.append(into * point)
	_styled.clear()
	for point in rest:
		_styled.append(into * point)
	if not step(rest_world, body_world, pinned, shape.air, delta, actor.global_position):
		return
	var back := into.affine_inverse()
	for i in local.size():
		if _nodes.is_empty():
			skeleton.set_bone_pose_position(_bones[i], back * local[i])
		else:
			_nodes[i].position = back * local[i]


func _mantled() -> bool:
	if _has_mantle < 0:
		_has_mantle = int(cape.garment.outfit.find_child("Mantle", true, false) != null)
	return _has_mantle == 1


func _drag(t: float) -> float:
	return 0.4 + 0.6 * t


func _prepare() -> void:
	_curtain.clear()
	if cape and cape_collision and hangs():
		_read_curtain(cape.grid(), cape.lanes)
	if _curtain.is_empty():
		find_cape(local)
	else:
		_nearest.clear()


## A braid, a tail or a veil: a narrow fall down the back, over the cape.
## Loose hair, wider, also rests on the shoulders and keeps the contacts.
func hangs() -> bool:
	return lanes <= 7


## How far back the cape reaches at the height and side of a point: its
## outermost crossing. Hair at the back must lie beyond it. A plain depth
## holds however far the cape swings or folds, where the nearest point of a
## fold may face the wrong way.
func cape_depth(grid: PackedVector3Array, width: int, p: Vector3) -> float:
	_read_curtain(grid, width)
	return _curtain_depth(p)


## Keeps the grid and how far each lane reaches to the sides.
func _read_curtain(grid: PackedVector3Array, width: int) -> void:
	_curtain = grid
	_curtain_lanes = width
	_lane_low.resize(width)
	_lane_high.resize(width)
	_lane_low.fill(INF)
	_lane_high.fill(-INF)
	_outermost = INF
	for i in range(width, grid.size()):
		var lane := i % width
		_lane_low[lane] = minf(_lane_low[lane], grid[i].x)
		_lane_high[lane] = maxf(_lane_high[lane], grid[i].x)
		_outermost = minf(_outermost, grid[i].z)


## cape_depth() on the curtain last read. Lanes that do not reach the side of
## [param p] are skipped.
func _curtain_depth(p: Vector3) -> float:
	var grid := _curtain
	var width := _curtain_lanes
	var last := grid.size() / width - 1
	var found := INF
	# Lanes are read from left to right; done tells which one was read last.
	var done := -1
	var deepest := INF
	var side := 0.0
	for pair in width - 1:
		if p.x < minf(_lane_low[pair], _lane_low[pair + 1]) - 0.02 or p.x > maxf(_lane_high[pair], _lane_high[pair + 1]) + 0.02:
			continue
		var before := deepest
		var before_side := side
		for lane in range(maxi(pair, done + 1), pair + 2):
			before = deepest
			before_side = side
			deepest = INF
			side = 0.0
			# As in find_cape, the band under the mantle is left out.
			for row in range(1, last):
				var a := grid[row * width + lane]
				var b := grid[(row + 1) * width + lane]
				if row == last - 1 and p.y < b.y and p.y > b.y - 0.3:
					# Below the hem, what hangs over the cape stays beyond it.
					b.y = p.y
					a = b
				if (a.y - p.y) * (b.y - p.y) > 0.0:
					continue
				var t := clampf((a.y - p.y) / (a.y - b.y), 0.0, 1.0) if absf(a.y - b.y) > 1e-5 else 0.0
				var z := lerpf(a.z, b.z, t)
				if z < deepest:
					deepest = z
					side = lerpf(a.x, b.x, t)
			done = lane
		if before == INF or deepest == INF:
			continue
		if p.x >= minf(before_side, side) - 0.02 and p.x <= maxf(before_side, side) + 0.02:
			var t := clampf((p.x - before_side) / (side - before_side), 0.0, 1.0) if absf(side - before_side) > 1e-5 else 0.0
			# The pleats stand out from the grid: take the outer lane in part.
			found = minf(found, lerpf(lerpf(before, deepest, t), minf(before, deepest), 0.5))
	return found


## Where particle [param i] may be: near the hairstyle, outside head, body and
## limbs, and on the outer side of the cape.
func _constrain(i: int, p: Vector3) -> Vector3:
	var t := float(i / lanes + 1) / rows
	p = p.lerp(_styled[i], lerpf(SHAPE_ROOT, SHAPE_TIP, t))
	var reach := depth[i] + CLEARANCE
	p = shape.push_head(p, reach)
	p = shape.push_out(p, NOTHING, reach, reach, true)
	if not _curtain.is_empty():
		if _styled[i].z < BACK and p.z > _outermost - reach - PLEAT:
			var edge := _curtain_depth(p)
			if edge != INF:
				p.z = minf(p.z, edge - reach - PLEAT)
		return p
	# The cape: the hair stays on its outer side.
	if cape_collision and i < _nearest.size() and _nearest[i] >= 0:
		var k := _nearest[i]
		var normal := _normals[k] * _cape_side
		var offset := p - _places[k]
		var height := offset.dot(normal)
		if height < reach and height > -THROUGH and (offset - normal * height).length() < _spans[k]:
			p += normal * (reach - height)
	return p


## The cape beside point [param i] of the last find_cape(): [place, outer
## normal before _cape_side, reach], or nothing. For the tests.
func contact(i: int) -> Array:
	if i >= _nearest.size() or _nearest[i] < 0:
		return []
	return [_places[_nearest[i]], _normals[_nearest[i]], _spans[_nearest[i]]]


## For every point, the nearest point of the cape (its grid and the
## midpoints between), with the cape's outer normal there. Also used by the
## tests on the drawn hair.
func find_cape(points: PackedVector3Array) -> void:
	_nearest.resize(points.size())
	_nearest.fill(-1)
	if cape == null:
		return
	var grid: PackedVector3Array = cape.grid()
	var width: int = cape.lanes
	if width < 2 or grid.size() < width * 3:
		return
	var height := grid.size() / width
	_places.clear()
	_normals.clear()
	_spans.clear()
	# A ball round each row of samples, to dismiss whole rows at once.
	var centres := PackedVector3Array()
	var radii := PackedFloat32Array()
	var across_count := width * 2 - 1
	# The pinned band (row 0 to row 1) lies under the mantle, which keeps the
	# hair off it there; its normal folds over the shoulder and misleads.
	# A cape sewn straight to the dress has no mantle over that band.
	for r2 in range(2 if _mantled() else 1, height * 2 - 1):
		var r := r2 / 2
		var fr := (r2 % 2) * 0.5
		var here := r * width
		var below := mini(r + 1, height - 1) * width
		var above := maxi(r - 1, 0) * width
		var normal := Vector3.ZERO
		var reach := 0.0
		for l2 in across_count:
			var l := l2 / 2
			var next := mini(l + 1, width - 1)
			var a := grid[here + l]
			var b := grid[here + next]
			var c := grid[below + l]
			if l2 % 2 == 0:
				normal = (b - grid[here + maxi(l - 1, 0)]).cross(c - grid[above + l]).normalized()
				reach = maxf(a.distance_to(b), a.distance_to(c)) * 0.75
				_places.append(a.lerp(c, fr))
			else:
				_places.append(a.lerp(b, 0.5).lerp(c.lerp(grid[below + next], 0.5), fr))
			_normals.append(normal)
			_spans.append(reach)
		var first := _places.size() - across_count
		var centre := _places[first + width - 1]
		var most := 0.0
		for k in range(first, first + across_count):
			most = maxf(most, centre.distance_to(_places[k]))
		centres.append(centre)
		radii.append(most)
	# The cape's outer side: at row 1, middle lane, away from the body axis.
	var probe := _places[width - 1]
	_cape_side = 1.0 if _normals[width - 1].dot(Vector3(probe.x, 0, probe.z)) >= 0.0 else -1.0
	var places := _places
	for i in points.size():
		var p := points[i]
		var best := -1
		var nearest := INF
		var distance := INF
		for row in centres.size():
			if p.distance_to(centres[row]) - radii[row] >= distance:
				continue
			for k in range(row * across_count, (row + 1) * across_count):
				var gap := p.distance_squared_to(places[k])
				if gap < nearest:
					nearest = gap
					best = k
			distance = sqrt(nearest)
		_nearest[i] = best
