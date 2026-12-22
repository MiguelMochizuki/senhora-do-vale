extends Node3D
## One member of the household. A small state machine (parado, andando,
## cedendo) walks navigation paths between stops; the next stop is chosen by
## utility: its weight times the time since the stop was last left.
## Knowledge is local: memory holds only what this person saw.

const Actor = preload("res://scripts/characters/actor.gd")
const WALK := 1.3
const SIGHT := 10.0
const FIELD := 0.5  # cosine of the 60 degree half-angle of view
const EYE := 1.6

var actor: Node3D
var stops: Array[Dictionary] = []
var left_at: Array[float] = []
var current := 0
var target := 0
var mode := "parado"
var waiting := 0.0
var clock := 0.0
var path := PackedVector3Array()
var waypoint := 0
var memory: Array[Dictionary] = []
var visits := {}
## The player's body. A person on a path pauses instead of walking through her.
var courtesy: Node3D


func _init(id: String, role: String, schedule: Array) -> void:
	name = id
	actor = Actor.new(role)
	add_child(actor)
	for stop: Dictionary in schedule:
		var at: Array = stop.at
		stops.append({"name": stop.name, "at": Vector3(at[0], at[1], at[2]),
			"face": float(stop.face), "dwell": float(stop.dwell), "weight": float(stop.weight)})
		left_at.append(0.0)
		visits[stop.name] = 0
	position = stops[0].at
	rotation.y = stops[0].face
	waiting = stops[0].dwell


func at_post(stop: String) -> bool:
	return mode == "parado" and stops[current].name == stop


## One tick of the routine. [param draw_pose] false skips the animation, for
## simulated waiting.
func step(delta: float, draw_pose: bool = true) -> void:
	clock += delta
	var speed := 0.0
	var turn := 0.0
	if mode == "parado":
		rotation.y = lerp_angle(rotation.y, stops[current].face, 1.0 - exp(-delta * 4.0))
		waiting -= delta
		if waiting <= 0.0:
			_choose()
	else:
		var map := get_world_3d().navigation_map if is_inside_tree() else RID()
		if path.is_empty() and map.is_valid() and NavigationServer3D.map_get_iteration_id(map) > 0:
			path = NavigationServer3D.map_get_path(map, global_position, stops[target].at, true)
			waypoint = 0
		if not path.is_empty():
			mode = "cedendo" if _blocked() else "andando"
			if mode == "andando":
				turn = _walk(delta)
				speed = WALK
	if draw_pose:
		actor.ambient_motion(speed, delta, turn)


## The next stop: the one whose wait, times its weight, is longest.
func _choose() -> void:
	left_at[current] = clock
	var best := -1
	var score := -1.0
	for i in stops.size():
		if i == current:
			continue
		var urgency: float = stops[i].weight * (clock - left_at[i] + 1.0)
		if urgency > score:
			score = urgency
			best = i
	target = best
	path = PackedVector3Array()
	mode = "andando"


## Spends this tick's distance along the path. Returns the turn, for the
## animation.
func _walk(delta: float) -> float:
	var budget := WALK * delta
	var turn := 0.0
	while budget > 0.0 and waypoint < path.size():
		var goal := path[waypoint]
		var offset := Vector3(goal.x - global_position.x, 0, goal.z - global_position.z)
		var distance := offset.length()
		if distance < 0.02:
			waypoint += 1
			continue
		var move := minf(distance, budget)
		global_position += offset / distance * move
		budget -= move
		var heading := atan2(offset.x, offset.z)
		turn = angle_difference(rotation.y, heading)
		rotation.y = lerp_angle(rotation.y, heading, 1.0 - exp(-delta * 8.0))
	if waypoint >= path.size():
		global_position = stops[target].at
		current = target
		mode = "parado"
		waiting = stops[current].dwell
		visits[stops[current].name] += 1
	return turn


func _blocked() -> bool:
	if not courtesy:
		return false
	var offset := courtesy.global_position - global_position
	offset.y = 0
	return offset.length() < 1.1 and offset.normalized().dot(global_basis.z) > 0.3


## Line of sight inside the field of view. Walls and closed doors block it.
func sees(point: Vector3, exclude: Array[RID] = []) -> bool:
	var eye := global_position + Vector3.UP * EYE
	var to := point + Vector3.UP * 1.3 - eye
	if to.length() > SIGHT:
		return false
	var facing := Vector2(global_basis.z.x, global_basis.z.z).normalized()
	if facing.dot(Vector2(to.x, to.z).normalized()) < FIELD:
		return false
	var ray := PhysicsRayQueryParameters3D.create(eye, eye + to, 1, exclude)
	return get_world_3d().direct_space_state.intersect_ray(ray).is_empty()


## Notes a sighting. The same one within five seconds only updates the place.
func observe(label: String, point: Vector3, exclude: Array[RID] = []) -> void:
	if not sees(point, exclude):
		return
	if not memory.is_empty() and memory.back().what == label and clock - memory.back().time < 5.0:
		memory.back().where = point
		return
	memory.append({"what": label, "where": point, "time": clock, "stop": stops[current].name})
