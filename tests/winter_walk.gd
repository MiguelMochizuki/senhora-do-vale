extends SceneTree
## Theon following her through the yard without crossing walls.

var game: Node
var failures := 0
## Where she walked while Theon follows, and how far he strays from it.
var track: Array[Vector3] = []
var stray := 0.0


func _initialize() -> void:
	run.call_deferred()


func press(code: Key, down: bool) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.pressed = down
	Input.parse_input_event(event)
	Input.flush_buffered_events()


## Holds a key until she reaches a coordinate.
func walk(code: Key, target: float) -> void:
	var axis := "x" if code in [KEY_A, KEY_D] else "z"
	press(code, true)
	for i in 700:
		await physics_frame
		if game.mission.w.stage == "guarda":
			follow_track()
		if absf(game.body.position[axis] - target) < 0.09:
			break
	press(code, false)
	await physics_frame
	if absf(game.body.position[axis] - target) > 0.2:
		failures += 1
		printerr("Passagem bloqueada ", game.body.position, " ", axis, target)


func follow_track() -> void:
	var here: Vector3 = game.body.position
	track.append(Vector3(here.x, 0, here.z))
	if track.size() < 60:
		return
	var nearest := INF
	for i in track.size() - 1:
		nearest = minf(nearest, Geometry3D.get_closest_point_to_segment(game.mission.cast.Theon.position, track[i], track[i + 1]).distance_to(game.mission.cast.Theon.position))
	stray = maxf(stray, nearest)


func run() -> void:
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	game.save_path = "user://walk-winter.json"
	game.playing = true
	game.state.result = "plena"
	game.eyrie.leave(["Mya"], true)
	game.enter("winter")
	game.set_process_input(false)
	await physics_frame
	await walk(KEY_W, -15)
	await walk(KEY_S, -6)
	await walk(KEY_D, 10)
	await walk(KEY_A, -10)
	await walk(KEY_D, 0)
	await walk(KEY_S, 8)
	await walk(KEY_A, -10)
	await walk(KEY_D, 10)
	game.mission.w["stage"] = "guarda"
	game.mission.w["route"] = "criptas"
	game.mission.place_cast()
	# Tight corners at a run, then the gate.
	press(KEY_SHIFT, true)
	for corner in 3:
		await walk(KEY_A, 7)
		await walk(KEY_W, 4)
		await walk(KEY_D, 9)
		await walk(KEY_S, 8)
	press(KEY_SHIFT, false)
	await walk(KEY_A, 0)
	await walk(KEY_S, 17)
	print("Theon | maior desvio do caminho dela ", snappedf(stray, 0.01), " m")
	if stray > 0.3:
		failures += 1
		printerr("Theon corta curvas")
	for i in 60:
		await physics_frame
	if game.mission.cast.Theon.position.distance_to(game.body.position) > 2:
		printerr("Theon ficou para trás")
		failures += 1
	print("Percurso 3D de Winterfell | falhas ", failures)
	quit(int(failures > 0))
