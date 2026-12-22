extends "res://scripts/characters/physics/soft_body.gd"
## A cape (Train bones of a *_cloth.glb, tools/cloth.py): one particle per
## bone, lying on the fabric surface, under a pinned top edge (Anchor bones)
## whose corners turn with the arms. Besides the base physics it keeps out of
## the body: each particle carries the fabric it moves as probes (the
## innermost vertex of each quarter around it), and every probe must clear
## the hull where it lies, so the pleats, not just the particle, stay out.

const HULL_MARGIN := 0.02
const LIMB_MARGIN := 0.035

var garment  # cloth.gd: skeleton, corner turns

const BodyShape = preload("res://scripts/characters/physics/body_shape.gd")

var shape: BodyShape
var bones: Array[int] = []
var probes: Array[PackedVector3Array] = []
var _time := 0.0


## Reads the cape from the garment's skeleton; false if it has none.
func build(cloth, body_shape, seed: int) -> bool:
	garment = cloth
	shape = body_shape
	var skeleton: Skeleton3D = cloth.skeleton
	while skeleton.find_bone("Train_%d_0" % (rows + 1)) >= 0:
		rows += 1
	while skeleton.find_bone("Train_1_%d" % lanes) >= 0:
		lanes += 1
	if rows < 1 or lanes < 2:
		return false
	for lane in lanes:
		var anchor := skeleton.find_bone("Anchor_%d" % lane)
		if anchor < 0:
			return false
		anchor_rest.append(skeleton.get_bone_rest(anchor).origin)
	for row in range(1, rows + 1):
		for lane in lanes:
			var index := skeleton.find_bone("Train_%d_%d" % [row, lane])
			bones.append(index)
			rest.append(skeleton.get_bone_rest(index).origin)
	iterations = 8
	damping = 1.6
	_time = float(seed % 100) / 13.0
	link_grid([[1, 0, 1.0], [0, 1, 1.0], [1, 1, 0.6], [1, -1, 0.6], [2, 0, 0.35], [0, 2, 0.25]])
	_measure_probes()
	return true


## For each particle, the vertices it moves (its largest weight), and among
## them the innermost of each quarter around it, kept as offsets: skinning
## only translates, so a particle at p draws that vertex at p+offset.
func _measure_probes() -> void:
	var skeleton: Skeleton3D = garment.skeleton
	var best: Array = []
	var found: Array = []
	for i in bones.size():
		probes.append(PackedVector3Array())
		best.append([INF, INF, INF, INF])
		found.append([Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO])
	var lookup := {}
	for i in bones.size():
		lookup[bones[i]] = i
	for mesh: MeshInstance3D in skeleton.find_children("*", "MeshInstance3D", true, false):
		if mesh.name != "Cape" or mesh.skin == null:
			continue
		for s in mesh.mesh.get_surface_count():
			var arrays := mesh.mesh.surface_get_arrays(s)
			var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var joints: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
			var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
			var per: int = joints.size() / points.size()
			for v in points.size():
				var owner := -1
				var most := 0.0
				for k in per:
					var name := mesh.skin.get_bind_name(joints[v * per + k])
					var bone := skeleton.find_bone(name) if name != &"" else mesh.skin.get_bind_bone(joints[v * per + k])
					if weights[v * per + k] > most and lookup.has(bone):
						most = weights[v * per + k]
						owner = lookup[bone]
				if owner < 0 or most < 0.4:
					continue
				var offset := points[v] - rest[owner]
				var quarter := (0 if offset.x < 0.0 else 1) if absf(offset.x) > absf(offset.y) else (2 if offset.y < 0.0 else 3)
				var radial := Vector2(points[v].x, points[v].z).length()
				if radial < best[owner][quarter]:
					best[owner][quarter] = radial
					found[owner][quarter] = offset
	for i in bones.size():
		for quarter in 4:
			if best[i][quarter] < INF:
				probes[i].append(found[i][quarter])


## Where an anchor is now: the cape's corners turn with the arms.
func _anchor(lane: int) -> Vector3:
	var p := anchor_rest[lane]
	var turns: Array = garment.corner_turns()
	if turns.size() != 2:
		return p
	var c := clampf((absf(p.x) - 0.1) / 0.12, 0.0, 1.0)
	c = c * c * (3.0 - 2.0 * c)
	if c <= 0.0:
		return p
	var i := 1 if p.x > 0 else 0
	var pivot := Vector3(0.208 * (1 if i == 1 else -1), 0.447, 0)
	return p.lerp(pivot + (turns[i] as Basis) * (p - pivot), c)


## One tick: the corners follow the arms, then the grid falls and settles.
func update(actor: Node3D, delta: float) -> void:
	var skeleton: Skeleton3D = garment.skeleton
	if skeleton == null or not skeleton.is_inside_tree():
		return
	_time += delta
	var pinned: Array[Vector3] = []
	for lane in lanes:
		pinned.append(_anchor(lane))
	var gust := actor.global_basis * Vector3(0.18 * sin(_time * 1.7), 0, -0.12 - 0.1 * sin(_time * 0.9))
	var space := skeleton.global_transform
	if step(space, space, pinned, shape.air + gust, delta, actor.global_position):
		for i in bones.size():
			skeleton.set_bone_pose_position(bones[i], local[i])


func _drag(t: float) -> float:
	return 1.2 + 1.8 * t


func _constrain(i: int, p: Vector3) -> Vector3:
	p = shape.clear_hull(p, Vector3.ZERO, HULL_MARGIN)
	for offset in probes[i]:
		p = shape.clear_hull(p, offset, HULL_MARGIN)
	return shape.push_capsules(p, LIMB_MARGIN)
