extends SceneTree
## Frame times in the hall and in Winterfell. Needs a window.

var game: Node

const PATH := "user://frame_test.json"


func _initialize() -> void:
	run.call_deferred()


func sample(place: String) -> void:
	for i in 35:
		await process_frame
	var start := Time.get_ticks_usec()
	var previous := start
	var times: Array[float] = []
	for i in 150:
		await process_frame
		var now := Time.get_ticks_usec()
		times.append((now - previous) * 0.001)
		previous = now
	times.sort()
	print("%s | %.1f FPS, mediana %.2f ms p95 %.2f ms | draw %d tris %d physics %.1f ms" % [place, 150000000.0 / (previous - start), times[75], times[142], Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME), Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000])


func run() -> void:
	game = load("res://main.tscn").instantiate()
	game.save_path = PATH
	root.add_child(game)
	game.start()
	game.resume()
	game.set_process_input(false)
	game.body.position = Vector3(0, 0, 2)
	await sample("Ninho")
	if "--probe" in OS.get_cmdline_user_args():
		root.msaa_3d = Viewport.MSAA_DISABLED
		await sample("Sem MSAA")
		game.set_physics_process(false)
		await sample("Sem simulação")
		game.hero.hide()
		game.eyrie.household.hide()
		for actor in game.eyrie.actors:
			actor.hide()
		await sample("Cenário")
		quit()
		return
	game.state.result = "plena"
	game.eyrie.leave(["Mya"], true)
	game.enter("winter")
	await sample("Winterfell")
	game.queue_free()
	for i in 6:
		await process_frame
	quit()
