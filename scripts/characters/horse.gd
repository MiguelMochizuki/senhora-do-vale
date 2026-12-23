extends Node3D
## A procedural horse, facing +Z like the actors. Legs swing from the
## shoulders and hips on a four-beat walk that becomes a gallop with speed.

const LEGS := [Vector3(-0.19, 1.02, 0.62), Vector3(0.19, 1.02, 0.62), Vector3(-0.2, 1.04, -0.62), Vector3(0.2, 1.04, -0.62)]
const PHASE := [0.0, 0.5, 0.75, 0.25]
## When the hooves of a stride land, at a walk and at a run. The legs turn
## faster than a real horse's, so the sound keeps its own time.
const WALK_BEATS := [0.0, 0.25, 0.5, 0.75]
const RUN_BEATS := [0.0, 0.14, 0.30, 0.44]

var coat := "5b3b2c"
var mane := "1f1714"
var cloth := "234972"
var stride := 0.0
var beat := 0.0
var gait := 0.0
var clock := 0.0
var legs: Array[Node3D] = []
var shins: Array[Node3D] = []
var neck := Node3D.new()
var tail := Node3D.new()
var barrel := Node3D.new()
var materials := {}


func _init(hide_color: String = "5b3b2c", blanket: String = "234972") -> void:
	coat = hide_color
	cloth = blanket
	add_child(barrel)
	_shape(barrel, CapsuleMesh.new(), Vector3(0, 1.2, 0), Vector3(0.66, 1.75, 0.72), coat, Vector3(PI / 2, 0, 0))
	_shape(barrel, SphereMesh.new(), Vector3(0, 1.24, 0.62), Vector3(0.62, 0.7, 0.62), coat)
	_shape(barrel, SphereMesh.new(), Vector3(0, 1.26, -0.64), Vector3(0.66, 0.66, 0.66), coat)
	# Saddle cloth in the colours of the rider's house, with a gold edge.
	_shape(barrel, CylinderMesh.new(), Vector3(0, 1.24, -0.04), Vector3(0.72, 0.66, 0.76), cloth, Vector3(PI / 2, 0, 0))
	for end in [-1.0, 1.0]:
		_shape(barrel, CylinderMesh.new(), Vector3(0, 1.24, -0.04 + end * 0.32), Vector3(0.735, 0.035, 0.775), "c69245", Vector3(PI / 2, 0, 0))
	_shape(barrel, BoxMesh.new(), Vector3(0, 1.6, -0.04), Vector3(0.36, 0.08, 0.5), "3a2418")
	_shape(barrel, BoxMesh.new(), Vector3(0, 1.66, -0.25), Vector3(0.3, 0.1, 0.08), "3a2418")
	add_child(neck)
	neck.position = Vector3(0, 1.42, 0.78)
	neck.rotation.x = 0.62
	_shape(neck, CapsuleMesh.new(), Vector3(0, 0.36, 0.02), Vector3(0.34, 0.9, 0.44), coat)
	_shape(neck, BoxMesh.new(), Vector3(0, 0.42, -0.2), Vector3(0.06, 0.82, 0.1), mane)
	var head := Node3D.new()
	neck.add_child(head)
	head.position = Vector3(0, 0.78, 0.04)
	head.rotation.x = 1.55
	_shape(head, CapsuleMesh.new(), Vector3(0, 0.28, 0.02), Vector3(0.24, 0.7, 0.3), coat)
	_shape(head, SphereMesh.new(), Vector3(0, 0.58, 0.03), Vector3(0.2, 0.16, 0.22), "2b201b")
	for s in [-1.0, 1.0]:
		_shape(head, SphereMesh.new(), Vector3(s * 0.11, 0.14, 0.1), Vector3(0.05, 0.05, 0.05), "0d0b0a")
		var ear := _shape(head, CylinderMesh.new(), Vector3(s * 0.07, -0.04, -0.07), Vector3(0.06, 0.16, 0.04), coat)
		ear.rotation = Vector3(-1.3, 0, s * 0.25)
	_shape(head, BoxMesh.new(), Vector3(0, 0.3, 0.0), Vector3(0.25, 0.03, 0.31), "3a2418")
	add_child(tail)
	tail.position = Vector3(0, 1.38, -0.98)
	_shape(tail, CapsuleMesh.new(), Vector3(0, -0.32, -0.08), Vector3(0.14, 0.8, 0.14), mane).rotation.x = 0.28
	for i in 4:
		var hip := Node3D.new()
		hip.position = LEGS[i]
		add_child(hip)
		legs.append(hip)
		_shape(hip, CapsuleMesh.new(), Vector3(0, -0.22, 0), Vector3(0.2, 0.58, 0.24), coat)
		var knee := Node3D.new()
		knee.position = Vector3(0, -0.48, 0)
		hip.add_child(knee)
		shins.append(knee)
		_shape(knee, CylinderMesh.new(), Vector3(0, -0.24, 0), Vector3(0.09, 0.48, 0.09), coat)
		_shape(knee, CylinderMesh.new(), Vector3(0, -0.5, 0.01), Vector3(0.13, 0.08, 0.14), "1d1714")
		_shape(knee, CylinderMesh.new(), Vector3(0, -0.41, 0), Vector3(0.11, 0.1, 0.11), "d8cfc2" if i % 3 == 0 else coat)


