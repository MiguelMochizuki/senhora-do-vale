extends Node3D
## Weighted garments of an actor (assets/characters/*_cloth.glb, tools/cloth.py):
## the outfit itself, the skirt hem's damped springs, and the mantle caps and
## cape corners that turn with the arms. The cape's physics is a soft body
## (scripts/characters/physics/cape.gd) and what it collides with is the actor's BodyShape
## (scripts/characters/physics/body_shape.gd), measured from this outfit.

var skeleton: Skeleton3D
var outfit: Node

const FOLLOW := 0.85

var _time := 0.0
var _hem: Array[int] = []
var _hem_rest: Array[Vector3] = []
var _offset: Array[Vector3] = []
var _velocity: Array[Vector3] = []
var _drape := 1.0

var _shoulders: Array[int] = []
var _shoulder_rest: Array[Basis] = []
var _corners: Array[int] = []
var _corner_rest: Array[Basis] = []
var _corner_turn: Array[Basis] = [Basis.IDENTITY, Basis.IDENTITY]


## Loads <id>_cloth.glb and finds its bones. False when there is none.
func setup(id: String) -> bool:
	var path := "res://assets/characters/%s_cloth.glb" % id
	if not FileAccess.file_exists(path):
		return false
	var document := GLTFDocument.new()
	var state := GLTFState.new()
	if document.append_from_file(path, state) != OK:
		return false
	var outfit := document.generate_scene(state)
	if not outfit:
		return false
	var rigs := outfit.find_children("*", "Skeleton3D", true, false)
	if rigs.size() != 1:
		outfit.free()
		return false
	skeleton = rigs[0] as Skeleton3D
	for row in range(1, 4):
		for lane in 8:
			var index := skeleton.find_bone("Hem_%d_%d" % [row, lane])
			if index < 0:
				skeleton = null
				outfit.free()
				return false
			_hem.append(index)
			_hem_rest.append(skeleton.get_bone_rest(index).origin)
			_offset.append(Vector3.ZERO)
			_velocity.append(Vector3.ZERO)
	for side in ["A", "B"]:
		var index := skeleton.find_bone("Shoulder" + side)
		if index >= 0:
			_shoulders.append(index)
			_shoulder_rest.append(skeleton.get_bone_rest(index).basis)
		index = skeleton.find_bone("Cape" + side)
		if index >= 0:
			_corners.append(index)
			_corner_rest.append(skeleton.get_bone_rest(index).basis)
	_drape = clampf(-_hem_rest.back().y / 0.797, 0.15, 1.0)
	_time = float(id.hash() % 100) / 13.0
	self.outfit = outfit
	add_child(outfit)
	return true


func _space() -> Transform3D:
	var space := Transform3D.IDENTITY
	var node: Node3D = skeleton
	while node and node != self:
		space = node.transform * space
		node = node.get_parent() as Node3D
	return space


## How each cape corner is turned by its arm now (none without corners).
func corner_turns() -> Array:
	return _corner_turn if _corners.size() == 2 else []


func animate(delta: float, stride: float, gait: float, sprint: float, bank: float, flight: float, impact: float) -> void:
	_time += delta
	_hem_springs(delta, stride, gait, sprint, bank, flight, impact)


## Closed-form critically damped spring for the skirt hem: variable frame times
## do not destabilize it; the lower rows follow more slowly.
func _follow(i: int, target: Vector3, frequency: float, dt: float) -> void:
	var error := _offset[i] - target
	var tangent := _velocity[i] + error * frequency
	var decay := exp(-frequency * dt)
	_offset[i] = target + (error + tangent * dt) * decay
	_velocity[i] = (_velocity[i] - tangent * frequency * dt) * decay
	skeleton.set_bone_pose_position(_hem[i], _hem_rest[i] + _offset[i])


## Damped springs of the skirt's hem, driven by the knees, the wind and turns.
func _hem_springs(delta: float, stride: float, gait: float, sprint: float, bank: float, flight: float, impact: float) -> void:
	var weight := gait * (1.0 - flight)
	var gust := 0.018 * sin(_time * 1.8) + 0.012 * sin(_time * 3.4)
	for row in 3:
		var t := (row + 1) / 3.0
		# Anticipate the advancing knee; the spring delays the response.
		var beat := sin(stride + 0.47 * gait + 0.2 * sprint) * weight
		for lane in 8:
			var a := TAU * lane / 8.0
			var hip := sin(a)
			var front := cos(a)
			var forward := maxf(0.0, front)
			var passing := maxf(0.0, -beat * hip * front)
			var flare := (0.04 * gait + 0.061 * sprint + 0.06 * flight + 0.035 * impact) * t
			var shift := Vector3(
				0.043 * bank * t + 0.036 * beat + hip * flare,
				t * (0.079 * impact + 0.04 * gait + 0.053 * sprint + 0.05 * flight + 0.024 * passing),
				front * (flare + 0.098 * passing) + forward * (0.08 * gait + 0.12 * sprint + 0.14 * flight) + gust * 0.32
			)
			_follow(row * 8 + lane, shift * t * _drape, 35.0 - 9.0 * t, delta)


## Called once the limbs are posed: turns the mantle's shoulder caps and the
## cape's corners with the arms.
func shoulders(actor: Node3D) -> void:
	var frame := _space()
	var arms: Array = actor.get("arms")
	if _shoulders.size() != 2:
		return
	var space := frame.basis.orthonormalized()
	for i in 2:
		# Swing only: the cap follows where the arm points, not its twist.
		var dir := ((arms[i] as Node3D).basis * Vector3.DOWN).normalized()
		var turn := Quaternion.IDENTITY.slerp(Quaternion(Vector3.DOWN, dir), FOLLOW)
		var local := space.inverse() * Basis(turn) * space
		skeleton.set_bone_pose_rotation(_shoulders[i], (local * _shoulder_rest[i]).get_rotation_quaternion())
		if _corners.size() == 2:
			# Only the backward swing of the arm (positive pitch) lifts the corner.
			var pitch := (arms[i] as Node3D).basis.get_euler().x
			var lifted := space.inverse() * Basis(Vector3.RIGHT, maxf(0.0, pitch - 0.05) * 1.6) * space
			_corner_turn[i] = lifted
			skeleton.set_bone_pose_rotation(_corners[i], (lifted * _corner_rest[i]).get_rotation_quaternion())
