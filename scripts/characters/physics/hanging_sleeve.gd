extends RefCounted
## A long open sleeve hung at the elbow (SleeveHang* of a *_cloth.glb).
##
## The piece is rigid, but its own weight aims it: whatever the forearm does,
## it falls towards the ground, trails behind her when she walks, stays
## outside the skirt and shortens before it would sink into the floor.

## Drop of the longest edge below the elbow, as tools/wardrobe.py cuts it.
const LENGTH := 0.93
## Half the thickness of the sleeve, kept clear of the skirt.
const CLEAR := 0.075
const TRAIL := 0.055
const STIFFNESS := 26.0
const DAMPING := 6.5

var piece: Node3D
var elbow: Node3D
var _lean := Vector3.ZERO
var _speed := Vector3.ZERO
var _last := Vector3.INF


func _init(sleeve: Node3D, joint: Node3D) -> void:
	piece = sleeve
	elbow = joint


## Aims the sleeve for this frame. floor_y is the ground under her, in the
## world; shape is her BodyShape, already posed.
func update(actor: Node3D, shape: RefCounted, floor_y: float, delta: float) -> void:
	if not elbow.is_inside_tree():
		return
	var body: Transform3D = (actor.get("torso") as Node3D).global_transform
	var into := body.affine_inverse()
	var here := elbow.global_position
	var moved := Vector3.ZERO
	if _last != Vector3.INF and delta > 0.0 and here.distance_to(_last) < 1.0:
		moved = into.basis * ((here - _last) / delta)
	_last = here
	# A damped spring towards where the air would leave it.
	var goal := (Vector3(-moved.x, 0, -moved.z) * TRAIL).limit_length(0.5)
	var dt := minf(delta, 1.0 / 30.0)
	_speed += ((goal - _lean) * STIFFNESS - _speed * DAMPING) * dt
	_lean += _speed * dt
	var from := into * here
	var out := Vector3(from.x, 0, from.z).normalized()
	var fall := (Vector3.DOWN + _lean).normalized()
	for attempt in 8:
		var short := 0.0
		for reach: float in [0.3, 0.55, 0.8]:
			var p := from + fall * LENGTH * reach
			short = maxf(short, shape.hull_radius(p) + CLEAR - Vector2(p.x, p.z).length())
		if short <= 0.004:
			break
		fall = (fall + out * (short * 1.6)).normalized()
	var stretch := clampf((here.y - floor_y - 0.03) / (LENGTH * body.basis.get_scale().y * maxf(0.2, -fall.y)), 0.25, 1.0)
	piece.global_transform = Transform3D(body.basis * Basis(Quaternion(Vector3.DOWN, fall)) * Basis.from_scale(Vector3(1, stretch, 1)), here)