## A primitive of unit size, stretched, turned and painted.
func _shape(parent: Node3D, mesh: Mesh, pos: Vector3, size: Vector3, dye: String, turn: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	if mesh is CapsuleMesh:
		mesh.radius = 0.5
		mesh.height = 1.0
	elif mesh is CylinderMesh:
		mesh.top_radius = 0.5
		mesh.bottom_radius = 0.5
		mesh.height = 1.0
	elif mesh is SphereMesh:
		mesh.radius = 0.5
		mesh.height = 1.0
	part.mesh = mesh
	part.position = pos
	part.scale = size
	part.rotation = turn
	if dye not in materials:
		var paint := StandardMaterial3D.new()
		paint.albedo_color = Color(dye)
		paint.roughness = 0.78
		materials[dye] = paint
	part.material_override = materials[dye]
	parent.add_child(part)
	return part


## Seat height for the rider, in the horse's own space.
func saddle() -> Vector3:
	return Vector3(0, 1.62 + barrel.position.y, -0.06)


## Legs, neck and tail for a horse moving at [param speed].
func animate(speed: float, delta: float) -> void:
	clock += delta
	gait = lerpf(gait, clampf(speed / 9.0, 0, 1), 1.0 - exp(-delta * 6))
	var moving := clampf(speed / 1.2, 0, 1)
	stride = fmod(stride + delta * (1.6 + speed * 0.55), 1.0)
	_hooves(speed, delta)
	var reach := 0.28 + 0.32 * gait
	for i in 4:
		var t: float = fmod(stride + PHASE[i] * (1.0 - 0.5 * gait) + (0.12 * gait if i > 1 else 0.0), 1.0)
		var swing := sin(t * TAU) * reach * moving
		var lift := maxf(0, -cos(t * TAU)) * (0.5 + 0.6 * gait) * moving
		legs[i].rotation.x = swing * (1.0 if i < 2 else 0.85)
		shins[i].rotation.x = -lift if i < 2 else lift * 0.9
	barrel.position.y = (0.025 + 0.06 * gait) * sin(stride * TAU * 2) * moving
	barrel.rotation.x = 0.04 * gait * sin(stride * TAU)
	neck.rotation.x = 0.62 + 0.08 * sin(stride * TAU * 2 + 0.6) * moving + 0.02 * sin(clock * 1.3) + 0.2 * gait
	tail.rotation.x = 0.1 + 0.5 * gait + 0.06 * sin(clock * 2.1)
	tail.rotation.z = 0.08 * sin(clock * 1.7)


## Lands the hooves in the rhythm of [param speed].
func _hooves(speed: float, delta: float) -> void:
	if speed < 0.4 or not is_inside_tree():
		beat = 0.0
		return
	var before := beat
	beat += delta * (0.75 + speed * 0.14)
	for mark: float in RUN_BEATS if speed > 6 else WALK_BEATS:
		for turn in 2:
			var at := mark + turn
			if (before < at and at <= beat) or (before == 0.0 and at == 0.0):
				get_tree().call_group("steps", "land", self, clampf(0.45 + speed / 20.0, 0, 1), true)
	beat = fmod(beat, 1.0)
