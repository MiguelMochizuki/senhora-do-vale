extends Camera3D
## The camera behind the player: where she looks, how far it stands and how
## it gives way to walls.

const Controls = preload("res://scripts/core/controls.gd")
## How fast the stick turns her, in rad/s at the usual sensitivity.
const STICK_SPEED := 2.6

var yaw := 0.0
var pitch := -0.23
var zoom := 4.0
## Sideways shift, used in fights to clear her back.
var shoulder := 0.0
var sensitivity := 0.003
## Whether pushing up looks down.
var inverted := false
var boom_length := 4.0
var height := 1.5


## Turns with the mouse and zooms with the wheel.
func look(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		turn(event.relative * sensitivity)
	if event is InputEventMouseButton and event.pressed:
		if event.button_index in [4, 5]:
			zoom = clampf(zoom + (-0.4 if event.button_index == 4 else 0.4), 1.5, 6)


## Turns with the right stick.
func gaze(delta: float) -> void:
	turn(Controls.gaze() * STICK_SPEED * sensitivity / 0.003 * delta)


func turn(by: Vector2) -> void:
	yaw -= by.x
	pitch = clampf(pitch + (by.y if inverted else -by.y), -1.1, 0.28)


## Places the camera behind [param body], pulled in when a wall is in the way.
## [param sprint] opens the lens. [param delta] 0 jumps there at once.
func follow(body: CollisionObject3D, sprint: float, delta: float = 0) -> void:
	var smoothing := 1.0 if delta == 0 else 1.0 - exp(-delta * 10)
	height = lerpf(height, body.position.y + 1.5, smoothing)
	var target := Vector3(body.position.x, height, body.position.z) + Basis(Vector3.UP, yaw) * Vector3.RIGHT * shoulder
	fov = lerpf(fov, 70.0 + sprint * 5.0, smoothing)
	var offset := Basis.from_euler(Vector3(pitch, yaw, 0)) * Vector3.BACK * zoom
	var ray := PhysicsRayQueryParameters3D.create(target, target + offset, 1, [body.get_rid()])
	var hit := get_world_3d().direct_space_state.intersect_ray(ray)
	var limit := zoom if not hit else maxf(0.08, target.distance_to(hit.position) - 0.12)
	boom_length = minf(limit, lerpf(boom_length, limit, smoothing))
	position = target + offset.normalized() * boom_length
	rotation = Vector3(pitch, yaw, 0)
